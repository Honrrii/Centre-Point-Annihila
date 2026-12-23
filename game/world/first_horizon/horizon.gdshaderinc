// A painted panorama that lives: the picture's own pixels flow, sway and flicker
// where maps.png and motion.png say so, near land slides over far land, and mist
// lies between them. Shared by horizon.gdshader and horizon_arriving.gdshader.
//
// Everything is worked out in the picture's own display colours, then put through
// the inverse of the game's tone curve (untone), so on screen the painting is the
// painting. docs/first-horizon.md says how each file is made.

uniform sampler2D picture : filter_linear_mipmap, repeat_disable;
uniform sampler2D sky_behind : filter_linear, repeat_disable;
uniform sampler2D motion : filter_linear, repeat_disable;
uniform sampler2D maps : filter_linear, repeat_disable;
uniform sampler3D untone : filter_linear, repeat_disable;

uniform float arc = 1.9199;          // how much of the circle the picture fills, radians
uniform float horizon = 0.25;        // the painted horizon, from the top, 0 to 1
uniform float lift = 0.0;            // raises the painted horizon above eye level, radians
uniform vec2 picture_size = vec2(1493., 640.);
uniform vec3 eye;                    // the camera's distance from the usual viewpoint, metres
uniform float facing = 0.0;          // turns the picture, radians
uniform float parallax = 0.006;      // how far the nearest land slides per metre
uniform float clock = 0.0;
uniform int steps = 12;              // parallax search; 0 = none
uniform bool bare = false;           // a picture without maps: shown whole and still
uniform float detail = 1.0;          // 0 leaves out mist layers and glints

uniform float cloud_drift = 1.0;
uniform float falls = 1.0;
uniform float sway = 1.0;
uniform float ripple = 1.0;
uniform float glints = 0.5;
uniform float flicker = 0.35;
uniform float mist = 0.35;
uniform vec3 mist_color = vec3(.8);
uniform vec3 zenith_color = vec3(.5);
uniform vec2 sun_at = vec2(.5, .1);
uniform vec3 sun_color = vec3(1.);
uniform float rays = 0.0;
uniform float stars = 0.0;
uniform float aurora = 0.0;
uniform float crystal = 0.0;
uniform float surf = 0.0;
uniform float underwater = 0.0;
uniform vec3 neutral = vec3(0.);     // x: how far everything has faded to plain grey

varying vec3 ray;

const float ZERO = 128. / 255.;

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

float billow(vec2 p) {
	return field(p) * .5 + field(p * 2.03 + 7.1) * .27 + field(p * 4.1 + 3.7) * .15 + field(p * 8.3) * .08;
}

// Beyond an edge the picture turns back on itself, so no border is ever seen.
vec2 fold(vec2 uv) {
	return 1. - abs(1. - abs(uv));
}

vec3 painted(vec2 uv, float blur) {
	return textureLod(picture, fold(uv), blur).rgb;
}

// The painting's own pixels carried along `way`: two copies half a beat apart,
// each fading out before it has gone too far.
vec3 carried(vec2 uv, vec2 way, float beat, float blur, float at) {
	float a = fract(clock / beat + at), b = fract(clock / beat + at + .5);
	vec3 one = painted(uv - way * (a - .5), blur);
	vec3 two = painted(uv - way * (b - .5), blur);
	return mix(one, two, abs(2. * a - 1.));
}

// The same for falling water, taking up only water: a bridge or roof in front of
// a fall must not be washed down with it.
vec3 poured(vec2 uv, vec2 way, float blur, float at) {
	float a = fract(clock / 1.15 + at), b = fract(clock / 1.15 + at + .5);
	vec2 ua = uv - way * (a - .5), ub = uv - way * (b - .5);
	vec3 here = painted(uv, blur);
	vec3 one = mix(here, painted(ua, blur), smoothstep(.3, .7, textureLod(maps, fold(ua), 0.).a));
	vec3 two = mix(here, painted(ub, blur), smoothstep(.3, .7, textureLod(maps, fold(ub), 0.).a));
	return mix(here, mix(one, two, abs(2. * a - 1.)), smoothstep(.15, .6, textureLod(maps, fold(uv), 0.).a));
}

