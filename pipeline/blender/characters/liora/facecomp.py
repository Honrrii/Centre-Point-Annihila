import numpy as np, cv2

S = 2048
z = np.load("proj.npz")
h = np.load("headmap.npz")
pos, nr, m = h["pos"], h["nr"], h["m"]
ss = lambda a, b, t: (lambda q: q * q * (3 - 2 * q))(np.clip((t - a) / (b - a), 0, 1))
x, y, zz = pos[..., 0], pos[..., 1], pos[..., 2]
th = np.arctan2(x, zz - 0.25)
fl = lambda a: a[:, ::-1]
eye = (np.abs(np.abs(x) - 0.33) < 0.2) & (np.abs(y - 7.24) < 0.13) & (zz > 0.8)


def feather(w, px):
    core = (w > 0.03).astype("uint8")
    core = cv2.morphologyEx(core, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (61, 61)))
    w = np.maximum(w, core * 0.0 + cv2.GaussianBlur(core.astype("f4"), (0, 0), 3) * core)
    core[:2] = 0
    return w.clip(0, 1) * ss(0, 1, cv2.distanceTransform(core, cv2.DIST_L2, 5) / (px + (120 - px) * ss(7.42, 7.8, y)))


def clean(s, w, i):
    hsv = cv2.cvtColor(s, cv2.COLOR_BGR2HSV).astype(int)
    H, Sa, Va = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    grey = (Sa < 60) & (Va < 140) & (Va > 45) & ~eye & ((np.abs(th) > 0.55) | (y < 6.3))
    grey &= ~((y > 7.2) & (np.abs(x) < 0.62))
    scarf = ((H > 168) | (H < 3)) & (Va < 200) & (Sa > 120) & (y < (5.95 if i == 1 else 5.2))
    hair = (Va < 110) & (y > 7.66)
    bad = grey | scarf | hair
    bad = cv2.morphologyEx(bad.astype("uint8"), cv2.MORPH_OPEN, np.ones((3, 3)))
    w = np.where(cv2.dilate(bad, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (19, 19))) > 0, 0, w)
    if i == 1:
        w = np.where((y < 5.85) & (y > 4), w * ss(5.5, 5.85, y), w)
    # iris and white of the eye belong to the eyeball mesh
    b, g, r = [s[..., k].astype(int) for k in range(3)]
    ir = eye & ((b > r - 6) & (Va > 70) | (Sa < 70) & (Va > 95))
    ir = cv2.dilate(ir.astype("uint8"), np.ones((7, 7)))
    return w, ir


s1, s2 = z["s1"], z["s2"]
w1, ir1 = clean(s1, z["w1"], 1)
w2, ir2 = clean(s2, z["w2"], 2)
V1 = cv2.cvtColor(s1, cv2.COLOR_BGR2HSV)[..., 2]
V2 = cv2.cvtColor(s2, cv2.COLOR_BGR2HSV)[..., 2]
hairedge = cv2.dilate(
    ((V1 < 120) & (np.abs(th) > 0.665) & (y > 7.0) | (np.abs(th) > 0.72)).astype("uint8"), np.ones((9, 9))
)
sb = cv2.dilate(((V2 < 105) & (th > 0.72) & (x < 0.86) & (y > 6.75) & (zz > 0.2)).astype("uint8"), np.ones((25, 25)))
w1 = feather(
    np.clip(w1 * 3, 0, 1)
    * np.clip((0.80 - np.abs(th)) / 0.16, 0, 1)
    * np.where((nr[..., 1] < -0.45) & (y < 6.25), 0, 1)
    * (y > 5.88)
    * np.clip(((0.50 + 0.18 * ss(6.2, 6.75, y) + 0.3 * ss(6.95, 7.1, y)) - np.abs(th)) / 0.14, 0, 1)
    * (1 - hairedge),
    40,
)
w2 = feather(np.clip(w2 * 2.5, 0, 1) * (th > 0.3), 60) * (1 - cv2.GaussianBlur(sb.astype("f4"), (0, 0), 8)).clip(0, 1)


