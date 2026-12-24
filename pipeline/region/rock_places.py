"""Where the modelled rock pieces stand (rock_kit.py), and why there.

Cliff pieces go where the land itself breaks: their toe on the lower ground, their
back inside the hill, in runs along one contour so that they read as one bed of
stone. Spires stand where a spur ends, stacks and an arch off the headlands, slabs
where a hilltop is worn bare, stones where waves or a river leave them.

Used by dress_land.py: `Rocks(at, clear, ...)`, then `rows` (kind -> n x 12, one
transform each) and `taken` (what plants must keep out of).
"""
import json
import math
import os

import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SIZE = json.load(open(os.path.join(ROOT, "game", "assets", "bellhaven", "region", "rocks", "rocks.json")))
# kind: (height shown at size 1, metres its toe stands in front of its middle)
CLIFFS = {"ledge_b": (3.0, 2.6), "ledge_a": (5.4, 2.6), "overhang_a": (6.8, 3.0), "ledge_c": (7.6, 2.4), "buttress_b": (10.6, 2.2), "buttress_a": (14.2, 3.0)}


class Rocks:
    def __init__(self, work, corner, at, clear, keep_off, seed=61):
        """keep_off: circles (x, z, radius) where creatures live or camps stand."""
        self.at, self.clear, self.off = at, clear, np.array(keep_off, float).reshape(-1, 3)
        self.R = np.random.default_rng(seed)
        self.corner = corner
        self.rows, self.taken, self.spots = {}, [], []
        head = json.load(open(os.path.join(work, "rocks.json")))
        blob = open(os.path.join(work, "rocks.bin"), "rb").read()
        self.points = {k: np.frombuffer(blob, "<f4", h["points"] * 3, h["at"]).reshape(-1, 3) for k, h in head.items()}

    def slopes(self, h, wide):
        """Which way the land falls, seen over `wide` metres."""
        gz, gx = np.gradient(gaussian_filter(h, wide))
        self.gx, self.gz = gx, gz

    def fall(self, x, z):
        q = [[z - self.corner[1]], [x - self.corner[0]]]
        return float(map_coordinates(self.gx, q, order=1, mode="nearest")[0]), float(map_coordinates(self.gz, q, order=1, mode="nearest")[0])

    def outline(self, kind, x, z, yaw, size):
        s, c = SIZE[kind]["size"], SIZE[kind]["centre"]
        u, v = np.meshgrid(np.linspace(-.5, .5, 5), np.linspace(-.5, .5, 5))
        u, v = (u.ravel() * s[0] + c[0]) * size, (v.ravel() * s[2] + c[2]) * size
        return x + u * math.cos(yaw) + v * math.sin(yaw), z - u * math.sin(yaw) + v * math.cos(yaw)

    def fits(self, kind, x, z, yaw, size, road=3.2, wet=False):
        """Room for all of it: off roads, buildings, water, dens and the village."""
        px, pz = self.outline(kind, x, z, yaw, size)
        if len(self.off) and (np.hypot(self.off[:, 0] - x, self.off[:, 1] - z) < self.off[:, 2] + SIZE[kind]["size"][0] * size * .5).any():
            return False
        if not wet and (self.at("fresh_d", px, pz).min() < .8 or self.at("inland", px, pz).min() < -.5):
            return False
        return bool(self.at("road", px, pz).min() > road and self.at("core_d", px, pz).min() > 3 and self.at("open_", px, pz).min() > 3 and self.at("city", px, pz).max() < 0
                    and self.at("field_m", px, pz).max() < .05 and self.clear(px, pz, .6).all())

    def apart(self, x, z, least):
        return all(math.hypot(x - a, z - b) > max(least, c) for a, b, c in self.spots)

    def seated(self, kind, m, x, y, z):
        """The height, y or lower, at which nothing under the piece hangs."""
        foot = self.points[kind]
        foot = foot[foot[:, 1] < foot[:, 1].min() + .6] @ m.T
        return min(y, float((self.at("h", x + foot[:, 0], z + foot[:, 2]) - foot[:, 1]).min()) + .05)

    def put(self, kind, x, y, z, yaw, size, mirror=False, lean=0.0, room=0.0, claim=True):
        c, s = math.cos(yaw), math.sin(yaw)
        turn = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
        k, w = math.cos(lean), math.sin(lean)
        m = turn @ np.array([[1, 0, 0], [0, k, -w], [0, w, k]]) * size
        if mirror:  # turned half round, not flipped: a flipped mesh shows its inside
            m = m @ np.diag([-1.0, 1.0, -1.0])
        y = self.seated(kind, m, x, y, z)
        self.rows.setdefault(kind, []).append(np.concatenate([m, [[x], [y], [z]]], 1).reshape(-1))
        self.spots.append((x, z, room))
        if claim:
            d, o = SIZE[kind]["size"], SIZE[kind]["centre"]
            ox, oz = (o[0] * (-1 if mirror else 1)) * size, (o[2] * (-1 if mirror else 1)) * size
            self.taken.append((x + ox * c + oz * s, z - ox * s + oz * c, d[0] * size * .44, d[2] * size * .42, yaw))

    # --- Cliffs ---------------------------------------------------------------------------

    def cliff_at(self, x, z, prefer=None):
        """The piece, its size, height and turn that suit the break in the land here."""
        gx, gz = self.fall(x, z)
        steep = math.hypot(gx, gz)
        if steep < .5:
            return None
        yaw = math.atan2(-gx, -gz)
        d = np.array([-gx, -gz]) / steep
        reach = np.arange(-9, 10.0)
        line = self.at("h", x + d[0] * reach, z + d[1] * reach)
        rise = float(line[:5].mean() - line[-5:].mean())  # over eighteen metres
        best = None
        for kind, (tall, toe) in CLIFFS.items():
            if prefer and kind not in prefer:
                continue
            size = float(np.clip(rise * .74 / tall, .62, 1.5))
            miss = abs(math.log(rise * .74 / (tall * size))) + self.R.random() * .5 + (.35 if kind == "overhang_a" else 0)
            if best is None or miss < best[0]:
                best = (miss, kind, size, toe)
        if best is None or best[0] > .9:
            return None
        _, kind, size, toe = best
        size *= self.R.uniform(.92, 1.1)
        foot = self.at("h", x + d[0] * toe * size + np.array([-3, 0, 3]) * d[1] * size, z + d[1] * toe * size - np.array([-3, 0, 3]) * d[0] * size)
        return kind, size, float(foot.min()) + .1 * CLIFFS[kind][0] * size, yaw, rise

    def cliffs(self, x, z, most=6, least_rise=3.6):
        """Runs of rock along the contour, from each seed that finds a break."""
        placed = 0
        for sx, sz in zip(x, z):
            if not self.apart(sx, sz, 13):
                continue
            first = self.cliff_at(sx, sz)
            if not first or first[4] < least_rise:
                continue
            length = int(self.R.integers(1, most + 1))
            for way in (1, -1):
                px, pz = sx, sz
                for i in range(length if way > 0 else length // 2):
                    got = first if i == 0 and way > 0 else self.cliff_at(px, pz)
                    if not got or got[4] < least_rise * .75:
                        break
                    kind, size, y, yaw, _ = got
                    wide = SIZE[kind]["size"][0] * size
                    if (i or way > 0) and self.fits(kind, px, pz, yaw, size):
                        self.put(kind, px, y, pz, yaw + self.R.uniform(-.12, .12), size, room=wide * .42)
                        placed += 1
                    # on along the contour, a little up or down it as the bed runs out
                    step = wide * self.R.uniform(.62, .8) * way
                    px, pz = px + math.cos(yaw) * step, pz - math.sin(yaw) * step
        return placed

    # --- What stands alone ------------------------------------------------------------------

    def lone(self, kind, x, z, size, yaw=None, sink=.12, wet=False, road=3.2, space=4.0, must=False):
        """One piece upright, its foot on the lowest ground under it."""
        yaw = self.R.uniform(0, math.tau) if yaw is None else yaw
        if not must and not (self.apart(x, z, space) and self.fits(kind, x, z, yaw, size, road, wet)):
            return False
        p = self.points[kind]
        p = p[abs(p[:, 1]) < .5][::3] * size
        h = self.at("h", x + p[:, 0] * math.cos(yaw) + p[:, 2] * math.sin(yaw), z - p[:, 0] * math.sin(yaw) + p[:, 2] * math.cos(yaw))
        buried = -float(self.points[kind][:, 1].min()) * size
        y = float(np.percentile(h, 8)) - sink * size
        if h.max() - h.min() > buried + 2.5 * size and not must:
            return False
        self.put(kind, x, y, z, yaw, size, room=SIZE[kind]["size"][0] * size * .4)
        return True

    def lying(self, kind, x, z, size, sink=.1, wet=False, road=1.4, space=2.0):
        """One low piece that lies as its ground does."""
        yaw = self.R.uniform(0, math.tau)
        if not (self.apart(x, z, space) and self.fits(kind, x, z, yaw, size, road, wet)):
            return False
        r = max(SIZE[kind]["size"][0], SIZE[kind]["size"][2]) * size * .4
        t = np.arange(8) * math.pi / 4
        gx = float((self.at("h", x + np.cos(t) * r, z + np.sin(t) * r) * np.cos(t)).sum() / 4 / r)
        gz = float((self.at("h", x + np.cos(t) * r, z + np.sin(t) * r) * np.sin(t)).sum() / 4 / r)
        up = np.array([-gx * .85, 1, -gz * .85])
        up /= np.linalg.norm(up)
        a = np.array([math.cos(yaw), 0, -math.sin(yaw)])
        a -= up * a.dot(up)
        a /= np.linalg.norm(a)
        m = np.stack([a, up, np.cross(a, up)], 1) * size
        y = self.seated(kind, m, x, float(self.at("h", x, z)) - sink * size, z)
        self.rows.setdefault(kind, []).append(np.concatenate([m, [[x], [y], [z]]], 1).reshape(-1))
        self.spots.append((x, z, r))
        d = SIZE[kind]["size"]
        self.taken.append((x, z, d[0] * size * .42, d[2] * size * .42, yaw))
        return True
