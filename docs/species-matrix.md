# Species feature matrix

Written by `game/tools/species_matrix.gd` from the species files and the models. Don't edit it by hand.

| People | Playable | Face | Eyes | Body | Hair | Surface | Undeath | Clothing | Ancestries shown | Starting looks | Undead skeleton |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Human | yes | 33 | 11 | 21 | 6 | 15 | 4 | 14 | Coastal, Highland | 4 | human skull |
| Elf | yes | 33 | 11 | 21 | 6 | 15 | 4 | 14 | High, Dark, Frost | 3 | human skull |
| Dwarf | yes | 33 | 11 | 21 | 6 | 15 | 4 | 14 | Volcanic, Surface, Frost | 3 | human skull |
| Lynx Beastfolk | yes | 19 | 6 | 23 | 0 | 8 | 4 | 13 | none | 3 | its own |
| Otter Beastfolk | yes | 19 | 6 | 23 | 0 | 8 | 4 | 13 | none | 3 | its own |
| Wolf Beastfolk | yes | 17 | 6 | 23 | 0 | 8 | 4 | 13 | none | 3 | its own |
| Bear Beastfolk | yes | 17 | 5 | 21 | 0 | 8 | 4 | 13 | none | 3 | its own |
| Red Deer Beastfolk | yes | 23 | 6 | 23 | 0 | 10 | 4 | 13 | none | 3 | its own |
| Highland Cattle Beastfolk | yes | 22 | 6 | 23 | 0 | 10 | 4 | 13 | none | 3 | its own |
| Strixis | yes | 14 | 6 | 23 | 0 | 7 | 4 | 13 | none | 3 | its own |
| Dragonborn | yes | 20 | 6 | 23 | 0 | 9 | 4 | 13 | none | 3 | its own |
| Aquatic people | yes | 15 | 6 | 23 | 0 | 7 | 4 | 13 | none | 3 | its own |
| Lamia | no | 0 | 0 | 0 | 0 | 0 | 0 | 0 | none | 0 | no |

Numbers are working controls. `tests/run.gd -- creator controls` moves every one of them on every people and fails if the body stays the same.

## Not available yet, and why

- **Human, Desert ancestry:** The model can't show its mark yet (Gold-flecked irises).
- **Human, Northern ancestry:** The model can't show its mark yet (Pale rims to the irises).
- **Elf, Woodland ancestry:** A leaf-shaped ear tip for the elven heads.
- **Elf, Desert ancestry:** The model can't show its mark yet (Amber rings round the irises).
- **Elf, Astral ancestry:** A constellation freckle marking.
- **Dwarf, Deepstone ancestry:** A mineral fleck marking.
- **Lynx Beastfolk, Sunplain ancestry:** a suggestion in the book, hidden until approved.
- **Lynx Beastfolk, Rainwood ancestry:** a suggestion in the book, hidden until approved.
- **Lynx Beastfolk, Snowpeak ancestry:** a suggestion in the book, hidden until approved.
- **Wolf Beastfolk, Pinewood ancestry:** a suggestion in the book, hidden until approved.
- **Wolf Beastfolk, Steppe ancestry:** a suggestion in the book, hidden until approved.
- **Wolf Beastfolk, Polar ancestry:** a suggestion in the book, hidden until approved.
- **Red Deer Beastfolk, Glen ancestry:** a suggestion in the book, hidden until approved.
- **Red Deer Beastfolk, Heath ancestry:** a suggestion in the book, hidden until approved.
- **Red Deer Beastfolk, Snowwood ancestry:** a suggestion in the book, hidden until approved.
- **Highland Cattle Beastfolk, Moor ancestry:** a suggestion in the book, hidden until approved.
- **Highland Cattle Beastfolk, Island ancestry:** a suggestion in the book, hidden until approved.
- **Highland Cattle Beastfolk, Fell ancestry:** a suggestion in the book, hidden until approved.
- **Dragonborn, Ancient ancestry:** A layered scale pattern.
- **Dragonborn, Elemental ancestry:** A tinted scale edge.
- **Dragonborn, Celestial ancestry:** A star speckle marking.
- **Dragonborn, Abyssal ancestry:** An iridescent scale material.
- **Aquatic people, Estuary ancestry:** a suggestion in the book, hidden until approved.
- **Lamia:** Her own serpentine skeleton, model and movement. She will not be given legs instead.
