import numpy as np
from numba import njit, prange


@njit(parallel=True, cache=True)
def vn(P, seed):
    H, W, _ = P.shape
    out = np.zeros((H, W), np.float32)

    def h(i, j, k):
        q = (i * 73856093) ^ (j * 19349663) ^ (k * 83492791) ^ (seed * 2654435)
        q = (q ^ (q >> 13)) * 1274126177
        return ((q ^ (q >> 16)) & 0xFFFF) / 65535.0

    for y in prange(H):
        for x in range(W):
            a, b, c = P[y, x, 0], P[y, x, 1], P[y, x, 2]
            i, j, k = int(np.floor(a)), int(np.floor(b)), int(np.floor(c))
            u, v, w = a - i, b - j, c - k
            u = u * u * (3 - 2 * u)
            v = v * v * (3 - 2 * v)
            w = w * w * (3 - 2 * w)
            s = 0.0
            for di in (0, 1):
                for dj in (0, 1):
                    for dk in (0, 1):
                        s += (
                            h(i + di, j + dj, k + dk)
                            * (u if di else 1 - u)
                            * (v if dj else 1 - v)
                            * (w if dk else 1 - w)
                        )
            out[y, x] = s
    return out


ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def shade(c, v):
    a, b, d = [np.array(k, "f4") for k in c]
    lo = np.clip(v / 0.48, 0, 1)
    hi = np.clip((v - 0.48) / 0.52, 0, 1)
    return (a * (1 - lo) + b * lo) * (1 - hi) + d * hi
