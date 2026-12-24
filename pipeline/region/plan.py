"""The masterplan of Greater Bellhaven: one place for where everything goes.

Metres in the game's own axes: x runs east, z runs south, the village plaza is
near (0, -38). shape_land.py turns this file into land, ground cover, plants and
the placement data the game streams (game/world/bellhaven/region/). Change a
number here, rerun shape_land.py and the bake, and the region follows.

Honri's sketch (ExpandedBellhaven) sets the arrangement: mountains and the sky
ring in the north, the upper city below them, the grand bridge, Old Bellhaven,
the harbor and lake to the east, woods in the west, farms in the south-west and
the southern road.
"""

# The region, on a one-metre grid.
X0, X1, Z0, Z1 = -704, 384, -832, 512
CORE = (-72, 20, -134, 40)  # village and North Road land, shaped by ENV-004 and WD0
WATER = -0.55

# --- Everyone fits: measures shared by the plan, the building kit and the tests.
# Codex sections 08, 09, 10, 14: antlers and horns, broad bodies, small bodies, tails.
FIT = {
    "door_width": 1.7, "door_height": 2.8, "grand_door_width": 2.4, "grand_door_height": 3.6,
    "ceiling": 3.3, "lane_width": 3.6, "indoor_aisle": 1.3,
    "town_construct": 3.0,  # tallest resident; giants stay in the open wilds (Honri, 22 Dec 2026)
    "counter_low": 0.72, "counter_high": 1.05, "seat_small": 0.32, "seat": 0.46, "seat_broad": 0.52,
    "bench_depth_broad": 0.62, "tail_gap": 0.24, "ramp_max_degrees": 14,
}

DISTRICTS = [
    # name, centre, radius shown on the map, one line
    ("Old Bellhaven", (-4, -22), 40, "the village as it was, kept whole"),
    ("Golden Waterfront", (-14, 118), 70, "fish market, wharf, boat shed, shore homes"),
    ("Artisan Quarter", (-152, 72), 56, "arcaded square of workshops"),
    ("Upper Bellhaven", (-60, -520), 130, "terraced city of pale stone and the great bell"),
    ("Grand Crossing", (-40, -322), 50, "stone bridge over the gorge"),
    ("Farmlands", (-280, 320), 150, "fields, orchard, barns, two windmills"),
    ("Bellhaven Wilds", (-370, -90), 170, "woods, stream, ruins, cave"),
]

