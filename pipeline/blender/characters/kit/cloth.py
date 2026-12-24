"""Paint for the kit: every texel knows where it sits on the body.

A layer stores (value, trim mask, accent mask); the game multiplies in three
colours per garment. So one painted coat serves any palette. Value 0.5 is the
flat colour, below it shade, above it light.
"""
import cv2
import hashlib
import os

import numpy as np
from scipy.ndimage import distance_transform_edt
from scipy.spatial import cKDTree

import form
from rast import raster, tris, vnormals
from texture_noise import ss, vn


def noise(P, s, seed, stretch=(1, 1, 1)):
    return vn((P * np.array(stretch, "f4") * s + 300).astype("f4"), seed) - 0.5


def borders(P, F):
    """Open edges as dense points with their distance along the seam."""
    from collections import Counter, defaultdict

    c = Counter(tuple(sorted(e)) for q in F for e in zip(q, q[1:] + q[:1]))
    nxt = defaultdict(list)
    for (a, b), k in c.items():
        if k == 1:
            nxt[a].append(b)
            nxt[b].append(a)
    pts, along, seen = [], [], set()
    for s in list(nxt):
        if s in seen:
            continue
        a, L = s, 0.0
        while True:
            seen.add(a)
            m = [b for b in nxt[a] if b not in seen]
            if not m:
                break
            b = m[0]
            d = np.linalg.norm(P[b] - P[a])
            n = max(2, int(d / 0.004))
            for t in np.arange(n) / n:
                pts.append(P[a] * (1 - t) + P[b] * t)
                along.append(L + d * t)
            L += d
            a = b
    return np.array(pts), np.array(along)


def bake(P, F, uv, S, rect):
    """Position, normal, cavity, seam distance per texel, inside a cell of the layer."""
    key = "uv/bake_" + hashlib.sha1(P.astype("f4").tobytes() + repr((F, uv, S, rect)).encode()).hexdigest() + ".npz"
    if os.path.exists(key):
        return dict(np.load(key))
    out = _bake(P, F, uv, S, rect)
    os.makedirs("uv", exist_ok=True)
    np.savez(key, **out)
    return out


def _bake(P, F, uv, S, rect):
    x0, y0, w = rect
    T = tris(F)
    n = vnormals(P, T)
    E = np.unique(np.sort(np.r_[T[:, :2], T[:, 1:], T[:, [2, 0]]], 1), axis=0)
    Q = P.copy()
    for _ in range(10):
        s, k = np.zeros_like(Q), np.zeros(len(Q))
        for a, b in ((0, 1), (1, 0)):
            np.add.at(s, E[:, a], Q[E[:, b]])
            np.add.at(k, E[:, a], 1)
        Q = 0.5 * Q + 0.5 * s / np.maximum(k, 1)[:, None]
    cav = ((P - Q) * n).sum(1)
    tuv = np.concatenate([[[q[0], q[i], q[i + 1]] for i in range(1, len(q) - 1)] for q in uv])
    A = np.concatenate([P[T], n[T], cav[T][..., None], tuv], 2)
    X = np.concatenate([tuv * [w, -w] + [x0, y0 + w], np.zeros((len(T), 3, 1))], 2).reshape(-1, 3)
    _, o, ID = raster(X, np.arange(len(X)).reshape(-1, 3), A, S, S)
    m = ID >= 0
    cell = np.zeros((S, S), bool)
    cell[int(y0) : int(y0 + w), int(x0) : int(x0 + w)] = True
    # bleed past the islands so mipmaps stay clean
    i = distance_transform_edt(~m, return_distances=False, return_indices=True)
    o = o[i[0], i[1]].astype("f4")
    b, s = borders(P, F)
    d, along = np.full((S, S), 9.0, "f4"), np.zeros((S, S), "f4")
    if len(b):
        q, j = cKDTree(b).query(o[cell][:, :3])
        d[cell], along[cell] = q, s[j]
    return dict(pos=o[..., :3], nr=o[..., 3:6], cav=o[..., 6], u=o[..., 7], v=o[..., 8], d=d, s=along, cell=cell)


