// The skin of every construct: stone, bark, old metal, crystal and what grows
// on them. Paint is laid by where a point sits on the resting body, so it stays
// put when the pieces move. pipeline/creatures/ writes the corners:
//   UV + UV2.x resting place, UV2.y surface number + glow, COLOR tint + moss.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2DArray surface_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray surface_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 ember : source_color = vec3(1., .55, .18);
/** Repeats of the painted surface per metre. */
uniform float grain = .30;
/** Small bodies are painted as if they were this many times larger. */
uniform float finer = 1.;
/** 0 asleep, 1 awake, above 1 when it gathers itself. */
instance uniform float power = 1.;
/** 0 whole, 1 about to fall: light shows through the cracks. */
instance uniform float broken = 0.;
/** A blow just landed. */
instance uniform float struck = 0.;
global uniform float wet;

varying flat int layer;
varying vec3 rest;
varying float shine;
varying vec3 up_world;

const float ROUGH[24] = {.92, .95, .82, .9, .85, 1., .46, .18, .95, .97, .93, .97, 1., .98, .86, .98,
	.84, .8, .38, .5, .8, .86, 1., .92};

float hash(vec3 p) {
	p = fract(p * .1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float field(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1)), f.x), f.y), f.z);
}

void vertex() {
	layer = int(UV2.y + .02);
	shine = clamp((UV2.y - float(layer)) / .9, 0., 1.);
	rest = vec3(UV, UV2.x) * finer;
	if (layer == 31) {
		float t = TIME * 1.5 + rest.x * .6 + rest.z * .5;
		VERTEX += vec3(.5, 0., 1.) * .03 * (sin(t) + .4 * sin(t * 2.7 + rest.y * 3.));
	}
	up_world = mat3(MODEL_MATRIX) * NORMAL;
}

