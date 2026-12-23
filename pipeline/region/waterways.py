"""Finds where a river would run, and how it steps down: calm reaches, rapids
and falls with a pool at the foot of each.

way() follows the low ground between two points. steps() turns the ground along
it into a water surface that never climbs. shape_land.py cuts the bed to match
and region_water.gd draws the same numbers, so water and land always agree.
"""
import numpy as np
from scipy.ndimage import gaussian_filter1d
from skimage.graph import route_through_array

FALL = 2.2       # metres: less than this in one place is a rapid, not a fall
GRAVITY = 9.8


def way(h, x0, z0, points, cell=4, floor=0.0):
    """A path through points along the valleys of h (one metre grid with corner x0, z0)."""
    low = h[::cell, ::cell]
    cost = (1 + np.maximum(low - floor, 0) / 9) ** 2
    out = []
    for a, b in zip(points, points[1:]):
        i = [(int(round((p[1] - z0) / cell)), int(round((p[0] - x0) / cell))) for p in (a, b)]
        path, _ = route_through_array(cost, i[0], i[1], fully_connected=True, geometric=True)
        out += path if not out else path[1:]
    p = np.array(out, float)[:, ::-1] * cell + (x0, z0)
    p[0], p[-1] = points[0], points[-1]
    for k in range(2):
        if len(p) > 8:  # round the grid's corners off, ends kept
            pad = np.vstack([2 * p[0] - p[8:0:-1], p, 2 * p[-1] - p[-2:-10:-1]])
            p = gaussian_filter1d(pad, 2.0, axis=0)[8:-8]
    return along(p, 1.0)


def along(p, step):
    r = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    n = max(2, int(round(r[-1] / step)) + 1)
    t = np.linspace(0, r[-1], n)
    return np.stack([np.interp(t, r, p[:, 0]), np.interp(t, r, p[:, 1])], 1)


def steps(ground, top, end, seed=1, calm=.05, tallest=11.0):
    """Water surface for each metre of the way, and the falls as (index, drop)."""
    rng = np.random.default_rng(seed)
    n = len(ground)
    want = np.minimum.accumulate(np.clip(gaussian_filter1d(ground, 5, mode="nearest"), end, top))
    want[0], want[-1] = top, end
    y = np.empty(n)
    y[0] = top
    falls = []
    size = rng.uniform(.4, 1) * tallest
    rest = 0
    for i in range(1, n):
        y[i] = max(y[i - 1] - calm, end)
        ahead = want[min(i + 5, n - 1)]
        if rest > 0:
            rest -= 1
        elif y[i] - ahead > size and i < n - 6:
            drop = min(y[i] - ahead + rng.uniform(0, 1.5), y[i] - end)
            if drop > FALL:
                falls.append((i, float(drop)))
                y[i] -= drop
                size = rng.uniform(.4, 1) * tallest
                rest = int(9 + drop * .6)
        elif y[i] - ahead > .4:
            y[i] = max(y[i] - .11, end)
    # Whatever is left over goes into one last fall well before the end.
    left = y[-1] - end
    if left > .05:
        i = max(1, n - 26)
        falls = [f for f in falls if f[0] < i - 6 or f[0] >= i]
        y[i:] = np.maximum(y[i:] - left, end)
        if left > FALL:
            falls.append((i, float(left)))
    return np.minimum.accumulate(y), sorted(falls)


def surface(points, y, falls, every=2):
    """Points the water passes, falls thrown clear of the rock: [x, y, z, white]."""
    out = []
    lips = dict(falls)
    skip = -1
    for i in range(len(points)):
        x, z = points[i]
        if i in lips:
            drop = lips[i]
            a = points[max(i - 3, 0)]
            b = points[min(i + 3, len(points) - 1)]
            d = (b - a) / max(np.hypot(*(b - a)), 1e-6)
            lip = points[max(i - 1, 0)]
            foot = y[i]
            speed = 1.9 + drop * .05
            long = (2 * drop / GRAVITY) ** .5
            n = max(4, int(drop / 1.6))
            out.append([*_at(lip, y[i - 1]), 0.])
            for k in range(1, n + 1):
                t = long * (k / n) ** .7
                q = lip + d * (.5 + speed * t)
                out.append([q[0], max(y[i - 1] - .5 * GRAVITY * t * t, foot), q[1], 1.])
            skip = i + int(np.ceil(.5 + speed * long)) + 1
        elif i > skip and (i % every == 0 or i == len(points) - 1) and i + 1 not in lips:
            out.append([x, y[i], z, 0.])
    return [[round(float(v), 2) for v in p] for p in out]


def _at(p, y):
    return float(p[0]), float(y), float(p[1])
