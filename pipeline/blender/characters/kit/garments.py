"""Clothes and limbs for every build.

A piece keeps the same vertices, faces and UVs on every build; only positions
change. Pieces cut from MakeHuman's body stocking (helper-tights) follow the
figure; skirts, cloaks and collars are grids dropped onto it. Metres, y up, the
figure faces +z.
"""
import functools

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from scipy.sparse import coo_matrix

import folds
from bodies import ORDER, SKIN, shape
from heads import G, joint, ss, v
from rast import tris, vnormals

BI = {b: i for i, b in enumerate(ORDER)}
TIGHTS, BODY = G["helper-tights"], G["body"]
_el, _ha = joint(v, "l-elbow"), joint(v, "l-hand")
# how far along the forearm a point of the base mesh lies: 0 elbow, 1 wrist
FORE = ((np.abs(v[:, :1]) * [1, 0, 0] + v * [0, 1, 1]) - _el) @ (_ha - _el) / ((_ha - _el) @ (_ha - _el))
_sh = joint(v, "l-shoulder")
UPPER = ((np.abs(v[:, :1]) * [1, 0, 0] + v * [0, 1, 1]) - _sh) @ (_el - _sh) / ((_el - _sh) @ (_el - _sh))
ARMY = np.abs(v[:, 0]) > 1.9


def cut(faces, keep):
    """Faces of the base mesh whose centre passes `keep(centre, face)`."""
    fs = [q for q in faces if keep(v[q].mean(0), q)]
    ids = np.unique(np.concatenate(fs))
    m = -np.ones(len(v), int)
    m[ids] = np.arange(len(ids))
    return ids, [m[q].tolist() for q in fs]


def smoother(n, F):
    E = np.unique(np.sort(np.array([[a, b] for q in F for a, b in zip(q, q[1:] + q[:1])]), 1), axis=0)
    A = coo_matrix((np.ones(2 * len(E)), (np.r_[E[:, 0], E[:, 1]], np.r_[E[:, 1], E[:, 0]])), shape=(n, n)).tocsr()
    d = np.asarray(A.sum(1)).ravel()[:, None]
    return lambda P, k: P if k == 0 else smoother_step(A, d, P, k)


def smoother_step(A, d, P, k):
    for _ in range(k):
        P = 0.5 * P + 0.5 * (A @ P) / d
    return P


def grid_faces(nu, nv, closed):
    F, uv = [], []
    M = nu if closed else nu - 1
    for i in range(M):
        for j in range(nv - 1):
            i2 = (i + 1) % nu
            F.append([i * nv + j, i2 * nv + j, i2 * nv + j + 1, i * nv + j + 1])
            uv.append([[i / M, j / (nv - 1)], [(i + 1) / M, j / (nv - 1)], [(i + 1) / M, (j + 1) / (nv - 1)], [i / M, (j + 1) / (nv - 1)]])
    return F, uv


class Figure:
    """One build with what tailoring needs: surface, landmarks, ray casts."""

    def __init__(o, name):
        o.name = name
        o.U, o.J = shape(name)
        o.size = o.U[np.unique(np.concatenate([np.array(q) for q in BODY]))][:, 1].max() / 1.7
        o.tree = BVHTree.FromPolygons([Vector(p) for p in o.U], [list(q) for q in TIGHTS])
        trunk = [list(q) for q in TIGHTS if not (ARMY[q].mean() > 0.5 and UPPER[q].mean() > 0.12)]
        o.trunk = BVHTree.FromPolygons([Vector(p) for p in o.U], trunk)
        h = lambda b: o.J[b][0]
        o.neck, o.chest, o.waist, o.hip = h("neck_01"), h("spine_03"), h("spine_01") * 0.35 + h("spine_02") * 0.65, h("pelvis")
        o.knee, o.ankle = h("calf_l"), h("foot_l")
        o.bent = o.knee[2] > 0.1 * o.size  # stands on its toes or hooves
        o.crotch = h("thigh_l")[1] - 0.05 * o.size

    def ray(o, frm, to, tree=None):
        d = np.asarray(to, float) - frm
        L = np.linalg.norm(d)
        r = (tree or o.tree).ray_cast(Vector(frm), Vector(d / L), L)
        return np.array(r[0]) if r[0] is not None else None

    def ring(o, a, y, c=None, far=0.9):
        """Radius of the body around the vertical axis at an angle (0 = her left, pi/2 = front)."""
        c = np.array([0, y, o.waist[2]]) if c is None else c
        d = np.array([np.cos(a), 0, np.sin(a)])
        p = o.ray(c + d * far * o.size, c, o.trunk)
        return np.linalg.norm(p - c) if p is not None else 0.08 * o.size


