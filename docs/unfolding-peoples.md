# The Unfolding World: new peoples to play

Part V of the mission. Three peoples can now be chosen in the creator and played: the **Lamia**, **Pangolin folk** and **Frog folk**. That makes fifteen. None of the twelve before them, and not Liora, was redesigned or removed.

![In the creator](images/unfolding/new-peoples-creator.jpg)

![In Bellhaven](images/unfolding/new-peoples-bellhaven.jpg)

Both pictures come from the running game, drawn by software and cropped.

## See it

Open `game/project.godot` in Godot 4.8 and play. About ten minutes a people.

1. **New game**, then **Species**, and scroll down to Lamia, Pangolin folk or Frog folk.
2. **Body**: try both frames, choose the tip of the Lamia's tail or the length and size of the pangolin's, and drag the sliders to their ends. The motion menu at the bottom plays walk, sprint, jump, turn and sit. Turn the body to see the back.
3. **Surface** has the colours of scales, skin and pattern, and the Lamia's face scales.
4. **Clothing**: the Lamia is offered hip plates, tabards and tail rings where others have trousers and boots.
5. **Finish**, and walk into Bellhaven. Things to try there: turn hard while sprinting, stop at once, take the stairs, go through a door, sit down, buy something.
6. **F** raises a weapon. The training yard is in the Artisan Quarter. Lose a fight on purpose: you wake at the inn.

Controls are as before and stand at the bottom of the screen.

**Expected.** The Lamia's body passes where its front has been, coils when she stands and lies flat on steps. The pangolin's tail drags a little late, swings out in a turn and lies on the ground at rest. The frog walks on long webbed feet and high ankles. Nobody is stronger, faster or longer in reach than anybody else.

## State

| Asked for | State | Notes |
| --- | --- | --- |
| Lamia with a serpentine body that is her locomotion | Finished | One continuous body from the waist down, on its own skeleton of 28 joints. No legs anywhere under it. `character/serpent.gd` lays it along the path the front has taken |
| Her movement: idle, forward, backward, turning, speeding up, slowing, sprint, slopes and stairs | Finished | Made as she goes, not one fixed loop, so it follows the ground |
| Her fighting, being hit and falling | Finished | Clips of her own for every weapon family. She falls beside her coils |
| Her clothes | Finished | Plates, tabards, wraps and rings instead of trousers and boots. Armour counts the same |
| Sitting, kneeling, lying | Finished | Coiled versions |
| Pangolin folk | Finished | 5 rows of horn scales on each limb, a hood of scales that falls over a collar, long claws, a tail with weight (`character/heavy_tail.gd`) |
| Frog folk | Finished | Four fingers with pads, long webbed feet, high ankles, wet skin |
| All three in the creator, the opening, equipment, doors, shops and fights | Finished | The same record and code as every other people |
| Their undead stages | Finished, behind the same setting as before | The Lamia has a serpent's backbone and ribs, the others a skull carved from their own head |
| Names and texts of Pangolin folk and Frog folk | **Provisional** | Plain working names. No history, homeland or belief was written for them |
| Pangolin and frog movement | Partial | They walk and fight with the clips made for human-footed and paw-footed bodies. A frog's own long leap would need new clips |
| Living in Bellhaven | Not done, on purpose | The approved list of residents does not name pangolins or frogs. Only a traveler can be one |
| Foxes and people with fiery wings | Finished | Playable since Honri's word of 24 December, names provisional: [Fox folk and Fire-winged folk](fox-and-fire-winged-folk.md) |
| Penguins, horned polar bears, winged pandas, leaf-sprouted animals | Not started | Pictures are there. Penguins need a way to hold weapons with flippers first |

The brief asks for a few complete peoples over many unfinished ones, so it stops at three.

## How it is built

- **Lamia.** The skeleton family `serpent` shares arms, spine and head with everybody, so hands, weapons, shields, bows and tools work unchanged. `Villager.serpent` moves the lower body in place of the leg clips and foot planting.
- **Heavy tail.** A head that names a `tail_line` gets a `HeavyTail`. The clips say where the tail would like to be; each joint arrives a little late, no part turns faster than five radians a second, and it lies on whatever ground two short rays find.
- **Pieces with a place.** A garment or coat part says where it sits (arm, leg, cuff, ankle, always), and a body says what it has. That is why nobody is offered boots without feet.
- **A people is data.** `pipeline/species/write_species.py` writes the file the creator reads. How to add one: [character creator](character-creator.md).
- The paint sheet has room for 128 layers now (64 before); 73 are used.
- The creator's camera follows a jump, for every people.

