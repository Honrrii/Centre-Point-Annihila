"""Shapes land at every scale, for any place: nothing here knows a plan.

A land is made in this order, each step on its own grid:

    1. lowland   the ground people live on: broad soft swells (swells)
    2. ranges    mountains raised under rain until their rivers and ridges
                 balance, so they get spines, spurs, passes and foothills (ranges)
    3. rock      broken faces, benches and loose slopes where it is steep (outcrops)
    4. ease      everything that isn't rock is rounded off again (ease)

Fields are float32 arrays, row by row in z. A Grid says where they lie.
"""
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates

import erosion


class Grid:
    """Points every `cell` metres from the corner x0, z0."""

    def __init__(self, x0, x1, z0, z1, cell=1):
        self.x0, self.z0, self.cell = x0, z0, cell
        self.w, self.h = int(round((x1 - x0) / cell)) + 1, int(round((z1 - z0) / cell)) + 1
        z, x = np.mgrid[0:self.h, 0:self.w].astype(np.float32)
        self.X, self.Z = x0 + x * cell, z0 + z * cell

    def noise(self, wave, octaves=3, seed=1, ridged=False, gain=.5, wx=None, wz=None):
        """Smooth noise in about -1..1 whose widest swells are `wave` metres long. The
        same seed gives the same hills on any grid, so a coarse and a fine one agree."""
        X, Z = self.X if wx is None else wx, self.Z if wz is None else wz
        out, amp, total = np.zeros_like(self.X), 1., 0.
        for o in range(octaves):
            f = 2. ** o / wave
            rng = np.random.default_rng(seed * 101 + o)
            ang = rng.uniform(0, 6.283)
            c, s_ = np.cos(ang) * f, np.sin(ang) * f  # each octave lies at its own angle: no grid shows
            out += _lattice(X * c - Z * s_, X * s_ + Z * c, seed * 7919 + o, ridged) * amp
            total += amp
            amp *= gain
        return np.clip(out / total * 1.35, -1, 1).astype(np.float32)

    def take(self, field, other):
        """`field` of another grid, read at this one's points."""
        return map_coordinates(field, [(self.Z - other.z0) / other.cell, (self.X - other.x0) / other.cell], order=3, mode="nearest").astype(np.float32)


def _lattice(u, v, seed, ridged):
    i, j = np.floor(u).astype(np.int64), np.floor(v).astype(np.int64)
    a, b = (u - i).astype(np.float32), (v - j).astype(np.float32)

    def corner(di, dj):  # a slope per corner (gradient noise): round swells, no flat spots
        n = ((i + di) * 374761393 + (j + dj) * 668265263 + seed * 2246822519) & 0xffffffff
        n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
        t = ((n ^ (n >> 16)) & 0xffff).astype(np.float32) * (6.2831853 / 65536)
        return np.cos(t) * (a - di) + np.sin(t) * (b - dj)

    fa, fb = a * a * a * (a * (a * 6 - 15) + 10), b * b * b * (b * (b * 6 - 15) + 10)
    out = (corner(0, 0) * (1 - fa) + corner(1, 0) * fa) * (1 - fb) + (corner(0, 1) * (1 - fa) + corner(1, 1) * fa) * fb
    out *= 1.55
    return 1 - 2 * np.abs(out) if ridged else out


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def swells(g, wave=230., seed=3):
    """Rolling country in about -1..1: long rounded backs, narrower hollows between
    them, lying at a slant to one another, with smaller swells only here and there."""
    wx = g.X + 60 * g.noise(wave * 1.7, 2, seed + 1)
    wz = g.Z + 60 * g.noise(wave * 1.7, 2, seed + 2)
    broad = g.noise(wave, 1, seed, wx=wx, wz=wz)
    back = 1 - 1.5 * np.abs(g.noise(wave * .8, 1, seed + 3, wx=wx, wz=wz)) ** 1.35  # rounded crests that run on
    small = g.noise(wave * .36, 1, seed + 4, wx=wx, wz=wz) * smooth(-.2, .5, g.noise(wave * 1.3, 1, seed + 5))
    return np.clip(.62 * broad + .42 * (back - .45) + .22 * small, -1.1, 1.1)


def ranges(g, base, lift, hard, fixed=None, passes=60, soften=.18, height=240., hold=1.05, seed=47):
    """Mountains on a coarse grid. base is the lowland they stand on; lift 0..1 says how
    strongly the ground is raised; hard how the rock resists (about 1); fixed (points
    of rivers and lakes already laid) stays at base, and everything drains to it.
    Returns heights and the area draining through each point."""
    low = lift < .012
    if fixed is not None:
        low |= fixed
    h = base + lift * 14 + np.random.default_rng(seed).uniform(0, 3, base.shape) * (lift > .012)
    h = np.where(low, base, h)
    strength = .16
    # Rise per pass that balances with the wearing at about `height` for lift 1.
    rate = height * strength * .062
    hold = hold * np.clip(hard, .7, 1.3)
    area = None
    for i in range(passes):
        h = np.where(low, base, h + lift * rate)
        h, area = erosion.rivers(h, low, 1 / np.clip(hard, .3, 3), g.cell, strength, 1, hold)
        # Rounded shoulders: soil creeps down between the streams.
        creep = gaussian_filter(h, 1.0)
        h = np.where(low, base, h + (creep - h) * soften)
    return np.maximum(h, base).astype(np.float32), area


def outcrops(g, h, rocky, seed=54, tall=13., rough=1.):
    """Breaks steep ground into benches and buttresses; returns metres to add. rocky is
    0..1. Beds of rock lie nearly level, wander, and come and go along a face."""
    bed = h + 30 * g.noise(150, 3, seed)
    step = tall * (1 + .5 * g.noise(130, 1, seed + 2))
    t = (bed / step) % 1
    bench = np.where(t < .62, t * .42 / .62, .42 + (t - .62) * .58 / .38) - t  # a gentle tread, then a riser
    where = smooth(0., .5, g.noise(95, 2, seed + 3))
    buttress = g.noise(46, 3, seed + 4, ridged=True)
    return (rocky * (bench * step * .62 * where + 1.7 * buttress + .55 * g.noise(9, 2, seed + 5)) * rough).astype(np.float32)


def ease(h, rocky, reach=3., keep=None):
    """Rounds the ground off where it is not rock. keep is 0..1, 1 where it must stay."""
    soft = gaussian_filter(h, reach)
    w = 1 - np.clip(rocky, 0, 1)
    if keep is not None:
        w = w * (1 - keep)
    return h + (soft - h) * w


def fans(h, slope_wide, area_low, amount=1.):
    """Loose ground lies up against the foot of steep faces: fills the sharp angle there."""
    return h + np.maximum(gaussian_filter(h, 7) - h, 0) * amount * smooth(.25, .7, slope_wide) * area_low


def grade(h, target, d, least=9., slope=.42, wide=8., most=1e3):
    """Joins made ground (a floor, a road, a field) to the hills round it. d is metres
    outside its edge. The more there is to cut or bank up, the further the join
    reaches, so it never ends in a wall: its steepest part is about `slope`."""
    much = np.abs(target - gaussian_filter(h, wide))
    reach = np.clip(much * 1.5 / slope, least, max(most, least))
    return h + (target - h) * (1 - smooth(0, 1, np.maximum(d, 0) / reach))
