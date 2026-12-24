# People kit: how it is made

```
python pack.py OUT                                                        # about 12 minutes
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
| `bodies.py` | 30 body builds in six skeleton families |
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
- `coats.py`: fur, wool, feathers, spines, fins and claws, and the painted pelt.
- `clips_life.py`: the everyday activities. Clips are cached by the contents of `clips.py` and `clips_life.py`, so do not edit them during a build.

## Added in round three

- `shapes.py`: what each face slider moves, as sparse offsets per people. Add a slider there; one that moves less than `SEEN` is dropped.
- `marks.py`: masks for freckles, scars, ink, years and lineage marks. Three to a layer; the sheet has room for 128 layers and 73 are used.
- `beasts._tuck` and `beasts._over`: a second neck and ruff for each animal head, for wear under a collar and under a scarf or shawl, shaped to the bodies in `WEARERS`. A new animal people needs a line there. In the game `villager.gd` `_parts()` picks them.
- `bones.fit_people`: the human skull drawn into each face, under its skin.

## Added for The Living Frontier

- `skins.py`: the people's faces painted once more at twice the size, with pores, veins and brushwork, for the ramp in `people.gdshaderinc`.
- `lashes.py`: upper and lower lashes, laid on the lid edge of each face.
- `hairs.py`: `lock` can lay a bundle of strands instead of one tube. `fine(fn)` draws any style again that way, on points of its own, for the finest level.
- `pelts.py`: the coat of each animal head. `COATS` holds the length, width and lift of its tufts; `paint` lays them down like shingles from the nose back, and `blades` stands a second, real layer over the paint.
- `folds.py`: where cloth creases, from the build's own joints. It moves the points and hands the same height to `cloth.py` as light, so paint and shape agree. `CLOTH` holds how much each garment gives.
- `stone.py`: the bodies of constructs, one block at a time. A block is a line in `blocks()`: its bone, where it lies, and its size.

`add_piece(fine=...)` gives a piece a third level. Only the player's own body and the
creator ask for it (`Villager.fine`); a resident keeps the two it always had.

## Added for The Unfolding World

- `folk.py`: pangolin folk and frog folk. Their heads, the hood, limbs and tail of horn scales (`leaf`, `mane`, `shingles`, `along_tail`), finger pads, long webbed feet, wet skin. The layer "folk" holds one scale, one pad and the foot.
- A head with tail style "shingles" writes `tail_pieces`, `tail_line` and `tail_thick`; the game then gives it a `HeavyTail`.
- The `serpent` family: the Lamia's builds in `bodies.py` carry `serpent` data (joints, girth, root) that `game/character/serpent.gd` moves.
- `fox.py`: fox folk. The head, black stockings, and `brush`, a tail in two pieces so that its tip has a colour of its own.
- `wings.py`: a pair of wings on 2 × 23 bones of their own, folded and open, written with the builds in `WHO`; also the ear and forearm feathers and the two paint layers "plume" and "hair_flame". `game/character/wings.gd` moves them.
- `hairs.py`: a style named `<style>_hatted` is worn instead of `<style>` under any hat, as `_tucked` is under a scarf.
- The satchel strap starts outside the neck of each build and is spaced evenly along its length.
