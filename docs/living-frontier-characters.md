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
| Player, heaviest | @FINE@ | 65,000 |
| Resident within 7 m of the camera | up to @CLOSE@ | 40,000 (detailed named character) |
| Resident nearby | up to @NEAR@ | 25,000 |
| Resident far away | up to @FAR@ | 3,000 |

The close body is built beside the game on a worker thread, and showing it takes @SHOW@ ms on the main thread.

@COST@

**Frame rate on the RX 6800M has not been measured with this version.** The test machine has no graphics card. F9 records 30 seconds, F8 opens the reports.

## Checked

@CHECKED@

- `steps` is new. It walks a human, a dwarf, a bear and a deer at four speeds: a loaded foot used to slide 3 to 17 cm a step and now slides less than half a centimetre. It also checks the turn of the head and the breath.
- `villagers` also checks the close body: it stays inside its budget, appears and goes.

Pictures here come from the running game, drawn by software. Nobody has played this version by hand.

## Known flaws

- A lynx's and a wolf's cheek locks still look a little chunky from the side.
- Cloth does not hang by itself: a cloak on somebody who has fallen keeps its shape.
- Neighbours do not lead a turn with the head as the player does.
- Lamia are still deferred, as decided.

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