# --------------------------------------------------------------- pieces
PIECES = {}


def piece(name, group, slot, **kw):
    """Register a piece. `group` is its texture layer, `slot` its colour set."""

    def wrap(fn):
        PIECES[name] = dict(name=name, group=group, slot=slot, make=fn, **kw)
        return fn

    return wrap


def from_tights(name, group, slot, keep, offset, relax=6, faces=None, **kw):
    ids, F = cut(TIGHTS if faces is None else faces, keep)
    sm = smoother(len(ids), F)
    Ft = tris(F)

    def make(fig):
        P = sm(fig.U[ids], relax)
        n = vnormals(P, Ft)
        off = offset(ids, fig) if callable(offset) else offset
        P = P + n * (np.asarray(off) * fig.size).reshape(-1, 1)
        if name in folds.CLOTH:
            P = P + n * folds.height(P, fig, name)[:, None]
        if relax and fig.bent and v[ids][:, 1].min() < -4:
            # legs that stand bent: cloth spans the hollow of the knee, or it folds through itself
            t = np.exp(-(((v[ids][:, 1] + 3.75) / 0.85) ** 4)) * ss(0.45, 0.0, v[ids][:, 2])
            for k in (6, 6, 6):
                P = P + (sm(P, k) - P) * t[:, None]
        return P

    PIECES[name] = dict(name=name, group=group, slot=slot, make=make, F=F, uv=None, w=SKIN[ids], rest=v[ids], **kw)


def fold(ids, k=1.0, s=1.0):
    """Soft folds, so a sleeve or leg does not read as a stocking."""
    p = v[ids]
    return k * np.sin(p[:, 1] * 5.2 * s + 1.3 * np.sin(p[:, 2] * 3) + np.abs(p[:, 0]) * 2.2)


def sleeve(ids, wide):
    a, s = FORE[ids], ss(1.7, 2.6, np.abs(v[ids][:, 0]))
    return s * wide * ss(-1.2, -0.3, a) * (1 - ss(0.72, 0.93, a)) + 0.006 * s * fold(ids) * (1 - ss(0.8, 0.95, a))


NECK = np.array([0, 5.95, 0.12])
# between a hem and a round neckline at a distance (decimetres) from the neck
chesty = lambda c, q, lo, collar=0.86: lo < c[1] and np.linalg.norm((c - NECK) * [1, 0.8, 0.95]) > collar and c[1] < 5.95
arm_to = lambda q, lim: not (ARMY[q].mean() > 0.5 and FORE[q].mean() > lim)
no_arm = lambda c, q: not (abs(c[0]) > 1.62 and UPPER[q].mean() > 0.10)