def steps(val, stroke, n=9):
    """Half smooth, half laid down in flat touches of the brush."""
    q = val * n + 0.9 * stroke
    return 0.5 * val + 0.5 * (np.floor(q) + ss(0.3, 0.7, q % 1) - 0.9 * stroke) / n


def motif(kind, s, d):
    """Embroidery along a hem: s along the seam, d away from it, metres."""
    if kind == "diamond":
        a = np.abs((s / 0.026) % 1 - 0.5) * 0.026 + np.abs(d - 0.021)
        return ss(0.0095, 0.0080, a) * ss(0.0035, 0.0050, a) + ss(0.0022, 0.0014, a)
    if kind == "wave":
        c = 0.021 + 0.0065 * np.sin(s / 0.034 * 2 * np.pi)
        dot = np.hypot((s / 0.017 + 0.25) % 1 * 0.017 - 0.0085, d - 0.021 + 0.0045 * np.sin(s / 0.034 * 2 * np.pi))
        return np.maximum(ss(0.0030, 0.0018, np.abs(d - c)), ss(0.0032, 0.0022, dot))
    if kind == "leaf":
        t = (s / 0.030) % 1
        side = np.where((s / 0.030) % 2 < 1, 1, -1)
        leaf = ((t - 0.5) * 0.030) ** 2 / 0.0085**2 + (d - 0.021 - side * 0.005) ** 2 / 0.0038**2
        return np.maximum(ss(1.1, 0.8, leaf), ss(0.0018, 0.0010, np.abs(d - 0.021)))
    return 0 * d


def cloth(b, folds=1.0, hem=0.036, sew=None, weave=1.0, gradient=(0.0, 1.0), worn=0.4, seed=0, pleats=9):
    P, d, s = b["pos"], b["d"], b["s"]
    stroke = 0.6 * noise(P, 26, seed + 1, (1, 0.35, 1)) + 0.4 * noise(P, 60, seed + 2, (1, 0.3, 1))
    fold = noise(P, 9, seed + 3, (1.3, 0.35, 1.3)) + 0.55 * noise(P, 19, seed + 4, (1.3, 0.4, 1.3))
    ridge = 1 - 2 * np.abs(noise(P, 7, seed + 5, (1.2, 0.5, 1.2))) * 2
    val = 0.50 + folds * (0.30 * fold + 0.10 * (ridge - 0.5)) + 0.05 * b["nr"][..., 1]
    if "crease" in b:  # folds with a reason, see folds.py: lit where they turn up, deep in the valley
        turn, deep = b["crease"][..., 0], b["crease"][..., 1]
        val = 0.50 + folds * (0.13 * fold + 0.05 * (ridge - 0.5)) + 0.05 * b["nr"][..., 1] + 0.17 * turn + 0.07 * deep - 0.08 * ss(-0.4, -0.95, deep)
    val += np.clip(pleats * b["cav"], -0.18, 0.14)
    g = ss(gradient[1], gradient[0], P[..., 1])
    val -= 0.13 * g
    val = steps(val, stroke) + 0.05 * stroke
    if "crease" in b:
        val += sewn(b)
    val += weave * 0.030 * (np.sin(P[..., 1] * 1900) * np.sin((P[..., 0] + P[..., 2]) * 1900) > 0)
    trim, acc = np.zeros_like(val), np.zeros_like(val)
    if hem:
        trim = ss(hem + 0.0012, hem - 0.0012, d)
        val = np.where(trim > 0.5, 0.52 + 0.55 * (val - 0.5) + 0.06 * stroke, val)
        val -= 0.22 * np.exp(-(((d - hem - 0.003) / 0.003) ** 2))  # shade thrown by the band
        val += 0.10 * np.exp(-(((d - hem + 0.003) / 0.002) ** 2)) + 0.08 * ss(0.004, 0.001, d)
        if sew:
            acc = motif(sew, s, d) * trim
            val += 0.10 * acc
    else:
        val -= 0.16 * np.exp(-(((d - 0.010) / 0.0016) ** 2)) * ((s / 0.010) % 1 < 0.62)
        val += 0.08 * ss(0.006, 0.002, d)
    val -= worn * 0.18 * ss(0.05, 0.3, noise(P, 14, seed + 8)) * ss(0.10, 0.0, d)
    return val, trim, acc


