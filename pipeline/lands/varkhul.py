"""Varkhul, the volcanic empire: a landing on its western shore.

    python3 pipeline/lands/varkhul.py      after varkhul_kit.py

From the atlas: lava that runs uphill to a court, one square foot of mortal
ground bought by the King of Hell, cooled stones that join his estate, twelve
furnace cities. From the chart: the great red land in the east. The landing, the
broken ring and their names are PROPOSED; docs/lands.md. The ring's place is
fixed by agreement with the creatures: x 150, z -90, floor 25 m in radius.
"""
from ground import SEA, Ground, lerp, np, smooth

g = Ground("varkhul", -384, -384, 384, 384, 37)
X, Z = g.X, g.Z
RING, ASH, COURT = (150, -90), (20, 150), (236, 96)

# --- Black cliffs, a black beach, and a waste that climbs to the east ------------------------------
COAST = [(-204, -640), (-214, -384), (-196, -300), (-236, -220), (-222, -160), (-256, -96), (-236, -44), (-196, -20), (-178, 20), (-196, 62), (-240, 84), (-268, 140), (-244, 206), (-262, 280), (-226, 384), (-240, 640),
         (900, 640), (900, -640)]
d = g.inside(COAST, 10, 44)
bay = smooth(74, 34, np.hypot(X + 190, Z - 20))
steep = np.clip(1 - bay, 0, 1)
lie = g.noise(150, 4, 2)
h = lerp(3.2, 13, steep * smooth(0, 30, d)) + .058 * np.maximum(d, 0) + lie * 7 * smooth(20, 90, d)
flow = np.abs(g.noise(70, 4, 3, gain=.45))                       # old flows: low rounded welts with creased edges
h += (1 - smooth(0, .22, flow)) * 3.4 * smooth(14, 60, d) + g.noise(13, 3, 4, True) * .5 * smooth(6, 20, d)
ridge = smooth(.1, .75, g.noise(130, 4, 5, True, .5)) * smooth(60, 160, d)
h += ridge * 24 * (.35 + .65 * smooth(-60, 260, X))
# A burnt mountain in the north-east corner, and its smaller sister to the south.
for x, z, r, y in ((330, -300, 260, 104), (322, 300, 190, 56)):
    q = np.hypot(X - x, Z - z)
    a = np.arctan2(Z - z, X - x)
    cone = np.clip(1 - q / r, 0, 1) ** 1.7 * y * (1 + .1 * np.sin(a * 11 + q * .02) * smooth(.1, .5, q / r))
    h += cone - smooth(26, 8, q) * y * .2
g.h = np.where(d > 0, SEA - .8 + (h - SEA + .8) * smooth(-1, lerp(30, 8, steep), d) ** lerp(1.1, .6, steep),
               SEA - .8 - np.minimum(-d * lerp(.09, .7, steep), 15) + g.noise(18, 3, 7) * .6 * smooth(0, -9, d))
g.h += np.clip(g.noise(14, 3, 8) - .28, 0, 1) * 12 * smooth(-30, -7, d) * smooth(1, -3, d) * steep
face = np.hypot(*np.gradient(g.h))
g.h += smooth(.6, 1.3, face) * np.clip(g.noise(8, 3, 9, True), -1, 1) * 1.5 * (d > 4)

# --- Level places --------------------------------------------------------------------------------------
ringy = 19.0
g.level(g.disc(*RING, 25.5), ringy, .8)
g.level(g.disc(*RING, 33), ringy, 20)
g.level(g.disc(*ASH, 30), float(np.median(g.h[g.disc(*ASH, 30) < 0])), 18)
courty = float(np.median(g.h[g.disc(*COURT, 10) < 0])) + 9.0
g.level(g.disc(*COURT, 10), courty, 26)
g.level(g.rect(-178, 20, 16, 30), 2.4, 14)

