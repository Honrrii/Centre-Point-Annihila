// The marks on the ground before something comes up through it, or down on it.
// INSTANCE_CUSTOM: x how near it is (0 to 1), y how long since it came (seconds).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec3 colour : source_color = vec3(1., .36, .08);

varying flat float near;
varying flat float since;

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
	near = INSTANCE_CUSTOM.x;
	since = INSTANCE_CUSTOM.y;
}

void fragment() {
	vec2 p = UV * 2. - 1.;
	float r = length(p);
	float crack = abs(field(p * 3.5 + near) - .5) * 2.;
	float rim = smoothstep(.10, .0, abs(r - .93));
	// The mark fills from the middle: when the filling meets the rim, it comes.
	float fill = smoothstep(near * .95 + .02, near * .95 - .10, r);
	float lines = smoothstep(.20, .02, crack) * fill;
	float before = rim * (.35 + .65 * near) + fill * .16 + lines * 1.3;
	float after = (lines * 1.6 + fill * .5) * exp(-since * 2.4);
	ALBEDO = colour * (since > 0. ? after : before * smoothstep(0., .12, near)) * step(r, 1.);
	ALPHA = 1.;
}
