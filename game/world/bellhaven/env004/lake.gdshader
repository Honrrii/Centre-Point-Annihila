// Bellhaven's lake (ENV-004). Colour comes from how much water you look
// through, foam gathers wherever it runs shallow (shore, piles, hulls), and
// reflections are a short march over what is already on screen with the painted
// sky as fallback. detail 0 keeps colour and foam only, for slow machines.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform sampler2D ripples : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 shallow : source_color = vec3(.36, .74, .66);
uniform vec3 deep : source_color = vec3(.05, .25, .33);
/** Sky colours, set by hours.gd (linear). */
uniform vec3 sky_rim = vec3(.7, .85, 1.);
uniform vec3 sky_top = vec3(.05, .3, .75);
uniform float daylight = 1.0;
uniform float wave_height = 0.045;
uniform int detail = 2;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	float w = sin(world.x * .35 + TIME * .9) + .6 * sin(world.z * .5 + TIME * 1.3) + .4 * sin((world.x + world.z) * .9 - TIME * 1.7);
	VERTEX.y += w * wave_height;
	world.y += w * wave_height;
}

vec3 behind(vec2 uv, mat4 unproject) {
	vec4 v = unproject * vec4(uv * 2. - 1., texture(depth_map, uv).r, 1.);
	return v.xyz / v.w;
}

void fragment() {
	float away = length(VERTEX);
	vec2 p = world.xz;
	vec4 a = texture(ripples, p * .11 + TIME * vec2(.012, .017));
	vec4 b = texture(ripples, p.yx * .043 - TIME * vec2(.006, .009));
	vec4 c = texture(ripples, p * .37 + TIME * vec2(-.03, .021));
	// Cat's-paws: gusts roughen patches of an otherwise calm lake.
	float gust = texture(ripples, p * .0042 + TIME * .0011).b;
	float rough = mix(.25, 1.1, smoothstep(.38, .68, gust));
	vec2 slope = ((a.rg - .5) * .5 + (b.rg - .5) * .55 + (c.rg - .5) * .38 * (1. - smoothstep(12., 45., away))) * rough;
	slope *= .42 / (1. + away * .006);
	vec3 up = normalize(vec3(-slope.x, 1., -slope.y));
	vec3 n = normalize((VIEW_MATRIX * vec4(up, 0.)).xyz);

	vec3 floor_view = behind(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec2 bend = SCREEN_UV;
	if (detail > 0) {
		bend += slope * .22 / max(away * .22, 1.);
		vec3 bent = behind(bend, INV_PROJECTION_MATRIX);
		if (bent.z > VERTEX.z) bend = SCREEN_UV; else floor_view = bent;
	}
	float through = max(VERTEX.z - floor_view.z, 0.) / max(-VERTEX.z, .001) * away;
	float drop = world.y - (INV_VIEW_MATRIX * vec4(floor_view, 1.)).y;

	vec3 clear = exp(-through * vec3(.62, .24, .27));
	vec3 body = mix(shallow, deep, smoothstep(.1, 3.2, drop)) * mix(vec3(.10, .16, .26), vec3(1.), daylight);
	vec3 seen = textureLod(screen, bend, 0.).rgb;
	if (detail > 0 && away < 60.) {  // light gathered by the ripples plays on the shallow bed
		vec2 g = (INV_VIEW_MATRIX * vec4(floor_view, 1.)).xz;
		float net = texture(ripples, g * .33 + TIME * .022).a * texture(ripples, g * .27 - TIME * .018).a;
		seen *= 1. + vec3(1.1, 1., .75) * smoothstep(.22, .5, net) * daylight * (1. - smoothstep(.3, 2.2, drop)) * (1. - smoothstep(30., 60., away));
	}

	vec3 view = normalize(VERTEX);
	float fresnel = .02 + .9 * pow(1. - clamp(dot(-view, n), 0., 1.), 5.);
	vec3 r = reflect(view, n);
	vec3 rw = (INV_VIEW_MATRIX * vec4(r, 0.)).xyz;
	vec3 mirror = mix(sky_rim, sky_top, pow(clamp(rw.y, 0., 1.), .5));
	if (detail > 1 && r.z < -.02 && fresnel > .05) {
		// Steps grow with distance, so far shores and near piles both land.
		float hop = .35 + away * .035;
		vec3 q = VERTEX;
		for (int i = 0; i < 18; i++) {
			q += r * hop;
			hop *= 1.2;
			vec4 s = PROJECTION_MATRIX * vec4(q, 1.);
			vec2 uv = s.xy / s.w * .5 + .5;
			if (uv.x < 0. || uv.x > 1. || uv.y < 0. || uv.y > 1.) break;
			float gap = behind(uv, INV_PROJECTION_MATRIX).z - q.z;
			if (gap > 0. && gap < hop * 1.6 + 1.) {
				vec2 m = smoothstep(0., .12, uv) * smoothstep(1., .88, uv);
				mirror = mix(mirror, textureLod(screen, uv, 0.).rgb, m.x * m.y);
				break;
			}
		}
	}

	// Foam: a lapping line at the edge, thinning lace a little further out.
	float lap = .5 + .5 * sin(TIME * .8 + a.b * 9. + p.y * .35);
	float lace = c.a * .55 + texture(ripples, p * .21 - TIME * .008).a * .6;
	float edge = 1. - smoothstep(.0, .05 + .09 * lap, drop);
	float foam = clamp(edge + lace * (1. - smoothstep(.08, .42 + .2 * lap, drop)) * .75, 0., 1.);
	foam = max(foam, smoothstep(.8, .95, a.b * .6 + b.b * .55) * lace * .5 * rough);
	// Small waves roll in over the shallows and break along the shore.
	float set_ = drop * 7.5 + TIME * .85 + b.b * 5. + a.r * 2.2;
	float crest = smoothstep(.72, 1., sin(set_)) * smoothstep(1.25, .15, drop) * smoothstep(.02, .12, drop);
	foam = max(foam, crest * smoothstep(.25, .75, lace + crest * .3));
	foam *= 1. - smoothstep(60., 130., away);

	NORMAL = n;
	ALBEDO = mix(body * (1. - clear.g) * .55, vec3(.88, .94, .92), foam * .85);
	EMISSION = seen * clear * (1. - fresnel) * (1. - foam * .8) + mirror * fresnel * (1. - foam);
	// A low moon or sun lays a soft path on the water, not a white-out.
	ROUGHNESS = mix(mix(.2, .1, daylight), .6, foam);
	SPECULAR = mix(.16, .45, daylight) * (1. - foam);
}