# --- Roads ------------------------------------------------------------------------------------------------
GATE = (-116, 4)
g.path("landing_road", [(-196, 20, 1.6), (-172, 18, 2.4), (-146, 10), GATE, (-88, -4), (-50, -8)], 4.0, "cobble", .26)
g.path("ring_road", [(-50, -8), (-6, -22), (40, -34), (76, -52), (106, -74, ringy), (124, -82, ringy)], 4.4, "cobble", .26)
g.path("court_road", [(-6, -22), (34, 14), (84, 32), (134, 50), (180, 74), (210, 90), (229, 95.5, courty)], 3.2, "soil", .3)
g.path("ash_road", [(-50, -8), (-46, 40), (-24, 92), (4, 126), ASH], 3.0, "soil", .3)
g.path("cliff_road", [(-146, 10), (-160, -36), (-176, -84), (-190, -140), (-176, -196)], 2.4, "soil", .32)
g.path("beacon_road", [(-24, 92), (-74, 122), (-130, 150), (-190, 176), (-218, 186)], 2.4, "soil", .32)
g.path("hand_road", [(-6, -22), (-2, -70), (16, -120), (44, -170), (52, -212)], 2.4, "soil", .32)
g.path("ring_back", [(84, 32), (96, 4), (92, -30), (76, -52)], 2.2, "soil", .32)


# --- Fire. One flow comes down from the mountain; the other climbs to the court ----------------------------
def lava(name, points, half, rises=None):
    p = g.curve(points, step=1.0)
    y = g.at(p[:, 0], p[:, 1])
    from scipy.ndimage import gaussian_filter1d
    y = gaussian_filter1d(y, 7, mode="nearest") - 1.0
    if rises:  # never down, all the way up to where it wants to go
        y = np.maximum.accumulate(y)
        y = np.minimum(y, rises)
        y[-1] = rises
        y = np.maximum.accumulate(y)
    else:
        y = np.minimum.accumulate(y)
        y = np.maximum(y, SEA - .2)
    y = gaussian_filter1d(y, 3, mode="nearest")
    dd, k = g._near(p, half + 22)
    lvl = y[np.maximum(k, 0)]
    e = dd + g.noise(6, 3, 61) * .7
    bed = lvl - .7
    levee = lvl + .55 + np.maximum(e - half - 2.2, 0) * 1.1
    hh = np.where(e > half, np.minimum(g.h, levee), bed)
    hh = np.where((e > half) & (e < half + 3.4), np.maximum(hh, lvl + .5 * smooth(3.4, 2.0, e - half)), hh)
    g.h = np.where(k < 0, g.h, hh)
    g.fire = np.minimum(g.fire, np.where(k < 0, 99, dd - half))
    g.plan.setdefault("lava", []).append({"half": half + .8, "points": [[round(float(a), 2), round(float(b), 2), round(float(c), 2)] for (a, c), b in zip(p[::2], y[::2])]})
    return p, y


g.fire = np.zeros_like(X) + 99
down, downy = lava("down", [(300, -236), (246, -196), (214, -160), (210, -110), (206, -56), (170, -14), (124, 0), (62, -12), (30, 4), (10, 40), (-6, 70), (-60, 74), (-110, 52), (-150, 66), (-186, 70), (-216, 74)], 3.2)
up, upy = lava("up", [(96, 160), (128, 142), (160, 140), (188, 122), (212, 112), (229, 104)], 1.7, rises=courty - .15)


def cross(line, y, x, z, half=7.6):
    """A bridge square over the fire, and level ground at both its ends."""
    i = int(np.hypot(line[:, 0] - x, line[:, 1] - z).argmin())
    t = line[min(i + 6, len(line) - 1)] - line[max(i - 6, 0)]
    t = t / np.hypot(*t)
    a = np.array([-t[1], t[0]])
    top = float(y[i]) + 2.7
    for s in (-1, 1):
        q = line[i] + a * s * (half + 2.2)
        g.level(g.disc(q[0], q[1], 2.6), top, 6)
    g.prop("vark_bridge", line[i][0], line[i][1], float(np.degrees(np.arctan2(a[0], a[1]))), top + .03)
    g.decks.append((line[i][0], line[i][1], float(np.degrees(np.arctan2(a[0], a[1]))), 1.5, half + 3))


def crossings(name, line, y):
    p = g.paths[name]["line"]
    dd = np.hypot(p[:, None, 0] - line[None, :, 0], p[:, None, 1] - line[None, :, 1]).min(1)
    i = 0
    while i < len(p):
        if dd[i] < 2.2:
            cross(line, y, *p[i])
            print("   bridge on", name, p[i].round())
            i += 24
        i += 1


for name in list(g.paths):
    crossings(name, down, downy)
    crossings(name, up, upy)

