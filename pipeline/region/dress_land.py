"""Places plants, crops, walls, piers, lamps, fences and props on the shaped land.

Runs after shape_land.py and before bake_region.gd, from the same work folder:

    python3 pipeline/region/dress_land.py /tmp/region

Everything grows for a reason: pines climb to the cold and the crags, willows and
reeds keep to water, maples and birches take woodland edges and the wet, fences
follow fields, lamps follow roads where people live.
"""
import json
import math
import os
import sys

import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates, maximum_filter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from plan import *  # noqa: E402,F403
import footing  # noqa: E402

WORK = sys.argv[1] if len(sys.argv) > 1 else "/tmp/region"
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
F = {k: np.nan_to_num(v, nan=0.0, posinf=99.0, neginf=-99.0) for k, v in np.load(os.path.join(WORK, "fields.npz")).items()}
L = json.load(open(os.path.join(WORK, "layout.json")))
KIT = json.load(open(os.path.join(ROOT, "game", "assets", "bellhaven", "region", "region_kit.json")))
H = F["h"]
MODELS = footing.models(WORK)
R = np.random.default_rng(912)


def at(name, x, z):
    """A field sampled between grid points; works on arrays."""
    g = F[name]
    x, z = np.clip(np.asarray(x, float) - X0, 0, g.shape[1] - 1.001), np.clip(np.asarray(z, float) - Z0, 0, g.shape[0] - 1.001)
    i, j = np.floor(x).astype(int), np.floor(z).astype(int)
    u, v = x - i, z - j
    if name == "h":  # the same two triangles the game draws and walks on (RegionBank.height)
        a, b, c, d = g[j, i], g[j, i + 1], g[j + 1, i], g[j + 1, i + 1]
        return np.where(u + v < 1, a + (b - a) * u + (c - a) * v, d + (c - d) * (1 - u) + (b - d) * (1 - v))
    return (g[j, i] * (1 - u) + g[j, i + 1] * u) * (1 - v) + (g[j + 1, i] * (1 - u) + g[j + 1, i + 1] * u) * v


def ground(x, z):
    return float(at("h", x, z))


props, flora, dropped = [], {}, {}


# Things that lean with their ground; the rest stand upright and go down to the lowest point under them.
LEANS = ("cart", "caravan", "trough", "crop_cabbage", "crop_pumpkin", "fish_rack", "net_rack", "beehives", "cargo_a", "cargo_b", "bench_broad", "fence_farm", "dry_wall", "kitchen_garden", "skiff_rack")
BASES = {}
hanging = []


def rest(piece, x, z, yaw):
    """Height, roll and pitch at which a piece stands on its ground with nothing in the air."""
    if piece not in BASES:
        BASES[piece] = footing.base(MODELS[piece], 1, .05)
    p, a = BASES[piece], math.radians(yaw)
    h = at("h", x + p[:, 0] * math.cos(a) + p[:, 2] * math.sin(a), z - p[:, 0] * math.sin(a) + p[:, 2] * math.cos(a))
    roll = pitch = 0.0
    if piece in LEANS:
        fit = np.linalg.lstsq(np.stack([p[:, 0], p[:, 2], np.ones(len(p))], 1), h, rcond=None)[0]
        roll, pitch = np.clip(np.arctan(fit[:2]), -.35, .35)
    y = float((h - p[:, 1] - p[:, 0] * math.tan(roll) - p[:, 2] * math.tan(pitch)).min())
    y = min(y, ground(x, z))  # pieces with a footing of their own keep it below the ground
    if ground(x, z) - y > .45:
        hanging.append((piece, round(x, 1), round(z, 1), round(ground(x, z) - y, 2)))
    return max(y, ground(x, z) - .8), math.degrees(roll), -math.degrees(pitch)


def prop(piece, x, z, yaw=0.0, y=None, scale=1.0, tilt=0.0, pitch=0.0):
    assert piece in KIT, piece
    if y is None:
        y, tilt, pitch = rest(piece, x, z, yaw)
    props.append([piece, round(float(x), 3), round(float(ground(x, z) if y is None else y), 3), round(float(z), 3), round(float(yaw), 1), scale, round(tilt, 2), round(pitch, 2)])


# --- Built things that are taken: keep plants and lamps out of them ---------------------
TAKEN = []


def claim(piece, x, z, yaw, pad=.6):
    s, c = KIT[piece]["size"], KIT[piece]["centre"]
    a = math.radians(yaw)
    TAKEN.append((x + c[0] * math.cos(a) + c[2] * math.sin(a), z - c[0] * math.sin(a) + c[2] * math.cos(a), s[0] / 2 + pad, s[2] / 2 + pad, a))


def fronts(x, z):
    """Off the buildings themselves and the four metres before them."""
    global TAKEN
    everything, TAKEN = TAKEN, TAKEN[:BUILT]
    ok = clear(x, z, .5)
    TAKEN = everything
    return ok


def under_bridge(x, z):
    """Beneath the grand bridge, where a tree would come up through the deck."""
    return (np.abs(x + 40) < 11) & (z > -374) & (z < -278)


def clear(x, z, pad=0.0):
    x, z = np.asarray(x, float), np.asarray(z, float)
    ok = np.ones(x.shape, bool)
    for cx, cz, hw, hd, a in TAKEN:
        dx, dz = x - cx, z - cz
        u, v = dx * math.cos(a) - dz * math.sin(a), dx * math.sin(a) + dz * math.cos(a)
        ok &= ~((np.abs(u) < hw + pad) & (np.abs(v) < hd + pad))
    return ok


for b in L["buildings"]:  # out in the woods, a clearing round each
    claim(b["piece"], b["at"][0], b["at"][2], b["yaw"], 2.6 if b["district"] == "wilds" else .6)
    # Nothing grows or lies within four metres of its front, where a door may be.
    size, mid, turn = KIT[b["piece"]]["size"], KIT[b["piece"]]["centre"], math.radians(b["yaw"])
    out = mid[2] + size[2] / 2 + 2
    TAKEN.append((b["at"][0] + mid[0] * math.cos(turn) + out * math.sin(turn), b["at"][2] - mid[0] * math.sin(turn) + out * math.cos(turn), size[0] / 2, 2.2, turn))
    for x, _, z, yaw, wide, *_ in KIT[b["piece"]].get("doors", []):
        face = turn + math.radians(yaw)
        x, z = b["at"][0] + x * math.cos(turn) + z * math.sin(turn) + 2 * math.sin(face), b["at"][2] - x * math.sin(turn) + z * math.cos(turn) + 2 * math.cos(face)
        TAKEN.append((x, z, max(wide / 2, 1.25), 2.2, face))
