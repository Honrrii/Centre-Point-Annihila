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
| New peoples | Lamia, Pangolin folk and Frog folk to play | Complete, but the pangolin and the frog borrow walking clips; names provisional | [unfolding-peoples.md](unfolding-peoples.md) |
| Landscape | Bellhaven's land reshaped: rock set into it, old forests, streams that hold, valley mist | Complete | [living-landscape.md](living-landscape.md) |
| Placement | One set of rules for seating anything on any ground, and a checker | Complete | [placement.md](placement.md) |

## Camps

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

12. In the creator choose the Lamia, then walk a stair and turn sharply in town. *Her tail follows the way she came.* Then Pangolin folk and Frog folk; [their page](unfolding-peoples.md) says what to try.

## What it costs

A frame's game logic at the same eight places, without drawing, by `tests/run.gd -- cost` on four slow cores. Only the difference means anything.

| Place | PR 15 (ms) | Now (ms) |
| --- | --- | --- |
| Market | 1.86 | 1.78 |
| Waterfront | 3.19 | 3.22 |
| Artisan Quarter | 2.93 | 3.26 |
| Farmland | 2.50 | 2.05 |
| Edge of the wilds | 1.97 | 1.95 |
| Far ruin | 2.37 | 2.49 |
| Stag wood | 1.58 | 1.60 |
| Upper Bellhaven | 2.23 | 2.09 |
| Main memory | 643 to 648 MB | 694 MB |
