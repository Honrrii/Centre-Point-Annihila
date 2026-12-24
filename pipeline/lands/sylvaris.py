"""Sylvaris, the walking forest: a stretch of its south-eastern shore.

    python3 pipeline/lands/sylvaris.py      after sylvaris_kit.py

From the atlas: trees that can vote to relocate a road, ten minutes of rain each
afternoon, the oldest trees in the world. From the chart: a great wooded land in
the north-west, falls running to its shore. This landing, its paths, homes and
names are PROPOSED; docs/lands.md.
"""
from ground import SEA, Ground, lerp, np, smooth

g = Ground("sylvaris", -384, -384, 384, 384, 23)
X, Z = g.X, g.Z

# --- The shore and the three great steps up from it ---------------------------------------------
COAST = [(-640, 262), (-384, 250), (-300, 262), (-236, 236), (-196, 250), (-150, 214), (-104, 176), (-62, 172), (-30, 190), (10, 176), (30, 150), (74, 148),
         (112, 170), (152, 152), (170, 108), (212, 84), (232, 30), (286, 4), (300, -60), (276, -110), (304, -170), (338, -240), (330, -320), (384, -470), (384, -640), (-640, -640)]
d = g.inside(COAST, 9, 52)
into = d + g.noise(120, 3, 2) * 24                                  # how far inland, wandering
steep = smooth(-.35, .4, g.noise(95, 2, 3) + .35 * smooth(120, 260, X) - .5 * smooth(70, 20, np.hypot(X + 10, Z - 160)))
h = 2.2 + 3.4 * smooth(4, 60, d) + 2.6 * g.noise(60, 4, 4) * smooth(8, 40, d)
for at, up, wide in ((74, 15, 20), (190, 19, 22), (318, 22, 26)):
    h += up * smooth(at - wide / 2, at + wide / 2, into)
h += .035 * np.maximum(d, 0) + g.noise(34, 3, 5) * 1.6 * smooth(20, 60, d)
cliff = np.maximum(.9, 0) * steep * 9 * smooth(0, 5, d) * smooth(40, 14, d)
h += cliff + np.clip(g.noise(14, 4, 6, True), -1, 1) * 1.8 * steep * smooth(0, 5, d) * smooth(26, 7, d)
g.h = np.where(d > 0, SEA - .8 + (h - SEA + .8) * smooth(-1, lerp(26, 9, steep), d) ** lerp(1.1, .7, steep),
               SEA - .8 - np.minimum(-d * lerp(.1, .5, steep), 13) + g.noise(18, 3, 7) * .6 * smooth(0, -9, d))
g.h += np.clip(g.noise(16, 3, 8) - .3, 0, 1) * 8 * smooth(-26, -7, d) * smooth(1, -3, d) * steep
face = np.gradient(g.h)
bare = smooth(.8, 1.5, np.hypot(*face))
g.h += bare * np.clip(g.noise(9, 3, 9, True), -1, 1) * 1.3 * (d > 6)

# --- Open places, levelled before water and roads -----------------------------------------------------
MOOT, GLADE, TABLE = (-52, 6), (-226, 66), (182, -36)
for (x, z), r in ((MOOT, 21), (GLADE, 21), (TABLE, 14)):
    g.level(g.disc(x, z, r), float(np.median(g.h[g.disc(x, z, r) < 0])), 16)

# --- The river, falling step by step to the cove -------------------------------------------------------
g.river("long_water", [(-383, -300), (-250, -262), (-170, -190), (-96, -150), (-20, -96), (26, -30), (40, 40), (44, 100), (50, 162)], 4.4, top=71.5, follow=False,
        falls=[(318, 11.0), (354, 9.5), (503, 21.0), (606, 17.0)], deep=1.0, gorge=1.5)
line = [(250, -383), (226, -344), (192, -294), (172, -256), (178, -218), (214, -192), (258, -178), (300, -166), (326, -160)]
way = g.curve(line, step=1.0)
step = int(np.argmax(g.at(way[:, 0], way[:, 1], into) < 71))          # down the last step of the land
g.river("sea_thread", line, 2.3, top=float(g.at(*way[2])) - .8, follow=False, falls=[(step, 15.0), (step + 26, 4.0)], deep=.8, gorge=1.4)
print("   falls:", {k: [(round(float(v["line"][i][0])), round(float(v["line"][i][1])), round(float(q), 1)) for i, q in v["falls"] if q > 3] for k, v in g.rivers.items()})


