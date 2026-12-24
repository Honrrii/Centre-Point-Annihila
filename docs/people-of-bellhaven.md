# People of Bellhaven

The character side of Operation Golden Horizon: a kit that builds townspeople of every approved species, the undead framework, and shared animation. Liora has [her own page](player-character-liora.md).

![One of each species](images/people/species.jpg)

## Species

| Species | Body | Notes |
| --- | --- | --- |
| Human, Elf, Dwarf | person | varied faces, ages, builds and skin; hair, beards and hats |
| Orc, Goblin | person | tusks or long ears; less common |
| Lynx, Otter, Wolf, Bear | paws | animal heads, fur, tails |
| Red Deer, Highland Cattle, Mountain Ram | hooves | antlers and horns are not tied to sex |
| Strixis | talons | beak and feathers. No wings and no flight, because the codex leaves that open |
| Dragonborn | claws | scales, horns, tail. No wings or breath |
| Aquatic ("Estuary" is a provisional name) | webbed feet | fins. Nothing assumed about living on land or in water |
| Mushroom Folk | person | original design. Only the idea of a big-capped wanderer comes from the reference, which carries another artist's watermark |
| Construct | large | about 2.5 m in town |
| Lamia | none | **deferred**. She needs her own skeleton and slithering clips. The codex says to wait rather than give her legs |

![Heads](images/people/heads.jpg)

Looks come from the species and clothes from the trade. No trade or temper belongs to a species.

## Neighbours

Orren, Nell, Iva, Jo and Mina keep their names, places, dialogue and schedules. Only their bodies are new (`game/npc/recipes/`). Miso the cat is unchanged.

![In the village](images/people/neighbours.jpg)

## Undead

![Six stages](images/people/undead.jpg)

One value from 0 to 1. The stage names are the book's own.

| Stage | Value | What changes |
| --- | --- | --- |
| Preserved | 0.00 | living |
| Pallid | 0.20 | colour drains, eyes catch light |
| Deteriorating | 0.40 | grey, sunken, bruised; eyes cloud; clothes fade |
| Partly skeletal | 0.65 | skin opens onto skull and hands |
| Predominantly skeletal | 0.82 | scraps of skin over bone, lights in the sockets |
| Skeletal | 1.00 | bare bone; hair, horns and clothes stay |

Flesh colour, socket light, bone colours, when skin opens and how far clothes fade are set in a `DecayProfile` resource. Every species with bones has a skull carved from its own head. Mushroom folk and constructs have none, so they never turn to bone. Inside are a skull, neck, ribs, arms, hands and legs. The lower spine and pelvis are missing, because clothes always cover them.

## Animation

Twenty-five clips, solved separately for five skeleton families: upright, short, pawed, hoofed and large. They cover idling, talking, sitting, hammering, counter work, sweeping, fishing, carrying, eating, farming, reading, walking and running. Tools come with the activity. Blinking, jaws, ears, tails and gaze are added on top. Feet follow steps and slopes.

![Feet on a slope](images/people/feet.jpg)

Limits: carrying uses its own walk, but there is no carrying run. Tails sway but are not physical. Hands are not fitted to a tool's exact handle.

## Cost

Measured headless in a container without a graphics card: 170 people, every species in every trade.

| | Triangles |
| --- | --- |
| Heaviest living townsperson, near | 23,397 (codex limit 25,000) |
| Heaviest, far | 2,328 (codex limit 3,000) |
| Heaviest undead, near | 32,648 |
| Liora | 41,320 (codex limit 65,000) |

Adding one person takes about 1 ms on the main thread (median; the worst seen was 12 ms) because the mesh is merged on a worker thread. **Frame rate on the RX 6800M has not been measured.** 60 FPS at 1080p is a target here, not a result.

## Sources and licences

| Part | Source | Licence |
| --- | --- | --- |
| Human base body, face targets, rig | MakeHuman data in the `anny` 0.6.2 wheel, checksum verified | CC0 |
| Animal heads, coats, feet, tails, skulls | modelled in code in `pipeline/blender/characters/kit/` | original |
| Clothes, hair, tools, hats, all paint | modelled and painted in code | original |
| Clips | solved in code | original |
| Species reference pictures | Honri's, used to look at only | not in the repository |

No paid tool or generation credit was used.

## Trying it

Run the game as usual and walk through the village. Press C for the character panel, whose slider names the undead stage. Checks:

```
godot --headless --script tests/run.gd -- villagers
godot --fixed-fps 30 --script tests/run.gd -- people <out_dir> [lineup|crowd <species>|undead <species>|feet|village <name>]
```

## Not done yet

