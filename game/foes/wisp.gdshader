// The halo of a wandering light: a soft ball of drifting threads round a core.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

instance uniform vec4 colour : source_color = vec4(1.0, 0.82, 0.45, 1.0);
instance uniform float swell = 0.0;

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
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2. - 1.;
	float r = length(p);
	float a = atan(p.y, p.x);
	float threads = field(vec2(a * 2.2 + TIME * .5, r * 5. - TIME * 1.6)) * field(vec2(a * 3.1 - TIME * .7, r * 9. - TIME * 2.3));
	float core = smoothstep(.20, .02, r);
	float halo = pow(max(0., 1. - r), 2.6) * (.35 + 1.5 * threads) * (1. + swell);
	float ring = smoothstep(.10, .0, abs(r - .30 - .55 * swell)) * swell * .7;
	ALBEDO = mix(colour.rgb, vec3(1.), core * .75) * (core * 2.2 + halo + ring);
	ALPHA = 1.;
}
