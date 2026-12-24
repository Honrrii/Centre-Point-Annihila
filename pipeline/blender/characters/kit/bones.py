"""What is left underneath: skulls that fit inside each head, and loose bones.

A beast's skull is its own head shrunk under the skin, then opened where bone
is open: sockets, nose, the hollow behind the eye. People share one skull,
fitted like hair. The game threads the loose bones along a skeleton's joints,
so any body with the same bone names can wear them.
"""
import numpy as np
from skimage.measure import marching_cubes

import cloth
from cloth import noise
from heads import ss
from rast import tris, vnormals
from sculpt import Clay, turn

BONE = 14


class Skull:
    """A shrunken solid, minus the openings, plus teeth."""

    def __init__(o, body, inset=0.0):
        o.body, o.inset, o.cut, o.add, o.floor = body, inset, Clay(), Clay(), None

    def at(o, P):
        P = np.asarray(P, float)
        d = o.body.at(P) + o.inset
        if o.floor is not None:  # slanting up to the back, where the neck was
            d = np.maximum(d, (o.floor - P[:, 1] - 0.25 * P[:, 2]) * 0.97)
        if o.cut.r:
            c = -o.cut.at(P)
            h = np.maximum(0.05 - np.abs(c - d), 0) / 0.05
            d = np.maximum(c, d) + h * h * 0.0125
        return np.minimum(d, o.add.at(P)) if o.add.r else d

    def mesh(o, lo, hi, h=0.032):
        ax = [np.arange(a, b, h) for a, b in zip(lo, hi)]
        g = np.stack(np.meshgrid(*ax, indexing="ij"), -1)
        V, F, _, _ = marching_cubes(o.at(g.reshape(-1, 3)).reshape(g.shape[:3]), 0.0)
        V = V * h + lo
        return keep(V, F, 60)

    shade = Clay.shade


