"""North Road prop kit: original props for the first slice of Bellhaven's surroundings.

Built the same way as Petra's Golden Hours v0.7 sources: every piece is made in
code from simple shapes, each face gets one colour from a small palette, and
one white material reads those colours from the "Tint" vertex colour layer, so
the kit matches the village's faceted, hand-painted look and costs one
material. Nothing here copies an existing game's design.

Run from the repository root with Blender 4.3+ or the bpy module:

    blender -b -P pipeline/blender/outskirts/north_road_kit.py
    python3 pipeline/blender/outskirts/north_road_kit.py

Writes game/assets/bellhaven/outskirts/north_road_kit.glb and prints the
triangles of each piece. Pieces are lower case (pipeline naming rule) with
their origin at the base centre; Godot places them from
game/world/bellhaven/outskirts/north_road.gd. Budgets: asset_budgets.json.
"""
import os
import random
from math import cos, pi, sin, tau

import bpy  # before bmesh: the bpy module provides bmesh and mathutils
import bmesh
from mathutils import Vector as V

R = random.Random(1113)
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
OUT = os.path.join(REPO, "game", "assets", "bellhaven", "outskirts", "north_road_kit.glb")

# Palette: Petra's v0.7 woods, ropes and sandstones, plus lake-country greys.
OAK, OAK_DARK, OAK_LIGHT = "854324", "5e3324", "ba6934"
CREAM, TEAL, TEAL_DARK, GOLD, IRON, ROPE = "f4daaa", "207f89", "146478", "edac45", "342b32", "d69953"
SANDSTONE = "d4b78e e3c69c b19984 f1d3a2 c7a783".split()
FIELDSTONE = "8d8a80 a39d8e 7c7f7c b5ac98 948d7d".split()
MOSS = "798432 889242 a2b83e".split()
NET, NET_SHADE = "c9b48a", "a8936b"
BARK = "6b4a35 75422b 5a3a2b".split()

parts = {}


def pick(p):
    return R.choice(p)