- Lamia.
- A huge construct made for the open wilds, beyond scaling the town one.
- Expressions other than blinking and talking on townspeople.
- The wolf's open mouth looks comb-like up close. A few coats are brighter than the village palette.
- Nobody has played this by hand. The evidence is automated checks and pictures from the running game.

## Round two: bodies and busy days (23 Dec 2026)

**Bodies.** Every build has modelled muscles, knuckles, tendons and nails; the same table raises the mesh and places the painted light. Animal peoples wear their own coats where clothes leave room: fur (lynx, wolf, bear, highland), short fur (otter, deer), wool (ram), feathers (Strixis, not wings), back spines (dragonborn), fins (Estuary), stone plates (constructs), and claws where the animal has them.

**Things to do.** 28 new activities on top of the first ones, solved for all five body families: lean, look_out, stretch, drink, laugh, argue, point, clap, dance, play_music, sit_ground, doze, chop, stack, knead, stir, wash, water_plants, pick, sew, write, count, inspect, wipe, pet, feed, play_ground, skip. `wash` and `pet` have no user yet; a place can name them.

**Routines.** `VillagerRoutine` mixes activities by job, age and temper, and lets people walk to a second or third spot within 3.4 m when physics finds floor and room. About a fifth of adults (45% of the old) are quiet and mostly stay put. Neighbours take turns talking and listening; people near a musician dance or clap. The region still decides where everyone is and when.

**Measured.** At most 24,725 triangles near and 2,212 far over 170 generated people. Undead bodies reach 35,544. Not measured: frame rate on a graphics card with the new bodies.

**Checked.** 31 headless checks, including three simulated minutes for eight people beside a wall. Nobody has played it by hand yet.

**Known gaps.** The highest swing of the axe is right, its lowest stops just above the log on tall builds. A belt can show as small dots through an apron. Lamia and a purpose-made huge construct are still to come.

## Round three: Operation Genesis (23 Dec 2026)

**Arms.** Elbows no longer sink into the clothes when someone runs, sits or fights.

**Faces.** Every people has its own sliders, 14 to 40 of them, that move the real mesh. Hair, beards, horns, eyes and the skull inside follow. People use MakeHuman's CC0 targets; animals have fields drawn over their own skulls (muzzle, brow, ears, antlers, ruff, beak, fins). A slider that moves nothing by more than 3 mm is left out. Liora has 39 of her own (`LioraBody.set_shape`).

**Marks.** Freckles, moles, birthmark, three scars, three plain tattoos, years, eye paint and stubble for people; stripes, spots, an old wound and grey for animals. The approved lineages in the book add constellation freckles and mineral flecks (people) and star specks, layered scales and tinted scale edges (dragonborn). Tinted edges take the ink colour. `recipe.iris_ring` puts a second colour round the iris and `recipe.eye_right` gives odd eyes.

**Hair and clothes.** All 12 hairstyles are laid on the real shape of the skull and fitted to each of the 28 human, elf, dwarf, orc and goblin faces. Painted roots carry the hairline from the forehead past the temples and sideburns to the nape. Braids tuck under a shawl or scarf. On the animal peoples the neck goes inside a collar, scarf or shawl, and the fur or feathers that grow above it fall over the cloth. Shirts, breeches, boots, shawls and scarves were recut. Long-eared people have an ear shape from blade to leaf.

**Undead.** Each person has a skull drawn into their own face, and it follows the sliders. In pictures it stays out of sight on a living face; measured, 4 to 79 of its roughly 3,300 points per head still lie outside the nearest skin, probably inside the mouth.

**Animal faces.** Eyes sit in an almond opening with a dark edge, tilted as each animal's is; the upper lid shows a little when open and meets the lower edge in a blink. The mouth is one line cut along the skin, noses are dark whatever the coat, and cheeks and crowns carry layers of short locks laid along the skin. Wolf and lynx heads are newly modelled after the approved pictures. Tufts on a lynx's ears follow the ears.

**Standing still.** People shift their weight, breathe, blink and glance around. Animals turn and flick each ear on its own and lay them back at a run. Strixis cock their heads.

**Not there yet.** Lamia. Iridescent scales. Scale patterns and star specks are on the head only. Expressions other than blinking and talking. Frame rate on a graphics card has not been measured.

## Round four: The Living Frontier (23 Dec 2026)

The full account, with pictures and measurements, is in [the character report](living-frontier-characters.md).

- **Levels.** A person now has four: within 7 m of the camera the finest pieces that fit in 40,000 triangles (`Villager.CLOSE_BUDGET`), then the near body, the same body at ten poses a second, and the far one.
- **Constructs** wear stone, not clothes: `stone_core`, `stone_body` and `stone_moss`, whatever their work.
- **Feet** stay where they are put down (`foot_plant.gd`), and the player's body breathes, leans and leads a turn with the head (`poise.gd`).
