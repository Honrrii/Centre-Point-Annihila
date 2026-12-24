"""The lamia's lower half: a serpent's body, what grows at its end, and what is worn on it.

It is modelled hanging straight down from the hips. The game lays it out: every
frame `character/serpent.gd` puts its bones along the ground behind her. So its
bones are nobody else's, and come after all of the kit's own (see BONES below).
"""
import numpy as np

import cloth
from bodies import BUILDS, ORDER
from cloth import noise
from heads import ss
from rast import tris, vnormals

N = 28  # bones
STEP = 0.145  # metres between them on a figure of size 1
LONG = N * STEP
TOP = -0.10  # where it begins, hidden under a shirt, above the root of the hips
AROUND, RINGS = 28, 150
SCALES, PLATES = 24, 15  # scales around the back, belly plates to one tile of paint
SCALE, FIN, GOLD, LEATHER, WRAP, LEGS = 9, 12, 6, 3, 8, 2  # colour slots
BELLY = 0.155  # half the belly's share of the way round
WHO = [n for n, b in BUILDS.items() if b[1] == "serpent"]


def girth(s):
    """Radius at `s` metres below the hips, size 1."""
    return np.interp(s, [0.0, 0.30, 0.55, 0.95, 1.5, 2.1, 2.7, 3.2, 3.6, 3.9, LONG], [0.170, 0.162, 0.150, 0.146, 0.150, 0.138, 0.112, 0.082, 0.052, 0.028, 0.012])


def around(fig, a, s):
    """Distance from the axis at an angle (0 her left, pi/2 the front)."""
    k = fig.size
    thick = k * (1.10 if "man" in fig.name else 1.0)
    f, b = np.maximum(np.sin(a), 0), np.maximum(-np.sin(a), 0)
    snake = girth(s) * thick * (1.05 - 0.13 * f**3 - 0.03 * b + 0.05 * b**8)
    if s > 0.36:
        return snake
    c = fig.J["pelvis"][0] - [0, s * k, 0]
    hips = np.array([fig.ring(q, c[1], c) for q in np.atleast_1d(a)]) - 0.004 * k
    for _ in range(3):  # the hollow between two legs is not hers
        hips = np.maximum(hips, 0.5 * hips + 0.25 * (np.roll(hips, 1) + np.roll(hips, -1)))
    t = ss(0.02, 0.32, s)
    return hips * (1 - t) + snake * t


def weights(s, x, pk_bones):
    """Hips above, then from bone to bone. `s` in metres of a figure of size 1."""
    W = np.zeros((len(s), pk_bones + N), "f4")
    at = np.clip(s / STEP, 0, N - 1.001)
    i, f = at.astype(int), at % 1
    rows = np.arange(len(s))
    W[rows, pk_bones + i] = 1 - f
    W[rows, pk_bones + i + 1] = f
    k = ss(0.16, -0.02, s)
    W *= (1 - k)[:, None]
    W[:, ORDER.index("pelvis")] = k
    return W


def tube(fig):
    """The body: points, faces, uv, metres down from the hips."""
    s = np.r_[np.linspace(TOP, 0.4, 24, endpoint=False), np.linspace(0.4, LONG, RINGS - 24)]
    a = -np.pi / 2 + np.arange(AROUND) / AROUND * 2 * np.pi  # from the spine round to it again
    P, r_ = [], []
    for q in s:
        r = around(fig, a, q)
        r_.append(r.mean())
        c = fig.J["pelvis"][0] - [0, q * fig.size, 0]
        P.append(np.stack([c[0] + np.cos(a) * r, np.full(len(a), c[1]), c[2] + np.sin(a) * r], 1))
    r_ = np.array(r_) / fig.size
    v = np.r_[0, np.cumsum(np.diff(s) / (2 * np.pi * (r_[1:] + r_[:-1]) / 2))]
    F, uv = [], []
    for i in range(len(s) - 1):
        for j in range(AROUND):
            k = (j + 1) % AROUND
            F.append([i * AROUND + j, i * AROUND + k, (i + 1) * AROUND + k, (i + 1) * AROUND + j])
            uv.append([[j / AROUND, 1 - v[i]], [(j + 1) / AROUND, 1 - v[i]], [(j + 1) / AROUND, 1 - v[i + 1]], [j / AROUND, 1 - v[i + 1]]])
    return np.concatenate(P), F, uv, np.repeat(s, AROUND)


