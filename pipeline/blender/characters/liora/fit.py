from mh import *
from rast import *
from scipy.optimize import least_squares
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation as R

v, vt, f, ft, fg = load_obj()
b = np.load("b0.npy")
bi = np.unique([i for q, g in zip(f, fg) if g == "body" for i in q])
T = cKDTree(b[bi])
mir = np.arange(len(b))
mir[bi] = bi[T.query(b[bi] * [-1, 1, 1])[1]]
np.save("mir.npy", mir)
# paired parameter list (positive, negative)
pairs = []


def p(d, n, a, c, lr=False):
    pairs.append((d + "/" + n + "-" + a, d + "/" + n + "-" + c, lr))


S = "incr", "decr"
for n in ["head-age", "head-fat", "head-scale-depth", "head-scale-horiz", "head-scale-vert"]:
    p("head", n, *S)
for n in [
    "head-diamond",
    "head-oval",
    "head-round",
    "head-rectangular",
    "head-square",
    "head-triangular",
    "head-invertedtriangular",
]:
    pairs.append(("head/" + n, None, False))
for n in ["chin-bones", "chin-height", "chin-jaw-drop", "chin-prognathism", "chin-prominent", "chin-width"]:
    p("chin", n, *S)
pairs.append(("chin/chin-triangle", None, False))
for n in ["forehead-nubian", "forehead-scale-vert", "forehead-temple"]:
    p("forehead", n, *S)
p("forehead", "forehead-trans", "forward", "backward")
for n in ["cheek-bones", "cheek-inner", "cheek-volume"]:
    p("cheek", "l-" + n, *S, True)
p("cheek", "l-cheek-trans", "up", "down", True)
for n in ["eye-scale", "eye-height1", "eye-height2", "eye-height3"]:
    p("eyes", "l-" + n, *S, True)
for n in ["eye-corner1", "eye-corner2", "eye-trans"]:
    p("eyes", "l-" + n, "up", "down", True)
p("eyes", "l-eye-trans", "in", "out", True)
p("eyes", "l-eye-push1", "in", "out", True)
p("eyes", "l-eye-push2", "in", "out", True)
for n in [
    "nose-flaring",
    "nose-greek",
    "nose-hump",
    "nose-nostrils-width",
    "nose-point-width",
    "nose-scale-depth",
    "nose-scale-horiz",
    "nose-scale-vert",
    "nose-septumangle",
    "nose-volume",
    "nose-width1",
    "nose-width2",
    "nose-width3",
]:
    p("nose", n, *S)
for n in ["nose-base", "nose-point", "nose-trans"]:
    p("nose", n, "up", "down")
p("nose", "nose-curve", "convex", "concave")
p("nose", "nose-trans", "forward", "backward")
for n in [
    "mouth-cupidsbow",
    "mouth-lowerlip-height",
    "mouth-lowerlip-volume",
    "mouth-upperlip-height",
    "mouth-upperlip-volume",
    "mouth-scale-horiz",
    "mouth-scale-vert",
    "mouth-scale-depth",
    "mouth-lowerlip-width",
    "mouth-upperlip-width",
]:
    p("mouth", n, *S)
for n in ["mouth-angles", "mouth-trans", "mouth-lowerlip-middle", "mouth-upperlip-middle"]:
    p("mouth", n, "up", "down")
p("mouth", "mouth-trans", "forward", "backward")
for n in ["ear-scale", "ear-scale-vert", "ear-scale-depth", "ear-lobe", "ear-wing"]:
    p("ears", "l-" + n, *S, True)
p("ears", "l-ear-trans", "up", "down", True)
p("ears", "l-ear-trans", "forward", "backward", True)
p("ears", "l-ear-rot", "forward", "backward", True)
for n in ["neck-scale-depth", "neck-scale-horiz", "neck-scale-vert"]:
    p("neck", n, *S)
p("neck", "neck-trans", "forward", "backward")
p("eyebrows", "eyebrows-trans", "up", "down")
p("eyebrows", "eyebrows-angle", "up", "down")
p("eyebrows", "eyebrows-trans", "forward", "backward")


def tg(n, lr):
    if n is None:
        return None
    d = target(n)
    if lr:
        d = d + target(n.replace("/l-", "/r-"))
    return d


Pp = []
Pn = []
for a, c, lr in pairs:
    x = tg(a, lr)
    Pp.append(x)
    Pn.append(tg(c, lr) if c else -x)
Pp = np.array(Pp)
Pn = np.array(Pn)
N = len(pairs)
print(N, "params")


def shape(w, idx=None):
    A = Pp if idx is None else Ppi
    B = Pn if idx is None else Pni
    b_ = b if idx is None else b[idx]
    return b_ + np.tensordot(np.maximum(w, 0), A, 1) + np.tensordot(np.maximum(-w, 0), B, 1)


