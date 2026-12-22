import numpy as np
from numba import njit


@njit(cache=True)
def _r(P, F, A, W, H):
    # P: Nx3 screen xy + depth(1/z-linear: larger = closer); A: corner attrs Fx3xK
    K = A.shape[2]
    Z = np.full((H, W), -1e18)
    out = np.zeros((H, W, K))
    ID = np.full((H, W), -1)
    for t in range(F.shape[0]):
        a = P[F[t, 0]]
        b = P[F[t, 1]]
        c = P[F[t, 2]]
        if not (np.isfinite(a[2]) and np.isfinite(b[2]) and np.isfinite(c[2])):
            continue
        d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(d) < 1e-12:
            continue
        x0 = max(0, int(np.floor(min(a[0], b[0], c[0]) - 0.5)))
        x1 = min(W - 1, int(np.ceil(max(a[0], b[0], c[0]) - 0.5)))
        y0 = max(0, int(np.floor(min(a[1], b[1], c[1]) - 0.5)))
        y1 = min(H - 1, int(np.ceil(max(a[1], b[1], c[1]) - 0.5)))
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                px = x + 0.5
                py = y + 0.5
                w1 = ((px - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (py - a[1])) / d
                w2 = ((b[0] - a[0]) * (py - a[1]) - (px - a[0]) * (b[1] - a[1])) / d
                w0 = 1 - w1 - w2
                if w0 < -1e-6 or w1 < -1e-6 or w2 < -1e-6:
                    continue
                z = w0 * a[2] + w1 * b[2] + w2 * c[2]
                if z > Z[y, x]:
                    Z[y, x] = z
                    ID[y, x] = t
                    for k in range(K):
                        out[y, x, k] = w0 * A[t, 0, k] + w1 * A[t, 1, k] + w2 * A[t, 2, k]
    return Z, out, ID


def raster(P, F, A, W, H):
    return _r(P.astype(float), np.asarray(F, dtype=np.int64), A.astype(float), W, H)


def tris(faces):
    o = []
    for q in faces:
        for k in range(1, len(q) - 1):
            o.append([q[0], q[k], q[k + 1]])
    return np.array(o)


def vnormals(v, F):
    n = np.zeros_like(v)
    fn = np.cross(v[F[:, 1]] - v[F[:, 0]], v[F[:, 2]] - v[F[:, 0]])
    for k in range(3):
        np.add.at(n, F[:, k], fn)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