BUILT = len(TAKEN)
for row in STALLS + PIECES:
    claim(row[0], *row[1:4]) if row[0] != "quarter_gate" else None
    prop(*row)

# --- Harbor ---------------------------------------------------------------------------------
quay = np.array(L["quay"])
QY = .92
run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(quay, axis=0).T))])


def along(line, run, d):
    return np.array([np.interp(d, run, line[:, 0]), np.interp(d, run, line[:, 1])])


n = int(run[-1] / 7.8)
for i in range(n):
    a, b = along(quay, run, run[-1] * i / n), along(quay, run, run[-1] * (i + 1) / n)
    m = (a + b) / 2
    prop("quay", m[0] + .35, m[1], math.degrees(math.atan2(b[1] - a[1], -(b[0] - a[0]))), QY)
for z in (92, 104, 126, 140, 156):
    p = along(quay, run, np.interp(z, quay[:, 1], run))
    prop("lamp_harbor", p[0] - .9, p[1], 0, QY)
p = along(quay, run, np.interp(144.5, quay[:, 1], run))
prop("harbor_crane", p[0] - 3.6, p[1], 90, QY)
claim("harbor_crane", p[0] - 3.6, p[1], 90)
for deg in (100, 330):  # fishing stands reach from the bank out over the pond
    a = math.radians(deg)
    prop("pond_jetty", POND[0] + math.cos(a) * (POND[2] - 2.2), POND[1] + math.sin(a) * (POND[2] - 2.2), math.degrees(math.atan2(-math.cos(a), -math.sin(a))), L["pond"][1] + .05)
boats, cog = [], []
for z, k, cross in PIERS:
    x0 = float(np.interp(z, quay[:, 1], quay[:, 0]))
    for i in range(k):
        prop("pier", x0 + 3 + i * 6, z, 90, QY)
        if i % 2 == 1:
            prop("lamp_harbor", x0 + 3 + i * 6, z + 1.35, 180, QY)
    end = x0 + k * 6
    if cross:
        for s in (-1, 0, 1):
            prop("pier", end + 1.5, z + s * 6, 0, QY)
        prop("cog", end - 14, z + 5.3, 90, WATER)
        prop("cargo_a", end + 1.5, z + 6, 30, QY)
        prop("rope_spool", end + 1.8, z - 6.6, 0, QY)
    for i in range(k):
        s = -1 if i % 2 else 1
        if not (cross and s > 0):
            boats.append([["rowboat", "sailboat_teal", "fisher", "sailboat_red", "rowboat", "red_boat"][(i + int(z)) % 6], round(x0 + 4 + i * 6, 2), round(z + s * 3.2, 2), 90 if i % 2 else -90])
for x, z, yaw in ((10, 78, 160), (8, 176, 30), (12, 209, 70), (30, 120, 200), (55, 150, 20), (70, 84, 110), (44, 60, 250)):
    boats.append([["fisher", "sailboat_teal", "rowboat", "sailboat_red"][len(boats) % 4], x, z, yaw])

# --- Lamps, benches and bunting along roads where people live ------------------------------------


ways = [np.array(v)[:, [0, 2]] for v in L["roads"].values()]


def in_the_way(x, z):
    """Whether something set here would stand in a road or at the foot or head of a stair."""
    if abs(x + 62) < 7.5 and any(foot - 34 < z < foot + 13 for foot in (-423, -504, -593)):
        return True
    for w in ways:
        a, d = w[:-1], np.diff(w, axis=0)
        t = np.clip(((np.array([x, z]) - a) * d).sum(1) / np.maximum((d * d).sum(1), 1e-9), 0, 1)
        if np.hypot(*(a + d * t[:, None] - (x, z)).T).min() < 1.9:
            return True
    return False


def lay(road, piece, every, off, start=6, skip=lambda x, z: False, alternate=True, yaw_add=0, keep=True):
    line = np.array(L["roads"][road])[:, [0, 2]]
    r = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))])
    d, side = start, 1
    while d < r[-1] - 3:
        p, q = along(line, r, d), along(line, r, d + 1)
        t = (q - p) / max(np.hypot(*(q - p)), 1e-6)
        nrm = np.array([-t[1], t[0]]) * side
        c = p + nrm * off
        level = np.ptp(at("h", c[0] + np.array([-.6, .6, 0, 0]), c[1] + np.array([0, 0, -.6, .6])))
        if not skip(*c) and not in_the_way(*c) and (not keep or bool(clear(c[0], c[1], .3))) and level < .4:
            prop(piece, c[0], c[1], math.degrees(math.atan2(-nrm[0], -nrm[1])) + yaw_add)
        d += every
        side = -side if alternate else side


lay("promenade", "lamp_quarter", 13, 4.3, 5)
lay("quarter_road", "lamp_quarter", 19, 3.2, 8)
lay("south_gate", "lamp_harbor", 13, 2.6, 26)
for x, z in ((-172, 54), (-132, 54), (-172, 90), (-132, 90), (-152, 58), (-152, 86)):
    prop("lamp_quarter", x, z)
for road in ("gate_street", "upper_west", "upper_east", "upper_north"):
    lay(road, "lamp_upper", 15, 4.0 if road == "gate_street" else 3.3, 7)
for road in ("west_ramp", "east_ramp", "north_ramp"):
    lay(road, "lamp_upper", 18, 3.3, 9, alternate=False)
for x, z in ((-86, -604), (-38, -604), (-92, -650), (-32, -650), (-46, -660), (-78, -660)):
    prop("lamp_upper", x, z)
for z in (86, 110, 134):
    prop("bunting", -19, z, 0, ground(-19, z) + 4.7)
for x in (-164, -140):
    prop("bunting", x, 72, 0, ground(x, 72) + 4.7)
for x, z in ((-52, -372 - 8), (-28, -380), (-76, -494), (-48, -494), (-76, -470), (-48, -470), (-74, -628), (-50, -628), (-70, -550), (-54, -550)):
    prop("banner_pole", x, z)

# --- City walls, stairs, gardens, aqueduct ---------------------------------------------------------
STAIRS = [("stair_market", -62, -423, 38.0), ("stair_scholars", -62, -504, 49.0), ("stair_bell", -62, -593, 62.0)]
for piece, x, z, y in STAIRS:
    prop(piece, x, z, 0, y)
crossing = [np.array(L["roads"][r])[:, [0, 2]] for r in ("west_ramp", "east_ramp", "north_ramp", "gate_street")]


def crosses(a, b):
    """Whether a road passes through the wall from a to b."""
    for line in crossing:
        p, q = line[:-1], line[1:]
        d1, d2 = b - a, q - p
        den = d1[0] * d2[:, 1] - d1[1] * d2[:, 0]
        den = np.where(np.abs(den) < 1e-9, 1e-9, den)
        w = p - a
        t = (w[:, 0] * d2[:, 1] - w[:, 1] * d2[:, 0]) / den
        u = (w[:, 0] * d1[1] - w[:, 1] * d1[0]) / den
        if np.any((t > -.25) & (t < 1.25) & (u >= 0) & (u <= 1)):
            return True
    return False