HEM = 0.02  # shirts end where the legs part, well below the top of any trousers
loose = lambda i: 0.012 * ss(0.95, 0.15, v[i][:, 1])  # and stand off a little there
tucked = lambda i: -0.010 * ss(0.35, 0.95, v[i][:, 1])  # which go close under them
from_tights("shirt", "tops", 0, lambda c, q: chesty(c, q, HEM) and arm_to(q, 0.93), lambda i, f: 0.012 + loose(i) + sleeve(i, 0.026) + 0.004 * fold(i, 1, 0.5) * (np.abs(v[i][:, 0]) < 1.7), 8)
from_tights("shirt_rolled", "tops", 0, lambda c, q: chesty(c, q, HEM) and arm_to(q, 0.10), lambda i, f: 0.012 + loose(i) + 0.020 * ss(1.7, 2.6, np.abs(v[i][:, 0])) + 0.012 * ss(-0.25, 0.0, FORE[i]) * ARMY[i], 8)
from_tights("robe_top", "tops", 0, lambda c, q: chesty(c, q, HEM) and arm_to(q, 0.95), lambda i, f: 0.018 + 0.5 * loose(i) + ss(1.7, 2.6, np.abs(v[i][:, 0])) * (0.018 + 0.075 * ss(-0.4, 0.95, FORE[i]) ** 1.6), 10)
from_tights("vest", "tops2", 1, lambda c, q: chesty(c, q, 0.10, 1.0) and no_arm(c, q) and not (c[2] > 0.3 and abs(c[0]) < 0.34 + 0.10 * max(c[1] - 2.6, 0)), lambda i, f: 0.030 + 0.7 * loose(i), 8)
from_tights("jerkin", "tops2", 1, lambda c, q: chesty(c, q, 0.10, 1.0) and no_arm(c, q), lambda i, f: 0.034 + 0.7 * loose(i), 8)
from_tights("coat", "tops2", 1, lambda c, q: chesty(c, q, 0.35, 0.9) and arm_to(q, 0.88) and not (c[2] > 0.3 and abs(c[0]) < 0.20 + 0.16 * max(c[1] - 3.0, 0)), lambda i, f: 0.030 + sleeve(i, 0.030) + 0.010 * ss(0.62, 0.70, FORE[i]) * ARMY[i], 9)
from_tights("trousers", "legs", 2, lambda c, q: -7.6 < c[1] < 1.55 and abs(c[0]) < 2.8, lambda i, f: 0.012 + tucked(i) + 0.020 * ss(-1.0, -4.0, v[i][:, 1]) * ss(-6.0, -4.9, v[i][:, 1]) - 0.004 * ss(-5.0, -6.0, v[i][:, 1]) + 0.007 * fold(i, 1, 0.7) * ss(-1.5, -3, v[i][:, 1]) * ss(-6.0, -4.9, v[i][:, 1]), 8)
from_tights("breeches", "legs", 2, lambda c, q: -5.75 < c[1] < 1.55 and abs(c[0]) < 2.8, lambda i, f: 0.012 + tucked(i) + 0.036 * ss(-0.6, -3.2, v[i][:, 1]) * ss(-5.35, -4.6, v[i][:, 1]) - 0.004 * ss(-5.0, -5.4, v[i][:, 1]) + 0.007 * fold(i, 1, 0.7), 8)
from_tights("boots", "legs", 3, lambda c, q: c[1] < -5.0 and abs(c[0]) < 3.2, lambda i, f: 0.018 + 0.020 * ss(-6.6, -5.1, v[i][:, 1]) + 0.004 * np.exp(-(((v[i][:, 1] + 7.9) / 0.4) ** 2)), 4)
from_tights("shoes", "legs", 3, lambda c, q: c[1] < -7.35 and abs(c[0]) < 3.2, 0.012, 4)
from_tights("bracers", "legs", 3, lambda c, q: abs(c[0]) > 3 and 0.45 < FORE[q].mean() < 0.95, lambda i, f: 0.022 + 0.004 * ss(0.62, 0.48, FORE[i]), 4)
# bare limbs: the body mesh itself
from_tights("arms", "limbs", 4, lambda c, q: abs(c[0]) > 2.4 and (c[1] > -2.5 or abs(c[0]) > 3.4) and FORE[q].mean() > -0.35, 0.0, 0, faces=BODY, organic=0.935)
from_tights(  # its outer ring lies deeper, so that it closes a wide collar and never shows through the cloth
    "bust", "limbs", 4, lambda c, q: 4.2 < c[1] < 6.1 and np.linalg.norm((c - NECK) * [1, 0.8, 0.95]) < 1.32,
    lambda i, f: -0.002 - 0.022 * ss(0.84, 1.02, np.linalg.norm((v[i] - NECK) * [1, 0.8, 0.95], axis=1)), 0, faces=BODY, organic=0.935,
)
from_tights("shins", "limbs", 4, lambda c, q: c[1] < -4.6 and abs(c[0]) < 3.2, 0.0, 0, faces=BODY, organic=0.935)


# to the raised heel of a paw or hoof, whose own piece begins in front of it
from_tights("shanks", "limbs", 4, lambda c, q: (c[1] > -7.55 or c[2] < 0.10) and c[1] < -4.8 and abs(c[0]) < 3.2, lambda i, f: -0.004 - 0.020 * ss(-6.0, -5.35, v[i][:, 1]), 0, faces=BODY, organic=0.935)


def weights_from(fig, P, only=None, k=6):
    from scipy.spatial import cKDTree

    T = np.unique(np.concatenate([np.array(q) for q in TIGHTS]))
    d, i = cKDTree(fig.U[T]).query(P, k=k)
    w = 1 / (d + 0.004) ** 2
    W = np.einsum("ij,ijk->ik", w / w.sum(1, keepdims=True), SKIN[T][i])
    if only:
        m = np.zeros(len(ORDER))
        m[[BI[b] for b in only]] = 1
        W = W * m + 1e-5 * m
    return W / W.sum(1, keepdims=True)


