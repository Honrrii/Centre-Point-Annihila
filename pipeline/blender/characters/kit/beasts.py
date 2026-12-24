"""Heads, tails, horns and feet of Bellhaven's beastfolk, after the Species Codex.

Each head is animal through and through: its own skull, muzzle or beak, eyes
set where the animal has them.
"""
import numpy as np
from scipy.ndimage import map_coordinates
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
from numba import njit, prange

import bones as skulls
import coats
import folk
import fox as fox_
import hairs
import form
import cloth
import marks
import pelts
import shapes
from cloth import noise
from hairs import Hair, spline
from heads import ss
from rast import tris, vnormals
from sculpt import Clay, turn

SPECIES = {}


def species(fn):
    SPECIES[fn.__name__] = fn
    return fn


blob = lambda P, c, r: np.exp(-(((np.abs(P[..., 0]) - c[0]) / r[0]) ** 2) - ((P[..., 1] - c[1]) / r[1]) ** 2 - ((P[..., 2] - c[2]) / r[2]) ** 2)


def fur(b, nose=(0, 6.9, 1.4), length=1.0, seed=3, depth=1.0):
    """Short strokes flowing back from the nose, or the tufts of pelts.py if it has them."""
    if "tuft" in b:
        return 0.50 + 0.10 * b["nr"][..., 1] + 0.42 * (b["open"] - 0.80) + 0.62 * b["tuft"], 0.35 * b["tone"]
    P = b["pos"]
    d = P - np.array(nose)
    r = np.linalg.norm(d, axis=-1)
    u = d / (r[..., None] + 1e-6)
    Q = np.concatenate([u * 17, (r * 1.9 / length)[..., None]], -1).astype("f4")
    s1 = cloth.vn(np.stack([Q[..., 0] + Q[..., 2] * 0.7, Q[..., 1], Q[..., 3]], -1) + 40, seed) - 0.5
    Q2 = Q * [2.3, 2.3, 2.3, 2.2]
    s2 = cloth.vn((np.stack([Q2[..., 0] + Q2[..., 2] * 0.7, Q2[..., 1], Q2[..., 3]], -1) + 40).astype("f4"), seed + 1) - 0.5
    stroke = 0.6 * s1 + 0.4 * s2
    val = 0.50 + 0.10 * b["nr"][..., 1] + 0.42 * (b["open"] - 0.80) + 0.30 * depth * stroke
    return cloth.steps(val, stroke, 8), stroke


@njit
def _hash(x, y, z, k):
    return (np.sin(x * 127.1 + y * 311.7 + z * 74.7 + k * 91.3) * 43758.5453) % 1.0


@njit(parallel=True, cache=True)
def _plates(P):
    """Distance to the nearest plate centre, to the next, and the plate's own number."""
    out = np.zeros((len(P), 3), "f4")
    for t in prange(len(P)):
        x, y, z = P[t]
        bx, by, bz = np.floor(x), np.floor(y), np.floor(z)
        best, second, cell = 9.0, 9.0, 0.0
        for i in range(-1, 2):
            for j in range(-1, 2):
                for l in range(-1, 2):
                    q0, q1, q2 = bx + i, by + j, bz + l
                    dx = x - q0 - 0.5 - 0.35 * (_hash(q0, q1, q2, 1) - 0.5)
                    dy = y - q1 - 0.5 - 0.35 * (_hash(q0, q1, q2, 2) - 0.5)
                    dz = z - q2 - 0.5 - 0.35 * (_hash(q0, q1, q2, 3) - 0.5)
                    d = np.sqrt(dx * dx + 0.64 * dy * dy + dz * dz)
                    if d < best:
                        best, second, cell = d, best, _hash(q0, q1, q2, 4)
                    elif d < second:
                        second = d
        out[t] = best, second, cell
    return out


def scales(b, size=0.13):
    """Overlapping plates: the nearest seed of a jittered grid on the surface, or those of pelts.py."""
    if "tuft" in b:
        return 0.48 + 0.10 * b["nr"][..., 1] + 0.45 * (b["open"] - 0.80) + 0.72 * b["tuft"], 0.6 * (1 - b["rim"])
    P = b["pos"].reshape(-1, 3).astype("f8") / size
    best, second, cell = np.moveaxis(_plates(P).reshape(*b["pos"].shape[:2], 3), -1, 0)
    edge = second - best
    val = 0.48 + 0.10 * b["nr"][..., 1] + 0.45 * (b["open"] - 0.80) + 0.16 * (cell - 0.5) - 0.24 * ss(0.16, 0.0, edge) + 0.12 * ss(0.5, 0.1, best)
    return val, edge


class Head:
    """What a species hands over to be packed."""

    def __init__(o, eye, r, turn_=0.35, kind="slit", mouth=None, hinge=(6.95, 0.35), neck=6.35, build=None):
        o.clay = Clay()
        o.eye, o.r, o.turn, o.kind = np.array(eye, float), r, turn_, kind
        o.mouth, o.hinge, o.neck = mouth, hinge, neck
        o.ears, o.horns, o.fur, o.light = [], [], Hair(wild=False), Hair(wild=False)
        o.tail, o.feet, o.limbs, o.scale = None, "paw", "fur", 1.0
        o.almond, o.lips, o.tufted = None, [], 0.0  # the last: above this height, fur belongs to the ears
        o.lo, o.hi = (-1.5, 5.15, -1.35), (1.5, 9.2, 2.6)

    def sockets(o, wide=0.95, up=0.55, down=0.50, tilt=4.0, k=0.10):
        """Room for the eye, and an almond of an opening in front of it. Its
        half sizes are tangents of angles seen from the middle of the eye; a
        tilt lifts the outer corner. The lid's edge is a piece of its own."""
        e, r = o.eye, o.r
        o.almond = (wide, up, down, np.radians(tilt))
        out = np.array([np.sin(o.turn), 0, np.cos(o.turn)])
        o.clay.ball(e - out * 0.02, r * 1.16, k)
        half = [1.12 * a / np.hypot(1, a) + 0.05 for a in (wide * 1.10, max(up, down) * 1.15)]
        o.clay.ball(e + out * r, (r * half[0], r * half[1], r * 1.3), 0.03, turn(0, np.degrees(o.turn), 0) @ turn(0, 0, tilt), cut=True)
        o.clay.ball(e, r * 1.0, 0.03, cut=True)

    def slit(o, pts, w=0.028, on_skin=True):
        """The line of the mouth, cut into the muzzle wherever its skin is."""
        o.lips = [np.array(p, float) for p in pts]
        C = spline(pts, 5 * len(pts))
        C[:, 0] = np.maximum(C[:, 0], 0)
        if on_skin:
            for _ in range(8):
                C = C - o.clay.normal(C) * o.clay.at(C)[:, None] * [1, 0.35, 1]
                C[0, 0] = 0
            C = C - o.clay.normal(C) * w * 0.25
        W = w * np.linspace(1.0, 0.45, len(C))
        for a, b, wa, wb in zip(C[:-1], C[1:], W[:-1], W[1:]):
            o.clay.limb(a, b, wa, wb, 0.03, cut=True, both=True)

    def tuft(o, pts, w, light=False, **kw):
        kw.setdefault("cen", np.array([0, 6.9, 0.0]))
        kw.setdefault("tip", 0.05)
        kw.setdefault("n", 6)
        kw.setdefault("seg", 5)
        kw.setdefault("sharp", 1.5)
        (o.light if light else o.fur).lock(pts, w, **kw)

    def both(o, pts, w, **kw):
        for s in (1, -1):
            o.tuft([[p[0] * s, p[1], p[2]] for p in pts], w, **kw)

    def skin(o, p, over=0.0):
        """The nearest point of the head's surface, or a little above it."""
        p = np.array(p, float)[None]
        for _ in range(4):
            p = p - o.clay.normal(p) * (o.clay.at(p)[:, None] - over)
        return p[0], o.clay.normal(p)[0]

    def lay(o, p, d, length, w, lift=0.08, light=False, both=True):
        """One pointed lock lying on the skin from p towards d; its tip stands off by `lift`."""
        a, n = o.skin(p, -0.07)
        d = np.array(d, float)
        d = d - n * (d @ n)
        d /= np.linalg.norm(d) + 1e-9
        b, m = o.skin(a + d * length * 0.5, 0.030 + 0.35 * lift)
        d2 = d - m * (d @ m)
        c = b + d2 * length * 0.5 + m * 0.65 * lift
        for s in (1, -1) if both else (1,):
            o.tuft([q * [s, 1, 1] for q in (a, b, c)], w, light=light, n=4, seg=3, th=w * 0.55, root=0.25, peak=0.34, cen=(a - n * 0.6) * [s, 1, 1])

    def cheeks(o, top, low, m, length, w, rows=3, lift=0.16, light=lambda t, row: False, seed=4, flow=(0.25, -0.8, -0.45)):
        """Layers of short locks from below the ear round to the jaw."""
        rng = np.random.default_rng(seed)
        top, low = np.array(top, float), np.array(low, float)
        C = spline([top, (top + low) / 2 + [0.10, -0.02, 0.06], low], 40)
        for row in range(rows)[::-1]:
            for i in range(m):
                t = np.clip((i + 0.5 * (row % 2) + rng.uniform(0.0, 0.7)) / (m + 0.5), 0, 1)
                p = C[int(t * 39)] + [0, rng.uniform(-0.05, 0.05), -0.17 * row + rng.uniform(-0.04, 0.04)]
                o.lay(p, np.array(flow) + rng.normal(size=3) * 0.16, length * rng.uniform(0.7, 1.3), w * rng.uniform(0.75, 1.2), lift * rng.uniform(0.5, 1.4), light(t, row))

    def crown(o, front, back, wide, rows, m, length, w, lift=0.05, seed=5):
        """Locks laid back over the top of the head, between two heights in z."""
        rng = np.random.default_rng(seed)
        for row in range(rows)[::-1]:
            z = front + (back - front) * row / max(rows - 1, 1)
            for i in range(m):
                x = wide * ((i + 0.5 * (row % 2) + rng.uniform(-0.3, 0.3)) / (m - 0.5) * 2 - 1)
                q = np.array([x, 8.4 - 0.8 * abs(x), z + rng.uniform(-0.06, 0.06) - 0.25 * abs(x)])
                o.lay(q, (x * 0.35 + rng.normal() * 0.12, 0, -1), length * rng.uniform(0.7, 1.25), w, lift, both=False)

    def ruff(o, y, r, drop, w, m=16, light=None, out=0.14, z=0.0, squash=1.0, front=1.0, rows=2):
        """Rings of fur about the neck; they hide where head and collar meet."""
        rng = np.random.default_rng(7)
        m = int(m * 1.75)
        for row in range(rows):
            for i in range(m):
                a = (i + 0.5 * (row % 2) + rng.uniform(-0.22, 0.22)) / m * 2 * np.pi
                drop_, lean = drop * rng.uniform(0.80, 1.22), rng.uniform(-0.09, 0.09)
                c, s = np.sin(a), np.cos(a)
                rr = r * (1 + 0.04 * row)
                yy = y - row * drop * 0.42 + 0.10 * abs(c)
                k = front if s > 0.3 else 1.0
                flare = out * rng.uniform(0.7, 1.35)
                p = [[c * rr, yy, z + s * rr * squash], [c * (rr + flare) + s * lean, yy - drop_ * 0.5 * k, z + s * (rr + flare) * squash - c * lean]]
                p.append([c * (rr + flare * 0.7) + 2.2 * s * lean, yy - drop_ * k, z + s * (rr + flare * 0.8) * squash - 2.2 * c * lean])
                o.tuft(p, w * 0.60, light=bool(light and light(a)), n=4, seg=4, root=0.6, peak=0.35, cen=np.array([0, yy - 0.2, z]))


