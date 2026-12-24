// Fish, insects and skyveils, drawn many at once (pipeline/creatures/swarm.py).
// COLOR.a says how far a corner bends; the custom data of each one in the
// MultiMesh gives (phase, how hard it beats, shade, lit).
shader_type spatial;
render_mode cull_disabled;

uniform bool swims = false;
uniform float size = .3;
/** Beats a second and how wide: degrees for wings, share of the size for tails. */
uniform float beat = 3.;
uniform float reach = 40.;
uniform float rest_angle = 6.;
uniform vec3 lantern : source_color = vec3(.5, 1., .85);
uniform float dark = 0.;
global uniform float wet;

varying flat int part;
varying vec3 paint;
varying float shine;
varying vec3 rest;
varying flat vec4 own;

void vertex() {
	if (!(dot(NORMAL, NORMAL) > .2)) NORMAL = vec3(0., 1., 0.);
	own = INSTANCE_CUSTOM;
	part = int(UV2.y + .02);
	shine = clamp((UV2.y - float(part)) / .9, 0., 1.);
	rest = VERTEX / size;
	paint = pow(clamp(COLOR.rgb, 0., 1.), vec3(2.2));
	float t = (TIME * beat * (.6 + .8 * own.y) + own.x) * TAU;
	float k = COLOR.a;
	if (swims) {
		VERTEX.x += sin(t + VERTEX.z / size * 5.) * k * reach * size * (.35 + own.y);
	} else {
		float a = radians(rest_angle + sin(t - k * 1.1) * reach * (.15 + .85 * own.y));
		float side = sign(VERTEX.x);
		float out_ = abs(VERTEX.x);
		float turn = step(.001, k);
		VERTEX = mix(VERTEX, vec3(side * out_ * cos(a), VERTEX.y + out_ * sin(a), VERTEX.z), turn);
		NORMAL = mix(NORMAL, normalize(vec3(-side * sin(a) * NORMAL.y + NORMAL.x * cos(a), NORMAL.y * cos(a), NORMAL.z)), turn * .9);
	}
}

void fragment() {
	vec3 n = dot(NORMAL, NORMAL) > 1e-4 ? normalize(NORMAL) : VIEW;
	if (!FRONT_FACING) n = -n;
	NORMAL = n;
	vec3 colour = paint * mix(.75, 1.25, own.z);
	ROUGHNESS = part == 4 ? .3 : part == 2 ? .08 : .7;
	SPECULAR = part == 4 ? .6 : .25;
	if (part == 6 || part == 3) {
		// Veins, and light coming through.
		float vein = smoothstep(.75, 1., abs(sin(rest.x * 34. + rest.z * 19.)));
		colour *= 1. - .25 * vein;
		BACKLIGHT = colour * .7;
	}
	ALBEDO = colour;
	EMISSION = part == 5 ? lantern * (.15 + own.w * (.25 + 1.9 * dark)) * (.35 + .65 * shine) : vec3(0.);
}
