"""The coat of an animal head, tuft by tuft.

A few thousand short tufts are laid over the skull, flowing back from the nose,
small on the muzzle and long at the cheeks and nape. They are used twice: painted
into the head's own layer, each lapping over the next like shingles, and, for
people seen from very near, raised from the skin as blades that carry on the
paint beneath them.
"""
import numpy as np
from numba import njit
from scipy.spatial import cKDTree

import hairs
from hairs import spline
from heads import ss
from rast import tris, vnormals

# nose; length of a tuft at the muzzle, the cheeks and the nape (decimetres);
# width as a share of length; how far tips stand off, as a share of length
COATS = {
    "lynx": ((0, 6.95, 1.30), 0.050, 0.20, 0.24, 0.135, 0.17),
    "wolf": ((0, 7.05, 1.65), 0.055, 0.25, 0.30, 0.135, 0.18),
    "fox": ((0, 7.02, 1.75), 0.045, 0.22, 0.30, 0.130, 0.18),
    "otter": ((0, 7.05, 1.38), 0.050, 0.120, 0.14, 0.15, 0.10),
    "bear": ((0, 7.05, 1.65), 0.065, 0.23, 0.26, 0.15, 0.17),
    "deer": ((0, 6.88, 1.66), 0.045, 0.110, 0.16, 0.15, 0.10),
    "highland": ((0, 6.72, 1.60), 0.075, 0.27, 0.36, 0.13, 0.15),
    "ram": ((0, 6.78, 1.60), 0.050, 0.13, 0.22, 0.17, 0.13),
    "dragonborn": ((0, 7.05, 1.85), 0.075, 0.150, 0.20, 0.80, 0.07),
    "aquatic": ((0, 7.02, 1.90), 0.055, 0.115, 0.15, 0.90, 0.03),
    "pangolin": ((0, 6.95, 2.02), 0.095, 0.180, 0.20, 0.85, 0.03),
    "strixis": ((0, 7.10, 1.00), 0.070, 0.17, 0.26, 0.62, 0.07),
}
BLADES = 5200


@njit(cache=True)
def _apart(P, r):
    """Points kept so that no two lie nearer than their radius."""
    keep = np.empty(len(P), np.int64)
    n = 0
    for i in range(len(P)):
        ok = True
        for k in range(n):
            j = keep[k]
            d = (P[i, 0] - P[j, 0]) ** 2 + (P[i, 1] - P[j, 1]) ** 2 + (P[i, 2] - P[j, 2]) ** 2
            if d < (0.5 * (r[i] + r[j])) ** 2:
                ok = False
                break
        if ok:
            keep[n] = i
            n += 1
    return keep[:n]


