"""The skin of humans, elves, dwarves, orcs and goblins, painted in full colour.

face.py paints a face as values and masks, which the game tints. That leaves every
shadow the colour of the skin. Here the paint itself is coloured: each texel says
how much redder, darker or paler than the person's own skin it is, so shade turns
to blood and plum on any complexion. Everything lies on the canonical head.

`paint` gives two pictures: the colour, as the root of its share of FULL, and three
masks: lips, brow and beard hair, gloss. people.gdshaderinc puts them together.
"""
import hashlib
import os

import cv2
import numpy as np

import face
import heads
from face import BROW, CREASE, LIP_LOW, LIP_TOP, LOWER_LID, MOUTH, SMILE_FOLD, UPPER_LID
from heads import maps, ss
from texture_noise import vn

FULL = 2.5
# Skin of a value (0 to 1) as a multiple, in linear light, of its own colour. The
# shader has the same numbers for arms and necks, so a face meets its body unseen.
AT = [0.0, 0.16, 0.32, 0.46, 0.60, 0.78, 1.0]
RAMP = np.array([(0.10, 0.030, 0.055), (0.27, 0.10, 0.115), (0.56, 0.34, 0.33), (0.86, 0.74, 0.70), (1.02, 1.00, 0.96), (1.18, 1.23, 1.20), (1.40, 1.60, 1.64)])
NECK = 0.45  # the value a neck has where it runs into a collar

WOMAN = dict(lid=0.75, liner=1.0, lashes=1.0, blush=0.9, brow=1.0, tilt=-0.02, lip=0.90, beard=0.0, age=0.0, rough=0.35, freckles=0.16)
MAN = dict(lid=0.45, liner=0.65, lashes=0.5, blush=0.65, brow=1.35, tilt=-0.05, lip=0.60, beard=0.5, age=0.12, rough=0.8, freckles=0.10)
ELDER = dict(lid=0.6, liner=0.55, lashes=0.4, blush=0.8, brow=1.2, tilt=-0.08, lip=0.50, beard=0.12, age=1.0, rough=1.0, freckles=0.45)
SKINS = {"face_woman": WOMAN, "face_man": MAN, "face_elder": ELDER}


def write(out, names):
    """Two pictures for each painted face, kept on disk: they are slow to paint."""
    code = b"".join(open(f, "rb").read() for f in (__file__, face.__file__, heads.__file__))
    for i, n in enumerate(names):
        kept = f"uv/skin_{n}_{hashlib.md5(code).hexdigest()}.npz"
        if not os.path.exists(kept):
            colour, masks = paint(SKINS[n])
            np.savez(kept, c=(colour * 255).round().astype("uint8"), m=(masks * 255).round().astype("uint8"))
        z = np.load(kept)
        cv2.imwrite(f"{out}/skin_{2 * i:02d}.png", z["c"][..., ::-1])
        cv2.imwrite(f"{out}/skin_{2 * i + 1:02d}.png", z["m"][..., ::-1])


def ramp(v):
    return np.stack([np.interp(v, AT, RAMP[:, c]) for c in range(3)], -1).astype("f4")


