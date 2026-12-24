"""Pieces of a construct: boulders, slabs, columns, roots, crystals, turned
metal, tufts and vines. Each belongs to one bone and never bends, so a stone
giant moves the way stone would: whole pieces grinding past each other."""
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

from rig import turn, unit

STONE, PLASTER, TIMBER, METAL, ROCK, BARK, GRASS, SOIL, ASHLAR, FLAG, GOLD, CARVED = 0, 1, 2, 6, 10, 11, 12, 13, 16, 17, 18, 21
CRYSTAL, LEAF = 30, 31  # surfaces the shader makes up itself


def icosphere(n):
    t = (1 + 5 ** .5) / 2
    V = [unit(v) for v in [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]]
    F = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
         (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(n):
        mid, G = {}, []
        def m(a, b):
            k = (min(a, b), max(a, b))
            if k not in mid:
                mid[k] = len(V)
                V.append(unit(V[a] + V[b]))
            return mid[k]
        for a, b, c in F:
            x, y, z = m(a, b), m(b, c), m(c, a)
            G += [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]
        F = G
    return np.array(V), np.array(F)


_SPHERES = {}


def sphere(n):
    if n not in _SPHERES:
        _SPHERES[n] = icosphere(n)
    return _SPHERES[n]


def hash3(p):
    q = np.sin(p @ np.array([[127.1, 269.5, 113.5], [311.7, 183.3, 271.9], [74.7, 246.1, 124.6]])) * 43758.5453
    return q - np.floor(q)


def noise(p):
    """Value noise in -1..1 at points (n, 3)."""
    i = np.floor(p)
    f = p - i
    f = f * f * (3 - 2 * f)
    s = 0
    for c in np.ndindex(2, 2, 2):
        c = np.array(c)
        s = s + hash3(i + c)[:, 0] * np.prod(np.where(c, f, 1 - f), 1)
    return s * 2 - 1


def fractal(p, n=3):
    return sum(noise(p * 2 ** k + 17.3 * k) * .5 ** k for k in range(n)) / 1.75


def smooth_normals(V, F, crease=None):
    """Area-weighted normals. With `crease` (degrees) corners are split at hard edges."""
    fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
    if crease is None:
        n = np.zeros_like(V)
        for k in range(3):
            np.add.at(n, F[:, k], fn)
        return V, F, n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12), np.arange(len(V))
    u = fn / (np.linalg.norm(fn, axis=1, keepdims=True) + 1e-12)
    around = [[] for _ in V]
    for i, f in enumerate(F):
        for v in f:
            around[v].append(i)
    limit, out, NV, NN, src = np.cos(np.radians(crease)), np.zeros_like(F), [], [], []
    for v, fs in enumerate(around):
        groups = []
        for i in fs:
            for g in groups:
                if np.dot(u[i], unit(g[0])) > limit:
                    g[0] = g[0] + fn[i]
                    g[1].append(i)
                    break
            else:
                groups.append([fn[i].copy(), [i]])
        for total, members in groups:
            k = len(NV)
            NV.append(V[v]); NN.append(unit(total)); src.append(v)
            for i in members:
                out[i][F[i] == v] = k
    return np.array(NV), out, np.array(NN), np.array(src)


