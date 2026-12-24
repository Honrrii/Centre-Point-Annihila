// The colour the turf leans to from place to place, shared by the ground and by the
// blades that stand on it, so that one grows out of the other.
vec3 turf_mood(float n1, float n2, float country, float lived) {
	vec3 mood = mix(vec3(.80, .98, .62), vec3(1.42, 1.18, .60), smoothstep(.35, .85, n1 * .7 + n2 * .3));
	mood = mix(mood, vec3(.62, .84, .60), smoothstep(.62, .3, n2) * .55);
	return mix(mood, mood * mix(vec3(.80, .93, .86), vec3(1.16, 1.06, .82), country), .8 * smoothstep(0., .1, lived));
}
