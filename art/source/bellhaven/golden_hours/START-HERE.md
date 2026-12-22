# Golden Hours v0.7 • Bellhaven

Extract to a new folder and import game/project.godot with Godot 4.8 Standard. F5 launches near noon. F2 cycles sunrise, midday, golden hour, dusk and moonlight. F3 returns lighting to the game clock. The clock continues normally during previews. F4 toggles economy lighting, reducing shadows and disabling local lamp lights, glow, SSAO and cloud movement. F6 toggles lake mist independently. On laptops with media keys, hold Fn if needed.

Look for the six street lanterns, three timber-trimmed homes and Chimecups at night. The moon cycles over eight game days. Lamp posts are decorative. Mist is a manual preview. This build is for Bellhaven only. The afterlife lighting is unchanged. The included Blender images show the previous art layers, not the new Godot sky. F9 runs a benchmark. For comparisons use the same position, window, lighting and route.

## Earlier build notes
# Bellhaven • Living Countryside v0.6

Extract into a fresh folder. Import game/project.godot in Godot 4.8 Standard. F5 starts the game. Walk forward from the supper table toward the golden bell. Look for purple Chimecups in the verge, visit the three stalls and follow the brass thread over the boardwalk. Look south from the start of the pier for the tethered skiff. E interacts, C changes body, R resets the clue, F10 changes realm and F11 toggles fullscreen. F1 shows performance, F9 runs the benchmark and F8 opens reports.

This separate art preview uses v0.5 gameplay with new vegetation, shoreline, decorative critters and a distant mountain ring. The playable lane and existing terraces retain their original ground collision. Nearby new trunks have simple colliders. Flowers, rocks, birds and skiff are scenery. The cottage remains a closed exterior and other houses and characters use placeholder geometry. Chimecup Lane is a working name. ChimecupLane.png is a Blender composition of the art layer with simplified paving and lighting. The Godot scene includes additional prototype geometry, gameplay, wind and ripples.

## Rebuild
From this folder run blender -b -P Source/grove.py for the plant library, python Source/plant.py for placement data and blender -b -P Source/lane.py for the preview. The game reads world/bellhaven/grove.json at runtime. Include *.json in the non-resource export filter when making an executable. Use the editor for this build. The market art rebuild uses blender -b -P Source/market.py. Avoid regenerating the base graybox over the art scene. Original gameplay documentation is in game/README.md.

## Working botanical names
Honey Oak shelters the supper table. River Birch has pale, dark-banded bark. Ember Maple marks the waterside turn. Chimecup flowers have a gold rim and a small hanging pollen head. These have no assigned gameplay effects.
