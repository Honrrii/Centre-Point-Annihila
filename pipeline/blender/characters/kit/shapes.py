"""What the character creator's face sliders move.

Every shape is one set of offsets, worn by adding -1..1 of it: 0 is the head as
it was modelled. People's shapes are MakeHuman (CC0) targets; animals' are
fields drawn over their own skulls. Hair, beards, hats, horns, fur and the
bones inside follow the same offsets, so nothing is left behind.

Heads of one kin share a file: OUT/kit.json "shapes": {kin: {shape: {pieces,
eye}}}, and "hair" for everything that sits on a person's head by its fit.
"""
import numpy as np
from scipy.spatial import cKDTree

import faces
import lashes
from heads import G as MH, canonical, ss
from rast import tris, vnormals

# ------------------------------------------------------------------- people
# shape: {target pair: weight}; "a|b" is what +1 and -1 pull toward
PEOPLE = {
    "head_width": {"head/head-scale-horiz-incr|head/head-scale-horiz-decr": 0.75},
    "head_length": {"head/head-scale-depth-incr|head/head-scale-depth-decr": 0.8},
    "head_height": {"head/head-scale-vert-incr|head/head-scale-vert-decr": 0.7},
    "head_shape": {"head/head-square|head/head-oval": 0.8},
    "forehead_height": {"forehead/forehead-scale-vert-incr|forehead/forehead-scale-vert-decr": 0.4},
    "forehead_curve": {"forehead/forehead-nubian-incr|forehead/forehead-nubian-decr": 0.24},
    "temple_width": {"forehead/forehead-temple-incr|forehead/forehead-temple-decr": 1.2},
    "cheekbone_height": {"cheek/l-cheek-trans-up|cheek/l-cheek-trans-down": 1.35},
    "cheekbone_width": {"cheek/l-cheek-bones-incr|cheek/l-cheek-bones-decr": 1.6},
    "cheek_fullness": {"cheek/l-cheek-volume-incr|cheek/l-cheek-volume-decr": 1.0, "cheek/l-cheek-inner-incr|cheek/l-cheek-inner-decr": 0.5, "head/head-fat-incr|head/head-fat-decr": 0.25},
    "jaw_width": {"chin/chin-width-incr|chin/chin-width-decr": 1.2},
    "jaw_angle": {"chin/chin-bones-incr|chin/chin-bones-decr": 1.0},
    "chin_length": {"chin/chin-height-incr|chin/chin-height-decr": 0.9},
    "chin_width": {},
    "chin_forward": {"chin/chin-prominent-incr|chin/chin-prominent-decr": 1.0},
    "underbite": {"chin/chin-prognathism-incr|chin/chin-prognathism-decr": 0.7},
    "eye_size": {"eyes/l-eye-scale-incr|eyes/l-eye-scale-decr": 1.2},
    "eye_open": {"eyes/l-eye-height2-incr|eyes/l-eye-height2-decr": 1.1, "eyes/l-eye-height1-incr|eyes/l-eye-height1-decr": 0.8, "eyes/l-eye-height3-incr|eyes/l-eye-height3-decr": 0.8},
    "eye_spacing": {"eyes/l-eye-trans-out|eyes/l-eye-trans-in": 1.15},
    "eye_height": {"eyes/l-eye-trans-up|eyes/l-eye-trans-down": 0.8},
    "eye_depth": {},
    "eye_tilt": {"eyes/l-eye-corner2-up|eyes/l-eye-corner2-down": 1.25},
    "eyelid": {"eyes/l-eye-eyefold-down|eyes/l-eye-eyefold-up": 1.4},
    "brow_height": {"eyebrows/eyebrows-trans-up|eyebrows/eyebrows-trans-down": 0.9},
    "brow_depth": {"eyebrows/eyebrows-trans-forward|eyebrows/eyebrows-trans-backward": 1.0},
    "brow_tilt": {"eyebrows/eyebrows-angle-up|eyebrows/eyebrows-angle-down": 1.1},
    "nose_bridge": {"nose/nose-greek-incr|nose/nose-greek-decr": 1.8},
    "nose_hump": {"nose/nose-hump-incr|nose/nose-hump-decr": 1.7},
    "nose_width": {"nose/nose-scale-horiz-incr|nose/nose-scale-horiz-decr": 1.5},
    "nose_length": {"nose/nose-scale-vert-incr|nose/nose-scale-vert-decr": 0.9},
    "nose_forward": {"nose/nose-scale-depth-incr|nose/nose-scale-depth-decr": 0.9},
    "nose_tip": {"nose/nose-point-up|nose/nose-point-down": 1.0},
    "nostril_width": {"nose/nose-flaring-incr|nose/nose-flaring-decr": 1.5},
    "lip_thickness": {"mouth/mouth-upperlip-volume-incr|mouth/mouth-upperlip-volume-decr": 1.5, "mouth/mouth-lowerlip-volume-incr|mouth/mouth-lowerlip-volume-decr": 1.5},
    "mouth_width": {"mouth/mouth-scale-horiz-incr|mouth/mouth-scale-horiz-decr": 1.15},
    "mouth_height": {"mouth/mouth-trans-up|mouth/mouth-trans-down": 0.6},
    "mouth_corners": {"mouth/mouth-angles-up|mouth/mouth-angles-down": 1.1},
    "ear_size": {"ears/l-ear-scale-incr|ears/l-ear-scale-decr": 0.9},
    "ear_turn": {"ears/l-ear-wing-incr|ears/l-ear-wing-decr": 0.9},
}
KIN_FACE = {"human": "f_soft", "elf": "elf_f", "dwarf": "dwarf_m", "orc": "orc_m", "goblin": "goblin_m", "lamia": "lamia_f", "ember": "ember_f"}
SEEN = 0.03  # a slider that moves nothing further than 3 mm is no slider
LEAST = 0.0012  # smaller offsets are not worth keeping


