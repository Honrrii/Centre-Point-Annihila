# The Unfolding World and The Living Landscape

The two missions of 24 December 2026, joined on `claude/unfolding-world` (PR 19, on top of PR 15). This page is the way in: what there is, how to walk through it, what it costs and what is missing.

Names, places, lines of speech and reasons for anything new are **proposals** until Honri agrees. Nothing here has been played by hand by its makers, and no frame rate has been measured on a graphics card.

## What there is

| Part | In short | State | Report |
| --- | --- | --- | --- |
| New lands | Aster Quay, Sylvaris and Varkhûl, reached by ship, and a map on **N**. The world remembers each, and so does the saved moment | Three lands complete enough to play; 28 more are only on the chart | [lands.md](lands.md) |
| Creatures and constructs | Five new constructs, one of them the first boss, and the lands' own animals | Complete; fairness of the boss unproven | [unfolding-world-creatures.md](unfolding-world-creatures.md) |
| Camps | A lookout, a stronghold and a hunters' camp, laid out for whoever lives there | Complete in Bellhaven, none in the new lands | below |
| Weapon mastery | 13 disciplines, learned from kills and training only | Complete; numbers are first guesses | [weapon-mastery.md](weapon-mastery.md) |
| New peoples | Lamia, Pangolin folk, Frog folk, Fox folk and Fire-winged folk to play. None of them lives in Bellhaven, and wings are only for looks | Complete, but pangolin, frog and fox borrow walking clips; all names but the Lamia's are placeholders | [unfolding-peoples.md](unfolding-peoples.md), [fox-and-fire-winged-folk.md](fox-and-fire-winged-folk.md) |
| Landscape | Bellhaven's land reshaped: rock set into it, old forests, streams that hold, valley mist | Complete | [living-landscape.md](living-landscape.md) |
| Placement | One set of rules for seating anything on any ground, and a checker | Complete | [placement.md](placement.md) |

## Camps

![The stronghold at dusk](images/unfolding-world/camp-stronghold-dusk.jpg)

A camp is a plan: pieces, lights, worn paths and the posts where its people stand or sit (`game/foes/camps/camp.gd`). The placement rules seat each piece on the ground. A piece that finds no room is left out and named rather than put down floating. Bushes make way and grass is pressed flat under beds and canvas. Camps rise one piece at a time while the traveler is still 170 m away, so nothing stops for them.

To add one, give a den `camp = &"hunters"` (or a new plan) in its row. `tests/run.gd -- camps` checks that every piece has room, stands on the ground, runs into nothing, has no bush through it, and that everyone in it can reach their post without getting stuck.

## A walk through it

No file needs changing. Every place can also be walked to.

**Weapon mastery**

1. **New game**, any people, into Bellhaven. Press **K**. *Skill points buy vitality, stamina and fortitude only. Weapons are listed apart, each with a bar.* An older save opened here says how many points came back.
2. Pause, then the short cut to the training yard. Take a practice weapon from the rack and ring in a drill at the notice board. *The weapon you drill with learns; swinging at air teaches nothing.* A fourth drill in a day teaches half.
3. Beat one of the partners. *The weapon you win with learns more.*

**Camps**

4. Pause, **Go to the edge of the wilds**, and walk on past the bend to (-289, 3). *The lookout: a lean-to, bedrolls, a fire with people round it.*
5. On to the ruin at (-442, -4). *The stronghold: one way in, a captain's tent that sees it, stakes and torches.* Come at dusk, or press **F12** until then.
6. South-east of it, (-414, 70). *The hunters' camp: two slopes of hide, a frame with a skin, no walls.*
7. Beat somebody with a spear. *A line says the spear learned.* Shoot one with a bow, then draw a knife before the arrow lands. *The bow learns.*
8. Press **Ctrl+F6** anywhere. *Anything floating, buried or blocked is marked.*

**The new lands**

9. At Bellhaven's harbor ring for a ship at the post marked SHIPS and choose Aster Quay. From there ships go to Sylvaris and Varkhûl. In each, the pause menu has a short cut to its creatures; [the creatures page](unfolding-world-creatures.md) lists what to look for.
10. Varkhûl's short cut leads to the first boss.
11. Quit in another land and choose **Continue**. *You are where you left.*

