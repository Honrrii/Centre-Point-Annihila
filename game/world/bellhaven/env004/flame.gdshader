// The cottage hearth: painted tongues of flame on upright cards that turn to the
// camera. Flat colour steps with a hot core, like the fires in the reference art.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled;

uniform float phase = 0.0;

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
	vec3 to_eye = INV_VIEW_MATRIX[2].xyz;
	vec3 side = normalize(vec3(to_eye.z, 0., -to_eye.x));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side * length(MODEL_MATRIX[0].xyz), 0.), MODEL_MATRIX[1], vec4(normalize(vec3(to_eye.x, 0., to_eye.z)), 0.), MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = vec2(UV.x - .5, 1. - UV.y);
	float t = TIME * 1.5 + phase;
	p.x += (field(vec2(p.y * 3. - t * 1.6, phase)) - .5) * .34 * p.y;
	float licks = field(vec2(p.x * 7. + phase, p.y * 2.6 - t * 2.)) * .6 + field(vec2(p.x * 15., p.y * 5. - t * 3.4)) * .4;
	float body = (1. - pow(abs(p.x) * 2.25, 1.7)) * smoothstep(0., .09, p.y) - p.y * 1.02 + (licks - .5) * (.45 + p.y * .8);
	vec3 colour = vec3(.75, .10, .015) * smoothstep(.06, .10, body);
	colour = mix(colour, vec3(1.5, .38, .05), smoothstep(.2, .25, body));
	colour = mix(colour, vec3(2.1, .95, .22), smoothstep(.38, .44, body));
	colour = mix(colour, vec3(2.5, 1.85, .8), smoothstep(.6, .68, body));
	ALBEDO = colour;
	ALPHA = 1.;
}
