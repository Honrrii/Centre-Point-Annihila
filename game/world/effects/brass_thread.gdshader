// Brass thread clue: a continuous visible line with a pulse travelling along it
// (ART_BIBLE: "a traveling pulse and a continuous visible line").
// UV.x runs 0..1 along the thread; reveal grows it from the source.
shader_type spatial;
render_mode cull_disabled;

uniform vec4 brass : source_color = vec4(0.93, 0.70, 0.30, 1.0);
uniform vec4 pulse_color : source_color = vec4(1.0, 0.93, 0.62, 1.0);
uniform float reveal : hint_range(0.0, 1.0) = 0.0;
uniform float length_m = 30.0;
uniform float pulse_speed = 6.0;   // metres per second
uniform float pulse_spacing = 9.0; // metres between pulses
uniform float glow = 1.6;

void fragment() {
	if (UV.x > reveal) {
		discard;
	}
	float metres = UV.x * length_m;
	float phase = fract((metres - TIME * pulse_speed) / pulse_spacing);
	float pulse = smoothstep(0.0, 0.08, phase) * (1.0 - smoothstep(0.08, 0.2, phase));
	float tip = smoothstep(reveal - 0.02, reveal, UV.x);
	ALBEDO = brass.rgb;
	METALLIC = 0.9;
	ROUGHNESS = 0.3;
	EMISSION = brass.rgb * glow * 0.6 + pulse_color.rgb * (pulse * 3.5 + tip * 4.0);
}
