# Geometry of the character. Decimetres, y up, z front. Produces parts for paint.py / export.py
from mh import *
from rast import *
from facetex import huv
import bpy
from mathutils.bvhtree import BVHTree
from mathutils import Vector
from scipy.spatial import cKDTree
from scipy.interpolate import CubicSpline

ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
z = np.load("shape.npz")
V, V0, b0 = z["V"], z["V0"], z["b0"]
v, vt, f, ft, fg = load_obj()
rig = V[882] - V0[882]
rng = np.random.default_rng(11)
G = {g: [q for q, x in zip(f, fg) if x == g] for g in set(fg)}


def joint(n):
    return V[np.unique(np.array(G["joint-" + n]))].mean(0)


# --- weights
W = json.load(open(D + "rigs/standard/weights.game_engine.json"))["weights"]
BN = [b for b in W if len(W[b])] + ["fringe_01", "fringe_02", "fringe_03", "tail_01", "tail_02", "tail_03"]
BI = {b: i for i, b in enumerate(BN)}
WM = np.zeros((len(V), len(BN)), "f4")
for b, l in W.items():
    if l:
        a = np.array(l)
        WM[a[:, 0].astype(int), BI[b]] = a[:, 1]
bodyids = np.unique(np.concatenate([np.array(q) for q in G["body"]]))
KT = cKDTree(V[bodyids])


def near_w(P, k=6):
    d, i = KT.query(P, k=k)
    w = 1 / (d + 0.02) ** 2
    w /= w.sum(1, keepdims=True)
    return np.einsum("ij,ijk->ik", w, WM[bodyids][i])


def one(n, b):
    w = np.zeros((n, len(BN)), "f4")
    w[:, BI[b]] = 1
    return w


parts = []


def add(name, mat, P, F, w, pid, uv=None, aux=None, organic=0.0, smart=False, Pb=None):
    P = np.asarray(P, float)
    F = [list(map(int, q)) for q in F]
    parts.append(
        dict(
            name=name,
            mat=mat,
            P=P,
            F=F,
            w=w,
            pid=pid,
            uv=uv,
            aux=np.zeros((len(P), 2)) if aux is None else aux,
            organic=organic,
            smart=smart,
        )
    )
    return parts[-1]


def sub(faces, P, cond):
    fs = [q for q in faces if cond(P[q].mean(0))]
    ids = np.unique(np.concatenate(fs))
    mp = -np.ones(len(P), int)
    mp[ids] = np.arange(len(ids))
    return ids, [mp[q].tolist() for q in fs]


def smooth(P, F, n, lam=0.5, fixb=True):
    from scipy.sparse import coo_matrix

    e = set()
    cnt = {}
    for q in F:
        for a, b in zip(q, q[1:] + q[:1]):
            k = (min(a, b), max(a, b))
            cnt[k] = cnt.get(k, 0) + 1
    bd = np.zeros(len(P), bool)
    for (a, b), c in cnt.items():
        if c == 1:
            bd[a] = bd[b] = True
    E = np.array(list(cnt))
    A = coo_matrix(
        (np.ones(2 * len(E)), (np.r_[E[:, 0], E[:, 1]], np.r_[E[:, 1], E[:, 0]])), shape=(len(P),) * 2
    ).tocsr()
    dg = np.asarray(A.sum(1)).ravel()
    P = P.copy()
    for _ in range(n):
        Q = P + lam * (A @ P / dg[:, None] - P)
        if fixb:
            Q[bd] = P[bd]
        P = Q
    return P, bd


def noise3(P, s, seed):
    r = np.random.default_rng(seed)
    o = 0
    for _ in range(7):
        k = r.normal(size=3)
        k /= np.linalg.norm(k)
        o = o + np.sin(P @ k * s * r.uniform(0.7, 1.5) + r.uniform(0, 6.28))
    return o / 3.0


def tube(C, a, b, n, up, closed=False, cap=True):
    """ribbon-tube along points C; half widths a (sideways) and b (along up)"""
    C = np.asarray(C, float)
    m = len(C)
    T = np.gradient(C, axis=0) if not closed else np.roll(C, -1, 0) - np.roll(C, 1, 0)
    T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-9
    up = np.broadcast_to(up, C.shape)
    S = np.cross(T, up)
    S /= np.linalg.norm(S, axis=1, keepdims=True) + 1e-9
    U = np.cross(S, T)
    a = np.broadcast_to(a, (m,))
    b = np.broadcast_to(b, (m,))
    th = np.arange(n) / n * 2 * np.pi + np.pi / n
    P = (
        C[:, None]
        + (np.cos(th)[None, :, None] * a[:, None, None]) * S[:, None]
        + (np.sin(th)[None, :, None] * b[:, None, None]) * U[:, None]
    ).reshape(-1, 3)
    F = []
    uv = []
    M = m if closed else m - 1
    for i in range(M):
        for k in range(n):
            i2 = (i + 1) % m
            k2 = (k + 1) % n
            F.append([i * n + k, i * n + k2, i2 * n + k2, i2 * n + k])
            uv.append([[k / n, i / M], [(k + 1) / n, i / M], [(k + 1) / n, (i + 1) / M], [k / n, (i + 1) / M]])
    if cap and not closed:
        F.append(list(range(n))[::-1])
        uv.append([[0.5 + 0.5 * np.cos(t), 0.0] for t in th][::-1])
        F.append([(m - 1) * n + k for k in range(n)])
        uv.append([[0.5 + 0.5 * np.cos(t), 1.0] for t in th])
    return P, F, uv


