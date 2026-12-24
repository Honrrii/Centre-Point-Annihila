# Lands beyond Bellhaven

24 December 2026. Part I and the streaming half of Part VI of The Unfolding World: three new lands you can walk, ships between them, and a map. Creatures of these lands have [their own page](unfolding-world-creatures.md).

![Aster Quay](images/lands/aster-quay-quay.jpg)
![Sylvaris](images/lands/sylvaris-river.jpg)
![Varkhûl](images/lands/varkhul-court.jpg)

## Try it: about 40 minutes

Nothing needs editing. Start or continue a journey as usual.

| | Go | See |
| --- | --- | --- |
| 1 | In Bellhaven, press **N** | The map of the land. Only ground you have walked is uncovered. The wheel zooms; past the whole land comes the world chart. Right click puts down a marker, a click on it lets you write on it |
| 2 | Bellhaven's quay, by the northern pier: the post marked SHIPS at (2, 102) | **E** rings for a ship. Choose Aster Quay |
| 3 | Aster Quay: up the steps from the quay | A port on terraces, people at work until evening, the Pilots' Hall (6, -80) with its table of tuned harbors, the Tuned Light (-112, 107), the breakwater from (108, 112), the old arcade in the west (-232, -46), a pine headland and a cove in the east (206, 52) |
| 4 | Ring at the west pier, sail to Sylvaris | Rain falls every day at half past three, for ten minutes. The Moot of Trees (-46, 30), the grown homes (110, 84), a river with four high falls and a log bridge, a road that ends in a tree (60, 0), a lawn above the sea (182, -36), the ivy glade (-226, 66) |
| 5 | Back to Aster Quay, then Varkhûl | A paved road over black ground, fire crossed by stone bridges, the broken ring (150, -90), the court of one square foot, up a hill that lava climbs (236, 96), a broken colossus (64, -226), a beacon (-228, 192). A furnace city stands on the skyline and can't be reached |
| 6 | Pause menu, *Save this moment*, in any of them | Continue from the title and you are back in that land |

![The map](images/lands/map-of-a-land.jpg)
![The world chart](images/lands/world-chart.jpg)

## What is finished

- **Three lands that can be walked.** Aster Quay is 640 m square, Sylvaris and Varkhûl 768 m, against Bellhaven's 1088 by 1344. Each has its own ground, coast, sea, light, weather, plants, buildings, sounds, finds, hidden chests, somewhere to wake after a fall, and signs to read.
- **Ships.** A post with a bell stands at every landing. The voyage takes its hours off the clock, and shows on the chart while the next land is read. No ship leaves while something hunts you.
- **The map (N).** See above. It never shows camps, bosses or treasure. On the world chart a land without a landing says "No ship sails here yet"; lesser lands have no name on it until you hear of them.
- **What is remembered.** Ground uncovered, places found and markers are kept with the traveler, whichever moment you go back to. The saved moment knows its land. Saves from before open Bellhaven.

## Canon, and what waits for Honri

**Canon, unchanged:** where the lands lie, their names, kinds and descriptions, all taken from the atlas (`lore.js`). `pipeline/lands/chart.py` reads them from there, so the chart can't drift from it. The player's build carries only names, kinds and places of lands, nothing from the game master's columns.

**Proposals. None of this is canon until you say so:**

| What | Proposed |
| --- | --- |
| Where exactly one lands | Sylvaris: its south-east shore. Varkhûl: its western shore. Aster Quay: a harbor on its south side |
| Hours under sail | Bellhaven to Aster Quay 9, on to Sylvaris 26, to Varkhûl 14 |
| Courses | Every ship goes by way of Aster Quay |
| Names in Aster Quay | The Quays, The Pilots' Hall, The Old Arcade, The Tuned Light, The Pine Headland; Net Lane and Bell Lane are only in the plan |
| Names in Sylvaris | The Root Landing, The Moot of Trees, The Grown Homes, The Ivy Glade, The High Falls |
| Names in Varkhûl | The Black Landing, The Broken Gate, The Ring of Cinders, The Court of One Foot, The Ash Flat, The West Beacon |
| Words on signs, and what people in Aster Quay say | In `pipeline/lands/*.py` under `notes` and `sayings`. They restate the atlas or say something practical |
| The colossus, the ring and the beacon in Varkhûl; the arcade in Aster Quay | Ruins without a history. The notes there say that nobody knows |
| Peoples in Aster Quay | The ones already approved for Bellhaven, without names |

## Partial, and stand-ins

- The other 28 charted lands are on the chart only. Nothing pretends otherwise in the game.
- Aster Quay's houses are closed. Its people have trades and hours but no names, homes, shops or quests.
- Sylvaris and Varkhûl have nobody to talk to besides the constructs. The grown homes are empty. I did not want to decide who lives there.
- Lava stops you like deep water; it doesn't burn.
- Buildings, trees and rocks of the new lands are modelled in code and painted with the game's own painted surfaces. They are finished enough to play in, and none is an approved final asset.
- The land at the horizon is scenery. At the edge of the charted ground you are told so and turned back.
- The map has no legend and can't yet be opened with a gamepad.

