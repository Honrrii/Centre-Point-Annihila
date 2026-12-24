// Shafts of sun that find a way between the crowns (mist.gd).
shader_type spatial;
render_mode skip_vertex_transform, unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 hue : source_color = vec3(1., .86, .6);
uniform float strength = 0.;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
varying float own;
varying float near;

void vertex() {
	// Local y runs along the sun's rays; the width turns to the viewer.
	vec3 origin = MODEL_MATRIX[3].xyz, along = normalize(MODEL_MATRIX[1].xyz);
	vec3 to = CAMERA_POSITION_WORLD - origin;
	vec3 side = normalize(cross(along, to));
	own = fract(origin.x * .37 + origin.z * .73);
	near = smoothstep(3., 12., length(to)) * (1. - smoothstep(34., 64., length(to)));
	vec3 at = origin + side * VERTEX.x * length(MODEL_MATRIX[0].xyz) * (1. + .35 * (.5 - VERTEX.y)) + along * VERTEX.y * length(MODEL_MATRIX[1].xyz);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.)).xyz;
}

void fragment() {
	float scene = textureLod(depth, SCREEN_UV, 0.).r;
	vec4 back = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., scene, 1.);
	float room = smoothstep(0., 1.6, VERTEX.z - back.z / back.w);
	float x = min(abs(UV.x * 2. - 1.), 1.);  // a hair over one at an edge would be no number at all
	float rays = .6 + .4 * sin(UV.x * 17. + own * 40. + TIME * .13) * sin(UV.x * 7.3 - TIME * .09 + own * 9.);
	float lit = pow(1. - x, 1.6) * rays * smoothstep(0., .35, UV.y) * (1. - smoothstep(.72, 1., UV.y)) * (.75 + .25 * sin(TIME * .21 + own * 30.));
	ALBEDO = hue * lit * strength * near * room;
}
