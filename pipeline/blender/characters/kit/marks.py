"""Marks a face can carry over its own paint: freckles, scars, ink, years.

Each is a mask in one channel of a layer that shares the head's UVs, so the
game mixes any amount of any of them without a new texture for every person.
The ink is plain shapes with no meaning in the world of Annihila.
"""
import cv2
import numpy as np

import cloth
import hairs
from cloth import noise
from heads import maps, ss

# layer: the three masks in its channels; "" is empty
PEOPLE = {
    "marks_spots": ("freckles", "moles", "birthmark"),
    "marks_scars": ("scar_brow", "scar_cheek", "scar_lip"),
    "marks_ink": ("tattoo_lines", "tattoo_brow", "tattoo_cheek"),
    "marks_years": ("age", "eye_paint", "stubble"),
    "marks_lineage": ("constellation", "minerals", "hairline"),
    "marks_scales": ("scales_on", "scales_light", ""),  # lamia: both masks go together
}
BEASTS = ("stripes", "spots", "scar_face")
DRAGONS = ("star_specks", "scale_layers", "scale_edges")  # a second layer, for dragonborn


def stroke(p, pts, w, taper=0.3):
    """A drawn line through points: 1 on it, thinner at its ends."""
    pts = np.array(pts, "f4")
    seg = np.linalg.norm(np.diff(pts, axis=0), axis=1)
    at = np.r_[0, np.cumsum(seg)] / seg.sum()
    out = np.zeros(p.shape[:-1], "f4")
    for a, b, ta, tb in zip(pts[:-1], pts[1:], at[:-1], at[1:]):
        t = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
        d = np.linalg.norm(p - a - t[..., None] * (b - a), axis=-1)
        s = ta + t * (tb - ta)
        r = w * (0.25 + 0.75 * np.minimum(np.minimum(s, 1 - s) / taper, 1))
        out = np.maximum(out, ss(1.25, 0.75, d / r))
    return out


