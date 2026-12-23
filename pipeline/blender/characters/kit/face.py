"""Paints a face by hand-drawn rules on the canonical head (see heads.py).

Everything is placed by landmarks on the front of the face, in decimetres:
`ax` is the distance from the middle, `y` the height. Values are built as a
painter would: a value from planes, hollows and top light, pushed through a
small palette that turns red and plum in the shade, then features on top.
"""
import cv2
import numpy as np
from scipy.interpolate import PchipInterpolator

from heads import maps, ss
from texture_noise import vn

SKIN = {  # deep shade, shade, middle, light, brightest
    "liora": ((66, 24, 32), (122, 52, 42), (178, 98, 64), (214, 139, 90), (243, 188, 134)),
    # The kit's faces are painted once in this and tinted in the game.
    "kit": ((104, 52, 58), (164, 98, 88), (214, 156, 130), (236, 190, 163), (250, 218, 194)),
}
STYLE = dict(
    skin="liora",
    lip=(132, 46, 44),
    lip_amount=0.75,
    brow=(44, 22, 26),
    brow_amount=0.95,
    brow_width=1.25,
    brow_tilt=0.0,
    liner=0.9,
    shadow=0.55,
    blush=0.8,
    freckles=0.25,
    stubble=0.0,
    beard=(58, 38, 34),
    age=0.0,
)


def curve(*pts):
    p = np.array(pts, float)
    g = PchipInterpolator(p[:, 0], p[:, 1], extrapolate=True)
    return lambda x: g(np.clip(x, p[0, 0], p[-1, 0])).astype("f4")


UPPER_LID = curve((0.11, 7.222), (0.17, 7.268), (0.24, 7.285), (0.32, 7.290), (0.40, 7.282), (0.46, 7.258), (0.495, 7.226))
LOWER_LID = curve((0.11, 7.214), (0.18, 7.180), (0.30, 7.162), (0.40, 7.172), (0.46, 7.196), (0.495, 7.224))
CREASE = curve((0.10, 7.270), (0.17, 7.325), (0.30, 7.352), (0.42, 7.342), (0.52, 7.290), (0.58, 7.250))
BROW = curve((0.085, 7.390), (0.20, 7.415), (0.34, 7.446), (0.47, 7.444), (0.62, 7.380))
LIP_TOP = curve((0.0, 6.634), (0.05, 6.652), (0.10, 6.640), (0.18, 6.606), (0.268, 6.562))
LIP_LOW = curve((0.0, 6.428), (0.08, 6.432), (0.15, 6.462), (0.21, 6.512), (0.268, 6.560))
MOUTH = curve((0.0, 6.562), (0.04, 6.566), (0.12, 6.572), (0.20, 6.568), (0.275, 6.562))
SMILE_FOLD = curve((0.17, 6.84), (0.22, 6.78), (0.28, 6.68), (0.32, 6.56), (0.33, 6.46))


NECK_TONE = 0.43  # where a neck runs into a collar, on either side of the seam


