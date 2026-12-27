// Electric arcs that crackle around a place (age 0 to 1): thin, jagged lines that leap out of its middle, bent to one side,
// and jump to another way twice. A single pane turned to the camera.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/temper.gdshaderinc"

uniform vec4 tint : source_color = vec4(1.0);
uniform float age = 0.0;
uniform float seed = 0.0;

const int ARCS = 5;
const float LEAPS = 3.0;
const float THIN = 0.011; // half a line's width, by half the pane

float hash(float n) {
	return fract(sin(n * 91.7 + seed) * 43758.5453);
}

// A line of straight pieces, from -1 to 1.
float jagged(float along, float number) {
	float piece = floor(along);
	return mix(hash(piece + number), hash(piece + 1.0 + number), fract(along)) * 2.0 - 1.0;
}

void vertex() {
	// Turned to the camera wherever it stands.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p);
	float leap = floor(min(age, 0.999) * LEAPS);
	float light = 0.0;
	for (int i = 0; i < ARCS; i++) {
		float number = float(i) * 17.0 + leap * 53.0;
		float way = (float(i) + hash(number) * 0.8) / float(ARCS) * TAU;
		vec2 along = vec2(cos(way), sin(way));
		float out_far = dot(p, along);
		float from = mix(0.08, 0.3, hash(number + 1.0));
		float to = mix(0.55, 0.96, hash(number + 2.0));
		float bend = (hash(number + 3.0) - 0.5) * 0.9 * out_far * out_far;
		float stray = jagged(out_far * 9.0, number + 4.0) * 0.085 + jagged(out_far * 23.0, number + 5.0) * 0.03;
		float away = abs(dot(p, vec2(-along.y, along.x)) - bend - stray);
		float share = clamp((out_far - from) / (to - from), 0.0, 1.0);
		float width = THIN * mix(1.3, 0.4, share);
		float shown = smoothstep(from, from + 0.14, out_far) * step(out_far, to) * smoothstep(1.0, 0.8, share);
		light += (smoothstep(width, width * 0.3, away) + 0.3 * exp(-away / (width * 4.0))) * shown;
	}
	float fade = smoothstep(1.0, 0.55, age) * smoothstep(1.0, 0.85, far);
	ALBEDO = temper(tint.rgb, clamp(light * 0.85, 0.0, 1.0)) * 1.8;
	ALPHA = clamp(light, 0.0, 1.0) * fade * tint.a;
}
