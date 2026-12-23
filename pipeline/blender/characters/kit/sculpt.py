"""Clay for heads that no human mesh can become: blended solids, then a mesh.

Shapes are listed as rows and mirrored in x. Space and size are those of
heads.canonical(): decimetres, y up, eyes near y 7.24, face along +z.
"""
import numpy as np
from numba import njit, prange
from skimage.measure import marching_cubes


def turn(x=0.0, y=0.0, z=0.0):
    """Rotation by degrees about x, then y, then z."""
    a, b, c = np.radians([x, y, z])
    X = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    Y = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]])
    Z = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return Z @ Y @ X


@njit(cache=True)
def _field(rows, x, y, z):
    d = 1e3
    for r in rows:
        kind, op, k = r[0], r[1], r[2]
        px, py, pz = (abs(x) if r[3] > 0 else x) - r[4], y - r[5], z - r[6]
        if kind == 0:  # ellipsoid with radii r[7:10], turned by r[10:19]
            a = r[10] * px + r[13] * py + r[16] * pz
            b = r[11] * px + r[14] * py + r[17] * pz
            c = r[12] * px + r[15] * py + r[18] * pz
            k0 = np.sqrt((a / r[7]) ** 2 + (b / r[8]) ** 2 + (c / r[9]) ** 2)
            k1 = np.sqrt((a / r[7] ** 2) ** 2 + (b / r[8] ** 2) ** 2 + (c / r[9] ** 2) ** 2)
            s = k0 * (k0 - 1) / max(k1, 1e-9) if k0 > 1e-6 else -min(r[7], r[8], r[9])
        else:  # tapering limb from r[4:7] to r[7:10], radii r[10], r[11]
            bx, by, bz = r[7] - r[4], r[8] - r[5], r[9] - r[6]
            t = min(1.0, max(0.0, (px * bx + py * by + pz * bz) / (bx * bx + by * by + bz * bz)))
            s = np.sqrt((px - bx * t) ** 2 + (py - by * t) ** 2 + (pz - bz * t) ** 2) - (r[10] + (r[11] - r[10]) * t)
        if op == 0:
            h = max(k - abs(d - s), 0.0) / k
            d = min(d, s) - h * h * k * 0.25
        else:
            h = max(k - abs(-s - d), 0.0) / k
            d = max(d, -s) + h * h * k * 0.25
    return d


@njit(parallel=True, cache=True)
def field(rows, P):
    out = np.zeros(len(P))
    for i in prange(len(P)):
        out[i] = _field(rows, P[i, 0], P[i, 1], P[i, 2])
    return out


class Clay:
    def __init__(o):
        o.r = []

    def _add(o, row):
        o.r.append(np.r_[row, np.zeros(20 - len(row))])
        return o

    def ball(o, c, r, k=0.18, rot=None, cut=False, both=None):
        both = abs(c[0]) > 1e-6 if both is None else both
        r = (r, r, r) if np.isscalar(r) else r
        return o._add([0, int(cut), k, int(both), *c, *r, *(np.eye(3) if rot is None else rot).ravel()])

    def limb(o, a, b, ra, rb, k=0.18, cut=False, both=None):
        both = max(abs(a[0]), abs(b[0])) > 1e-6 if both is None else both
        return o._add([1, int(cut), k, int(both), *a, *b, ra, rb])

    def rows(o):
        return np.array(o.r)

    def at(o, P):
        return field(o.rows(), np.asarray(P, float))

    def mesh(o, lo, hi, h=0.034):
        ax = [np.arange(a, b, h) for a, b in zip(lo, hi)]
        g = np.stack(np.meshgrid(*ax, indexing="ij"), -1)
        d = o.at(g.reshape(-1, 3)).reshape(g.shape[:3])
        V, F, _, _ = marching_cubes(d, 0.0)
        V = V * h + lo
        return V, F

    def normal(o, P, e=0.01):
        n = np.stack([o.at(P + e * np.eye(3)[i]) - o.at(P - e * np.eye(3)[i]) for i in range(3)], 1)
        return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9)

    def shade(o, P, n):
        """How open the surface is: near 1 on ridges, low in folds."""
        s = 0
        for d, w in ((0.06, 0.35), (0.16, 0.35), (0.36, 0.30)):
            s = s + w * np.clip(o.at(P + n * d) / d, 0, 1.15)
        return s

    def surface_z(o, x, y, z0=3.0):
        """Front of the figure at x, y."""
        z = np.linspace(z0, -1, 400)
        d = o.at(np.c_[np.full(400, x), np.full(400, y), z])
        i = np.argmax(d < 0)
        return z[i]
