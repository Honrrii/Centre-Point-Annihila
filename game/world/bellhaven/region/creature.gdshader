// Animals of the region. Legs swing by height, necks dip by z, wings beat by x:
// every mesh from pipeline/blender/region/creatures.py stands the same way.
// INSTANCE_CUSTOM: x phase, y how fast it walks, z how far the head is down, w tint.
shader_type spatial;
render_mode cull_disabled;

uniform float leg = .4;      // top of the legs
uniform float stride = .5;
uniform vec2 neck = vec2(.6, .25);  // y and z where the neck begins
uniform float dip = 1.0;     // how far down the head can go, radians
uniform float beat = 0.;     // wing beats a second; 0 for walkers
uniform float hop = 0.;
global uniform float wet;

varying vec3 at;
varying vec4 own;

void vertex() {
	own = INSTANCE_CUSTOM;
	at = VERTEX;
	if (beat > 0.) {
		float up = sin(TIME * beat * 6.2831 + own.x * 40.) * own.y;
		VERTEX.y += abs(VERTEX.x) * up * .9;
	} else {
		float swing = clamp(1. - VERTEX.y / leg, 0., 1.);
		float side = sign(VERTEX.x) * sign(VERTEX.z + .001);
		float t = TIME * 7. * (.4 + own.y) + own.x * 40.;
		VERTEX.z += sin(t + side * 1.57) * swing * stride * own.y;
		VERTEX.y += max(0., cos(t + side * 1.57)) * swing * leg * .3 * own.y + abs(sin(t * .8)) * hop * own.y;
		float reach = smoothstep(neck.y - .02, neck.y + .16, VERTEX.z) * smoothstep(leg * .92, leg * 1.12, at.y);
		float a = reach * own.z * dip;
		vec2 q = VERTEX.yz - neck;
		vec2 turned = vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a));
		VERTEX.yz = mix(VERTEX.yz, neck + turned, step(.001, a));
		VERTEX.x += sin(TIME * 1.3 + own.x * 50.) * smoothstep(leg, leg * .5, VERTEX.y) * smoothstep(-.6, -.9, VERTEX.z) * .06;
	}
}

float grain(vec2 p) { return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453); }
float field(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(grain(i), grain(i + vec2(1., 0.)), f.x), mix(grain(i + vec2(0., 1.)), grain(i + vec2(1.)), f.x), f.y);
}

void fragment() {
	// Brushwork: short strokes that follow the body, so fur reads as paint.
	vec2 q = vec2(at.z * 1.4 + at.x, at.y * .6) / leg;
	float stroke = field(q * vec2(9., 22.) + own.x * 90.) * .55 + field(q * vec2(22., 50.)) * .45;
	vec3 colour = COLOR.rgb * mix(vec3(.80, .76, .74), vec3(1.14, 1.10, 1.02), stroke);
	colour *= mix(vec3(1.), mix(vec3(.62, .52, .46), vec3(1.12, 1.06, .96), own.w), step(.2, dot(COLOR.rgb, vec3(.333))));
	ALBEDO = colour * (1. - .25 * wet);
	ROUGHNESS = mix(.95, .6, wet);
	SPECULAR = .2;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
