"""Paints Bellhaven's shared surface set (ENV-004). Original work, made in code.

Twenty-four tileable painterly surfaces go into two 4x6 sheets that Godot imports
as texture arrays, so every building, prop, cliff and patch of ground can share
one or two materials:

    game/assets/bellhaven/env004/surfaces_colour.webp   colour (sRGB)
    game/assets/bellhaven/env004/surfaces_relief.webp   normal X, normal Y, height

Layer order is LAYERS below; the shaders and kit scripts use the same numbers.
Colours and shapes follow Honri's reference sheets (Annihila.zip, buildingAsset
1-8 and Vegetation&Formations): warm brown shake, mossy grey rubble, cream
plaster, chipped teal and ochre boards, dark ink in the seams.

    python3 pipeline/textures/paint_surfaces.py [--preview DIR]

Needs numpy, scipy and Pillow. Same seed, same pixels.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

N = 1024
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "game", "assets", "bellhaven", "env004")
LAYERS = ["stone", "plaster", "timber", "shingle", "boards", "thatch", "metal", "glass",
          "weave", "cloth", "rock", "bark", "grass", "soil", "cobble", "litter",
          # Golden Horizon: Upper Bellhaven's masonry, tiles and metal, brick, fields.
          "ashlar", "flagstone", "gold", "glazed", "claytile", "carved", "furrow", "brick"]
ROWS = len(LAYERS) // 4
Y, X = np.mgrid[0:N, 0:N].astype(np.float32) / N
RNG = np.random.default_rng(1113)


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255


def noise(freq, octaves=4, ax=1.0, ay=1.0, seed=None):
    """Tileable fractal noise in 0..1. ax/ay above 1 stretch it along x or y."""
    rng = np.random.default_rng(seed if seed is not None else RNG.integers(1 << 30))
    fy = np.fft.fftfreq(N, 1 / N)[:, None] * ay
    fx = np.fft.rfftfreq(N, 1 / N)[None, :] * ax
    f = np.sqrt(fx * fx + fy * fy)
    amp = np.zeros_like(f)
    for o in range(octaves):
        c = freq * 2 ** o
        amp += np.exp(-((f - c) / (c * 0.45)) ** 2) / (c * 0.5 ** -o) * (0.55 ** o) * 2 ** o
    spec = np.fft.rfft2(rng.standard_normal((N, N))) * amp
    out = np.fft.irfft2(spec, s=(N, N))
    lo, hi = np.percentile(out, [1, 99])
    return np.clip((out - lo) / (hi - lo), 0, 1).astype(np.float32)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    if np.ndim(t) == 2:
        t = t[..., None]
    return a + (b - a) * t


def warp(img, amount, freq=6, seed=1):
    """Push pixels about with smooth noise, so edges look drawn by hand."""
    dx = (noise(freq, 3, seed=seed) - .5) * amount * N
    dy = (noise(freq, 3, seed=seed + 1) - .5) * amount * N
    coords = [Y * N + dy, X * N + dx]
    return map_coordinates(img, coords, order=1, mode="grid-wrap")


def cells(points, sx=1.0, sy=1.0):
    """Periodic Voronoi: nearest id, distance to the seam, offset from centre."""
    k = len(points)
    tiled = np.concatenate([points + (i, j) for i in (-1, 0, 1) for j in (-1, 0, 1)])
    ids = np.tile(np.arange(k), 9)
    scale = np.array([sx, sy])
    wx = X + (noise(9, 3, seed=5) - .5) * .02
    wy = Y + (noise(9, 3, seed=6) - .5) * .02
    q = np.stack([wx.ravel(), wy.ravel()], 1) * scale
    d, i = cKDTree(tiled * scale).query(q, k=2, workers=-1)
    a, b = tiled[i[:, 0]] * scale, tiled[i[:, 1]] * scale
    mid = (a + b) / 2
    n = b - a
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    seam = np.abs(((mid - q) * n).sum(1))
    off = (q - a) / scale
    sh = (N, N)
    return ids[i[:, 0]].reshape(sh), seam.reshape(sh).astype(np.float32), off.reshape(N, N, 2).astype(np.float32)


def courses(rows, per_row, jx, jy, seed):
    rng = np.random.default_rng(seed)
    pts = []
    for r in range(rows):
        n = per_row + rng.integers(-1, 2)
        ph = rng.random()
        for c in range(n):
            pts.append(((c + ph + rng.uniform(-jx, jx)) / n % 1, (r + .5 + rng.uniform(-jy, jy)) / rows % 1))
    return np.array(pts)


def strokes(col, amount=.06, ax=.35, ay=1.0, seed=3):
    """Broad brush marks: value and slight hue shifts, in two sizes."""
    a = noise(14, 3, ax, ay, seed) - .5
    b = noise(46, 2, ax, ay, seed + 1) - .5
    v = a * amount * 1.4 + b * amount * .7
    warm = (noise(5, 2, seed=seed + 2) - .5) * amount
    return np.clip(col * (1 + v[..., None] * 1.6) + np.stack([warm, warm * .2, -warm], -1) * .5, 0, 1)


def pick(ids, palette, seed, spread=.1):
    rng = np.random.default_rng(seed)
    k = ids.max() + 1
    pal = np.array([rgb(p) for p in palette])
    c = pal[rng.integers(len(pal), size=k)] * (1 + rng.uniform(-spread, spread, (k, 1)))
    return c[ids].astype(np.float32)


def stones(rows, per_row, palette, gap, sy, seed, seam_col, moss=.6, flat=.35):
    ids, seam, off = cells(courses(rows, per_row, .22, .13, seed), 1.0, sy)
    edge = step(gap * .35, gap * 1.9, seam)
    chip = noise(24, 3, seed=seed + 9)
    face = step(gap * .3, gap * 5.0, seam)
    h = edge * (flat + (1 - flat) * face) * (.86 + .22 * chip)
    rng = np.random.default_rng(seed + 2)
    tilt = rng.uniform(-1, 1, (ids.max() + 1, 2))[ids]
    size = 1 / per_row
    lean = (off * tilt).sum(-1) / size
    h = h * (1 + lean * .28)
    col = pick(ids, palette, seed + 4)
    # Painted planes: light catches the upper left of every stone.
    col = col * (1 + (-(off[..., 0] * .5 + off[..., 1] * sy) / size * .42 * edge)[..., None].clip(-.24, .3))
    col = strokes(col, .1, .6, 1, seed + 5)
    rim = step(gap * 1.0, gap * 1.9, seam) * (1 - step(gap * 2.0, gap * 4.2, seam))
    col = col * (1 + .16 * rim[..., None] * (off[..., 1] < 0)[..., None])
    col = mix(rgb(seam_col), col, step(gap * .55, gap * 1.35, seam))
    if moss:
        m = noise(5, 4, seed=seed + 7)
        mm = step(.62 - .1 * moss, .82, m + .22 * (1 - step(gap, gap * 4, seam))) * moss
        green = mix(rgb("4f5f2c"), rgb("8b9a45"), noise(40, 3, seed=seed + 8))
        col = mix(col, green, mm * .85)
        h = np.maximum(h, mm * .72)
    return col, h


def stone():
    return stones(9, 6, ["8b8a80", "9c988a", "7b7d78", "a69f8d", "8f8878", "848c88", "77746b"], .0085, 1.5, 21, "38342f", .38)


def cobble():
    col, h = stones(8, 6, ["9a8c78", "ab9c84", "8a7f70", "b5a78e", "9c8a72", "8c8579", "a08f7a"], .0085, 1.12, 77, "41372b", .16, .6)
    grit = noise(120, 2, seed=78)
    return np.clip(col * (.95 + .1 * grit[..., None]), 0, 1), h


def plaster():
    a, b, c = noise(3, 4, seed=31), noise(8, 4, seed=32), noise(60, 3, seed=33)
    col = mix(rgb("e6d3a8"), rgb("f3e6c4"), a)
    col = mix(col, rgb("cdb283"), step(.62, .95, b) * .6)
    flake = step(.80, .83, noise(4, 5, seed=34))
    col = mix(col, rgb("b79a70"), flake * .75)
    col = strokes(col, .055, .8, 1, 35)
    crack = 1 - step(0, .012, np.abs(noise(4, 4, seed=36) - .5))
    crack *= step(.55, .75, noise(3, 2, seed=37))
    col = mix(col, rgb("8d7450"), crack * .55)
    return col, .6 + .12 * b + .06 * c - .25 * flake - .2 * crack


def grain(seed, lines=30):
    w = noise(5, 3, 3.2, .8, seed)
    knots = noise(3, 2, 1.2, 1, seed + 1)
    phase = Y * lines + (w - .5) * 5 + step(.75, 1, knots) * 3
    g = .5 + .5 * np.sin(phase * 2 * np.pi)
    return .55 * g + .45 * noise(70, 3, 9, 1, seed + 2)


def timber():
    g = grain(41, 16)
    col = mix(rgb("4d3320"), rgb("946741"), g ** .8)
    col = mix(col, rgb("a77b50"), step(.7, 1, noise(8, 3, 4, 1, 44)) * .4)
    split = 1 - step(0, .025, np.abs(noise(6, 3, 7, 1, 45) - .5))
    split *= step(.5, .7, noise(4, 2, 2, 1, 46))
    col = mix(col, rgb("2b1c12"), split * .8)
    return strokes(col, .07, 2.5, .6, 47), .55 + .3 * g - .45 * split


def boards():
    rows = 8
    y = Y * rows
    r = np.floor(y).astype(int) % rows
    f = y - np.floor(y)
    rng = np.random.default_rng(51)
    joint = rng.random(rows)[r]
    dx = np.abs((X - joint + .5) % 1 - .5)
    seam = np.minimum(np.minimum(f, 1 - f) / rows, dx)
    seam = seam + (noise(18, 3, 4, 1, 52) - .5) * .004
    g = grain(53, 40)
    # Pale, neutral paint: the shader tints it teal, ochre or leaves it bare.
    paint = mix(rgb("c9c5ba"), rgb("efece2"), g) * (1 + rng.uniform(-.09, .09, rows))[r][..., None]
    wood = mix(rgb("5a4433"), rgb("8d6e50"), g)
    chips = step(.60, .66, noise(7, 5, 3.4, 1, 54) + .16 * (1 - step(.004, .022, seam)))
    col = mix(paint, wood, chips * .85)
    col = strokes(col, .07, 2.4, .7, 55)
    e = step(.0012, .0042, seam)
    return mix(rgb("2a2019"), col, e), e * (.62 + .2 * g - .12 * chips)


def shingle():
    rows = 10
    rng = np.random.default_rng(61)
    col = np.zeros((N, N, 3), np.float32)
    h = np.zeros((N, N), np.float32)
    top = np.full((N, N), -1.0, np.float32)
    pal = [rgb(p) for p in ["7c5a41", "8a6448", "6d4f3b", "94705a", "7a6352", "866a4c", "705445"]]
    g = grain(62, 6).T
    for r in range(rows):
        n = 9 + rng.integers(-1, 2)
        cuts = np.sort((np.arange(n) + rng.uniform(-.24, .24, n)) / n + rng.random() / n) % 1
        cuts.sort()
        idx = np.searchsorted(cuts, X[0]) % n
        left = cuts[idx - 1]
        width = (cuts[idx] - left) % 1
        u = ((X[0] - left) % 1) / width
        drop = rng.uniform(-.018, .018, n)[idx] + (np.abs(u - .5) > .44) * -.004
        lift = rng.uniform(.75, 1.0, n)[idx]
        tint = np.array(pal)[rng.integers(len(pal), size=n)][idx] * rng.uniform(.84, 1.14, n)[idx][:, None]
        tilt = rng.uniform(-.028, .028, n)[idx] * (u - .5)
        end = (r + 1) / rows + drop + tilt
        v = (Y - (end - 2 / rows)[None, :]) % 1.0          # 0 at the hidden top, 2/rows at the butt
        on = v <= 2 / rows
        t = v / (2 / rows)
        height = lift[None, :] * (.25 + .75 * t) * on
        side = np.minimum(u, 1 - u) * width
        gap = step(.0008, .0036, side)[None, :]
        height = height * gap
        butt = step(0, .006, 2 / rows - v)
        shade = (.72 + .4 * t) * (.8 + .28 * g) * (.55 + .45 * gap) * (.5 + .5 * butt)
        better = height > top
        better &= on
        top = np.where(better, height, top)
        c = tint[None, :, :] * shade[..., None]
        col = np.where(better[..., None], c, col)
        h = np.where(better, height * (.6 + .4 * butt), h)
    # Shadow each butt throws on the course below.
    above = np.roll(h, 10, 0)
    drop = np.clip(above - h, 0, 1)
    col = col * (1 - .62 * step(.08, .5, gaussian_filter(drop, 2, mode="wrap")))[..., None]
    m = step(.66, .88, noise(4, 4, seed=64) + .1 * noise(50, 2, seed=65))
    col = mix(col, mix(rgb("55602c"), rgb("8c9444"), noise(60, 2, seed=66)), m * .72)
    return strokes(np.clip(col, 0, 1), .06, 1, .5, 67), h


def thatch():
    rows = 5
    y = Y * rows + (noise(20, 3, seed=71) - .5) * .55
    t = y % 1
    t = t * step(1, .93, t)
    s = noise(90, 3, 1, 7, 72)
    col = mix(rgb("8a6a34"), rgb("e2bf72"), s) * (.6 + .5 * t)[..., None]
    col = mix(col, rgb("7f7a3a"), step(.68, .9, noise(3, 4, seed=73)) * .5)
    return strokes(col, .07, 1, .4, 74), (.25 + .6 * t) * (.7 + .45 * s)


def metal():
    a, b = noise(16, 3, seed=81), noise(4, 4, seed=82)
    col = mix(rgb("b9b4ab"), rgb("efe9dc"), a)
    col = mix(col, rgb("8b8276"), step(.6, .9, b) * .6)
    return strokes(col, .06, 1, 1, 83), .5 + .25 * a


def glass():
    k = 7
    u = (X + Y) * k
    v = (X - Y) * k
    d = np.minimum(np.minimum(u % 1, 1 - u % 1), np.minimum(v % 1, 1 - v % 1))
    ids = (np.floor(u).astype(int) % k) * k + np.floor(v).astype(int) % k
    lead = 1 - step(.05, .085, d)
    tint = np.random.default_rng(91).uniform(.72, 1.15, k * k)[ids]
    pane = mix(rgb("8fa5a5"), rgb("d3dccd"), noise(3, 3, seed=92)) * tint[..., None]
    col = mix(pane, rgb("26221f"), lead)
    return np.clip(col, 0, 1), .3 + .5 * lead + .1 * (tint - .9)


def weave():
    k = 14
    a, b = X * k, Y * k
    over = (np.floor(a) + np.floor(b)) % 2
    fa, fb = np.abs(a % 1 - .5) * 2, np.abs(b % 1 - .5) * 2
    h = np.where(over > 0, 1 - fa ** 2 * .9, 1 - fb ** 2 * .9)
    col = mix(rgb("5d4124"), rgb("c9a066"), h) * (.88 + .24 * noise(60, 2, seed=101))[..., None]
    return np.clip(col, 0, 1), h * .9


def cloth():
    t = .5 + .25 * np.sin(X * 2 * np.pi * 96) + .25 * np.sin(Y * 2 * np.pi * 96)
    f = noise(4, 3, .5, 1, 111)
    col = mix(rgb("d3cdbf"), rgb("fbf7ec"), .5 * f + .5 * t)
    return strokes(col, .05, 1, .5, 112), .5 + .1 * t + .2 * f


def facets(count, seed, sx, sy, lean, stagger):
    """Broken planes of uneven size: each piece leans its own way and stands a little in or out."""
    rng = np.random.default_rng(seed)
    knots = rng.random((max(3, count // 6), 2))  # pieces crowd here and there, so sizes differ a lot
    p = np.concatenate([rng.random((count // 2, 2)), (knots[rng.integers(len(knots), size=count - count // 2)] + rng.normal(0, .07, (count - count // 2, 2))) % 1])
    ids, seam, off = cells(p, sx, sy)
    tilt = rng.uniform(-1, 1, (count, 2)) * lean
    return rng.uniform(-stagger, stagger, count)[ids] + (off * tilt[ids]).sum(-1), np.clip(.5 - (tilt @ (.35, .75))[ids] / lean * .6 + rng.uniform(-.16, .16, count)[ids], 0, 1)


def rock():
    """A cliff face as a painter blocks it in: big leaning planes, smaller breaks on
    them, light caught on upper edges and shade under them. No outlines, no joints."""
    big, tone = facets(26, 121, 1, .8, 2.6, .2)
    mid, tone2 = facets(110, 122, 1, .62, 2.4, .085)
    small, tone3 = facets(420, 126, 1, .7, 2.0, .03)
    where = step(.35, .7, noise(3, 3, seed=127))  # breaks gather in places and leave others smooth
    grain_ = noise(38, 3, 1.6, 1, 123)
    h = big + mid * (.35 + .65 * where) + small * where * .8
    h = warp(h, .012, 14, 128)
    lo, hi = np.percentile(h, [1, 99])
    h = np.clip((h - lo) / (hi - lo), 0, 1)
    soft = gaussian_filter(h, 2.2, mode="wrap")
    up = np.roll(soft, -3, 0) - np.roll(soft, 3, 0)  # brighter where the face turns to the sky
    side = np.roll(soft, 3, 1) - np.roll(soft, -3, 1)
    edge = np.clip(up * 5 + side * 2, -1, 1)
    tone, tone2, tone3 = (warp(t.astype(np.float32), .012, 14, 128) for t in (tone, tone2, tone3))
    lit = .1 + tone * .27 + tone2 * (.2 + .2 * where) + tone3 * .22 * where + .12 * h
    col = mix(rgb("4c4c4f"), rgb("b9ae9c"), step(.12, .92, lit))
    col = mix(col, rgb("9b7d58"), step(.6, .95, noise(4, 3, seed=124)) * .32)
    col = mix(col, rgb("4a5560"), step(.6, .95, noise(5, 3, seed=129)) * .25)
    col = mix(col, rgb("d6cbb5"), np.clip(edge - .12, 0, 1) * .75)
    col = mix(col, rgb("2e2d30"), np.clip(-edge - .1, 0, 1) * .8)
    under = gaussian_filter(h, 7, mode="wrap") - h  # shade gathers in what is set back
    col *= (1 - np.clip(under * 1.8, 0, .45))[..., None]
    return strokes(col, .09, .9, .9, 125), np.clip(h * .88 + grain_ * .1, 0, 1)


def bark():
    r = noise(9, 4, 1, 4.5, 131)
    ridge = np.abs(r - .5) * 2
    col = mix(rgb("33241a"), rgb("8b6a4c"), step(.02, .75, ridge))
    col = mix(col, rgb("76803c"), step(.68, .92, noise(4, 4, seed=132)) * .5)
    return strokes(col, .09, 1, .4, 133), step(0, .7, ridge)


def grass():
    a, b, c = noise(5, 4, seed=141), noise(34, 3, 1, 1.8, 142), noise(90, 3, 1, 2.4, 143)
    col = mix(rgb("4c5f26"), rgb("7f9140"), .5 * b + .5 * c)
    col = mix(col, rgb("a3a24e"), step(.58, .95, a) * .45)
    col = mix(col, rgb("3f5526"), step(.55, .1, a) * .35)
    return strokes(col, .1, 1, .8, 144), .25 + .45 * c + .2 * b


def soil():
    a, b = noise(4, 5, seed=151), noise(40, 3, seed=152)
    col = mix(rgb("755a3e"), rgb("ab8a62"), .6 * a + .4 * b)
    ids, seam, off = cells(np.random.default_rng(153).random((230, 2)))
    keep = np.random.default_rng(154).random(230)[ids] > .62
    r = np.linalg.norm(off, axis=-1)
    peb = (1 - step(.013, .021, r + (b - .5) * .008)) * keep
    pc = pick(ids, ["a89c88", "8d8375", "bfae92", "7d7467"], 155) * (1.05 - 9 * off[..., 1:2])
    col = mix(col * (1 - .3 * (1 - step(.018, .032, r)) * keep)[..., None], np.clip(pc, 0, 1), peb)
    return strokes(col, .07, 1, 1, 156), .3 + .25 * a + .1 * b + .35 * peb


def litter():
    col, h = soil()
    col = mix(col * .8, rgb("5a5a2c"), step(.45, .8, noise(6, 4, seed=161)) * .7)
    rng = np.random.default_rng(162)
    pal = [rgb(p) for p in ["b5642a", "c98a35", "8f4a26", "d3a548", "7a5a2e", "a8552c", "9c7a38"]]
    h = h * .45
    for k in range(520):
        cx, cy, ang = rng.random(), rng.random(), rng.random() * 6.3
        L, W = rng.uniform(.020, .036), rng.uniform(.009, .016)
        R = int(L * N) + 3
        px, py = int(cx * N), int(cy * N)
        yy, xx = np.mgrid[-R:R + 1, -R:R + 1] / N
        u, v = xx * np.cos(ang) + yy * np.sin(ang), -xx * np.sin(ang) + yy * np.cos(ang)
        w = W * (1 - (u / L) ** 2).clip(0) * (1 + .25 * np.sin(u / L * 14))
        m = step(0, .002, w - np.abs(v)).astype(np.float32)
        vein = step(.0006, .0018, np.abs(v))
        c = pal[rng.integers(len(pal))] * rng.uniform(.7, 1.1) * (.82 + .3 * (v > 0) + .0)[..., None] * (.75 + .25 * vein)[..., None]
        iy, ix = np.arange(py - R, py + R + 1) % N, np.arange(px - R, px + R + 1) % N
        g = np.ix_(iy, ix)
        sh = np.ix_((iy + 3) % N, (ix + 2) % N)
        col[sh] = col[sh] * (1 - .35 * m[..., None])
        col[g] = mix(col[g], np.clip(c, 0, 1), m)
        h[g] = np.maximum(h[g], m * rng.uniform(.5, .9))
    return np.clip(col, 0, 1).astype(np.float32), h


# --- Golden Horizon surfaces ---------------------------------------------------

def bond(rows, per_row, seed, jitter=0.0):
    """Running bond: brick id, distance to the joint (in tiles) and place in the brick."""
    y = Y * rows + (noise(7, 3, seed=seed) - .5) * .12
    r = np.floor(y).astype(int) % rows
    rng = np.random.default_rng(seed + 1)
    shift = (np.arange(rows) % 2) * .5 + rng.uniform(-jitter, jitter, rows)
    x = X * per_row + shift[r] + (noise(9, 3, seed=seed + 2) - .5) * .06
    c = np.floor(x).astype(int) % per_row
    u, v = x - np.floor(x), y - np.floor(y)
    seam = np.minimum(np.minimum(u, 1 - u) / per_row, np.minimum(v, 1 - v) / rows)
    return r * per_row + c, seam.astype(np.float32), u.astype(np.float32), v.astype(np.float32)


def ashlar():
    """Pale dressed limestone with warm repairs and soft, worn arrises."""
    ids, seam, u, v = bond(8, 4, 201, .12)
    col = pick(ids, ["e9dfc8", "f1e8d3", "ddd0b4", "e6d8bb", "efe4cc", "d8cdb9"], 205, .05)
    grit, broad = noise(70, 3, seed=206), noise(5, 4, seed=207)
    face = step(.002, .012, seam + (noise(30, 3, seed=208) - .5) * .004)
    col = col * (1.03 - .16 * v + .05 * (u - .5))[..., None]
    col = mix(col, rgb("c3a983"), step(.6, .95, broad) * .3)
    col = mix(rgb("b3a489"), strokes(col, .05, .7, 1, 209), face)
    pits = step(.78, .9, noise(38, 3, seed=211))
    return mix(col, col * .88, pits * .5), face * (.7 + .14 * grit + .1 * noise(9, 3, seed=212)) - .16 * pits


def flagstone():
    """Large pale paving, uneven sizes, grass-dark joints."""
    ids, seam, off = cells(courses(4, 4, .2, .16, 221), 1, 1)
    col = pick(ids, ["d9ccb2", "cbbd9f", "e2d6bd", "c4b79d", "d3c3a3", "bfb6a4"], 223, .07)
    face = step(.003, .014, seam)
    worn = noise(6, 4, seed=224)
    col = strokes(col, .09, .8, 1, 225) * (.92 + .16 * worn)[..., None]
    col = mix(col, rgb("8f9a5a"), step(.02, .004, seam) * step(.45, .7, noise(8, 3, seed=226)) * .7)
    crack = (1 - step(0, .012, np.abs(noise(5, 4, seed=227) - .5))) * step(.6, .75, noise(3, 2, seed=228))
    return mix(mix(rgb("6d6350"), col, face), rgb("75684f"), crack * .6), face * (.62 + .2 * worn) - .25 * crack


def gold():
    """Beaten gilding: warm, brushed, rubbed to bronze at the seams."""
    ids, seam, u, v = bond(6, 5, 231)
    a, b = noise(6, 4, seed=235), noise(60, 3, 1, 3, 236)
    col = mix(rgb("c8892c"), rgb("f6cf6c"), .55 * a + .3 * b + .2 * (1 - v))
    col = mix(col, rgb("7c5426"), step(.72, .95, noise(9, 4, seed=237)) * .5)
    e = step(.001, .006, seam)
    return mix(rgb("6e4519"), strokes(col, .08, 1, .5, 238), e), e * (.6 + .2 * a) + .1 * np.sin(v * np.pi)


def scales(rows, per_row, palette, seed, pointed=False):
    """Rounded roof tiles in overlapping courses."""
    col, h = np.zeros((N, N, 3), np.float32), np.full((N, N), -1., np.float32)
    rng = np.random.default_rng(seed)
    pal = np.array([rgb(p) for p in palette])
    tint = pal[rng.integers(len(pal), size=(rows, per_row))] * rng.uniform(.82, 1.14, (rows, per_row, 1))
    grain_ = noise(50, 3, 1, .4, seed + 1)
    for r in range(rows):
        x = X * per_row + (r % 2) * .5
        c, u = np.floor(x).astype(int) % per_row, (x - np.floor(x)) * 2 - 1
        round_ = (1 - np.abs(u)) * .5 if pointed else 1 - np.sqrt(np.clip(1 - u * u * .96, 0, 1))
        end = (r + 1) / rows - (round_ * -.35 + .35 if pointed else round_ * .42) / rows
        v = (Y - (end - 1.7 / rows)) % 1.0
        on = v <= 1.7 / rows
        t = v / (1.7 / rows)
        height = np.where(on, (.3 + .7 * t) * (1 - .25 * u * u), -1)
        edge = step(0, .005, 1.7 / rows - v) * step(1.0, .9, np.abs(u))
        shade = (.7 + .42 * t) * (.86 + .22 * grain_) * (.62 + .38 * edge) * (1.05 - .12 * u)
        better = height > h
        col = np.where(better[..., None], tint[r, c] * shade[..., None], col)
        h = np.where(better, height, h)
    drop = np.clip(np.roll(h, 9, 0) - h, 0, 1)
    col = col * (1 - .6 * step(.06, .5, gaussian_filter(drop, 2, mode="wrap")))[..., None]
    return np.clip(col, 0, 1), np.clip(h, 0, 1)


def glazed():
    """Upper Bellhaven's teal roof tiles, sun-bleached and patched."""
    col, h = scales(12, 12, ["2f7f7c", "3a8f88", "2a6d70", "4a9c90", "357a80", "5aa394"], 241)
    pale = step(.6, .95, noise(5, 4, seed=246))
    return strokes(mix(col, rgb("8fc0ad"), pale * .3), .07, 1, .5, 247), h