def orient(P, F, c=None):
    """flip a closed/star part so normals leave its centre"""
    Fq = tris(F)
    n = np.cross(P[Fq[:, 1]] - P[Fq[:, 0]], P[Fq[:, 2]] - P[Fq[:, 0]])
    c = P.mean(0) if c is None else c
    return [q[::-1] for q in F] if (n * (P[Fq].mean(1) - c)).sum() < 0 else F


def flipuv(uv, F0, F):
    return uv if F is F0 else [u[::-1] for u in uv]


def grid(nu, nv, fn, closed=False):
    U = np.arange(nu) / (nu if closed else nu - 1)
    T = np.linspace(0, 1, nv)
    P = np.array([[fn(u, t) for t in T] for u in U]).reshape(-1, 3)
    F = []
    uv = []
    M = nu if closed else nu - 1
    for i in range(M):
        for j in range(nv - 1):
            i2 = (i + 1) % nu
            F.append([i * nv + j, i2 * nv + j, i2 * nv + j + 1, i * nv + j + 1])
            uv.append([[i / M, T[j]], [(i + 1) / M, T[j]], [(i + 1) / M, T[j + 1]], [i / M, T[j + 1]]])
    ax = np.stack([np.repeat(U, nv), np.tile(T, nu)], 1)
    return P, F, uv, ax


TI = np.array(G["helper-tights"], dtype=object)
tn = np.zeros_like(V)
tf = tris(G["helper-tights"])
tn = vnormals(V, tf)
bvh = BVHTree.FromPolygons([Vector(p) for p in V], [list(q) for q in G["helper-tights"]])
bbvh = BVHTree.FromPolygons([Vector(p) for p in V], [list(q) for q in G["body"]])

# ================= HEAD =================
hd = lambda c: c[1] > 4.95 + rig[1] and abs(c[0]) < 1.15
lipz = 1.40
ids, F = sub(
    G["body"],
    V0,
    lambda c: c[1] > 4.95
    and abs(c[0]) < 1.15
    and not ((abs(c[0]) < 0.42 and 6.05 < c[1] < 6.75 and 0.5 < c[2] < 1.36)),
)
# scalp hidden under hair goes
scalp = lambda c: (c[1] > 7.95 and c[2] < 1.15) or (c[1] > 7.5 and c[2] < 0.3)
keepf = [q for q in F if not scalp(V0[ids[q]].mean(0))]
u = np.unique(np.concatenate(keepf))
mp = -np.ones(len(ids), int)
mp[u] = np.arange(len(u))
ids = ids[u]
F = [mp[q].tolist() for q in keepf]
P = V[ids]
base = huv(V0[ids])
lipm = (np.abs(V0[ids][:, 0]) < 0.40) & (np.abs(V0[ids][:, 1] - 6.322 - 0.075 * np.abs(V0[ids][:, 0])) < 0.03)
base[lipm, 1] = (6.320 + 0.075 * np.abs(V0[ids][lipm, 0]) - 4.7) / 3.8
# the lips meet
gy = 6.322 + 0.075 * np.abs(V0[ids][:, 0])
dl = gy - V0[ids][:, 1]
lo = (np.abs(V0[ids][:, 0]) < 0.40) & (V0[ids][:, 2] > 1.2) & (dl > -0.012) & (dl < 0.16)
P = P.copy()
P[lo, 1] += 0.052 * (1 - ss(0.0, 0.16, dl[lo]))
uv = []
for q in F:
    a = base[q].copy()
    if np.ptp(a[:, 0]) > 0.5:
        a[:, 0] = np.where(a[:, 0] < 0.5, a[:, 0] + 1, a[:, 0])
    uv.append(a.tolist())
H = add("head", "head", P, F, WM[ids], 9, uv, organic=1.0)
H["src"] = ids
# dark of the mouth, so the line between the lips never shows daylight
mp_ = (
    np.array(
        [
            [-0.42, 6.27, 1.16],
            [-0.2, 6.24, 1.30],
            [0, 6.23, 1.34],
            [0.2, 6.24, 1.30],
            [0.42, 6.27, 1.16],
            [-0.42, 6.44, 1.16],
            [-0.2, 6.42, 1.30],
            [0, 6.41, 1.34],
            [0.2, 6.42, 1.30],
            [0.42, 6.44, 1.16],
        ]
    )
    + rig
)
u0 = [0.5, (6.320 - 4.7) / 3.8]
add("mouth", "head", mp_, [[k, k + 1, k + 6, k + 5] for k in range(4)], one(10, "head"), 9, [[u0] * 4] * 4, organic=1.0)
# eyes
for s in "lr":
    ie, Fe = sub(G[f"helper-{s}-eye"], V, lambda c: True)
    Pe = V[ie]
    c = (Pe.min(0) + Pe.max(0)) / 2
    r = np.ptp(Pe[:, 0]) / 2 * 0.97
    c = c - [0, 0, 0.045]

    # a clean sphere patch replaces the coarse helper: gaze centre on +z
    def eye(u_, t):
        a = t * 1.35
        ph = u_ * 2 * np.pi
        return c + r * np.array([np.sin(a) * np.cos(ph), np.sin(a) * np.sin(ph), np.cos(a)]) * [1, 1, 1]

    Pq, Fq, uq, ax = grid(16, 8, eye, True)
    uq = [[[0.5 + 0.5 * t * np.cos(2 * np.pi * a), 0.5 + 0.5 * t * np.sin(2 * np.pi * a)] for a, t in q] for q in uq]
    F2 = orient(Pq, Fq, c)
    add("eye_" + s, "eyes", Pq, F2, one(len(Pq), "head"), 20, flipuv(uq, Fq, F2), organic=1.0)