# --- The ring: sixteen bays, some whole, two gone where the road comes in ---------------------------------------
STATE = {0: 0, 1: 1, 2: 0, 3: 2, 4: 1, 5: 0, 6: 0, 7: 2, 8: 1, 11: 1, 12: 2, 13: 0, 14: 0, 15: 1}
to_road = np.degrees(np.arctan2(124 - RING[0], -82 - RING[1]))           # yaw of the gap, seen from the middle
for i in range(16):
    a = np.radians(to_road + 180 + (i - 1.5) * 22.5) if False else np.radians(to_road + (i - 9.5) * 22.5)
    if i not in STATE:
        continue
    x, z = RING[0] + 27 * np.sin(a), RING[1] + 27 * np.cos(a)
    g.prop("vark_bay_" + "abc"[STATE[i]], x, z, np.degrees(a) + 180, ringy, claim=True)
g.prop("vark_seal", *RING, 0, ringy, claim=False)
g.flag = np.maximum(g.flag, smooth(25.6, 24.4, np.hypot(X - RING[0], Z - RING[1])))
for s in (-1, 1):
    a = np.radians(to_road + s * 27)
    g.prop("vark_brazier", RING[0] + 31.5 * np.sin(a), RING[1] + 31.5 * np.cos(a), 0)

# --- What people built, and what is left of it --------------------------------------------------------------------
g.build("vark_gate", *GATE, 90, None, "land", plot=False)
for x, z, yaw in ((-176, 38, 180), (-162, 42, 200), (-164, -6, 10)):
    g.build("vark_hut", x, z, yaw, None, "land", soft=5)
g.build("vark_beacon", -228, 192, 0, None, "land", soft=8)
g.build("vark_colossus_legs", 64, -226, 200, None, "land", soft=8)
g.prop("vark_colossus_hand", 28, -150, 60, sink=.5)
g.build("vark_court", *COURT, 90, courty, "land", plot=False)
for x, z, yaw in ((-128, 28, 30), (76, -78, 0), (104, 66, 40)):
    g.prop("ruin_wall", x, z, yaw, sink=.2)
for x, z in ((-184, 10), (-170, 28), (-150, 16), (-126, 14), (-104, -8), (-44, -14), (30, -26), (70, -44), (100, -64), (216, 86), (226, 104), (196, 74)):
    if g.at(x, z, g.road_d) > .6:
        g.prop("vark_brazier", x, z, 0)
r = np.random.default_rng(8)
for i in range(26):                                                     # cooled stones, already claimed
    t = r.uniform(.45, 1)
    q = g.paths["court_road"]["line"]
    q = q[int(t * (len(q) - 1))] + r.uniform(-15, 15, 2)
    if g.at(*q, g.road_d) > 1.6 and g.at(*q, g.fire) > 3 and g.free(*q, 1) and np.hypot(q[0] - COURT[0], q[1] - COURT[1]) > 9:
        g.prop("vark_treaty_stone", q[0], q[1], r.uniform(0, 360), sink=.1)

# --- The landing -----------------------------------------------------------------------------------------------------
QUAY = 1.4
for i in range(7):
    g.prop("pier", -198 - i * 6, 20, 90, QUAY, claim=False)
berth = smooth(-203, -212, X) * smooth(34, 22, np.abs(Z - 20))
g.h = np.where(berth > 0, np.minimum(g.h, lerp(g.h, -4.8, berth)), g.h)
g.boat("sailboat_red", -224, 28.5, 90)
g.boat("rowboat", -214, 13.5, 86)
for piece, x, z, yaw in (("cargo_a", -188, 26, 20), ("cargo_b", -185, 13, 100), ("signpost", -186, 25, 60), ("bench_broad", -176, 30, 180)):
    g.prop(piece, x, z, yaw)

