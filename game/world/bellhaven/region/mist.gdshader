// Mist that lies in hollows, over water and at the feet of cliffs: broad soft sheets
// that always face the viewer, drift through themselves, and thin away before
// anyone walks into one. mist.gd says where they lie and how thick the hour makes them.
shader_type spatial;
render_mode skip_vertex_transform, unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 hue : source_color = vec3(.8, .87, .95);
uniform float thick = 0.;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
varying float near;
varying float own;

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
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 to = CAMERA_POSITION_WORLD - origin;
	near = smoothstep(26., 80., length(to));
	own = hash(origin.xz) * 50.;
	vec3 side = normalize(cross(vec3(0., 1., 0.), to));
	vec3 at = origin + side * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0., VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.)).xyz;
}

void fragment() {
	float scene = textureLod(depth, SCREEN_UV, 0.).r;
	vec4 back = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., scene, 1.);
	float room = smoothstep(0., 9., VERTEX.z - back.z / back.w);
	vec2 p = UV * vec2(3.2, 1.3) + own;
	float t = TIME * .012;
	float cloud = field(p * 1.4 + t) * .5 + field(p * 3.1 - t * 1.7) * .3 + field(p * 7. + t * 2.6) * .2;
	vec2 c = UV * 2. - 1.;
	float edge = (1. - smoothstep(.15, 1., abs(c.x))) * (1. - smoothstep(.1, 1., abs(c.y + .15)));
	ALBEDO = hue;
	ALPHA = clamp(edge * smoothstep(.22, .75, cloud + edge * .15) * thick * near * room, 0., .85);
}
