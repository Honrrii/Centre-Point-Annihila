"""The bodies of the town's constructs: dressed blocks hung on a core of packed
earth, with moss where rain settles. They wear no clothes, so this is all of them.

Every block is a box with its corners struck off by the chisel, belongs to one
bone and moves with it alone. Lengths are in metres on the build's own joints.
"""
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

import cloth
import hairs
from bodies import ORDER, SKIN
from garments import smoother
from heads import G, ss
from rast import tris, vnormals

BUILD = "built"
FUR = 9


def _sphere(n=22):
    """A cube's grid blown up to a ball: directions and triangles."""
    g = np.tan(np.linspace(-np.pi / 4, np.pi / 4, n + 1))
    D, F = [], []
    for ax in range(3):
        for s in (1, -1):
            a, b = np.meshgrid(g, g, indexing="ij")
            p = np.zeros((n + 1, n + 1, 3))
            p[..., ax], p[..., (ax + 1) % 3], p[..., (ax + 2) % 3] = s, a, b
            k = len(D) * (n + 1) ** 2
            D.append(p.reshape(-1, 3))
            for i in range(n):
                for j in range(n):
                    q = [k + i * (n + 1) + j, k + (i + 1) * (n + 1) + j, k + (i + 1) * (n + 1) + j + 1, k + i * (n + 1) + j + 1]
                    F.append(q if s > 0 else q[::-1])
    D = np.concatenate(D)
    D /= np.linalg.norm(D, axis=1, keepdims=True)
    _, first, inv = np.unique(np.round(D, 6), axis=0, return_index=True, return_inverse=True)
    inv = inv.ravel()
    return D[first], [t for q in F for t in ([int(inv[q[0]]), int(inv[q[1]]), int(inv[q[2]])], [int(inv[q[0]]), int(inv[q[2]]), int(inv[q[3]])])]


BALL = _sphere()


def block(half, seed, cuts=9, rough=0.03):
    """A stone round the origin: flat faces, struck corners, edges worn round."""
    rng = np.random.default_rng(seed)
    D, F = BALL
    half = np.asarray(half, float)
    N, h = [], []
    for ax in range(3):
        for s in (1, -1):
            n = np.zeros(3)
            n[ax] = s
            n = n + rng.normal(size=3) * 0.07
            N.append(n / np.linalg.norm(n))
            h.append(half[ax] * rng.uniform(0.94, 1.04))
    for i in range(cuts):
        c = rng.choice([-1, 1], 3) * (rng.uniform(size=3) < 0.75)
        if not c.any():
            continue
        n = c / half + rng.normal(size=3) * 0.15 / half
        n /= np.linalg.norm(n)
        N.append(n)
        h.append((np.abs(n) * half).sum() * rng.uniform(0.74, 0.86))
    k = np.maximum(D @ np.array(N).T, 1e-4) / np.array(h)
    r = 1 / (k ** 26).sum(1) ** (1 / 26.0)
    P = D * r[:, None]
    P += D * (rough * half.min() * (cloth.vn((P / half.max() * 5 + seed * 7 + 50)[None].astype("f4"), 3)[0] - 0.5))[:, None]
    return P, F


def _frame(y, z):
    y = y / np.linalg.norm(y)
    z = z - y * (z @ y)
    z /= np.linalg.norm(z)
    return np.stack([np.cross(y, z), y, z], 1)


