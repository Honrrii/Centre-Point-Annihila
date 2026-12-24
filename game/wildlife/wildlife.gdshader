// Coats, feathers, scales and eyes of the wild animals. Brushwork follows the
// resting body, as on the constructs (pipeline/creatures/flesh.py):
//   UV + UV2.x resting place, UV2.y what it is + glow, COLOR paint + softness.
// 0 fur, 1 horn, 2 eye, 3 feather, 4 bare or scaled skin, 5 light, 6 membrane, 7 a bee, holding its place among others
shader_type spatial;
render_mode cull_disabled;

/** The height of the animal, so that strokes suit its size. */
uniform float size = 1.;
uniform vec3 lantern : source_color = vec3(.5, 1., .85);
/** 0 by day, 1 at night. */
uniform float dark = 0.;
/** Each animal's own shade. */
instance uniform vec3 own : source_color = vec3(1.);
instance uniform float struck = 0.;
global uniform float wet;

varying flat int part;
varying vec3 rest;
varying float shine;
varying vec3 bone_normal;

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
	if (!(dot(NORMAL, NORMAL) > .2)) NORMAL = vec3(0., 1., 0.);
	part = int(UV2.y + .02);
	shine = clamp((UV2.y - float(part)) / .9, 0., 1.);
	rest = vec3(UV, UV2.x) / size;
	if (part == 7) {
		// Every bee keeps near its place, and no two of them agree on how.
		float own_time = TIME * (5. + 6. * COLOR.a) + 400. * COLOR.a;
		VERTEX += vec3(sin(own_time), sin(own_time * 1.31 + 1.), cos(own_time * .87)) * .016 * size;
	}
}

void fragment() {
	// Hair tips and frond ends are slivers: their normals can cancel out.
	vec3 n = dot(NORMAL, NORMAL) > 1e-4 ? normalize(NORMAL) : VIEW;
	if (!FRONT_FACING) n = -n;
	vec3 paint = pow(clamp(COLOR.rgb, 0., 1.), vec3(2.2));  // painted as seen, lit as light
	paint = mix(vec3(dot(paint, vec3(.3, .59, .11))), paint, .80);
	vec3 colour = paint * own;
	float facing = clamp(dot(n, VIEW), 0., 1.);
	ROUGHNESS = .85;
	SPECULAR = .2;
	if (part == 2) {
		ALBEDO = paint;
		ROUGHNESS = .06;
		SPECULAR = .8;
		EMISSION = lantern * shine * (.25 + .9 * dark) + paint * pow(facing, 6.) * dark * .4;
	} else if (part == 7) {
		ALBEDO = paint * own;
		ROUGHNESS = .6;
		EMISSION = lantern * paint * (.10 + .55 * dark);
	} else if (part == 1) {
		float ring = field(rest * vec3(10., 46., 10.));
		ALBEDO = paint * (.72 + .5 * ring);
		ROUGHNESS = .45;
		SPECULAR = .4;
		EMISSION = lantern * shine * (.25 + dark);
	} else if (part == 5) {
		float beat = .75 + .25 * sin(TIME * 1.4 + rest.z * 7. + rest.x * 5.);
		ALBEDO = paint;
		EMISSION = lantern * beat * (.18 + 1.5 * dark) * (.35 + .65 * shine);
		BACKLIGHT = paint * .5;
	} else {
		// Long strokes down the flow of the coat: along the back, down the legs.
		vec3 q = rest;
		float down = smoothstep(.62, .40, rest.y);
		float bend = field(rest * 4.) * 2.5;
		vec3 back = q * vec3(26., 22., 5.5) + bend, leg = q * vec3(24., 6., 24.) + bend;
		float stroke = mix(field(back), field(leg), down);
		float fine = mix(field(back * 2.7 + 7.), field(leg * 2.7 + 7.), down);
		if (part == 4) {
			stroke = field(rest * 34.);
			fine = field(rest * 70.);
		}
		float tone = stroke * .6 + fine * .4;
		float much = part == 4 ? .5 : 1.;
		colour *= mix(vec3(1.), mix(vec3(.66, .62, .62), vec3(1.30, 1.27, 1.20), tone), much);
		// Broad washes of warm and cool, the way a painter breaks up one brown.
		colour = mix(colour, colour * vec3(1.12, .97, .84), smoothstep(.4, .7, field(rest * 3.1 + 5.)) * .6);
		colour = mix(colour, colour * vec3(.84, .92, 1.08), smoothstep(.5, .8, field(rest * 2.3 + 20.)) * .45);
		// The strokes also tilt the light, and the edge of a coat glows.
		vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
		float hx = dFdx(tone), hy = dFdy(tone);
		vec3 r1 = cross(dy, n), r2 = cross(n, dx);
		float det = dot(dx, r1);
		vec3 grad = sign(det) * (hx * r1 + hy * r2);
		float depth = .012 * size * (part == 4 ? .5 : 1.);
		vec3 bent = abs(det) * n - depth * grad;
		float long = dot(bent, bent);
		if (long > 1e-14 && long < 1e6 && abs(det) > 1e-12) n = normalize(bent);
		if (part == 4) {
			ROUGHNESS = mix(.55, .22, clamp(wet + COLOR.a, 0., 1.));
			SPECULAR = .5;
		} else {
			float edge = pow(max(1. - facing, 0.), 3.) * COLOR.a;
			colour += colour * edge * .55;
			ROUGHNESS = mix(.92, .6, wet);
		}
		if (part == 6 || part == 3) BACKLIGHT = colour * (part == 6 ? .6 : .2);
		ALBEDO = colour * (1. - .22 * wet);
		EMISSION = lantern * shine * (.12 + 1.2 * dark);
	}
	EMISSION += vec3(.5, .2, .1) * struck * .35;
	NORMAL = n;
}
