// A separate painted layer in front of the panorama. See horizon_layer.gd.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled, depth_draw_never;

uniform sampler2D layer : filter_linear_mipmap, repeat_disable;
uniform sampler3D untone : filter_linear, repeat_disable;
uniform vec4 area = vec4(0., 0., 1., 1.);
uniform float nearness = .5;
uniform float drift = 0.;
uniform float bob = 0.;
uniform float opacity = 1.;
uniform float shown = 0.;
uniform float arc = 1.9199;
uniform float horizon = .25;
uniform float lift = 0.;
uniform float wide = 2.333;
uniform vec3 eye;
uniform float parallax = .006;
uniform float facing = 0.;
uniform float clock = 0.;
varying vec3 ray;

void vertex() {
	ray = VERTEX;
	vec4 clip = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX * 100., 1.);
	POSITION = vec4(clip.xy, clip.w * 2e-6, clip.w);
}

void fragment() {
	vec3 d = normalize(ray);
	float rise = d.y / max(length(d.xz), .05) - lift;
	vec2 uv = vec2((atan(d.x, -d.z) + facing) / arc + .5, horizon - rise / arc * wide);
	uv -= vec2(-eye.x, eye.y * .8) * parallax * nearness;
	vec2 at = (uv - area.xy) / area.zw;
	at.y += sin(clock * .4) * bob;
	if (drift != 0.) {
		float round_trip = 1. / area.z + 1.;
		at.x = mod(at.x - drift * clock / area.z + 1., round_trip) - 1.;
	}
	vec4 c = textureLod(layer, at, 0.);
	vec2 inside = step(vec2(0.), at) * step(at, vec2(1.));
	vec3 t = texture(untone, clamp(c.rgb, 0., 1.) * (32. / 33.) + .5 / 33.).rgb;
	ALBEDO = (exp2(t * 10.) - 1.) / 1023. * 12.;
	ALPHA = c.a * opacity * shown * inside.x * inside.y;
}