for i, (name, x, z, hw, hd, y, _) in enumerate(TERRACES):
    for nx, nz, length, off, yaw in ((0, 1, hw, hd, 0), (1, 0, hd, hw, 90), (-1, 0, hd, hw, -90), (0, -1, hw, hd, 180)):
        if nz == -1 and i < 3:
            continue  # the next terrace rises there
        n = round(length * 2 / 8)
        for k in range(n):
            c = -length + (k + .5) * length * 2 / n
            px, pz = x + (c if nz else nx * (off + .2)), z + (c if nx else nz * (off + .2))
            if nz == 1 and (abs(px + 62) < 7.5 + (0 if i else -99)):
                continue
            if i == 0 and nz == 1 and abs(px + 40) < 9:
                continue
            e = np.array([4.0 * abs(nz), 4.0 * abs(nx)])
            if crosses(np.array([px, pz]) - e, np.array([px, pz]) + e):
                continue
            # where one terrace runs into the next, the higher ground is the wall
            if ground(px + nx * 3, pz + nz * 3) > y - .5:
                continue
            prop("terrace_wall", px, pz, yaw, y, round(length * 2 / n / 8, 4))
AQ = 72.0
for k in range(9):
    x = -154 - k * 12
    low = ground(x, -560)
    y = AQ
    while y > low + 1:
        prop("aqueduct", x, -560, 0, y)
        y -= 25.4
falls = [[-147.6, AQ + .6, -560, 90, 1.5, ground(-146, -560) + .5]]  # x, top, z, facing, width, foot
prop("fountain_small", -145.6, -560, 0)

rng = np.random.default_rng(77)
for name, x, z, hw, hd, y, _ in TERRACES:  # beds and clipped shrubs on the grass
    tries = 0
    done = 0
    while done < (18 if hw > 60 else 8) and tries < 900:
        tries += 1
        px, pz = x + rng.uniform(-hw + 5, hw - 5), z + rng.uniform(-hd + 4, hd - 4)
        if abs(px + 62) > 9 and at("flag_m", px, pz) < .1 and at("road", px, pz) > 4.2 and clear(px, pz, 2.6):
            yaw = rng.choice([0, 90])
            prop("planter", px, pz, yaw)
            claim("planter", px, pz, yaw, .5)
            done += 1

prop("grand_bridge", -40, -326, 0, 0.0)

# --- Farms: fences and crops ------------------------------------------------------------------------
crops = []
ROWS = {"wheat", "sunflower", "flax"}


def fence(x, z, w, d, yaw, gate=1):
    a = math.radians(yaw)
    for nx, nz, ln, off in ((0, 1, w, d / 2 + 1.2), (0, -1, w, d / 2 + 1.2), (1, 0, d, w / 2 + 1.2), (-1, 0, d, w / 2 + 1.2)):
        n = max(1, round((ln + 2.4) / 4))
        for k in range(n):
            if k == n // 2 and (nz == gate or nx):
                continue
            c = -(ln + 2.4) / 2 + (k + .5) * (ln + 2.4) / n
            u, v = (c, nz * off) if nz else (nx * off, c)
            px, pz = x + u * math.cos(a) + v * math.sin(a), z - u * math.sin(a) + v * math.cos(a)
            if at("road", px, pz) < 2.2 or not clear(px, pz, .8):
                continue
            yy = yaw + (0 if nz else 90)
            prop("fence_farm", px, pz, yy)


for crop, x, z, w, d, yaw in FIELDS:
    fence(x, z, w, d, yaw)
    if crop in ROWS:
        crops.append([crop, x, z, w, d, yaw])
    elif crop in ("cabbage", "pumpkin"):
        a = math.radians(yaw)
        for i in range(int(w / 2.1)):
            for j in range(int(d / 2.1)):
                u, v = -w / 2 + 1.2 + i * 2.1, -d / 2 + 1.2 + j * 2.1
                px, pz = x + u * math.cos(a) + v * math.sin(a), z - u * math.sin(a) + v * math.cos(a)
                if at("road", px, pz) > 1.6 and clear(px, pz, .5):
                    prop("crop_" + crop, px, pz, yaw + 90 * int(R.integers(0, 2)) * 2)
for x, z, w, d in PASTURE:
    fence(x, z, w, d, 0)

# --- Dry-stone walls along the lanes, broken where people and carts turn off ---------------------------
for road, start, stop, off in (("farm_road", 14, 190, 4.2), ("orchard_track", 20, 200, 3.6), ("south_road", 60, 330, 4.8), ("quarter_to_farms", 60, 150, 4.0), ("wilds_south", 60, 150, 3.8)):
    line = np.array(L["roads"][road])[:, [0, 2]]
    r = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))])
    for side in (-1, 1):
        for i, d in enumerate(np.arange(start, min(stop, r[-1] - 6), 4.0)):
            if math.sin(d * .045 + side * 1.7) < .25:
                continue
            p, q = along(line, r, d), along(line, r, d + 1)
            t = (q - p) / np.hypot(*(q - p))
            c = p + np.array([-t[1], t[0]]) * side * off
            u = np.stack([c - t * 2, c, c + t * 2])
            if at("road", u[:, 0], u[:, 1]).min() < 1.2 or not clear(u[:, 0], u[:, 1], 1.0).all() or at("field_m", u[:, 0], u[:, 1]).max() > .05:
                continue
            yaw = math.degrees(math.atan2(-t[1], t[0]))
            if ground(*c) - rest("dry_wall", c[0], c[1], yaw)[0] < .4:
                prop("dry_wall", c[0], c[1], yaw)

# --- Footbridges where paths meet the stream ----------------------------------------------------------
stream = np.array(L["stream"])
for road in ("wilds_ruins", "wilds_cave", "wilds_east"):
    line = np.array(L["roads"][road])
    d = np.hypot(line[:, None, 0] - stream[None, :, 0], line[:, None, 2] - stream[None, :, 2])
    i, j = np.unravel_index(np.argmin(d), d.shape)
    if d[i, j] < 3 and np.hypot(line[i, 0] - POND[0], line[i, 2] - POND[1]) > POND[2] + 6:
        a, b = line[max(i - 2, 0)], line[min(i + 2, len(line) - 1)]
        yaw = math.degrees(math.atan2(b[0] - a[0], b[2] - a[2]))
        t = math.radians(yaw)
        y = min(ground(line[i, 0] + s * 4.4 * math.sin(t), line[i, 2] + s * 4.4 * math.cos(t)) for s in (-1, 1))  # no step up at either end
        prop("footbridge", line[i, 0], line[i, 2], yaw, y - .18)
        print("footbridge on", road)

