"""Where things touch the ground.

For every model: the points of its lowest part, found once from the model files
and cached. dress_land.py uses them to seat rocks, plants and props so that no
part of a base hangs in the air; audit() lists what still does.
"""
import math
import os
import pickle

import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
FILES = ["game/assets/bellhaven/env004/plant_kit.glb", "game/assets/bellhaven/env004/forest_kit.glb", None]  # None: region_kit.glb in the work folder


def _thin(p, cell):
    """The lowest point in each small square, so a base is a few dozen points."""
    order = np.argsort(p[:, 1])
    key = np.floor(p[order][:, [0, 2]] / cell).astype(int)
    _, first = np.unique(key, axis=0, return_index=True)
    return p[order][first]


def models(work):
    """name -> every vertex, in the game's axes (y up, z south)."""
    cache = os.path.join(work, "models.pkl")
    files = [os.path.join(ROOT, f) if f else os.path.join(work, "region_kit.glb") for f in FILES]
    if os.path.exists(cache) and all(os.path.getmtime(cache) > os.path.getmtime(f) for f in files):
        return pickle.load(open(cache, "rb"))
    import bpy
    out = {}
    for f in files:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=f)
        for o in bpy.data.objects:
            if o.type != "MESH":
                continue
            v = np.empty(len(o.data.vertices) * 3, np.float32)
            o.data.vertices.foreach_get("co", v)
            v = v.reshape(-1, 3) @ np.array(o.matrix_world)[:3, :3].T + np.array(o.matrix_world)[:3, 3]
            out[o.name.split(".")[0]] = np.stack([v[:, 0], v[:, 2], -v[:, 1]], 1).astype(np.float32)
    pickle.dump(out, open(cache, "wb"))
    return out


def base(v, share=.12, most=.35, cell=.25):
    """The points of a model's lowest part: `share` of its height, `most` metres at most."""
    low, high = v[:, 1].min(), v[:, 1].max()
    return _thin(v[v[:, 1] <= low + min((high - low) * share, most) + 5e-3], cell)


# How each plant or rock meets the ground: (model, share of its height that must be
# buried, most metres of that, how far it leans with the slope, steepest bank it may
# stand on, reach of its crown in metres at size 1).
RULES = {
    "crag": ("crag", .16, .6, .9, 3.0, 3.2), "boulder_a": ("boulder_a", .2, .3, .9, 1.8, 1.3), "boulder_b": ("boulder_b", .22, .2, .9, 1.8, .8),
    "boulder_c": ("boulder_c", .18, .5, .9, 2.2, 2.2), "gold_vein": ("gold_vein", .18, .4, .9, 2.4, 1.4), "crystals": ("crystals", .08, .12, .6, .8, 1.0),
    "stump": ("stump", .12, .15, .5, .7, .6), "hollow_log": ("hollow_log", .12, .15, .95, .7, 1.4), "mushrooms": ("mushrooms", .06, .05, .9, .9, .4),
    "oak": ("oak_LOD0", .06, .3, .25, .75, 3.4), "maple": ("maple_LOD0", .06, .3, .25, .75, 3.0), "pine": ("pine_LOD0", .06, .3, .25, .95, 2.0),
    "birch": ("birch_LOD0", .06, .3, .25, .8, 1.8), "willow": ("willow_LOD0", .06, .3, .25, .5, 3.4), "bell_tree": ("bell_tree", .06, .3, .25, .5, 2.6),
    "shrub_green": ("shrub_green", .1, .12, .6, .9, .7), "shrub_ember": ("shrub_ember", .1, .12, .6, .9, .7), "shrub_blossom": ("shrub_blossom", .1, .12, .6, .9, .7),
    "fern": ("fern", .05, .05, .9, 1.0, .5), "horn_fern": ("horn_fern", .05, .06, .7, .8, .5), "bell_lily": ("bell_lily", .05, .05, .6, .8, .4),
    "oak_ancient": ("oak_ancient_LOD0", .04, .4, .2, .6, 7.5), "snag": ("snag", .06, .3, .2, .7, 1.4), "trunk_fallen": ("trunk_fallen", .1, .2, .97, .5, 4.9),
    "sapling_maple": ("sapling_maple", .04, .08, .2, .8, .7), "sapling_birch": ("sapling_birch", .04, .08, .2, .8, .7),
    "fern_great": ("fern_great", .04, .05, .8, .9, 1.0), "bracken": ("bracken", .05, .05, .9, 1.0, .7), "roots": ("roots", .6, .06, .97, .7, 1.4),
    "branches": ("branches", .3, .05, .97, .7, .9), "stones_moss": ("stones_moss", .2, .08, .95, .9, .9), "path_stones": ("path_stones", .9, .1, .97, .4, 1.1),
    "reeds": ("reeds", .03, .05, 0, .9, .4),
}
ROCKS = {"crag", "boulder_a", "boulder_b", "boulder_c", "gold_vein"}
TRUNK = {"oak_ancient", "snag", "oak", "maple", "pine", "birch", "willow", "bell_tree"}


