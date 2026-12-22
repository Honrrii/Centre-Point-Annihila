// One ground for the village, North Road and the hills beyond (ENV-004).
// ground_map (baked by tools/bake_env004.gd, 4 px per metre) says where people
// walk; slope, height and noise decide the rest. Layers blend by their painted
// height, so grass creeps between cobbles and soil fills the gaps.
shader_type spatial;

#include "ground.gdshaderinc"
