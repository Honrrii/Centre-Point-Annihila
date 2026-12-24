# The Living Frontier

The mission of 23 December 2026, joined on `claude/living-frontier` (PR 15, on top of PR 14). This page is the way in: what there is, how to walk through all of it, what it costs, and what is missing.

Names, titles, places and reasons for anything new are **proposals** until Honri agrees. Nothing here has been played by hand by its makers, and no frame rate has been measured on a graphics card.

## What there is

| Part | In short | Report |
| --- | --- | --- |
| Combat and foes | 18 hostile kinds in 15 dens; they see, hear, call, warn, fight, retreat, give up and go home. Falling means waking at the inn | [foes.md](foes.md) |
| Weapons, loot, merchants | 57 new weapons and shields in 22 families, 102 goods, 30 loot tables, 17 keepers who trade | [armory.md](armory.md), [catalog](armory-catalog.md) |
| Buildings | 106 of 107 buildings can be entered, each with a furnished room of its own and rules for who may go in and when | [buildings.md](buildings.md) |
| Constructs | Six kinds of stone, metal, crystal and root. Three stay peaceful, three guard | [living-frontier-creatures.md](living-frontier-creatures.md) |
| Wildlife | 22 species: eleven peaceful, six that swarm or shoal, five that hunt or defend their ground | [living-frontier-creatures.md](living-frontier-creatures.md) |
| Land and water | Mountains worn by simulated rivers; five waters, each with a source and an end | [living-frontier-land-and-water.md](living-frontier-land-and-water.md) |
| Characters | Painted skin, uneven faces, lashes, fur that grows, folded cloth, stone bodies for the town constructs, feet that stay planted | [living-frontier-characters.md](living-frontier-characters.md) |

How the parts talk to each other: [living-frontier-contracts.md](living-frontier-contracts.md).

## A walk through everything

About forty minutes. Each step says what should happen, so anything else is worth a note.

**Begin**

1. Open `game/project.godot` in Godot 4.8 and press **F5**. Choose **New game**, make a character and step off to the cliff. *The cliff shows the character you made.*
2. Go on into Bellhaven. *You carry four plain weapons and 25 coins.* Press **I** to look through them.

**Town**

3. Walk to any house and press **E** at the door. *Strangers knock. Shops stand open in their hours, homes are locked at night, and a friend may walk in.* Look for one chest or cupboard inside.
4. Find Durra's smithy in the Artisan Quarter and press **B** beside Durra. Compare a weapon with yours, sell something, buy something. *Something that asks for skill you lack says so.*
5. Wait in the street a while. *Residents go in and out of their own doors. Within about 7 m their fur, hair and lashes turn finer. No feet slide.*

**First fight**

6. Press **Esc**, then **Go to the edge of the wilds**. Walk on past the bend. *Three outlaws in the roofless hall notice you, call each other and come. Never more than two strike at once.* **F** raises your weapon.
7. Beat them. *Each pays XP once and leaves a bundle; press **E** at it. One may kneel and give up, which pays the same.*
8. Run from one instead. *It gives up the chase and goes home.*
9. Let yourself be beaten once. *Darkness, then the inn, seven hours later and a few coins poorer.*

**The far ruin and the wild**

10. Follow the giants' path west, then the small trail north. *An archer, a spear, a hammer, a thief and their captain.*
11. By day, look for deer in the valley and lampbacks on the terraces. Walk up slowly, then run. *They lift their heads, then flee, and settle again.*
12. South-west, near x -498, z 168, rakes hunt in a pack. Old Thornback keeps the wood at x -500, z 292. *They warn first.*
13. Stand by the great shapes at the spires (x -470, z -110) and in the grove (x -444, z 106). *They are not scenery. Getting up is the warning.*
14. Follow one of the peaceful giants. *It stops for whoever stands in its way.*

**Night**

15. Press **F12** until dark. Look for lights over the glowing caps by the upper stream (x -440, z -196), then walk the road between pond and tower. *Lights, shades and the tower's last garrison only come at night.*

**Water**

16. Follow the stream up into the hills to its three falls, then find the lake's river south-east of the waterfront. *Shallow water can be waded; deep water sets you back on the bank.*

**Keeping it**

17. Quit in the middle and choose **Continue**. *Level, purse, pack, worn blades, opened chests, beaten foes, unlocked doors and your face are as you left them.*
18. Try **Return to saved moment** after beating a foe. *It stays beaten, and pays nothing twice.*

**Measuring**

19. **F9** runs 30 seconds in the market, **Ctrl+F7** the six long routes. Each writes a report file. Those from the RX 6800M are the numbers this page still needs.

## What it costs

| | Build Honri played (PR 14) | Now |
| --- | --- | --- |
| A frame's game logic, average over eight places | 1.5 ms | 2.3 ms |
| The dearest place (waterfront), average | 2.3 ms | 3.0 ms |
| The dearest place, worst frame in a hundred | 3.3 ms | 4.9 ms |
| Main memory | 396 MB | 648 MB |

Measured on Linux with four slow cores and no graphics card, by `tests/run.gd -- cost`, which leaves out drawing. Only the difference means anything.

What the graphics card is asked to draw, counted at the same spots in both builds on Low with a software renderer:

| View | Draws, before | now | Triangles, before | now |
| --- | --- | --- | --- | --- |
| Market | 1065 | 1117 | 1.13 M | 1.14 M |
| Waterfront | 387 | 426 | 0.53 M | 0.55 M |
| Artisan Quarter | 597 | 589 | 0.51 M | 0.52 M |
| Far ruin, now a camp | 598 | 958 | 0.40 M | 0.52 M |
Video memory in the market went from 396 to 441 MB. The dearest new thing is probably cliff rock, read at two sizes: see the land report.

At 60 frames a second there are 16.7 ms for everything.

## Checked

All 88 check runs pass on the joined build: every older one, and new ones for foes, weapons, buildings, animals, rivers and land. The slowest parts of the older set also run as a dwarf and as a strixis. CI runs the same list.

Joining found faults that no single part could see, all mended: a satchel lay inside a wall the new land had put there, frogs hopped too deep into a pond the new land had dug out, detail budgets counted animals as crates, and tests ended while the world was still making sounds.

## Known limits

- No hand play and no graphics card figures. Balance was set by a scripted traveler.
- Sounds are made in code and nobody has judged them by ear.
- Hoofed and very large residents still have no fighting of their own.
- Foes don't use shields, and nobody shoots magic at you yet.
- The inn is the only place to wake.
- Each part's own limits are at the end of its report.

## Temporary and final

Everything is made for this game by scripts in the repository and by hand-written rules, with no bought or downloaded art. All of it is meant to stay as it is until something better replaces it, and none of it has been approved by Petra. The sounds are the most temporary part.

## What next

The Art of Mastery follows naturally: skills now exist for every family, foes give reasons to learn them, and masters could teach in the open buildings. Before that, an evening of play on the laptop would be worth more than any new feature.
