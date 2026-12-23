// A bank of mist below the cliff's edge.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest;
uniform sampler3D untone : filter_linear, repeat_disable;
uniform vec4 color = vec4(.8, .8, .8, .5);
uniform float seed = 0.;
uniform float clock = 0.;

float hash(vec2 p) {
	vec3 h = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}
float field(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2. - 1.;
	vec2 q = UV * vec2(3.2, 1.5) + seed + vec2(clock * .025, clock * -.012);
	q += (field(q * 1.4 + clock * .02) - .5) * .8;
	float body = field(q) * .5 + field(q * 2.2 + 4.) * .3 + field(q * 4.7) * .2;
	float a = smoothstep(.3, .78, body) * smoothstep(1., .35, abs(p.x)) * smoothstep(1., .2, abs(p.y));
	float behind = PROJECTION_MATRIX[3][2] / (textureLod(depth_map, SCREEN_UV, 0.).r + PROJECTION_MATRIX[2][2]);
	a *= smoothstep(0., 1.8, max(behind, 0.) + VERTEX.z + (textureLod(depth_map, SCREEN_UV, 0.).r < 1e-5 ? 99. : 0.));
	vec3 t = texture(untone, clamp(color.rgb * mix(.9, 1.08, body), 0., 1.) * (32. / 33.) + .5 / 33.).rgb;
	ALBEDO = (exp2(t * 10.) - 1.) / 1023. * 12.;
	ALPHA = a * color.a;
}