def _model(kind, meshes):
    name = RULES[kind][0]
    return meshes[name] if name in meshes else meshes[name + "_leaves"]


def feet(kind, meshes):
    _, share, most, *_ = RULES[kind]
    v = _model(kind, meshes)
    if kind in TRUNK:  # the flare of the roots, not a drooping branch
        v = v[(np.hypot(v[:, 0], v[:, 2]) < (4.2 if kind == "oak_ancient" else 2.3)) & (v[:, 1] < .5)]
    return base(v, share, most)


def seat(kind, x, z, size, yaw, height, meshes):
    """Seats many plants of one kind. Returns their 3x3 bases, heights and which to keep.

    Each leans part of the way with the bank, then goes down until the lowest ring
    of the model is under the ground all the way round. What would end up mostly
    buried, or stand on too steep a bank, is dropped.
    """
    _, _, _, lean, steep, _ = RULES[kind]
    p = feet(kind, meshes)
    r = np.clip(np.hypot(p[:, 0], p[:, 2]).max() * size * .8, .5, 5)
    gx = (height(x + r, z) - height(x - r, z)) / (2 * r)
    gz = (height(x, z + r) - height(x, z - r)) / (2 * r)
    slope = np.hypot(gx, gz)
    t = np.arctan(slope) * lean
    ax, az = -gz / np.maximum(slope, 1e-6), gx / np.maximum(slope, 1e-6)  # level axis across the bank
    c, s_, k = np.cos(t), np.sin(t), 1 - np.cos(t)
    o = np.zeros_like(x)
    tilt = np.stack([np.stack([c + ax * ax * k, -az * s_, ax * az * k], -1), np.stack([az * s_, c, -ax * s_], -1),
                     np.stack([ax * az * k, ax * s_, c + az * az * k], -1)], 1)
    cy, sy = np.cos(yaw), np.sin(yaw)
    turn = np.stack([np.stack([cy, o, sy], -1), np.stack([o, o + 1, o], -1), np.stack([-sy, o, cy], -1)], 1)
    basis = (tilt @ turn) * size[:, None, None]
    w = basis @ p.T
    y = (height(x[:, None] + w[:, 0], z[:, None] + w[:, 2]) - w[:, 1]).min(1) - .02
    if kind in ROCKS:  # an outcrop may sit deep in a cliff, as long as a good part of it shows
        v = _model(kind, meshes)
        tops = _thin(v * (1, -1, 1), .4) * (1, -1, 1)
        q = basis @ tops.T
        shows = (y[:, None] + q[:, 1] - height(x[:, None] + q[:, 0], z[:, None] + q[:, 2])).max(1)
        keep = (slope < steep) & (shows > .3 * np.ptp(v[:, 1]) * size)
    else:
        tall = np.ptp(_model(kind, meshes)[:, 1]) * size
        keep = (slope < steep) & (height(x, z) - y < (1.3 if kind in TRUNK else np.maximum(tall * .5, .12)))
    return basis, y, keep


def hang(kind, rows, height, meshes):
    """How far the worst point of each base stands above the ground, for buffers of 16 floats."""
    p = feet(kind, meshes)
    w = np.stack([rows[:, i * 4:i * 4 + 3] @ p.T + rows[:, i * 4 + 3:i * 4 + 4] for i in range(3)])
    return (w[1] - height(w[0], w[2])).max(1)