def paint(S=2048, masks=False, **style):
    """The face as RGB, or with `masks` as (value, lips and blush, brow and beard)
    for the kit, where the game supplies the colours."""
    k = {**STYLE, **style}
    m = maps(S)
    pos, nr, ao, fine, broad = (m[n] for n in ("pos", "nr", "ao", "fine", "broad"))
    x, y, z = pos[..., 0], pos[..., 1], pos[..., 2]
    ax = np.abs(x)
    front = ss(0.55, 0.85, z)
    N = lambda s, seed, stretch=(1, 1, 1): vn((pos * np.array(stretch, "f4") * s + 200).astype("f4"), seed) - 0.5
    G = lambda a, s: cv2.GaussianBlur(a.astype("f4"), (0, 0), s * S / 2048)
    blob = lambda cx, cy, rx, ry: np.exp(-(((ax - cx) / rx) ** 2) - ((y - cy) / ry) ** 2) * front
    # strokes that wrap the cheek and run down the neck
    stroke = 0.6 * N(9, 1, (0.5, 1.4, 0.5)) + 0.4 * N(22, 2, (0.35, 1.5, 0.35))

    # ---------------- value
    face = ss(6.05, 6.3, y + 0.25 * ax)
    val = 0.55 + 0.10 * nr[..., 1] + 0.05 * np.where(z > 0, nr[..., 2], 0)
    val += 1.15 * np.clip(G(broad, 3), -0.10, 0.06) * face
    val += 2.2 * np.clip(G(fine, 2), -0.035, 0.03) * face
    val -= 0.75 * (1 - G(ao, 1.5)) ** 0.9
    # the jaw's own shade on the neck, and the side of the face turning away
    val -= 0.20 * ss(0.05, -0.75, nr[..., 1]) * ss(6.75, 6.45, y) * (y > 5.6)
    val -= 0.09 * ss(6.35, 5.7, y) * ss(0.1, 0.6, z)
    val -= 0.10 * ss(0.62, 0.95, ax) * ss(0.9, 0.3, z)
    # planes a painter keeps: forehead, cheekbone, nose bridge, ball of the chin
    val += 0.055 * blob(0, 7.72, 0.42, 0.22) + 0.085 * blob(0.50, 7.02, 0.17, 0.085)
    val += 0.07 * np.exp(-((ax / 0.035) ** 2)) * ss(6.9, 7.0, y) * ss(7.4, 7.3, y) * front
    val += 0.13 * blob(0, 6.905, 0.040, 0.045) + 0.05 * blob(0, 6.27, 0.10, 0.07)
    val -= 0.085 * blob(0.60, 6.72, 0.13, 0.20) + 0.05 * blob(0.76, 7.45, 0.12, 0.25)
    val -= 0.055 * blob(0.135, 7.20, 0.06, 0.13) + 0.06 * blob(0, 6.375, 0.12, 0.030)
    if k["age"] > 0:
        a = k["age"]
        fold = np.exp(-(((y - SMILE_FOLD(ax)) / 0.030) ** 2)) * ss(0.16, 0.20, ax) * ss(0.36, 0.32, ax)
        lines = sum(np.exp(-(((y - c - 0.02 * np.cos(ax * 5 + c)) / 0.011) ** 2)) for c in (7.62, 7.72, 7.83))
        crow = sum(
            np.exp(-(((y - 7.225 - s * (ax - 0.50)) / 0.009) ** 2)) * ss(0.515, 0.55, ax) * ss(0.70, 0.62, ax)
            for s in (-0.45, -0.1, 0.25)
        )
        bag = np.exp(-(((y - LOWER_LID(ax) + 0.075) / 0.018) ** 2)) * ss(0.12, 0.2, ax) * ss(0.5, 0.42, ax)
        frown = np.exp(-(((ax - 0.045) / 0.008) ** 2)) * ss(7.34, 7.40, y) * ss(7.56, 7.48, y)
        val -= a * front * (0.20 * fold + 0.10 * lines * ss(0.5, 0.3, ax) + 0.12 * crow + 0.11 * bag + 0.12 * frown)
        val += a * 0.05 * N(16, 9) - a * 0.05 * blob(0.45, 6.62, 0.2, 0.25)
    val += 0.055 * stroke
    # brushed steps: half smooth, half laid down in flat touches
    q = val * 11 + 0.9 * stroke
    val = 0.55 * val + 0.45 * (np.floor(q) + ss(0.30, 0.70, q % 1) - 0.9 * stroke + 0.0) / 11

    # ---------------- colour
    pal = np.array(SKIN[k["skin"]], "f4")
    at = np.array([0.12, 0.34, 0.54, 0.72, 0.92])
    im = np.stack([np.interp(val, at, pal[:, c]) for c in range(3)], -1).astype("f4")

    tone = np.interp(val, at, [0.10, 0.31, 0.50, 0.68, 0.90]).astype("f4")
    if masks:  # down to the value the shoulders meet it with
        tone += (NECK_TONE - tone) * ss(6.05, 5.65, y)
    red_, hair_ = np.zeros_like(tone), np.zeros_like(tone)
    middle = float(np.mean(pal[2]))

    def lay(mask, colour, amount=1.0, mode="mix", into=None):
        nonlocal im, tone, red_, hair_
        a = np.clip(mask * amount, 0, 1).astype("f4")[..., None]
        c = np.array(colour, "f4")
        if masks:
            b = a[..., 0]
            if into == "red":
                red_ = np.maximum(red_, b)
            elif into == "lip":
                red_, tone = red_ * (1 - b) + b, tone * (1 - b) + b * 0.42 * float(np.mean(c)) / 74
            elif into == "hair":
                hair_ = np.maximum(hair_, b)
            else:
                red_, hair_ = red_ * (1 - b), hair_ * (1 - b)
                tone = tone * (1 - b) + b * np.clip(0.5 * float(np.mean(c)) / middle, 0, 0.95)
            return
        im = im * (1 - a) + a * (im * c / 255 if mode == "multiply" else c)

    # warm blood in nose, cheeks, ears and chin; ochre brow; cooler jaw
    red = blob(0.46, 6.93, 0.20, 0.13) * (1 + 1.2 * stroke) + 0.55 * blob(0.03, 6.88, 0.10, 0.09)
    lay(red, (212, 84, 70), k["blush"] * 0.55, into="red")
    lay(blob(0, 6.28, 0.14, 0.08), (214, 112, 90), k["blush"] * 0.25, into="red")
    lay(ss(0.70, 0.86, ax) * ss(6.72, 6.9, y) * ss(7.55, 7.4, y) * ss(0.65, 0.4, z), (206, 88, 70), 0.28, into="red")
    lay(blob(0, 7.72, 0.5, 0.2), (236, 184, 120), 0.14)
    lay(blob(0.45, 6.36, 0.28, 0.16), (128, 96, 96), 0.13)
    # sun strokes across cheekbone and nose
    if k["freckles"]:
        speck = ss(0.29, 0.36, N(34, 5)) * ss(-0.12, 0.18, N(6, 6))
        lay(speck * (blob(0.36, 6.98, 0.24, 0.10) + blob(0, 7.0, 0.09, 0.09)), (150, 78, 56), k["freckles"])
    # ---------------- beard
    if k["stubble"]:
        jaw = ss(6.86, 6.66, y + 0.10 * (ax < 0.2)) * ss(5.98, 6.12, y) * ss(0.05, 0.35, z)
        jaw = np.maximum(jaw * ss(0.0, 0.02, np.abs(y - 6.5) - 0.095 + 0.35 * np.maximum(ax - 0.12, 0)), 0)
        hair = 0.75 + 0.9 * N(60, 7, (1.6, 0.5, 1.6))
        lay(G(jaw, 3) * hair, k["beard"], k["stubble"], into="hair")

    # ---------------- lips
    top, low, line = LIP_TOP(ax), LIP_LOW(ax), MOUTH(ax)
    inside = lambda soft: ss(-soft, soft, top - y) * ss(-soft, soft, y - low) * ss(0.275, 0.255, ax) * front
    upper = ss(-0.004, 0.004, y - line)
    lip = inside(0.006)
    lipc = np.array(k["lip"], "f4")
    lay(lip * upper, lipc * 0.74, k["lip_amount"], into="lip")
    lay(lip * (1 - upper), lipc * 1.04, k["lip_amount"], into="lip")
    glow = np.exp(-(((y - 6.505) / 0.020) ** 2)) * ss(0.16, 0.05, np.abs(ax - 0.05)) * lip * (0.8 + 1.2 * stroke)
    lay(glow, np.minimum(lipc * 1.45 + 34, 255), 0.50 * k["lip_amount"] + 0.08, into="lip")
    lay(np.exp(-(((y - top - 0.006) / 0.008) ** 2)) * ss(0.2, 0.1, ax) * front, pal[3], 0.40)
    lay(np.exp(-(((y - low + 0.020) / 0.016) ** 2)) * ss(0.17, 0.08, ax) * front, pal[1] * 0.92, 0.55)
    seam = np.exp(-(((y - line) / (0.0085 - 0.004 * ss(0.05, 0.27, ax))) ** 2)) * ss(0.295, 0.265, ax) * front
    lay(seam, (58, 18, 26), 0.95)
    lay(blob(0.275, 6.560, 0.022, 0.020), pal[0], 0.55)

    # ---------------- eyes
    up, lo, cr = UPPER_LID(ax), LOWER_LID(ax), CREASE(ax)
    eye_span = ss(0.10, 0.14, ax)
    lid = ss(-0.01, 0.006, y - up) * ss(0.02, -0.02, y - cr) * eye_span * ss(0.58, 0.50, ax) * front
    lay(lid, (124, 54, 52), k["shadow"] * 0.75)
    smoke = np.exp(-(((ax - 0.53) / 0.09) ** 2) - ((y - 7.268) / 0.045) ** 2) * front
    lay(smoke, (104, 38, 44), k["shadow"] * 0.7)
    crease = np.exp(-(((y - cr) / (0.010 + 0.004 * ss(0.2, 0.5, ax))) ** 2)) * ss(0.11, 0.18, ax) * ss(0.58, 0.48, ax)
    lay(crease * front, (92, 34, 38), 0.62)
    # painted lash line, thicker outward, with a small wing
    wing = np.where(ax > 0.47, 7.250 + 0.42 * (ax - 0.47), up)
    thick = 0.008 + 0.017 * ss(0.14, 0.47, ax) * ss(0.60, 0.50, ax)
    lash = ss(thick + 0.005, thick - 0.004, np.abs(y - wing - 0.010)) * ss(0.115, 0.15, ax) * ss(0.565, 0.525, ax)
    lay(lash * front, (30, 12, 18), k["liner"])
    below = np.exp(-(((y - lo + 0.004) / 0.008) ** 2)) * ss(0.14, 0.42, ax) * ss(0.53, 0.48, ax) * front
    lay(below, (72, 26, 30), 0.70 * k["liner"])
    lay(np.exp(-(((y - lo + 0.018) / 0.009) ** 2)) * ss(0.14, 0.2, ax) * ss(0.48, 0.4, ax) * front, pal[3], 0.35)
    lay(blob(0.105, 7.218, 0.020, 0.014), (196, 92, 84), 0.7)

    # ---------------- brows, stroked outward
    c = BROW(ax) + k["brow_tilt"] * (ax - 0.33)
    t = np.clip((ax - 0.085) / 0.535, 0, 1)
    half = k["brow_width"] * (0.030 + 0.012 * np.sin(t * np.pi * 0.85)) * (1 - 0.80 * ss(0.55, 1.0, t))
    hairs = 0.55 * N(46, 11, (0.55, 1.7, 0.2)) + 0.45 * N(85, 12, (0.5, 1.8, 0.2))
    edge = half - np.abs(y - c) + 0.020 * hairs
    brow = ss(-0.007, 0.009, edge) * ss(0.075, 0.125, ax + 0.03 * hairs) * ss(0.64, 0.58, ax) * front
    lay(G(brow, 6), pal[1], 0.30)
    lay(brow, np.array(k["brow"], "f4") * (1 + 0.0), k["brow_amount"] * (0.80 + 0.20 * ss(0.05, 0.3, t)), into="hair")
    lay(brow * ss(0.05, 0.25, hairs), np.array(k["brow"], "f4") * 1.7 + 14, 0.45 * k["brow_amount"], into="hair")

    # nostrils and the shade they throw
    lay(blob(0.082, 6.822, 0.030, 0.017), (52, 16, 22), 0.85)
    lay(blob(0, 6.775, 0.13, 0.022), pal[1], 0.45)
    if masks:
        fill = np.array([128, 0, 0], "f4")
        out = np.stack([tone, red_, hair_], -1) * 255
        return np.where(m["m"][..., None], out, fill).clip(0, 255).astype("uint8")
    fill = np.zeros_like(im) + pal[2]
    return np.where(m["m"][..., None], im, fill).clip(0, 255).astype("uint8")
