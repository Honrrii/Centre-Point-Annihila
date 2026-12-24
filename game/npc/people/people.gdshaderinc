// The townspeople's look: the same brushed light as Liora's shader
// (character/painted_figure.gdshaderinc), but one material for everybody.
//
// The texture array holds (value, trim, accent), and the colours come with the
// mesh: CUSTOM0 main, CUSTOM1 trim, CUSTOM2 accent. COLOR = living tissue,
// metal, baked occlusion, layer / 128.
uniform sampler2DArray paint : filter_linear_mipmap, repeat_enable;
// Bare faces, painted in full colour at twice the size: for each of three faces its
// colour as a share of the skin's own, then masks for lips, hair and gloss. See
// pipeline/blender/characters/kit/skins.py.
uniform sampler2DArray skin : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float skin_first = -10.0; // layer of the first of those faces
uniform float limbs_layer = -10.0; // bare arms and legs of the same people
uniform float hair_layer = -10.0;
uniform vec4 wet = vec4(-10.0); // three layers of wet skin and polished horn, and how they shine
uniform vec4 flame = vec4(-10.0); // layers of burning feathers and hair, and how much light each gives at its ends
uniform vec3 shade_tint = vec3(0.42, 0.27, 0.40);
uniform vec3 turn_color : source_color = vec3(0.52, 0.12, 0.10);
// What a face carries over its own paint. marks_on: layer of this head, first
// layer of its marks, how many layers (0: none), years. The masks of layer n are
// weighed by the n-th vec3.
instance uniform vec4 marks_on = vec4(-1.0, 0.0, 0.0, 0.0);
instance uniform vec3 marks_a = vec3(0.0);
instance uniform vec3 marks_b = vec3(0.0);
instance uniform vec3 marks_c = vec3(0.0);
instance uniform vec3 marks_d = vec3(0.0);
instance uniform vec3 marks_e = vec3(0.0);
// Hair painted where it grows from the skin: its colour, and how far down it starts
// (0 none, 0.5 at the natural hairline).
instance uniform vec4 marks_roots : source_color = vec4(0.0);
instance uniform vec4 marks_ink : source_color = vec4(0.10, 0.16, 0.22, 1.0);
#ifdef UNDEAD
// 0 living to 1 bare bone; see DecayProfile for what each value looks like.
instance uniform float decay : hint_range(0.0, 1.0) = 0.0;
instance uniform vec4 flesh_tint : source_color = vec4(0.46, 0.52, 0.50, 1.0);
instance uniform vec4 socket_light : source_color = vec4(0.25, 0.95, 0.85, 1.0);
// Decay at which skin begins to open, wear of cloth, loss of hair.
instance uniform vec4 undead_course = vec4(0.45, 0.55, 0.25, 0.0);
#endif

varying flat vec3 main_color;
varying flat vec4 ring_color; // round the iris; a is 0 where there is none
varying flat vec3 trim_color;
varying flat vec3 accent_color;
varying flat float layer;
varying float brush;
varying float metal;
varying float even;
varying float gloss; // wet lips, lids and the shine on a nose
varying float strands; // 1 where the surface is hair or fur, lit along its strands
varying vec3 along;
#ifdef UNDEAD
varying flat int kind;
#endif

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float value_noise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}

