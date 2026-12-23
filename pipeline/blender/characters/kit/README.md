# People kit: how it is made

```
python pack.py OUT                                                        # about 5 minutes
godot --headless --script tools/import_people_kit.gd -- OUT               # from game/
godot --headless --editor --import
```

Needs Python with `bpy` 5.x, numpy, scipy, numba, opencv and pillow, and
`LIORA_ANNY` pointing at the unpacked `anny==0.6.2` wheel from PyPI, whose
`data/` holds the MakeHuman base mesh, targets, face units and rig (all CC0).
Run it in a scratch folder: it caches slow steps in the current directory.

| File | Makes |
| --- | --- |
| `heads.py`, `faces.py`, `face.py` | the shared head, the people's faces, their paint |
| `bodies.py` | 24 body builds in five skeleton families |
| `garments.py`, `cloth.py` | clothes cut to every build, their paint |
| `hairs.py` | hair and beards; `LINE` is the natural hairline, which the styles start from and `marks.py` paints roots along |
| `clips.py` | every clip, solved for each family's own joints |
| `beasts.py`, `sculpt.py` | animal heads, coats, tails, paws, hooves, talons |
| `mend()` in `pack.py` | after Blender lays out an animal head, gives every face paint of its own, clear of its neighbours, so no seams show |
| `bones.py` | skulls carved from each head, loose bones |
| `props.py` | tools, food, hats |
| `pack.py` | unwraps, paints, reduces and writes everything |

A garment is painted once and keeps its layout on every build. To add one, write
it in `garments.py`, give it a cell in `CELL` and paint in `PAINT` in `pack.py`.

## Added in round two

- `form.py`: the muscle table, how it raises the mesh, and the light it hands to the painter.
- `coats.py`: fur, wool, feathers, spines, fins, stone plates and claws, and the painted pelt.
- `clips_life.py`: the everyday activities. Clips are cached by the contents of `clips.py` and `clips_life.py`, so do not edit them during a build.

## Added in round three

- `shapes.py`: what each face slider moves, as sparse offsets per people. Add a slider there; one that moves less than `SEEN` is dropped.
- `marks.py`: masks for freckles, scars, ink, years and lineage marks. Three to a layer; the sheet has room for 64 layers and 60 are used.
- `beasts._tuck` and `beasts._over`: a second neck and ruff for each animal head, for wear under a collar and under a scarf or shawl, shaped to the bodies in `WEARERS`. A new animal people needs a line there. In the game `villager.gd` `_parts()` picks them.
- `bones.fit_people`: the human skull drawn into each face, under its skin.
