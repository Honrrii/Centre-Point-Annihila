# The Living Landscape

The second mission of 24 December 2026: land, ground, rock, forests, roads and air, with Greater Bellhaven as the reference environment. It is joined with [The Unfolding World](unfolding-world.md), and the three new lands use the same ground, grass and rock.

![Before on the left, after on the right](images/living-landscape/before-after-1.jpg)
![Before on the left, after on the right](images/living-landscape/before-after-2.jpg)

[Five more pairs](images/living-landscape/before-after-3.jpg).

Same cameras, hour, weather and settings on both sides, with every plant shown. In the gorge, peaks and falls views the first camera ended up inside new trees or rock, so both sides were taken again from a point 10 to 20 m higher.

## Walk it

Open `game/project.godot` in Godot 4.8, let it import, press F5 and choose **New game** or **Continue**. WASD or the left stick walks, the pause menu has short cuts, F2 steps through the hours of the day.

1. **An ordinary hillside.** South-west of the farmland, about (-250, 190). Stop and turn round. *Rolling meadows, worn hills, and ranges of mountains to the horizon.*
2. **The forest.** Pause, **Go to the edge of the wilds**, and walk on. *Old oaks with roots, fallen and dead trees, saplings and ferns below them; shafts of sun on a clear day, strongest in the morning and late afternoon.*
3. **The arch.** The path north from the ruins goes over a footbridge and through a natural arch at (-275, -98).
4. **The gorge and the falls.** Follow the stream up. *Cliffs built of ledges and buttresses instead of a stretched slope.*
5. **The lake.** The far shore has headlands, islets and sea stacks. Come at half past six in the morning for mist.
6. **Settings.** Pause, **Graphics**. *Four levels as before, and ten parts that can each be set alone.*

## Land

The old land was heights on a 1 m grid with smooth hills. The grid, its collision and its placement rules were sound, so the shape, the paint and the drawing were replaced and the grid kept.

- **Shape** (`pipeline/region/landforms.py`, `shape_land.py`): ranges with ridges, spurs and valleys worn by simulated water; swells and hollows in the meadows; headlands, islets and shoals. Joins between built and wild ground are eased. Cliffs, gorge walls and ledges stay sharp on purpose.
- **Detail** (`region_land.gd`): four levels that melt into each other instead of jumping. The mountains beyond the walkable land are part of the same surface.
- **Kept as it was:** the village core, every building, road, resident's home and den at its x and z. Heights outside the village changed; a saved traveler is put on the ground.

### Why no terrain addon

