"""Anatomy on top of the base mesh: muscles, bony points and a crisper surface.

A muscle is a swelling on one limb, given by where it sits along the bone (0 the
upper joint, 1 the lower), the angle around it (degrees; 0 outward, 90 front,
180 toward the body, -90 back), how far it spreads both ways, and its height as
a share of the limb's radius. The same table swells the mesh and tells the
painter where light and shade belong, so the two always agree.
"""
import numpy as np

from heads import G, tris

MUSCLES = {
    "upperarm": [
        (0.16, 5, 0.17, 62, 0.20),  # deltoid
        (0.60, 92, 0.18, 40, 0.19),  # biceps
        (0.44, -98, 0.22, 38, 0.13),  # triceps, long head
        (0.52, -48, 0.17, 26, 0.10),  # triceps, outer head
        (0.36, 34, 0.07, 26, -0.07),  # the notch under the deltoid
        (0.99, -92, 0.045, 30, 0.12),  # elbow
        (0.93, 92, 0.05, 45, -0.06),  # crook of the arm
    ],
    "lowerarm": [
        (0.20, 38, 0.17, 38, 0.20),  # brachioradialis
        (0.27, 150, 0.20, 44, 0.12),  # flexors
        (0.28, -62, 0.18, 34, 0.12),  # extensors
        (0.36, -98, 0.36, 11, -0.06),  # groove along the ulna
        (0.95, -40, 0.035, 26, 0.13),  # wrist bone
    ],
    "thigh": [
        (0.42, 92, 0.24, 34, 0.09),
        (0.60, 32, 0.22, 34, 0.09),  # outer quadriceps
        (0.82, 138, 0.10, 34, 0.12),  # the teardrop above the knee
        (0.55, -92, 0.24, 46, 0.09),  # hamstrings
        (0.14, -80, 0.13, 60, 0.07),
    ],
    "calf": [
        (0.02, 92, 0.045, 34, 0.12),  # kneecap
        (0.115, 92, 0.03, 40, -0.06),
        (0.25, -118, 0.14, 34, 0.17),  # calf, inner head
        (0.21, -58, 0.13, 34, 0.14),  # calf, outer head
        (0.27, -90, 0.13, 9, -0.05),
        (0.45, 52, 0.26, 26, 0.06),  # beside the shin
        (0.94, 0, 0.03, 26, 0.12),  # ankle bones
        (0.92, 180, 0.03, 26, 0.12),
    ],
}


def around(P, J, bone, side):
    """Where points lie on a limb: along it, around it, and how far from it."""
    a, b = J[f"{bone}_{side}"]
    b = J[{"upperarm": "lowerarm", "lowerarm": "hand", "thigh": "calf", "calf": "foot"}[bone] + "_" + side][0]
    L = np.linalg.norm(b - a)
    ax = (b - a) / L
    out = np.array([1.0 if side == "l" else -1.0, 0.9 if "arm" in bone else 0.0, 0.0])
    out -= ax * (out @ ax)
    out /= np.linalg.norm(out)
    front = np.array([0, 0, 1.0]) - ax * ax[2]
    front -= out * (front @ out)
    front /= np.linalg.norm(front)
    q = P - a
    t = (q @ ax) / L
    r = q - (q @ ax)[..., None] * ax
    d = np.linalg.norm(r, axis=-1)
    return t, np.degrees(np.arctan2(r @ front, r @ out)), r / (d[..., None] + 1e-9), d


def swell(bone, t, a):
    out = np.zeros_like(t)
    for tc, ac, tw, aw, h in MUSCLES[bone]:
        da = (a - ac + 180) % 360 - 180
        out += h * np.exp(-(((t - tc) / tw) ** 2) - (da / aw) ** 2)
    return out