# --- Rock, glass and dead wood --------------------------------------------------------------------------------------------
slope = g.slope()
clear = np.minimum.reduce([g.disc(*RING, 36), g.disc(*ASH, 30), g.disc(*COURT, 13), g.fire, g.rect(-184, 20, 26, 34)])
wild = (clear > 3) * (d > 8)
crust = smooth(-.1, .5, g.noise(64, 3, 21))
g.grove("vark_basalt_c", wild * (clear > 9) * smooth(20, 60, d) * crust, 420, 46, (.75, 1.25), 10., 0.1, 4., .8, 11., .6)
g.grove("vark_fang", wild * (clear > 10) * smooth(.3, .6, ridge) * (d > 40), 900, 58, (.7, 1.3), 8., 0.1, 6., 1.3, 11., 1.4)
g.grove("vark_basalt_a", wild * (clear > 5) * (.2 + .8 * crust), 1100, 19, (.7, 1.3), 5., 0.1, 2.5, .9, 6., .4)
g.grove("vark_basalt_b", wild * (.2 + .8 * crust), 1500, 13, (.7, 1.3), 3.6, 0.1, 1.6, .95, 4.4, .3)
g.grove("vark_obsidian", wild * smooth(30, 6, np.minimum(g.fire, np.abs(clear) + 12)), 2600, 9, (.7, 1.5), 1.6, 0.1, 1.6, .9, 2.4, .2)
g.grove("vark_dead_tree", wild * (1 - crust) * smooth(150, 50, d), 1500, 11, (.8, 1.35), 1.4, 0.1, 2.5, .6, 2.4, .2)
g.grove("vark_vent", wild * (clear > 6) * smooth(60, 120, d), 260, 62, (.8, 1.5), 5., 0.1, 4., .4, 8., .4)
for x, z in ((-300, 46), (-286, -70), (-306, 170), (-290, 250), (-262, -190)):
    g.prop("vark_basalt_c", x, z, x, -3.4, claim=False)
BLACK = (.27, .26, .29)
g.scatter("boulder_a", wild * 1., 38, (.7, 2.0), BLACK)
g.scatter("boulder_b", wild * 1., 60, (.5, 1.5), BLACK)
g.scatter("boulder_c", (d > 1) * smooth(.3, .8, slope) * (clear > 3), 60, (.8, 1.9), BLACK)
g.scatter("boulder_c", (d < 3) * (d > -12) * steep, 34, (.9, 1.9), BLACK, low=-6)
g.scatter("crag", (d > 1) * smooth(.55, 1.1, slope) * (clear > 3), 42, (.8, 2.1), BLACK, low=.4)
g.scatter("shrub_ember", wild * (1 - crust) * (slope < .6), 26, (.5, 1.1), (.6, .42, .4))
g.scatter("stump", wild * (1 - crust), 5, (.8, 1.2), (.4, .4, .44))
g.soil = np.maximum(g.soil, smooth(-.2, .4, g.noise(40, 4, 30)) * .85 * (1 - np.maximum(g.flag, g.cobble)))
g.litter = np.maximum(g.litter * 0, .9 * smooth(5, .5, g.fire))
g.pebble = np.maximum(g.pebble, np.maximum(smooth(3.4, 1.4, g.h) * (g.h > -3) * (slope < .4), .5 * smooth(.1, .6, g.noise(22, 3, 33))) * (1 - np.maximum(g.flag, g.cobble)))
g.forest *= 0                                                          # no shade of leaves here
g.meadow_none = True

