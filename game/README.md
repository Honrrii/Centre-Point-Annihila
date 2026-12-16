# Annihila v0.1 · First Steps

Open Godot 4.6.1 Standard, import this folder's **project.godot**, wait for the audio import and press **F5**. The grove is built at runtime, so the editor viewport starts empty. No plugins or .NET required. The campaign atlas in the repository root still runs independently.

Gather the three golden lights with **E**. From the start, two are on opposite sides of the clearing before the bridge. The third is on the far bank. Follow the trail to the blue shrine and use **E** again. The water drains health. Lights survive a respawn, but closing the game resets this short trial.

| Input | Action |
|---|---|
| WASD and mouse | Walk and look |
| Shift, Space, Q | Sprint, jump, dodge |
| E | Gather or activate |
| R | Return to the starting point |
| Escape, left click | Release or recapture the mouse |

## Experimental LAN exploration

Use matching builds on a trusted local network only. One player presses **F2**. Up to three friends press **F3**, type the host's local IPv4 address and press Enter. On Windows the host can find the active Wi-Fi or Ethernet IPv4 address with `ipconfig`. The host uses UDP 24681. Use **F4** to disconnect. On some keyboards use Fn with the function keys.

Other travelers have blue capes and start in the same spot, so walk apart to see each other. Movement and dodge poses are shared. Objectives, damage and respawning are independent. No matchmaking, persistence or combat in this prototype. Do not expose this unauthenticated test to the public internet.

## Development

Run these commands from this directory with Godot available on PATH.

```
godot --headless --editor --import
godot --headless --script check.gd
```

For a two-process check, launch the second command with `-- host` in one terminal and `-- guest` in another within four seconds. Each prints a PASS when it sees the other player's position.

The deterministic grove is generated in forest.gd, the character in traveler.gd, and the camera, movement and quest in grove.gd. Edit party.gd for LAN behavior. The original ambient loop combines synthesized plucked notes, wind and birdsong.