// Freckles, scars, ink and years laid over a face, before the brushwork of light.
vec3 marked(vec3 col, inout vec3 tex, vec2 uv, vec3 dark_color) {
	vec3 a = texture(paint, vec3(uv, marks_on.y)).rgb * marks_a;
	if (marks_on.z < 3.0) { // fur, scales and feathers: stripes, spots, an old wound
		if (marks_on.z > 1.5) { // dragonborn: a second row of scales, tinted rims, specks like stars
			vec3 more = texture(paint, vec3(uv, marks_on.y + 1.0)).rgb;
			tex.r = clamp(tex.r + (more.g - 0.50) * marks_b.g * 1.1, 0.0, 1.0);
			col = mix(col, marks_ink.rgb, more.b * marks_b.b * 0.75);
			col = mix(col, vec3(0.80, 0.84, 0.92), more.r * marks_b.r * 0.85);
		}
		col = mix(col, dark_color, clamp(max(a.r, a.g), 0.0, 1.0) * 0.8);
		col = mix(col, vec3(0.36, 0.17, 0.15), a.b * 0.75);
		tex.r = mix(tex.r, 0.60, a.b * 0.6);
		float grey = dot(col, vec3(0.30, 0.55, 0.15));
		return mix(col, vec3(0.30 + grey * 0.9), marks_on.w * (0.12 + 0.55 * tex.g));
	}
	// On dark skin brown spots go darker still and ink paler, or neither would show.
	float deep = smoothstep(0.20, 0.05, dot(col, vec3(0.30, 0.55, 0.15)));
	vec3 ink = mix(marks_ink.rgb, marks_ink.rgb * 1.6 + vec3(0.13, 0.15, 0.17), deep);
	vec3 b = texture(paint, vec3(uv, marks_on.y + 1.0)).rgb * marks_b;
	vec3 c = texture(paint, vec3(uv, marks_on.y + 2.0)).rgb * marks_c;
	vec3 d = texture(paint, vec3(uv, marks_on.y + 3.0)).rgb * marks_d;
	col = mix(col, col * mix(vec3(0.52, 0.34, 0.27), vec3(0.22, 0.16, 0.16), deep), clamp(a.r, 0.0, 1.0) * 0.8);
	col = mix(col, col * vec3(0.26, 0.17, 0.15), a.g);
	col = mix(col, col * vec3(0.62, 0.34, 0.36), a.b * 0.8);
	float scar = clamp(b.r + b.g + b.b, 0.0, 1.0);
	col = mix(col, col * 1.12 + mix(vec3(0.085, 0.030, 0.030), vec3(0.11, 0.055, 0.045), deep), scar * 0.85);
	tex.r = mix(tex.r, 0.62, scar * 0.5);
	col = mix(col, ink, clamp(c.r + c.g + c.b, 0.0, 1.0) * 0.82);
	vec3 e = texture(paint, vec3(uv, marks_on.y + 4.0)).rgb * marks_e;
	col = mix(col, mix(col * vec3(0.34, 0.27, 0.34), col * 1.5 + vec3(0.16, 0.17, 0.22), smoothstep(0.42, 0.20, dot(col, vec3(0.30, 0.55, 0.15)))), e.r * 0.85);
	if (marks_on.z > 5.5) { // lamia: scales over brow, temples and jaw, in the colour of those below
		vec3 f = texture(paint, vec3(uv, marks_on.y + 5.0)).rgb;
		float on = f.r * smoothstep(0.0, 0.35, marks_e.g);
		col = mix(col, mix(col, marks_ink.rgb, 0.35 + 0.65 * marks_e.g), on);
		tex.r = mix(tex.r, f.g * 0.9 + 0.35 * (tex.r - 0.5), on * (0.4 + 0.6 * marks_e.g));
	} else {
		float pale_skin = smoothstep(0.20, 0.42, dot(col, vec3(0.30, 0.55, 0.15)));
		vec3 fleck = mix(vec3(0.52, 0.50, 0.44), vec3(0.17, 0.21, 0.25), pale_skin);
		if (marks_on.z > 5.1) { // fire-winged: gold
			fleck = vec3(1.00, 0.60, 0.16);
			e.g = min(e.g * 1.5, 1.2);
		}
		col = mix(col, fleck, e.g * 0.8);
		tex.r = mix(tex.r, 0.66, e.g * 0.7);
	}
	col = mix(col, marks_ink.rgb, d.g * 0.75);
	col = mix(col, dark_color * 0.8, d.b * 0.55);
	tex.r -= d.r * 0.20;
	col = mix(col, vec3(dot(col, vec3(0.34, 0.52, 0.14))) * vec3(1.04, 1.0, 0.98), d.r * 0.15 + marks_d.r * 0.10);
	if (marks_roots.a > 0.0) {
		float roots = smoothstep(0.0, 0.12, texture(paint, vec3(uv, marks_on.y + 4.0)).b - 1.0 + marks_roots.a);
#ifdef UNDEAD
		roots *= 1.0 - smoothstep(0.35, 0.65, decay);
#endif
		col = mix(col, marks_roots.rgb, roots * 0.92);
		tex.r = mix(tex.r, 0.24 + 0.35 * tex.r, roots);
	}
	return col;
}

