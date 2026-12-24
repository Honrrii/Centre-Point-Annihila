# The Living Frontier: characters

Section IX of the mission (Milestone 6): the character fidelity report. It covers the player's body for all twelve peoples, Liora, and everybody who lives in Bellhaven. Nobody's identity, name, choices in the creator or skeleton changed.

![People and animals, before above and after below](images/living-frontier/faces-before-after.jpg)

## See it

Open `game/project.godot` in Godot 4.8 and play.

1. **New game**, then try a wolf, a bear and a human in the creator. Zoom in on the face.
2. In Bellhaven walk up to any neighbour. Within about 7 m of the camera their fur, hair and lashes become finer.
3. Turn on the spot with the camera beside you: the feet step round, the head looks into the turn first.
4. Sprint for ten seconds and stop: shoulders and chest work, then calm down.
5. Look for the two town constructs, Cobble in the Artisan Quarter and Vigil at the upper gate.

Expected: no feet sliding while walking on the flat, no shirt showing through a coat, no ordinary clothes on stone.

## What changed

| Asked for | State | How |
| --- | --- | --- |
| Faces without mannequin sameness | Done | The 28 faces of people were made uneven, each in its own way: brow, eye, nose and mouth no longer mirror. Upper and lower lashes are real geometry |
| Skin that is not plastic | Done | Faces are painted again at twice the size, with pores, veins, warmth where blood is near and brush strokes. Shade turns to plum and light to ivory, on arms and legs too |
| Fur, feathers, scales | Done | Each animal's coat grows from the nose back: painted tufts laid like shingles, and up to 5,200 real tufts standing over them. Hair in the ears, fur over ankles and paws |
| Hair silhouettes and layering | Done | Locks are bundles of smaller locks that part at the ends, lit across the strands |
| Cloth with folds, seams and fit | Done | Creases come from the joints of each body: crook of the arm, behind the knee, crotch, armpit, gathered waist. Seams, a laced throat, deep pleats in skirts and cloaks, shawls and scarves that hang. Layers are kept clear of each other |
| No clothes stretched over every people | Done for constructs | 76 cut stones on a core of earth, with moss. Other peoples keep clothes cut to their own body |
| Hands | Checked, not changed | Knuckles, tendons and nails were modelled in an earlier round and hold up close |
| Less sliding | Done | A loaded foot stays where it was put down until it is lifted or left behind |
| Breathing, weight, head tracking | Done for the player | Breath follows effort, the body leans into a start and a stop, head and chest lead a turn. Neighbours breathe and look about as before |
| Fallen bodies | Done | A tail lies on the ground beside its owner and eyes close |
| Facial expressions | Not done | Blinking, talking and glancing only. A face would need muscle shapes that the game can blend every frame, which is a system of its own |

![Whole figures, before above and after below](images/living-frontier/figures-before-after.jpg)

![Constructs in town, before above and after below](images/living-frontier/constructs-before-after.jpg)

## The same person everywhere

The creator, the cliff and Bellhaven read one record and build one body, as before. All control names and values are unchanged, so no save needs changing. Skin looks warmer than in older pictures because it is painted anew; its chosen colour is the same.

## Detail and cost

A person is drawn in one of four ways. Counted over 170 generated residents and every playable people:

| | Triangles | Limit |
| --- | --- | --- |
| Player, heaviest | 65,042 (a wolf in a long coat, 42 over; everybody else is under) | 65,000 |
| Resident within 7 m of the camera | up to 39,948 | 40,000 (detailed named character) |
| Resident nearby | up to 24,536 | 25,000 |
| Resident far away | up to 2,270 | 3,000 |

The close body is built beside the game on a worker thread, and showing it takes 0.2 ms on the main thread.

What a frame costs the processor, without any drawing (`cost`, 900 frames a place, one run of each, on a 4-core Linux container, 24 December). "Before" is the shared mission branch at 3a06e3b, "after" is the same with the characters.

| Place | Before, ms | After, ms | Worst in a hundred before | After |
| --- | --- | --- | --- | --- |
| market | 1.81 | 1.86 | 3.25 | 3.50 |
| waterfront | 2.92 | 3.19 | 4.91 | 5.10 |
| artisan quarter | 2.82 | 2.93 | 4.77 | 5.02 |
| farmland | 2.22 | 2.50 | 3.91 | 4.13 |
| edge of the wilds | 1.93 | 1.97 | 3.72 | 3.88 |
| far ruin | 2.37 | 2.37 | 4.12 | 3.89 |
| stag wood | 1.49 | 1.58 | 2.93 | 2.99 |
| upper bellhaven | 2.10 | 2.23 | 3.91 | 4.04 |

Main memory after the tour: 544 MB before, 643 MB after. The character files grew from 64 to 130 MB, mostly from the extra close level of the pieces, which is the likely cause.

**Frame rate on the RX 6800M has not been measured with this version.** The test machine has no graphics card. F9 records 30 seconds, F8 opens the reports.

## Checked

All 88 runs of `game/tools/ci.sh` were made on this version. 87 passed at once. One found that the stubble slider did nothing under a beard; that is mended, and it passes now, as do the runs that touch it. After joining the newest shared branch (cff07ba) all 88 were run again, and all 88 passed.


- `steps` is new. It walks a human, a dwarf, a bear and a deer at four speeds: a loaded foot used to slide 3 to 17 cm a step and now slides less than half a centimetre. It also checks the turn of the head and the breath.
- `villagers` also checks the close body: it stays inside its budget, appears and goes.

Pictures here come from the running game, drawn by software. Nobody has played this version by hand.

## Known flaws

- A lynx's and a wolf's cheek locks still look a little chunky from the side.
- A few specks of shirt still show at the shoulder of some coats and jerkins.
- Cloth does not hang by itself: a cloak on somebody who has fallen keeps its shape.
- Neighbours do not lead a turn with the head as the player does.
- Lamia were still deferred here. They came with [the new peoples](unfolding-peoples.md).

## Sources and licences

| Part | Source | Licence | Final or temporary |
| --- | --- | --- | --- |
| Human base body, face targets, rig | MakeHuman data in the `anny` 0.6.2 wheel | CC0 | Final |
| Skin paint, lashes, coats, stones, folds, hair | Made in code in `pipeline/blender/characters/kit/` | Original | Final |
| Bodies of the peoples | As above | Original | Final, except the quadruped traveler, still a placeholder |
| Reference pictures | Honri's, looked at only | Not in the repository | |

No paid tool or generation credit was used.

## For whoever works on this next

- `Villager.detail` may be -1 (close). Compare with `<= 0`.
- How to rebuild the kit: [its README](../pipeline/blender/characters/kit/README.md). New: `skins.py`, `lashes.py`, `pelts.py`, `folds.py`, `stone.py`.
- Look at people in the game: `godot --fixed-fps 30 --script tests/run.gd -- people OUT portraits wolf:feminine,human:masculine 0,40`, or `figures`, `hands`, `fallen wolf,bear`, `crowd construct`.
- Next worth doing: expressions, then cloth that moves by itself on cloaks and long skirts.