def ear(base, tip, width, bend=(0, 0, 0), depth=0.42, cup=0.30, point=1.0, face=(0.35, 0, 1), n=9, m=12):
    """A cupped leaf from base to tip. Mirrored by the caller."""
    base, tip = np.array(base, float), np.array(tip, float)
    C = spline([base, (base + tip) / 2 + np.array(bend), tip], n)
    T = np.gradient(C, axis=0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    f = np.array(face, float)
    P, F, uv = [], [], []
    t = np.linspace(0, 1, n)
    prof = width * (0.62 + 0.38 * np.sin(np.clip(t / 0.35, 0, 1) * np.pi / 2)) * (1 - t**2.2) ** (0.5 + 0.35 * point) + 0.006
    for i in range(n):
        z = f - T[i] * (f @ T[i])
        z /= np.linalg.norm(z)
        x = np.cross(T[i], z)
        for j in range(m):
            a = j / m * 2 * np.pi
            w = prof[i]
            back = -depth * w * max(0, -np.sin(a)) if np.sin(a) < 0 else 0
            hollow = -cup * w * np.sin(a) * ss(1.0, 0.75, t[i]) if np.sin(a) > 0 else 0
            P.append(C[i] + x * w * np.cos(a) + z * (back + hollow))
    for i in range(n - 1):
        for j in range(m):
            F.append([i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j])
            uv.append([[j / m, t[i]], [(j + 1) / m, t[i]], [(j + 1) / m, t[i + 1]], [j / m, t[i + 1]]])
    P = np.array(P)
    q = tris(F)
    nn = np.cross(P[q[:, 1]] - P[q[:, 0]], P[q[:, 2]] - P[q[:, 0]])
    # outside = away from the leaf's own spine
    c = np.repeat(C, m, 0) - f * width * 0.12
    if (nn * (P[q].mean(1) - c[q].mean(1))).sum() < 0:
        F, uv = [a[::-1] for a in F], [a[::-1] for a in uv]
    return P, F, uv


def tube(pts, radii, n=14, m=9, squash=1.0, up=(0, 1, 0), ridge=0.0, ridges=0):
    """Horns and tails. Radii are given at even steps along the path."""
    C = spline(pts, n)
    t = np.linspace(0, 1, n)
    r = np.interp(t, np.linspace(0, 1, len(radii)), radii)
    if ridges:
        r = r * (1 + ridge * np.sin(t * ridges * 2 * np.pi) * (1 - t))
    T = np.gradient(C, axis=0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    P, F, uv = [], [], []
    x = np.cross(np.array(up, float), T[0])
    for i in range(n):
        x = x - T[i] * (x @ T[i])
        x /= np.linalg.norm(x)
        y = np.cross(T[i], x)
        for j in range(m):
            a = j / m * 2 * np.pi
            P.append(C[i] + r[i] * (x * np.cos(a) + y * np.sin(a) * squash))
    for i in range(n - 1):
        for j in range(m):
            F.append([i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j])
            uv.append([[j / m, t[i]], [(j + 1) / m, t[i]], [(j + 1) / m, t[i + 1]], [j / m, t[i + 1]]])
    F.append([(n - 1) * m + j for j in range(m)])
    uv.append([[j / m, 1.0] for j in range(m)])
    return np.array(P), F, uv


# ---------------------------------------------------------------- the species
@species
def lynx():
    """Feline skull, short muzzle with whisker pads, cheek ruff, tufted ears."""
    h = Head((0.39, 7.23, 0.82), 0.205, 0.36, "slit", hinge=(6.90, 0.45))
    c = h.clay
    c.ball((0, 7.32, 0.08), (0.84, 0.72, 0.90))
    c.ball((0.50, 6.92, 0.40), (0.44, 0.40, 0.44))
    c.limb((0, 7.45, 0.72), (0, 7.02, 1.16), 0.22, 0.15, 0.22)
    c.ball((0.155, 6.80, 1.10), (0.215, 0.175, 0.23), 0.12)
    c.ball((0, 6.62, 0.98), (0.20, 0.13, 0.22), 0.10)
    c.ball((0, 6.99, 1.285), (0.130, 0.075, 0.08), 0.05)
    c.limb((0.13, 7.44, 0.94), (0.60, 7.54, 0.52), 0.07, 0.10, 0.16)
    c.limb((0, 6.95, -0.10), (0, 5.2, -0.12), 0.52, 0.56, 0.3)
    h.sockets(1.0, 0.50, 0.52, 12)
    c.limb((0, 6.94, 1.36), (0, 6.79, 1.36), 0.018, 0.018, 0.03, cut=True)
    h.slit([(0, 6.78, 1.40), (0.13, 6.69, 1.36), (0.27, 6.68, 1.18), (0.36, 6.71, 1.02)], 0.024)
    c.ball((0.055, 6.975, 1.35), (0.028, 0.02, 0.05), 0.02, cut=True)
    h.ears = [ear((0.54, 7.80, 0.05), (0.80, 8.90, -0.02), 0.37, (0.06, 0.05, 0.02), point=1.4)]
    h.both([[0.78, 8.80, -0.02], [0.84, 9.12, -0.03], [0.93, 9.36, -0.10]], 0.05, light=False, strip=7)
    h.tufted = 8.6
    h.cheeks((0.84, 7.30, 0.22), (0.40, 6.56, 0.70), 9, 0.52, 0.088, lift=0.20, light=lambda t, row: t > 0.60)
    for s in (1, -1):  # whiskers
        for k in range(3):
            h.tuft([[s * 0.24, 6.84 - 0.05 * k, 1.24], [s * 0.62, 6.88 - 0.10 * k, 1.22], [s * 1.02, 6.80 - 0.17 * k, 1.05]], 0.010, light=True, n=5, seg=3)
    h.ruff(6.42, 0.52, 0.62, 0.17, 14, lambda a: abs(a) < 0.9 or a > 5.4, z=-0.05)
    h.tail = ([0.07, 0.085, 0.09, 0.085, 0.05], 1.6, "tip")

    def paint(b):
        P = b["pos"]
        ax, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]
        val, st = fur(b, (0, 6.95, 1.3), depth=1.3)
        light = np.clip(1.2 * blob(P, (0.15, 6.72, 1.10), (0.26, 0.22, 0.4)) + 0.9 * blob(P, (0.36, 7.00, 0.95), (0.18, 0.07, 0.3)) + 0.9 * blob(P, (0.36, 7.49, 0.9), (0.20, 0.06, 0.3)) + 0.5 * blob(P, (0.09, 7.15, 1.15), (0.05, 0.25, 0.4)) + ss(6.7, 6.4, y) * ss(0.2, 0.6, z), 0, 1)
        g = noise(P, 5, 8)
        bar = lambda a, lo, hi: ss(lo, hi, np.sin(a) + 0.9 * st + 0.5 * g)
        crown = bar(ax * 21 + 0.9 * np.sin(y * 7) + 1.2, 0.35, 0.75) * ss(7.46, 7.60, y) * ss(0.62, 0.42, ax)
        # bars sweep back from the corner of the eye and round the cheek
        q = np.arctan2(y - 7.18, ax - 0.30 + 0.45 * ss(0.8, 0.0, z)) * 9.5
        side = bar(q + 0.8, 0.45, 0.80) * ss(0.56, 0.72, np.hypot(ax, 0.55 * (z - 0.95))) * ss(7.62, 7.45, y) * ss(6.5, 6.7, y) * ss(-0.35, -0.1, z)
        spots = ss(0.20, 0.30, noise(P, 7, 9) + 0.2 * st) * ss(0.2, -0.2, z) * 0.8
        tear = blob(P, (0.20, 7.05, 1.0), (0.025, 0.13, 0.4))
        dots = sum(ss(0.022, 0.012, np.hypot(ax - a, y - e_)) for a, e_ in ((0.17, 6.86), (0.24, 6.84), (0.20, 6.79), (0.27, 6.77))) * (z > 1.0)
        return val, light, np.clip(crown + 0.9 * side + spots + tear + 0.6 * dots, 0, 1) * 0.85, blob(P, (0, 6.99, 1.30), (0.135, 0.075, 0.12))

    h.paint = paint
    return h


@species
def otter():
    """Flat broad skull, blunt muzzle, small low ears, thick neck."""
    h = Head((0.42, 7.22, 0.84), 0.140, 0.45, "beast", hinge=(6.9, 0.5), neck=6.2)
    c = h.clay
    c.ball((0, 7.20, 0.10), (0.84, 0.64, 0.98))
    c.ball((0.36, 6.95, 0.60), (0.46, 0.36, 0.50))
    c.ball((0.19, 6.92, 1.14), (0.27, 0.215, 0.27), 0.16)
    c.ball((0, 6.70, 1.02), (0.26, 0.14, 0.26), 0.12)
    c.limb((0, 7.32, 0.70), (0, 7.12, 1.22), 0.26, 0.17, 0.2)
    c.ball((0, 7.10, 1.38), (0.19, 0.105, 0.09), 0.05)
    c.limb((0, 6.95, -0.05), (0, 5.2, -0.10), 0.68, 0.80, 0.35)
    h.sockets(0.90, 0.68, 0.60, 2)
    c.limb((0, 7.02, 1.45), (0, 6.90, 1.42), 0.016, 0.016, 0.03, cut=True)
    h.slit([(0, 6.90, 1.44), (0.16, 6.78, 1.36), (0.31, 6.76, 1.20), (0.42, 6.79, 1.02)], 0.022)
    c.ball((0.085, 7.085, 1.45), (0.035, 0.028, 0.05), 0.02, cut=True)
    h.ears = [ear((0.74, 7.40, -0.10), (0.98, 7.62, -0.16), 0.15, point=0.1, cup=0.35)]
    for s in (1, -1):
        for k in range(4):
            h.tuft([[s * 0.32, 6.94 - 0.05 * k, 1.28], [s * 0.74, 6.90 - 0.10 * k, 1.28], [s * 1.10, 6.70 - 0.13 * k, 1.15]], 0.011, light=True, n=5, seg=3)
    h.ruff(6.30, 0.70, 0.55, 0.20, 16, lambda a: abs(a) < 1.0 or a > 5.3, out=0.08, z=-0.05)
    h.tail = ([0.17, 0.165, 0.14, 0.10, 0.045], 4.6, "plain")
    h.feet = "web"

    def paint(b):
        P = b["pos"]
        y, z = P[..., 1], P[..., 2]
        val, st = fur(b, (0, 7.0, 1.4), 0.8)
        edge = 6.98 + 0.10 * np.sin(np.abs(P[..., 0]) * 6) + 0.12 * st
        light = ss(edge + 0.06, edge - 0.06, y - 0.10 * ss(0.8, 1.2, z)) * ss(-0.5, 0.2, z + 0.4)
        return val, light, 0.5 * blob(P, (0.42, 7.22, 0.9), (0.2, 0.15, 0.3)), blob(P, (0, 7.10, 1.40), (0.19, 0.10, 0.12))

    h.paint = paint
    return h


@species
def wolf():
    """Broad brow and cheeks, a deep square muzzle, short ears set wide, heavy ruff."""
    h = Head((0.35, 7.27, 0.84), 0.138, 0.38, "beast", hinge=(6.92, 0.42))
    c = h.clay
    c.ball((0, 7.34, 0.02), (0.82, 0.66, 0.88))
    c.ball((0.50, 7.00, 0.34), (0.38, 0.44, 0.46))
    c.ball((0.17, 7.64, 0.56), (0.24, 0.17, 0.32), 0.16, turn(-25, 0, 0))
    c.limb((0, 7.27, 0.74), (0, 7.05, 1.50), 0.36, 0.225, 0.22)
    c.limb((0.18, 6.96, 0.90), (0.135, 6.90, 1.48), 0.25, 0.180, 0.12)
    c.limb((0, 6.75, 0.55), (0, 6.68, 1.36), 0.29, 0.165, 0.10)
    c.ball((0, 7.10, 1.70), (0.170, 0.115, 0.10), 0.05)
    c.limb((0.13, 7.42, 0.94), (0.56, 7.53, 0.60), 0.105, 0.135, 0.14)
    c.limb((0, 6.95, -0.12), (0, 5.2, -0.12), 0.55, 0.66, 0.3)
    h.sockets(1.0, 0.44, 0.46, 13)
    c.limb((0, 7.00, 1.79), (0, 6.86, 1.71), 0.015, 0.015, 0.03, cut=True)
    h.slit([(0, 6.85, 1.72), (0.14, 6.79, 1.60), (0.29, 6.76, 1.22), (0.42, 6.75, 0.92)], 0.025)
    c.ball((0.085, 7.085, 1.77), (0.040, 0.030, 0.05), 0.02, cut=True)
    h.ears = [ear((0.50, 7.74, 0.0), (0.70, 8.44, -0.05), 0.30, (0.04, 0.03, 0.03), point=1.35)]
    h.cheeks((0.84, 7.42, 0.18), (0.40, 6.58, 0.62), 8, 0.50, 0.105, lift=0.20, light=lambda t, row: t > 0.62 or (row == 0 and t > 0.2))
    h.crown(0.55, -0.40, 0.46, 4, 5, 0.46, 0.125, lift=0.06)
    h.ruff(6.55, 0.60, 0.62, 0.21, 15, lambda a: abs(a) < 0.95 or a > 5.35, out=0.13, z=-0.08, rows=3)
    h.tail = ([0.07, 0.16, 0.19, 0.17, 0.03], 4.8, "bushy")

    def paint(b):
        P = b["pos"]
        ax, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]
        val, st = fur(b, (0, 7.0, 1.6), 1.2, depth=1.35)
        line = 7.02 - 0.06 * ss(0.9, 1.4, z) + 0.14 * ss(0.9, 0.4, z) + 0.12 * st
        gem = lambda x0, y0, w, t: ss(1.15, 0.85, np.abs(ax - x0) / w + np.abs(y - y0) / t + 0.5 * st) * (z > 0.2)
        brow = ss(1.2, 0.8, np.hypot((ax - 0.33) / 0.16, (y - 7.50 - 0.35 * (ax - 0.33)) / 0.055) + 0.4 * st) * (z > 0.3)
        light = np.clip(ss(line + 0.05, line - 0.05, y) * ss(-0.20, 0.20, z) + brow + gem(0, 7.66, 0.065, 0.17) + 0.9 * gem(0.17, 7.72, 0.045, 0.10), 0, 1)
        dark = 0.60 * ss(0.20, 0.06, ax + 0.08 * st) * ss(7.02, 7.15, y) * ss(0.7, 1.0, z) + 0.55 * blob(P, (0.37, 7.27, 0.84), (0.26, 0.12, 0.3)) + 0.5 * ss(7.75, 7.95, y + 0.1 * st) * ss(0.3, 0.0, z)
        return val, light, np.clip(dark, 0, 1), blob(P, (0, 7.10, 1.73), (0.175, 0.12, 0.12))

    h.paint = paint
    return h