| Addon | What it offers | Why not now |
| --- | --- | --- |
| [Terrain3D](https://github.com/TokisanGames/Terrain3D/releases) | Compiled extension with smooth detail levels, holes, painting in the editor. Release 1.0.2 names Godot 4.4 to 4.6+ | 4.8 is not named, and it was not tried here. Every road, river, resident's walk and placement rule reads our own height grid, so moving would touch all of them for features the grid now has |
| [ProtonScatter](https://codeberg.org/hungryproton/proton_scatter) | MIT, active, rule-based scattering in the editor | Our plants are placed by rules that know roads, dens, water, doors and age, and those rules are tested |

If somebody wants to sculpt land by hand in the editor, Terrain3D is the one to try first, on a branch of its own.

## Ground

`region_ground.gdshaderinc` lays painted surfaces by height, slope, water, woods and wear: meadow, dry grass, moss, forest litter, wet earth, scree, pebbles, strata, snow. They meet by relief, so stones stand out of soil rather than fading into it. Steep faces are painted from the side, so nothing stretches. Cloud shadows cross the land. Paths have trodden middles, broken edges and loose stone.

## Rock

![The gorge](images/living-landscape/gorge.jpg)

Fifteen modelled pieces (`pipeline/region/rock_kit.py`) are set into the land about 1,180 times by `rock_places.py`: along the contour of cliffs, on hilltops, on shores, as sea stacks and two arches. They wear the ground's own paint, moss on top and soil at the foot. None stands in a road, a den, a clearing or a camp. Each is as solid as it looks.

## Forests

![Old forest](images/living-landscape/forest.jpg)

`forest_kit.glb` adds 13 pieces, built in code: ancient oaks, fallen trunks, snags, saplings, great ferns, bracken, roots, branches, mossy stones and path stones. Trees grow in ages, old ones apart with young ones between, and leave glades. Real blades of grass, coloured by the ground under them, cover the meadows near the traveler and thin out into the painted ground. The kit and the rocks have **not been reviewed by Petra or Honri**.

## Air

Mist lies in hollows and over water in the morning and evening and is thin at noon. It is not used to hide distance. Sunbeams stand in the woods by day when the sky is clear, strongest while the sun is low. Wind moves in gusts across the land and follows the weather.

## Collision and paths

The ground's solid is the same grid that is drawn. The new check found no difference at 478 places, and no holes. Four wild paths are walked end to end as a dwarf, a Strixis, a Lamia and a bear. That check found two blocked paths, now open: a ruin wall stood in one, and a footbridge had a step on the other. Residents' ways were planned again on the new land.

Bodies of different size still share one map of ways for residents. Large constructs keep to their own open ground, as before.

## Settings

Land detail, land distance, plants: how many, plants: how far, shadows, surface sharpness, mist and light, water, wind, render size and edges. Each has Low, Medium, High and Ultra, applies at once and is saved in `user://graphics.cfg`. `-- --quality=low --set=air:high` sets them for one run.

## Performance

Measured with `tests/run.gd -- drawn` at High, 1280 x 720, on a software renderer with four cores and no graphics card, against PR 15 (`ed85ab3`), the version Honri played. The seconds only serve for the ratio, and wobble by about half a second.

| Place | Draws, PR 15 | now | Triangles, PR 15 | now | Seconds, PR 15 | now |
| --- | --- | --- | --- | --- | --- | --- |
| Edge of the wilds | 1,024 | 1,497 | 0.75 M | 1.11 M | 15.7 | 18.2 (+16%) |
| Artisan quarter | 1,209 | 1,584 | 1.51 M | 1.91 M | 8.0 | 7.9 |
| Market | 1,521 | 1,979 | 1.81 M | 2.27 M | 14.3 | 15.1 (+6%) |

Video memory rose by 77 MB, to about 600 MB. These figures hold everything in this branch, the new creatures and camps too. The first version of the grass drew 2.3 M triangles at the edge of the wilds; its distant blades are now single triangles, and rock simplifies sooner. Honri saw 90 to 100 FPS on the RX 6800M before. Whether High still does needs F7 or Ctrl+F7 there; **Plants: how many** and **Plants: how far** are the settings to lower first.

## Checked

New in `tests/run.gd -- landscape` and in `tools/ci.sh`: `ground`, `rocks`, `woods`, `air`, `settings`, and `paths` as four kinds of body. They found hanging rock, two blocked paths and a bench on a bank, all mended.

After the last change, 34 check runs passed: all nine of `landscape`, the ten of the new lands, and those of the market, the region, leaks and assets. `lands moment` failed once while four checks shared one save folder, and passed by itself. The whole list was not run again on the final version; the joining branch does that.

## Limits

- **No frame rate has been measured on a graphics card.** The figures above come from a software renderer.
- Nothing here has been played by hand by its maker; pictures and automatic walks only.
- Rock seen from arm's length is faceted, and its paint blurs.
- The mountains beyond the walkable land can be seen but not climbed.
- Snow edges at the highest falls are still hard.
- A crown can stand in front of the camera in dense wood, as before.

## Extending it

A new land gives its own plan, tints and layers and gets the rest: see [the contracts](unfolding-world-contracts.md) and `game/world/lands/`. To change Bellhaven, edit `pipeline/region/plan.py`, then run in this order, each to its end: `shape_land.py`, `dress_land.py`, the land bake (`tools/bake_region.gd`), `people_plan.py`; then `tests/run.gd -- landscape`. Commit `region.res` and `residents.json` together.

Next, in the order I would take them: tune the four levels on the RX 6800M from Ctrl+F7 reports; give the new lands rock and forest pieces of their own; add ways for large bodies.