# lash spikes along the upper lid
lid = [7768, 7769, 7791, 7774, 7773, 7775, 7776, 7778]


def lashes(sgn):
    up = np.array(
        [[0.27, 7.215], [0.33, 7.262], [0.40, 7.292], [0.47, 7.300], [0.54, 7.283], [0.60, 7.247], [0.635, 7.225]]
    )
    Pp = []
    Fp = []
    cs = CubicSpline(np.linspace(0, 1, len(up)), up)
    n = 13
    for k in range(n):
        t = 0.12 + 0.88 * k / (n - 1)
        x, y = cs(t)
        zz = bbvh.ray_cast(Vector((x, y + rig[1], 3)), Vector((0, 0, -1)))[0]
        zz = (zz.z if zz else 1.4) + 0.012
        L = 0.028 + 0.075 * t**1.6
        dirv = np.array([-0.25 + 1.15 * t, 0.55 - 0.25 * t, 0.55 - 0.25 * t])
        dirv /= np.linalg.norm(dirv)
        x2, y2 = cs(min(t + 0.05, 1.03))
        p0 = np.array([x, y + rig[1], zz])
        p1 = np.array([x2, y2 + rig[1], zz - 0.004])
        tip = (p0 + p1) / 2 + dirv * L
        i = len(Pp)
        Pp += [p0, p1, tip]
        Fp.append([i, i + 1, i + 2])
    Pp = np.array(Pp) * [sgn, 1, 1]
    return Pp, (Fp if sgn > 0 else [q[::-1] for q in Fp])


for sgn in (1, -1):
    Pq, Fq = lashes(sgn)
    add("lash", "hair", Pq, Fq, one(len(Pq), "head"), 21, [[[0.985, 0.01], [0.995, 0.01], [0.99, 0.02]]] * len(Fq))

# ================= HANDS (joined to sleeve cuffs) =================
el, ha = joint("l-elbow"), joint("l-hand")
arm = lambda c: np.dot(np.array([abs(c[0]), c[1], c[2]]) - el, ha - el) / np.dot(ha - el, ha - el)
ih, Fh = sub(G["body"], V, lambda c: abs(c[0]) > 3 and arm(c) > 0.80)


def decimate(P, F, ratio):
    me = bpy.data.meshes.new("d")
    me.from_pydata([tuple(p) for p in P], [], F)
    o = bpy.data.objects.new("d", me)
    bpy.context.scene.collection.objects.link(o)
    m = o.modifiers.new("d", "DECIMATE")
    m.ratio = ratio
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    P2 = np.array([v_.co[:] for v_ in e.vertices])
    F2 = [list(q.vertices) for q in e.polygons]
    bpy.data.objects.remove(o)
    return P2, F2


for sgn in (1, -1):
    k = [i for i, q in enumerate(Fh) if V[ih[q]].mean(0)[0] * sgn > 0]
    Fq = [Fh[i] for i in k]
    u_ = np.unique(np.concatenate([np.array(q) for q in Fq]))
    m_ = -np.ones(len(ih), int)
    m_[u_] = np.arange(len(u_))
    Pq, Fq = decimate(V[ih[u_]], [m_[q].tolist() for q in Fq], 0.33)
    add("hands", "outfit", Pq, Fq, near_w(Pq, 3), 9, organic=1.0, smart=True)

# ================= TUNIC from the fitted base layer =================
ymid = lambda c: c[1]


def layer(cond, off, nsm, name, pid, extra=None):
    i, Fq = sub(G["helper-tights"], V, cond)
    P = V[i]
    P, bd = smooth(P, Fq, nsm)
    n = vnormals(P, tris(Fq))
    P = P + n * (off(P) if callable(off) else off)[..., None] if callable(off) else P + n * off
    if extra:
        P = extra(P, n, bd)
    return add(name, "outfit", P, Fq, near_w(V[i], 3), pid, smart=True)


torso = (
    lambda c: c[1] > 0.75
    and abs(c[0]) < 5
    and not (abs(c[0]) > 3 and arm(c) > 0.52)
    and (c[1] < 4.62 or (abs(c[0]) > 1.35 and c[1] < 5.4))
)


def sleeve_off(P):
    a = np.array([arm(p) if abs(p[0]) > 2.0 else -9 for p in P])
    s = ss(1.7, 2.5, np.abs(P[:, 0]))
    puff = 0.10 + 0.22 * s * (1 - ss(0.34, 0.50, a)) - 0.02 * ss(0.44, 0.52, a)
    return puff


def fold_sleeve(P, n, bd):
    s = ss(1.8, 2.6, np.abs(P[:, 0]))
    P = (
        P
        + n
        * (
            0.075
            * s
            * (1 - 0.9 * ss(0.40, 0.50, np.array([arm(p) if abs(p[0]) > 2 else 0 for p in P])))
            * np.sin(P[:, 1] * 5.2 + 1.3 * np.sin(P[:, 2] * 3) + P[:, 0] * 2.2)
        )[:, None]
    )
    w = 1 - s
    return P + n * (0.03 * w * noise3(P, 2.4, 3))[:, None]


layer(torso, sleeve_off, 10, "tunic", 0, fold_sleeve)
# undershirt cuff + bracer
fore = lambda c: abs(c[0]) > 3 and 0.47 < arm(c) < 0.87


def brac(P, n, bd):
    a = np.array([arm(p) for p in P])
    return P + n * (0.035 * (np.abs(a - 0.65) > 0.15) + 0.03 * ss(0.6, 0.44, a))[:, None]


