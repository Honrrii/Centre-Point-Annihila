// Placeholder lake water: gentle waves, depth tint by view angle.
shader_type spatial;
render_mode cull_disabled;

uniform vec4 shallow : source_color = vec4(0.24, 0.55, 0.62, 1.0);
uniform vec4 deep : source_color = vec4(0.07, 0.22, 0.36, 1.0);
uniform float wave_height = 0.05;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(w.x * 0.35 + TIME * 0.9) * wave_height + sin(w.z * 0.5 + TIME * 1.3) * wave_height * 0.6;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec2 p = (INV_VIEW_MATRIX * vec4(VERTEX,1.0)).xz;
 float ripple=sin(p.x*3.2+p.y*6.3+TIME)+cos(p.y*8.4-p.x*2.5-TIME*.72);
 float foam=1.-smoothstep(.06,.32,abs(p.x-7.93+.13*ripple));
 ALBEDO=mix(vec3(.025,.49,.42),vec3(.016,.16,.33),smoothstep(7.,26.,p.x)) + .024*ripple + .4*smoothstep(1.84,2.,ripple)+.34*foam;
	ROUGHNESS = 0.08;
	METALLIC = 0.0;
	SPECULAR = 0.6;
}