def people(S):
    import face
    import serpent

    m = maps(S)
    pos = m["pos"]
    x, y, z = pos[..., 0], pos[..., 1], pos[..., 2]
    ax = np.abs(x)
    front = ss(0.45, 0.75, z) * m["m"]
    N = lambda s, seed: cloth.vn((pos * s + 200).astype("f4"), seed) - 0.5
    blob = lambda cx, cy, rx, ry: np.exp(-(((ax - cx) / rx) ** 2) - ((y - cy) / ry) ** 2) * front
    p, q = np.stack([x, y], -1), np.stack([ax, y], -1)
    skin = ss(6.42, 6.46, y) + ss(6.30, 6.26, y)  # off the lips
    clear = 1 - ss(0.20, 0.13, np.hypot((ax - 0.31) * 0.85, (y - 7.225) * 1.9))  # off the eyes

    rng = np.random.default_rng(12)
    freckles = np.zeros_like(x)
    for _ in range(230):  # thick over nose and cheekbones, few elsewhere
        cx, cy = rng.normal(0, 0.30), rng.normal(7.0, 0.09)
        if rng.random() < 0.18:
            cx, cy = rng.uniform(-0.6, 0.6), rng.uniform(6.5, 7.8)
        r = rng.uniform(0.007, 0.0145)
        near = (np.abs(x - cx) < 0.03) & (np.abs(y - cy) < 0.03)
        freckles[near] = np.maximum(freckles[near], rng.uniform(0.5, 1) * ss(1.4, 0.6, np.hypot(x[near] - cx, y[near] - cy) / r))
    freckles *= front
    moles = np.zeros_like(x)
    for cx, cy, r in ((0.27, 6.72, 0.015), (-0.46, 6.92, 0.012), (0.14, 7.62, 0.012), (-0.20, 6.34, 0.013), (0.55, 7.12, 0.011)):
        moles = np.maximum(moles, ss(1.3, 0.7, np.hypot(x - cx, y - cy) / r) * front)
    d = np.hypot((x + 0.60) / 0.20, (y - 6.88) / 0.24) + 0.9 * N(5, 11) + 0.35 * N(14, 12)
    birthmark = ss(1.0, 0.86, d) * front * (0.8 + 0.5 * N(20, 13))

    brow = stroke(p, [(0.40, 7.74), (0.35, 7.52), (0.33, 7.34)], 0.017) + stroke(p, [(0.325, 7.13), (0.33, 7.00), (0.36, 6.86)], 0.017)
    cheek = np.maximum.reduce([stroke(p, [(-0.64, 7.04), (-0.44, 6.90), (-0.22, 6.80)], 0.018), stroke(p, [(-0.62, 6.88), (-0.46, 6.78), (-0.33, 6.72)], 0.014), stroke(p, [(0.14, 7.02), (0.0, 7.05), (-0.13, 7.00)], 0.013)])
    lip = np.maximum(stroke(p, [(0.17, 6.80), (0.145, 6.66), (0.15, 6.50), (0.19, 6.30)], 0.015), stroke(p, [(0.26, 6.28), (0.10, 6.22)], 0.012))

    lines = np.maximum.reduce([stroke(q, [(0.24, 7.06), (0.27, 6.90), (0.30, 6.66)], 0.018), stroke(q, [(0.35, 7.08), (0.38, 6.94), (0.40, 6.78)], 0.018), ss(0.026, 0.018, ax) * ss(6.38, 6.36, y) * ss(6.17, 6.21, y)])
    crown = np.maximum.reduce([stroke(q, [(0.0, 7.50), (0.09, 7.60), (0.0, 7.72)], 0.014, 0.05), stroke(q, [(0.16, 7.56), (0.34, 7.62), (0.54, 7.54)], 0.014), ss(1.2, 0.8, np.hypot(ax, y - 7.80) / 0.024), ss(1.2, 0.8, np.hypot(ax - 0.12, y - 7.72) / 0.016)])
    a = np.linspace(0, 1, 26)
    curl = [(0.50 + (0.015 + 0.105 * t) * np.cos(9 * t + 0.6), 6.90 + (0.015 + 0.105 * t) * np.sin(9 * t + 0.6)) for t in a]
    swirl = np.maximum.reduce([stroke(p, curl, 0.015, 0.12), stroke(p, [curl[-1], (0.60, 7.12), (0.68, 7.34)], 0.016), stroke(p, [(0.46, 6.72), (0.40, 6.58), (0.38, 6.44)], 0.014)])

    up = lambda f: ss(0.024, 0.008, np.abs(f))
    fold = up(y - face.SMILE_FOLD(ax)) * ss(0.16, 0.20, ax) * ss(0.36, 0.32, ax)
    brow_ = sum(up((y - c - 0.02 * np.cos(ax * 5 + c)) * 1.6) for c in (7.62, 7.72, 7.83)) * ss(0.52, 0.3, ax)
    crow = sum(up((y - 7.225 - s * (ax - 0.50)) * 2.0) * ss(0.515, 0.55, ax) * ss(0.72, 0.62, ax) for s in (-0.45, -0.1, 0.25))
    bag = up((y - face.LOWER_LID(ax) + 0.075) * 0.9) * ss(0.12, 0.2, ax) * ss(0.5, 0.42, ax)
    frown = ss(0.016, 0.006, np.abs(ax - 0.045)) * ss(7.34, 7.40, y) * ss(7.56, 7.48, y)
    hollow = 0.45 * blob(0.55, 6.62, 0.14, 0.22) + 0.35 * blob(0.74, 7.45, 0.12, 0.2)
    age = np.clip(fold + 0.7 * brow_ + 0.8 * crow + 0.75 * bag + 0.8 * frown + hollow, 0, 1)
    lid = ss(0.0, 0.03, y - face.UPPER_LID(ax)) * ss(0.02, -0.05, y - face.CREASE(ax)) * ss(0.08, 0.15, ax) * ss(0.62, 0.50, ax)
    wing = stroke(q, [(0.44, 7.265), (0.53, 7.27), (0.64, 7.34)], 0.020, 0.5)
    jaw = ss(6.86, 6.66, y + 0.10 * (ax < 0.2)) * ss(5.98, 6.12, y) * ss(0.05, 0.35, z)
    jaw = jaw * ss(0.0, 0.03, np.abs(y - 6.5) - 0.095 + 0.35 * np.maximum(ax - 0.12, 0))
    stub = cv2.GaussianBlur(jaw.astype("f4"), (0, 0), 1.5) * (0.62 + 0.9 * N(46, 7))
    # small stars over the cheekbones and brow, joined by the thinnest of lines
    figures = [
        [(-0.62, 7.08), (-0.50, 6.98), (-0.40, 7.03), (-0.27, 6.92), (-0.34, 6.80)], [(-0.40, 7.03), (-0.44, 6.88)],
        [(0.20, 6.94), (0.33, 7.01), (0.44, 6.93), (0.58, 7.00), (0.66, 7.14)], [(0.44, 6.93), (0.40, 6.77), (0.52, 6.70)],
        [(-0.30, 7.62), (-0.14, 7.72), (0.02, 7.66), (0.10, 7.80), (0.26, 7.76)],
    ]
    constellation = np.zeros_like(x)
    for f in figures:
        constellation = np.maximum(constellation, 0.42 * stroke(p, f, 0.0065, 0.01))
        for cx, cy in f:
            r = rng.uniform(0.013, 0.021)
            constellation = np.maximum(constellation, ss(1.35, 0.65, np.hypot(x - cx, y - cy) / r))
    for _ in range(70):
        cx, cy, r = rng.uniform(-0.66, 0.66), rng.choice([rng.normal(6.95, 0.08), rng.normal(7.70, 0.07)]), rng.uniform(0.005, 0.009)
        constellation = np.maximum(constellation, 0.7 * ss(1.4, 0.6, np.hypot(x - cx, y - cy) / r))
    minerals = np.zeros_like(x)  # angular chips, thick at the temples and jaw, few at the middle
    for _ in range(260):
        cx, cy, r, a = rng.uniform(-0.82, 0.82), rng.uniform(6.15, 7.95), rng.uniform(0.008, 0.022), rng.uniform(0, np.pi)
        if rng.random() > 0.15 + 1.1 * abs(cx):
            continue
        near = (np.abs(x - cx) < 0.05) & (np.abs(y - cy) < 0.05)
        u, w = x[near] - cx, y[near] - cy
        u, w = u * np.cos(a) + w * np.sin(a), w * np.cos(a) - u * np.sin(a)
        minerals[near] = np.maximum(minerals[near], rng.uniform(0.6, 1) * ss(1.2, 0.85, (np.abs(u) + 1.9 * np.abs(w)) / r))

    # Hair begins where this passes a threshold: 0.5 is the natural line, 0.8 a decimetre.
    # Strands run out from it over the skin.
    deep, along = hairs.inside(pos, along=True)
    deep, along = deep.astype("f4"), along.astype("f4")
    strand = cloth.vn(np.stack([along * 44, deep * 4, 0 * deep], -1) + 50, 71) - 0.5 + 0.6 * (cloth.vn(np.stack([along * 100, deep * 7, 0 * deep], -1) + 50, 72) - 0.5)
    line = (0.5 + 0.8 * deep + 0.10 * strand) * (y > 6.3)

    scales_on, scales_light = serpent.on_face(pos)

    M = dict(
        scales_on=scales_on * m["m"], scales_light=scales_light,
        hairline=line, freckles=freckles * clear * skin, moles=moles * clear, birthmark=birthmark * clear,
        scar_brow=np.clip(brow, 0, 1) * front, scar_cheek=cheek * front, scar_lip=lip * front,
        tattoo_lines=lines * front, tattoo_brow=crown * front, tattoo_cheek=swirl * ss(0.30, 0.42, z),
        constellation=constellation * front * clear * skin, minerals=minerals * m["m"] * ss(0.1, 0.4, z) * clear * skin,
        age=age * front, eye_paint=np.maximum(0.75 * lid, wing) * front, stubble=stub,
    )
    return {k: np.stack([np.clip(M[c], 0, 1) if c else np.zeros_like(x) for c in v], -1).astype("f4") for k, v in PEOPLE.items()}