def keep(V, F, least):
    """Drops crumbs left by the cuts."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components

    n = len(V)
    _, lab = connected_components(coo_matrix((np.ones(len(F)), (F[:, 0], F[:, 1])), (n, n)) + coo_matrix((np.ones(len(F)), (F[:, 1], F[:, 2])), (n, n)), False)
    size = np.bincount(lab)
    F = F[size[lab[F[:, 0]]] >= least]
    use = np.unique(F)
    back = np.zeros(n, int)
    back[use] = np.arange(len(use))
    return V[use], back[F]


def human():
    c = Clay()
    c.ball((0, 7.66, 0.46), (0.71, 0.74, 0.90), 0.1)
    c.ball((0, 7.72, 0.92), (0.58, 0.55, 0.48), 0.2)
    c.limb((0.08, 7.42, 1.36), (0.55, 7.42, 1.12), 0.10, 0.10, 0.10)
    c.ball((0.50, 6.98, 1.16), (0.17, 0.13, 0.16), 0.08)
    c.limb((0.55, 7.00, 1.08), (0.70, 7.06, 0.50), 0.065, 0.055, 0.06)
    c.limb((0.52, 7.38, 1.14), (0.54, 7.02, 1.16), 0.065, 0.08, 0.06)
    c.ball((0, 6.84, 1.20), (0.34, 0.30, 0.29), 0.12)
    c.limb((0, 7.38, 1.38), (0, 7.12, 1.50), 0.08, 0.07, 0.08)
    c.ball((0, 6.95, 0.42), (0.42, 0.26, 0.42), 0.15)
    c.limb((0.64, 7.02, 0.56), (0.58, 6.55, 0.66), 0.095, 0.105, 0.06)
    c.limb((0.58, 6.53, 0.68), (0.18, 6.27, 1.34), 0.115, 0.115, 0.10)
    c.ball((0, 6.27, 1.36), (0.24, 0.14, 0.12), 0.08)
    s = Skull(c)
    k = s.cut
    k.ball((0.31, 7.21, 1.38), (0.215, 0.19, 0.24), 0.05)
    k.ball((0.27, 7.21, 1.12), 0.15, 0.08)
    k.limb((0.03, 7.05, 1.54), (0.075, 6.92, 1.48), 0.05, 0.078, 0.03)
    k.ball((0.80, 7.22, 0.94), (0.17, 0.27, 0.27), 0.08)
    k.ball((0.44, 6.68, 0.92), (0.20, 0.21, 0.30), 0.06)
    k.ball((0, 6.42, 0.80), (0.42, 0.34, 0.42), 0.08)
    for i in range(-5, 6):
        a = np.radians(i * 14 + 7)
        x, z = 0.30 * np.sin(a), 1.16 + 0.32 * np.cos(a)
        s.add.ball((x, 6.60, z), (0.040, 0.085, 0.042), 0.015, both=False)
        s.add.ball((x, 6.45, z - 0.015), (0.037, 0.085, 0.040), 0.015, both=False)
    s.eye, s.r, s.line = np.array([0.31, 7.21, 1.30]), 0.14, 6.53
    s.jaw = lambda V: np.maximum(ss(6.55, 6.51, V[:, 1]), ss(6.98, 6.90, V[:, 1]) * ss(0.44, 0.50, np.abs(V[:, 0])) * ss(0.86, 0.78, V[:, 2]))
    return s


# where the nose opens and how wide; how far the cheek is hollowed
NOSES = {"lynx": ((0, 7.04, 1.22), 0.11), "otter": ((0, 7.10, 1.34), 0.12), "wolf": ((0, 7.09, 1.58), 0.13), "bear": ((0, 7.10, 1.58), 0.13), "deer": ((0, 6.96, 1.58), 0.11),
         "highland": ((0, 6.92, 1.66), 0.17), "ram": ((0, 6.90, 1.52), 0.13), "strixis": None, "dragonborn": ((0.13, 7.16, 1.78), 0.07), "aquatic": None, "fox": ((0, 7.03, 1.64), 0.085), "pangolin": ((0, 6.96, 1.90), 0.075), "frog": None}


def beast(name, h):
    s = Skull(h.clay, {"strixis": 0.10, "lynx": 0.055, "fox": 0.055, "otter": 0.055, "dragonborn": 0.05}.get(name, 0.075))
    k = s.cut
    out = np.array([np.sin(h.turn), 0, np.cos(h.turn)])
    k.ball(h.eye + out * 0.08, h.r * 1.28, 0.05)
    k.ball(h.eye - out * 0.12, h.r * 1.0, 0.06)
    if NOSES[name]:
        p, r = NOSES[name]
        k.limb(p, np.array(p) + [0, 0.05, 0.30], r * 0.8, r, 0.04, both=True)
    # behind the eye, above the hinge of the jaw, skulls are open to the side
    y, z = (h.eye[1] + h.hinge[0]) / 2 - 0.02, (h.eye[2] + h.hinge[1]) / 2 - 0.16
    side = np.linspace(0, 1.4, 60)
    x = side[np.argmax(h.clay.at(np.c_[side, np.full(60, y), np.full(60, z)]) > 0)]
    k.ball((x + 0.02, y + 0.06, z - 0.03), (0.30, 0.21, 0.24), 0.05)
    hy, hz = h.hinge
    s.floor = hy - (0.36 if name != "strixis" else 0.42) + 0.25 * hz
    if name == "strixis":
        k.ball((0, 6.2, 0.2), (0.9, 0.35, 0.7), 0.1)
        s.add.limb((0, 7.14, 0.82), (0, 6.98, 1.07), 0.105, 0.062, 0.05)  # the core of the beak
        s.add.limb((0, 6.98, 1.07), (0, 6.77, 1.065), 0.062, 0.014, 0.03)
    lips = zip(h.lips[:-1], h.lips[1:])
    rows = [np.r_[np.zeros(4), a, b] for a, b in lips]
    flat = name in ("deer", "highland", "ram")
    if name not in ("strixis",):
        # the lower jaw stands apart: a bar under the teeth and a branch up to the hinge
        low = [r[4:7] for r in rows] + [rows[-1][7:10]]
        X = max(0.30, low[-1][0])
        k.limb(low[-1] + [0.02, 0, 0], (X + 0.12, hy - 0.10, hz + 0.02), 0.055, 0.10, 0.03, both=True)
        k.ball((0, (low[-1][1] + hy) / 2 - 0.30, hz + 0.22), (X - 0.07, 0.26, 0.42), 0.05)
        jaw = [p - [0.10 if p[0] > 0.1 else 0, 0.155, 0.10] for p in low] + [np.array([X, hy - 0.24, hz + 0.12]), np.array([X + 0.03, hy + 0.06, hz - 0.02])]
        for a, b in zip(jaw, jaw[1:]):
            s.add.limb(a, b, 0.060, 0.060, 0.08, both=True)
        for r in rows:
            a, b = r[4:7], r[7:10]
            n = max(2, int(np.linalg.norm(b - a) / 0.085))
            for t in (np.arange(n) + 0.5) / n:
                p = a + (b - a) * t
                p = p - np.array([0.07 * (p[0] > 0.08), 0, 0.07 * (p[0] <= 0.16)])
                fang = name in ("lynx", "wolf", "fox", "bear", "dragonborn", "otter") and 0.08 < p[0] < 0.17 and p[2] > b[2]
                L = 0.13 if fang else (0.075 if not flat else 0.065)
                if not (flat and p[2] > a[2] - 0.10 and r[4] == 0):  # grazers have no upper front teeth
                    s.add.limb(p + [0, 0.06, 0], p - [0, L * 0.55, 0], 0.036, 0.010 if not flat else 0.030, 0.01)
                s.add.limb(p - [0.012, 0.08, 0.01], p + [-0.012, L * 0.35, -0.01], 0.034, 0.010 if not flat else 0.028, 0.01)
    s.eye, s.r = h.eye, h.r
    return s


def paint(s, b, V=None):
    P = b["pos"]
    shape = P.shape[:2]
    op = s.shade(P.reshape(-1, 3), b["nr"].reshape(-1, 3)).reshape(shape)
    g = 0.5 * noise(P, 4, 21) + 0.3 * noise(P, 11, 22) + 0.2 * noise(P, 30, 23, (1, 0.4, 1))
    crack = np.abs(noise(P, 3.1, 24) + 0.35 * noise(P, 9, 25))
    val = 0.52 + 0.10 * b["nr"][..., 1] + 0.62 * (op - 0.8) + 0.30 * g - 0.20 * ss(0.016, 0.0, crack)
    stain = np.clip(ss(0.75, 0.35, op) + ss(0.05, 0.30, g) * 0.6, 0, 1)
    dark = ss(0.45, 0.15, op)
    return np.clip(np.stack([cloth.steps(val, g, 7) * (1 - 0.7 * dark), stain * (1 - dark), dark], -1), 0, 1)


# ------------------------------------------------- loose bones, of unit size
def long_bone():
    """From the origin to y = 1; x and z are in radii."""
    c = Clay()
    c.limb((0, 0.4, 0), (0, 4.0, 0), 0.62, 0.42, 0.4)
    c.limb((0, 4.0, 0), (0, 7.6, 0), 0.42, 0.56, 0.4)
    c.ball((0.36, 0.35, 0), 0.62, 0.3)
    c.ball((0.32, 7.65, 0), 0.52, 0.3)
    V, F = Skull(c).mesh((-1.4, -0.6, -1.2), (1.4, 8.6, 1.2), 0.16)
    return V / [1, 8.0, 1], F, 96


def vertebra():
    c = Clay()
    c.ball((0, 0, 0.15), (0.62, 0.36, 0.48), 0.1)
    c.limb((0, 0, -0.3), (0, -0.22, -1.05), 0.20, 0.13, 0.2)
    c.limb((0.3, 0, -0.1), (0.86, 0.05, -0.32), 0.18, 0.12, 0.15)
    V, F = Skull(c).mesh((-1.2, -0.7, -1.4), (1.2, 0.7, 0.9), 0.08)
    return V, F, 190


def ribcage():
    """Spine at the origin, breastbone in front; about 1 wide and 1.2 tall."""
    c = Clay()
    for i in range(8):
        y, w, d = 0.50 - i * 0.13, 0.30 + 0.20 * np.sin((i + 1.2) / 8.5 * np.pi * 0.62), 0.62
        end = min(1.0, 1.12 - 0.035 * i)
        pts = [np.array([w * np.sin(a) * 1.0, y - 0.24 * (a / np.pi) - 0.05 * np.sin(a), 0.30 - 0.30 * np.cos(a) * (1.0 if a < 1.6 else 1.08)]) for a in np.linspace(0.12, np.pi * 0.95 * end, 8)]
        for a, b in zip(pts, pts[1:]):
            c.limb(a, b, 0.026, 0.026, 0.02, both=True)
        c.ball((0, y + 0.02, -0.02), (0.075, 0.050, 0.075), 0.03)
    c.limb((0, 0.34, 0.61), (0, -0.28, 0.66), 0.055, 0.04, 0.04)
    V, F = Skull(c).mesh((-0.75, -0.85, -0.2), (0.75, 0.72, 0.85), 0.018)
    return V, F, 1700


LOOSE = {"long": long_bone, "vertebra": vertebra, "ribcage": ribcage}


def write(pk):
    """Loose bones and the human skull; call before the beasts."""
    o = pk.LAYERS
    H = pk.S // 2
    w = H // 2
    L = place(pk)[0]
    for i, (n, fn) in enumerate(LOOSE.items()):
        V, F, target = fn()
        V, F = pk.simplify(V, F, target)
        F = [list(map(int, q)) for q in F]
        uv = pk.unwrap(V, F)
        rect = (H + (i % 2) * w + 2, H + (i // 2) * w + 2, w - 4)
        b = cloth.bake(V, F, uv, pk.S, rect)
        P = b["pos"] * ([1, 8, 1] if n == "long" else [1, 1, 1] if n == "vertebra" else [5, 5, 5])
        g = 0.6 * noise(P, 1.7, 31) + 0.4 * noise(P, 5, 32, (1, 0.3, 1))
        val = 0.50 + 0.12 * b["nr"][..., 1] + 0.45 * g + np.clip(b["cav"] * 4, -0.2, 0.12)
        o[L][1][b["cell"]] = np.clip(np.stack([val, ss(0.0, 0.3, g), 0 * g], -1), 0, 1)[b["cell"]]
        r = pk.add_piece("bone_" + n, V, F, uv, pk.one(len(V), head=1), "bone", L, rect, BONE, (1, 0.45), organic=0.1)
        r["shape"] = pk.shapes(r, V, vnormals(V, tris(F)))
    t = np.linspace(0, np.pi, 7)
    P = np.array([[np.sin(a) * np.cos(q), np.cos(a), np.sin(a) * np.sin(q)] for a in t for q in np.linspace(0, 2 * np.pi, 9)])
    F = [[i * 9 + j, i * 9 + j + 1, i * 9 + j + 10, i * 9 + j + 9] for i in range(6) for j in range(8)]
    r = pk.add_piece("socket_light", P, F, [[[0.5, 0.5]] * 4 for _ in F], pk.one(len(P), head=1), "bone", pk.layer("lamp"), (0, 0, pk.S), BONE, (1, 0.6), organic=0.3)
    r["shape"] = pk.shapes(r, P, P)
    s = human()
    r, V, T = piece(pk, "human_skull", s, (-1, 5.9, -0.7), (1, 8.7, 1.9), s.jaw)
    r["shape"] = pk.shapes(r, V, vnormals(V, T))
    pk.ON_HEAD["human_skull"] = V, T
    r["light"] = [*pk.game(s.eye).tolist(), s.r]


COUNT = [0]


def place(pk):
    """Quarter-layer cells, one after another; the last of the first layer is for loose bones."""
    if COUNT[0] == 3:
        COUNT[0] = 4
    i = COUNT[0]
    L = pk.layer(f"bones_{i // 4}")
    H = pk.S // 2
    return L, (i % 4 % 2 * H + 3, i % 4 // 2 * H + 3, H - 6)


def under(P, V, F, gap):
    """Bone that comes nearer to the skin than `gap`, or through it, goes back in."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree

    skin = BVHTree.FromPolygons([Vector(p) for p in V], [list(map(int, q)) for q in F])
    P = np.array(P, float)
    for _ in range(2):
        for p in P:
            at, n, _, _ = skin.find_nearest(Vector(p))
            deep = -(Vector(p) - at).dot(n)
            if deep < gap:
                p -= np.array(n) * min(gap - deep, 0.25)
    return P