# --- Roads: [name, half width, surface, points (x, z)], in the order they are laid.
# Surface: cobble, soil or flag (pale paving).
ROADS = [
    ("south_gate", 1.8, "cobble", [(0.2, 17), (2.4, 26), (1, 34), (-2, 42), (-9, 52), (-15, 62), (-19, 74)]),
    ("promenade", 3.6, "cobble", [(-19, 74), (-19, 92), (-19, 112), (-19, 134), (-20, 156), (-26, 176), (-34, 196)]),
    ("quarter_road", 2.4, "cobble", [(-19, 74), (-40, 74), (-66, 78), (-92, 74), (-112, 72), (-124, 72)]),
    ("south_road", 2.4, "soil", [(-66, 78), (-72, 104), (-68, 140), (-78, 180), (-104, 222), (-140, 262), (-160, 306), (-150, 356), (-126, 410), (-112, 460), (-106, 508)]),
    ("shore_link", 1.6, "soil", [(-34, 196), (-52, 200), (-78, 180)]),
    ("farm_road", 1.9, "soil", [(-160, 306), (-200, 300), (-250, 312), (-300, 306), (-350, 322), (-392, 352)]),
    ("mill_track", 1.4, "soil", [(-250, 312), (-262, 270), (-290, 236), (-322, 214)]),
    ("orchard_track", 1.4, "soil", [(-150, 356), (-196, 372), (-246, 384), (-300, 376), (-350, 322)]),
    ("quarter_to_farms", 1.7, "soil", [(-160, 112), (-170, 144), (-196, 182), (-226, 226), (-262, 270)]),
    ("north_road", 2.6, "soil", [(-12, -134), (-14, -152), (-34, -166), (-62, -176), (-72, -192), (-56, -206), (-28, -212), (-22, -228), (-36, -246), (-40, -276)]),
    ("wilds_east", 1.5, "soil", [(-72, -192), (-94, -190), (-128, -176), (-168, -164), (-214, -160), (-262, -160), (-316, -168)]),
    ("wilds_ruins", 1.3, "soil", [(-262, -160), (-268, -120), (-282, -84), (-296, -60), (-299, -46), (-308, -36), (-318, -24)]),
    ("giants_path", 1.4, "soil", [(-318, -24), (-352, 10), (-396, 44), (-440, 66)]),
    ("wilds_cave", 1.2, "soil", [(-316, -168), (-366, -178), (-410, -186), (-446, -178), (-470, -158)]),
    ("wilds_south", 1.4, "soil", [(-318, -24), (-292, 16), (-256, 44), (-226, 70), (-208, 88), (-188, 92)]),
    ("gate_street", 4.0, "flag", [(-40, -372), (-42, -392), (-50, -410), (-60, -424)]),
    ("upper_west", 2.6, "flag", [(-60, -424), (-100, -424), (-140, -430), (-164, -452), (-168, -480), (-150, -490), (-120, -490)]),
    ("upper_east", 2.6, "flag", [(-120, -490), (-60, -490), (-10, -490), (20, -496), (32, -520), (28, -548), (6, -564), (-20, -566)]),
    ("upper_north", 2.6, "flag", [(-20, -566), (-60, -566), (-100, -566), (-138, -572), (-150, -596), (-136, -620), (-110, -636), (-84, -640)]),
    # Footpaths to what there is to find in the woods.
    ("trail_hall", .9, "soil", [(-396, 44), (-418, 22), (-432, 2), (-438, -8)]),
    ("trail_camp", .9, "soil", [(-318, -24), (-348, -44), (-384, -48), (-412, -58)]),
    ("trail_spires", .8, "soil", [(-428, -62), (-462, -72), (-492, -72), (-496, -98)]),
    ("trail_north", .9, "soil", [(-214, -160), (-204, -178), (-188, -192)]),
    ("trail_cairns", .9, "soil", [(-292, 16), (-262, -8), (-232, -34), (-206, -56), (-192, -82)]),
]

# --- Water
RIVER = [(60, -292), (20, -300), (-20, -316), (-60, -326), (-120, -342), (-190, -336), (-262, -350), (-330, -346), (-372, -352)]
STREAM = [(-486, -238), (-452, -216), (-420, -206), (-384, -150), (-346, -128), (-306, -128), (-250, -136), (-196, -128), (-146, -112), (-104, -100), (-72, -88)]
STREAM_Y = [40, 38, 35.5, 31, 29.5, 28, 25, 21.5, 18.2, 17, 16.2]  # its surface at each of those points
POND = (-346, -124, 17)
# Where all of it comes from and goes. Between its points a river finds its own way
# down the valleys (waterways.py). Snow lies above about 110 m; two tarns gather it.
# A ford is a shallow bar anyone can wade.
# name: half width, points from source to end, height of its end, radius of the pool it rises in
RIVERS = {
    "tarn_brook": {"half": 1.6, "way": [(-592, -306), (-512, -262), (-486, -238)], "end": 40.0, "rise": 13, "tallest": 15},
    "snow_river": {"half": 3.6, "way": [(-560, -500), (-430, -362), (-392, -353), (-384, -353)], "end": 34.0, "rise": 17, "tallest": 13},
    # The lake drains south and is gone behind the hills.
    "outflow": {"half": 6.0, "way": [(236, 196), (236, 258), (214, 330), (236, 420), (224, 512)], "end": -2.2, "level": (256, -0.55), "tallest": 4, "ford": (216, 300)},
    # A spring under the southern hills, gone into the outflow.
    "meadow_brook": {"half": 1.3, "way": [(40, 452), (120, 392), (214, 330)], "end": None, "rise": 4, "tallest": 3},
}

