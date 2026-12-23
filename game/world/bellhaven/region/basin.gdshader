// Water in a basin or at the foot of a fall: rings run out from where the water
// lands, and foam boils there. UV is metres from the middle; COLOR.r is the
// distance at which it lands, in tens of metres; COLOR.g how white it is.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform float daylight = 1.0;
uniform vec3 sky_rim = vec3(.7, .85, 1.);

void fragment() {
	float r = length(UV);
	vec2 out_ = UV / max(r, .001);
	float land = COLOR.r * 10.;
	float gap = abs(r - land);
	vec4 a = texture(ripples, UV * .42 + out_ * -.02 + TIME * vec2(.02, -.016));
	vec4 b = texture(ripples, UV * 1.1 - TIME * vec2(.05, .034));
	float ring = sin(gap * 15. - TIME * 6.5 + a.r * 3.) * exp(-gap * 1.1);
	vec2 slope = (a.rg - .5) * .5 + (b.rg - .5) * .4 + out_ * sign(r - land) * ring * .26;
	vec3 up = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x, 1., -slope.y)), 0.)).xyz);
	float fresnel = .04 + .8 * pow(1. - clamp(dot(up, VIEW), 0., 1.), 4.);
	float width = mix(.16, 1.6, COLOR.g);
	float foam = smoothstep(.35, .85, b.a * .8 + a.a * .5 - gap / width * .55 + .25 * COLOR.g);
	foam = max(foam, smoothstep(.8, .97, a.a * .6 + b.a * .5) * .35);
	vec3 night = mix(vec3(.1, .16, .26), vec3(1.), daylight);
	NORMAL = up;
	ALBEDO = mix(mix(vec3(.03, .22, .25), vec3(.10, .42, .42), a.a) * night, vec3(.9, .96, .95), foam * .85);
	EMISSION = sky_rim * fresnel * (1. - foam) * .8;
	ROUGHNESS = mix(.07, .6, foam);
	SPECULAR = .5 * (1. - foam);
	ALPHA = mix(.93, clamp(foam * 1.3, 0., 1.) * (1. - smoothstep(land + width * .8, land + width * 2.2, r)), COLOR.g);
}
