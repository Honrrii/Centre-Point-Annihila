# Operation Genesis: what was built, and what is missing

State of branch `claude/project-thread-4vram9`, 23 December 2026. How it works and how to try it: [character-creator.md](character-creator.md). The cliff and its lands: [first-horizon.md](first-horizon.md). Working controls per people: [species-matrix.md](species-matrix.md).

## Built

| Asked for | State |
| --- | --- |
| Title, New game, Continue, creation, review, saving, Bellhaven | Works. The story introduction goes in between by changing one line in `game/entry/entry.json` |
| Saves from before | Play on as Liora, never sent through creation. A new game sets the old journey aside |
| 22 living lands behind title and creator | All in, from the approved paintings |
| 12 peoples, made and played | Human, Elf, Dwarf, Lynx, Otter, Wolf, Bear, Red Deer, Highland Cattle, Strixis, Dragonborn, Aquatic people |
| Body, face, eyes, hair, surface, clothing | 142 controls in all, shown only where the model answers to them |
| Ancestries | Every approved one except the two listed below |
| Undeath, 0 to 100 percent | Works on every people, behind the `undead` setting. Each head has its own skull inside |
| Cameras, motions, even light, undo, chance, saved appearances | Works, with mouse, keyboard and gamepad controls |
| Comfort | Text size, less motion, still camera, sound |
| Same person in creator and Bellhaven | Both read one record through the same code |
| Fighting as every people | Works, with no difference in strength, speed or reach |

## Missing, and what each needs

| Missing | What it needs | From whom |
| --- | --- | --- |
| Voices | Recordings, a few short lines each. The page appears with the first one | Honri: which voices, and how they may be made |
| Lamia | A serpentine skeleton, model, movement and fighting clips of her own | Characters work. Deferred by Honri |
| Dragonborn, Abyssal | A dark iridescent scale material | Characters work |
| Elf, Woodland | Hairstyles that leave the leaf-shaped ears in view. The slider for the ears works | Characters work, in progress |
| Hair at close range | Temples are bare and the topknot sits too far back | Characters work, in progress |
| Liora's undead skull | Following her new face sliders | Characters work |
| Sharper lands | The same 22 paintings at 3840 x 1646 or larger, exported again and not newly made. Optional | Honri |

Nothing here blocks playing, and nothing needs a paid service.

## Decisions for Honri

1. May a journey begin undead? The page is on for testing.
2. The 13 ancestries (Estuary among them) that the book marks as suggestions. They stay hidden until approved.
3. The name "Estuary" for the aquatic people.

## Checked

On the container, without a graphics card: every check in `game/tools/ci.sh`, 50 runs, all passing after the last change to the models. They move every control on every people, play from the title into Bellhaven and back, open older and damaged saves, and play the market, the outskirts and the fights as a dwarf and a strixis. Pictures of every people were looked at in the creator and in Bellhaven before the last clothing and hair corrections, and of six peoples after them.

## Not checked

- Nobody has played it by hand, with mouse, keyboard or gamepad.
- Frame rate, video memory and smooth change of lands on the RX 6800M. **F9** measures 30 seconds on the creator and again in Bellhaven, **F8** opens the reports.
- Sounds were not listened to.
