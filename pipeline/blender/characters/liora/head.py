from mh import *
from rast import *
from fit import cam, tris
from scipy.spatial.transform import Rotation as R

v, vt, f, ft, fg = load_obj()
b0 = np.load("b0.npy")
z = np.load("fitB.npz")
V = z["v"].copy()
c1, c2, foc, D = z["c1"], z["c2"], float(z["foc"]), float(z["D"])
ss = lambda a, b_, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b_ - a), 0, 1))
body = np.unique([i for q, g in zip(f, fg) if g == "body" for i in q])
# --- ears: grown and set back to match the profile
ear = set()
seed = [i for i in range(12000, 12368)]
earL = np.array([i for i in seed if b0[i, 0] > 0.6])
mir = np.load("mir.npy")
earR = mir[earL]
F = tris([q for q, g in zip(f, fg) if g == "body"])


def earwarp(V):
    E = V[earL]
    base = np.array([E[:, 0].min(), E[:, 1].mean(), E[:, 2].max()])
    for s, ids in ((1, earL), (-1, earR)):
        P = V[ids] * [s, 1, 1]
        # distance from attachment, by depth outward/back
        q = P - base
        out = q * [1.25, 1.30, 1.45]
        P2 = base + out + np.array([0.0, -0.03, 0.05])
        V[ids] = P2 * [s, 1, 1]
    return V


V = earwarp(V)
# --- cranium fuller under the hair
y = V[:, 1]
zc = 0.25
k = ss(6.75, 7.25, y) * (1 - ss(0.9, 1.25, V[:, 2]))
V[:, 0] *= 1 + 0.10 * k
bk = ss(6.2, 6.8, y) * (1 - ss(-0.2, 0.7, V[:, 2]))
V[:, 2] -= 0.18 * bk
# --- longer, stronger neck: lift head
lift = 0.42
t = ss(4.9, 6.0, b0[:, 1])
headish = np.abs(b0[:, 0]) < 1.6
V[:, 1] += lift * np.where(headish, t, 0)
nk = ss(5.0, 5.5, b0[:, 1]) * (1 - ss(5.75, 6.15, b0[:, 1] + 0.35 * (b0[:, 2] < 0.5))) * (np.abs(b0[:, 0]) < 1.0)
V[:, 0] *= 1 + 0.16 * nk
np.savez("head1.npz", v=V, lift=lift)
from ov import render
import ov
from PIL import Image

if __name__ == "__main__":
    U = V.copy()
    U[:, 1] -= lift
    row = []
    for i, c in ((1, c1), (2, c2)):
        im = Image.open(f"ref{i}.png").convert("RGB")
        g, m = render(U, c, foc, D, *im.size)
        A = np.array(im)
        r_ = np.repeat(g[:, :, None], 3, 2)
        bl = A.copy()
        bl[m] = (A[m] * 0.5 + r_[m] * 0.5).astype("uint8")
        row.append(np.concatenate([A, r_, bl], 1)[:540, :1485])
    Image.fromarray(np.concatenate(row)).save("ov.png")
