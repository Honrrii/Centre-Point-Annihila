import fit
from fit import *

keep = np.array(
    [
        k
        for k, (a, c, l) in enumerate(pairs)
        if not a.startswith("ears/")
        and not any(
            s in a
            for s in (
                "eye-push",
                "septum",
                "head-diamond",
                "head-square",
                "head-rect",
                "chin-triangle",
                "jaw-drop",
                "nose-greek",
                "upperlip-width",
                "lowerlip-width",
            )
        )
    ]
)
view1b = [t for t in view1 if t[0] != 297] + [(297, 276, 256, 0.7)]
view2b = [t for t in view2 if t[0] < 11900 and t[0] != 227] + [(227, 122, 226, 1.0), (220, 124, 232, 0.6)]
con1b = con1 + [(214, 350, -1, 0), (332, 350, 1, 0)]
con2b = [(206, 398, -1, 0), (207, 425, -1, 0), (326, 360, 1, 0), (329, 395, 1, -0.1)]
fs2 = np.array(
    [
        k
        for k, i in enumerate(idx)
        if 5.3 < b[i, 1] < 7.2 and not (abs(b[i, 0]) > 0.62 and b[i, 2] < 0.6 and b[i, 1] > 6)
    ]
)
# RBF centres: symmetric
ids = [
    6850,
    6812,
    11466,
    11478,
    7186,
    7053,
    297,
    136,
    343,
    455,
    474,
    496,
    724,
    733,
    5171,
    227,
    11762,
    7457,
    7594,
    11800,
    7466,
    7596,
    11761,
    7541,
    7470,
]
cen = b[ids]
SG = 0.33


def ker(P):
    return np.exp(-((P[:, None] - cen[None]) ** 2).sum(2) / (2 * SG**2)), np.exp(
        -((P[:, None] - (cen * [-1, 1, 1])[None]) ** 2).sum(2) / (2 * SG**2)
    )


K1, K2 = ker(b[idx])
nc = len(ids)
mid = np.abs(cen[:, 0]) < 0.02
nk = len(keep)


def build(x, full=False):
    w = np.zeros(N)
    w[keep] = x[:nk]
    a = x[nk : nk + 3 * nc].reshape(nc, 3).copy()
    a[mid, 0] = 0
    if full:
        P = shape(w)
        k1, k2 = ker(b)
    else:
        P = shape(w, idx)
        k1, k2 = K1, K2
    k2 = k2.copy()
    k2[:, mid] = 0
    return P + k1 @ a + k2 @ (a * [-1, 1, 1]), w, a


def cams(x):
    c = x[nk + 3 * nc :]
    return c[:5], c[5:10], np.exp(c[10]) * 1000, np.exp(c[11]) * 10


def contour(a3, con, wt=1.3, win=9):
    o = []
    for x_, y_, nx, ny in con:
        l = np.hypot(nx, ny)
        nx /= l
        ny /= l
        d = (a3 - [x_, y_]) @ [nx, ny]
        tn = (a3 - [x_, y_]) @ [-ny, nx]
        m = np.abs(tn) < win
        o.append(wt * (d[m].max() if m.any() else -10))
    return o


def res(x):
    P, w, a = build(x)
    c1, c2, foc, D = cams(x)
    o = []
    for vw, c in ((view1b, c1), (view2b, c2)):
        q, _ = cam(P[[pos[t[0]] for t in vw]], c, foc, D)
        t = np.array(vw)
        o.append(((q - t[:, 1:3]) * t[:, 3:4]).ravel())
    p1, _ = cam(P[fs2], c1, foc, D)
    p2, _ = cam(P[fs2], c2, foc, D)
    o.append(contour(p1, con1b))
    o.append(contour(p2, con2b, 1.0))
    o.append(x[:nk] * 5)
    o.append(np.maximum(np.abs(x[:nk]) - 1, 0) * 10)
    o.append(a.ravel() * 9)
    o.append([np.log(D / 60) * 3, (c2[0] + 1.36) * 60])
    return np.concatenate(o)


if __name__ == "__main__":
    s0 = np.load("fit_1.4.npz")["x"]
    x0 = np.r_[s0[:N][keep] * 0.3, np.zeros(3 * nc), s0[N:]]
    s = least_squares(
        res,
        x0,
        x_scale=np.r_[np.ones(nk) * 0.3, np.ones(3 * nc) * 0.1, np.ones(12) * 0.1],
        max_nfev=25,
        loss="soft_l1",
        f_scale=6,
    )
    x = s.x
    V, w, a = build(x, True)
    c1, c2, foc, D = cams(x)
    print(s.cost, s.nfev, c1.round(3), c2.round(3), foc, D, "max rbf", np.abs(a).max())
    np.savez("fitB.npz", v=V, c1=c1, c2=c2, foc=foc, D=D, w=w)
    from ov import render
    from PIL import Image

    row = []
    for i, c in ((1, c1), (2, c2)):
        im = Image.open(f"ref{i}.png").convert("RGB")
        g, m = render(V, c, foc, D, *im.size)
        A = np.array(im)
        r_ = np.repeat(g[:, :, None], 3, 2)
        bl = A.copy()
        bl[m] = (A[m] * 0.5 + r_[m] * 0.5).astype("uint8")
        row.append(np.concatenate([A, r_, bl], 1)[:540, :1485])
    Image.fromarray(np.concatenate(row)).save("ov.png")