vec3 heavens(vec2 uv) {
	float free = (textureLod(sky_behind, fold(uv), 0.).a * 255. - 8.) / 247.;
	// Higher clouds are nearer, so they pass faster.
	float pace = mix(.35, 1., clamp(1. - uv.y / max(horizon, .05), 0., 1.));
	vec2 way = vec2(.034, .0035) * pace * clamp(free, 0., 1.) * cloud_drift;
	float at = field(uv * vec2(5., 7.)) * .8;
	float a = fract(clock / 75. + at), b = fract(clock / 75. + at + .5);
	float w = abs(2. * a - 1.);
	vec2 ua = uv - way * (a - .5), ub = uv - way * (b - .5);
	// The painting where it is sky, its continuation where land stood in front.
	vec3 one = mix(textureLod(sky_behind, fold(ua), 0.).rgb, painted(ua, 0.), smoothstep(.6, 1., textureLod(maps, fold(ua), 0.).g));
	vec3 two = mix(textureLod(sky_behind, fold(ub), 0.).rgb, painted(ub, 0.), smoothstep(.6, 1., textureLod(maps, fold(ub), 0.).g));
	vec3 c = mix(one, two, w);
	if (stars > 0.) {
		float speck = max(0., dot(c - painted(uv, 3.), vec3(.333)));
		c += c * speck * stars * 5. * (field(floor(uv * picture_size * .25) + clock * 1.3) - .45) * (1. - free * .6);
	}
	if (aurora > 0.) {
		float green = smoothstep(.02, .22, c.g - max(c.r, c.b * .82));
		float curtain = field(vec2(uv.x * 46. + clock * .33, uv.y * 2.5 - clock * .11)) * .6 + field(vec2(uv.x * 17. - clock * .17, clock * .13)) * .6;
		c *= 1. + aurora * green * (curtain - .5) * 1.1;
	}
	return c;
}

vec3 scene(vec2 uv, float blur) {
	if (bare) return painted(uv, blur);
	vec2 at = uv;
	float near = textureLod(maps, fold(uv), 0.).r;
	if (steps > 0 && dot(eye, eye) > 1e-6) {
		// Walk from the nearest layer back until the land is met.
		vec2 slide = vec2(-eye.x, eye.y * .8) * parallax;
		float was = 1.;
		for (int i = 0; i < steps; i++) {
			float d = 1. - (float(i) + .5) / float(steps);
			float there = textureLod(maps, fold(uv - slide * d), 0.).r;
			if (there >= d || i == steps - 1) {
				float lo = d, hi = was;
				for (int k = 0; k < 3; k++) {
					float m = (lo + hi) * .5;
					if (textureLod(maps, fold(uv - slide * m), 0.).r >= m) lo = m; else hi = m;
				}
				at = uv - slide * (i == steps - 1 ? 0. : lo);
				break;
			}
			was = d;
		}
	}
	vec4 map = textureLod(maps, fold(at), 0.);
	near = map.r;
	vec4 move = textureLod(motion, fold(at), 0.);
	vec2 way = (move.rg - ZERO) * 2.008;
	way *= step(.012, max(abs(way.x), abs(way.y)));

	vec2 p = at;
	// Leaves: quick small tremble inside slow gusts.
	if (move.a > .01 && sway > 0.) {
		float gust = field(at * vec2(6., 4.) - vec2(clock * .22, 0.));
		vec2 shake = vec2(field(at * vec2(150., 80.) + clock * 1.1), field(at * vec2(130., 90.) - clock * .9 + 40.)) - .5;
		p += shake * move.a * sway * (.0009 + .0026 * gust * gust) * mix(.5, 1.2, near);
	}
	float sea = move.b;
	if (sea > .01 && ripple > 0.) {
		float fine = mix(420., 130., near);
		p += (vec2(field(at * vec2(fine * .5, fine) + vec2(clock * .5, clock * .9)), field(at * vec2(fine * .4, fine * .8) - vec2(clock * .4, clock * .7))) - .5) * sea * ripple * mix(.0008, .0032, near);
		if (surf > 0.) p.y += sin(at.y * 260. * (1.3 - near) + field(at * 22.) * 6. - clock * .8) * .0018 * surf * sea * near;
	}
	if (underwater > 0.) p += vec2(sin(clock * .7 + at.y * 21.), cos(clock * .6 + at.x * 17.)) * .0009 * underwater;

	vec3 c;
	float flowing = max(abs(way.x), abs(way.y));
	if (flowing > 0.) {
		float quick = map.a;
		vec2 far = way * vec2(1., picture_size.x / picture_size.y) * mix(.05, .024 * falls, quick);
		if (quick > .05) c = poured(p, far, blur, field(at * 90.) * .7);
		else c = carried(p, far, 16., blur, field(at * 14.) * .7);
		if (quick > .02) {
			// Threads of falling water, brighter and darker, in the fall's own colour.
			vec2 q = at * picture_size;
			float thread = field(vec2(q.x * .55, q.y * .045 - clock * 2.6)) * .6 + field(vec2(q.x * 1.1 + 9., q.y * .09 - clock * 4.1)) * .4;
			c += c * (thread - .5) * .55 * quick * falls;
		}
	} else {
		c = painted(p, blur);
	}
	if (sea > .02 && glints > 0. && detail > 0.) {
		// Short level dashes, gathered below the sun and few elsewhere.
		vec2 q = at * picture_size * vec2(.13, .8) * mix(1.8, .45, near);
		float row = floor(q.y), own = hash(vec2(row, 3.));
		float spark = field(vec2(q.x * (.7 + own) + own * 90. + clock * (.25 + own * .3), row * 9.7 + clock * .6));
		spark *= smoothstep(0., .5, .5 - abs(fract(q.y) - .5));
		float below = exp(-pow((at.x - sun_at.x) / .13, 2.));
		float bright = dot(c, vec3(.333));
		c += (sun_color * .5 + c * .3) * smoothstep(mix(.74, .58, below), .95, spark) * sea * glints * smoothstep(.12, .7, bright);
	}
	if (map.b > .01) {
		vec2 q = at * picture_size * .045;
		float beat = field(q + vec2(clock * .7, clock * 2.9)) * .7 + field(q * 2.3 - vec2(clock * 5.1, clock * 1.7)) * .3;
		beat = mix(beat, .5 + .5 * sin(clock * .55 + field(at * vec2(9., 6.)) * 9.), step(.01, crystal));
		c *= 1. + map.b * flicker * (beat - .4);
	}
	if (map.g > .004) c = mix(c, heavens(uv), map.g);

	if (detail > 0. && mist > 0.) {
		// Banks of mist, each lying at its own distance and passing at its own pace.
		float veil = 0.;
		for (int i = 0; i < 3; i++) {
			float d = .22 + .2 * float(i);
			vec2 q = (uv - vec2(-eye.x, eye.y * .8) * parallax * d) * vec2(4. - float(i) * .9, 9. - float(i) * 1.7);
			float bank = billow(q + vec2(clock * (.012 + .009 * float(i)), float(i) * 13.));
			// In front of whatever is farther than this bank, thickest low down.
			veil += smoothstep(.46, .78, bank) * smoothstep(d + .05, d - .12, near) * (1. - map.g * .8) * smoothstep(horizon - .12, horizon + .1, uv.y);
		}
		c = mix(c, mix(mist_color, c, .25), clamp(veil * mist, 0., .6));
	}
	if (rays > 0.) {
		vec2 to = (uv - sun_at) * vec2(picture_size.x / picture_size.y, 1.);
		float angle = atan(to.x, max(to.y, -.2) + .25), away = length(to);
		float shaft = field(vec2(angle * 9. + clock * .03, clock * .05)) * .6 + field(vec2(angle * 23. - clock * .05, 4.)) * .4;
		shaft = smoothstep(.42, .9, shaft) * smoothstep(1.15, .1, away) * smoothstep(0., .12, away);
		c += sun_color * shaft * rays * (1. - c) * .55;
	}
	return c;
}