def blocks(fig):
    """(bone, centre, axes, half size) of every stone, left and right alike but never twins."""
    J, z = fig.J, fig.size
    bare = BVHTree.FromPolygons([Vector(p) for p in fig.U], [list(q) for q in G["body"]])
    out = []

    def lay(bone, frm, d, half, y=(0, 1, 0), sunk=0.62, face=None):
        """A stone where the line from inside the body along `d` comes out of it."""
        d = np.asarray(d, float) / np.linalg.norm(d)
        half = np.asarray(half, float) * z
        frm = np.asarray(frm, float)
        hit = (fig.trunk if bone.startswith(("spine", "pelvis")) else bare).ray_cast(Vector(frm + d * 0.5 * z), Vector(-d), 0.5 * z)[0]
        r = np.linalg.norm(np.array(hit) - frm) if hit is not None else 0.08 * z
        out.append((bone, frm + d * (r * (0.94 if "calf" not in bone else 0.84) - half[2] * sunk), _frame(np.asarray(y, float), d if face is None else np.asarray(face, float)), half))

    j = lambda b: J[b][0]
    neck, chest, belly, low, hip = (j(b) for b in ("neck_01", "spine_03", "spine_02", "spine_01", "pelvis"))
    w = j("upperarm_l")[0]  # half the width between the shoulders
    at = lambda y, x=0.0: np.array([x * w, y, chest[2]])
    top = neck[1] - 0.105 * z
    for s in (1, -1):
        lay("spine_03", at(top, s * 0.44), (s * 0.18, 0.06, 1), (0.094, 0.090, 0.060), (s * -0.12, 1, -0.05))
        lay("spine_03", at(top - 0.01 * z, s * 0.46), (s * -0.10, 0.05, -1), (0.100, 0.120, 0.055), (s * -0.08, 1, 0.08))
        lay("spine_03", at(top + 0.02 * z, s * 0.62), (s * 0.10, 1, 0.05), (0.075, 0.085, 0.040), (0, 0, -1), 0.7)
        lay("spine_03", at(top - 0.115 * z, s * 0.36), (s * 0.35, -0.05, 1), (0.082, 0.050, 0.046), (s * 0.10, 1, 0))
        lay("spine_03", at(top - 0.145 * z, s * 0.42), (s * -0.12, 0, -1), (0.086, 0.052, 0.044), (s * 0.07, 1, 0))
        lay("spine_03", at(top - 0.085 * z, s * 0.3), (s, 0, 0.05), (0.080, 0.080, 0.044), (s * -0.14, 1, 0))
        lay("spine_02", at(belly[1] + 0.055 * z, s * 0.2), (s, 0, 0.25), (0.085, 0.078, 0.050), (s * -0.10, 1, 0))
        lay("spine_01", at(low[1] + 0.005 * z, s * 0.2), (s, 0, 0.10), (0.090, 0.052, 0.046), (s * 0.10, 1, 0))
        lay("pelvis", at(hip[1] - 0.005 * z, s * 0.3), (s, 0, 0.15), (0.088, 0.080, 0.050), (s * 0.12, 1, 0))
    lay("spine_03", at(top - 0.055 * z), (0, 0, 1), (0.046, 0.056, 0.040), sunk=0.45)
    lay("spine_02", at(belly[1] + 0.065 * z, 0.27), (0.12, 0, 1), (0.078, 0.052, 0.046), (0.05, 1, 0))
    lay("spine_02", at(belly[1] + 0.060 * z, -0.30), (-0.12, 0, 1), (0.072, 0.056, 0.048), (-0.04, 1, 0))
    lay("spine_01", at(low[1] + 0.030 * z, 0.05), (0, 0, 1), (0.118, 0.044, 0.050), (-0.04, 1, 0))
    lay("spine_02", at(belly[1] + 0.030 * z), (0, 0, -1), (0.120, 0.080, 0.046), (-0.03, 1, 0))
    lay("spine_01", at(low[1] - 0.010 * z), (0, 0, -1), (0.100, 0.042, 0.042), (0.05, 1, 0))
    lay("pelvis", at(hip[1] + 0.010 * z), (0, -0.05, 1), (0.112, 0.056, 0.046), (0.03, 1, 0))
    lay("pelvis", at(hip[1] - 0.090 * z), (0, -0.10, 1), (0.054, 0.062, 0.044), sunk=0.5)
    lay("pelvis", at(hip[1] - 0.030 * z), (0, -0.05, -1), (0.115, 0.090, 0.050))
    for a in (-62, -20, 22, 64, 128, 180, 232):  # a broken ring round the neck
        d = np.array([np.sin(np.radians(a)), 0, np.cos(np.radians(a))])
        lay("spine_03", neck + [0, (0.012 - 0.022 * (d[2] > 0)) * z, 0], d, (0.044, 0.036, 0.028), np.array([0, 1, 0]) + d * 0.3, -0.1)
    for s, side in ((1, "l"), (-1, "r")):
        a, b, c = (j(f"{q}_{side}") for q in ("upperarm", "lowerarm", "hand"))
        lay("upperarm_" + side, a + (b - a) * 0.10, (s * 0.75, 0.66, 0.0), (0.104, 0.092, 0.066), (0, 0, 1), 0.55)
        lay("upperarm_" + side, a + (b - a) * 0.12, (s * 0.35, -0.10, 1), (0.066, 0.076, 0.036), a - b)
        ax = (b - a) / np.linalg.norm(b - a)
        out_ = np.cross(ax, [0, 0, 1.0]) * -s
        lay("upperarm_" + side, a + (b - a) * 0.66, out_ + [0, 0, 0.45], (0.058, 0.072, 0.034), a - b)
        lay("upperarm_" + side, a + (b - a) * 0.70, out_ * 0.3 - [0, 0, 1], (0.056, 0.066, 0.034), a - b)
        ax = (c - b) / np.linalg.norm(c - b)
        out_ = np.cross(ax, [0, 0, 1.0]) * -s
        for t, d, h in ((0.36, out_ + [0, 0, 0.3], (0.056, 0.086, 0.034)), (0.44, [0, 0, 1] - 0.35 * out_, (0.050, 0.078, 0.030)), (0.40, -0.35 * out_ - [0, 0, 1], (0.052, 0.080, 0.030)), (0.82, out_ + [0, 0, 0.5], (0.046, 0.030, 0.022)), (0.80, out_ - [0, 0, 0.9], (0.042, 0.032, 0.022))):
            lay("lowerarm_" + side, b + (c - b) * t, d, h, b - c)
        a, b, c = (j(f"{q}_{side}") for q in ("thigh", "calf", "foot"))
        for t, d, h in ((0.42, (0.10 * s, 0.05, 1), (0.078, 0.118, 0.046)), (0.44, (s, 0, 0.05), (0.078, 0.122, 0.040)), (0.50, (0, 0, -1), (0.080, 0.112, 0.044)), (0.66, (-s, 0, 0), (0.060, 0.072, 0.030))):
            lay("thigh_" + side, a + (b - a) * t, d, h, a - b)
        lay("calf_" + side, b, (0.1 * s, 0, 1), (0.056, 0.050, 0.036), a - c, 0.35)
        for t, d, h in ((0.46, (0.2 * s, 0, 1), (0.060, 0.104, 0.038)), (0.42, (s, 0, -0.15), (0.062, 0.112, 0.036)), (0.40, (-0.1 * s, 0, -1), (0.066, 0.108, 0.040)), (0.42, (-s, 0, 0.0), (0.056, 0.096, 0.032)), (0.90, (0.3 * s, 0, 1), (0.056, 0.036, 0.030)), (0.90, (0, 0, -1), (0.056, 0.036, 0.030))):
            lay("calf_" + side, b + (c - b) * t, d, h, b - c)
        toe = j("ball_" + side)
        out.append(("foot_" + side, (c * 0.45 + toe * 0.55) * [1, 0, 1] + [0, 0.066 * z, 0], _frame(np.array([0, 1, 0.42]), np.array([0, -0.42, 1])), np.array([0.066, 0.036, 0.074]) * z))
    return out


