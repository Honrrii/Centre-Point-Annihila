// Gives older vertex-coloured models (north_road_kit.glb, the skiff) the ENV-004
// painted surfaces without touching the models: their colours stay, one surface
// layer adds grain and relief, projected along the face it lies on.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2DArray surface_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray surface_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float layer = 0.0;
uniform float size = 0.5;
uniform vec3 paint : source_color = vec3(1.);
uniform float strength : hint_range(0.0, 1.0) = 0.75;

varying vec3 here;
varying vec3 facing;

void vertex() {
	here = VERTEX;
	facing = NORMAL;
}

void fragment() {
	vec3 a = abs(facing);
	vec2 uv = (a.y > a.x && a.y > a.z ? here.xz : (a.x > a.z ? here.zy : here.xy)) * size;
	vec3 grain = texture(surface_colour, vec3(uv, layer)).rgb;
	vec3 mean = textureLod(surface_colour, vec3(uv, layer), 8.).rgb;
	vec3 relief = texture(surface_relief, vec3(uv, layer)).rgb;
	ALBEDO = COLOR.rgb * paint * mix(vec3(1.), grain / max(mean, vec3(.03)), strength) * .9;
	ROUGHNESS = .9;
	SPECULAR = .3;
	AO = mix(1., .5 + .5 * relief.b, .6);
}
