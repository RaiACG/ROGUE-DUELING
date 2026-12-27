// Behind the page of a lost run: a red glow that smoulders along the lower edge, and embers that rise out of it.
shader_type canvas_item;

#include "res://shaders/noise.gdshaderinc"

uniform vec2 size = vec2(951.0, 669.0);
uniform vec4 tint : source_color = vec4(1.0, 0.2, 0.2, 1.0);
uniform float power = 1.0;

const float LAYERS = 3.0;
const float CELLS = 7.0; // embers side by side in the first layer
const vec3 HOT = vec3(1.0, 0.72, 0.4);

// The embers of one layer, each drifting from side to side in a column cell of its own.
float embers(vec2 p, float layer) {
	vec2 field = p * (CELLS + layer * 3.0) + vec2(layer * 5.3, TIME * (0.45 + layer * 0.12));
	vec2 cell = floor(field);
	float chance = hash3(vec3(cell, layer));
	vec2 spot = vec2(0.5 + 0.3 * sin(TIME * (0.6 + chance) + chance * TAU), 0.2 + 0.6 * fract(chance * 7.7));
	float away = length(fract(field) - spot);
	float flicker = 0.6 + 0.4 * sin(TIME * (3.0 + chance * 4.0) + chance * 40.0);
	return (smoothstep(0.05, 0.0, away) + 0.18 * exp(-away * 14.0)) * step(0.62, chance) * flicker;
}

void fragment() {
	vec2 p = UV * size / min(size.x, size.y);
	float up = 1.0 - UV.y;
	float smoke = clouds(vec3(p.x * 1.6, p.y * 2.2 + TIME * 0.16, TIME * 0.09));
	float glow = exp(-up * 3.2) * smoothstep(0.15, 0.85, smoke + 0.25 * exp(-up * 6.0));
	float sparks = 0.0;
	for (float layer = 0.0; layer < LAYERS; layer++) {
		sparks += embers(p, layer) / (1.0 + layer * 0.5);
	}
	sparks *= exp(-up * 1.7);
	vec3 deep = tint.rgb * tint.rgb;
	vec3 color = deep * glow * 0.6 + mix(tint.rgb, HOT, 0.55) * sparks;
	float light = clamp(max(color.r, max(color.g, color.b)), 0.0, 1.0);
	COLOR = vec4(color / max(light, 0.001), light * power);
}