def water_at(name, x, z):
    p = g.rivers[name]["line"]
    i = int(np.hypot(p[:, 0] - x, p[:, 1] - z).argmin())
    q = p[min(i + 6, len(p) - 1)] - p[max(i - 6, 0)]
    return p[i], float(g.rivers[name]["y"][i]), q / np.hypot(*q)


def crossing(name, x, z, piece, half, lift):
    """A bridge square across the river; returns both ends for the road to meet."""
    c, y, along = water_at(name, x, z)
    across = np.array([-along[1], along[0]])
    if across[0] < 0:
        across = -across
    top = y + lift
    ends = [c - across * half, c + across * half]
    for e, s in zip(ends, (-1, 1)):
        q = e + across * s * 2.0
        g.level(g.disc(q[0], q[1], 2.0), top, 5)
    yaw = float(np.degrees(np.arctan2(across[0], across[1])))
    g.prop(piece, c[0], c[1], yaw, top + .04)
    g.decks.append((c[0], c[1], yaw, 1.2, half + 3))
    return [(*(ends[0] - across * 1.0), top), (*(ends[1] + across * 1.0), top)], [(*(ends[0] - across * 5), top), (*(ends[1] + across * 5), top)]


# --- Roads. Trees moved the old one; it still starts and ends where it did -------------------------------
QUAY = 1.3
low, lowb = crossing("long_water", 41, 49, "sylva_log", 9.2, 1.7)
high, highb = crossing("long_water", -58, -128, "sylva_bridge", 6.0, 2.2)
g.path("shore_road", [(-6, 180, 1.0), (-8, 150), (-16, 110), (-30, 66), (-46, 30), MOOT], 3.2, "soil", .3)
g.path("east_road", [(-34, 56), (4, 52), lowb[0], low[0]], 2.6, "soil", .32)
g.path("east_road_2", [low[1], lowb[1], (92, 48), (128, 18), (160, -14), TABLE], 2.6, "soil", .32)
g.path("home_way", [(92, 48), (104, 74), (96, 98), (120, 112)], 2.2, "soil", .34)
g.path("west_road", [MOOT, (-92, 22), (-138, 44), (-180, 54), GLADE], 2.6, "soil", .32)
g.path("cape_way", [GLADE, (-238, 110), (-222, 160), (-196, 206)], 2.0, "soil", .34)
g.path("high_road", [MOOT, (-70, -30), (-104, -56), (-116, -96), (-96, -124), highb[0], high[0]], 2.6, "soil", .34)
g.path("high_road_2", [high[1], highb[1], (-14, -156), (26, -176), (62, -160), (84, -188)], 2.2, "soil", .34)
g.path("source_way", [(-116, -96), (-160, -112), (-204, -140), (-222, -196), (-206, -236)], 2.0, "soil", .36)
g.path("gone_road", [(96, -30), (74, -8), (60, 0)], 4.0, "flag", .3)
g.path("gone_road_2", [(-118, 88), (-150, 104), (-172, 128)], 4.0, "flag", .3)
g.level(g.disc(-6, 182, 7), 1.0, 6)

# --- The landing ----------------------------------------------------------------------------------------
for i in range(5):
    g.prop("pier", -6, 190 + i * 6, 0, QUAY, claim=False)
g.h = np.where((np.abs(X + 6) < 40) & (Z > 204), np.minimum(g.h, lerp(g.h, -4.6, smooth(204, 214, Z) * smooth(40, 26, np.abs(X + 6)))), g.h)
g.boat("rowboat", -10.5, 200, 4)
g.boat("sailboat_teal", 2, 208, 178)
g.prop("sylva_root_arch", -7.4, 158, 4, sink=.9)
g.prop("sylva_root_arch", -23, 88, 14, sink=.9)
g.prop("sylva_root_arch", -92, 22, 76, sink=.9)
g.prop("cargo_a", -12, 183, 20)
g.prop("bench_broad", 2, 179, 200)
g.prop("signpost", -12, 176, 160)

