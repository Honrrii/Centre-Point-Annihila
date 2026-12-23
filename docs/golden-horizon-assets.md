# Greater Bellhaven: assets and licences

Everything added for Greater Bellhaven was made for this project by scripts in this repository. No paid service, credit, subscription, asset pack, sample library or generated image was used.

| Asset (under `game/`) | Contents | Size | Made by | Licence |
| --- | --- | --- | --- | --- |
| `assets/bellhaven/region/kit/` | 129 pieces, 537,806 triangles close up, with distant versions and 28 furnished insides | 16 MB | `pipeline/blender/region/*.py` | Original to this project |
| `assets/bellhaven/region/creatures.glb` | sheep, goat, cow, pony, hen, duck, rabbit, gull, songbird, butterfly | 0.2 MB | `pipeline/blender/region/creatures.py` | Original |
| `assets/bellhaven/region/audio/` | rain, fountain, waterfall, crowd murmur, workshop, sheep, cattle, hens, great bell | 0.6 MB | `pipeline/audio/make_region_sounds.py`, synthesised | Original |
| `assets/bellhaven/env004/surfaces_*` | 24 painted surfaces (16 before, 8 added) | see folder | `pipeline/textures/paint_surfaces.py` | Original |
| `world/bellhaven/region/baked/` | land heights, colours, plant and building places, 120 schedules, benchmark walks | 11 MB | `pipeline/region/*.py`, `tools/bake_region.gd` | Computed from the scripts |
| `assets/characters/people/` | the people kit | see its README | `pipeline/blender/characters/kit/` | See that kit's README and `player-character-liora.md` for its CC0 base |

**References.** Honri's concept paintings, reference sheets and codex guided shape and colour. None is copied into the game. The Mushroom Folk reference carries another artist's watermark, so it was used as inspiration only and the design is our own.

**Tools.** Godot 4.8, Python with numpy, scipy, numba, scikit-image, Pillow and bpy, and ffmpeg. They build the assets and aren't shipped with them.

**Older assets.** Nothing was deleted. Graybox pieces the region replaces are hidden at run time, and `-- --no-region` starts the village as it was.