def lapped(u, v, across, rows, reach=2.35):
    """Rows of rounded scales, each over the next. Of every place: the scale it lies on
    (row, column), how far down that scale, how far to its side, and how deep in shade."""
    dv, long, half = 1 / rows, reach / rows, 0.56 / across
    got = np.zeros(u.shape, bool)
    row, col, t_, side, dark = np.zeros(u.shape, int), np.zeros(u.shape, int), np.zeros(u.shape), np.zeros(u.shape), np.full(u.shape, 9.0)
    r0 = np.floor(v / dv).astype(int)
    for back in range(3, -2, -1):  # those nearer the head lie on top
        r = r0 - back
        t = (v - r * dv) / long
        shift = 0.5 * (r % 2)
        c = np.floor(u * across - shift + 0.5)
        x = (u - (c + shift) / across) / half
        w = np.where(t < 0.42, 1.0, np.sqrt(np.clip(1 - ((t - 0.42) / 0.58) ** 2, 0, 1)) ** 1.25)
        inside = (np.abs(x) < w) & (t >= 0) & (t < 1)
        new = inside & ~got
        row[new], col[new], t_[new], side[new] = r[new], c[new], t[new], (x / np.maximum(w, 1e-3))[new]
        got |= inside
        # how far out from under the scales above this place lies
        gap = np.where(inside, 0, np.where((t >= 0) & (t < 1.5), np.maximum(np.abs(x) - w, 0) + np.maximum(t - 1, 0) * 3, 9))
        dark = np.where(got & ~new, dark, np.minimum(dark, np.where(gap > 0, gap, 9)))
    return row, col, t_, side, dark


