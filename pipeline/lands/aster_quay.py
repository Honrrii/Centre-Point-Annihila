"""Aster Quay, the free port: the whole of its isle.

    python3 pipeline/lands/aster_quay.py      after aster_quay_kit.py

From the chart: a long isle lying east and west, pale cliffs, a ruined arcade
among trees. From the atlas: a free port, a thousand crews, a harbor union, and
ships that cross between harbors tuned to the same note. Everything finer (the
town's streets, the light, names of its quarters) is PROPOSED; docs/lands.md.
"""
from ground import SEA, Ground, lerp, np, smooth

g = Ground("aster_quay", -320, -320, 320, 320, 11)
X, Z = g.X, g.Z
QUAY = 1.5

# --- The isle ----------------------------------------------------------------------------
COAST = [(-284, -30), (-256, -92), (-190, -126), (-110, -116), (-30, -142), (50, -130), (128, -100), (190, -92), (252, -66), (286, -14), (268, 36), (222, 58), (178, 66),
         (146, 98), (112, 122), (96, 98), (84, 62), (62, 40), (0, 37), (-60, 40), (-80, 62), (-86, 100), (-104, 122), (-146, 128), (-196, 104), (-244, 66), (-280, 20)]
d = g.inside(COAST, 7, 46)
harbor = smooth(14, 0, g.rect(0, 74, 74, 40))
d = np.where(harbor > 0, lerp(d, g.inside(COAST), harbor), d)
beach = smooth(66, 26, np.hypot(X - 208, Z - 62))                   # a cove of sand on the south-east
steep = np.clip(smooth(40, -40, Z) + smooth(-190, -240, X) + smooth(236, 262, X) + .25, 0, 1) * (1 - beach)
top = lerp(9, 27, smooth(40, -96, Z))
top += 15 * np.exp(-((X + 205) / 82) ** 2 - ((Z + 34) / 74) ** 2) + 7 * np.exp(-((X - 236) / 48) ** 2 - ((Z + 8) / 46) ** 2)
top += 6 * np.exp(-((X - 20) / 90) ** 2 - ((Z + 106) / 34) ** 2)
town = np.interp(-Z, [-40, 2, 8, 24, 30, 50, 60, 100, 122], [1.5, 1.5, 6, 6.8, 12, 13, 18.4, 20, 27])  # the hill the town was cut from
top -= 5 * np.exp(-((X - 118) / 34) ** 2 - ((Z + 20) / 90) ** 2)
top += g.noise(120, 4, 2) * 5 + g.noise(26, 3, 3) * 1.4
top = lerp(top, 2.2, beach)
top = lerp(top, town, smooth(132, 78, np.abs(X)))
bench = 2.6                                                           # limestone lies in ledges
ledge = np.floor(top / bench) * bench + bench * smooth(.3, .95, (top / bench) % 1)
top = lerp(top, ledge, .55 * smooth(-.2, .5, g.noise(90, 2, 4)) * smooth(70, 110, np.abs(X)))
rise = smooth(-1, lerp(44, 15, steep), d)
face = np.clip(g.noise(17, 4, 5, True), -1, 1) * 3.4 * smooth(0, 5, d) * smooth(24, 7, d) * steep
g.h = np.where(d > 0, SEA - .8 + (top - SEA + .8) * rise ** lerp(1.15, .62, steep) + face, SEA - .8 - np.minimum(-d * lerp(.09, .7, steep), 15) + g.noise(20, 3, 6) * .5 * smooth(0, -9, d))
# Rocks awash under the cliffs.
g.h += np.clip(g.noise(15, 3, 8) - .32, 0, 1) * 9 * smooth(-24, -7, d) * smooth(1, -3, d) * steep * (1 - harbor)

