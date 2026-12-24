"""Wings for the fire-winged people, and the smaller feathers at their ears and arms.

They are for looks: nobody is carried by them. A wing is made once, for a figure of
size 1, spread out flat with its shoulder at the middle; `character/wings.gd` hangs it
on any human back, folds it and opens it. Every flight feather has a bone of its own,
as in a bird, so a folded wing is the same feathers slid over one another and nothing
is stretched. The bones come after all of the kit's own (see BONES).

Within a wing: x outward, y up, and n away from the back.
"""
import numpy as np

import cloth
from cloth import noise
from heads import ss
from rast import tris, vnormals

FUR, HORN = 9, 12
# shoulder to elbow to wrist to the end of the hand: metres, degrees above the horizon spread and folded
ARM = [("arm", 0.250, 40.0, -56.0), ("fore", 0.330, 13.0, 94.0), ("hand", 0.165, -8.0, -78.0)]
# feathers from the end of the hand in: carrier, from and to along it, how many,
# angles spread, angles folded, lengths
ROWS = [
    ("hand", 1.00, 0.06, 9, (-3.0, -58.0), (-96.0, -90.0), (0.68, 0.55)),
    ("fore", 0.98, 0.08, 7, (-65.0, -95.0), (-86.0, -101.0), (0.54, 0.43)),
    ("arm", 0.95, 0.35, 3, (-100.0, -112.0), (-96.0, -108.0), (0.40, 0.30)),
]
GAP = 0.0028  # metres from one feather to the next beneath it
way = lambda a: np.array([np.cos(np.radians(a)), np.sin(np.radians(a))])


def layout():
    """Bones of one wing as {name, parent, at, open, shut, long, deep}: the shoulder first."""
    out = [dict(name="wing", parent=-1, at=np.zeros(2), open=0.0, shut=0.0, long=0.0, deep=0.0)]
    p = np.zeros(2)
    for i, (n, L, a, b) in enumerate(ARM):
        out.append(dict(name=n, parent=i, at=p, open=a, shut=b, long=L, deep=0.0))
        p = p + way(a) * L
    k = 0
    for on, s0, s1, m, spread, shut, long in ROWS:
        i = [b["name"] for b in out].index(on)
        for j in range(m):
            t = j / (m - 1)
            mix = lambda q: q[0] + (q[1] - q[0]) * t
            at = out[i]["at"] + way(out[i]["open"]) * out[i]["long"] * mix((s0, s1))
            out.append(dict(name=f"quill_{k:02d}", parent=i, at=at, open=mix(spread), shut=mix(shut), long=mix(long), deep=(9 - k) * GAP))
            k += 1
    return out


BONES = layout()
N = len(BONES)  # of one wing; hers on the left come first
FIRST = 1 + len(ARM)
QUILLS = N - FIRST


def vane(L, w, nu=3, nv=7, bend=0.0, camber=0.10, tip=0.55, lift=0.0, notch=0.0):
    """One feather lying along x, its top toward n: (x, y, n) rows of points, faces, uv.
    `bend` turns its end toward +y, `tip` is where it starts to narrow."""
    P, F, uv = [], [], []
    for j in range(nv):
        t = j / (nv - 1)
        half = w * np.interp(t, [0, 0.10, 0.30, tip, tip + 0.62 * (1 - tip), 1.0], [0.10, 0.52, 0.94, 1.0, 0.62, 0.02])
        c = np.array([L * t * (1 - 0.12 * abs(bend) * t * t), L * bend * t**2.6])
        a = bend * 2.6 * t**1.6
        side = np.array([-np.sin(a), np.cos(a)])
        for i in range(nu):
            x = i / (nu - 1) * 2 - 1
            q = c + side * x * half + np.array([-0.30 * half * abs(x), 0]) * ss(0.2, 0.9, t)
            P.append([q[0], q[1], camber * w * (1 - x * x) + lift * t * t])
    for j in range(nv - 1):
        for i in range(nu - 1):
            f = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
            F.append([b * nu + a for a, b in f])
            uv.append([[a / (nu - 1), b / (nv - 1)] for a, b in f])
    return np.array(P), F, uv