arena = [RING[0], ringy, RING[1], 25]
g.plan.update({
    "harbor": [-192, 23.4, 180], "landing": [-226, 20, 270, QUAY], "words": "The western shore of Varkhûl",
    "arena": arena, "ash": [ASH[0], float(g.at(*ASH)), ASH[1], 30],
    "rests": [["a cot in the landing huts of Varkhûl", -174, 32.6, 0]],
    "edge": "The heat ahead is more than anyone walks into. You turn back.",
    "districts": [["The Black Landing", -184, 22, 36], ["The Broken Gate", *GATE, 20], ["The Ring of Cinders", *RING, 36], ["The Court of One Foot", *COURT, 20], ["The Ash Flat", *ASH, 34], ["The West Beacon", -226, 190, 20]],
    "finds": [["the colossus broken at the knees", 64, -222, 20], ["the hand in the ash", 28, -150, 13], ["the northern cliffs", -178, -194, 16], ["the bridge over the fire", float(down[int(np.hypot(down[:, 0] - 12, down[:, 1] - 34).argmin())][0]), float(down[int(np.hypot(down[:, 0] - 12, down[:, 1] - 34).argmin())][1]), 16]],
    "treasures": [["vark_colossus", "wild_cache", "chest", 52, -219, 160], ["vark_cliffs", "wild_cache", "chest", -172, -200, 30], ["vark_beacon", "hidden", "satchel", -221, 199, 0], ["vark_ash", "wild_cache", "satchel", 40, 170, 90]],
    "walk": [[-196, 20], [-172, 18], [-116, 4], [-50, -8], [-6, -22], [40, -34], [76, -52], [124, -82], [150, -90], [124, -82], [76, -52]],
    "notes": [
        ["treaty", COURT[0] - 7.4, COURT[1] - 2, "Read the brass plate", "The court of one foot", ["ONE SQUARE FOOT OF MORTAL GROUND, BOUGHT AND PAID FOR BY THE KING OF HELL. MEASURED TWICE.", "BY TREATY, EVERY COOLED STONE UPON WHICH HE STANDS IS JOINED TO HIS ESTATE.", "Somebody has scratched beneath it: so keep them warm."], 2.6],
        ["uphill", 221, 106.5, "Watch the fire climb", "Lava, going up", ["It comes over the rise from below, slow and bright, and goes on up the hill toward the court as if it had been sent for."], 3.0],
        ["landing_rules", -186, 25, "Read the landing's sign", "Rules of the landing", ["KEEP TO THE ROAD. THE ROAD IS PAVED BECAUSE THE REST MOVES.", "DO NOT SIT ON NUMBERED STONES. THEY ARE TAKEN.", "THE RING IS NOT EMPTY."], 2.2],
        ["plinth", 60, -219.5, "Look for a name", "The colossus", ["Two legs, broken at the knee, and a plinth long enough for a very long name. It has been chiselled off, carefully, to the last letter."], 3.0]],
    "sounds": [["fire", *map(float, (150, ringy + 2, -90)), -9, 50, 0, 24], ["fire", 206, 24, -56, -10, 50, 0, 24], ["fire", -60, 8, 74, -10, 50, 0, 24], ["fire", 20, 12, 20, -10, 50, 0, 24], ["fire", 228, courty, 102, -10, 40, 0, 24], ["fire", -190, 2, 70, -10, 44, 0, 24],
               ["rumble", 150, ringy, -90, -10, 120, 0, 24], ["rumble", 300, 60, -260, -6, 260, 0, 24], ["lapping", -214, 0, 20, -9, 44, 0, 24], ["forge", -166, 3, -4, -13, 40, 7, 19], ["bells", -228, 18, 192, -18, 60, 0, 24]],
})
LOOK = {
    "ground": {"turf": "#3c373cff", "earth": [.16, .185, .24], "sand": [.13, .15, .19], "tint_grass": [.5, .5, .56], "tint_heath": [.30, .33, .42], "tint_scree": [.30, .30, .35], "tint_moss": [.4, .38, .4], "stone_tint": [.22, .235, .29], "beach": [.9, 3.2], "bare_from": -50.0, "snow_from": 900.0, "paved": 1.0, "paving": [.27, .27, .34], "mossy": 0.0},
    "rocks": [.2, .2, .24],
    "meadow": {"wash": [.6, .4, .3], "tide": 900.0},
    "sea": {"shallow": "#3a6a70", "deep": "#0b1c2a", "wave_height": .16},
    "haze": .0017, "mood": {"sun": "#ff9a58a0", "shade": "#8c7488b0", "air": "#b8604cd8", "strength": 2.2, "fill": .92}, "moss": .02,
    "air": {"drift": ["#8a8080", "#ff9a50"], "amount": 150, "ash": True, "glow": .8, "rise": -.05, "fireflies": False}, "weather": {"always": [.72, 0, .03]},
}


def horizon(x, z, out):
    inland = x + 230
    wild = g.noise(420, 4, 41, True, at=(x, z)) * 60 + g.noise(170, 2, 42, at=(x, z)) * 14
    hh = np.minimum(12 + inland * .085, 130) * smooth(0, 90, inland) + wild * smooth(60, 500, inland)
    for a, b, rr, y in ((330, -300, 620, 150), (1150, 260, 900, 420), (900, -900, 700, 300)):
        q = np.hypot(x - a, z - b)
        hh = hh + np.clip(1 - q / rr, 0, 1) ** 1.8 * y
    return np.where(inland > 0, hh, -60)


g.beyond(horizon)
for x, z, yaw in ((640, 60, -96), (900, -420, -60)):                    # two of the twelve furnace cities, on the skyline
    g.prop("vark_far_city", x, z, yaw, float(g.far_at(x, z)) - 4, 1.6, claim=False)
if __name__ == "__main__":
    g.write((-190, 20), look=LOOK)
