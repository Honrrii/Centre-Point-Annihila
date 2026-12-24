"""What animal bodies wear by nature: fur on arms and legs, feathers, fins,
ridges and claws. Laid on each build's own limbs, in the same order
every time, so one topology serves them all.

Pieces come in places: `arm` shows below a short sleeve, `leg` below short
breeches, `cuff` and `hock` spill out of long ones, `always` needs no gap.
"""
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

import folk
import hairs
import wings
from form import around
from heads import G
from rast import tris, vnormals

FUR, EAR, HORN = 9, 11, 12
BUILDS = {"shaggy": ("lithe", "lean", "bear", "ox"), "short": ("sleek", "graceful"), "wool": ("graceful", "ox"), "feather": ("plumed",), "scale": ("scaled",), "fin": ("finned",), "shingle": ("shingled", "shingled_man"), "wet": ("leaper", "leaper_man"), "sock": ("lithe", "lean"), "plume": wings.WHO}
FINEST = {"sock": 1700}  # triangles in the fine cut of one piece, where it is not 3,000: a fox has six, and a great tail
COAT = {"lynx": "shaggy", "wolf": "shaggy", "bear": "shaggy", "highland": "shaggy", "otter": "short", "deer": "short", "ram": "wool", "strixis": "feather", "dragonborn": "scale", "aquatic": "fin", "pangolin": "shingle", "frog": "wet", "fox": "sock", "ember": "plume"}
CLAWED = ("lynx", "wolf", "bear", "otter", "strixis", "dragonborn", "aquatic", "fox")


class Limb:
    """Points on and above the skin of one limb, by share of its length and angle."""

    def __init__(o, fig, bone, side):
        o.f = fig
        nxt = {"upperarm": "lowerarm", "lowerarm": "hand", "thigh": "calf", "calf": "foot"}[bone]
        o.a, o.b = fig.J[f"{bone}_{side}"][0], fig.J[f"{nxt}_{side}"][0]
        if not hasattr(fig, "bare"):
            fig.bare = BVHTree.FromPolygons([Vector(p) for p in fig.U], [list(q) for q in G["body"]])
        ax = (o.b - o.a) / np.linalg.norm(o.b - o.a)
        out = np.array([1.0 if side == "l" else -1.0, 0.9 if "arm" in bone else 0.0, 0.0])
        out -= ax * (out @ ax)
        o.out = out / np.linalg.norm(out)
        fr = np.array([0, 0, 1.0]) - ax * ax[2]
        fr -= o.out * (fr @ o.out)
        o.front, o.ax = fr / np.linalg.norm(fr), ax

    def dir(o, a):
        a = np.radians(a)
        return o.out * np.cos(a) + o.front * np.sin(a)

    def at(o, t, a, h=0.0):
        c, d = o.a + (o.b - o.a) * t, o.dir(a)
        r = o.f.ray(c + d * 0.16 * o.f.size, c, o.f.bare)
        r = np.linalg.norm(r - c) if r is not None else 0.03 * o.f.size
        return c + d * (r + h * o.f.size)


def locks(fig, bone, rows, n, spread, length, w, lift, seed, thick=0.5, jitter=1.0, stop=1.2):
    """Rows of overlapping tufts pointing down the limb."""
    out = []
    for si, s in enumerate("lr"):
        rng = np.random.default_rng(seed)
        L = Limb(fig, bone, s)
        H = hairs.Hair(0.12 * fig.size, wild=False)  # so that a lock parts into as many strands on every body
        ln = np.linalg.norm(L.b - L.a)
        for i, t in enumerate(rows):
            for j in range(n):
                k = (j + 0.5 * (i % 2)) / max(n - 0.5, 1)
                a = spread[0] + (spread[1] - spread[0]) * k + rng.uniform(-6, 6) * jitter
                e = 0.55 + 0.45 * np.sin(np.pi * np.clip(k, 0.04, 0.96))  # shorter toward the bare side
                q = length * e * rng.uniform(0.8, 1.2)
                drift = rng.uniform(-9, 9) * jitter
                root = L.at(t, a, -0.35 * w - 0.003)
                far = lambda k: (min(t + k * q / ln * fig.size, stop), max(t * ln + k * q * fig.size - stop * ln, 0) * L.ax)
                (at, on), (end, beyond) = far(0.5), far(1.0)
                mid = L.at(at, a + drift * 0.5, lift * 0.8) + on
                tip = L.at(end, a + drift, lift * rng.uniform(0.5, 1.5)) + beyond
                H.lock([root, mid, tip], w * fig.size * (0.7 + 0.5 * e), th=w * fig.size * thick, n=4, seg=4, root=0.35, tip=0.04, peak=0.42, cen=L.a + (L.b - L.a) * t, strip=int(rng.integers(0, 6)))
        d = H.done(shade=False)
        out.append((d["P"], d["F"], d["uv"], f"{bone}_{s}"))
    return out