STRIPS = 8


def into(uv, strip):
    return [[[(strip + 0.05 + 0.90 * u) / STRIPS, 0.01 + 0.98 * v] for u, v in q] for q in uv]


class Wing:
    """Gathers feathers of one wing with the bones that carry them."""

    def __init__(o):
        o.P, o.F, o.uv, o.W, o.n = [], [], [], [], 0

    def add(o, P, F, uv, weights):
        o.P.append(P)
        o.F += [[a + o.n for a in q] for q in F]
        o.uv += uv
        w = np.zeros((len(P), N), "f4")
        for b, a in weights:
            w[:, b] += a
        o.W.append(w)
        o.n += len(P)

    def feather(o, at, angle, deep, made, strip, weights, under=False, flip=1.0):
        """Lays a feather at a place in the wing, pointing `angle`; `under` for the side
        toward the back of whoever wears it."""
        P, F, uv = made
        P = P * [1, flip, -1 if under else 1]
        c, s = way(angle)
        Q = np.stack([at[0] + P[:, 0] * c - P[:, 1] * s, at[1] + P[:, 0] * s + P[:, 1] * c, deep + P[:, 2]], 1)
        if under != (flip < 0):
            F, uv = [q[::-1] for q in F], [q[::-1] for q in uv]
        o.add(Q, F, into(uv, strip), weights)

    def done(o):
        return np.concatenate(o.P), o.F, o.uv, np.concatenate(o.W)


def station(s):
    """Between two quills: where, which way, how long, how deep, whose."""
    s = np.clip(s, 0, QUILLS - 1.001)
    i, f = int(s), s % 1
    a, b = BONES[FIRST + i], BONES[FIRST + i + 1]
    mix = lambda k: a[k] * (1 - f) + b[k] * f
    return mix("at"), mix("open"), mix("long"), mix("deep"), [(FIRST + i, 1 - f), (FIRST + i + 1, f)]


