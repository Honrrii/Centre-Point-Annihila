// The region's additions to env004/ground.gdshaderinc.
uniform sampler2D heights : filter_nearest, repeat_disable;
uniform sampler2D normals : filter_linear_mipmap, repeat_disable;
/** r pale paving, g ploughed field, b furrow direction (half turns), a crop. */
uniform sampler2D cover_b : filter_linear, repeat_disable;
/** 0 to 1 from 3 m inside fresh water to 5 m outside it. */
uniform sampler2D shore : filter_linear, repeat_disable;
/** The land beyond the region carries its own shape. */
uniform bool far_land = false;
/** r moisture, g loose stone, b dry upland turf, a mud. */
uniform sampler2D cover_c : filter_linear, repeat_disable, hint_default_transparent;
/** Which way the far land faces; b its hollows (over .5) and ridges. */
uniform sampler2D far_normals : filter_linear_mipmap, repeat_disable;
uniform vec4 far_area = vec4(0., 0., 1., 1.);
/** Metres seen before each detail of the land has melted into the next (region_land.gd). */
uniform vec3 melt = vec3(70., 160., 330.);
// Another land's own ground (RegionBank.look.ground). As they stand here they are Bellhaven's.
/** What the turf leans towards, and how far. */
uniform vec4 turf : source_color = vec4(0.);
uniform vec3 earth = vec3(1.);
uniform vec3 sand = vec3(1.);
uniform vec3 stone_tint = vec3(1.);
/** Heights between which sand gives way to turf; as they stand, no sand. */
uniform vec2 beach = vec2(-900., -899.);
/** Metres up where bare stone begins, and where snow does. */
uniform float bare_from = 56.;
uniform float snow_from = 104.;
/** 1 where the whole land is bare: rock also lies open on level ground, and paving keeps it off itself. */
uniform float paved = 0.;
uniform vec3 paving = vec3(1.);
/** Moss on the ledges of bare rock. */
uniform float mossy = 1.;

// What a land is made of. RegionBank.look may give any of these other values.
group_uniforms look;
uniform vec3 tint_grass = vec3(1.);
uniform vec3 tint_heath = vec3(1.);
uniform vec3 tint_scree = vec3(1.);
uniform vec3 tint_moss = vec3(1.);
uniform vec3 snow_colour = vec3(.82, .87, .93);
uniform float layer_grass = 12.;
uniform float layer_soil = 13.;
uniform float layer_rock = 10.;
uniform float layer_cliff = 30.;
uniform float layer_sand = 27.;
group_uniforms;

/** Banks baked before the land had finer maps: normals packed in bytes, no far map. */
uniform bool packed_normals = false;
uniform bool far_mapped = true;

const float FLAG = 17., FURROW = 22., MOSS = 24., SCREE = 25., MUD = 26., HEATH = 28., CLOVER = 29., NEEDLES = 31.;

#include "turf.gdshaderinc"

#ifndef ROCK_PIECE
float raised(ivec2 at) {
	return texelFetch(heights, at, 0).r;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	if (!far_land) {
		// Tiles are flat grids; UV.x is how far a corner hangs below as a skirt,
		// UV.y the metres between corners.
		ivec2 at = ivec2(round(world.xz - map_area.xy));
		float y = raised(at);
		int gap = int(UV.y + .5);
		if (gap > 0 && gap < 8) {
			// Corners the next coarser grid lacks slide onto its surface before it
			// takes over, so nothing ever jumps.
			ivec2 odd = (at / gap) % 2;
			if (odd.x + odd.y > 0) {
				float end = gap == 1 ? melt.x : gap == 2 ? melt.y : melt.z;
				float k = smoothstep(end * .6, end * .9, distance(world.xz, MAIN_CAM_INV_VIEW_MATRIX[3].xz));
				if (k > 0.) {
					ivec2 off = odd.x * odd.y == 1 ? ivec2(gap, -gap) : odd * gap;
					y = mix(y, .5 * (raised(at + off) + raised(at - off)), k);
				}
			}
		}
		world.y = y - UV.x;
		VERTEX.y = world.y - MODEL_MATRIX[3].y;
		vec2 n = textureLod(normals, (world.xz - map_area.xy + .5) / (map_area.zw + 1.), 0.).rg;
		if (packed_normals) n = n * 2. - 1.;
		NORMAL = vec3(n.x, sqrt(max(1. - dot(n, n), .02)), n.y);
	}
	world_normal = NORMAL;
}