# --- The Moot: the ring of old trees that settle where roads may go ------------------------------------------
for i in range(9):
    a = i * 2 * np.pi / 9 + .5
    # Each where the ground is most level: a giant doesn't stand on a cliff's edge.
    steep, x, z = min((np.ptp([float(g.at(MOOT[0] + r * np.cos(b) + 4 * np.cos(t), MOOT[1] + r * np.sin(b) + 4 * np.sin(t))) for t in np.arange(8) * np.pi / 4]),
                       MOOT[0] + r * np.cos(b), MOOT[1] + r * np.sin(b)) for r in (33, 30, 27, 36) for b in (a, a - .14, a + .14))
    if g.at(x, z, g.road_d) > 3.4 and steep < 3.:
        g.upright(["sylva_elder", "sylva_elder", "sylva_elder_home"][i % 3], x, z, i * 71, 1.12, 13., .3)
g.upright("sylva_elder_arch", MOOT[0], MOOT[1], 12, 1.0, 14., .2)
for i in range(7):
    a = i * 2 * np.pi / 7
    g.prop("bench_broad", MOOT[0] + 16 * np.sin(a), MOOT[1] + 16 * np.cos(a), np.degrees(a) + 180)

# --- Homes ----------------------------------------------------------------------------------------------------
HOMES = [("sylva_home_b", 84, 86, 60), ("sylva_home_a", 112, 88, -70), ("sylva_home_a", 86, 108, 100), ("sylva_home_b", 108, 126, 170), ("sylva_home_a", 134, 104, -90), ("sylva_home_a", 80, 60, 20),
         ("sylva_home_a", -36, 118, 80), ("sylva_home_b", 2, 126, -80), ("sylva_home_a", -110, 38, 160), ("sylva_home_a", -96, -76, 60), ("sylva_home_a", 44, -190, 10)]
for piece, x, z, yaw in HOMES:
    g.build(piece, x, z, yaw, None, "land", soft=6)
g.upright("sylva_elder_home", 118, 66, 200, 1.0, 13., .3)
g.upright("sylva_elder_home", 62, 122, 30, .95, 13., .3)

# --- What stood here first: broken arches in the ivy, and the road that was asked to leave -----------------------
for i, piece in enumerate(["ruin_arch", "ruin_column", "ruin_wall", "ruin_column", "ruin_arch", "ruin_column"]):
    if piece in g.notes():
        a = i * np.pi / 3 + .55
        g.prop(piece, GLADE[0] + 25 * np.cos(a), GLADE[1] + 25 * np.sin(a), 90 - np.degrees(a), sink=.25)
for x, z, yaw in ((58, 2, 60), (66, -5, 40), (-116, 86, 60), (-174, 131, 50), (92, -28, 60)):
    g.prop("sylva_lifted_road", x, z, yaw, sink=.0)
g.upright("sylva_elder", 50, 6, 0, 1.0, 11., .3)
g.upright("sylva_elder", -108, 80, 40, 1.05, 11., .3)

for (x, z, yaw, k) in ((250, 60, 0, "a"), (196, 116, 40, "b"), (318, -60, 80, "a"), (-268, 292, 0, "a"), (-150, 246, 30, "b"), (4, -128, 0, "b"), (-150, -210, 60, "a"), (-8, -70, 10, "b"), (78, 14, 80, "b"), (150, 190, 0, "a"),
                       (-300, -250, 0, "a"), (106, -118, 30, "a"), (232, -190, 0, "a"), (-60, -176, 0, "a"), (350, -150, 40, "b")):
    if g.at(x, z, g.road_d) > 7 and g.at(x, z, g.fresh_d) > 4.5:
        g.prop("sylva_spire_" + k, x, z, yaw, float(min(g.at(x, z), 40 if g.at(x, z) > 0 else -2)) - .5)
for name, at in (("shore_road", (18, 60, 100, 140)), ("east_road_2", (24, 60, 96, 130)), ("west_road", (30, 70, 120)), ("high_road", (24, 62, 100)), ("home_way", (14, 40)), ("high_road_2", (20, 60))):
    p = g.paths[name]["line"]
    for i in at:
        if i < len(p) - 2:
            q = p[i + 1] - p[i]
            q = q / np.hypot(*q)
            s = 2.3
            g.prop("sylva_lamp", p[i][0] - q[1] * s, p[i][1] + q[0] * s, float(np.degrees(np.arctan2(-q[0], -q[1]))) + 0, claim=False)

