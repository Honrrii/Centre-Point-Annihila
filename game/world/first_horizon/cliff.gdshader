// The First Horizon cliff: one painted stone laid from three sides, with moss,
// soil, lichen, wet and snow gathering where they would. Corner colours are baked
// by pipeline/horizon/cliff.py: r open sky, g worn edge, b layer in the rock.
shader_type spatial;

uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray surface_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 rock_color : source_color = vec3(1.);
uniform vec3 moss_color : source_color = vec3(.3, .36, .1);
uniform vec3 plant_wash : source_color = vec3(1.);
uniform float moss = .6;
uniform float growth = 1.;
uniform float snow = 0.;
uniform float damp = 0.;
/** Light that has crossed water, playing over the stone. */
uniform float caustics = 0.;
uniform float clock = 0.;

varying vec3 world;
varying vec3 up_normal;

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

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	up_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

vec4 sides(sampler2D map, vec3 p, vec3 w) {
	return texture(map, p.zy) * w.x + texture(map, p.xz) * w.y + texture(map, p.xy) * w.z;
}

void fragment() {
	vec3 n = normalize(up_normal);
	vec3 w = pow(abs(n), vec3(5.));
	w /= w.x + w.y + w.z;
	vec3 p = vec3(world.x, -world.y, world.z);
	vec3 near = p * .62, broad = p * .17 + .37;

	vec3 fine = sides(relief, near, w).rgb, wide = sides(relief, broad, w).rgb;
	float height = fine.b * .65 + wide.b * .35;
	vec3 c = sides(rock, near, w).rgb;
	vec3 far_c = sides(rock, broad, w).rgb;
	c = mix(c, far_c, .38) * mix(.78, 1.22, wide.b);
	// Bands of older, warmer stone run through the wall.
	float band = smoothstep(.35, .5, COLOR.b) * smoothstep(.95, .75, COLOR.b);
	c *= mix(vec3(.94, .96, 1.04), vec3(1.1, 1., .86), band * (1. - w.y));
	c *= rock_color;
	// Edges rub pale; hollows keep dust and shade.
	c *= mix(.72, 1.0, smoothstep(.25, .6, COLOR.g));
	c = mix(c, c * 1.25 + .03, smoothstep(.62, .95, COLOR.g) * .55);
	float rough = mix(.86, .96, height);

	vec2 q = world.xz;
	float patchy = field(q * .9) * .5 + field(q * 2.3 + 9.) * .3 + field(q * 7.) * .2;
	float walls = field(vec2(world.x + world.z, world.y * 1.6) * 1.4) * .6 + field(vec2(world.x - world.z, world.y) * 5.) * .4;

	// Soil and turf lie in the top's low places.
	float flat_ = smoothstep(.80, .95, n.y);
	float tread = 1. - smoothstep(.55, 1.25, length(q + vec2(.1, .15) * sin(q.yx * 3.)));
	float turf = flat_ * smoothstep(.44, .60, patchy + (.5 - height) * .22 - tread * .22 + smoothstep(1.2, 4., length(q)) * .06) * growth;
	vec3 soil = texture(surface_colour, vec3(q * .55, 13.)).rgb;
	vec3 grass = texture(surface_colour, vec3(q * .45, 12.)).rgb * plant_wash * vec3(1.15, 1., .8);
	vec3 earth = mix(soil * .8, grass, smoothstep(.45, .75, turf));
	c = mix(c, earth, turf);
	rough = mix(rough, 1., turf);

	// Moss: on what faces up, in cracks, and down damp walls.
	float m = smoothstep(.50, .68, mix(walls, patchy, w.y) + n.y * .16 - .06 + (.5 - height) * .34 + (.6 - COLOR.r) * .1) * moss * (1. - turf);
	vec3 green = moss_color * mix(.55, 1.35, field((w.y > .5 ? q : vec2(world.x + world.z, world.y)) * 42.)) * mix(.75, 1.15, height);
	c = mix(c, green, m * .85);
	rough = mix(rough, 1., m);
	// Lichen rosettes.
	vec2 cell = (w.y > .5 ? q : vec2(world.x + world.z, world.y)) * 5.;
	vec2 id = floor(cell), at = fract(cell) - .5 - (vec2(hash(id), hash(id + 7.)) - .5) * .5;
	float r = length(at) + (field(cell * 6.) - .5) * .16;
	float rosette = (1. - smoothstep(.16, .22, r)) * step(.72, hash(id + 3.)) * (1. - m) * (1. - turf) * min(1., moss * 1.6);
	c = mix(c, mix(vec3(.52, .53, .40), vec3(.62, .40, .12), step(.9, hash(id + 5.))) * (.75 + .5 * height), rosette * .7);

	if (damp > 0.) {
		float pool = damp * smoothstep(.62, .42, height + patchy * .25) * flat_;
		c *= mix(1., .62, damp * (1. - turf * .5));
		rough = mix(rough, .32, damp * .7);
		rough = mix(rough, .08, pool);
	}
	if (snow > 0.) {
		float lie = smoothstep(.55, .72, n.y + (patchy - .5) * .35 + (height - .5) * .12 + snow * .22 - .18);
		float trodden = tread * .45;
		lie *= clamp(1. - trodden * smoothstep(.3, .6, height), 0., 1.);
		vec3 white = mix(vec3(.60, .68, .84), vec3(.90, .92, .96), field(q * 3.) * .5 + .5 * COLOR.r);
		lie *= min(1., snow * snow * 2.);  // begins too gently to be noticed
		c = mix(c, white, lie);
		rough = mix(rough, .75, lie);
	}
	if (caustics > 0.) {
		vec2 u = world.xz * 1.6 + world.y * .8;
		float a = field(u + vec2(clock * .35, clock * .2)), b = field(u * 1.3 - vec2(clock * .3, -clock * .25) + 5.);
		c *= 1. + caustics * (pow(1. - abs(a - b), 9.) * 1.5 - .25) * smoothstep(-.1, .7, n.y);
	}

	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = .28;
	// Bend the light by the relief on each side in turn.
	vec3 nx = texture(relief, near.zy).rgb * 2. - 1., ny = texture(relief, near.xz).rgb * 2. - 1., nz = texture(relief, near.xy).rgb * 2. - 1.;
	vec3 bend = vec3(0., -nx.y, nx.x) * w.x + vec3(ny.x, 0., ny.y) * w.y + vec3(nz.x, -nz.y, 0.) * w.z;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + bend * mix(.95, .3, max(max(turf, m), snow * flat_))), 0.)).xyz);
	AO = mix(.25, 1., COLOR.r) * mix(.7, 1., fine.b);
	AO_LIGHT_AFFECT = .45;
}
