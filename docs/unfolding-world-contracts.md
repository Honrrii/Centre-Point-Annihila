# The Unfolding World and The Living Landscape: how the parts fit

Base for everybody: `claude/living-frontier` at ed85ab3. Everything is joined on `claude/unfolding-world`. Nothing goes to main.

## Who owns which files

| Part | Owns | Leaves alone |
| --- | --- | --- |
| Landscape, placement rules | `world/bellhaven/region/*` terrain, water, growth, shaders, `pipeline/region`, `world/placement/` | foes, progress |
| New lands | region streaming, `world/lands/`, the world map, `foes/frontier.gd` (which dens belong to the land that is loaded) | Bellhaven's own ground |
| Creatures and constructs | `foes/foe.gd`, `foe_mind.gd`, `foe_body.gd` and other bodies, `creature_foes.gd`, `wildlife/`, constructs | `foe_den.gd`, `people_foes.gd` |
| Playable species | `npc/people/`, `player/` bodies and clips, creator, entry | combat rules |
| Camps, mastery, joining | `foes/foe_den.gd`, `people_foes.gd`, `foes/camps/`, `progress/`, `combat/training_*`, `items/` needs | |

Changing somebody else's file is fine when it is small: say so in the commit, so the join is easy.

## A land

Whatever node holds a land answers the calls `GreaterBellhaven` answers today, with the same names: `height(x, z)`, `water_over(at)`, `wade_line(at)`, `habitat(x, z)`, `settle(at)`, `bank`. Foes, animals and camps use only those, so they work in any land.

- A den, herd or construct row may carry `land = &"id"`. Left out, it is Bellhaven (`&"bellhaven"`).
- Rows hold x and z in that land, never a height.
- Ids are kept in saves. Never rename or reuse one. A slot is "den/number".

## Placing things on the ground

One module, `world/placement/`, seats things and checks them. Camps, new lands and settlements all use it. A thing has a rule: *level* (tents, buildings, tables: stand upright on a prepared or shimmed foot), *lean* (crates, bedrolls, logs: follow the slope up to a limit), *grow* (rocks, plants: follow the slope and sink a little), *post* (fences, banners: upright, set into the ground).

The check takes the finished nodes or meshes and names each thing that floats, is buried, is under water, runs into another or stands where nobody can walk.

## Weapon mastery

`Progress.practise(discipline, id, title, amount)` is the only way in. `Foes.defeat` calls it for kills and the training yard for training. Nobody else calls it. New hostile kinds need only their `xp` in the row: mastery is worked out from it. New weapon families need a line in `Arsenal.SKILL`.

Kinds marked PREY, TOWN or YARD never pay. A boss with phases is one foe with one slot, so it pays once.

## Species

No species changes health, reach, speed, mastery or prices. A new body must answer what `VillagerRecipe` bodies answer, including where the hands hold things.

## Before handing over

- Every test from `tools/ci.sh` passes with your branch joined to the base, and you say how many.
- The `cost` test before and after, same places.
- Assets have an entry in `pipeline/asset_budgets.json` and their origin written down.
- A report in `docs/` with what is finished, what is partial, what is a stand-in, and how to see it in the game.
