// Far birds, or fish under water: each circles its own way, all along one heading.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 color = vec4(.15, .15, .2, 1.);
uniform float clock = 0.;
uniform float shown = 1.;
uniform float swim = 0.;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float group = own.a, pace = mix(.022, .012, swim);
	float t = clock * pace * (1. + group * .23) + group * 2.4;
	// Groups wander along slow loops in front of the painting.
	vec3 centre = vec3(sin(t) * 46., 14. + group * 4. + sin(t * 2.3) * 3., -78. - group * 16. + cos(t * 1.4) * 14.);
	vec3 way = normalize(vec3(cos(t) * 46., 2.3 * cos(t * 2.3) * 3. * .4, -1.4 * sin(t * 1.4) * 14.));
	vec3 off = (own.rgb - .5) * vec3(20., 7., 14.) + vec3(sin(clock * .31 + own.r * 20.), sin(clock * .43 + own.g * 20.), 0.) * 1.4;
	vec3 side = normalize(cross(way, vec3(0., 1., 0.)));
	float rhythm = clock * mix(7. + own.b * 3., 5., swim) + own.r * 30.;
	float glide = smoothstep(.1, .5, sin(clock * .5 + own.g * 30.) + .3);
	vec3 v = VERTEX;
	vec3 body;
	if (swim > .5) {
		body = way * -v.z * 1.1 + vec3(0., 1., 0.) * v.x * .22 + side * sin(rhythm + v.z * 5.) * .1 * (v.z + .35);
	} else {
		float beat = sin(rhythm) * mix(.15, .85, glide);
		body = side * v.x * (1. - abs(beat) * .25) + way * -v.z + vec3(0., abs(v.x) * beat * .7, 0.);
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(centre + off + body * mix(.62, .5, swim) * (.7 + own.b * .5), 1.)).xyz;
}

void fragment() {
	ALBEDO = color.rgb;
	ALPHA = shown * color.a;
}