/** The land's own direction here, and in w how sheltered it lies (1) or exposed (0). */
vec4 region_normal(vec2 p, vec2 at) {
	if (far_land) {
		if (!far_mapped) return vec4(normalize(world_normal), .5);
		vec3 t = texture(far_normals, (p - far_area.xy) / far_area.zw).rgb;
		vec2 n = t.rg * 2. - 1.;
		return vec4(normalize(vec3(n.x, sqrt(max(1. - dot(n, n), .02)), n.y)), t.b);
	}
	vec3 t = texture(normals, at).rgb;
	if (packed_normals) t = vec3(t.rg * 2. - 1., .5);
	return vec4(normalize(vec3(t.r, sqrt(max(1. - dot(t.rg, t.rg), .02)), t.g)), t.b);
}

/** Field soil under its crop; from afar the crop's own colour closes over it. */
void plough(inout vec3 colour, inout vec3 relief, vec2 p, vec4 more, float n2, float n3, float close) {
	if (more.g < .02) return;
	float a = more.b * PI;
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
	lay(colour, relief, FURROW, q * .33, vec3(1.02, .92, .8), more.g + (n3 - .5) * .2, .1);
	int crop = int(more.a * 8. + .5);
	vec3 ripe = crop == 1 ? vec3(.74, .53, .19) : crop == 2 ? vec3(.70, .47, .07) : crop == 3 ? vec3(.17, .27, .10)
			: crop == 4 ? vec3(.26, .22, .06) : crop == 6 ? vec3(.24, .25, .42) : vec3(.0);
	if (crop == 5 || crop == 0) return;
	float rows = .7 + .3 * sin(q.x * 6.2831 / 1.);
	colour = mix(colour, ripe * (.8 + .4 * n2) * mix(1., rows, close), smoothstep(.4, .8, more.g) * mix(.75, .25, close));
}

#endif

/** One face of the rock: whole buttresses, and near by the breaks on them. */
void face_of_rock(inout vec3 stone, inout vec3 bump, vec2 q, float k, float near) {
	vec2 w = q * vec2(.030, .034) + .37;
	vec3 broad = textureGrad(surface_colour, vec3(w, layer_cliff), dFdx(w), dFdy(w)).rgb;
	vec3 broad_bump = textureGrad(surface_relief, vec3(w, layer_cliff), dFdx(w), dFdy(w)).rgb;
	if (near < .01) {
		stone += k * broad;
		bump += k * broad_bump;
		return;
	}
	vec2 u = q * vec2(.125, .15);
	vec3 fine = textureGrad(surface_colour, vec3(u, layer_rock), dFdx(u), dFdy(u)).rgb;
	vec3 fine_bump = textureGrad(surface_relief, vec3(u, layer_rock), dFdx(u), dFdy(u)).rgb;
	// Within a few steps, the grain of the stone itself.
	vec2 grain = abs(dFdx(q)) + abs(dFdy(q));
	float tight = 1. - smoothstep(.006, .022, max(grain.x, grain.y));
	if (tight > .01) {
		vec2 v = mat2(vec2(.8, .6), vec2(-.6, .8)) * q * .61;
		vec3 speck = textureGrad(surface_colour, vec3(v, layer_rock), dFdx(v), dFdy(v)).rgb;
		vec3 speck_bump = textureGrad(surface_relief, vec3(v, layer_rock), dFdx(v), dFdy(v)).rgb;
		fine *= mix(1., .35 + 2.1 * dot(speck, vec3(.33)) / max(dot(fine, vec3(.33)) + .12, .1) * .55, tight * .75);
		fine_bump = mix(fine_bump, vec3((fine_bump.rg + speck_bump.rg) * .5, fine_bump.b * .5 + speck_bump.b * .5), tight * .8);
	}
	stone += k * mix(broad, fine * (.38 + broad * 1.7), near * .8);
	bump += k * mix(broad_bump, vec3((fine_bump.rg + broad_bump.rg) * .5, fine_bump.b * .6 + broad_bump.b * .4), near);
}