def sewn(b):
    """A seam: pulled in along the line, puckered beside it, one row of stitches."""
    q, P = b["crease"][..., 2], b["pos"]
    run = P[..., 1] + 0.6 * (np.abs(P[..., 0]) + P[..., 2])
    pucker = np.sin(run * 420 + 3 * noise(P, 30, 77)) * np.exp(-(((q - 0.006) / 0.005) ** 2))
    return 0.05 * pucker - 0.20 * np.exp(-((q / 0.0016) ** 2)) + 0.07 * np.exp(-(((q - 0.0045) / 0.0013) ** 2)) * ((run / 0.0085) % 1 < 0.6)


def placket(b, fig, painted):
    """A slit at the throat of a shirt, laced across."""
    val, trim, acc = painted
    P, top = b["pos"], fig.neck[1] - 0.055 * fig.size
    x, y = P[..., 0], top - P[..., 1]  # y down from the collar
    front = (P[..., 2] > 0.02) & (y > -0.02) & (y < 0.135)
    slit = np.exp(-((x / 0.0022) ** 2)) * front
    band = ss(0.0150, 0.0138, np.abs(x)) * front
    val = val * (1 - 0.5 * band) + 0.5 * band * 0.56 - 0.14 * np.exp(-(((np.abs(x) - 0.0150) / 0.0014) ** 2)) * front - 0.34 * slit
    t = (y / 0.026) % 1
    cross = np.minimum(np.abs(x - (t - 0.5) * 0.021), np.abs(x + (t - 0.5) * 0.021))
    on = (np.abs(x) < 0.0105) & front & (y < 0.122) & (y > 0.0)
    cord = ss(0.0022, 0.0012, cross) * on
    eye = ss(0.0030, 0.0018, np.hypot(np.abs(x) - 0.0105, (np.minimum(t, 1 - t)) * 0.026)) * front * (y > 0) * (y < 0.125)
    val = val * (1 - cord) + 0.80 * cord - 0.12 * ss(0.0040, 0.0022, cross) * on * (1 - cord) - 0.30 * eye * (1 - cord)
    return val, trim * (1 - band), acc


def leather(b, edge=0.007, seed=20, shine=1.0):
    P, d, s = b["pos"], b["d"], b["s"]
    cloud = 0.6 * noise(P, 12, seed) + 0.4 * noise(P, 34, seed + 1)
    crack = np.abs(noise(P, 44, seed + 2, (1, 1.8, 1)))
    val = 0.46 + 0.34 * cloud + np.clip(12 * b["cav"], -0.18, 0.20) + 0.05 * b["nr"][..., 1]
    if "crease" in b:
        val = val - 0.12 * cloud + 0.15 * b["crease"][..., 0] - 0.10 * ss(-0.4, -0.95, b["crease"][..., 1])
    val = steps(val, cloud, 7)
    val -= 0.12 * ss(0.035, 0.0, crack) * ss(0.0, 0.25, cloud + 0.1)
    scuff = ss(0.18, 0.34, noise(P, 70, seed + 3, (0.4, 1.6, 0.4))) * ss(-0.05, 0.25, noise(P, 9, seed + 4))
    val += 0.16 * scuff * shine
    val += 0.16 * ss(0.005, 0.0015, d)
    val -= 0.20 * np.exp(-(((d - edge) / 0.0016) ** 2))
    st = np.exp(-(((d - edge - 0.0045) / 0.0014) ** 2)) * ((s / 0.0085) % 1 < 0.6)
    return val + 0.10 * st, 0 * val, 0.8 * st