layer(fore, 0.13, 4, "bracer", 2, brac)
# ================= TROUSERS =================
leg = lambda c: -5.45 < c[1] < -0.2 and abs(c[0]) < 2.8


def baggy(P, n, bd):
    y = P[:, 1]
    b = 0.08 + 0.16 * ss(-1.0, -3.2, y) * (1 - ss(-4.5, -5.2, y))
    P = P + n * b[:, None]
    return (
        P
        + n
        * (
            0.055
            * np.sin(y * 3.6 + 2 * np.sin(P[:, 0] * 2.0) + P[:, 2] * 1.8)
            * ss(-2, -3, y)
            * (1 - ss(-4.4, -5.1, y))
            + 0.04 * noise3(P, 2.2, 8)
        )[:, None]
    )


layer(leg, 0.03, 8, "trousers", 1, baggy)
# ================= BOOTS =================
bt = lambda c: c[1] < -5.12 and abs(c[0]) < 3.2


def boot(P, n, bd):
    y = P[:, 1]
    P = P + n * (0.05 + 0.17 * ss(-6.4, -5.0, y) + 0.05 * np.exp(-(((y + 8.1) / 0.35) ** 2)))[:, None]
    ft_ = y < -8.6
    P[:, 1] = np.maximum(P[:, 1], -9.12)
    return P


layer(bt, 0.10, 5, "boots", 2, boot)
# bracer rims
for s in (1, -1):
    for a_, h_, o_, pid in ((0.475, 0.055, 0.17, 4), (0.66, 0.075, 0.165, 2), (0.865, 0.055, 0.15, 4)):
        e0 = el * [s, 1, 1]
        h0 = ha * [s, 1, 1]
        ax_ = (h0 - e0) / np.linalg.norm(h0 - e0)
        c = e0 + (h0 - e0) * a_
        x_ = np.cross(ax_, [0, 0, 1.0])
        x_ /= np.linalg.norm(x_)
        y_ = np.cross(ax_, x_)
        pts = []
        nn = []
        for t_ in np.linspace(0, 2 * np.pi, 14, endpoint=False):
            dv = x_ * np.cos(t_) + y_ * np.sin(t_)
            hh = bvh.ray_cast(Vector(c + dv * 1.0), Vector(-dv), 1.0)[0]
            p = np.array(hh) if hh else c + dv * 0.35
            pts.append(p + dv * o_)
            nn.append(dv)
        Pq, Fq, uq = tube(pts, h_, 0.035, 4, np.array(nn), closed=True)
        q = tris(Fq)
        nr = np.cross(Pq[q[:, 1]] - Pq[q[:, 0]], Pq[q[:, 2]] - Pq[q[:, 0]])
        if (nr * (Pq[q].mean(1) - np.repeat(np.array(pts), 8, 0))).sum() < 0:
            Fq = [k[::-1] for k in Fq]
            uq = [k[::-1] for k in uq]
        add("rim", "outfit", Pq, Fq, near_w(Pq, 4), pid, uq)
# soles
for s in (1, -1):
    T = np.unique(np.concatenate([np.array(q) for q in G["helper-tights"]]))
    Q = V[T]
    Q = Q[(Q[:, 1] < -8.75) & (Q[:, 0] * s > 0)]
    c = np.array([Q[:, 0].mean(), 0, Q[:, 2].mean()])
    an = np.linspace(0, 2 * np.pi, 20, endpoint=False)
    ring = []
    for a in an:
        dv = np.array([np.cos(a), 0, np.sin(a)])
        q = (Q - c) @ dv
        k = np.argmax(q - 0.0)
        ring.append(c + (Q[k] - c) * [1, 0, 1] + dv * 0.17)
    ring = np.array(ring)
    ring = (ring + 0.5 * (np.roll(ring, 1, 0) + np.roll(ring, -1, 0))) / 2
    P = np.r_[ring * [1, 0, 1] + [0, -8.93, 0], ring * [1, 0, 1] + [0, -9.27, 0]]
    n = 20
    F = [[k, (k + 1) % n, n + (k + 1) % n, n + k] for k in range(n)] + [list(range(n)), [n + k for k in range(n)][::-1]]
    P2 = P.copy()
    m = (P2[:, 2] > c[2] - 0.9) & (P2[:, 2] < c[2] - 0.15) & (P2[:, 1] < -9.2)
    P2[m, 1] += 0.13
    F2 = orient(P2, F)
    side = "l" if s > 0 else "r"
    w = one(len(P2), "foot_" + side)
    t = ss(1.1, 1.6, P2[:, 2])
    w *= (1 - t)[:, None]
    w[:, BI["ball_" + side]] = t
    add("sole", "outfit", P2, F2, w, 8, smart=True)


# boot cuff + ankle straps + knee guard band
def leg_ring(s, y, off, h, name, pid, n=14, b=0.05, tilt=0.0):
    kn, an_ = joint("l-knee") * [s, 1, 1], joint("l-ankle") * [s, 1, 1]
    t = (y - kn[1]) / (an_[1] - kn[1])
    c = kn + (an_ - kn) * t
    pts = []
    nn = []
    for a in np.linspace(0, 2 * np.pi, n, endpoint=False):
        dv = np.array([np.cos(a), 0, np.sin(a)])
        o = c + dv * 3 * 0 + np.array([0, tilt * np.sin(a), 0])
        hh = bvh.ray_cast(Vector(o + dv * 1.6), Vector(-dv), 1.6)[0]
        p = np.array(hh) if hh else o + dv * 0.5
        pts.append(p + dv * off)
        nn.append(dv)
    P, F, uv = tube(pts, h, b, 4, np.array(nn), closed=True)
    F2 = F
    q = tris(F)
    nr = np.cross(P[q[:, 1]] - P[q[:, 0]], P[q[:, 2]] - P[q[:, 0]])
    cc = np.repeat(np.array(pts), 8, 0)
    if (nr * (P[q].mean(1) - cc)).sum() < 0:
        F2 = [k[::-1] for k in F]
        uv = [k[::-1] for k in uv]
    add(name, "outfit", P, F2, near_w(P, 4), pid, uv)


