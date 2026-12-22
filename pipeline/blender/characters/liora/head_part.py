# ================= HEAD: skin, lips, eyes, lashes ================= (runs inside geo.py)
from face import LIP_LOW, LIP_TOP, MOUTH, UPPER_LID

KN = float(z["scale"])  # canonical paint coordinates -> her head frame
to_head = lambda P: np.asarray(P, float) * [KN, KN, KN] + [0, 7.24 * (1 - KN), 0]
cn = lambda q: N0[q].mean(0)


def visible(c):
    if c[1] < 5.05 or abs(c[0]) > 1.08:
        return False
    if abs(c[0]) < 0.36 and 6.36 < c[1] < 6.72 and 0.4 < c[2] < 1.17:
        return False  # inside of the mouth
    return not ((c[1] > 7.90 and c[2] < 1.08) or (c[1] > 7.48 and c[2] < 0.28))  # scalp under the hair


ids, F = sub(G["body"], N0, visible)
P = V[ids].copy()
base = huv(N0)[ids]
q_ = N0[ids]
# the lips meet: draw the inner edges together
gap = MOUTH(np.abs(q_[:, 0])) - q_[:, 1]
near_ = (np.abs(q_[:, 0]) < 0.30) & (q_[:, 2] > 1.05)
P[:, 1] += KN * np.where(near_ & (gap > -0.004) & (gap < 0.10), 0.016 * (1 - ss(0.0, 0.10, gap)), 0)
P[:, 1] -= KN * np.where(near_ & (gap <= -0.004) & (gap > -0.06), 0.010 * (1 - ss(0.0, 0.06, -gap)), 0)
H = add("head", "head", P, F, WM[ids], 9, [corner_uv(base, q).tolist() for q in F], organic=1.0)
H["src"] = ids
# dark of the mouth, so the line between the lips never shows daylight
xs = np.array([-0.27, -0.14, 0, 0.14, 0.27])


def lipz(x, y):
    p = to_head([x, y, 0]) + rig
    h_ = bbvh.ray_cast(Vector((p[0], p[1], 3)), Vector((0, 0, -1)))[0]
    return h_.z if h_ else 1.2


plug = []
for dy in (-0.05, 0.05):
    for x_ in xs:
        p = to_head([x_, 6.565 + dy, 0]) + rig
        p[2] = min(lipz(x_, 6.50), lipz(x_, 6.62)) - 0.05 - 0.05 * (abs(x_) > 0.2)
        plug.append(p)
u0 = [0.5, float((6.562 - 4.7) / 3.8)]
add("mouth", "head", np.array(plug), [[k, k + 1, k + 6, k + 5] for k in range(4)], one(10, "head"), 9, [[u0] * 4] * 4, organic=1.0)
for s in "lr":
    ie, Fe = sub(G[f"helper-{s}-eye"], V, lambda c: True)
    Pe = V[ie]
    c = (Pe.min(0) + Pe.max(0)) / 2
    r = np.ptp(Pe[:, 0]) / 2 * 0.985
    c = c - [0, 0, 0.012]

    # a clean sphere patch replaces the coarse helper: gaze centre on +z
    def eye(u_, t):
        a = t * 1.35
        ph = u_ * 2 * np.pi
        return c + r * np.array([np.sin(a) * np.cos(ph), np.sin(a) * np.sin(ph), np.cos(a)])

    Pq, Fq, uq, ax = grid(16, 8, eye, True)
    uq = [[[0.5 + 0.5 * t * np.cos(2 * np.pi * a), 0.5 + 0.5 * t * np.sin(2 * np.pi * a)] for a, t in q] for q in uq]
    F2 = orient(Pq, Fq, c)
    add("eye_" + s, "eyes", Pq, F2, one(len(Pq), "head"), 20, flipuv(uq, Fq, F2), organic=1.0)


def lashes(sgn):
    """A few painted spikes along the outer two thirds of the upper lid."""
    Pp, Fp = [], []
    n = 9
    for k in range(n):
        t = k / (n - 1)
        x0 = 0.24 + 0.25 * t
        x1 = x0 + 0.028
        p0, p1 = (np.array([q[0], q[1], 0]) for q in ((x0, UPPER_LID(x0) + 0.004), (x1, UPPER_LID(x1) + 0.004)))
        out = np.array([-0.05 + 0.95 * t, 0.50 - 0.15 * t, 0.62 - 0.25 * t])
        out /= np.linalg.norm(out)
        a, b = to_head(p0) + rig, to_head(p1) + rig
        a[2], b[2] = lipz(x0, p0[1] + 0.012) + 0.004, lipz(x1, p1[1] + 0.012) + 0.004
        i = len(Pp)
        Pp += [a, b, (a + b) / 2 + out * (0.030 + 0.055 * t**1.4)]
        Fp.append([i, i + 1, i + 2])
    return np.array(Pp) * [sgn, 1, 1], (Fp if sgn > 0 else [q[::-1] for q in Fp])


for sgn in (1, -1):
    Pq, Fq = lashes(sgn)
    add("lash", "hair", Pq, Fq, one(len(Pq), "head"), 21, [[[0.985, 0.01], [0.995, 0.01], [0.99, 0.02]]] * len(Fq))