def knit(b, stripes=5, seed=40, fringe=0.05):
    """Heavy woven wool with stripes across the grid's v."""
    P, u, v = b["pos"], b["u"], b["v"]
    stroke = noise(P, 40, seed)
    val = 0.50 + 0.26 * noise(P, 13, seed + 1) + np.clip(12 * b["cav"], -0.22, 0.18) + 0.06 * b["nr"][..., 1]
    val = steps(val, stroke)
    herring = np.abs(((P[..., 1] + 0.7 * np.abs((np.arctan2(P[..., 0], P[..., 2] + 0.02) * 9) % 2 - 1) * 0.02) * 130) % 1 - 0.5)
    val += 0.09 * (herring - 0.25)
    d = b["d"]
    trim = ss(0.050, 0.047, d) * ss(0.024, 0.027, d)
    acc = ss(0.017, 0.015, d) * ss(0.010, 0.012, d)
    val -= 0.12 * np.exp(-(((d - 0.0505) / 0.002) ** 2))
    return val, trim, acc


def skin(b, seed=60, fig=None):
    """Bare hands, arms and feet: planes, warm knuckles, nails."""
    P = b["pos"]
    stroke = 0.6 * noise(P, 60, seed) + 0.4 * noise(P, 140, seed + 1)
    val = 0.50 + np.clip(26 * b["cav"], -0.20, 0.16) + 0.06 * b["nr"][..., 1] + 0.05 * b["nr"][..., 2]
    val = steps(val + 0.10 * noise(P, 20, seed + 2), stroke, 8)
    red = 0.22 * ss(0.0014, 0.0040, b["cav"]) + 0.05 * ss(0.05, 0.3, noise(P, 25, seed + 3))
    if fig is not None:
        raised, knuckle, tendon, nail = form.tone(P, fig.J, fig.size)
        # light on the belly of a muscle, a cool line where two meet
        val = val + np.clip(3.0 * (raised - 0.045), -0.19, 0.22) + 0.15 * tendon - 0.09 * knuckle
        red = red + 0.34 * knuckle + 0.16 * ss(0.10, 0.02, raised) * ss(0.0, 0.06, raised)
        val = val * (1 - nail) + nail * (0.66 + 0.10 * stroke)
        red = np.clip(red * (1 - 0.6 * nail), 0, 0.6)
    return val, red, 0 * val


def metal(b, seed=80):
    P = b["pos"]
    val = 0.52 + 0.5 * noise(P, 60, seed) + 0.22 * ss(0.004, 0.0, b["d"]) + np.clip(20 * b["cav"], -0.2, 0.25)
    return steps(val, noise(P, 200, seed + 1), 6), 0 * val, 0 * val


def hair_strips(S):
    """Eight painted locks side by side, root at the top: single hairs, darker where
    they grow and between them. The bands of light are the shader's."""
    rng = np.random.default_rng(5)
    out = np.zeros((S, S, 3), "f4")
    cw = S // 8
    for c in range(8):
        U, V = np.meshgrid((np.arange(cw) + 0.5) / cw, (np.arange(S) + 0.5) / S)
        st = np.zeros((S, cw))
        for s, a in ((0.07 * cw, 0.45), (0.028 * cw, 0.45), (0.010 * cw, 0.35)):
            r = cv2.GaussianBlur(rng.standard_normal((S, cw)).astype("f4"), (0, 0), sigmaX=max(s, 0.6), sigmaY=S / 6)
            st += a * r / r.std()
        gap = np.exp(-(((U - rng.uniform(0.35, 0.65) - 0.05 * np.sin(V * 5 + c)) / 0.03) ** 2)) * np.sin(V * np.pi)
        ed = 1 - np.abs(2 * U - 1) ** 2.4
        jag = 0.05 * rng.standard_normal((1, cw)) * np.ones((S, 1))
        hi = np.exp(-(((V - 0.36 + jag) / 0.12) ** 2)) + 0.5 * np.exp(-(((V - 0.70 + jag) / 0.07) ** 2))
        val = 0.30 + 0.17 * ed + 0.105 * st + 0.09 * hi * ed - 0.24 * gap - 0.16 * ss(0.22, 0, V) + 0.05 * ss(0.4, 1.0, V)
        if c >= 6:
            val = 0.30 + 0.10 * st
        val = 0.70 * val + 0.30 * (np.floor(val * 6 + 0.25 * st) + ss(0.35, 0.65, (val * 6 + 0.25 * st) % 1)) / 6
        out[:, c * cw : (c + 1) * cw, 0] = val
        out[:, c * cw : (c + 1) * cw, 1] = 0.40 * (0.35 + 0.65 * ss(0.3, 1.0, V)) * ed * ss(0.3, 1.5, st)  # sunlit strands take the second colour
    return out[::-1]


