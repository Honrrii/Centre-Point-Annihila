// Bellhaven's shared painted surface (ENV-004). Every building and prop in the
// village kits uses this one shader and one material, so a cottage is a single
// draw. What each corner carries is described in pipeline/blender/bellhaven/shapes.py:
//   UV position in tiles, UV2.x surface layer, UV2.y behaviour, COLOR tint + grime.
shader_type spatial;

uniform sampler2DArray surface_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray surface_relief : filter_linear_mipmap_anisotropic, repeat_enable;
/** Lit windows and lanterns: 0 by day, 1 at night. hours.gd drives it. */
uniform float glow : hint_range(0.0, 1.0) = 0.0;
/** What a room's windows look out on (kind 5). hours.gd drives it. */
uniform vec3 outside = vec3(1.);
/** A land whose loose rock is another colour. */
uniform vec3 stain = vec3(1.);
uniform float moss : hint_range(0.0, 1.0) = 0.8;
/** 0 dry, 1 soaked: set by the weather. Rooms (moss 0) stay dry. */
global uniform float wet;
uniform float relief_depth : hint_range(0.0, 2.0) = 1.0;
uniform float sway = 0.045;

const float ROUGH[32] = {.92, .95, .82, .9, .85, 1., .42, .18, .95, .97, .93, .97, 1., .98, .86, .98,
	.84, .8, .34, .5, .8, .86, 1., .92,  // 16-23: ashlar, flagstone, gold, glazed, claytile, carved, furrow, brick
	1., .96, .8, 1., 1., 1., .94, 1.};  // 24-31: moss, scree, mud, sand, heath, clover, cliff, needles
/** 1 indoors: boards keep their paint. */
uniform float kept = 0.;
/** Colour wash for one building: walls (plaster, boards) and roof (shingle, thatch, tiles). */
instance uniform vec3 wall_wash : source_color = vec3(1.);
instance uniform vec3 roof_wash : source_color = vec3(1.);

varying flat int layer;
varying flat int kind;
varying vec3 world;
varying vec3 world_normal;

float hash(vec2 p) {
	vec3 h = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

float field(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1)), f.x), f.y);
}

#include "sky_shade.gdshaderinc"

void vertex() {
	layer = int(UV2.x + .5);
	kind = int(UV2.y + .5);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	// The import can leave a tiny sliver without a usable normal.
	if (!(dot(NORMAL, NORMAL) > .01)) NORMAL = vec3(0., 1., 0.);
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (kind == 3) {
		float t = TIME * 1.7 + NODE_POSITION_WORLD.x + NODE_POSITION_WORLD.z * .7 + VERTEX.y * 1.3;
		VERTEX += normalize(vec3(.4, 0, 1)) * sway * (sin(t) + .4 * sin(t * 2.3 + VERTEX.x * 2.));
	}
}

