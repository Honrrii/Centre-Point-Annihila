"""Heads for every person: one mesh, one UV layout, many faces.

A head is a set of MakeHuman (CC0) target weights. All heads share the vertex
order, so one painted map fits them all: the paint is laid out on the canonical
head, and any other face carries it along with its own shape.

Units are decimetres, y up, the face looks along +z.
"""
import functools
import os

import numpy as np

import mh
from mh import load_obj
from rast import raster, tris, vnormals

v, vt, f, ft, fg = load_obj()
G = {g: [q for q, x in zip(f, fg) if x == g] for g in set(fg)}
BODY = tris(G["body"])
EYE_Y = 7.24
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


@functools.lru_cache(None)
def moved(kind, name):
    """A target as (vertex numbers, offsets), kept on disk because the text is slow to read."""
    p = "targets/" + (kind + name).replace("/", "_") + ".npz"
    if not os.path.exists(p):
        d = (mh.fu if kind == "fu:" else mh.target)(name)
        i = np.flatnonzero(np.abs(d).max(1) > 0)
        os.makedirs("targets", exist_ok=True)
        np.savez(p, i=i, d=d[i])
    z = np.load(p)
    return z["i"], z["d"]


def joint(U, g):
    return U[np.unique(np.concatenate([np.array(q) for q in G["joint-" + g]]))].mean(0)


def blend(weights):
    """Sum of targets. 'x/l-…' also moves the right side; 'fu:…' is a face unit."""
    d = np.zeros_like(v)
    for n, a in weights.items():
        names = [("fu:", n[3:])] if n.startswith("fu:") else [("", n)]
        if "/l-" in n:
            names.append(("", n.replace("/l-", "/r-")))
        for q in names:
            i, m = moved(*q)
            d[i] += a * m
    return d


def macro(sex="female", age="young", ancestry=(0.62, 0.23, 0.15), ideal=0.9):
    """MakeHuman's starting body for a sex and age. `ancestry` weighs its three
    face sets (caucasian, asian, african) and always sums to one."""
    M = "macrodetails/"
    d = {M + f"{n}-{sex}-{age}": a for n, a in zip(("caucasian", "asian", "african"), ancestry)}
    d[M + f"universal-{sex}-{age}-averagemuscle-averageweight"] = 1.0
    if ideal:
        d[M + f"proportions/{sex}-{age}-averagemuscle-averageweight-idealproportions"] = ideal
    return d


def bigger_eyes(U, scale, radius=0.27):
    """The stylised part: eyeball, lids and socket grow together."""
    for g in ("l-eye", "r-eye"):
        c = joint(U, g) + [0, 0, 0.12]
        d = np.linalg.norm((U - c) * [1, 1.25, 0.9], axis=1)
        U = U + (U - c) * ((scale - 1) * np.exp(-((d / radius) ** 4)))[:, None]
    return U


def make(weights, eyes=1.2):
    return bigger_eyes(v + blend(weights), eyes)


def register(U, scale):
    """Scale about the point between the eyes and put it at EYE_Y."""
    c = (joint(U, "l-eye") + joint(U, "r-eye")) / 2
    return (U - c) * scale + [0, EYE_Y, c[2] * scale]


HERO = {
    "nose/nose-hump-decr": 0.35,
    "nose/nose-scale-horiz-decr": 0.45,
    "nose/nose-point-width-decr": 0.4,
    "nose/nose-point-up": 0.25,
    "mouth/mouth-upperlip-volume-incr": 0.75,
    "mouth/mouth-lowerlip-volume-incr": 0.6,
    "mouth/mouth-cupidsbow-incr": 0.4,
    "mouth/mouth-scale-horiz-incr": 0.15,
    "cheek/l-cheek-bones-incr": 0.55,
    "cheek/l-cheek-volume-decr": 0.25,
    "eyes/l-eye-scale-incr": 0.95,
    "eyes/l-eye-corner2-up": 0.45,
    "chin/chin-prominent-incr": 0.45,
    "chin/chin-width-decr": 0.65,
    "chin/chin-bones-decr": 0.2,
    "head/head-fat-decr": 0.25,
    "head/head-oval": 0.3,
    "head/head-scale-vert-incr": 0.1,
    "neck/neck-scale-horiz-decr": 0.45,
    "neck/neck-scale-vert-incr": 0.45,
    "fu:browDownLeft": 0.12,
    "fu:browDownRight": 0.12,
    "fu:mouthSmileLeft": 0.14,
    "fu:mouthSmileRight": 0.14,
    "fu:eyeBlinkLeft": 0.08,
    "fu:eyeBlinkRight": 0.08,
}


