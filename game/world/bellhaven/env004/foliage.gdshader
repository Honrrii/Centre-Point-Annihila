// Leaf, frond and blade cards for ENV-004 (assets/bellhaven/env004/plant_kit.glb).
// Corners carry UV2.x exposure, UV2.y phase, COLOR tint and wind weight.
// Per-instance colour (scatter.gd) shifts whole plants; grass also takes the
// ground's own hue so it grows out of it.
shader_type spatial;
render_mode cull_disabled, diffuse_burley;

#include "foliage.gdshaderinc"
