# Fox folk and Fire-winged folk

Two more peoples to play, made after Honri's pictures. **They are provisional.** They rest on a working assumption that Honri has not confirmed:

- both can be played, and neither lives in Bellhaven;
- wings are for looks. Nobody flies, glides or falls slower;
- "Fox folk" and "Fire-winged folk" are plain working names. No history, homeland or belief was written for them.

![In the creator](images/unfolding/fox-and-fire-winged-creator.jpg)

![In Bellhaven](images/unfolding/fox-and-fire-winged-bellhaven.jpg)

Both pictures come from the running game, drawn by software and cropped.

## To take them out again

Set `play_provisional_species` to `false` in `game/character/species/index.json`, and in `rules` at the end of `pipeline/species/write_species.py`, which writes that file. The creator then shows both as waiting for approval and nobody can be made or played as one. `creator record` checks this switch.

To keep them for good, delete the line that sets their status to "provisional" in `write_species.py` and run it from `game/`.

## See it

Open `game/project.godot` in Godot 4.8 and play. About ten minutes for both.

1. **New game**, **Species**, and scroll to the end of the list.
2. **Fox folk**: turn the body to see the brush of the tail. **Body, Tail** has its length and fullness. **Surface** has five coats.
3. **Fire-winged folk**: **Body, Wings** has their size and how far open they are held. **Surface** has the colours of the feathers. **Hair** has two new feathered styles, which every people with hair can wear.
4. In the motion menu choose **Jump** and **Sprint** and watch the wings.
5. **Finish**, walk into Bellhaven, jump, stand close to a wall and jump again, raise a weapon with **F**, and lose a fight on purpose.

**Expected.** Wings lie folded along the back, loosen at a sprint, rise a little when a weapon is up and spread in a jump. The jump is as high and as long as everybody's. Near a wall they open less. The fox walks on its toes in black stockings and the tail follows late.

## State

| Part | State | Notes |
| --- | --- | --- |
| Fox folk: three heads, two frames, coat, tail, clothes, undead stages | Finished | No boots are offered, as for every people with paws |
| Fire-winged folk: four faces, six frames, wings, ear and forearm feathers, clothes, undead stages | Finished | Faces are the human ones, reshaped. Undead wings show their bones |
| Wings in every movement | Finished | `game/character/wings.gd` moves 46 joints of their own. The movement clips are shared and unchanged |
| Creator, opening, doors, shops, fights, falling | Finished | The same record and code as every other people |
| Approval, names, place in the world | **Unresolved** | Honri's to decide |
| Cloak, shawl and travel pack with wings | Not offered | They would pass through the wings. This is a limit of how it looks: no item, armour or carrying is taken away |
| Fox movement | Partial | The clips of the other people with paws. Nothing that is a fox's alone |
| Flight | Not made, on purpose | |

Nobody is stronger, faster or longer in reach than anybody else.

## Triangles

`creator bodies` counts the player's own body. The limit is 65,000.

| | Starting looks | Heaviest clothes tried |
| --- | --- | --- |
| Fox folk | 63,390 | 64,690 |
| Fire-winged folk | 51,710 | 52,188 |

## Speed

A frame's game logic at the eight places of `tests/run.gd -- cost`, without drawing, on four slow cores. Three runs of each, taken in turn; the middle one is shown. "Before" is the joined mission branch at 64eacd4, "after" the same with these two peoples, both played as Liora.

| Place | Before, ms | After, ms |
| --- | --- | --- |
| Market | 2.79 | 2.92 |
| Waterfront | 4.57 | 5.37 |
| Artisan quarter | 4.54 | 5.05 |
| Farmland | 3.20 | 3.25 |
| Edge of the wilds | 3.01 | 3.16 |
| Far ruin | 4.01 | 4.07 |
| Stag wood | 2.16 | 2.72 |
| Upper Bellhaven | 3.13 | 3.50 |
| Main memory | 716 MB | 729 MB |

The middle run is a little higher after in every place: 3.58 ms before and 3.78 after on average. Single runs of the same version lie 0.5 to 0.7 ms apart, and played as a human instead of Liora this version takes 3.52, so a cost of two tenths is possible but not shown. The 13 MB are real: two more peoples' models are held in memory.

The same tour as each people on this version, three runs: human 3.4 to 3.8 ms, frog 3.6 to 3.7, fox 3.7 to 4.0, fire-winged 3.2 to 4.0. No people stands out.

## Checked

All 133 runs of `game/tools/ci.sh` were made on this branch joined with `claude/unfolding-world` at 64eacd4, four at a time. **None failed.** One of them, `lands moment`, printed a script error: checks that ran beside it use the same file for a saved moment. Alone it passed four times out of four without one.

New or longer checks:

- `wings`: on all six frames and at both ends of the size sliders: folded close at rest, never into the ground, open in the air, narrower beside a wall, no sudden leaps, within the triangle limit.
- `creator record`: one rule takes the provisional peoples out and leaves the rest.
- `TRAVELER=fox` and `TRAVELER=ember` play the market, the outskirts, the fights and the wild paths in `tools/ci.sh`.

**Nobody has played this by hand**, and there is no graphics card here: the frame rate on the RX 6800M is not known.

## Known flaws

- Wings keep out of walls and the ground, but can pass through a chair's back and low furniture.
- A long robe or skirt does not part around the fox's tail; the tail comes through the cloth, as it does for the other peoples with tails.
- In the back view of the creator open wings can reach behind the panels.

## Sources and licences

Everything new is made in code and original: `fox.py`, `wings.py`, `hairs.py` and `coats.py` in `pipeline/blender/characters/kit/`. The human body and faces under the Fire-winged folk are MakeHuman data (CC0), as before. Honri's reference pictures were looked at only and are not in the repository. No paid tool or generation credit was used.
