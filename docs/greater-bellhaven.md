# Greater Bellhaven (Operation Golden Horizon)

Bellhaven is now the old heart of a region of 1.46 km² (1,088 by 1,344 m). Of that, 0.69 km² is dry land you can walk to from the harbor. The original village, its people, quests and lighting presets are kept, and the new land joins it by a gate in the south and the North Road.

![Masterplan](images/golden-horizon/masterplan.jpg)

![Before and after](images/golden-horizon/before-after.jpg)

More pictures are [below](#pictures). All are from the running game, on a software renderer.

## Try it

Import `game/project.godot` in Godot 4.8 and play. Walk south from the supper table for the waterfront (a minute), or north over the crossing for the bridge and the upper city.

| New control | Does |
| --- | --- |
| T | Changes the weather: clear, overcast, rain, fog, then back to the day's own |
| Ctrl+F7 | Walks all six region benchmark routes, about twelve minutes, hands off |
| Pause menu | **Save this moment** and **Return to saved moment** |

F5 still sets graphics quality. Start with `-- --no-region` to get the village as it was.

**Expect:** residents open shops, eat, stroll and go home by the clock. Press **F2** to step the light and **F12** to advance the village schedule. Talk to people with **E**; keepers also tell you what is on the counter.

## What is there

| District | Structures | Can be entered | Notes |
| --- | --- | --- | --- |
| Golden Waterfront | 24 | 8 | Market hall, inn, harbor office, chandlery, smokehouse, boat shed, piers, shore homes on stilts |
| Artisan Quarter | 18 | 10 | Smithy, carpenter, tailor, leatherworker, baker, alchemist, jeweler, guildhall |
| Upper Bellhaven | 29 | 10 | Four terraces, library, concert hall, academy, council house, great bell |
| Farmlands | 15 | 9 | Fields, orchard, barns, two mills, animals |
| Bellhaven Wilds | 11 | 2, and a cave | Ruins, stream and pond, ranger hut, hollow tree, resting stone construct, walking huge construct |
| **All** | **97** | **39** | Plus the grand bridge and about 2,100 placed props |

**People.** 120 inhabitants: the five villagers and 115 new residents, 80% nonhuman, in the numbers Honri set. Each has a home, a job, a schedule, traits, interests, ties and lines of their own. **Every new name, age, tie and line is provisional until Honri approves it**; they are all in `pipeline/region/residents.txt`, one person per line. "Estuary" is the working name for the aquatic people. Lamia are left out until they can move convincingly.

**Constructs.** Two in town, about 2.5 m tall. In the wilds one about nine metres tall circles a glade.

**Goods.** Counters fill and empty through the day. Bread depends on yesterday's flour, and smoked trout on yesterday's catch. There is no money yet.

**The sky ring** in the northern mountains is scenery only. Its meaning is undecided, so nothing in the game explains it.

## How it works

| Piece (`game/world/bellhaven/region/`) | Job |
| --- | --- |
| `region.gd` | Joins the region to the village and owns the rest |
| `region_land.gd`, `region_growth.gd`, `region_places.gd` | Land, plants and buildings, each loaded and dropped by distance |
| `region_people.gd` | Finds where each resident is from the clock. Only the nearest 26 at most (31 on Ultra) get a body |
| `region_life.gd`, `region_colossus.gd` | Herds, birds, butterflies, and the huge walking construct |
| `region_shops.gd`, `region_memory.gd` | Stock and supply; saving |
| `region_weather.gd`, `region_sound.gd` | Weather and wet ground; a pool of 12 moving voices, and the great bell |

Distant people aren't simulated. Their whole day was planned in advance by `people_plan.py`, so asking where someone is costs one lookup however far away they are.

### Rebuild

```
python3 pipeline/blender/region/region_kit.py /tmp/region     # building kit
python3 pipeline/region/shape_land.py /tmp/region             # land from plan.py
python3 pipeline/region/dress_land.py /tmp/region             # plants, props, fields
cd game && godot --headless --script tools/run_tool.gd -- res://tools/bake_region.gd /tmp/region land   # or: kit
cd .. && python3 pipeline/region/people_plan.py /tmp/region   # schedules and walks
python3 pipeline/region/benchmark_routes.py /tmp/region
python3 pipeline/region/draw_masterplan.py /tmp/region docs/images/golden-horizon/masterplan.jpg
```

To move a building or a road, change one line in `pipeline/region/plan.py` and rebuild.

## Checked

Headless, in a cloud container, Godot 4.8:

- **The original game:** market, song, interaction, neighbors, characters, villagers, regions, outskirts, hours, ENV-004, route plan, leaks, scenes, imports, asset budgets and first steps all pass.
- **The region** (`tests/test_greater.gd`): species counts, nobody sharing a place, nobody jumping or sinking, talking, shops, weather, saving and loading, residents followed through real doors to their counters, and a player walking to the south, the north gate and up through the city.
- **The benchmark walks:** all six finish with no point skipped. The first runs found a tree growing through the bridge deck, a doorway cut too close and residents who could block the way. All three are fixed.
- **Combined with the character work** (`a4d82a3`): all 31 checks were run again on the merged version and pass.
- **Changed tests:** the ENV-004 lake check now accepts the region's lake. The leak test waits for the region to load, then compares counts exactly as before.
- **An older fault, fixed:** closing the game while the harbor was still streaming in left one object behind.

**Not checked:** nobody has played this by hand, and it has never run on a graphics card.

## Performance

**Frame rate is unknown until it runs on the RX 6800M laptop.** The target is 60 FPS at 1080p. Counts below hold on any machine.

| View (1600×900, Medium unless noted) | Draw calls | Triangles |
| --- | --- | --- |
| Waterfront, golden hour (High) | 821 | 2,323,638 |
| Waterfront from the lake | 983 | 1,047,129 |
| Waterfront, midday | 470 | 997,381 |
| Waterfront from above | 570 | 837,536 |
| Artisan Quarter | 707 | 998,384 |
| Guildhall, supper | 1,214 | 1,217,085 |
| Concert hall | 458 | 1,085,337 |
| Upper market terrace | 540 | 725,748 |
| Upper city from above | 457 | 628,764 |
| Grand Crossing | 604 | 553,701 |
| Farmlands | 460 | 410,228 |
| Wilds | 795 | 404,449 |
| Skyline across the lake | 1,157 | 954,452 |

Measured on a software renderer, which gives the same counts as a real card but not the same speed. Triangle counts leave out some instanced plants, so judge plants by GPU time.

The region takes about 0.3 to 0.5 s to build at start. A close resident has at most 23,400 triangles and a distant one 2,330. After walking away and back, object and memory counts return to the same numbers.

**Where the time goes.** Tree shadows are the heaviest part outdoors. In the late afternoon at Low on the software renderer, they take 6.0 of 6.5 s a frame on a wooded path in the wilds. The original village lane costs more in the same test (7.5 of 8.1 s), so the woods add no new worst case there. These times only compare places with each other; they say nothing about FPS.

**To measure:** play, press **Ctrl+F7**, and leave it for twelve minutes. **F8** opens the folder; send the `route_benchmark_*.txt` files. If the frame time is over 16.67 ms, the first things to turn are `BODIES` in `region_people.gd`, `REACH` in `region_land.gd` and `reach` in `quality.gd`.

## Unfinished

1. **Laptop measurement and a hand-played pass.** These come before anything else.
2. **No packaged build.** It runs from the Godot editor, as before; an exported Windows build needs export templates and a test on Windows.
3. **The huge walking construct** borrows the town construct's body, clothes included. A body of its own is planned with the character work.
4. **No economy.** `take()` and `supply_of()` in `region_shops.gd` are where one would attach.
5. **Talk is short:** two personal lines each, then lines about the day, their ties and interests.
6. **Weather doesn't change schedules.** Residents stay out in the rain.
7. **No quests** in the new districts, and boats don't sail.
8. **Upper houses, granaries and shore homes** are shut unless marked on the map.

## For Honri to decide

- Residents' names, ages and lines (`residents.txt`).
- The aquatic people's name.
- What the sky ring is, if it should ever be more than a view.

## Pictures

**Waterfront: concept and engine**

![Waterfront: concept and engine](images/golden-horizon/waterfront-concept.jpg)

**Light and weather**

![Light and weather](images/golden-horizon/day-night.jpg)

**Districts**

![Districts](images/golden-horizon/districts.jpg)

**Residents**

![Residents](images/golden-horizon/residents.jpg)

**Indoors**

![Indoors](images/golden-horizon/interiors.jpg)

**Distant views**

![Distant views](images/golden-horizon/distant-views.jpg)

Pictures were taken at Medium, except the golden-hour waterfront, which is at High. Those of the wilds, the supper, the cloth stall and the quay include the final character work; the others were taken shortly before it.

Style rules: [golden-horizon-style-guide.md](golden-horizon-style-guide.md). People, their limits and licences: [people-of-bellhaven.md](people-of-bellhaven.md). Assets and licences: [golden-horizon-assets.md](golden-horizon-assets.md).