def body(fig, simplify, each=130):
    """All stones as one surface: points, triangles, the bone of each point."""
    P, F, B, n = [], [], [], 0
    for i, (bone, at, R, half) in enumerate(blocks(fig)):
        p, f = block(half, i + 3)
        p, f = simplify(p, f, each if half.max() > 0.08 * fig.size else each * 0.6)
        P.append(p @ R.T + at)
        F += [[int(a) + n for a in q] for q in f]
        B += [bone] * len(p)
        n += len(p)
    return np.concatenate(P), F, B


def core(fig):
    """What the stones hang on: the body drawn in toward its bones until no muscle shows."""
    trunk = [ORDER.index(b) for b in ORDER if b.startswith(("spine", "pelvis", "thigh", "clavicle", "calf", "upperarm"))]
    own = SKIN[:, trunk].sum(1)
    faces = [list(map(int, q)) for q in G["body"] if own[list(q)].mean() > 0.6]
    ids = np.unique(np.concatenate(faces))
    new = np.full(len(fig.U), -1)
    new[ids] = np.arange(len(ids))
    F = [[int(new[a]) for a in q] for q in faces]
    P, W = fig.U[ids], SKIN[ids]
    mid = np.zeros_like(P)
    for i, b in enumerate(ORDER):
        h, t = fig.J[b]
        k = np.clip((P - h) @ (t - h) / ((t - h) @ (t - h)), 0, 1)
        mid += W[:, i : i + 1] * (h + (t - h) * k[:, None])
    deep = 0.26 + 0.14 * W[:, [i for i, b in enumerate(ORDER) if b.startswith(("thigh", "calf", "upperarm"))]].sum(1)
    P = P + (mid - P) * deep[:, None]
    return smoother(len(P), F)(P, 14), F, W


