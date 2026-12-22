import fit
from fit import *
from PIL import Image

F = tris([q for q, g in zip(f, fg) if g in ("body", "helper-l-eye", "helper-r-eye")])


def render(V, c, foc, D, W, H, cols=None):
    n = vnormals(V, F)
    p2, z = cam(V, c, foc, D)
    Rm = R.from_euler("yxz", c[:3]).as_matrix()
    l = (n @ Rm.T) @ (np.array([0.4, 0.5, 0.76]))
    A = (0.15 + 0.85 * l.clip(0, 1))[F][:, :, None]
    keep = (V[F][:, :, 1] > 5).all(1)
    Z, o, ID = raster(np.c_[p2, -z], F[keep], A[keep], W, H)
    return (o[:, :, 0] * 255).astype("uint8"), ID >= 0


if __name__ == "__main__":
    s = np.load(sys.argv[1])
    w, c1, c2, foc, D = unpack(s["x"])
    V = s["v"]
    row = []
    for i, c in ((1, c1), (2, c2)):
        im = Image.open(f"ref{i}.png").convert("RGB")
        g, m = render(V, c, foc, D, *im.size)
        a = np.array(im)
        r = np.repeat(g[:, :, None], 3, 2)
        bl = a.copy()
        bl[m] = (a[m] * 0.5 + r[m] * 0.5).astype("uint8")
        row.append(np.concatenate([a, r, bl], 1)[:540, :1485])
    W_ = max(x.shape[1] for x in row)
    row = [np.pad(x, ((0, 0), (0, W_ - x.shape[1]), (0, 0))) for x in row]
    Image.fromarray(np.concatenate(row)).save(sys.argv[2])