// Colour and a bent normal from one side of the resting body.
void side(vec2 uv, float l, float w, vec3 dpx, vec3 dpy, vec3 n, inout vec3 colour, inout vec3 bent, inout float height) {
	if (w < .02) return;
	colour += texture(surface_colour, vec3(uv, l)).rgb * w;
	vec3 relief = texture(surface_relief, vec3(uv, l)).rgb;
	height += relief.b * w;
	vec2 dux = dFdx(uv), duy = dFdy(uv);
	vec3 py = cross(dpy, n), px = cross(n, dpx);
	vec3 t = py * dux.x + px * duy.x;
	vec3 b = py * dux.y + px * duy.y;
	float s = inversesqrt(max(max(dot(t, t), dot(b, b)), 1e-12));
	vec2 k = relief.rg * 2. - 1.;
	bent += (t * s * k.x - b * s * k.y) * w;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (!FRONT_FACING && layer < 24) n = -n;
	vec3 colour = vec3(0.);
	vec3 bent = vec3(0.);
	float height = 0.;
	vec3 glow_colour = ember;
	if (layer == 31) {
		// Leaves and blades: light comes through them.
		ALBEDO = COLOR.rgb * (.8 + .4 * field(rest * 3.));
		ROUGHNESS = .9;
		SPECULAR = .1;
		BACKLIGHT = ALBEDO * .55;
	} else if (layer == 30) {
		// Crystal: dark body, light held inside, bright at the edges.
		float edge = pow(1. - clamp(dot(n, VIEW), 0., 1.), 2.2);
		float vein = field(rest * vec3(2.6, 1.1, 2.6)) * .6 + field(rest * 6.) * .4;
		// Cut faces catch the light one at a time; the depth between them stays dark.
		float depth = pow(clamp(dot(n, VIEW), 0., 1.), 1.5);
		ALBEDO = COLOR.rgb * COLOR.rgb * mix(.25, .9, vein);
		ROUGHNESS = .08 + .15 * vein;
		SPECULAR = .9;
		METALLIC = .35;
		float beat = .8 + .2 * sin(TIME * 1.3 + rest.y * .8);
		vec3 inner = COLOR.rgb * COLOR.rgb;
		EMISSION = inner * (.10 + .55 * edge + 1.5 * depth * smoothstep(.52, .85, vein) * beat) * (.15 + .85 * power) * (1. - shine);
		EMISSION += ember * struck * edge * 2.;
		EMISSION += mix(ember, vec3(1.), .25) * shine * power * (.35 + 1.1 * depth * vein) * beat * 1.6;
	} else {
		vec3 dpx = dFdx(VERTEX), dpy = dFdy(VERTEX);
		vec3 q = rest * grain * (layer == 6 ? 1.6 : 1.) + vec3(float(layer) * .37);
		vec3 w = pow(abs(normalize(cross(dFdx(rest), dFdy(rest)) + 1e-9)), vec3(5.));
		w /= w.x + w.y + w.z;
		float l = float(layer);
		side(vec2(q.z, -q.y), l, w.x, dpx, dpy, n, colour, bent, height);
		side(vec2(q.x, -q.z), l, w.y, dpx, dpy, n, colour, bent, height);
		side(vec2(q.x, -q.y), l, w.z, dpx, dpy, n, colour, bent, height);
		if (layer == 11) colour = mix(colour, vec3(.13, .09, .06), .35);
		float broad = field(rest * .7 + 3.) * .6 + field(rest * 2.3) * .4;
		colour *= COLOR.rgb * 1.25 * (.80 + .40 * broad);
		// Weather runs down the upright faces.
		float streak = field(vec3(rest.x * 3.5, rest.y * .35, rest.z * 3.5));
		colour *= 1. - .30 * smoothstep(.55, .85, streak) * (1. - abs(n.y));
		if (layer == 6) {  // old bronze: green where water sits, bright where it is rubbed
			colour *= vec3(.62, .52, .44);
			float green = smoothstep(.50, .80, broad * .55 + streak * .3 * (1. - abs(n.y)) + (1. - height) * .2 + COLOR.a * .35);
			colour = mix(colour, vec3(.13, .29, .25) * (.7 + .6 * streak), green * .85);
			METALLIC = mix(.75, .1, green);
			ROUGHNESS = mix(.42, .85, green);
		} else {
			ROUGHNESS = ROUGH[layer];
		}
		// Moss and lichen, thicker in the hollows of the stone.
		float m = COLOR.a * 1.25 + (field(rest * 1.3 + 9.) - .5) * .9 + (field(rest * 5.) - .5) * .35 + (.5 - height) * .25;
		m = smoothstep(.52, .74, m) * step(.01, COLOR.a);
		vec3 green = mix(vec3(.085, .125, .03), vec3(.27, .32, .08), field(rest * 9.) * .7 + field(rest * 27.) * .3);
		colour = mix(colour, green, m);
		bent *= 1. - m * .6;
		ROUGHNESS = mix(ROUGHNESS, 1., m);
		float pale = smoothstep(.70, .80, field(rest * 2.1 + 40.)) * (1. - m) * step(.01, COLOR.a) * float(layer != 6);
		colour = mix(colour, vec3(.62, .60, .46), pale * .35);

		float size = dot(n + bent, n + bent);
		n = size > 1e-6 ? (n * .75 + bent) * inversesqrt(max(dot(n * .75 + bent, n * .75 + bent), 1e-6)) : n;
		ALBEDO = colour;
		SPECULAR = .35;
		float soaked = wet * (.45 + .55 * max(up_world.y, 0.));
		ALBEDO *= 1. - .3 * soaked;
		ROUGHNESS = mix(ROUGHNESS, .3, soaked * .7);
		AO = mix(1., .5 + .55 * height, .6);
		AO_LIGHT_AFFECT = .3;
		// Light in the engraving, and through the cracks when it is hurt.
		float beat = .82 + .18 * sin(TIME * 1.7 + rest.y * 1.1);
		// Wide openings show what burns behind them: brighter and darker, and moving.
		float burn = mix(1., .25 + 1.5 * field(rest * 2.1 + vec3(0., -TIME * .22, TIME * .1)) * (.55 + .9 * field(rest * 6.5 + TIME * .13)), smoothstep(.45, .6, shine) * step(shine, .97));
		EMISSION = ember * shine * shine * power * beat * burn * 3.2;
		float crack = smoothstep(.40, .16, height) * smoothstep(1. - broken * .8, 1.05 - broken * .5, field(rest * .9 + 5.) + broken * .25);
		EMISSION += ember * crack * broken * 2.6 * beat * (1. - m);
		EMISSION += ember * struck * smoothstep(.45, .2, height) * 1.6;
	}
	NORMAL = n;
}
