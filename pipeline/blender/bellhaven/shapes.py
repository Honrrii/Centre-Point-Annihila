"""Mesh building blocks for the ENV-004 village kit.

Everything is authored in Godot's axes (metres, Y up, fronts face +Z) and every
corner carries what world/bellhaven/env004/painted.gdshader reads:

    UV      surface position in texture tiles
    UV2.x   layer in the surface array (pipeline/textures/paint_surfaces.py)
    UV2.y   behaviour: 0 plain, 1 lit window, 2 fire, 3 swings in the wind
    COLOR   rgb tint (0.8 is neutral), a = how grimy and mossy it gets

so a whole building is one mesh with one material: one draw call.
"""
import math
import random

import bpy
from mathutils import Matrix, Vector as V

STONE, PLASTER, TIMBER, SHINGLE, BOARDS, THATCH, METAL, GLASS, WEAVE, CLOTH, ROCK, BARK, GRASS, SOIL, COBBLE, LITTER, \
    ASHLAR, FLAG, GOLD, GLAZED, CLAY, CARVED, FURROW, BRICK = range(24)
TILE = {STONE: 2.6, PLASTER: 3.0, TIMBER: 1.5, SHINGLE: 2.6, BOARDS: 1.7, THATCH: 2.4, METAL: 1.0, GLASS: .9, WEAVE: .9,
        CLOTH: 1.4, ROCK: 3.6, BARK: 1.5, GRASS: 3.0, SOIL: 3.0, COBBLE: 2.6, LITTER: 3.0,
        ASHLAR: 3.2, FLAG: 3.4, GOLD: 2.2, GLAZED: 2.6, CLAY: 2.6, CARVED: 2.4, FURROW: 3.0, BRICK: 1.9}
LIT, FIRE, SWING = 1, 2, 3

# Tints from the reference sheets. 0.8 grey leaves the painted colour alone.
PLAIN = (.8, .8, .8)
TEAL, OCHRE, CREAM = (.30, .50, .52), (.80, .60, .24), (.82, .76, .64)
WHITEWASH, RED = (.86, .84, .78), (.62, .16, .12)
BRONZE, IRON, COPPER = (.72, .46, .16), (.17, .17, .19), (.62, .34, .18)
OLD_OAK, DARK_OAK, PALE_OAK = (.66, .62, .58), (.46, .42, .40), (.92, .88, .82)
SLATE = (.62, .74, .84)
PLANK = (.62, .44, .29)  # bare wood on the BOARDS layer, whose paint is pale


