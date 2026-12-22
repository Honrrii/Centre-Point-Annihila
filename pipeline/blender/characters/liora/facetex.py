from mh import *
from rast import *
import fit, fit2, cv2
from fit import cam, tris
from scipy.interpolate import RBFInterpolator
from scipy.spatial.transform import Rotation as Ro

S = 2048
v, vt, f, ft, fg = load_obj()
z = np.load("fitB.npz")
h = np.load("head1.npz")
V = h["v"]
lift = float(h["lift"])
c1, c2, foc, D = z["c1"], z["c2"], float(z["foc"]), float(z["D"])
F = tris([q for q, g in zip(f, fg) if g == "body"])
n = vnormals(V, F)
ZC = 0.25
Y0, Y1 = 4.7, 8.5


def huv(P):
    return np.stack([0.5 + np.arctan2(P[..., 0], P[..., 2] - ZC) / (2 * np.pi), (P[..., 1] - Y0) / (Y1 - Y0)], -1)


if __name__ == "__main__":
    sel = (V[F][:, :, 1] > 4.6).all(1) & (np.abs(V[F][:, :, 0]) < 1.7).all(1)
    # leave out mouth cavity / nostril interior: faces pointing away from outside are drawn first (depth = radius)
    Fh = F[sel]
    uv = huv(V[Fh])
    w = uv[:, :, 0].max(1) - uv[:, :, 0].min(1) > 0.5
    u = uv[:, :, 0]
    u[w] = np.where(u[w] < 0.5, u[w] + 1, u[w])
    uv[:, :, 0] = u
    rad = np.hypot(V[Fh][:, :, 0], V[Fh][:, :, 2] - ZC)
    A = np.concatenate([V[Fh], n[Fh]], 2)
    P = np.concatenate([uv * [S, -S] + [0, S], rad[:, :, None]], 2).reshape(-1, 3)
    idx = np.arange(len(P)).reshape(-1, 3)
    P2 = P - [S, 0, 0]
    Z, o, ID = raster(np.r_[P, P2], np.r_[idx, idx + len(P)], np.r_[A, A], S, S)
    pos = o[:, :, :3]
    nr = o[:, :, 3:]
    nr /= np.maximum(np.linalg.norm(nr, axis=2, keepdims=True), 1e-9)
    m = ID >= 0
    np.savez("headmap.npz", pos=pos.astype("f4"), nr=nr.astype("f4"), m=m)

    def poly(shape, pts, er=5):
        k = np.zeros(shape, "uint8")
        cv2.fillPoly(k, [np.array(pts)], 255)
        k = cv2.erode(k, np.ones((er, er), "uint8"))
        return cv2.GaussianBlur(k, (0, 0), 2.2).astype("f4") / 255

    U = pos.reshape(-1, 3) - [0, lift, 0]
    VU = V - [0, lift, 0]
    out = {}
    skin = {
        1: [
            (318, 122),
            (335, 135),
            (347, 155),
            (358, 180),
            (364, 215),
            (364, 250),
            (358, 290),
            (345, 322),
            (336, 335),
            (331, 380),
            (330, 432),
            (215, 432),
            (215, 340),
            (206, 318),
            (198, 295),
            (194, 262),
            (206, 254),
            (216, 256),
            (203, 232),
            (204, 214),
            (207, 196),
            (222, 183),
            (260, 158),
        ],
        2: [
            (150, 170),
            (165, 180),
            (180, 190),
            (200, 208),
            (215, 226),
            (229, 243),
            (234, 262),
            (241, 284),
            (252, 286),
            (254, 264),
            (264, 259),
            (270, 245),
            (285, 232),
            (305, 231),
            (319, 250),
            (313, 272),
            (303, 283),
            (312, 300),
            (324, 320),
            (326, 345),
            (328, 385),
            (345, 432),
            (208, 440),
            (208, 400),
            (200, 391),
            (150, 393),
            (138, 380),
            (135, 368),
            (134, 362),
            (128, 352),
            (131, 343),
            (122, 330),
            (124, 318),
            (105, 306),
            (106, 298),
            (127, 262),
            (127, 240),
            (121, 225),
            (124, 205),
            (135, 185),
        ],
    }
    from scipy.optimize import least_squares

    Lm = fit.L
    r = lambda i: int(fit.mir[i])
    v5 = [
        (Lm["eyein"], 369, 157, 2),
        (r(Lm["eyein"]), 241, 157, 2),
        (Lm["eyeout"], 483, 126, 1.2),
        (r(Lm["eyeout"]), 84, 124, 1.2),
        (Lm["eyeup"], 427, 99, 2),
        (r(Lm["eyeup"]), 150, 98, 2),
        (Lm["eyelo"], 425, 163, 2),
        (r(Lm["eyelo"]), 150, 166, 2),
        (136, 313, 150, 1.0),
    ]
    v6 = [
        (Lm["mc"], 377, 144, 2),
        (r(Lm["mc"]), 167, 172, 2),
        (455, 300, 141, 2),
        (474, 291, 170, 2),
        (492, 285, 214, 2),
        (343, 301, 99, 2),
        (Lm["alar"], 357, 46, 1.5),
        (r(Lm["alar"]), 218, 62, 1.5),
        (733, 285, 280, 1.0),
    ]

    def solve(lm, x0, dst):
        t = np.array(lm)
        Q = z["v"][t[:, 0].astype(int)]

        def e(x):
            q, _ = cam(Q, x[:5], foc, np.exp(x[5]))
            return np.r_[((q - t[:, 1:3]) * t[:, 3:4]).ravel(), (x[5] - np.log(dst)) * 20]

        o = least_squares(e, x0, x_scale=[0.1, 0.1, 0.1, 1, 1, 0.1])
        print("cam", o.x.round(3), "rms", np.sqrt((o.fun**2).mean()))
        return o.x[:5], float(np.exp(o.x[5]))

    c5, D5 = solve(v5, [-0.15, 0, 0, 30, 35, np.log(22)], 22)
    c6, D6 = solve(v6, [0.4, 0, 0, 29, 10, np.log(21)], 21)
    skin[5] = [
        (200, 5),
        (480, 5),
        (492, 40),
        (497, 80),
        (492, 95),
        (503, 112),
        (488, 160),
        (497, 190),
        (500, 272),
        (128, 274),
        (112, 246),
        (76, 190),
        (64, 160),
        (52, 130),
        (72, 100),
        (100, 62),
        (170, 30),
    ]
    skin[6] = [
        (60, 0),
        (420, 2),
        (428, 40),
        (415, 100),
        (395, 170),
        (365, 240),
        (348, 295),
        (325, 318),
        (270, 328),
        (200, 308),
        (100, 252),
        (10, 192),
        (5, 100),
    ]
    for i, c, lm, D in ((1, c1, fit2.view1b, D), (2, c2, fit2.view2b, D), (5, c5, v5, D5), (6, c6, v6, D6)):
        im = cv2.imread(f"ref{i}.png")[:, :, :3]
        K = 4 if i < 3 else 3
        big = cv2.resize(im, None, fx=K, fy=K, interpolation=cv2.INTER_LANCZOS4)
        bl = cv2.GaussianBlur(big, (0, 0), 2.5)
        big = cv2.addWeighted(big, 1.6, bl, -0.6, 0)
        q, dz = cam(U, c, foc, D)
        l = np.array([t for t in lm if t[3] > 0.9 or i > 2])
        src, _ = cam(z["v"][l[:, 0].astype(int)], c, foc, D)
        res = l[:, 1:3] - src
        rb = RBFInterpolator(
            np.r_[
                src,
                (
                    [[60, 60], [430, 60], [60, 430], [430, 430], [270, 120], [280, 430]]
                    if i < 3
                    else [[-60, -60], [600, -60], [-60, 420], [600, 420], [250, -80], [250, 440]]
                ),
            ],
            np.r_[res, np.zeros((6, 2))],
            kernel="thin_plate_spline",
            smoothing=3,
        )
        gy, gx = np.mgrid[0:600:8, 0:520:8]
        G = rb(np.stack([gx.ravel(), gy.ravel()], 1).astype(float)).reshape(gx.shape + (2,)).astype("f4")
        d = cv2.remap(
            G,
            (q[:, 0] / 8).astype("f4").reshape(S, S),
            (q[:, 1] / 8).astype("f4").reshape(S, S),
            cv2.INTER_LINEAR,
            borderMode=cv2.BORDER_REPLICATE,
        ).reshape(-1, 2)
        qq = q + d
        smp = cv2.remap(
            big,
            ((qq[:, 0] + 0.5) * K - 0.5).astype("f4").reshape(S, S),
            ((qq[:, 1] + 0.5) * K - 0.5).astype("f4").reshape(S, S),
            cv2.INTER_CUBIC,
            borderMode=cv2.BORDER_REPLICATE,
        )
        mk = cv2.remap(
            poly(im.shape[:2], skin[i]),
            qq[:, 0].astype("f4").reshape(S, S),
            qq[:, 1].astype("f4").reshape(S, S),
            cv2.INTER_LINEAR,
        )
        # visibility
        pv, zv = cam(VU, c, foc, D)
        Zb, _, _ = raster(np.c_[pv * 2, -zv], Fh, np.zeros((len(Fh), 3, 1)), 1080, 1200)
        zi = cv2.remap(
            Zb.astype("f4"),
            (q[:, 0] * 2 - 0.5).astype("f4").reshape(S, S),
            (q[:, 1] * 2 - 0.5).astype("f4").reshape(S, S),
            cv2.INTER_NEAREST,
        )
        vis = -dz.reshape(S, S) > zi - 0.05
        Rm = Ro.from_euler("yxz", c[:3]).as_matrix()
        face = (nr.reshape(-1, 3) @ Rm.T)[:, 2].reshape(S, S)
        w = mk * vis * np.clip((face - 0.12) / 0.5, 0, 1) ** 1.5 * m
        out[i] = (smp, w.astype("f4"))
        cv2.imwrite(f"proj{i}.png", (smp * (w[:, :, None] > 0.02)))
    np.savez(
        "proj.npz",
        s3=out[5][0],
        w3=out[5][1],
        s4=out[6][0],
        w4=out[6][1],
        s1=out[1][0],
        w1=out[1][1],
        s2=out[2][0],
        w2=out[2][1],
    )
    cv2.imwrite(
        "p12.jpg",
        cv2.resize(
            np.concatenate([cv2.imread("proj5.png"), cv2.imread("proj6.png")], 1),
            (1600, 800),
            interpolation=cv2.INTER_AREA,
        ),
    )