TRUNK = ("pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "clavicle_l", "clavicle_r")


def grid_piece(name, group, slot, nu, nv, closed, weigh, **kw):
    F, uv = grid_faces(nu, nv, closed)

    def wrap(fn):
        def make(fig):
            us = np.arange(nu) / (nu if closed else nu - 1)
            ts = np.linspace(0, 1, nv)
            P = fn(fig, us, ts).reshape(-1, 3)
            return P

        PIECES[name] = dict(name=name, group=group, slot=slot, make=make, F=F, uv=uv, weigh=weigh, grid=(nu, nv, closed), **kw)
        return fn

    return wrap


def skirt(fig, us, ts, gap, top, bottom, flare, pleats, amp, off=0.020, back=0.0):
    """A skirt from the waist: it falls from the widest ring above it."""
    a = np.pi / 2 + gap + us * (2 * np.pi - 2 * gap)
    y0, y1 = top, bottom
    P = np.zeros((len(a), len(ts), 3))
    for i, an in enumerate(a):
        r = 0
        for j, t in enumerate(ts):
            y = y0 + (y1 - y0) * t
            if y > fig.crotch - 0.30 * fig.size:
                r = max(r, fig.ring(an, y))
            rr = r + (off + 0.022 * ss(0.0, 0.10, t) + flare * t) * fig.size  # clear of what hangs below a belt
            rr += amp * t * fig.size * 1.25 * folds.wave((an * pleats + 1.5 * np.sin(an * 2) + 0.5 * np.sin(an * 5 + 2 * t)) / (2 * np.pi))
            P[i, j] = [np.cos(an) * rr, y, fig.waist[2] + np.sin(an) * rr - back * t * max(-np.sin(an), 0)]
    return P


def skirt_weights(fig, P, grid):
    nu, nv, _ = grid
    W = np.zeros((len(P), len(ORDER)), "f4")
    y = P[:, 1]
    k = 0.92 * ss(fig.hip[1] + 0.02, fig.crotch - 0.28 * fig.size, y)
    low = 0.55 * ss(fig.knee[1] + 0.08 * fig.size, fig.knee[1] - 0.25 * fig.size, y)
    s = ss(-0.07 * fig.size, 0.07 * fig.size, P[:, 0])
    under = weights_from(fig, P, ("pelvis", "spine_01", "thigh_l", "thigh_r"), 12)
    k = np.maximum(k, 0.96 * (under[:, BI["thigh_l"]] + under[:, BI["thigh_r"]]))
    up = ss(fig.hip[1], fig.waist[1], y)
    W[:, BI["pelvis"]] = (1 - k) * (1 - 0.6 * up)
    W[:, BI["spine_01"]] = (1 - k) * 0.6 * up
    for side, m in (("l", s), ("r", 1 - s)):
        W[:, BI["thigh_" + side]] = k * m * (1 - low)
        W[:, BI["calf_" + side]] = k * m * low
    return W


waist = lambda f: f.waist[1] - 0.01 * f.size
lerp = lambda a, b, k: a + (b - a) * k
grid_piece("skirt_short", "skirts", 0, 48, 8, True, skirt_weights, two=1)(
    lambda f, u, t: skirt(f, u, t, 0.0, waist(f), lerp(f.crotch, f.knee[1], 0.55), 0.045, 9, 0.010)
)
grid_piece("skirt_long", "skirts", 2, 56, 11, True, skirt_weights, two=1)(
    lambda f, u, t: skirt(f, u, t, 0.0, waist(f), f.ankle[1] * 0.75, 0.17, 11, 0.020)
)
grid_piece("coat_tail", "skirts", 1, 52, 10, False, skirt_weights, two=1)(
    lambda f, u, t: skirt(f, u, t, 0.22, waist(f), lerp(f.knee[1], f.ankle[1], 0.12), 0.085, 9, 0.014, off=0.036)
)


@grid_piece("apron", "skirts", 8, 13, 14, False, None, two=1)
def _apron(f, us, ts):
    """Bib over the chest, wide below the waist."""
    P = np.zeros((len(us), len(ts), 3))
    top, wy, bot = lerp(f.waist[1], f.neck[1], 0.66), waist(f), lerp(f.crotch, f.knee[1], 0.75)
    for j, t in enumerate(ts):
        y = lerp(top, wy, t / 0.4) if t < 0.4 else lerp(wy, bot, (t - 0.4) / 0.6)
        span = 0.50 if t < 0.34 else lerp(0.50, 1.02, ss(0.34, 0.46, t))
        for i, u in enumerate(us):
            an = np.pi / 2 + (0.5 - u) * 2 * span
            r = f.ring(an, max(y, f.crotch))
            if t > 0.4:  # as wide as a skirt is there, and a little over
                down = (wy - y) / (wy - f.ankle[1] * 0.75)
                r = max(f.ring(an, lerp(wy, max(y, f.crotch - 0.30 * f.size), k)) for k in (0, 0.25, 0.5, 0.75, 1))
                r += (0.022 * ss(0.0, 0.10, down) + 0.205 * down) * f.size
            r += 0.046 * f.size
            P[i, j] = [np.cos(an) * r, y, f.waist[2] + np.sin(an) * r]
    return P


@grid_piece("cloak", "skirts", 1, 48, 14, False, None, two=1)
def _cloak(f, us, ts):
    P = np.zeros((len(us), len(ts), 3))
    y0, y1 = f.neck[1] - 0.01 * f.size, lerp(f.knee[1], f.ankle[1], 0.35)
    for i, u in enumerate(us):
        an = np.pi + (u) * np.pi
        an = -np.pi / 2 + (u - 0.5) * 3.7
        r = 0.055 * f.size
        for j, t in enumerate(ts):
            y = lerp(y0, y1, t**1.15)
            q = f.ring(an, y, far=0.5) if y > f.waist[1] else 0
            r = max(r, min(q, 0.30 * f.size) + 0.036 * f.size)
            if t < 0.02:
                r = 0.085 * f.size
            fold_ = folds.wave((an * 13 + 1.6 * np.sin(an * 2 + 1) + 0.8 * np.sin(an * 5 + 2 * t)) / (2 * np.pi))
            rr = r + (0.13 * t + 0.030 * ss(0.05, 0.75, t) * fold_) * f.size
            P[i, j] = [np.cos(an) * rr, y, f.waist[2] * 0.6 + np.sin(an) * rr - 0.02 * f.size]
            if y > f.waist[1]:  # over the shoulders and whatever is worn on them
                q, m, _, _ = f.trunk.find_nearest(Vector(P[i, j]))
                q, m = np.array(q), np.array(m)
                P[i, j] += m * max((0.046 + 0.022 * ss(0, 0.15, t)) * f.size - (P[i, j] - q) @ m, 0)
    top = ss(0.60, 0.25, ts)[None, :, None]
    for _ in range(5):  # the push leaves the shoulders uneven
        Q = P.copy()
        Q[1:-1] = 0.5 * P[1:-1] + 0.25 * (P[:-2] + P[2:])
        Q[:, 1:-1] = 0.5 * Q[:, 1:-1] + 0.25 * (Q[:, :-2] + Q[:, 2:])
        P = P + (Q - P) * top
    return P


def collar_grid(f, us, ts, rise, spread, droop, off, front=0.0, reach=0.30):
    """A soft roll about the neck that spreads onto the shoulders, and no further
    along the arms than `reach`: the body stands with them raised."""
    P = np.zeros((len(us), len(ts), 3))
    c = np.array([0, f.neck[1], f.neck[2] + 0.005])

    def lies(d):
        o = c - [0, 0.09 * f.size, 0]
        q = f.ray(o + d * 0.8 * f.size, o)
        far = lerp(0.60, reach, ss(0.45, 0.80, abs(d[0]))) * f.size
        return None if q is None else o + d * min(np.linalg.norm(q - o), far)

    for i, u in enumerate(us):
        a = u * 2 * np.pi
        ca, sa = np.cos(a), np.sin(a)
        for j, t in enumerate(ts):
            e = lerp(np.radians(62), np.radians(-2 - droop * (0.35 + 0.65 * abs(sa)) - front * max(sa, 0)), max((t - 0.3) / 0.7, 0))
            d = np.array([ca * np.cos(e), np.sin(e), sa * np.cos(e)])
            q = lies(d)
            lay = (q if q is not None else c) + d * off * f.size
            ang = -0.6 + min(t / 0.38, 1) * 2.9
            rr = (0.078 + 0.018 * np.sin(ang)) * f.size * spread
            roll = c + np.array([ca * rr, (rise + 0.026 * np.cos(ang * 0.9) - 0.022 * sa) * f.size, sa * rr])
            b = ss(0.22, 0.40, t)
            P[i, j] = roll * (1 - b) + lay * b
    for _ in range(3):
        P[:, 1:-1] = 0.5 * P[:, 1:-1] + 0.125 * (np.roll(P, 1, 0) + np.roll(P, -1, 0))[:, 1:-1] + 0.125 * (P[:, :-2] + P[:, 2:])
        P[:, -1] = 0.5 * P[:, -1] + 0.25 * (np.roll(P, 1, 0) + np.roll(P, -1, 0))[:, -1]
    # smoothing cuts across round shoulders: push it back out over the sleeves
    o = c - [0, 0.09 * f.size, 0]
    for i in range(len(us)):
        for j in np.flatnonzero(ts > 0.45):
            d = P[i, j] - o
            r = np.linalg.norm(d)
            q = lies(d / r)
            if q is not None:
                P[i, j] = o + d / r * max(r, np.linalg.norm(q - o) + 0.86 * off * f.size)
    fold_ = np.sin(ts[None] * 13 + 1.1 * np.sin(us[:, None] * 2 * np.pi + 0.6) + 0.5 * np.sin(us[:, None] * 10))
    n = P - (c - [0, 0.12 * f.size, 0])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    # and the free edge hangs in soft flutes, never two alike
    a = us[:, None] * 2 * np.pi
    flute = folds.wave((a * 8 + 1.4 * np.sin(a * 2 + 1) + 0.9 * np.sin(a * 3)) / (2 * np.pi) + 0.15 * np.sin(ts[None] * 5))
    lift = 0.007 * fold_ * ss(0.1, 0.4, ts) * (1 - 0.6 * ss(0.85, 1, ts)) + (0.015 if droop else 0) * (flute + 0.5) * ss(0.40, 1.0, ts)
    P = P + n * (f.size * lift)[..., None]
    if droop:  # wherever the arm still comes through, over it
        for i in range(len(us)):
            for j in np.flatnonzero(ts > 0.40):
                q, m, _, _ = f.tree.find_nearest(Vector(P[i, j]))
                q, m = np.array(q), np.array(m)
                over = (P[i, j] - q) @ m
                P[i, j] += m * max((0.074 if droop > 20 else 0.058) * f.size - over, 0)
        for _ in range(2):
            P[:, 6:-1] = 0.6 * P[:, 6:-1] + 0.1 * (np.roll(P, 1, 0) + np.roll(P, -1, 0))[:, 6:-1] + 0.1 * (P[:, 5:-2] + P[:, 7:])
    return P


grid_piece("shawl", "drape", 8, 72, 16, True, None, two=1)(lambda f, u, t: collar_grid(f, u, t, 0.050, 1.10, 40, 0.090, 20, 0.275))
grid_piece("scarf", "drape", 8, 40, 10, True, None, two=1)(lambda f, u, t: collar_grid(f, u, t * 0.93, 0.046, 1.06, 20, 0.066, 14, 0.215))
grid_piece("collar", "drape", 0, 36, 8, True, None, two=1)(lambda f, u, t: collar_grid(f, u, t * 0.97, 0.034, 0.98, 0, 0.022))


def belt(over):
    """A band that follows the body's slope and whose edges close against the cloth.
    `over` is how thick the clothes under it are."""

    def make(f, us, ts):
        y = waist(f)
        a = us * 2 * np.pi
        P = np.zeros((len(us), 4, 3))
        for j, (dy, dr) in enumerate(((0.026, -0.016), (0.022, 0.004), (-0.022, 0.004), (-0.026, -0.016))):
            r = np.array([max(f.ring(k, y + h * f.size) for h in (dy * 0.6, dy, dy * 1.5)) for k in a])
            r = np.maximum(r, 0.5 * r + 0.25 * (np.roll(r, 1) + np.roll(r, -1))) + (over + dr) * f.size
            P[:, j] = np.stack([np.cos(a) * r, np.full(len(us), y + dy * f.size), f.waist[2] + np.sin(a) * r], 1)
        return P

    return make


def sash(m):
    return lambda f: (m(f) - [0, waist(f), 0]) * [1, 1.9, 1] + [0, waist(f), 0]


# The game picks the _over ones when a vest, jerkin or coat is worn underneath.
for _end, _over in (("", 0.020), ("_over", 0.041)):
    grid_piece("belt" + _end, "drape", 3, 36, 4, True, None)(belt(_over))
    PIECES["sash" + _end] = dict(PIECES["belt" + _end], name="sash" + _end, slot=5, make=sash(PIECES["belt" + _end]["make"]))


def boxes(parts):
    """Bevelled blocks given as (centre, half size, frame)."""
    P, F = [], []
    for c, s, R in parts:
        b = 0.28
        ring = [(-1, -1 + b), (-1 + b, -1), (1 - b, -1), (1, -1 + b), (1, 1 - b), (1 - b, 1), (-1 + b, 1), (-1, 1 - b)]
        i = len(P)
        for z, k in ((-1, 1.0), (0.5, 1.0), (1, 0.82)):
            P += [c + R @ (np.array([x * k, y * k, z]) * s) for x, y in ring]
        F += [[i + r * 8 + k, i + r * 8 + (k + 1) % 8, i + (r + 1) * 8 + (k + 1) % 8, i + (r + 1) * 8 + k] for r in (0, 1) for k in range(8)]
        F.append([i + 16 + k for k in range(8)])
    return np.array(P), F


def out_frame(d):
    d = d / np.linalg.norm(d)
    x = np.cross([0, 1, 0], d)
    x /= np.linalg.norm(x)
    return np.stack([x, np.cross(d, x), d], 1)


def on_waist(f, a, dy, out):
    y = waist(f) + dy * f.size
    d = np.array([np.cos(a), 0, np.sin(a)])
    r = max(f.ring(a, y), f.ring(a, waist(f)))
    return np.array([0, y, f.waist[2]]) + d * (r + out * f.size), out_frame(d)


def solid(name, group, slot, bones, **kw):
    def wrap(fn):
        from_fig = lambda f: boxes([(c, np.array(s) * f.size, R) for c, s, R in fn(f)])
        PIECES[name] = dict(name=name, group=group, slot=slot, make=lambda f: from_fig(f)[0], solid=from_fig, uv=None, bones=bones, **kw)
        return fn

    return wrap


@solid("buckle", "drape", 6, {"spine_01": 0.5, "pelvis": 0.5}, metal=1.0)
def _buckle(f):
    c, R = on_waist(f, np.pi / 2, 0, 0.044)
    return [(c, (0.026, 0.024, 0.006), R), (c + R[:, 2] * 0.006 * f.size, (0.015, 0.013, 0.005), R)]


@solid("pouch", "drape", 3, {"pelvis": 0.75, "thigh_r": 0.25})
def _pouch(f):
    c, R = on_waist(f, np.pi * 0.90, -0.075, 0.062)
    z, y = R[:, 2] * f.size, R[:, 1] * f.size
    return [(c, (0.046, 0.044, 0.022), R), (c + y * 0.022 + z * 0.006, (0.049, 0.026, 0.019), R), (c + z * 0.027, (0.007, 0.009, 0.004), R)]


@solid("satchel", "drape", 3, {"pelvis": 0.8, "thigh_l": 0.2})
def _satchel(f):
    c, R = on_waist(f, np.pi * 0.06, -0.14, 0.085)
    z, y = R[:, 2] * f.size, R[:, 1] * f.size
    return [(c, (0.105, 0.080, 0.036), R), (c + y * 0.030 + z * 0.010, (0.110, 0.056, 0.031), R), (c + z * 0.043 - y * 0.012, (0.016, 0.018, 0.005), R)]


@grid_piece("strap", "drape", 3, 30, 4, True, None)
def _strap(f, us, ts):
    """Across the body, from the right shoulder to the satchel on the left hip."""
    wide = f.ring(np.pi, f.neck[1] + 0.03 * f.size)  # beside the neck, however thick that is
    top = np.array([-max(0.085 * f.size, wide + 0.026 * f.size), f.neck[1] - 0.015 * f.size, f.chest[2]])
    low, _ = on_waist(f, 0.0, -0.05, 0.0)
    c = (top + low) / 2
    L = np.linalg.norm(top - low) / 2
    ax = (top - low) / (2 * L)
    side = np.cross(ax, [0, 0, 1.0])
    O = []
    for a in np.linspace(0, 2 * np.pi, 240, endpoint=False):
        out = ax * np.cos(a) * L * 1.12 + np.array([0, 0, 1.0]) * np.sin(a) * 0.42 * f.size
        q = f.ray(c + out, c + ax * np.cos(a) * L * 0.80)
        q = q if q is not None else c + out
        O.append(q + out / np.linalg.norm(out) * (0.036 - 0.008 * max(np.cos(a), 0) ** 4) * f.size)
    O = np.array(O)
    # laid out evenly along its length, so it bends over the shoulder instead of folding there
    for _ in range(12):
        O = 0.5 * O + 0.25 * (np.roll(O, 1, 0) + np.roll(O, -1, 0))
    O = np.vstack([O, O[:1]])
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(O, axis=0), axis=1))]
    O = np.stack([np.interp(np.asarray(us) * s[-1], s, O[:, k]) for k in range(3)], 1)
    run = np.roll(O, -1, 0) - np.roll(O, 1, 0)
    N = np.cross(side, run)
    N /= np.linalg.norm(N, axis=1, keepdims=True)
    N *= np.sign(((O - c) * N).sum(1))[:, None]
    return np.stack([O + side * w * f.size + N * h * f.size for w, h in ((-0.017, -0.006), (-0.015, 0.004), (0.015, 0.004), (0.017, -0.006))], 1)