class Part:
    """One exported mesh. Faces go in through face(); at() moves the pen."""

    def __init__(self, name, seed=1):
        self.name, self.R = name, random.Random(seed)
        self.v, self.faces = [], []
        self.stack = [Matrix.Identity(4)]

    # --- pen position
    def at(self, x=0, y=0, z=0, yaw=0, pitch=0, roll=0, scale=1):
        m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(yaw), 4, "Y") \
            @ Matrix.Rotation(math.radians(pitch), 4, "X") @ Matrix.Rotation(math.radians(roll), 4, "Z") @ Matrix.Scale(scale, 4)
        part = self

        class Pen:
            def __enter__(self):
                part.stack.append(part.stack[-1] @ m)

            def __exit__(self, *a):
                part.stack.pop()
        return Pen()

    # --- the one place geometry enters
    def face(self, pts, uvs, layer, tint=PLAIN, out=None, kind=0, grime=0.0, smooth=False):
        """pts in pen space; out is a direction the face must look towards."""
        pts = [V(p) for p in pts]
        g = list(grime) if isinstance(grime, (list, tuple)) else [grime] * len(pts)
        if out is not None:
            n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
            if len(pts) > 3 and n.length < 1e-9:
                n = (pts[2] - pts[0]).cross(pts[3] - pts[0])
            if n.dot(V(out)) < 0:
                pts, uvs, g = pts[::-1], list(uvs)[::-1], g[::-1]
        m = self.stack[-1]
        k = len(self.v)
        self.v.extend(m @ p for p in pts)
        self.faces.append((tuple(range(k, k + len(pts))), list(uvs), layer, tint, kind, g, smooth))

    def flat(self, pts, layer, tint=PLAIN, out=(0, 1, 0), u=None, **kw):
        """A polygon mapped in metres. u is the direction texture U runs."""
        n = V(out).normalized()
        if u is None:
            u = V((0, 1, 0)).cross(n)
            u = u if u.length > .2 else V((1, 0, 0))
        u = (V(u) - n * V(u).dot(n)).normalized()
        w = u.cross(n)
        w = w if w.y <= 0 else -w
        t, ou, ov = TILE[layer], self.R.random(), self.R.random()
        if layer in (STONE, PLASTER, BOARDS, SHINGLE, THATCH):
            ou = ov = 0  # neighbouring panels line up
        self.face(pts, [(V(p).dot(u) / t + ou, V(p).dot(w) / t + ov) for p in pts], layer, tint, out, **kw)

    def vary(self, tint, amount=.1):
        k = 1 + self.R.uniform(-amount, amount)
        return tuple(min(1, c * k) for c in tint)

    # --- solids
    def box(self, c, s, layer, tint=PLAIN, along=None, taper=0, jitter=0, vary=.1, skip="", **kw):
        """Box at centre c, size s. U runs along the longest side, like sawn wood."""
        hx, hy, hz = s[0] / 2, s[1] / 2, s[2] / 2
        t = self.vary(tint, vary)
        top = 1 - taper
        J = lambda: self.R.uniform(-jitter, jitter)
        p = {}
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    k = top if sy > 0 else 1
                    p[sx, sy, sz] = V((c[0] + sx * hx * k + J(), c[1] + sy * hy + J(), c[2] + sz * hz * k + J()))
        axis = along if along is not None else max(range(3), key=lambda i: s[i])
        u = [V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))][axis]
        sides = {"r": ((1, 0, 0), [(1, -1, -1), (1, -1, 1), (1, 1, 1), (1, 1, -1)]), "l": ((-1, 0, 0), [(-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)]),
                 "t": ((0, 1, 0), [(-1, 1, -1), (1, 1, -1), (1, 1, 1), (-1, 1, 1)]), "b": ((0, -1, 0), [(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)]),
                 "f": ((0, 0, 1), [(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]), "k": ((0, 0, -1), [(-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1)])}
        ou, ov = self.R.random(), self.R.random()
        for key, (n, corners) in sides.items():
            if key in skip:
                continue
            n = V(n)
            uu = u if abs(u.dot(n)) < .5 else (V((1, 0, 0)) if abs(n.x) < .5 else V((0, 0, 1)))
            w = uu.cross(n)
            pts = [p[q] for q in corners]
            self.face(pts, [(q.dot(uu) / TILE[layer] + ou, q.dot(w) / TILE[layer] + ov) for q in pts], layer, t, n, **kw)

    def beam(self, a, b, w=.16, d=None, tint=OLD_OAK, layer=TIMBER, up=(0, 1, 0), **kw):
        """A squared timber from a to b."""
        a, b = V(a), V(b)
        d = d or w
        z = b - a
        L = z.length
        z.normalize()
        x = V(up).cross(z)
        x = x.normalized() if x.length > .05 else V((1, 0, 0)).cross(z).normalized() if abs(z.x) < .9 else V((0, 0, 1)).cross(z).normalized()
        y = z.cross(x)
        m = Matrix((x, y, z)).transposed().to_4x4()
        m.translation = (a + b) / 2
        self.stack.append(self.stack[-1] @ m)
        self.box((0, 0, 0), (w, d, L), layer, tint, along=2, **kw)
        self.stack.pop()

    def lathe(self, profile, layer, tint=PLAIN, seg=10, c=(0, 0, 0), smooth=True, caps=True, vary=.06, **kw):
        """profile: [(radius, height)] from bottom to top."""
        c, t = V(c), self.vary(tint, vary)
        ring = lambda r, y: [c + V((r * math.cos(i * math.tau / seg), y, r * math.sin(i * math.tau / seg))) for i in range(seg)]
        run, T = 0, TILE[layer]
        for (r0, y0), (r1, y1) in zip(profile, profile[1:]):
            A, B = ring(r0, y0), ring(r1, y1)
            L = math.hypot(r1 - r0, y1 - y0)
            per = max(r0, r1) * math.tau / seg
            for i in range(seg):
                j = (i + 1) % seg
                a = (i + .5) * math.tau / seg
                slope = (r0 - r1)
                out = V((math.cos(a) * (y1 - y0), slope, math.sin(a) * (y1 - y0))) if abs(y1 - y0) > 1e-6 else V((0, 1 if r1 < r0 else -1, 0))
                pts = [A[i], A[j], B[j], B[i]]
                uv = [(i * per / T, -run / T), ((i + 1) * per / T, -run / T), ((i + 1) * per / T, -(run + L) / T), (i * per / T, -(run + L) / T)]
                if layer == TIMBER:
                    uv = [(q[1], q[0]) for q in uv]
                if r0 < 1e-4:
                    pts, uv = pts[1:], uv[1:]
                elif r1 < 1e-4:
                    pts, uv = pts[:3], uv[:3]
                self.face(pts, uv, layer, t, out, smooth=smooth, **kw)
            run += L
        if caps:
            for (r, y), d in ((profile[0], -1), (profile[-1], 1)):
                if r > 1e-3:
                    self.flat(ring(r, y), layer, t, (0, d, 0), **kw)

    def tube(self, pts, r, layer=WEAVE, tint=PLAIN, seg=5, grain=False, **kw):
        """Rope or branch along points. grain turns the texture to run along it."""
        pts = [V(p) for p in pts]
        rs = r if isinstance(r, (list, tuple)) else [r] * len(pts)
        rings, run = [], [0]
        side = None
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            if side is None:
                side = d.cross(V((0, 1, 0)))
                side = side.normalized() if side.length > .1 else V((1, 0, 0))
            side = (side - d * side.dot(d)).normalized()
            up = d.cross(side)
            rings.append([p + (side * math.cos(k * math.tau / seg) + up * math.sin(k * math.tau / seg)) * rs[i] for k in range(seg)])
            if i:
                run.append(run[-1] + (p - pts[i - 1]).length)
        T = TILE[layer]
        for i in range(len(pts) - 1):
            for k in range(seg):
                j = (k + 1) % seg
                q = [rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]]
                mid = sum(q, V()) / 4 - (pts[i] + pts[i + 1]) / 2
                c = math.tau * max(rs) / T
                uv = [(k / seg * c, run[i] / T), ((k + 1) / seg * c, run[i] / T), ((k + 1) / seg * c, run[i + 1] / T), (k / seg * c, run[i + 1] / T)]
                self.face(q, [b[::-1] for b in uv] if grain else uv, layer, tint, mid, smooth=True, **kw)

    def rock(self, c, s, layer=ROCK, tint=PLAIN, seg=7, rings=4, rough=.18, flat_bottom=True, smooth=False, **kw):
        c = V(c)
        t = self.vary(tint, .08)
        grid = []
        for i in range(rings + 1):
            th = math.pi * i / rings
            row = []
            for k in range(seg):
                a = (k + .5 * (i % 2)) * math.tau / seg
                r = 1 + self.R.uniform(-rough, rough)
                y = math.cos(th) * r
                if flat_bottom and y < -.35:
                    y = -.35
                row.append(c + V((math.sin(th) * math.cos(a) * r * s[0], y * s[1], math.sin(th) * math.sin(a) * r * s[2])))
            grid.append(row)
        for i in range(rings):
            for k in range(seg):
                j = (k + 1) % seg
                off = i % 2
                quads = [[grid[i][k], grid[i][j], grid[i + 1][j if off else k]], [grid[i][j if not off else k], grid[i + 1][j], grid[i + 1][k]]]
                for tri in quads:
                    n = (tri[1] - tri[0]).cross(tri[2] - tri[0])
                    if n.length < 1e-6:
                        continue
                    self.flat(tri, layer, t, sum(tri, V()) / 3 - c, smooth=smooth, **kw)

    def cut(self, x0, x1, y0, y1, z0, z1):
        """Takes everything inside a box in pen space out of what is drawn so far,
        so a wall painted whole can be given a doorway."""
        back = self.stack[-1].inverted()
        planes = [(i, s, v) for i, a, b in ((0, x0, x1), (1, y0, y1), (2, z0, z1)) for s, v in ((1, a), (-1, b))]
        lo, hi = (x0, y0, z0), (x1, y1, z1)
        faces, self.faces = self.faces, []
        for face in faces:
            ids, uvs, layer, tint, kind, g, smooth = face
            q = [back @ self.v[i] for i in ids]
            if any(max(p[i] for p in q) <= lo[i] + 1e-5 or min(p[i] for p in q) >= hi[i] - 1e-5 for i in range(3)):
                self.faces.append(face)
                continue
            left = [(p, V(uv), a) for p, uv, a in zip(q, uvs, g)]
            for i, s, v in planes:  # what lies past each side stays, the rest goes on to the next
                past, within = [], []
                for a, b in zip(left, left[1:] + left[:1]):
                    da, db = s * (a[0][i] - v), s * (b[0][i] - v)
                    (within if da >= 0 else past).append(a)
                    if da * db < 0:
                        t = da / (da - db)
                        m = tuple(j + (k - j) * t for j, k in zip(a, b))
                        within.append(m)
                        past.append(m)
                if len(past) > 2:
                    k = len(self.v)
                    self.v.extend(self.stack[-1] @ p[0] for p in past)
                    self.faces.append((tuple(range(k, k + len(past))), [tuple(p[1]) for p in past], layer, tint, kind, [p[2] for p in past], smooth))
                left = within
                if len(left) < 3:
                    break

    # --- finish
    def triangles(self):
        return sum(len(f[0]) - 2 for f in self.faces)

    def build(self, mat):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata([(p.x, -p.z, p.y) for p in self.v], [], [f[0] for f in self.faces])
        uv = mesh.uv_layers.new(name="UVMap")
        uv2 = mesh.uv_layers.new(name="Layer")
        col = mesh.color_attributes.new(name="Tint", type="FLOAT_COLOR", domain="CORNER")
        mesh.color_attributes.active_color = col
        li = 0
        for poly, (ids, uvs, layer, tint, kind, g, smooth) in zip(mesh.polygons, self.faces):
            poly.use_smooth = smooth
            for j in range(len(ids)):
                uv.data[li].uv = (uvs[j][0], 1 - uvs[j][1])
                uv2.data[li].uv = (layer, 1 - kind)
                # Tints are picked by eye against .8 grey; the shader multiplies in linear light.
                col.data[li].color = (*[.8 * (c / .8) ** 2.2 for c in tint], g[j])
                li += 1
        mesh.materials.append(mat)
        if any(f[6] for f in self.faces):
            import bmesh
            bm = bmesh.new()
            bm.from_mesh(mesh)
            smooth_v = {v for f in bm.faces if f.smooth for v in f.verts}
            bmesh.ops.remove_doubles(bm, verts=list(smooth_v), dist=.0005)
            bm.to_mesh(mesh)
            bm.free()
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        return obj
