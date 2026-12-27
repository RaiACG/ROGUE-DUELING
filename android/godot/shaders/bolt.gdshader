// A bolt that strikes from the sky (age 0 to 1): a jagged trunk with side arms. It is there at once, leaps to another way
// twice and burns out from the top. The pane stands on the place it strikes.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/temper.gdshaderinc"

uniform vec4 tint : source_color = vec4(1.0);
uniform float age = 0.0;
uniform float seed = 0.0;
uniform float slim = 0.4; // the pane's width by its height

const float LEAPS = 3.0;
const float SWAY = 0.2; // how far it strays from the middle, by the pane's height
const int ARMS = 4;
const float TRUNK = 0.017; // half its width, by the pane's height
const float ARM = 0.0075;

float hash(float n) {
	return fract(sin(n * 91.7 + seed) * 43758.5453);
}

// A line of straight pieces, `count` of them from top to bottom, from -1 to 1.
float jagged(float down, float count, float number) {
	float piece = floor(down * count);
	return mix(hash(piece + number), hash(piece + 1.0 + number), fract(down * count)) * 2.0 - 1.0;
}

// How far the trunk is from the middle at this height; it ends where it strikes.
float trunk(float down, float leap) {
	float stray = jagged(down, 7.0, leap * 31.0) + 0.35 * jagged(down, 19.0, leap * 57.0 + 9.0);
	return stray * SWAY * slim * smoothstep(1.0, 0.75, down);
}

float shine(float away, float width) {
	return smoothstep(width, width * 0.3, away) + 0.32 * exp(-away / (width * 5.0));
}

void fragment() {
	float down = UV.y;
	float x = (UV.x - 0.5) * slim;
	float leap = floor(min(age * 1.8, 0.999) * LEAPS);
	float middle = trunk(down, leap);
	// It swells towards the ground, and thins as it burns out.
	float burnt = 1.0 - smoothstep(0.3, 1.0, age);
	float width = TRUNK * mix(0.55, 1.25, down) * mix(0.35, 1.0, burnt);
	float light = shine(abs(x - middle), width);
	for (int i = 0; i < ARMS; i++) {
		float number = float(i) * 13.0 + leap * 71.0;
		float from = mix(0.12 + float(i) * 0.18, 0.24 + float(i) * 0.18, hash(number));
		float reach = mix(0.14, 0.32, hash(number + 1.0));
		float share = (down - from) / reach;
		float side = hash(number + 2.0) < 0.5 ? -1.0 : 1.0;
		float way = trunk(from, leap) + side * share * reach * 0.55 + jagged(down, 24.0, number) * 0.018 * share;
		light += shine(abs(x - way), ARM * (1.0 - share * 0.7)) * step(0.0, share) * smoothstep(1.0, 0.7, share) * 0.8;
	}
	float gone = smoothstep(0.35, 1.0, age) * 1.2;
	float shown = smoothstep(gone - 0.25, gone, down + 0.02) * smoothstep(0.0, 0.12, down) * burnt;
	shown *= smoothstep(0.5, 0.3, abs(UV.x - 0.5)) * smoothstep(1.0, 0.985, down);
	ALBEDO = temper(tint.rgb, clamp(light * 0.85, 0.0, 1.0)) * 2.0;
	ALPHA = clamp(light * shown, 0.0, 1.0) * tint.a;
}