class Pelt:
    def __init__(o, name, h, V, F):
        nose, short, mid, long, wide, o.lift = COATS[name]
        o.h, o.kind = h, {"strixis": "feather", "dragonborn": "scale", "aquatic": "scale", "pangolin": "scale"}.get(name, "fur")
        rng = np.random.default_rng(23)
        T = tris(F)
        a = V[T]
        area = np.linalg.norm(np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]), axis=1)
        n = 60000
        t = rng.choice(len(T), n, p=area / area.sum())
        b = rng.dirichlet((1, 1, 1), n)
        P, N = (a[t] * b[..., None]).sum(1), (vnormals(V, T)[T[t]] * b[..., None]).sum(1)
        N /= np.linalg.norm(N, axis=1, keepdims=True)
        away = P - nose
        r = np.linalg.norm(away, axis=1)
        L = short + (mid - short) * ss(0.25, 1.35, r) + (long - mid) * ss(6.75, 6.2, P[:, 1])
        eye = np.linalg.norm(P * [1, 1, 1] - np.where(P[:, :1] < 0, -1, 1) * h.eye * [1, 0, 0] - h.eye * [0, 1, 1], axis=1) - h.r
        L *= 0.35 + 0.65 * ss(0.03, 0.38, eye)
        L = np.maximum(L * rng.uniform(0.82, 1.18, n), 0.04)
        # none on the bare nose, none across the line of the mouth
        nose_ = h.paint(dict(pos=P[None].astype("f4"), nr=N[None], open=np.ones((1, n))))[3][0]
        lips = np.full(n, 9.0) if not h.lips else cKDTree(spline(h.lips, 60)).query(np.abs(P) * [1, 0, 0] + P * [0, 1, 1])[0]
        L *= 0.45 + 0.55 * ss(0.02, 0.22, lips)
        fits = (P[:, 1] > 5.6) & (eye > 0.05) & (nose_ < 0.22) & (lips > 0.035)
        P, N, L, r, away = (x[fits] for x in (P, N, L, r, away))
        W = L * wide * (1 + 0.5 * ss(0.10, 0.05, L))
        k = _apart(P, np.sqrt(L * W) * (0.80 if o.kind == "fur" else 1.02))
        P, N, L, W, r, away = (x[k] for x in (P, N, L, W, r, away))
        # back from the nose, then down wherever the head turns to the neck
        D = away / r[:, None] + np.array([0, -1.0, 0]) * (0.75 * ss(0.7, 1.7, r) * ss(8.0, 7.2, P[:, 1]))[:, None]
        D += rng.normal(size=D.shape) * {"fur": 0.22, "feather": 0.10, "scale": 0.05}[o.kind]
        D -= N * (D * N).sum(1)[:, None]
        D /= np.linalg.norm(D, axis=1, keepdims=True) + 1e-9
        o.P, o.N, o.D, o.L, o.W = P, N, D, L, W
        o.S = np.cross(D, N)
        o.tone, o.high, o.bend = rng.uniform(-1, 1, len(P)), rng.uniform(0, 0.35, len(P)), rng.uniform(-0.5, 0.5, len(P))

    def edge(o, u):
        """Half the width of a tuft along its length, as a share."""
        if o.kind == "scale":
            return np.clip(1 - np.abs((u - 0.45) / 0.55) ** 3.0, 0, 1) ** 0.55
        if o.kind == "feather":
            return np.clip(1 - np.abs((u - 0.35) / 0.65) ** 2.6, 0, 1) ** 0.6
        return np.where(u < 0.38, 0.62 + 0.38 * np.clip(u / 0.38, 0, 1), np.clip(1 - (u - 0.38) / 0.62, 0, 1) ** 0.8)

    def paint(o, b):
        """For each texel the tuft on top there: how light it is painted, and where the
        colour of the whole tuft is to be taken from."""
        X = b["pos"].reshape(-1, 3)
        val, at, tone, rim = np.zeros(len(X), "f4"), X.copy(), np.zeros(len(X), "f4"), np.zeros(len(X), "f4")
        tree = cKDTree(o.P + o.D * o.L[:, None] * 0.5)
        on = np.flatnonzero(b["cell"].ravel())
        for c in np.array_split(on, max(1, len(on) // 100000)):
            p = X[c]
            j = tree.query(p, k=22, workers=-1)[1]
            q = p[:, None] - o.P[j]
            u = (q * o.D[j]).sum(-1) / o.L[j]
            v = (q * o.S[j]).sum(-1) / o.W[j] - o.bend[j] * u**2 * 0.6
            e = o.edge(np.clip(u, 0, 1))
            hit = (np.abs(v) < e) & (u > 0) & (u < 1) & (np.abs((q * o.N[j]).sum(-1)) < 0.12)
            top = np.argmax(np.where(hit, u + o.high[j], -1), 1)
            pick = lambda a: np.take_along_axis(a, top[:, None], 1)[:, 0]
            some, u, v, e, j = pick(hit), pick(u), pick(v), pick(e), pick(j)
            side = np.abs(v) / np.maximum(e, 1e-3)
            lit = 0.30 * (u - 0.45) + 0.16 * (0.5 - side) + 0.16 * o.tone[j] - 0.34 * ss(0.30, 0.0, u) - 0.12 * ss(0.72, 1.0, side)
            if o.kind == "scale":  # a hard plate: light along its lip, a keel down the middle
                lit = 0.26 * (u - 0.5) + 0.18 * o.tone[j] - 0.30 * ss(0.34, 0.08, u) - 0.20 * ss(0.72, 1.0, side) + 0.10 * np.exp(-((v / 0.12) ** 2)) + 0.12 * ss(0.62, 0.80, u) * ss(1.0, 0.9, u) - 0.20 * ss(0.92, 1.0, u)
                rim[c] = np.where(some, np.maximum(ss(0.70, 0.95, side), ss(0.72, 0.92, u)), 0)
            elif o.kind == "feather":
                lit += 0.16 * np.exp(-((v / 0.10) ** 2)) - 0.10 * (np.sin((u * 7 + side * 2.2) * 2 * np.pi) > 0.35) - 0.10 * ss(0.86, 0.97, u)
            else:  # single hairs
                lit += 0.055 * np.sin(v * 9 + o.tone[j] * 40) + 0.10 * ss(0.65, 0.95, u) * (1 - side)
            val[c] = np.where(some, lit, -0.20)
            mid = o.P[j] + o.D[j] * (o.L[j] * 0.5)[:, None]
            at[c] = np.where(some[:, None], p * 0.35 + mid * 0.65, p)
            tone[c] = np.where(some, o.tone[j], 0)
        sh = b["pos"].shape[:2]
        return dict(b, tuft=val.reshape(sh), pos=at.reshape(*sh, 3).astype("f4"), true=b["pos"], tone=tone.reshape(sh), rim=rim.reshape(sh))

    def blades(o, V, F, uv, pos):
        """The longer tufts raised from the skin: points, triangles, UVs that carry on the
        head's own paint, how open each point lies, and which way it faces."""
        T = tris(F)
        U = np.concatenate([[[q[0], q[i], q[i + 1]] for i in range(1, len(q) - 1)] for q in uv])
        order = np.argsort(-o.L * np.random.default_rng(2).uniform(0.6, 1, len(o.L)))[:BLADES]
        if o.kind == "scale":  # plates stand up only over the brow, crown and cheeks
            order = order[o.P[order, 1] > 7.05]
        P, D, N, L, W, S = o.P[order], o.D[order], o.N[order], o.L[order], o.W[order], o.S[order]
        lift = o.lift * (0.7 + 0.9 * o.high[order] / 0.35)
        rows = []
        for u, sides, up in ((0.04, (-1, 1), -0.02), (0.42, (-1, 1), 0.45), (1.0, (0,), 1.0)):
            bend = o.bend[order] * u**2 * 0.6
            for s in sides:
                w = float(o.edge(np.array(u))) if len(sides) > 1 else 0.0
                X = P + D * (L * u)[:, None] + S * (W * (s * w * 0.95 + bend))[:, None]
                for _ in range(3):  # down to the skin, wherever it curves
                    X = X - o.h.clay.normal(X) * o.h.clay.at(X)[:, None]
                rows.append((X, X + o.h.clay.normal(X) * (L * lift * up - 0.02 * (up < 0))[:, None]))
        skin, out = np.stack([r[0] for r in rows], 1), np.stack([r[1] for r in rows], 1)
        # each tuft continues the paint of the face its middle grows on
        mid = skin[:, 2:4].mean(1)
        c = V[T].mean(1)
        near = cKDTree(c).query(mid, k=8)[1]
        A = V[T[near]]
        e1, e2 = A[:, :, 1] - A[:, :, 0], A[:, :, 2] - A[:, :, 0]
        d11, d12, d22 = (e1 * e1).sum(-1), (e1 * e2).sum(-1), (e2 * e2).sum(-1)
        det = np.maximum(d11 * d22 - d12**2, 1e-12)

        def flat(X, A0):
            q = X - A0
            a, b = (q * e1).sum(-1), (q * e2).sum(-1)
            return (d22 * a - d12 * b) / det, (d11 * b - d12 * a) / det

        s, t = flat(mid[:, None], A[:, :, 0])
        off = np.maximum.reduce([-s, -t, s + t - 1, 0 * s]) + np.linalg.norm(mid[:, None] - (A[:, :, 0] + e1 * s[..., None] + e2 * t[..., None]), axis=-1) * 5
        f = np.argmin(off, 1)
        r = np.arange(len(f))
        A0, e1, e2, d11, d12, d22, det, Uf = A[r, f, 0], e1[r, f], e2[r, f], d11[r, f], d12[r, f], d22[r, f], det[r, f], U[near[r, f]]
        s, t = flat(mid, A0)
        at = Uf[:, 0] + (Uf[:, 1] - Uf[:, 0]) * s[:, None] + (Uf[:, 2] - Uf[:, 0]) * t[:, None]
        UV = np.zeros((*out.shape[:2], 2))
        for k in range(out.shape[1]):
            s, t = flat(skin[:, k], A0)
            UV[:, k] = Uf[:, 0] + (Uf[:, 1] - Uf[:, 0]) * s[:, None] + (Uf[:, 2] - Uf[:, 0]) * t[:, None]
        ij = np.clip((np.stack([1 - UV[..., 1], UV[..., 0]], -1) * len(pos)).astype(int), 0, len(pos) - 1)
        lost = np.linalg.norm(pos[ij[..., 0], ij[..., 1]] - skin, axis=-1) > 0.05 + 0.25 * L[:, None]  # over a seam
        UV = np.where(lost[..., None], at[:, None], UV)
        m = out.shape[1]
        tri = np.array([[0, 1, 3], [0, 3, 2], [2, 3, 4]])
        Fb = (np.arange(len(out))[:, None, None] * m + tri[None]).reshape(-1, 3)
        Pb = out.reshape(-1, 3)
        k = np.array([-1, 1, -1, 1, 0]) * 0.55
        Nb = N[:, None] + S[:, None] * k[None, :, None] + D[:, None] * np.array([0, 0, 0, 0, 0.25])[None, :, None]
        Nb = (Nb / np.linalg.norm(Nb, axis=-1, keepdims=True)).reshape(-1, 3)
        g = np.cross(Pb[Fb[:, 1]] - Pb[Fb[:, 0]], Pb[Fb[:, 2]] - Pb[Fb[:, 0]])
        Fb = np.where(((g * Nb[Fb[:, 0]]).sum(1) < 0)[:, None], Fb[:, ::-1], Fb)
        ao = np.tile([0.42, 0.42, 0.86, 0.86, 1.0], len(out))
        UV = UV.reshape(-1, 2)
        return dict(P=Pb, F=Fb.tolist(), uv=UV[Fb].tolist(), ao=ao, N=Nb)


def ear_hair(leaf, count=34, length=0.55, width=0.040, m=12, seed=31):
    """Long hair that springs from inside an ear, and a fringe along its edge.
    `leaf` is what beasts.ear() returned; points, faces and UVs in the same cell,
    where the outermost columns are the colour of the coat."""
    P = np.asarray(leaf[0])
    ring = P.reshape(-1, m, 3)
    n = len(ring)
    rng = np.random.default_rng(seed)
    mid = ring.mean(1)
    H = hairs.Hair(wild=False)
    tall = np.linalg.norm(mid[-1] - mid[0])
    at = lambda t, j: np.array([np.interp(t * (n - 1), np.arange(n), ring[:, j, k]) for k in range(3)])
    front = np.cross(ring[1, 0] - ring[1, m // 2], mid[2] - mid[0])
    front /= np.linalg.norm(front)
    front *= np.sign(((mid[1] - ring[1, 3 * m // 4]) @ front)) or 1.0
    for i in range(count):
        j = 0 if i % 2 else m // 2
        t = 0.03 + 0.62 * (i / count) ** 1.1
        edge, c = at(t, j), at(t, m // 4)
        out = (edge - at(t, m // 2 - j)) / (np.linalg.norm(edge - at(t, m // 2 - j)) + 1e-9)
        up = at(min(t + 0.25, 1), j) - edge
        up /= np.linalg.norm(up) + 1e-9
        q = length * tall * rng.uniform(0.45, 0.85) * (1 - 0.6 * t)
        if i % 4 < 2:  # from inside, across the hollow
            a = edge * 0.80 + c * 0.20
            p = [a, a + (up * 0.62 - out * 0.10 + front * 0.30) * q, a + (up * 0.95 - out * rng.uniform(0.0, 0.5) + front * 0.22) * q]
        else:  # along the rim
            a = edge - out * 0.012
            q *= 0.62
            p = [a, a + (up * 0.55 + out * 0.06 + front * 0.02) * q, a + (up + out * rng.uniform(0.02, 0.16)) * q]
        H.lock(p, width * rng.uniform(0.8, 1.2) * min(1, tall / 0.8) * (1.0 if i % 4 < 2 else 0.6), th=width * 0.22, n=4, seg=3, root=0.6, tip=0.03, peak=0.3, sharp=1.4, cen=a - front)
    d = H.done(shade=False)
    return d["P"], d["F"], [[[0.012, 0.35 + 0.4 * v] for _, v in q] for q in d["uv"]]
