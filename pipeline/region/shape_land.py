"""Shapes Greater Bellhaven's land from plan.py.

    godot --headless --path game --script tools/run_tool.gd -- res://tools/dump_core_land.gd /tmp/region/core.bin
    python3 pipeline/region/shape_land.py /tmp/region
    godot --headless --path game --script tools/run_tool.gd -- res://tools/bake_region.gd /tmp/region

Writes into the work folder: heights (float32, 1 m), a normal and shade map, two
ground cover maps, far land, plant buffers and placement data. bake_region.gd
packs those into game/world/bellhaven/region/baked/. Needs numpy, scipy, Pillow.
Everything is seeded: same plan, same region.
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from plan import *  # noqa: E402,F403

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
WORK = sys.argv[1] if len(sys.argv) > 1 else "/tmp/region"
W, H = X1 - X0 + 1, Z1 - Z0 + 1
Z, X = np.mgrid[Z0:Z1 + 1, X0:X1 + 1].astype(np.float32)


def s(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def noise(freq, octaves=4, seed=1, ridged=False, gain=.5):
    """Smooth value noise in -1..1; freq in cycles per metre."""
    out, amp, total = np.zeros((H, W), np.float32), 1., 0.
    for o in range(octaves):
        f = freq * 2 ** o
        rng = np.random.default_rng(seed * 101 + o)
        gh, gw = int(H * f) + 5, int(W * f) + 5
        g = rng.uniform(-1, 1, (gh, gw)).astype(np.float32)
        n = map_coordinates(g, [(Z - Z0) * f + 1.3, (X - X0) * f + 1.3], order=3, mode="nearest", prefilter=False) * 1.7
        if ridged:
            n = 1 - 2 * np.abs(n)
        out += n * amp
        total += amp
        amp *= gain
    return np.clip(out / total * 1.4, -1, 1)


def polyline(points, step=1.0, smooth=True):
    """Points along a road, rounded at the corners (Catmull-Rom)."""
    p = np.array(points, float)
    if smooth and len(p) > 2:
        q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
        out = []
        for i in range(1, len(q) - 2):
            n = max(2, int(np.linalg.norm(q[i + 1] - q[i]) / step))
            t = np.linspace(0, 1, n, endpoint=False)[:, None]
            a, b, c, d = q[i - 1], q[i], q[i + 1], q[i + 2]
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - 3 * c + d - a) * t ** 3))
        return np.vstack(out + [p[-1:]])
    out = [p[:1]]
    for a, b in zip(p, p[1:]):
        n = max(1, int(np.linalg.norm(b - a) / step))
        out.append(a + (b - a) * np.linspace(0, 1, n + 1)[1:, None])
    return np.vstack(out)


GRID = np.stack([X.ravel(), Z.ravel()], 1)


def near(points, reach):
    """Distance to a densely sampled line and the nearest sample, inside reach."""
    d, i = cKDTree(points).query(GRID, distance_upper_bound=reach, workers=-1)
    return d.reshape(H, W).astype(np.float32), np.minimum(i, len(points) - 1).reshape(H, W)


def rect(cx, cz, hw, hd, yaw=0.0):
    """Signed distance to a turned rectangle."""
    a = math.radians(yaw)
    dx, dz = X - cx, Z - cz
    u, v = dx * math.cos(a) - dz * math.sin(a), dx * math.sin(a) + dz * math.cos(a)
    qx, qz = np.abs(u) - hw, np.abs(v) - hd
    return np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0)


def at(field, x, z):
    return float(map_coordinates(field, [[z - Z0], [x - X0]], order=1, mode="nearest")[0])


# --- 1. Base land ---------------------------------------------------------------
print("land")
roll, lump, fine = noise(.006, 4, 3), noise(.025, 3, 5), noise(.11, 2, 7)
ridge = noise(.0045, 5, 11, ridged=True, gain=.45)
crag = noise(.03, 4, 13, ridged=True)
cx0, cx1, cz0, cz1 = CORE
core_d = np.hypot(np.maximum(np.maximum(cx0 - X, X - cx1), 0), np.maximum(np.maximum(cz0 - Z, Z - cz1), 0))
free = s(0, 70, core_d)

# Lake: a rounded box whose west side is the village shore, bays where it is free.
q = np.stack([np.abs(X - 170) - (162 - 80), np.abs(Z + 195) - (405 - 80)])
lake = np.hypot(np.maximum(q[0], 0), np.maximum(q[1], 0)) + np.minimum(np.maximum(q[0], q[1]), 0) - 80
bay = 15 * np.exp(-((Z - 118) / 46) ** 2)  # the harbor bay of the Golden Waterfront
lake = lake - bay * s(20, -40, X - 20) + free * (roll * 26 * s(205, 260, Z) + roll * 16 * s(-170, -240, Z) * s(-330, -290, Z))
lake = lake + 66 * s(-318, -372, Z) * s(190, 90, X) + free * (lump * 5 + 13 * roll * s(120, 200, X) + 16 * noise(.013, 3, 17) * s(150, 260, X + np.abs(Z + 195) * .3))
lake = lake + free * 18 * noise(.017, 3, 19) * s(-560, -600, Z)
inland = lake

south_w = s(120, 210, Z)
h = -.55 + np.minimum(np.maximum(inland, 0), 9) * .16
h += 9 * s(10, 90, inland) * (1 + .8 * roll) + 13 * s(80, 260, inland) * (.8 + roll)
# Woods in the west climb to foothills; farmland in the south-west stays gentle.
wild = s(-70, -190, X) * s(150, 40, Z)
h += wild * (9 + 15 * roll + 5 * lump)
farm = s(-60, -140, X) * s(150, 230, Z)
h = lerp(h, 9 + 6.5 * roll + 1.6 * lump, farm * s(20, 90, inland))
# High moor before the gorge, and the mountains behind everything.
north = s(-128, -262, Z)
h = lerp(h, 33 + 4 * roll + 2 * lump, north * s(6, 46, inland) * s(-420, -250, X))
edge = np.maximum.reduce([s(-520, -704, X) * s(300, 60, Z), s(-660, -832, Z), s(-240, -470, X) * s(-250, -420, Z), s(-560, -704, X) * .55, s(400, 512, Z) * .32 * s(24, 90, np.abs(X + 108))])
mountain = edge * (62 + 150 * np.clip(ridge * .5 + .5, 0, 1) ** 1.6 + 14 * crag)
h += mountain * s(8, 90, inland)

# --- 2. The gorge and its river -------------------------------------------------
river = polyline(RIVER)
rd, _ = near(river, 90)
rd = np.where(np.isfinite(rd), rd, 90) + 5 * lump + 2.5 * crag
upper = np.maximum(h, 33 * s(4, 40, inland))
wall_lo, wall_hi = 15 + 2 * roll, 33 + 5 * lump
in_gorge = s(-404, -372, X)
cut = lerp(-3.2, upper, np.clip(s(wall_lo, wall_hi, rd) * .82 + .18 * s(wall_hi, wall_hi + 16, rd), 0, 1))
ledge = 3.0 * np.round(cut / 3.0)
cut = lerp(cut, ledge, .55 * s(3, 9, cut) * s(48, 38, cut))
h = np.where(rd < 60, lerp(h, np.minimum(np.maximum(h, cut), upper) * 0 + cut, in_gorge * s(60, 50, rd)), h)

# --- 3. Upper Bellhaven's terraces ------------------------------------------------
city = np.full((H, W), -1e3, np.float32)
city_d = np.full((H, W), 1e3, np.float32)
for name, x, z, hw, hd, y, soft in TERRACES:
    d = rect(x, z, hw, hd)
    d = d + (1.5 * lump) * s(-2, 4, d) * 0
    city_d = np.minimum(city_d, d)
    city = np.maximum(city, np.where(d <= 0, y, -1e3))
# Outside the walls the hill falls away: cliffs to the lake, slopes to the west.
apron = np.full((H, W), -1e3, np.float32)
for name, x, z, hw, hd, y, soft in TERRACES:
    d = np.maximum(rect(x, z, hw, hd), 0)
    fall = np.where(X > x, 2.4, 1.15) * np.where(Z > z + hd * .6, 1.0, 1.0)
    apron = np.maximum(apron, y - 1.2 - np.maximum(d - 2.0, 0) * fall + 2.2 * crag * s(2, 8, d))
around = s(120, 60, city_d)
keep_gorge = s(24, 40, rd)
h = np.where(city > -100, city, np.where(city_d < 120, lerp(h, np.maximum(h * (1 - .0), apron), around * keep_gorge), h))
h = np.where(inland < -3, np.minimum(h, np.maximum(-.55 + inland * .16, -5)), h)
h = np.where((inland >= -3) & (inland < 1) & (city < -100), np.minimum(h, -.4 + np.maximum(inland, 0) * 1.5 + 0), h)

# --- 4. Waterfront, quarter, pond, stream ----------------------------------------
# The quay runs along the bay; behind it the town floor is level, then rises.
quay_line = np.array([(-9.5 + 17 * math.sin(np.clip((z - 74) / 92, 0, 1) * math.pi), z) for z in range(70, 171, 2)])
qx = np.interp(Z[:, 0], quay_line[:, 1], quay_line[:, 0])[:, None]
flat = s(62, 72, Z) * s(178, 168, Z)
floor_ = .9 + 3.6 * s(-37, -44, X) + 3.0 * s(-56, -72, X)
town = np.where(X < qx, floor_, -2.6)
h = lerp(h, town, flat * s(-96, -72, X) * (X < 40))
# Shore homes south of the quay stand over a shallow bank.
qpad = rect(-152, 72, 62, 58)
h = lerp(h, 9.0, s(22, 0, qpad))


def carve_stream(h):
    """The stream comes down its own valley: a steady fall from the foothills by way
    of the pond, broken into rapids, with banks that open out instead of a trench."""
    pts = polyline(STREAM)
    d, i = near(pts, 46)
    d = np.where(np.isfinite(d), d, 99)
    run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pts, axis=0).T))])
    where = [run[int(np.argmin(np.hypot(pts[:, 0] - x, pts[:, 1] - z)))] for x, z in STREAM]
    y = np.interp(run, where, STREAM_Y)
    step = np.round(y / 1.7) * 1.7  # hold level, then step down
    y = np.minimum.accumulate(np.maximum(gaussian_filter(lerp(y, step, .8), 1.1), STREAM_Y[-1]))
    sy = gaussian_filter(y, 2.5)[i]
    bank = sy + .25 + np.maximum(d - 2.4, 0) * .2 + 1.6 * lump * s(4, 16, d)
    h = np.where(d < 46, lerp(bank, h, s(5, 40 + 5 * lump, d)), h)
    h = np.where(d < 8, lerp(y[i] - .6 * s(1.6, .2, d), h, s(1.7, 6, d)), h)
    return h, pts, y


PX, PZ, PR = POND
h, stream, stream_y = carve_stream(h)
k = int(np.argmin(np.hypot(stream[:, 0] - PX, stream[:, 1] - PZ)))
pond_y = float(stream_y[k])
pd = np.hypot(X - PX, Z - PZ) + 3 * lump
h = np.where(pd < PR + 34, lerp(pond_y + .02 * np.maximum(pd - PR, 0) - 1.6 * s(PR, PR * .4, pd), h, s(PR - 1, PR + 34, pd)), h)
for j in range(len(stream_y)):
    if np.hypot(*(stream[j] - (PX, PZ))) < PR:
        stream_y[j] = pond_y
stream_y = np.minimum.accumulate(stream_y)

# The landing where North Road meets the bridge.
h = lerp(h, 32.0, s(16, 0, rect(-40, -283, 13, 8)) * s(12, 18, rd))

# --- 5. Core seam ------------------------------------------------------------------
core = np.fromfile(os.path.join(WORK, "core.bin"), "<f4").reshape(cz1 - cz0 + 1, cx1 - cx0 + 1)
iz = np.clip(Z, cz0, cz1).astype(int) - cz0
ix = np.clip(X, cx0, cx1).astype(int) - cx0
edge_h = core[iz, ix]
edge_h = lerp(edge_h, gaussian_filter(edge_h, 9), s(0, 9, core_d))
h = np.where(core_d > 0, lerp(edge_h, h, s(0, 34, core_d) * np.where(lake < 0, 1, 1)), h)
h[cz0 - Z0:cz1 - Z0 + 1, cx0 - X0:cx1 - X0 + 1] = core

# --- 6. Roads: graded, then cut or banked into the hill ------------------------------
print("roads")
FLAT_CITY = city > -100
roads = {}
road_d = {k: np.full((H, W), 1e3, np.float32) for k in ("cobble", "soil", "flag")}
core_mask = core_d <= 0
for name, half, kind, pts in ROADS:
    line = polyline(pts)
    y = np.array([at(h, *p) for p in line])
    fixed = np.array([(cx0 <= p[0] <= cx1 and cz0 <= p[1] <= cz1) for p in line])
    lim = .165
    ys = gaussian_filter(y, 9, mode="nearest")
    ends = np.minimum(np.arange(len(y)), np.arange(len(y))[::-1])
    ys = lerp(y, ys, s(0, 14, ends))
    if name == "north_road":  # one steady climb to the bridge
        run = np.arange(len(y)) / (len(y) - 1)
        ys = y[0] + (32.0 - y[0]) * s(-.12, 1.02, run)
        ys[0] = y[0]
    for _ in range(3):  # no stretch steeper than the grade limit
        for r in (range(1, len(ys)), range(len(ys) - 2, -1, -1)):
            for j in r:
                n = j - 1 if r.step > 0 else j + 1
                if not fixed[j]:
                    ys[j] = np.clip(ys[j], ys[n] - lim, ys[n] + lim)
    ys = np.where(fixed, y, ys)
    d, i = near(line, 26)
    on = np.isfinite(d) & (d < 25)
    road_d[kind] = np.minimum(road_d[kind], np.where(on, d - half, 1e3))
    grade = kind != "flag" and name not in ("promenade",)
    if grade:
        blend = s(half + (17 if name == 'north_road' else 9), half + .9, d)
        target = ys[i]
        ok = on & ~core_mask & ~FLAT_CITY
        h = np.where(ok, lerp(h, target, blend), h)
    roads[name] = [[round(float(a), 2), round(at(h, a, b), 2), round(float(b), 2)] for a, b in line[::3]]
    grades = np.abs(np.diff(ys))
    print(f"  {name:16s} {len(line):4d} m, steepest {math.degrees(math.atan(grades.max())):.0f} deg, y {ys.min():.1f}..{ys.max():.1f}")

# City ramps: broad stairs on the axis and cart ramps at the sides join the terraces.
RAMPS = [  # x, z of the foot, x, z of the head, half width, stairs?
    (-62, -423, -62, -449, 6.0, True), (-62, -504, -62, -532, 6.0, True), (-62, -593, -62, -620, 5.0, True),
]
ramp_data = []
tname = {t[0]: t for t in TERRACES}


def terrace_y(x, z):
    c = at(np.where(city > -100, city, 0), x, z)
    return c


for x0, z0, x1, z1, hw, stair in RAMPS:
    y0, y1 = None, None
    lo = [t for t in TERRACES if abs(z0 - 2 - t[2]) <= t[4] + 4]
    ramp_data.append([x0, z0, x1, z1, hw])
STAIR_Y = [(38.0, 49.0), (49.0, 62.0), (62.0, 76.0)]
stair_mask = np.zeros((H, W), bool)
for (x0, z0, x1, z1, hw, _), (y0, y1) in zip(RAMPS, STAIR_Y):
    run = z0 - z1
    m = (np.abs(X - x0) <= hw) & (Z <= z0) & (Z >= z1)
    # Two flights with a 3 m landing between them, as kit_upper.py builds them: a plain slope breaks through the upper flight.
    climb = (y1 - y0) * np.interp(z0 - Z, [0, (run - 3) / 2, (run + 3) / 2, run], [0, .5, .5, 1])
    h = np.where(m, y0 + climb - np.minimum(.35, climb), h)  # never a ditch at the foot
    stair_mask |= m
# Cart ramps climb along the terrace walls (gentle enough for broad and small bodies).
CART = [("west_ramp", [(-164, -430), (-176, -452), (-176, -490), (-168, -506)], 38., 49.), ("east_ramp", [(44, -496), (52, -520), (50, -548), (34, -562)], 49., 62.),
        ("north_ramp", [(-150, -580), (-150, -610), (-128, -628), (-104, -634)], 62., 76.)]
for name, pts, y0, y1 in CART:
    line = polyline([(p[0], p[1]) for p in pts])
    ys = np.linspace(y0, y1, len(line))
    d, i = near(line, 16)
    half = 3.0
    blend = s(half + 7, half + .8, d)
    ok = (d < 15) & (~FLAT_CITY | (np.abs(ys[np.minimum(i, len(ys) - 1)] - h) < 20) & ~FLAT_CITY)
    h = np.where(ok, lerp(h, ys[i], blend), h)
    road_d["flag"] = np.minimum(road_d["flag"], np.where(d < 15, d - 2.6, 1e3))
    roads[name] = [[round(float(a), 2), round(float(y), 2), round(float(b), 2)] for (a, b), y in zip(line[::3], ys[::3])]

# The square stays level where the roads come in.
h = lerp(h, 9.0, s(7, 0, qpad - 0) * s(-2, 3, core_d))

# --- 7. Building pads ------------------------------------------------------------------
print("pads")
KIT = os.path.join(ROOT, "game", "assets", "bellhaven", "region", "region_kit.json")
kit = json.load(open(KIT)) if os.path.exists(KIT) else {}
buildings = []
all_rows = [("waterfront", WATERFRONT_BUILDINGS), ("quarter", QUARTER_BUILDINGS), ("upper", UPPER_BUILDINGS), ("farm", FARM_BUILDINGS), ("wilds", WILDS_BUILDINGS)]
pad_d = np.full((H, W), 1e3, np.float32)
pads = []
for district, rows in all_rows:
    for piece, x, z, yaw in rows:
        info = kit.get(piece, {"size": [8, 8, 8]})
        hw, hd = info["size"][0] / 2 + .6, info["size"][2] / 2 + .6
        cx, _, cz = info.get("centre", [0, 0, 0])
        a = math.radians(yaw)
        px, pz = x + cx * math.cos(a) + cz * math.sin(a), z - cx * math.sin(a) + cz * math.cos(a)
        d = rect(px, pz, hw, hd, yaw)
        if info.get("float"):
            y = WATER + .4  # shoreline homes stand on their own piles
        elif info.get("rough"):
            y = at(h, x, z)
        else:
            y = at(gaussian_filter(h[int(z) - Z0 - 12:int(z) - Z0 + 13, int(x) - X0 - 12:int(x) - X0 + 13], 2), X0 + 12, Z0 + 12) if district in ("farm", "wilds") else at(h, x, z)
            if district != "upper" and piece not in ("market_hall_o",):
                reach = {"farm": 7, "wilds": 15}.get(district, 3.5)
                m = (d < reach) & ~core_mask & (h > WATER)
                h = np.where(m, lerp(y, h, s(.5, reach, d)), h)
                pads.append((d, y))
            pad_d = np.minimum(pad_d, d)
        buildings.append({"piece": piece, "at": [x, round(float(y), 3), z], "yaw": yaw, "district": district})

for d, y in pads:  # a neighbour's softer edge never undercuts a floor
    h = np.where((d < 1.4) & ~core_mask & (h > WATER), lerp(y, h, s(.6, 1.4, d)), h)
h = np.where(core_mask, h, np.maximum(h, -6))
h = np.round(h * 256) / 256
slope = np.hypot(*np.gradient(h))

# --- 8. Ground cover maps -----------------------------------------------------------------
print("cover")


def soft(d, w):
    return np.clip(.5 - d / w, 0, 1)


def edge_wobble(d):
    return d + fine * .35


cob, soil, flagm = (edge_wobble(road_d[k]) for k in ("cobble", "soil", "flag"))
square = rect(-152, 72, 26, 24)
wharf = np.where((Z > 70) & (Z < 172) & (X > -36) & (X < qx + 1), -1, 1e3)
cobble_m = np.maximum.reduce([soft(cob, 1.4), soft(square, 1.4), soft(wharf, 1.2)])
flag_m = np.maximum(soft(flagm, 1.2), np.where(FLAT_CITY & (np.minimum(flagm, pad_d - 1.5) < 6.5 + 2 * lump), 1, 0))
plaza = np.minimum(np.hypot(X + 62, Z + 482) - 24, np.hypot(X + 62, Z + 566) - 20)
flag_m = np.maximum.reduce([flag_m, soft(plaza, 1.2), np.where((city == 76.0), 1, 0)])
flag_m = gaussian_filter(flag_m.astype(np.float32), .6)
flag_m = np.where(stair_mask, 1, flag_m)  # no turf under a flight
soil_m = np.maximum(soft(soil, 1.6), soft(pad_d - .8, 2.4) * .62 * (~FLAT_CITY))
soil_m = np.maximum(soil_m, soft(cob - .4, 1.8) * .7)
sd, _ = near(stream, 12)
pebble = np.maximum(soft(sd - 1.7, 1.6), soft(pd - PR + 1, 3))
shore_band = soft(np.abs(inland - 1.2) - 1.4, 1.8) * (~FLAT_CITY) * (h < 2.2)
pebble = np.maximum(pebble, shore_band)
crop_id = {"wheat": 1, "sunflower": 2, "cabbage": 3, "pumpkin": 4, "furrow": 5, "flax": 6}
field_m, field_yaw, crop_m = (np.zeros((H, W), np.float32) for _ in range(3))
for crop, x, z, w, dd, yaw in FIELDS:
    d = rect(x, z, w / 2, dd / 2, yaw)
    m = soft(d, 1.4)
    field_m = np.maximum(field_m, m)
    field_yaw = np.where(d < 2, (yaw % 180) / 180, field_yaw)
    crop_m = np.where(d < 2, crop_id[crop] / 8, crop_m)
field_m *= soil > .2
woods = noise(.012, 3, 21)
forest = np.clip(s(-.25, .35, woods + .55 * s(-120, -330, X) * s(160, 40, Z) + .7 * s(-250, -330, X) * s(-150, -300, Z) + .25 * (Z < -140) - 1.2 * s(150, 240, Z) * s(-500, -430, X)), 0, 1)
open_ = np.minimum.reduce([soil, cob, flagm, pad_d - 2])
forest *= s(1.5, 7, open_) * s(1.0, .6, slope) * (~FLAT_CITY) * s(4, 14, inland)
for fx, fz, fr in [(-214, -44, 34), (-152, 72, 60), (-318, -40, 24), (-380, -60, 22), (-456, 80, 52)]:  # clearings
    forest *= s(fr * .6, fr, np.hypot(X - fx, Z - fz))
for crop, x, z, w, dd, yaw in FIELDS:
    forest *= rect(x, z, w / 2, dd / 2, yaw) > 4
ox, oz, ow, od, oyaw = ORCHARD
orchard_d = rect(ox, oz, ow / 2, od / 2, oyaw)
forest *= orchard_d > 5
for x, z, w, dd in PASTURE:
    forest *= rect(x, z, w / 2, dd / 2) > 3
litter = np.clip(forest * .8 + .15 * lump, 0, 1)
map_a = np.stack([cobble_m, soil_m, litter, pebble], -1)
map_b = np.stack([flag_m, field_m, field_yaw, crop_m], -1)
map_a[core_mask] = 0
Image.fromarray((map_a * 255 + .5).astype(np.uint8), "RGBA").save(os.path.join(WORK, "cover_a.png"))
Image.fromarray((map_b * 255 + .5).astype(np.uint8), "RGBA").save(os.path.join(WORK, "cover_b.png"))

out = h.copy()
inner = (X > cx0) & (X < cx1) & (Z > cz0) & (Z < cz1)
sunk = np.where(inner, h - 4, h)  # the older land meshes are drawn there
sunk.astype("<f4").tofile(os.path.join(WORK, "heights.bin"))
gz, gx = np.gradient(h)
nl = np.sqrt(gx * gx + gz * gz + 1)
shade = np.clip(.5 + (gaussian_filter(h, 6) - gaussian_filter(h, 1)) * -.16, 0, 1)
Image.fromarray((np.stack([-gx / nl * .5 + .5, -gz / nl * .5 + .5, shade], -1) * 255 + .5).astype(np.uint8)).save(os.path.join(WORK, "normals.png"))

# --- 9. Far land: a coarse grid out to the horizon ---------------------------------------------
print("far land")
FS, FN = 32, 176  # metres per step, steps per side
fx0, fz0 = -160 - FS * FN // 2, -160 - FS * FN // 2
fz, fx = np.mgrid[0:FN + 1, 0:FN + 1].astype(np.float32)
fx, fz = fx0 + fx * FS, fz0 + fz * FS


def fnoise(freq, octv, seed, ridged=True, gain=.5):
    out, amp, tot = np.zeros_like(fx), 1., 0.
    for o in range(octv):
        f = freq * 2 ** o
        g = np.random.default_rng(seed + o).uniform(-1, 1, (int(6000 * f) + 8, int(6000 * f) + 8))
        n = map_coordinates(g, [(fz - fz0) * f + 1.5, (fx - fx0) * f + 1.5], order=3, mode="nearest", prefilter=False) * 1.7
        out += (1 - 2 * np.abs(n) if ridged else n) * amp
        tot += amp
        amp *= gain
    return np.clip(out / tot * 1.4, -1, 1)


far_d = np.hypot(np.maximum(np.maximum(X0 - fx, fx - X1), 0), np.maximum(np.maximum(Z0 - fz, fz - Z1), 0))
rise = s(0, 900, far_d)
angle = np.arctan2(fz + 160, fx + 160)
wall = .55 + .45 * np.cos(angle + math.pi / 2)  # highest in the north
peaks = np.clip(fnoise(.00085, 5, 71) * .5 + .5, 0, 1) ** 1.7
fh = 14 + 26 * fnoise(.0021, 3, 81, False) + rise * (90 + 760 * peaks * (.25 + .95 * wall))
east = s(300, 800, fx) * s(-1400, -300, fz) * s(1100, 300, fz)
fh = lerp(fh, 26 + 60 * peaks * rise + 22 * fnoise(.0021, 3, 91, False), east * .75)
ex, ez = np.clip(fx, X0, X1), np.clip(fz, Z0, Z1)
seam_h = map_coordinates(h, [ez - Z0, ex - X0], order=1)
fh = lerp(seam_h, fh, s(0, 240, far_d))
inside = (fx > X0 + 1) & (fx < X1 - 1) & (fz > Z0 + 1) & (fz < Z1 - 1)
fh = np.where(inside, -40, fh)
fh.astype("<f4").tofile(os.path.join(WORK, "far.bin"))

np.savez(os.path.join(WORK, "fields.npz"), h=h, forest=forest, slope=slope, open_=open_, inland=inland, pad_d=pad_d, field_m=field_m, sd=sd, pd=pd, rd=rd,
         city=city, orchard_d=orchard_d, flag_m=flag_m, cobble_m=cobble_m, soil_m=soil_m, lump=lump, fine=fine, woods=woods, core_d=core_d, road=np.minimum.reduce([soil, cob, flagm]))
st = [[round(float(a), 2), round(float(y), 2), round(float(b), 2)] for (a, b), y in zip(stream[::2], stream_y[::2])]
json.dump({"region": [X0, X1, Z0, Z1], "core": CORE, "water": WATER, "buildings": buildings, "roads": roads, "stream": st, "pond": [PX, round(pond_y, 2), PZ, PR], "quay": quay_line.tolist(), "far": [fx0, fz0, FS, FN]},
          open(os.path.join(WORK, "layout.json"), "w"))

# --- 10. Report and masterplan picture ----------------------------------------------------------
land = h > WATER
walk = land & (slope < 1.0)
from scipy.ndimage import label  # noqa: E402
lab, _ = label(walk)
main_id = lab[int(74 - Z0), int(-19 - X0)]
reach = lab == main_id
print(f"region {W - 1} x {H - 1} m = {(W - 1) * (H - 1) / 1e6:.2f} km2; land {land.mean() * (W - 1) * (H - 1) / 1e6:.2f} km2; "
      f"walkable and joined to the waterfront {reach.sum() / 1e6:.2f} km2; heights {h.min():.1f}..{h.max():.1f}")
light = np.clip((-gx * .6 - gz * .5 + 1) / nl * .8, .25, 1.25)
pic = np.zeros((H, W, 3), np.float32)
pic[:] = (.52, .62, .34)
def paint(m, c):  # noqa: E302
    global pic
    pic = lerp(pic, np.array(c, np.float32), np.clip(m, 0, 1)[..., None])
paint(s(.6, 1.1, slope), (.62, .57, .5))
paint(s(90, 150, h), (.86, .88, .92))
paint(forest * .8, (.62, .42, .2))
paint(field_m, (.86, .74, .4))
paint(soil_m, (.72, .58, .4)); paint(cobble_m, (.78, .72, .62)); paint(flag_m, (.92, .87, .76))
pic *= light[..., None]
paint(h < WATER, (.28, .55, .62)); paint((sd < 2) | (pd < PR), (.3, .6, .68))
Image.fromarray((np.clip(pic, 0, 1) * 255).astype(np.uint8)).save(os.path.join(WORK, "plan.png"))
