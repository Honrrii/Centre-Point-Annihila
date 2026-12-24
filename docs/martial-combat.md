# Martial combat and experience

First pass, 23 December 2026. Bare hands, dagger, longsword, spear and staff, a training yard to use them in, and experience, levels and skill points. Every number here is a first guess to be tuned by playing.

## Try it

1. Press **Esc**, then **Go to the training yard** (or walk: it lies in the Artisan Quarter, on the green east of the square).
2. Press **F**. The line at the top walks you through the first lesson on the posts.
3. Walk up to one of the three at the ring, press **E**, and step inside. Bare hands is easiest, then staff, then longsword.
4. Press **K** to spend points once you have a level.

Controls are in [game/README.md](../game/README.md).

## How a fight works

- **Reach and timing belong to the weapon.** Species and body never change them. The test plays the same fight in both bodies and compares.
- **Light blows** chain in threes. **Heavy blows** are slower and shake the target more. Asking for the next blow a little early is remembered.
- **Breath** (the green bar) pays for blows, dodges and guarding. At nothing, a guard breaks.
- **Guard** covers the front and stops most of a blow. Raised in the last 0.17 s before one lands, it turns the blow aside and staggers the attacker.
- **Dodge** carries you 2.5 m and nothing can touch you for most of it.
- **Warnings.** A partner's attack always comes with a flash at the hand, a note, and the wind-up itself. Heavy ones flash orange and sound lower.
- **Slow time** (Tactical Focus) has no limit in regular play. Hardcore worlds don't exist yet, so their tighter limit isn't built.
- **Nobody dies.** Partners go down on a knee and get up again. Losing costs nothing. Residents can't be struck at all.
- Skill in partners is how fast they decide and how often they guard, not hidden bonuses to reach or speed. They cover up when struck several times in a row.

## Experience

Experience is expected minutes × 10 × difficulty (1, 1.5, 2.2, 3.2). The minutes are written in advance, so playing slowly earns no more. Each source pays once.

| Source | Difficulty | Minutes | XP |
| --- | --- | --- | --- |
| The brass thread | 1 | 4 | 40 |
| The Lake That Sings | 2 | 15 | 225 |
| First lesson at the yard | 1 | 4 | 40 |
| First, second, third bout | 1, 2, 3 | 4, 5, 6 | 40, 75, 132 |

Level 2 takes 60 XP and each level after takes 30 more than the last. A level gives 2 skill points. Points go into vitality, stamina or fortitude, up to 10 each, and never into weapons: those are learned by use, see [weapon-mastery.md](weapon-mastery.md). You plan first and confirm after, because only a monastery will give points back and there isn't one to visit yet. Research will give experience when it exists.

The record saves by itself to `user://progress.json`. **R** doesn't touch it. To start over, delete that file.

## Where things are

| File | What |
| --- | --- |
| `game/combat/moves.gd` | Every timing, reach, cost and harm. Tune here |
| `game/combat/fighter.gd` | The rules, shared by player and partners |
| `game/combat/player_combat.gd` | Input, facing, slow time |
| `game/combat/sparring_partner.gd` | How partners decide; the three grades |
| `game/combat/training_yard.gd` | The yard, the lesson, the bouts |
| `game/progress/progress.gd` | Sources of experience, levels, skills |
| `game/tools/combat/` | Draws the clips. Rebuild: `godot --headless --script tools/run_tool.gd -- res://tools/combat/make_combat_clips.gd` |

After changing a time in `moves.gd`, rebuild the clips, or a blow will land before or after it looks like it does.

Clips exist for Liora and for three of the townspeople's five body families: human-like, compact, and paw-footed. Hoofed and very large bodies can't fight yet.

## Not in this pass

- Chain and the improvised chair, both approved, come next. Shields, bows and the rest have since arrived: see [armory.md](armory.md).
- The placeholder quadruped fights by the same rules but only leans into its blows, and can't hold weapons.
- Weapons appear in the hand when raised; there are no sheaths.
- Sounds are made in code, like the bells.
- Injuries and Hardcore. Enemies have since arrived: see [foes.md](foes.md).

## Waiting for Honri

- The yard itself and its three partners. They have no names or story.
- How the fighting feels, how hard the third bout is, and how fast levels come.