def eyeball(U, s):
    p = U[np.unique(np.concatenate([np.array(k) for k in MH[f"helper-{s}-eye"]]))]
    return (p.min(0) + p.max(0)) / 2, np.ptp(p[:, 0]) / 2 * 0.985


def people_offsets(name):
    """shape -> (offset of every vertex, {side: eye offset and growth})"""
    base, out = faces_offsets(lambda extra: faces.moved(name, extra))
    kin = name.split("_")[0]
    if kin in ("elf", "goblin"):
        still = {s: [0.0] * 4 for s in "lr"}
        out["ear_shape"] = leaf(base, *faces.EARS[kin]), still
    return base, out


def leaf(U, out, up, back):
    """A long ear that swells in the middle and draws to a fine tip, like a leaf."""
    N = canonical()
    D = np.zeros_like(U)
    for s in (1, -1):
        on = ss(0.80, 0.90, N[:, 0] * s) * (N[:, 1] > 6.75) * (N[:, 1] < 7.75) * (np.abs(N[:, 2]) < 0.55)
        k = np.flatnonzero(on > 0)
        P = U[k]
        tip = P[np.argmax(P @ [s * out, up, back])]
        root = P[np.argsort(P[:, 1])[:12]].mean(0)
        L = np.linalg.norm(tip - root)
        ax = (tip - root) / L
        t = (P - root) @ ax / L
        side = P - root - (t * L)[:, None] * ax
        # its two rims at every height, and how wide a leaf would be there
        steps = np.linspace(0.1, 1, 10)
        near = [side[np.argsort(np.abs(t - x))[:9]] for x in steps]
        mid = np.array([(q.min(0) + q.max(0)) / 2 for q in near])
        half = np.array([np.linalg.norm(q.max(0) - q.min(0)) / 2 for q in near])
        want = half.max() * np.array([0.95, 1.0, 1.10, 1.22, 1.25, 1.12, 0.86, 0.54, 0.24, 0.02])
        grow = np.interp(t, steps, np.clip(want / half, 0.3, 1.75) - 1)
        c = np.stack([np.interp(t, steps, mid[:, a]) for a in range(3)], 1)
        D[k] = ((side - c) * grow[:, None] + ax * (0.06 * ss(0.8, 1, t))[:, None]) * on[k][:, None]
    return D