@species
def bear():
    """Great round skull, small eyes and ears, long blunt muzzle."""
    h = Head((0.36, 7.30, 0.86), 0.115, 0.38, "beast", hinge=(6.9, 0.5), neck=6.3)
    c = h.clay
    c.ball((0, 7.42, 0.05), (0.98, 0.84, 0.98))
    c.ball((0.55, 7.00, 0.35), (0.50, 0.46, 0.48))
    c.limb((0, 7.18, 0.80), (0, 6.99, 1.50), 0.36, 0.235, 0.25)
    c.limb((0, 6.76, 0.70), (0, 6.72, 1.32), 0.30, 0.18, 0.12)
    c.ball((0, 7.10, 1.70), (0.17, 0.11, 0.10), 0.06)
    c.ball((0.32, 7.52, 0.80), (0.30, 0.13, 0.20), 0.18)
    c.limb((0, 6.95, -0.15), (0, 5.2, -0.15), 0.80, 0.95, 0.35)
    h.sockets(0.92, 0.56, 0.55, 5)
    h.slit([(0, 6.86, 1.72), (0.13, 6.82, 1.58), (0.27, 6.80, 1.22), (0.42, 6.86, 0.92)], 0.026)
    c.ball((0.075, 7.09, 1.78), (0.035, 0.03, 0.05), 0.02, cut=True)
    h.ears = [ear((0.70, 7.98, -0.02), (0.98, 8.36, -0.06), 0.25, point=0.0, cup=0.45)]
    h.cheeks((0.94, 7.45, 0.15), (0.55, 6.68, 0.60), 8, 0.42, 0.12, lift=0.10)
    h.ruff(6.50, 0.84, 0.66, 0.25, 17, out=0.13, z=-0.10, rows=2)
    h.tail = ([0.07, 0.09, 0.09, 0.07, 0.03], 1.1, "plain")

    def paint(b):
        P = b["pos"]
        val, st = fur(b, (0, 7.0, 1.6), 1.1)
        light = np.clip(1.1 * blob(P, (0, 6.95, 1.35), (0.34, 0.34, 0.50)) + 0.5 * blob(P, (0.3, 7.55, 0.85), (0.2, 0.08, 0.3)), 0, 1)
        return val, light, 0.45 * blob(P, (0.36, 7.30, 0.9), (0.2, 0.12, 0.3)), blob(P, (0, 7.10, 1.70), (0.17, 0.11, 0.14))

    h.paint = paint
    return h


@species
def deer():
    """Narrow wedge of a face on a long neck, eyes at the sides, antlers."""
    h = Head((0.47, 7.30, 0.60), 0.185, 0.85, "level", hinge=(6.85, 0.35), neck=6.2)
    c = h.clay
    c.ball((0, 7.42, 0.05), (0.62, 0.62, 0.78))
    c.ball((0.36, 7.08, 0.42), (0.27, 0.34, 0.46))
    c.limb((0, 7.34, 0.62), (0, 6.88, 1.52), 0.34, 0.180, 0.25)
    c.limb((0, 6.80, 0.55), (0, 6.66, 1.46), 0.20, 0.115, 0.12)
    c.ball((0, 6.90, 1.68), (0.17, 0.115, 0.10), 0.07)
    c.ball((0.10, 6.80, 1.56), (0.11, 0.10, 0.12), 0.08)
    c.ball((0.38, 7.55, 0.52), (0.18, 0.09, 0.22), 0.12, turn(0, 40, 0))
    c.limb((0, 6.90, -0.18), (0, 5.2, -0.14), 0.40, 0.50, 0.3)
    h.sockets(1.05, 0.66, 0.55, -6)
    h.slit([(0, 6.76, 1.68), (0.09, 6.73, 1.56), (0.19, 6.74, 1.25), (0.27, 6.79, 1.00)], 0.022)
    c.ball((0.10, 6.92, 1.74), (0.04, 0.028, 0.05), 0.02, cut=True)
    h.ears = [ear((0.60, 7.70, -0.12), (1.62, 8.18, -0.20), 0.27, (0.0, 0.10, 0.02), point=1.0, face=(0.1, -0.25, 1))]
    R = [[0.27, 7.98, 0.02], [0.44, 8.55, -0.16], [0.86, 9.15, -0.22], [0.92, 9.90, 0.02]]
    h.horns = [
        tube(R, [0.095, 0.075, 0.062, 0.05, 0.014], 14, 7, ridge=0.05, ridges=5),
        tube([[0.31, 8.12, 0.0], [0.36, 8.42, 0.34], [0.42, 8.74, 0.50]], [0.055, 0.045, 0.010], 7, 6),
        tube([[0.60, 8.80, -0.20], [0.66, 9.12, 0.10], [0.62, 9.45, 0.24]], [0.05, 0.042, 0.010], 7, 6),
        tube([[0.88, 9.28, -0.20], [1.16, 9.50, -0.24], [1.28, 9.82, -0.16]], [0.048, 0.04, 0.010], 7, 6),
    ]
    rng = np.random.default_rng(8)
    for row in range(3):  # a soft forelock between the antlers
        for k in range(4):
            x = 0.09 * (k - 1.5) + 0.05 * (row % 2) + rng.uniform(-0.02, 0.02)
            h.lay((x, 8.05, 0.42 + 0.13 * row), (x * 0.9 + rng.normal() * 0.15, -0.7, 0.7), 0.44 * rng.uniform(0.8, 1.2), 0.10, 0.05, both=False)
    h.ruff(5.95, 0.47, 0.60, 0.16, 13, lambda a: abs(a) < 1.0 or a > 5.3, out=0.06, z=-0.12)
    h.tail = ([0.05, 0.07, 0.07, 0.05, 0.02], 1.0, "under")
    h.feet = "hoof"

    def paint(b):
        P = b["pos"]
        ax, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]
        val, st = fur(b, (0, 6.85, 1.6), 0.8, depth=0.7)
        light = np.clip(ss(6.86, 6.74, y + 0.08 * st) * ss(-0.1, 0.3, z) + ss(0.32, 0.18, ax) * ss(6.6, 6.4, y) * (z > 0) + 0.65 * blob(P, (0.47, 7.28, 0.7), (0.17, 0.25, 0.30)), 0, 1)
        speck = ss(0.33, 0.38, noise(P, 13, 4)) * blob(P, (0, 7.8, 0.6), (0.3, 0.3, 0.5))
        dark = 0.6 * ss(0.13, 0.04, ax) * ss(7.0, 7.3, y) * ss(0.5, 0.9, z) * ss(7.8, 7.5, y) + 0.8 * blob(P, (0, 6.82, 1.64), (0.2, 0.12, 0.12))
        return val, np.clip(light + speck, 0, 1), np.clip(dark, 0, 1), blob(P, (0, 6.92, 1.70), (0.18, 0.10, 0.12))

    h.paint = paint
    return h


@species
def highland():
    """Broad block of a head, wide wet muzzle, long horns, hair in the eyes."""
    h = Head((0.56, 7.26, 0.62), 0.150, 0.90, "level", hinge=(6.8, 0.45), neck=6.25)
    c = h.clay
    c.ball((0, 7.42, 0.0), (0.84, 0.74, 0.86))
    c.ball((0.42, 7.02, 0.42), (0.38, 0.42, 0.50))
    c.limb((0, 7.30, 0.62), (0, 6.80, 1.40), 0.48, 0.36, 0.25)
    c.limb((0, 6.72, 0.55), (0, 6.50, 1.25), 0.30, 0.22, 0.12)
    c.ball((0, 6.74, 1.56), (0.40, 0.235, 0.20), 0.12)
    c.ball((0.50, 7.52, 0.52), (0.22, 0.12, 0.24), 0.14, turn(0, 40, 0))
    c.limb((0, 6.95, -0.20), (0, 5.2, -0.20), 0.76, 0.92, 0.35)
    h.sockets(1.0, 0.60, 0.50, -4)
    h.slit([(0, 6.54, 1.78), (0.20, 6.52, 1.64), (0.36, 6.56, 1.30), (0.42, 6.66, 1.02)], 0.026)
    c.ball((0.21, 6.80, 1.72), (0.085, 0.060, 0.09), 0.04, cut=True)
    h.ears = [ear((0.80, 7.48, -0.10), (1.62, 7.30, -0.10), 0.25, (0, 0.06, 0), point=0.7, face=(0.1, -0.2, 1))]
    h.horns = [tube([[0.52, 7.92, -0.05], [1.18, 8.02, 0.0], [1.72, 8.32, 0.12], [1.86, 8.98, 0.16], [1.70, 9.42, 0.10]], [0.175, 0.165, 0.13, 0.08, 0.015], 16, 9, ridge=0.03, ridges=6)]
    for k in range(9):  # the fringe
        x = 0.13 * (k - 4)
        h.tuft([[x * 0.7, 8.12, 0.02], [x * 1.1, 8.10, 0.52], [x * 1.25, 7.62, 0.84 - 0.10 * abs(x)], [x * 1.3 + 0.04, 7.10 + 0.25 * abs(x), 1.00 - 0.12 * abs(x)]], 0.14, n=8)
    h.cheeks((0.84, 7.40, 0.12), (0.50, 6.62, 0.62), 7, 0.78, 0.15, lift=0.12)
    h.ruff(6.45, 0.80, 0.95, 0.24, 17, out=0.12, z=-0.15, rows=2)
    h.tail = ([0.045, 0.04, 0.035, 0.10, 0.03], 4.2, "tassel")
    h.feet = "hoof"

    def paint(b):
        P = b["pos"]
        val, st = fur(b, (0, 6.8, 1.6), 1.6)
        light = np.clip(1.2 * blob(P, (0, 6.74, 1.58), (0.42, 0.24, 0.26)), 0, 1)
        return val, light, 0.45 * blob(P, (0.56, 7.26, 0.7), (0.2, 0.14, 0.3)), 0.9 * blob(P, (0.21, 6.80, 1.72), (0.07, 0.05, 0.12))

    h.paint = paint
    return h


@species
def ram():
    """Woolly crown, straight nose, thick horns curling round the ears."""
    h = Head((0.50, 7.26, 0.60), 0.150, 0.90, "level", hinge=(6.8, 0.45), neck=6.2)
    c = h.clay
    c.ball((0, 7.40, 0.0), (0.76, 0.72, 0.84))
    c.ball((0.36, 7.02, 0.42), (0.32, 0.38, 0.48))
    c.limb((0, 7.30, 0.66), (0, 6.76, 1.42), 0.38, 0.225, 0.25)
    c.limb((0, 6.72, 0.55), (0, 6.52, 1.28), 0.24, 0.14, 0.12)
    c.ball((0, 6.76, 1.56), (0.21, 0.14, 0.12), 0.08)
    c.ball((0.44, 7.50, 0.52), (0.20, 0.10, 0.22), 0.14, turn(0, 40, 0))
    c.limb((0, 6.95, -0.18), (0, 5.2, -0.18), 0.62, 0.76, 0.35)
    h.sockets(1.0, 0.56, 0.50, 0)
    h.slit([(0, 6.60, 1.68), (0.12, 6.57, 1.52), (0.24, 6.62, 1.20), (0.30, 6.70, 0.96)], 0.022)
    c.ball((0.10, 6.79, 1.65), (0.045, 0.026, 0.05), 0.02, cut=True)
    h.ears = [ear((0.74, 7.20, 0.02), (1.30, 6.86, 0.10), 0.17, point=0.7, face=(0.1, 0, 1))]
    a = np.linspace(np.radians(80), np.radians(-330), 13)
    R = np.linspace(0.66, 0.30, 13)
    h.horns = [tube([[0.42, 7.98, 0.22]] + [[0.72 + 0.62 * t**1.3, 7.42 + r * np.sin(q), 0.02 + r * np.cos(q)] for t, q, r in zip(np.linspace(0, 1, 13), a, R)], [0.20, 0.225, 0.20, 0.16, 0.11, 0.02], 34, 9, ridge=0.055, ridges=17)]
    rng = np.random.default_rng(2)
    for k in range(34):  # wool curls
        az, el = rng.uniform(-170, 170), rng.uniform(15, 85)
        if abs(az) < 45 and el < 42:
            continue
        A, E = np.radians([az, el])
        n = np.array([np.sin(A) * np.cos(E), np.sin(E), np.cos(A) * np.cos(E)])
        p = np.array([0, 7.40, 0.0]) + n * [0.78, 0.74, 0.86]
        t1 = np.cross(n, [0.2, 1, 0.3])
        t1 /= np.linalg.norm(t1)
        t2 = np.cross(n, t1)
        h.tuft([p + (t1 * np.cos(q) + t2 * np.sin(q)) * 0.13 * (1 - q / 9) + n * 0.03 * q / 2 for q in np.linspace(0, 5, 5)], 0.13, th=0.11, root=0.5, tip=0.3, cen=p - n * 0.4)
    for k in range(9):  # beard
        x = 0.062 * (k - 4)
        h.tuft([[x * 0.8, 6.60, 0.98 + 0.12 * (k % 2)], [x * 1.3, 6.20, 1.08], [x * 0.9, 5.62 + 0.9 * abs(x), 0.98]], 0.10, light=True, n=7)
    h.ruff(6.50, 0.70, 0.85, 0.24, 15, out=0.18, z=-0.15, rows=2)
    h.tail = ([0.07, 0.10, 0.10, 0.08, 0.03], 1.2, "plain")
    h.feet = "hoof"

    def paint(b):
        P = b["pos"]
        val, st = fur(b, (0, 6.8, 1.6), 0.9)
        light = np.clip(blob(P, (0, 6.95, 1.2), (0.36, 0.5, 0.6)), 0, 1)
        return val, light, 0.35 * blob(P, (0.5, 7.26, 0.7), (0.2, 0.14, 0.3)), 0.85 * blob(P, (0, 6.78, 1.60), (0.16, 0.08, 0.12))

    h.paint = paint
    return h


