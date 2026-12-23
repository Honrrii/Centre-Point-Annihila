// The landscape now in view. See horizon.gdshaderinc.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled;
#include "horizon.gdshaderinc"

void fragment() {
	ALBEDO = view_picture();
}
