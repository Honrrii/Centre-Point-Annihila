"""Hats, and the things people hold at work.

A prop's own y runs along its handle, with the grip at the origin, in metres;
Villager lays that axis across the palm, or through both hands. Hats sit on
heads.canonical() like hair and are fitted to a head the same way.
"""
import numpy as np

import cloth
from hairs import C0, R0
from heads import ss
from rast import tris, vnormals

PATTERNS = ["wood", "metal", "weave", "straw", "wicker", "crust", "paper", "plain"]
GRID = 5


def paint(S):
    """One cell per pattern and colour channel: main, second, third."""
    img = np.zeros((S, S, 3), "f4")
    img[..., 0] = 0.5
    w = S // GRID
    v, u = np.mgrid[0:w, 0:w].astype("f4") / w
    v = 1 - v
    N = lambda a, b, s: cloth.vn(np.stack([u * a, v * b, 0 * u], -1).astype("f4") + 11, s) - 0.5
    val = {
        "wood": 0.50 + 0.42 * N(14, 1.6, 1) + 0.25 * N(46, 3, 2) - 0.18 * ss(0.04, 0.0, np.abs(N(5, 0.8, 3))),
        "metal": 0.46 + 0.30 * N(4, 5, 4) + 0.22 * ss(0.12, 0.0, np.abs(u - 0.3)) + 0.12 * N(30, 30, 5),
        "weave": 0.52 + 0.25 * N(7, 7, 6) + 0.05 * np.sin(u * 220) * np.sin(v * 220),
        "straw": 0.54 + 0.16 * np.sin((v * 13 + 0.35 * np.sin(u * 2 * np.pi * 30)) * 2 * np.pi) + 0.30 * N(60, 9, 7),
        "wicker": 0.50 + 0.22 * np.sign(np.sin(u * np.pi * 26) * np.sin(v * np.pi * 14)) * np.abs(np.sin(u * np.pi * 26)) + 0.2 * N(20, 20, 8),
        "crust": 0.52 + 0.40 * N(5, 5, 9) + 0.30 * ss(0.20, 0.0, np.abs((v * 4 + 0.6 * u) % 1 - 0.5)),
        "paper": 0.62 + 0.10 * N(6, 6, 3) - 0.24 * (np.abs((v * 15) % 1 - 0.5) < 0.13) * (np.abs(u - 0.5) < 0.36) * (N(60, 2, 4) > -0.15),
        "plain": 0.52 + 0.24 * N(5, 5, 5),
    }
    for i in range(len(PATTERNS) * 3):
        c = np.stack([val[PATTERNS[i // 3]], 0 * u + (i % 3 == 1), 0 * u + (i % 3 == 2)], -1)
        y, x = i // GRID * w, i % GRID * w
        img[y : y + w, x : x + w] = c
    return img


class Thing:
    def __init__(o):
        o.P, o.F, o.uv, o.n = [], [], [], 0

    def add(o, P, F, uv, look):
        """`look` is a pattern and a colour, such as "wood0"."""
        i = PATTERNS.index(look[:-1]) * 3 + int(look[-1])
        x, y = i % GRID / GRID, 1 - (i // GRID + 1) / GRID
        k = 1 / GRID
        P = np.asarray(P, float)
        T = tris(F)
        c = P.mean(0)
        g = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
        if (g * (P[T].mean(1) - c)).sum() < 0:
            F, uv = [q[::-1] for q in F], [q[::-1] for q in uv]
        o.F += [[a + o.n for a in q] for q in F]
        o.uv += [[[x + k * (0.03 + 0.94 * a), y + k * (0.03 + 0.94 * b)] for a, b in q] for q in uv]
        o.P.append(P)
        o.n += len(P)
        return o

    def turned(o, rows, look, n=12, at=(0, 0, 0), M=np.eye(3), wobble=0.0, oval=1.0):
        """Rows of (radius, height), as on a lathe."""
        P, F, uv = [], [], []
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.array(rows, float), axis=0), axis=1))]
        L /= L[-1]
        for r, y in rows:
            for j in range(n + 1):
                a = np.pi + j / n * 2 * np.pi  # the seam goes to the back
                P.append([r * np.sin(a), y + wobble * r * np.sin(3 * a + 1), r * np.cos(a) * oval])
        for i in range(len(rows) - 1):
            for j in range(n):
                a, b = i * (n + 1) + j, (i + 1) * (n + 1) + j
                F.append([a, a + 1, b + 1, b])
                uv.append([[j / n, L[i]], [(j + 1) / n, L[i]], [(j + 1) / n, L[i + 1]], [j / n, L[i + 1]]])
        return o.add(np.array(P) @ np.asarray(M).T + at, F, uv, look)

    def rod(o, a, b, ra, rb, look, n=7):
        a, b = np.array(a, float), np.array(b, float)
        L = np.linalg.norm(b - a)
        y = (b - a) / L
        x = np.cross(y, [0.13, 0.2, 1.0])
        x /= np.linalg.norm(x)
        M = np.stack([x, y, np.cross(x, y)], 1)
        return o.turned([(1e-4, 0), (ra, 0), ((ra + rb) / 2, L / 2), (rb, L), (1e-4, L)], look, n, a, M)

    def ball(o, c, r, look, n=10, m=7):
        r = np.array([r, r, r] if np.isscalar(r) else r, float)
        rows = [(np.sin(t) + 1e-4, -np.cos(t)) for t in np.linspace(0, np.pi, m)]
        return o.turned(rows, look, n, c, np.diag(r))

    def box(o, c, s, look, M=np.eye(3)):
        c, s = np.array(c, float), np.array(s, float) / 2
        for ax in range(3):
            for sg in (-1, 1):
                q = []
                for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    p = np.zeros(3)
                    p[ax], p[(ax + 1) % 3], p[(ax + 2) % 3] = sg, a, b
                    q.append(np.asarray(M) @ (p * s))
                # a face at a time keeps the edges crisp
                F = [[0, 1, 2, 3]] if sg > 0 else [[3, 2, 1, 0]]
                o._face(np.array(q) + c, F, look)
        return o

    def _face(o, P, F, look):
        i = PATTERNS.index(look[:-1]) * 3 + int(look[-1])
        x, y, k = i % GRID / GRID, 1 - (i // GRID + 1) / GRID, 1 / GRID
        e = [np.linalg.norm(P[1] - P[0]), np.linalg.norm(P[3] - P[0])]
        U = [[0, 0], [1, 0], [1, 1], [0, 1]] if e[0] < e[1] else [[0, 0], [0, 1], [1, 1], [1, 0]]
        o.F += [[a + o.n for a in q] for q in F]
        o.uv += [[[x + k * (0.03 + 0.94 * U[a][0]), y + k * (0.03 + 0.94 * U[a][1])] for a in q] for q in F]
        o.P.append(P)
        o.n += 4

    def done(o):
        return np.concatenate(o.P), o.F, o.uv


def rx(d):
    a = np.radians(d)
    return np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])


