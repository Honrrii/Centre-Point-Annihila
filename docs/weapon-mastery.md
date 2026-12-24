# Weapon mastery

Skill points no longer buy weapon skill. Each of the 13 disciplines grows only by beating hostile creatures with it and by training at the yard. Numbers are first guesses, all in `game/progress/mastery.json`.

## To try it

1. Pause, "Go to the training yard". Walk to the rack on the right and take a practice weapon. They need no skill, no arrows, don't wear, and stay in the yard.
2. At the board by the posts, press E for a drill: six calls, each at the post with the ring of light. "Wait for the ring to turn gold" means it.
3. Ask a partner for a bout. The weapon you win with learns from it. A shield learns from what it stops, won or lost.
4. Beat something hostile in the western wilds. The line at the top right says what learned what.
5. K shows both: skill points above, mastery below.

## Rules

| | |
| --- | --- |
| A kill | The same number as its XP, half for one that has returned, to the discipline of the last blow. An arrow counts for the bow even if you have changed weapon since |
| A foe that gives up | Counts like a kill, as it does for XP, so mercy costs nothing |
| A shield | Half as much, if it stopped a blow of that foe's |
| A drill | 9 for six of six, in proportion from three upward, nothing below three |
| A bout won | 10, 16 or 24 by partner |
| Training again the same day | Full pay three times a day in each discipline, then half each time. Kills never tire |
| Each level | 5% more harm, 3% less breath, and more weapons can be wielded. 10 levels, 1,480 in all; practice past that is still counted |

A kill is the traveler's when they land the last blow, or when somebody else does
after the traveler has done at least half the harm (`claim_share`). Then it pays
XP, spoils and mastery as if the last blow had been theirs.

`attribution` can be set to `most_harm`: then the discipline that did the most harm gets the kill, and the last blow's if two are level.

Each foe pays once, ever: mastery is paid in the same step as its XP, which remembers every foe by name. Air, posts outside a drill, peaceful people and harmless animals teach nothing. No people learns faster than another.

## Old journeys

Points already put into weapons come back to be spent again, and the game says so once. Mastery starts at nothing, but a journey may still wield every weapon it could before. The old record stays beside the new one as `progress.before_mastery.json`. Opening a new journey's save in an older build keeps the levels but loses the mastery.

## Open for Honri

- Only vitality, stamina and fortitude are left to spend points on, 30 points in all, which is level 16. The next mission may want more to choose from.
- Whether a shield should learn from kills at all.

## Adding a weapon family or a yard

A family needs its discipline in `Arsenal.SKILL`; a new discipline needs a line in `Progress.DISCIPLINES` and what the rack lends in `practice_rack.gd`. Another yard needs a `TrainingYard` with three posts or more.

Tests: `mastery rules`, `mastery kill`, `mastery yard`.
