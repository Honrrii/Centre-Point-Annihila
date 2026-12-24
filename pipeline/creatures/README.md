# Creatures, built in code

Bodies, bones, clips and colours of the constructs, the animals and the beasts, for Bellhaven and the lands across the sea (`far_beasts.py`, `shore_and_grove.py`). Nothing here is downloaded or bought.

    python build_constructs.py [name ...]   # writes game/assets/constructs/
    python build_wildlife.py [name ...]     # writes game/assets/wildlife/ and facts/
    python check_poses.py NAME ...                # how far constructs sink into the ground in each clip

Needs `bpy`, `numpy`, `numba`, `scikit-image` and `scipy`. Import the game afterwards. Models face +Z, are in metres, and stand on y = 0.

| File | Holds |
| --- | --- |
| `solid.py`, `flesh.py` | Shapes, smooth blends, painting, fur, fronds and feathers |
| `rig.py`, `giants.py`, `quad.py` | Bones, legs that reach for the ground, gaits and shared clips |
| `glb.py` | Writes the file: position at rest in UV and UV2.x, surface kind and glow in UV2.y, softness in alpha |
| `preview.gd` | Pictures of clips from the command line |
| the rest | One file per construct, or one per family of animals |

The shaders are `game/wildlife/wildlife.gdshader`, `game/wildlife/swarm.gdshader` and `game/constructs/construct.gdshader`. If attack timing changes, change the row in `game/foes/creature_foes.gd` or `far_foes.gd` too. The game side and the designs are in [docs/living-frontier-creatures.md](../../docs/living-frontier-creatures.md) and [docs/unfolding-world-creatures.md](../../docs/unfolding-world-creatures.md).
