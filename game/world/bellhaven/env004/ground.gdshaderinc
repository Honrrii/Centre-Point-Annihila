// Shared by ground.gdshader (village) and region/region_ground.gdshader.
uniform sampler2DArray surface_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray surface_relief : filter_linear_mipmap_anisotropic, repeat_enable;
/** r cobbles, g trodden soil, b leaf litter, a pebbles. 0.5 is the edge. */
uniform sampler2D ground_map : filter_linear, repeat_disable;
uniform vec4 map_area = vec4(-72.0, -134.0, 92.0, 174.0);
/** 0 dry, 1 soaked: set by the weather. */
global uniform float wet;
uniform float detail_end = 90.0;

const float GRASS = 12., SOIL = 13., COBBLE = 14., LITTER = 15., ROCK = 10.;

varying vec3 world;
varying vec3 world_normal;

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

#ifndef REGION
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
#endif

// Lays one surface over what is there; w is coverage, sharpened by relief.
void lay(inout vec3 colour, inout vec3 relief, float layer, vec2 uv, vec3 tint, float w, float sharp) {
	if (w < .02) return;
	vec3 r = textureGrad(surface_relief, vec3(uv, layer), dFdx(uv), dFdy(uv)).rgb;
	float k = smoothstep(.5 - sharp, .5 + sharp, w + (r.b - relief.b) * .3);
	if (k < .01) return;
	vec3 c = textureGrad(surface_colour, vec3(uv, layer), dFdx(uv), dFdy(uv)).rgb * tint;
	colour = mix(colour, c, k);
	relief = mix(relief, r, k);
}

#ifdef REGION
#include "../region/region_ground.gdshaderinc"
#define EARTH earth
#define PAVING paving
#define BARE_FROM bare_from
#define SNOW_FROM snow_from
#else
#define EARTH 1.
#define PAVING 1.
#define BARE_FROM 52.
#define SNOW_FROM 104.
#endif

