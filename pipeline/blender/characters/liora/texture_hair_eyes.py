# Paints the hair strips and the eyes
import numpy as np, cv2
from texture_noise import ss, shade

# ================= HAIR =================
H = 1024
yy, xx = np.mgrid[0:H, 0:H].astype("f4")
rng = np.random.default_rng(5)
out = np.zeros((H, H, 3), "f4")
ho = np.zeros((H, H), "f4")
cw = H // 8
pal = {
    0: ((22, 11, 20), (56, 29, 38), (112, 62, 72)),
    1: ((26, 12, 21), (66, 34, 42), (132, 76, 80)),
    2: ((24, 12, 19), (60, 30, 36), (130, 72, 66)),
    3: ((32, 12, 17), (100, 54, 42), (196, 136, 96)),
    4: ((28, 11, 18), (82, 42, 38), (172, 112, 82)),
    5: ((34, 13, 17), (112, 62, 46), (214, 156, 110)),
    6: ((120, 72, 48), (200, 146, 98), (240, 204, 152)),
    7: ((20, 10, 18), (34, 17, 24), (50, 26, 32)),
}
for c in range(8):
    u = (np.arange(cw) + 0.5) / cw
    v = (np.arange(H) + 0.5) / H
    U, Vv = np.meshgrid(u, v)
    st = np.zeros((H, cw))
    for k, (s, amp) in enumerate(((9, 0.55), (4.5, 0.35), (1.6, 0.10))):
        r = rng.standard_normal((H, cw)).astype("f4")
        r = cv2.GaussianBlur(r, (0, 0), sigmaX=s, sigmaY=130, borderType=cv2.BORDER_REFLECT)
        st += amp * r / r.std()
    # a few deep partings that split the lock into two or three sub-locks
    gap = np.zeros((H, cw))
    for g in rng.uniform(0.28, 0.72, 1):
        gap = np.maximum(
            gap, np.exp(-(((U - g - 0.05 * np.sin(Vv * 5 + g * 9)) / 0.022) ** 2)) * (0.4 + 0.6 * np.sin(Vv * np.pi))
        )
    ed = 1 - np.clip(np.abs(2 * U - 1), 0, 1) ** 2.6
    jag = 0.045 * cv2.GaussianBlur(rng.standard_normal((H, cw)).astype("f4"), (0, 0), sigmaX=1.2, sigmaY=40) * 14
    hi = np.exp(-(((Vv - 0.40 + jag) / 0.13) ** 2)) + 0.45 * np.exp(-(((Vv - 0.72 + jag) / 0.07) ** 2))
    val = (
        0.30
        + 0.30 * ed
        - 0.10
        + 0.075 * st
        + 0.40 * hi * ed
        - 0.26 * gap
        - 0.18 * ss(0.12, 0.0, Vv)
        + (0.14 * ss(0.8, 1, Vv) if c < 6 else 0)
    )
    if c == 7:
        val = 0.35 + 0.1 * st
    val = 0.45 * val + 0.55 * (
        (np.floor(val * 5 + 0.5 * st * 0.5) + ss(0.35, 0.65, (val * 5 + 0.25 * st) % 1)) / 5 + 0.0
    )
    val = np.clip(val, 0, 1)[..., None]
    out[:, c * cw : (c + 1) * cw] = shade(pal[c], val)
    ho[:, c * cw : (c + 1) * cw] = np.clip(0.5 + 0.08 * st - 0.25 * gap + 0.1 * ed, 0, 1)
hr = out
im = np.dstack([hr[::-1, :, ::-1], ho[::-1] * 255])
cv2.imwrite("liora_hair.png", np.clip(im, 0, 255).astype("uint8"))
lx = int(0.99 * H)
im[-22:, lx - 8 : lx + 8, :3] = (16, 10, 20)
cv2.imwrite("liora_hair.png", np.clip(im, 0, 255).astype("uint8"))
# ================= EYES =================
E = 512
yy, xx = np.mgrid[0:E, 0:E].astype("f4")
dx = (xx + 0.5) / E - 0.5
dy = 0.5 - (yy + 0.5) / E
r = np.hypot(dx, dy)
an = np.arctan2(dy, dx)
R0 = 0.172
sc = (
    np.array([232, 214, 206], "f4")
    * (1 - 0.30 * ss(0.02, 0.24, dy)[..., None])
    * (1 - 0.35 * ss(0.22, 0.40, r)[..., None])
)
e = sc.copy()
e[..., 1:] *= 1 - 0.12 * ss(0.2, 0.34, np.abs(dx))[..., None]
nr = cv2.GaussianBlur(np.random.default_rng(3).standard_normal((E, E)).astype("f4"), (0, 0), 1) * 0
sp = 0.5 + 0.5 * np.sin(an * 23 + 3 * np.sin(an * 5))
sp = 0.6 * sp + 0.4 * (0.5 + 0.5 * np.sin(an * 41 + 1))
t = r / R0
iris = np.array([26, 120, 128], "f4") * (1 - 0) + 0
iris = np.array([20, 92, 104], "f4")[None, None] * (1 - sp[..., None]) + np.array([64, 184, 176], "f4") * sp[..., None]
iris = iris * (1 + 0.55 * ss(0.05, -0.14, dy)[..., None]) * (1 - 0.62 * ss(-0.02, 0.13, dy)[..., None])
iris += np.exp(-(((t - 0.50) / 0.12) ** 2))[..., None] * np.array([60, 70, 20], "f4") * 0.55
iris *= (1 - 0.80 * ss(0.80, 1.0, t))[..., None]
k = ss(R0 * 1.03, R0 * 0.97, r)[..., None]
e = e * (1 - k) + iris * k
k = ss(R0 * 0.46, R0 * 0.38, r)[..., None]
e = e * (1 - k) + np.array([10, 10, 18], "f4") * k


def hl(cx, cy, ra, rb, a, g):
    global e
    q = ((dx - cx) / ra) ** 2 + ((dy - cy) / rb) ** 2
    k = (ss(1.15, 0.75, q) * a)[..., None]
    e = e * (1 - k) + np.array(g, "f4") * k


hl(-0.050, 0.062, 0.036, 0.030, 0.98, (250, 252, 255))
hl(0.072, -0.045, 0.022, 0.052, 0.75, (196, 240, 240))
hl(0.030, 0.085, 0.014, 0.012, 0.7, (230, 240, 250))
cv2.imwrite("liora_eyes.png", np.clip(e[..., ::-1], 0, 255).astype("uint8"))