def fleece(fig, bone, rows, n, r, seed):
    """Curls packed side by side round the limb, thinning out toward the wrist or hock."""
    out = []
    for s in "lr":
        rng = np.random.default_rng(seed)
        L = Limb(fig, bone, s)
        H = hairs.Hair(0.12, wild=False)
        for i, t in enumerate(rows):
            for j in range(n):
                a = 360 * (j + 0.5 * (i % 2)) / n + rng.uniform(-8, 8)
                q = r * rng.uniform(0.78, 1.15) * (1 - 0.25 * i / len(rows))
                H.ball(L.at(t + rng.uniform(-0.03, 0.03), a, -0.25 * q), q * fig.size * np.array([1, 0.92, 1]), 6, 4, int(rng.integers(0, 6)))
        d = H.done(shade=False)
        out.append((d["P"], d["F"], d["uv"], f"{bone}_{s}"))
    return out


def fins(fig, bone, rows, angle, height, width, seed=0, point=1.0):
    from beasts import ear

    out = []
    for s in "lr":
        L = Limb(fig, bone, s)
        P, F, uv, n = [], [], [], 0
        for t, k in rows:
            base, tip = L.at(t, angle, -0.006), L.at(t + 0.16 * k, angle, height * k)
            p, f, u = ear(base, tip, width * k * fig.size, point=point, cup=0.02, depth=0.22, face=L.dir(angle + 90), n=5, m=6)
            P.append(p)
            F += [[a + n for a in q] for q in f]
            uv += u
            n += len(p)
        out.append((np.concatenate(P), F, uv, f"{bone}_{s}"))
    return out


def claws(fig, length=0.026, r=0.0052, hook=0.35):
    from beasts import tube

    out = []
    for s in "lr":
        back = np.cross(fig.J[f"index_01_{s}"][0] - fig.J[f"hand_{s}"][0], fig.J[f"pinky_01_{s}"][0] - fig.J[f"hand_{s}"][0])
        back *= np.sign(back[1]) / np.linalg.norm(back)
        for q in ("index", "middle", "ring", "pinky", "thumb"):
            a, b = fig.J[f"{q}_03_{s}"]
            d = (b - a) / np.linalg.norm(b - a)
            z = fig.size
            p = [b - d * 0.008 * z + back * 0.002 * z, b + d * length * 0.45 * z + back * 0.003 * z, b + d * length * z - back * length * hook * z]
            P, F, uv = tube(p, [r * 1.05 * z, r * z, r * 0.12 * z], n=4, m=5, squash=0.8)
            out.append((P, F, uv, f"{q}_03_{s}"))
    return out