@species
def strixis():
    """An owl: a disc of a face, forward eyes, a hooked beak, no lips."""
    h = Head((0.40, 7.26, 0.70), 0.215, 0.24, "round_big", hinge=(6.95, 0.6), neck=6.3)
    c = h.clay
    c.ball((0, 7.35, 0.0), (1.06, 0.90, 0.92))
    c.ball((0.42, 7.18, 0.50), (0.56, 0.62, 0.30), 0.12, turn(0, 18, 0))
    c.ball((0.42, 7.22, 0.92), (0.38, 0.42, 0.13), 0.16, turn(0, 20, 0), cut=True)  # the hollow of the disc
    c.limb((0, 7.62, 0.80), (0, 7.10, 0.86), 0.10, 0.13, 0.14)
    c.limb((0, 7.16, 0.86), (0, 6.98, 1.12), 0.135, 0.085, 0.06)
    c.limb((0, 6.98, 1.12), (0, 6.72, 1.10), 0.085, 0.022, 0.05)
    c.limb((0, 6.88, 0.86), (0, 6.80, 0.99), 0.085, 0.040, 0.04)
    c.limb((0, 6.95, -0.10), (0, 5.3, 0.02), 0.80, 0.60, 0.35)
    h.sockets(0.98, 0.95, 0.95, 0)
    h.slit([(0, 6.86, 1.12), (0.06, 6.92, 1.02), (0.10, 6.96, 0.94)], 0.014, on_skin=False)
    rng = np.random.default_rng(3)
    for ring, (r, m) in enumerate(((0.60, 15), (0.74, 17))):
        for i in range(m):  # feathers framing the disc
            a = np.radians(-150 + 300 * i / (m - 1)) + np.pi / 2
            for s in (1, -1):
                p = np.array([s * (0.34 + r * np.cos(a) * 0.86), 7.20 + r * np.sin(a) * 0.98, 0.52 - 0.17 * ring])
                if s * p[0] < 0.10:
                    continue
                d = np.array([s * np.cos(a), np.sin(a), 0])
                h.tuft([p, p + d * 0.14 + [0, 0, 0.02], p + d * 0.28 - [0, 0, 0.14]], 0.12, th=0.035, light=ring == 0, n=4, cen=np.array([0, 7.2, -0.5]))
    for s in (1, -1):  # brow plumes
        for k in range(3):
            h.tuft([[s * (0.10 + 0.05 * k), 7.52, 0.84], [s * (0.34 + 0.08 * k), 7.74 + 0.03 * k, 0.76], [s * (0.72 + 0.10 * k), 7.98 + 0.07 * k, 0.44]], 0.075, th=0.03, light=True)
    h.ruff(6.70, 0.86, 0.62, 0.20, 18, lambda a: abs(a) < 0.8 or a > 5.5, out=0.12, z=-0.10, rows=3)
    h.tail = ([0.10, 0.15, 0.17, 0.17, 0.12], 2.2, "fan")
    h.feet, h.limbs = "talon", "feather"

    def paint(b):
        P = b["pos"]
        ax, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]
        val, st = fur(b, (0, 7.1, 1.0), 0.6)
        r = np.hypot(ax - 0.36, y - 7.22)
        disc = ss(0.62, 0.50, r) * ss(0.35, 0.55, z)
        val = val + 0.05 * np.sin(np.arctan2(y - 7.24, ax - 0.40) * 26) * disc
        rim = np.exp(-(((r - 0.60) / 0.05) ** 2)) * ss(0.3, 0.5, z)
        bars = ss(0.14, 0.22, noise(P, 9, 8, (1, 0.6, 1))) * ss(0.4, 0.1, z) * 0.7
        beak = ss(0.17, 0.12, ax) * ss(7.18, 7.08, y) * ss(0.83, 0.90, z) * ss(6.6, 6.7, y)
        ring = np.exp(-(((r - 0.02 - 0.24) / 0.05) ** 2)) * disc * 0.5
        return val, 0.9 * disc, np.clip(0.55 * rim + bars + ring, 0, 1), beak

    h.paint = paint
    return h


@species
def dragonborn():
    """Heavy scaled muzzle, brow ridges, swept ringed horns, finned ears."""
    h = Head((0.47, 7.36, 0.70), 0.150, 0.72, "slit", hinge=(6.9, 0.35), neck=6.2)
    c = h.clay
    c.ball((0, 7.42, 0.0), (0.74, 0.68, 0.84))
    c.ball((0.40, 7.02, 0.35), (0.34, 0.42, 0.50))
    c.limb((0, 7.32, 0.70), (0, 7.00, 1.66), 0.40, 0.25, 0.22)
    c.limb((0, 6.76, 0.45), (0, 6.66, 1.52), 0.30, 0.175, 0.10)
    c.ball((0.14, 7.10, 1.74), (0.13, 0.11, 0.13), 0.10)
    c.limb((0.34, 7.60, 0.92), (0.62, 7.66, 0.35), 0.10, 0.12, 0.10)
    for i in range(6):
        z = 1.35 - 0.32 * i
        c.ball((0, 7.33 + 0.25 * min(i, 3) - 0.10 * max(i - 3, 0), z), (0.055, 0.12, 0.17), 0.10, turn(-30))
    c.ball((0.52, 6.74, 0.30), (0.10, 0.10, 0.20), 0.08)
    c.limb((0, 6.95, -0.15), (0, 5.2, -0.12), 0.60, 0.70, 0.3)
    h.sockets(1.0, 0.50, 0.45, 14)
    h.slit([(0, 6.86, 1.98), (0.18, 6.84, 1.74), (0.30, 6.83, 1.25), (0.41, 6.88, 0.88)], 0.028)
    c.ball((0.15, 7.14, 1.86), (0.05, 0.035, 0.06), 0.03, cut=True)
    h.ears = [ear((0.74, 7.34, -0.05), (1.42, 7.62, -0.55), 0.24, point=1.6, cup=0.12, depth=0.2, face=(0.5, 0, 1))]
    h.horns = [
        tube([[0.40, 7.88, 0.10], [0.66, 8.38, -0.18], [0.92, 8.52, -0.75], [1.12, 8.30, -1.30]], [0.20, 0.17, 0.12, 0.02], 24, 9, ridge=0.09, ridges=9),
        tube([[0.60, 7.62, -0.25], [0.86, 7.72, -0.62], [0.96, 7.60, -0.95]], [0.09, 0.07, 0.01], 9, 7, ridge=0.06, ridges=4),
    ]
    h.fur = h.fur
    h.tail = ([0.17, 0.145, 0.11, 0.075, 0.02], 5.0, "spines")
    h.limbs, h.feet = "scale", "claw"

    def paint(b):
        P = b["pos"]
        ax, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]
        val, edge = scales(b, 0.105)
        light = ss(6.84, 6.70, y) * ss(-0.3, 0.1, z) + ss(0.36, 0.22, ax) * ss(6.6, 6.4, y) * (z > 0)
        plates = ss(0.3, 0.8, np.sin(y * 26)) * ss(0.36, 0.26, ax) * ss(6.55, 6.4, y) * (z > 0.1)
        val = val + 0.10 * plates
        dark = 0.5 * ss(0.16, 0.05, ax) * ss(7.0, 7.4, y) + 0.45 * blob(P, (0.47, 7.36, 0.8), (0.24, 0.16, 0.3)) + 0.35 * ss(0.15, 0.35, noise(P, 3, 5))
        return val, np.clip(light, 0, 1), np.clip(dark, 0, 1), 0.7 * blob(P, (0.15, 7.14, 1.86), (0.05, 0.04, 0.08))

    h.paint = paint
    return h


@species
def aquatic():
    """A pike's long jaw on a deep head, gill frills, a fin for a crest."""
    h = Head((0.52, 7.44, 0.56), 0.215, 0.95, "fish", hinge=(6.82, 0.25), neck=6.3)
    c = h.clay
    c.ball((0, 7.22, 0.0), (0.76, 0.74, 0.90))
    c.ball((0.40, 6.92, 0.25), (0.42, 0.48, 0.56))
    c.limb((0, 7.22, 0.62), (0, 7.04, 1.72), 0.40, 0.15, 0.25)
    c.limb((0, 6.72, 0.40), (0, 6.90, 1.86), 0.40, 0.13, 0.12)
    c.ball((0.07, 7.08, 1.72), (0.12, 0.07, 0.14), 0.08)
    c.ball((0.48, 7.60, 0.46), (0.20, 0.14, 0.26), 0.12)
    c.limb((0, 6.90, -0.15), (0, 5.2, -0.15), 0.72, 0.80, 0.35)
    h.sockets(0.95, 0.92, 0.92, 0)
    h.slit([(0, 7.00, 1.92), (0.14, 6.985, 1.70), (0.32, 6.90, 1.15), (0.52, 6.78, 0.62)], 0.030)
    for i in range(3):  # gills
        c.limb((0.78 - 0.02 * i, 7.00, 0.02 - 0.15 * i), (0.66, 6.40, 0.12 - 0.15 * i), 0.030, 0.030, 0.05, cut=True)
    h.ears = [ear((0.74, 7.05, -0.25), (1.42, 7.30, -0.78), 0.34, point=0.9, cup=0.05, depth=0.10, face=(0.7, 0, 0.8)), ear((0.70, 6.78, -0.20), (1.30, 6.62, -0.70), 0.26, point=0.9, cup=0.05, depth=0.10, face=(0.7, 0, 0.8))]
    h.fins = [ear((0, 7.80, 0.30), (0, 8.42, -0.95), 0.40, (0, 0.28, 0), point=0.8, cup=0.02, depth=0.08, face=(1, 0, 0))]
    h.horns = [tube([[0.0, 7.62, 0.80], [0.0, 8.13, 1.12], [0.0, 8.10, 1.62], [0.0, 8.04, 1.70], [0.0, 7.95, 1.75]], [0.046, 0.026, 0.018, 0.060, 0.022], 16, 7)]
    h.tail = ([0.17, 0.15, 0.12, 0.08, 0.03], 5.0, "fin")
    h.limbs, h.feet = "scale", "web"

    def paint(b):
        P = b["pos"]
        ax, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]
        val, edge = scales(b, 0.075)
        line = 6.95 + 0.06 * np.sin(z * 6)
        light = ss(line + 0.05, line - 0.12, y) * ss(-0.35, 0.05, z)
        spot = ss(0.18, 0.28, noise(P, 4.5, 7)) * ss(6.85, 7.05, y) + 0.7 * ss(0.4, 0.8, np.sin(z * 9 + 2 * noise(P, 3, 3))) * ss(6.9, 7.2, y)
        return val, light, np.clip(spot, 0, 1) * 0.8, 0 * val

    h.paint = paint
    return h