// Skin of value v as a multiple of its own colour: shade turns to blood and plum,
// light to warm ivory. The same numbers as RAMP in skins.py.
vec3 skin_ramp(float v) {
	const float at[7] = { 0.0, 0.16, 0.32, 0.46, 0.60, 0.78, 1.0 };
	const vec3 to[7] = { vec3(0.10, 0.030, 0.055), vec3(0.27, 0.10, 0.115), vec3(0.56, 0.34, 0.33), vec3(0.86, 0.74, 0.70), vec3(1.02, 1.00, 0.96), vec3(1.18, 1.23, 1.20), vec3(1.40, 1.60, 1.64) };
	vec3 c = to[0];
	for (int i = 0; i < 6; i++) {
		c = mix(c, to[i + 1], clamp((v - at[i]) / (at[i + 1] - at[i]), 0.0, 1.0));
	}
	return c;
}

// The deeper the skin, the less its shade can darken before the features are lost.
vec3 on_skin(vec3 share, vec3 own) {
	return pow(share, vec3(mix(1.18, 0.78, smoothstep(0.34, 0.05, dot(own, vec3(0.30, 0.55, 0.15))))));
}

vec3 to_linear(vec3 c) {
	return pow(c, vec3(2.2));
}

void vertex() {
	main_color = to_linear(CUSTOM0.rgb);
	trim_color = to_linear(CUSTOM1.rgb);
	accent_color = to_linear(CUSTOM2.rgb);
	ring_color = vec4(0.0);
	if (COLOR.r > 0.4 && COLOR.r < 0.6 && min(CUSTOM0.a, min(CUSTOM1.a, CUSTOM2.a)) < 0.99) {
		ring_color = vec4(to_linear(vec3(CUSTOM0.a, CUSTOM1.a, CUSTOM2.a)), 1.0);
	}
	layer = floor(COLOR.a * 128.0);
#ifdef UNDEAD
	// COLOR.r says what a piece is made of.
	// 1 flesh, 5 fur and feathers, 4 feet, 2 eyes, 3 the light in a socket, 6 bone, 0 the rest.
	kind = COLOR.r > 0.92 ? 1 : (COLOR.r > 0.78 ? 5 : (COLOR.r > 0.6 ? 4 : (COLOR.r > 0.4 ? 2 : (COLOR.r > 0.15 ? 3 : (COLOR.r > 0.05 ? 6 : 0)))));
	if (COLOR.r > 0.97 || (COLOR.r > 0.92 && COLOR.r < 0.945)) { // flesh sinks toward the bone; thin ears and fins (0.95) must not turn inside out
		VERTEX -= NORMAL * 0.0028 * smoothstep(0.2, 0.7, decay);
	}
#endif
}

