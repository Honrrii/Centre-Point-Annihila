// The townspeople's look: the same brushed light as Liora's shader
// (character/painted_figure.gdshaderinc), but one material for everybody.
//
// The texture array holds (value, trim, accent), and the colours come with the
// mesh: CUSTOM0 main, CUSTOM1 trim, CUSTOM2 accent. COLOR = living tissue,
// metal, baked occlusion, layer / 64.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;

uniform sampler2DArray paint : filter_linear_mipmap, repeat_enable;
uniform vec3 shade_tint = vec3(0.42, 0.27, 0.40);
uniform vec3 turn_color : source_color = vec3(0.52, 0.12, 0.10);
instance uniform float decay : hint_range(0.0, 1.0) = 0.0;

varying flat vec3 main_color;
varying flat vec3 trim_color;
varying flat vec3 accent_color;
varying flat float layer;
varying float brush;
varying float metal;
varying float even;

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

vec3 to_linear(vec3 c) {
	return pow(c, vec3(2.2));
}

void vertex() {
	main_color = to_linear(CUSTOM0.rgb);
	trim_color = to_linear(CUSTOM1.rgb);
	accent_color = to_linear(CUSTOM2.rgb);
	layer = floor(COLOR.a * 64.0);
}

void fragment() {
	vec3 tex = texture(paint, vec3(UV, layer)).rgb;
	float organic = COLOR.r;
	vec3 col = mix(mix(main_color, trim_color, tex.g), accent_color, tex.b);
	col = mix(vec3(dot(col, vec3(0.30, 0.55, 0.15))), col, 0.72);
	// Shade leans to plum, light to warm: one value ramp for every colour.
	float dark = clamp(1.0 - tex.r * 2.0, 0.0, 1.0);
	float light_up = clamp(tex.r * 2.0 - 1.0, 0.0, 1.0);
	col *= mix(vec3(1.0), shade_tint * 0.42, dark);
	col = mix(col, col * 1.25 + vec3(0.040, 0.030, 0.018), light_up);
	if (!FRONT_FACING) {
		col *= 0.45;
		NORMAL = -NORMAL;
	}
	brush = value_noise(UV * vec2(60.0, 40.0)) * 0.7 + value_noise(UV * vec2(160.0, 110.0)) * 0.3;
	metal = COLOR.g;
	even = organic * 0.45;

	// Relief from the painted value, faded with distance.
	vec2 du = dFdx(UV);
	vec2 dv = dFdy(UV);
	float hx = texture(paint, vec3(UV + du, layer)).r - tex.r;
	float hy = texture(paint, vec3(UV + dv, layer)).r - tex.r;
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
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
	float s = pow(max(dot(NORMAL, h), 0.0), mix(10.0, 46.0, shine));
	s = smoothstep(0.30, 0.62, s + (brush - 0.5) * 0.22) * shine;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	float rim = smoothstep(0.30, 0.62, fres + (brush - 0.5) * 0.12) * smoothstep(-0.35, 0.35, ndl) * 0.32;
	SPECULAR_LIGHT += power * (s * 0.55 + rim * 0.55) * mix(vec3(1.0), ALBEDO * 2.2, 0.65);
}