def fit_people(pk, heads):
    """The shared human skull drawn into each person's own face."""
    import faces
    import shapes
    from heads import canonical, joint
    from scipy.spatial import cKDTree

    V, T = pk.ON_HEAD["human_skull"]
    ids, F = pk.head_topology()
    N = canonical()
    tree = cKDTree(N[ids])
    pk.SKULL_IN = {}
    for n in faces.PEOPLE:
        U = faces.person(n)
        P = V + shapes.carried(V, (U - N)[ids], tree, 12, 2.0, 3.0)
        P = under(P, U[ids], tris(F), 0.045)
        pk.SKULL_IN[n] = P
        c = np.array([0, joint(U, "head")[1], joint(U, "head")[2]])
        heads[n]["pieces"]["human_skull"] = pk.shapes(pk.PIECES["human_skull"], P - c, vnormals(P, T))


def piece(pk, name, s, lo, hi, jaw, skin=None):
    V, F = s.mesh(lo, hi)
    V, F = pk.simplify(V, F, 3600)
    F = [list(map(int, q)) for q in F]
    if skin:
        V = under(V, *skin, 0.03)
    uv = pk.unwrap(V, F)
    L, rect = place(pk)
    COUNT[0] += 1
    b = cloth.bake(V, F, uv, pk.S, rect)
    x, y, w = map(int, rect)
    cell = np.s_[y : y + w, x : x + w]
    part = {k: b[k][cell] for k in ("pos", "nr")}
    pk.LAYERS[L][1][cell] = paint(s, part)
    W = np.zeros((len(V), len(pk.BONES)), "f4")
    j = np.asarray(jaw(V))
    W[:, pk.BI["jaw"]], W[:, pk.BI["head"]] = j, 1 - j
    return pk.add_piece(name, V, F, uv, W, "bone", L, rect, BONE, (1, 0.10), organic=0.1), V, tris(F)