void fragment() {
	// Eyes keep their iris at a few metres, where a softer level would be all white.
	float sharper = COLOR.r > 0.4 && COLOR.r < 0.6 ? -2.2 : 0.0;
	vec3 tex = texture(paint, vec3(UV, layer), sharper).rgb;
	float organic = COLOR.r;
	vec3 iris = trim_color;
	if (ring_color.a > 0.5) {
		// Four eyes share the layer: round, slit, beast and level pupils, each its own size of iris.
		vec2 cell = floor(UV * 2.0);
		float edge = cell.x + cell.y < 0.5 ? 0.215 : (cell.x + cell.y > 1.5 ? 0.37 : 0.42);
		iris = mix(iris, ring_color.rgb, smoothstep(0.62, 0.80, length(fract(UV * 2.0) - 0.5) / edge));
	}
	float face = floor(layer - skin_first + 0.5);
	bool bare_face = face > -0.5 && face < 2.5;
	bool bare_limb = abs(layer - limbs_layer) < 0.5;
	vec3 share = vec3(1.0);
	vec3 col = mix(mix(main_color, iris, tex.g), accent_color, tex.b);
	gloss = 0.0;
	if (bare_face) {
		share = texture(skin, vec3(UV, face * 2.0)).rgb;
		share *= share * 2.5;
		vec3 mask = texture(skin, vec3(UV, face * 2.0 + 1.0)).rgb;
		col = mix(mix(main_color, trim_color, mask.r), accent_color, mask.g);
		gloss = mask.b;
	}
	if (min(min(abs(layer - wet.x), abs(layer - wet.y)), abs(layer - wet.z)) < 0.5) {
		gloss = wet.w * (0.4 + tex.r) * (abs(layer - wet.z) < 0.5 ? 0.22 : 1.0);
	}
	float value = tex.r;
	if (marks_on.z > 0.0 && abs(layer - marks_on.x) < 0.5) {
		col = marked(col, tex, UV, accent_color);
	}
	if (bare_face || bare_limb) {
		// what the marks did to the value they do to the painted colour too
		share = bare_face ? share * skin_ramp(tex.r) / skin_ramp(value) : skin_ramp(tex.r);
		col = mix(vec3(dot(col, vec3(0.30, 0.55, 0.15))), col, 0.86) * on_skin(share, main_color);
	} else {
		col = mix(vec3(dot(col, vec3(0.30, 0.55, 0.15))), col, 0.78);
		// Shade leans to plum, light to warm: one value ramp for every colour.
		float dark = clamp(1.0 - tex.r * 2.0, 0.0, 1.0);
		float light_up = clamp(tex.r * 2.0 - 1.0, 0.0, 1.0);
		col *= mix(vec3(1.0), shade_tint * 0.42, dark);
		col = mix(col, col * 1.25 + vec3(0.040, 0.030, 0.018), light_up);
	}
	if (!FRONT_FACING) {
		col *= 0.45;
		NORMAL = -NORMAL;
	}
#ifdef UNDEAD
	vec3 glow = vec3(0.0);
	{
		float grey = dot(col, vec3(0.30, 0.55, 0.15));
		// Slow at first, so the late stages still keep scraps of skin.
		float t = clamp((decay - undead_course.x) / (1.0 - undead_course.x), 0.0, 1.0);
		float open = 0.86 * t + 0.30 * pow(t, 6.0);
		if (kind == 1 || kind == 4 || kind == 5) { // skin and fur: pale, then bruised, then open to the bone
			float pale = smoothstep(0.0, 0.22, decay);
			float dead = smoothstep(0.20, 0.55, decay);
			vec3 waxen = mix(vec3(grey), col, 0.45) * vec3(0.84, 0.88, 0.95) + vec3(0.01, 0.014, 0.022);
			col = mix(col, waxen, pale);
			float bruise = value_noise(UV * vec2(9.0, 7.0));
			col = mix(col, flesh_tint.rgb * (0.42 + 1.15 * grey) * mix(vec3(1.0), vec3(0.72, 0.62, 0.74), bruise), dead * 0.85);
			float order = value_noise(UV * vec2(17.0, 15.0) + 3.7) * 0.68 + value_noise(UV * vec2(58.0, 52.0)) * 0.32;
			if (kind == 5) { // tufts fall out whole
				order = hash21(vec2(floor(UV.x * 8.0), layer)) * 0.55 + 0.25 * (1.0 - UV.y) + 0.12;
			}
			if (kind == 4) { // feet dry to bone and claw where they stand
				col = mix(col, vec3(0.62, 0.54, 0.38) * (0.25 + 1.5 * tex.r) * mix(1.0, 0.35, tex.b), smoothstep(order - 0.05, order + 0.05, open));
			} else if (order < open) {
				discard;
			}
			col = mix(col, vec3(0.085, 0.020, 0.022), smoothstep(open + 0.07, open + 0.01, order) * step(0.001, open) * 0.85);
		} else if (kind == 2) { // eyes: they cloud, then go out
			col = mix(col, mix(vec3(grey), vec3(0.50, 0.58, 0.56), 0.45), smoothstep(0.25, 0.55, decay) * 0.85);
			glow = trim_color * tex.g * smoothstep(0.08, 0.25, decay) * (1.0 - smoothstep(0.45, 0.6, decay)) * 0.5;
			if (open > 0.24) {
				discard;
			}
		} else if (kind == 3) { // the light that is left
			if (open < 0.24) {
				discard;
			}
			col = vec3(0.0);
			glow = socket_light.rgb * 2.6;
		} else if (kind == 6) { // bone stays out of sight until skin opens
			if (open <= 0.0) {
				discard;
			}
		} else if (kind == 0) { // cloth, leather and hair fade and gather dust
			float worn = smoothstep(0.2, 1.0, decay) * undead_course.y * (1.0 - COLOR.g);
			col = mix(col, vec3(grey) * vec3(0.92, 0.90, 0.84), worn);
		}
	}
	float dying = 1.0 - smoothstep(0.05, 0.45, decay);
	EMISSION = glow;
#else
	const float dying = 1.0;
#endif
	float feather = 1.0 - step(0.5, abs(layer - flame.x));
	float burning = 1.0 - step(0.5, abs(layer - flame.y));
	if (feather + burning > 0.5) {
		EMISSION += trim_color * tex.g * tex.g * tex.r * (feather * flame.z + burning * flame.w) * dying;
	}
	brush = value_noise(UV * vec2(60.0, 40.0)) * 0.7 + value_noise(UV * vec2(160.0, 110.0)) * 0.3;
	metal = COLOR.g;
	even = organic > 0.975 || organic < 0.6 ? organic * (bare_face ? 0.16 : 0.45) : 0.10;  // faces are lit evenly, bodies are not

	// Relief from the painted value, faded with distance.
	vec2 du = dFdx(UV);
	vec2 dv = dFdy(UV);
	float hx = texture(paint, vec3(UV + du, layer)).r - tex.r;
	float hy = texture(paint, vec3(UV + dv, layer)).r - tex.r;
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	// Strands run up the painted strip: which way that is on the surface.
	strands = min(abs(layer - hair_layer), abs(layer - flame.y)) < 0.5 ? 1.0 : 0.0;
	vec3 grain = (py * du.x - px * dv.x) * sign(du.x * dv.y - dv.x * du.y);
	along = dot(grain, grain) > 1e-16 ? normalize(grain) : vec3(0.0, 1.0, 0.0);
	vec3 r1 = cross(py, NORMAL);
	vec3 r2 = cross(NORMAL, px);
	float det = dot(px, r1);
	vec3 grad = sign(det) * (hx * r1 + hy * r2) * 0.004 * (1.0 - 0.6 * organic);
	float near = 1.0 - smoothstep(3.0, 9.0, -VERTEX.z);
	NORMAL = normalize(mix(NORMAL, abs(det) * NORMAL - grad, near * step(1e-12, abs(det))));

	ALBEDO = col * mix(1.0, COLOR.b, 0.55);
	AO = mix(0.35, 1.0, COLOR.b);
	ROUGHNESS = mix(0.82, 0.38, metal);
	SPECULAR = 0.25;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float edge = ndl + (brush - 0.5) * 0.20;
	float lit = smoothstep(-0.10, 0.34, edge) * 0.62 + smoothstep(0.34, 0.78, edge) * 0.38;
	lit = mix(lit, 0.62 * smoothstep(-0.75, 0.45, ndl), even);
	float turn = smoothstep(-0.32, 0.06, edge) * (1.0 - smoothstep(0.10, 0.48, edge));
	vec3 power = LIGHT_COLOR * ATTENUATION / PI;
	DIFFUSE_LIGHT += power * (vec3(lit) + turn_color * turn * 0.24);
	vec3 h = normalize(LIGHT + VIEW);
	float shine = max(metal, 0.10);
	float facing = max(dot(NORMAL, h), 0.0);
	float s = pow(facing, mix(10.0, 46.0, shine));
	s = smoothstep(0.30, 0.62, s + (brush - 0.5) * 0.22) * shine;
	if (gloss > 0.01) {
		SPECULAR_LIGHT += power * gloss * (pow(facing, 22.0) * 0.30 + pow(facing, 90.0) * 0.55) * smoothstep(-0.05, 0.25, ndl);
	}
	if (strands > 0.5) {
		// Light on hair lies across the strands in two bands, the second in its own colour.
		float loose = (ALBEDO.g - brush * 0.12) * 0.25;
		float t1 = dot(normalize(along + NORMAL * (0.10 + loose)), h);
		float t2 = dot(normalize(along - NORMAL * (0.16 - loose)), h);
		float seen = smoothstep(-0.15, 0.35, ndl);
		SPECULAR_LIGHT += power * seen * (pow(sqrt(max(1.0 - t1 * t1, 0.0)), 70.0) * 0.10 * mix(vec3(1.0), ALBEDO * 3.0, 0.5) + pow(sqrt(max(1.0 - t2 * t2, 0.0)), 18.0) * 0.55 * ALBEDO);
	}
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	float rim = smoothstep(0.30, 0.62, fres + (brush - 0.5) * 0.12) * smoothstep(-0.35, 0.35, ndl) * 0.32;
	SPECULAR_LIGHT += power * (s * 0.55 + rim * 0.55) * mix(vec3(1.0), ALBEDO * 2.2, 0.65);
}