/** Beds of warmer and cooler stone, wide enough to follow along a mountain. */
vec3 strata(vec3 stone, vec3 at) {
	float bed = at.y * .045 + 3. * field(at.xz * .009) + .6 * field(at.xz * .05);
	float band = mix(field(vec2(floor(bed) * 7.3, 2.)), field(vec2(floor(bed) * 7.3 + 7.3, 2.)), smoothstep(.8, 1., fract(bed)));
	vec3 hue = mix(vec3(.74, .72, .74), vec3(1.14, 1.04, .90), band);
	return stone * mix(hue, vec3(.9, .9, .96), field(at.xz * .013 + 9.) * .5) * (.86 + .28 * field(vec2(at.x + at.z, at.y * .2) * .12));
}

#ifndef ROCK_PIECE
void fragment() {
	vec2 p = world.xz;
	float away = length(VERTEX);
	float close = 1. - smoothstep(detail_end * .4, detail_end, away);
	vec2 at = (p - map_area.xy + .5) / (map_area.zw + 1.);
	float inside = step(0., at.x) * step(at.x, 1.) * step(0., at.y) * step(at.y, 1.);
	at = clamp(at, 0., 1.);
	vec4 map = texture(ground_map, at) * inside;
	vec4 more = texture(cover_b, at) * inside;
	vec4 live = texture(cover_c, at) * inside;
	vec4 lie = region_normal(p, at);
	vec3 facing = lie.xyz;
	// A sheer drop spans one metre of the map: there the face itself says how
	// steep it is, or turf and snow would hang down it in teeth.
	vec3 face = cross(dFdy(world), dFdx(world));
	face = dot(face, face) > 1e-20 ? normalize(face) : facing;  // a sliver has no face, and one such pixel would bloom
	face *= face.y < 0. ? -1. : 1.;
	float sheer = far_land ? 0. : smoothstep(.46, .66, 1. - face.y) * (1. - smoothstep(150., 270., away));
	facing = normalize(mix(facing, face, sheer * .8));

	float n1 = field(p * .09), n2 = field(p * .43 + 9.), n3 = field(p * 1.9 + 3.);
	float country = field(p * .0135 + 2.);  // whole hillsides lean one way or the other
	float steep = 1. - facing.y;
	if (far_land) {  // nothing is written down out there: it follows from the shape
		live.r = smoothstep(.5, .8, lie.w + (n1 - .5) * .1) * .7;
		live.b = smoothstep(30., 90., world.y + 50. * (country - .5)) * .9;
		live.g = smoothstep(.22, .34, steep) * .5;
	}

	// Grass: two scales so the tile never shows, then broad meadow colour.
	vec2 uv = p * .42;
	vec3 colour = texture(surface_colour, vec3(uv, layer_grass)).rgb;
	vec3 relief = texture(surface_relief, vec3(uv, layer_grass)).rgb;
	vec3 wide = texture(surface_colour, vec3(mat2(vec2(.8, .6), vec2(-.6, .8)) * p * .11, layer_grass)).rgb;
	colour = mix(wide, colour, .35 + .4 * close);
	vec3 mood = turf_mood(n1, n2, country, live.r + live.b);
	colour *= mood * (.82 + .36 * n3) * tint_grass;

	colour = mix(colour, turf.rgb * (.35 + 1.6 * dot(colour, vec3(.33))) * (.8 + .4 * n2), turf.a);

	// Lush where water lingers, straw and heather where the wind dries the ground.
	vec3 heath = mix(vec3(1.), vec3(1.12, .94, .78), n1) * tint_heath;
	lay(colour, relief, HEATH, p * .31, heath, live.b * 1.05 + (n1 - .5) * .7 + (n3 - .5) * .15, .2);
	lay(colour, relief, CLOVER, p * .55, vec3(.98, .96, .86) * tint_grass, live.r * .8 + (n2 - .5) * .7 - live.b * .5 - .06, .16);

	// Woods on the far hills are carried by darker, cooler ground.
	float woods = smoothstep(.5, .68, field(p * .016 + 4.) * .7 + n1 * .3) * smoothstep(60., 160., away) * smoothstep(150., 90., world.y);
	colour = mix(colour, colour * vec3(.42, .56, .5), woods);

	// The floor of the woods: leaves below, needles higher up, moss in the damp.
	float needles = smoothstep(26., 48., world.y + 22. * (n1 - .5));
	lay(colour, relief, LITTER, p * .5, vec3(1.05), map.b * .85 * (1. - needles) + (n2 - .5) * .5, .22);
	lay(colour, relief, NEEDLES, p * .46, vec3(1.02, .96, .9), map.b * .85 * needles + (n2 - .5) * .5, .22);
	lay(colour, relief, MOSS, p * .5 + 7., mix(vec3(.95, 1., .8), vec3(1.25, 1.12, .75), n3) * tint_moss, map.b * live.r * 1.5 + (n1 - .5) * .8 + (n3 - .5) * .2, .16);

	// Trodden ground: turf wears thin and pale first, then breaks up into crumbs of soil.
	float worn = map.g + (n2 - .5) * .34 * smoothstep(.0, .2, map.g) * smoothstep(1., .6, map.g);
	colour *= mix(vec3(1.), vec3(1.2, 1.02, .74) * (.86 + .24 * n3), smoothstep(.04, .3, worn) * .8);
	lay(colour, relief, layer_soil, p * .36, vec3(1.18, 1.05, .9) * earth * (.86 + .28 * n1), worn + (n3 - .5) * .42, .22);
	lay(colour, relief, SCREE, p * .8, vec3(.92, .84, .74) * earth * tint_scree, (smoothstep(.2, .45, worn) - smoothstep(.5, .85, worn)) * smoothstep(.5, .75, n1 * .5 + n2 * .5) * .75 + (n3 - .5) * .5, .2);
	lay(colour, relief, MUD, p * .3, vec3(1.06, .98, .9) * earth, live.a + (n2 - .5) * .5, .14);
	// Open shores: sand from the low-water mark to where the first plants hold.
	lay(colour, relief, layer_sand, p * .3, vec3(.96) * sand, (smoothstep(beach.y, beach.x, world.y + (n1 - .5) * 1.6) - .02) * smoothstep(.34, .16, steep) + (n3 - .5) * .1, .2);
	// Fresh water: sand by it, shingle where it is rougher.
	float bar = map.a * smoothstep(2.1, .7, world.y + (n1 - .5) * 1.4);
	lay(colour, relief, SCREE, p * .52, vec3(1.02, .97, .9) * tint_scree, map.a * 1.1 + (n3 - .5) * .3, .16);
	lay(colour, relief, layer_sand, p * .3, vec3(.96) * sand, bar * smoothstep(.7, .35, n1 * .6 + n2 * .4) * 1.4 + (n3 - .5) * .2, .2);
	plough(colour, relief, p, more, n2, n3, close);
	lay(colour, relief, FLAG, p * .3, mix(vec3(.98, .92, .82), vec3(1.12, 1.08, 1.), n2) * paving, more.r + (n3 - .5) * .1, .07);
	lay(colour, relief, COBBLE, p * .47, mix(vec3(.62, .57, .52), vec3(.86, .78, .66), n2) * (.9 + .2 * n1) * paving, map.r + (n3 - .5) * .12, .08);

	// Bare rock where it is steep or high, with its own rubble round it.
	float bare = smoothstep(.2, .36, steep + (n2 - .5) * .12) + smoothstep(bare_from, bare_from + 44., world.y + 40. * (n1 - .5) + 30. * (country - .5)) * mix(smoothstep(.02, .14, steep + (n2 - .5) * .06), 1., paved);
	bare *= 1. - paved * smoothstep(.4, .7, max(max(more.r, map.r), map.g * .8));
	float loose = max(live.g, smoothstep(.10, .22, steep + (n2 - .5) * .1) * smoothstep(.0, .5, live.g + live.b * .4 + (n1 - .4)) * .8);
	lay(colour, relief, SCREE, p * .4, mix(vec3(.8, .78, .78), vec3(1.05, .98, .88), n1) * tint_scree, loose * (1. - max(map.r, more.r)) + (n3 - .5) * .35, .2);
	if (bare > .02) {
		float near = 1. - smoothstep(70., 190., away);
		vec3 side = pow(abs(facing) * vec3(1., .8, 1.), vec3(5.));
		side /= side.x + side.y + side.z;
		vec3 stone = vec3(0.), bump = vec3(0.);
		if (side.x > .04) face_of_rock(stone, bump, world.zy, side.x, near);
		if (side.y > .04) face_of_rock(stone, bump, world.xz, side.y, near);
		if (side.z > .04) face_of_rock(stone, bump, world.xy, side.z, near);
		stone = strata(stone, world) * stone_tint;
		// Moss and turf keep a hold where the face leans back.
		float hold = smoothstep(.62, .86, facing.y + (bump.b - .5) * .3 + (n2 - .5) * .3) * smoothstep(bare_from + 50., bare_from - 10., world.y);
		stone = mix(stone, vec3(.17, .20, .07) * (.6 + .8 * n3) * tint_moss, hold * .55 * mossy);
		float k = smoothstep(.3, .7, min(bare, 1.) + (bump.b - relief.b) * .45);
		colour = mix(colour, stone * vec3(1.05, 1.04, 1.02), k);
		relief = mix(relief, bump, k);
	}
	// Snow lies in the hollows first and slides off what is steep.
	float cold = world.y + 34. * (n1 - .5) + 44. * (country - .5) + 16. * (n2 - .5) + (lie.w - .5) * 60.;
	float snow = smoothstep(snow_from, snow_from + 28., cold - (relief.b - .4) * 22.) * smoothstep(.56, .3, steep + (relief.b - .5) * .14);
	colour = mix(colour, snow_colour * (.9 + .1 * n2), snow);

	// Worn, muddy hollows on the cobbles, and damp ground by the water.
	float trod = smoothstep(.45, .8, map.r);
	colour *= 1. - .22 * trod * smoothstep(.52, .8, n1 * .5 + n2 * .5);
	float moist = 1. - smoothstep(-.5, -.12, world.y);
	// The same beside streams and tarns: wet stones, then moss a little higher.
	float dry = mix(5., texture(shore, at).r * 8. - 3., inside) + (n3 - .5) * .7;
	colour = mix(colour, colour * vec3(.62, .82, .44) + vec3(.0, .012, .0), smoothstep(3.4, .9, dry) * smoothstep(-.2, .5, dry) * (.35 + .5 * n2) * (1. - snow));
	moist = max(moist, 1. - smoothstep(.1, .75, dry));
	colour *= mix(1., .55, moist * inside);
	// Below the surface the bed goes green and quiet.
	colour = mix(colour, vec3(.05, .13, .11), smoothstep(-.6, -2.6, world.y) * .8);
	// Hollows gather shade and ridges catch the sky, which is what makes a hill read as round.
	float shelter = (lie.w - .5) * (far_land ? 1.1 : .8);
	colour *= 1. - shelter * (1. - .6 * snow);

	vec2 n = (relief.rg * 2. - 1.) * mix(.35, 1.05, close) * (1. - snow * .8);
	vec3 tangent = normalize(vec3(1., -facing.x / max(facing.y, .2), 0.));
	vec3 bitangent = normalize(cross(tangent, facing));
	vec3 bent = normalize(tangent * n.x + bitangent * n.y + facing * sqrt(max(1. - dot(n, n), .1)));
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.)).xyz);
	ALBEDO = colour * cloud_shade(p);
	ROUGHNESS = mix(.96, .5, max(moist * inside * step(-.9, world.y), max(.35 * trod, .5 * smoothstep(.45, .7, live.a)) * (1. - relief.b)));
	SPECULAR = .3;
	if (wet > .001) {
		// Puddles gather in the joints and hollows of hard ground first.
		float hard = clamp(map.r + map.g * .6 + more.r, 0., 1.);
		float pool = smoothstep(.5, .72, n1 * .45 + n2 * .35 + (1. - relief.b) * .3) * hard * smoothstep(.35, 1., wet) * smoothstep(.2, .04, steep);
		ALBEDO *= 1. - wet * (.2 + .16 * hard) - pool * .18;
		ROUGHNESS = mix(mix(ROUGHNESS, .55, wet * .6), .08, pool);
		SPECULAR = mix(.3, .6, pool);
		NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(facing, 0.)).xyz), pool * .9));
	}
	AO = mix(1., .5 + .5 * relief.b, .6 * close);
	AO_LIGHT_AFFECT = .3;
}
#endif
