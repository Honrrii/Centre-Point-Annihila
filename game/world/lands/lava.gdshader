// Slow lava: a dark skin that cracks and drifts over the glow beneath it.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform float speed = .35;

void fragment() {
	float edge = abs(UV.x);
	vec2 p = vec2(UV.x * 1.6, UV.y * .22 - TIME * speed * .22 * (1. - edge * .6));
	float a = texture(ripples, p * .55).b, b = texture(ripples, p.yx * 1.3 + a * .12).b;
	float c = texture(ripples, p * 2.7 + b * .1).a;
	float skin = smoothstep(.36, .62, a * .55 + b * .45 + edge * edge * .32 - c * .16);
	float heat = (1. - skin) * (.75 + .25 * sin(TIME * .7 + UV.y * .3));
	ALBEDO = mix(vec3(.05, .035, .035), vec3(.09, .07, .07), c);
	EMISSION = mix(vec3(.28, .02, .0), vec3(3.4, .95, .12), heat * heat) * (.12 + heat) * (1. - smoothstep(.93, 1., edge) * .7);
	ROUGHNESS = mix(.35, .9, skin);
	NORMAL = normalize(NORMAL + TANGENT * (a - .5) * .5 + BINORMAL * (b - .5) * .5);
}
