"""ENV-004 plant and formation kit, from Honri's Vegetation&Formations sheets.

    python3 pipeline/blender/bellhaven/plant_kit.py

Writes game/assets/bellhaven/env004/plant_kit.glb. Wood, stone and caps use the
village's painted material; leaves are cards from foliage.png with normals bent
outward from the crown, so a tree shades as a few soft masses, not as paper.
Trees come as _LOD0, _LOD1 and _LOD2 for scatter.gd.

Leaf corners carry: UV card position, UV2.x how exposed the leaf is (0 deep in
the crown), UV2.y a phase, COLOR rgb tint and a = how far wind moves it.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from mathutils import Matrix, Vector as V  # noqa: E402
from shapes import *  # noqa: E402,F403

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
OUT = os.path.join(ROOT, "game", "assets", "bellhaven", "env004", "plant_kit.glb")
OAK, MAPLE, BIRCH, PINE, WILLOW, FERN, TUFT, HERB = range(8)
BARE = (.8, .8, .8)
plants = []


class Plant(Part):
    def __init__(self, name, seed=1):
        super().__init__(name, seed)
        self.cards = []
        plants.append(self)

    def card(self, c, right, up, cell, tint, normals, light=1.0, sway=1.0, phase=0.0, root=False, bend=None):
        """A leaf card at c spanning +-right and +-up (or 0..up when rooted)."""
        c, right, up = V(c), V(right), V(up)
        lo = c if root else c - up
        pts = [lo - right, lo + right, c + up + right, c + up - right]
        if bend:
            pts[2] += V(bend)
            pts[3] += V(bend)
        u0, v0 = cell % 4 / 4, cell // 4 / 2
        e = .004
        uv = [(u0 + e, v0 + .5 - e), (u0 + .25 - e, v0 + .5 - e), (u0 + .25 - e, v0 + e), (u0 + e, v0 + e)]
        lights = light if isinstance(light, (list, tuple)) else [light] * 4
        sways = sway if isinstance(sway, (list, tuple)) else [sway] * 4
        self.cards.append((pts, uv, tint, [V(n).normalized() for n in normals], lights, sways, phase))

    def crown(self, blobs, cell, tint, per_m2, size, heart, tints=None):
        """Leaf masses: cards stand on each ellipsoid, normals bend out from it."""
        R = self.R
        for b, (c, r) in enumerate(blobs):
            c, r = V(c), V(r)
            area = 4 * math.pi * ((r.x * r.y) ** 1.6 / 3 + (r.x * r.z) ** 1.6 / 3 + (r.y * r.z) ** 1.6 / 3) ** (1 / 1.6)
            n = max(7, int(area * per_m2))
            col = tints[b % len(tints)] if tints else tint
            for i in range(n):
                y = 1 - 2 * (i + .5) / n
                a = i * 2.39996 + R.uniform(-.3, .3)
                q = math.sqrt(max(0, 1 - y * y))
                d = V((q * math.cos(a), y, q * math.sin(a)))
                if d.y < -.55 and R.random() < .6:
                    continue
                depth = R.uniform(.78, 1.04)
                at = c + V((d.x * r.x, d.y * r.y, d.z * r.z)) * depth
                out = (d * .75 + (at - V(heart)).normalized() * .35 + V((0, .18, 0))).normalized()
                face = (d + V((R.uniform(-.6, .6), R.uniform(-.4, .6), R.uniform(-.6, .6)))).normalized()
                side = face.cross(V((0, 1, 0)))
                side = side.normalized() if side.length > .05 else V((1, 0, 0))
                up = side.cross(face).normalized()
                roll = R.uniform(-.7, .7)
                rt, u2 = side * math.cos(roll) + up * math.sin(roll), up * math.cos(roll) - side * math.sin(roll)
                s = size * R.uniform(.8, 1.2)
                k = .42 + .4 * (d.y * .5 + .5) + .3 * max(0, depth - .85) / .19
                corner = [(out + (rt * sx + u2 * sy) * .38) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                self.card(at, rt * s, u2 * s, cell, self.vary(col, .14), corner, min(1, k), .35 + .4 * min(1, at.y / 8), R.random())

    def branches(self, trunk, r0, r1, limbs, seg=8):
        n = len(trunk)
        self.tube(trunk, [r0 + (r1 - r0) * (i / (n - 1)) ** .75 for i in range(n)], BARK, BARE, seg, grime=.3)
        for pts, a, b in limbs:
            self.tube(pts, [a + (b - a) * i / (len(pts) - 1) for i in range(len(pts))], BARK, BARE, max(5, seg - 3), grime=.15)

    def roots(self, r, n=6, reach=1.5):
        for i in range(n):
            a = i * math.tau / n + self.R.uniform(-.3, .3)
            L = reach * self.R.uniform(.7, 1.15)
            p = [(math.cos(a) * r * .55, r * 1.5, math.sin(a) * r * .55), (math.cos(a) * r * 1.25, r * .55, math.sin(a) * r * 1.25),
                 (math.cos(a + .15) * (r + L * .55), .1, math.sin(a + .15) * (r + L * .55)), (math.cos(a + .3) * (r + L), -.12, math.sin(a + .3) * (r + L))]
            self.tube(p, [r * .62, r * .42, r * .24, .04], BARK, BARE, 5, grime=.7)

    def triangles(self):
        return super().triangles() + 2 * len(self.cards)

    def build(self, mats):
        objs = []
        if self.faces:
            solid = super().build(mats[0])
            objs.append(solid)
        if self.cards:
            mesh = bpy.data.meshes.new(self.name + "_leaves")
            verts = [(p.x, -p.z, p.y) for c in self.cards for p in c[0]]
            mesh.from_pydata(verts, [], [tuple(range(i * 4, i * 4 + 4)) for i in range(len(self.cards))])
            uv, uv2 = mesh.uv_layers.new(name="UVMap"), mesh.uv_layers.new(name="Layer")
            col = mesh.color_attributes.new(name="Tint", type="FLOAT_COLOR", domain="CORNER")
            mesh.color_attributes.active_color = col
            normals, li = [], 0
            for pts, uvs, tint, ns, lights, sways, phase in self.cards:
                for j in range(4):
                    uv.data[li].uv = (uvs[j][0], 1 - uvs[j][1])
                    uv2.data[li].uv = (lights[j], 1 - phase)
                    col.data[li].color = (*[min(1, max(0, c)) ** 2.2 for c in tint], sways[j])
                    normals.append((ns[j].x, -ns[j].z, ns[j].y))
                    li += 1
            for poly in mesh.polygons:
                poly.use_smooth = True
            mesh.normals_split_custom_set(normals)
            mesh.materials.append(mats[1])
            o = bpy.data.objects.new(self.name if not objs else self.name + "_leaves", mesh)
            bpy.context.scene.collection.objects.link(o)
            objs.append(o)
        if len(objs) == 2:
            bpy.ops.object.select_all(action="DESELECT")
            for o in objs:
                o.select_set(True)
            bpy.context.view_layer.objects.active = objs[0]
            bpy.ops.object.join()
        return objs[0]


# --- Trees ----------------------------------------------------------------------

LODS = ((1.0, 1.0), (.42, 1.5), (.13, 2.5))


def oak():
    """The Bellhaven oak: thick twisting trunk, low fork, four great clumps."""
    gold = [(.95, .66, .18), (.98, .74, .24), (.88, .56, .14), (.80, .70, .24), (.93, .62, .16), (.72, .68, .24)]
    for k, (dens, size) in enumerate(LODS):
        p = Plant(f"oak_LOD{k}", 5)
        trunk = [(0, -.2, 0), (.1, .8, .05), (-.08, 1.7, .1), (.12, 2.6, -.05), (.05, 3.6, 0), (.1, 4.8, 0)]
        limbs = [([(0, 1.9, .1), (-1.0, 2.7, .5), (-2.0, 3.5, .7), (-2.7, 4.3, .5)], .26, .07), ([(.1, 2.2, 0), (1.1, 3.0, -.4), (2.2, 3.9, -.6), (2.9, 4.5, -.7)], .27, .07),
                 ([(0, 2.7, 0), (.4, 3.5, 1.1), (.7, 4.5, 1.9)], .2, .06), ([(0, 2.9, 0), (-.3, 3.8, -1.2), (-.6, 4.8, -1.9)], .2, .06), ([(.05, 3.6, 0), (-.7, 4.8, .2), (-1.0, 5.9, .2)], .17, .05)]
        p.branches(trunk[:4 if k == 2 else 6], .52, .14, limbs[:5 if k == 0 else 3 if k == 1 else 0], [9, 6, 4][k])
        if k == 0:
            p.roots(.5, 7, 1.3)
        blobs = [((-2.5, 4.7, .5), (1.75, 1.2, 1.6)), ((2.6, 4.9, -.6), (1.75, 1.25, 1.6)), ((.7, 5.2, 1.9), (1.65, 1.2, 1.4)), ((-.6, 5.4, -1.9), (1.7, 1.2, 1.4)),
                 ((-.9, 6.5, .1), (1.9, 1.3, 1.7)), ((1.0, 6.9, -.1), (1.7, 1.15, 1.5)), ((-1.7, 5.5, 1.6), (1.2, .8, 1.1)), ((2.0, 5.9, 1.1), (1.2, .8, 1.1)), ((-2.3, 5.7, -1.1), (1.2, .8, 1.1))]
        p.crown(blobs, OAK, None, 2.1 * dens, .72 * size, (0, 4.6, 0), gold)


def maple():
    red = [(.78, .22, .10), (.88, .34, .12), (.70, .17, .10), (.90, .42, .14), (.82, .28, .10)]
    for k, (dens, size) in enumerate(LODS):
        p = Plant(f"maple_LOD{k}", 6)
        trunk = [(0, -.2, 0), (.06, .9, 0), (-.05, 1.9, .05), (.06, 3.0, 0), (0, 4.6, 0), (.05, 6.0, 0)]
        limbs = [([(0, 2.0, 0), (.8, 2.9, .5), (1.6, 3.9, .9)], .16, .05), ([(0, 2.3, 0), (-.9, 3.2, .2), (-1.7, 4.2, .3)], .16, .05), ([(0, 2.6, 0), (.2, 3.5, -.9), (.3, 4.6, -1.6)], .15, .05),
                 ([(0, 3.2, 0), (.6, 4.4, -.3), (1.1, 5.4, -.4)], .12, .04)]
        p.branches(trunk[:4 if k == 2 else 6], .34, .08, limbs[:4 if k == 0 else 2 if k == 1 else 0], [8, 6, 4][k])
        if k == 0:
            p.roots(.33, 6, .9)
        blobs = [((1.7, 4.3, .9), (1.45, 1.1, 1.3)), ((-1.8, 4.6, .3), (1.5, 1.15, 1.35)), ((.3, 4.9, -1.7), (1.45, 1.1, 1.3)), ((-.2, 5.0, 1.6), (1.4, 1.1, 1.2)),
                 ((.9, 5.9, -.4), (1.5, 1.15, 1.4)), ((-.8, 6.2, 0), (1.4, 1.1, 1.3)), ((.1, 7.2, .1), (1.15, .95, 1.05))]
        p.crown(blobs, MAPLE, None, 2.3 * dens, .66 * size, (0, 4.6, 0), red)


def birch():
    lime = [(.78, .74, .24), (.92, .80, .28), (.66, .70, .26), (.88, .72, .20)]
    for k, (dens, size) in enumerate(LODS):
        p = Plant(f"birch_LOD{k}", 7)
        trunk = [(0, -.2, 0), (.08, 1.2, .04), (.0, 2.6, .1), (.14, 4.0, .02), (.1, 5.4, 0), (.2, 6.8, 0)]
        n = 3 if k == 2 else 6
        p.tube(trunk[:max(n, 4)], [.19, .165, .14, .11, .075, .035][:max(n, 4)], PLASTER, (.98, .97, .95), [8, 6, 4][k], grime=.12)
        if k < 2:
            for i in range(14):  # dark bark marks
                y = .3 + i * .33
                a = p.R.random() * math.tau
                r = .185 - y * .015
                p.box((math.cos(a) * r * .86 + .06, y, math.sin(a) * r * .86 + .05), (.13, .045, .13), BARK, (.3, .28, .26))
            for q in range(5):
                a = q * 2.3
                y = 2.8 + q * .7
                p.tube([(.05, y, .05), (math.cos(a) * .7, y + .6, math.sin(a) * .7), (math.cos(a) * 1.2, y + .9, math.sin(a) * 1.2)], [.05, .035, .015], PLASTER, (.85, .82, .78), 5)
        blobs = [((1.1, 4.3, .5), (1.05, .95, 1.0)), ((-1.0, 4.7, -.4), (1.05, .95, 1.0)), ((.2, 5.3, 1.0), (1.0, .95, .9)), ((.4, 5.7, -.9), (1.0, .95, .9)), ((-.4, 6.3, .3), (1.05, 1.0, 1.0)), ((.3, 7.3, 0), (.8, .9, .8)),
                 ((-.9, 3.6, .8), (.7, .6, .7))]
        p.crown(blobs, BIRCH, None, 2.6 * dens, .6 * size, (.1, 4.8, 0), lime)


def pine():
    dark = [(.24, .40, .24), (.28, .45, .25), (.21, .36, .24)]
    for k in range(3):
        p = Plant(f"pine_LOD{k}", 8)
        H = 11.0
        p.tube([(0, -.3, 0), (.05, 2, 0), (0, 5, .05), (0, H - .6, 0)], [.32, .24, .16, .03], BARK, BARE, [8, 5, 4][k], grime=.3)
        if k == 0:
            p.roots(.3, 5, .8)
        else:  # the shade among the boughs: far tiers must never read as plates hung in the air
            p.tube([(0, 1.7, 0), (0, 2.3, 0), (0, 6, 0), (0, H, 0)], [.2, [0, .8, 1.25][k], [0, .5, .8][k], .04], GRASS, (.13, .22, .14), 6)
        tiers = [13, 8, 7][k]
        for t in range(tiers):
            f = t / (tiers - 1)
            y = 1.9 + (H - 2.4) * f ** .92
            reach = 2.75 * (1 - f) ** .82 + .28
            n = [max(5, int(10 - 5 * f)), max(4, int(7 - 3 * f)), 4][k]
            for i in range(n):
                a = i * math.tau / n + t * 1.1 + p.R.uniform(-.2, .2)
                d = V((math.cos(a), 0, math.sin(a)))
                L = reach * p.R.uniform(.85, 1.12)
                root = V((0, y + .25, 0)) + d * .08
                tip = d * L + V((0, -.42 * L - .1, 0))
                side = V((-d.z, 0, d.x)) * L * [.44, .62, 1.0][k]
                nrm = (d * .55 + V((0, .85, 0)))
                # Card runs root to tip: the card's top edge is the root.
                p.card(root + tip, side, -tip, PINE, p.vary(dark[(t + i) % 3], .16), [nrm + side * .3, nrm - side * .3, V((0, 1, 0)) - side * .2, V((0, 1, 0)) + side * .2], [1, 1, .35, .35], [.5, .5, .1, .1], p.R.random(), root=True)
        for a in (0, math.pi / 2):
            d = V((math.cos(a), 0, math.sin(a)))
            p.card((0, H + .35, 0), d * .5, (0, -1.7, 0), PINE, dark[1], [(0, 1, 0)] * 4, 1, .4, .3, root=True)


def willow():
    green = [(.60, .70, .28), (.70, .74, .30), (.52, .64, .26)]
    for k in range(2):
        p = Plant(f"willow_LOD{k}", 9)
        trunk = [(0, -.2, 0), (.25, .9, 0), (.15, 1.9, .1), (-.15, 2.8, 0), (0, 3.9, 0), (.2, 4.8, 0)]
        limbs = [([(.05, 2.5, 0), (1.1, 3.6, .4), (2.1, 4.6, .6)], .2, .05), ([(-.1, 2.7, 0), (-1.2, 3.7, .3), (-2.1, 4.4, .2)], .2, .05), ([(0, 3.0, 0), (.2, 4.0, 1.1), (.3, 4.8, 1.9)], .17, .05), ([(0, 3.2, 0), (-.1, 4.2, -1.1), (.1, 4.9, -1.9)], .17, .05)]
        p.branches(trunk, .45, .12, limbs if k == 0 else limbs[:2], 9 - 3 * k)
        if k == 0:
            p.roots(.42, 6, 1.1)
        n = 120 if k == 0 else 48
        for i in range(n):
            f = (i + .5) / n
            r = 3.0 * math.sqrt(f)
            a = i * 2.39996
            top = V((math.cos(a) * r, 6.1 - .17 * r * r + p.R.uniform(-.35, .3), math.sin(a) * r))
            L = p.R.uniform(1.7, 3.2) * (.6 + .4 * f) * (1.0 if f > .25 else .6)
            L = min(L, top.y - .5)
            b = a + math.pi / 2 + p.R.uniform(-.7, .7)
            w = (.75 if k == 0 else 1.25)
            d = V((math.cos(a), 0, math.sin(a)))
            rt = V((math.cos(b), 0, math.sin(b))) * w
            q = d * .8 + V((0, .55, 0))
            p.card(top - V((0, L, 0)) + d * .25, rt, V((0, L, 0)) - d * .25, WILLOW, p.vary(green[i % 3], .14), [q - rt * .2, q + rt * .2, q + V((0, .5, 0)), q + V((0, .5, 0))], [.95, .95, .45 + .4 * f, .45 + .4 * f], [1.3, 1.3, .25, .25], p.R.random(), root=True)
        p.crown([((0, 5.9, 0), (2.0, .75, 2.0)), ((1.5, 5.2, .5), (1.3, .7, 1.2)), ((-1.5, 5.2, 0), (1.3, .7, 1.2))], WILLOW, None, 1.7 if k == 0 else .7, .7 if k == 0 else 1.1, (0, 4.4, 0), green)


def bell_tree():
    """The night-blue tree hung with lit bell flowers."""
    blue = [(.17, .23, .38), (.20, .27, .42), (.14, .20, .34)]
    p = Plant("bell_tree", 10)
    trunk = [(0, -.2, 0), (.35, .9, .1), (.05, 1.9, .2), (-.45, 2.9, 0), (-.1, 4.0, -.1), (.35, 5.0, 0), (.3, 6.0, 0)]
    limbs = [([(-.4, 2.8, 0), (-1.4, 3.3, .4), (-2.4, 3.7, .5)], .17, .05), ([(-.2, 3.6, 0), (1.0, 4.0, .5), (2.1, 4.2, .7)], .17, .05), ([(0, 4.2, 0), (.3, 4.7, -1.1), (.5, 5.0, -2.0)], .14, .04), ([(.1, 4.5, 0), (-.6, 5.1, 1.0), (-.9, 5.4, 1.7)], .14, .04)]
    p.branches(trunk, .42, .1, limbs, 9)
    p.roots(.42, 7, 1.3)
    blobs = [((-2.4, 4.0, .5), (1.4, .5, 1.2)), ((2.1, 4.5, .7), (1.45, .5, 1.2)), ((.5, 5.3, -2.0), (1.4, .5, 1.2)), ((-.9, 5.7, 1.6), (1.4, .5, 1.2)), ((.3, 6.4, 0), (1.9, .65, 1.8)), ((-1.2, 6.0, -.8), (1.2, .45, 1.1))]
    p.crown(blobs, OAK, None, 3.0, .6, (0, 4.2, 0), blue)
    for c, r in blobs:
        for i in range(7):
            a = p.R.random() * math.tau
            q = V((c[0] + math.cos(a) * r[0] * .8, c[1] - .2, c[2] + math.sin(a) * r[2] * .8))
            L = p.R.uniform(.4, 1.0)
            p.tube([q, q - V((0, L, 0))], .012, BARK, BARE, 3, kind=SWING)
            for s in range(2):
                b = q - V((p.R.uniform(-.08, .08), L + s * .1, p.R.uniform(-.08, .08)))
                p.lathe([(.13, -.26), (.085, -.17), (.075, -.06), (.02, 0)], CLOTH, (1, .55, .16), 6, b, caps=False, kind=FIRE)


# --- Undergrowth ------------------------------------------------------------------

def upright(p, cell, n, size, tint, spread=.12, lean=.25, light=(.35, .35, 1, 1), sway=(0, 0, 1, 1), y=0, tints=None):
    """Cards standing from the ground in a rosette; normals mostly up so they
    take the ground's light."""
    for i in range(n):
        a = i * math.pi / n + p.R.uniform(-.25, .25) if n < 4 else i * math.tau / n + p.R.uniform(-.25, .25)
        d = V((math.cos(a), 0, math.sin(a)))
        s = size * p.R.uniform(.8, 1.15)
        rt = V((-d.z, 0, d.x)) * s * .5
        c = d * spread * p.R.random() + V((0, y - .02, 0))
        up = V((0, s, 0)) + d * s * lean * p.R.uniform(.5, 1.3)
        nn = V((0, 1, 0)) + d * .35
        p.card(c, rt, up, cell, p.vary(tints[i % len(tints)] if tints else tint, .1), [nn] * 4, list(light), list(sway), p.R.random(), root=True)


