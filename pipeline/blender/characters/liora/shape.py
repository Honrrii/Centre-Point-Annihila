# final body shape: V (decimetres, y up, z front) + uv source positions for the head
from mh import *
from rast import *

v, vt, f, ft, fg = load_obj()
b0 = np.load("b0.npy")
h = np.load("head1.npz")
V0 = h["v"]
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
M = "macrodetails/"
d = 0.8 * target(M + "proportions/female-young-averagemuscle-averageweight-idealproportions")
d += 0.45 * (
    target(M + "universal-female-young-maxmuscle-averageweight")
    - target(M + "universal-female-young-averagemuscle-averageweight")
)
d += 0.25 * (
    target(M + "universal-female-young-averagemuscle-minweight")
    - target(M + "universal-female-young-averagemuscle-averageweight")
)
d += 0.5 * target("torso/measure-waist-circ-decr") + 0.35 * target("torso/measure-shoulder-dist-incr")
d += 0.6 * (target("legs/upperlegs-height-incr") + target("legs/lowerlegs-height-incr"))
k = ss(4.7, 5.5, b0[:, 1]) * (np.abs(b0[:, 0]) < 1.6)
nb = np.where((np.abs(b0[:, 1] - 5.3) < 0.25) & (np.abs(b0[:, 0]) < 0.7))[0]
rig = d[nb].mean(0)
rig[0] = 0
d = d * (1 - k[:, None]) + rig * k[:, None]
V = V0 + d
# taper the lower face, painted likeness has a narrower jaw
y = V0[:, 1]
j = ss(7.0, 6.35, y) * ss(5.6, 6.0, y) * (np.abs(V0[:, 0]) < 1.1) * ss(0.1, 0.7, V0[:, 2])
# jaw outline taken from the frontal face segment: full width per height
hy = [5.75, 5.89, 5.98, 6.08, 6.17, 6.24, 6.33, 6.45, 6.55, 6.65, 6.8]
hw = [0.30, 0.38, 0.54, 0.77, 0.99, 1.17, 1.25, 1.37, 1.46, 1.55, 1.75]
cw = [0.86, 0.92, 1.0, 1.38, 1.52, 1.6, 1.63, 1.65, 1.66, 1.70, 1.75]
tg = np.interp(y, hy, np.array(hw)) / 2
cu = np.interp(y, hy, np.array(cw)) / 2
fr = np.clip(np.abs(V0[:, 0]) / cu, 0, 1.15)
cut = 0.82 * (1 - tg / cu) * ss(5.55, 5.85, y) * (np.abs(V0[:, 0]) < 1.1) * ss(0.25, 0.85, V0[:, 2])
V[:, 0] *= 1 - cut * ss(0.10, 0.95, fr) ** 1.0
# a steady, set brow
V += 0.12 * (fu("browDownLeft") + fu("browDownRight")) - 0.5 * fu("browInnerUp")
# hands a touch larger, as stylised heroes have
np.savez("shape.npz", V=V, V0=V0, b0=b0)
if __name__ == "__main__":
    for g in [
        "ground",
        "pelvis",
        "spine-4",
        "spine-3",
        "spine-2",
        "spine-1",
        "neck",
        "head",
        "head-2",
        "l-clavicle",
        "l-shoulder",
        "l-elbow",
        "l-hand",
        "l-upper-leg",
        "l-knee",
        "l-ankle",
        "l-foot-1",
        "l-eye",
    ]:
        i = np.unique([i for q, x in zip(f, fg) if x == "joint-" + g for i in q])
        print(g, V[i].mean(0).round(2))
    B = np.array([g == "body" for g in fg])
    cy = np.array([b0[q].mean(0) for q in f])
    print(
        "head quads",
        (B & (cy[:, 1] > 4.9) & (abs(cy[:, 0]) < 1.2)).sum(),
        "hands",
        (B & (abs(cy[:, 0]) > 4.3)).sum(),
        "body",
        B.sum(),
    )
    i = np.unique([i for q, x in zip(f, fg) if x == "body" for i in q])
    print(V[i].min(0), V[i].max(0))
    T = np.unique([i for q, x in zip(f, fg) if x == "helper-tights" for i in q])
    t = V[T]
    for yy in np.arange(-8, 6.2, 0.5):
        s = t[(abs(t[:, 1] - yy) < 0.2) & (t[:, 0] >= 0)]
        if len(s):
            print(
                round(yy, 1),
                "x",
                s[:, 0].min().round(2),
                s[:, 0].max().round(2),
                "z",
                s[:, 2].min().round(2),
                s[:, 2].max().round(2),
                len(s),
            )
