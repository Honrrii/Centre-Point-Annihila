// Painted character look: brushed light bands, a warm edge where light turns to
// shade, soft rim light. Colour comes from hand-painted style textures.
// Shared by painted_figure.gdshader and painted_figure_two_sided.gdshader.
//
// Vertex colour: R = living tissue (rots to bone), G = polished metal or gem,
// B = baked occlusion.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// Bone colours on the same UVs. Used only where has_bone_paint is on (the head).
uniform sampler2D bone_paint : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_bone_paint = false;
// What the alpha of the paint texture means: 0 relief height, 1 order of decay.
uniform bool alpha_is_decay = false;
uniform float relief : hint_range(0.0, 4.0) = 1.0;
uniform float gloss : hint_range(0.0, 1.0) = 0.12;
uniform vec3 turn_color : source_color = vec3(0.55, 0.12, 0.08);
uniform float turn_strength : hint_range(0.0, 1.0) = 0.30;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.35;
uniform float decay : hint_range(0.0, 1.0) = 0.0;
// How much of the light is even. High for the face, whose shading is painted.
uniform float evenness : hint_range(0.0, 1.0) = 0.0;
uniform bool is_eye = false;
// There are real bones under this mesh: open skin is cut away instead of painted.
uniform bool bones_inside = false;
uniform vec3 gaunt_color : source_color = vec3(0.40, 0.43, 0.40);
uniform vec3 bone_color : source_color = vec3(0.80, 0.74, 0.60);

varying vec3 rest_pos;
varying float brush;
varying float metal;
varying float bone_amount;

float hash31(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float value_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash31(i), hash31(i + vec3(1, 0, 0)), f.x), mix(hash31(i + vec3(0, 1, 0)), hash31(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash31(i + vec3(0, 0, 1)), hash31(i + vec3(1, 0, 1)), f.x), mix(hash31(i + vec3(0, 1, 1)), hash31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	// UV-based so brush marks stay put on a moving body.
	rest_pos = vec3(UV * 40.0, COLOR.g);
	// Gaunt flesh sinks toward the bone. The face has its own shape for this.
	if (!has_bone_paint && !is_eye) {
		VERTEX -= NORMAL * 0.0045 * COLOR.r * smoothstep(0.15, 0.75, decay);
	}
}

void fragment() {
	vec4 tex = texture(paint, UV);
	float organic = COLOR.r;
	vec3 col = tex.rgb;
	if (!FRONT_FACING) {
		col *= 0.55;
	}
	brush = value_noise(vec3(UV * vec2(34.0, 22.0), 1.0)) * 0.7 + value_noise(vec3(UV * vec2(90.0, 60.0), 4.0)) * 0.3;
	metal = COLOR.g;

	// Relief from the painted height, faded with distance.
	if (!alpha_is_decay && relief > 0.0) {
		vec2 du = dFdx(UV);
		vec2 dv = dFdy(UV);
		float h0 = tex.a;
		float hx = texture(paint, UV + du).a - h0;
		float hy = texture(paint, UV + dv).a - h0;
		vec3 px = dFdx(VERTEX);
		vec3 py = dFdy(VERTEX);
		vec3 r1 = cross(py, NORMAL);
		vec3 r2 = cross(NORMAL, px);
		float det = dot(px, r1);
		vec3 grad = sign(det) * (hx * r1 + hy * r2) * 0.006 * relief;
		float near = 1.0 - smoothstep(4.0, 12.0, -VERTEX.z);
		NORMAL = normalize(mix(NORMAL, abs(det) * NORMAL - grad, near * step(1e-12, abs(det))));
	}

	bone_amount = 0.0;
	if (decay > 0.0) {
		float order = alpha_is_decay ? tex.a : value_noise(vec3(UV * 60.0, 2.0)) * 0.65 + value_noise(vec3(UV * 170.0, 5.0)) * 0.35;
		if (is_eye) {
			// The eye clouds, then only a small light is left in the socket.
			float r = length(UV - 0.5);
			vec3 clouded = mix(vec3(dot(col, vec3(0.33))), vec3(0.62, 0.72, 0.68), 0.5);
			col = mix(col, clouded, smoothstep(0.1, 0.55, decay) * 0.8);
			if (bones_inside && decay > 0.62) {
				discard;
			}
			float gone = bones_inside ? 0.0 : smoothstep(0.62, 0.8, decay);
			col = mix(col, vec3(0.012, 0.008, 0.014), gone);
			EMISSION = vec3(0.10, 0.85, 0.78) * gone * smoothstep(0.10, 0.0, r) * 1.6;
		} else {
			float grey = dot(col, vec3(0.3, 0.55, 0.15));
			float gaunt = smoothstep(0.0, 0.5, decay) * organic;
			col = mix(col, gaunt_color * (0.25 + 1.35 * grey), gaunt * 0.8);
			// Cloth, leather and hair fade and gather dust.
			float worn = smoothstep(0.2, 1.0, decay) * (1.0 - organic) * (1.0 - metal);
			col = mix(col, vec3(grey) * vec3(0.92, 0.90, 0.84), worn * 0.55);
			float t = clamp((decay - 0.45) / 0.55, 0.0, 1.0);
			float front = 0.86 * t + 0.30 * pow(t, 6.0);
			float b = organic * smoothstep(order - 0.05, order + 0.05, front) * step(0.001, front);
			vec3 bone = has_bone_paint ? texture(bone_paint, UV).rgb : bone_color * (0.72 + 0.4 * brush);
			float edge = organic * smoothstep(order - 0.18, order - 0.06, front) * (1.0 - b) * step(0.001, front);
			col = mix(col, vec3(0.16, 0.05, 0.05), edge * 0.75);
			col = mix(col, bone, b);
			bone_amount = b;
			if (bones_inside && b > 0.5) {
				discard;
			}
		}
	}

	float baked = mix(1.0, COLOR.b, 0.55);
	ALBEDO = col;
	AO = mix(0.35, 1.0, COLOR.b);
	AO_LIGHT_AFFECT = 0.0;
	ALBEDO *= baked;
	ROUGHNESS = mix(0.82, 0.38, max(metal, gloss));
	SPECULAR = 0.25;
	METALLIC = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Broad brushed bands instead of a smooth falloff.
	float edge = ndl + (brush - 0.5) * 0.20;
	float lit = smoothstep(-0.10, 0.34, edge) * 0.62 + smoothstep(0.34, 0.78, edge) * 0.38;
	lit = mix(lit, 0.62 * smoothstep(-0.75, 0.45, ndl), evenness);
	float turn = smoothstep(-0.32, 0.06, edge) * (1.0 - smoothstep(0.10, 0.48, edge));
	vec3 power = LIGHT_COLOR * ATTENUATION / PI;
	DIFFUSE_LIGHT += power * (vec3(lit) + turn_color * turn * turn_strength * (1.0 - bone_amount));

	vec3 h = normalize(LIGHT + VIEW);
	float shine = max(metal, gloss);
	float s = pow(max(dot(NORMAL, h), 0.0), mix(10.0, 46.0, shine));
	s = smoothstep(0.30, 0.62, s + (brush - 0.5) * 0.22) * shine;
	// Rim: light that grazes past the silhouette.
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	float rim = smoothstep(0.30, 0.62, fres + (brush - 0.5) * 0.12) * smoothstep(-0.35, 0.35, ndl) * rim_strength;
	SPECULAR_LIGHT += power * (s * 0.55 + rim * 0.55) * mix(vec3(1.0), ALBEDO * 2.2, 0.65);
}