class Part:
    def __init__(self, name):
        self.v, self.f, self.c = [], [], []
        parts[name] = self

    def geo(self, verts, faces, color):
        k = len(self.v)
        self.v.extend(V(p) for p in verts)
        for face in faces:
            self.f.append(tuple(k + j for j in face))
            self.c.append(color)

    def loft(self, a, b, color, caps=True):
        n = len(a)
        faces = [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
        if caps:
            faces += [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
        self.geo(list(a) + list(b), faces, color)

    def box(self, centre, size, color, rot=None):
        c = V(centre)
        a, b, h = (s / 2 for s in size)
        rings = []
        for z in (-h, h):
            ring = []
            for x, y in ((-a, -b), (a, -b), (a, b), (-a, b)):
                p = V((x, y, z))
                ring.append(c + (rot @ p if rot else p))
            rings.append(ring)
        self.loft(rings[0], rings[1], color)

    def rod(self, a, b, r, color, n=7, r2=None, wobble=0.0):
        a, b = V(a), V(b)
        q = (b - a).to_track_quat("Z", "Y")
        rings = []
        for p, rr in ((a, r), (b, r2 if r2 is not None else r)):
            rings.append([p + q @ V((cos(i * tau / n) * rr * (1 + R.uniform(-wobble, wobble)),
                                     sin(i * tau / n) * rr * (1 + R.uniform(-wobble, wobble)), 0)) for i in range(n)])
        self.loft(rings[0], rings[1], color)

    def rock(self, centre, radii, palette, moss=MOSS, jitter=0.16, rings=5, seg=9, moss_from=0.62, flat_base=True):
        """Faceted stone: a jittered ellipsoid, faces facing the sky go mossy."""
        cx, cy, cz = centre
        a, b, h = radii
        lats = [(-pi / 2 + pi * (i + 0.5) / rings) for i in range(rings)]
        ring_pts = []
        for t in lats:
            ring = []
            for i in range(seg):
                u = i * tau / seg + R.uniform(-0.12, 0.12)
                j = 1 + R.uniform(-jitter, jitter)
                z = cz + h * sin(t) * j
                if flat_base:
                    z = max(z, cz - h * 0.35)
                ring.append(V((cx + a * cos(t) * cos(u) * j, cy + b * cos(t) * sin(u) * j, z)))
            ring_pts.append(ring)
        top = V((cx + R.uniform(-.1, .1) * a, cy + R.uniform(-.1, .1) * b, cz + h * (1 + R.uniform(0, jitter))))
        bottom = V((cx, cy, cz - h * 0.35 if flat_base else cz - h))
        verts = [p for ring in ring_pts for p in ring] + [top, bottom]
        it, ib = len(verts) - 2, len(verts) - 1
        faces = []
        for r in range(rings - 1):
            for i in range(seg):
                a0, a1 = r * seg + i, r * seg + (i + 1) % seg
                faces.append((a0, a1, a1 + seg, a0 + seg))
        last = (rings - 1) * seg
        faces += [(last + i, last + (i + 1) % seg, it) for i in range(seg)]
        faces += [((i + 1) % seg, i, ib) for i in range(seg)]
        # One colour per face, chosen from the face's direction: hand-painted top light.
        k = len(self.v)
        self.v.extend(verts)
        for face in faces:
            pts = [verts[i] for i in face]
            n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
            n = n.normalized() if n.length > 1e-9 else V((0, 0, 1))
            if n.z > moss_from and moss:
                col = pick(moss)
            elif n.z < -0.2:
                col = palette[-1]
            else:
                col = pick(palette[:-1])
            self.f.append(tuple(k + i for i in face))
            self.c.append(col)


# --- Pieces ------------------------------------------------------------------

def waystone():
    """Standing stone that marks where the road leaves the village."""
    p = Part("waystone")
    n, h = 7, 2.3
    rings = []
    for z, r in ((0, .42), (.25, .46), (1.3, .38), (2.0, .3), (h, .16)):
        rings.append([V((cos(i * tau / n + .2) * r * R.uniform(.88, 1.1), sin(i * tau / n + .2) * r * .72 * R.uniform(.88, 1.1),
                         z + R.uniform(-.04, .04))) for i in range(n)])
    for a, b in zip(rings, rings[1:]):
        p.loft(a, b, pick(SANDSTONE), caps=False)
    p.geo(rings[0][::-1], [tuple(range(n))], SANDSTONE[-1])
    p.geo(rings[-1], [tuple(range(n))], pick(MOSS))
    # Carved wheel on the road face: a raised ring with six spokes, picked out in moss and gold leaf.
    c = V((0, -.33, 1.42))
    for i in range(10):
        a0, a1 = i * tau / 10, (i + 1) * tau / 10
        p.rod(c + V((cos(a0) * .2, 0, sin(a0) * .2)), c + V((cos(a1) * .2, 0, sin(a1) * .2)), .028, GOLD, 5)
    for i in range(6):
        a0 = i * tau / 6
        p.rod(c, c + V((cos(a0) * .17, 0, sin(a0) * .17)), .02, OAK_DARK, 4)
    p.rock((0, 0, .05), (.62, .5, .16), FIELDSTONE, jitter=.1, rings=3, seg=8)  # footing


def signpost():
    """Fingerpost with two blank boards, painted cream with teal ends."""
    p = Part("signpost")
    p.rod((0, 0, -.1), (0, 0, 2.55), .085, OAK, 6, .075, wobble=.06)
    p.rod((0, 0, 2.55), (0, 0, 2.72), .1, TEAL_DARK, 6, .02)  # cap
    for z, yaw, length in ((2.15, .35, 1.05), (1.78, pi + .6, .9)):
        d = V((cos(yaw), sin(yaw), 0))
        side = V((-d.y, d.x, 0))
        base = V((0, 0, z)) + side * .1
        tip = base + d * length
        board = [base - V((0, 0, .13)), base + V((0, 0, .13)), tip - d * .18 + V((0, 0, .13)), tip, tip - d * .18 - V((0, 0, .13))]
        back = [q + side * .05 for q in board]
        p.loft(board, back, CREAM)
        p.box(base + d * .06, (.12, .07, .3), TEAL, rot=d.to_track_quat("X", "Z").to_matrix())
        p.box(tip - d * .1, (.12, .07, .24), TEAL, rot=d.to_track_quat("X", "Z").to_matrix())
    p.rod((0, 0, 2.38), (.32, .0, 2.38), .025, IRON, 4)  # lantern hook
    p.rod((.32, 0, 2.38), (.32, 0, 2.22), .018, IRON, 4)
    p.rock((0, 0, 0), (.34, .3, .12), FIELDSTONE, jitter=.1, rings=3, seg=7)


def boulder(name, radii, seed):
    R.seed(seed)
    p = Part(name)
    p.rock((0, 0, radii[2] * .35), radii, FIELDSTONE, rings=6, seg=11, jitter=.18)


def rail_fence():
    """Split-rail fence, one 3 m bay with a post at each end."""
    p = Part("rail_fence")
    for x in (-1.5, 1.5):
        p.rod((x, 0, -.15), (x + R.uniform(-.04, .04), R.uniform(-.04, .04), 1.15), .08, OAK_DARK, 5, .07, wobble=.1)
    for z in (.5, .92):
        sag = R.uniform(.02, .06)
        mid = V((0, .03, z - sag))
        p.rod((-1.62, 0, z), mid, .055, pick([OAK, OAK_LIGHT]), 5, wobble=.12)
        p.rod(mid, (1.62, 0, z + R.uniform(-.03, .03)), .055, pick([OAK, OAK_LIGHT]), 5, wobble=.12)


def bench():
    """Half-log bench for the lookout, on two stone blocks."""
    p = Part("lookout_bench")
    for x in (-.75, .75):
        p.box((x, 0, .2), (.3, .42, .4), pick(SANDSTONE))
    n = 6
    seat = [V((-1.05, cos(pi * i / (n - 1)) * .22, .4 + sin(pi * i / (n - 1)) * -.0 + (.06 if 0 < i < n - 1 else 0))) for i in range(n)]
    p.loft(seat, [q + V((2.1, 0, 0)) for q in seat], OAK_LIGHT)
    p.box((0, 0, .38), (2.1, .44, .06), OAK)


def cairn():
    """Travellers' cairn at the lookout: stacked flat stones, one painted teal."""
    p = Part("cairn")
    z = 0.0
    for i, (r, h) in enumerate(((.55, .22), (.46, .2), (.38, .18), (.31, .17), (.24, .15), (.17, .14))):
        col = [TEAL] + FIELDSTONE[-1:] if i == 3 else FIELDSTONE
        p.rock((R.uniform(-.04, .04), R.uniform(-.04, .04), z + h * .6), (r, r * .85, h * .55), col, moss=MOSS if i == 0 else None,
               rings=3, seg=8, jitter=.08)
        z += h * .95


def drying_rack():
    """Two A-frames, a ridge pole and a net hung to dry: the lakeshore's working corner."""
    p = Part("drying_rack")
    for x in (-1.3, 1.3):
        p.rod((x, -.55, 0), (x, 0, 1.75), .05, OAK_DARK, 5, .045, wobble=.1)
        p.rod((x, .55, 0), (x, 0, 1.75), .05, OAK_DARK, 5, .045, wobble=.1)
        p.rod((x, -.3, .9), (x, .3, .9), .03, ROPE, 4)
    p.rod((-1.55, 0, 1.72), (1.55, 0, 1.72), .045, OAK, 6)
    # Net: a draped sheet on both sides, cut into strips so each strip can sag.
    for side in (-1, 1):
        prev = None
        for i in range(9):
            x = -1.2 + 2.4 * i / 8
            sag = .12 * sin(pi * i / 8)
            col = [V((x, side * (.04 + .3 * t + sag * t), 1.7 - 1.15 * t - sag * .4 * t)) for t in (0, .45, .86, 1)]
            if prev:
                # Alternate light and shaded strips so the net reads as mesh, with a dyed teal hem.
                shades = (NET, NET_SHADE) if i % 2 else (NET_SHADE, NET)
                for (a, b), c in zip(((0, 1), (1, 2), (2, 3)), (shades[0], shades[1], TEAL)):
                    p.geo([prev[a], col[a], col[b], prev[b]], [(0, 1, 2, 3)], c)
            prev = col
        for i in range(5):  # floats along the hem
            x = -1.0 + .5 * i
            p.rock((x, side * .36, .55), (.07, .07, .07), [GOLD, ROPE], moss=None, rings=2, seg=6, jitter=.0, flat_base=False)


def fallen_log():
    p = Part("fallen_log")
    p.rod((-2.1, 0, .32), (2.0, .2, .28), .32, pick(BARK), 8, .26, wobble=.08)
    p.geo([V((-2.1 + .01, cos(i * tau / 8) * .3, .32 + sin(i * tau / 8) * .3)) for i in range(8)], [tuple(range(8))], OAK_LIGHT)
    for a in (.4, 2.0, 3.6, 5.0):  # roots at the broken end
        p.rod((-1.95, 0, .3), (-2.4, cos(a) * .7, .3 + sin(a) * .55), .1, pick(BARK), 5, .02)
    p.rod((.6, .1, .55), (1.3, .55, 1.0), .06, OAK_DARK, 5, .02)  # snapped branch
    for x in (-1.2, -.3, .8):
        p.rock((x, .05, .6), (.28, .2, .06), MOSS, moss=MOSS, rings=2, seg=7, jitter=.15, flat_base=False)


def bridge_steps():
    """Three wide stone steps from the lane up to the stone crossing (0.85 m)."""
    p = Part("bridge_steps")
    for i in range(3):
        h = .85 * (i + 1) / 3
        p.box((0, -1.0 + i * 1.0 + .5, h / 2), (3.2, 1.0, h), pick(SANDSTONE))
        for x in (-1.45, 1.45):
            p.box((x, -1.0 + i * 1.0 + .5, h + .03), (.3, .98, .06), SANDSTONE[2])
    p.box((-1.75, .5, .55), (.3, 3.0, 1.1), SANDSTONE[2])  # low side walls
    p.box((1.75, .5, .55), (.3, 3.0, 1.1), SANDSTONE[2])


def stepping_stones():
    p = Part("stepping_stones")
    for i, x in enumerate((-1.2, -.4, .45, 1.25)):
        p.rock((x, R.uniform(-.15, .15), .05), (.32, .26, .12), FIELDSTONE, rings=3, seg=7, jitter=.12)


# --- Build and export --------------------------------------------------------

def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    waystone()
    signpost()
    boulder("boulder_a", (1.1, .85, .7), 7)
    boulder("boulder_b", (.7, .6, .55), 19)
    boulder("boulder_c", (1.8, 1.3, 1.05), 23)
    rail_fence()
    bench()
    cairn()
    drying_rack()
    fallen_log()
    bridge_steps()
    stepping_stones()

    mat = bpy.data.materials.new("north_road_tint")
    mat.use_nodes = True
    nt = mat.node_tree
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Tint"
    bsdf = nt.nodes.get("Principled BSDF")
    nt.links.new(vc.outputs[0], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = .85
    mat.use_backface_culling = False
    scene = bpy.context.scene
    totals = {}
    for name, part in parts.items():
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(part.v, [], part.f)
        mesh.update()
        mesh.materials.append(mat)
        tint = mesh.color_attributes.new(name="Tint", type="BYTE_COLOR", domain="CORNER")
        mesh.color_attributes.active_color = tint
        for face, c in zip(mesh.polygons, part.c):
            rgb = [int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)] + [1]
            for loop in face.loop_indices:
                tint.data[loop].color_srgb = rgb
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(name, mesh)
        scene.collection.objects.link(obj)
        totals[name] = sum(len(poly.vertices) - 2 for poly in mesh.polygons)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_vertex_color="ACTIVE", export_animations=False)
    for name, tris in totals.items():
        print(f"  {name}: {tris} triangles")
    print("wrote", OUT)


build()
