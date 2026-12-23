// The crystals on the cliff, in the pale lilac and sea-ice of the painted ones.
shader_type spatial;
render_mode cull_back;

varying vec3 at;
varying vec3 facet;

void vertex() {
	at = VERTEX;
	facet = NORMAL;
}

void fragment() {
	vec3 n = normalize(facet);
	// Each face catches its own share of lilac, ice and pearl.
	float turn = .5 + .5 * sin(atan(n.z, n.x) * 3. + n.y * 4.);
	vec3 pale = mix(vec3(.50, .43, .74), vec3(.46, .68, .76), turn);
	float rise = smoothstep(-.05, .55, at.y);
	float vein = sin(at.y * 26. + sin(at.x * 31. + at.z * 23.) * 2.) * .5 + .5;
	pale *= mix(.5, 1.05, rise) * mix(.88, 1.06, vein);
	float edge = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.5);
	ALBEDO = mix(pale, vec3(.86, .88, .96), edge * .6);
	ROUGHNESS = .16;
	SPECULAR = .65;
	EMISSION = pale * (.05 + .13 * rise);
}
