"""Sculpts the First Horizon cliff.

    python3 pipeline/horizon/cliff.py

A solid built from distance fields (a headland with ledges, chiselled boulders
and lower spurs), turned into one mesh, reduced in Blender, with shade baked into
its corners. Writes to game/assets/first_horizon/:
    cliff.glb     COLOR: r open to the sky, g worn edges, b layer in the rock
    cliff.json    heights round the standing place, and where every plant grows
    rock_colour.webp, rock_relief.png   one painted stone that repeats

Godot axes throughout: x right, y up, the view is toward -z. The character stands
at the origin, on ground level to a centimetre for a metre round.
Needs numpy, scipy, opencv, scikit-image, Pillow and bpy.
"""
import json
import os
import sys

import cv2
import numpy as np
from scipy.ndimage import gaussian_filter, label, map_coordinates
from scipy.spatial import cKDTree

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "game", "assets", "first_horizon")
LOW, HIGH, CELL = np.array([-12., -8.5, -9.]), np.array([12., 2.6, 10.]), .085
OUTLINE = [(-1.5, -2.2), (.1, -2.75), (1.6, -2.3), (2.6, -1.3), (3.3, .2), (5.0, 1.1), (7.2, 2.3), (9.8, 3.0), (13, 4.2),
           (13, 12), (-13, 12), (-13, 3.4), (-9, 2.5), (-6.6, 1.7), (-4.7, .7), (-3.3, -.2), (-2.4, -1.3)]
# centre, half size, turn, seed: chiselled stones. The view keeps its middle clear.
STONES = [((-3.35, .25, -.75), (.62, 1.05, .55), .4, 1), ((-4.35, .1, .25), (.85, .8, .7), 1.1, 2), ((-2.55, -.05, -1.45), (.42, .38, .38), 2.0, 3),
          ((3.35, .05, -.35), (.7, .62, .6), .8, 4), ((4.5, .15, .85), (.95, .95, .75), 2.6, 5), ((2.35, -.1, -1.55), (.45, .28, .4), .2, 6),
          ((-6.6, .1, 1.9), (1.1, 1.0, .9), .5, 7), ((6.9, .1, 2.4), (1.1, .8, 1.0), 1.7, 8), ((1.15, -.12, -2.25), (.34, .22, .3), 1.2, 9),
          ((-1.35, -.1, -1.95), (.3, .2, .28), .6, 10), ((-5.6, -2.6, -4.2), (1.5, 1.9, 1.3), .3, 11), ((-7.6, -3.4, -5.6), (1.6, 2.2, 1.5), 1.4, 12),
          ((5.6, -3.0, -4.0), (1.5, 1.7, 1.4), 2.2, 13), ((7.9, -4.2, -5.6), (1.8, 2.4, 1.6), .9, 14), ((-3.6, -2.4, -3.0), (.9, 1.2, .8), 2.4, 15),
          ((3.4, -2.6, -3.1), (.9, 1.1, .8), 1.9, 16)]


def lattice(seed):
    return np.random.default_rng(seed).random((32, 32, 32)).astype(np.float32)


def noise(p, size, seed):
    return map_coordinates(lattice(seed), (np.asarray(p) / size).reshape(-1, 3).T, order=1, mode="grid-wrap").reshape(p.shape[:-1])


def fbm(p, size, seed, octaves=4):
    return sum(noise(p, size / 2.03 ** i, seed + i) * .5 ** i for i in range(octaves)) / (2 - 2 ** (1 - octaves))


def soft_max(a, b, k):
    h = np.clip(.5 + .5 * (a - b) / k, 0, 1)
    return b + (a - b) * h + k * h * (1 - h)


def plan(x, z):
    """Distance to the headland's outline seen from above, negative inside."""
    poly = np.array(OUTLINE, np.float32)
    for _ in range(2):  # round the corners
        nxt = np.roll(poly, -1, 0)
        poly = np.stack([poly * .75 + nxt * .25, poly * .25 + nxt * .75], 1).reshape(-1, 2)
    d, inside = np.full(x.shape, 1e9, np.float32), np.zeros(x.shape, bool)
    for a, b in zip(poly, np.roll(poly, -1, 0)):
        e = b - a
        t = np.clip(((x - a[0]) * e[0] + (z - a[1]) * e[1]) / (e @ e), 0, 1)
        d = np.minimum(d, np.hypot(x - a[0] - t * e[0], z - a[1] - t * e[1]))
        inside ^= ((a[1] > z) != (b[1] > z)) & (x < (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1] + 1e-9) + a[0])
    return np.where(inside, -d, d)