# From afar the painted pelt says it all, so none of these has a second level.
MAKE = {
    # name: (coat, place, slot, what the game's undead shader should think of it, levels, maker)
    "shaggy_arm": ("shaggy", "arm", FUR, 0.85, (1,), lambda f: locks(f, "lowerarm", (0.0, 0.17, 0.34, 0.51, 0.68), 5, (-165, 40), 0.095, 0.0155, 0.012, 21) + locks(f, "upperarm", (0.62, 0.84), 5, (-160, -20), 0.100, 0.0150, 0.014, 22)),
    "shaggy_leg": ("shaggy", "leg", FUR, 0.85, (1,), lambda f: locks(f, "calf", (0.54, 0.68), 5, (-180, 0), 0.115, 0.0180, 0.014, 23)),
    "shaggy_cuff": ("shaggy", "cuff", FUR, 0.85, (1,), lambda f: locks(f, "lowerarm", (0.90,), 7, (-160, 160), 0.050, 0.0110, 0.010, 24)),
    "shaggy_hock": ("shaggy", "hock", FUR, 0.85, (1,), lambda f: locks(f, "calf", (0.84,), 9, (-180, 180), 0.075, 0.0135, 0.016, 25)),
    "shaggy_foot": ("shaggy", "always", FUR, 0.85, (0.6,), lambda f: locks(f, "calf", (0.86, 0.95), 7, (-180, 128), 0.070, 0.0170, 0.010, 35, stop=1.0)),
    # the coat ends in tufts that fall over black stockings; those of the stockings take the colour of the claws
    "sock_arm": ("sock", "arm", FUR, 0.85, (1,), lambda f: locks(f, "lowerarm", (0.0, 0.13), 7, (-180, 128), 0.085, 0.0155, 0.012, 51) + locks(f, "upperarm", (0.62, 0.84), 5, (-160, -20), 0.100, 0.0150, 0.014, 52)),
    "sock_arm_dark": ("sock", "arm", "black", 0.85, (1,), lambda f: locks(f, "lowerarm", (0.34, 0.52, 0.70), 4, (-160, 0), 0.070, 0.0125, 0.008, 53)),
    "sock_leg": ("sock", "leg", "black", 0.85, (1,), lambda f: locks(f, "calf", (0.54, 0.68), 5, (-180, 0), 0.085, 0.0150, 0.009, 54)),
    "sock_cuff": ("sock", "cuff", "black", 0.85, (1,), lambda f: locks(f, "lowerarm", (0.90,), 7, (-160, 160), 0.045, 0.0105, 0.008, 55)),
    "sock_hock": ("sock", "hock", "black", 0.85, (1,), lambda f: locks(f, "calf", (0.84,), 9, (-180, 180), 0.065, 0.0130, 0.012, 56)),
    "sock_foot": ("sock", "always", "black", 0.85, (0.6,), lambda f: locks(f, "calf", (0.88, 0.95), 7, (-180, 128), 0.055, 0.0150, 0.007, 57, stop=1.0)),
    "short_arm": ("short", "arm", FUR, 0.85, (1,), lambda f: locks(f, "lowerarm", (0.02, 0.24, 0.46), 4, (-150, -10), 0.050, 0.0095, 0.006, 26) + locks(f, "upperarm", (0.86,), 4, (-140, -40), 0.055, 0.010, 0.008, 27)),
    "short_leg": ("short", "leg", FUR, 0.85, (1,), lambda f: locks(f, "calf", (0.54, 0.70), 4, (-160, -20), 0.060, 0.0105, 0.007, 28)),
    "short_foot": ("short", "always", FUR, 0.85, (0.6,), lambda f: locks(f, "calf", (0.93,), 8, (-180, 135), 0.050, 0.0135, 0.007, 36, stop=1.0)),
    "wool_arm": ("wool", "arm", FUR, 0.85, (0.82,), lambda f: fleece(f, "lowerarm", (0.03, 0.18, 0.33, 0.47), 7, 0.0235, 29) + fleece(f, "upperarm", (0.78, 0.92), 7, 0.0260, 30)),
    "wool_leg": ("wool", "leg", FUR, 0.85, (0.82,), lambda f: fleece(f, "calf", (0.54, 0.66), 8, 0.0285, 31)),
    "feather_arm": ("feather", "arm", FUR, 0.85, (1,), lambda f: locks(f, "lowerarm", (0.0, 0.17, 0.34, 0.51, 0.68), 4, (-150, 10), 0.095, 0.0170, 0.016, 32, thick=0.16, jitter=0.4) + locks(f, "upperarm", (0.60, 0.84), 4, (-140, -10), 0.100, 0.0180, 0.018, 33, thick=0.16, jitter=0.4)),
    "feather_leg": ("feather", "leg", FUR, 0.85, (1,), lambda f: locks(f, "calf", (0.52, 0.68), 7, (-180, 180), 0.085, 0.0170, 0.014, 34, thick=0.16, jitter=0.5)),
    "scale_arm": ("scale", "arm", HORN, 0.0, (1,), lambda f: fins(f, "lowerarm", ((0.02, 1.25), (0.20, 1.1), (0.38, 0.95), (0.55, 0.8), (0.71, 0.65)), -78, 0.034, 0.0125, point=1.5) + fins(f, "upperarm", ((0.70, 0.8), (0.87, 1.0)), -80, 0.032, 0.0125, point=1.5)),
    "scale_leg": ("scale", "leg", HORN, 0.0, (1,), lambda f: fins(f, "calf", ((0.54, 0.9), (0.70, 0.7)), -88, 0.032, 0.0125, point=1.5)),
    "fin_arm": ("fin", "arm", EAR, 0.95, (1,), lambda f: fins(f, "lowerarm", ((0.10, 1.0), (0.32, 1.15), (0.54, 0.9)), -80, 0.062, 0.030, point=0.6)),
    "shingle_arm": ("shingle", "arm", "scale", 0.85, (1, 0.35), lambda f: folk.shingles(f, "lowerarm", (0.0, 0.17, 0.34, 0.51, 0.68, 0.84), 5, (-165, 55), 0.105, 0.012, 41) + folk.shingles(f, "upperarm", (0.60, 0.80), 5, (-160, 40), 0.115, 0.014, 42)),
    "shingle_leg": ("shingle", "leg", "scale", 0.85, (1, 0.35), lambda f: folk.shingles(f, "calf", (0.52, 0.66), 7, (-180, 130), 0.120, 0.012, 43)),
    "shingle_cuff": ("shingle", "cuff", "scale", 0.85, (1,), lambda f: folk.shingles(f, "lowerarm", (0.86,), 6, (-165, 75), 0.060, 0.010, 44)),
    "shingle_hock": ("shingle", "hock", "scale", 0.85, (1,), lambda f: folk.shingles(f, "calf", (0.80,), 8, (-180, 180), 0.085, 0.012, 45)),
    "shingle_foot": ("shingle", "always", "scale", 0.85, (1,), lambda f: folk.shingles(f, "calf", (0.88,), 8, (-180, 180), 0.070, 0.008, 46)),
    "shingle_claws": ("shingle", "always", HORN, 0.0, (1,), lambda f: claws(f, 0.046, 0.0078, 0.62)),
    "wet_pads": ("wet", "always", "pad", 0.95, (1,), folk.pads),
    "plume_arm": ("plume", "arm", "plume", 0.85, (1, 0.3), lambda f: wings.sleeve(f, "lowerarm", (0.02, 0.15, 0.28, 0.41, 0.54, 0.67, 0.78), 7, (-175, 65), 0.105, 0.0155, 0.007, 61)),
    "plume_cuff": ("plume", "cuff", "plume", 0.85, (1,), lambda f: wings.sleeve(f, "lowerarm", (0.86,), 8, (-160, 60), 0.055, 0.0110, 0.005, 62)),
    "fin_leg": ("fin", "leg", EAR, 0.95, (1,), lambda f: fins(f, "calf", ((0.54, 1.1), (0.70, 0.9)), -88, 0.058, 0.030, point=0.6)),
}