for s in (1, -1):
    leg_ring(s, -5.02, 0.34, 0.20, "cuff", 2, b=0.07, tilt=0.10)
    leg_ring(s, -5.24, 0.33, 0.035, "cufftrim", 4, b=0.05, tilt=0.10)
    leg_ring(s, -7.1, 0.19, 0.09, "strap", 2, b=0.045)
    leg_ring(s, -8.15, 0.22, 0.09, "strap", 2, b=0.045)


# ================= SKIRT of the tunic, open in front =================
def hip(u, t):
    a = np.pi / 2 + 0.13 + u * (2 * np.pi - 0.26)
    y = 1.25 - t * (3.95 - 0.55 * np.cos(a - np.pi / 2) * -1)
    dv = np.array([np.cos(a), 0, np.sin(a)])
    yy = max(y, -0.35)
    h_ = bvh.ray_cast(Vector((0 + dv[0] * 4, yy, 0.12 + dv[2] * 4)), Vector(-dv), 4)[0]
    r = np.hypot(h_[0], h_[2] - 0.12) if h_ else 1.5
    r = max(r, 1.18 + 0.30 * abs(np.cos(a)))
    r += 0.19 + 0.70 * t**1.05
    r += 0.115 * t * np.sin(a * 9 + 1.5 * np.sin(a * 2))
    return np.array([dv[0] * r, y, 0.12 + dv[2] * r])


Ps, Fs, us, ax = grid(52, 8, hip)
F2 = orient(Ps, Fs, np.array([0, -1, 0.1]))
us = flipuv(us, Fs, F2)
w = np.zeros((len(Ps), len(BN)), "f4")
t = ax[:, 1]
sd = ss(-0.55, 0.55, Ps[:, 0])
k = 0.93 * ss(0.0, 0.62, t)
w[:, BI["pelvis"]] = 1 - k
w[:, BI["thigh_l"]] = k * sd
w[:, BI["thigh_r"]] = k * (1 - sd)
w[t < 0.1] = 0
w[t < 0.1, BI["pelvis"]] = 0.45
w[t < 0.1, BI["spine_01"]] = 0.55
add("skirt", "outfit", Ps, F2, w, 0, us, ax)
parts[-1]["two"] = 1
# hem trim
hem = Ps.reshape(52, 8, 3)[:, -1]
nn = hem * [1, 0, 1] - [0, 0, 0.12]
nn /= np.linalg.norm(nn, axis=1, keepdims=True)
Pq, Fq, uq = tube(hem, 0.03, 0.075, 4, np.tile([0, 1.0, 0], (52, 1)))
q = tris(Fq[:-2])
nr = np.cross(Pq[q[:, 1]] - Pq[q[:, 0]], Pq[q[:, 2]] - Pq[q[:, 0]])
cc = hem[np.repeat(np.arange(51), 8)]
if (nr * (Pq[q].mean(1) - cc)).sum() < 0:
    Fq = [k[::-1] for k in Fq]
    uq = [k[::-1] for k in uq]
add("hem", "outfit", Pq, Fq, np.repeat(w.reshape(52, 8, -1)[:, -1], 4, 0), 4, uq)


# ================= BELT, SASH, BUCKLE =================
def waist_ring(y, off, h, b, name, pid, n=20, tilt=0, ph=0):
    pts = []
    nn = []
    for a in np.linspace(0, 2 * np.pi, n, endpoint=False):
        dv = np.array([np.cos(a), 0, np.sin(a)])
        yy = y + tilt * np.cos(a)
        hh = bvh.ray_cast(Vector((dv[0] * 3, yy, 0.2 + dv[2] * 3)), Vector(-dv), 3)[0]
        pts.append(np.array(hh) + dv * off + [0, 0, 0])
        nn.append(dv)
    pts = np.array(pts)
    pts = (pts * 2 + np.roll(pts, 1, 0) + np.roll(pts, -1, 0)) / 4
    P, F, uv = tube(pts, h, b, 4, np.array(nn), closed=True)
    q = tris(F)
    nr = np.cross(P[q[:, 1]] - P[q[:, 0]], P[q[:, 2]] - P[q[:, 0]])
    if (nr * (P[q].mean(1) - np.repeat(pts, 8, 0))).sum() < 0:
        F = [k[::-1] for k in F]
        uv = [k[::-1] for k in uv]
    w = np.zeros((len(P), len(BN)), "f4")
    w[:, BI["spine_01"]] = 0.6
    w[:, BI["pelvis"]] = 0.4
    add(name, "outfit", P, F, w, pid, uv)


waist_ring(1.62, 0.20, 0.30, 0.07, "sash", 6)
waist_ring(1.22, 0.27, 0.155, 0.06, "belt", 2, tilt=0.05)
waist_ring(0.78, 0.40, 0.10, 0.05, "belt2", 2, tilt=-0.28)