# --- The forest ---------------------------------------------------------------------------------------------------
opens = np.minimum.reduce([g.disc(*MOOT, 22), g.disc(*GLADE, 22), g.disc(*TABLE, 15), g.disc(-6, 184, 16)])
slope = g.slope()
wood = smooth(-.55, .1, g.noise(80, 3, 21)) * smooth(0, 9, opens) * (d > 6)
open_ = (slope < .9) * (d > 5) * np.clip(1 - 1.5 * g.flag, 0, 1)
g.grove("sylva_elder", wood * (d > 20), 5200, 27, (.8, 1.35), 5.5, 12., 3., .75, 4.2, .35)
g.grove("sylva_elder_arch", wood * (d > 60), 500, 90, (.85, 1.05), 9., 14., 4., .4, 9., .3)
MAPLES, OAKS = (.46, .5, .4), (.3, .56, .4)
g.scatter("oak", wood * open_, 165, (.95, 1.5), OAKS, gap=6.6, road=2.4, build=2.5)
g.scatter("maple", wood * open_, 9, (.9, 1.4), MAPLES, gap=6.2, road=2.4, build=2.5, seed=1)
g.scatter("birch", open_ * smooth(.2, -.2, g.noise(60, 3, 22)) * (opens > 5), 26, (.9, 1.3), (.46, .52, .42), gap=5, road=2, build=2.5)
g.scatter("pine", wood * open_ * smooth(26, 44, g.h), 60, (1.0, 1.6), (.44, .54, .46), gap=5, road=2, build=2.5)
g.scatter("willow", open_ * smooth(16, 6, g.fresh_d) * (opens > 5), 200, (.9, 1.25), (.42, .54, .46), gap=9, road=2.6, build=3)
g.scatter("bell_tree", open_ * smooth(26, 14, np.abs(opens - 4)) * (opens > 2), 9, (.9, 1.2), gap=14, road=2.6, build=3)
g.forest = np.maximum(g.forest, wood * .62)
g.litter = np.maximum(g.litter, g.forest * 1.05)
g.soil = np.maximum(g.soil, .3 * smooth(.1, .6, g.noise(26, 3, 30)) * (d > 6) * (1 - g.flag))
g.pebble = np.maximum(g.pebble, smooth(3.0, 1.2, g.h) * (g.h > -3) * (slope < .4))

g.grove("sylva_fern", open_ * (.3 + .7 * wood), 2600, 7.5, (.7, 1.25), .8, 0.1, 1.2, .9, 1.3, .05)
g.scatter("fern", open_ * (.25 + .75 * wood), 640, (.8, 1.7), (.44, .54, .42), road=.5, build=.3)
g.scatter("horn_fern", open_ * wood, 60, (.8, 1.4), (.5, .5, .5))
g.scatter("shrub_green", open_ * (.3 + .7 * smooth(6, 2, np.abs(opens))), 130, (.7, 1.5), (.42, .52, .4))
g.scatter("shrub_blossom", open_ * smooth(9, 2, np.abs(opens)), 160, (.7, 1.3))
g.scatter("mushrooms", open_ * wood, 46, (.8, 1.7), road=.4)
g.scatter("bell_lily", open_ * smooth(9, 2, g.fresh_d), 120, (.8, 1.3), road=.4)
g.scatter("hollow_log", open_ * wood, 8, (.9, 1.3))
g.scatter("stump", open_ * wood, 5, (.8, 1.3))
g.scatter("reeds", (d < 22) * (g.h < 2.2) * smooth(30, 10, np.hypot(X - 50, Z - 160)), 400, (.7, 1.1), low=.05)
ROCK = (.46, .54, .42)
g.scatter("boulder_a", open_ * 1., 26, (.7, 1.9), ROCK)
g.scatter("boulder_b", open_ * smooth(9, 1.5, g.fresh_d), 170, (.6, 1.5), ROCK, water=-.4)
g.scatter("boulder_c", (d > 1) * smooth(.35, .8, slope), 46, (.8, 1.7), ROCK)
g.scatter("boulder_c", (d < 3) * (d > -12) * steep, 26, (.8, 1.8), ROCK, low=-6)
g.scatter("crag", (d > 1) * smooth(.6, 1.1, slope), 34, (.8, 1.9), ROCK, low=.4)