def write(pk, heads, builds, built):
    hair, parts, S = pk.layer("hair"), pk.layer("parts"), pk.S
    H = S // 2
    own = pk.layer("folk")
    cell = {EAR: (H + 3, 3, H - 6), HORN: (3, H + 3, H - 6)}

    def add(name, slot, organic, lods, make, names):
        furry = slot in (FUR, "black")
        slot = HORN if slot == "black" else slot

        def both(fig):
            """Every part on one body; fur once more as bundles, on points of its own."""
            return make(fig), hairs.fine(lambda: make(fig)) if furry else []

        first = both(built[names[0]][0])
        F, uv, n = ([], []), ([], []), 0
        for k, parts_ in enumerate(first):
            for P, f, u, _ in parts_:
                F[k].extend([a + n for a in q] for q in f)
                uv[k].extend(u)
                n += len(P)
        every = tris(F[0] + F[1])
        W = np.concatenate([pk.one(len(P), **{b: 1}) for P, _, _, b in first[0] + first[1]])
        base = np.concatenate([p[0] for p in first[0] + first[1]])
        ao = None
        if furry:
            lay, rect = hair, (0, 0, S)
            half = sum(len(p[0]) for p in first[0])
            ao = np.concatenate([hairs.openness(base, F[k], 0.1)[on] for k, on in ((0, slice(half)), (1, slice(half, None)))])
        elif slot == "plume":
            lay, rect, slot = pk.layer("plume"), (0, 0, S), FUR
        elif slot in folk.CELLS:  # what folk.py paints, in the colours of a coat
            lay, rect, slot = own, folk.cell(S, slot), FUR
        else:
            lay, rect = parts, cell[slot]
        rec = pk.add_piece(name, base, F[0], uv[0], W, "body", lay, rect, slot, lods, two=1 if slot == EAR else 0, organic=organic, ao=ao, fine=(F[1], uv[1], pk.most(F[1], FINEST.get(name.split("_")[0], 3000))) if F[1] else None)
        for bn in names:
            P = np.concatenate([p[0] for part in both(built[bn][0]) for p in part])
            if len(P) != len(base):
                raise ValueError(f"{name}: {len(P)} points on {bn}, {len(base)} on {names[0]}")
            builds[bn]["pieces"][name] = pk.shapes(rec, P, vnormals(P, every))

    for name, (coat, _, slot, organic, lods, make) in MAKE.items():
        add(name, slot, organic, lods, make, BUILDS[coat])
    add("claws", HORN, 0.0, (1,), claws, sorted({b for c in CLAWED for b in BUILDS[COAT[c]]}))
    for h in heads.values():
        kind = COAT.get(h.get("kin"))
        if kind:
            wears = {"arm": [], "leg": [], "cuff": [], "hock": [], "always": ["claws"] if h["kin"] in CLAWED else []}
            for name, (coat, place, *_) in MAKE.items():
                if coat == kind:
                    wears[place].append(name)
            h["coat"] = wears


