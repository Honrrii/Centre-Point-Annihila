"""Living bodies: soft clay blended over a skeleton, skinned by which bone each
bit of clay belongs to, then painted. Claws, horns, eyes and feathers are added
as pieces of their own (solid.Body)."""
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "blender", "characters", "kit"))
from sculpt import Clay, field  # noqa: E402

from rig import turn, unit  # noqa: E402
from solid import Body, fractal, noise, sphere  # noqa: E402

FUR, HORN, EYE, PLUME, SKIN, LIGHT, MEMBRANE = range(7)  # what wildlife.gdshader knows


def mix(a, b, t):
    t = np.clip(np.asarray(t, float), 0, 1)[..., None]
    return np.asarray(a, float) * (1 - t) + np.asarray(b, float) * t


def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Beast(Body):
    def __init__(o, rig, seed=1):
        super().__init__(rig, seed)
        o.rows, o.owner = [], []

    # --- clay. Names ending in _l are made again for _r on the other side.
    def _put(o, bone, make):
        for s, n in ((1, bone), (-1, bone[:-2] + "_r")) if bone.endswith("_l") else ((1, bone),):
            c = Clay()
            make(c, s)
            o.rows.append(c.r[0])
            o.owner.append(o.rig.at[n])

    def ball(o, bone, at, r, rot=(0, 0, 0), k=.06, cut=False):
        o._put(bone, lambda c, s: c.ball((at[0] * s, at[1], at[2]), r, k, turn(rot[0], rot[1] * s, rot[2] * s), cut, False))

    def limb(o, bone, a, b, ra, rb, k=.05, cut=False):
        o._put(bone, lambda c, s: c.limb((a[0] * s, a[1], a[2]), (b[0] * s, b[1], b[2]), ra, rb, k, cut, False))

    def both(o, bone, at, r, k=.03, rot=(0, 0, 0), cut=False):
        """A pair on a bone in the middle: cheeks, brows, nostrils."""
        for s in (1, -1):
            c = Clay()
            c.ball((at[0] * s, at[1], at[2]), r, k, turn(rot[0], rot[1] * s, rot[2] * s), cut, False)
            o.rows.append(c.r[0])
            o.owner.append(o.rig.at[bone])

    def skin(o, h, triangles, paint, soft=.035, fluff=.8, code=FUR, pad=.12):
        """Clay to mesh to a weighted, painted part."""
        from skimage.measure import marching_cubes
        rows = np.array(o.rows)
        c = Clay()
        c.r = list(rows)
        solid = rows[rows[:, 1] == 0]
        pts = np.concatenate([np.where((solid[:, 0] == 0)[:, None], solid[:, 4:7] - solid[:, 7:10].max(1, keepdims=True), np.minimum(solid[:, 4:7], solid[:, 7:10]) - solid[:, 10:12].max(1, keepdims=True)),
                              np.where((solid[:, 0] == 0)[:, None], solid[:, 4:7] + solid[:, 7:10].max(1, keepdims=True), np.maximum(solid[:, 4:7], solid[:, 7:10]) + solid[:, 10:12].max(1, keepdims=True))])
        lo, hi = pts.min(0) - pad * .4, pts.max(0) + pad * .4
        ax = [np.arange(a, b, h) for a, b in zip(lo, hi)]
        g = np.stack(np.meshgrid(*ax, indexing="ij"), -1)
        V, F, _, _ = marching_cubes(field(rows, g.reshape(-1, 3)).reshape(g.shape[:3]), 0.)
        V = V * h + lo
        V, F = reduce(V, F, triangles)
        N = c.normal(V, h * .5)
        fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
        if (fn * N[F[:, 0]]).sum() < 0:
            F = F[:, ::-1]
        # Weights: nearness to each bone's own clay.
        near = np.full((len(V), len(o.rig.names)), 9.)
        owner = np.array(o.owner)
        for b in set(o.owner):
            mine = rows[(owner == b) & (rows[:, 1] == 0)]
            if len(mine):
                near[:, b] = field(mine, V)
        w = np.exp(-(near - near.min(1, keepdims=True)) / soft)
        w[w < .03] = 0
        J = np.argsort(-w, 1)[:, :4]
        W = np.take_along_axis(w, J, 1)
        W /= W.sum(1, keepdims=True)
        J = np.where(W > 0, J, 0)
        if J.shape[1] < 4:
            J, W = (np.c_[q, np.zeros((len(q), 4 - q.shape[1]), q.dtype)] for q in (J, W))
        open_ = np.zeros(len(V))
        size = np.ptp(V[:, 1])
        for d, k in ((.03, .3), (.08, .35), (.18, .35)):
            open_ += k * np.clip(c.at(V + N * d * size) / (d * size), 0, 1.1)
        bones = np.array(o.rig.names)
        tint = paint(V, N, lambda *names: sum(w[:, o.rig.at[n]] for n in names if n in o.rig.at) / w.sum(1))
        p = dict(bone=0, v=V, f=F, n=N, tint=np.asarray(tint), code=code, moss=fluff, glow=np.zeros(len(V)), j=J, w=W, open=np.clip(open_, 0, 1))
        o.parts.append(p)
        o.clay = c
        return p

    # --- small pieces
    def eye(o, at, r, tint=(.05, .03, .02), bone="head", lid=(.12, .09, .07), slit=0., shine=0.):
        """A dark, wet ball under a lid that gives it a look."""
        for s in (1, -1):
            S, F = sphere(2)
            c = np.array([at[0] * s, at[1], at[2]])
            tone = np.tile(np.asarray(tint, float), (len(S), 1))
            if slit:
                tone[(np.abs(S[:, 2]) < slit) & (S[:, 0] * s > .5)] = (.01, .01, .01)
            o.add(bone, S * r + c, F, tone, EYE, 0, shine, soft=True)
            upper = S[:, 1] > -.05
            keep = [f for f in F if all(upper[i] for i in f)]
            ids = np.unique(keep)
            back = {v: i for i, v in enumerate(ids)}
            L = S[ids] * r * 1.18 + c + np.array([0, r * .28, 0])
            o.add(bone, L, [[back[i] for i in f] for f in keep], lid, FUR, .3, soft=True)

    def leaf(o, bone, base, tip, width, cup=.35, face=(0, 0, 1), tint=(.4, .3, .2), inner=None, code=FUR, point=1.6, pair=True, rows=7, glow=0., curl=0.):
        """An ear, fin, scale or petal: a cupped blade from base to tip."""
        for s, n in ((1, bone), (-1, bone[:-2] + "_r")) if bone.endswith("_l") else ((1, bone),) + (((-1, bone),) if pair and abs(base[0]) > 1e-6 else ()):
            f = np.array([s, 1, 1])
            a, b, q = np.asarray(base) * f, np.asarray(tip) * f, np.asarray(face, float) * f
            d = b - a
            L = np.linalg.norm(d)
            x = unit(np.cross(q, d))
            out = unit(np.cross(d, x))
            V, F, C = [], [], []
            for i in range(rows):
                u = i / (rows - 1)
                w = width * np.sqrt(max(1 - u ** 5, 0)) * min(.4 + u * 2, 1) + width * .02 if point == 0 else width * (np.sin(np.pi * min(u ** .75 * .94 + .06, 1.)) ** .8 if point < 2 else np.sin(np.pi * u ** .5)) * (1 if u < 1 else 0) + width * .03
                for j in range(5):
                    v = j / 2 - 1
                    V.append(a + d * u + x * v * w - out * (cup * w * (1 - v * v)) + out * curl * L * u * u)
                    C.append(np.asarray(tint) if inner is None else np.asarray(inner) * (1 - abs(v) ** 3) + np.asarray(tint) * abs(v) ** 3)
            for i in range(rows - 1):
                for j in range(4):
                    k = i * 5 + j
                    F += [(k, k + 1, k + 6), (k, k + 6, k + 5)]
            V, F = np.array(V), np.array(F)
            m = len(V)
            back = np.asarray(tint, float)
            o.add(n, np.r_[V, V + (-out) * max(width * .05, .002)], np.r_[F, F[:, ::-1] + m], np.r_[np.array(C), np.tile(back, (m, 1))], code, .5, glow, soft=True)

    def tuft(o, bone, places, length, width, tint, tint2=None, droop=.4, count=5, spread=.5, code=FUR, fluff=1.):
        """Locks of hair or feathers: flat blades from each (point, way)."""
        V, F, C, N = [], [], [], []
        tint2 = tint if tint2 is None else tint2
        for at, way in places:
            at, way = np.asarray(at, float), unit(way)
            for _ in range(count):
                d = unit(way + o.R.normal(size=3) * spread * .5)
                side = unit(np.cross(d, unit(at - (0, at[1], at[2]) + np.array([1e-3, .3, 0]))))
                L = length * o.R.uniform(.7, 1.25)
                p = at + o.R.normal(size=3) * width * .5
                k = len(V)
                m, e = p + d * L * .5 - np.array([0, droop * L * .12, 0]), p + d * L - np.array([0, droop * L * .5, 0])
                V += [p - side * width, p + side * width, m - side * width * .8, m + side * width * .8, e]
                F += [(k, k + 1, k + 3), (k, k + 3, k + 2), (k + 2, k + 3, k + 4)]
                t = o.R.uniform(.85, 1.15)
                C += [np.asarray(tint) * t * .8] * 2 + [mix(tint, tint2, .5) * t] * 2 + [np.asarray(tint2) * t]
        return o.add(bone, V, F, np.array(C), code, fluff, 0., soft=True)

    def spots(o, count, where=None):
        """Points on the clay with their normals."""
        p = next(q for q in o.parts if "open" in q)
        ok = np.arange(len(p["v"])) if where is None else np.where(where(p["v"], p["n"]))[0]
        pick = o.R.choice(ok, min(count, len(ok)), replace=False)
        return [(p["v"][i], p["n"][i], o.rig.names[p["j"][i][np.argmax(p["w"][i])]]) for i in pick]

    def finish(o):
        out = {k: [] for k in ("v", "n", "f", "c", "code", "j", "w")}
        k = 0
        for p in o.parts:
            n = len(p["v"])
            shade = .45 + .55 * p["open"] if "open" in p else np.ones(n)
            out["v"].append(p["v"]); out["n"].append(p["n"]); out["f"].append(np.asarray(p["f"]) + k)
            out["c"].append(np.c_[np.clip(p["tint"] * shade[:, None], 0, 1), np.full(n, p["moss"]) if np.ndim(p["moss"]) == 0 else p["moss"]])
            out["code"].append(p["code"] + np.clip(p["glow"], 0, 1) * .9)
            out["j"].append(p["j"] if "j" in p else np.c_[np.full(n, p["bone"]), np.zeros((n, 3), int)])
            out["w"].append(p["w"] if "w" in p else np.tile([1., 0, 0, 0], (n, 1)))
            k += n
        m = {q: np.concatenate(v) for q, v in out.items()}
        m["rest"] = m["v"] - m["v"].min(0)
        return m


def reduce(V, F, triangles):
    if len(F) <= triangles:
        return V, F
    me = bpy.data.meshes.new("t")
    me.from_pydata(V.tolist(), [], F.tolist())
    ob = bpy.data.objects.new("t", me)
    bpy.context.scene.collection.objects.link(ob)
    d = ob.modifiers.new("d", "DECIMATE")
    d.ratio = triangles / len(F)
    done = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    done.calc_loop_triangles()
    v = np.empty(len(done.vertices) * 3)
    done.vertices.foreach_get("co", v)
    f = np.empty(len(done.loop_triangles) * 3, int)
    done.loop_triangles.foreach_get("vertices", f)
    bpy.data.objects.remove(ob)
    return v.reshape(-1, 3), f.reshape(-1, 3)