@species
def mushroom():
    """A small dark face with lamp-like eyes under a wide cap. Our own design."""
    h = Head((0.29, 7.16, 0.60), 0.150, 0.25, "lamp", hinge=(5.0, 5.0), neck=6.2)
    c = h.clay
    c.ball((0, 7.10, 0.0), (0.72, 0.66, 0.68))
    c.limb((0, 6.9, -0.05), (0, 5.2, -0.05), 0.52, 0.66, 0.3)
    h.sockets(0.80, 0.80, 0.80, 0)
    N = 30
    prof = [(0.02, 7.80), (0.60, 7.74), (1.25, 7.62), (1.85, 7.44), (2.02, 7.52), (1.96, 7.74), (1.58, 8.16), (0.98, 8.50), (0.42, 8.64), (0.02, 8.66)]
    P, F, uv = [], [], []
    for i in range(N):
        a = i / N * 2 * np.pi
        wob = 1 + 0.045 * np.sin(3 * a + 0.7) + 0.02 * np.sin(7 * a)
        for r, y in prof:
            P.append([np.sin(a) * r * wob, y + 0.05 * np.sin(2 * a + 1) * r - 0.10 * np.cos(a) * r, np.cos(a) * r * wob - 0.05])
    k = len(prof)
    for i in range(N):
        for j in range(k - 1):
            F.append([i * k + j, i * k + j + 1, ((i + 1) % N) * k + j + 1, ((i + 1) % N) * k + j][::-1])
            uv.append([[i / N, j / (k - 1)], [i / N, (j + 1) / (k - 1)], [(i + 1) / N, (j + 1) / (k - 1)], [(i + 1) / N, j / (k - 1)]][::-1])
    h.cap = (np.array(P), F, uv)
    h.tail = None
    h.limbs, h.feet = "skin", "stub"

    def paint(b):
        val, st = fur(b, (0, 7.0, 0.9), 0.7, depth=0.4)
        return val, 0.5 * ss(6.5, 6.2, b["pos"][..., 1]), 0 * val, 0 * val

    h.paint = paint
    return h


@species
def construct():
    """A stone face somebody carved long ago: seams, chips and moss."""
    h = Head((0.33, 7.28, 0.72), 0.120, 0.2, "lamp", hinge=(6.75, 0.3), neck=6.2)
    c = h.clay
    c.ball((0, 7.42, 0.0), (0.86, 0.90, 0.88), 0.05)
    c.ball((0, 6.98, 0.22), (0.72, 0.62, 0.66), 0.20)
    c.ball((0, 6.50, 0.50), (0.36, 0.20, 0.32), 0.16)
    c.limb((0, 7.50, 0.84), (0, 6.98, 0.92), 0.085, 0.120, 0.12)
    c.limb((0.06, 7.52, 0.86), (0.66, 7.50, 0.62), 0.135, 0.120, 0.04)
    c.ball((0.50, 6.98, 0.62), (0.22, 0.15, 0.20), 0.05, turn(0, 30, 20))
    c.ball((0, 6.42, 0.62), (0.40, 0.15, 0.26), 0.05)
    c.ball((0, 6.72, 0.80), (0.24, 0.05, 0.10), 0.05)
    c.ball((0, 6.60, 0.80), (0.20, 0.05, 0.10), 0.05)
    c.limb((0, 6.9, -0.05), (0, 5.4, -0.05), 0.62, 1.10, 0.10)
    h.sockets(0.80, 0.80, 0.80, 0, k=0.04)
    h.lips = [np.array(p) for p in ((0, 6.66, 0.96), (0.42, 6.68, 0.74), (0.30, 6.55, 0.80))]
    for a, b_ in (((0, 6.66, 0.96), (0.42, 6.68, 0.74)), ((0, 8.4, 0.5), (0, 7.62, 0.95)), ((0.20, 7.72, 0.86), (0.86, 7.95, 0.0)), ((0.9, 7.2, 0.0), (0.30, 6.55, 0.80))):
        c.limb(a, b_, 0.022, 0.022, 0.02, cut=True, both=True)
    rng = np.random.default_rng(6)
    for i in range(34):  # flat strokes of the chisel
        n = rng.normal(size=3)
        n /= np.linalg.norm(n)
        if n[2] > 0.75 and n[1] < 0.35:
            continue
        c.ball(np.array([0, 7.25, 0.05]) + n * [0.84 + 2.5, 0.96 + 2.5, 0.84 + 2.5], 2.53, 0.02, cut=True, both=False)
    for i in range(54):  # vines and leaves over the crown
        a, e = np.radians(rng.uniform(-180, 180)), np.radians(rng.uniform(25, 85))
        n = np.array([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)])
        p = np.array([0, 7.34, 0]) + n * [0.88, 0.94, 0.88]
        d = np.array([n[2], -0.8, -n[0]]) * rng.choice([-1, 1]) * [1, 1, 1]
        d[1] = -0.7
        d /= np.linalg.norm(d)
        h.tuft([p, p + d * 0.18 + n * 0.10, p + d * 0.40 + n * 0.05], 0.115, th=0.02, n=4, cen=p - n)
    h.tail = None
    h.limbs, h.feet = "stone", "stub"

    def paint(b):
        P = b["pos"]
        g = 0.5 * noise(P, 3, 1) + 0.3 * noise(P, 8, 2) + 0.2 * noise(P, 21, 3)
        crack = np.abs(noise(P, 2.6, 4) + 0.3 * noise(P, 7, 5))
        val = 0.50 + 0.10 * b["nr"][..., 1] + 0.5 * (b["open"] - 0.8) + 0.45 * g - 0.22 * ss(0.022, 0.0, crack)
        moss = ss(0.10, 0.30, 0.55 * b["nr"][..., 1] + 0.9 * noise(P, 4, 6)) * ss(6.6, 7.4, P[..., 1])
        return cloth.steps(val, g, 7), moss, 0.7 * ss(0.12, 0.3, noise(P, 5, 9)), 0 * val

    h.paint = paint
    return h


# ----------------------------------------------------------- feet and claws
@species
def pangolin():
    return folk.pangolin(Head)


@species
def frog():
    return folk.frog(Head)


@species
def fox():
    return fox_.fox(Head)


def foot_clay(kind):
    """One foot. x across, z from heel (0) to toe (1), y up from the ground."""
    c = Clay()
    B = lambda p, r, k=0.05, **q: c.ball(p, r, k, both=False, **q)
    L = lambda a, b, ra, rb, k=0.05, **q: c.limb(a, b, ra, rb, k, both=False, **q)
    if kind == "splay":
        folk.splay(c)
    elif kind in ("paw", "claw", "web", "sock"):
        B((0, 0.17, 0.45), (0.20, 0.16, 0.42), 0.1)
        L((0, 0.22, 0.30), (0, 0.62, 0.12), 0.19, 0.17, 0.12)
        for i, x in enumerate((-0.19, -0.065, 0.065, 0.19)):
            z = 0.86 if abs(x) < 0.1 else 0.78
            r = 0.082 if kind != "web" else 0.066
            x *= 1.0 if kind != "web" else 1.25
            B((x, r * 1.1, z), (r, r * 1.05, r * 1.5), 0.04)
            n = {"paw": 0.09, "claw": 0.16, "web": 0.07, "sock": 0.10}[kind]
            L((x, r * 1.05, z + 0.10), (x * 1.04, 0.020, z + 0.10 + n), 0.030, 0.007, 0.012)
        if kind == "web":
            B((0, 0.045, 0.74), (0.24, 0.035, 0.18), 0.04)
    elif kind == "hoof":
        for x in (-0.085, 0.085):
            L((x, 0.06, 0.62), (x * 0.9, 0.30, 0.42), 0.115, 0.085, 0.02)
            B((x, 0.05, 0.70), (0.082, 0.10, 0.15), 0.03)
        L((0, 0.34, 0.38), (0, 0.72, 0.22), 0.135, 0.13, 0.08)
        c.ball((0, -0.12, 0.6), (0.5, 0.12, 0.9), 0.01, both=False, cut=True)
    elif kind == "talon":
        for a in (-32, 0, 32):
            s, k = np.sin(np.radians(a)), np.cos(np.radians(a))
            p = np.array([0, 0.13, 0.40])
            m, t = p + [s * 0.26, -0.035, k * 0.26], p + [s * 0.48, -0.07, k * 0.48]
            L(p, m, 0.085, 0.070, 0.04)
            L(m, t, 0.072, 0.052, 0.02)
            L(t, t + [s * 0.12, -0.045, k * 0.12], 0.036, 0.008, 0.01)
        L((0, 0.12, 0.38), (0, 0.06, 0.10), 0.07, 0.05, 0.04)
        L((0, 0.06, 0.10), (0, 0.015, 0.0), 0.034, 0.008, 0.01)
        L((0, 0.14, 0.38), (0, 0.72, 0.20), 0.095, 0.11, 0.06)
    else:  # stub
        B((0, 0.14, 0.50), (0.24, 0.18, 0.46), 0.1)
        L((0, 0.2, 0.32), (0, 0.66, 0.20), 0.20, 0.20, 0.1)
    c.ball((0, -0.5, 0.5), (3, 0.5, 3), 0.01, both=False, cut=True)
    return c


FEET = {  # colour mask for claws, hooves and scales: (value, second, dark)
    "paw": lambda b: _foot(b, ss(0.93, 0.96, b["pos"][..., 2])),
    "claw": lambda b: _foot(b, ss(0.94, 0.97, b["pos"][..., 2]), True),
    "web": lambda b: _foot(b, ss(0.93, 0.95, b["pos"][..., 2])),
    "hoof": lambda b: _foot(b, ss(0.25, 0.22, b["pos"][..., 1])),
    "talon": lambda b: _foot(b, np.maximum(ss(0.90, 0.92, np.hypot(b["pos"][..., 0], b["pos"][..., 2])), ss(0.10, 0.08, b["pos"][..., 2])), True, 0.8),
    "stub": lambda b: _foot(b, 0 * b["u"]),
    "splay": folk.foot_paint,
    "sock": lambda b: _black(_foot(b, ss(0.93, 0.96, b["pos"][..., 2]))),
}


def _black(foot):
    """A paw in the colour of the coat's markings, its claws blacker still."""
    val, light, claw = foot
    return val * (1 - 0.35 * claw), light, 0 * claw + 1


def _foot(b, claw, scaly=False, second=0.0):
    c = dict(b, pos=b["pos"] * 2.0)
    val, _ = scales(c, 0.13) if scaly else fur(c, (0, 0, 2.4), 1.0)
    val = val * (1 - 0.6 * claw) + claw * 0.6 * (0.42 + 0.3 * ss(0.05, 0.25, b["pos"][..., 1]))
    return val, second * ss(0.55, 0.40, b["pos"][..., 1]), claw


