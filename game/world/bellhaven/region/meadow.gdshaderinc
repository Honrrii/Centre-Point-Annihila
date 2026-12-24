uniform sampler2D heights : filter_linear, repeat_disable;
uniform sampler2D ground_map : filter_linear, repeat_disable;
uniform sampler2D cover_b : filter_linear, repeat_disable;
uniform sampler2D normals : filter_linear, repeat_disable;
/** Banks baked before the land had finer maps pack them in bytes. */
uniform bool packed_normals = false;
uniform vec4 map_area = vec4(0., 0., 1., 1.);
/** Height below which nothing takes root: the reach of the tide. */
uniform float tide = -.35;
/** Core land is planted by env004: x, z, width, depth. */
uniform vec4 core = vec4(0.);
/** 0 short grass, 1 tall grass, 2 clover, 3-5 flowers, 6 ferns, 7 fallen leaves, 8 crops, 9 the sward itself. */
uniform int habit = 0;

vec2 land_uv(vec2 p) {
	return (p - map_area.xy + .5) / (map_area.zw + 1.);
}

float land_height(vec2 p) {
	return textureLod(heights, land_uv(p), 0.).r;
}

float thrives(vec2 p, float y) {
	vec2 at = land_uv(p);
	if (at.x < .002 || at.y < .002 || at.x > .998 || at.y > .998) return 0.;
	vec4 a = textureLod(ground_map, at, 0.), b = textureLod(cover_b, at, 0.);
	float chance = hash(p * 3.7);
	float bare = max(max(a.r, b.r), a.g);
	if (habit == 8) return step(bare, .45) * step(.4, b.g);
	vec2 c = p - core.xy;
	if (c.x > .4 && c.y > .4 && c.x < core.z - .4 && c.y < core.w - .4) return 0.;
	vec2 n = textureLod(normals, at, 0.).rg;
	if (packed_normals) n = n * 2. - 1.;
	float steep = 1. - sqrt(max(1. - dot(n, n), 0.));
	float room = (1. - smoothstep(.22, .5, max(max(bare, b.g), a.a))) * (1. - smoothstep(.16, .28, steep)) * step(tide, y) * (1. - smoothstep(70., 105., y));
	float woods = a.b;
	float patch = field(p * .09 + float(habit) * 17.), small = field(p * .31 + float(habit) * 5.);
	float want = 1.;
	if (habit == 0) want = mix(1., .45, woods);
	else if (habit == 1) want = smoothstep(.34, .62, patch * .7 + small * .3) * (1. - .75 * woods);
	else if (habit == 2) want = smoothstep(.5, .7, patch) * (1. - woods);
	else if (habit < 6) want = smoothstep(.52, .74, patch * .75 + small * .25) * (1. - .85 * woods);
	else if (habit == 9) want = (1. - .7 * woods) * (.55 + .45 * smoothstep(.3, .5, patch * .5 + small * .5));
	else if (habit == 6) want = woods * smoothstep(.35, .7, patch);
	else want = smoothstep(.3, .8, woods);
	return step(chance, room * want) * (.75 + .5 * hash(p * 1.9 + 4.));
}

/** Stands a plant on the land, or folds it away where it would not grow. */
vec3 root_in_land(vec3 v, vec3 origin, mat4 model) {
	float grown = thrives(origin.xz, origin.y);
	v *= grown;
	return v + inverse(mat3(model)) * vec3(0., origin.y - model[3].y - .02, 0.);
}
