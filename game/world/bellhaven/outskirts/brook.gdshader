// Running water along a ribbon: UV.y is metres along it, UV.x is -1..1 across.
// Uses the lake's ripples so the brook reads as the same water at the beach.
//
// The middle runs faster than the edges, foam gathers against anything standing
// in the water (read from the depth of what is behind it), light plays on the
// bed, and with `white` near 1 the same ribbon is a fall: long torn threads that
// let you see through between them.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float speed = 1.3;
uniform float daylight = 1.0;
uniform vec3 sky_rim = vec3(.7, .85, 1.);
/** 0 for a brook, 1 for water falling down a race. */
uniform float white = 0.0;
/** The same, from UV2.x where it changes along the way: rapids in a stream. */
varying float fall;
/** 1 where the ribbon is not there yet (UV2.y): a river leaving a lake. */
varying float hidden;
/** Metres from the middle to the edge, so patterns keep their size. */
uniform float half_width = 1.2;
/** 0 where the ribbon closes on itself, as round a fountain. */
uniform float edges = 1.0;
/** 0 leaves out light on the bed and foam round stones, for slow machines. */
uniform int detail = 2;

void vertex() {
	fall = max(white, UV2.x);
	hidden = UV2.y;
	float mid = 1. - UV.x * UV.x;
	float chop = mix(.014, .05, fall) * mid;
	VERTEX.y += chop * (sin(UV.y * 2.3 - TIME * speed * 2.4 + UV.x * 2.) + .7 * sin(UV.y * 5.1 - TIME * speed * 4.7 - UV.x * 3.1));
}

void fragment() {
	float across = abs(UV.x);
	float side = UV.x * half_width;
	float mid = 1. - across * across;
	// Two copies of the pattern, each carried a while and then let go, so the
	// faster middle can slide past the edges for ever without smearing.
	float pull = speed * mix(.5, 1.15, mid) * 3.;
	float p0 = fract(TIME / 3.), p1 = fract(TIME / 3. + .5);
	float mix_ = abs(p0 * 2. - 1.);
	float y0 = UV.y - p0 * pull, y1 = UV.y - p1 * pull + 3.7;
	vec4 a = mix(texture(ripples, vec2(side * .34, y0 * .2)), texture(ripples, vec2(side * .34 + .4, y1 * .2)), mix_);
	vec4 b = mix(texture(ripples, vec2(side * .9 + .3, y0 * .46)), texture(ripples, vec2(side * .9 + .7, y1 * .46)), mix_);
	vec2 slope = (a.rg - .5) * .9 + (b.rg - .5) * .7;
	// Threads drawn out along the flow.
	float run = UV.y - TIME * speed * 1.35;
	float thread = texture(ripples, vec2(side * .62 + a.r * .06, run * mix(.075, .045, fall))).a;
	float fine = texture(ripples, vec2(side * 1.7 - .2, run * mix(.16, .1, fall) + .3)).a;
	vec3 flat_normal = NORMAL;
	NORMAL = normalize(NORMAL + TANGENT * slope.x * .5 + BINORMAL * slope.y * .5);

	float stand = 1.;
	vec3 light = vec3(0.);
	vec2 bend = SCREEN_UV + slope * .025 * (1. - fall * .6);
	if (detail > 0) {
		vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., texture(depth_map, SCREEN_UV).r, 1.);
		vec3 bed_at = v.xyz / v.w;
		stand = max(VERTEX.z - bed_at.z, 0.);
		vec4 w = INV_PROJECTION_MATRIX * vec4(bend * 2. - 1., texture(depth_map, bend).r, 1.);
		if (w.z / w.w > VERTEX.z) bend = SCREEN_UV;
		if (detail > 1) {
			vec2 g = (INV_VIEW_MATRIX * vec4(bed_at, 1.)).xz;
			float net = texture(ripples, g * .5 + TIME * .035).a * texture(ripples, g * .41 - TIME * .03).a;
			light = vec3(1., .95, .75) * smoothstep(.22, .5, net) * daylight * (1. - smoothstep(.2, 1.4, stand));
		}
	}
	vec3 bed = textureLod(screen, bend, 0.).rgb;
	vec3 night = mix(vec3(.1, .16, .26), vec3(1.), daylight);
	vec3 body = mix(vec3(.16, .40, .34), vec3(.035, .20, .21), mid) * night;

	float against = (1. - smoothstep(.02, .34, stand + (a.a - .5) * .25)) * (1. - fall);
	float foam = smoothstep(.62, .95, thread * .7 + fine * .35 + fall * .42 + smoothstep(.6, 1., across) * .16 * edges);
	// Falling water is mostly air: white all through, with darker threads.
	foam = max(foam, white * smoothstep(.1, .62, thread * .6 + fine * .5 + .16 * mid) * .92);
	foam = clamp(max(foam, against * smoothstep(.2, .7, fine + against * .5)), 0., 1.);
	vec3 up = normalize((VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz);
	float fresnel = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 4.) * .6 * (1. - fall) * clamp(dot(flat_normal, up), 0., 1.);
	ALBEDO = mix(body * .7, mix(vec3(.60, .78, .80), vec3(.93, .97, .96), foam), foam * .85);
	EMISSION = (bed * (1. + light * .55) * mix(vec3(.8, .86, .78), vec3(.26, .42, .39), mid) * (1. - fall * .55) * (1. - fresnel) + sky_rim * fresnel * .8) * (1. - foam);
	ROUGHNESS = mix(.08, .6, foam);
	SPECULAR = .55 * (1. - foam * .7);
	float torn = mix(1., smoothstep(.12, .5, thread * .75 + fine * .4 + mid * .22), fall);
	ALPHA = mix(1., 1. - smoothstep(.86, 1., across + (thread - .5) * .22 * fall), edges) * torn * (1. - hidden);
}
