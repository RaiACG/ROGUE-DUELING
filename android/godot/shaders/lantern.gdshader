// A crystal lantern of the Celestial Sanctum: cut glass in a golden setting, filmed in steps of its turn
// (tools/godot/crystal_art.py). It stands upright and faces the camera; the glass takes the tint, the gold keeps its own.
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, fog_disabled;

#include "res://shaders/gilt.gdshaderinc"

uniform sampler2D film : filter_linear_mipmap; // light in the glass, light on the gold; transparent around it
uniform vec3 tint : source_color = vec3(0.35, 0.62, 1.0);
uniform float phase = 0.0; // of its turn

const vec2 CELLS = vec2(16.0, 2.0);
const float SPEED = 14.0; // steps a second
const float DEEP = 0.12; // the glass's own colour where no light comes through
const float BODY = 0.95;
const float SPARK = 0.6;

void vertex() {
	vec3 eye = normalize(INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), eye));
	float size = length(MODEL_MATRIX[1].xyz);
	mat4 turned = mat4(vec4(side * size, 0.0), vec4(cross(eye, side) * size, 0.0), vec4(eye, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * turned;
}

vec4 step_at(float number, vec2 at) {
	float index = mod(number, CELLS.x * CELLS.y);
	vec2 cell = vec2(mod(index, CELLS.x), floor(index / CELLS.x));
	// Its size on the display is the same in every step, so that no seam shows between two of them.
	return textureGrad(film, (cell + at) / CELLS, dFdx(at) / CELLS, dFdy(at) / CELLS);
}

void fragment() {
	float now = TIME * SPEED + phase;
	vec4 seen = mix(step_at(floor(now), UV), step_at(floor(now) + 1.0, UV), fract(now));
	vec3 glass = tint * tint * DEEP + tint * seen.r * BODY + vec3(seen.r * seen.r * seen.r * SPARK);
	vec3 gold = mix(GILT_DEPTH, GILT_BODY, smoothstep(0.0, 0.7, seen.g));
	gold = mix(gold, GILT_PALE, smoothstep(0.6, 0.95, seen.g)) + GILT_HOT * smoothstep(0.9, 1.0, seen.g) * 0.35;
	ALBEDO = mix(glass, alloyed(gold), smoothstep(0.0, 0.12, seen.g));
	ALPHA = seen.a;
}
