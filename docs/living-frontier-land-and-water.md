# The Living Frontier: land and water

Section VIII of the mission (Milestone 5). It changes the ground of Greater Bellhaven, its rivers and its rock. The village, every building's place and every road's course stay as they were; heights in the hills are new.

![Before on the left, after on the right](images/living-frontier/before-after.jpg)

## Walk it

Open `game/project.godot` in Godot 4.8 and play. WASD or the left stick walks.

1. **Snow falls.** Go north from the village and west along the North Road into the wilds, past the mill pond, then follow the stream up. It ends at a pool under three falls. A little north of there the snow river comes down six steps from the snow and goes over the head of the gorge.
2. **The gorge.** Look west from the Grand Crossing.
3. **The lake's outlet.** From the waterfront follow the south shore east. A river leaves the lake there. About 100 m down is a ford with stepping stones, and just below it a brook joins over three small falls.

Expected: shallow water can be waded, deep water sets you back on the bank, and each fall is heard before it is seen.

## Land

| Was | Is |
| --- | --- |
| Mountains were smooth walls meeting in straight creases | Worn by a simulation of running water (`pipeline/region/erosion.py`): valleys that join, spurs and gullies between them |
| Ledges ran round the gorge at one spacing | Uneven ledges that come and go; the cliffs themselves stay sharp |
| Lake shore had a step all round, and bluffs everywhere | Beaches on the far shores with bluffs left between them |
| Rock read as paving | Repainted as broken faces, at two sizes, so near and far agree |
| Turf and snow hung down sheer drops in teeth | Steepness is read from the face itself |
| Bare green plain beyond the lake; three far towns were buried inside hills | 2,462 trees on the far land; the towns stand on level ground |

Also new: fans of fallen stones under cliffs, ferns, mushrooms and blossom on damp banks, driftwood, reeds along every river, wet stones and moss at the water's edge.

## Water

![The snow river](images/living-frontier/snowfalls.jpg)

| Water | Source | Way | End |
| --- | --- | --- | --- |
| Snow river | Tarn under the snow, 186 m up | 290 m, six falls of 2 to 36 m | Falls into the gorge, and so to the lake |
| Tarn brook and the old stream | A second tarn, 91 m up | Three falls, then the old course and the mill pond | The old village brook and the lake |
| Lake | Gorge, brook | | Drains south |
| Outflow | The lake | 327 m, 12 m wide, one ford | Leaves through a valley in the far hills |
| Meadow brook | A spring under the southern hills | 225 m, three small falls | Joins the outflow |

Before this the old stream began on a bare slope, the gorge fall came out of a cliff and the lake had no way out. A river now finds its own way down the valleys between a few chosen points (`pipeline/region/waterways.py`). The land is cut to fit the same numbers that the game draws, so the two agree. The aqueduct's fall in the upper city is still fed by its channel, as before.

Falls are thrown clear of the rock, run white, and leave churning water below. This is drawn movement, not a fluid simulation.

![The brook meets the outflow](images/living-frontier/brook.jpg)

## For other work

`region.habitat(x, z)` gives height, slope, metres to fresh water (`fresh`), to the lake (`shore`), to a road and to a building, forest cover, and whether and how deep a place is under water. `region.bank_near(x, z)` finds the nearest dry bank. Places that stay open and gentle are `CLEARINGS` in `plan.py`; four metres before every building's front stay free of plants and stones, and `doors` rows in `region_kit.json` are honoured when they exist.

Rebuild as in [Greater Bellhaven](greater-bellhaven.md#rebuild). To move a river, edit `RIVERS` in `plan.py`.

## Checked

All 52 check runs passed on this land, on Linux without a graphics card. Afterwards one distance in the ground shader changed (how far off sheer faces are read); that was only looked at in pictures.

Two sets are new, `greater rivers` and `greater land`:

- every river has a source and an end, never climbs, has its bed below its water and its banks above it, and falls clear of the rock
- the ford can be waded and walked across, and deeper water turns a wader back
- the far land meets the region's edge, no road runs under water, building fronts are clear, no resident's day leads into water, and no plant of the land grows in it

While being written they found four real faults, all mended: a building's level ground filled the stream, roads filled it at both footbridges, the pond's rim dammed it, and the far hills stood up to 21 m off the region's edge.

The existing check for hanging trees and stones covers all the new ones.

## Performance

No graphics card was available here, so **there is no frame rate for the RX 6800M yet**. The table compares this branch with PR 14 (`1424fe2`), the version Honri played, using a software renderer: Linux, 4 cores, Low, 480 x 270, median of 5 frames. Only the ratio means anything.

| View | Frame, before | after | Draws, before | after | Triangles, before | after |
| --- | --- | --- | --- | --- | --- | --- |
| Gorge | 1655 ms | 1857 ms | 353 | 550 | 315 k | 320 k |
| Foothills | 2224 ms | 2513 ms | 482 | 671 | 279 k | 306 k |
| Wilds | 1342 ms | 1360 ms | 560 | 586 | 316 k | 321 k |
| Across the lake | 916 ms | 953 ms | 128 | 155 | 222 k | 222 k |
| Farmland | 1253 ms | 1217 ms | 1018 | 1056 | 783 k | 784 k |

A sixth view, north, ran out of time on the new branch. Video memory rose by about 4 MB and main memory by about 8 MB. The dearest views are those full of cliff, up to 13% here, because rock is now read at two sizes. On the laptop, F7 at the gorge and in the foothills would settle it.

## Unfinished

- The steepest mountain sides still show stretched rock at a grazing angle on Low.
- Snow edges on the highest falls are hard close up; the land has one height per metre there.
- The snow river cannot be crossed on foot above the gorge; the way north is the Grand Crossing, as before.
- Nobody has played it by hand yet.

Next: bends and gravel bars in the outflow, and a path to the foot of the snow falls.