def eyes(S):
    """An eye; left half of the cell round pupil, right half slit. Value and iris mask."""
    out = np.zeros((S, S, 3), "f4")
    w = S // 2
    yy, xx = np.mgrid[0:w, 0:w].astype("f4")
    dx, dy = (xx + 0.5) / w - 0.5, 0.5 - (yy + 0.5) / w
    r, an = np.hypot(dx, dy), np.arctan2(dy, dx)
    for i, (R0, slit, white) in enumerate(((0.215, 0, 1), (0.42, 1, 0), (0.42, 0, 0), (0.37, 2, 0))):
        x, y = (i % 2) * w, (i // 2) * w
        val = (0.44 if white else 0.36) - 0.20 * ss(0.0, 0.24, dy) - 0.25 * ss(0.22, 0.40, r)
        iris = ss(R0 * 1.03, R0 * 0.97, r)
        sp = 0.6 * (0.5 + 0.5 * np.sin(an * 23 + 3 * np.sin(an * 5))) + 0.4 * (0.5 + 0.5 * np.sin(an * 41 + 1))
        t = r / R0
        iv = 0.40 + 0.24 * sp + 0.24 * ss(0.05, -0.16, dy) - 0.22 * ss(0, 0.14, dy) - 0.40 * ss(0.78, 1.0, t)
        iv = iv - 0.16 * white - 0.34 * (1 - white) * ss(-0.06, 0.22, dy)  # the upper lid's shadow
        val = val * (1 - iris) + iv * iris
        if slit == 1:
            p = ss(1.1, 0.9, (dx / 0.055) ** 2 + (dy / 0.27) ** 2)
        elif slit == 2:  # the level pupil of grazers
            p = ss(1.1, 0.9, (dx / 0.20) ** 2 + (dy / 0.075) ** 2)
        else:
            p = ss(R0 * 0.56, R0 * 0.48, r)
        val, iris, ink = val * (1 - p) + 0.30 * p, iris * (1 - p), p
        # a dark ring holds the iris together from across a street
        rim = 0.7 * ss(R0 * 0.84, R0 * 0.98, r) * ss(R0 * 1.12, R0 * 1.0, r) if white else ss(R0 * 0.93, R0 * 1.02, r)
        val = val * (1 - 0.85 * rim)
        k = 0.62 if white else 1.0  # small enough to leave the pupil dark
        for cx, cy, ra, rb, a in ((-0.05, 0.065, 0.040 * k, 0.034 * k, 1.0), (0.075, -0.05, 0.022 * k, 0.050 * k, 0.6 * k)):
            h = ss(1.15, 0.75, ((dx - cx) / ra) ** 2 + ((dy - cy) / rb) ** 2) * a
            val, iris, ink = val * (1 - h) + h, iris * (1 - h), ink * (1 - h)
        out[y : y + w, x : x + w] = np.stack([val, iris, ink], -1)
    return out


def lamp(S):
    """An eye that is only light: a warm core and a dim rim."""
    yy, xx = np.mgrid[0:S, 0:S].astype("f4") / S - 0.5
    r = np.hypot(xx, yy)
    return np.stack([0.30 + 0.70 * ss(0.42, 0.10, r), 0 * r + 1, 0 * r], -1)