def fix(s, ir):
    return (
        cv2.inpaint(
            cv2.resize(s, None, fx=0.5, fy=0.5, interpolation=cv2.INTER_AREA),
            cv2.resize(ir, None, fx=0.5, fy=0.5, interpolation=cv2.INTER_NEAREST),
            5,
            cv2.INPAINT_TELEA,
        )
        .repeat(2, 0)
        .repeat(2, 1)
        * (ir > 0)[..., None]
        + s * (ir == 0)[..., None]
    )


s3, s4 = z["s3"], z["s4"]
w3, ir3 = clean(s3, z["w3"], 3)
w4, ir4 = clean(s4, z["w4"], 3)
hv = cv2.cvtColor(s3, cv2.COLOR_BGR2HSV)[..., 2]
strand = cv2.dilate(
    ((hv < 100) & (x < -0.60) & ((y < 7.12) | (y > 7.62) | (x < -0.70))).astype("uint8"), np.ones((13, 13))
)
w3 = feather(np.clip(w3 * 4, 0, 1) * (1 - strand) * (np.abs(x) < 0.70), 95)
w4 = feather(np.clip(w4 * 4, 0, 1) * (y > 5.93), 42) * ss(-0.62, -0.35, x)
s3 = fix(s3, ir3)
s1 = (
    cv2.inpaint(
        cv2.resize(s1, None, fx=0.5, fy=0.5, interpolation=cv2.INTER_AREA),
        cv2.resize(ir1, None, fx=0.5, fy=0.5, interpolation=cv2.INTER_NEAREST),
        5,
        cv2.INPAINT_TELEA,
    )
    .repeat(2, 0)
    .repeat(2, 1)
    * (ir1 > 0)[..., None]
    + s1 * (ir1 == 0)[..., None]
)
lg = lambda s: np.log(s.astype("f4") + 4)


def low(L, w, sig):
    k = 8
    l = cv2.resize(L * w[..., None], None, fx=1 / k, fy=1 / k, interpolation=cv2.INTER_AREA)
    ww = cv2.resize(w, None, fx=1 / k, fy=1 / k, interpolation=cv2.INTER_AREA)
    l = cv2.GaussianBlur(l, (0, 0), sig / k)
    ww = cv2.GaussianBlur(ww, (0, 0), sig / k)
    return cv2.resize(l / np.maximum(ww, 1e-6)[..., None], (S, S), interpolation=cv2.INTER_CUBIC), cv2.resize(
        ww, (S, S)
    )


L1, L2 = lg(s1), lg(s2)
ov = (w1 > 0.5) & (w2 > 0.5) & (y < 7.1)
off = (L1 - L2)[ov].mean(0)
print("tone offset", off, ov.sum())
L2 = L2 + off * np.array([1, 1, 1])
SK = lg(np.array([[[74, 112, 196]]], "uint8"))[0, 0]
# colour zones of a painted face, laid under the brushwork
zone = np.zeros((S, S, 3), "f4") + SK
blob = lambda cx, cy, rx, ry: np.exp(-(((np.abs(x) - cx) / rx) ** 2 + ((y - cy) / ry) ** 2)).astype("f4") * (zz > 0.3)
zone += blob(0.55, 6.85, 0.28, 0.22)[..., None] * np.array([-0.12, -0.12, -0.03], "f4")
zone += blob(0, 6.9, 0.16, 0.2)[..., None] * np.array([-0.08, -0.08, 0.02], "f4")
zone += blob(0, 7.75, 0.6, 0.25)[..., None] * np.array([-0.05, 0.05, 0.05], "f4")
zone += blob(0, 6.15, 0.6, 0.18)[..., None] * np.array([0.05, -0.04, -0.05], "f4")


def flat(L, w, keep):
    lo, _ = low(L, (w > 0.03) * w + 1e-7, 85)
    d = lo - zone
    q = d.mean(-1, keepdims=True)
    return L - lo + zone + (q + (d - q) * 0.55) * keep


