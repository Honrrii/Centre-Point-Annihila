# Creatures and constructs of the lands beyond Bellhaven

24 December 2026. Part II of The Unfolding World. Names marked "bible" are beings of the project's own field guide. Every other name, line of speech, place and reason is a proposal until Honri agrees; none of it is canon.

## Try it

The controls are the ones you know: **E** speaks and acts, **F** draws your weapon; nothing new was added. In every land, the pause menu (Esc) has a short cut that puts you close to its creatures. It doesn't work during a fight.

Ships: at Bellhaven's harbor stands a post marked SHIPS. Ring for a ship and choose Aster Quay. From Aster Quay, ships go on to Sylvaris and to Varkhûl.

Coordinates are x and z in metres.

| Land | Go | What to see |
| --- | --- | --- |
| Bellhaven | (-462, 372), 5:30 to 7:30 PM | The Campanella herd comes to one place at dusk and rings. The calf comes over to look at you |
| Bellhaven | the pond (-346, -124), the lake (16, 190) | Skimmers fly along the water |
| Aster Quay | (20, 27), the quay | **The Quay Porter** loads and unloads a stack. Speak with it |
| Aster Quay | short cut "Go to the eastern cove" | Seals and gulls. Two rowing boats lie keel upward at (214, 34). They are not boats |
| Aster Quay | (-176, -100) and (196, -66) | Lyre goats on the steep ground |
| Sylvaris | short cut "Go to the shepherd's glade" | **The Hedge Shepherd** walks a ring at (-226, 66). Stand before it: it kneels, and you can speak with it |
| Sylvaris | (182, -36) | **The Wandering Dolmen**, neutral. Walk with it, or hit it |
| Sylvaris | (-174, 117) | Two rose bushes too many. One more at (150, -226) |
| Sylvaris | (-300, 112); (84, -196) after 5 PM; (50, -90) by day | Crown elk; Rhoswen; Honeymantle |
| Varkhûl | short cut "Go to the ring of cinders" | **The boss.** Walk toward the kneeling heap in the middle of the ring |
| Varkhûl | (20, 150) | Korrum with her pips, neutral. Stand still and the pips come to you |
| Varkhûl | (-120, 170) and (22, -196) | Slagjaws |
| Varkhûl | (34, -72) and (206, 30) | Glass lancers |

### The boss: the Ember Castellan

It kneels until you walk in toward it, takes several seconds to stand, and warns you for a few more unless you come right up to it. Its ring is where it fights: leave the ring and it goes back, kneels, and mends.

1. **Shut.** Hammer, sweep and stomp. The gate in its chest is closed and blades do little. After the hammer comes down it is stuck for a moment: that is your opening.
2. **Below two thirds.** The gate comes open with a burst of fire around it. It adds a backhand, and throws its own battlements into the air; dark rings on the ground show where each will land.
3. **Below a third.** The gate is torn off. The hammer sends a line of fire along the ground, the arm flies, and four rings of fire run outward from it. Stand between the rings. Its chest is bare for longest after this one.

Blunt and frost hurt it most; fire barely at all. It pays 420 XP once and never returns. It always leaves **The Gatekeeper**, a hammer nobody else has, and its ember.

If you would rather not reach it at level 1: train in Bellhaven's yard first, or bring a hammer. The test fighter that beats it has no fear and good reflexes, so whether it is fair to a person is not known yet.

## Constructs

None wears clothing, none has a human face or human proportions, and none reuses a person's clips.

| Construct | Size | Temper | What it is | How it moves |
| --- | --- | --- | --- | --- |
| Hedge Shepherd | 8.4 m | Friendly, speaks | An ivy giant that tends a glade | Long slow steps; kneels to speak |
| Quay Porter | 3.5 m | Friendly, speaks | A small crane that carries for the port | Short steps, hoists and sets down |
| Wandering Dolmen | 5.3 m | Neutral | Four stones carrying a fifth | A table's gait; sits down on what troubles it |
| Glass Lancer | 2.9 m | Hostile | A splinter of volcanic glass | Stands on a point, glides, thrusts from afar. Breaks under a hammer, turns a blade |
| Ember Castellan | 11.3 m | Boss | The last keeper of a broken ring, a fortress held together by its fire | Pieces of its walls circle it; the forearm comes away and back |

With the six of the Living Frontier, there are eleven kinds. Friendly ones cannot be fought. The neutral ones look at you, and fight only if struck.

## Creatures