# --- Everything built so far keeps plants out of it ------------------------------------------------------
for q in props:
    if q[0] in ("bunting", "pier", "quay") or q[0].startswith("crop_") or q[0] in {row[0] for row in STALLS + PIECES}:
        continue
    claim(q[0], q[1], q[3], q[4], {"fence_farm": .3, "dry_wall": .2, "terrace_wall": .8, "grand_bridge": 2.0}.get(q[0], .6))
for piece, x, z, y in STAIRS:  # and the flights stay open at both ends
    TAKEN.append((x, z - 14, 8.5, 21, 0.0))

# --- Rock ----------------------------------------------------------------------------------------------
# Creatures and camps keep their ground; every den and herd is read from the game itself.
from rock_places import Rocks  # noqa: E402
import glob  # noqa: E402
import re  # noqa: E402
keep = [(x, z, r) for x, z, r, *_ in CLEARINGS + CAMPS] + [(GLADE[0], GLADE[1], 26)]
for path in glob.glob(os.path.join(ROOT, "game", "foes", "*.gd")):
    keep += [(float(a), float(b), max(float(c or 6), 6) + 3) for a, b, c in re.findall(r"x = (-?[\d.]+), z = (-?[\d.]+)(?:, roam = ([\d.]+))?", open(path).read())]
homes = json.load(open(os.path.join(ROOT, "game", "wildlife", "homes", "bellhaven.json")))
keep += [(h["x"], h["z"], 7) for h in homes["herds"]] + [(h["x"], h["z"], 12) for h in homes["giants"]]
rocks = Rocks(WORK, (X0, Z0), at, clear, keep)
rocks.slopes(H, 3.0)


def seeds(step, seed, ok, share):
    r = np.random.default_rng(seed)
    x, z = np.meshgrid(np.arange(X0 + 12, X1 - 12, step), np.arange(Z0 + 12, Z1 - 12, step))
    x, z = (x + r.uniform(-.5, .5, x.shape) * step).ravel(), (z + r.uniform(-.5, .5, z.shape) * step).ravel()
    m = ok(x, z) & (r.random(len(x)) < share(x, z))
    order = r.permutation(int(m.sum()))
    return x[m][order], z[m][order]


# Three spots chosen by hand: an arch over the ruins path, one the lake has cut, and a
# pair of spires where the gorge opens.
line = np.array(L["roads"]["wilds_ruins"])[:, [0, 2]]
best = None
for i in range(8, len(line) - 8):
    d = line[i + 4] - line[i - 4]
    yaw = math.atan2(d[0], d[1])
    side = np.array([math.cos(yaw), -math.sin(yaw)])
    legs = np.stack([line[i] + side * o for o in (-8, -5.5, 5.5, 8)])
    bend = np.abs((line[i - 6:i + 7] - line[i]) @ side).max()
    level = np.ptp(at("h", legs[:, 0], legs[:, 1]))
    if at("fresh_d", *line[i]) > 14 and min(math.hypot(line[i][0] - a, line[i][1] - b) - c for a, b, c in keep) > 13 and clear(legs[:, 0], legs[:, 1], 2.5).all():
        score = level + bend * 1.5 - at("forest", *line[i])
        if best is None or score < best[0]:
            best = (score, i, yaw)
_, i, yaw = best
rocks.lone("arch_a", line[i][0], line[i][1], 1.0, yaw, sink=.9, must=True)
taken = rocks.taken.pop()  # its two legs, not the way between them
for o in (-7.8, 8.0):
    rocks.taken.append((line[i][0] + o * math.cos(yaw), line[i][1] - o * math.sin(yaw), 3.6, 5.2, yaw))
print("arch over the ruins path at", line[i].round(1), "score", round(best[0], 2))
tries = sorted(((abs(at("h", x, z) + 2.2) + .02 * math.hypot(x - 286, z + 64), x, z) for x in np.arange(262, 330, 3.0) for z in np.arange(-100, -30, 3.0)))
_, x, z = tries[0]
rocks.lone("arch_a", x, z, 1.25, math.radians(70), sink=.2, wet=True, must=True)
print("sea arch at", round(x), round(z))
# Stacks: what is left of each headland, further out and lower each time.
r = np.random.default_rng(67)
for a, b, wide in HEADLANDS:
    out = np.array(b, float) - a
    out /= np.hypot(*out)
    for k in range(7):
        x, z = np.array(b) + out * r.uniform(4, 30 + 9 * k ** .5) + np.array([-out[1], out[0]]) * r.normal(0, wide * .8)
        if -4.2 < at("h", x, z) < .4:
            rocks.lone(str(r.choice(["stack_a", "spire_b", "stack_a", "spire_a"])), x, z, r.uniform(.45, 1.05), sink=.1, wet=True, space=9)
# Spires at the ends of spurs and over the falls, in twos and threes.
round_ = gaussian_filter(H, 5) - gaussian_filter(H, 16)
x, z = seeds(15, 71, lambda x, z: (map_coordinates(round_, [z - Z0, x - X0], order=1) > 1.7) & (at("rocky", x, z) > .3) & (at("h", x, z) < 120) & (at("slope", x, z) < 1.3), lambda x, z: .3)
stood = 0
for a, b in zip(x, z):
    if stood < 34 and rocks.lone(str(r.choice(["spire_a", "spire_b", "spire_c", "stack_a"], p=[.35, .3, .2, .15])), a, b, r.uniform(.7, 1.25), space=34, sink=.8):
        stood += 1
        for _ in range(int(r.integers(1, 4))):
            t = r.uniform(0, math.tau)
            rocks.lone(str(r.choice(["spire_b", "stack_a", "spire_a"])), a + math.cos(t) * r.uniform(6, 10), b + math.sin(t) * r.uniform(6, 10), r.uniform(.4, .75), space=4.5, sink=.7)
# Cliffs: seeds where the land is steep and stony, first the ones nearest where people walk.
broad = np.hypot(rocks.gx, rocks.gz)
steep = lambda x, z: map_coordinates(broad, [z - Z0, x - X0], order=1)
x, z = seeds(9, 73, lambda x, z: (steep(x, z) > .62) & ((at("rocky", x, z) > .25) | (steep(x, z) > .95)) & (at("h", x, z) < 175), lambda x, z: .16 + .5 * np.exp(-np.maximum(at("road", x, z), 0) / 45))
walls = rocks.cliffs(x, z)
# Outcrops low on open hillsides: one bed showing through the turf.
x, z = seeds(19, 79, lambda x, z: (steep(x, z) > .3) & (steep(x, z) < .62) & (at("inland", x, z) > 8) & (at("forest", x, z) < .7), lambda x, z: .2)
for a, b in zip(x, z):
    got = rocks.cliff_at(a, b, ("ledge_b", "ledge_a"))
    if got is None:
        gx, gz = rocks.fall(a, b)
        got = ("ledge_b", r.uniform(.6, .9), float(at("h", a - gx * 3, b - gz * 3)) - .5, math.atan2(-gx, -gz), 0)
    if rocks.apart(a, b, 16) and rocks.fits(got[0], a, b, got[3], got[1] * .8):
        rocks.put(got[0], a, got[2] - .5, b, got[3], got[1] * .8, room=8)