def faces_offsets(with_, base=None):
    """The same for any head on MakeHuman's body: `with_` gives it with more targets."""
    N = canonical()
    keep = ss(5.75, 6.30, N[:, 1])[:, None]  # the neck stays joined to its body
    base = with_({}) if base is None else base
    eyes = {s: eyeball(base, s) for s in "lr"}
    out = {}
    for id_, pairs in PEOPLE.items():
        D = np.zeros_like(base)
        for pair, a in pairs.items():
            up, down = pair.split("|")
            D += 0.5 * (with_({up: a}) - with_({down: a}))
        x, y, z = N.T
        if id_ == "chin_width":
            D[:, 0] = 0.34 * base[:, 0] * ss(6.52, 6.26, y) * ss(0.35, 0.8, z)
        if id_ == "eye_depth":
            for s in "lr":
                c = eyes[s][0]
                D[:, 2] -= 0.055 * np.exp(-((np.linalg.norm(base - c, axis=1) / 0.30) ** 4))
        D = D * keep
        grown = {s: eyeball(base + D, s) for s in "lr"}
        out[id_] = D, {s: [*(grown[s][0] - eyes[s][0]), grown[s][1] - eyes[s][1]] for s in "lr"}
    return base, out


def carried(points, offsets, tree, k=10, near=0.35, far=1.1):
    """Offsets of a head at points a little off its surface."""
    d, i = tree.query(points, k=k)
    w = 1 / (d + 0.05) ** 2
    w /= w.sum(1, keepdims=True)
    return np.einsum("ij,ijk->ik", w, offsets[i]) * ss(far, near, d[:, :1])


