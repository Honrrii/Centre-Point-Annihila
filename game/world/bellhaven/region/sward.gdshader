// The turf's own blades: solid tapered leaves in the colour of the ground under
// them, close by as fine tufts and further out as broad ones, so a hillside stays
// grass until the painted ground can carry it alone.
shader_type spatial;
render_mode cull_disabled, diffuse_burley;

#define MEADOW
#define SWARD
#include "../env004/foliage.gdshaderinc"
#include "turf.gdshaderinc"
uniform sampler2DArray surface_colour : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cover_c : filter_linear, repeat_disable, hint_default_transparent;
uniform vec4 turf : source_color = vec4(0.);
uniform vec3 tint_grass = vec3(1.);
uniform vec3 tint_heath = vec3(1.);
uniform float layer_grass = 12.;
/** Metres within which these blades give way to finer ones. 0 = never. */
uniform float fade_start = 0.;
global uniform float wet;

varying float up;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	origin.y = land_height(origin.xz);
	float d = distance(origin, CAMERA_POSITION_WORLD), h = hash(origin.xz);
	float grown = 1. - smoothstep(fade_end * .6, fade_end * (.86 + .14 * h), d);
	if (fade_start > 0.) grown *= smoothstep(fade_start * (.6 + .2 * h), fade_start * (.85 + .2 * h), d);
	if (grown < .02) {
		VERTEX = vec3(0.);
	} else {
	float n1 = field(origin.xz * .09), n2 = field(origin.xz * .43 + 9.);
	vec4 live = textureLod(cover_c, land_uv(origin.xz), 0.);
	VERTEX *= grown;
	VERTEX.y *= (.65 + .7 * n2) * (1. + .5 * live.r);
	VERTEX = root_in_land(VERTEX, origin, MODEL_MATRIX);
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	// Every blade stands on the ground right under it, not on its tuft's level.
	float under = land_height(world.xz) - origin.y;
	VERTEX.y += under / max(length(MODEL_MATRIX[1].xyz), .01);
	up = UV2.x;
	float gust = field(world.xz * .07 - vec2(TIME * .55, TIME * .2));
	float lean = (gust * gust * 1.5 + .15) * wind * breeze;
	float flutter = sin(TIME * (2.6 + UV2.y * 2.) + UV2.y * 40. + world.x * 1.3) * (.3 + gust) * breeze;
	// Tufts are only turned and scaled evenly, so this undoes the turn cheaply.
	mat3 back = transpose(mat3(MODEL_MATRIX)) / dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz);
	VERTEX += back * (vec3(lean * .16 + flutter * .03, -lean * .04, lean * .07 + flutter * .02) * up * up);
	// The ground's own colour here, lighter towards the tips.
	vec3 base = textureLod(surface_colour, vec3(world.xz * .42, layer_grass), 4.).rgb;
	vec3 mood = turf_mood(n1, n2, field(origin.xz * .0135 + 2.), live.r + live.b) * tint_grass;
	mood = mix(mood, vec3(1.35, 1.02, .66) * tint_heath, smoothstep(.35, .9, live.b + (n1 - .5) * .5) * .8);
	base *= mood * (.86 + .3 * UV2.y);
	base = mix(base, turf.rgb * (.35 + 1.6 * dot(base, vec3(.33))), turf.a);
	plant_tint = base * cloud_shade(world.xz);
	// Lit as the hill is lit, or a slope of blades would sparkle.
	vec2 n = textureLod(normals, land_uv(origin.xz), 0.).rg;
	if (packed_normals) n = n * 2. - 1.;
	vec3 hill = vec3(n.x, sqrt(max(1. - dot(n, n), .02)), n.y);
	NORMAL = normalize(back * normalize(hill + mat3(MODEL_MATRIX) * NORMAL * .25));
	}
}

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 colour = plant_tint * mix(.62, 1.42, up);
	colour = mix(colour, vec3(dot(colour, vec3(.3, .59, .11)) * 1.6 + .08), bleach) * wash;
	ALBEDO = colour * (1. - wet * .25);
	ROUGHNESS = mix(.92, .6, wet);
	SPECULAR = .15;
	AO = mix(.6, 1., up);
	AO_LIGHT_AFFECT = .3;
	BACKLIGHT = ALBEDO * vec3(.5, .46, .2) * up;
}