# The lake's far shores: (from, to, half width) of land that reaches out into it. The
# last few are islets.
HEADLANDS = [
    ((400, -30), (282, -62), 24), ((400, -430), (296, -398), 28), ((140, 262), (126, 166), 15), ((120, -660), (158, -560), 20),
    ((206, -214), (199, -200), 9), ((222, -190), (223, -188), 5), ((181, 44), (190, 38), 7), ((262, -268), (268, -262), 8),
]
RANGE_HEIGHT = 620.0  # how high the mountains would stand if nothing wore them down

# --- Level ground: (name, x, z, half width, half depth, height, soft edge)
TERRACES = [
    # Upper Bellhaven steps up to the bell. Heights are the floors of four terraces.
    ("gate_terrace", -62, -406, 118, 34, 38.0, 1.5),
    ("market_terrace", -62, -482, 112, 40, 49.0, 1.5),
    ("scholars_terrace", -62, -566, 98, 42, 62.0, 1.5),
    ("bell_terrace", -62, -644, 44, 34, 76.0, 1.5),
]

# --- Fields: (crop, centre x, z, width, depth, yaw)
FIELDS = [
    ("wheat", -212, 336, 66, 46, 8), ("wheat", -290, 342, 60, 40, -6), ("wheat", -322, 262, 48, 38, 14),
    ("sunflower", -206, 262, 44, 40, 24), ("cabbage", -120, 296, 40, 34, -20), ("cabbage", -340, 366, 46, 28, 20),
    ("pumpkin", -112, 344, 40, 30, -10), ("furrow", -226, 210, 38, 30, 38), ("furrow", -394, 300, 46, 40, 10),
    ("flax", -128, 214, 30, 34, -34), ("wheat", -92, 268, 32, 50, -12), ("flax", -276, 424, 60, 34, 4),
    ("cabbage", -204, 420, 50, 30, 12),
]
ORCHARD = (-238, 400, 88, 30, 6)  # rows of fruit trees
PASTURE = [(-372, 392, 52, 38), (-330, 306, 26, 16)]

# Where the walking giant circles (region_colossus.gd): x, z, half width, half depth of open grass
GLADE = (-430, 46, 24, 20)
# Kept open and gentle whatever the hills do round it: x, z, radius and,
# where given, a height to settle to. The first five are where large things live;
# the last lets the ranger's lodge down to the path.
CLEARINGS = [(-430, 46, 24, 27.0), (-462, 82, 12), (-470, -110, 12), (-330, -40, 12), (-240, 20, 12), (-264, -182, 24, 35.0)]

# Level floors for camps and for constructs that keep a round: x, z, radius, flat to about 0.4 m.
CAMPS = [(-442, -4, 19), (-289, 6, 12), (-414, 70, 11), (-317, -26, 8), (-258, -15, 9)]

