// A shade: the outline of somebody, thin in the middle and bright at the edge,
// coming apart into smoke toward the ground.
shader_type spatial;
render_mode blend_mix, cull_back, depth_prepass_alpha, shadows_disabled, specular_disabled;

uniform vec3 deep : source_color = vec3(0.020, 0.024, 0.045);
uniform vec3 rim : source_color = vec3(0.36, 0.52, 0.86);
instance uniform float here = 1.0; // 0 gone, 1 as solid as it gets
instance uniform float wrath = 0.0;

varying vec3 at;

float hash(vec3 p) {
	p = fract(p * .3183099 + .1);
	p *= 17.;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float field(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1)), f.x), f.y), f.z);
}

void vertex() {
	vec3 spot = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	at = spot - MODEL_MATRIX[3].xyz;
	float low = 1. - smoothstep(.0, .9, at.y);
	VERTEX += NORMAL * low * .05 * (.5 + field(spot * 5. - vec3(0., TIME * 1.4, 0.)));
}

void fragment() {
	float smoke = field(at * 4. - vec3(0., TIME * .9, 0.)) * .65 + field(at * 11. - vec3(0., TIME * 1.7, 0.)) * .35;
	float edge = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.2);
	float feet = smoothstep(-.02, .75, at.y);
	vec3 glow = mix(rim, vec3(.95, .22, .30), wrath);
	ALBEDO = deep;
	EMISSION = glow * edge * smoothstep(.02, .45, at.y) * (.75 + smoke) * mix(.8, 1.5, wrath);
	float body = mix(.62, .92, edge) * mix(smoothstep(.30, .62, smoke), 1., feet);
	ALPHA = clamp(body * smoothstep(1. - here, 1.35 - here, smoke + .35), 0., 1.) * step(.004, here);
}