def box(c, s, name, pid, w, rot=None, bev=0.25):
    n = 8
    out = []
    for zz, k in ((-1, 1.0), (0.55, 1.0), (1, 0.80)):
        for x, y in (
            (-1, -1 + bev),
            (-1 + bev, -1),
            (1 - bev, -1),
            (1, -1 + bev),
            (1, 1 - bev),
            (1 - bev, 1),
            (-1 + bev, 1),
            (-1, 1 - bev),
        ):
            out.append([x * k, y * k, zz])
    P = np.array(out) * s
    P = P @ rot.T if rot is not None else P
    P = P + c
    F = [
        [r * n + k, r * n + (k + 1) % n, (r + 1) * n + (k + 1) % n, (r + 1) * n + k] for r in range(2) for k in range(n)
    ] + [list(range(16, 24)), list(range(8))[::-1]]
    add(name, "outfit", P, orient(P, F), np.tile(w, (len(P), 1)), pid, smart=True)


def frame(o, upv=(0, 1, 0)):
    o = np.array(o, float)
    o /= np.linalg.norm(o)
    x = np.cross(upv, o)
    x /= np.linalg.norm(x)
    return np.stack([x, np.cross(o, x), o], 1)


hw = np.zeros(len(BN), "f4")
hw[BI["pelvis"]] = 0.5
hw[BI["spine_01"]] = 0.5
fz = bvh.ray_cast(Vector((0, 1.22, 3)), Vector((0, 0, -1)))[0].z
box([0, 1.22, fz + 0.36], [0.26, 0.23, 0.05], "buckle", 4, hw)
box([0, 1.22, fz + 0.40], [0.15, 0.12, 0.045], "buckle_in", 2, hw)
pw = np.zeros(len(BN), "f4")
pw[BI["pelvis"]] = 0.7
pw[BI["thigh_r"]] = 0.3


def pouch(a, y, s, w):
    dv = np.array([np.cos(a), 0, np.sin(a)])
    hh = np.array(bvh.ray_cast(Vector((dv[0] * 4, y, 0.12 + dv[2] * 4)), Vector(-dv), 4)[0])
    R = frame(dv)
    c = hh + dv * (s[2] + 0.42)
    box(c, s, "pouch", 2, w, R)
    box(c + R @ np.array([0, s[1] * 0.48, s[2] * 0.35]), [s[0] * 1.08, s[1] * 0.56, s[2] * 0.85], "flap", 2, w, R)
    box(c + R @ np.array([0, 0, s[2] * 1.22]), [0.06, 0.07, 0.03], "stud", 4, w, R)


pouch(np.pi * 0.93, 0.30, [0.42, 0.42, 0.20], pw)
pl = pw.copy()
pl[BI["thigh_r"]] = 0
pl[BI["thigh_l"]] = 0.3
pouch(np.pi * 0.18, 0.36, [0.30, 0.36, 0.17], pl)
# ================= SHAWL =================
C0 = np.array([0, 4.25, 0.10])
phb = np.pi / 2 - 0.16  # brooch sits just left of centre


def shawl_raw(u, t):
    a = u * 2 * np.pi
    ca, sa = np.cos(a), np.sin(a)
    front = max(sa, 0) ** 1.5
    back = max(-sa, 0)
    # hem elevation: long over her left arm, short on her right shoulder
    eh = np.radians(6 - 31 * front - 26 * back**1.3 - 16 * max(ca, 0) ** 2 + 34 * max(-ca, 0) ** 2.2 * (1 - 0.5 * back))
    e0 = np.radians(60)
    t2 = max((t - 0.28) / 0.72, 0)
    e = e0 + (eh - e0) * t2
    dv = np.array([ca * np.cos(e), np.sin(e), sa * np.cos(e)])
    hh = bvh.ray_cast(Vector(C0 + dv * 7), Vector(-dv), 7)[0]
    p = np.array(hh) - C0 if hh else dv * 1.3
    r = np.linalg.norm(p)
    rm = 2.45 if ca > 0 else 2.3
    p = C0 + dv * min(r, rm)
    # cowl: rolled collar standing off the neck
    nc = np.array([0, 5.42 + rig[1] * 0.3, 0.10 + 0.05])
    lean = 0.22 * sa + 0.02 * ca
    if t < 0.36:
        k = t / 0.36
        ang = -0.6 + k * 3.0
        rr = 1.02 + 0.20 * np.sin(ang) * 1.0 - 0.10 * (1 - k)
        rx, rz = rr * 1.02, rr * 1.0
        yy = nc[1] + 0.30 * np.cos(ang * 0.9) - 0.10 - lean * 1.1 * (1.1 - 0.3 * k) - 0.10 * max(-ca, 0) * -1
        cp = np.array([ca * rx, yy, nc[2] + sa * rz])
        b = ss(0.20, 0.36, t)
        return cp * (1 - b) + (p + dv * 0.30) * b
    return p + dv * 0.30


nu, nv = 76, 16
raw = np.array([[shawl_raw(i / nu, j / (nv - 1)) for j in range(nv)] for i in range(nu)])
for _ in range(16):
    r2 = raw.copy()
    r2[:, 1:-1] = 0.5 * raw[:, 1:-1] + 0.125 * (
        np.roll(raw, 1, 0)[:, 1:-1] + np.roll(raw, -1, 0)[:, 1:-1] + raw[:, :-2] + raw[:, 2:]
    )
    r2[:, -1] = 0.5 * raw[:, -1] + 0.25 * (np.roll(raw, 1, 0)[:, -1] + np.roll(raw, -1, 0)[:, -1])
    raw = r2