class Body:
    """Collects pieces. Paint is worked out at the end, when every piece can
    shade its neighbours."""

    def __init__(o, rig, seed=1):
        o.rig, o.R = rig, np.random.default_rng(seed)
        o.parts = []

    def add(o, bone, V, F, tint, code, moss=0., glow=0., crease=40., soft=False):
        V, F, N, src = smooth_normals(np.asarray(V, float), np.asarray(F), None if soft else crease)
        tint = np.asarray(tint, float)
        if tint.ndim == 2:
            tint = tint[src]
        glow = np.asarray(glow, float)
        if glow.ndim:
            glow = glow[src]
        o.parts.append(dict(bone=o.rig.at[bone], v=V, f=F, n=N, tint=np.broadcast_to(tint, V.shape).copy(), code=code, moss=moss, glow=np.broadcast_to(glow, len(V)).copy()))
        return o.parts[-1]

    # --- stone
    def rock(o, bone, at, size, rot=(0, 0, 0), tint=(.72, .72, .70), code=ROCK, moss=.6, n=3, cuts=11, rough=.05, glow=0., flat=None):
        """A weathered block: a ball cut by planes, worn at the edges."""
        S, F = sphere(n)
        size = np.asarray(size if np.ndim(size) else (size,) * 3, float)
        N = np.array([unit(o.R.normal(size=3)) for _ in range(cuts)] + [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)])
        D = np.r_[o.R.uniform(.80, 1.02, cuts), o.R.uniform(.80, .98, 6)]
        if flat is not None:
            D[-6:] = flat
        c = np.maximum(S @ N.T, 1e-3) / D
        r = (c ** 14).sum(1) ** (-1 / 14)
        seed = o.R.uniform(0, 100, 3)
        r = r * (1 + rough * fractal(S * 2.1 + seed, 3))
        V = (S * r[:, None] * size) @ turn(*rot).T + np.asarray(at, float)
        shade = 1 + .10 * o.R.normal() + .10 * fractal(S * 1.5 + seed, 2)
        return o.add(bone, V, F, np.asarray(tint)[None] * np.clip(shade, .7, 1.3)[:, None], code, moss, glow, crease=34)

    def prism(o, bone, a, b, ra, rb, sides=6, tip=0., tint=(.7, .7, .7), code=ROCK, moss=.4, glow=0., twist=0., rings=1, bevel=.06, wobble=0.):
        """A column or a crystal from a to b. tip: share of the length that comes to a point."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        d = unit(b - a)
        x = unit(np.cross(d, (0, 0, 1) if abs(d[2]) < .9 else (1, 0, 0)))
        y = np.cross(d, x)
        ang = np.arange(sides) * 2 * np.pi / sides + twist + o.R.uniform(-.12, .12, sides) * wobble
        own = 1 + o.R.uniform(-.14, .14, sides) * wobble
        end = 1 - (tip if tip else bevel * rb / np.linalg.norm(b - a))
        stops = [(0, ra * (1 - bevel)), (bevel * ra / np.linalg.norm(b - a), ra)] + [(end * k / rings, ra + (rb - ra) * k / rings) for k in range(1, rings)]
        stops += [(end, rb), (1, rb * (.06 if tip else 1 - bevel))]
        V, F = [], []
        for u, r in stops:
            c = a + (b - a) * u
            V += [c + (x * np.cos(t) + y * np.sin(t)) * r * k for t, k in zip(ang, own)]
        m = len(stops)
        for i in range(m - 1):
            for k in range(sides):
                p, q = i * sides + k, i * sides + (k + 1) % sides
                F += [(p, q, q + sides), (p, q + sides, p + sides)]
        for ring, c, flip in ((0, a, True), (m - 1, b, False)):
            V.append(c)
            for k in range(sides):
                p, q = ring * sides + k, ring * sides + (k + 1) % sides
                F.append((len(V) - 1, q, p) if flip else (len(V) - 1, p, q))
        return o.add(bone, V, F, tint, code, moss, glow, crease=25)

    # --- things that grow or were turned on a wheel
    def tube(o, bone, pts, radii, sides=8, tint=(.62, .52, .42), code=BARK, moss=.4, glow=0., knots=.10, soft=True):
        """A root, branch, cable or rib along points."""
        pts, radii = np.asarray(pts, float), np.asarray(radii, float)
        n = max(len(pts) * 3, 5)
        s = np.linspace(0, len(pts) - 1, n)
        i = np.clip(s.astype(int), 0, len(pts) - 2)
        f = (s - i)[:, None]
        P = np.pad(pts, ((1, 1), (0, 0)), mode="edge")
        P[0], P[-1] = 2 * pts[0] - pts[1], 2 * pts[-1] - pts[-2]
        p0, p1, p2, p3 = P[i], P[i + 1], P[i + 2], P[i + 3]
        C = .5 * (2 * p1 + (p2 - p0) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f ** 2 + (3 * p1 - p0 - 3 * p2 + p3) * f ** 3)
        r = np.interp(s, np.arange(len(pts)), radii)
        seed = o.R.uniform(0, 100, 3)
        V, F = [], []
        x = None
        for k in range(n):
            d = unit(C[min(k + 1, n - 1)] - C[max(k - 1, 0)])
            x = unit(np.cross(d, (.3, .2, 1)) if x is None else x - d * np.dot(x, d))
            y = np.cross(d, x)
            for j in range(sides):
                t = j * 2 * np.pi / sides
                V.append(C[k] + (x * np.cos(t) + y * np.sin(t)) * r[k])
        V = np.array(V)
        if knots:
            mid = np.repeat(C, sides, 0)
            V = mid + (V - mid) * (1 + knots * 2 * noise(V / (radii.max() * 2.2) + seed))[:, None]
        for k in range(n - 1):
            for j in range(sides):
                p, q = k * sides + j, k * sides + (j + 1) % sides
                F += [(p, q, q + sides), (p, q + sides, p + sides)]
        V = np.r_[V, C[:1], C[-1:]]
        for j in range(sides):
            F += [(len(V) - 2, (j + 1) % sides, j), (len(V) - 1, (n - 1) * sides + j, (n - 1) * sides + (j + 1) % sides)]
        return o.add(bone, V, F, tint, code, moss, glow, soft=soft, crease=50)

    def lathe(o, bone, at, profile, sides=24, rot=(0, 0, 0), tint=(.5, .5, .4), code=METAL, moss=.2, glow=0., crease=32, arc=360.):
        """profile: (radius, height) from bottom to top, outside of the piece."""
        V, F = [], []
        whole = arc >= 360
        m = sides if whole else sides + 1
        for r, h in profile:
            for k in range(m):
                t = np.radians(arc) * k / sides
                V.append((r * np.sin(t), h, r * np.cos(t)))
        for i in range(len(profile) - 1):
            for k in range(sides):
                p, q = i * m + k, i * m + (k + 1) % m
                F += [(p, q, q + m), (p, q + m, p + m)]
        V = np.array(V) @ turn(*rot).T + np.asarray(at, float)
        return o.add(bone, V, F, tint, code, moss, glow, crease=crease)

    def box(o, bone, at, size, rot=(0, 0, 0), tint=(.75, .72, .66), code=ASHLAR, moss=.5, wear=.06, glow=0.):
        """A cut block with worn edges."""
        g = np.array([-1, -.84, 0, .84, 1])
        V, F = [], []
        for ax in range(3):
            for s in (-1, 1):
                k = len(V)
                for i in range(5):
                    for j in range(5):
                        p = np.zeros(3)
                        p[ax], p[(ax + 1) % 3], p[(ax + 2) % 3] = s, g[i], g[j]
                        V.append(p)
                for i in range(4):
                    for j in range(4):
                        q = k + i * 5 + j
                        f = [(q, q + 5, q + 6), (q, q + 6, q + 1)]
                        F += f if s > 0 else [t[::-1] for t in f]
        V, inv = np.unique(np.round(V, 6), axis=0, return_inverse=True)
        F = inv.ravel()[np.array(F)]
        V = V / (np.abs(V) ** 12).sum(1, keepdims=True) ** (1 / 12)
        V = V * (1 + wear * .7 * fractal(V * 1.7 + o.R.uniform(0, 100, 3), 2))[:, None]
        V = (V * np.asarray(size, float) * .5) @ turn(*rot).T + np.asarray(at, float)
        return o.add(bone, V, F, np.asarray(tint) * o.R.uniform(.92, 1.08), code, moss, glow, crease=42)

    def tufts(o, bone, places, height=.5, blades=7, tints=((.30, .42, .12), (.46, .52, .16)), droop=.5, width=.06, spread=.35):
        """Grass and ferns: thin blades that lean out from each (point, up)."""
        V, F, T = [], [], []
        for at, up in places:
            at, up = np.asarray(at, float), unit(up)
            up = unit(up + np.array([0, .8, 0]))
            x = unit(np.cross(up, (.2, .1, 1)))
            y = np.cross(up, x)
            tone = o.R.uniform(.7, 1.2)
            for _ in range(blades):
                a, h = o.R.uniform(0, 2 * np.pi), height * o.R.uniform(.55, 1.2)
                out = x * np.cos(a) + y * np.sin(a)
                side = unit(np.cross(up, out)) * width * h / height
                p0 = at + out * spread * .3 * o.R.uniform(0, 1) * height - up * .05 * height
                p1 = p0 + up * h * .62 + out * h * droop * .35
                p2 = p0 + up * h * (1 - droop * .35) + out * h * droop
                k = len(V)
                V += [p0 - side, p0 + side, p1 - side * .8, p1 + side * .8, p2]
                F += [(k, k + 1, k + 3), (k, k + 3, k + 2), (k + 2, k + 3, k + 4)]
                T += [np.asarray(tints[0]) * .5 * tone] * 2 + [np.asarray(tints[0]) * tone] * 2 + [np.asarray(tints[1]) * tone]
        if V:
            return o.add(bone, V, F, np.array(T), LEAF, 0., 0., soft=True)

    def leaves(o, bone, centre, radius, count, size=.4, tints=((.55, .30, .06), (.80, .55, .14)), squash=.7):
        """A clump of leaves on the outside of a ball, lit from its own middle."""
        V, F, T = [], [], []
        for _ in range(count):
            d = unit(o.R.normal(size=3))
            at = np.asarray(centre) + d * radius * np.array([1, squash, 1]) * o.R.uniform(.55, 1.05)
            up = unit(d + o.R.normal(size=3) * .45)
            x = unit(np.cross(up, o.R.normal(size=3)))
            y = np.cross(up, x)
            s = size * o.R.uniform(.6, 1.2)
            k = len(V)
            V += [at - x * s * .5, at + y * s * .3, at + x * s * .5, at - y * s * .3]
            F += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
            c = np.asarray(tints[0]) + (np.asarray(tints[1]) - tints[0]) * np.clip(.5 + .5 * d[1] + o.R.normal() * .2, 0, 1)
            T += [c * o.R.uniform(.85, 1.15)] * 4
        p = o.add(bone, V, F, np.array(T), LEAF, 0., 0., soft=True)
        d = p["v"] - np.asarray(centre)
        p["n"] = d / (np.linalg.norm(d, axis=1, keepdims=True) + 1e-9)
        return p

    def vine(o, bone, at, length, sway=(0, 0), leaf=.16):
        """Hangs from a point: a thin stem and leaves in pairs."""
        at = np.asarray(at, float)
        n = max(3, int(length / .45))
        pts = [at + np.array([sway[0] * (k / n) ** 2 + .08 * np.sin(k * 1.9), -length * k / n, sway[1] * (k / n) ** 2 + .08 * np.cos(k * 2.3)]) for k in range(n + 1)]
        o.tube(bone, pts, np.linspace(.05, .015, n + 1), 4, (.30, .26, .14), BARK, 0., knots=0)["hangs"] = True
        V, F, T = [], [], []
        for p in np.array([pts[0] + (pts[-1] - pts[0]) * u for u in np.linspace(.08, 1, int(length / .13))]) + 0:
            i = np.argmin([abs(q[1] - p[1]) for q in pts])
            p = np.array([pts[i][0], p[1], pts[i][2]])
            a = o.R.uniform(0, 6.28)
            out = np.array([np.cos(a), -.55, np.sin(a)])
            side = np.array([-np.sin(a), 0, np.cos(a)]) * leaf * .4
            k = len(V)
            s = leaf * o.R.uniform(.7, 1.3)
            V += [p, p + out * s * .5 + side, p + out * s, p + out * s * .5 - side]
            F += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
            T += [np.array([.20, .32, .10]) * o.R.uniform(.7, 1.4)] * 4
        o.add(bone, V, F, np.array(T), LEAF, 0., 0., soft=True)

    def engrave(o, bone, pts, toward, width=.035, tint=(.9, .7, .4), out=.0):
        """A lit line cut in whatever this bone already carries. Each point is
        dropped onto the surface along the way to `toward` (one point or one each)."""
        mine = [p for p in o.parts if p["bone"] == o.rig.at[bone] and p["code"] not in (LEAF, CRYSTAL) and not p.get("line")]
        k, V, F = 0, [], []
        for p in mine:
            V.append(p["v"]); F.append(p["f"] + k)
            k += len(p["v"])
        tree = BVHTree.FromPolygons(np.concatenate(V).tolist(), np.concatenate(F).tolist())
        toward = np.broadcast_to(np.asarray(toward, float), np.shape(pts))
        hits = []
        for a, c in zip(np.asarray(pts, float), toward):
            d = unit(c - a)
            at = tree.ray_cast(Vector(a - d * 3), Vector(d), 9.)[0]
            if at is not None:
                hits.append(np.array(at) - d * out)
        if len(hits) > 2:
            w = np.full(len(hits), width)
            w[0] = w[-1] = width * .3
            o.tube(bone, hits, w, 4, tint, ROCK, 0., 1., knots=0)["line"] = True

    # --- finding room
    def tree(o):
        V = np.concatenate([p["v"] for p in o.parts if p["code"] != LEAF])
        k, F = 0, []
        for p in o.parts:
            if p["code"] != LEAF:
                F.append(p["f"] + k)
                k += len(p["v"])
        return BVHTree.FromPolygons(V.tolist(), np.concatenate(F).tolist())

    def tops(o, count, bones=None, least_up=.75, where=None):
        """Points on open upward faces: (bone, point, normal)."""
        tree, out = o.tree(), []
        parts = [p for p in o.parts if p["code"] not in (LEAF, CRYSTAL) and (bones is None or o.rig.names[p["bone"]] in bones)]
        area = np.array([len(p["v"]) ** 0 * np.prod(np.ptp(p["v"], axis=0)[[0, 2]]) for p in parts])
        for _ in range(count * 30):
            if len(out) >= count:
                break
            p = parts[o.R.choice(len(parts), p=area / area.sum())]
            i = o.R.integers(len(p["v"]))
            v, n = p["v"][i], p["n"][i]
            if n[1] < least_up or (where is not None and not where(v)):
                continue
            if tree.ray_cast(Vector(v + n * .05), Vector((0, 1, 0)), 3.)[0] is None:
                out.append((o.rig.names[p["bone"]], v, n))
        return out

    def grass(o, count, bones=None, where=None, **kw):
        by = {}
        for b, v, n in o.tops(count, bones, where=where):
            by.setdefault(b, []).append((v, n))
        for b, places in by.items():
            o.tufts(b, places, **kw)

    def hulls(o):
        """The outline of each bone's hard pieces, for keeping them out of the ground."""
        from scipy.spatial import ConvexHull
        out = {}
        for i, n in enumerate(o.rig.names):
            V = [p["v"] for p in o.parts if p["bone"] == i and p["code"] != LEAF and not p.get("hangs")]
            if V:
                V = np.concatenate(V)
                out[n] = V[ConvexHull(V).vertices] - o.rig.head[i]
        return out

    def mesh(o, ao=2.2, rays=28):
        """Joins everything and shades it: dark where pieces crowd together."""
        o.rig.hulls = o.hulls()
        tree = o.tree()
        dirs = np.array([unit(o.R.normal(size=3)) for _ in range(rays)])
        out = {k: [] for k in ("v", "n", "f", "c", "rest", "code", "j")}
        k = 0
        for p in o.parts:
            open_ = np.ones(len(p["v"]))
            if p["code"] != LEAF:
                for i, (v, n) in enumerate(zip(p["v"], p["n"])):
                    d = dirs * np.where(dirs @ n < 0, -1, 1)[:, None]
                    s = 0.
                    base = Vector(v + n * .03)
                    for q in d:
                        far = tree.ray_cast(base, Vector(q), ao)[3]
                        s += 1. if far is None else (far / ao) ** .7
                    open_[i] = s / rays
            shade = .34 + .66 * open_ ** 1.1
            tint = p["tint"] * shade[:, None] * np.array([1., 1., 1.]) + (1 - shade)[:, None] * np.array([.02, .015, .035])
            up = np.clip(p["n"][:, 1], 0, 1)
            moss = p["moss"] * np.clip(.25 + .9 * up, 0, 1) * np.clip(open_ * 1.2, 0, 1)
            out["v"].append(p["v"]); out["n"].append(p["n"]); out["f"].append(p["f"] + k)
            out["c"].append(np.c_[np.clip(tint, 0, 1), np.clip(moss, 0, 1)])
            out["code"].append(p["code"] + np.clip(p["glow"], 0, 1) * .9)
            out["j"].append(np.full(len(p["v"]), p["bone"]))
            k += len(p["v"])
        m = {q: np.concatenate(v) for q, v in out.items() if v}
        m["rest"] = m["v"].copy()
        m["rest"] -= m["rest"].min(0)  # kept above zero: the engine packs it more finely
        m["j"] = np.c_[m["j"], np.zeros((len(m["j"]), 3), int)]
        m["w"] = np.tile([1., 0, 0, 0], (len(m["j"]), 1))
        return m
