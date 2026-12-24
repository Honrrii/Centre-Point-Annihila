// What comes up: a tongue of fire. The mesh is an open cone standing on its spot.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec3 colour : source_color = vec3(1., .36, .08);

varying flat float since;
varying flat float seed;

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

void vertex() {
	since = INSTANCE_CUSTOM.y;
	seed = INSTANCE_CUSTOM.z;
	float up = smoothstep(0., .12, since) * (1. - .35 * since);
	VERTEX.y *= up;
	VERTEX.xz *= .75 + .5 * since + .18 * sin(UV.y * 9. + seed * 20. + TIME * 9.);
}

void fragment() {
	float life = 1. - smoothstep(.25, .85, since);
	float tongue = field(vec2(UV.x * 9. + seed * 7., UV.y * 2.2 + TIME * 3.4)) * .65 + field(vec2(UV.x * 21., UV.y * 5. + TIME * 6.)) * .35;
	float body = smoothstep(.95 - UV.y * .85, 1.25 - UV.y * .85, tongue + life * .55);
	ALBEDO = mix(colour, vec3(1., .82, .46), body * body * UV.y) * body * life * 1.5;
	ALPHA = 1.;
}
