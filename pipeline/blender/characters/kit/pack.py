"""Builds the people kit and writes it for the game.

    python pack.py OUT        (needs the MakeHuman data, see README.md)

OUT/kit.bin and OUT/kit.json hold the pieces, builds, heads and clips; the
painted layers are PNGs. game/tools/import_people_kit.gd turns them into
resources. Positions leave here in the game's axes: y up, facing -z, metres.
"""
import hashlib
import json
import os
import sys
import time

import bpy
import cv2
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from scipy.ndimage import distance_transform_edt
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

import beasts
import bones
import coats
import clips as C
import clips_serpent
import cloth
import face
import faces
import folds
import stone
import garments as GA
import hairs
import lashes
import marks
import props
import shapes as face_shapes
import serpent
import skins
import wings
from bodies import BUILDS, K, ORDER, RIG
from heads import G as MH, canonical, corner_uv, huv, joint, ss
from rast import raster, tris, vnormals

S = 1024
EXTRA = ["jaw", "lid_l", "lid_r", "ear_l", "ear_r", "tail_01", "tail_02", "tail_03", "tail_04", "tail_05", "hair_01", "hair_02"]
BONES = ORDER + EXTRA
BI = {b: i for i, b in enumerate(BONES)}
PARENT = {b: (RIG[b]["parent"] if RIG[b]["parent"] != "Root" else None) for b in ORDER}
PARENT.update({b: "head" for b in ("jaw", "lid_l", "lid_r", "ear_l", "ear_r")})
PARENT.update({"hair_01": "head", "hair_02": "hair_01", "tail_01": "pelvis"})
PARENT.update({f"tail_0{i}": f"tail_0{i-1}" for i in range(2, 6)})
grain = lambda P, k: np.round(P * k) / k
game = lambda P: np.asarray(P, float) * [-1, 1, -1]


class Blob:
    """Arrays laid end to end, named in a JSON index."""

    def __init__(o):
        o.data, o.at = [], 0

    def __call__(o, a, kind="f4"):
        b = np.ascontiguousarray(a, dtype=kind).tobytes()
        b += b"\0" * (-len(b) % 4)
        o.data.append(b)
        o.at += len(b)
        return [o.at - len(b), int(np.size(a)), kind]


blob = Blob()
LAYERS = []  # (name, image)


def layer(name, img=None):
    for i, (n, _) in enumerate(LAYERS):
        if n == name:
            return i
    LAYERS.append([name, img if img is not None else np.zeros((S, S, 3), "f4") + [0.5, 0, 0]])
    return len(LAYERS) - 1


