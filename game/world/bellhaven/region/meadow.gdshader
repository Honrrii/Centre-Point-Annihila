// Grass, flowers, ferns and standing crops of Greater Bellhaven. The plants are
// placed once per tile and reused everywhere: each finds the ground's height and
// decides from the ground cover whether it would grow there at all.
shader_type spatial;
render_mode cull_disabled, diffuse_burley;

#define MEADOW
#include "../env004/foliage.gdshaderinc"