## How it is built

A land is one scene of a few lines and one file, `land.res`: heights, ground cover, habitat, buildings, plants, water, the look of ground, light and weather, and a plan of places with ids. `FarLand` reads it and runs on the same parts as Greater Bellhaven, so a repair to one helps all.

| Part | How it is streamed |
| --- | --- |
| Lands | One at a time. The next is read on another thread behind the voyage; the last is let go first |
| Ground | Tiles that halve their detail with distance, collision only near the walker |
| Buildings and props | Far shapes in batches; near models read on another thread as you come, and let go behind you. The same piece is held once |
| Plants, water, people, animals | By distance; people get one new body at a time |
| State | `World` (autoload) keeps what is known, found, uncovered and marked; `LandMemory` puts the saved moment together. Foes keep their own list by id |
| Time | The clock goes on for every land. Weather, hours, returning foes and residents' days are worked out from it, so a land you left has not stood still |

**To add a land:** write `pipeline/lands/<id>.py` (what is where) and, if it needs its own pieces, `<id>_kit.py`; add it to `OPEN` and `ROUTES` in `chart.py`; then

```
python3 pipeline/lands/chart.py && python3 pipeline/lands/scenes.py
python3 pipeline/lands/<id>_kit.py && python3 pipeline/lands/<id>.py
cd game
godot --headless --script tools/run_tool.gd -- res://tools/bake_land.gd <id>
godot --headless --script tools/run_tool.gd -- res://tools/bake_maps.gd
godot --headless --editor --import
```

The pipeline needs the free Python packages numpy, scipy, scikit-image, Pillow and bpy. Dens and herds go in `foes/` and `game/wildlife/homes/` with the land's id. Never rename an id: saves hold them.

## Checks

`tools/ci.sh` runs them all; all 120 pass on the joined version (24 December, 06:10 UTC). New here, as `tests/run.gd -- lands <part>`:

- `atlas`, `voyage`, `moment`, `map`, `edge`, `stands`, `folk`: the chart; sailing twice round every land, and what that leaves behind in memory; moments kept abroad and old saves; the map; the edges; nothing hangs in the air; people stand where they can.
- `walk_aster`, `walk_sylvaris`, `walk_varkhul`: the real player walks from the landing to every named place, find, sign, hidden chest and bed, and back to the ship. It found a breakwater without a way up, a log bridge people slid off, three giants on a cliff's edge and Bellhaven's own bell post standing in the water. All are mended.

## Cost

**Nothing here was measured on a graphics card.** There is none where this was made, so 60 FPS on your RX 6800M is a target, not a result. F7 or Ctrl+F7 on the laptop, at the three landings and by the grown homes in Sylvaris, would settle it. Sylvaris is the one to watch: its giants carry the most leaves, and drew slowest in software.

What was measured, in a container with four processor cores and no drawing, one version after the other (`cost`):

| Processor time for a frame | Before (`cbdfeee`) | Now, everybody's work joined |
| --- | --- | --- |
| Bellhaven, market | 1.58 ms | 1.83 ms |
| waterfront | 2.79 | 3.06 |
| artisan quarter | 2.67 | 3.01 |
| farmland | 1.95 | 2.05 |
| edge of the wilds | 1.73 | 1.90 |
| far ruin | 1.99 | 2.34 |
| stag wood | 1.42 | 1.57 |
| Upper Bellhaven | 1.88 | 2.22 |
| Memory after visiting all eight, without textures on a card | 585 MB | 712 MB |

The added milliseconds and most of the memory come from the new hills, rocks and creatures of the other threads together; they can't be told apart in this table. The people of Aster Quay came after it was taken.

| | Aster Quay | Sylvaris | Varkhûl |
| --- | --- | --- | --- |
| Processor time for a frame, three places each | 0.9 to 1.1 ms | 0.7 to 1.0 ms | 0.7 to 0.9 ms |
| Memory, same way | 263 MB | 282 MB | 263 MB |
| Sailing there, without drawing, files already read once | 0.25 to 0.40 s | 0.28 to 0.29 s | 0.25 to 0.26 s |
| Draw calls at the landing, Medium | 583 | 1,224 | 693 |
| Triangles at the landing, Medium | 1.8 million | 2.0 million | 1.8 million |

Sailing home to Bellhaven takes 1.7 to 2.3 s in the same test. A second round of all lands left 266 more objects and 7 MB, out of 14,700 and 644.

## Next

1. Your names and corrections for the table above.
2. Who lives in Sylvaris and on Varkhûl's shore.
3. Doors that open in Aster Quay, with the rooms Bellhaven already has.
4. The next land. Frostmere or the Nacre Steps would look the least like these three.