**The new peoples**

12. In the creator choose the Lamia, then walk a stair and turn sharply in town. *Her tail follows the way she came.* Then Pangolin folk and Frog folk; [their page](unfolding-peoples.md) says what to try. Last, Fox folk and Fire-winged folk ([page](fox-and-fire-winged-folk.md)): jump, and the wings open. *The jump is as high as everybody's.*

## What was corrected in the land

- The camps no longer float: the stronghold's ground was levelled and every piece is seated by rule.
- The bell keeper and three giants of Sylvaris stood on slopes or cliff edges; they were moved.
- A bench on a 45 degree bank, two blocked wild paths, two footbridges with a step, a brook above its own water, a breakwater without a way up and a log bridge people slid off were found by the checks and mended.
- Bushes grew through a camp fire; plants now make way.

## How it is put together

Bellhaven and every new land are a `Land`: the same ground, plants, water, dens, camps and weather run on each, from that land's own file. Only one land is held at a time. Things that stand on the ground go through `Placement`, so any plan works on any land. A new weapon discipline, camp, den, animal, land or people is a row of data; the reports linked above each say how to add one. Who owns which file and how the parts talk is in [the contracts](unfolding-world-contracts.md).

**Old saves** open in Bellhaven. Points spent on weapons come back, and the old progress file is kept beside the new one.

## Checked

All checks of `tools/ci.sh` passed on the final version (24 December 2026). They include walking every new land with the real player, sailing round all of them twice, all thirteen disciplines, the boss, the camps, four wild paths with four kinds of body, and the town as six different peoples. Automatic play is not a person playing: nobody has judged feel, fairness or sound.

## What it costs

A frame's game logic at the same eight places, without drawing, by `tests/run.gd -- cost`, both versions one after the other on four slow cores. Single runs differ by up to a third between days, so only this pair may be compared.

| Place | PR 15 (ms) | Now (ms) |
| --- | --- | --- |
| Market | 1.99 | 2.10 |
| Waterfront | 3.88 | 3.89 |
| Artisan Quarter | 3.33 | 3.76 |
| Farmland | 2.58 | 2.68 |
| Edge of the wilds | 2.35 | 2.50 |
| Far ruin | 2.73 | 2.84 |
| Stag wood | 1.75 | 2.05 |
| Upper Bellhaven | 2.40 | 2.42 |
| Main memory | 642 MB | 716 MB |

What the graphics card is asked to do, on High, counted with a software renderer: the Artisan Quarter costs the same as before, the market 6% more, the edge of the wilds 16% more; video memory rose by 77 MB to about 600 MB. The table is in [living-landscape.md](living-landscape.md), and the new lands' own numbers are in [lands.md](lands.md).

**No frame rate has been measured on a graphics card.** If the wilds fall below 90 FPS, lower **Plants: how many** in the pause menu's Graphics first. **Ctrl+F7** writes the report that would settle it.

## Known limits

- 28 charted lands can be seen on the chart but not visited.
- Aster Quay's houses are closed, and its people have no names. Nobody lives in Sylvaris or Varkhûl yet.
- The new lands have dens and animals but no camps of hostile people, because who they would be is a question of lore.
- Skill points now only buy vitality, stamina and fortitude: 30 in all, spent by level 16.
- Pangolin, frog and fox folk walk and fight with clips made for other feet. Fire-winged folk are not offered cloaks, shawls or travel packs.
- The first arrival in Sylvaris was very slow to draw in software. It may only be shaders being built; watch the first seconds there.
- Rock, forest pieces and the new lands' buildings are modelled in code and have not been reviewed as final art.

## Next, in the order I would take it

1. Play it, and send a Ctrl+F7 report from the RX 6800M, so High can be tuned to real numbers.
2. Decide the names and open questions listed in the reports.
3. Who lives in Sylvaris and on Varkhûl's shore; then doors that open in Aster Quay.
4. Something for skill points to buy after level 16.
5. Walking and leaping clips for frogs and pangolins.