def moss(fig):
    """Leaves and hanging moss on the shoulders, the back and one hip."""
    H = hairs.Hair(0.12, wild=False)
    rng = np.random.default_rng(12)
    W = []
    for bone, at, R, half in blocks(fig):
        if bone not in ("spine_03", "upperarm_l", "upperarm_r", "pelvis") or at[1] < fig.J["pelvis"][0][1]:
            continue
        top = np.argmax(np.abs(R[1]) * half)
        for _ in range(int(rng.integers(3, 6)) if half.max() > 0.07 * fig.size else 1):
            q = rng.uniform(-0.8, 0.8, 3) * half
            q[top] = np.sign(R[1, top]) * half[top] * 0.93
            p = at + R @ q
            d = np.array([p[0] - at[0], 0, p[2] - at[2]])
            d = d / (np.linalg.norm(d) + 1e-6) + rng.normal(size=3) * 0.35 * [1, 0, 1]
            ln = rng.uniform(0.030, 0.062) * fig.size
            before = sum(len(x) for x in H.P)
            H.lock([p, p + d * ln * 0.55 + [0, ln * 0.22, 0], p + d * ln - [0, ln * 0.45, 0]], 0.0105 * fig.size, th=0.003 * fig.size, n=4, seg=3, root=0.3, tip=0.05, peak=0.45, cen=p - [0, 0.05, 0], strip=int(rng.integers(0, 6)))
            W += [bone] * (sum(len(x) for x in H.P) - before)
    d = H.done(shade=False)
    return d["P"], d["F"], d["uv"], W


def paint(b, own=1.0):
    """Value, lichen, moss. `own` is 0 on the earth between the stones."""
    P = b["pos"] * 10.0
    n = lambda f, k: cloth.vn((P * f + 40 + 13 * k).astype("f4"), 3) - 0.5
    g = 0.5 * n(2.2, 1) + 0.3 * n(6, 2) + 0.2 * n(17, 3)
    crack = np.abs(n(1.9, 4) + 0.3 * n(6, 5))
    chip = np.clip(b["cav"] * 9, -0.3, 0.3)
    val = 0.47 + 0.09 * b["nr"][..., 1] + 0.60 * g + 0.75 * chip - 0.20 * ss(0.016, 0.0, crack)
    strokes = np.abs(np.sin((P[..., 1] * 0.8 + P[..., 0] * 0.6 + 0.8 * n(1.2, 8)) * 9))  # the mason's chisel
    val = val - 0.05 * ss(0.25, 0.0, strokes) * ss(-0.05, 0.15, n(1.1, 9))
    lichen = 0.7 * ss(0.10, 0.22, n(3.1, 6)) * ss(-0.2, 0.4, b["nr"][..., 1])
    green = ss(0.30, 0.52, 0.50 * b["nr"][..., 1] + 0.9 * n(1.6, 7) - 0.8 * chip)
    val = cloth.steps(val, g, 7)
    val = val * (1 - 0.25 * green * (n(24, 10) > 0))
    earth = 0.20 + 0.35 * g
    return np.stack([val * own + earth * (1 - own), lichen * own, np.maximum(green * own, 0.45 * (1 - own) * ss(-0.1, 0.2, n(4, 11)))], -1)


def write(pk, builds, built):
    fig = built[BUILD][0]
    S = pk.S
    lay = pk.layer("stone_body")
    P, F, B = body(fig, pk.simplify)
    uv = pk.unwrap(P, F)
    w = int(S * 0.80)
    rect = (3, 3, w - 6)
    b = cloth.bake(P, F, uv, S, rect)
    pk.LAYERS[lay][1][b["cell"]] = np.clip(paint(b), 0, 1)[b["cell"]]
    W = np.zeros((len(P), len(pk.BONES)), "f4")
    W[np.arange(len(P)), [pk.BI[k] for k in B]] = 1
    rec = pk.add_piece("stone_body", P, F, uv, W, "body", lay, rect, 4, (1, 0.12), ao=hairs.openness(P, F, 0.12))
    builds[BUILD]["pieces"]["stone_body"] = pk.shapes(rec, P, vnormals(P, tris(F)))

    P, F, W = core(fig)
    uv = pk.unwrap(P, F)
    rect = (w + 2, 3, S - w - 6)
    b = cloth.bake(P, F, uv, S, rect)
    pk.LAYERS[lay][1][b["cell"]] = np.clip(paint(b, 0.0), 0, 1)[b["cell"]]
    rec = pk.add_piece("stone_core", P, F, uv, pk.wide(W), "body", lay, rect, 4, (min(1.0, 1500 / len(tris(F))), 0.03))
    builds[BUILD]["pieces"]["stone_core"] = pk.shapes(rec, P, vnormals(P, tris(F)))

    P, F, uv, B = moss(fig)
    W = np.zeros((len(P), len(pk.BONES)), "f4")
    W[np.arange(len(P)), [pk.BI[k] for k in B]] = 1
    rec = pk.add_piece("stone_moss", P, F, uv, W, "body", pk.layer("hair"), (0, 0, S), FUR, (1,), organic=0.85)
    builds[BUILD]["pieces"]["stone_moss"] = pk.shapes(rec, P, vnormals(P, tris(F)))