# --- The harbor and the town above it ---------------------------------------------------------
basin = smooth(4, -6, g.rect(0, 80, 76, 43.6))
g.h = np.where(basin > 0, np.minimum(g.h, lerp(g.h, -5.5, basin)), g.h)
quay = g.rect(0, 22, 78, 13.4)
g.level(quay, QUAY, 1.0)
g.h = np.where((Z > 35.4) & (np.abs(X) < 76) & (Z < 60), np.minimum(g.h, -4.6), g.h)
g.flag = np.maximum(g.flag, smooth(.4, -.4, quay))
# Two streets, each held up by a wall, one above the other.
step = np.where(Z > -4.6, QUAY, np.where(Z > -27.6, 6.6, 13.0))
cut = 1 - smooth(-4, 14, g.rect(0, -10, 77, 41))
g.h = lerp(g.h, step, cut)
g.level(g.disc(6, -80, 21), 19, 10)
g.flag = np.maximum(g.flag, smooth(18.6, 17.4, np.hypot(X - 6, Z + 80)) * (1 - smooth(9, 10, np.hypot(X - 6, Z + 80)) * .0))

g.path("high_street", [(0, 12, QUAY), (0, 8, QUAY), (0, -7, 6.6), (0, -15, 6.6), (0, -30, 13), (0, -40, 13), (6, -64, 19)], 5.2, "flag", .3, soft=3)
g.path("net_lane", [(-74, -10, 6.6), (-30, -10, 6.6), (30, -10, 6.6), (74, -10, 6.6)], 4.2, "cobble", .2)
g.path("bell_lane", [(-72, -33, 13), (0, -33, 13), (72, -33, 13)], 4.0, "cobble", .2)
g.path("west_way", [(-72, -10, 6.6), (-104, -6), (-134, -16), (-162, -30), (-184, -40), (-206, -44)], 3.2, "soil", .32)
g.path("cliff_way", [(-206, -44), (-232, -34), (-252, -14), (-250, 14), (-226, 44)], 2.2, "soil", .34)
g.path("terrace_way", [(-134, -16), (-150, 14), (-172, 42), (-196, 62), (-226, 44)], 2.4, "soil", .34)
g.path("north_way", [(6, -96, 19), (-4, -110), (-26, -122)], 2.4, "soil", .34)
g.path("ridge_way", [(-26, -118), (-74, -98), (-124, -92), (-172, -78), (-200, -56)], 2.0, "soil", .34)
g.path("east_way", [(72, -10, 6.6), (98, -16), (126, -30), (160, -26), (196, -20), (232, -12), (256, -4)], 3.0, "soil", .32)
g.path("beach_way", [(196, -20), (210, 6), (202, 30), (206, 46, 1.6)], 2.2, "soil", .36)
g.path("light_way", [(-70, 26, QUAY), (-84, 40, 2.6), (-92, 66), (-99, 92), (-108, 104)], 3.0, "cobble", .32)
g.path("mole_way", [(72, 26, QUAY), (88, 46, 2.4), (100, 72), (112, 98, 2.4), (109, 112, QUAY), (104, 118.5, QUAY)], 3.0, "cobble", .32)
for x, z in ((110, 111), (108.5, 114), (106.5, 117), (106, 120)):  # firm ground onto the mole
    g.level(g.disc(x, z, 4.), QUAY, 6)
light_y = float(g.at(-110, 106))
g.level(g.disc(-113, 108, 9), light_y, 5, "flag")