# Slabs on worn hilltops and beside the higher paths.
x, z = seeds(13, 83, lambda x, z: (at("slope", x, z) < .4) & (map_coordinates(round_, [z - Z0, x - X0], order=1) > .5) & (at("inland", x, z) > 12) & (at("forest", x, z) < .75), lambda x, z: .22)
for a, b in zip(x, z):
    if rocks.lying(str(r.choice(["slab_a", "slab_b"])), a, b, r.uniform(.6, 1.2)) and r.random() < .5:
        t = r.uniform(0, math.tau)
        rocks.lying("slab_b", a + 6 * math.cos(t), b + 6 * math.sin(t), r.uniform(.4, .8))
# Stones along the lake and the rivers, crowding below bluffs and thinning over sand.
x, z = seeds(4.2, 89, lambda x, z: ((np.abs(at("inland", x, z) - .4) < 1.8) | (np.abs(at("fresh_d", x, z) - .4) < 1.1)) & (at("h", x, z) > -2.2), lambda x, z: .06 + .34 * np.clip(steep(x, z) - .1, 0, 1) + .1 * (np.sin(x * .05) + np.sin(z * .043) > .6))
for a, b in zip(x, z):
    rocks.lying(str(r.choice(["stones_a", "stones_b"])), a, b, r.uniform(.55, 1.25), wet=True, sink=.18)
TAKEN += rocks.taken
L["rocks"] = {k: len(v) for k, v in rocks.rows.items()}
L["rock_boxes"] = [[round(float(v), 2) for v in t] for t in rocks.taken]
for k, v in rocks.rows.items():
    np.array(v, "<f4").tofile(os.path.join(WORK, f"rocks_{k}.bin"))
print("rocks:", L["rocks"], sum(L["rocks"].values()), "with", walls, "in cliffs")

# --- Plants --------------------------------------------------------------------------------------------


def grid(step, seed):
    r = np.random.default_rng(seed)
    x, z = np.meshgrid(np.arange(X0 + 3, X1 - 3, step), np.arange(Z0 + 3, Z1 - 3, step))
    x, z = x + r.uniform(-.46, .46, x.shape) * step, z + r.uniform(-.46, .46, z.shape) * step
    return x.ravel(), z.ravel(), r


def put(kind, x, z, scale, r, sink=.06, shade=(.5, .5, .5), spread=.07, placed=False):
    if not len(x):
        return
    x, z, scale = (np.broadcast_to(np.asarray(v, float), np.shape(x)).copy() for v in (x, z, scale))
    yaw, w = r.uniform(0, math.tau, len(x)), r.uniform(-1, 1, len(x)) * spread
    basis, y, keep = footing.seat(kind, x, z, scale, yaw, lambda a, b: at("h", a, b), MODELS)
    # Room for all of it, not only for its middle. What was placed by hand is meant to be there.
    keep &= placed | ((at("cobble_m", x, z) < .25) & (at("flag_m", x, z) < .25))  # nothing pushes up through paving
    reach = footing.RULES[kind][5] * scale
    rock = kind in footing.ROCKS
    keep &= placed or clear(x, z, np.minimum(reach, 4.5) if kind in footing.TRUNK or rock else .35)
    if rock:
        keep &= at("h", x, z) < 74  # the high faces are bare: loose stones there read as specks
        keep &= (at("road", x, z) > reach + .6) & (at("core_d", x, z) > reach)
        keep &= (at("city", x + reach, z) < 0) & (at("city", x - reach, z) < 0) & (at("city", x, z + reach) < 0) & (at("city", x, z - reach) < 0)
    dropped[kind] = dropped.get(kind, 0) + int((~keep).sum())
    row = np.concatenate([np.concatenate([basis, np.stack([x, y - sink * scale * (.3 if rock else 1), z], 1)[:, :, None]], 2).reshape(-1, 12),
                          np.stack([shade[0] + w, shade[1] + w * .2, shade[2] - w * .6, np.ones(len(x))], 1)], 1).astype("<f4")[keep]
    flora.setdefault(kind, []).append(row)


def pasture(x, z):
    """Grazing keeps the pastures open, and a giant its glade."""
    inside = np.zeros(np.shape(x), bool)
    for px, pz, w, d in PASTURE:
        inside |= (abs(x - px) < w / 2 + 2) & (abs(z - pz) < d / 2 + 2)
    gx, gz, gw, gd = GLADE
    for cx, cz, r, *_ in CLEARINGS[:5] + [(x, z, r + 3) for x, z, r in CAMPS]:
        inside |= np.hypot(x - cx, z - cz) < r
    return inside | (((x - gx) / gw) ** 2 + ((z - gz) / gd) ** 2 < 1)


base = lambda x, z: ~pasture(x, z) & (at("h", x, z) > .7) & (at("core_d", x, z) > 1.5) & (at("inland", x, z) > 2.5) & (at("open_", x, z) > 2.6) & (at("city", x, z) < 0) & (at("field_m", x, z) < .05) & (at("sd", x, z) > 3) & (at("fresh_d", x, z) > 1.6) & clear(x, z, 1.4) & ~under_bridge(x, z)
# The oldest trees come first, each with room about it and the wood drawn back from it.
wave = lambda x, z, k, o: np.sin(x * k + o + 1.7 * np.sin(z * k * .61 + o)) * np.sin(z * k * .83 + 2.1 * o + 1.3 * np.sin(x * k * .47))
age = lambda x, z: np.clip(.5 + .62 * wave(x, z, .017, 1.3) + .22 * wave(x, z, .043, 4.0), 0, 1)
x, z, r = grid(11, 3)
order = r.permutation(len(x))
x, z = x[order], z[order]
ok = base(x, z) & (at("forest", x, z) > .3) & (at("slope", x, z) < .42) & (at("h", x, z) < 78) & (age(x, z) > .52) & (at("road", x, z) > 4.5) & clear(x, z, 4)
old = []
for a, b in zip(x[ok], z[ok]):
    if len(old) < 64 and all(math.hypot(a - p, b - q) > 30 for p, q in old):
        old.append((a, b))