void fragment() {
	vec2 p = world.xz;
	vec3 facing = world_normal;
	float away = length(VERTEX);
	float close = 1. - smoothstep(detail_end * .4, detail_end, away);
	vec2 at = (p - map_area.xy) / map_area.zw;
	float inside = step(0., at.x) * step(at.x, 1.) * step(0., at.y) * step(at.y, 1.);
	vec4 map = texture(ground_map, clamp(at, 0., 1.)) * inside;
#ifdef REGION
	vec4 more = texture(cover_b, clamp(at, 0., 1.)) * inside;
	facing = region_normal(at, inside, world_normal);
	// A sheer drop spans one metre of the map: there the face itself says how
	// steep it is, or turf and snow would hang down it in teeth.
	vec3 face = normalize(cross(dFdy(world), dFdx(world)));
	face *= face.y < 0. ? -1. : 1.;
	float sheer = far_land ? 0. : smoothstep(.46, .66, 1. - face.y) * (1. - smoothstep(150., 270., away));
	facing = normalize(mix(facing, face, sheer * .8));
#endif
	float n1 = field(p * .09), n2 = field(p * .43 + 9.), n3 = field(p * 1.9 + 3.);
	float steep = 1. - facing.y;

	// Grass: two scales so the tile never shows, then broad meadow colour.
	vec2 uv = p * .42;
	vec3 colour = texture(surface_colour, vec3(uv, GRASS)).rgb;
	vec3 relief = texture(surface_relief, vec3(uv, GRASS)).rgb;
	vec3 wide = texture(surface_colour, vec3(mat2(vec2(.8, .6), vec2(-.6, .8)) * p * .11, GRASS)).rgb;
	colour = mix(wide, colour, .35 + .4 * close);
	vec3 mood = mix(vec3(.80, .98, .62), vec3(1.42, 1.18, .60), smoothstep(.35, .85, n1 * .7 + n2 * .3));
	mood = mix(mood, vec3(.62, .84, .60), smoothstep(.62, .3, n2) * .55);
	colour *= mood * (.82 + .36 * n3);
#ifdef REGION
	colour = mix(colour, turf.rgb * (.35 + 1.6 * dot(colour, vec3(.33))) * (.8 + .4 * n2), turf.a);
#endif

	// Woods on the far hills are carried by darker, cooler ground.
	float woods = smoothstep(.5, .68, field(p * .016 + 4.) * .7 + n1 * .3) * smoothstep(60., 160., away);
	colour = mix(colour, colour * vec3(.42, .56, .5), woods);

	vec3 pale = vec3(1.25, 1.12, .92);
#ifdef REGION
	pale *= sand;
	// Open shores: sand from the low-water mark to where the first plants hold.
	lay(colour, relief, SOIL, p * .7 + 3., pale * 1.25, (smoothstep(beach.y, beach.x, world.y + (n1 - .5) * 1.6) - .02) * smoothstep(.34, .16, steep), .2);
#endif
	lay(colour, relief, LITTER, p * .5, vec3(1.05), map.b * .85 + (n2 - .5) * .5, .22);
	lay(colour, relief, SOIL, p * .36, vec3(1.18, 1.05, .9) * EARTH, map.g + (n3 - .5) * .28, .16);
	lay(colour, relief, SOIL, p * .7 + 3., pale * 1.15, map.a + (n3 - .5) * .25, .14);
#ifdef REGION
	plough(colour, relief, p, more, n2, n3, close);
	lay(colour, relief, FLAG, p * .3, mix(vec3(.98, .92, .82), vec3(1.12, 1.08, 1.), n2) * paving, more.r + (n3 - .5) * .1, .07);
#endif
	lay(colour, relief, COBBLE, p * .47, mix(vec3(.62, .57, .52), vec3(.86, .78, .66), n2) * (.9 + .2 * n1) * PAVING, map.r + (n3 - .5) * .12, .08);

	// Bare rock where it is steep or high; planar on its own face.
	float bare = smoothstep(.2, .36, steep + (n2 - .5) * .14) + smoothstep(BARE_FROM, BARE_FROM + 32., world.y + 26. * (n1 - .5));
#ifdef REGION
	bare *= 1. - paved * smoothstep(.4, .7, max(max(more.r, map.r), map.g * .8));
#endif
	if (bare > .02) {
		// Two side projections and one from above, blended so no seam shows.
		float tile = away > 120. ? .035 : .24;  // painted rock never shows its repeat from afar
		vec3 side = pow(abs(facing) * vec3(1., .8, 1.), vec3(5.));
		side /= side.x + side.y + side.z;
		vec3 stone = vec3(0.), bump = vec3(0.);
		vec2 planes[3] = {world.zy, world.xz, world.xy};
#ifdef REGION
		// The same faces twice over: whole buttresses, and the breaks on them near by.
		float near_ = 1. - smoothstep(90., 210., away);
		planes[0] *= vec2(.72, 1.);  // rock lies in long beds
		planes[2] *= vec2(.72, 1.);
		tile = .17;
#endif
		for (int i = 0; i < 3; i++) {
			if (side[i] < .04) continue;
			vec2 ruv = planes[i] * tile;
#ifdef REGION
			vec2 far_uv = planes[i] * .031 + .37;
			vec3 broad = textureGrad(surface_colour, vec3(far_uv, ROCK), dFdx(far_uv), dFdy(far_uv)).rgb;
			vec3 broad_bump = textureGrad(surface_relief, vec3(far_uv, ROCK), dFdx(far_uv), dFdy(far_uv)).rgb;
			if (near_ < .01) {
				stone += side[i] * broad;
				bump += side[i] * broad_bump;
				continue;
			}
			vec3 fine = textureGrad(surface_colour, vec3(ruv, ROCK), dFdx(ruv), dFdy(ruv)).rgb;
			vec3 fine_bump = textureGrad(surface_relief, vec3(ruv, ROCK), dFdx(ruv), dFdy(ruv)).rgb;
			stone += side[i] * mix(broad, fine * (.45 + broad * 2.2), near_);
			bump += side[i] * mix(broad_bump, vec3((fine_bump.rg + broad_bump.rg) * .5, fine_bump.b), near_);
			continue;
#endif
			stone += side[i] * textureGrad(surface_colour, vec3(ruv, ROCK), dFdx(ruv), dFdy(ruv)).rgb;
			bump += side[i] * textureGrad(surface_relief, vec3(ruv, ROCK), dFdx(ruv), dFdy(ruv)).rgb;
		}
#ifdef REGION
		stone = strata(stone, world, n2) * stone_tint;
#endif
		float k = smoothstep(.3, .7, min(bare, 1.) + (bump.b - relief.b) * .3);
		colour = mix(colour, stone * vec3(1.05, 1.04, 1.02), k);
		relief = mix(relief, bump, k);
	}
	float snow = smoothstep(SNOW_FROM, SNOW_FROM + 22., world.y + 30. * (n1 - .5) + 14. * (n2 - .5)) * smoothstep(.62, .4, steep);
	colour = mix(colour, vec3(.82, .87, .93), snow);

	// Worn, muddy hollows on the cobbles, and damp ground by the water.
	float trod = smoothstep(.45, .8, map.r);
	colour *= 1. - .22 * trod * smoothstep(.52, .8, n1 * .5 + n2 * .5);
	float moist = 1. - smoothstep(-.5, -.12, world.y);
#ifdef REGION
	// The same beside streams and tarns: wet stones, then moss a little higher.
	float dry = mix(5., texture(shore, clamp(at, 0., 1.)).r * 8. - 3., inside) + (n3 - .5) * .7;
	colour = mix(colour, colour * vec3(.62, .82, .44) + vec3(.0, .012, .0), smoothstep(3.4, .9, dry) * smoothstep(-.2, .5, dry) * (.35 + .5 * n2) * (1. - snow));
	moist = max(moist, 1. - smoothstep(.1, .75, dry));
#endif
	colour *= mix(1., .55, moist * inside);
	// Below the surface the bed goes green and quiet.
	colour = mix(colour, vec3(.05, .13, .11), smoothstep(-.6, -2.6, world.y) * .8);

	vec2 n = (relief.rg * 2. - 1.) * mix(.35, 1.05, close) * (1. - snow);
	vec3 tangent = normalize(vec3(1., -facing.x / max(facing.y, .2), 0.));
	vec3 bitangent = normalize(cross(tangent, facing));
	vec3 bent = normalize(tangent * n.x + bitangent * n.y + facing * sqrt(max(1. - dot(n, n), .1)));
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.)).xyz);
	ALBEDO = colour;
	ROUGHNESS = mix(.96, .5, max(moist * inside * step(-.9, world.y), .35 * trod * (1. - relief.b)));
	SPECULAR = .3;
	if (wet > .001) {
		// Puddles gather in the joints and hollows of hard ground first.
		float hard = map.r + map.g * .6;
#ifdef REGION
		hard += more.r;
#endif
		hard = clamp(hard, 0., 1.);
		float pool = smoothstep(.5, .72, n1 * .45 + n2 * .35 + (1. - relief.b) * .3) * hard * smoothstep(.35, 1., wet) * smoothstep(.2, .04, steep);
		ALBEDO *= 1. - wet * (.2 + .16 * hard) - pool * .18;
		ROUGHNESS = mix(mix(ROUGHNESS, .55, wet * .6), .08, pool);
		SPECULAR = mix(.3, .6, pool);
		NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(facing, 0.)).xyz), pool * .9));
	}
	AO = mix(1., .5 + .5 * relief.b, .6 * close);
	AO_LIGHT_AFFECT = .3;
}