def unwrap(P, F, margin=0.006):
    """Smart UVs for a piece without any, in 0..1. Slow, so kept on disk."""
    key = hashlib.md5(np.round(P, 4).tobytes() + json.dumps(F).encode()).hexdigest()
    os.makedirs("uv", exist_ok=True)
    if os.path.exists(f"uv/{key}.json"):
        return json.load(open(f"uv/{key}.json"))
    me = bpy.data.meshes.new("u")
    me.from_pydata([tuple(p * 20) for p in P], [], F)  # Blender drops very small faces
    ob = bpy.data.objects.new("u", me)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    me.uv_layers.new()
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=np.radians(70), island_margin=0.002, area_weight=0.3, scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(margin=margin, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    uv = np.zeros(len(me.loops) * 2, "f4")
    me.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    out, i = [], 0
    for q in F:
        out.append(uv[i : i + len(q)].tolist())
        i += len(q)
    bpy.data.objects.remove(ob)
    json.dump(out, open(f"uv/{key}.json", "w"))
    return out


def islands(T, U):
    """Which pieces of a layout hang together: one number for each triangle."""
    a, b = T, np.roll(T, -1, 1)
    ends = np.concatenate([np.round(U, 5), np.round(np.roll(U, -1, 1), 5)], 2)
    edge = {}
    links = []
    for t in range(len(T)):
        for k in range(3):
            e = ends[t, k]
            key = tuple(sorted([(a[t, k], e[0], e[1]), (b[t, k], e[2], e[3])]))
            links.append((t, edge.setdefault(key, t)))
    i, j = np.array(links).T
    return connected_components(coo_matrix((np.ones(len(i)), (i, j)), (len(T), len(T))), directed=False)[1]


def mend(P, F, uv, S=1024, crumb=12):
    """Crumbs of a few faces, and slivers that land on another face's paint, would
    show as chips. They give up their place and are folded out beside a neighbour,
    or laid by themselves where the layer is empty."""
    P, uv = np.asarray(P, float), [np.array(q, float) for q in uv]
    T, U = np.array(F), np.array(uv)
    assert T.shape[1] == 3, "mend() wants triangles"
    n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    size = np.linalg.norm(n, axis=1)
    n /= size[:, None] + 1e-12
    big = np.ptp(P, 0).max()
    grid = np.array([(i, j, 6 - i - j) for i in range(7) for j in range(7 - i)]) / 6.0
    grid = grid * 0.94 + 0.02
    part = islands(T, U)
    gone = np.bincount(part)[part] <= crumb
    if gone.all():
        return U.tolist()
    U[gone] = 0
    real = np.einsum("gk,tkc->tgc", grid, P[T])
    for _ in range(8):
        X = np.concatenate([U * S, np.zeros((len(T), 3, 1))], 2).reshape(-1, 3)
        _, pos, ID = raster(X, np.arange(len(X)).reshape(-1, 3), P[T], S, S)
        i = distance_transform_edt(ID < 0, return_distances=False, return_indices=True)
        bled, near = pos[i[0], i[1]], ID[i[0], i[1]]  # as the paint runs past its islands
        at = np.einsum("gk,tkc->tgc", grid, U) * S
        x, y = np.clip(at[..., 0].astype(int), 0, S - 1), np.clip(at[..., 1].astype(int), 0, S - 1)
        won = near[y, x]
        far = np.linalg.norm(bled[y, x] - real, axis=2) / big
        turned = np.einsum("tgk,tk->tg", n[won], n) < 0.4  # the inside of a socket behind its own rim
        t, g = np.nonzero(((far > 0.012) | (far > 0.0025) & turned) & ~gone[:, None])
        w = won[t, g]
        lose = np.where(size[t] < size[w], t, w)
        # islands that touch would run into each other wherever the paint is softened
        count = np.bincount(part[~gone], minlength=len(part))
        for dy, dx in ((0, 5), (5, 0), (4, 4), (4, -4), (0, 2), (2, 0), (0, 1), (1, 0)):
            a, b = ID[: S - dy, max(0, -dx) : S - max(0, dx)], ID[dy:, max(0, dx) : S + min(0, dx)]
            pa, pb = pos[: S - dy, max(0, -dx) : S - max(0, dx)], pos[dy:, max(0, dx) : S + min(0, dx)]
            apart = np.linalg.norm(pa - pb, axis=2) / big
            y, x = np.nonzero((a >= 0) & (b >= 0) & (apart > np.where(part[a] == part[b], 0.036, 0.010)))
            a, b = a[y, x], b[y, x]
            less = np.where(part[a] == part[b], size[a] < size[b], count[part[a]] < count[part[b]])
            lose = np.r_[lose, np.where(less, a, b)]
        lose = np.unique(lose)
        if not len(lose):
            break
        gone[lose] = True
        U[lose] = 0
    crumbs = gone.sum()
    own = np.where(ID >= 0, part[ID], -1)
    unfold(P, T, U, part, gone, own)
    park(P, T, U, gone, own)
    print(f"mended {crumbs} of {len(T)} faces, {gone.sum()} without paint of their own")
    return U.tolist()


def park(P, T, U, gone, own, gap=5):
    """Lay what is still loose on empty parts of the layer, face by face."""
    S = len(own)
    ok = ~gone
    span = lambda Q: np.linalg.norm(Q[:, 1] - Q[:, 0], axis=1)
    scale = np.median(span(U[ok]) * S / (span(P[T[ok]]) + 1e-9))
    taken = own >= 0
    taken[[0, -1]] = taken[:, [0, -1]] = True
    flat = {}
    for t in np.flatnonzero(gone):
        a, b, c = P[T[t]] * scale
        e = b - a
        w = np.linalg.norm(e) + 1e-9
        s = (c - a) @ e / w
        q = np.array([[0, 0], [w, 0], [s, np.linalg.norm(c - a - e / w * s)]])
        flat[t] = q - (q.max(0) + q.min(0)) / 2
    todo = sorted(flat, key=lambda t: -np.abs(flat[t]).max())
    while todo:
        room = distance_transform_edt(~taken)
        order = np.argsort(-room.ravel())[::7]
        left, busy, at = [], np.zeros((0, 3)), 0
        for t in todo:
            r = np.linalg.norm(flat[t], axis=1).max() + gap
            while at < len(order):
                y, x = divmod(order[at], S)
                near = len(busy) and (np.hypot(busy[:, 0] - x, busy[:, 1] - y) < busy[:, 2] + r).any()
                if room[y, x] < r or not near:
                    break
                at += 1
            if at >= len(order) or room.ravel()[order[at]] < r:
                left.append(t)
                continue
            busy = np.r_[busy, [[x, y, r]]]
            U[t], gone[t] = (flat[t] + [x + 0.5, y + 0.5]) / S, False
            q = np.rint(np.array([(i, j, 12 - i - j) for i in range(13) for j in range(13 - i)]) / 12 @ flat[t] + [x, y]).astype(int)
            taken[q[:, 1], q[:, 0]] = True
        if len(left) == len(todo):
            break
        todo = left


def unfold(P, T, U, part, gone, own, gap=4):
    """Hinge loose faces out of the edge of an island, wherever its layer is free."""
    S = len(own)
    grid = np.array([(i, j, 30 - i - j) for i in range(31) for j in range(31 - i)]) / 30.0  # finer than a texel
    around = np.array([(i, j) for i in (-gap, 0, gap) for j in (-gap, 0, gap)])
    beside = {}
    for t in range(len(T)):
        for k in range(3):
            beside.setdefault(frozenset((T[t, k], T[t, (k + 1) % 3])), []).append((t, k))
    found = True
    while found:
        found = False
        for t in np.flatnonzero(gone):
            for k in range(3):
                a, b, c = T[t, k], T[t, (k + 1) % 3], T[t, (k + 2) % 3]
                for n, j in beside[frozenset((a, b))]:
                    if gone[n] or n == t:
                        continue
                    ua, ub, un = U[n][list(T[n]).index(a)], U[n][list(T[n]).index(b)], U[n, (j + 2) % 3]
                    e, eu = P[b] - P[a], ub - ua
                    s = (P[c] - P[a]) @ e / (e @ e)
                    high = np.linalg.norm(P[c] - P[a] - s * e) / np.sqrt(e @ e)
                    side = np.array([-eu[1], eu[0]])
                    side = side if side @ (un - ua) < 0 else -side
                    uc = ua + s * eu + side * high
                    q = np.array([ua, ub, uc])
                    x = np.rint((grid @ q)[:, None] * S - 0.5 + around).astype(int).reshape(-1, 2)
                    if x.min() < 0 or x.max() >= S:
                        continue
                    there = own[x[:, 1], x[:, 0]]
                    if ((there >= 0) & (there != part[n])).any():
                        continue
                    inner = np.rint((grid[(grid > 0.09).all(1)] @ q) * S - 0.5).astype(int)
                    if (own[inner[:, 1], inner[:, 0]] >= 0).any():
                        continue  # it would fold back over its own island
                    U[t, k], U[t, (k + 1) % 3], U[t, (k + 2) % 3] = q
                    part[t], gone[t], found = part[n], False, True
                    put = np.rint((grid @ q) * S - 0.5).astype(int)
                    own[put[:, 1], put[:, 0]] = part[n]
                    break
                if not gone[t]:
                    break


def reduce(P, F, uv, ratio, blend=True, keep=None):
    """Fewer triangles. Returns triangles, their UVs, and each new vertex as a
    blend of three old ones, so the result can follow any other build. `keep`
    says, for each vertex, how dearly it should be held on to."""
    me = bpy.data.meshes.new("r")
    me.from_pydata([tuple(p) for p in P], [], F)
    lay = me.uv_layers.new()
    lay.data.foreach_set("uv", np.concatenate([np.array(q) for q in uv]).ravel())
    ob = bpy.data.objects.new("r", me)
    bpy.context.collection.objects.link(ob)
    if ratio < 1:
        m = ob.modifiers.new("d", "DECIMATE")
        m.ratio = ratio
        m.use_collapse_triangulate = True
        if keep is not None:  # spend the triangles where they are looked at
            vg = ob.vertex_groups.new(name="spend")
            for i, k in enumerate(keep):
                vg.add([i], float(1 - k), "REPLACE")
            m.vertex_group, m.vertex_group_factor = "spend", 1.0
    e = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    V = np.array([x.co[:] for x in e.vertices])
    U = np.zeros(len(e.loops) * 2, "f4")
    e.uv_layers[0].data.foreach_get("uv", U)
    U = U.reshape(-1, 2)
    Fv, Fu = [], []
    for p in e.polygons:
        vi, li = list(p.vertices), list(p.loop_indices)
        for i in range(1, len(vi) - 1):
            Fv.append([vi[0], vi[i], vi[i + 1]])
            Fu.append([U[li[0]], U[li[i]], U[li[i + 1]]])
    bpy.data.objects.remove(ob)
    if not blend:
        return np.array(Fv), None, V, None
    T = tris(F)
    if ratio >= 1:
        idx = np.repeat(np.arange(len(P))[:, None], 3, 1)
        bary = np.tile([1.0, 0, 0], (len(P), 1))
    else:
        tree = BVHTree.FromPolygons([Vector(p) for p in P], T.tolist())
        idx, bary = np.zeros((len(V), 3), int), np.zeros((len(V), 3))
        for i, p in enumerate(V):
            q, _, k, _ = tree.find_nearest(Vector(p))
            a, b, c = P[T[k]]
            A = np.stack([b - a, c - a], 1)
            w = np.linalg.lstsq(A, np.array(q) - a, rcond=None)[0].clip(0, 1)
            idx[i], bary[i] = T[k], [1 - w.sum(), w[0], w[1]]
    return np.array(Fv), np.array(Fu), idx, bary


def split(Fv, Fu):
    """Corners with their own UV become vertices of their own."""
    key, inv = np.unique(np.c_[Fv.ravel(), np.round(Fu.reshape(-1, 2) * 8192).astype(int)], axis=0, return_inverse=True)
    return key[:, 0], key[:, 1:] / 8192.0, inv.reshape(-1, 3)


def simplify(P, F, target):
    """A clean mesh of about `target` triangles from raw clay."""
    Fv, _, idx, bary = reduce(P, [list(map(int, q)) for q in F], [[[0, 0]] * 3] * len(F), target / len(F), blend=False)
    return idx, Fv


PIECES = {}
PLAITS = {}  # braids in each hairstyle, see hairs.plait
ON_HEAD = {}  # what sits on a person's head by its fit: (points, triangles)
TUSK = 48
BAKES = {}  # the bare limbs, to be painted again in fur, scales and stone


def add_piece(name, P, F, uv, W, kind, lay, rect, slot, lods, two=0, metal=0.0, organic=0.0, ao=None, extra=None, fine=None, n=None):
    """Topology of one piece at each level of detail, near and far. `fine` is for
    people seen from very near: the share of the triangles to keep, or a surface of
    its own on the same points as (triangles, UVs) and maybe the share of it to keep,
    laid out like `uv`."""
    x0, y0, w = rect
    laid = lambda uv: [(np.array(q) * w / S + [x0 / S, 1 - (y0 + w) / S]).tolist() for q in uv]
    uv = laid(uv)
    rec = dict(kind=kind, layer=lay, slot=slot, two=two, metal=metal, organic=organic, lods=[], **(extra or {}))
    rec["_"] = []
    T = tris(F)
    n = vnormals(P, T) if n is None else n
    fingers = [BI[b] for b in ORDER if b[-4:-2] in ("01", "02", "03") and b.split("_")[0] in ("thumb", "index", "middle", "ring", "pinky")]
    hands = 0.5 * np.clip(W[:, fingers + [BI["hand_l"], BI["hand_r"]]].sum(1) * 1.5, 0, 1) if name == "arms" else None
    todo = [(F, uv, r) for r in lods if r > 0]
    if fine is not None:
        rec["fine"] = len(todo)
        todo.append((F, uv, fine) if isinstance(fine, float) else (fine[0], laid(fine[1]), fine[2] if len(fine) > 2 else 1))
    if isinstance(fine, tuple) and lods:  # each surface has its own normals
        n = np.where(np.isin(np.arange(len(P)), np.unique(tris(fine[0])))[:, None], vnormals(P, tris(fine[0])), n)
    for F, uv, r in todo:
        Fv, Fu, idx, bary = reduce(P, F, uv, r, keep=hands if r > 0.2 else None)
        src, U, Fi = split(Fv, Fu)
        idx, bary = idx[src], bary[src]
        Wv = np.einsum("ij,ijk->ik", bary, W[idx])
        top = np.argsort(-Wv, 1)[:, :4]
        ww = np.take_along_axis(Wv, top, 1)
        total = ww.sum(1, keepdims=True)
        if kind != "prop" and not total.all():
            raise ValueError(f"{name}: {int((total == 0).sum())} points follow no bone")
        ww /= np.where(total == 0, 1, total)  # tools follow a hand, not bones
        # the winding must agree with the piece's own normals
        Pv, Nv = np.einsum("ij,ijk->ik", bary, P[idx]), np.einsum("ij,ijk->ik", bary, n[idx])
        g = np.cross(Pv[Fi[:, 1]] - Pv[Fi[:, 0]], Pv[Fi[:, 2]] - Pv[Fi[:, 0]])
        bad = (g * Nv[Fi].mean(1)).sum(1) < 0
        Fi[bad] = Fi[bad][:, ::-1]
        occ = np.ones(len(src)) if ao is None else np.einsum("ij,ij->i", bary, ao[idx])
        rec["lods"].append(
            dict(
                n=len(src),
                tris=len(Fi),
                index=blob(Fi[:, ::-1], "i4"),  # the game winds the other way
                uv=blob(np.c_[U[:, 0], 1 - U[:, 1]]),
                bones=blob(top, "i4"),
                weights=blob(grain(ww, 256)),
                ao=blob(occ),
            )
        )
        rec["_"].append((idx, bary))
    PIECES[name] = rec
    return rec


def most(F, n):
    """The share of a surface that stays within `n` triangles."""
    return min(1.0, n / len(tris(F)))


def shapes(rec, P, n):
    """Vertex data of a piece on one body or head."""
    out = []
    for idx, bary in rec["_"]:
        p, m = np.einsum("ij,ijk->ik", bary, P[idx]), np.einsum("ij,ijk->ik", bary, n[idx])
        m /= np.linalg.norm(m, axis=1, keepdims=True) + 1e-9
        out.append([blob(grain(game(p), 8192)), blob(grain(game(m), 128))])  # rounded so it packs small
    return out


wide = lambda W: np.c_[W, np.zeros((len(W), len(BONES) - W.shape[1]), "f4")]


def one(n, **b):
    W = np.zeros((n, len(BONES)), "f4")
    for k, a in b.items():
        W[:, BI[k]] = a
    return W


# ------------------------------------------------------------------- clothes
CELL = {  # piece: (layer, column, row, cells per side)
    "boots": ("feet", 0, 0, 2), "shoes": ("feet", 1, 0, 2), "bracers": ("feet", 0, 1, 2),
    "arms": ("limbs", 0, 0, 2), "shins": ("limbs", 1, 0, 2), "bust": ("limbs", 0, 1, 2), "shanks": ("limbs", 1, 1, 2),
    "skirt_short": ("skirts", 0, 0, 2), "coat_tail": ("skirts", 1, 0, 2), "apron": ("skirts", 0, 1, 2), "cloak": ("skirts", 1, 1, 2),
    "shawl": ("drape", 0, 0, 2), "scarf": ("drape", 1, 0, 2), "collar": ("drape", 0, 2, 4), "belt": ("drape", 1, 2, 4), "sash": ("drape", 2, 2, 4), "belt_over": ("drape", 1, 2, 4), "sash_over": ("drape", 2, 2, 4),
    "strap": ("drape", 3, 2, 4), "buckle": ("drape", 0, 3, 4), "pouch": ("drape", 1, 3, 4), "satchel": ("drape", 2, 3, 4),
}
def bare(b):
    fig = GA.figure("woman")
    val, red, dark = cloth.skin(b, fig=fig)
    collar = ss(0.125, 0.08, np.linalg.norm(b["pos"] - (fig.J["neck_01"][0] + [0, 0.02, 0]), axis=-1))
    return val + (face.NECK_TONE - val) * collar, red * (1 - collar), dark


PAINT = {
    "shirt": lambda b: cloth.placket(b, GA.figure("woman"), cloth.cloth(b, 1.0, 0.020, None, gradient=(0.75, 1.3), seed=1)),
    "shirt_rolled": lambda b: cloth.placket(b, GA.figure("woman"), cloth.cloth(b, 0.9, 0.024, None, gradient=(0.75, 1.3), seed=2)),
    "robe_top": lambda b: cloth.cloth(b, 0.9, 0.036, "wave", gradient=(0.75, 1.3), seed=3),
    "vest": lambda b: cloth.cloth(b, 0.45, 0.034, "leaf", seed=4),
    "jerkin": lambda b: cloth.leather(b, 0.012, seed=24),
    "coat": lambda b: cloth.cloth(b, 0.7, 0.034, "diamond", gradient=(0.75, 1.3), seed=5),
    "trousers": lambda b: cloth.cloth(b, 0.9, 0.0, gradient=(0.2, 0.8), worn=1.0, seed=6),
    "breeches": lambda b: cloth.cloth(b, 1.0, 0.022, gradient=(0.4, 0.9), seed=7),
    "boots": lambda b: cloth.leather(b, 0.010, seed=26),
    "shoes": lambda b: cloth.leather(b, 0.008, seed=27),
    "bracers": lambda b: cloth.leather(b, 0.008, seed=28),
    "arms": bare,
    "shins": bare,
    "bust": bare,
    "shanks": bare,
    "skirt_short": lambda b: cloth.cloth(b, 0.7, 0.032, "wave", gradient=(0.6, 1.0), seed=8, pleats=45),
    "skirt_long": lambda b: cloth.cloth(b, 0.8, 0.040, "leaf", gradient=(0.05, 0.6), worn=1.0, seed=9, pleats=45),
    "coat_tail": lambda b: cloth.cloth(b, 0.7, 0.036, "diamond", gradient=(0.3, 0.8), worn=0.8, seed=5, pleats=45),
    "apron": lambda b: cloth.cloth(b, 0.5, 0.014, None, gradient=(0.4, 0.8), worn=1.2, seed=10),
    "cloak": lambda b: cloth.cloth(b, 0.8, 0.036, "wave", gradient=(0.3, 1.0), worn=0.8, seed=11, pleats=45),
    "shawl": cloth.knit, "scarf": cloth.knit, "sash": cloth.knit, "sash_over": cloth.knit,
    "collar": lambda b: cloth.cloth(b, 0.6, 0.010, seed=12),
    "belt": cloth.leather, "belt_over": cloth.leather, "strap": cloth.leather, "pouch": cloth.leather, "satchel": cloth.leather,
    "buckle": cloth.metal,
}
FAR = {"skirt_long": 0.22, "skirt_short": 0.2, "coat_tail": 0.2, "cloak": 0.2, "apron": 0.2, "shawl": 0.15, "scarf": 0.12, "arms": 0.022, "shins": 0.02, "bust": 0.0, "shanks": 0.10}
NEAR = {"arms": 0.38, "shins": 0.32, "coat": 0.55, "shirt": 0.5, "shirt_rolled": 0.5, "robe_top": 0.55, "vest": 0.65, "jerkin": 0.6, "breeches": 0.7, "boots": 0.6, "trousers": 0.5, "shawl": 0.45, "cloak": 0.45, "coat_tail": 0.7, "scarf": 0.75}


def write_clothes():
    fig, base = GA.build("woman")
    for name, p in GA.PIECES.items():
        P, F = base[name]["P"], p["F"]
        lay, cx, cy, k = CELL.get(name, (name, 0, 0, 1))
        w = S / k
        rect = (cx * w + 4, cy * w + 4, w - 8)
        uv = p["uv"]
        if uv is None or p.get("grid") and name == "strap":
            uv = unwrap(P, [[int(a) for a in q] for q in F])
        L = layer(lay)
        b = cloth.bake(P, F, uv, S, rect)
        if lay == "limbs":
            BAKES[name] = b
        if name in folds.CLOTH:
            b["crease"] = folds.light(b, fig, name)
        if name in ("shawl", "scarf"):
            b["d"] = np.where(b["pos"][..., 1] < fig.neck[1] - 0.01, b["d"], 9)
        img = np.stack([np.clip(c, 0, 1) for c in PAINT[name](b)], -1)
        LAYERS[L][1][b["cell"]] = img[b["cell"]]
        far = FAR.get(name, 0.0 if name in ("buckle", "pouch", "satchel", "strap", "belt", "belt_over", "bracers", "collar") else 0.08)
        add_piece(name, P, F, uv, wide(base[name]["W"]), "body", L, rect, p["slot"], (NEAR.get(name, 1), far), p.get("two", 0), p.get("metal", 0), p.get("organic", 0), fine=1.0 if name in NEAR else None)
    return {n: GA.build(n) for n in BUILDS}


def write_builds(built):
    out = {}
    for n, (fig, pcs) in built.items():
        J = {b: fig.J[b] for b in ORDER}
        tail0 = J["pelvis"][0] + np.array([0, 0.05, -0.085]) * fig.size
        out[n] = dict(
            family=BUILDS[n][1], height=BUILDS[n][2], head_scale=BUILDS[n][3] * K, size=float(fig.size),
            joints=blob(game([J[b][0] for b in ORDER])),
            tips=blob(game([J[b][1] for b in ORDER])),
            tail=game(tail0).tolist(),
            pieces={k: shapes(PIECES[k], q["P"], q["n"]) for k, q in pcs.items()},
        )
    return out


# Whose head a build carries when its braids are laid.
WEARER = dict(
    woman="f_soft", woman_full="f_strong", man="m_calm", man_broad="orc_m", man_stout="m_round", elder="m_old", elder_woman="f_old",
    youth="m_open", slender="elf_f", slender_man="elf_m", lamia="lamia_f", lamia_man="lamia_m", dwarf="dwarf_m", dwarf_woman="dwarf_f", goblin="goblin_m",
)


def lay_braids(builds, heads, built):
    """A braid lies on the shoulder and chest of each build instead of running through them."""
    from scipy.ndimage import gaussian_filter1d
    from scipy.spatial import cKDTree

    for b, h in WEARER.items():
        fig, pcs = built[b]
        fit, s = np.array(heads[h]["fits"]["hair"]), builds[b]["head_scale"]
        k, o, c = fit[:3], game(fit[3:]), fig.J["head"][0]
        cloth_ = [(BVHTree.FromPolygons([Vector(p) for p in pcs[g]["P"]], [list(map(int, t)) for t in tris(GA.PIECES[g]["F"])]), m) for g, m in (("shirt", 0.026), ("vest", 0.014))]
        for name in ("hair_braid", "hair_twin_braids"):
            P, T = ON_HEAD[name]
            Q = P.copy()
            for line, own in PLAITS[name]:
                C = (line * k + o) * s + c
                t = np.linspace(0, 1, len(C))
                off = np.zeros_like(C)
                for step in range(8):
                    push = np.zeros_like(C)
                    for tree, room in cloth_:
                        for i, p in enumerate(C + off):
                            at, n, _, far = tree.find_nearest(Vector(p))
                            deep = room * (1 - 0.35 * t[i]) - (Vector(p) - at).dot(n)
                            if far < 0.10 and deep > 0:
                                push[i] += np.array(n) * min(deep, 0.05)
                    off = gaussian_filter1d(off + push, 1.6 if step < 6 else 0.8, axis=0) * ss(0.0, 0.12, t)[:, None]
                near = cKDTree(line).query(P[own], k=3)
                w = 1 / (near[0] + 1e-3)
                Q[own] += np.einsum("ij,ijk->ik", w / w.sum(1, keepdims=True), off[near[1]]) / (s * k)
            builds[b]["pieces"][name] = shapes(PIECES[name], Q, vnormals(Q, T))


# --------------------------------------------------------------------- heads
def head_topology():
    N = canonical()

    def visible(c):
        if c[1] < 5.30 or abs(c[0]) > 1.12:
            return False
        return not (abs(c[0]) < 0.36 and 6.36 < c[1] < 6.72 and 0.4 < c[2] < 1.17)

    fs = [q for q in MH["body"] if visible(N[q].mean(0))]
    ids = np.unique(np.concatenate(fs))
    m = -np.ones(len(N), int)
    m[ids] = np.arange(len(ids))
    return ids, [m[q].tolist() for q in fs]


def head_weights(N, ids):
    """Neck, head, jaw, eyelids and ears from where a point sits on the painted head."""
    p = N[ids]
    ax, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    W = np.zeros((len(ids), len(BONES)), "f4")
    neck = ss(6.45, 5.95, y + 0.35 * np.clip(z, -0.6, 1.0))
    line = face.MOUTH(ax)
    jaw = ss(0.012, -0.012, y - line) * ss(-0.05, 0.55, z) * ss(5.95, 6.25, y) * ss(0.95, 0.35, ax)
    lid = ss(0.004, 0.012, y - face.UPPER_LID(ax) + 0.012) * ss(0.075, 0.03, y - face.UPPER_LID(ax)) * ss(0.10, 0.16, ax) * ss(0.53, 0.47, ax) * (z > 0.6)
    ear = ss(0.82, 0.95, ax) * (y > 6.7) * (y < 7.8) * (z > -0.6) * (z < 0.5)
    left = p[:, 0] > 0
    W[:, BI["neck_01"]] = neck
    W[:, BI["jaw"]] = jaw * (1 - neck)
    W[:, BI["lid_l"]], W[:, BI["lid_r"]] = lid * left, lid * ~left
    W[:, BI["ear_l"]], W[:, BI["ear_r"]] = ear * left, ear * ~left
    W[:, BI["head"]] = np.clip(1 - W.sum(1), 0, 1)
    return W / W.sum(1, keepdims=True)


def eye_mesh(c, r, nu=14, nv=6, turn=0.0):
    """A sphere patch looking along +z (or turned outward for prey and birds)."""
    P, F, uv = [], [], []
    ct, st = np.cos(turn), np.sin(turn)
    for i in range(nu):
        for j in range(nv):
            a, ph = j / (nv - 1) * 1.40, i / nu * 2 * np.pi
            d = np.array([np.sin(a) * np.cos(ph), np.sin(a) * np.sin(ph), np.cos(a)])
            P.append(c + r * np.array([d[0] * ct + d[2] * st, d[1], -d[0] * st + d[2] * ct]))
    q = lambda i, j: [0.5 + 0.48 * j / (nv - 1) * np.cos(i / nu * 2 * np.pi), 0.5 + 0.48 * j / (nv - 1) * np.sin(i / nu * 2 * np.pi)]
    for i in range(nu):
        for j in range(nv - 1):
            i2 = (i + 1) % nu
            F.append([i * nv + j, i * nv + j + 1, i2 * nv + j + 1, i2 * nv + j])
            uv.append([q(i, j), q(i, j + 1), q(i + 1, j + 1), q(i + 1, j)])
    return np.array(P), F, uv


FACES = {  # painted once each, shared by many heads
    "face_woman": dict(brow_amount=0.85, brow_width=1.0, brow_tilt=-0.10, liner=0.75, shadow=0.45, blush=0.8, freckles=0.35, lip=(150, 66, 62), lip_amount=0.7),
    "face_man": dict(brow_amount=0.95, brow_width=1.45, brow_tilt=-0.12, liner=0.40, shadow=0.25, blush=0.5, freckles=0.2, stubble=0.35, lip=(150, 84, 76), lip_amount=0.45),
    "face_elder": dict(brow_amount=0.8, brow_width=1.35, brow_tilt=-0.14, liner=0.35, shadow=0.35, blush=0.6, freckles=0.4, age=1.0, lip=(150, 90, 82), lip_amount=0.40),
}


def tooth(c, h, r):
    """A small tusk rising from the lower lip."""
    P, F, uv = [], [], []
    for j in range(4):
        t = j / 3
        for i in range(6):
            a = i / 6 * 2 * np.pi
            k = r * (1 - t) ** 0.7
            P.append(c + [k * np.cos(a), h * t, 0.05 * np.sin(t * 2) + k * np.sin(a)])
    for j in range(3):
        for i in range(6):
            F.append([j * 6 + i, (j + 1) * 6 + i, (j + 1) * 6 + (i + 1) % 6, j * 6 + (i + 1) % 6])
            uv.append([[0.1, 0.1]] * 4)
    return np.array(P), F, uv


def write_heads():
    N = canonical()
    ids, F = head_topology()
    uv = [corner_uv(huv(N)[ids], q).tolist() for q in F]
    full = (0, 0, S)
    for n, st in FACES.items():
        layer(n, face.paint(S, masks=True, **st).astype("f4") / 255)
    for n, img in marks.people(S).items():
        layer(n, img)
    p = N[ids]
    rec = add_piece("human_head", p, F, uv, head_weights(N, ids), "head", layer("face_woman"), full, 4, (0.60, 0.045), organic=1.0, fine=1.0)
    L = layer("eyes", cloth.eyes(S))
    layer("lamp", cloth.lamp(S))
    Pe, Fe, ue = eye_mesh(np.zeros(3), 1.0)
    for i, n in enumerate(("round", "slit", "beast", "level", "lamp")):
        r = (i % 2 * S / 2, i // 2 * S / 2, S / 2) if n != "lamp" else (0, 0, S)
        for s in "lr":
            add_piece(f"eye_{n}_{s}", Pe, Fe, ue, one(len(Pe), head=1), "eye", L if n != "lamp" else layer("lamp"), r, 7, (1, 0.25), organic=0.5 if n != "lamp" else 1.0, metal=float(n == "lamp"))
    er = shapes(PIECES["eye_round_l"], Pe, vnormals(Pe, tris(Fe)))
    H = layer("hair", cloth.hair_strips(S))
    for n, fn in hairs.STYLES.items():
        d, bundles = hairs.twice(fn)
        W = one(len(d["P"]), head=1)
        h = d["hang"]
        W[:, BI["hair_01"]], W[:, BI["hair_02"]] = ss(0.25, 0.6, h) * (1 - ss(0.6, 1, h)), 0.9 * ss(0.6, 1, h)
        W[:, BI["head"]] = 1 - W[:, BI["hair_01"]] - W[:, BI["hair_02"]]
        far = 0.08
        r = add_piece("hair_" + n, d["P"], d["F"], d["uv"], W, "hair", H, full, 5, (1, far), fine=bundles, ao=d["ao"])
        every = tris(d["all"])
        r["shape"] = shapes(r, d["P"], vnormals(d["P"], every))
        ON_HEAD["hair_" + n] = d["P"], every
        PLAITS["hair_" + n] = d["plaits"]
    tk = [tooth(np.array([s * 0.19, 0, 0]), 0.17, 0.036) for s in (1, -1)]
    Pt = np.concatenate([t[0] for t in tk])
    Ft = tk[0][1] + [[a + len(tk[0][0]) for a in q] for q in tk[1][1]]
    add_piece("tusks", Pt, Ft, tk[0][2] + tk[1][2], one(len(Pt), jaw=1), "head", layer("bone"), full, 6, (1,))
    # black as a pupil: the middle of the first eye on its layer
    layer("plume", wings.paint(S))
    layer("hair_flame", wings.flaming(LAYERS[H][1]))
    global EAR_PLUMES
    EAR_PLUMES, Fp, up_, left = wings.ears()
    Wp = np.zeros((len(left), len(BONES)), "f4")
    Wp[:, BI["ear_l"]], Wp[:, BI["ear_r"]] = left, ~left
    add_piece("ear_plumes", EAR_PLUMES, Fp, up_, Wp, "head", layer("plume"), full, 12, (1, 0.25), organic=0.85)
    lobe = {s: (N[:, 0] * k > 0.80) & (N[:, 1] > 6.85) & (N[:, 1] < 7.45) & (np.abs(N[:, 2]) < 0.35) for s, k in (("l", 1), ("r", -1))}
    side = np.repeat(lashes.roots()[2], 5) > 0
    Wl = np.zeros((len(side), len(BONES)), "f4")
    Wl[:, BI["lid_l"]], Wl[:, BI["lid_r"]] = side, ~side
    add_piece("lashes", lashes.points(N), lashes.FACES, [[[0.27, 0.73]] * len(q) for q in lashes.FACES], Wl, "head", L, full, 7, (1,), organic=0.955)
    out = {}
    for n in faces.PEOPLE:
        U = faces.person(n)
        c = joint(U, "head") * [0, 1, 1]
        c = np.array([0, joint(U, "head")[1], joint(U, "head")[2]])
        nn = vnormals(U, tris(MH["body"]))
        q = (U - c)[ids]
        kin = n.split("_")[0]
        # hands of the painter: the lips meet
        gap = face.MOUTH(np.abs(p[:, 0])) - p[:, 1]
        near = (np.abs(p[:, 0]) < 0.30) & (p[:, 2] > 1.05)
        q[:, 1] += np.where(near & (gap > -0.004) & (gap < 0.10), 0.016 * (1 - ss(0.0, 0.10, gap)), 0)
        q[:, 1] -= np.where(near & (gap <= -0.004) & (gap > -0.06), 0.010 * (1 - ss(0.0, 0.06, -gap)), 0)
        pcs = {"human_head": shapes(rec, q, nn[ids])}
        Pl = lashes.points(U, 1.0 if faces.PEOPLE[n][0] == "female" else 0.55) - c
        pcs["lashes"] = shapes(PIECES["lashes"], Pl, vnormals(Pl, tris(lashes.FACES)))
        fits = {}
        for h, (k, o) in (("hair", hairs.fit(U, ids)), ("beard", hairs.fit_beard(U, ids))):
            fits[h] = [*k.tolist(), *game(o - c).tolist()]
        if kin == "orc":
            lip = U[np.argmin(np.linalg.norm(N - [0.19, 6.52, 1.2], axis=1))]
            Pq = Pt + [0, lip[1] - 0.02, lip[2] - 0.02] - c
            pcs["tusks"] = shapes(PIECES["tusks"], Pq, vnormals(Pt, tris(Ft)))
        if kin == "ember":  # a fan of feathers goes where the ear goes
            Pq = EAR_PLUMES + np.where(left[:, None], *((U - N)[lobe[s]].mean(0) for s in "lr")) - c
            pcs["ear_plumes"] = shapes(PIECES["ear_plumes"], Pq, vnormals(Pq, tris(Fp)))
        eye = {}
        for s in "lr":
            pe = U[np.unique(np.concatenate([np.array(k) for k in MH[f"helper-{s}-eye"]]))]
            ce, re = (pe.min(0) + pe.max(0)) / 2 - [0, 0, 0.012], np.ptp(pe[:, 0]) / 2 * 0.985
            eye[s] = [*game(ce - c).tolist(), float(re), 0.0]
        e = np.array([0.9, 7.10, 0.0])
        out[n] = dict(
            kin=kin, eye=eye, eye_kind="slit" if kin == "lamia" else "round", pieces=pcs, fits=fits,
            pivots={
                "jaw": game(np.array([0, 6.98, 0.22]) - c).tolist(),
                "lid_l": eye["l"][:3], "lid_r": eye["r"][:3],
                "ear_l": game(e - c).tolist(), "ear_r": game(e * [-1, 1, 1] - c).tolist(),
                "hair_01": game(np.array([0, 6.5, -0.4]) - c).tolist(), "hair_02": game(np.array([0, 5.6, -0.5]) - c).tolist(),
            },
        )
        if kin == "ember":
            out[n].update(wings=True, locks="hair_flame")
    return out, er


# --------------------------------------------------------------------- clips
FAMILY = {"humanoid": "woman", "serpent": "lamia", "compact": "dwarf", "paw": "lean", "hoof": "graceful", "large": "bear"}
MOVING = [b for b in ORDER + EXTRA[5:10]]


def belly(fam, built):
    """How far the widest front in a family stands out from the hips, dressed."""
    out = 0
    for n, (fig, _) in built.items():
        if BUILDS[n][1] == fam and n != "built":
            y = (fig.waist[1] + fig.hip[1]) / 2
            out = max(out, max(fig.ring(np.pi / 2, h) for h in (y, fig.waist[1])) / fig.size)
    return out + 0.045


def write_clips(built):
    z = lambda p: np.array([p[0], -p[2], p[1]])
    out = {}
    for fam, n in FAMILY.items():
        fig = built[n][0]
        joints = np.array([fig.J[b] for b in ORDER], "f8")
        key = "uv/clips_" + hashlib.sha1(open(C.__file__, "rb").read() + open(C.clips_life.__file__, "rb").read() + (open(clips_serpent.__file__, "rb").read() if fam == "serpent" else b"") + joints.round(6).tobytes() + b"%.4f" % belly(fam, built)).hexdigest() + ".npz"
        if os.path.exists(key):
            z_ = np.load(key, allow_pickle=True)["d"].item()
            out[fam] = {k: dict(c, rot=blob(c["rot"]), pos=blob(c["pos"])) for k, c in z_.items()}
            continue
        H = {b: z(fig.J[b][0]) for b in ORDER}
        T = {b: z(fig.J[b][1]) for b in ORDER}
        par = {b: PARENT[b] or "Root" for b in ORDER}
        t0 = z(fig.J["pelvis"][0] + np.array([0, 0.05, -0.085]) * fig.size)
        for i in range(5):
            b = f"tail_0{i+1}"
            H[b], T[b] = t0 + np.array([0, 0.12, -0.05]) * i, t0 + np.array([0, 0.12, -0.05]) * (i + 1)
            par[b] = PARENT[b]
        H["Root"], T["Root"], par["Root"] = np.zeros(3), np.array([0, 0, 0.1]), None
        rig = C.Rig(H, T, par)
        rig.belly = belly(fam, built) * fig.size
        d = {}
        for name, (frames, loops, fn) in (clips_serpent.clips(rig, C.clips(rig)) if fam == "serpent" else C.clips(rig)).items():
            step = 2 if frames > 12 else 1
            ts = np.arange(0, frames + 1, step) / frames
            Q, L = np.zeros((len(ts), len(MOVING), 4)), np.zeros((len(ts), 3))
            for i, t in enumerate(ts):
                o = fn(0.0 if loops and i == len(ts) - 1 and frames % step == 0 else min(t, 1.0))
                L[i] = o.loc
                for j, b in enumerate(MOVING):
                    Q[i, j] = C.quat(o.local(b))
            for i in range(1, len(ts)):  # shortest way between keys
                f = (Q[i] * Q[i - 1]).sum(1) < 0
                Q[i][f] *= -1
            Q /= np.linalg.norm(Q, axis=2, keepdims=True)
            # Blender (x, y, z) -> game (-x, z, y)
            q = np.stack([-Q[..., 1], Q[..., 3], Q[..., 2], Q[..., 0]], -1)
            d[name] = dict(length=frames / 30, loop=loops, keys=len(ts), step=step / 30, rot=grain(q, 16384), pos=np.stack([-L[:, 0], L[:, 2], L[:, 1]], 1) / fig.size)
        np.savez(key, d=np.array(d, dtype=object))
        out[fam] = {k: dict(c, rot=blob(c["rot"]), pos=blob(c["pos"])) for k, c in d.items()}
    return out


def main(out):
    T0 = time.time()
    layer("bone", np.zeros((S, S, 3), "f4") + [0.55, 0, 0])
    built = write_clothes()
    print("clothes", len(PIECES), time.time() - T0, flush=True)
    builds = write_builds(built)
    heads, eye = write_heads()
    print("heads", len(heads), time.time() - T0, flush=True)
    bones.write(sys.modules[__name__])
    bones.fit_people(sys.modules[__name__], heads)
    lay_braids(builds, heads, built)
    moves = {}
    beasts.write(sys.modules[__name__], heads, builds, built, moves)
    coats.write(sys.modules[__name__], heads, builds, built)
    stone.write(sys.modules[__name__], builds, built)
    serpent.write(sys.modules[__name__], builds, built)
    wings.write(sys.modules[__name__], builds, built)
    props.write(sys.modules[__name__])
    print("beasts", time.time() - T0, flush=True)
    moves = face_shapes.to_game({**moves, **face_shapes.write(sys.modules[__name__])}, sys.modules[__name__])
    print("shapes", time.time() - T0, flush=True)
    cl = write_clips(built)
    print("clips", time.time() - T0, flush=True)
    for i, (n, im) in enumerate(LAYERS):
        cv2.imwrite(f"{out}/layer_{i:02d}.png", (np.clip(im[..., ::-1], 0, 1) * 255).astype("uint8"))
    skins.write(out, FACES)
    for r in PIECES.values():
        r.pop("_")
    open(out + "/kit.bin", "wb").write(b"".join(blob.data))
    json.dump(
        dict(bones=BONES, parents=[BI.get(PARENT[b], -1) for b in BONES], moving=[BI[b] for b in MOVING], layers=[n for n, _ in LAYERS], pieces=PIECES, eye=eye, builds=builds, heads=heads, shapes=moves, clips=cl),
        open(out + "/kit.json", "w"),
    )
    print("bytes", blob.at)


if __name__ == "__main__":
    main(sys.argv[1])