def liora(extra=None):
    w = {**macro(), **HERO}
    for k, a in (extra or {}).items():
        w[k] = w.get(k, 0) + a
    return make(w)


def canonical():
    """The head all face paint is drawn on: Liora's, eyes at EYE_Y."""
    cache = "canonical.npy"
    if not os.path.exists(cache):
        np.save(cache, register(liora(), 1.085))
    return np.load(cache)


# ---------------------------------------------------------------- UV layout
ZC = 0.25
Y0, Y1 = 4.7, 8.5


def huv(P):
    """A cylinder around the head, with the face given half as much room again."""
    a = np.arctan2(P[..., 0], P[..., 2] - ZC) / np.pi
    return np.stack([0.5 + 0.5 * a * (1.5 - 0.5 * np.abs(a)), (P[..., 1] - Y0) / (Y1 - Y0)], -1)


def corner_uv(uv, q):
    a = uv[q].copy()
    if np.ptp(a[:, 0]) > 0.5:
        a[:, 0] = np.where(a[:, 0] < 0.5, a[:, 0] + 1, a[:, 0])
    return a


def maps(S=2048):
    """Per texel of the head paint: position, normal, occlusion, ridge/cavity."""
    cache = f"headmap_{S}.npz"
    if os.path.exists(cache):
        return dict(np.load(cache))
    import bpy  # noqa: F401  (makes mathutils importable)
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree

    N = canonical()
    keep = (N[BODY][:, :, 1] > 4.6).all(1) & (np.abs(N[BODY][:, :, 0]) < 1.7).all(1)
    F = BODY[keep]
    n = vnormals(N, F)
    used = np.unique(F)
    E = np.unique(np.sort(np.r_[F[:, :2], F[:, 1:], F[:, [2, 0]]], 1), axis=0)

    def relax(P, times):
        P = P.copy()
        for _ in range(times):
            s, k = np.zeros_like(P), np.zeros(len(P))
            for a, b in ((0, 1), (1, 0)):
                np.add.at(s, E[:, a], P[E[:, b]])
                np.add.at(k, E[:, a], 1)
            P[used] = 0.5 * P[used] + 0.5 * (s[used] / k[used, None])
        return P

    # how far a point stands above (+) or below (-) its smoothed surroundings
    fine = ((N - relax(N, 6)) * n).sum(1)
    broad = ((N - relax(N, 45)) * n).sum(1)
    tree = BVHTree.FromPolygons([Vector(p) for p in N], [list(map(int, q)) for q in F])
    rng = np.random.default_rng(1)
    D = rng.normal(size=(72, 3))
    D /= np.linalg.norm(D, axis=1)[:, None]
    ao = np.ones(len(N))
    for i in used:
        d = D[(D @ n[i]) > 0.08]
        o = Vector(N[i] + n[i] * 0.012)
        ao[i] = 1 - np.mean([(tree.ray_cast(o, Vector(k), 1.1)[0] is not None) * (k @ n[i]) * 1.6 for k in d])
    A = np.concatenate([N[F], n[F], ao[F][..., None], fine[F][..., None], broad[F][..., None]], 2)
    uv = np.array([corner_uv(huv(N), q) for q in F])
    rad = np.hypot(N[F][:, :, 0], N[F][:, :, 2] - ZC)
    P = np.concatenate([uv * [S, -S] + [0, S], rad[:, :, None]], 2).reshape(-1, 3)
    idx = np.arange(len(P)).reshape(-1, 3)
    _, o, ID = raster(np.r_[P, P - [S, 0, 0]], np.r_[idx, idx + len(P)], np.r_[A, A], S, S)
    o = o.astype("f4")
    m = dict(pos=o[..., :3], nr=o[..., 3:6], ao=o[..., 6], fine=o[..., 7], broad=o[..., 8], m=ID >= 0)
    np.savez(cache, **m)
    return m
