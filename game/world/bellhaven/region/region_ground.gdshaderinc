// The region's additions to env004/ground.gdshaderinc.
uniform sampler2D heights : filter_nearest, repeat_disable;
uniform sampler2D normals : filter_linear_mipmap, repeat_disable;
/** r pale paving, g ploughed field, b furrow direction (half turns), a crop. */
uniform sampler2D cover_b : filter_linear, repeat_disable;
/** 0 to 1 from 3 m inside fresh water to 5 m outside it. */
uniform sampler2D shore : filter_linear, repeat_disable;
/** The land beyond the region carries its own shape. */
uniform bool far_land = false;
// Another land's own ground (RegionBank.look.ground). As they stand here they are Bellhaven's.
/** What the turf leans towards, and how far. */
uniform vec4 turf : source_color = vec4(0.);
uniform vec3 earth = vec3(1.);
uniform vec3 sand = vec3(1.);
uniform vec3 stone_tint = vec3(1.);
/** Heights between which sand gives way to turf; as they stand, no sand. */
uniform vec2 beach = vec2(-900., -899.);
uniform float bare_from = 52.;
/** How far paving keeps bare rock off itself where the whole land is bare. */
uniform float paved = 0.;
uniform vec3 paving = vec3(1.);
/** Moss on the ledges of bare rock. */
uniform float mossy = 1.;
uniform float snow_from = 104.;

const float FLAG = 17., FURROW = 22.;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	if (!far_land) {
		// Tiles are flat grids; UV.x is how far a corner hangs below as a skirt.
		world.y = texelFetch(heights, ivec2(round(world.xz - map_area.xy)), 0).r - UV.x;
		VERTEX.y = world.y - MODEL_MATRIX[3].y;
		vec2 n = textureLod(normals, (world.xz - map_area.xy + .5) / (map_area.zw + 1.), 0.).rg * 2. - 1.;
		NORMAL = vec3(n.x, sqrt(max(1. - dot(n, n), .02)), n.y);
	}
	world_normal = NORMAL;
}

vec3 region_normal(vec2 at, float inside, vec3 rough) {
	if (far_land) return normalize(rough);
	vec2 n = texture(normals, at).rg * 2. - 1.;
	return normalize(vec3(n.x, sqrt(max(1. - dot(n, n), .02)), n.y));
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

/** Cliffs read as beds of rock: broad warm and cool bands, shadowed where they part, green on the ledges. */
vec3 strata(vec3 stone, vec3 at, float n2) {
	float bed = at.y * .13 + 3.4 * field(at.xz * .017) + .5 * n2;
	float band = field(vec2(floor(bed) * 7.3, 2.)), within = fract(bed);
	vec3 hue = mix(vec3(.70, .60, .53), vec3(1.16, 1.02, .86), band);
	hue = mix(hue, vec3(.84, .82, .86), field(at.xz * .013 + 9.) * .6);
	float part = smoothstep(.0, .1, within) * smoothstep(1., .82, within);
	float grime = field(vec2(at.x + at.z, at.y * .16) * .32);
	stone *= hue * mix(.8, 1.04, part) * (.78 + .44 * grime);
	return mix(stone, vec3(.16, .2, .06), smoothstep(.62, .9, grime * .6 + (1. - part) * .5) * .5 * mossy);
}
