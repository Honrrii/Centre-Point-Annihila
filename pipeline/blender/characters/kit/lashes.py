"""Eyelashes: small curved blades along the upper lid, which blink with it.

Their roots are points on the canonical head's triangles, so any other face, and
anything a face slider does, carries them along.
"""
import functools

import numpy as np

from face import UPPER_LID
from heads import BODY, canonical

EACH = 15  # to an eye; every one has five points


@functools.lru_cache(None)
def roots():
    """Triangles of the canonical head and where on them each lash stands; which
    side it is on; and how far out along the lid, 0 to 1."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree

    N = canonical()
    F = BODY[(N[BODY][:, :, 1] > 6.9).all(1) & (N[BODY][:, :, 1] < 7.6).all(1) & (N[BODY][:, :, 2] > 0.6).all(1)]
    tree = BVHTree.FromPolygons([Vector(p) for p in N], F.tolist())
    tri, bary, side, along = [], [], [], []
    for s in (1, -1):
        for t in np.linspace(0, 1, EACH):
            ax = 0.155 + 0.345 * t
            p, _, i, _ = tree.ray_cast(Vector((s * ax, float(UPPER_LID(ax)) + 0.006, 3.0)), Vector((0, 0, -1)))
            a, b, c = N[F[i]]
            w = np.linalg.lstsq(np.stack([b - a, c - a], 1), np.array(p) - a, rcond=None)[0]
            tri.append(F[i])
            bary.append([1 - w.sum(), *w])
            side.append(s)
            along.append(t)
    return np.array(tri), np.array(bary), np.array(side), np.array(along)


def carried(U):
    """Whatever is known at the head's points (places, offsets), at each lash's five."""
    tri, bary, _, _ = roots()
    return np.repeat(np.einsum("ij,ijk->ik", bary, U[tri]), 5, 0)


def points(U, long=1.0):
    _, _, side, t = roots()
    P = carried(U).reshape(-1, 5, 3)
    root = P[:, 0]
    lid = np.gradient(root.reshape(2, EACH, 3), axis=1).reshape(-1, 3)
    lid /= np.linalg.norm(lid, axis=1, keepdims=True)
    d = np.stack([side * (1.15 * t - 0.42), 0.10 + 0.25 * t, np.full(len(t), 0.9)], 1)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    L = long * (0.048 + 0.044 * np.sin(np.pi * (0.12 + 0.75 * t)) + 0.012 * np.cos(9 * t * EACH))[:, None]
    up = np.array([0, 1.0, 0])
    half = root + d * L * 0.60 + up * L * 0.05
    P[:, 0], P[:, 1] = root - lid * 0.0085 - d * 0.012, root + lid * 0.0085 - d * 0.012
    P[:, 2], P[:, 3] = half - lid * 0.0055, half + lid * 0.0055
    P[:, 4] = root + d * L * 0.90 + up * L * 0.38
    return P.reshape(-1, 3)


FACES = [f for i in range(2 * EACH) for f in ([5 * i, 5 * i + 1, 5 * i + 3, 5 * i + 2], [5 * i + 2, 5 * i + 3, 5 * i + 4])]