def write(pk, heads, builds, built, moves):
    """Adds every species to the kit being packed, and to `moves` what its face sliders do."""
    import garments as GA
    from bodies import ORDER

    BI, S = pk.BI, pk.S
    FUR, LIGHT, EAR, HORN = 9, 10, 11, 12
    hair = pk.layer("hair")
    # ---------------- shared small parts: ears, fins, horns
    parts = pk.layer("parts")
    img = pk.LAYERS[parts][1]
    H = S // 2
    v, u = np.mgrid[0:H, 0:H].astype("f4") / H
    v = 1 - v
    grain_ = cloth.vn(np.stack([u * 40, v * 9, 0 * u], -1) + 9, 4) - 0.5
    inner = ss(0.03, 0.07, u) * ss(0.47, 0.43, u)
    img[:H, :H] = np.stack([0.52 + 0.30 * grain_ - 0.34 * inner * np.sin(u * 2 * np.pi) * (1.15 - v), 0.72 * inner * ss(0.97, 0.80, v), ss(0.72, 0.95, v + 0.3 * grain_) * (1 - inner)], -1)
    ray = np.abs(np.sin(u * 2 * np.pi * 7))
    img[:H, H:] = np.stack([0.40 + 0.25 * ray + 0.12 * v, ss(0.35, 0.95, v), 0.8 * ss(0.12, 0.0, ray)], -1)
    ring = np.sin(v * 2 * np.pi * 14 + 1.5 * grain_)
    img[H:, :H] = np.stack([0.46 + 0.10 * ring + 0.35 * grain_, ss(0.55, 0.95, v), 0.5 * ss(0.3, 0.9, -ring) * ss(0.8, 0.4, v)], -1)
    line = ss(0.30, 0.14, v)[..., None]  # eyelids: a dark edge below, then the coat in shadow
    img[H:, H:] = np.array([0.38, 0, 0.45]) * (1 - line) + np.array([0.10, 0, 1.0]) * line
    cell = {"ear": (3, 3, H - 6), "fin": (H + 3, 3, H - 6), "horn": (3, H + 3, H - 6)}
    # ---------------- bare limbs in fur, scales, feathers and stone
    for kind in ("fur", "scale", "feather", "stone", "shingle", "wet", "sock"):
        L = pk.layer("limbs_" + kind)
        for name, b in pk.BAKES.items():
            raised, knuckle, _, _ = form.tone(b["pos"], built["woman"][0].J, built["woman"][0].size)
            locks = coats.pelt(b["pos"], built["woman"][0], "feather" if kind == "feather" else "fur") if kind in ("fur", "feather", "sock") else None
            b = dict(b, pos=b["pos"] * 10.0, open=0.80 + np.clip(b["cav"] * 60, -0.35, 0.25))
            fig = built["woman"][0]
            tips = np.concatenate([[fig.J[f"{f}_03_{s}"][1] for f in ("index", "middle", "ring", "pinky", "thumb")] for s in "lr"]) * 10
            d = np.min([np.linalg.norm(b["pos"] - t, axis=-1) for t in tips], 0)
            hand = fig.J["hand_l"][0] * 10
            to_hand = np.abs(b["pos"][..., 0]) - abs(hand[0])
            if kind in ("shingle", "wet"):
                val, light, dark = folk.limbs(kind, b, fig, d)
            elif kind == "sock":
                val, light, dark = fox_.limbs(b, fig, to_hand, locks)
            elif kind in ("fur", "feather"):
                val, st = fur(b, (0, 40, 0), 1.6 if kind == "fur" else 0.8)
                hold = ss(0.9, -0.1, to_hand)  # locks shorten into plain fur over the hand
                val = val * (1 - 0.8 * hold) + 0.8 * hold * locks
                dark = 0.75 * ss(-0.5, 0.6, to_hand + 0.4 * st)
            elif kind == "scale":
                val, _ = scales(b, 0.10)
                dark = 0.5 * ss(0.5, 0.9, np.sin(np.abs(b["pos"][..., 0]) * 4.2 + b["pos"][..., 1] * 4.2))
            else:
                g = noise(b["pos"], 2.2, 1) + 0.5 * noise(b["pos"], 6, 2)
                val = 0.48 + 0.5 * g + 0.6 * (b["open"] - 0.8) - 0.2 * ss(0.03, 0, np.abs(noise(b["pos"], 1.6, 4)))
                dark = 0 * val
            val = val + np.clip(1.3 * (raised - 0.045), -0.11, 0.14) - 0.06 * knuckle
            claw = ss(0.20, 0.13, d) * (kind not in ("stone", "wet"))
            val = val * (1 - 0.35 * claw)
            pk.LAYERS[L][1][b["cell"]] = np.clip(np.stack([val, light if kind in ("shingle", "wet", "sock") else 0 * val, np.maximum(dark, claw)], -1), 0, 1)[b["cell"]]
    # ---------------- feet
    beastly = pk.layer("feet_beast")
    own = pk.layer("folk")
    pk.LAYERS[own][1][:] = folk.paint(S)
    for i, kind in enumerate(FEET):
        c = foot_clay(kind)
        half = 0.95 if kind == "splay" else 0.5
        V, F = c.mesh((-half, -0.03, -0.12), (half, 0.86, 1.2 if half < 0.9 else 1.4), 0.030)
        V, F = pk.simplify(V, F, 620 if half < 0.9 else 1000)
        F = [list(map(int, q)) for q in F]
        uv = pk.unwrap(V, F)
        w = S / 4
        fl, rect = (own, folk.cell(S, "foot")) if kind == "splay" else (beastly, (i % 4 * w + 3, i // 4 * w + 3, w - 6))
        b = cloth.bake(V, F, uv, S, rect)
        b["open"] = 0.8 + np.clip(b["cav"] * 9, -0.3, 0.3)
        pk.LAYERS[fl][1][b["cell"]] = np.clip(np.stack(FEET[kind](b), -1), 0, 1)[b["cell"]]
        P2 = np.concatenate([V * [1, 1, 1], V * [-1, 1, 1]])
        F2 = F + [[a + len(V) for a in q[::-1]] for q in F]
        uv2 = uv + [q[::-1] for q in uv]
        n = len(V)
        W = np.zeros((2 * n, len(pk.BONES)), "f4")
        for k, s in enumerate("lr"):
            t = ss(0.35, 0.6, V[:, 2]) * ss(0.45, 0.25, V[:, 1])
            W[k * n : (k + 1) * n, BI["ball_" + s]], W[k * n : (k + 1) * n, BI["foot_" + s]] = t, 1 - t
        rec = pk.add_piece("feet_" + kind, P2, F2, uv2, W, "body", fl, rect, 4, (1, 0.12), organic=0.7)
        for bn, (fig, _) in built.items():
            sz, J = fig.size, fig.J
            up = J["foot_l"][0][1] > 0.13 * sz  # stands on its toes
            Q = []
            for k, s in enumerate("lr"):
                ball, ank = J["ball_" + s][0], J["foot_" + s][0]
                heel = ball[2] - 0.070 * sz if up else ank[2] - 0.055 * sz
                L_ = (0.205 if up else 0.27) * sz * (1.12 if kind in ("claw", "web") else 1.36 if kind == "splay" else 1)
                g = V * [(0.31 if kind == "splay" else 0.27) * sz * (-1 if s == "r" else 1), 0.21 * sz, L_] + [ball[0], 0, heel]
                # the top closes on the leg, wherever this build carries its ankle
                lean = ss(0.30, 0.70, V[:, 1])[:, None]
                k = np.clip((0.145 * sz - ball[1]) / max(ank[1] - ball[1], 1e-6), 0, 1)
                to = (ball * (1 - k) + ank * k) * [1, 0, 1]
                axis = np.array([ball[0], 0, heel + 0.16 * L_])
                g = g + lean * (to - axis) + lean * (g - axis) * [1, 0, 1] * -0.12
                Q.append(g)
            Q = np.concatenate(Q)
            builds[bn]["pieces"]["feet_" + kind] = pk.shapes(rec, Q, vnormals(Q, tris(F2)))
    # ---------------- heads and tails
    tl = pk.layer("tails")
    for i, (name, make) in enumerate(SPECIES.items()):
        h = make()
        V, F = h.clay.mesh(h.lo, h.hi, 0.022)
        V, F = pk.simplify(V, F, 4900)
        F = [list(map(int, q)) for q in F]
        uv = pk.mend(V, F, pk.unwrap(V, F))
        L = pk.layer("head_" + name)
        rect = (0, 0, S)
        b = cloth.bake(V, F, uv, S, rect)
        b["open"] = h.clay.shade(b["pos"].reshape(-1, 3), b["nr"].reshape(-1, 3)).reshape(S, S).astype("f4")
        coat = pelts.Pelt(name, h, V, F) if name in pelts.COATS else None
        plain = b
        if coat:
            b = coat.paint(b)
        pk.LAYERS[L][1][:] = face_paint(h, b)
        if name not in ("mushroom", "construct"):
            pk.LAYERS[pk.layer("marks_" + name)][1][:] = marks.beast(h, b, S) * b["cell"][..., None]
        if name == "dragonborn":
            pk.LAYERS[pk.layer("marks_dragonborn_more")][1][:] = marks.dragon(h, dict(b, plain=plain), scales) * b["cell"][..., None]
        c = np.array([0, 6.98, 0.10])

        def follow(P):
            W = np.zeros((len(P), len(pk.BONES)), "f4")
            neck = ss(h.neck + 0.15, h.neck - 0.45, P[:, 1])
            jaw = _jaw(h, P) * (1 - neck)
            W[:, BI["neck_01"]], W[:, BI["jaw"]] = neck, jaw
            W[:, BI["head"]] = 1 - neck - jaw
            return W

        W = follow(V)
        jaw = W[:, BI["jaw"]]
        soft = 0.0

        def facing(P, T_, id_):
            """Normals; those of a coat stay as soft as the skin it grows on."""
            n_ = vnormals(P, T_) + (soft if id_ == "pelt" else 0)
            return n_ / np.maximum(np.linalg.norm(n_, axis=1, keepdims=True), 1e-9)

        pcs = {}

        def piece(id_, P, F_, uv_, W_, lay, rect_, slot, lods, **kw):
            rec_ = pk.add_piece(f"{name}_{id_}", P, F_, uv_, W_, "head", lay, rect_, slot, lods, **kw)
            pcs[f"{name}_{id_}"] = (rec_, P, tris(F_))

        piece("head", V, F, uv, W, L, rect, 4, (1, 0.065), organic=1.0)

        def furred(items):
            """The ears with hair in them, for the finest level only."""
            out = []
            for leaf in items:
                P_, F_, uv_ = pelts.ear_hair(leaf)
                out.append((np.concatenate([leaf[0], P_]), leaf[1], leaf[2], [[a + len(leaf[0]) for a in q] for q in F_], uv_))
            return out

        def pair(items, bones):
            P_, F_, uv_, W_, n, more = [], [], [], [], 0, ([], [])
            for P, Fq, u_, *hair_ in items:
                sides = (1, -1) if np.abs(P[:, 0]).mean() > 0.12 else (1,)
                for s in sides:
                    P_.append(P * [s, 1, 1])
                    F_ += [[a + n for a in (q if s > 0 else q[::-1])] for q in Fq]
                    uv_ += [(q if s > 0 else q[::-1]) for q in u_]
                    if hair_:
                        more[0].extend([a + n for a in (q if s > 0 else q[::-1])] for q in hair_[0])
                        more[1].extend((q if s > 0 else q[::-1]) for q in hair_[1])
                    w = np.zeros((len(P), len(pk.BONES)), "f4")
                    w[:, BI[bones[0] if s > 0 else bones[1]]] = 1
                    W_.append(w)
                    n += len(P)
            return np.concatenate(P_), F_, uv_, np.concatenate(W_), more

        if h.ears:
            finny = name in ("aquatic", "dragonborn")
            *ears_, more = pair(h.ears if finny else furred(h.ears), ("ear_l", "ear_r"))
            piece("ears", *ears_, parts, cell["fin" if finny else "ear"], EAR, (1, 0.25), two=1, organic=0.95, fine=(ears_[1] + more[0], ears_[2] + more[1]) if more[0] else None)
            pcs[f"{name}_ears"] = (*pcs[f"{name}_ears"][:2], tris(ears_[1] + more[0]))
        if getattr(h, "fins", None):
            piece("fins", *pair(h.fins, ("head", "head"))[:4], parts, cell["fin"], EAR, (1, 0.25), two=1, organic=0.95)
        if h.horns:
            piece("horns", *pair(h.horns, ("head", "head"))[:4], parts, cell["horn"], EAR if name == "aquatic" else HORN, (1, 0.14))
        if hasattr(h, "cap"):
            CL = pk.layer("cap")
            pk.LAYERS[CL][1][:] = _cap(S)
            P, Fq, u_ = h.cap
            piece("cap", P, Fq, u_, pk.one(len(P), head=1), CL, (0, 0, S), HORN, (1, 0.3), organic=1.0)
        if coat:
            d = coat.blades(V, F, uv, plain["pos"])
            jaw_ = _jaw(h, d["P"]) * (1 - ss(h.neck + 0.15, h.neck - 0.45, d["P"][:, 1]))
            piece("pelt", d["P"], d["F"], d["uv"], follow(d["P"]), L, rect, 4, (), organic=1.0, fine=(d["F"], d["uv"]), ao=d["ao"], n=d["N"])
            soft = d["N"] - vnormals(d["P"], tris(d["F"]))
        if hasattr(h, "mane"):
            P, Fq, u_ = h.mane
            low_ = ss(5.95, 5.30, P[:, 1])
            k = ss(h.neck + 0.45, h.neck - 0.25, P[:, 1])
            piece("mane", P, Fq, u_, pk.one(len(P), neck_01=0.8 * k - 0.45 * low_, spine_03=0.45 * low_, head=1 - 0.8 * k), own, folk.cell(S, "scale"), FUR, (1, 0.4), organic=0.85)
        again = []  # the animal once more, its locks as bundles
        for id_, H_, slot in (("fur", h.fur, FUR), ("light", h.light, LIGHT)):
            if H_.n:
                again = again or [hairs.fine(make)]
                d, bundles = hairs.twice(lambda: (getattr(again[0], id_) if hairs.FINE else H_).done())
                P = d["P"]
                k = ss(h.neck + 0.45, h.neck - 0.25, P[:, 1])
                Wf = np.zeros((len(P), len(pk.BONES)), "f4")
                Wf[:, BI["neck_01"]], Wf[:, BI["head"]] = 0.8 * k, 1 - 0.8 * k
                piece(id_, P, d["F"], d["uv"], Wf, hair, (0, 0, S), slot, (1, 0.045), organic=0.85, fine=(*bundles, pk.most(bundles[0], 11000 if id_ == "fur" else 5500)), ao=d["ao"])
                pcs[f"{name}_{id_}"] = (*pcs[f"{name}_{id_}"][:2], tris(d["all"]))
        if name in skulls.NOSES:
            s_ = skulls.beast(name, h)
            rec_, Vs, Ts = skulls.piece(pk, name + "_skull", s_, h.lo, h.hi, lambda Q: _jaw(h, Q) * (Q[:, 1] < 7.05), (V, tris(F)))
            pcs[name + "_skull"] = (rec_, Vs, Ts)
        # eyelids: half shells that wait above the eye
        eye, lid = {}, []
        for s, k in (("l", 1), ("r", -1)):
            e = h.eye * [k, 1, 1]
            eye[s] = [*pk.game(e - c).tolist(), h.r, h.turn * k]
            lid.append((_lid(e, h.r * 1.05, h.turn * k), _rim(h, k)))
        if h.kind != "lamp":
            P_, F_, uv_, Wl, n = [], [], [], [], 0
            for s, two in zip("lr", lid):
                for (P, Fq, u_), w in zip(two, ({"lid_" + s: 1}, {"head": 1})):
                    P_.append(P)
                    F_ += [[a + n for a in q] for q in Fq]
                    uv_ += u_
                    Wl.append(pk.one(len(P), **w))
                    n += len(P)
            piece("lids", np.concatenate(P_), F_, uv_, np.concatenate(Wl), parts, (H + 3, H + 3, H - 6), 4, (1,), organic=1.0)
        kind = {"round_big": "beast", "fish": "beast"}.get(h.kind, h.kind)
        rec = dict(kin=name, eye=eye, eye_kind=kind, pieces=pcs, limbs=h.limbs, feet=h.feet, scale=SIZES.get(name, 1.34), lid_turn=_rest(h)[1], lid_rest=_rest(h)[0], jaw_turn=0.11, ear_turn=0.35, tail="",
                   pivots={"jaw": pk.game(np.array([0, *h.hinge]) - c).tolist(), "lid_l": eye["l"][:3], "lid_r": eye["r"][:3]})
        if h.ears:
            root = h.ears[0][0][:12].mean(0)
            rec["pivots"]["ear_l"], rec["pivots"]["ear_r"] = pk.game(root - c).tolist(), pk.game(root * [-1, 1, 1] - c).tolist()
        # ------------ tail, in units of a figure of size 1, from the base of the spine
        if h.tail and h.tail[2] == "shingles":  # heavy enough to lie on the ground, along a line of its own
            w = S / 4
            rc = (i % 4 * w + 3, i // 4 * w + 3, w - 6)
            at_ = slice(int(i // 4 * w), int((i // 4 + 1) * w)), slice(int(i % 4 * w), int((i % 4 + 1) * w))
            pk.LAYERS[tl][1][at_] = [0.36, 0.25, 0.45]
            core, over_ = folk.tail()
            tp = {}
            for id_, (P, Fq, u_), lay, rect_, slot, lods in (("tail", core, tl, rc, 4, (1, 0.3)), ("tail_scales", over_, own, folk.cell(S, "scale"), FUR, (1, 0.4))):
                t = np.clip(folk.along_tail(P), 0, 4.999)
                j, f = t.astype(int), t % 1
                W_ = np.zeros((len(P), len(pk.BONES)), "f4")
                half = 0.5 * np.clip(1 - 2 * f, 0, 1)
                W_[np.arange(len(P)), BI["tail_01"] + j] = 1 - half
                W_[np.arange(len(P)), np.where(j == 0, BI["pelvis"], BI["tail_01"] + j - 1)] += half
                rec_ = pk.add_piece(f"{name}_{id_}", P, Fq, u_, W_, "tail", lay, rect_, slot, lods, organic=0.85)
                tp[f"{name}_{id_}"] = pk.shapes(rec_, P, vnormals(P, tris(Fq)))
            rec["tail_pieces"] = tp
            rec["tail_line"] = [pk.game(p).tolist() for p in folk.LINE]
            rec["tail_thick"] = folk.THICK
        elif h.tail:
            radii, bones, style = h.tail
            P, Fq, u_ = tube([np.array([0, -0.05, -0.12]) * t for t in np.linspace(-0.35, bones, 7)], np.array([0.75 * radii[0], *radii]) * 0.55, 16, 9, up=(1, 0, 0))
            base = lambda t: np.array([0, -0.05, -0.12]) * t
            r_at = lambda t: np.interp(t, np.linspace(0, bones, 5), radii) * 0.55

            def tuft_():
                K = Hair(0.1)
                for t in np.arange(0.5 if style == "bushy" else bones * 0.80, bones + 0.1, 0.50 if style == "bushy" else 0.16):
                    for q in range(8 if style == "bushy" else 7):
                        a = q / (8 if style == "bushy" else 7) * 2 * np.pi + t * 2.3 + 0.5 * np.sin(q * 5.1 + t * 9)
                        o = np.array([np.cos(a), np.sin(a) * 0.92, np.sin(a) * -0.38])
                        K.lock([base(t) + o * r_at(t) * 0.75, base(t + 0.55) + o * r_at(t) * 1.30, base(t + 1.25) + o * r_at(t) * 0.8], 0.043 if style == "bushy" else 0.030, n=4, seg=4, tip=0.05, cen=base(t) - o)
                return K.done()

            extra = []
            if style == "fin":
                extra = [ear(base(3.2) * 1, base(5.9) + [0, 0.10, 0], 0.125, point=0.6, cup=0.02, depth=0.08, face=(1, 0, 0)), ear(base(0.6) + [0, 0.05, 0], base(3.4) + [0, 0.13, -0.02], 0.05, point=0.8, cup=0.02, depth=0.1, face=(1, 0, 0))]
            if style == "spines":
                extra = [ear(base(t) + [0, r_at(t) * 0.7, 0], base(t + 0.45) + [0, r_at(t) + 0.055 * (1 - t / 6), 0], 0.030, point=1.4, cup=0.02, depth=0.3, face=(1, 0, 0), n=4, m=6) for t in np.arange(0.3, 4.6, 0.5)]
            if style == "fan":
                extra = [ear([0.012 * q, -0.01, -0.03], [0.055 * q, -0.17 + 0.01 * abs(q), -0.33 + 0.012 * abs(q)], 0.040, point=0.3, cup=0.02, depth=0.1, face=(0, 1, -0.4), n=5, m=6) for q in range(-3, 4)]
            w = S / 4
            rc = (i % 4 * w + 3, i // 4 * w + 3, w - 6)
            pk.LAYERS[tl][1][int(i // 4 * w) : int((i // 4 + 1) * w), int(i % 4 * w) : int((i % 4 + 1) * w)] = _tail(int(w), name, style)
            tp = {}

            def tail_piece(id_, P, F_, uv_, lay, rect_, slot, lods, **kw):
                t = np.clip((P @ np.array([0, -0.05, -0.12])) / 0.0169, 0, 4.999)
                W_ = np.zeros((len(P), len(pk.BONES)), "f4")
                j = t.astype(int)
                f = t - j
                W_[np.arange(len(P)), [BI["tail_01"] + q for q in j]] = 1 - 0.5 * np.clip(1 - 2 * f, 0, 1)
                up_ = np.maximum(j - 1, -1)
                W_[np.arange(len(P)), [BI["pelvis"] if q < 0 else BI["tail_01"] + q for q in up_]] += 0.5 * np.clip(1 - 2 * f, 0, 1)
                rec_ = pk.add_piece(f"{name}_{id_}", P, F_, uv_, W_, "tail", lay, rect_, slot, lods, **kw)
                tp[f"{name}_{id_}"] = pk.shapes(rec_, P, vnormals(P, tris(F_)))

            if style != "fan":
                tail_piece("tail", P, Fq, u_, tl, rc, 4, (1, 0.25), organic=1.0)
            tufts = {"bushy": [("tail_fur", FUR, tuft_)], "tassel": [("tail_fur", FUR, tuft_)],
                     "brush": [(n_, slot_, lambda tip=tip: fox_.brush(base, r_at, Hair, tip)) for n_, slot_, tip in (("tail_fur", FUR, False), ("tail_tip", LIGHT, True))]}
            for id_, slot, make_ in tufts.get(style, ()):
                d, bundles = hairs.twice(make_)
                tail_piece(id_, d["P"], d["F"], d["uv"], hair, (0, 0, S), slot, (1, 0.05), organic=0.85, fine=(*bundles, pk.most(bundles[0], 5000)), ao=d["ao"])
                tp[f"{name}_{id_}"] = pk.shapes(pk.PIECES[f"{name}_{id_}"], d["P"], vnormals(d["P"], tris(d["all"])))
            if extra:
                n, P_, F_, uv_ = 0, [], [], []
                for q in extra:
                    P_.append(q[0])
                    F_ += [[a + n for a in f] for f in q[1]]
                    uv_ += q[2]
                    n += len(q[0])
                tail_piece("tail_fin", np.concatenate(P_), F_, uv_, parts, cell["ear" if style == "fan" else "fin"], EAR, (1, 0.25), two=1, organic=0.95)
            rec["tail_pieces"] = tp
        moves[name] = shapes.beast_shapes(pk, name, h, V, pcs)
        for suffix, (wide, tall, muzzle, crown) in KIN.items():
            top = np.array([0, 7.7, 0.0])

            def warp(P, id_=""):
                Q = (P - c) * [wide, tall, 1.0] + c
                Q[:, 2] += (muzzle - 1) * np.maximum(0, P[:, 2] - h.eye[2] * 0.9)
                if id_ in ("ears", "horns", "fins", "cap") and h.hinge[0] > 5.5:
                    root = np.array([h.ears[0][0][:12].mean(0) if id_ == "ears" else top])[0] if h.ears or id_ != "ears" else top
                    k = np.where(P[:, :1] < 0, -1, 1) if id_ == "ears" else 0
                    o = np.concatenate([root[0] * k + np.zeros((len(P), 1)), np.full((len(P), 1), root[1]), np.full((len(P), 1), root[2])], 1)
                    Q += (P - o) * (crown - 1)
                if id_ == "fur" and h.tufted:  # what grows on the tip of an ear goes with the ear
                    o = h.ears[0][0][:12].mean(0) * np.where(P[:, :1] < 0, [[-1, 1, 1]], [[1, 1, 1]])
                    Q += (P - o) * (crown - 1) * (P[:, 1:2] > h.tufted)
                return Q

            mine = dict(rec, pivots=dict(rec["pivots"]), eye={}, pieces={})
            for key, (rec_, P, T_) in pcs.items():
                Q = warp(P, key[len(name) + 1 :])
                if key.endswith("lids"):  # lids keep their curve and travel with the eye
                    n = len(P) // 2
                    Q = np.concatenate([P[:n] + warp(h.eye[None])[0] - h.eye, P[n:] + (warp(h.eye[None])[0] - h.eye) * [-1, 1, 1]])
                mine["pieces"][key] = pk.shapes(rec_, Q - c, facing(Q, T_, key[len(name) + 1 :]))
            for s, k in (("l", 1), ("r", -1)):
                e = pk.game(warp(h.eye[None])[0] * [k, 1, 1] - c).tolist()
                mine["eye"][s] = [*e, *rec["eye"][s][3:]]
                mine["pivots"]["lid_" + s] = e
            mine["under"] = {}
            for on, wrap, worn in [(on, *w) for on in WEARERS.get(name, ()) for w in (("collar", ("collar",)), ("scarf", ("scarf", "shawl")))]:
                room = _collar(built, builds, on.split(), rec["scale"], worn)
                under = mine["under"][on + " " + wrap] = {}
                for id_ in ("head", "pelt", "fur", "light", "mane"):
                    if f"{name}_{id_}" in pcs:
                        rec_, P, T_ = pcs[f"{name}_{id_}"]
                        Q = warp(P, id_) - c
                        In = _tuck(Q, room, dict(head=jaw, pelt=jaw_)[id_]) if id_ in ("head", "pelt") else _over(Q, np.asarray(T_), room)
                        if np.abs(In - Q).max() > 0.01:
                            under[f"{name}_{id_}"] = pk.shapes(rec_, In, facing(In, T_, id_))
            heads[name + suffix] = mine


# How big a head sits on its build, against a human's
SIZES = {"mushroom": 1.16, "construct": 1.48, "bear": 1.46, "highland": 1.36, "deer": 1.28, "ram": 1.30, "strixis": 1.36, "wolf": 1.36, "pangolin": 1.46, "frog": 1.50, "fox": 1.36}
# Whose bodies carry each head: collars fit the neck on those (alike in one string)
WEARERS = dict(lynx=["lithe lean"], wolf=["lithe lean"], otter=["sleek"], bear=["bear"], deer=["graceful"], highland=["ox"], ram=["graceful", "ox"], strixis=["plumed"], dragonborn=["scaled"], aquatic=["finned"], pangolin=["shingled shingled_man"], frog=["leaper leaper_man"], fox=["lithe lean"])
# Members of one species do not share a face: (width, height, muzzle, ears and horns)
KIN = {"": (1, 1, 1, 1), "_b": (0.93, 1.02, 1.13, 0.86), "_c": (1.07, 0.97, 0.88, 1.14)}


def face_paint(h, b):
    """The painted head: the species' own coat, then mouth, rims of the eyes and nose."""
    val, light, dark, nose = h.paint(b)
    if "tuft" in b:  # the nose is bare
        nose = h.paint(dict(b, pos=b["true"]))[3]
    nose = ss(0.22, 0.50, nose)
    P = b.get("true", b["pos"])
    # the throat takes the colour of the coat where it meets the shoulders
    base = 1 if getattr(h, "limbs", "") in ("shingle", "wet") else ss(5.95, 6.45, P[..., 1])  # those two are pale to the belly
    light, dark = light * base, dark * base
    # the inside of the mouth and the rims of the eyes go dark
    deep = ss(0.42, 0.22, b["open"])
    val, light, dark = _mouth(h, P.reshape(-1, 3), val, light, dark)
    d_eye = np.linalg.norm(np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1) - h.eye, axis=-1)
    rim = ss(h.r + 0.050, h.r + 0.018, d_eye) * (h.almond is not None)
    val = val * (1 - 0.65 * deep) * (1 - 0.55 * rim)
    dark = np.clip(np.maximum(np.maximum(dark, nose), 0.62 * rim), 0, 1)
    val = val * (1 - nose) + nose * (0.05 + 0.20 * ss(0.45, 0.95, b["nr"][..., 1]))
    return np.clip(np.stack([val, light * (1 - nose), dark], -1), 0, 1)


def _mouth(h, P, val, light, dark):
    """Dark inside the cut of the mouth, which only shows when the jaw drops."""
    rows = h.clay.rows()
    d = np.full(len(P), 9.0)
    A = np.abs(P[:, 0])
    for r in rows[(rows[:, 0] == 1) & (rows[:, 1] == 1)]:
        a, b = r[4:7], r[7:10]
        t = np.clip(((A - a[0]) * (b - a)[0] + (P[:, 1:] - a[1:]) @ (b - a)[1:]) / ((b - a) @ (b - a)), 0, 1)
        d = np.minimum(d, np.sqrt((A - a[0] - t * (b - a)[0]) ** 2 + ((P[:, 1:] - a[1:] - t[:, None] * (b - a)[1:]) ** 2).sum(1)) - r[10])
    m = ss(0.022, 0.008, d).reshape(val.shape)
    return val * (1 - m) + 0.10 * m, light * (1 - m), np.maximum(dark, m)


def _jaw(h, V):
    """Everything under the line of the mouth and in front of the hinge."""
    if h.hinge[0] < 5.5:
        return np.zeros(len(V))
    d = np.array(h.hinge)
    y, z = V[:, 1], V[:, 2]
    # the mouth climbs from the chin to the hinge
    pts = np.array(h.lips) if h.lips else np.array([[0, 6.8, 1.2]])
    pts = pts[pts[:, 1] < d[0] + 0.15]
    o = np.argsort(pts[:, 2])
    my = np.interp(z, pts[o][:, 2], pts[o][:, 1], left=d[0])
    return ss(0.012, -0.012, y - my) * ss(d[1] - 0.10, d[1] + 0.30, z) * ss(5.9, 6.2, y)


def _lid(e, r, turn_, nu=9, nv=5):
    """The upper lid: a shell that turns down over the eye. Its low edge is dark."""
    P, F = [], []
    ct, st = np.cos(turn_), np.sin(turn_)
    for i in range(nu):
        for j in range(nv):
            a, b = np.radians(-88 + 176 * i / (nu - 1)), np.radians(38 + 92 * j / (nv - 1))
            d = np.array([np.sin(a), np.cos(a) * np.sin(b), np.cos(a) * np.cos(b)])
            P.append(e + r * np.array([d[0] * ct + d[2] * st, d[1], -d[0] * st + d[2] * ct]))
    for i in range(nu - 1):
        for j in range(nv - 1):
            F.append([i * nv + j, (i + 1) * nv + j, (i + 1) * nv + j + 1, i * nv + j + 1])
    P = np.array(P)
    q = tris(F)
    n = np.cross(P[q[:, 1]] - P[q[:, 0]], P[q[:, 2]] - P[q[:, 0]])
    if (n * (P[q].mean(1) - e)).sum() < 0:
        F = [a[::-1] for a in F]
    return P, F, [[[0.5, a % nv / (nv - 1)] for a in q] for q in F]


def _collar(built, builds, names, scale, worn, m=36):
    """What one of the garments in `worn` leaves of the space round the neck, in a
    head's units and from its root: for each direction how wide its opening is, how
    high its roll stands, and how high its cloth lies at each distance outward."""
    wide, top, out = np.full(m, 9.0), np.full(m, -9.0), np.linspace(0, 4, 41)
    lies = np.full((m, len(out)), -9.0)
    for bn in names:
        fig, pcs = built[bn]
        root, size = fig.J["head"][0], builds[bn]["head_scale"] * scale
        z0 = (fig.J["neck_01"][0] - root)[2] / size
        for id_ in worn:
            P = (pcs[id_]["P"] - root) / size
            r, a = np.hypot(P[:, 0], P[:, 2] - z0), np.arctan2(P[:, 0], P[:, 2] - z0)
            for i in range(m):
                near = np.abs((a - (i / m * 2 - 1) * np.pi + np.pi) % (2 * np.pi) - np.pi) < 0.2
                wide[i] = min(wide[i], r[near].min())
                top[i] = max(top[i], P[near & (r < r[near].min() + 0.25), 1].max())
                for j, x in enumerate(out):
                    lies[i, j] = max(lies[i, j], P[near & (r > x - 0.05), 1].max(initial=-9.0))
    return wide - 0.05, top, z0, out, lies


def _tuck(P, room, stays):
    """The neck drawn in under what is worn round it; `stays` marks the jaw."""
    wide, top, z0 = room[:3]
    r, a = np.hypot(P[:, 0], P[:, 2] - z0), np.arctan2(P[:, 0], P[:, 2] - z0)
    at = np.linspace(-np.pi, np.pi, len(wide), endpoint=False)
    w, t = np.interp(a, at, wide, period=2 * np.pi), np.interp(a, at, top, period=2 * np.pi)
    s = 1 - ss(t + 0.14, t - 0.03, P[:, 1]) * (1 - stays) * np.clip(1 - w / np.maximum(r, 1e-6), 0, 1)
    return np.stack([P[:, 0] * s, P[:, 1], z0 + (P[:, 2] - z0) * s], 1)


def _over(P, T, room):
    """Fur that grows above a collar falls over it; what grows below goes inside."""
    wide, top, z0, out, lies = room
    m = len(wide)
    _, lock = connected_components(coo_matrix((np.ones(3 * len(T)), (T.ravel(), np.roll(T, -1, 1).ravel())), (len(P),) * 2), directed=False)
    r, a = np.hypot(P[:, 0], P[:, 2] - z0), np.arctan2(P[:, 0], P[:, 2] - z0)
    i = (a / (2 * np.pi) + 0.5) * m
    root = np.full(lock.max() + 1, -9.0)
    np.maximum.at(root, lock, P[:, 1] - top[np.round(i).astype(int) % m])
    cloth_ = lambda x: map_coordinates(lies, [i, x / out[1]], order=1, mode="grid-wrap")
    up = np.zeros(len(P))
    for _ in range(40):  # out and up together, until it lies on the cloth
        up += 0.03 * (P[:, 1] + up < cloth_(np.minimum(r + up, out[-2])) + 0.05)
    near = cKDTree(P).query_pairs(0.22, output_type="ndarray")
    near = near[lock[near[:, 0]] == lock[near[:, 1]]]
    near = np.concatenate([near, near[:, ::-1]])
    for _ in range(2):  # a lock moves as one all round, or it would turn inside out
        most = up.copy()
        np.maximum.at(most, near[:, 0], up[near[:, 1]])
        up = (most + np.bincount(near[:, 0], most[near[:, 1]], len(P))) / (1 + np.bincount(near[:, 0], minlength=len(P)))
    s = (r + up) / np.maximum(r, 1e-6)
    Q = np.stack([P[:, 0] * s, P[:, 1] + up, z0 + (P[:, 2] - z0) * s], 1)
    inside = root[lock] < 0.05
    Q[inside] = _tuck(P, (wide - 0.1, top, z0), 0)[inside]
    return Q


def _rest(h):
    """How far the upper lid is down on an open eye, where a sliver of it shows,
    and how far it turns to shut, where its dark edge meets the lower one."""
    turn_ = np.radians(38 + 2) + np.arctan(h.almond[2]) + 0.3 * abs(h.almond[3])
    return float(max(0.0, np.radians(38 + 4) - np.arctan(h.almond[1])) / turn_), float(turn_)


def _rim(h, side, m=16):
    """The edge both lids share: an almond round the eye, sunk into the skin outside."""
    wide, up, down, tilt = h.almond
    e, t = h.eye * [side, 1, 1], h.turn * side
    out, X = np.array([np.sin(t), 0, np.cos(t)]), np.array([np.cos(t), 0, -np.sin(t)]) * side
    pointed = 0.55 * ss(0.85, 0.65, (up + down) / 2 / wide)
    P = []
    for grow, far in ((1.0, 1.075), (1.03, 1.13), (1.14, 1.15), (1.30, 1.12)):
        for i in range(m):
            a = i / m * 2 * np.pi
            x, y = np.cos(a), np.sin(a)
            y = (up if y > 0 else down) * np.sign(y) * abs(y) ** (1 + pointed) + (grow - 1) * 0.55 * y
            x = wide * x * (1.10 if x < 0 else 1.0) - 0.0 + (grow - 1) * 0.55 * x
            y -= pointed * 0.35 * ss(0.70, 1.1, -x / wide)  # the corner by the nose runs down
            x, y = x * np.cos(tilt) - y * np.sin(tilt), x * np.sin(tilt) + y * np.cos(tilt)
            d = out + X * x + np.array([0, 1, 0]) * y
            P.append(e + d / np.linalg.norm(d) * h.r * far)
    P = np.array(P)
    Q = P[3 * m :].copy()
    for _ in range(4):  # the outer edge lies just under the skin
        Q -= h.clay.normal(Q) * (h.clay.at(Q)[:, None] + 0.012)
    P[3 * m :] = Q
    P[2 * m : 3 * m] = 0.5 * P[2 * m : 3 * m] + 0.5 * (0.5 * (P[m : 2 * m] + Q) + h.clay.normal(Q) * 0.012)
    F = [[r * m + i, r * m + (i + 1) % m, (r + 1) * m + (i + 1) % m, (r + 1) * m + i] for r in range(3) for i in range(m)]
    q = tris(F)
    n = np.cross(P[q[:, 1]] - P[q[:, 0]], P[q[:, 2]] - P[q[:, 0]])
    if (n @ out).sum() < 0:
        F = [a[::-1] for a in F]
    return P, F, [[[0.5, (0.0, 0.04, 0.10, 0.20)[a // m]] for a in q] for q in F]


def _tail(w, name, style):
    v, u = np.mgrid[0:w, 0:w].astype("f4") / w
    v = 1 - v
    a = u * 2 * np.pi
    under = ss(0.2, 0.8, -np.cos(a))
    g = cloth.vn(np.stack([u * 34, v * 12, 0 * u], -1) + 3, 7) - 0.5
    val, light, dark = 0.50 + 0.38 * g, 0.7 * under, 0 * u
    if style == "tip":
        dark = np.maximum(ss(0.62, 0.70, v + 0.1 * g), 0.8 * ss(0.5, 0.8, np.sin(v * 20)) * (v < 0.6))
    elif style == "plain" and name == "otter":
        dark = 0.6 * ss(0.4, 1.0, v)
    elif style == "brush":  # white at its end
        light = np.maximum(0.5 * under, ss(0.60, 0.68, v + 0.12 * g))
    elif style in ("fin", "spines"):
        c = np.abs(((u * 10 + 0.5 * (np.floor(v * 30) % 2)) % 1) - 0.5)
        val = 0.46 + 0.12 * g + 0.22 * (0.5 - np.abs((v * 30) % 1 - 0.5)) - 0.15 * ss(0.40, 0.5, c)
        dark = 0.7 * ss(0.4, 0.8, np.sin(v * 26)) * (1 - under)
    return np.clip(np.stack([val, light, dark], -1), 0, 1)


def _cap(S):
    """Gills below, a speckled crown above. v runs from under the middle to the top."""
    v, u = np.mgrid[0:S, 0:S].astype("f4") / S
    v = 1 - v
    a = u * 2 * np.pi
    g = cloth.vn(np.stack([np.cos(a) * 6, np.sin(a) * 6, v * 8], -1).astype("f4") + 20, 3) - 0.5
    gill = ss(0.455, 0.42, v)
    val = 0.50 + 0.30 * g - 0.12 * ss(0.9, 0.55, v) * ss(0.4, 0.5, v)
    val = np.where(gill > 0.5, 0.42 + 0.22 * np.abs(np.sin(u * np.pi * 90)) + 0.12 * v, val)
    rng = np.random.default_rng(4)
    spots = np.zeros_like(u)
    for _ in range(46):
        cu, cv = rng.uniform(0, 1), rng.uniform(0.54, 0.97)
        r = rng.uniform(0.018, 0.042)
        k = 1.0 - 0.80 * (cv - 0.5) / 0.5  # the crown narrows, so spots stretch
        du = np.abs((u - cu + 0.5) % 1 - 0.5) * k * 2.2
        spots = np.maximum(spots, ss(1.1, 0.85, np.hypot(du, (v - cv)) / r + 0.8 * g))
    val = val + 0.10 * spots
    return np.clip(np.stack([val, spots * (1 - gill), gill], -1), 0, 1)
