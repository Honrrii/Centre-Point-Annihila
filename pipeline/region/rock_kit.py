"""Rock pieces for cliffs, hillsides and shores: ledges, buttresses, spires, slabs,
a natural arch, an overhang and shore stones. Original work, made in code.

Each is a solid described by formulas (blocks split by upright cracks, beds that
stand in and out, ledges worn round), turned into a mesh and thinned out. They
carry no texture of their own: rock.gdshader paints them with the ground's stone
and lets turf, sand or snow climb onto them from the land they stand in.

    python3 pipeline/region/rock_kit.py /tmp/region
    godot --headless --path game --script tools/run_tool.gd -- res://tools/bake_rocks.gd /tmp/region

Metres, y up, the face towards +z. y = 0 is where the ground should be; every
piece goes on well below that. Needs numpy, scipy, scikit-image and bpy.
"""
import json
import os
import sys

import bpy
import numpy as np
from scipy.ndimage import gaussian_filter
from skimage.measure import marching_cubes

WORK = sys.argv[1] if len(sys.argv) > 1 else "/tmp/region"


def s(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Block:
    """Points in space, and the ways of cutting stone out of them. Distances are
    metres outside the stone, negative inside."""

    def __init__(self, seed, x, y, z, cell):
        self.R = np.random.default_rng(seed)
        self.seed, self.cell, self.at = seed, cell, (x[0], y[0], z[0])
        self.x, self.y, self.z = np.meshgrid(*(np.arange(a, b + cell, cell, dtype=np.float32) for a, b in (x, y, z)), indexing="ij")

    def noise(self, wave, k):
        R = np.random.default_rng(self.seed * 97 + k)
        n = gaussian_filter(R.standard_normal(self.x.shape).astype(np.float32), wave / self.cell / 2.4, mode="nearest")
        return n / (n.std() + 1e-6) * .5

    def cracks(self, wide, k, tall=1.0, x=None, z=None):
        """Upright pillars of about `wide` metres: which one each point is in (0..1,
        by chance) and how near it is to the crack beside it."""
        x = self.x if x is None else x
        z = self.z if z is None else z
        R = np.random.default_rng(self.seed * 31 + k)
        pts = np.stack([R.uniform(self.x.min() - wide, self.x.max() + wide, 900), R.uniform(self.z.min() - wide, self.z.max() + wide, 900)], 1)
        keep = []
        for p in pts:  # no two pillars closer than most of their width
            if all(np.hypot(*(p - q)) > wide * .62 for q in keep):
                keep.append(p)
        from scipy.spatial import cKDTree
        pts = np.array(keep)
        wx, wz = x + self.noise(wide * 1.6, k + 1) * wide * .22, z + self.noise(wide * 1.6, k + 2) * wide * .22
        d, i = cKDTree(pts).query(np.stack([wx.ravel(), wz.ravel()], 1), k=2)
        seam = ((d[:, 1] - d[:, 0]) / 2).reshape(x.shape).astype(np.float32)
        return R.random(len(pts))[i[:, 0]].reshape(x.shape).astype(np.float32), seam

    def beds(self, tall, k, wander=.35):
        """How far each bed of rock stands out, -1..1, and how near the line under it."""
        R = np.random.default_rng(self.seed * 53 + k)
        t = (self.y + self.noise(4.5, k) * wander) / tall + 40
        i = np.floor(t).astype(int)
        return R.uniform(-1, 1, 200)[i % 200].astype(np.float32), np.minimum(t - i, 1 - (t - i)) * tall

    def finish(self, d, faces, soft=.35):
        d = gaussian_filter(d, soft)
        d = np.pad(d, 1, constant_values=3.0)
        v, f, _, _ = marching_cubes(d, 0, spacing=(self.cell,) * 3)
        v += np.array(self.at) - self.cell
        return thin(v, f[:, ::-1], faces)


def thin(v, f, faces):
    me = bpy.data.meshes.new("rock")
    me.from_pydata(v.tolist(), [], f.tolist())
    ob = bpy.data.objects.new("rock", me)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    out = []
    for count in (faces, 260):
        m = ob.modifiers.new("thin", "DECIMATE")
        m.ratio = min(1.0, count / len(f))
        got = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        got.calc_loop_triangles()
        out.append((np.array([p.co for p in got.vertices], np.float32), np.array([t.vertices for t in got.loop_triangles], np.int32)))
        ob.modifiers.remove(m)
    bpy.data.objects.remove(ob)
    return out


def rounded(q, half, r):
    """Distance to a box with rounded edges; q are the three centred coordinates."""
    a = [np.abs(c) - (h - r) for c, h in zip(q, half)]
    return np.sqrt(sum(np.maximum(c, 0) ** 2 for c in a)) + np.minimum(np.maximum(np.maximum(a[0], a[1]), a[2]), 0) - r


def broken(b, d, wide=2.0, out=.8, bed=1.7, step=.35, crack=.22):
    """Splits a smooth shape into pillars and beds."""
    who, seam = b.cracks(wide, 1)
    who2, seam2 = b.cracks(wide * .45, 5)
    lie, line = b.beds(bed, 9)
    d = d + (who - .5) * out + (who2 - .5) * out * .35 + lie * step * .5
    d = d + crack * s(.16, 0, seam) + crack * .5 * s(.1, 0, seam2) + .14 * s(.12, 0, line)
    return d + b.noise(1.1, 20) * .12 + b.noise(.45, 21) * .06


def ledge(seed, w, h, deep, lean=.35):
    """A length of rock breaking out of a hillside: tall in the middle, running out at
    both ends, stepped back as it climbs."""
    b = Block(seed, (-w / 2 - 1.5, w / 2 + 1.5), (-2.6, h + 1.4), (-deep - 1, deep * .6 + 2), .2)
    bow = .9 * np.sin(b.x / w * 5 + seed) + .5 * b.noise(5, 3)
    top = h * (1 - .55 * np.abs(b.x / (w / 2)) ** 2.2) * (1 + .18 * b.noise(4, 4))
    who, _ = b.cracks(3.1, 40)
    top = top * (.72 + .42 * who)
    d = np.maximum.reduce([b.z - bow - deep * .3 + b.y * lean, b.y - top, np.abs(b.x) - w / 2 + b.noise(2.5, 6) * .7, -b.z - deep])
    return b.finish(broken(b, d), 2600)


def buttress(seed, w, h, deep):
    """A tall piece of cliff for gorge walls and bluffs."""
    b = Block(seed, (-w / 2 - 1.5, w / 2 + 1.5), (-3, h + 1.4), (-deep - .5, deep * .7 + 1.5), .26)
    who, _ = b.cracks(3.6, 40)
    top = h * (.66 + .38 * who) * (1 - .3 * np.abs(b.x / (w / 2)) ** 3)
    face = deep * (.42 - .30 * s(0, h, b.y)) - .9 * np.abs(b.x / (w / 2)) ** 2 + .6 * b.noise(6, 3)
    d = np.maximum.reduce([b.z - face, b.y - top, np.abs(b.x) - w / 2 + b.noise(3, 6) * .6, -b.z - deep])
    return b.finish(broken(b, d, 2.3, 1.2, 3.1, .5, .3), 3000)


def spire(seed, h, r):
    b = Block(seed, (-r * 1.9, r * 1.9), (-2.5, h + 1), (-r * 1.9, r * 1.9), .24)
    t = np.clip(b.y / h, 0, 1)
    lx, lz = (np.random.default_rng(seed).uniform(-.12, .12, 2) * h)
    x, z = b.x - lx * t ** 1.6, b.z - lz * t ** 1.6
    girth = r * (1.25 - .62 * t ** .7 - .16 * np.sin(t * 9 + seed) * (1 - t) - .28 * s(.86, 1, t))
    a = np.arctan2(z, x)
    d = np.maximum(np.hypot(x, z) - girth * (1 + .13 * np.sin(a * 2 + seed) + .07 * np.sin(a * 5 + t * 6)), b.y - h * (1 + .05 * b.noise(2, 4)))
    return b.finish(broken(b, d, 1.7, .7, 1.5, .55, .2), 2400)


def arch(seed, span, h, thick):
    """A natural arch the sea or an old river wore through a wall of rock."""
    w = span + 9
    b = Block(seed, (-w / 2 - 1, w / 2 + 1), (-3.5, h + 1.5), (-thick, thick), .3)
    top = h * (.94 - .5 * np.abs(b.x / (w / 2)) ** 3 + .10 * b.noise(5, 4)) + .8 * np.sin(b.x * .4 + seed)
    side = thick * .5 * (1.25 - .45 * s(0, h, b.y)) * (1 + .25 * b.noise(5, 7)) * (1 + .5 * s(span * .4, w * .5, np.abs(b.x)))
    wall = np.maximum.reduce([np.abs(b.z) - side, b.y - top, np.abs(b.x) - w / 2 + b.noise(3, 6) * .9])
    q = np.hypot((b.x - .6) / (span / 2), np.maximum(b.y - h * .26, 0) / (h * .46))
    hole = (1 - q) * span * .4 + .5 * b.noise(2.6, 8)
    return b.finish(broken(b, np.maximum(wall, hole), 2.4, .7, 2.0, .5, .2), 4200)


def overhang(seed, w, h, deep):
    """A brow of rock with a dry hollow under it."""
    b = Block(seed, (-w / 2 - 1.5, w / 2 + 1.5), (-2.6, h + 1.4), (-deep - 1, deep + 2.5), .22)
    top = h * (1 - .4 * np.abs(b.x / (w / 2)) ** 2.4) * (1 + .12 * b.noise(4, 4))
    brow = deep * (.05 + .85 * s(h * .42, h * .74, b.y) - .5 * s(h * .8, h * 1.05, b.y)) * (1 - .55 * np.abs(b.x / (w / 2)) ** 2) + .5 * b.noise(4, 3)
    d = np.maximum.reduce([b.z - brow, b.y - top, np.abs(b.x) - w / 2 + b.noise(2.5, 6) * .7, -b.z - deep])
    return b.finish(broken(b, d, 2.2, .7, 1.8, .45), 2800)


def slab(seed, w, d_, h):
    """Bedrock showing through turf: low, broad, tilted, cracked across."""
    b = Block(seed, (-w / 2 - 1, w / 2 + 1), (-1.6, h + .8), (-d_ / 2 - 1, d_ / 2 + 1), .16)
    who, _ = b.cracks(2.6, 40)
    top = h * (.35 + .75 * who) * (1 - .8 * ((b.x / (w / 2)) ** 2 + (b.z / (d_ / 2)) ** 2)) + b.z * .10
    d = np.maximum(b.y - top, np.hypot(b.x / (w / 2), b.z / (d_ / 2)) * min(w, d_) / 2 - min(w, d_) / 2 + .6 * b.noise(2, 3))
    return b.finish(broken(b, d, 1.9, .3, .8, .2, .16), 1500)


def stones(seed, n, spread, big):
    """Shore stones: worn round by water, one large, the rest gathered at its foot."""
    b = Block(seed, (-spread - big, spread + big), (-1.8, big * 1.9), (-spread - big, spread + big), .17)
    R = np.random.default_rng(seed)
    d = np.full(b.x.shape, 9., np.float32)
    for i in range(n):
        r = big * (1 if i == 0 else R.uniform(.22, .62))
        a, o = R.uniform(0, 6.28), 0 if i == 0 else R.uniform(.7, 1) * spread * (.6 + .4 * R.random())
        yaw, c = R.uniform(0, 3.14), (o * np.cos(a), r * R.uniform(.05, .3), o * np.sin(a))
        x, y, z = b.x - c[0], b.y - c[1], b.z - c[2]
        u, v = x * np.cos(yaw) + z * np.sin(yaw), -x * np.sin(yaw) + z * np.cos(yaw)
        y = y - u * R.uniform(-.3, .3)
        d = np.minimum(d, rounded((u, y, v), (r * R.uniform(.9, 1.25), r * R.uniform(.55, .9), r * R.uniform(.65, .95)), r * .5))
    return b.finish(broken(b, d, 1.6, .34, 1.2, .2, .12), 1500, .6)


PIECES = {
    "ledge_a": lambda: ledge(11, 15, 5.2, 3.6), "ledge_b": lambda: ledge(12, 11, 3.6, 3.0, .5), "ledge_c": lambda: ledge(13, 19, 6.6, 4.4, .28),
    "buttress_a": lambda: buttress(21, 12, 15, 5.5), "buttress_b": lambda: buttress(22, 9, 11, 4.6),
    "spire_a": lambda: spire(31, 15, 2.7), "spire_b": lambda: spire(32, 9.5, 2.0), "spire_c": lambda: spire(33, 22, 3.8),
    "arch_a": lambda: arch(41, 11, 12, 5.4), "overhang_a": lambda: overhang(51, 13, 6.2, 3.8),
    "slab_a": lambda: slab(61, 9, 6, .8), "slab_b": lambda: slab(62, 6, 5, .55),
    "stones_a": lambda: stones(71, 9, 2.6, 1.3), "stones_b": lambda: stones(72, 6, 1.7, .8), "stack_a": lambda: spire(73, 8, 3.2),
}


def main():
    head, blob = {}, []
    size = 0
    for name, make in PIECES.items():
        (v, f), (cv, cf) = make()
        # Shade by the shape itself: hollows between the stones are darker.
        head[name] = {"at": size, "points": len(v), "faces": len(f), "solid_points": len(cv), "solid_faces": len(cf),
                      "size": np.ptp(v, 0).round(2).tolist(), "centre": ((v.max(0) + v.min(0)) / 2).round(2).tolist()}
        for a in (v.astype("<f4"), f.astype("<i4"), cv.astype("<f4"), cf.astype("<i4")):
            blob.append(a.tobytes())
            size += len(blob[-1])
        print(f"{name:12s} {len(f):5d} triangles, {len(cf):4d} to stand on, {head[name]['size']}")
    open(os.path.join(WORK, "rocks.bin"), "wb").write(b"".join(blob))
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "assets", "bellhaven", "region", "rocks")
    os.makedirs(out, exist_ok=True)
    json.dump({k: {"size": v["size"], "centre": v["centre"]} for k, v in head.items()}, open(os.path.join(out, "rocks.json"), "w"), indent=1)
    json.dump(head, open(os.path.join(WORK, "rocks.json"), "w"))


if __name__ == "__main__":
    main()