# name: (how it is held, three colours, builder)
#   grip: in the right palm. two: through both hands. between: resting on both.
PROPS, HATS = {}, {}


def prop(hold, *tint, **extra):
    def deco(fn):
        PROPS[fn.__name__] = (hold, tint, extra, fn)
        return fn

    return deco


def hat(*tint):
    def deco(fn):
        HATS[fn.__name__] = (tint, fn)
        return fn

    return deco


@prop("grip", "7a5636", "6a6a72", "3a2a24")
def hammer(t):
    t.rod((0, -0.10, 0), (0, 0.22, 0), 0.015, 0.012, "wood0")
    t.rod((0, -0.10, 0), (0, 0.02, 0), 0.018, 0.017, "weave2")
    t.box((0, 0.225, 0.004), (0.046, 0.050, 0.070), "metal1")
    t.box((0, 0.225, 0.058), (0.058, 0.062, 0.042), "metal1")
    t.box((0, 0.228, -0.055), (0.050, 0.028, 0.055), "metal1", rx(-12))


@prop("two", "8a6a44", "c0a058", "8a3f36")
def broom(t):
    t.rod((0, -0.62, 0), (0, 0.55, 0), 0.015, 0.013, "wood0")
    t.turned([(0.018, -0.56), (0.038, -0.62), (0.050, -0.70), (0.088, -0.92), (0.098, -1.02), (0.001, -1.00)], "straw1", 12, oval=0.55)
    for y in (-0.63, -0.68):
        t.turned([(0.036, y - 0.012), (0.049, y), (0.036, y + 0.012)], "weave2", 12, oval=0.62)


