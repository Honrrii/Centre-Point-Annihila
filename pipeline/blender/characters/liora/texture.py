# Paints the outfit atlas, or the travel pack's when run from pack.py
import numpy as np, cv2, os

PACK = os.environ.get("LIORA_PART") == "pack"
S = 1024 if PACK else 2048
z = np.load("atlas_pack.npz" if PACK else "atlas.npz")
o = z["o"]
m = z["m"]
pos = o[..., :3]
n = o[..., 3:6]
n = n / np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6)
pid = np.round(o[..., 6]).astype(int)
pid[~m] = -1
a0, a1, ao = o[..., 7], o[..., 8], np.clip(o[..., 9], 0, 1)
from texture_noise import vn, ss, shade


def nz(sc, seed, oct=1):
    r = 0
    t = 0
    for k in range(oct):
        r = r + vn((pos * np.array(sc) * 2**k + 17.3 * k + 200).astype("f4"), seed + k) * 0.5**k
        t += 0.5**k
    return r / t


x, y, zz = pos[..., 0], pos[..., 1], pos[..., 2]
warp = nz((1.1, 1.1, 1.1), 3, 2)
b1 = nz((5, 9, 5), 5, 2)
b2 = nz((16, 5, 16), 9, 2)
fine = nz((30, 30, 30), 12, 2)
ridge = lambda p: 1 - np.abs(2 * (p % 1) - 1)
tri = {
    10: ((40, 20, 20), (108, 62, 42), (186, 124, 78)),
    0: ((18, 16, 34), (34, 40, 64), (70, 84, 116)),
    7: ((92, 70, 62), (176, 152, 122), (232, 212, 176)),
    1: ((34, 24, 40), (74, 56, 62), (122, 94, 92)),
    2: ((36, 18, 24), (92, 52, 38), (172, 108, 66)),
    3: ((38, 8, 24), (92, 23, 36), (144, 50, 54)),
    4: ((82, 40, 28), (158, 100, 50), (238, 198, 122)),
    5: ((16, 78, 92), (58, 170, 166), (180, 244, 226)),
    6: ((14, 46, 62), (30, 108, 112), (92, 172, 160)),
    8: ((24, 18, 26), (50, 38, 42), (92, 74, 70)),
    9: ((78, 30, 34), (168, 92, 60), (218, 144, 94)),
}
val = 0.47 + 0.20 * n[..., 1] + (ao - 0.78) * 0.75 + (b1 - 0.5) * 0.20 + (b2 - 0.5) * 0.10
hgt = np.full((S, S), 0.5, "f4")
# cloth folds: tunic, trousers
wave = lambda p: (0.5 - 0.5 * np.cos(6.2832 * p)) ** 0.85
mt = pid == 0
f = wave(1.15 * y + 1.7 * warp + 0.35 * np.abs(x) + 0.25 * zz)
slv = ss(1.9, 2.6, np.abs(x)) * (y > 0.9)
f = np.where(slv > 0.3, wave(1.35 * (y * 0.75 - np.abs(x) * 0.55) + 1.5 * warp), f)
sk = y < 0.75
ang = np.arctan2(zz - 0.12, x)
f = np.where(sk, wave(ang * 9 / 6.283 * 1.0 + 0.9 * warp + 0.1 * y), f)
val += mt * (f - 0.45) * 0.30
hgt = np.where(mt, 0.35 + 0.4 * f, hgt)
mt = pid == 1
# trousers bunch at the knee and above the boots, and hang straight between
f = wave(1.25 * y + 0.9 * warp + 0.55 * np.abs(x) - 0.4 * zz)
bunch = 0.30 + 0.70 * ss(-2.6, -3.6, y)
seam = np.exp(-(((zz - 0.15) / 0.03) ** 2)) * (np.abs(x) > 1.0)
val += mt * ((f - 0.45) * 0.26 * bunch + 0.10 * (b2 - 0.5) - 0.14 * seam)
f = 0.5 + (f - 0.5) * bunch
hgt = np.where(mt, 0.35 + 0.4 * f, hgt)
# scarf: the modelled folds plus finer ones running with them
mt = pid == 3
f = a0
f2 = wave(a0 * 1.3 + a1 * 4 + 1.1 * warp)
val += mt * ((f - 0.45) * 0.42 + (f2 - 0.4) * 0.16)
hgt = np.where(mt, 0.3 + 0.3 * f + 0.2 * f2, hgt)
mt = pid == 7
f = wave(1.4 * y + 1.2 * warp + 0.4 * x)
val += mt * (f - 0.45) * 0.2
# leather: broad scuffs, creases at the ankle
mt = pid == 2
cr = ridge(1.9 * y + 1.8 * warp) ** 4 * np.exp(-(((y + 8.35) / 0.7) ** 2))
cloud = nz((1.7, 2.6, 1.7), 21, 3) - 0.5
crack = ridge(nz((4, 7, 4), 31, 2) * 3.1) ** 22 * ss(0.52, 0.66, nz((2.2, 2.2, 2.2), 33))
val += mt * (-0.22 * cr + 0.42 * cloud - 0.07 - 0.10 * (b1 - 0.5) + 0.16 * n[..., 1] - 0.13 * crack)
val += mt * (not PACK) * (0.10 * ss(-7.4, -5.2, y) - 0.16 * ss(-7.6, -8.9, y)) * (y < -5)
hgt = np.where(mt, 0.55 - 0.3 * cr - 0.18 * crack + 0.05 * fine, hgt)
mt = (pid == 4) | (pid == 10)
val += mt * (0.10 * (fine - 0.5) + 0.42 * ss(0.25, 0.85, n[..., 1]) + 0.12 * ss(0.3, 0.9, n[..., 2]))
mt = pid == 5
val += mt * (0.4 * ss(0.0, 0.9, n[..., 1]) - 0.05)
mt = pid == 6
f = ridge(1.7 * y + 1.4 * warp + 0.4 * np.sin(ang * 2)) ** 1.4
val += mt * (f - 0.42) * 0.40
hgt = np.where(mt, 0.3 + 0.5 * f, hgt)
mt = pid == 9
val = np.where(mt, 0.52 + 0.12 * n[..., 1] + (ao - 0.8) * 0.5 + (b1 - 0.5) * 0.13, val)
if not PACK:
    # hands: tendons catch the light, knuckles are warm and dark at the crease, nails pale
    import form

    fig = np.load("shape.npz", allow_pickle=True)["J"].item()
    raised, knuckle, tendon, nail = form.tone(pos, fig, 10.0)
    val += mt * (0.34 * tendon - 0.24 * knuckle + 0.42 * nail - 0.10 + 0.55 * (np.minimum(ao, 0.95) - 0.85))
    warm = mt * np.clip(knuckle, 0, 1) * 0.65
    # and the body under the cloth: limbs modelled, shade under the ribs and in the waist
    limb = np.clip(2.2 * (raised - 0.045), -0.15, 0.17)
    val += np.isin(pid, (1, 2)) * limb * (y < -0.4) + (pid == 0) * (np.abs(x) > 1.9) * limb * 0.8
    side = ss(0.35, 1.15, np.abs(x)) * (np.abs(x) < 1.9)
    val += (pid == 0) * (y > 0.7) * (-0.16 * side * np.exp(-(((y - 1.75) / 0.75) ** 2)) + 0.10 * np.exp(-(((np.abs(x) - 0.62) / 0.42) ** 2) - ((y - 3.35) / 0.42) ** 2) * (zz > 0.4) - 0.13 * np.exp(-(((np.abs(x) - 0.55) / 0.55) ** 2) - ((y - 2.62) / 0.24) ** 2) * (zz > 0.4))