P = raw.reshape(-1, 3)
Fs = []
us = []
for i in range(nu):
    for j in range(nv - 1):
        i2 = (i + 1) % nu
        Fs.append([i * nv + j, i2 * nv + j, i2 * nv + j + 1, i * nv + j + 1])
        us.append(
            [
                [i / nu * 3, j / (nv - 1)],
                [(i + 1) / nu * 3, j / (nv - 1)],
                [(i + 1) / nu * 3, (j + 1) / (nv - 1)],
                [i / nu * 3, (j + 1) / (nv - 1)],
            ]
        )
F2 = orient(P, Fs, C0)
us = flipuv(us, Fs, F2)
n = vnormals(P, tris(F2))
uu = np.repeat(np.arange(nu) / nu, nv) * 2 * np.pi
tt = np.tile(np.linspace(0, 1, nv), nu)


def foldh(uu, tt):
    dl = np.angle(np.exp(1j * (uu - phb)))
    pin = np.exp(-((dl / 0.55) ** 2))
    ph = (
        3.6 * tt
        + 0.85 * np.sin(uu + 0.5)
        + 0.30 * np.sin(2 * uu + 1.2)
        + 0.16 * np.sin(5 * uu)
        - 1.1 * pin * (tt - 0.62)
    )
    r = 1 - np.abs(2 * (ph % 1) - 1)
    return r**1.25, pin


fh, pin = foldh(uu, tt)
P = P + n * ((fh - 0.12) * 0.24 * ss(0.12, 0.42, tt) * (1 - 0.35 * ss(0.85, 1, tt)) * (1 - 0.45 * pin))[:, None]
sw = near_w(P, 14)
for b in ("head", "lowerarm_l", "lowerarm_r", "spine_01", "pelvis"):
    sw[:, BI[b]] = 0
nk = sw[:, BI["neck_01"]].copy()
sw[:, BI["neck_01"]] *= 0.35
sw[:, BI["spine_03"]] += nk * 0.65 + 1e-3
for s in "lr":
    up_ = sw[:, BI["upperarm_" + s]].copy()
    sw[:, BI["upperarm_" + s]] *= 0.62
    sw[:, BI["clavicle_" + s]] += up_ * 0.38
sw /= sw.sum(1, keepdims=True)
add("shawl", "outfit", P, F2, sw, 3, us, np.stack([fh, tt], 1))
parts[-1]["two"] = 1
SP = P.reshape(nu, nv, 3)
hc = SP[::2, -1]
Pq, Fq, uq = tube(hc, 0.045, 0.030, 4, n.reshape(nu, nv, 3)[::2, -1], closed=True)
Fq2 = Fq
q = tris(Fq)
nr = np.cross(Pq[q[:, 1]] - Pq[q[:, 0]], Pq[q[:, 2]] - Pq[q[:, 0]])
if (nr * (Pq[q].mean(1) - np.repeat(hc, 8, 0))).sum() < 0:
    Fq2 = [k[::-1] for k in Fq]
add("shawltrim", "outfit", Pq, Fq2, np.repeat(sw.reshape(nu, nv, -1)[::2, -1], 4, 0), 4, flipuv(uq, Fq, Fq2))
# hanging end of the shawl, behind her left shoulder, on its own bones
top = SP[int(nu * 0.86) % nu, nv - 2]
tail0 = np.array([1.28, 3.35, -1.05])


def tailp(u, t):
    y = tail0[1] + 0.9 - t * 5.0
    x = tail0[0] + (u - 0.5) * (1.05 + 0.35 * t) + 0.10 * np.sin(t * 5)
    return np.array(
        [
            x,
            y + 0.35 * (u - 0.5) * t * 2,
            tail0[2] + 0.35 * (1 - ss(0, 0.25, t)) - 0.18 * t + 0.12 * np.sin(u * 9 + t * 3) - 0.10 * np.sin(t * 3.1),
        ]
    )


Pt, Ft, ut, axt = grid(8, 11, tailp)
wt = np.zeros((len(Pt), len(BN)), "f4")
t = axt[:, 1]
wt[:, BI["spine_03"]] = 1 - ss(0.05, 0.25, t)
wt[:, BI["tail_01"]] = ss(0.05, 0.25, t) * (1 - ss(0.3, 0.5, t))
wt[:, BI["tail_02"]] = ss(0.3, 0.5, t) * (1 - ss(0.6, 0.8, t))
wt[:, BI["tail_03"]] = ss(0.6, 0.8, t)
Ft2 = [q[::-1] for q in Ft] if np.cross(Pt[Ft[5][1]] - Pt[Ft[5][0]], Pt[Ft[5][2]] - Pt[Ft[5][0]])[2] > 0 else Ft
add(
    "tail",
    "outfit",
    Pt,
    Ft2,
    wt,
    3,
    flipuv(ut, Ft, Ft2),
    np.stack([1 - np.abs(2 * ((axt[:, 0] * 2.6 + 0.3 * t) % 1) - 1), t], 1),
)
parts[-1]["two"] = 1
TAIL = [tail0 + [0, 0.9 - 5 * k, -0.02 - 0.1 * k] for k in (0.12, 0.42, 0.70, 0.98)]
# tunic hidden well under the shawl is dropped
T_ = next(p for p in parts if p["name"] == "tunic")
KS = cKDTree(SP[:, 6:-4].reshape(-1, 3))
cen_ = np.array([T_["P"][q].mean(0) for q in T_["F"]])
keep_ = ~((KS.query(cen_)[0] < 0.20) & (cen_[:, 1] > 3.9))
KA = cKDTree(P)
dq, iq = KA.query(T_["P"])
off_ = T_["P"] - P[iq]
dn = (off_ * n[iq]).sum(1)
lat = np.linalg.norm(off_ - n[iq] * dn[:, None], axis=1)
T_["P"] = T_["P"] - n[iq] * (np.maximum(dn + 0.10, 0) * ss(0.42, 0.22, lat) * (np.abs(dn) < 0.7))[:, None]
Fk = [q for q, k in zip(T_["F"], keep_) if k]
u_ = np.unique(np.concatenate([np.array(q) for q in Fk]))
m_ = -np.ones(len(T_["P"]), int)
m_[u_] = np.arange(len(u_))
T_.update(P=T_["P"][u_], w=T_["w"][u_], aux=T_["aux"][u_], F=[m_[q].tolist() for q in Fk])
# brooch
iu = int(round(phb / (2 * np.pi) * nu))
bp = SP[iu, 9]
bn = vnormals(P, tris(F2)).reshape(nu, nv, 3)[iu - 3 : iu + 4, 8:13].mean((0, 1))
bn /= np.linalg.norm(bn)
R = frame(bn)
bw = np.zeros(len(BN), "f4")
bw[BI["spine_03"]] = 1
bp = bp + bn * 0.12