# ------------------------------------------------------------------- animals
class Beast:
    """The landmarks of one species' head, and its fields."""

    def __init__(o, name, h, V):
        o.name, o.h, o.tree, o.V = name, h, cKDTree(V), V
        mid = V[(np.abs(V[:, 0]) < 0.2) & (V[:, 1] > 6.3) & (V[:, 1] < 7.4)]
        o.tip = mid[np.argmax(mid[:, 2])]
        o.root = h.eye[2] + 0.12  # where the muzzle leaves the face
        o.bases, o.roots, o.first = [], [], []

    def away(o, P):
        """From the skin outward: the length of a lock at each point of it."""
        d, i = o.tree.query(P, k=6)
        return P - o.V[i].mean(1), d[:, 0]

    def eye_near(o, P):
        c = o.h.eye * np.stack([np.where(P[:, 0] < 0, -1.0, 1.0), np.ones(len(P)), np.ones(len(P))], 1)
        d = np.linalg.norm(P - c, axis=1)
        return c, np.exp(-((d / (o.h.r * 2.0)) ** 4))

    def ears(o, P, part):
        """(root, how much a point belongs to an ear)"""
        root = o.h.ears[0][0][:12].mean(0)
        side = np.where(P[:, 0] < 0, -1.0, 1.0)
        c = np.stack([side * root[0], np.full(len(P), root[1]), np.full(len(P), root[2])], 1)
        if part == "ears":
            return c, np.ones(len(P))
        tip = o.h.ears[0][0][-12:].mean(0)
        ax = tip - root
        L = np.linalg.norm(ax)
        r = (P - c) * np.stack([side, np.ones(len(P)), np.ones(len(P))], 1)
        t = r @ ax / L**2
        off = np.linalg.norm(r - t[:, None] * ax, axis=1)
        return c, ss(0.55, 0.85, t) * ss(0.5, 0.3, off) * (part in ("fur", "light"))

    def fields(o):
        h, name = o.h, o.name
        e, r = h.eye, h.r
        up = lambda P: ss(5.9, 6.6, P[:, 1])
        sg = lambda P: np.where(P[:, 0] < 0, -1.0, 1.0)
        vec = lambda x, y, z: np.stack([x, y, z], 1)
        front = lambda P: ss(o.root, o.tip[2], P[:, 2]) * ss(6.0, 6.5, P[:, 1]) * ss(8.0, 7.6, P[:, 1])
        blob = lambda P, c, R: np.exp(-(((np.abs(P[:, 0]) - c[0]) / R[0]) ** 2) - ((P[:, 1] - c[1]) / R[1]) ** 2 - ((P[:, 2] - c[2]) / R[2]) ** 2)
        F = {}
        F["head_width"] = lambda P, q: vec(0.13 * P[:, 0] * up(P), 0 * P[:, 0], 0 * P[:, 0])
        F["head_height"] = lambda P, q: vec(0 * P[:, 0], 0.13 * np.maximum(P[:, 1] - e[1] - 0.1, 0), 0 * P[:, 0])
        F["head_length"] = lambda P, q: vec(0 * P[:, 0], 0 * P[:, 0], 0.21 * np.minimum(P[:, 2] - 0.1, 0) * up(P))
        F["cheek_fullness"] = lambda P, q: (lambda w: vec(0.16 * sg(P) * w, -0.02 * w, 0.05 * w))(blob(P, (0.55, e[1] - 0.38, 0.35), (0.40, 0.34, 0.45)))
        F["eye_spacing"] = lambda P, q: vec(0.072 * sg(P) * o.eye_near(P)[1], 0 * P[:, 0], 0 * P[:, 0])
        F["eye_height"] = lambda P, q: vec(0 * P[:, 0], 0.075 * o.eye_near(P)[1], 0 * P[:, 0])
        F["eye_size"] = lambda P, q: (lambda c, w: 0.25 * (P - c) * w[:, None])(*o.eye_near(P))
        if name not in ("mushroom", "construct"):
            F["jaw_width"] = lambda P, q: vec(0.33 * P[:, 0] * ss(e[1] - 0.20, e[1] - 0.55, P[:, 1]) * ss(5.9, 6.4, P[:, 1]) * ss(0.0, 0.35, P[:, 2]), 0 * P[:, 0], 0 * P[:, 0])
            F["brow_depth"] = lambda P, q: (lambda w: vec(0.04 * sg(P) * w, 0.02 * w, 0.125 * w))(blob(P, (e[0] * 0.95, e[1] + r * 1.25, e[2] + 0.03), (0.26, 0.13, 0.30)))
            F["brow_height"] = lambda P, q: vec(0 * P[:, 0], 0.105 * blob(P, (e[0] * 0.95, e[1] + r * 1.35, e[2] + 0.03), (0.30, 0.18, 0.35)), 0 * P[:, 0])
            F["neck_fur"] = None
        if name == "strixis":
            beak = lambda P: ss(0.24, 0.12, np.abs(P[:, 0])) * ss(0.86, 1.10, P[:, 2]) * ss(7.25, 7.05, P[:, 1]) * ss(6.4, 6.6, P[:, 1])
            F["beak_length"] = lambda P, q: vec(0 * P[:, 0], -0.14 * beak(P) * ss(7.15, 6.75, P[:, 1]), 0.21 * beak(P))
            F["beak_curve"] = lambda P, q: (lambda w: vec(0 * w, -0.12 * w, -0.12 * w))(beak(P) * ss(6.98, 6.72, P[:, 1]))
            F["beak_width"] = lambda P, q: vec(0.55 * P[:, 0] * ss(0.22, 0.14, np.abs(P[:, 0])) * ss(0.84, 0.95, P[:, 2]) * ss(7.3, 7.1, P[:, 1]) * ss(6.4, 6.6, P[:, 1]), 0 * P[:, 0], 0 * P[:, 0])
            F["disc_size"] = lambda P, q: (lambda w: vec(0.13 * (P[:, 0] - sg(P) * 0.3) * w, 0.13 * (P[:, 1] - 7.2) * w, 0 * w))(ss(0.15, 0.4, P[:, 2]) * ss(0.45, 0.70, np.hypot(np.abs(P[:, 0]) - 0.36, P[:, 1] - 7.22)) * ss(6.2, 6.5, P[:, 1]))
        elif name not in ("mushroom", "construct"):
            F["muzzle_length"] = lambda P, q: vec(0 * P[:, 0], 0 * P[:, 0], 0.31 * (o.tip[2] - o.root) * front(P) * (q not in ("horns", "ears")))
            F["muzzle_width"] = lambda P, q: vec(0.34 * P[:, 0] * front(P) ** 0.5 * (q not in ("horns", "ears")), 0 * P[:, 0], 0 * P[:, 0])
            F["muzzle_height"] = lambda P, q: vec(0 * P[:, 0], 0.32 * (P[:, 1] - 6.85) * front(P) ** 0.5 * (q not in ("horns", "ears")), 0 * P[:, 0])
            F["nose_size"] = lambda P, q: 0.48 * (P - o.tip * [0, 1, 1] + [0, 0, 0.08]) * (blob(P, (0, o.tip[1], o.tip[2] - 0.03), (0.30, 0.20, 0.16)) * (q == "head"))[:, None]
            F["nose_bridge"] = lambda P, q: vec(0 * P[:, 0], 0.12 * blob(P, (0, e[1] + 0.02, (o.root + o.tip[2]) / 2 - 0.05), (0.24, 0.26, 0.34)), 0 * P[:, 0])
            F["chin_length"] = lambda P, q: vec(0 * P[:, 0], -0.15 * blob(P, (0, 6.62, o.tip[2] - 0.25), (0.30, 0.18, 0.35)), 0 * P[:, 0])
        if name in ("lynx", "otter"):
            F["whisker_pads"] = lambda P, q: (lambda w: vec(0.085 * sg(P) * w, 0 * w, 0.065 * w))(blob(P, (0.20, 6.85, o.tip[2] - 0.15), (0.17, 0.16, 0.22)))
            pad = lambda P: ss(0.02, 0.08, o.away(P)[1]) * (P[:, 2] > 0.95) * (np.abs(P[:, 1] - 6.8) < 0.35) * ss(0.22, 0.34, np.abs(P[:, 0]))
            F["whisker_length"] = lambda P, q: 0.6 * (P - vec(sg(P) * 0.26, np.full(len(P), 6.86), np.full(len(P), 1.24))) * (pad(P) * (q == "light"))[:, None]
        if h.ears:
            fin = name == "aquatic"

            def ear_size(P, q):
                if q == "ears" and fin:  # two frills a side, each about its own root
                    out = np.zeros_like(P)
                    n = [len(a[0]) for a in h.ears]
                    at = 0
                    for a in h.ears:
                        for s in (1, -1):
                            k = slice(at, at + len(a[0]))
                            out[k] = 0.35 * (P[k] - a[0][:12].mean(0) * [s, 1, 1])
                            at += len(a[0])
                    return out
                if q == "fins":
                    c = np.array([0, 7.75, -0.3])
                    return (P - c) * [0.3, 0.45, 0.16]
                c, w = o.ears(P, q)
                return 0.30 * (P - c) * w[:, None]

            def ear_turn(P, q):
                c, w = o.ears(P, q)
                a = np.radians(24) * sg(P)
                d = P - c  # leaning outward and down
                return vec(d[:, 1] * np.sin(a), -d[:, 0] * np.sin(a), 0 * a) * w[:, None]

            F["fin_size" if fin else "ear_size"] = ear_size
            if not fin:
                F["ear_turn"] = ear_turn
        if h.horns:
            tubes = [(P, Fq) for P, Fq, _ in h.horns]
            base, mid, own = [], [], []
            for i, (P, Fq) in enumerate(tubes):
                m = Fq[0][3] - Fq[0][0]
                ring = P[: len(P) // m * m].reshape(-1, m, 3).mean(1)
                b = tubes[0][0][: tubes[0][1][0][3] - tubes[0][1][0][0]].mean(0) if name == "deer" else ring[0]
                for s in (1, -1) if np.abs(P[:, 0]).mean() > 0.12 else (1,):
                    k = np.array([s, 1, 1])
                    base.append(np.tile(b * k, (len(P), 1)))
                    own.append(np.tile(ring[0] * k, (len(P), 1)) if i else np.tile(ring[0] * k, (len(P), 1)) + np.nan)
                    mid.append(np.repeat(ring, m, 0) * k)
            base, mid, own = map(np.concatenate, (base, mid, own))
            on = lambda fn: lambda P, q: fn(P) if q == "horns" else np.zeros_like(P)
            if name == "aquatic":
                F["lure_length"] = on(lambda P: 0.45 * (P - base))
            else:
                F["horn_length"] = on(lambda P: 0.34 * (mid - base))
                F["horn_thickness"] = on(lambda P: 0.38 * (P - mid))
                F["horn_spread"] = on(lambda P: (lambda d, a: vec(d[:, 1] * np.sin(a), -d[:, 0] * np.sin(a), 0 * a))(P - base, np.radians(17) * sg(P)))
                F["horn_curve"] = on(lambda P: (lambda t: vec(0 * t, 0.10 * t, 0.26 * t))((np.linalg.norm(mid - base, axis=1) / np.linalg.norm(mid - base, axis=1).max()) ** 2 * np.linalg.norm(mid - base, axis=1).max()))
            if name == "deer":
                F["antler_branches"] = on(lambda P: np.nan_to_num(0.55 * (P - own)))
        if name == "mushroom":
            F["cap_width"] = lambda P, q: vec(0.24 * P[:, 0], 0 * P[:, 0], 0.24 * P[:, 2]) * (q == "cap")
            F["cap_height"] = lambda P, q: vec(0 * P[:, 0], 0.40 * np.maximum(P[:, 1] - 7.55, 0), 0 * P[:, 0]) * (q == "cap")
        F.pop("neck_fur", None)
        if h.fur.n or h.light.n:
            hairy = lambda q: q in ("fur", "light")
            whisk = lambda P: 1 - ((P[:, 2] > 0.95) & (np.abs(P[:, 1] - 6.8) < 0.4)) * (name in ("lynx", "otter"))
            tuft = lambda P, q: 1 - o.ears(P, q)[1] if h.ears else 1

            def ruff(P, q):
                if not hairy(q):
                    return np.zeros_like(P)
                d, _ = o.away(P)
                return 0.55 * d * (ss(7.55, 7.25, P[:, 1]) * ss(5.95, 6.55, P[:, 1]) * whisk(P) * tuft(P, q) * (1 - fringe(P)))[:, None]

            fringe = lambda P: (name in ("deer", "highland")) * ss(0.35, 0.6, P[:, 2]) * ss(6.95, 7.1, P[:, 1]) * ss(0.75, 0.6, np.abs(P[:, 0]))

            def crest(P, q):
                if not hairy(q):
                    return np.zeros_like(P)
                d, _ = o.away(P)
                w = np.maximum(ss(7.35, 7.6, P[:, 1]), fringe(P)) * tuft(P, q)
                return (0.65 * d + (vec(0 * w, -0.16 * ss(8.1, 7.2, P[:, 1]), 0 * w) if name == "highland" else 0)) * w[:, None]

            F["ruff"], F["crest"] = ruff, crest
        return F


def beast_shapes(pk, name, h, V, pcs):
    b = Beast(name, h, V)
    out = {}
    n0 = {k: vnormals(P, T) for k, (_, P, T) in pcs.items()}
    for id_, fn in b.fields().items():
        eye, moved, most = {}, {}, 0.0
        c = h.eye[None]
        d = fn(c, "head")[0] if id_.startswith(("eye", "head", "brow")) else np.zeros(3)
        grow = 0.25 * h.r if id_ == "eye_size" else 0.0
        for s, k in (("l", 1), ("r", -1)):
            eye[s] = [*(d * [k, 1, 1]), grow]
        for key, (rec, P, T) in pcs.items():
            q = key[len(name) + 1 :].replace("pelt", "head")  # a coat goes with its skin
            if q == "lids":
                n = len(P) // 2
                D = np.concatenate([(P[:n] - h.eye) * grow / h.r + d, (P[n:] - h.eye * [-1, 1, 1]) * grow / h.r + d * [-1, 1, 1]])
            else:
                D = fn(P, q)
            most = max(most, np.linalg.norm(D, axis=1).max())
            if np.abs(D).max() > LEAST:
                moved[key] = offsets(pk, rec, D, vnormals(P + D, T) - n0[key])
        if most > SEEN:
            out[id_] = dict(pieces=moved, eye=eye if np.abs(d).max() > 1e-5 or grow else {})
    return out


# ------------------------------------------------------------------- writing
def offsets(pk, rec, D, Dn):
    """Only the points that move: [numbers, offsets, change of normal] per level."""
    out = []
    for idx, bary in rec["_"]:
        p, m = np.einsum("ij,ijk->ik", bary, D[idx]), np.einsum("ij,ijk->ik", bary, Dn[idx])
        i = np.flatnonzero(np.abs(p).max(1) > LEAST)
        out.append([pk.blob(i, "i4"), pk.blob(pk.grain(pk.game(p[i]), 4096)), pk.blob(pk.grain(pk.game(m[i]), 64))])
    return out


def write(pk):
    """Shapes of people's heads, and of what they wear on them."""
    ids, F = pk.head_topology()
    T, Tb = tris(F), tris(MH["body"])
    rec = pk.PIECES["human_head"]
    out = {}
    N = canonical()
    tree = cKDTree(N[ids])
    for kin, name in KIN_FACE.items():
        base, moved = people_offsets(name)
        n0 = vnormals(base, Tb)
        out[kin] = {}
        for id_, (D, eye) in moved.items():
            Dn = (vnormals(base + D, Tb) - n0)[ids]
            pcs = {"human_head": offsets(pk, rec, D[ids], Dn)}
            d = lashes.carried(D)
            pcs["lashes"] = offsets(pk, pk.PIECES["lashes"], d, np.zeros_like(d))
            skull = pk.SKULL_IN[name]
            d = carried(skull, D[ids], cKDTree(base[ids]), 12, 1.0, 2.0)
            pcs["human_skull"] = offsets(pk, pk.PIECES["human_skull"], d, np.zeros_like(d))
            if kin == "orc":
                r = pk.PIECES["tusks"]
                i = np.argmin(np.linalg.norm(N - [0.19, 6.52, 1.2], axis=1))
                d = D[i]
                side = np.repeat([1.0, -1.0], pk.TUSK // 2)
                pcs["tusks"] = offsets(pk, r, np.stack([side * d[0], 0 * side + d[1], 0 * side + d[2]], 1), np.zeros((len(side), 3)))
            if kin == "ember":
                d = carried(pk.EAR_PLUMES, D[ids], tree, 6, 0.6, 2.0)
                pcs["ear_plumes"] = offsets(pk, pk.PIECES["ear_plumes"], d, np.zeros_like(d))
            out[kin][id_] = dict(pieces=pcs, eye=eye if any(np.abs(a).max() > 1e-4 for a in eye.values()) else {})
        if kin == "human":
            hair = {}
            for id_, (D, _) in moved.items():
                pcs = {}
                for key, (P, Tq) in pk.ON_HEAD.items():
                    if key == "human_skull":
                        continue  # each head has its own
                    d = carried(P, D[ids], tree)
                    if id_.startswith(("eye", "nose", "mouth", "lip", "ear")):
                        continue
                    if np.abs(d).max() > 0.006:
                        pcs[key] = offsets(pk, pk.PIECES[key], d, vnormals(P + d, Tq) - vnormals(P, Tq))
                if pcs:
                    hair[id_] = dict(pieces=pcs, eye={})
            out["hair"] = hair
    return out


def to_game(out, pk):
    """Eyes speak the game's axes too."""
    for kin in out.values():
        for q in kin.values():
            q["eye"] = {s: [*pk.game(np.array(a[:3])).tolist(), float(a[3])] for s, a in q["eye"].items()}
    return out