L1f = flat(L1, w1, 0.62)
L2f = flat(L2, w2, 0.45)
T = 0
A = 0


def calm(L):
    # sunlit patches painted into the source fight the game's own sun: ease them back into the skin
    g = np.exp(L)
    yel = ss(0.62, 0.80, g[..., 1] / g[..., 2]) * ss(150, 205, g[..., 2])
    yel = cv2.GaussianBlur(yel.astype("f4"), (0, 0), 3)[..., None] * 0.72
    return L * (1 - yel) + (zone + 0.10) * yel


L3, L4 = lg(s3), lg(s4)
for q_, w_ in ((L3, w3), (L4, w4)):
    ov = (w1 > 0.6) & (w_ > 0.6)
    q_ += np.median((L1 - q_)[ov], 0)
L1f, L2f, L3f, L4f = calm(L1f), calm(L2f), calm(flat(L3, w3, 0.45)), calm(flat(L4, w4, 0.45))


def layerup(items):
    T = np.zeros((S, S, 3), "f4")
    A = np.zeros((S, S), "f4")
    for Lf, w in items:
        k = w * (1 - A)
        T += Lf * k[..., None]
        A += k
    return T, A


T, A = layerup(
    [
        (L3f, w3),
        (L4f, w4),
        (fl(L3f), fl(w3)),
        (L1f, w1),
        (fl(L4f), fl(w4)),
        (fl(L1f), fl(w1)),
        (L2f, w2),
        (fl(L2f), fl(w2)),
    ]
)
M = (ss(0.03, 0.12, x) * ss(7.13, 6.98, y) * (1 - ss(0.42, 0.34, x) * ss(6.60, 6.52, y) * ss(5.98, 6.08, y))).astype(
    "f4"
)
M = cv2.GaussianBlur(M, (0, 0), 7)
T = T * (1 - M[..., None]) + fl(T) * M[..., None]
A = A * (1 - M) + fl(A) * M
fill = zone.copy()
rng = np.random.default_rng(4)


def brush(sx, sy, k=1):
    return cv2.normalize(
        cv2.GaussianBlur(rng.standard_normal((S, S)).astype("f4"), (0, 0), sigmaX=sx, sigmaY=sy),
        None,
        -1,
        1,
        cv2.NORM_MINMAX,
    )


fill = fill + (brush(34, 16) * 0.07 + brush(60, 60) * 0.05)[..., None]
T = T + fill * (1 - A[..., None])
img = np.exp(T) - 4


def mul(mask, c):
    global img
    img = img * (1 - mask[..., None]) + img * np.array(c[::-1], "f4") * mask[..., None]


# neck under the jaw: plum shadow, painted
under = ss(0.25, -0.35, nr[..., 1]) * 0 + ss(-0.2, -0.75, nr[..., 1]) * (y > 5.6) * (y < 6.9) * (np.abs(x) < 0.8) * (
    zz < 1.25
) * (zz > 0.25)
mul(cv2.GaussianBlur((under * 0.8).astype("f4"), (0, 0), 14), (0.55, 0.42, 0.46))
lip = ss(0.034, 0.012, np.abs(y - 6.320 - 0.075 * np.abs(x))) * ss(0.41, 0.31, np.abs(x)) * (zz > 0.8)
mul(lip.astype("f4") * 0.85, (0.30, 0.16, 0.18))
g_ = img @ np.array([0.15, 0.5, 0.35], "f4")
img = img * 0.84 + g_[..., None] * np.array([1.0, 1.0, 1.03], "f4") * 0.16
img = 255 * (np.clip(img, 0, 255) / 255) ** 1.12 * 0.90
np.save("face_rgb.npy", np.clip(img, 0, 255).astype("uint8"))
cv2.imwrite("face.png", np.clip(img, 0, 255).astype("uint8"))
cv2.imwrite("p.jpg", cv2.resize(np.clip(img, 0, 255).astype("uint8"), (1100, 1100), interpolation=cv2.INTER_AREA))
