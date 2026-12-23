// The next landscape, drawn over the present one while it arrives: its sky first,
// then far land, then near, behind a passing breath of mist. See horizon.gdshaderinc.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled, depth_draw_never;
#include "horizon.gdshaderinc"

uniform float arrival : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	ALBEDO = view_picture();
	vec3 d = normalize(ray);
	float low = clamp(.5 - d.y / max(length(d.xz), .05), 0., 1.);
	float cloudy = billow(d.xy * 3.5 + vec2(clock * .02, 0.));
	float turn = low * .55 + cloudy * .45;
	ALPHA = smoothstep(turn - .3, turn + .3, arrival * 1.6 - .3);
}