g.plan.update({
    "harbor": [-9.4, 186, 90], "landing": [-6, 211, 0, QUAY], "words": "The walking forest of Sylvaris",
    "rests": [["a mossy hollow by the landing in Sylvaris", -10, 172, 0]],
    "edge": "The trees close behind the path here, politely. Not today.",
    "glade": [GLADE[0], float(g.at(*GLADE)), GLADE[1], 20], "table": [TABLE[0], float(g.at(*TABLE)), TABLE[1], 13],
    "districts": [["The Root Landing", -6, 186, 30], ["The Moot of Trees", *MOOT, 42], ["The Grown Homes", 104, 96, 40], ["The Ivy Glade", *GLADE, 30], ["The High Falls", -70, -130, 34]],
    "finds": [["the road that ends in a tree", 60, 0, 12], ["the cape beyond the ivy", -196, 206, 18], ["the source of the long water", -206, -236, 18], ["the high clearing", 84, -188, 16], ["the open lawn above the sea", *TABLE, 15]],
    "treasures": [["sylva_cape", "wild_cache", "chest", -190, 212, 200], ["sylva_gone_road", "hidden", "satchel", 47, 12, 30], ["sylva_source", "wild_cache", "chest", -200, -243, 0], ["sylva_high", "wild_cache", "satchel", 91, -194, 220]],
    "walk": [[-6, 186], [-16, 110], [-46, 30], [-52, 18], [-92, 22], [-180, 54], [-138, 44], [-60, 14], [-70, -30], [-116, -96]],
    "notes": [
        ["moot_stone", -48.5, 20.5, "Read the ring stone", "The Moot of Trees", ["Cut into the bark long ago, and grown wide since: ROADS ARE LENT.", "Leaves lie on the grass in two heaps, green to one side and gold to the other. The green heap is larger today."], 2.6],
        ["gone_road", 62, 3.4, "Look at the end of the road", "A road, asked to leave", ["The paving runs straight up to the tree and stops. Its flags lie lifted on the roots, set down again with some care.", "The tree is a good deal older than the road. It was not always standing here."], 2.8],
        ["landing_sign", -11, 174.6, "Read the landing's sign", "For those who come by ship", ["RAIN FALLS IN THE AFTERNOON FOR TEN MINUTES. IT WILL NOT BE LATE.", "ASK BEFORE CUTTING ANYTHING. ASK THE TREE.", "IF THE ROAD HAS MOVED, SO SHOULD YOU."], 2.2],
        ["oldest", MOOT[0] + 3, MOOT[1] - 5, "Stand under the oldest tree", "The oldest tree", ["There is room for a cart to pass beneath the roots. The air is cool, and very still.", "It is said that the oldest trees of Sylvaris remember the world before its first funeral. This one does not say."], 3.4]],
    "sounds": [["birds", -60, 20, 0, -9, 110, 5, 20], ["birds", 110, 16, 90, -9, 90, 5, 20], ["birds", -210, 20, 60, -9, 90, 5, 20], ["birds", -60, 44, -150, -10, 100, 5, 20], ["frogs", 52, 0, 150, -13, 44, 19, 5], ["crickets", -52, 8, 6, -13, 80, 19, 5], ["crickets", 104, 8, 96, -14, 70, 19, 5], ["owl", -110, 26, -60, -12, 90, 21, 4], ["owl", 140, 20, 30, -13, 80, 21, 4],
               ["lapping", -6, 0, 206, -9, 44, 0, 24], ["gulls", 0, 16, 230, -14, 80, 5, 20]],
})
LOOK = {
    "ground": {"turf": "#4f7a3c90", "earth": [.86, .84, .78], "sand": [.86, .9, .84], "stone_tint": [.86, .94, .84], "beach": [.8, 2.4], "bare_from": 140.0, "snow_from": 900.0},
    "meadow": {"wash": [.86, 1.04, .72], "tide": 2.0},
    "sea": {"shallow": "#5cc6a8", "deep": "#0c4552", "wave_height": .1},
    "haze": .0022, "mood": {"sun": "#f2ffd048", "shade": "#8fd0b858", "air": "#a8dcc070", "strength": .98, "fill": 1.08},
    "air": {"drift": ["#d8f09a", "#f4e27a"], "amount": 60}, "weather": {"daily": [15.5, 10]},
}


def horizon(x, z, out):
    """The land goes on: higher steps, and the shore north and west."""
    side = np.minimum.reduce([(250 - z) + .12 * (x + 384), (352 - x) - .2 * (z + 384)])  # inland is positive
    wild = g.noise(420, 3, 41, at=(x, z)) * 26 + g.noise(170, 2, 42, at=(x, z)) * 10
    return np.where(side > 0, np.minimum(8 + side * .3, 150) * smooth(0, 90, side) + wild * smooth(60, 300, side), -60)


g.beyond(horizon)
if __name__ == "__main__":
    g.write((-7, 180), look=LOOK)