L = dict(eyein=6850, eyeout=6812, eyeup=11466, eyelo=11478, mc=7186, alar=7053)
r = lambda i: mir[i]
view1 = [
    (L["eyein"], 296, 219, 2),
    (L["eyeout"], 341, 209, 2),
    (L["eyeup"], 317, 199.5, 2),
    (L["eyelo"], 318, 219, 2),
    (r(L["eyein"]), 251, 220, 2),
    (r(L["eyeout"]), 203, 214, 2),
    (r(L["eyeup"]), 226, 203, 2),
    (r(L["eyelo"]), 226, 222, 2),
    (L["mc"], 315, 297, 2),
    (r(L["mc"]), 242, 304, 2),
    (455, 274, 292, 2),
    (474, 275, 302, 2),
    (492, 276, 315, 2),
    (343, 275, 281, 1.5),
    (297, 274, 256, 1),
    (L["alar"], 297, 266, 1.5),
    (r(L["alar"]), 255, 268, 1.5),
]
view2 = [
    (297, 104, 304, 2),
    (136, 127, 251, 1.5),
    (343, 124, 319, 1.5),
    (455, 123, 331, 1.5),
    (474, 130, 341, 1.5),
    (496, 128, 350, 1.5),
    (724, 134, 362, 1.5),
    (733, 136, 375, 1.5),
    (5171, 150, 393, 1),
    (227, 119, 226, 0.7),
    (L["mc"], 159, 335, 1.5),
    (L["alar"], 139, 300, 1.5),
    (L["eyeout"], 175, 245, 1.2),
    (12012, 301, 231, 1),
    (12048, 318, 252, 2),
    (12005, 275, 300, 1),
    (12360, 240, 262, 0),
]
con1 = [
    (192, 250, -1, 0),
    (199, 296, -0.93, 0.3),
    (210, 325, -0.75, 0.66),
    (235, 343, -0.5, 0.86),
    (256, 353, -0.3, 0.95),
    (277, 357, 0, 1),
    (300, 352, 0.35, 0.93),
    (320, 342, 0.55, 0.83),
    (340, 326, 0.72, 0.7),
    (352, 308, 0.87, 0.5),
    (362, 280, 0.95, 0.25),
    (365, 245, 1, 0),
    (361, 205, 1, -0.1),
]
idx = bi[(b[bi, 1] > 5.2)]
pos = {i: k for k, i in enumerate(idx)}
Ppi = Pp[:, idx]
Pni = Pn[:, idx]
fsub = np.array([k for k, i in enumerate(idx) if 5.75 < b[i, 1] < 7.2 and b[i, 2] > 0.45 and not (abs(b[i, 0]) > 0.62)])
YAW = float(os.environ.get("YAW", "1.4"))
C = np.array([0, 6.4, 0.6])


def cam(P, c, foc, D):
    q = (P - C) @ R.from_euler("yxz", c[:3]).as_matrix().T
    z = D - q[:, 2]
    s = foc / z
    return np.stack([c[3] * 10 + q[:, 0] * s, c[4] * 10 - q[:, 1] * s], 1), z


def unpack(x):
    return x[:N], x[N : N + 5], x[N + 5 : N + 10], np.exp(x[N + 10]) * 1000, np.exp(x[N + 11]) * 10


def res(x, full=False):
    w, c1, c2, foc, D = unpack(x)
    P = shape(w, idx)
    o = []
    a, _ = cam(P[[pos[t[0]] for t in view1]], c1, foc, D)
    t = np.array(view1)
    o.append(((a - t[:, 1:3]) * t[:, 3:4]).ravel())
    a2, _ = cam(P[[pos[t[0]] for t in view2]], c2, foc, D)
    t2 = np.array(view2)
    o.append(((a2 - t2[:, 1:3]) * t2[:, 3:4]).ravel())
    a3, _ = cam(P[fsub], c1, foc, D)
    for x_, y_, nx, ny in con1:
        l = np.hypot(nx, ny)
        nx /= l
        ny /= l
        d = (a3 - [x_, y_]) @ [nx, ny]
        tn = (a3 - [x_, y_]) @ [-ny, nx]
        m = np.abs(tn) < 9
        dd = d[m] if m.any() else np.array([-10.0])
        k = dd.max()
        o.append([1.3 * (k + np.log(np.exp((dd - k) * 1.0).sum()) * 0.0)])
    if full:
        return a, a2
    o.append(w * 2.2)
    o.append(np.maximum(np.abs(w) - 1, 0) * 8)
    o.append([(np.log(D / 60)) * 3, (c2[0] + YAW) * 60])
    return np.concatenate(o)


x0 = np.zeros(N + 12)
x0[N + 3] = 27.7
x0[N + 4] = 26
x0[N + 5] = -np.pi / 2
x0[N + 8] = 22
x0[N + 9] = 28
x0[N + 11] = np.log(6.0)
x0[N + 10] = np.log(60 * 115 / 1000)
if __name__ == "__main__":
    s = least_squares(
        res, x0, x_scale=np.r_[np.ones(N) * 0.3, np.ones(12) * 0.1], max_nfev=60, loss="soft_l1", f_scale=6
    )
    w, c1, c2, foc, D = unpack(s.x)
    print("cost", s.cost, s.nfev, c1.round(3), c2.round(3), foc, D)
    for (a, c, l), k in zip(pairs, w):
        if abs(k) > 0.25:
            print(a, round(k, 2), end="; ")
    a, a2 = res(s.x, True)
    print()
    print((a - np.array(view1)[:, 1:3]).round(1).tolist())
    print((a2 - np.array(view2)[:, 1:3]).round(1).tolist())
    np.savez("fit_%s.npz" % os.environ.get("YAW", "1.4") + "", x=s.x, v=shape(w))