## Triangles

`creator bodies` counts the player's own body for one starting look of each people. The limit is 65,000.

| | Triangles |
| --- | --- |
| Lamia | 49,328 |
| Pangolin folk | 29,413 |
| Frog folk | 23,332 |
| Heaviest of the others (wolf) | 63,942 |

## Speed

A frame's game logic at the eight places of `tests/run.gd -- cost`, without drawing, on four slow cores. Three runs of each, taken in turn; the middle one is shown. "Before" is the joined mission branch at 31f962f, "after" the same with these peoples, both played as Liora.

| Place | Before, ms | After, ms |
| --- | --- | --- |
| Market | 2.08 | 2.47 |
| Waterfront | 4.86 | 5.30 |
| Artisan quarter | 5.01 | 4.84 |
| Farmland | 2.95 | 3.39 |
| Edge of the wilds | 2.36 | 2.43 |
| Far ruin | 4.15 | 4.12 |
| Stag wood | 2.33 | 2.79 |
| Upper Bellhaven | 3.22 | 3.59 |
| Main memory | 692 MB | 695 MB |

The machine was uneven: the same version differed from itself by 0.4 to 3 ms between runs, so these numbers show no clear change either way, and can't rule out one of a few tenths. They are not comparable with older tables.

Playing the same tour as each people, the average over all eight places, three runs: human 4.2 to 4.6 ms, Lamia 4.0 to 4.5, pangolin 4.2 to 4.7. The frog was measured later, on 64eacd4 with the fox and fire-winged folk joined: 3.6 to 3.7 ms, beside 3.4 to 3.8 for the human on that version. No people stands out.

## Checked

All 111 runs of `game/tools/ci.sh` were made on this branch joined with `claude/unfolding-world` at 31f962f: 108 passed. The other three (`greater residents`, `rivers` and `land`) were about the land that was just being reshaped and failed in the same way on that branch without this work.

After joining the newer 0661f5c, where the land was mended, 47 runs were made again: everything about the land, the paths, the lands beyond Bellhaven on foot, the creator, the Lamia's own check, and the market, outskirts and wild paths as the new peoples. **All 47 passed**, the three among them. The other checks were not run again on that version.

New or longer checks:

- `serpent`: the Lamia on the flat, on stairs, beside a wall and in every garment; the pangolin's tail never under the ground, never leaping, lying down again at rest.
- `creator bodies`: also counts triangles.
- `creator screen`: a jump stays in the picture.
- `TRAVELER=lamia`, `pangolin` and `frog` play the market, the outskirts, the fights and the wild paths in `tools/ci.sh`.

**Nobody has played this by hand**, and there is no graphics card here: the frame rate on the RX 6800M is not known. F9 records 30 seconds, F8 opens the reports.

## Known flaws

- The lowest scales of the pangolin's hood were not looked at with every collar, strap and scarf while the head is turned far.
- With the tail at its shortest it hangs above the ground instead of lying on it.
- The pangolin's tail can pass through a bench or a wall close behind. The Lamia's body keeps out of walls, but not out of small furniture.
- In the back view of the creator the end of the great tail reaches behind the toolbar.

## Sources and licences

| Part | Source | Licence | Final or temporary |
| --- | --- | --- | --- |
| Human base body and rig under all three | MakeHuman data in the `anny` 0.6.2 wheel | CC0 | Final |
| Heads, scales, tails, webbed feet, serpent body, clothes, paint | Made in code: `folk.py`, `beasts.py`, `bodies.py`, `coats.py` and others in `pipeline/blender/characters/kit/` | Original | Final |
| Movement | Made in code: `serpent.gd`, `heavy_tail.gd`, `tools/combat/make_combat_clips.gd` | Original | Final |
| Reference pictures | Honri's, looked at only | Not in the repository | |

No paid tool or generation credit was used. The kit's parts are merged in the game and not imported as scenes, so they have no line in `game/pipeline/asset_budgets.json`; the check above counts them instead.

## Next

A leap of its own for the frog, then the next people from the pictures.