def claytile():
    col, h = scales(10, 9, ["b4552f", "c46a3c", "a24a2c", "cf7c49", "96452e", "bd5f36"], 251)
    m = step(.66, .9, noise(5, 4, seed=256))
    return strokes(mix(col, rgb("8b8a4a"), m * .4), .08, 1, .5, 257), h


def carved():
    """Interlaced stone relief for friezes, spandrels and screens."""
    k = 4
    u, v = (X * k) % 1 - .5, (Y * k) % 1 - .5
    r, a = np.hypot(u, v), np.arctan2(v, u)
    petal = np.abs(np.cos(4 * a)) * .20 + .16
    lines = [np.abs(r - petal), np.abs(r - .44), np.abs(np.abs(u) + np.abs(v) - .5),
             np.minimum(np.abs(u - v), np.abs(u + v)) + .06 * (r < .3)]
    d = np.minimum.reduce(lines)
    band = 1 - step(.022, .042, d + (noise(26, 3, seed=261) - .5) * .012)
    boss = 1 - step(.05, .075, r)
    h = np.maximum(band, boss) * .7 + .18 + .08 * noise(60, 3, seed=262)
    col = mix(rgb("a8936f"), rgb("efe4cb"), np.maximum(band, boss))
    return strokes(col * (.92 + .14 * noise(5, 4, seed=263))[..., None], .06, 1, 1, 264), h.astype(np.float32)