@prop("two", "7a5a3a", "5a5a60", "3a2a24")
def hoe(t):
    t.rod((0, -0.72, 0), (0, 0.60, 0), 0.015, 0.014, "wood0")
    t.rod((0, -0.70, 0), (0, -0.78, 0.03), 0.018, 0.013, "metal1")
    t.box((0, -0.81, 0.09), (0.16, 0.012, 0.13), "metal1", rx(28))


@prop("grip", "6a4a30", "d8c8a0", "2f7a78", tip=[0, 2.25, 0], line="fishing_line")
def fishing_rod(t):
    t.rod((0, -0.34, 0), (0, 0.16, 0), 0.016, 0.014, "weave2")
    t.rod((0, 0.14, 0), (0, 1.1, 0), 0.012, 0.009, "wood0")
    t.rod((0, 1.08, 0), (0, 2.25, 0), 0.0085, 0.003, "wood0", 5)
    for y in (0.5, 1.1, 1.7):
        t.turned([(0.013, y - 0.012), (0.014, y + 0.012)], "weave1", 6)
    t.turned([(0.001, -0.03), (0.042, -0.03), (0.046, 0), (0.042, 0.03), (0.001, 0.03)], "wood0", 12, (0.045, 0.02, 0), np.array([[0, 1, 0], [-1, 0, 0], [0, 0, 1]]))


@prop("part", "d8d0c0", "e8e0d0", "b03a2e")
def fishing_line(t):
    t.rod((0, -1.95, 0), (0, 0, 0), 0.0018, 0.0018, "plain0", 3)
    t.turned([(0.001, -2.02), (0.026, -1.98), (0.030, -1.95)], "plain1", 8)
    t.turned([(0.030, -1.95), (0.024, -1.91), (0.004, -1.88)], "plain2", 8)


@prop("between", "5a2f34", "e6d8b8", "c9a45a", lift=[0, 0.03, -0.02], tilt=-38)
def book(t):
    for s in (1, -1):
        M = np.array([[np.cos(0.20), -s * np.sin(0.20), 0], [s * np.sin(0.20), np.cos(0.20), 0], [0, 0, 1]])
        t.box(M @ [s * 0.086, 0, 0], (0.172, 0.008, 0.245), "weave0", M)
        t.box(M @ [s * 0.082, 0.014, 0], (0.158, 0.022, 0.228), "paper1", M)
    t.box((0.02, 0.027, -0.06), (0.012, 0.003, 0.18), "weave2")


@prop("between", "8a6844", "a8482e", "6a8a3e", lift=[0, 0.10, -0.04], tilt=0)
def crate(t):
    w, h, d = 0.44, 0.24, 0.30
    for y in (-0.08, 0.0, 0.08):
        for s in (1, -1):
            t.box((0, y, s * d / 2), (w, 0.066, 0.016), "wood0")
            t.box((s * w / 2, y, 0), (0.016, 0.066, d), "wood0")
    for s in (1, -1):
        for q in (1, -1):
            t.box((s * (w / 2 - 0.018), 0, q * (d / 2 - 0.018)), (0.03, h + 0.02, 0.03), "wood0")
    t.box((0, -0.10, 0), (w - 0.02, 0.016, d - 0.02), "wood0")
    rng = np.random.default_rng(3)
    for i in range(4):
        for j in range(3):
            t.ball(((i - 1.5) * 0.092 + rng.uniform(-0.008, 0.008), 0.055 + rng.uniform(0, 0.03), (j - 1) * 0.088), 0.050, "crust1" if rng.uniform() < 0.75 else "plain2", 8, 6)


@prop("between", "a8783e", "c88a48", "e8dcc0", lift=[0, 0.02, -0.06], tilt=0)
def basket(t):
    t.turned([(0.001, -0.10), (0.13, -0.10), (0.165, -0.02), (0.185, 0.06), (0.195, 0.065), (0.170, 0.055), (0.001, 0.03)], "wicker0", 18, oval=0.75)
    arc = [np.array([0, 0.05 + 0.25 * np.sin(a), 0.14 * np.cos(a)]) for a in np.linspace(0, np.pi, 9)]
    for a, b in zip(arc, arc[1:]):
        t.rod(a, b, 0.011, 0.011, "wicker0", 6)
    for x, z, k in ((-0.08, 0.03, 20), (0.03, -0.04, -15), (0.10, 0.04, 40)):
        t.ball((x, 0.075, z), (0.075, 0.042, 0.045), "crust1", 9, 6)
    t.box((0.0, 0.052, 0.085), (0.24, 0.006, 0.10), "weave2", rx(35))