def on_face(P):
    """Scales over a person's temples, cheekbones, brow and jaw: how much, how light."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    ax = np.abs(x)
    a = np.arctan2(ax, np.maximum(z, -0.4) + 0.35)
    k = 9.5
    row, col, t, side, dark = lapped(a * 1.05 + 5, 20 - y, k, k * 1.25)
    own = np.random.default_rng(8).random((512, 512))[row % 512, col % 512]
    val = 0.40 + 0.26 * t + 0.10 * np.exp(-((side / 0.15) ** 2)) - 0.26 * ss(0.22, 0.0, 1 - np.abs(side)) - 0.30 * ss(0.30, 0.0, dark) + 0.12 * (own - 0.5)
    # whole scales come and go, so the edge of the patch is ragged and never cuts one
    ym, am = 20 - (row + 1.1) / (k * 1.25), ((col + 0.5 * (row % 2)) / k - 5) / 1.05
    spot = lambda ca, cy, ra, ry: np.exp(-(((am - ca) / ra) ** 2) - ((ym - cy) / ry) ** 2)
    much = np.maximum.reduce([
        1.15 * spot(0.80, 7.62, 0.22, 0.36), 1.15 * spot(0.60, 7.00, 0.23, 0.12), 1.0 * spot(0.80, 6.62, 0.22, 0.26),
        0.95 * spot(0.0, 7.92, 0.42, 0.16), 0.85 * spot(0.0, 7.62, 0.10, 0.20),
    ])
    on = ss(0.50, 0.62, much + 0.30 * (own - 0.5))
    eye = ss(0.17, 0.23, np.hypot((ax - 0.31) * 0.85, (y - 7.225) * 1.9))
    ear = ss(0.80, 0.86, ax) * (y > 6.65) * (y < 7.85) * (z < 0.52)
    return on * eye * (1 - ear) * (z > -0.6), np.clip(0.5 + 1.25 * (val - 0.5), 0, 1)


def scales(S):
    """One tile: rows of lapped scales over the back, broad plates along the belly.
    It repeats down the body, and the scales shrink with the girth as they should."""
    v, u = np.meshgrid((np.arange(S) + 0.5) / S, (np.arange(S) + 0.5) / S, indexing="ij")
    rows = 34
    row, col, t_, side, dark = lapped(u, v, SCALES, rows)
    row, col = row % rows, col % SCALES
    rng = np.random.default_rng(3)
    own = rng.random((rows, SCALES))
    from_spine = np.abs((((col + 0.5 * (row % 2)) / SCALES + 0.5) % 1) - 0.5)  # 0 spine, 0.5 belly
    g = 0.6 * (cloth.vn(np.stack([u * 40, v * 40, u * 0], -1).astype("f4"), 5) - 0.5)
    edge = np.clip(1 - np.abs(side), 0, 1)
    val = 0.42 + 0.26 * t_ + 0.10 * np.exp(-((side / 0.13) ** 2)) * ss(0.2, 0.5, t_) + 0.12 * (own[row, col] - 0.5)
    val -= 0.26 * ss(0.20, 0.0, edge) + 0.30 * ss(0.30, 0.0, dark)
    val += 0.14 * ss(0.55, 0.85, t_) * ss(0.12, 0.4, edge)
    # colours change from scale to scale, never inside one
    vc = (row + 0.5) / rows
    saddle = from_spine / 0.225 + np.abs((vc * 2) % 1 - 0.5) / 0.30 + 0.25 * (own[row, col] - 0.5)
    mark = ss(1.04, 0.94, saddle) * (1 - 0.65 * ss(0.62, 0.42, saddle))
    pale = ss(0.24, 0.36, from_spine + 0.07 * (own[row, col] - 0.5)) * 0.85
    pale = np.maximum(pale, 0.75 * ss(1.0, 1.06, saddle) * ss(1.34, 1.22, saddle))
    # the belly
    b = np.abs(u - 0.5) / BELLY
    vb = v * PLATES + 0.32 * b**2
    tb = vb % 1
    plate = 0.50 + 0.17 * tb + 0.05 * np.sin(u * 60) * tb - 0.34 * ss(0.10, 0.0, tb) - 0.10 * ss(0.94, 1.0, tb) + 0.10 * ss(0.70, 0.9, tb)
    plate -= 0.30 * ss(0.93, 1.0, b)
    on = ss(1.012, 0.998, b)
    val = val * (1 - on) + plate * on
    pale, mark = pale * (1 - on) + on, mark * (1 - on)
    val = cloth.steps(val + 0.07 * g, g, 9)
    return np.clip(np.stack([val, pale, mark], -1), 0, 1).astype("f4")


# ------------------------------------------------------------ the end of the tail
def blade(root, way, face, L, W, bend=0.0, curl=0.0, nu=5, nv=8):
    """A fin ray with its web: from the root along `way`, bending within its own plane."""
    way, face = way / np.linalg.norm(way), face / np.linalg.norm(face)
    across = np.cross(way, face)
    P, F, uv = [], [], []
    for j in range(nv):
        t = j / (nv - 1)
        a = bend * t
        c = root + (way * np.sin(a) / max(abs(a), 1e-3) * np.sign(a) if abs(a) > 1e-3 else way) * L * t + across * (1 - np.cos(a)) * L * t * 0.5 + face * curl * t * t * L
        d = way * np.cos(a) + across * np.sin(a)
        o = np.cross(d, face)
        w = W * (np.sin(np.pi * (0.10 + 0.90 * t) ** 0.72) ** 0.8 + 0.02)
        for i in range(nu):
            x = i / (nu - 1) * 2 - 1
            P.append(c + o * x * w + face * (0.10 * W * (1 - x * x)) + face * 0.03 * W * np.cos(x * 9))
    for j in range(nv - 1):
        for i in range(nu - 1):
            F.append([j * nu + i, j * nu + i + 1, (j + 1) * nu + i + 1, (j + 1) * nu + i])
            uv.append([[i / (nu - 1), j / (nv - 1)], [(i + 1) / (nu - 1), j / (nv - 1)], [(i + 1) / (nu - 1), (j + 1) / (nv - 1)], [i / (nu - 1), (j + 1) / (nv - 1)]])
    return np.array(P), F, uv


def join(parts):
    P, F, uv, n = [], [], [], 0
    for p, f, q in parts:
        P.append(p)
        F += [[a + n for a in g] for g in f]
        uv += q
        n += len(p)
    return np.concatenate(P), F, uv


def ring(c, r, tube_, axis, nu=20, nv=6, squash=1.0):
    """A band about an axis; `tube_` is (half height, half thickness)."""
    axis = axis / np.linalg.norm(axis)
    x = np.cross(axis, [0, 0, 1.0])
    x /= np.linalg.norm(x)
    y = np.cross(axis, x)
    P, F, uv = [], [], []
    for i in range(nu):
        a = i / nu * 2 * np.pi
        d = x * np.cos(a) + y * np.sin(a)
        for j in range(nv):
            b = j / nv * 2 * np.pi
            P.append(c + d * (r + tube_[1] * np.cos(b)) + axis * tube_[0] * np.sin(b) * squash)
    for i in range(nu):
        for j in range(nv):
            k, l = (i + 1) % nu, (j + 1) % nv
            F.append([i * nv + j, k * nv + j, k * nv + l, i * nv + l])
            uv.append([[i / nu, j / nv], [(i + 1) / nu, j / nv], [(i + 1) / nu, (j + 1) / nv], [i / nu, (j + 1) / nv]])
    return np.array(P), F, uv


DOWN, SIDE, BACK = np.array([0, -1.0, 0]), np.array([1.0, 0, 0]), np.array([0, 0, -1.0])
turned = lambda a: DOWN * np.cos(a) + BACK * np.sin(a)  # within the fin's upright plane


def leaf(o, k):
    """A frond: one long blade and pairs that shorten toward the root."""
    parts = [blade(o - DOWN * 0.05 * k, DOWN, SIDE, 0.40 * k, 0.060 * k)]
    for i in range(4):
        at = o + DOWN * (0.02 + 0.055 * i) * k
        L = (0.21 + 0.035 * np.sin(i * 1.1)) * k
        for s in (1, -1):
            parts.append(blade(at, turned(s * (1.05 - 0.14 * i)), SIDE * s, L, 0.043 * k, bend=-0.55))
    return join(parts)


def fan(o, k):
    """Plumes standing round a hoop."""
    c = o + DOWN * 0.10 * k
    parts = []
    for i in range(11):
        a = (i - 5) / 5 * 2.45
        d = turned(a)
        parts.append(blade(c + d * 0.075 * k, d, SIDE, (0.185 - 0.03 * abs(a) / 2.45) * k, 0.044 * k, bend=0.25 * np.sign(a)))
    return join(parts)


def fluke(o, k):
    """Two swept lobes, and a small one on either side of the root."""
    parts = []
    for s in (1, -1):
        parts.append(blade(o - DOWN * 0.08 * k, turned(s * 0.42), SIDE * s, 0.46 * k, 0.090 * k, bend=0.95, curl=0.06, nu=6, nv=11))
        parts.append(blade(o - DOWN * 0.24 * k, turned(s * 0.75), SIDE * s, 0.19 * k, 0.044 * k, bend=0.7))
    return join(parts)


def fin_paint(S):
    """A web between ribs, ragged and pale at the rim."""
    v, u = np.meshgrid(1 - (np.arange(S) + 0.5) / S, (np.arange(S) + 0.5) / S, indexing="ij")
    x = np.abs(u - 0.5) * 2
    g = noise(np.stack([u * 1.0, v, u * 0], -1), 9, 41, (3, 1, 1)) + 0.5 * noise(np.stack([u, v, u * 0], -1), 40, 42)
    rib = np.exp(-((x / 0.055) ** 2))
    veins = np.exp(-((np.abs(((v - 0.55 * x) * 11) % 1 - 0.5) / 0.10) ** 2)) * ss(0.02, 0.2, x)
    val = 0.40 + 0.22 * v + 0.20 * rib + 0.10 * veins + 0.16 * g - 0.16 * ss(0.25, 0.0, v)
    pale = np.clip(ss(0.45, 1.05, v + 0.25 * x + 0.3 * g), 0, 1)
    dark = 0.55 * veins * (1 - pale) + 0.5 * ss(0.22, 0.0, v)
    return np.clip(np.stack([cloth.steps(val, g, 7), pale, np.clip(dark, 0, 1)], -1), 0, 1).astype("f4")


# ------------------------------------------------------------------ worn on it
def panel(fig, front, nu=11, nv=18):
    """A long hanging of cloth from the belt, before or behind, coming to a point."""
    k = fig.size
    waist = fig.waist[1] - 0.01 * k
    mid = np.pi / 2 if front else -np.pi / 2
    P, S_ = np.zeros((nu, nv, 3)), np.zeros((nu, nv))
    for i in range(nu):
        x = i / (nu - 1) * 2 - 1
        end = (0.66 if front else 0.60) - 0.13 * abs(x) ** 1.2
        out = 0
        for j in range(nv):
            t = j / (nv - 1)
            y = waist + (fig.J["pelvis"][0][1] - end * k - waist) * t
            s = (fig.J["pelvis"][0][1] - y) / k
            a = mid + x * (0.46 + 0.10 * ss(0, 0.5, t)) * (1 if front else -1) * -1
            c = np.array([0, y, fig.J["pelvis"][0][2]])
            r = fig.ring(a, y, c) if s < 0.05 else float(around(fig, np.array([a]), s)[0]) if s > 0.36 else max(fig.ring(a, y, c), float(around(fig, np.array([a]), 0.37)[0]))
            r += (0.030 + 0.018 * ss(0, 0.12, t) + 0.012 * t + 0.010 * t * np.sin(x * 7 + 2 * t)) * k
            out = max(out - 0.004 * k, r)
            P[i, j], S_[i, j] = c + np.array([np.cos(a), 0, np.sin(a)]) * out, s
    F, uv = [], []
    for i in range(nu - 1):
        for j in range(nv - 1):
            q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            F.append([a * nv + b for a, b in q])
            uv.append([[a / (nu - 1) * 0.5 + (0 if front else 0.5), 1 - b / (nv - 1)] for a, b in q])
    F, uv = outward(P.reshape(-1, 3), F, uv, fig.J["pelvis"][0])
    return P.reshape(-1, 3), F, uv, S_.ravel()


def plates(fig):
    """Leather scales in two rows over the hips, open where the panels hang."""
    k = fig.size
    waist = fig.waist[1] - 0.02 * k
    out, S_ = [], []
    for row, (drop, L, n) in enumerate(((0.10, 0.20, 5), (0.0, 0.17, 5))):
        for side in (0, np.pi):
            for i in range(n):
                a0 = side + (i - (n - 1) / 2 + 0.5 * (row % 2) - 0.25) * 0.40
                nu, nv = 5, 6
                P = np.zeros((nu, nv, 3))
                s_ = np.zeros((nu, nv))
                for p in range(nu):
                    x = p / (nu - 1) * 2 - 1
                    for q in range(nv):
                        t = q / (nv - 1)
                        y = waist - (drop + L * t * (1 - 0.22 * x * x)) * k
                        s = (fig.J["pelvis"][0][1] - y) / k
                        a = a0 + x * 0.235 * (1 - 0.35 * t**3)
                        c = np.array([0, y, fig.J["pelvis"][0][2]])
                        r = max(fig.ring(a, y, c), fig.ring(a, waist, np.array([0, waist, c[2]])))
                        P[p, q] = c + np.array([np.cos(a), 0, np.sin(a)]) * (r + (0.028 + 0.012 * row + 0.030 * t + 0.010 * (1 - x * x)) * k)
                        s_[p, q] = s
                F, uv = [], []
                for p in range(nu - 1):
                    for q in range(nv - 1):
                        g = [(p, q), (p + 1, q), (p + 1, q + 1), (p, q + 1)]
                        F.append([b * nv + c_ for b, c_ in g])
                        uv.append([[b / (nu - 1), 1 - c_ / (nv - 1)] for b, c_ in g])
                out.append((P.reshape(-1, 3), F, uv))
                S_.append(s_.ravel())
    P, F, uv = join(out)
    F, uv = outward(P, F, uv, fig.J["pelvis"][0])
    return P, F, uv, np.concatenate(S_)


def outward(P, F, uv, c):
    T = tris(F)
    n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    if (n * (P[T].mean(1) - c) * [1, 0, 1]).sum() < 0:
        F, uv = [q[::-1] for q in F], [q[::-1] for q in uv]
    return F, uv


def bands(fig):
    """Three hoops near the end of the tail."""
    k = fig.size
    out, S_ = [], []
    for s, h in ((3.02, 0.020), (3.12, 0.013), (3.60, 0.016)):
        r = girth(s) * k * (1.10 if "man" in fig.name else 1.0) * 1.05
        out.append(ring(fig.J["pelvis"][0] + DOWN * s * k, r, (h * k, 0.010 * k), DOWN))
        S_.append(np.full(len(out[-1][0]), s))
    return *join(out), np.concatenate(S_)


def write(pk, builds, built):
    S = pk.S
    nb = len(pk.BONES)
    skin = pk.layer("serpent", scales(S))
    fins = pk.layer("serpent_fin", fin_paint(S))
    gear = pk.layer("serpent_gear")
    half = S // 2
    recs = {}

    def put(name, fig, made, kind, L, rect, slot, lods, **kw):
        P, F, uv, s = made
        T = tris(F)
        n = vnormals(P, T)
        if name not in recs:
            recs[name] = pk.add_piece(name, P, F, uv, weights(s, P, nb), kind, L, rect, slot, lods, **kw)
        builds[fig.name].setdefault("pieces", {})[name] = pk.shapes(recs[name], P, n)

    for who in WHO:
        fig = built[who][0]
        k = fig.size
        body = tube(fig)
        put("serpent", fig, body, "body", skin, (0, 0, S), SCALE, (0.42, 0.045), organic=0.935, fine=1.0)
        end = fig.J["pelvis"][0] + DOWN * (LONG - 0.06) * k
        for name, fn in (("tail_leaf", leaf), ("tail_fan", fan), ("tail_fluke", fluke)):
            P, F, uv = fn(end, k)
            s = (fig.J["pelvis"][0][1] - P[:, 1]) / k
            put(name, fig, (P, F, uv, np.maximum(s, 3.4)), "body", fins, (0, 0, S), FIN, (1, 0.25), two=1, organic=0.95)
        f, b = panel(fig, True), panel(fig, False)
        cloth_ = (*join([f[:3], b[:3]]), np.r_[f[3], b[3]])
        if who == WHO[0]:  # painted once, on the first of them
            r = (3, 3, half - 6)
            bk = cloth.bake(cloth_[0], cloth_[1], cloth_[2], S, r)
            img = np.stack([np.clip(c, 0, 1) for c in cloth.cloth(bk, 0.8, 0.034, "diamond", gradient=(0.35, 1.0), worn=0.7, seed=44)], -1)
            pk.LAYERS[gear][1][bk["cell"]] = img[bk["cell"]]
            hide(pk.LAYERS[gear][1], half, S)
        put("tabard", fig, cloth_, "body", gear, (3, 3, half - 6), LEGS, (1, 0.15), two=1)
        put("hip_plates", fig, plates(fig), "body", gear, (half + 3, 3, half - 6), LEATHER, (1, 0.2), two=1)
        put("tail_rings", fig, bands(fig), "body", gear, (3, half + 3, half - 6), GOLD, (1, 0.2), metal=1.0)
        builds[who]["serpent"] = dict(bones=N, step=STEP * k, root=pk.game(fig.J["pelvis"][0]).tolist(), girth=[float(girth(i * STEP) * k) for i in range(N + 1)])
    print("serpent", {n: [l["tris"] for l in r["lods"]] for n, r in recs.items()})


def hide(img, half, S):
    """Tooled leather for the hip plates, and engraved metal for the hoops."""
    v, u = np.meshgrid(1 - (np.arange(half) + 0.5) / half, (np.arange(half) + 0.5) / half, indexing="ij")
    X = np.stack([u, v, u * 0], -1)
    g = noise(X, 7, 51) + 0.5 * noise(X, 30, 52)
    x = np.abs(u - 0.5) * 2
    rim = np.minimum(np.minimum(1 - x, v / 0.9 + 0.25 * x * x * 0), 1)
    low = np.minimum(1 - x, v * 1.3)
    line = np.exp(-(((low - 0.16) / 0.022) ** 2))
    curl = np.exp(-(((np.hypot((u - 0.5) * 1.3, v - 0.45) * 7) % 1 - 0.5) / 0.12) ** 2) * ss(0.22, 0.30, low) * ss(0.34, 0.26, np.hypot((u - 0.5) * 1.3, v - 0.45))
    val = 0.50 + 0.12 * g + 0.16 * ss(0.10, 0.0, low) - 0.22 * line - 0.14 * curl
    img[:half, half:] = np.clip(np.stack([cloth.steps(val, g, 7), 0.7 * ss(0.10, 0.04, low), 0.5 * curl], -1), 0, 1)
    zig = np.abs(((u * 26) % 1) - 0.5) * 2
    cut = np.exp(-(((np.abs(v - 0.5) * 3 - zig * 0.5) / 0.12) ** 2))
    val = 0.62 + 0.18 * np.sin(v * 2 * np.pi) + 0.14 * g - 0.30 * cut
    img[half:, :half] = np.clip(np.stack([cloth.steps(val, g, 7), 0.4 * ss(0.6, 0.8, val), 0.6 * cut], -1), 0, 1)