def wing():
    rng = np.random.default_rng(17)
    W = Wing()
    for k in range(QUILLS):  # the flight feathers: a top and an underside, meeting at the rim
        b = BONES[FIRST + k]
        out = k < 9
        w = np.interp(k, [0, 8, 11, 18], [0.040, 0.052, 0.056, 0.050])
        L = b["long"] * rng.uniform(0.95, 1.05)
        for under in (False, True):
            made = vane(L, w, 3, 9, bend=(0.20 - 0.012 * k) if out else 0.08, camber=0.07, tip=0.48 if out else 0.58)
            W.feather(b["at"], b["open"], b["deep"], made, k % 3, [(FIRST + k, 1.0)], under)
    # rows of coverts, longest first, each over the last: share of a quill's length, half
    # width, how far ahead of the quills' roots they start, how far out they stand
    for row, (share, w, ahead, up, step) in enumerate(((0.58, 0.040, 0.012, 0.007, 1.0), (0.38, 0.034, 0.022, 0.013, 0.85), (0.24, 0.029, 0.032, 0.018, 0.75), (0.14, 0.025, 0.040, 0.021, 0.70))):
        for under in (False, True):
            if under and row == 3:
                continue
            s = 0.25 * (row % 2)
            while s < QUILLS - 1:
                at, a, L, deep, who = station(s)
                a += rng.uniform(-4, 4)
                lead = way(a) * -ahead
                k = rng.uniform(0.84, 1.16)
                d = deep + (-1 if under else 1) * up
                made = vane(L * share * k + ahead, w * rng.uniform(0.92, 1.08), 3, 6 if row == 0 else 5 if row == 1 else 4, bend=rng.uniform(0.06, 0.16), camber=0.16, tip=0.52, lift=0.010)
                W.feather(at + lead, a, d, made, 3 + int(rng.integers(0, 3)), who, under)
                s += step * rng.uniform(0.92, 1.08)
    # the arm itself, and small feathers along its leading edge, lapping toward the hand
    ends = [b["at"] for b in BONES[1:4]] + [BONES[3]["at"] + way(BONES[3]["open"]) * BONES[3]["long"]]
    thick = [0.034, 0.030, 0.024, 0.010]
    for i in range(3):
        a, b = ends[i], ends[i + 1]
        d = (b - a) / np.linalg.norm(b - a)
        n = np.array([-d[1], d[0]])
        P, F, uv = [], [], []
        m = 7
        for t in (-0.08, 0.35, 0.7, 1.04):
            c, r = a + (b - a) * t, thick[i] + (thick[i + 1] - thick[i]) * np.clip(t, 0, 1)
            for q in range(m):
                x = q / m * 2 * np.pi
                y = c + n * np.sin(x) * r * 0.9
                P.append([*y, np.cos(x) * r * 0.75])
        for j in range(3):
            for q in range(m):
                g = [(q, j), ((q + 1) % m, j), ((q + 1) % m, j + 1), (q, j + 1)]
                F.append([y * m + x for x, y in g][::-1])
                uv.append([[0.2 + 0.6 * (x / m), 0.1 + 0.2 * y / 3] for x, y in ((q, j), (q + 1, j), (q + 1, j + 1), (q, j + 1))][::-1])
        W.add(np.array(P), F, into(uv, 6), [(1 + i, 1.0)])
        L = np.linalg.norm(b - a)
        for t in np.arange(0.02, 1.0, 0.030 / L):
            for side in (-1, 0, 1):
                r = thick[i] + (thick[i + 1] - thick[i]) * t
                c = a + (b - a) * (t + rng.uniform(-0.02, 0.02)) + n * r * (0.95 if side == 0 else 0.55)
                turn_ = np.degrees(np.arctan2(d[1], d[0])) + (-18 if side == 0 else -34) + rng.uniform(-8, 8)
                made = vane(rng.uniform(0.075, 0.100), 0.021, 3, 4, bend=0.05, camber=0.25, tip=0.6, lift=0.004)
                W.feather(c - way(turn_) * 0.012, turn_, side * r * 0.62 + (0.003 if side == 0 else 0), made, 5 + int(rng.integers(0, 2)), [(1 + i, 1.0)], side < 0)
    # where it leaves the back: feathers lying down over the shoulder blade
    for i in range(16):
        x, y = -0.050 + 0.035 * (i % 4) + 0.012 * (i // 4 % 2), 0.075 - 0.040 * (i // 4)
        made = vane(rng.uniform(0.11, 0.15), 0.027, 3, 5, bend=0.04, camber=0.2, tip=0.6, lift=0.012)
        W.feather(np.array([x, y]), -78 + 16 * (i % 4) / 3 + rng.uniform(-8, 8), 0.010 + 0.004 * (3 - i // 4), made, 4 + int(rng.integers(0, 2)), [(0, 0.75), (1, 0.25)])
    return W.done()


def paint(S):
    """Eight feathers side by side, root below and point above: three long ones, three
    broad ones and two of down. (value, how far it has caught fire, shaft and shade)"""
    v, u = np.meshgrid(1 - (np.arange(S) + 0.5) / S, (np.arange(S) + 0.5) / S, indexing="ij")
    strip = np.floor(u * STRIPS)
    x = ((u * STRIPS) % 1 - 0.05) / 0.90 * 2 - 1  # -1 to 1 across the vane
    ax = np.abs(x)
    X = np.stack([u, v, u * 0], -1).astype("f4")
    long = strip < 3
    lean = v - np.where(long, 0.075, 0.13) * ax  # barbs run up and outward
    fine = noise(np.stack([strip * 3.1 + np.sign(x), lean, 0 * u], -1), 1, 71, (1, 150, 1)) + 0.6 * noise(np.stack([strip * 5.3 + np.sign(x), lean, 0 * u], -1), 1, 72, (1, 420, 1))
    broad = noise(X, 9, 73, (3, 1, 1)) + 0.5 * noise(X, 26, 74, (3, 1, 1))
    # here and there the barbs part
    part = noise(np.stack([strip * 7.7 + 3 * np.sign(x), lean, 0 * u], -1), 1, 75, (1, 26, 1))
    split = ss(0.24, 0.32, part) * ss(0.25, 0.8, ax) * ss(0.25, 0.4, v)
    shaft = np.exp(-((x / np.interp(v, [0, 1], [0.13, 0.045])) ** 2))
    val = 0.46 + 0.20 * fine + 0.16 * broad + 0.16 * ss(0.15, 0.95, v) - 0.10 * ax**2 - 0.26 * split
    val += 0.13 * shaft * ss(0.95, 0.7, v) - 0.09 * np.exp(-(((x - 0.16) / 0.10) ** 2))
    val -= 0.22 * ss(0.30, 0.02, v)  # under the row above
    flame = v + 0.10 * ax * ss(0.4, 0.9, v) + 0.16 * broad + 0.10 * fine
    burn = ss(np.choose(strip.astype(int).clip(0, 7) // 3, [0.42, 0.58, 0.72]), np.choose(strip.astype(int).clip(0, 7) // 3, [0.93, 1.02, 1.12]), flame)
    dark = np.clip(0.62 * ss(0.34, 0.04, v) + 0.55 * split * (1 - burn) + 0.35 * shaft * (1 - burn) * ss(0.1, 0.3, v), 0, 1)
    return np.clip(np.stack([cloth.steps(val + 0.10 * burn, fine, 9), burn, dark], -1), 0, 1).astype("f4")


def flaming(strips):
    """Locks of hair whose last third is another colour."""
    S = len(strips)
    v = (1 - (np.arange(S)[:, None] + 0.5) / S) * np.ones((1, S))
    u = (np.arange(S)[None] + 0.5) / S * np.ones((S, 1))
    g = noise(np.stack([u * 8, v, 0 * u], -1), 1, 81, (9, 3, 1)) + 0.5 * noise(np.stack([u * 8, v, 0 * u], -1), 1, 82, (30, 4, 1))
    burn = ss(0.44, 0.92, v + 0.34 * g)
    out = strips.copy()
    out[..., 1] = np.maximum(strips[..., 1] * 0.5, burn)
    out[..., 0] = np.clip(strips[..., 0] + 0.07 * burn, 0, 1)
    return out


# ----------------------------------------------------- at the ears and on the forearms
def ears():
    """A fan of feathers behind each ear, on the first face of people's heads (decimetres):
    points, faces, uv, and which are on her left."""
    out = Wing()
    back, up = np.array([0.50, 0, -0.866]), np.array([0, 1.0, 0])
    face_ = np.cross(back, up)
    root = np.array([0.845, 7.10, -0.10])
    fan = [(a, L, 0.075, 0.0) for a, L in ((66, 0.52), (47, 0.60), (28, 0.60), (9, 0.52), (-10, 0.42), (-28, 0.31))]
    fan += [(a, L, 0.066, 0.035) for a, L in ((58, 0.30), (38, 0.34), (19, 0.32), (0, 0.27), (-19, 0.20))]
    left = []
    for side in (1, -1):
        for i, (a, L, w, high) in enumerate(fan):
            for under in (False, True):
                P, F, uv = vane(L, w, 3, 6, bend=0.14, camber=0.18, tip=0.52, lift=0.03)
                c, s = way(a)
                x, y, n = P[:, 0] * c - P[:, 1] * s, P[:, 0] * s + P[:, 1] * c, P[:, 2] * (0.6 if under else 1) + high
                # each starts a little further along the rim of the ear
                at = root + up * 0.0032 * a + back * 0.02
                Q = at + np.outer(x, back) + np.outer(y, up) + np.outer(n, face_)
                if under:
                    F, uv = [q[::-1] for q in F], [q[::-1] for q in uv]
                if side < 0:
                    Q, F, uv = Q * [-1, 1, 1], [q[::-1] for q in F], [q[::-1] for q in uv]
                out.add(Q, F, into(uv, 3 + i % 3), [(0, 1.0)])
                left += [side > 0] * len(Q)
    P, F, uv, _ = out.done()
    return P, F, uv, np.array(left)


def sleeve(fig, bone, rows, n, spread, length, w, lift, seed):
    """Feathers lapping down the outside of a limb, as coats.py wants them."""
    from coats import Limb

    out = []
    for s in "lr":
        rng = np.random.default_rng(seed)
        L = Limb(fig, bone, s)
        long = np.linalg.norm(L.b - L.a) / fig.size
        around = 0.045  # metres from the middle of a limb to its skin, near enough
        P, F, uv, m = [], [], [], 0
        for i, t in enumerate(rows):
            for j in range(n - i % 2):
                k = (j + 0.5 + 0.5 * (i % 2)) / n
                a = spread[0] + (spread[1] - spread[0]) * k + rng.uniform(-4, 4)
                e = (0.70 + 0.30 * np.sin(np.pi * k)) * rng.uniform(0.9, 1.1)
                p, f, u = vane(length * e, w, 3, 5, bend=rng.uniform(0.02, 0.10), camber=0.2, tip=0.55, lift=lift)
                Q = []
                for x, y, h in p:
                    q = t + x / long
                    Q.append(L.at(min(q, 1.0), a + np.degrees(y / around), h + 0.002) + L.ax * max(q - 1, 0) * long * fig.size)
                P.append(np.array(Q))
                F += [[b + m for b in q] for q in f]
                uv += into(u, 3 + int(rng.integers(0, 3)))
                m += len(p)
        out.append((np.concatenate(P), F, uv, f"{bone}_{s}"))
    return out


WHO = ("woman", "woman_full", "man", "man_broad", "slender", "slender_man")


def write(pk, builds, built):
    S = pk.S
    nb = len(pk.BONES)
    P, F, uv, W = wing()
    both = []
    for k, side in enumerate((1, -1)):
        Q = np.stack([P[:, 0] * side, P[:, 1], -P[:, 2]], 1)
        w = np.zeros((len(P), nb + 2 * N), "f4")
        w[:, nb + k * N : nb + (k + 1) * N] = W
        both.append((Q, F if side < 0 else [q[::-1] for q in F], uv if side < 0 else [q[::-1] for q in uv], w))
    Q = np.concatenate([b[0] for b in both])
    Fq = both[0][1] + [[a + len(P) for a in q] for q in both[1][1]]
    rec = pk.add_piece("wings", Q, Fq, both[0][2] + both[1][2], np.concatenate([b[3] for b in both]), "wing", pk.layer("plume"), (0, 0, S), FUR, (1, 0.12), organic=0.85)
    rec["shape"] = pk.shapes(rec, Q, vnormals(Q, tris(Fq)))
    rec["frame"] = [dict(name=b["name"], parent=b["parent"], at=[float(b["at"][0]), float(b["at"][1]), float(b["deep"])], open=b["open"], shut=b["shut"], long=b["long"]) for b in BONES]
    for who in WHO:  # between the shoulder blade and the spine, on the skin
        fig = built[who][0]
        k = fig.size
        y = fig.J["neck_01"][0][1] - 0.135 * k
        c = np.array([0, y, fig.J["spine_03"][0][2]])
        r = fig.ring(-np.pi / 2 + 0.35, y, c)
        builds[who]["wings"] = pk.game(c + np.array([np.sin(0.35) * r, 0, -np.cos(0.35) * r + 0.004 * k])).tolist()
    print("wings", [l["tris"] for l in rec["lods"]])