@prop("grip", "c08040", "e8c890", "8a5628")
def loaf(t):
    t.ball((0, 0.03, 0.0), (0.040, 0.095, 0.036), "crust0", 10, 8)


@prop("grip", "8a6844", "5a5a60", "e8dcc0")
def mug(t):
    t.turned([(0.001, -0.05), (0.036, -0.05), (0.040, 0.0), (0.038, 0.06), (0.032, 0.06), (0.030, 0.035), (0.001, 0.035)], "wood0", 10, (-0.05, 0, 0))
    for y in (-0.03, 0.04):
        t.turned([(0.040, y - 0.007), (0.043, y), (0.040, y + 0.007)], "metal1", 10, (-0.05, 0, 0))


@prop("haft", "7a5636", "7c7c86", "3a2a24")
def axe(t):
    t.rod((0, -0.30, 0), (0, 0.46, 0), 0.015, 0.013, "wood0")
    t.rod((0, -0.30, 0), (0, -0.16, 0), 0.018, 0.017, "weave2")
    t.box((0, 0.43, -0.012), (0.034, 0.066, 0.062), "metal1")
    for i, (z, h, w) in enumerate(((0.035, 0.070, 0.026), (0.072, 0.094, 0.017), (0.104, 0.124, 0.008))):
        t.box((0, 0.428 - 0.006 * i, z), (w, h, 0.040), "metal1")


@prop("grip", "8a6844", "5a5a60", "3a2a24")
def ladle(t):
    t.rod((0, 0.10, 0), (0, -0.30, 0), 0.010, 0.008, "wood0")
    t.ball((0, -0.32, 0.02), (0.034, 0.026, 0.040), "wood0", 9, 6)


@prop("grip", "6f7f86", "8a9aa0", "3a2a24")
def watering_can(t):
    M = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]])  # it hangs from the hand, along the fingers
    t.turned([(0.001, -0.31), (0.092, -0.31), (0.096, -0.29), (0.088, -0.13), (0.080, -0.115), (0.001, -0.125)], "metal0", 14, (0, 0, 0), M)
    for y in (-0.285, -0.15):
        t.turned([(0.092, y - 0.006), (0.098, y), (0.090, y + 0.006)], "metal1", 14, (0, 0, 0), M)
    arc = [np.array([0, 0.075 * np.cos(a), 0.125 - 0.125 * np.sin(a)]) for a in np.linspace(0, np.pi, 7)]
    for a, b in zip(arc, arc[1:]):
        t.rod(a, b, 0.010, 0.010, "metal1", 6)
    t.rod((0, 0.08, 0.27), (0, 0.30, 0.10), 0.017, 0.011, "metal0")
    t.ball((0, 0.31, 0.092), (0.026, 0.020, 0.026), "metal1", 9, 6)