old = np.array(old)
put("oak_ancient", old[:, 0], old[:, 1], r.uniform(.8, 1.12, len(old)), r, shade=(.52, .5, .46))
ancient = flora["oak_ancient"][0][:, [3, 11]]
for a, b in ancient:
    TAKEN.append((a, b, 2.2, 2.2, 0.0))
from_old = lambda x, z: np.min(np.hypot(x[:, None] - ancient[None, :, 0], z[:, None] - ancient[None, :, 1]), 1)
print("ancient oaks:", len(ancient))
# Trees that fell or died standing, more of them where the wood is old.
x, z, r = grid(17, 4)
f, w = at("forest", x, z), age(x, z)
ok = base(x, z) & (f > .3) & (from_old(x, z) > 9) & (at("h", x, z) < 110)
roll = r.random(len(x))
for kind, m, room in (("trunk_fallen", roll < .05 + .16 * w, 4.0), ("snag", (roll > .5) & (roll < .53 + .06 * w), .9)):
    m = ok & m & clear(x, z, room + .5) & (at("road", x, z) > room + 1.5)
    put(kind, x[m], z[m], r.uniform(.75, 1.15, m.sum()), r)
    for row in flora[kind][-1]:
        TAKEN.append((row[3], row[11], room, room if room < 2 else 1.6, math.atan2(row[2], row[0])))
x, z, r = grid(6.4, 5)
f, sl, y = at("forest", x, z), at("slope", x, z), at("h", x, z)
ok = base(x, z) & (sl < 1.15)
w = age(x, z)
glade = np.clip(wave(x, z, .052, 2.2) * 1.6 - .75, 0, 1)  # light falls in here and there
dense = r.random(len(x)) < f * (.92 - .34 * w) * (1 - glade)
ok &= from_old(x, z) > 7.5
lone = (r.random(len(x)) < .05) & (f < .3) & (at("inland", x, z) > 9)
hedge = (r.random(len(x)) < .5) & (at("road", x, z) > 3) & (at("road", x, z) < 7) & (f > .05) & (z > 0)
pick = ok & (dense | lone | hedge) & (y < 150)
x, z, y, sl, f, w = x[pick], z[pick], y[pick], sl[pick], f[pick], w[pick]
roll, wood = r.random(len(x)), at("woods", x, z)
cold = np.clip((y - 40) / 60, 0, 1) + np.clip(sl - .35, 0, .6) + .35 * (z < -150)
pine = roll < .1 + .75 * cold
wet = (at("fresh_d", x, z) < 14) & (y < 70)
willow = ~pine & wet & (r.random(len(x)) < .45)
birch = ~pine & ~willow & (roll > (.86 - .3 * (f < .5)))
maple = ~pine & ~willow & ~birch & (np.sin(x * .021 + z * .013) + wood > .1)
oak = ~(pine | willow | birch | maple)
for kind, m, lo, hi in (("pine", pine, .55, 1.75), ("willow", willow, .8, 1.2), ("birch", birch, .65, 1.25), ("maple", maple, .6, 1.5), ("oak", oak, .65, 1.6)):
    # A stand is of an age: young ones slight and close, old ones tall and apart.
    t = np.clip(.75 * w[m] + .25 * r.random(m.sum()) + .12 * (f[m] > .7), 0, 1)
    put(kind, x[m], z[m], (lo + (hi - lo) * t) * r.uniform(.92, 1.08, m.sum()), r)
ox, oz, ow, od, oyaw = ORCHARD
u, v = np.meshgrid(np.arange(-ow / 2 + 3, ow / 2 - 2, 7), np.arange(-od / 2 + 3, od / 2 - 2, 7))
a = math.radians(oyaw)
u, v = u.ravel(), v.ravel()
x, z = ox + u * math.cos(a) + v * math.sin(a), oz - u * math.sin(a) + v * math.cos(a)
m = (at("road", x, z) > 2) & clear(x, z, 1)
put("oak", x[m], z[m], r.uniform(.5, .62, m.sum()), r, shade=(.56, .5, .42))
# Avenues and garden trees in the city; lone trees in the town.
city_trees = []
for name, tx, tz, hw, hd, ty, _ in TERRACES:
    k = 0
    for _ in range(1500):
        px, pz = tx + rng.uniform(-hw + 4, hw - 4), tz + rng.uniform(-hd + 4, hd - 4)
        if k < (26 if hw > 60 else 10) and abs(px + 62) > 10 and at("flag_m", px, pz) < .15 and at("road", px, pz) > 4.4 and clear(px, pz, 2.2) and all(math.hypot(px - q[0], pz - q[1]) > 7 for q in city_trees):
            city_trees.append((px, pz))
            k += 1
t = np.array(city_trees)
sel = r.random(len(t))
put("birch", t[sel < .3, 0], t[sel < .3, 1], r.uniform(.8, 1.0, (sel < .3).sum()), r)
put("oak", t[(sel >= .3) & (sel < .55), 0], t[(sel >= .3) & (sel < .55), 1], r.uniform(.6, .8, ((sel >= .3) & (sel < .55)).sum()), r)
put("shrub_blossom", t[sel >= .55, 0], t[sel >= .55, 1], r.uniform(1.3, 2.0, (sel >= .55).sum()), r)
# Under-storey
x, z, r = grid(4.7, 9)
f = at("forest", x, z)
ok = base(x, z) & (at("slope", x, z) < .9) & (at("h", x, z) < 110)
roll = r.random(len(x))
edge = np.clip(1 - np.abs(f - .45) * 2.4, 0, 1)
for kind, m, lo, hi in (("shrub_green", roll < .10 * f + .10 * edge, .7, 1.3), ("shrub_ember", (roll > .3) & (roll < .3 + .07 * edge + .02 * f), .7, 1.2),
                        ("shrub_blossom", (roll > .5) & (roll < .5 + .035 * (f < .3) * (z > -20)), .7, 1.2)):
    m = ok & m
    put(kind, x[m], z[m], r.uniform(lo, hi, m.sum()), r)
for kind, m, lo, hi in (("fern", (roll > .55) & (roll < .55 + .3 * f), .8, 1.5), ("mushrooms", (roll > .9) & (roll < .9 + .02 * f), .4, .9), ("stump", (roll > .93) & (roll < .93 + .008 * f), .8, 1.3),
                        ("hollow_log", (roll > .95) & (roll < .95 + .008 * f), .9, 1.4)):
    m = ok & m
    put(kind, x[m], z[m], r.uniform(lo, hi, m.sum()), r)
