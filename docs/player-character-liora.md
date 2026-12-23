# Player character: Liora

The upright player body, modelled after Honri's Tripo3D headshots. She replaces the primitive capsule figure. The quadruped body is still a placeholder.

![Before and now, rendered in Godot](images/liora/before-now-head.jpg)

"Liora" is the name the project book gives to an earlier picture of this character (page 53). Honri can rename her: the name is only used for files and one class.

![Before and now, full figure](images/liora/before-now-body.jpg)

![In Bellhaven](images/people/neighbours.jpg)

## What is Honri's design and what is mine

From the headshots and segment screenshots: face, brows, eyes, hair with its plum fringe and high knot, crimson scarf, sunburst brooch, brown strap, navy sleeve with copper studs.

Designed to match, because the pictures stop at the chest: teal and gold tunic panel, coat skirt with bell trim, belt and pouches, bracers, trousers, boots, travel pack. These are proposals. Honri has final say.

## Files

| File | Contents |
| --- | --- |
| `game/assets/characters/liora/liora.glb` | 41,320 triangles in four meshes (Head, Outfit, Hair, Eyes), one material each, automatic LODs |
| `game/assets/characters/liora/travel_pack.glb` | 2,296 triangles, one material, shared by both bodies |
| `game/assets/characters/liora/*.webp` | Head and outfit 2048 px; hair, skull and pack 1024 px; eyes 512 px. VRAM compressed |
| `game/character/liora.gd` | Clips, blinking, hair and scarf that swing, undead face |
| `game/character/painted_figure.gdshaderinc` | The painted look: brushed light bands, warm edge where light turns, rim light |
| `game/character/decay_profile.gd`, `undead_bones.gd` | The six undead stages and the bones under the skin, shared with every townsperson |
| `game/character/foot_plant.gd` | Feet that follow steps and slopes, shared too |
| `game/character/avatar.gd` | Chooses the body, holds the decay slider and the pack |
| `pipeline/blender/characters/liora/` | Everything that builds her |

Skeleton: MakeHuman's game rig, plus `fringe_01-03`, `tail_01-03` (scarf end) and `socket_back` (pack). Clips: `idle`, `walk`, `run`, `sprint`, `jump_start`, `fall`, `land`, `interact`. Face shapes: `blink`, `smile`, `brow_up`, `gaunt`. Metres, feet at the origin, about 1.8 m tall with the knot.

Vertex colour: red is living tissue, green is metal, blue is baked shade. The alpha of `liora_head.webp` is the order in which skin gives way to bone.

![Clips](images/liora/moves.jpg)

## Trying her

1. Run the game as usual. Controls have not changed.
2. Press C for the character panel. It still switches bodies and moves the undead slider: six named stages from Preserved to Skeletal, with a real skull and neck under the skin.
3. Use anything that is not a person, such as the Tintinnel, and she reaches for it.

![Undead stages, Liora in the first row](images/people/undead.jpg)

Pictures without playing (needs a renderer, use `xvfb-run` on a server):

```
godot --fixed-fps 30 --script tests/run.gd -- figure <out_dir> [head|body|moves|decay|all]
godot --fixed-fps 30 --script tests/run.gd -- figure <out_dir> village [view,view] --quality=medium
```

## Rebuilding her

```
PYTHON=/path/to/python pipeline/blender/characters/liora/build.sh <refs_dir>
```

`build.sh` lists the Python packages and the four reference screenshots it needs. The screenshots are Honri's and are not in the repository. A full build takes about 80 seconds on four cores.

## Sources

- Base body, shape targets and rig: MakeHuman, CC0, as packaged in the `anny` 0.6.2 wheel on PyPI (its `mpfb2` data folder has the CC0 text). The build checks the download's SHA-256.
- Face paint: projected from Honri's own Tripo3D screenshots, then evened out so the game's light can do its work.
- Jaw outline, fringe order and scarf trim: read from Honri's segment screenshots.
- Everything else is modelled and painted in code.

No Tripo3D mesh is used: it could not be exported.

## Known limits

- Frame cost has not been measured on a real graphics card.
- One outfit, no facial animation while talking (the `smile` shape is there, nothing uses it yet).
- The coat skirt follows the legs. It is not simulated cloth, and its front flaps lift stiffly in a sprint.
- Turning on the spot, sitting, talking, working and carrying clips exist for townspeople but not for her yet.
- `liora_skull.webp` is only used as a fallback now that real bones are inside.

## Round two (23 Dec 2026)

Her face, hair and clothes are unchanged. Waist, hips, shoulders, arms and legs are modelled more firmly, her hands kept all their detail and gained knuckles, tendons and nails, and her neck shows its cords and throat. Bone names, parents and rest poses are identical to the previous file (compared node by node), so clips made elsewhere keep working. About 43,000 triangles.

## Round three (23 Dec 2026)

39 face shapes are in the file as blend shapes on Head, Hair and Eyes. `LioraBody.shape_ids()` lists them and `set_shape(id, -1..1)` moves one; 0 is Liora as she is. Pictures of each: `-- figure <out_dir> shapes`. The file grew from 2.6 to 3.5 MB. Her undead skull is still the shared one and does not follow the sliders.
