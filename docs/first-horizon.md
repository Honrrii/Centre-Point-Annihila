# The First Horizon

The cliff where a new character is made, and the lands seen from it. The cliff, its plants and the character are real 3D. The lands are Honri's 22 approved panoramas, set moving. The scene is `game/world/first_horizon/first_horizon.tscn`; the title and the character creator both use it.

## Add a land

1. Make a folder in `game/world/first_horizon/landscapes/`. Its name is the land's id: lower case, no spaces, and never changed later, because a player's last choice is remembered by it.
2. Put the panorama in it as `picture.webp` (or `.png`, `.jpg`).
3. Copy a `landscape.tres` from another land into it, open it in Godot and set the title, light, air and sound in the Inspector. Every setting has a note when you hover over it. `specials` names what grows on the cliff for this land only (`crystals`, `coral`, `mushrooms`, `bell_lily`, `horn_fern`), and `facing_degrees` turns the panorama so its best part stands beside the character.

That is all the game needs. The land appears in the list by itself, whole and still, under its own light, with its own particles and sound.

To make the picture itself move, add an entry to `pipeline/horizon/landscapes.json` and run the builder:

```
python3 pipeline/horizon/build.py FOLDER_WITH_PICTURES my_land --models FOLDER_WITH_NETWORKS
```

The entry says, in the picture's own pixels, where things are: `falls` as lines from top to bottom with a width, `water`, `clouds` and `leaves` as outlines, `smoke` as rising lines, the `sun`, and the `horizon`. Copy the entry most like yours. The builder finds the sky and the depth of the land by itself, writes the maps beside the picture, and reads a first light and mist colour off the painting. It never overwrites a `landscape.tres` that exists.

**Good panoramas:** 21:9, at least 3840 pixels wide, no text or frame, the horizon between a fifth and two fifths of the way down, the most important thing not in the outer eighth on either side, and nothing important in the middle of the bottom fifth, where the cliff stands.

### Separate painted layers

A land can also have layers with real transparency: a cloud bank, a flock, a tower that passes in front. Add `HorizonLayer` entries to `layers` in its `landscape.tres`: the texture, where it lies in the panorama, how near it is, and whether it drifts or bobs. No code changes.

### A real place instead of a picture

Set `region` to a scene. It is shown with its origin where the character stands. Leave the picture in to keep it as the far distance, or take it out.

## How a painting moves

The original pixels move; nothing is painted over them.

| What | How |
| --- | --- |
| Clouds | The sky drifts, higher clouds faster. Stars, the moon and named still points stay put. |
| Waterfalls, smoke, seas of cloud | The painting's own pixels are carried along, in two copies that fade into each other. |
| Water, leaves | Small ripples and trembling where the maps say so, in gusts. |
| Fires, windows, crystals | Flicker or a slow pulse. |
| Depth | Near land slides over far land as the camera moves, using a depth map of each painting. |
| Mist | Three banks at three distances, plus real banks of mist below the cliff's edge. |

With movement stopped and mist at 0, what reaches the screen is the painting. The game's tone curve would dull it, so `untone.png` holds that curve backwards. **If the tone curve of Bellhaven or this scene ever changes** (tone mapping mode, exposure, contrast or saturation), run `game/tools/measure_tone.gd` and `pipeline/horizon/untone.py` again; the `horizon` test fails until you do.

## Use the scene from code

```gdscript
var horizon: FirstHorizon = preload("res://world/first_horizon/first_horizon.tscn").instantiate()
add_child(horizon)
horizon.stand.add_child(body)         # the body faces the camera
horizon.view_camera = camera
camera.global_transform = horizon.clamp_view(from, looking_at, camera.fov)
horizon.show_landscape("golden_plains")
```

| Call | Does |
| --- | --- |
| `landscapes()`, `current_id`, `show_landscape(id, seconds)`, `next()`, `previous()` | Choose the land. Clicking faster than lands arrive is safe. |
| `auto_cycle`, `auto_seconds` | The slow tour. Off unless turned on. |
| `clamp_view(at, target, fov)`, `max_yaw(fov)` | Keep the view on the cliff and off the picture's edges. Turn the character, not the camera, for a full turn. |
| `set_focus(distance, blur)` | Softens the land behind a portrait. |
| `neutral_light` | 0 the land's light, 1 even white light on grey, for judging colours. |
| `reduced_motion` | Stops sliding and swaying, slows and thins the air. |
| `ambience_volume`, `set_quality(level)` | Loudness 0 to 1; the same four levels as Bellhaven. |
| `ground_height(x, z)` | For feet. Level to a centimetre within a metre of the stand. |

Signals: `landscape_chosen(id)` the moment a land is asked for, `landscape_changed(id)` when a land starts to arrive, `transition_finished(id)` when it is there. The land never touches the character.

## Rebuild the rest

```
python3 pipeline/horizon/cliff.py                 # stone, ground heights, where plants grow
python3 pipeline/audio/make_horizon_sounds.py     # six loops; the others are Bellhaven's
```

The panoramas themselves are not in the repository in their original form, only the enlarged copies the game uses; the originals are in the project's `Backgrounds` folder. Tools used to prepare them and not shipped: Real-ESRGAN (BSD-3) for enlarging, Depth Anything (Apache-2.0) for depth. `pipeline/horizon/onnx_from_pth.py` converts the first.

## Images

Nothing is missing and nothing is blocking: all 22 lands run from the approved panoramas alone. All of them needed the same preparation, and none had to fall back to a flat picture.

What would make them better, most useful first:

1. **The same 22 pictures at a larger size.** The supplied files are 1493 x 640. The scene shows them at 3640 wide, so fine detail is enlarged by software. The same paintings exported or upscaled at 3840 x 1646 or more, not newly generated, would be sharper behind a portrait. Rebuild with `build.py` and everything else stays as it is.
2. **Optional, Greater Bellhaven only, as a trial of separate layers:** transparent PNGs at the size and position of the panorama, 3840 wide: (a) the bell tower and the bridge below it, alone; (b) the lake, hills and sky with the tower and bridge removed and painted in behind. This would let the tower slide further against the hills than one picture allows. Judge the scene as it is first.

## Checks

```
godot --headless --fixed-fps 60 --script tests/run.gd -- horizon
godot --fixed-fps 30 --script tests/run.gd -- horizon_pictures OUT_FOLDER all full,face
```

The first runs in `game/tools/ci.sh`. The second needs a graphics card or a software renderer. Views `land` and `still` show the painting alone, moving and stopped, for comparing it with the original.

**Not measured yet:** frame rate and memory on the RX 6800M. The scene has been rendered only by a software renderer, which says nothing about speed on a graphics card. By design it is light: one screen of painting, 60,000 triangles of cliff, the plants, two shadowed lights, and two lands in memory only while one replaces the other.