# --- Buildings --------------------------------------------------------------------------------
KINDS = ["aster_house_a", "aster_house_b", "aster_house_c", "aster_house_d"]
ROW = [-67.5, -54, -41, -28, -14, 14.5, 28.5, 42, 55, 68]
for i, x in enumerate(ROW):
    g.build(KINDS[(i * 3 + 2) % 4], x, 3.4, 0, QUAY, "town", plot=False)          # along the quay
    g.build(KINDS[(i * 2 + 1 + i // 3) % 4], x + 2 * (-1) ** i * (abs(x) > 20), -18.6, 0, 6.6, "town", plot=False)  # above Net Lane
    g.build(KINDS[(i + 2 + i // 4) % 4], x - 1.5 * (-1) ** i * (abs(x) > 20), -41.8, 0, 13, "town", plot=False)     # above Bell Lane
for s_ in (-1, 1):
    for i in range(9):
        x = s_ * (8.1 + i * 8)
        g.prop("aster_terrace_a", x, -4.0, 0, QUAY, claim=False)
        g.prop("aster_terrace_b", x, -27.0, 0, 6.6, claim=False)
g.build("aster_hall", 6, -80, 0, 19, "town", plot=False)
g.build("aster_light", -113, 108, 40, light_y, "land", plot=False)
for x, z, yaw, k in ((-118, 16, 20, 3), (-150, 78, -30, 1), (148, -44, 180, 3), (216, -34, 150, 1), (-86, -34, 60, 0), (92, 4, -70, 0)):  # farms and lookouts
    g.build(KINDS[k], x, z, yaw, None, "land", soft=6)

# The old arcade, its line running along the western height towards the sea.
line = [(-262 + i * 7.0 * .94, -58 + i * 7.0 * .34) for i in range(9)]
base = float(np.mean([g.at(x, z) for x, z in line]))
for i, (x, z) in enumerate(line):
    y = float(g.at(x, z))
    g.level(g.disc(x, z, 5), lerp(y, base, .7), 5)
for i, (x, z) in enumerate(line):
    if i in (4,):
        continue
    g.prop("aster_arcade_broken" if i in (0, 5, 8) else "aster_arcade", x, z, -20 + (180 if i in (8,) else 0), sink=.12)
for x, z in ((-222, -22), (-212, -18), (-236, -28)):
    g.prop("aster_column" if x != -212 else "aster_stump", x, z, 30, sink=.15)
for x, z, k in ((-24, -128, 0), (-34, -124, 1), (-14, -124, 1), (30, -118, 0)):
    g.prop("aster_column" if k == 0 else "aster_stump", x, z, 70 * k, sink=.15)

# --- Waterfront ---------------------------------------------------------------------------------
for i in range(20):
    g.prop("quay", -76 + 4 + i * 7.62, 35.2, 0, QUAY, claim=False)
PIERS = [(-24, 5), (30, 5), (58, 3)]
for x, n in PIERS:
    for i in range(n):
        g.prop("pier", x, 38.2 + i * 6, 0, QUAY, claim=False)
        if i % 2:
            g.prop("lamp_harbor", x + 1.35, 38.2 + i * 6, -90, QUAY, claim=False)
for i in range(9):                                                   # the mole, from the east horn
    g.prop("aster_mole", 104 - i * 7.9, 120.5 + i * .55, 4, QUAY, claim=False)
g.prop("lamp_harbor", 104 - 8 * 7.9, 125, 0, QUAY, claim=False)
g.boat("aster_trader", -34.5, 57, 180)
g.boat("aster_trader", 42.5, 62, 0)
g.boat("aster_trader", -6, 238, 70)
g.boat("aster_trader", 214, 190, -60)
g.boat("aster_felucca", -13.5, 50, 8)
g.boat("aster_felucca", 21.5, 44, 176)
g.boat("aster_felucca", 66, 92, 40)
g.boat("aster_felucca", -190, 176, 100)
g.boat("aster_felucca", 292, 92, 200)
for i, (x, z, yaw) in enumerate(((-64, 40, 90), (-54, 40.5, 86), (52, 44, 5), (64, 45, 178), (72, 41, 80), (-68, 62, 20), (8, 41, 92), (212, 62, 30))):
    g.boat(["rowboat", "fishing_boat", "sailboat_teal", "rowboat", "sailboat_red"][i % 5], x, z, yaw)
g.prop("harbor_crane", 12, 30.5, 90, QUAY)
for i, (x, z) in enumerate(((-56, 21), (-48, 21), (-40, 21), (14, 17), (36, 20), (46, 21), (54, 21))):
    g.prop("aster_stall_" + "ab"[i % 2], x, z, 180 * (i % 2), QUAY)
for piece, x, z, yaw in (("cargo_a", -20, 31, 12), ("cargo_b", -29, 30, 80), ("cargo_a", 34, 31, 100), ("rope_spool", -33, 32, 0), ("rope_spool", 39, 31, 0),
                         ("net_rack", 64, 27, 0), ("fish_rack", 70, 20, 90), ("cart", -12, 26, 70), ("cargo_a", 6, 27, 45), ("notice_board", -8.5, 12.5, 180), ("bench_broad", -62, 29.5, 180),
                         ("cargo_b", 100, 121.5, 20), ("rope_spool", 89, 119, 0), ("skiff_rack", 66, 14, 20)):
    g.prop(piece, x, z, yaw, QUAY)
for x in (-70, -44, -8, 20, 44, 72):
    g.prop("lamp_quarter", x, 33, 180, QUAY)
for s in (-1, 1):
    for z in (9, -8, -14.5, -31, -38, -56):
        g.prop("lamp_quarter", s * 3.6, z, 90 * s)
    for x in (24, 54):
        g.prop("lamp_quarter", s * x, -6.4, 180)
        g.prop("lamp_quarter", s * x, -29.4, 180)
for a in range(6):
    t = np.radians(30 + a * 60)
    g.prop("planter", 6 + 15.6 * np.sin(t), -80 + 15.6 * np.cos(t), 30 + a * 60, 19)
for x, z, y in ((-60, 21, QUAY + 4.6), (52, 24, QUAY + 4.6)):
    g.prop("bunting", x, z, 0, y, claim=False)
g.prop("well", 9, -34, 0)
g.prop("bench_broad", -10, -110, 160)
g.prop("bench_broad", 250, -9, 100)
g.prop("lookout", 262, 6, 60)
g.prop("signpost", -78, -6, 40)
g.prop("signpost", 79, -7, -40)
g.prop("signpost", 199, -14, 20)
g.prop("signpost", -139, -11, 60)
for x, z, yaw, by in ((-292, 38, 60, 1.0),):
    g.build("aster_sea_arch", x, z, yaw, SEA, plot=False)
for x, z, by in ((-268, 92, 0), (-300, -92, 0), (296, 52, 0), (196, -124, 0), (-218, -150, 0), (80, -160, 0)):
    g.prop("aster_stack", x, z, x * 7 % 360, SEA + by, claim=False)

# --- Olive terraces on the south-west slope, held by dry walls ----------------------------------------
grove = smooth(6, -10, g.rect(-168, 72, 46, 34, 10)) * (g.road_d > 1)
for row in range(4):
    for i in range(16):
        x, z = -212 + i * 4.05, 46 + row * 15 + 3 * np.sin(i * .5 + row)
        if g.at(x, z, grove) > .4 and g.at(x, z, g.road_d) > 2.4 and g.free(x, z, 2) and g.at(x, z) > 3:
            slope = float(g.at(x, z + 2) - g.at(x, z - 2))
            if abs(slope) < 2.6:
                g.prop("aster_wall", x, z, float(-np.degrees(np.arctan(1.5 * np.cos(i * .5 + row) / 4.05))), claim=False, sink=.1)
r = np.random.default_rng(5)
slope = g.slope()


wood = smooth(-.2, .25, g.noise(70, 3, 21))
pines = np.clip(smooth(96, 130, X) * smooth(272, 240, X) * (.5 + .5 * wood) + smooth(-60, -96, Z) * wood * .8 + smooth(-150, -110, X) * smooth(-60, -96, X) * wood * .4, 0, 1) * (Z < 40)
g.grove("aster_pine", pines, 5200, 6.4)
g.grove("aster_olive", np.clip(grove + .12 * (X < -110) * (Z > -10), 0, 1), 1500, 5.6)
g.grove("aster_cypress", np.clip(smooth(40, 12, np.abs(np.hypot(X - 6, Z + 80) - 30)) * .6 + smooth(60, 20, np.hypot(X + 200, Z + 20)) * .5 + .12, 0, 1) * (Z < 60), 700, 4.2, (.75, 1.15), .9, 3.)
for x, z in ((-74, 30), (-58, 14.4), (-28, 13), (28, 13), (44, 13.4), (73, 31), (-5.5, 13), (188, 48), (222, 46), (232, 40), (180, 44), (92, 30)):
    if g.at(x, z) > .8:
        g.upright("aster_palm", x, z, r.uniform(0, 360), r.uniform(.85, 1.15), 2.)

# --- Ground cover and small growth -----------------------------------------------------------------
sand = smooth(5, 2, g.h) * smooth(.4, .2, slope) * (g.h > -3)
g.pebble = np.maximum(g.pebble, sand * beach * .9)
dry = smooth(.1, .6, g.noise(34, 3, 30))
g.soil = np.maximum(g.soil, .42 * dry * (d > 4) * (1 - g.flag))
g.litter = np.maximum(g.litter, g.forest * 1.1)
open_ = np.clip(1 - 1.4 * np.maximum(g.flag, g.cobble), 0, 1) * (slope < .8) * (d > 5)
GREEN, SILVER = (.4, .5, .36), (.5, .56, .52)
g.scatter("shrub_green", open_ * (.35 + .65 * wood), 210, (.7, 1.5), GREEN)
g.scatter("shrub_blossom", open_ * dry, 70, (.7, 1.3), (.5, .5, .5))
g.scatter("boulder_a", open_ * (.3 + dry) * .7, 34, (.6, 1.5), (.62, .58, .5))
g.scatter("boulder_c", (d > 4) * smooth(.3, .7, slope), 14, (.7, 1.3), (.62, .58, .5))
g.scatter("boulder_c", (d < 3) * (d > -12) * steep, 26, (.8, 1.7), (.6, .57, .5), low=-6)
g.scatter("crag", (d > 1) * (d < 22) * steep, 26, (.7, 1.5), (.62, .58, .5), low=.4)
g.scatter("reeds", (np.hypot(X - 170, Z - 58) < 24) * (g.h < 2.4) * 1., 90, (.6, 1), low=.1)

# --- What the game asks of the place --------------------------------------------------------------------
g.plan.update({
    # x, z, turn, what, trade, species, age, from, till, and for strollers the other end. Nobody has a name yet.
    "folk": [
        [-18, 28.5, 90, "carry", "deckhand", "bear", 34, 5, 20], [31.5, 29, 200, "carry", "porter", "otter", 29, 5, 19], [16, 26, 270, "look_out", "sailor", "human", 47, 6, 23],
        [-24, 64, 180, "fish", "fisher", "otter", 61, 5, 12], [30, 64, 180, "fish", "fisher", "human", 38, 14, 21], [58, 52, 180, "fish", "fisher", "aquatic", 25, 5, 18],
        [-56, 19, 0, "work_counter", "seller", "lynx", 44, 7, 19], [-40, 19, 0, "work_counter", "merchant", "dwarf", 52, 7, 19], [14, 15, 0, "work_counter", "seller", "elf", 33, 7, 19], [46, 19, 0, "work_counter", "seller", "strixis", 40, 7, 19],
        [-54, 24, 180, "talk", "resident", "human", 31, 8, 21], [-52.6, 24.6, 130, "talk", "resident", "deer", 28, 8, 21],
        [64, 29, 180, "work_hammer", "sailmaker", "wolf", 50, 7, 18], [-62, 28.9, 180, "sit", "resident", "dwarf", 70, 9, 22],
        [6.5, -31.5, 180, "idle", "resident", "highland", 40, 6, 21], [2, -66, 180, "read", "pilot", "strixis", 58, 8, 20], [-103, 99, 200, "talk", "keeper", "human", 66, 0, 24],
        [-70, 24.6, 270, "idle", "resident", "lynx", 27, 7, 22, 70, 24.6], [68, 10.4, 90, "idle", "courier", "wolf", 23, 6, 21, -66, 10.4], [0, 6, 0, "idle", "sailor", "human", 36, 7, 24, 0, -52],
        [-60, -12, 270, "idle", "resident", "elf", 45, 8, 21, 58, -12],
    ],
    "sayings": ["Ring the bell at the west pier and somebody sails.", "The breakwater is dry all the way out, if you mind the last stone.", "Up the steps for the Pilots' Hall. Mind the last flight.", "The pines are a quiet walk, if the pines leave you quiet.",
                "Sylvaris takes a day under sail. Varkhûl takes longer and feels it.", "If the light hums, that's the wind. If it stops, that's also the wind.", "There is an old arcade west of the town. Nobody here built it."],
    "quay": [22, QUAY, 27, 5], "harbor": [-14.5, 32.2, 180], "landing": [-24, 60, 0, QUAY], "words": "Aster Quay, the free port",
    "rests": [["the lodging above the quay in Aster Quay", -41, 12.6, 0]],
    "edge": "Open sea. Only a ship goes further.",
    "districts": [["The Quays", 0, 22, 52], ["The Pilots' Hall", 6, -80, 26], ["The Old Arcade", -232, -46, 34], ["The Tuned Light", -112, 107, 22], ["The Pine Headland", 236, -10, 34]],
    "finds": [["the cove below the pines", 206, 52, 16], ["the arch in the sea", -262, 30, 24], ["the columns on the north cliff", -24, -124, 12], ["the olive terraces", -170, 66, 20]],
    "treasures": [["aster_cove", "wild_cache", "chest", 216, 50, 200], ["aster_arcade", "hidden", "satchel", -251, -46, 30], ["aster_columns", "wild_cache", "satchel", 34, -121, 90], ["aster_mole", "wild_cache", "chest", 47, 123, 90, QUAY]],
    "walk": [[0, 24], [-60, 24], [0, 20], [0, -10], [0, -33], [6, -62], [0, -33], [60, -33], [0, -33], [0, -10], [72, -10], [126, -30], [196, -20], [256, -4]],
    "sounds": [["gulls", 0, 14, 60, -8, 110, 5, 20], ["gulls", -110, 34, 108, -12, 80, 5, 20], ["gulls", 240, 30, 10, -13, 80, 5, 20], ["lapping", 0, 0, 38, -10, 40, 0, 24], ["lapping", -60, 0, 42, -11, 34, 0, 24],
               ["lapping", 206, 0, 56, -9, 40, 0, 24], ["bells", -113, 24, 108, -9, 120, 5, 22], ["bells", 6, 24, -80, -16, 44, 6, 21], ["crickets", 160, 16, -30, -14, 90, 18, 5], ["crickets", -170, 16, 60, -14, 80, 18, 5],
               ["birds", 170, 24, -40, -12, 90, 5, 19], ["workshop", 60, 2, 20, -13, 34, 7, 17]],
    "notes": [
        ["pilots_table", 6, -76.4, "Look over the pilots' table", "The pilots' table", ["Blue tile, laid round like a sea. Every harbor on it is a brass stud, and thin wires join them two and two.", "Where a wire is bright, the harbors at its ends are tuned to the same note, and a ship may sail in at one and out at the other.", "Three wires from Aster Quay are bright today. The rest are cut, or were never strung."], 2.4],
        ["tuned_bell", -107, 102.4, "Listen at the light", "The Tuned Light", ["The great bell under the lamp is humming, though nobody has struck it. Somewhere a harbor is answering.", "A pilot's saying is painted by the door: TASTE IT BEFORE YOU SEE THE SAIL."], 2.6],
        ["quay_board", -8.5, 11.6, "Read the union's board", "The harbor union", ["ARRIVED TODAY: eleven sail. EXPECTED: as the bell tells it.", "Crews for Sylvaris: mind the hour of rain. Crews for Varkhûl: land on the western shore only, and stay off the cooled stones.", "Berths are free. Quarrels are not."], 2.0],
        ["arcade_stone", -228, -39, "Look at the fallen arches", "The old arcade", ["The arches walk to the edge of the cliff and stop. The last of them stands with one foot over the water.", "The stone is older than the town, and nobody in the town will say how much."], 2.6]],
})
LOOK = {
    "ground": {"turf": "#b8a45cb0", "earth": [1.18, 1.02, .82], "sand": [1.02, 1.02, .96], "stone_tint": [1.2, 1.13, .99], "beach": [.8, 2.6], "bare_from": 70.0, "snow_from": 900.0},
    "meadow": {"wash": [1.18, 1.0, .6], "tide": 2.2},
    "sea": {"shallow": "#5fd0c0", "deep": "#0b4a6b", "wave_height": .13},
    "haze": .00042, "mood": {"sun": "#fff0d050", "shade": "#a9c8f060", "air": "#bfe0f450", "strength": 1.08, "fill": 1.04},
    "air": {"drift": ["#f4e9c0", "#e8a7b8"], "amount": 24},
}


def horizon(x, z, out):
    return np.full_like(x, -60)


g.beyond(horizon)
if __name__ == "__main__":
    g.write((-24, 28), look=LOOK)
    np.save(g.work + "/h.npy", g.h)
