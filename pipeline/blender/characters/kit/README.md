# People kit: how it is made

```
python pack.py OUT                                                        # about 70 s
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
| `hairs.py` | hair and beards |
| `clips.py` | every clip, solved for each family's own joints |
| `beasts.py`, `sculpt.py` | animal heads, coats, tails, paws, hooves, talons |
| `bones.py` | skulls carved from each head, loose bones |
| `props.py` | tools, food, hats |
| `pack.py` | unwraps, paints, reduces and writes everything |

A garment is painted once and keeps its layout on every build. To add one, write
it in `garments.py`, give it a cell in `CELL` and paint in `PAINT` in `pack.py`.
