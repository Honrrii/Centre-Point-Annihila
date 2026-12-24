# Centre Point Annihila · Godot 4.8 prototype

The Bellhaven fish market and village you can walk around in. Find the ringing catch, hum to it, and follow the brass thread to the harbor. It also carries the feasibility tests approved on 17 December 2026: performance monitoring, two body types with an undead decay slider, and region streaming plus a realm jump.

The cliff and the 22 living lands behind the character creator: see [first-horizon.md](../docs/first-horizon.md), which also says how to add a land.

Bellhaven now opens onto a whole region: see [greater-bellhaven.md](../docs/greater-bellhaven.md).

The campaign atlas in the repository root is separate and still opens on its own. The upright player body is Liora, built from Honri's headshots: see [player-character-liora.md](../docs/player-character-liora.md). Other characters and dialogue are placeholders. The village, land, water, light and sound are ENV-004: see [env-004-bellhaven-environment.md](../docs/env-004-bellhaven-environment.md).

## Launch on Windows

1. Download **Godot 4.8 Standard** for Windows from godotengine.org (not the .NET build). Unzip it anywhere; there is no installer.
2. Extract the playtest archive into a new folder.
3. Run `Godot_v4.8-stable_win64.exe`. In the Project Manager choose **Import**, select `game\project.godot`, then **Import & Edit**. The first import takes a minute.
4. Press **F5** to play. The title opens in a 1600×900 window: **New game** makes a character, **Continue** goes back to one. See [character-creator.md](../docs/character-creator.md). **F11** switches to fullscreen.

### Use the RX 6800M, not the integrated GPU

Press **F1** in the game. The adapter line should say **AMD Radeon RX 6800M**. If it says AMD Radeon(TM) Graphics, the overlay adds a warning, and the numbers are from the integrated GPU. To fix it:

- Windows Settings → System → Display → Graphics → add `Godot_v4.8-stable_win64.exe` → **High performance**.
- In Armoury Crate, make sure the GPU mode isn't Eco (which turns the discrete GPU off).
- Keep the laptop plugged in while measuring.

## Controls

| Input | Action |
| --- | --- |
| WASD or arrows, mouse | Move, look |
| Shift | Sprint |
| Space | Jump |
| E | Interact, or advance dialogue |
| Mouse wheel | Camera distance |
| C | Character panel: body type and decay |
| R | Reset the market (the catch can be found again) |
| F | Raise or lower your weapon (see Fighting below) |
| K | Skills: spend the points that levels give |
| Esc | Pause menu (resume, reset, save, go to the training yard, quit) |
| F1 | Performance overlay |
| F2, F3 | Step through times of day, return to the clock |
| F5 | Graphics quality: Low, Medium, High, Ultra |
| F12 | Advance village schedule |
| F7 | Route benchmark along the ENV-003 route (about 11 minutes, hands off) |
| Shift+F7 | Route benchmark along North Road |
| Ctrl+F7 | The six Greater Bellhaven routes (about 12 minutes, hands off) |
| T | Change the weather |
| F8 | Open the performance log folder |
| F9 | 30-second benchmark |
| F10 | Realm-jump test, and back |
| F11 | Fullscreen |

### Fighting

Press **F** to raise your hands. Full description: [martial-combat.md](../docs/martial-combat.md).

| Input | Gamepad | Action |
| --- | --- | --- |
| F | Right stick click | Raise or lower the weapon |
| Left mouse | RB | Light blow; three in a row make a combination |
| Q | RT | Heavy blow |
| Right mouse, held | LB | Guard. Raised just before a blow lands it turns the blow aside |
| Ctrl with a direction | B | Dodge |
| 1 2 3 4 5 | D-pad left, right | Bare hands, then the four places on the belt |
| I | | The pack: weapons, belt, goods |
| B beside a keeper at work | | Trade: buy, sell, mend |
| E | X | Open a chest, pick up what a foe dropped |
| Tab | LT | Slow time, on and off |
| Shift | Left stick click | Run with the weapon in hand |

A gamepad works too: left stick moves, right stick looks, A jumps, X interacts, Y opens the character panel, Start pauses.

## What to try

1. Walk up the lane from the supper table to the saffron fish stall. The view follows ENV-003: character left of centre, stall and bell ahead, water on the right.
2. Face the bright catch on the counter and press **E** to hum. It answers with a bell note and a brass thread runs from the stall to the end of the pier.
3. Talk to Mina by the crates and Jo in the plaza (**E**). Their lines change after the thread appears.
4. Walk the pier to where the thread enters the water. Press **R** to reset and do it again.
5. Press **C** and switch to the quadruped, then drag the decay slider from living to skeletal. Speed, jump and reach stay the same.
6. Press **F10** to jump to the plain test space and back. The market keeps its state.
7. At 12:00 on the in-game clock (top left) the bell rings thirteen times.
8. North of the plaza, go between the two houses and up the steps onto the stone crossing. North Road follows the brook into the west hills, climbs a knoll to a lookout over the lake, and forks east to a beach with a beached skiff and a net drying rack. See [world-development.md](../docs/world-development.md).

## Measuring performance

