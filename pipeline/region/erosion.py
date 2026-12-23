"""Wears land the way water and gravity do, so hills get valleys that join up,
spurs between them and loose slopes at the foot of cliffs.

rivers() is the stream power law, solved downstream first (Braun and Willett,
2013), on a coarse grid: each pass finds where water runs, adds up how much
passes every point, and lowers the bed by how much and how steeply. slump() moves
ground off slopes too steep to hold it. Both only return new heights; the caller
decides where they count.
"""
import numpy as np
from numba import njit

DX = np.array([1, 1, 0, -1, -1, -1, 0, 1])
DZ = np.array([0, 1, 1, 1, 0, -1, -1, -1])
FAR = np.array([1, 2 ** .5, 1, 2 ** .5, 1, 2 ** .5, 1, 2 ** .5])


@njit(cache=True)
def _flood(h, sea):
    """Every point's way downhill, and the land with its hollows filled to the rim.

    A flood from the sea inland, lowest shore first, so hollows drain over their rim.
    """
    H, W = h.shape
    n = H * W
    to = np.full(n, -1, np.int64)
    level = h.copy().ravel()
    done = np.zeros(n, np.bool_)
    keys = np.empty(n + 1, np.float64)
    cells = np.empty(n + 1, np.int64)
    size = 0
    for c in range(n):
        z, x = c // W, c % W
        if sea[z, x] or z == 0 or x == 0 or z == H - 1 or x == W - 1:
            done[c] = True
            to[c] = c
            i = size
            size += 1
            while i:
                p = (i - 1) >> 1
                if keys[p] <= level[c]:
                    break
                keys[i] = keys[p]
                cells[i] = cells[p]
                i = p
            keys[i] = level[c]
            cells[i] = c
    while size:
        c = cells[0]
        size -= 1
        k, last = keys[size], cells[size]
        i = 0
        while True:
            q = 2 * i + 1
            if q >= size:
                break
            if q + 1 < size and keys[q + 1] < keys[q]:
                q += 1
            if keys[q] >= k:
                break
            keys[i] = keys[q]
            cells[i] = cells[q]
            i = q
        keys[i] = k
        cells[i] = last
        z, x = c // W, c % W
        for d in range(8):
            a, b = z + DZ[d], x + DX[d]
            if a < 0 or b < 0 or a >= H or b >= W:
                continue
            e = a * W + b
            if done[e]:
                continue
            done[e] = True
            to[e] = c
            level[e] = max(level[e], level[c] + 1e-4)
            i = size
            size += 1
            while i:
                p = (i - 1) >> 1
                if keys[p] <= level[e]:
                    break
                keys[i] = keys[p]
                cells[i] = cells[p]
                i = p
            keys[i] = level[e]
            cells[i] = e
    return to, level.reshape(H, W)


@njit(cache=True)
def _steepest(h, to):
    """The steepest way down the filled land, which can never run in a circle."""
    H, W = h.shape
    for z in range(1, H - 1):
        for x in range(1, W - 1):
            c = z * W + x
            if to[c] == c:
                continue
            best = 0.
            for d in range(8):
                fall = (h[z, x] - h[z + DZ[d], x + DX[d]]) / FAR[d]
                if fall > best:
                    best = fall
                    to[c] = (z + DZ[d]) * W + x + DX[d]


@njit(cache=True)
def _pass(h, to, order, hard, cell, strength):
    H, W = h.shape
    f = h.ravel()
    area = np.full(H * W, cell * cell)
    for i in range(len(order) - 1, -1, -1):
        c = order[i]
        if to[c] != c:
            area[to[c]] += area[c]
    for i in range(len(order)):
        c = order[i]
        r = to[c]
        if r == c or f[r] >= f[c]:
            continue
        dx, dz = abs(c % W - r % W), abs(c // W - r // W)
        k = strength * hard[c // W, c % W] * area[c] ** .5 / (cell * (2 ** .5 if dx and dz else 1.))
        f[c] = (f[c] + k * f[r]) / (1 + k)
    return area


@njit(cache=True)
def _slump(h, cell, hold, times):
    H, W = h.shape
    for _ in range(times):
        move = np.zeros_like(h)
        for z in range(1, H - 1):
            for x in range(1, W - 1):
                for d in range(8):
                    a, b = z + DZ[d], x + DX[d]
                    over = h[z, x] - h[a, b] - hold[z, x] * cell * FAR[d]
                    if over > 0:
                        move[z, x] -= over * .06
                        move[a, b] += over * .06
        h = h + move
    return h


def _order(to):
    """Downstream before upstream, for any tree of ways down."""
    n = len(to)
    head = np.argsort(to, kind="stable")
    starts = np.searchsorted(to[head], np.arange(n + 1))
    return _walk(to, head, starts)


@njit(cache=True)
def _walk(to, head, starts):
    n = len(to)
    out = np.empty(n, np.int64)
    k = 0
    for c in range(n):
        if to[c] == c:
            out[k] = c
            k += 1
    i = 0
    while i < k:
        c = out[i]
        i += 1
        for j in range(starts[c], starts[c + 1]):
            if head[j] != c:
                out[k] = head[j]
                k += 1
    return out[:k]


def rivers(h, sea, hard, cell, strength=.006, passes=24, hold=None):
    """Worn heights, and the area of land draining through each point (square metres)."""
    h = h.astype(np.float64).copy()
    area = None
    for i in range(passes):
        to, filled = _flood(h, sea)
        _steepest(filled, to)
        order = _order(to)
        area = _pass(h, to, order, hard, cell, strength)
        if hold is not None:
            h = _slump(h, cell, hold, 2)
    return h.astype(np.float32), area.reshape(h.shape).astype(np.float32)


def slump(h, cell, hold, times=20):
    return _slump(h.astype(np.float64), cell, hold.astype(np.float64), times).astype(np.float32)
