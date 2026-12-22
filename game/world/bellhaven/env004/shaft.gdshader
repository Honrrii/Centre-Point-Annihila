// A slice of window light in dusty air. cottage.gd stacks a few per window.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 light = vec3(1.);

void fragment() {
	float along = pow(max(1. - UV.x, 0.), 1.5) * smoothstep(0., .05, UV.x);
	float edge = smoothstep(0., .2, UV.y) * smoothstep(1., .8, UV.y);
	float drift = .75 + .25 * sin(UV.y * 9. + UV.x * 3. + TIME * .18);
	float near = smoothstep(.5, 2.2, -VERTEX.z);  // never fogs the lens
	ALBEDO = light * along * edge * drift * near;
	ALPHA = 1.;
}