def paint(k, S=2048):
    m = maps(S)
    pos, nr, ao, fine, broad = (m[n] for n in ("pos", "nr", "ao", "fine", "broad"))
    x, y, z = pos[..., 0], pos[..., 1], pos[..., 2]
    ax = np.abs(x)
    front = ss(0.55, 0.85, z)
    N = lambda s, seed, stretch=(1, 1, 1): vn((pos * np.array(stretch, "f4") * s + 200).astype("f4"), seed) - 0.5
    G = lambda a, s: cv2.GaussianBlur(a.astype("f4"), (0, 0), s * S / 2048)
    blob = lambda cx, cy, rx, ry: np.exp(-(((ax - cx) / rx) ** 2) - ((y - cy) / ry) ** 2) * front
    line = lambda d, w: np.exp(-((d / w) ** 2))
    between = lambda v, a, b, soft: ss(a - soft, a + soft, v) * ss(b + soft, b - soft, v)
    stroke = 0.6 * N(9, 1, (0.5, 1.4, 0.5)) + 0.4 * N(22, 2, (0.35, 1.5, 0.35))
    face = ss(6.05, 6.3, y + 0.25 * ax)

    # ---------------- value: planes first, as with a broad brush
    v = 0.56 + 0.09 * nr[..., 1] + 0.05 * np.where(z > 0, nr[..., 2], 0)
    v += 1.35 * np.clip(G(broad, 3), -0.10, 0.07) * face
    v += 2.6 * np.clip(G(fine, 1.5), -0.04, 0.035) * face
    v -= (0.80 - 0.30 * blob(0.12, 7.15, 0.10, 0.22)) * (1 - G(ao, 1.5)) ** 0.9
    v -= 0.20 * ss(0.05, -0.75, nr[..., 1]) * ss(6.75, 6.45, y) * (y > 5.6)  # under the jaw
    v -= 0.08 * ss(6.35, 5.7, y) * ss(0.1, 0.6, z)
    v -= 0.12 * ss(0.60, 0.95, ax) * ss(0.9, 0.3, z)
    v += 0.05 * blob(0, 7.72, 0.42, 0.22) + 0.10 * blob(0.49, 7.02, 0.16, 0.075)
    v += 0.085 * line(ax, 0.033) * ss(6.9, 7.0, y) * ss(7.4, 7.3, y) * front  # bridge of the nose
    v += 0.13 * blob(0, 6.905, 0.040, 0.042) + 0.05 * blob(0, 6.27, 0.10, 0.07)
    v -= 0.105 * blob(0.60, 6.70, 0.13, 0.20) + 0.05 * blob(0.76, 7.45, 0.12, 0.25)  # under the cheekbone, temple
    v -= 0.055 * blob(0.130, 7.24, 0.055, 0.11) + 0.075 * blob(0, 6.375, 0.12, 0.028)  # inner socket, under the lip
    v -= 0.045 * blob(0.105, 6.90, 0.030, 0.10)  # side plane of the nose
    v += 0.045 * blob(0.0, 6.72, 0.028, 0.05) - 0.03 * blob(0.045, 6.72, 0.02, 0.05)  # groove over the lip
    v += 0.045 * blob(0.34, 7.50, 0.20, 0.05)  # brow bone catches the light
    if k["age"]:
        a = k["age"]
        wob = 0.02 * N(7, 21)
        fold = line(y - SMILE_FOLD(ax) + wob, 0.022) * ss(0.16, 0.20, ax) * ss(0.36, 0.32, ax)
        brow_ = sum(line(y - c - 0.02 * np.cos(ax * 5 + c) + 2 * wob, 0.010) for c in (7.60, 7.69, 7.78, 7.86)) * ss(0.52, 0.3, ax)
        crow = sum(line(y - 7.225 - s * (ax - 0.50) + wob, 0.008) * ss(0.515, 0.55, ax) * ss(0.72, 0.62, ax) for s in (-0.55, -0.25, 0.0, 0.28))
        bag = line(y - LOWER_LID(ax) + 0.075 + wob, 0.015) * ss(0.12, 0.2, ax) * ss(0.5, 0.42, ax)
        frown = line(ax - 0.045 + wob, 0.008) * ss(7.34, 7.40, y) * ss(7.56, 7.48, y)
        lips = sum(line(ax - c, 0.005) for c in (0.03, 0.09, 0.15, 0.21)) * between(y, 6.66, 6.72, 0.02)
        neck = line(((y + 0.10 * ax**2) % 0.16) - 0.08, 0.012) * ss(6.1, 5.95, y) * front
        ruts = 0.20 * fold + 0.11 * brow_ + 0.13 * crow + 0.13 * bag + 0.13 * frown + 0.08 * lips + 0.08 * neck
        v -= a * front * ruts
        v += a * 0.45 * np.roll(ruts, -int(5 * S / 2048), 0) * front  # each fold has a lit lip
        v += a * (0.05 * N(16, 9) - 0.07 * blob(0.45, 6.62, 0.2, 0.25))
    v += 0.05 * stroke
    q = v * 11 + 0.9 * stroke  # half smooth, half laid down in flat touches
    v = 0.6 * v + 0.4 * (np.floor(q) + ss(0.25, 0.75, q % 1) - 0.9 * stroke) / 11
    # what only a close look shows: pores, thickest on nose, cheeks and chin
    pores = N(95, 31) + 0.7 * N(150, 32)
    where = 0.35 + blob(0.0, 6.95, 0.16, 0.14) + 0.8 * blob(0.36, 6.88, 0.18, 0.16) + 0.5 * blob(0, 6.26, 0.2, 0.1)
    v += (0.035 + 0.045 * k["rough"]) * pores * np.clip(where, 0, 1) * ss(6.0, 6.3, y)

    # ---------------- colour: blood close under it in some places, not in others
    c = ramp(v)

    def tint(mask, colour):
        nonlocal c
        a = np.clip(mask, 0, 1).astype("f4")[..., None]
        c = c * (1 - a + a * np.array(colour, "f4"))

    def lay(mask, colour):
        nonlocal c
        a = np.clip(mask, 0, 1).astype("f4")[..., None]
        c = c * (1 - a) + a * np.array(colour, "f4")

    veins = 0.55 + 0.9 * N(4.5, 41) + 0.6 * N(11, 42) + 0.5 * stroke
    b = k["blush"]
    tint(b * blob(0.44, 6.92, 0.25, 0.17) * veins, (1.05, 0.77, 0.74))
    tint(b * blob(0.0, 6.88, 0.12, 0.085) * veins * 0.9, (1.05, 0.74, 0.71))
    tint(b * blob(0.0, 7.02, 0.14, 0.05) * veins * 0.45, (1.06, 0.72, 0.68))
    tint(b * blob(0.0, 6.27, 0.15, 0.09) * veins * 0.6, (1.06, 0.76, 0.72))
    tint(ss(0.70, 0.86, ax) * ss(6.72, 6.9, y) * ss(7.55, 7.4, y) * ss(0.65, 0.4, z) * 0.75, (1.10, 0.62, 0.58))  # ears
    tint(blob(0, 7.72, 0.55, 0.22) * 0.8, (1.03, 1.0, 0.86))  # the forehead is the yellowest
    tint(blob(0.42, 6.40, 0.34, 0.20) * (0.35 + 0.5 * k["beard"]), (0.86, 0.93, 1.0))  # the jaw the coolest
    tint(blob(0.74, 7.42, 0.16, 0.25) * 0.5, (0.94, 0.94, 1.02))
    tint(line(y - LOWER_LID(ax) + 0.055, 0.035) * ss(0.08, 0.15, ax) * ss(0.48, 0.36, ax) * front * 0.55, (0.94, 0.76, 0.86))  # thin skin under the eye
    c = c * (1 + np.stack([0.05 * N(6, 51), -0.09 * N(6, 51) + 0.05 * N(17, 52), -0.10 * N(6, 51)], -1) * face[..., None])
    rng = np.random.default_rng(5)
    spots = np.zeros_like(x)
    for _ in range(420):
        cx, cy = rng.normal(0, 0.30), rng.normal(7.0, 0.10)
        if rng.random() < 0.3:
            cx, cy = rng.uniform(-0.7, 0.7), rng.uniform(6.2, 7.85)
        r = rng.uniform(0.004, 0.0095)
        i = (np.abs(x - cx) < 0.02) & (np.abs(y - cy) < 0.02)
        spots[i] = np.maximum(spots[i], rng.uniform(0.3, 1) * ss(1.5, 0.5, np.hypot(x[i] - cx, y[i] - cy) / r))
    tint(spots * front * k["freckles"], (0.62, 0.42, 0.36))

    hair, gloss = np.zeros_like(x), np.zeros_like(x)
    # ---------------- beard shadow
    if k["beard"]:
        jaw = ss(6.86, 6.66, y + 0.10 * (ax < 0.2)) * ss(5.98, 6.12, y) * ss(0.05, 0.35, z)
        jaw = jaw * ss(0.0, 0.03, np.abs(y - 6.5) - 0.095 + 0.35 * np.maximum(ax - 0.12, 0))
        dots = ss(0.10, 0.30, N(120, 7, (1.3, 0.6, 1.3)))
        hair = np.maximum(hair, G(jaw, 5) * (0.30 + 0.65 * dots) * k["beard"])

    # ---------------- lips
    top, low, mid = LIP_TOP(ax), LIP_LOW(ax), MOUTH(ax)
    edge = 0.010 * N(30, 61)
    inside = ss(-0.010, 0.010, top - y + edge) * ss(-0.014, 0.014, y - low + edge) * ss(0.280, 0.250, ax) * front
    upper = ss(-0.004, 0.004, y - mid)
    creases = N(70, 62, (1.6, 0.25, 0.3))
    lipv = np.where(upper > 0.5, 0.60 + 1.6 * (y - mid), 0.98 - 2.2 * np.abs(y - 6.500)) + 0.22 * creases
    lipv = lipv * (1 - 0.35 * ss(0.14, 0.27, ax))
    lay(inside, 0)
    c = c + inside[..., None] * (np.stack([lipv, lipv * 0.98, lipv * 1.0], -1).clip(0.12, 1.6))
    lip = inside * k["lip"]
    gloss += inside * (1 - upper) * line(y - 6.500, 0.030) * ss(0.20, 0.08, ax) * (0.75 + 1.2 * creases) * 0.9
    lay(line(y - top - 0.008, 0.007) * ss(0.21, 0.1, ax) * front * 0.45, (1.25, 1.28, 1.22))
    tint(line(y - low + 0.022, 0.018) * ss(0.17, 0.08, ax) * front * 0.7, (0.62, 0.42, 0.42))
    seam = line(y - mid - 0.002 * N(20, 63), 0.0085 - 0.004 * ss(0.05, 0.27, ax)) * ss(0.295, 0.265, ax) * front
    lay(seam * 0.95, (0.07, 0.018, 0.022))
    tint(blob(0.278, 6.560, 0.026, 0.024) * 0.85, (0.40, 0.24, 0.26))

    # ---------------- eyes: a socket, a lid that turns, lashes, a wet rim
    up, lo, cr = UPPER_LID(ax), LOWER_LID(ax), CREASE(ax)
    span = ss(0.10, 0.14, ax)
    lid = ss(-0.01, 0.006, y - up) * ss(0.03, -0.03, y - cr) * span * ss(0.60, 0.50, ax) * front
    tint(lid * k["lid"], (0.74, 0.46, 0.48))
    tint(np.exp(-(((ax - 0.53) / 0.09) ** 2) - ((y - 7.270) / 0.050) ** 2) * front * k["lid"] * 0.8, (0.50, 0.26, 0.30))
    tint(blob(0.31, 7.375, 0.24, 0.035) * 0.45 * k["lid"], (0.80, 0.58, 0.58))
    gloss += lid * line(y - 0.5 * (up + cr), 0.018) * line(ax - 0.30, 0.10) * 0.45
    lay(lid * line(y - 0.5 * (up + cr), 0.016) * line(ax - 0.29, 0.09) * 0.30, (1.15, 0.98, 0.92))
    crease = line(y - cr, 0.009 + 0.005 * ss(0.2, 0.5, ax)) * ss(0.11, 0.18, ax) * ss(0.60, 0.48, ax) * front
    tint(crease * 0.9, (0.36, 0.17, 0.19))
    wing = np.where(ax > 0.47, 7.250 + 0.42 * (ax - 0.47), up)
    thick = 0.007 + 0.016 * ss(0.14, 0.47, ax) * ss(0.60, 0.50, ax) * (0.5 + 0.5 * k["lashes"])
    lash = ss(thick + 0.004, thick - 0.003, np.abs(y - wing - 0.010)) * ss(0.115, 0.15, ax) * ss(0.575, 0.525, ax)
    lay(lash * front * k["liner"], (0.030, 0.014, 0.018))
    below = line(y - lo + 0.005, 0.007) * ss(0.16, 0.42, ax) * ss(0.53, 0.48, ax) * front
    tint(below * 0.85 * (0.4 + 0.6 * k["liner"]), (0.22, 0.09, 0.10))
    rim = line(y - lo - 0.003, 0.006) * ss(0.13, 0.17, ax) * ss(0.50, 0.44, ax) * front
    lay(rim * 0.8, (1.30, 0.92, 0.86))
    gloss += rim
    lay(blob(0.105, 7.218, 0.020, 0.014) * 0.9, (0.95, 0.42, 0.40))  # the tear duct
    gloss += blob(0.108, 7.216, 0.012, 0.010)

    # ---------------- brows, hair by hair, rising from the nose and lying down outward
    t = np.clip((ax - 0.085) / 0.535, 0, 1)
    mid_b = BROW(ax) + k["tilt"] * (ax - 0.33)
    half = k["brow"] * (0.026 + 0.013 * np.sin(t * np.pi * 0.85)) * (1 - 0.82 * ss(0.55, 1.0, t))
    lean = 1.6 * (1 - ss(0.0, 0.35, t)) + 0.25  # how steeply they stand
    u = (y - mid_b) - lean * (ax - 0.33)
    one = vn(np.stack([u * 95 + 300, (ax + 0.3 * y) * 16 + 300, 0 * ax + 9], -1).astype("f4"), 71) - 0.5
    fine_ = vn(np.stack([u * 210 + 300, (ax + 0.3 * y) * 26 + 300, 0 * ax + 4], -1).astype("f4"), 72) - 0.5
    d = half - np.abs(y - mid_b) + 0.022 * one + 0.012 * fine_
    brow = ss(-0.004, 0.012, d) * ss(0.075, 0.125, ax + 0.05 * one) * ss(0.645, 0.58, ax) * front
    tint(G(ss(-0.012, 0.012, half - np.abs(y - mid_b)) * ss(0.08, 0.13, ax) * ss(0.63, 0.57, ax) * front, 5) * 0.55, (0.66, 0.50, 0.48))
    strand = 0.95 + 1.3 * one + 0.9 * fine_
    b_ = brow * np.clip(0.74 + 0.7 * one + 0.35 * ss(0.05, 0.3, t), 0, 0.96)
    lay(b_, 0)
    c = c + b_[..., None] * strand.clip(0.45, 1.7)[..., None]
    hair = np.maximum(hair, b_)

    # ---------------- nostrils, and where skin shines
    lay(blob(0.080, 6.822, 0.028, 0.016) * 0.92, (0.09, 0.022, 0.028))
    tint(blob(0, 6.780, 0.13, 0.022) * 0.6, (0.60, 0.40, 0.40))
    tint(line(np.hypot(ax - 0.130, (y - 6.855) * 0.9) - 0.060, 0.012) * ss(0.13, 0.17, ax) * ss(6.80, 6.84, y) * front * 0.40, (0.66, 0.48, 0.48))  # wing of the nose
    skin_shine = 0.42 * blob(0, 6.91, 0.055, 0.055) + 0.26 * blob(0, 7.1, 0.035, 0.20) + 0.24 * blob(0, 7.66, 0.35, 0.16) + 0.26 * blob(0.47, 7.04, 0.14, 0.06) + 0.18 * blob(0, 6.27, 0.08, 0.05)
    gloss += skin_shine * (0.8 + 1.4 * pores) * (1 - inside) * (1 - hair)

    # a neck and the back of a head take the value their body has
    away = np.maximum(ss(6.05, 5.65, y), 0)[..., None]
    c = c * (1 - away) + ramp(np.full(1, NECK))[0] * away
    c = np.where(m["m"][..., None], c, ramp(np.full(1, NECK))[0])
    masks = np.stack([lip, hair, gloss], -1) * m["m"][..., None]
    return np.sqrt((c / FULL).clip(0, 1)).astype("f4"), masks.clip(0, 1).astype("f4")
