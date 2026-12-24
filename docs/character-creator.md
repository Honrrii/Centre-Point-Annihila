# Character creator and the way into the game

The game opens on a title over the First Horizon. **New game** makes a traveler, **Continue** goes back to one. The finished record is kept on disk, and Bellhaven builds the player from that same record. Working controls per people: [species-matrix.md](species-matrix.md). The cliff and its lands: [first-horizon.md](first-horizon.md). What is built and what is missing: [genesis-report.md](genesis-report.md).

## Try it

Import `game/project.godot` in Godot 4.8 and press **F5**.

1. **New game**, choose a people, change anything, **Finish**, give a name, **Step into Bellhaven**. The town loads and you are that person.
2. Press **Esc**, **Save this moment**, then **Return to title** (it asks once). **Continue** brings the same person back to the same spot.
3. **New game** again sets the first journey aside whole. It waits under **Earlier journeys**.

A save from before the creator shows **Continue** and plays on as Liora. Nobody is sent through creation.

| Input | In the creator |
| --- | --- |
| Drag with the left button | Turn the traveler, tilt the view |
| Wheel | Closer, further |
| Drag with the right button | Raise or lower the view |
| 1 to 5 | Whole figure, upper body, portrait, legs, free look |
| L | Even light |
| Ctrl+Z, Ctrl+Y | Undo, redo |
| Page Up, Page Down, or the shoulder buttons | Previous, next page |
| Arrows, Tab, Enter, or a gamepad | Everything on the screen |
| Esc | Back |

**Comfort** (title and gear button): text size 80 to 135 percent, sound, less motion, camera that stays put, landscapes that change by themselves.

To go past the opening while working on the town, launch with `-- --bellhaven`. `--benchmark` and `--route-benchmark` do so by themselves.

## How it fits together

```
title  ->  creator  ->  CharacterLook  ->  user://character.json
                             |
        FittingRoom -> Avatar.wear(look)  <-  Level (Bellhaven)
                             |
                 LookRecipe -> Villager, the body the townspeople use
```

| Part | File |
| --- | --- |
| The record: people, ancestry, the player's own changes, name, pronouns, voice | `character/look/character_look.gd` |
| What a people can have | `character/species/*.json`, read by `species_definition.gd` |
| Record to body | `character/look/look_recipe.gd`, `character/physique.gd` |
| The body in play | `character/player_body.gd`, worn by `character/avatar.gd` |
| Who you are now, journeys, saving | `core/traveler.gd` (autoload `Traveler`) |
| Opening, title | `entry/` |
| Creator screen, camera, chance, undo, saved appearances | `creator/` |

- A record stores ids and the player's changes, not finished values, so a later correction to a people reaches everybody who did not choose otherwise.
- Records have a version. A value that can't be used goes back to the body's own and is reported. An unknown people or a torn file is refused, never replaced by somebody else. A torn character file is kept as `character.unreadable.json` and the journey's progress stays.
- Saved appearances are in `user://looks/` and hold no name or pronouns.

### Putting the real introduction in

`entry/entry.json` says where confirming leads. Set `next` to the introduction's scene and let that scene end with `Realms.enter("res://world/bellhaven/market.tscn")`. The creator does not change.

## Add a people

1. Model, skeleton and heads go into the people kit: `pipeline/blender/characters/kit/README.md`.
2. Add an entry in `pipeline/species/write_species.py` with `person()` or `animal()`: name, a short text, anatomy, frames, faces, colours, starting looks. From `game/`, run `python3 ../pipeline/species/write_species.py`.
3. Run `godot --headless --script tests/run.gd -- creator` and look at the new people with `creator_pictures`.
4. Write the matrix again: `godot --headless --script tools/species_matrix.gd -- ../docs/species-matrix.md`.

A people with no model is still listed, with the reason, and can't be chosen. A people is playable only when the body, skeleton, movement and fighting clips exist. An ancestry appears only when the model can show its mark; one with `status: proposed` stays hidden.

A **new control** is one entry in `controls` with a `drives` word: `physique:`, `shape:`, `mark:`, `piece:`, `color:`, `cloth:`, `wear`. The screen, search, chance, undo, saving and tests take it from there.

A **voice** is an entry in `character/voices/voices.json` with a recording. The Voice page appears with the first one.

### Settings that are decisions

`character/species/index.json`, written by the same script:

- `undead`: whether the Undeath page is there. It is on for development. Whether a journey may begin undead is Honri's decision.
- `show_proposed_ancestries`: shows ancestries that are only suggestions.

## Measured

In the cloud container (4 threads of a Xeon at 2.1 GHz), without a graphics card, so drawing is not included. `tests/run.gd -- creator_speed 4`.

| What | Time |
| --- | --- |
| Moving a proportion slider | 0.8 to 1.2 ms |
| Moving a face slider | 2.6 ms |
| Colour, hair or a garment | 28 ms typical, 41 ms slowest |
| Another face | 77 ms typical, 94 ms slowest |
| Another people | 56 to 87 ms, 136 ms for the very first; the old body stays until the new one is whole; longest frame 7 ms |
| Confirm to Bellhaven, with fades | 1.5 to 1.8 s |
| Memory over 48 changes of people | 211.7 MB after the first round and after the last, same number of objects |

**Not measured:** frame rate, video memory and transition smoothness on the RX 6800M. Press **F9** on the creator (30 seconds, hands off: it changes peoples, a slider, views and two lands by itself, then gives your traveler back) and again in Bellhaven. **F8** opens the folder with the reports. **F1** shows the numbers live.

## Tests

`tests/run.gd -- creator [record|controls|screen|haste|bodies|journey]`

- **record**: every starting look and chance results read back exactly; wrong, unknown, out-of-range and torn data.
- **controls**: every control on every people must change the body.
- **screen**: every page, undo, redo, chance, typing, saved appearances, each view at each size, motions, landscapes.
- **haste**: changes made while a body is still arriving end in the same body as the finished record.
- **bodies**: both ends of every proportion at once, standing to sprinting, feet at the ground.
- **journey**: title, creation, Bellhaven, save, title, Continue, second journey, older and damaged saves.

`TRAVELER=dwarf` in front of any test plays it as that people. CI plays the market, the outskirts and the fights as a dwarf, a strixis, a lamia, a pangolin, a frog, a fox and one of the fire-winged folk.

A people whose `status` is "provisional" can be played while `rules.play_provisional_species` in `index.json` is true. Set it to false and they wait, without anything being deleted.