# The floor of the wood: great ferns where it is damp, bracken where it dries out,
# seedlings where light comes in, and what the trees let fall under them.
x, z, r = grid(3.1, 11)
f, w = at("forest", x, z), age(x, z)
near = from_old(x, z)
ok = base(x, z) & (at("slope", x, z) < .8) & (at("h", x, z) < 92) & (at("road", x, z) > 1.2)
damp, patch = at("moist", x, z), .5 + .5 * wave(x, z, .11, .7)
light = np.clip(wave(x, z, .052, 2.2) * 1.6 - .5, 0, 1) + np.clip(1 - np.abs(f - .4) * 3, 0, 1) * .6
roll = r.random(len(x))
for kind, m, lo, hi in (("fern_great", roll < f * patch ** 2 * (.10 + .34 * damp + .10 * w), .65, 1.25), ("bracken", (roll > .3) & (roll < .3 + .22 * (1 - patch) ** 2 * (1 - damp) * (f > .15)), .7, 1.3),
                        ("sapling_maple", (roll > .5) & (roll < .5 + .045 * light * (f > .1)), .5, 1.25), ("sapling_birch", (roll > .56) & (roll < .56 + .04 * light * (f > .1)), .5, 1.2),
                        ("branches", (roll > .62) & (roll < .62 + .06 * f), .7, 1.3), ("roots", (roll > .7) & (roll < .7 + .03 * f * w + .25 * (near < 6)), .7, 1.25),
                        ("stones_moss", (roll > .96) & (roll < .96 + .035 * f * (.4 + damp)), .6, 1.7)):
    m = ok & m
    put(kind, x[m], z[m], r.uniform(lo, hi, m.sum()), r)
# Flat stones laid along the wild paths where they run wet or worn.
r = np.random.default_rng(19)
for road in ("wilds_east", "wilds_ruins", "giants_path", "wilds_cave", "wilds_south"):
    line = np.array(L["roads"][road])[:, [0, 2]]
    run_ = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))])
    d = np.arange(6, run_[-1] - 6, 1.9)
    d = d[(np.sin(d * .07 + len(road)) + .9 * at("moist", *np.stack([along(line, run_, v) for v in d]).T) > .55)]
    p = np.stack([along(line, run_, v) for v in d]) + r.uniform(-.25, .25, (len(d), 2))
    m = (at("fresh_d", p[:, 0], p[:, 1]) > 3) & clear(p[:, 0], p[:, 1], .3)
    put("path_stones", p[m, 0], p[m, 1], r.uniform(.75, 1.0, m.sum()), r, sink=.02, placed=True)
# Stone where the land breaks
x, z, r = grid(8.5, 13)
sl = at("slope", x, z)
ok = (at("core_d", x, z) > 2) & (at("open_", x, z) > 2) & (at("city", x, z) < 0) & (at("field_m", x, z) < .05) & clear(x, z, 1.5) & ~under_bridge(x, z) & (at("inland", x, z) > -3)
roll = r.random(len(x))
near_water = (np.abs(at("inland", x, z)) < 3) | ((at("fresh_d", x, z) < 3.4) & (at("fresh_d", x, z) > -.6))
for kind, m, lo, hi in (("crag", (sl > .55) & (roll < .16), .8, 1.9), ("boulder_c", (roll > .4) & (roll < .4 + .06 * (sl > .3) + .012), .7, 1.6), ("boulder_a", (roll > .6) & (roll < .62 + .25 * near_water), .5, 1.2),
                        ("boulder_b", (roll > .88) & (roll < .895 + .1 * near_water), .6, 1.3), ("gold_vein", (roll > .985) & (sl > .4), .8, 1.2)):
    m = ok & m
    put(kind, x[m], z[m], r.uniform(lo, hi, m.sum()), r, sink=.25)
# What the cliffs let fall lies in fans at their feet, small stones furthest out.
x, z, r = grid(3.4, 37)
over = map_coordinates(maximum_filter(F["slope"], 15), [z - Z0, x - X0], order=0)
sl = at("slope", x, z)
fan = (over > 1.35) & (sl < .75) & (sl > .12) & (at("core_d", x, z) > 4) & (at("open_", x, z) > 2) & (at("city", x, z) < -100) & (at("fresh_d", x, z) > -.5) & (at("inland", x, z) > -1) & (np.sin(x * .061 + 1) + np.sin(z * .053) > -.5)
roll = r.random(len(x))
for kind, m, lo, hi in (("boulder_a", roll < .07, .3, .8), ("boulder_b", (roll > .2) & (roll < .36), .25, .7), ("boulder_c", (roll > .5) & (roll < .512), .4, .8), ("fern", (roll > .6) & (roll < .66) & (at("h", x, z) < 80) & (at("fresh_d", x, z) > 1.6), .7, 1.2)):
    m = fan & m
    put(kind, x[m], z[m], r.uniform(lo, hi, m.sum()), r, sink=.2)
# The damp side of a bank: ferns, mushrooms and blossom crowd in, and wood the water left.
x, z, r = grid(2.9, 41)
fd = at("fresh_d", x, z)
damp = base(x, z) & (fd > 2.2) & (fd < 7) & (at("slope", x, z) < .8) & (at("h", x, z) < 75) & (np.sin(x * .13) + np.sin(z * .11 + 2) > -.4)
roll = r.random(len(x))
for kind, m, lo, hi in (("fern", roll < .2, .7, 1.35), ("shrub_green", (roll > .3) & (roll < .335), .6, 1.0), ("shrub_blossom", (roll > .4) & (roll < .43), .6, 1.0), ("mushrooms", (roll > .5) & (roll < .52), .4, .8), ("hollow_log", (roll > .6) & (roll < .606), .7, 1.1)):
    m = damp & m
    put(kind, x[m], z[m], r.uniform(lo, hi, m.sum()), r)
x, z, r = grid(5.5, 43)
drift = (np.abs(at("inland", x, z) - 3) < 1.6) & (at("slope", x, z) < .4) & (at("core_d", x, z) > 20) & (at("city", x, z) < -100) & ((x > 100) | (z > 186)) & (at("fresh_d", x, z) > 2)
m = drift & (r.random(len(x)) < .12)
put("hollow_log", x[m], z[m], r.uniform(.6, 1.1, m.sum()), r)
# Reeds at the water's edge, away from the quay
x, z, r = grid(2.3, 17)
shore = ((at("inland", x, z) > -1.6) & (at("inland", x, z) < .7)) | (np.abs(at("fresh_d", x, z) - .3) < .7)
m = shore & (r.random(len(x)) < .55) & (np.sin(x * .09) + np.sin(z * .07 + 1) > -.3) & (at("core_d", x, z) > 2) & ~((x > -30) & (x < 12) & (z > 60) & (z < 174)) & (at("h", x, z) < 60) & (at("h", x, z) > -2.4) & (at("slope", x, z) < .8) & (at("road", x, z) > 1.5) & clear(x, z, .4)
put("reeds", x[m], z[m], r.uniform(.8, 1.25, m.sum()), r, sink=.2)
# Stones the stream breaks round, off the middle, more where it runs fast
r = np.random.default_rng(29)
st = np.array(L["stream"])
for i in range(3, len(st) - 6, 2):
    if r.random() < .55 and np.hypot(st[i, 0] - POND[0], st[i, 2] - POND[1]) > POND[2] + 3 and at("road", st[i, 0], st[i, 2]) > 3.5:
        d = st[i + 1] - st[i - 1]
        o = r.uniform(.4, 1.5) * r.choice([-1, 1]) / max(np.hypot(d[0], d[2]), 1e-6)
        put(str(r.choice(["boulder_a", "boulder_b"])), np.array([st[i, 0] - d[2] * o]), np.array([st[i, 2] + d[0] * o]), np.array([r.uniform(.35, .75)]), r, placed=True)
