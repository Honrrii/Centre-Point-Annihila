"""Shapes, dresses and writes one land across the sea.

A land's own file (aster_quay.py, sylvaris.py, varkhul.py) says what is where;
everything that is the same for every land is here: noise, coasts, level plots,
paths that never climb too steeply, rivers with their falls, planting, seating,
and the files tools/bake_land.gd packs for the game.

Axes as in the game: metres, x east, z south, y up. The sea stands at SEA.
Grids are one metre, indexed [z, x].
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, gaussian_filter1d, label, map_coordinates
from scipy.spatial import cKDTree
from skimage.draw import polygon as fill

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "pipeline", "region"))
import footing  # noqa: E402
import waterways  # noqa: E402

SEA = -.45
WORK = os.environ.get("LANDS_WORK", "/tmp/lands")
STEEPEST = 1.0    # rise per metre a traveler can still climb
FAR_STEP, FAR_SIDE = 32, 128


def smooth(a, b, x):
    t = np.clip((np.asarray(x, np.float32) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


class Ground:
    def __init__(self, land, x0, z0, x1, z1, seed):
        self.land, self.seed = land, seed
        self.x0, self.z0, self.x1, self.z1 = x0, z0, x1, z1
        assert (x1 - x0) % 64 == 0 and (z1 - z0) % 64 == 0
        self.work = os.path.join(WORK, land)
        os.makedirs(self.work, exist_ok=True)
        self.H, self.W = z1 - z0 + 1, x1 - x0 + 1
        z, x = np.mgrid[z0:z1 + 1, x0:x1 + 1].astype(np.float32)
        self.X, self.Z = x, z
        self.h = np.zeros_like(x)
        o = np.zeros_like(x)
        self.cobble, self.soil, self.litter, self.pebble, self.flag = (o.copy() for _ in range(5))
        self.forest = o.copy()
        self.road_d, self.build_d, self.fresh_d = o + 99, o + 99, o + 99
        self.level_w = o - 90
        self.rivers, self.paths = {}, {}
        self.buildings, self.props, self.boats = [], [], []
        self.taken = []
        self.decks = []  # bridges: (x, z, yaw, half width, half length), so that both banks count as reached
        self.flora = {}
        self.plan = {"water": SEA}
        self.kit = {}
        self.meshes = None
        self.dropped = {}

    # --- noise ---------------------------------------------------------------------------

    def noise(self, wide, octaves=4, seed=0, ridged=False, gain=.5, at=None):
        """-1 to 1, features `wide` metres across."""
        x, z = at if at else (self.X, self.Z)
        out, amp, tot = np.zeros_like(x), 1., 0.
        for o in range(octaves):
            f = 2 ** o / wide
            n = int(8000 * f) + 8
            g = np.random.default_rng(self.seed * 1000 + seed * 10 + o).uniform(-1, 1, (n, n)).astype(np.float32)
            v = map_coordinates(g, [(z + 4000) * f + 1, (x + 4000) * f + 1], order=3, mode="wrap", prefilter=False) * 1.7
            out += (1 - 2 * np.abs(v) if ridged else v) * amp
            tot += amp
            amp *= gain
        return np.clip(out / tot * 1.3, -1, 1)

    # --- shapes --------------------------------------------------------------------------

    def inside(self, points, rough=0., wide=40, seed=1):
        """Metres inside a closed outline (negative outside), its edge broken up by `rough`."""
        p = self.curve(points, True)
        pad = 260
        m = np.zeros((self.H + 2 * pad, self.W + 2 * pad), bool)
        rr, cc = fill(p[:, 1] - self.z0 + pad, p[:, 0] - self.x0 + pad, m.shape)
        m[rr, cc] = True
        d = distance_transform_edt(m) - distance_transform_edt(~m)
        d = d[pad:-pad, pad:-pad].astype(np.float32)
        return d + (self.noise(wide, 4, seed, gain=.55) * rough if rough else 0)

    @staticmethod
    def curve(points, closed=False, step=2.0):
        """A smooth line through points, a point every `step` metres."""
        from scipy.interpolate import splev, splprep
        p = np.array(points, float)
        if closed:
            p = np.vstack([p, p[:1]])
        k = min(3, len(p) - 1)
        tck, _ = splprep(p.T, s=0, per=closed, k=k)
        fine = np.array(splev(np.linspace(0, 1, 60 * len(p)), tck)).T
        return waterways.along(fine, step)

    def disc(self, x, z, r):
        return np.hypot(self.X - x, self.Z - z) - r

    def rect(self, x, z, hw, hd, yaw=0.):
        """Metres outside a turned rectangle (negative inside)."""
        a = math.radians(yaw)
        dx, dz = self.X - x, self.Z - z
        u, v = dx * math.cos(a) - dz * math.sin(a), dx * math.sin(a) + dz * math.cos(a)
        qx, qz = np.abs(u) - hw, np.abs(v) - hd
        return np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0)

    def level(self, d, y, soft=6., cover=None):
        """Brings the ground inside d < 0 to y, easing out over `soft` metres."""
        k = 1 - smooth(0, soft, d)
        self.h = lerp(self.h, y, k)
        if cover:
            m = getattr(self, cover)
            setattr(self, cover, np.maximum(m, 1 - smooth(-.6, .8, d)))
        return k

    def hill(self, x, z, r, y, power=1.):
        """Adds a rounded rise."""
        self.h += y * np.clip(1 - (np.hypot(self.X - x, self.Z - z) / r) ** 2, 0, 1) ** (1 + power)

    def at(self, x, z, grid=None):
        """The ground as the game draws it: two triangles to a square metre."""
        g = self.h if grid is None else grid
        x, z = np.asarray(x, float), np.asarray(z, float)
        u, v = np.clip(x - self.x0, 0, self.W - 1.001), np.clip(z - self.z0, 0, self.H - 1.001)
        i, j = u.astype(int), v.astype(int)
        u, v = u - i, v - j
        a, b, c, d = g[j, i], g[j, i + 1], g[j + 1, i], g[j + 1, i + 1]
        return np.where(u + v < 1, a + (b - a) * u + (c - a) * v, d + (c - d) * (1 - u) + (b - d) * (1 - v))

    # --- paths ----------------------------------------------------------------------------

    def path(self, name, points, wide=2.4, cover="soil", grade=.34, ends=None, soft=4., rough=.35, sink=0.):
        """A way on foot. The ground is cut and filled until it is never steeper than
        `grade`; a point may give its own height as a third number."""
        p = self.curve([q[:2] for q in points], step=1.0)
        n = len(p)
        y = gaussian_filter1d(self.at(p[:, 0], p[:, 1]), 5, mode="nearest")
        fixed = {}
        for q in points:
            if len(q) > 2 and q[2] is not None:
                fixed[int(np.hypot(p[:, 0] - q[0], p[:, 1] - q[1]).argmin())] = q[2]
        for i in (0, n - 1):
            fixed.setdefault(i, float(self.at(*p[i])))
        idx = sorted(fixed)
        base = np.interp(np.arange(n), idx, [fixed[i] for i in idx])
        near = np.interp(np.arange(n), idx, [y[i] for i in idx])
        y = base + (y - near)
        lo, hi = np.full(n, -1e9), np.full(n, 1e9)
        for i in idx:  # as steep as it may be from every fixed point
            r = np.abs(np.arange(n) - i) * grade
            lo, hi = np.maximum(lo, fixed[i] - r), np.minimum(hi, fixed[i] + r)
        steep = [(name, idx[k], round(abs(fixed[idx[k + 1]] - fixed[idx[k]]) / max(idx[k + 1] - idx[k], 1), 2)) for k in range(len(idx) - 1)
                 if abs(fixed[idx[k + 1]] - fixed[idx[k]]) > grade * (idx[k + 1] - idx[k])]
        if steep:
            print("  too steep for its grade:", steep)
        y = np.clip(y, np.minimum(lo, hi), np.maximum(lo, hi))
        for _ in range(400):
            d = np.diff(y)
            over = np.clip(d, -grade, grade) - d
            if np.abs(over).max() < .01:
                break
            y[1:] += over * .5
            y[:-1] -= over * .5
            for i in idx:
                y[i] = fixed[i]
        y = gaussian_filter1d(y, 1.5, mode="nearest")
        d, k = self._near(p, wide / 2 + soft + 3)
        d = d + self.noise(5, 2, 77) * rough
        t = 1 - smooth(wide / 2, wide / 2 + soft, d)
        self.h = np.where(k >= 0, lerp(self.h, y[np.maximum(k, 0)] - sink, t), self.h)
        m = getattr(self, cover)
        setattr(self, cover, np.maximum(m, (1 - smooth(wide / 2 - .5, wide / 2 + .7, d)) * (.92 if cover == "soil" else 1)))
        self.road_d = np.minimum(self.road_d, np.maximum(d - wide / 2, -1))
        self.paths[name] = {"line": p, "wide": wide}

    def _near(self, p, reach):
        """Distance to a line of points and the nearest one's number, or -1 out of reach."""
        lo, hi = p.min(0) - reach, p.max(0) + reach
        i0, i1 = max(int(lo[0] - self.x0), 0), min(int(hi[0] - self.x0) + 2, self.W)
        j0, j1 = max(int(lo[1] - self.z0), 0), min(int(hi[1] - self.z0) + 2, self.H)
        d, k = np.full((self.H, self.W), 999., np.float32), np.full((self.H, self.W), -1)
        if i1 <= i0 or j1 <= j0:
            return d, k
        pts = np.stack([self.X[j0:j1, i0:i1], self.Z[j0:j1, i0:i1]], -1).reshape(-1, 2)
        a, b = cKDTree(p).query(pts, distance_upper_bound=reach)
        far = ~np.isfinite(a)
        a[far], b[far] = 999, -1
        d[j0:j1, i0:i1], k[j0:j1, i0:i1] = a.reshape(j1 - j0, i1 - i0), b.reshape(j1 - j0, i1 - i0)
        return d, k

    # --- rivers ----------------------------------------------------------------------------

    def river(self, name, points, half, top=None, end=SEA, seed=1, tallest=11., deep=1.1, gorge=1.4, follow=True, falls=None):
        """Fresh water from the first point to the last: its bed is cut, and what the
        game draws (RegionWater) comes from the same numbers. `falls` fixes them as
        (metres along, drop); otherwise the lie of the land decides."""
        if follow:
            p = waterways.way(self.h, self.x0, self.z0, [q[:2] for q in points], floor=SEA)
        else:
            p = self.curve([q[:2] for q in points], step=1.0)
        g = self.at(p[:, 0], p[:, 1])
        top = float(g[0]) if top is None else top
        if falls is None:
            y, drops = waterways.steps(g, top, end, seed, tallest=tallest)
        else:
            y = np.full(len(p), float(top))
            for i, d in falls:
                y[i:] -= d
            left = y[-1] - end
            y -= np.linspace(0, left, len(p))
            y = np.maximum(np.minimum.accumulate(y), end)
            drops = [(int(i), float(d)) for i, d in falls]
        d, k = self._near(p, half + 46)
        far = k < 0
        lvl = y[np.maximum(k, 0)]
        rough = self.noise(9, 3, 31) * 1.1
        e = d + rough * .5
        wide = np.full(len(p), float(half))
        for i, drop in drops:  # a pool at the foot of every fall
            r = np.arange(len(p)) - i
            wide += np.where((r > 0) & (r < 14 + drop), np.sin(np.clip(r / (14 + drop), 0, 1) * math.pi) * min(1.2 + drop * .11, half * 1.1), 0)
        w = wide[np.maximum(k, 0)]
        bed = lvl - deep * np.sqrt(np.clip(1 - (d / np.maximum(w, .1)) ** 2, 0, 1)) - .1
        bank = lvl + .3 + np.maximum(e - w, 0) * .22
        cut = lvl + .35 + np.maximum(e - w - 1, 0) * gorge
        h = np.where(e > w, np.minimum(self.h, np.maximum(cut, bank)), self.h)
        h = np.where((e > w) & (e < w + 5) & (self.h > SEA + 1.2), np.maximum(h, lerp(lvl + .3, h, smooth(1.5, 5, e - w))), h)  # what holds the water in
        h = np.where(e <= w, bed, h)
        self.h = np.where(far, self.h, h)
        self.fresh_d = np.minimum(self.fresh_d, np.where(far, 99, d - w))
        self.level_w = np.where(~far & (d - w < 6), lvl, self.level_w)
        self.pebble = np.maximum(self.pebble, np.where(far, 0, 1 - smooth(-.5, 2.2, e - w)))
        self.rivers[name] = {"half": half, "points": waterways.surface(p, y, drops), "line": p, "y": y, "falls": drops}
        return self.rivers[name]

    # --- buildings and things -------------------------------------------------------------

    def notes(self):
        """What each piece is and how big: Bellhaven's kit with the land's own over it."""
        if not self.kit:
            self.kit = json.load(open(os.path.join(ROOT, "game/assets/bellhaven/region/region_kit.json")))
            own = os.path.join(self.work, "kit.json")
            if os.path.exists(own):
                self.kit.update(json.load(open(own)))
        return self.kit

    def footprint(self, piece, x, z, yaw, by=1.0):
        size, mid = self.notes()[piece]["size"], self.kit[piece]["centre"]
        a = math.radians(yaw)
        cx, cz = mid[0] * by, mid[2] * by
        return x + cx * math.cos(a) + cz * math.sin(a), z - cx * math.sin(a) + cz * math.cos(a), size[0] * by / 2, size[2] * by / 2

    def claim(self, piece, x, z, yaw, pad=.6, by=1.0):
        cx, cz, hw, hd = self.footprint(piece, x, z, yaw, by)
        self.taken.append((cx, cz, hw + pad, hd + pad, math.radians(yaw)))

    def plot(self, piece, x, z, yaw, y=None, pad=1.2, soft=5., cover=None, by=1.0):
        """Level ground for a building that will stand here; returns its height."""
        cx, cz, hw, hd = self.footprint(piece, x, z, yaw, by)
        if y is None:
            m = self.rect(cx, cz, hw, hd, yaw) < 1
            y = float(np.percentile(self.h[m], 45))
        self.level(self.rect(cx, cz, hw + pad, hd + pad, yaw), y, soft, cover)
        return y

    def build(self, piece, x, z, yaw, y=None, district="land", pad=1.2, soft=5., plot=True, by=1.0, sink=.02):
        y = self.plot(piece, x, z, yaw, y, pad, soft, by=by) if plot else (float(self.at(x, z)) if y is None else y)
        cx, cz, hw, hd = self.footprint(piece, x, z, yaw, by)
        self.build_d = np.minimum(self.build_d, self.rect(cx, cz, hw, hd, yaw))
        self.claim(piece, x, z, yaw, by=by)
        self.buildings.append({"piece": piece, "at": [round(float(x), 2), round(y - sink, 3), round(float(z), 2)], "yaw": yaw, "district": district, "by": by})

    def free(self, x, z, pad=0.):
        x, z = np.asarray(x, float), np.asarray(z, float)
        ok = np.ones(x.shape, bool)
        for cx, cz, hw, hd, a in self.taken:
            dx, dz = x - cx, z - cz
            u, v = dx * math.cos(a) - dz * math.sin(a), dx * math.sin(a) + dz * math.cos(a)
            ok &= ~((np.abs(u) < hw + pad) & (np.abs(v) < hd + pad))
        return ok

    def prop(self, piece, x, z, yaw=0., y=None, by=1.0, tilt=0., pitch=0., claim=True, sink=.03):
        """Stands on the lowest ground under it, so that no corner hangs in the air."""
        cx, cz, hw, hd = self.footprint(piece, x, z, yaw, by)
        if y is None:
            a = math.radians(yaw)
            q = [(cx + u * hw * .8 * math.cos(a) + v * hd * .8 * math.sin(a), cz - u * hw * .8 * math.sin(a) + v * hd * .8 * math.cos(a)) for u in (-1, 0, 1) for v in (-1, 0, 1)]
            y = float(min(self.at(*p) for p in q)) - sink
        self.props.append([piece, round(float(x), 2), round(y, 3), round(float(z), 2), round(float(yaw), 1), round(float(by), 3), round(float(tilt), 1), round(float(pitch), 1)])
        if claim:
            self.claim(piece, x, z, yaw, .3, by)

    def boat(self, piece, x, z, yaw):
        self.boats.append([piece, x, z, yaw])

    # --- growth ------------------------------------------------------------------------------

    def models(self):
        if self.meshes is None:
            self.meshes = footing.models(self.work)
        return self.meshes

    def slope(self):
        gz, gx = np.gradient(self.h)
        return np.hypot(gx, gz)

    def scatter(self, kind, chance, per_ha, size=(.8, 1.25), tint=(.5, .5, .5), spread=.06, gap=None, seed=0, road=1.2, build=1.0, low=None, water=.6):
        """Plants `per_ha` to a hectare where `chance` (a grid from 0 to 1) is 1."""
        r = np.random.default_rng(self.seed * 77 + seed + sum(map(ord, kind)))
        n = int(per_ha * (self.W - 1) * (self.H - 1) / 1e4)
        x, z = r.uniform(self.x0 + 1, self.x1 - 1, n), r.uniform(self.z0 + 1, self.z1 - 1, n)
        ok = r.random(n) < self.at(x, z, chance)
        reach = footing.RULES[kind][5] if kind in footing.RULES else 1.
        ok &= (self.at(x, z, self.road_d) > road) & (self.at(x, z, self.fresh_d) > water)
        ok &= self.at(x, z) > (SEA + 1.0 if low is None else low)
        x, z = x[ok], z[ok]
        ok = self.free(x, z, build + reach * .25)
        self.plant(kind, x[ok], z[ok], r.uniform(*size, ok.sum()), r, tint, spread, gap)

    def plant(self, kind, x, z, size, r, tint=(.5, .5, .5), spread=.06, gap=None):
        x, z, size = np.asarray(x, float), np.asarray(z, float), np.asarray(size, float)
        if gap and len(x):  # crowns keep out of each other
            keep = np.ones(len(x), bool)
            for i, near in enumerate(cKDTree(np.stack([x, z], 1)).query_ball_point(np.stack([x, z], 1), gap)):
                keep[i] = not any(j < i and keep[j] for j in near)
            x, z, size = x[keep], z[keep], size[keep]
        if not len(x):
            return
        basis, y, keep = footing.seat(kind, x, z, size, r.uniform(0, math.tau, len(x)), self.at, self.models())
        x, z, y, basis = x[keep], z[keep], y[keep], basis[keep]
        self.dropped[kind] = self.dropped.get(kind, 0) + int((~keep).sum())
        w = r.uniform(-spread, spread, len(x))
        t = np.array(tint)
        rows = np.concatenate([np.concatenate([basis[:, i], np.stack([x, y, z][i:i + 1], 1)], 1) for i in range(3)]
                              + [np.stack([t[0] + w, t[1] + w * .2, t[2] - w * .6, np.ones(len(x))], 1)], 1)
        self.flora.setdefault(kind, []).append(rows.astype("<f4"))

    def grove(self, piece, chance, n, gap, by=(.85, 1.2), pad=1.6, shade=7., low=1.4, steep=.7, road=1.7, sink=.12, seed=0):
        """The land's own trees are pieces, not plants: upright, seated by their trunk.
        Tries `n` places; those kept stand `gap` metres apart and shade the ground."""
        r = np.random.default_rng(self.seed * 31 + seed + sum(map(ord, piece)))
        slope, done = self.slope(), []
        for _ in range(n):
            x, z = r.uniform(self.x0 + 8, self.x1 - 8), r.uniform(self.z0 + 8, self.z1 - 8)
            if r.random() > self.at(x, z, chance) or self.at(x, z) < low or self.at(x, z, slope) > steep or self.at(x, z, self.road_d) < road:
                continue
            if self.at(x, z, self.fresh_d) < pad or not self.free(x, z, pad) or any((x - a) ** 2 + (z - b) ** 2 < gap * gap for a, b in done):
                continue
            done.append((x, z))
            self.upright(piece, x, z, r.uniform(0, 360), r.uniform(*by), shade, sink)
        print("  ", piece, len(done))
        return done

    def upright(self, piece, x, z, yaw=0., by=1., shade=7., sink=.12):
        self.props.append([piece, round(float(x), 2), round(float(self.at(x, z)) - sink, 3), round(float(z), 2), round(float(yaw), 1), round(float(by), 2), 0, 0])
        self.forest = np.maximum(self.forest, .6 * smooth(shade, shade * .3, self.disc(x, z, 0)))
        self.taken.append((x, z, 1.1 * by, 1.1 * by, 0.))

    # --- the land beyond -------------------------------------------------------------------------

    def beyond(self, shape):
        """`shape(x, z)` gives heights out to the horizon on a coarse grid; -60 is no
        land at all. Under the land itself there is none, and at its edge they meet."""
        cx, cz = (self.x0 + self.x1) // 2, (self.z0 + self.z1) // 2
        fx0, fz0 = cx - FAR_SIDE * FAR_STEP // 2, cz - FAR_SIDE * FAR_STEP // 2
        assert (self.x0 - fx0) % FAR_STEP == 0 and (self.z0 - fz0) % FAR_STEP == 0
        z, x = np.mgrid[0:FAR_SIDE + 1, 0:FAR_SIDE + 1].astype(np.float32)
        x, z = fx0 + x * FAR_STEP, fz0 + z * FAR_STEP
        out = np.hypot(np.maximum(np.maximum(self.x0 - x, x - self.x1), 0), np.maximum(np.maximum(self.z0 - z, z - self.z1), 0))
        y = shape(x, z, out)
        edge = map_coordinates(self.h, [np.clip(z, self.z0, self.z1) - self.z0, np.clip(x, self.x0, self.x1) - self.x0], order=1)
        dry = edge > SEA + .5
        y = np.where(dry, lerp(edge, y, smooth(0, 220, out)), y)
        inside = (x > self.x0) & (x < self.x1) & (z > self.z0) & (z < self.z1)
        y = np.where(inside, -60, np.where((out < 1) & ~dry, -60, y))
        self.far = (fx0, fz0, y.astype("<f4"))

    def far_at(self, x, z):
        fx0, fz0, g = self.far
        return map_coordinates(g, [np.atleast_1d(np.asarray(z, float) - fz0) / FAR_STEP, np.atleast_1d(np.asarray(x, float) - fx0) / FAR_STEP], order=1)[0]

    # --- writing it down ----------------------------------------------------------------------------

    def write(self, start, turf_below=None, look=None):
        """Everything the bake needs, a report and a picture. `start` is where the
        traveler lands: what cannot be reached from there on foot is counted."""
        h, w = self.h.astype(np.float32), self.work
        slope = self.slope()
        a = np.stack([self.cobble, self.soil, np.clip(self.litter, 0, 1), self.pebble], -1)
        b = np.stack([self.flag, self.flag * 0, self.flag * 0, self.flag * 0], -1)
        for name, m in (("cover_a", a), ("cover_b", b)):
            Image.fromarray((np.clip(m, 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(os.path.join(w, name + ".png"))
        h.astype("<f4").tofile(os.path.join(w, "heights.bin"))
        gz, gx = np.gradient(h)
        nl = np.sqrt(gx * gx + gz * gz + 1)
        shade = np.clip(.5 + (gaussian_filter(h, 6) - gaussian_filter(h, 1)) * -.16, 0, 1)
        Image.fromarray((np.stack([-gx / nl * .5 + .5, -gz / nl * .5 + .5, shade], -1) * 255 + .5).astype(np.uint8)).save(os.path.join(w, "normals.png"))
        self.far[2].tofile(os.path.join(w, "far.bin"))
        wet = h < SEA
        lab, _ = label(wet)
        # The sea is the water that reaches the edge; a hollow inland is not.
        rim = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
        sea = np.isin(lab, rim[rim > 0])
        shore = distance_transform_edt(~sea) - distance_transform_edt(sea)
        for name, grid in {"fresh": self.fresh_d, "shore": shore, "level": self.level_w, "forest": self.forest, "road": np.minimum(self.road_d, 99), "building": np.minimum(self.build_d, 99)}.items():
            grid[::4, ::4].astype("<f2").tofile(os.path.join(w, f"habitat_{name}.bin"))
        Image.fromarray((np.clip((self.fresh_d + 3) / 8, 0, 1) * 255).astype(np.uint8)).save(os.path.join(w, "shore.png"))
        kinds = {}
        for kind, rows in self.flora.items():
            rows = np.vstack(rows)
            rows.tofile(os.path.join(w, f"flora_{kind}.bin"))
            kinds[kind] = len(rows)
        self.plan["rivers"] = {k: {"half": v["half"], "points": v["points"]} for k, v in self.rivers.items()}
        self.plan["boats"] = self.boats
        fx0, fz0, _ = self.far
        json.dump({"region": [self.x0, self.x1, self.z0, self.z1], "buildings": self.buildings, "props": self.props, "flora": sorted(kinds), "far": [fx0, fz0, FAR_STEP, FAR_SIDE],
                   "plan": self.plan, "look": look or {}}, open(os.path.join(w, "places.json"), "w"), default=float)
        # Report.
        deep = (self.fresh_d < 1) & (self.level_w - h > .8)
        walk = (h > SEA - .5) & (slope < STEEPEST) & ~deep
        for x, z, yaw, hw, hd in self.decks:
            walk |= self.rect(x, z, hw, hd, yaw) < 0
        lab, _ = label(walk)
        me = lab[int(start[1] - self.z0), int(start[0] - self.x0)]
        reach = (lab == me) & (me > 0)
        land = h > SEA
        self.reach = reach
        print(f"{self.land}: {self.W - 1} x {self.H - 1} m, land {land.sum() / 1e4:.1f} ha, on foot from the landing {reach.sum() / 1e4:.1f} ha, heights {h.min():.1f} to {h.max():.1f}")
        print("  plants", kinds, "dropped", {k: v for k, v in self.dropped.items() if v})
        print("  ", len(self.buildings), "buildings,", len(self.props), "props")
        light = np.clip((-gx * .6 - gz * .5 + 1) / nl * .8, .25, 1.3)
        pic = np.zeros((self.H, self.W, 3), np.float32) + (.55, .62, .36)
        for m, c in ((smooth(.6, 1.1, slope), (.66, .6, .52)), (self.forest * .7, (.3, .44, .24)), (self.soil, (.74, .6, .42)), (self.pebble, (.8, .74, .62)), (self.cobble, (.78, .72, .62)), (self.flag, (.92, .87, .76))):
            pic = lerp(pic, np.array(c, np.float32), np.clip(m, 0, 1)[..., None])
        pic *= light[..., None]
        pic = np.where(sea[..., None], np.array((.2, .45, .55)) * (1 + np.clip(h / 40, -.6, 0))[..., None], pic)
        pic = np.where((self.fresh_d < 0)[..., None], (.35, .65, .75), pic)
        pic = np.where((land & ~reach)[..., None], pic * (1, .82, .82), pic)
        for q in self.buildings:
            cx, cz, hw, hd = self.footprint(q["piece"], q["at"][0], q["at"][2], q["yaw"], q["by"])
            pic[self.rect(cx, cz, hw, hd, q["yaw"]) < 0] = (.72, .3, .24)
        for q in self.props:
            i, j = int(q[1] - self.x0), int(q[3] - self.z0)
            pic[max(j - 1, 0):j + 1, max(i - 1, 0):i + 1] = (.95, .85, .3)
        for k, v in kinds.items():
            if k in footing.TRUNK:
                r = np.vstack(self.flora[k])
                pic[(r[:, 11] - self.z0).astype(int), (r[:, 3] - self.x0).astype(int)] = (.1, .28, .12)
        Image.fromarray((np.clip(pic, 0, 1) * 255).astype(np.uint8)).save(os.path.join(w, "plan.png"))