@functools.lru_cache(None)
def figure(name):
    return Figure(name)


SHIRTS = ("shirt", "shirt_rolled")
OVER = {"vest": 0.014, "jerkin": 0.018, "coat": 0.016}


def build(name):
    """All pieces of one build: positions, normals and (once) their topology."""
    fig = figure(name)
    out = {}
    under = []  # shirts first: what goes over them is laid clear of them
    for k, p in sorted(PIECES.items(), key=lambda kp: kp[0] not in SHIRTS):
        if "solid" in p:
            P, F = p["solid"](fig)
            p["F"] = F
        else:
            P = p["make"](fig)
            F = p["F"]
        if k in SHIRTS:
            under.append(BVHTree.FromPolygons([Vector(q) for q in P], tris(F).tolist()))
        elif k in OVER:
            arm = p["w"][:, [BI[b + s] for b in ("upperarm_", "lowerarm_", "hand_") for s in "lr"]].sum(1) > 0.5
            for tree, hem in [(under[0], False), (under[1], True)] * 2:
                for i, q in enumerate(P):
                    at, m, _, _ = tree.find_nearest(Vector(q))
                    d = (q - np.array(at)) @ np.array(m)
                    if -0.05 * fig.size < d and not (hem and arm[i]):  # a rolled sleeve ends inside a long one
                        P[i] += np.array(m) * max(OVER[k] * fig.size - d, 0)
        if p.get("grid"):  # make grids face outward
            q = tris(F)
            nn = np.cross(P[q[:, 1]] - P[q[:, 0]], P[q[:, 2]] - P[q[:, 0]])
            if (nn * (P[q].mean(1) - [0, 0, fig.waist[2]]) * [1, 0.2, 1]).sum() < 0:
                if not p.get("flipped"):
                    p["F"] = F = [a[::-1] for a in F]
                    p["uv"] = [a[::-1] for a in p["uv"]]
                    p["flipped"] = True
        out[k] = dict(P=P, n=vnormals(P, tris(F)), W=piece_weights(p, fig, P))
    return fig, {k: out[k] for k in PIECES}


