# The Living Frontier: shared pieces

How the parts of the mission fit together. Six parts are made side by side and joined on `claude/living-frontier`, which starts from PR 14.

| Part | Branch | Owns |
| --- | --- | --- |
| Combat, foes, experience, joining | `claude/living-frontier` | `game/combat/fighter.gd`, `player_combat.gd` (except carrying weapons), `game/foes/`, `game/progress/` |
| Weapons, loot, merchants | `claude/project-thread-i3k2af` | new families in `moves.gd`, their clips and models, shots, shields, belongings, trade |
| Buildings | `claude/project-thread-eosgik` | interiors, doors, access |
| Constructs and wildlife | `claude/project-thread-qxpzrz` | `game/foes/creature_foes.gd`, every animal and construct body |
| Land and water | `claude/living-frontier-land` | `pipeline/region/`, ground, growth, water |
| Characters | `claude/living-frontier-characters` | faces, bodies, clothes, the creator |

## A foe

One row in `KINDS`, one place in `DENS`. The columns are listed at the top of `game/foes/bestiary.gd`. People, the dead and shades are in `people_foes.gd`; beasts and constructs go in `creature_foes.gd`, which is read by itself as soon as it exists.

- `Foe` holds a `Fighter` (rules), a `FoeMind` (will) and a `FoeBody` (looks).
- Extend `FoeBody` for a new kind of body: `play`, `show_motion`, `look_toward`, `warn_point`, `held`, `set_detail`, `go`. `PersonBody` is an example.
- `Frontier` wakes a den when the traveler comes within 92 m and lets it go at 124 m. Dens never hold a height: ask `region.height(x, z)`.
- At most two of one den strike at the same time.

## Blows

Whatever can be hit is a `Node3D` in the group `can_be_hit` and answers:

| Call | Gives |
| --- | --- |
| `blow_side()` | one of `Sides` |
| `blow_radius()` | metres from its middle to its skin |
| `blow_material()` | `flesh`, `bone`, `wood`, `stone`, `air`, `post`, or the weapon in hand |
| `take_blow(blow)` | `hit`, `blocked`, `parried`, `broken`, or an empty string if it missed |
| `blow_height()` | optional: metres up where a hit shows |
| `blow_open()` | optional: false when nobody should aim at it any more |
| `blow_owner()` | optional: the whole this is a part of, so one swing at a giant's two legs counts once |

A blow is `{from, by, damage, poise, weapon, kind, heavy}`. `kind` is the kind of harm: `blunt`, `cut`, `pierce`, and magical ones by name. `Fighter.resist` maps a kind to the share that gets through.

## Moves

A weapon family is a row in `Moves`. The very thing in hand adds multipliers in `Fighter.arm`: `damage`, `speed`, `reach`, `stamina`, `poise`, `guard`. Left out means 1.

A body without a weapon gives each attack as data to `Fighter.use(move)`. A move has `clip, time, from, to, next, damage, poise, arc` and may have `stamina, step, reach, high, at, wide, kind, big, shot, sound`. With `at` and `wide` it lands around a point of the body, such as a foot. With `shot` nothing lands: `Fighter.loosed(move)` is emitted at `from`, and `Fighter.blow_of(move)` is what the shot should carry.

## Defeat

`Foes.fell(kind_id, source, at, by)` is emitted once for each foe beaten or giving up. `source` is unique and includes the return, such as `ruin_camp/2@1`. Use it as the key for loot. `by` is the player's body when the traveler did it.

Experience is paid by `Foes` through `Progress.pay(id, title, amount)`, which pays any id once, ever. Foes that return after some game days pay half. Peaceful people and harmless wildlife (`Sides.TOWN`, `Sides.PREY`) are not foes and pay nothing.

`Foes.noise(at, carries, by)` makes foes in earshot come and look. Emit it for anything loud.

## Saving

Each system keeps one file, named in `Traveler.FILES`, written the moment something changes with `Traveler.write(file, dict)` and read with `Traveler.read(file)`. The node joins the group `journey` and has `forget()` (start clean, write nothing) and `restore()`. None of these go back with "Return to saved moment", so nothing can be earned twice by loading.

## Tests

`godot --headless --fixed-fps 60 --script tests/run.gd -- foes [rows|senses|fight|record|world]` checks every row in the bestiary, including new ones: a scripted traveler must beat each kind, and each kind must be able to hurt them.