# painterly: value steps with broken, brushed edges
e = (b2 - 0.5) * 0.16 + (fine - 0.5) * 0.06
v5 = (val + e) * 6
st = np.floor(v5) + ss(0.30, 0.70, v5 % 1)
val = 0.55 * val + 0.45 * st / 6
val = np.clip(val, 0, 1.05)[..., None]
img = np.zeros((S, S, 3), "f4")
for k, c in tri.items():
    M = pid == k
    if M.any():
        img[M] = shade(c, val[M])
if not PACK:
    img = img * (1 - warm[..., None]) + shade(((92, 26, 32), (186, 78, 58), (232, 150, 112)), val) * warm[..., None]
# teal chest panel with gold edge, worn under the scarf
fr = (pid == 0) & (not PACK) & (zz > 0.2) & (y > 0.7)
w_ = 0.62 + 0.10 * (y - 1)
d_ = np.abs(x) - w_
P_ = fr & (d_ < 0)
img[P_] = shade(tri[6], val[P_])
G_ = fr & (np.abs(d_) < 0.045)
img[G_] = shade(tri[4], np.clip(val[G_] + 0.18, 0, 1))
hgt[G_] = 0.8
# skirt: gold inner line, bells and waves above the hem
sk0 = (pid == 0) & (a1 > 0.02) & (y < 0.8)
T = a1
L = sk0 & (np.abs(T - 0.905) < 0.007)
u = a0 * 26
cu = (u % 1) - 0.5
bell = sk0 & ((np.abs(cu) * 1.0 + np.abs((T - 0.855) * 9.0)) < 0.17 + 0.05 * (T > 0.855))
wav = sk0 & (np.abs(T - 0.805 - 0.012 * np.sin(a0 * 52 * np.pi)) < 0.0055)
for M in (L, bell, wav):
    img[M] = shade(tri[4], np.clip(val[M] + 0.08, 0, 1))
    hgt[M] = 0.8