def undergrowth():
    p = Plant("grass_tuft", 20)
    upright(p, TUFT, 3, .42, (.62, .70, .30), .06, .12)
    p = Plant("grass_tall", 21)
    upright(p, TUFT, 5, .8, None, .16, .3, tints=[(.66, .70, .30), (.78, .70, .34), (.56, .66, .28)])
    p = Plant("fern", 22)
    upright(p, FERN, 8, .85, (.52, .72, .30), .06, .85, (.35, .35, .95, .95))
    p = Plant("herb_white", 23)
    upright(p, HERB, 3, .55, (.92, .95, .82), .1, .15)
    p = Plant("herb_violet", 24)
    upright(p, HERB, 4, .62, (.70, .66, .96), .12, .2)
    p = Plant("herb_gold", 25)
    upright(p, HERB, 3, .5, (1.0, .86, .42), .1, .2)
    p = Plant("clover", 26)
    for i in range(10):
        a, r = p.R.random() * math.tau, p.R.uniform(0, .3)
        s = p.R.uniform(.12, .2)
        p.card((math.cos(a) * r, .05 + p.R.uniform(0, .05), math.sin(a) * r), (s, .01, 0), (0, .03, s), BIRCH, p.vary((.50, .72, .28), .12), [(0, 1, 0)] * 4, .8, .1, p.R.random())
    p = Plant("reeds", 27)
    upright(p, TUFT, 6, 1.6, (.60, .66, .30), .22, .16)
    for i in range(5):
        a = p.R.random() * math.tau
        x, z, h = math.cos(a) * .22, math.sin(a) * .22, p.R.uniform(1.2, 1.7)
        p.tube([(x, 0, z), (x * 1.3, h, z * 1.3)], .012, GRASS, (.7, .8, .5), 3)
        p.lathe([(.0, 0), (.035, .03), (.035, .24), (.0, .28)], BARK, (.9, .62, .4), 6, (x * 1.3, h, z * 1.3), caps=False)
    # Shrubs.
    for name, seed, tints, blossom in (("shrub_green", 30, [(.44, .58, .24), (.52, .64, .26), (.38, .52, .24)], None),
                                       ("shrub_blossom", 31, [(.46, .60, .24), (.52, .64, .26)], [(.96, .70, .22), (.92, .42, .26)]),
                                       ("shrub_ember", 32, [(.72, .30, .14), (.62, .38, .16), (.56, .50, .20)], None)):
        p = Plant(name, seed)
        for i in range(6):
            a = i * 1.05
            p.tube([(0, -.05, 0), (math.cos(a) * .25, .35, math.sin(a) * .25), (math.cos(a) * .5, .8, math.sin(a) * .5)], [.035, .025, .01], BARK, BARE, 4)
        blobs = [((.35, .7, .1), (.55, .45, .5)), ((-.35, .65, .15), (.55, .42, .5)), ((0, .75, -.35), (.5, .42, .45)), ((0, 1.05, .05), (.5, .38, .48))]
        p.crown(blobs, BIRCH, None, 8, .3, (0, .4, 0), tints)
        if blossom:
            p.crown([(c, (r[0] * 1.08, r[1] * 1.08, r[2] * 1.08)) for c, r in blobs], MAPLE, None, 2.2, .14, (0, .4, 0), blossom)


