// Rock pieces (pipeline/region/rock_kit.py), painted with the land's own stone. Turf,
// loose stone, moss and snow climb onto them from the ground they stand in, so a
// piece and its hillside read as one thing.
shader_type spatial;

#define REGION
#define ROCK_PIECE
#include "../env004/ground.gdshaderinc"

float land_height(vec2 p) {
	vec2 q = clamp(p - map_area.xy, vec2(0.), map_area.zw - 1.001);
	ivec2 i = ivec2(q);
	vec2 f = fract(q);
	return mix(mix(texelFetch(heights, i, 0).r, texelFetch(heights, i + ivec2(1, 0), 0).r, f.x),
			mix(texelFetch(heights, i + ivec2(0, 1), 0).r, texelFetch(heights, i + ivec2(1), 0).r, f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	if (!(dot(NORMAL, NORMAL) > .01)) NORMAL = vec3(0., 1., 0.);
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 p = world.xz;
	vec3 facing = normalize(world_normal);
	float away = length(VERTEX);
	float close = 1. - smoothstep(detail_end * .4, detail_end, away);
	float near = 1. - smoothstep(70., 190., away);
	vec2 at = clamp((p - map_area.xy + .5) / (map_area.zw + 1.), 0., 1.);
	vec4 map = texture(ground_map, at), live = texture(cover_c, at);
	float n1 = field(p * .09), n2 = field(p * .43 + 9.), n3 = field(p * 1.9 + 3.);
	float country = field(p * .0135 + 2.);
	vec3 side = pow(abs(facing), vec3(5.));
	side /= side.x + side.y + side.z;
	vec3 colour = vec3(0.), relief = vec3(0.);
	if (side.x > .04) face_of_rock(colour, relief, world.zy, side.x, near);
	if (side.y > .04) face_of_rock(colour, relief, world.xz, side.y, near);
	if (side.z > .04) face_of_rock(colour, relief, world.xy, side.z, near);
	colour = strata(colour, world) * stone_tint * vec3(1.05, 1.04, 1.02);
	float up = facing.y + (relief.b - .5) * .3;
	float rise = world.y - land_height(p);
	// What grows or gathers on it: along the foot, and on every ledge that holds soil.
	float green = smoothstep(bare_from + 36., bare_from - 4., world.y + 40. * (n1 - .5));
	float foot = smoothstep(1.5, .1, rise + (n3 - .5) * .9 + (n2 - .5) * .9) * smoothstep(-.1, .45, up);
	float ledge = smoothstep(.72, .93, up + (n2 - .5) * .35) * (.55 + .3 * live.r + .5 * (n1 - .5));
	float hold = max(foot, ledge * green);
	float loose = clamp(live.g * 1.3 + (1. - green), 0., 1.);
	lay(colour, relief, SCREE, p * .4, mix(vec3(.8, .78, .78), vec3(1.05, .98, .88), n1) * tint_scree, foot * loose, .2);
	vec3 turf_ = mix(vec3(.80, .98, .62), vec3(1.42, 1.18, .60), smoothstep(.35, .85, n1 * .7 + n2 * .3)) * (.82 + .36 * n3) * tint_grass;
	lay(colour, relief, layer_grass, p * .42, turf_, hold * (1. - loose) * (1. - map.b), .16);
	lay(colour, relief, MOSS, p * .5 + 7., mix(vec3(.95, 1., .8), vec3(1.25, 1.12, .75), n3) * tint_moss, (max(ledge, foot * map.b) * (.75 + .4 * live.r) + smoothstep(.1, .7, up) * map.b * .35) * green, .2);
	colour = mix(colour, turf.rgb * (.35 + 1.6 * dot(colour, vec3(.33))), turf.a * hold * .7);
	float cold = world.y + 34. * (n1 - .5) + 44. * (country - .5) + 16. * (n2 - .5);
	float snow = smoothstep(snow_from, snow_from + 28., cold - (relief.b - .4) * 22.) * smoothstep(.45, .7, up);
	colour = mix(colour, snow_colour * (.9 + .1 * n2), snow);
	// Dark and slick where waves and streams reach it.
	float damp = max(1. - smoothstep(-.4, .35, world.y + (n3 - .5) * .3), 1. - smoothstep(.0, .9, texture(shore, at).r * 8. - 3. + rise * 1.6));
	colour *= mix(1., .5, damp);
	// Light doesn't reach the foot of a face or the cracks as it does the brow.
	colour *= mix(.72, 1., smoothstep(-.2, 2.2, rise + up));
	vec2 n = (relief.rg * 2. - 1.) * mix(.35, 1.05, close) * (1. - snow * .8);
	vec3 tangent = normalize(abs(facing.y) < .9 ? cross(vec3(0., 1., 0.), facing) : vec3(1., 0., 0.));
	vec3 bitangent = cross(facing, tangent);
	NORMAL = normalize((VIEW_MATRIX * vec4(tangent * n.x + bitangent * n.y + facing * sqrt(max(1. - dot(n, n), .1)), 0.)).xyz);
	ALBEDO = colour * cloud_shade(p) * (1. - wet * .3);
	ROUGHNESS = mix(.94, .45, max(damp, wet * .6));
	SPECULAR = .3;
	AO = mix(1., .5 + .5 * relief.b, .6 * close);
	AO_LIGHT_AFFECT = .3;
}