- **F1 overlay:** FPS, frame time (average, 1% worst, max), GPU time, render CPU time, VRAM, engine RAM, free system RAM, draw calls, the GPU in use, renderer and resolution, and the last load time.
- **Session log:** a CSV row every second while the game runs, plus every load time, in `%APPDATA%\Godot\app_userdata\Centre Point Annihila - Prototype\perf\`. **F8** opens that folder.
- **Benchmark (F9):** walks the same route through the market for 30 seconds, fullscreen, V-Sync off, with the 3D view rendered at exactly 1920×1080 whatever your screen. It writes `benchmark_<date>.txt` with frame times, GPU time, RAM and VRAM peaks, load times, and PASS or MISS against 60 FPS (1% worst frame under 16.67 ms). Hands off the keyboard while it runs.
- **Benchmark from the command line,** which avoids the editor using the GPU at the same time:

  ```
  Godot_v4.8-stable_win64.exe --path "C:\path\to\Centre-Point-Annihila\game" -- --benchmark
  ```

  It starts the market, waits 3 seconds, runs the benchmark, writes the report and quits.
- **Load times** recorded automatically: engine start to first frame, launch to market ready, each harbor stream-in, and each realm jump and return.

Numbers from the cloud container used to build this (software rendering, no GPU) say nothing about the RX 6800M. Only a run on the laptop counts.

## Feasibility tests

- **Body types and undead decay (C):** two bodies, Liora and a placeholder quadruped, share one travel pack on a back socket and one decay shader (living → gaunt → partly bone → skeletal). The collision capsule and camera height adapt; speed, jump and reach don't. Real rigged characters from Petra replace the primitives later; [asset-specs.md](../docs/asset-specs.md) says what they need.
- **Region streaming:** the harbor shallows east of the pier (boats, buoys, sandbars) are a separate scene that loads on a background thread when you come within 75 m and unloads past 95 m. Each load is logged with how long adding it blocked the main thread.
- **Realm jump (F10):** loads a deliberately heavy test space (about 1,100 pillars with collision and 240 imported crates) on a background thread behind a fade, then swaps it in. The market stays in memory, so the return has no loading. This test space isn't story content.

## Project layout

| Folder | What lives there |
| --- | --- |
| `core/` | Game state and clock (`Game`), realm jumps (`Realms`), the `Level` base, synthesized sounds |
| `player/` | Character controller, third-person camera with collision, interaction sensor |
| `interaction/` | `Interactable` areas (prompt, cooldown, enabled) |
| `character/` | Player bodies (Liora, placeholder quadruped), the painted figure shader and the decay shader |
| `npc/` | NPC body, facing, patrol and dialogue data (`dialogues/*.tres`) |
| `world/` | The market, its streamed harbor cell, the realm test space, region streamer, brass thread and water shaders |
| `ui/` | HUD, dialogue, pause menu, character panel |
| `combat/` | Moves and their numbers, the fighting rules, weapons, the training yard and its partners |
| `items/` | Every weapon and good, loot tables, chests, what the traveler owns (`Belongings`) |
| `trade/` | Keepers' shops, the pack and the trading screens |
| `progress/` | Experience, levels, skill points and the skills panel (`Progress`) |
| `debug/` | Performance overlay, logs and benchmark (`Perf`) |
| `assets/` | Imported art. `pipeline_test/` holds the Blender import test crate |
| `tools/` | Scripts that generate the graybox scenes and the input map |
| `tests/` | Headless tests and the screenshot script |
| `legacy/first_steps/` | The earlier Godot 4.6 grove prototype, kept as it was |

## Development

Run from this folder with Godot 4.8 on your PATH (on Windows, the console build `Godot_v4.8-stable_win64_console.exe` shows the output).

```
godot --headless --editor --import
godot --headless --script tests/run.gd -- market       # movement, camera, clue cycle, NPCs, bounds
godot --headless --script tests/run.gd -- characters   # body types, decay slider
godot --headless --script tests/run.gd -- regions      # streaming, realm jump and return
godot --headless --script tests/run.gd -- outskirts    # North Road: seam, brook, road, walks, bounds
godot --headless --script tests/run.gd -- interaction  # cooldown on game time (hitch, pause, slow motion)
godot --headless --script tests/run.gd -- progress     # experience, levels, skill points, the saved record
godot --headless --fixed-fps 60 --script tests/run.gd -- combat [rules|keys|bouts]  # fighting
godot --headless --script tests/run.gd -- leaks        # object count flat over repeated realm jumps and streams
godot --headless --script tests/run.gd -- scenes       # every import present, every scene loads and runs
godot --headless --script tests/import_check.gd        # Blender crate import
godot --headless --script legacy/first_steps/check.gd  # old grove prototype
```

Each prints `PASS` and exits 0, or lists what failed and exits 1.

`tools/ci.sh` runs all of them the way GitHub Actions does (fresh import, every test, the market again at `--fixed-fps 60`, the asset report) and fails on any script error or ObjectDB leak: `GODOT=/path/to/godot tools/ci.sh` (Git Bash on Windows). See [ci-and-integration.md](../docs/ci-and-integration.md).

`tests/test_drawcalls.gd` breaks draw calls down by pass and by North Road part at fixed views, with the optimization options as variants. It needs a renderer: `godot --fixed-fps 60 --script tests/run.gd -- drawcalls <out_dir> [stall|env003|north_road|all] [variants]`. The occlusion variants also need `rendering/occlusion_culling/use_occlusion_culling` on at startup.

The graybox scenes are generated by `tools/build_market_graybox.gd` (`godot --headless --script tools/build_market_graybox.gd`). It overwrites `market.tscn`, the harbor cell and the realm test space, so once anyone edits those by hand in the editor, stop rerunning it. `tools/setup_input_map.gd` rewrites the Input Map in `project.godot`.

`tests/test_capture.gd` saves reference screenshots (it needs a window, not `--headless`): `godot --script tests/run.gd -- capture <folder>`.

## The old grove prototype

The Godot 4.6.1 “First Steps” grove now lives in `legacy/first_steps/`. Open `grove.tscn` in the editor and press **F6** to play it. Its LAN test and controls are as before.