edge = sk0 & ((a0 < 0.008) | (a0 > 0.992))
img[edge] = shade(tri[4], np.clip(val[edge] + 0.1, 0, 1))
st7 = (pid == 7) & ((np.abs(np.abs(x) - 1.38) < 0.13) | (np.abs(np.abs(x) - 1.05) < 0.035))
img[st7] = shade(tri[3], val[st7])
# embroidered band down both front edges: a stem with leaves between two lines
near_edge = np.minimum(a0, 1 - a0) * 13.5  # roughly decimetres from the opening
band = sk0 & (T < 0.80)
stem = np.abs(near_edge - 0.46 - 0.10 * np.sin(y * 9.4)) < 0.020
leaf_u = (y * 3.0) % 1 - 0.5
leaf_c = 0.46 + 0.17 * np.sign(np.sin(y * 9.425))
leaf = ((near_edge - leaf_c) / 0.10) ** 2 + (leaf_u / 0.26) ** 2 < 1
for M, k_ in ((band & (np.abs(near_edge - 0.80) < 0.022), 0.05), (band & stem, 0.02), (band & leaf, 0.10)):
    img[M] = shade(tri[4], np.clip(val[M] + k_, 0, 1))
    hgt[M] = 0.8
# running stitch beside the gold edges, and along the chest panel
dash = (y * 5.5) % 1 < 0.6
for M in (sk0 & (np.abs(near_edge - 0.94) < 0.016) & dash, fr & (np.abs(d_ - 0.12) < 0.014) & dash):
    img[M] = shade(tri[7], np.clip(val[M] + 0.05, 0, 1)) * 0.8
    hgt[M] = 0.7
# woven diaper pattern in the teal, a shade lighter than the cloth
dia = np.abs(((x * 3.4 + y * 3.4) % 1) - 0.5) + np.abs(((x * 3.4 - y * 3.4) % 1) - 0.5)
M = P_ & (dia > 0.86)
img[M] = shade(tri[6], np.clip(val[M] + 0.16, 0, 1))
# warm light catches / plum in the depths
occ = (1 - ss(0.35, 0.85, ao))[..., None] * (pid >= 0)[..., None]
img = img * (1 - occ * 0.45) + img * np.array([0.62, 0.42, 0.62], "f4") * occ * 0.45
# painted edge light on raised planes
eg = cv2.GaussianBlur(hgt, (0, 0), 2) - cv2.GaussianBlur(hgt, (0, 0), 7)
img *= 1 + np.clip(eg * 2.2, -0.25, 0.30)[..., None]
img = np.clip(img, 0, 255)


# bleed colour past island edges
def bleed(im, mask, it=24):
    im = im.astype("f4")
    w = mask.astype("f4")
    for k in range(it):
        b = cv2.blur(im * w[..., None], (5, 5))
        bw = cv2.blur(w, (5, 5))
        nw = (w == 0) & (bw > 0)
        im[nw] = b[nw] / bw[nw][:, None]
        w = np.where(nw, 1.0, w).astype("f4")
    return im


hh = bleed(np.repeat(hgt[..., None], 3, 2), m)[..., 0]
img = bleed(img, m)
rgba = np.dstack([img[..., ::-1], np.clip(hh, 0, 1) * 255]).astype("uint8")
cv2.imwrite("travel_pack.png" if PACK else "liora_outfit.png", rgba)