def piece_weights(p, fig, P):
    if p.get("w") is not None:
        return p["w"]
    if p.get("bones"):
        W = np.zeros((len(P), len(ORDER)), "f4")
        for b, a in p["bones"].items():
            W[:, BI[b]] = a
        return W
    if p.get("weigh"):
        return p["weigh"](fig, P, p["grid"])
    if p["name"] == "apron":
        a, b = weights_from(fig, P, TRUNK), skirt_weights(fig, P, p["grid"])
        t = ss(fig.waist[1], fig.hip[1], P[:, 1])[:, None]
        return a * (1 - t) + b * t
    if p["name"] == "cloak":
        W = weights_from(fig, P, ("spine_03", "clavicle_l", "clavicle_r"), 8)
        t = ss(fig.chest[1], fig.hip[1], P[:, 1])[:, None]
        L = np.zeros_like(W)
        L[:, BI["spine_02"]], L[:, BI["pelvis"]] = 0.5, 0.5
        return W * (1 - t) + L * t
    if p["group"] == "drape" and p["name"] in ("shawl", "scarf", "collar"):
        W = weights_from(fig, P, TRUNK + ("upperarm_l", "upperarm_r"), 10)
        W[:, BI["neck_01"]] *= 0.5
        return W / W.sum(1, keepdims=True)
    return weights_from(fig, P, TRUNK, 6)