r = np.random.default_rng(31)
for name, river in L["rivers"].items():
    st = np.array(river["points"])
    for i in range(3, len(st) - 6):
        if st[i, 3] or r.random() > (.2 if name == "outflow" else .5):
            continue
        d = st[i + 1] - st[i - 1]
        o = r.uniform(.35, 1.15) * river["half"] * r.choice([-1, 1]) / max(np.hypot(d[0], d[2]), 1e-6)
        put(str(r.choice(["boulder_a", "boulder_b"])), np.array([st[i, 0] - d[2] * o]), np.array([st[i, 2] + d[0] * o]), np.array([r.uniform(.3, .5) + .09 * river["half"]]), r, placed=True)
fx, fz = L["ford"]  # stepping stones just below the ford
for i in range(-4, 5):
    put("boulder_b", np.array([fx + i * 1.7]), np.array([fz + 4.2 + r.uniform(-.4, .4)]), np.array([r.uniform(.4, .55)]), r, placed=True)
r = np.random.default_rng(23)
for kind, spots in (("crystals", [(-470, -141), (-486, -160), (-466, -163)]), ("bell_lily", [(-214 + 9 * math.cos(i), -44 + 9 * math.sin(i)) for i in range(7)] + [(-346 + 20 * math.cos(i * .7), -124 + 20 * math.sin(i * .7)) for i in range(9)]),
                    ("mushrooms", [(-398 + 7 * math.cos(i * .9), -120 + 7 * math.sin(i * .9)) for i in range(7)] + [(-462 + 14 * math.cos(i), 82 + 12 * math.sin(i)) for i in range(6)]),
                    ("bell_tree", [(-222, -30), (-330, -70), (-140, 60 - 26), (-62 + 34, -640)]), ("horn_fern", [(-318 + 12 * math.cos(i), -44 + 14 * math.sin(i)) for i in range(8)])):
    p = np.array(spots, float)
    p = p[fronts(p[:, 0], p[:, 1])] if kind == "horn_fern" else p
    put(kind, p[:, 0], p[:, 1], r.uniform(.8, 1.2, len(p)), r, placed=True)

# Woods beyond the region, on the far land's own triangles. Seen, never reached.
fx0, fz0, step_, n = L["far"]
far = np.fromfile(os.path.join(WORK, "far.bin"), "<f4").reshape(n + 1, n + 1)
r = np.random.default_rng(47)
x, z = r.uniform(X0 - 520, X1 + 760, 26000), r.uniform(Z0 - 420, Z1 + 620, 26000)
out = np.hypot(np.maximum(np.maximum(X0 - x, x - X1), 0), np.maximum(np.maximum(Z0 - z, z - Z1), 0))
u, v = (x - fx0) / step_, (z - fz0) / step_
i, j = u.astype(int), v.astype(int)
u, v = u - i, v - j
a, b, c, d = far[j, i], far[j, i + 1], far[j + 1, i], far[j + 1, i + 1]
y = np.where(u + v < 1, a + (b - a) * u + (c - a) * v, d + (c - d) * (1 - u) + (b - d) * (1 - v))
tilt = np.hypot(b - a, c - a) / step_
wood = np.sin(x * .0131 + 2 * np.sin(z * .0047)) + np.sin(z * .0171 + 1.5 * np.sin(x * .0061)) + .8 * np.sin((x + z) * .031)
beyond = np.array(L["beyond"])
river = np.min(np.hypot(x[:, None] - beyond[None, :, 0], z[:, None] - beyond[None, :, 2]), 1)
town = np.min([np.hypot(x - t[0], z - t[2]) for t in L["far_towns"]], 0)
ok = (out > 6) & (y > 2) & (y < 135) & (tilt < .8) & (river > 34) & (town > 75) & (r.random(len(x)) < np.clip(.12 + wood * .55, .02, .9) * np.clip(1.25 - out / 760, 0, 1))
x, z, y, out = x[ok], z[ok], y[ok], out[ok]
cold = np.clip((y - 35) / 60, 0, 1)
roll = r.random(len(x))
kinds = np.where(roll < .12 + .8 * cold, 0, np.where(np.sin(x * .017 + z * .011) + r.normal(0, .5, len(x)) > 0, 1, 2))
L["far_woods"] = {}
for k, name in enumerate(("pine", "maple", "oak")):
    m = kinds == k
    t, by = r.uniform(0, math.tau, m.sum()), r.uniform(.9, 1.5, m.sum())
    w, o = r.uniform(-.07, .07, m.sum()), np.zeros(m.sum())
    c, q = np.cos(t) * by, np.sin(t) * by
    np.stack([c, o, q, x[m], o, by, o, y[m] - .5, -q, o, c, z[m], .5 + w, .5 + w * .2, .5 - w * .6, o + 1], 1).astype("<f4").tofile(os.path.join(WORK, f"far_{name}.bin"))
    L["far_woods"][name] = int(m.sum())
print("woods beyond:", L["far_woods"])

for x, y, z, k in L["far_towns"]:
    props.append(["far_town", x, y, z, 30.0, k, 0])
props.append(["sky_ring", SKY_RING[0], SKY_RING[1], SKY_RING[2], 0.0, SKY_RING[3], 0])

print("props that had to go far down:", hanging)
print("left out for want of room or footing:", dropped)
total = 0
for kind, rows in flora.items():
    a = np.vstack(rows)
    a.tofile(os.path.join(WORK, f"flora_{kind}.bin"))
    total += len(a)
    print(f"  {kind:14s} {len(a)}")
L.update(props=props, boats=boats, crops=crops, falls=falls, flora=sorted(flora), sails=[], animals=[])
json.dump(L, open(os.path.join(WORK, "places.json"), "w"), separators=(",", ":"))
from collections import Counter  # noqa: E402
print(total, "plants;", len(props), "props:", dict(Counter(p[0] for p in props)))
