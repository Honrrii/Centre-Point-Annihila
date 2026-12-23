# head: final painted skin (alpha = order of decay) and the skull underneath
import cv2
import numpy as np

import face
from heads import maps, ss
from texture_noise import vn

S = 2048
h = maps(S)
# the bone and decay order were placed on her head frame; the maps are canonical
SC = 1.16 / 1.085
pos = h["pos"] * SC + np.array([0, 7.24 * (1 - SC), 0], "f4")
nr, m = h["nr"], h["m"]
x, y, z = pos[..., 0], pos[..., 1], pos[..., 2]
ax = np.abs(x)
N = lambda s, k: vn((pos * s + 200).astype("f4"), k)
im = face.paint(S)[..., ::-1].astype("f4")
# hairline: warm dark shade creeping in from under the locks
hl = ss(7.80, 8.10, y) * (z > 0.8)
hl = np.maximum(hl, ss(7.35, 7.65, y) * (z < 0.75) * (z > -0.2) * (ax > 0.4))
hl = cv2.GaussianBlur(np.maximum(hl, ss(6.35, 6.7, y) * (z < -0.2)).astype("f4"), (0, 0), 9)
im = im * (1 - hl[..., None] * 0.7) + np.array([30, 22, 52], "f4") * hl[..., None] * 0.7
# neck: the two cords from behind the ears to the notch, the hollow between them,
# the windpipe, and the slope of the shoulder muscle behind


def cord(a, b, w):
    a, b = np.array(a, "f4"), np.array(b, "f4")
    q = np.stack([ax, y, z], -1) - a
    t = np.clip(q @ (b - a) / ((b - a) @ (b - a)), 0, 1)
    return np.exp(-((np.linalg.norm(q - t[..., None] * (b - a), axis=-1) / w) ** 2)) * ss(0.0, 0.12, t) * ss(1.02, 0.90, t)


low = ss(6.28, 6.05, y)
ridge = cord((0.62, 6.35, 0.02), (0.13, 4.95, 0.62), 0.085)
back = cord((0.74, 6.30, -0.12), (0.40, 4.95, 0.42), 0.12)
throat = cord((0.24, 6.05, 0.70), (0.05, 4.95, 0.66), 0.10)
pipe = np.exp(-((ax / 0.10) ** 2)) * ss(4.9, 5.4, y) * (z > 0.2)
lit = low * (0.20 * ridge + 0.10 * pipe - 0.20 * back * (1 - ridge) - 0.17 * throat * (1 - ridge) * (1 - pipe))
im = np.clip(im * (1 + lit[..., None] * np.array([1.0, 1.1, 0.85], "f4") * 3.0), 0, 255)
mask = (
    0.40 * N(3.2, 1)
    + 0.25 * N(8, 2)
    + 0.2 * ss(0, 1, 1 - np.exp(-(((ax - 0.62) / 0.3) ** 2) - ((y - 6.75) / 0.35) ** 2))
    + 0.15 * N(19, 3)
)
mask = (mask - mask[m].min()) / np.ptp(mask[m])
cv2.imwrite("liora_head.png", np.dstack([im, np.clip(mask * 255, 0, 255)]).astype("uint8"))
b = np.zeros((S, S, 3), "f4") + np.array([206, 186, 152], "f4")
v = 0.86 + 0.22 * (N(4, 5) - 0.5) + 0.16 * (N(14, 6) - 0.5)


def dk(k, a=1.0):
    global v
    v = v * (1 - a * k)


e = ((ax - 0.42) / 0.235) ** 2 + ((y - 7.24) / 0.195) ** 2
sock = ss(1.25, 0.75, e) * (z > 0.7)
nose = ss(1.2, 0.8, (ax / (0.05 + 0.11 * ss(6.98, 6.66, y))) ** 2 + ((y - 6.79) / 0.17) ** 2) * (z > 0.9)
hollow = np.exp(-(((ax - 0.66) / 0.16) ** 2) - ((y - 6.62) / 0.22) ** 2) * (z > 0.3)
temple = np.exp(-(((ax - 0.80) / 0.16) ** 2) - ((y - 7.5) / 0.25) ** 2)
ty = y - 6.325 - 0.07 * ax
band = ss(0.20, 0.16, np.abs(ty)) * ss(0.50, 0.44, ax) * (z > 0.8)
gap = np.abs((x / 0.088) % 1 - 0.5)
tooth = band * np.maximum(ss(0.42, 0.49, gap), ss(0.022, 0.008, np.abs(ty)))
root = ss(0.13, 0.19, np.abs(ty)) * band
dk(hollow, 0.55)
dk(temple, 0.35)
dk(np.exp(-(((y - 7.52) / 0.03) ** 2)) * np.exp(-(((ax - 0.42) / 0.3) ** 2)) * (z > 0.7), 0.2)
v = v + band * 0.10 - root * 0.2
cr = (1 - np.abs(2 * ((N(2.6, 9) * 3.2) % 1) - 1)) ** 22
dk(cr * (y > 6.5), 0.55)
dk(tooth, 0.85)
dk(ss(-0.2, -0.8, nr[..., 1]), 0.45)
b = b * np.clip(v, 0, 1.15)[..., None] + (1 - np.clip(v, 0, 1))[..., None] * np.array([30, 52, 96], "f4") * 0.6
for k in (sock, nose):
    b = b * (1 - k[..., None]) + np.array([18, 12, 20], "f4") * k[..., None]
cv2.imwrite(
    "liora_skull.png",
    (
        cv2.resize(np.clip(b, 0, 255).astype("uint8")[..., ::-1], (1024, 1024), interpolation=cv2.INTER_AREA)[..., ::1]
        if 0
        else cv2.resize(
            np.clip(np.dstack([b[..., 2] * 0.78, b[..., 1], b[..., 0]]), 0, 255).astype("uint8"),
            (1024, 1024),
            interpolation=cv2.INTER_AREA,
        )
    ),
)
