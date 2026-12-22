// Running water along a ribbon: UV.y is metres along it, UV.x is -1..1 across.
// Uses the lake's ripples so the brook reads as the same water at the beach.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float speed = 1.3;
uniform float daylight = 1.0;
/** 0 for a brook, 1 for water falling down a race. */
uniform float white = 0.0;

void vertex() {
	VERTEX.y += .012 * sin(UV.y * 2.3 - TIME * 3.1);
}

void fragment() {
	float across = abs(UV.x);
	float run = UV.y - TIME * speed;
	vec4 a = texture(ripples, vec2(UV.x * .22, run * .16));
	vec4 b = texture(ripples, vec2(UV.x * .4 + .3, run * .31 + UV.y * .04));
	vec2 slope = (a.rg - .5) * .8 + (b.rg - .5) * .6;
	NORMAL = normalize(NORMAL + TANGENT * slope.x * .35 + BINORMAL * slope.y * .35);
	vec3 bed = textureLod(screen, SCREEN_UV + slope * .02, 0.).rgb;
	float depth = 1. - across * across;
	vec3 body = mix(vec3(.16, .40, .34), vec3(.035, .20, .21), depth) * mix(vec3(.1, .16, .26), vec3(1.), daylight);
	float foam = smoothstep(.78, 1.15, a.a * .55 + b.a * .55 + white * .55 + smoothstep(.6, 1., across) * .3);
	ALBEDO = mix(body * .7, vec3(.86, .93, .92), foam * .8);
	EMISSION = bed * mix(vec3(.75, .8, .72), vec3(.22, .36, .33), depth) * (1. - foam) * (1. - white * .7);
	ROUGHNESS = mix(.1, .6, foam);
	SPECULAR = .55;
	ALPHA = 1. - smoothstep(.9, 1., across);
}