vec3 to_light(vec3 shown) {
	vec3 t = texture(untone, clamp(shown, 0., 1.) * (32. / 33.) + .5 / 33.).rgb;
	return (exp2(t * 10.) - 1.) / 1023. * 12.;
}

void vertex() {
	// The dome is always centred on the camera and as far away as depth goes.
	ray = VERTEX;
	vec4 clip = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX * 100., 1.);
	POSITION = vec4(clip.xy, clip.w * 1e-6, clip.w);
}

vec3 view_picture() {
	vec3 d = normalize(ray);
	float side = atan(d.x, -d.z) + facing;
	float rise = d.y / max(length(d.xz), .05) - lift;
	float wide = picture_size.x / picture_size.y;
	vec2 uv = vec2(side / arc + .5, horizon - rise / arc * wide);
	vec2 past = max(vec2(0.), max(-uv, uv - 1.));
	float blur = clamp(max(past.x, past.y) * 40., 0., 6.);
	vec2 grain = fwidth(uv) * vec2(textureSize(picture, 0));
	blur = max(blur, max(0., log2(max(grain.x < 40. ? grain.x : 1., grain.y))));
	vec3 c = scene(uv, blur);
	c = mix(c, zenith_color, smoothstep(0., .45, -uv.y));
	c = mix(c, mist_color * .8, smoothstep(0., .3, uv.y - 1.));
	c = mix(c, mist_color, smoothstep(.02, .22, past.x) * .8);
	c = mix(c, vec3(.42, .43, .44) * mix(1.12, .8, smoothstep(-.3, 1., uv.y)), neutral.x);
	// Dither: soft skies would otherwise show bands.
	c += (hash(d.xy * 4000.) - .5) / 255.;
	return to_light(c);
}