def pelt(P, fig, kind):
    """Painted locks: rows of pointed tufts running down each limb, every one lit
    along its middle and dark where it slips under the row above."""
    from texture_noise import vn

    f = P.reshape(-1, 3)
    size = fig.size
    val, best = np.full(len(f), 0.45), np.full(len(f), 9.0)
    long = {"fur": 0.034, "feather": 0.030, "shingle": 0.052}[kind]
    wide = {"fur": 0.013, "feather": 0.020, "shingle": 0.034}[kind]
    for bone in ("upperarm", "lowerarm", "thigh", "calf"):
        for s in "lr":
            t, a, _, d = around(f, fig.J, bone, s)
            far = d + np.maximum(0, -t) + (np.maximum(0, t - 1) * 0.3 if bone in ("lowerarm", "calf") else np.maximum(0, t - 1))
            hit = (far < best) & (f[:, 0] * (1 if s == "l" else -1) > 0)
            best[hit] = far[hit]
            nxt = {"upperarm": "lowerarm", "lowerarm": "hand", "thigh": "calf", "calf": "foot"}[bone]
            L = np.linalg.norm(fig.J[f"{nxt}_{s}"][0] - fig.J[f"{bone}_{s}"][0]) / size
            wob = (vn((f[hit][None] * 38 + 200).astype("f4"), 5)[0] - 0.5) * (0.12 if kind == "shingle" else 1)
            y = t[hit] * L / long + 0.9 * wob
            n = max(6, round(2 * np.pi * 0.042 / wide))
            x = a[hit] / 360 * n + (0.04 if kind == "shingle" else 0.35) * (vn((f[hit][None] * 30 + 90).astype("f4"), 8)[0] - 0.5)
            out = np.full(hit.sum(), 0.40)
            for up in (0, 1):  # the row itself, then the one above that hangs over it
                r = np.floor(y) - up
                k = (y - r) / 1.75  # 0 root, 1 tip
                u = x + 0.5 * (r % 2)
                c = np.floor(u)
                rnd = np.sin(c * 91.7 + r * 47.3) * 43758.5 % 1.0
                e = np.abs(u - c - 0.5) * 2
                edge = (1 - np.clip(k + 0.12 * (rnd - 0.5), 0, 1) ** (2.6 if kind != "feather" else 4.0)) * 1.02
                on = e < edge
                lit = 0.40 + 0.17 * np.sin(np.pi * np.clip(k, 0, 1)) + 0.12 * (1 - e) + 0.10 * (rnd - 0.5)
                lit -= 0.20 * np.clip((e - edge + 0.16) / 0.16, 0, 1) + 0.16 * np.clip(0.30 - k, 0, 1) / 0.30
                if kind == "shingle":  # a hard rim and a keel
                    lit += 0.12 * np.exp(-((e / 0.10) ** 2)) + 0.12 * np.clip((e - edge + 0.20) / 0.10, 0, 1) - 0.10 * np.clip(0.45 - k, 0, 1)
                if kind == "feather":
                    lit += 0.10 * np.exp(-((e / 0.10) ** 2)) - 0.05 * (np.sin((k * 9 + e * 3) * 2 * np.pi) > 0.3)
                out = np.where(on, lit, out)
            val[hit] = out
    return val.reshape(P.shape[:-1])