@prop("span", "a06a34", "e0c48c", "3a2218")
def lute(t):
    t.ball((0, 0.06, -0.035), (0.125, 0.165, 0.070), "wood0", 14, 8)
    t.ball((0, 0.06, -0.012), (0.118, 0.156, 0.026), "wood1", 14, 6)
    t.turned([(0.034, -0.003), (0.034, 0.003), (0.001, 0.003)], "wood2", 12, (0, 0.10, 0.012), rx(90))
    t.box((0, 0.0, 0.014), (0.075, 0.014, 0.010), "wood2")
    t.box((0, 0.36, 0.0), (0.040, 0.36, 0.020), "wood0")
    t.box((0, 0.35, 0.011), (0.034, 0.36, 0.006), "wood2")
    t.box((0, 0.575, -0.030), (0.046, 0.10, 0.016), "wood0", rx(-38))
    for i in range(4):
        x = (i - 1.5) * 0.007
        t.rod((x, 0.0, 0.020), (x, 0.535, 0.016), 0.0009, 0.0009, "plain1", 3)
        t.ball(((-1) ** i * 0.032, 0.56 + 0.02 * (i // 2), -0.030), 0.009, "wood2", 6, 5)


@prop("grip", "c8b89a", "a88a6a", "8a3f36")
def rag(t):
    t.ball((0, 0, 0.02), (0.014, 0.105, 0.120), "weave0", 11, 6)
    t.ball((0.006, 0.06, -0.05), (0.018, 0.050, 0.060), "weave0", 8, 5)
    t.ball((0.005, -0.06, 0.09), (0.015, 0.055, 0.070), "weave2", 8, 5)


@prop("between", "3f6a78", "e0d4b8", "c9a45a", lift=[0, -0.05, 0.0], tilt=-20)
def needlework(t):
    for i, (x, y, w, d, a) in enumerate(((0.0, 0.0, 0.15, 0.22, 0), (0.093, -0.045, 0.12, 0.21, -58), (-0.093, -0.045, 0.12, 0.21, 58), (0.128, -0.135, 0.10, 0.20, -84), (-0.128, -0.135, 0.10, 0.20, 84))):
        q = np.radians(a)
        t.box((x, y, 0.01 * i), (w, 0.010, d), "weave0", np.array([[np.cos(q), -np.sin(q), 0], [np.sin(q), np.cos(q), 0], [0, 0, 1]]))
    t.ball((0.02, 0.006, 0.03), (0.075, 0.016, 0.080), "weave0", 10, 6)
    t.box((0, 0.012, 0.085), (0.13, 0.010, 0.026), "weave2")


# Things that stand on the ground in front of whoever is using them. `ahead` is
# how far, in metres for a figure of size 1.


@prop("set", "8a6a48", "d2ac74", "4a3626", ahead=0.86)
def chopping_block(t):
    t.turned([(0.001, 0), (0.235, 0), (0.215, 0.06), (0.200, 0.20), (0.205, 0.34), (0.196, 0.36)], "wood2", 13, wobble=0.10)
    t.turned([(0.196, 0.36), (0.001, 0.362)], "wood1", 13, wobble=0.10)
    t.rod((0.02, 0.36, 0.0), (0.03, 0.60, 0.01), 0.058, 0.055, "wood2", 8)
    t.turned([(0.054, 0.601), (0.001, 0.603)], "wood1", 8, (0.03, 0, 0.01))
    for a, b in (((-0.55, 0.05, 0.10), (-0.32, 0.05, -0.12)), ((-0.50, 0.05, -0.12), (-0.30, 0.06, 0.12)), ((0.34, 0.05, 0.16), (0.60, 0.05, 0.02)), ((-0.46, 0.13, 0.08), (-0.34, 0.14, -0.12)), ((0.36, 0.04, -0.20), (0.50, 0.05, -0.02))):
        t.rod(a, b, 0.050, 0.047, "wood2", 6)
        d = (np.array(b) - a) / np.linalg.norm(np.array(b) - a)
        t.rod(np.array(b), np.array(b) + d * 0.004, 0.046, 0.044, "wood1", 6)


@prop("set", "8a6844", "5a5a60", "9fc4cc", ahead=0.62)
def wash_tub(t):
    t.turned([(0.001, 0.01), (0.25, 0.0), (0.275, 0.17), (0.300, 0.36), (0.282, 0.36), (0.262, 0.24)], "wood0", 18)
    t.turned([(0.268, 0.30), (0.001, 0.305)], "plain2", 18)
    for y in (0.08, 0.27):
        r = 0.255 + y * 0.125
        t.turned([(r, y - 0.014), (r + 0.008, y), (r, y + 0.014)], "metal1", 18)
    t.box((0, 0.37, 0.10), (0.26, 0.42, 0.018), "wood0", rx(28))
    for i in range(6):
        y = 0.26 + 0.045 * i
        t.box((0, y, 0.10 - 0.012 + (y - 0.37) * np.tan(np.radians(28))), (0.22, 0.012, 0.014), "metal1", rx(28))
    for x, z, q in ((-0.10, -0.12, 0.06), (0.06, -0.16, 0.05), (0.14, -0.06, 0.045), (-0.17, 0.00, 0.045)):
        t.ball((x, 0.31, z), (q, q * 0.5, q), "paper0" if q > 0.055 else "plain1", 8, 5)


@prop("set", "3c3a40", "6b4a30", "b8562c", ahead=0.74)
def cooking_pot(t):
    top = np.array([0, 1.28, 0])
    for a in (0.5, 0.5 + 2.094, 0.5 + 4.189):
        t.rod((0.46 * np.sin(a), 0, 0.46 * np.cos(a)), top + [-0.03 * np.sin(a), 0.04, -0.03 * np.cos(a)], 0.016, 0.012, "wood1", 6)
    t.rod((0, 0.80, 0), (0, 1.26, 0), 0.005, 0.005, "metal0", 4)
    t.turned([(0.001, 0.36), (0.13, 0.37), (0.215, 0.46), (0.225, 0.57), (0.195, 0.655), (0.215, 0.675), (0.200, 0.68), (0.180, 0.63)], "metal0", 16)
    t.turned([(0.186, 0.625), (0.001, 0.632)], "crust2", 14)
    for i in range(9):
        a = i / 9 * 2 * np.pi
        t.ball((0.27 * np.sin(a), 0.035, 0.27 * np.cos(a)), (0.065, 0.05, 0.055), "metal0", 7, 5)
    for a in (0.3, 1.4, 2.4):
        t.rod((0.20 * np.sin(a), 0.04, 0.20 * np.cos(a)), (-0.20 * np.sin(a), 0.09, -0.20 * np.cos(a)), 0.030, 0.026, "wood1", 6)


@prop("set", "8a6844", "6b4a30", "a88a6a", ahead=0.72)
def crate_pile(t):
    def one(c, w, h, d):
        c = np.array(c, float)
        t.box(c, (w - 0.03, h - 0.02, d - 0.03), "wood1")
        for s in (1, -1):
            for y in (-1, 0, 1):
                t.box(c + [0, y * h * 0.33, s * (d / 2 - 0.008)], (w, h * 0.29, 0.018), "wood0")
                t.box(c + [s * (w / 2 - 0.008), y * h * 0.33, 0], (0.018, h * 0.29, d), "wood0")
            t.box(c + [0, h / 2 - 0.004, s * d * 0.25], (w, 0.018, d * 0.44), "wood0")
            for q in (1, -1):
                t.box(c + [s * (w / 2 - 0.02), 0, q * (d / 2 + 0.004)], (0.045, h, 0.012), "wood1")

    one((0.40, 0.16, 0.02), 0.52, 0.32, 0.40)
    one((0.42, 0.46, 0.03), 0.48, 0.28, 0.36)
    one((-0.44, 0.09, 0.05), 0.46, 0.18, 0.36)


@prop("set", "a85f3c", "4c7a3a", "d8788a", ahead=0.80)
def flower_tub(t):
    t.turned([(0.001, 0), (0.17, 0), (0.215, 0.24), (0.235, 0.25), (0.235, 0.29), (0.205, 0.29), (0.195, 0.25), (0.001, 0.25)], "plain0", 16)
    rng = np.random.default_rng(5)
    for i in range(16):
        a, r = i * 2.4, 0.18 * np.sqrt((i + 0.5) / 16)
        x, z, h = r * np.sin(a), r * np.cos(a), 0.40 + rng.uniform(0, 0.16) - r * 0.5
        t.rod((x * 0.7, 0.24, z * 0.7), (x, h, z), 0.006, 0.004, "plain1", 4)
        t.ball((x * 1.15, h - 0.08, z * 1.15), (0.060, 0.045, 0.060), "weave1", 7, 5)
        if i % 2 == 0:
            t.ball((x, h + 0.01, z), (0.034, 0.024, 0.034), "plain2", 7, 5)


TILT = rx(-7)


def crown(t, rows, look, n=20, M=TILT, **k):
    """Rows of (radius against the skull's, height), laid level round the head."""
    t.turned([(r * R0[0], y) for r, y in rows], look, n, (0, 7.90, C0[2] - 0.02), M, oval=R0[2] / R0[0], **k)


@hat("c8a860", "e0cc90", "2f6a70")
def straw(t):
    crown(t, [(1.18, -0.02), (1.20, 0.10), (1.13, 0.52), (0.98, 0.74), (0.55, 0.84), (0.001, 0.86)], "straw0", 24)
    crown(t, [(1.14, -0.02), (1.55, -0.06), (1.95, -0.16), (2.22, -0.30), (2.24, -0.33), (1.95, -0.21), (1.55, -0.10), (1.14, -0.06)], "straw0", 28, wobble=0.012)
    crown(t, [(1.21, -0.01), (1.235, 0.05), (1.215, 0.17), (1.20, 0.20)], "weave2", 24)


@hat("e6dcc8", "cfc0a4", "933c2d")
def baker(t):
    crown(t, [(1.13, -0.20), (1.16, -0.18), (1.15, 0.10), (1.12, 0.12)], "weave1", 24)
    crown(t, [(1.12, 0.08), (1.42, 0.26), (1.50, 0.46), (1.36, 0.66), (0.90, 0.80), (0.40, 0.76), (0.001, 0.72)], "weave0", 26, wobble=0.045)


@hat("58437e", "d297a5", "fd8974")
def bonnet(t):
    crown(t, [(1.14, -0.16), (1.18, -0.12), (1.17, 0.08), (1.14, 0.10)], "weave1", 24)
    crown(t, [(1.17, -0.02), (1.32, 0.14), (1.36, 0.36), (1.12, 0.62), (0.55, 0.76), (0.001, 0.78)], "weave0", 24, M=rx(-9), wobble=0.03)
    c = np.array([0.66, 8.00, 0.86])
    n = np.array([0.55, 0.15, 0.82])
    a = np.cross(n, [0, 1, 0])
    a /= np.linalg.norm(a)
    b = np.cross(n, a)
    for j in range(6):
        q = j / 6 * 2 * np.pi
        d = a * np.cos(q) + b * np.sin(q)
        M = np.stack([d, n, np.cross(d, n)], 1)
        t.turned([(1e-3, -0.02), (0.10, 0), (0.07, 0.03), (1e-3, 0.03)], "plain2", 8, c + d * 0.13, M)
    t.ball(c + n * 0.05, 0.065, "crust1", 8, 6)


@hat("264f79", "5dc7c1", "3d2537")
def cap(t):
    crown(t, [(1.13, -0.14), (1.17, -0.10), (1.16, 0.12), (1.13, 0.14)], "weave1", 24)
    crown(t, [(1.165, 0.02), (1.22, 0.24), (1.10, 0.50), (0.72, 0.70), (0.30, 0.76), (0.001, 0.77)], "weave0", 24, wobble=0.02)


@hat("663272", "dd8227", "492631")
def headscarf(t):
    M = rx(-20)
    crown(t, [(1.15, -0.12), (1.19, -0.06), (1.18, 0.10), (1.14, 0.14)], "weave1", 24, M=M)
    crown(t, [(1.17, 0.02), (1.20, 0.28), (1.08, 0.54), (0.68, 0.72), (0.001, 0.77)], "weave0", 24, M=M, wobble=0.02)
    t.ball((0.0, 7.42, -1.10), (0.17, 0.13, 0.12), "weave1", 9, 6)
    for s in (1, -1):
        t.rod((s * 0.05, 7.38, -1.14), (s * 0.20, 6.85, -1.24), 0.10, 0.05, "weave1", 6)


def write(pk):
    L = pk.layer("props", paint(pk.S))
    full = (0, 0, pk.S)
    for n, (hold, tint, extra, fn) in PROPS.items():
        t = Thing()
        fn(t)
        P, F, uv = t.done()
        r = pk.add_piece("prop_" + n, P, F, uv, pk.one(len(P)), "prop", L, full, 3, (1,), extra=dict(hold=hold, tint=list(tint), **extra))
        r["shape"] = pk.shapes(r, P, vnormals(P, tris(F)))
    for n, (tint, fn) in HATS.items():
        t = Thing()
        fn(t)
        P, F, uv = t.done()
        r = pk.add_piece("hat_" + n, P, F, uv, pk.one(len(P), head=1), "hair", L, full, 13, (1, 0.25), extra=dict(tint=list(tint)))
        r["shape"] = pk.shapes(r, P, vnormals(P, tris(F)))
        pk.ON_HEAD["hat_" + n] = P, tris(F)
