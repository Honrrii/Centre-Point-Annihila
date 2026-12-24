// The shadows of passing clouds. Shared by everything that stands under the sky:
// ground, grass, trees, buildings. Needs field() from whoever includes it.
/** 0 none (night, rain, indoors), about 0.4 on a bright day: set by the weather. */
global uniform float cloud_dark;

float cloud_shade(vec2 at) {
	if (cloud_dark < .01) return 1.;
	vec2 p = at * .0042 - vec2(TIME * .011, TIME * .004);
	float c = field(p) * .66 + field(p * 2.7 + 5.) * .34;
	return 1. - cloud_dark * smoothstep(.5, .68, c);
}
