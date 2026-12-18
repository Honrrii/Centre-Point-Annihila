# World development: North Road (WD0)

North Road is the first slice of the country around Bellhaven: a small, finished demonstration before any large-scale world generation. It leaves the village through the gap between the two houses north of the plaza, crosses the brook on Petra's stone crossing, follows the brook up into the west hills, climbs a knoll to a lookout over the lake, and forks east to a working beach.

Status: demo on branch `claude/project-thread-p8cez0`, not reviewed yet. Henry has final say on everything here; Petra reviews style.

## Visit it

1. Launch the game as usual (README). Walk north from the plaza, between the two houses, up the steps and onto the crossing.
2. Follow the road past the waystones and the signpost. Left at the fork climbs to the lookout (bench and cairn); right goes down the shore road to the beach (skiff, drying rack, stepping stones over the brook mouth).
3. Everything in the village is where it was: Mina, Jo, the fish stall clue, Tintinnel, the pier and the harbor stream-in.

## Check it

- `godot --headless --script tests/run.gd -- outskirts` checks that the land meets the village ground and terraces at the seam, Petra's plants north of the seam keep their footing, the brook never runs uphill, the road stays under 30 degrees, the beach meets the lake at the foam line, a scripted walk reaches the lookout and the beach and comes home, the lake and the edges hold the player, and the lookout's line of sight to the town is open.
- **Shift+F7** (or `-- --route-benchmark --route=north_road`) runs the route benchmark along North Road. Both routes now include a `no_outskirts` pass that hides North Road, so its cost shows against the baselines either side. Only runs on Henry's laptop count.
- `xvfb-run godot --fixed-fps 60 --script tests/run.gd -- census <folder> baseline,no_outskirts north_road` saves screenshots and draw counts at six North Road views and the fish stall. In the cloud container this uses software rendering: pictures show layout and colour, not speed, and lighting can differ slightly from a GPU.

## How it is built

| Part | Source | Notes |
| --- | --- | --- |
| Land, brook, road | `game/world/bellhaven/outskirts/north_road.gd` | Built at load from a seed (about 0.3 s in the container). Faceted height field, one colour per triangle, drawn with Petra's `leaves.gdshader` so it matches `grove.glb`. About 15,000 triangles and one collision mesh. |
| Brook water | `game/world/bellhaven/outskirts/brook.gdshader` | Ripples flow downstream; colours taken from the lake. |
| Props | `pipeline/blender/outskirts/north_road_kit.py` → `game/assets/bellhaven/outskirts/north_road_kit.glb` | 12 original pieces built in Blender Python, Petra's method: per-face palette colours in a "Tint" vertex colour layer, one white material. 56 to 444 triangles each, all within `prop_small`. Registered in `asset_budgets.json`, not marked approved. |
| Plants | Petra's `grove.glb` meshes and material settings | Placed by rules (forest mask, slope, spacing, keep roads, brook, lookout view and beach clear), grouped in 32 m cells so the camera skips cells it can't see. 63 trees, about 1,250 small plants and rocks. |
| Skiff | Petra's skiff mesh from the village kit | Beached at the shore. |

Rebuild the kit: `python3 pipeline/blender/outskirts/north_road_kit.py` (bpy module) or `blender -b -P pipeline/blender/outskirts/north_road_kit.py` (Blender 4.3+), then open the project once to reimport.

Tools are all free: Godot 4.8 (MIT), Blender (GPL; files made with it are ours), Krita (GPL; same). No third-party assets or addons are used in this slice.

## Changes to Petra's village scene

`market.tscn` changes only at its north edge:

- The ground and the four terrace boxes now end at z = -53, at the old north wall, instead of running on to z = -75 behind it, so the new land takes over there. Their tops are unchanged.
- The north wall is split to leave a 2.75 m gap at the crossing (x -6.75 to -4), and the west wall is shortened to the seam. North Road has its own walls beyond.
- `Outskirts` (North Road) is added after `Countryside`.

At load, one of Petra's River Birches (index 16 in `grove.json`, at x -5.9, z -57.2) is moved 4 m west to x -10, z -56.6, because it stands in the middle of the stone crossing and blocks the path once trunks have collision. Nothing else of Petra's moves.

## For Petra

1. Do the kit and the ground colours fit the village? The palette uses your oak, cream, teal, gold and rope, plus fieldstone greys and two mosses.
2. The crossing birch: could `plant.py` keep trees off the crossing (x -8 to -4, z -63 to -53), so the move above can go?
3. `water.gdshader` draws its shoreline foam at a fixed x = 7.93. North Road's beach is shaped to meet it. If the shoreline ever moves, both need to move together; a shader parameter would make that easier.
4. When Bellhaven v0.10 is ready, I'll reconcile it with this branch. Anything that changes the north edge of the village (terraces, the hall, the groves north of the plaza) affects the seam.

## Known limits

- The lookout sees over the treetops to the lake and mountains; the village roofs are mostly hidden behind the grove north of the plaza. Opening that view would mean moving some of Petra's trees, which is Petra's call.
- Trees add triangles: each grove tree is about 9,300. At the fish stall view, draw calls go from 171 to 284 with North Road (software renderer count; most of the extra work is outside the frame, in shadows and cells behind the houses). The `no_outskirts` pass measures the real cost on the laptop.
- This is a demo, not a terrain system. For the larger world, see the evaluation and plan (Terrain3D for terrain, the current cells for plants, ProtonScatter as an optional editor tool).