# --- Buildings: (piece, x, z, yaw degrees). Fronts face +z (south) before turning.
# A piece name ending in _o opens: its door stands open and it has rooms inside.
WATERFRONT_BUILDINGS = [
    ("market_hall_o", -2, 118, 90), ("harbor_office_o", -29, 88, 90), ("inn_o", -31, 108, 90),
    ("chandlery_o", -29, 127, 90), ("smokehouse_o", -30, 144, 90), ("house_a", -30, 160, 82),
    ("netloft", -11, 81, 90), ("house_c", -48, 92, 96), ("house_b", -50, 110, 84), ("house_f_o", -49, 128, 90),
    ("house_d", -50, 146, 96), ("house_e", -46, 164, 84), ("boatshed_o", -12.5, 158, 90),
    ("stilt_home_a", 32, 186, 90), ("stilt_home_b", 45, 201, 90), ("stilt_home_a", 58, 213, 80), ("stilt_home_b", 15.5, 54, 96),
    ("house_g", -52, 60, 172), ("house_a", -36, 58, 184), ("house_h_o", -70, 60, 172), ("house_e", -90, 58, 176),
    ("house_c", -58, 182, 60), ("house_b", -84, 92, 0), ("house_d", -102, 92, -6),
    # Second pass: working places between the buildings (kit_more.py).
    ("harbor_light", -44, 207.5, 60), ("wash_house", -38.5, 150, 90), ("slip_hull", 3, 183.7, 20),
]
QUARTER_BUILDINGS = [
    # Around the square, fronts to the middle, arcades continuous.
    ("smithy_hall_o", -152, 44, 0), ("carpenter_o", -138, 44, 0), ("guildhall_o", -188, 72, 90),
    ("tailor_o", -166, 44, 0), ("bakery_o", -136.5, 101, 180), ("alchemist_o", -149.5, 101, 180), ("jeweler_o", -170, 101, 180),
    ("leather_o", -124, 47, -8), ("house_h_o", -122, 99, 176),
    ("house_f_o", -128, 26, 180), ("house_g", -146, 22, 184), ("house_b", -164, 22, 176), ("house_d", -182, 28, 150),
    ("house_c", -134, 124, 0), ("house_e", -178, 122, 10), ("house_a", -118, 122, -12), ("house_g", -196, 104, 70),
    ("house_d", -204, 46, 100),
    # Second pass: working places between the buildings (kit_more.py).
    ("dye_yard", -207.7, 78, 70), ("bottle_kiln", -204, 122, 40), ("timber_store", -142, 32, 0),
]
UPPER_BUILDINGS = [
    ("city_gate", -46.5, -401, 24),
    ("up_house_a", -96, -404, 0), ("up_house_b", -116, -404, 0), ("up_house_c_o", -136, -404, 0), ("up_house_b", 6, -406, 0),
    ("up_house_a", 26, -406, 0), ("up_house_c_o", -84, -388, 180), ("up_house_d", 40, -392, -90),
    ("up_house_b", -106, -386, 180), ("up_house_a", -126, -386, 180),
    ("library_o", -122, -508, 0), ("concert_hall_o", 2, -510, 0), ("up_house_c_o", -92, -470, 180), ("up_house_d", -110, -470, 180),
    ("up_house_a", -130, -470, 180), ("up_house_b", -28, -470, 180), ("up_house_d", -8, -470, 180), ("up_house_a", 14, -470, 180),
    ("up_house_b", -150, -508, 0), ("up_house_d", 34, -470, 180), ("up_house_c_o", -34, -510, 0),
    ("academy_o", -108, -590, 0), ("council_o", -12, -590, 0), ("up_house_d", -84, -548, 180), ("up_house_a", -104, -548, 180),
    ("up_house_b", -128, -546, 180), ("up_house_a", -36, -548, 180), ("up_house_c_o", -16, -546, 180),
    ("bell_tower_o", -62, -650, 0),
    # Second pass: working places between the buildings (kit_more.py).
    ("glasshouse", -141.5, -553.4, 0), ("glasshouse", 29, -576.7, 90), ("garden_walk", -104, -434, 0), ("garden_walk", 9.4, -538.4, 0),
    ("mirror_pool", -22.5, -434, 0), ("mirror_pool", -101, -533.9, 0),
]
FARM_BUILDINGS = [
    ("barn_o", -272, 300, 170), ("farmhouse_o", -232, 296, 190), ("barn_o", -368, 344, 150), ("farmhouse_o", -330, 338, 200),
    ("farmhouse_o", -176, 340, 80), ("granary", -286, 322, 0), ("mill_tower_o", -330, 204, 150), ("mill_tower_o", -412, 262, 100),
    ("house_f_o", -140, 330, -80), ("house_e", -180, 286, 160), ("house_b", -118, 246, 40), ("house_c", -172, 394, 40),
    ("house_g", -132, 384, -70), ("barn_o", -100, 316, 90), ("granary", -196, 354, 20),
    # Second pass: working places between the buildings (kit_more.py).
    ("field_shelter", -252.3, 337.9, 10), ("field_shelter", -350.6, 332.4, 160), ("field_shelter", -152.3, 267, 40),
]
WILDS_BUILDINGS = [
    ("ranger_hut_o", -274, -178, 20), ("ruin_arch", -318, -44, 20), ("ruin_wall", -330, -34, 80), ("ruin_wall", -306, -50, -10),
    ("ruin_tower", -334, -56, 30), ("ruin_wall", -300, -30, 110), ("hollow_tree_o", -398, -120, 40),
    ("cave_mouth", -478, -150, 90), ("cairn_ring", -214, -44, 0), ("resting_giant", -462, 82, 60), ("house_c", -112, -170, 150),
    # Second pass: working places between the buildings (kit_more.py).
    ("ranger_camp", -252, -186, 20), ("ranger_camp", -420, -60, 60), ("ranger_camp", -180, -200, 0),
    ("lookout", -290, -190, 0), ("lookout", -380, 40, 40), ("lookout", -190, -90, 0),
    ("stone_arch", -420, -168, 80), ("stone_arch", -241.5, 17.4, 60),
    ("rock_spires", -498, -110, 0), ("rock_spires", -360, -230, 0), ("rock_spires", -500, 20, 0), ("rock_spires", -180, -250, 0),
    ("fallen_oak", -291, -109, 20), ("fallen_oak", -399.5, -87, 100), ("fallen_oak", -200, -1.5, 140),
    ("ruin_hall", -289, -6.7, -70), ("ruin_hall", -441, -16, 30),
    ("glow_caps", -379, -106.3, 0), ("glow_caps", -302, -115, 0), ("glow_caps", -440, -200, 0),
    ("charcoal_mound", -230, -190, 0), ("charcoal_mound", -150, -140, 0), ("cairn_ring", -499.5, -60, 0), ("ruin_arch", -431, -35, 30),
]