# --- Formations -----------------------------------------------------------------

def formations():
    for k, (s, seed) in enumerate(((1.0, 40), (.62, 41), (1.7, 42))):
        p = Plant(f"boulder_{'abc'[k]}", seed)
        p.rock((0, .35 * s, 0), (.95 * s, .85 * s, .8 * s), ROCK, BARE, 8, 5, .2, grime=.55)
        p.rock((.85 * s, .16 * s, .35 * s), (.5 * s, .42 * s, .45 * s), ROCK, BARE, 7, 4, .2, grime=.7)
        p.rock((-.7 * s, .12 * s, .5 * s), (.42 * s, .34 * s, .4 * s), ROCK, BARE, 7, 4, .22, grime=.8)
        if k == 2:
            p.rock((-.2, 1.3 * s * .8, -.15), (.6 * s, .6 * s, .55 * s), ROCK, BARE, 8, 5, .2, grime=.5)
    p = Plant("crag", 43)  # a big leaning outcrop for hillsides
    for c, s in (((0, 1.0, 0), (2.0, 2.0, 1.5)), ((1.7, .5, .5), (1.4, 1.2, 1.2)), ((-1.6, .4, .3), (1.3, 1.1, 1.1)), ((.5, 2.3, -.3), (1.2, 1.3, 1.0)), ((-.9, 1.7, -.5), (1.0, 1.1, .9)), ((2.7, .1, 1.0), (.7, .6, .7))):
        p.rock(c, s, ROCK, BARE, 8, 5, .2, grime=.5)
    p = Plant("gold_vein", 44)
    for c, s in (((0, .7, 0), (1.3, 1.3, 1.0)), ((1.2, .3, .3), (.8, .8, .8)), ((-1.1, .3, .4), (.8, .7, .8))):
        p.rock(c, s, ROCK, BARE, 8, 5, .18, grime=.4)
    for i in range(16):
        t = i / 15
        p.rock((-1.3 + 2.5 * t, .55 + .75 * t + p.R.uniform(-.06, .06), .98 - .25 * abs(t - .4)), (.1, .09, .09), METAL, (1, .66, .16), 5, 3, .25, False)

    p = Plant("mushrooms", 45)
    for x, z, h, r in ((0, 0, .85, .34), (.42, .1, .6, .24), (-.4, .12, .55, .25), (.14, .38, .38, .17), (-.18, -.34, .42, .18), (.55, -.25, .28, .13), (-.6, -.15, .24, .11), (.34, .5, .16, .08)):
        t = p.vary((.78, .36, .16), .14)
        p.lathe([(.09 * r / .3, -.05), (.055 * r / .3, h * .5), (.06 * r / .3, h)], PLASTER, (.9, .84, .72), 7, (x, 0, z), caps=False)
        p.lathe([(r, h - .05), (r * .97, h + .03), (r * .7, h + r * .45), (r * .3, h + r * .62), (0, h + r * .66)], CLOTH, t, 11, (x, 0, z), caps=False)
        p.lathe([(.05 * r / .3, h + .03), (r, h - .05)], WEAVE, (.9, .72, .5), 11, (x, 0, z), caps=False)
    upright(p, FERN, 5, .45, (.52, .72, .30), .5, .7)

    p = Plant("stump", 46)
    p.lathe([(.62, -.1), (.5, .2), (.46, .75)], BARK, BARE, 11, smooth=False, caps=False, grime=.4)
    p.flat([(.46 * math.cos(i * math.tau / 11), .75, .46 * math.sin(i * math.tau / 11)) for i in range(11)], TIMBER, PALE_OAK, (0, 1, 0))
    p.roots(.5, 7, .7)
    for x, z in ((.62, .3), (.72, .12), (-.5, .52)):
        p.lathe([(.03, 0), (.025, .12)], PLASTER, (.9, .84, .72), 5, (x, .06, z), caps=False)
        p.lathe([(.08, .1), (.05, .16), (0, .18)], CLOTH, RED, 7, (x, .06, z), caps=False)

    p = Plant("hollow_log", 47)
    n = 12
    for i in range(n):
        a, b = i * math.tau / n, (i + 1) * math.tau / n
        for j in range(5):
            x0, x1 = -1.5 + j * .6, -.9 + j * .6
            r0, r1 = .55 - .02 * j + .03 * math.sin(i * 2 + j), .55 - .02 * (j + 1) + .03 * math.sin(i * 2 + j + 1)
            f = lambda x, r, q: (x, .42 + r * math.sin(q), r * math.cos(q))
            m = (a + b) / 2
            p.flat([f(x0, r0, a), f(x1, r1, a), f(x1, r1, b), f(x0, r0, b)], BARK, BARE, (0, math.sin(m), math.cos(m)), u=(0, math.cos(m), -math.sin(m)), grime=.5)
            p.flat([f(x0, r0 - .09, a), f(x1, r1 - .09, a), f(x1, r1 - .09, b), f(x0, r0 - .09, b)], BARK, (.4, .36, .34), (0, -math.sin(m), -math.cos(m)))
        for x, r, s in ((-1.5, .55 + .03 * math.sin(i * 2), -1), (1.5, .45, 1)):
            p.flat([f(x, r, a), f(x, r, b), f(x, r - .09, b), f(x, r - .09, a)], TIMBER, PALE_OAK, (s, 0, 0))
    for x in (-.7, .1, .6):
        with p.at(x, .9, 0):
            upright(p, FERN, 5, .55, (.50, .70, .30), .08, .8)

    p = Plant("bell_lily", 48)  # the drooping pink bells with their berries
    for i in range(6):
        a = i * 1.05
        d = V((math.cos(a), 0, math.sin(a)))
        h = p.R.uniform(.8, 1.35)
        tip = d * .62 + V((0, h * .82, 0))
        p.tube([(0, 0, 0), d * .16 + V((0, h * .6, 0)), d * .4 + V((0, h, 0)), tip], [.028, .022, .015, .01], GRASS, (.62, .8, .5), 4)
        p.lathe([(.13, -.24), (.085, -.16), (.075, -.05), (.015, 0)], CLOTH, (.88, .42, .62), 7, tip, caps=False, kind=SWING)
        p.lathe([(.02, -.27), (.02, -.12)], CLOTH, (1, .7, .2), 5, tip, caps=False, kind=SWING)
    for i in range(9):
        a = p.R.random() * math.tau
        p.rock((math.cos(a) * .32, .07, math.sin(a) * .32), (.065, .065, .065), CLOTH, (.78, .14, .16), 7, 5, .02, False, smooth=True)
    upright(p, FERN, 6, .42, (.42, .56, .36), .1, 1.1)

    p = Plant("horn_fern", 49)  # brass-throated fern with pale lit flowers
    for i in range(5):
        a = i * 1.256 + .3
        d = V((math.cos(a), 0, math.sin(a)))
        pts = [V((0, 0, 0)), d * .12 + V((0, .55, 0)), d * .32 + V((0, .95, 0)), d * .62 + V((0, 1.12, 0)), d * .86 + V((0, 1.0, 0))]
        p.tube(pts, [.05, .045, .04, .05, .06], GRASS, (.6, .74, .4), 6)
        ax = (pts[-1] - pts[-2]).normalized()
        with p.at(*pts[-1]):
            m = V((0, 1, 0)).rotation_difference(ax).to_matrix().to_4x4()
            p.stack[-1] = p.stack[-1] @ m
            p.lathe([(.05, -.02), (.065, .08), (.14, .2)], METAL, BRONZE, 9, caps=False)
            p.lathe([(.13, .195), (.03, .04)], METAL, (.4, .25, .1), 9, caps=False)
    for i in range(4):
        a = i * 1.57
        q = (math.cos(a) * .35, .55 + .12 * (i % 2), math.sin(a) * .35)
        p.tube([(0, .1, 0), q], .012, GRASS, (.6, .74, .4), 3)
        p.lathe([(.015, 0), (.05, .08), (.14, .15)], CLOTH, (.45, .72, .9), 6, q, caps=False, kind=FIRE)
    upright(p, HERB, 5, .5, (.42, .62, .58), .1, .5)

    p = Plant("crystals", 50)
    for x, z, h, r, tx, tz in ((0, 0, 1.6, .26, 0, .05), (.42, .1, 1.05, .19, .3, .05), (-.42, .08, 1.0, .2, -.3, .1), (.15, .42, .7, .15, .1, .35), (-.2, -.38, .85, .17, -.15, -.3), (.62, -.25, .5, .12, .5, -.2), (-.68, .3, .45, .11, -.5, .25)):
        with p.at(x, 0, z, pitch=math.degrees(tz), roll=-math.degrees(tx)):
            p.lathe([(r * .8, -.1), (r, h * .72), (0, h)], METAL, (.34, .52, .86), 6, smooth=False, caps=False, kind=FIRE)
    for i in range(9):
        a = i * .7
        p.rock((math.cos(a) * .85, .02, math.sin(a) * .85), (.36, .28, .34), ROCK, BARE, 7, 4, .22, grime=.6)

    p = Plant("coral", 51)
    for i in range(7):
        a = i * .9
        d = V((math.cos(a), 0, math.sin(a)))
        col = [(.85, .36, .28), (.9, .48, .36), (.72, .36, .5)][i % 3]
        b = d * p.R.uniform(.1, .5)
        h = p.R.uniform(.7, 1.25)
        p.tube([b, b + d * .1 + V((0, h * .5, 0)), b + d * .3 + V((0, h, 0))], [.09, .07, .03], CLOTH, col, 6)
        for s in (-1, 1):
            e = V((-d.z, 0, d.x)) * s
            p.tube([b + V((0, h * .35, 0)), b + e * .22 + V((0, h * .6, 0)), b + e * .3 + V((0, h * .85, 0))], [.06, .045, .02], CLOTH, col, 5)
    for i in range(8):
        a = i * .8 + .3
        p.rock((math.cos(a) * .75, .05, math.sin(a) * .75), (.2, .16, .2), CLOTH, [(.3, .62, .6), (.55, .4, .7), (.85, .5, .4)][i % 3], 8, 5, .1)

    p = Plant("fallen_leaves", 52)  # one drifting leaf for the wind particles
    p.card((0, 0, 0), (.07, 0, 0), (0, .0, .07), MAPLE, (.9, .5, .16), [(0, 1, 0)] * 4, 1, 0, 0)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for make in (oak, maple, birch, pine, willow, bell_tree, undergrowth, formations):
        make()
    mats = [bpy.data.materials.new(n) for n in ("bellhaven_painted", "bellhaven_foliage")]
    for p in plants:
        p.build(mats)
    bpy.ops.export_scene.gltf(filepath=OUT, export_vertex_color="ACTIVE", export_animations=False, export_normals=True, export_tangents=False)
    for p in plants:
        print(f"  {p.name}: {p.triangles()} triangles")
    print(f"wrote {OUT}: {len(plants)} pieces, {os.path.getsize(OUT) / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
