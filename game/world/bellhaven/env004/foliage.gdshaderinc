// Shared by foliage.gdshader and region/meadow.gdshader.
uniform sampler2D cards : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float wind = 1.0;
/** 0 when the graphics setting holds everything still; over 1 in rain. */
global uniform float breeze;
/** Chimecup-style night glow is not used here; this warms leaves lit from behind. */
uniform float translucency : hint_range(0.0, 1.0) = 0.55;
/** Metres over which plants shrink away before their cell is culled. 0 = never. */
uniform float fade_end = 0.0;

/** Tints every leaf for another climate; white leaves them as painted. */
uniform vec3 wash = vec3(1.0);
/** 0 leaves the colour, 1 replaces it with the wash alone (frost, ash). */
uniform float bleach : hint_range(0.0, 1.0) = 0.0;

varying float exposed;
varying vec3 plant_tint;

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

#include "sky_shade.gdshaderinc"

#ifdef MEADOW
#include "../region/meadow.gdshaderinc"
#endif

#ifndef SWARD
void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
#ifdef MEADOW
	origin.y = land_height(origin.xz);
#endif
	if (fade_end > 0.) {
		float d = distance(origin, CAMERA_POSITION_WORLD);
		VERTEX *= 1. - smoothstep(fade_end * .72, fade_end * (.9 + .1 * hash(origin.xz)), d);
	}
#ifdef MEADOW
	VERTEX = root_in_land(VERTEX, origin, MODEL_MATRIX);
#endif
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	// Gusts roll across the valley; leaves flutter on top of them.
	float gust = field(world.xz * .07 - vec2(TIME * .55, TIME * .2));
	float blow = wind * breeze;
	float lean = (gust * gust * 1.5 + .18) * blow;
	float flutter = sin(TIME * (3.1 + UV2.y * 2.) + UV2.y * 40. + world.x * 1.7) * (.35 + gust);
	vec3 push = vec3(lean * .24 + flutter * .055 * blow, -abs(flutter) * .02, lean * .1 + flutter * .04 * blow) * COLOR.a;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * push);
	exposed = UV2.x;
	plant_tint = COLOR.rgb * INSTANCE_CUSTOM.rgb * 2.;
	if (dot(INSTANCE_CUSTOM.rgb, vec3(1.)) < .001) {
		plant_tint = COLOR.rgb;
	}
#ifdef MEADOW
	if (habit < 2) plant_tint *= vec3(.84, 1.14, .86);  // nearer the turf they stand in
#endif
	float age = field(origin.xz * .21) - .5;
	plant_tint *= (1. + vec3(.3, .02, -.2) * age) * cloud_shade(world.xz);
}

void fragment() {
	vec4 card = texture(cards, UV);
	// Mips thin out alpha; give some back so distant crowns stay full.
	vec2 texel = fwidth(UV) * vec2(2048., 1024.);
	float mip = max(0., .5 * log2(max(dot(texel, texel), 1.)));
	ALPHA = clamp(card.a * (1. + mip * .28), 0., 1.);
	ALPHA_SCISSOR_THRESHOLD = .42;
	ALPHA_ANTIALIASING_EDGE = .3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(2048., 1024.);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;  // undo the engine's flip: crown normals suit both sides
	}
	float deep = smoothstep(.1, 1., exposed);
	ALBEDO = card.rgb * plant_tint * mix(.42, 1.12, deep);
	ALBEDO = mix(ALBEDO, ALBEDO * vec3(.72, .86, 1.12), (1. - deep) * .5);
	ALBEDO = mix(ALBEDO, vec3(dot(ALBEDO, vec3(.3, .59, .11)) * 1.6 + .08), bleach) * wash;
	ROUGHNESS = .9;
	SPECULAR = .18;
	AO = mix(.45, 1., deep);
	AO_LIGHT_AFFECT = .35;
	BACKLIGHT = ALBEDO * translucency * vec3(1.1, .95, .5) * deep;
}
#endif