def furrow():
    """Ploughed earth: ridges along U with clods and straw."""
    w = Y * 6 + (noise(6, 3, 1, .5, 271) - .5) * .35
    ridge = .5 + .5 * np.cos(2 * np.pi * w)
    clod = noise(34, 4, seed=272)
    col = mix(rgb("4e3622"), rgb("9b7348"), .55 * ridge + .4 * clod)
    straw = step(.8, .9, noise(80, 2, .3, 2, 273)) * step(.5, .8, noise(6, 3, seed=274))
    return strokes(mix(col, rgb("d2ad63"), straw * .7), .08, 1.6, .7, 275), (.7 * ridge + .3 * clod).astype(np.float32)


def brick():
    ids, seam, u, v = bond(14, 5, 281, .08)
    col = pick(ids, ["a9583c", "b8684a", "964a34", "c27a58", "8a4634", "ad6a50"], 285, .1)
    face = step(.0015, .007, seam + (noise(40, 3, seed=286) - .5) * .003)
    col = strokes(col * (1.06 - .2 * v)[..., None], .1, .6, 1, 287)
    return mix(rgb("cbb894"), col, face), face * (.6 + .25 * noise(50, 3, seed=288))


## How strongly each layer's height bends the light.
BUMP = dict(stone=9, plaster=3, timber=5, shingle=10, boards=5, thatch=7, metal=2.5, glass=2.5, weave=5,
            cloth=1.5, rock=16, bark=9, grass=5, soil=6, cobble=8, litter=5,
            ashlar=5, flagstone=5, gold=3, glazed=8, claytile=10, carved=9, furrow=10, brick=7)