def ground(x, z):
    """Height of the top before stones are set in it."""
    p = np.stack([x, np.zeros_like(x), z], -1)
    away = np.clip((np.hypot(x, z) - 1.0) / 2.2, 0, 1)
    away = away * away * (3 - 2 * away)
    lumps = (fbm(p, 2.6, 21) - .5) * .5 + (fbm(p, .8, 31, 3) - .5) * .12
    # Broken slabs: shallow steps where a layer has come away.
    slab = np.round(fbm(p, 3.1, 41, 2) * 9) / 9
    height = away * (lumps * .8 + (slab - .5) * .42 - .05) - .14 * np.clip((z - 2.5) / 5, 0, 1)
    camera = np.clip(1.4 - np.abs(x) / 2.2, 0, 1) * np.clip((z - .8) / 1.2, 0, 1)
    height = height * (1 - camera * .7) - camera * .04
    return np.where((z > 0) & (np.abs(x) < 3), np.minimum(height, .06), height)


def solid(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    d = plan(x, z)
    # Layers of harder and softer stone stand proud or fall back, tilted a little.
    layer = y + x * .06 - z * .04 + (noise(p, 2.4, 5) - .5) * .5
    out = np.interp((layer % 4.0), [0, .35, .5, 1.15, 1.35, 2.0, 2.2, 2.9, 3.1, 3.8, 4.0], [.0, .05, .38, .30, -.05, .02, .30, .22, -.12, -.04, .0])
    out = out * np.clip(-y / .6, 0, 1) + np.clip(-y - .3, 0, 9) * .16
    wall = d - out - (fbm(p * [1, .45, 1], 1.7, 61) - .5) * .9
    body = soft_max(wall, (y - ground(x, z)) * .93, .16)
    for (cx, cy, cz), half, turn, seed in STONES:
        r = np.random.default_rng(seed)
        q = p - [cx, cy, cz]
        near = (np.abs(q) < np.max(half) * 1.9).all(-1)
        if not near.any():
            continue
        q = q[near]
        c, s = np.cos(turn), np.sin(turn)
        q = np.stack([q[..., 0] * c - q[..., 2] * s, q[..., 1], q[..., 0] * s + q[..., 2] * c], -1) / half
        n = r.normal(size=(15, 3))
        n /= np.linalg.norm(n, axis=1, keepdims=True)
        cut = r.uniform(.74, 1.0, 15)
        stone = -np.log(np.exp(-np.clip((q @ n.T - cut) * -14, -60, 60)).sum(-1).clip(1e-9)) / -14 * min(half)
        body[near] = np.minimum(body[near], stone)
    return body


def chisel(p, body, points, tilt):
    """Breaks smooth rock into flat faces: each cell cuts its own plane."""
    _, i = points.query(p, k=1, workers=-1)
    way = p - points.data[i]
    return body + (way * tilt[i]).sum(-1) * 1.0


def sculpt():
    n = np.ceil((HIGH - LOW) / CELL).astype(int) + 1
    axes = [LOW[k] + np.arange(n[k]) * CELL for k in range(3)]
    p = np.stack(np.meshgrid(*axes, indexing="ij"), -1).astype(np.float32)
    f = np.empty(p.shape[:3], np.float32)
    r = np.random.default_rng(77)
    seeds = r.uniform(LOW - 1, HIGH + 1, (2600, 3)) * [1, 1, 1]
    tree = cKDTree(seeds)
    tilt = r.normal(size=(2600, 3)) * .15
    for i in range(0, n[0], 24):
        q = p[i:i + 24]
        v = solid(q)
        band = np.abs(v) < .6
        # Trodden ground stays as it is; walls and stones are chiselled.
        g = q[band]
        rough = np.clip(np.hypot(g[:, 0], g[:, 2]) - 1.1, 0, 1) * np.where(np.abs(g[:, 1]) < .12, .35, 1)
        v[band] += (chisel(g, 0, tree, tilt)) * rough + (fbm(g, .55, 91, 3) - .5) * .13 * rough
        f[i:i + 24] = v
    return f


def rock_texture():
    size = 1024
    r = np.random.default_rng(5)
    yy, xx = np.mgrid[:size, :size].astype(np.float32) / size

    def wrap(freq, seed, oct=5):
        out, amp = np.zeros((size, size), np.float32), 0
        for o in range(oct):
            k = freq * 2 ** o
            g = np.random.default_rng(seed + o).random((k[1] if np.ndim(k) else k, k[0] if np.ndim(k) else k)).astype(np.float32)
            g = np.pad(g, 2, mode="wrap")
            sy, sx = (size / (g.shape[0] - 4)), (size / (g.shape[1] - 4))
            u = map_coordinates(g, [yy * size / sy + 2, xx * size / sx + 2], order=3, mode="nearest")
            out += u * .5 ** o
            amp += .5 ** o
        return out / amp
    pts = r.random((70, 2))
    tiled = np.concatenate([pts + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    bend = np.stack([xx + (wrap(np.array([4, 4]), 11) - .5) * .16, yy + (wrap(np.array([4, 4]), 21) - .5) * .16], -1)
    dist, idx = cKDTree(tiled * [1, .7]).query(bend * [1, .7], k=2, workers=-1)
    face = idx[..., 0] % 70
    lean = r.normal(size=(70, 2)) * 2.2
    way = bend - tiled[idx[..., 0]]
    gap = dist[..., 1] - dist[..., 0]
    height = (way * lean[face]).sum(-1) * .55 + r.random(70)[face] * .10
    crack = np.clip(1 - gap / .012, 0, 1) * np.clip((wrap(np.array([5, 5]), 71) - .42) * 6, 0, 1)
    grain = wrap(np.array([10, 24]), 31) - .5
    pits = np.clip((wrap(np.array([34, 34]), 41, 3) - .62) * 5, 0, 1)
    height += grain * .16 - crack * .10 - pits * .035 + (wrap(np.array([64, 64]), 51, 3) - .5) * .03
    height = gaussian_filter(height, .8, mode="wrap")
    gy, gx = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * size / 2, (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * size / 2
    normal = np.dstack([-gx * .16, -gy * .16, np.ones_like(gx)])
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    hollow = height - gaussian_filter(height, 14, mode="wrap")
    # Painted like the pictures: cool shade, warm light, a brush following the grain.
    tone = np.clip(.5 + hollow * 5 + grain * .55 + (normal[..., 1] * -.35 + normal[..., 0] * -.15), 0, 1)[..., None]
    cool, mid, warm = np.array([.235, .245, .285]), np.array([.47, .455, .44]), np.array([.735, .695, .62])
    c = np.where(tone < .5, cool + (mid - cool) * tone * 2, mid + (warm - mid) * (tone * 2 - 1))
    c *= (.9 + .2 * r.random(70)[face])[..., None]
    c = c * (1 + (wrap(np.array([3, 3]), 81) - .5)[..., None] * np.array([.35, .12, -.2]))
    lichen = np.clip((wrap(np.array([9, 9]), 91) - .60) * 14, 0, 1)[..., None] * .55
    c = c * (1 - lichen) + lichen * np.array([.66, .66, .50]) * (.7 + .5 * tone)
    c *= 1 - crack[..., None] * .6
    cv2.imwrite(os.path.join(OUT, "rock_colour.webp"), (np.clip(c, 0, 1)[..., ::-1] * 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92])
    h = np.clip(.5 + hollow * 4, 0, 1)
    relief = np.dstack([normal[..., 0] * .5 + .5, normal[..., 1] * .5 + .5, h])
    cv2.imwrite(os.path.join(OUT, "rock_relief.png"), (np.clip(relief, 0, 1)[..., ::-1] * 255).astype(np.uint8))


def grow(height_at, slope_at):
    """Where everything grows. Kinds are plant_kit.glb's."""
    r = np.random.default_rng(12)
    out = {}

    def scatter(kind, count, size, low=1.15, clear=0., clump=1.6, cover=.5, steep=.80, zmin=-3.2):
        places = []
        for _ in range(count * 30):
            if len(places) >= count:
                break
            x, z = r.uniform(-8, 8), r.uniform(zmin, 6.5)
            corridor = z > .5 and abs(x) < 1.3 + z * .12
            if np.hypot(x, z) < low or (corridor and clear) or plan(np.array(x), np.array(z)) > -.05:
                continue
            if kind == "grass_tall" and z < -.7:
                continue
            if fbm(np.array([[x, len(kind) * 3.1, z]]), clump, 300 + len(kind), 2)[0] < cover:
                continue
            y, up = height_at(x, z), slope_at(x, z)
            if up < steep or y < -.6 or y > .55:
                continue
            s = r.uniform(*size) * (.55 if corridor else 1)
            places.append([round(float(v), 3) for v in (x, y - .02, z, r.uniform(0, 6.283), s)])
        # Nothing where feet and long tails are looked at closely.
        out[kind] = [p for p in places if not (abs(p[0]) < 1.05 and -.55 < p[2] < 2.05)]
    scatter("grass_tuft", 760, (.35, .8), low=1.05, cover=.47)
    scatter("grass_tall", 150, (.35, .68), low=1.9, clear=1, cover=.50)
    scatter("clover", 240, (.16, .36), low=.8, cover=.45)
    scatter("herb_white", 60, (.35, .65), low=1.35, clear=1, cover=.52)
    scatter("herb_violet", 60, (.35, .65), low=1.35, clear=1, cover=.52)
    scatter("herb_gold", 48, (.35, .65), low=1.35, clear=1, cover=.52)
    scatter("fern", 14, (.35, .6), low=2.4, clear=1, cover=.5)
    scatter("fallen_leaves", 300, (.35, .75), low=.5, cover=.42, steep=.7)
    # Set by hand: these make the frame.
    place = lambda pts: [[x, round(float(height_at(x, z)) - .08, 3), z, t, s] for x, z, t, s in pts]
    out["shrub_green"] = place([(-4.9, .95, .4, .62), (5.5, 1.9, 2.0, .6), (-7.4, 2.6, 1., .8)])
    out["shrub_blossom"] = place([(-3.95, -.2, 1.2, .42), (3.95, .55, 3.0, .38)])
    out["shrub_ember"] = place([(-5.8, 1.9, 2.4, .5), (4.7, 1.55, .3, .42)])
    # What only some lands have: crystals, coral, mushrooms. Biggest places first.
    out["spots"] = [p + [int(near)] for p, near in zip(place([(-2.75, -.95, .3, 1.), (2.75, -.75, 2.2, .9), (-4.1, .95, 4.0, 1.1), (4.0, .2, 1.3, .9),
        (1.75, -1.75, 5.2, .55), (-1.75, -1.5, 3.1, .5), (2.35, .55, .9, .45), (-2.5, .45, 2.6, .5), (5.6, 1.7, 3.3, 1.1), (-5.9, 1.6, 1.9, 1.1)]), range(10))]
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    rock_texture()
    from skimage.measure import marching_cubes
    f = sculpt()
    # Chips the chisel cut loose would hang in the air.
    parts, count = label(f < 0)
    f[(parts > 0) & (parts != np.bincount(parts.ravel())[1:].argmax() + 1)] = .05
    v, t, _, _ = marching_cubes(f, 0)
    v = v * CELL + LOW
    print("sculpted", len(t), "triangles")
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mesh = bpy.data.meshes.new("cliff")
    b = np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1)
    mesh.from_pydata(b.tolist(), [], t[:, ::-1].tolist())
    mesh.update()
    item = bpy.data.objects.new("cliff", mesh)
    bpy.context.collection.objects.link(item)
    bpy.context.view_layer.objects.active = item
    # Detail where the camera looks closely; the outer wall and underside need little.
    group = item.vertex_groups.new(name="near")
    away = np.hypot(v[:, 0] * .8, v[:, 2]) + np.clip(-v[:, 1] - .8, 0, 9)
    for lo, hi, w in ((0, 3, 1.), (3, 5, .6), (5, 8, .25), (8, 99, .05)):
        group.add(np.nonzero((away >= lo) & (away < hi))[0].tolist(), w, "REPLACE")
    cut = item.modifiers.new("cut", "DECIMATE")
    cut.ratio, cut.vertex_group, cut.vertex_group_factor = 60000 / len(t), "near", 3.
    bpy.ops.object.modifier_apply(modifier="cut")
    mesh = item.data
    n = len(mesh.vertices)
    co, nr = np.empty(n * 3, np.float32), np.empty(n * 3, np.float32)
    mesh.vertices.foreach_get("co", co)
    mesh.vertices.foreach_get("normal", nr)
    p, nn = (np.stack([a.reshape(-1, 3)[:, 0], a.reshape(-1, 3)[:, 2], -a.reshape(-1, 3)[:, 1]], 1) for a in (co, nr))
    # Which way is out? The field grows outward.
    at = lambda q: map_coordinates(f, ((q - LOW) / CELL).T, order=1, mode="nearest")
    if np.mean(at(p + nn * .1) - at(p - nn * .1)) < 0:
        mesh.flip_normals()
        nn = -nn
    r = np.random.default_rng(3)
    ways = r.normal(size=(48, 3))
    ways /= np.linalg.norm(ways, axis=1, keepdims=True)
    ways[:, 1] = np.abs(ways[:, 1]) * .9 + .05
    open_, total = np.zeros(n), np.zeros(n)
    for w in ways:
        face = np.clip(nn @ w, 0, 1)
        free = np.ones(n)
        for step in (.12, .3, .6, 1.1, 1.9):
            free = np.minimum(free, np.clip(at(p + nn * .05 + w * step) / (step * .28) + .4, 0, 1))
        open_ += face * free
        total += face
    shade = np.where(total > .5, open_ / np.maximum(total, .5), .35)
    worn = np.clip(.5 + (at(p - nn * .16) + .16) * 4.2, 0, 1)
    layer = (p[:, 1] + p[:, 0] * .06 - p[:, 2] * .04 + 40) % 1.7 / 1.7
    paint = mesh.color_attributes.new(name="Shade", type="FLOAT_COLOR", domain="POINT")
    paint.data.foreach_set("color", np.stack([shade, worn, layer, np.ones(n)], 1).astype(np.float32).ravel())
    mesh.color_attributes.active_color = paint
    mesh.polygons.foreach_set("use_smooth", np.ones(len(mesh.polygons), bool))
    mat = bpy.data.materials.new("first_horizon_rock")
    mesh.validate()
    mesh.materials.append(mat)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "cliff.glb"), export_format="GLB", export_yup=True, export_vertex_color="ACTIVE",
                              export_all_vertex_colors=False, export_materials="EXPORT", export_texcoords=False)
    print("cliff.glb", len(mesh.polygons), "triangles")

    ys = np.arange(1.2, -1.5, -CELL / 2)

    def height_at(x, z):
        q = np.stack([np.full_like(ys, x), ys, np.full_like(ys, z)], 1)
        inside = np.nonzero(at(q) < 0)[0]
        if not len(inside):
            return -9.
        i = inside[0]
        if i == 0:
            return ys[0]
        a, b = at(q[i - 1:i + 1])
        return ys[i - 1] + (ys[i] - ys[i - 1]) * a / (a - b)

    def slope_at(x, z):
        e = .12
        dx, dz = height_at(x + e, z) - height_at(x - e, z), height_at(x, z + e) - height_at(x, z - e)
        return 1 / np.sqrt(1 + (dx / e / 2) ** 2 + (dz / e / 2) ** 2)
    grid = [[round(float(height_at(x, z)), 3) for x in np.arange(-3, 3.01, .1)] for z in np.arange(-3, 3.01, .1)]
    near = [abs(height_at(np.cos(a) * d, np.sin(a) * d)) for a in np.arange(0, 6.28, .3) for d in (0, .3, .6, .9)]
    print("standing place: level to %.3f m" % max(near))
    json.dump({"from": -3.0, "step": .1, "heights": grid, "plants": grow(height_at, slope_at)}, open(os.path.join(OUT, "cliff.json"), "w"), separators=(",", ":"))


main()