def beast(h, b, S):
    """Stripes, spots and an old wound, laid out on one animal's own skull."""
    P = b["pos"]
    ax, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]
    e = h.eye
    off = ss(h.r * 1.15, h.r * 1.5, np.linalg.norm(np.stack([ax, y, z], -1) - e, axis=-1))
    away = np.hypot(ax - e[0] * 0.6, (y - e[1]) * 1.1) + 0.22 * z  # bands ring the face
    wob = 0.5 * noise(P, 3.0, 21) + 0.25 * noise(P, 11, 22)
    stripes = ss(0.35, 0.75, np.sin(away * 17 + 3.0 * wob)) * ss(0.24, 0.45, np.hypot(ax, y - e[1] + 0.35) + 0.5 * (z < 0.8)) * ss(6.2, 6.6, y)
    spots = ss(0.13, 0.22, noise(P, 5.2, 23) + 0.12 * noise(P, 15, 24)) * ss(6.2, 6.6, y)
    c = e
    n = np.stack([P[..., 0], y], -1)
    scar = np.maximum.reduce([
        stroke(n, [(c[0] + 0.10, c[1] + 0.52), (c[0] + 0.02, c[1] + 0.24)], 0.026),
        stroke(n, [(c[0] - 0.05, c[1] - 0.20), (c[0] - 0.16, c[1] - 0.52)], 0.026),
        stroke(n, [(c[0] - 0.02, c[1] - 0.30), (c[0] - 0.02, c[1] - 0.62)], 0.020),
    ]) * (z > e[2] - 0.35)
    return np.stack([np.clip(k * off, 0, 1) for k in (stripes, spots, scar)], -1).astype("f4")


def dragon(h, b, scales):
    """What the book's dragonborn lineages carry: specks like stars, a second row of scales, rims to tint."""
    P = b["pos"]
    off = ss(h.r * 1.15, h.r * 1.5, np.linalg.norm(np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1) - h.eye, axis=-1))
    rng = np.random.default_rng(5)
    specks = np.zeros(P.shape[:2], "f4")
    flat = P[b["cell"]]
    flat = flat[rng.integers(0, len(flat), 6000)]
    stars = [flat[0]]
    for c in flat:  # evenly over the skull, however the paint is laid out
        if min(np.linalg.norm(np.array(stars) - c, axis=1)) > 0.17:
            stars.append(c)
    for c in stars:
        r = rng.choice([0.013, 0.018, 0.028], p=[0.5, 0.35, 0.15])
        specks = np.maximum(specks, rng.uniform(0.55, 1) * ss(1.4, 0.6, np.linalg.norm(P - c, axis=-1) / r))
    _, rim = scales(b.get("plain", b), 0.23)  # great plates over the small ones, light in the middle and dark where they lap
    big = 0.22 + 0.58 * ss(0.0, 0.42, rim)
    _, edge = scales(b, 0.105)
    return np.stack([np.clip(k * off, 0, 1) for k in (specks, big, ss(0.26, 0.06, edge))], -1).astype("f4")