def main():
    preview = sys.argv[sys.argv.index("--preview") + 1] if "--preview" in sys.argv else None
    colour = np.zeros((ROWS * N, 4 * N, 3), np.uint8)
    relief = np.zeros((ROWS * N, 4 * N, 3), np.uint8)
    for i, name in enumerate(LAYERS):
        col, h = globals()[name]()
        h = np.clip(h, 0, 1).astype(np.float32)
        soft = gaussian_filter(h, 1.1, mode="wrap")
        k = BUMP[name]
        dx = (np.roll(soft, -1, 1) - np.roll(soft, 1, 1)) * k
        dy = (np.roll(soft, -1, 0) - np.roll(soft, 1, 0)) * k
        z = 1 / np.sqrt(dx * dx + dy * dy + 1)
        # Paint a little shadow into the hollows, as an illustrator would.
        ao = np.clip(1 + (h - gaussian_filter(h, 14, mode="wrap")) * .5, .6, 1.15)
        col = np.clip(col * ao[..., None], 0, 1)
        y, x = i // 4 * N, i % 4 * N
        colour[y:y + N, x:x + N] = (col * 255 + .5).astype(np.uint8)
        relief[y:y + N, x:x + N] = (np.stack([-dx * z * .5 + .5, dy * z * .5 + .5, h], -1) * 255 + .5).clip(0, 255).astype(np.uint8)
        print(f"{i:2d} {name:8s} mean colour {''.join('%02x' % v for v in (col.mean((0, 1)) * 255).astype(int))}")
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(colour).save(os.path.join(OUT, "surfaces_colour.webp"), quality=90, method=4)
    Image.fromarray(relief).save(os.path.join(OUT, "surfaces_relief.webp"), quality=92, method=4)
    if preview:
        Image.fromarray(colour).resize((2048, 512 * ROWS), Image.LANCZOS).save(os.path.join(preview, "colour.jpg"), quality=88)
        Image.fromarray(relief).resize((1024, 256 * ROWS)).save(os.path.join(preview, "relief.jpg"), quality=85)


if __name__ == "__main__":
    main()