# --- Harbor works: piers run east from the quay. (z, segments of 6 m, cross head?)
PIERS = [(98, 6, True), (133, 4, False), (149, 3, False)]
# [piece, x, z, yaw] set by hand; everything rhythmic (lamps, walls, fences) is
# laid along lines by dress_land.py.
STALLS = [
    # Golden Waterfront: a double row between the promenade and the hall.
    ("stall_fish", -13, 101, -90), ("stall_fruit", -13, 106, -90), ("stall_shell", -13, 130.5, -90), ("stall_bread", -13, 136, -90),
    ("stall_pots", -13, 141.5, -90), ("stall_fish", 1, 101, 0), ("stall_flowers", -13, 95, -90), ("stall_cloth", -13, 147, -90),
    # The square: two lines facing each other across the middle.
    ("stall_metal", -170, 63, 180), ("stall_cloth", -164.5, 63, 180), ("stall_pots", -140, 63, 180), ("stall_fruit", -134.5, 63, 180),
    ("stall_bread", -170, 81, 0), ("stall_flowers", -164.5, 81, 0), ("stall_metal", -140, 81, 0), ("stall_cloth", -134.5, 81, 0),
    # Upper market terrace.
    ("stall_flowers", -84, -488, 90), ("stall_cloth", -84, -478, 90), ("stall_fruit", -40, -488, -90), ("stall_pots", -40, -478, -90),
]
PIECES = [
    ("fountain_small", -152, 72, 0), ("caravan", -136, 73, 60), ("cart", -166, 72, 20), ("cargo_a", -120, 60, 10), ("cargo_b", -178, 92, -30),
    ("fish_rack", -2.5, 95.5, 60), ("fish_rack", -5.5, 88.5, 40), ("net_rack", -8, 90, 100), ("net_rack", -13.5, 169, 80), ("cargo_a", -3.4, 91.6, 15), ("cargo_b", -6.5, 143, 70),
    ("cargo_a", -15, 149.6, 80), ("cargo_b", -23.5, 137, 90), ("rope_spool", -3, 146, 0), ("rope_spool", -9.5, 86, 0), ("cart", -23.6, 99, 5), ("cart", -14, 88, 100),
    ("signpost", -23.8, 69.5, 20), ("signpost", -69.5, 82, 60), ("signpost", -118, 66, 0), ("signpost", -156, 302, 30), ("signpost", -68.5, -189, 0),
    ("signpost", -265.2, -156, 60), ("signpost", -313.2, -21, 100), ("signpost", -46, -272, 0),
    ("well", -66, 66, 0), ("well", -150, 116, 0), ("well", -224, 284, 0), ("bench_broad", -69, 74, 0),
    ("bench_broad", 5.6, 111, 90), ("bench_broad", 6.2, 123, 90), ("bench_broad", 5, 130, 90), ("bench_broad", -143, 72, -90), ("bench_broad", -161, 72, 90),
    # Farms
    ("trough", -372, 376, 20), ("trough", -334, 312, 0), ("beehives", -270, 396, 6), ("beehives", -206, 398, 186), ("haystack", -262, 318, 0), ("haystack", -257, 314, 0),
    ("haystack", -356, 356, 0), ("haystack", -110, 300, 0), ("scarecrow", -214, 338, 30), ("scarecrow", -292, 340, 200), ("scarecrow", -120, 296, 90), ("scarecrow", -322, 262, 0),
    ("cart", -240, 308, 95), ("cart", -184, 328, 60), ("caravan", -160, 292, 170),
    # Upper Bellhaven
    ("fountain_grand", -62, -482, 0), ("statue", -62, -566, 0), ("gazebo", 22, -432, 0), ("gazebo", -150, -392, 0), ("pergola", -84, -590, 0), ("pergola", -36, -590, 0),
    ("pergola", 34, -424, 90), ("gazebo", -142, -531, 0), ("fountain_small", -92, -626, 0), ("fountain_small", -32, -626, 0), ("fountain_small", -10, -424, 0),
    ("bench_broad", -62, -470, 180), ("bench_broad", -53.2, -490.8, -45), ("bench_broad", -50, -482, -90), ("bench_broad", -74, -482, 90),
    ("bench_broad", -70, -558, 135), ("bench_broad", -54, -558, -135), ("bench_broad", -40, -634, -90), ("bench_broad", -84, -634, 90), ("bench_broad", -50, -616, 180), ("bench_broad", -74, -616, 180),
    ("caravan", -30, -396, 40), ("caravan", -46, -300 + 14, 176), ("cart", -78, -412, 70),
    # Second pass: working places between the buildings (kit_more.py).
    ("skiff_rack", -14.5, 180, 70), ("notice_board", -36.1, 96.9, 90), ("notice_board", -22.4, 67, 160), ("kitchen_garden", -55.5, 160, 0),
    ("quarter_gate", -110, 72.5, 90), ("round_stage", -152, 81, 0), ("notice_board", -130, 66, -90), ("kitchen_garden", -150, 134, 0), ("kitchen_garden", -166.5, 11, 0),
    ("cider_press", -128, 134, 0), ("wayside_rest", -87.5, 82, 0), ("hen_house", -112, 132, 40),
    ("armillary", -44.5, -573.1, 0), ("sundial", -25, -520.3, 0), ("sundial", -126, -400, 0), ("sundial", -84, -660, 0),
    ("rose_arch", -85.5, -400, 0), ("rose_arch", 18, -424, 90), ("rose_arch", -98, -606, 0), ("rose_arch", -24, -606, 0),
    ("dovecote", -229, 283, 0), ("dovecote", -137, 344, 0), ("dovecote", -166, 384, 0), ("cider_press", -212.5, 382.8, 0),
    ("kitchen_garden", -244, 288, 10), ("kitchen_garden", -326, 326, 20), ("hen_house", -241.7, 302.9, 30), ("hen_house", -338.5, 345, 30), ("hen_house", -166, 336, 0),
    ("wayside_rest", -93.5, 194, -60), ("wayside_rest", -134.3, 423, -100), ("wayside_rest", -254.6, 59.9, 140),
]
FAR_TOWNS = [(760, 250, 1.6), (980, -420, 2.0), (-1150, 760, 2.2), (150, 1050, 1.8), (640, -1100, 2.0)]  # x, z, scale; the far land levels itself under them
SKY_RING = (120, 560, -2300, 2.6)  # a landmark to look at; what it means is Honri's to say
