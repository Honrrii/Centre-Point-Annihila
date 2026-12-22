// Distant stand-in for a model: a card that turns to face the camera around
// its vertical axis and shows whichever baked view is closest to the camera's
// direction. The albedo and the normals were baked by tools/bake_impostor.gd,
// so the card still takes the current sun, moon and lanterns.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D albedo_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D normal_atlas : filter_linear_mipmap, repeat_disable;  // data, not colour
uniform int views = 8;
uniform vec3 center = vec3(0.0, 1.0, 0.0);  // model space, middle of the bounds
uniform float card_size = 2.0;              // metres, square card

varying flat int frame;
varying vec3 view_right;
varying vec3 view_back;

void vertex() {
	vec3 world_center = (MODEL_MATRIX * vec4(center, 1.0)).xyz;
	vec3 to_camera = CAMERA_POSITION_WORLD - world_center;
	to_camera.y = 0.0;
	to_camera = length(to_camera) > 0.001 ? normalize(to_camera) : vec3(0.0, 0.0, 1.0);
	vec3 forward = normalize(vec3(MODEL_MATRIX[2].x, 0.0, MODEL_MATRIX[2].z));
	float relative = atan(to_camera.x, to_camera.z) - atan(forward.x, forward.z);
	float step_angle = TAU / float(views);
	frame = int(mod(round(relative / step_angle), float(views)));
	// The baked view's camera, in model space: looking at the centre from yaw k.
	float yaw = float(frame) * step_angle;
	view_back = vec3(sin(yaw), 0.0, cos(yaw));
	view_right = vec3(cos(yaw), 0.0, -sin(yaw));
	float scale = length(MODEL_MATRIX[0].xyz);
	vec3 right = vec3(to_camera.z, 0.0, -to_camera.x);
	vec3 world = world_center + (right * VERTEX.x + vec3(0.0, 1.0, 0.0) * VERTEX.y) * card_size * scale;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	NORMAL = (inverse(MODEL_MATRIX) * vec4(to_camera, 0.0)).xyz;
}

void fragment() {
	vec2 uv = vec2((UV.x + float(frame)) / float(views), UV.y);
	vec4 albedo = texture(albedo_atlas, uv);
	ALBEDO = albedo.rgb;
	ALPHA = albedo.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 baked = texture(normal_atlas, uv).rgb * 2.0 - 1.0;  // the baking camera's view space
	vec3 model_normal = baked.x * view_right + baked.y * vec3(0.0, 1.0, 0.0) + baked.z * view_back;
	NORMAL = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(model_normal, 0.0))).xyz);
	ROUGHNESS = 0.85;
}