def disc(prof, n, name, pid, mod=None):
    P = []
    F = []
    for r, h in prof:
        for k in range(n):
            a = 2 * np.pi * k / n
            rr = r * (1 + (mod(k) if mod else 0))
            P.append(bp + R @ np.array([rr * np.cos(a), rr * np.sin(a), h]))
    for j in range(len(prof) - 1):
        for k in range(n):
            F.append([j * n + k, j * n + (k + 1) % n, (j + 1) * n + (k + 1) % n, (j + 1) * n + k])
    F.append([(len(prof) - 1) * n + k for k in range(n)])
    P = np.array(P)
    F = orient(P, F, bp - bn * 0.3)
    add(name, "outfit", P, F, np.tile(bw, (len(P), 1)), pid, smart=True)


disc([(0.45, -0.12), (0.46, 0.03), (0.42, 0.08), (0.39, 0.07), (0.38, 0.03)], 16, "brooch", 4)
disc([(0.385, 0.0), (0.38, 0.04), (0.24, 0.045), (0.235, 0.09), (0.215, 0.09)], 14, "brooch_face", 10)
disc([(0.225, -0.02), (0.22, 0.07), (0.17, 0.13), (0.09, 0.165)], 14, "gem", 5)
for k in range(12):
    a = 2 * np.pi * k / 12
    c = bp + R @ np.array([0.30 * np.cos(a), 0.30 * np.sin(a), 0.045])
    dr = R @ np.array([np.cos(a), np.sin(a), 0])
    Pq, Fq, uq = tube([c - dr * 0.07, c + dr * 0.13], [0.026, 0.014], [0.022, 0.014], 4, bn)
    add("ray", "outfit", Pq, orient(Pq, Fq), np.tile(bw, (len(Pq), 1)), 4, smart=True)
# ================= PACK STRAPS (both shoulders, under the shawl) =================
allb = bvh
for s in (1, -1):
    pts = []
    nn = []
    for k in np.linspace(0, 1, 15):
        a = -0.45 + k * (np.pi * 1.28)
        dv = np.array([0, np.sin(a), np.cos(a)])
        x = s * (1.02 + 0.10 * np.cos(a))
        o = np.array([x, 3.35, 0.1])
        hh = bvh.ray_cast(Vector(o + dv * 5), Vector(-dv), 5)
        p = np.array(hh[0]) if hh[0] else o + dv
        pts.append(p + dv * 0.23)
        nn.append(dv)
    Pq, Fq, uq = tube(pts, 0.17, 0.05, 4, np.array(nn))
    q = tris(Fq[:-2])
    nr = np.cross(Pq[q[:, 1]] - Pq[q[:, 0]], Pq[q[:, 2]] - Pq[q[:, 0]])
    if (nr * (Pq[q].mean(1) - np.array(pts)[np.repeat(np.arange(14), 8)])).sum() < 0:
        Fq = [k[::-1] for k in Fq]
        uq = [k[::-1] for k in uq]
    dq, iq = KA.query(Pq)
    off_ = Pq - P[iq]
    dn = (off_ * n[iq]).sum(1)
    lat = np.linalg.norm(off_ - n[iq] * dn[:, None], axis=1)
    Pq = Pq - n[iq] * (np.maximum(dn + 0.09, 0) * ss(0.55, 0.30, lat) * (np.abs(dn) < 0.8))[:, None]
    w = near_w(Pq, 8)
    w[:, BI["upperarm_l"]] *= 0.3
    w[:, BI["upperarm_r"]] *= 0.3
    w /= w.sum(1, keepdims=True)
    add("packstrap", "outfit", Pq, Fq, w, 2, uq)

# copper studs on both upper sleeves
TT = BVHTree.FromPolygons([Vector(p) for p in T_["P"]], T_["F"])
for s in (1, -1):
    for y_, z_ in ((3.55, 0.55), (3.18, 0.62)):
        hh = TT.ray_cast(Vector((s * (2.35 if y_ > 3.3 else 2.68), y_, 3)), Vector((0, 0, -1)))
        if hh[0]:
            bp = np.array(hh[0])
            bn = np.array(hh[1])
            R = frame(bn)
            bw = near_w(bp[None], 4)[0]
            disc([(0.075, -0.02), (0.07, 0.03), (0.035, 0.055)], 6, "stud", 4)
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "hair.py")).read())  # shares this file's helpers
