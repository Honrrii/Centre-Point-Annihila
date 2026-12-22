# ================= HAIR: sculpted locks, laid after the four headshots =================
HC = np.array([-0.02, 7.62, 0.18])
HR = np.array([1.12, 1.02, 1.30])


def onhair(p, h=0.0):
    d = (np.array(p, float) - HC) / HR
    return HC + d / np.linalg.norm(d) * (1 + h) * HR


def crom(pts, n):
    p = np.array(pts, float)
    t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1) ** 0.5)]
    return CubicSpline(t / t[-1], p, bc_type="natural")(np.linspace(0, 1, n))


LK = 0
# The locks were drawn around a larger skull; draw them in to hers.
SNUG, SNUG_AT = np.array([0.94, 0.95, 0.95]), np.array([0, 7.45, 0.25])
snug = lambda P: (np.asarray(P, float) - SNUG_AT) * SNUG + SNUG_AT + rig


def lock(
    pts,
    w,
    th,
    n=11,
    col=None,
    cen=HC,
    root=0.45,
    tip=0.12,
    peak=0.45,
    bones=None,
    seg=7,
    twist=0.0,
    pid=30,
    mirror=False,
    hug=None,
):
    global LK
    C = crom(pts, n)
    s = np.linspace(0, 1, n)
    if hug is not None:
        for k in range(1, n - 1):
            C[k] = onhair(C[k], hug)
    prof = np.where(
        s < peak,
        root + (1 - root) * np.sin(s / peak * np.pi / 2),
        tip + (1 - tip) * np.cos((s - peak) / (1 - peak) * np.pi / 2) ** 0.8,
    )
    up = C - cen
    up /= np.linalg.norm(up, axis=1, keepdims=True)
    if twist:
        T = np.gradient(C, axis=0)
        T /= np.linalg.norm(T, axis=1, keepdims=True)
        S = np.cross(T, up)
        up = up * np.cos(twist * s)[:, None] + S * np.sin(twist * s)[:, None]
    P, F, uv = tube(C, w * prof, th * (0.35 + 0.65 * prof), seg, up)
    F2 = F
    q = tris(F[:-2])
    nr = np.cross(P[q[:, 1]] - P[q[:, 0]], P[q[:, 2]] - P[q[:, 0]])
    cc = C[np.repeat(np.arange(n - 1), seg * 2)]
    if (nr * (P[q].mean(1) - cc)).sum() < 0:
        F2 = [k[::-1] for k in F]
        uv = [k[::-1] for k in uv]
    c = 3 + LK % 3 if col is None else col
    LK += 1

    # u: 0..1 around the lock -> across the painted strip (top half carries the strands, underside the dark edge)
    def mp(a):
        x = a[0] % 1 if a[0] != 1 else 1.0
        x = 1 - abs(2 * x - 1)
        return [(c + 0.04 + 0.92 * (x)) / 8, 0.03 + 0.94 * a[1]]

    # angle starts at the side; top of the lock is a quarter turn round
    U = []
    for f_, q_ in zip(F2, uv):
        o = []
        for i_, a in zip(f_, q_):
            ang = (i_ % seg) / seg * 2 * np.pi + np.pi / seg
            acr = 0.5 + 0.5 * np.cos(ang)
            o.append([(c + 0.04 + 0.92 * acr) / 8, 0.03 + 0.94 * (i_ // seg) / (n - 1)])
        U.append(o)
    if bones is None:
        W_ = one(len(P), "head")
    else:
        W_ = np.zeros((len(P), len(BN)), "f4")
        t = np.repeat(s, seg)
        ks = bones
        W_[:, BI["head"]] = 1 - ss(ks[0], ks[1], t)
        W_[:, BI["fringe_01"]] = ss(ks[0], ks[1], t) * (1 - ss(ks[1], ks[2], t))
        W_[:, BI["fringe_02"]] = ss(ks[1], ks[2], t) * (1 - ss(ks[2], ks[3], t))
        W_[:, BI["fringe_03"]] = ss(ks[2], ks[3], t)
    aux = np.stack([np.repeat(s, seg), np.tile(np.sin(np.arange(seg) / seg * 2 * np.pi + np.pi / seg), n)], 1)
    add("lock", "hair", snug(P), F2, W_, pid, U, aux)


# --- dark under-shell so no scalp shows between locks
def shell(u, t):
    a = u * 2 * np.pi
    e = np.pi / 2 - t * np.radians(152)
    d = np.array([np.cos(a) * np.cos(e), np.sin(e), np.sin(a) * np.cos(e)])
    p = HC + d * HR * 0.95
    # hairline: lift the front edge, keep the nape
    lim = 7.95 if d[2] > 0.35 else (7.15 if d[2] > -0.15 else 6.55)
    lim = np.interp(
        d[2] / max(np.hypot(d[0], d[2]), 1e-3), [-1, -0.4, 0.05, 0.45, 0.75, 1], [6.45, 6.62, 7.12, 7.72, 8.05, 8.18]
    )
    if p[1] < lim:
        k = lim - p[1]
        p[1] = lim - 0.02 * k
        p -= np.array([d[0], 0, d[2]]) * min(0.35, k * 0.8)
    return p


Pq, Fq, uq, ax = grid(28, 10, shell, True)
F2 = orient(Pq, Fq, HC)
add(
    "shell",
    "hair",
    snug(Pq),
    F2,
    one(len(Pq), "head"),
    31,
    flipuv([[[(7 + 0.1 + 0.8 * a) / 8, 0.03 + 0.9 * b] for a, b in q] for q in uq], Fq, F2),
    np.stack([ax[:, 1], ax[:, 1] * 0 - 0.6], 1),
)
PP = np.array([0.42, 8.36, 1.27])  # the parting, over her left brow
BB = np.array([-0.10, 8.50, -0.52])  # where the knot sits
# --- left side: swept back from the parting, over the ear, into the back roll
L = [  # control points after the parting , width, thickness, hug
    (
        [[0.42, 8.42, 1.22], [0.70, 8.42, 0.85], [0.80, 8.55, 0.20], [0.45, 8.62, -0.35], [0.05, 8.55, -0.62]],
        0.20,
        0.13,
    ),
    (
        [[0.44, 8.38, 1.24], [0.82, 8.25, 0.92], [1.02, 8.30, 0.20], [0.80, 8.35, -0.50], [0.25, 8.30, -0.95]],
        0.21,
        0.13,
    ),
    (
        [[0.46, 8.33, 1.26], [0.92, 8.05, 0.95], [1.14, 8.05, 0.20], [1.00, 8.02, -0.60], [0.45, 7.95, -1.15]],
        0.21,
        0.14,
    ),
    (
        [[0.50, 8.28, 1.27], [0.95, 7.88, 0.98], [1.17, 7.80, 0.25], [1.08, 7.70, -0.55], [0.55, 7.55, -1.18]],
        0.20,
        0.14,
    ),
    (
        [[0.55, 8.22, 1.25], [0.96, 7.74, 0.98], [1.15, 7.56, 0.35], [1.10, 7.42, -0.45], [0.62, 7.15, -1.10]],
        0.18,
        0.13,
    ),
    (
        [[0.62, 8.12, 1.22], [0.96, 7.62, 0.95], [1.10, 7.42, 0.45], [1.08, 7.20, -0.35], [0.62, 6.85, -0.92]],
        0.15,
        0.11,
    ),
]
for i, (p, w, t) in enumerate(L):
    lock(p, w, t, 10, hug=0.03 + 0.012 * (i % 2), root=0.55, tip=0.55, peak=0.5)
# fine locks laid over the seams
for p, w in [
    ([[0.46, 8.40, 1.24], [0.86, 8.18, 0.90], [1.10, 8.20, 0.15], [0.92, 8.22, -0.55], [0.35, 8.14, -1.08]], 0.085),
    ([[0.50, 8.32, 1.27], [0.95, 7.97, 0.95], [1.18, 7.93, 0.20], [1.05, 7.88, -0.60], [0.5, 7.75, -1.18]], 0.075),
    ([[0.6, 8.18, 1.25], [0.97, 7.68, 0.95], [1.15, 7.48, 0.35], [1.10, 7.32, -0.42], [0.62, 7.0, -1.02]], 0.07),
]:
    lock(p, w, 0.08, 9, hug=0.12, root=0.5, tip=0.3)
lock(
    [[0.80, 7.90, 1.10], [0.97, 7.48, 0.92], [1.00, 7.12, 0.80], [0.97, 6.86, 0.80]], 0.11, 0.06, 8, tip=0.06, peak=0.3
)  # sideburn
lock([[0.86, 7.80, 1.02], [1.02, 7.45, 0.78], [1.02, 7.22, 0.62], [1.0, 7.05, 0.60]], 0.08, 0.05, 7, tip=0.06, peak=0.3)
# --- crown: from the front hairline up and back to the knot
for i, (x0, z0, x1) in enumerate(
    [
        (0.36, 1.26, 0.22),
        (0.16, 1.33, 0.02),
        (-0.08, 1.36, -0.18),
        (-0.32, 1.34, -0.38),
        (-0.55, 1.26, -0.58),
        (-0.76, 1.12, -0.76),
    ]
):
    y0 = 8.42 - 0.10 * abs(x0 - 0.3) - 0.10 * (i > 3)
    lock(
        [
            [x0 * 1.0, y0, z0],
            [x0 * 1.05, 8.62 - 0.05 * (i > 3), z0 * 0.72],
            [x1 * 1.12, 8.80 - 0.04 * abs(i - 2), 0.25],
            [x1 * 0.7, 8.66, -0.30],
            [-0.08, 8.52, -0.55],
        ],
        0.17,
        0.13,
        11,
        root=0.5,
        tip=0.5,
        hug=0.05 + 0.02 * (i % 2),
        col=[4, 1, 2, 0, 1, 2][i],
    )
# --- right side, behind the fringe, back over the other ear
Rr = [
    ([[-0.55, 8.45, 1.15], [-0.90, 8.32, 0.70], [-1.04, 8.32, 0.05], [-0.75, 8.35, -0.55], [-0.3, 8.3, -0.95]], 0.20),
    ([[-0.72, 8.28, 1.12], [-1.05, 8.08, 0.70], [-1.16, 8.05, 0.05], [-0.98, 8.0, -0.60], [-0.45, 7.95, -1.12]], 0.20),
    ([[-0.80, 8.05, 1.12], [-1.10, 7.82, 0.70], [-1.19, 7.78, 0.10], [-1.05, 7.68, -0.55], [-0.52, 7.55, -1.17]], 0.20),
    ([[-0.88, 7.80, 1.05], [-1.10, 7.60, 0.70], [-1.16, 7.50, 0.20], [-1.08, 7.38, -0.45], [-0.6, 7.15, -1.10]], 0.18),
    ([[-0.92, 7.62, 1.0], [-1.08, 7.44, 0.65], [-1.12, 7.30, 0.20], [-1.05, 7.15, -0.40], [-0.6, 6.85, -0.92]], 0.15),
]
for i, (p, w) in enumerate(Rr):
    lock(p, w, 0.13, 11, hug=0.03 + 0.012 * (i % 2), root=0.55, tip=0.55, peak=0.5)
# --- fringe: the big sweep across the brow and down past her right cheek
Fz = [  # path from the parting; width; thickness; tip; strip. Order and overlap follow the segment view, front lock first
    (
        [
            PP - [0.02, 0.08, -0.02],
            [0.0, 8.20, 1.45],
            [-0.45, 7.95, 1.45],
            [-0.82, 7.52, 1.29],
            [-0.97, 6.95, 1.12],
            [-0.92, 6.38, 1.14],
            [-0.70, 5.78, 1.24],
        ],
        0.17,
        0.10,
        0.04,
        0,
    ),
    (
        [PP, [0.0, 8.33, 1.45], [-0.50, 8.12, 1.43], [-0.93, 7.65, 1.23], [-1.09, 7.08, 1.04], [-1.05, 6.50, 1.04]],
        0.21,
        0.13,
        0.05,
        1,
    ),
    (
        [
            [0.40, 8.42, 1.18],
            [-0.05, 8.47, 1.34],
            [-0.60, 8.25, 1.27],
            [-1.02, 7.72, 1.03],
            [-1.17, 7.02, 0.90],
            [-1.12, 6.28, 0.96],
        ],
        0.17,
        0.11,
        0.05,
        0,
    ),
    (
        [
            [0.36, 8.46, 1.08],
            [-0.10, 8.56, 1.18],
            [-0.66, 8.37, 1.08],
            [-1.07, 7.85, 0.82],
            [-1.18, 7.22, 0.68],
            [-1.16, 6.66, 0.70],
        ],
        0.19,
        0.11,
        0.07,
        2,
    ),
    (
        [
            [0.32, 8.50, 0.94],
            [-0.12, 8.63, 0.98],
            [-0.70, 8.45, 0.85],
            [-1.10, 7.92, 0.56],
            [-1.14, 7.38, 0.36],
            [-1.0, 6.95, 0.10],
        ],
        0.18,
        0.10,
        0.20,
        1,
    ),
    (
        [
            [0.25, 8.54, 0.76],
            [-0.15, 8.69, 0.76],
            [-0.72, 8.52, 0.60],
            [-1.10, 8.02, 0.26],
            [-1.10, 7.45, 0.02],
            [-0.92, 7.0, -0.25],
        ],
        0.19,
        0.10,
        0.25,
        2,
    ),
    ([[-0.66, 7.80, 1.40], [-0.84, 7.42, 1.30], [-0.82, 7.12, 1.24], [-0.64, 6.88, 1.30]], 0.055, 0.04, 0.02, 1),
    ([[-1.10, 7.7, 0.98], [-1.24, 7.1, 0.95], [-1.18, 6.5, 1.0], [-1.40, 6.02, 1.05]], 0.075, 0.045, 0.02, 5),
    ([[-1.12, 7.3, 0.92], [-1.20, 6.75, 0.94], [-1.12, 6.25, 1.02], [-1.26, 5.86, 1.08]], 0.055, 0.04, 0.02, 6),
]
for i, (p, w, t, tip, co) in enumerate(Fz):
    long = i < 6
    lock(
        [np.array(q) for q in p],
        w,
        t,
        13 if long else 9,
        root=0.45 if long else 0.4,
        tip=tip,
        peak=0.42 if long else 0.3,
        cen=HC + [0, -0.1, -0.1],
        bones=((0.55, 0.70, 0.84, 0.97) if i < 4 else None) if long else (0.05, 0.35, 0.65, 0.95),
        col=co,
    )
# hair lying close to the brow behind the fringe, so no daylight shows
for p, w, c in [
    ([[0.44, 8.30, 1.27], [0.0, 8.30, 1.34], [-0.55, 8.05, 1.27], [-0.90, 7.62, 1.06], [-1.0, 7.2, 0.84]], 0.22, 0),
    ([[0.40, 8.18, 1.32], [-0.05, 8.14, 1.39], [-0.5, 7.92, 1.36], [-0.84, 7.52, 1.16], [-0.95, 7.12, 0.94]], 0.14, 0),
    ([[0.46, 8.24, 1.28], [0.62, 8.10, 1.24], [0.78, 7.92, 1.12], [0.90, 7.66, 0.98]], 0.13, 1),
]:
    lock(p, w, 0.08, 10, root=0.6, tip=0.3, col=c)
# and drawn down behind both ears into the roll
for s in (1, -1):
    lock(
        [[1.04 * s, 7.52, 0.20], [1.09 * s, 7.12, -0.14], [1.0 * s, 6.80, -0.55], [0.62 * s, 6.55, -0.98]],
        0.23,
        0.12,
        10,
        root=0.35,
        tip=0.4,
    )
    lock(
        [[1.0 * s, 7.25, 0.05], [1.0 * s, 6.90, -0.22], [0.86 * s, 6.62, -0.58], [0.42 * s, 6.44, -0.95]],
        0.17,
        0.11,
        9,
        root=0.3,
        tip=0.35,
    )
# --- back: a twisted roll gathered up from the nape
# the rolled mass itself
RC = np.array([0, 7.40, -0.62])
RR = np.array([1.02, 1.02, 0.86])


def roll(u, t):
    a = u * 2 * np.pi
    e = np.pi / 2 - t * np.pi
    return RC + RR * 0.88 * np.array([np.cos(a) * np.cos(e), np.sin(e), np.sin(a) * np.cos(e)])


Pq, Fq, uq, ax = grid(16, 9, roll, True)
F2 = orient(Pq, Fq, RC)
add(
    "roll",
    "hair",
    snug(Pq),
    F2,
    one(len(Pq), "head"),
    31,
    flipuv([[[(7 + 0.1 + 0.8 * a) / 8, 0.03 + 0.9 * b] for a, b in q] for q in uq], Fq, F2),
    np.stack([ax[:, 1], ax[:, 1] * 0 - 0.6], 1),
)


def onroll(x, y, h=0.0):
    x /= RR[0]
    y = (y - RC[1]) / RR[1]
    k = x * x + y * y
    if k > 0.97:
        x *= np.sqrt(0.97 / k)
        y *= np.sqrt(0.97 / k)
        k = 0.97
    return RC + RR * (1 + h) * np.array([x, y, -np.sqrt(1 - k)])


# broad S-shaped locks, each tucked under the next, as in the rear headshot (x is her left)
Bk = [
    ([[1.0, 7.35], [0.86, 6.85], [0.45, 6.50], [0.02, 6.46]], 0.27, 0.00),
    ([[-1.0, 7.35], [-0.86, 6.85], [-0.45, 6.52], [0.0, 6.50]], 0.27, 0.01),
    ([[0.98, 7.75], [0.74, 7.15], [0.36, 6.82], [-0.08, 6.72]], 0.29, 0.05),
    ([[-0.98, 7.80], [-0.82, 7.25], [-0.45, 6.90], [-0.10, 6.60]], 0.28, 0.04),
    ([[0.92, 8.05], [0.62, 7.62], [0.28, 7.22], [-0.12, 7.00], [-0.42, 6.72]], 0.30, 0.09),
    ([[-0.90, 8.10], [-0.74, 7.70], [-0.55, 7.30], [-0.42, 6.92]], 0.27, 0.08),
    ([[0.70, 8.30], [0.38, 8.02], [0.05, 7.62], [-0.28, 7.32], [-0.60, 7.10]], 0.31, 0.13),
    ([[-0.62, 8.35], [-0.60, 8.05], [-0.42, 7.70], [-0.22, 7.38]], 0.26, 0.12),
    ([[0.35, 8.45], [0.10, 8.20], [-0.12, 7.92], [-0.16, 7.55], [0.02, 7.22]], 0.24, 0.17),
]
for i, (p, w, hh) in enumerate(Bk):
    lock([onroll(x, y, hh) for x, y in p], w, 0.17, 13, cen=RC, root=0.10, tip=0.14, peak=0.48)
    # a finer lock rides on each, so the roll reads as gathered hair
    q = np.array(p) + [0.07 * (1 if i % 2 else -1), 0.05]
    lock([onroll(x, y, hh + 0.10) for x, y in q], w * 0.36, 0.09, 12, cen=RC, root=0.10, tip=0.10, peak=0.5)
# --- the knot
KC = np.array([-0.10, 8.86, -0.50])
KR = np.array([0.62, 0.46, 0.66])


def ks(u, t):
    a = u * 2 * np.pi
    e = np.pi / 2 - t * np.pi * 0.97
    return KC + KR * 0.86 * np.array([np.cos(a) * np.cos(e), np.sin(e), np.sin(a) * np.cos(e)])


Pq, Fq, uq, ax = grid(14, 8, ks, True)
F2 = orient(Pq, Fq, KC)
add(
    "knot",
    "hair",
    snug(Pq),
    F2,
    one(len(Pq), "head"),
    31,
    flipuv([[[(7 + 0.1 + 0.8 * a) / 8, 0.03 + 0.9 * b] for a, b in q] for q in uq], Fq, F2),
    np.stack([ax[:, 1], ax[:, 1] * 0 - 0.6], 1),
)
for i in range(9):
    a0 = i / 9 * 2 * np.pi
    pts = []
    for t in np.linspace(0, 1, 6):
        a = a0 + t * 2.5
        e = np.radians(-46 + t * 122)
        r = 1.0 + 0.03 * (i % 2)
        pts.append(KC + KR * r * np.array([np.cos(a) * np.cos(e), np.sin(e), np.sin(a) * np.cos(e)]))
    lock(pts, 0.23, 0.12, 9, cen=KC, root=0.7, tip=0.25, peak=0.38)
bd = [
    KC + np.array([0.52 * np.cos(a), -0.30 + 0.05 * np.sin(a), 0.56 * np.sin(a)]) for a in np.linspace(0, 2 * np.pi, 16)
]
lock(bd, 0.075, 0.07, 14, cen=KC + [0, -0.1, 0], root=0.9, tip=0.9, col=7, pid=32)
# --- flyaways
for p in [
    [[0.10, 9.05, 0.05], [0.35, 9.22, 0.0], [0.62, 9.10, -0.05]],
    [[-0.4, 9.05, -0.9], [-0.25, 9.15, -1.25], [0.05, 8.9, -1.35]],
    [[0.4, 8.85, -1.0], [0.62, 8.6, -1.3], [0.7, 8.2, -1.4]],
    [[-0.62, 8.75, -0.8], [-0.95, 8.6, -1.1], [-1.1, 8.2, -1.1]],
    [[0.5, 8.2, -1.2], [0.75, 7.8, -1.45], [0.6, 7.4, -1.6]],
    [[-0.6, 7.9, -1.2], [-0.8, 7.5, -1.45], [-0.72, 7.1, -1.5]],
    [[0.2, 6.5, -1.0], [0.35, 6.2, -1.1], [0.3, 6.0, -1.02]],
    [[-0.3, 6.5, -1.0], [-0.42, 6.22, -1.08], [-0.36, 6.02, -0.95]],
    [[-0.5, 8.6, 1.3], [-0.9, 8.75, 1.2], [-1.25, 8.45, 1.05]],
    [[0.98, 7.1, -0.1], [1.02, 6.75, -0.35], [0.86, 6.45, -0.6]],
]:
    lock(p, 0.028, 0.02, 6, tip=0.05, seg=3, col=6, peak=0.3, pid=33)
FR = [
    snug(q)
    for q in ([-0.95, 7.45, 1.20], [-1.05, 7.0, 1.08], [-1.02, 6.5, 1.06], [-0.85, 5.90, 1.16])
]