def flex(U, J, skin, order, amount):
    """The mesh with its muscles raised; skin weights keep each on its own limb."""
    out = U.copy()
    for bone in MUSCLES:
        for s in "lr":
            t, a, n, d = around(U, J, bone, s)
            near = {"upperarm": ("clavicle", "lowerarm"), "lowerarm": ("upperarm", "hand"), "thigh": ("pelvis", "calf"), "calf": ("thigh", "foot")}[bone]
            w = skin[:, order.index(f"{bone}_{s}")].copy()
            for m in near:
                m = m if m == "pelvis" else f"{m}_{s}"
                w += 0.6 * skin[:, order.index(m)] * (np.abs(t - 0.5) < 0.62)
            w = np.clip(w, 0, 1) * (t > -0.15) * (t < 1.12)
            out += n * (amount * w * swell(bone, t, a) * np.minimum(d, 0.09 * d.max() + 0.12))[:, None]
    return out


_E = None


def sharpen(U, amount, reach=14, cap=0.004):
    """Push every crease and ridge of the bare body further, the way a painter
    cuts planes: what differs from a smoothed copy is exaggerated, by no more than `cap`."""
    global _E
    ids = np.unique(np.concatenate([np.array(q) for q in G["body"]]))
    if _E is None:
        from scipy.sparse import coo_matrix

        E = np.unique(np.sort(np.array([[a, b] for q in G["body"] for a, b in zip(q, list(q[1:]) + [q[0]])]), 1), axis=0)
        A = coo_matrix((np.ones(2 * len(E)), (np.r_[E[:, 0], E[:, 1]], np.r_[E[:, 1], E[:, 0]])), shape=(len(U), len(U))).tocsr()
        _E = A, np.maximum(np.asarray(A.sum(1)).ravel(), 1)[:, None]
    A, k = _E
    S = U.copy()
    for _ in range(reach):
        S[ids] = (0.5 * S + 0.5 * (A @ S) / k)[ids]
    d = U - S
    size = np.linalg.norm(d, axis=1, keepdims=True)
    out = U.copy()
    out[ids] += (d * amount * cap / np.maximum(size * amount, cap))[ids]
    return out


def tone(P, J, size):
    """For the painter: how far each texel stands out (+) or sits in a hollow (-),
    and how close it is to a knuckle, a tendon and a nail."""
    f = P.reshape(-1, 3)
    raised, best = np.zeros(len(f)), np.full(len(f), 9.0)
    for bone in MUSCLES:
        for s in "lr":
            t, a, _, d = around(f, J, bone, s)
            far = d + np.maximum(0, np.maximum(-t, t - 1)) * 0.6
            hit = (far < best) & (t > -0.1) & (t < 1.06) & (f[:, 0] * (1 if s == "l" else -1) > 0)
            raised[hit], best[hit] = swell(bone, t[hit], a[hit]), far[hit]
    knuckle, tendon, nail = np.zeros(len(f)), np.zeros(len(f)), np.zeros(len(f))

    def segment(a, b):
        t = np.clip(((f - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
        return np.linalg.norm(f - a - t[:, None] * (b - a), axis=1), t

    for s in "lr":
        g = {k: J[f"{k}_{s}"] for k in ["hand"] + [f"{q}_0{i}" for q in ("index", "middle", "ring", "pinky", "thumb") for i in (1, 2, 3)]}
        back = np.cross(g["index_01"][0] - g["hand"][0], g["pinky_01"][0] - g["hand"][0])
        back *= np.sign(back[1]) / np.linalg.norm(back)
        for q in ("index", "middle", "ring", "pinky", "thumb"):
            for i in (1, 2, 3):
                c = g[f"{q}_0{i}"][0] + back * 0.009 * size
                knuckle = np.maximum(knuckle, np.exp(-((np.linalg.norm(f - c, axis=1) / (0.0095 * size)) ** 2)))
            tip = g[f"{q}_03"][1]
            along = tip - g[f"{q}_03"][0]
            along /= np.linalg.norm(along)
            c = tip - along * 0.010 * size + back * 0.006 * size
            nail = np.maximum(nail, np.exp(-((np.linalg.norm(f - c, axis=1) / (0.0068 * size)) ** 4)))
            if q != "thumb":
                d, t = segment(g["hand"][0] + back * 0.012 * size, g[f"{q}_01"][0] + back * 0.012 * size)
                tendon = np.maximum(tendon, np.exp(-((d / (0.0050 * size)) ** 2)) * np.sin(np.pi * np.clip(t, 0.05, 1)) ** 0.5)
    return [x.reshape(P.shape[:-1]) for x in (raised, knuckle, tendon, nail)]
