// Things that float past the First Horizon: one soft card, many shapes.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

/** 0 mote, 1 leaf or petal, 2 snowflake, 3 bubble, 4 glow, 5 puff of mist */
uniform int shape = 0;
uniform float clock = 0.;
uniform float shown = 1.;
varying float seed;
varying vec4 tint;
varying float near_fade;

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
	seed = fract(float(INSTANCE_ID) * .6180339);
	tint = COLOR;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 at = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.)).xyz;
	vec2 card = VERTEX.xy;
	if (shape == 1) {
		// Tumbling: turned in the view and foreshortened as it rolls.
		float turn = clock * (1.2 + seed * 1.6) + seed * 40.;
		card.x *= .25 + .75 * abs(cos(turn * 1.3));
		card = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * card;
	}
	at.xy += card * size;
	near_fade = smoothstep(.7, 1.7, -at.z);
	POSITION = PROJECTION_MATRIX * vec4(at, 1.);
}

void fragment() {
	vec2 p = UV * 2. - 1.;
	float r = length(p), a;
	vec3 c = tint.rgb;
	if (shape == 1) {
		float leaf = abs(p.x) - .62 * (1. - p.y * p.y) * (.7 + .3 * p.y);
		a = 1. - smoothstep(-.08, .04, leaf);
		c *= .72 + .4 * smoothstep(.1, .0, abs(p.x)) + .25 * p.y * (seed - .3);
	} else if (shape == 3) {
		a = smoothstep(1., .9, r) * (smoothstep(.55, .95, r) * .7 + .08) + smoothstep(.22, .1, length(p + vec2(.35, .4)));
	} else if (shape == 4) {
		float beat = .35 + .65 * smoothstep(-.3, .8, sin(clock * (.7 + seed) + seed * 60.));
		a = (exp(-r * r * 26.) + exp(-r * r * 5.) * .28) * beat * smoothstep(1., .7, r);
		c = mix(c, c * 1.6 + .2, exp(-r * r * 30.));
	} else if (shape == 5) {
		float cloud = field(p * 1.7 + seed * 50. + clock * .05) * .6 + field(p * 4. + seed * 20. - clock * .07) * .4;
		a = smoothstep(1., .15, r) * smoothstep(.25, .8, cloud);
	} else {
		a = exp(-r * r * (shape == 2 ? 4. : 7.)) * smoothstep(1., .8, r);
	}
	ALBEDO = c;
	ALPHA = clamp(a * tint.a * near_fade * shown, 0., 1.);
}
