// Placeholder undead decomposition for the body-type spike.
// decay 0 = living, 0.5 = gaunt (sunken, desaturated), 1 = bone.
// Production version: Petra's painted flesh / gaunt / bone layers and region
// masks (face, neck, torso, arms, legs) replace the noise used here.
shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.6, 0.45, 0.35, 1.0);
uniform vec4 gaunt_color : source_color = vec4(0.42, 0.44, 0.40, 1.0);
uniform vec4 bone_color : source_color = vec4(0.86, 0.82, 0.70, 1.0);
uniform float decay : hint_range(0.0, 1.0) = 0.0;
// 1 for parts that turn to bone (body, limbs), 0 for cloth and gear.
uniform float organic = 1.0;
uniform float shrink = 0.035;

varying vec3 local_pos;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() {
	local_pos = VERTEX;
	// Gaunt flesh sinks toward the bone.
	VERTEX -= NORMAL * shrink * organic * smoothstep(0.15, 0.75, decay);
}

void fragment() {
	float n = noise(local_pos * 9.0) * 0.65 + noise(local_pos * 23.0) * 0.35;
	float gaunt = smoothstep(0.0, 0.5, decay) * organic;
	vec3 col = mix(base_color.rgb, gaunt_color.rgb * (0.8 + 0.4 * n), gaunt * 0.85);
	// Bone shows through where noise falls below the decay front.
	float front = (decay - 0.45) / 0.55;
	float bone = organic * smoothstep(n - 0.08, n + 0.08, front);
	col = mix(col, bone_color.rgb * (0.85 + 0.2 * n), bone);
	// Torn edge around exposed bone.
	float edge = organic * (smoothstep(n - 0.2, n - 0.08, front) - bone);
	col = mix(col, vec3(0.18, 0.08, 0.07), clamp(edge, 0.0, 1.0) * 0.8);
	ALBEDO = col;
	ROUGHNESS = mix(0.85, 0.55, bone);
}