void fragment() {
	vec4 tint = COLOR;
	vec3 colour = texture(surface_colour, vec3(UV, float(layer))).rgb;
	// Indoors nothing has weathered: chipped paint closes, the seams between boards stay.
	if (layer == 4) colour = mix(colour, max(colour, vec3(.44, .41, .36)), kept * smoothstep(.02, .06, colour.g));
	if (layer == 11) colour = mix(colour, vec3(.115, .075, .05), .38);  // soften bark's deep grooves
	vec3 relief = texture(surface_relief, vec3(UV, float(layer))).rgb;

	// Walls face sideways, so large variation is read on the wall's own plane.
	vec2 plane = abs(world_normal.y) > .7 ? world.xz : vec2(world.x + world.z, world.y);
	float broad = field(plane * .55 + 7.) * .65 + field(plane * 1.9) * .35;
	colour *= tint.rgb * stain * 1.25;
	if (layer == 1 || layer == 4) colour *= wall_wash;
	else if (layer == 3 || layer == 5 || layer == 19 || layer == 20) colour *= roof_wash;
	colour *= .84 + .32 * broad;
	colour = mix(colour, colour * vec3(1.07, 1., .9), field(plane * .31 + 31.));

	// Rain streaks and splashed soil low down, moss where it stays damp.
	bool fabric_or_metal = layer == 6 || layer == 7 || layer == 9 || layer == 12 || layer == 18;
	if (!fabric_or_metal) {
		float streak = field(vec2(plane.x * 5., plane.y * .6)) * field(plane * 1.3 + 3.);
		colour *= 1. - tint.a * .42 * smoothstep(.12, .6, streak + tint.a * .25);
		colour = mix(colour, vec3(.16, .12, .075), tint.a * tint.a * .38 * field(plane * 3.1));
		float damp = tint.a * .75 + max(world_normal.y, 0.) * .2;
		float m = smoothstep(.62, .84, field(plane * 1.7 + 11.) * .6 + field(plane * 6.3) * .25 + damp * .42 + (relief.b - .5) * .22) * moss;
		vec3 green = mix(vec3(.075, .115, .025), vec3(.22, .27, .06), field(plane * 23.));
		colour = mix(colour, green, m);
	}

	// Tangent frame from screen derivatives: the kits need no tangents.
	vec3 dpx = dFdx(VERTEX), dpy = dFdy(VERTEX);
	vec2 dux = dFdx(UV), duy = dFdy(UV);
	vec3 py = cross(dpy, NORMAL), px = cross(NORMAL, dpx);
	vec3 t = py * dux.x + px * duy.x;
	vec3 b = py * dux.y + px * duy.y;
	float scale = inversesqrt(max(max(dot(t, t), dot(b, b)), 1e-12));
	vec2 n = (relief.rg * 2. - 1.) * relief_depth;
	vec3 bent = t * scale * n.x - b * scale * n.y + NORMAL * sqrt(max(1. - dot(n, n), .08));
	// A sliver of a face can have no normal at all; one such pixel would bloom
	// into a white disc, so it falls back to facing the camera.
	float size = dot(bent, bent);
	NORMAL = size > 1e-6 && size < 1e6 ? bent * inversesqrt(size) : vec3(0., 0., 1.);

	ALBEDO = moss > 0. ? colour * cloud_shade(world.xz) : colour;
	float soaked = wet * step(.01, moss) * (.45 + .55 * max(world_normal.y, 0.));
	ALBEDO *= 1. - .3 * soaked;
	ROUGHNESS = mix(ROUGH[layer], .3, soaked * .75);
	METALLIC = layer == 6 ? .65 : (layer == 18 ? .55 : 0.);
	SPECULAR = layer == 7 ? .7 : .35;
	AO = mix(1., .55 + .5 * relief.b, .6);
	AO_LIGHT_AFFECT = .25;

	if (kind == 1) {
		// A lit room: brighter low in the pane, one window in five stays dark.
		float home = step(.2, hash(floor(NODE_POSITION_WORLD.xz * 3.) + floor(world.xz * .8)));
		float pane = 1. - smoothstep(.55, .75, relief.b);
		vec3 warm = mix(vec3(1., .42, .11), vec3(1., .68, .3), field(plane * 2.3));
		EMISSION = warm * pane * home * glow * 2.4;
		ALBEDO *= mix(vec3(.55, .62, .66), vec3(.5), glow);
	} else if (kind == 5) {
		// Seen from inside: sky through old glass, brightest high in the pane.
		float pane = 1. - smoothstep(.55, .75, relief.b);
		EMISSION = outside * pane * (.72 + .5 * field(plane * 1.4 + 5.)) * 1.5;
		ALBEDO *= .3;
	} else if (kind == 2) {
		float f = .72 + .28 * sin(TIME * 9. + world.x * 13.) * sin(TIME * 5.3 + world.y * 9.);
		EMISSION = tint.rgb * tint.rgb * f * mix(.9, 3., glow);
	}
}
