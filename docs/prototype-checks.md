# Godot 4.8 prototype: checks on 17 December 2026

Run by Claude in a Linux cloud container with Godot 4.8 stable (official build 6b1d9928d). The container has no GPU, so nothing here says how the prototype performs on Henry's laptop. Every frame time, VRAM figure and load time that matters still needs a run on the RX 6800M. [game/README.md](../game/README.md) says how.

## Automated checks

All pass. Each runs headless with `godot --headless --script tests/run.gd -- <name>` from `game/`.

| Test | What it covers | Result |
| --- | --- | --- |
| `market` | Walking (3.9 m in 1 s), sprint, jump and landing; character left of centre in the ENV-003 view; camera spring arm shortens against a wall and stays out of it; the clue cycle from CLAUDE.md (approach, leave range, trigger twice, reset) with the thread appearing once per cycle; Mina's and Jo's dialogue before and after the clue; lake edge and pier | PASS |
| `characters` | Biped and quadruped: capsule size, camera height, same walk distance (3.90 m) and jump height (1.01 m), same reach to the catch, shared pack socket; decay slider reaches every body material; the character panel switches body and keeps decay | PASS |
| `regions` | Harbor cell streams in within 75 m, unloads past 95 m, doesn't reload between the radii, streams back in; realm jump loads the test space, swaps cameras, the gate returns, the market keeps the player's position and the revealed thread | PASS |
| `tests/import_check.gd` | Blender crate: scale, origin, texture, convex collision | PASS |
| `legacy/first_steps/check.gd` | Old grove prototype after the move | PASS |

The benchmark was also run end to end in the container (`-- --benchmark` under a virtual display): it went fullscreen, rendered at 1920×1080, wrote its report and quit.

## Container timings (not representative)

Software rendering on 4 CPU threads. These show the measurements work, not how fast anything is.

| Measurement | Container |
| --- | --- |
| Launch to market ready (headless) | about 330 ms |
| Harbor cell: background load, main-thread add | about 8 ms, about 1 ms |
| Realm jump: background load, swap | about 90 ms, about 20 ms |
| Return from the realm (swap only) | about 20 ms |
| Benchmark frame time (software Vulkan) | about 133 ms, which is meaningless for the laptop |

## Reference screenshots

The same Forward+ renderer on a software Vulkan driver (Mesa lavapipe) at 1920×1080, scaled down. The image should look much as it does on a GPU; only the speed differs. Made with `tests/test_capture.gd`.

![Supper table view toward the market, for comparison with ENV-003](images/prototype/01_supper_table_env003_compare.jpg)

![At the fish stall, with the hum prompt and Mina beside the crates](images/prototype/03_stall_before_hum.jpg)

![The brass thread from the stall toward the pier](images/prototype/04_thread_toward_harbor.jpg)

![Quadruped body with the shared travel pack](images/prototype/06_quadruped_living.jpg)

![Biped at 60 percent decay](images/prototype/08_biped_partly_bone.jpg)

![Streamed harbor shallows seen from the pier](images/prototype/10_harbor_shallows_streamed.jpg)

![Realm-jump test space with the return gate](images/prototype/11_realm_jump_test_space.jpg)

## Needs Henry's laptop

1. Press F1 and confirm the adapter reads AMD Radeon RX 6800M.
2. Run the benchmark (F9, or `-- --benchmark` from the command line) and send the `benchmark_*.txt` report. It answers 1080p/60, VRAM and RAM.
3. Press F10 twice and send the session CSV from the same folder. It holds the realm-jump and streaming load times.
4. Walk around for a few minutes and say where it feels wrong: camera distance, speed, how readable the catch is, how visible the thread is.

## Known limits

- Bodies are primitives. Real rigs, animation clips and a painted decay mask come from Petra ([asset-specs.md](asset-specs.md)).
- The harbor cell is scenery in the water, out of walking range. It proves background loading, not walking across a seam.
- The realm test space is plain geometry. Real regions will be heavier in textures, which is where load times will grow.
- Dialogue lines for Mina and Jo are placeholders for Henry to replace.
- Sound is synthesized (hum, bell notes). No music or ambience yet.
