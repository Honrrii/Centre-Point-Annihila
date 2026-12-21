// North Road brook: water that runs downhill along the mesh (UV.y is metres
// along the brook, UV.x is -1..1 across it). Colours follow water.gdshader's
// lake so the brook reads as the same water where it meets the beach.
shader_type spatial;
render_mode cull_disabled;

void vertex() {
	VERTEX.y += 0.015 * sin(UV.y * 2.3 - TIME * 3.1);
}

void fragment() {
	float edge = abs(UV.x);
	float run = UV.y - TIME * 1.6;
	float ripple = sin(run * 3.1 + sin(UV.x * 4.0 + UV.y * 0.6) * 1.4) + 0.6 * sin(run * 7.3 - UV.x * 3.0);
	float foam = smoothstep(1.25, 1.55, ripple) * 0.5 + smoothstep(0.72, 1.0, edge) * 0.35;
	vec3 shallow = vec3(0.025, 0.49, 0.42);
	vec3 deep = vec3(0.02, 0.3, 0.33);
	ALBEDO = mix(deep, shallow, smoothstep(0.0, 0.85, edge)) + 0.03 * ripple + foam * vec3(0.55, 0.6, 0.55);
	ROUGHNESS = 0.1;
	SPECULAR = 0.6;
}