| Creature | Land | Temper | What sets it apart |
| --- | --- | --- | --- |
| Campanella and calf (bible) | Bellhaven's south-west | Peaceful | Bell-bodied grazers, solid to walk against. Keep a vigil at dusk |
| Skimmer-of-Two-Skies (bible) | All waters | Timid | Flies low along water and turns back over it |
| Quay gull | Coasts | Bold, in flocks | Settles near people, rises together |
| Lyre goat | Cliffs | Timid | Keeps to ground too steep for others |
| Cove seal | Aster Quay | Timid | Lies at the water's edge, humps away |
| Crown elk | Sylvaris | Calm | Tall and slow to alarm; calls at evening |
| Rhoswen (bible) | Sylvaris | Rare | One, late or early, and never close |
| Honeymantle (bible) | Sylvaris | Peaceful | A bear's shape made of 2,000 bees |
| Pip of the Embers (bible) | Varkhûl | Curious | Comes to whoever stands still |
| Korrum, the Walking Kiln (bible) | Varkhûl | Neutral | A mother with eggs on her back. One of a kind, vents fire when wronged |
| Slagjaw | Varkhûl | Hostile, territorial | Bites, rolls, spits a line of burning slag |
| Briar lurker | Sylvaris | Hostile, ambush | A rose bush until you are near; roots strike from the ground. Fears fire |
| Hullback crab | Aster Quay | Hostile, territorial | Wears a rowing boat. Slow, hard, dislikes hammers. Doesn't hunt animals |

Hares, hedgehogs, deer, herons, owls, fish, fireflies and others from the earlier work also live where they fit.

## The parts that can be used again

- `game/wildlife/species.gd` holds what a kind is; `game/wildlife/homes/<land>.json` holds who lives where, when, and how many; individuals differ in size and colour.
- `game/foes/far_foes.gd` holds each hostile or neutral kind (attacks, times, weak points, temper) and its dens. A row with `phases` is a boss. An attack with `ground` marks the ground before it lands.
- A giant's row can say what it does, its words and how near you must be.
- A new land needs a homes file, dens with its `land`, and one line in `Frontier.SHORT_CUTS`. `land_life <land>` then checks that everything has fitting ground, wakes, and stands on it.

Bodies are built by `pipeline/creatures/`. Nothing was downloaded, bought or generated by a service.

## Tests and cost

All on a shared four-core machine with no graphics card, 24 December 2026. The 101 checks of `game/tools/ci.sh` were run one by one: 98 passed, and three failed. Two were repaired here (`mastery rules` didn't know the boss's hammer; `wild hunt`, because rakes no longer caught deer). The third, `camps ground`, came from the landscape and passes since the newest shared version was joined. After that join GitHub ran the whole list: 103 of 106 pass. `greater_residents`, `greater_rivers` and `greater_land` fail there (the ground under a resident's way, a stream's bank, a path under water), and fail in the same places on `claude/unfolding-world` without this branch, because the landscape's final rebuild is still to come.

- `foes boss`, `foes neutral`, `foes fight_rest`: every kind here is fought and beaten by a scripted fighter, pays once, and the boss goes through its phases, mends when left, and never returns.
- `wild talk`, `wild ways`, `wild hunt`: giants kneel and speak, the vigil is kept, skimmers keep to the water, a pack brings down a deer.
- `land_life <land>`: every home and den in the new lands has fitting ground and its inhabitants stand on it.

Tests don't tell how a fight feels. Nobody has played this by hand yet.

Processor time for deciding, moving and animating, 60 steps a second. It isn't drawing time and it isn't the laptop.

| Place | Animals | Before | Now, typical | Now, worst 1% |
| --- | --- | --- | --- | --- |
| Bellhaven, south-western valley | 22, now 26 | 0.35 ms | 0.51 ms | 1.05 ms |
| Bellhaven, clearing of the giant | 28, now 32 | 0.45 ms | 0.59 ms | 1.19 ms |
| Bellhaven, pond | 19, now 22 | 0.44 ms | 0.66 ms | 1.18 ms |
| Bellhaven, village | 0 | 0.12 ms | 0.15 ms | 0.26 ms |
| Aster Quay, eastern cove (with 2 foes) | 22 | new | 0.34 ms | 0.85 ms |
| Sylvaris, the glade (with 2 foes) | 12 | new | 0.27 ms | 0.53 ms |
| Varkhûl, the ash (with Korrum) | 9 | new | 0.24 ms | 0.45 ms |

"Before" was measured on another day, so read it as a rough comparison. Triangles at full detail: animals 8,884 to 48,268, constructs 4,624 to 80,384; the importer makes coarser levels of each. One material each and no textures. Every model has its own line in `game/pipeline/asset_budgets.json`.


## Finished, partial, stand-ins

Finished and tested: everything in the tables above, saving, loot and XP, and the short cuts.

Partial:

- Birds land on the ground, not on roofs or branches.
- Lava does no harm yet, to you or to animals.
- The camera dips with a giant's footfall and there is no menu setting for it (`Tremor.strength` in code).
- Paths are felt out step by step, so an animal can give up on a place.
- Dens are quite far apart in Sylvaris and Varkhûl; there is room for more.

Stand-ins: every sound of these creatures is synthesised in code, and nobody has judged them by ear.

Not known: the frame rate on the laptop, how hard the fights feel to a person, and how the sounds sit in the mix.

## For Honri to decide

1. The names and words that are not from the field guide: Hedge Shepherd, Quay Porter, Wandering Dolmen, Glass Lancer, Ember Castellan, slagjaw, briar lurker, hullback crab, crown elk, lyre goat, cove seal, quay gull.
2. Whether Korrum may be fought at all. She is neutral now and can be killed for good.
3. Whether hunting peaceful animals should pay or cost anything. It does nothing now.
