// The stage behind a duelist or relic: a disc of light with fine rings at the height of the head, a spotlight from above
// that lands on the floor, and dust that rises through it.
shader_type canvas_item;

#include "res://shaders/framed.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.3, 0.72, 1.0, 1.0);
uniform float phase = 0.0; // so that no two stages move alike

const float HEAD = 0.4; // the height of the disc's middle
const float DISC = 0.34; // its size, by the stage's shorter side
const float FLOOR = 0.93;
const float DUST = 7.0; // cells across

varying vec2 at;

void vertex() {
	at = VERTEX;
}

float ring(float away, float radius, float width) {
	return smoothstep(width, 0.0, abs(away - radius));
}

void fragment() {
	vec2 size = at / max(UV, vec2(0.001));
	float unit = min(size.x, size.y);
	vec2 p = (at - size * vec2(0.5, HEAD)) / unit;
	float away = length(p);
	float turn = atan(p.y, p.x);
	vec3 deep = tint.rgb * tint.rgb * 0.16 + vec3(0.012, 0.016, 0.035);
	vec3 color = mix(deep * 1.7, deep * 0.55, smoothstep(0.0, 1.0, UV.y));
	color += tint.rgb * 0.5 * exp(-away * away * 6.0);
	color += tint.rgb * 0.2 * smoothstep(DISC, DISC - 0.012, away) * (0.55 + 0.45 * smoothstep(DISC, -DISC, p.y));
	float hair = 1.4 / unit;
	float ticks = smoothstep(0.42, 0.5, abs(fract((turn + TIME * 0.03 + phase) * 48.0 / TAU) - 0.5));
	float rings = ring(away, DISC, hair * 1.6) + 0.5 * ring(away, DISC + 0.05, hair);
	rings += ticks * smoothstep(hair, 0.0, abs(away - DISC - 0.025) - 0.012) * 0.7;
	color += mix(tint.rgb, vec3(1.0), 0.4) * rings * 0.42;
	// The spotlight and where it lands.
	float cone = smoothstep(0.17 + UV.y * 0.36, 0.0, abs(p.x));
	color += mix(tint.rgb, vec3(1.0), 0.3) * cone * mix(0.24, 0.03, UV.y);
	vec2 ground = (at - size * vec2(0.5, FLOOR)) / (unit * vec2(0.5, 0.085));
	color += tint.rgb * 0.55 * exp(-dot(ground, ground) * 1.4);
	// Dust in the light.
	vec2 drift = vec2(p.x, p.y + TIME * 0.02 + phase) * DUST;
	vec2 cell = floor(drift);
	vec2 chance = fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5);
	float speck = smoothstep(0.07, 0.0, length(fract(drift) - 0.2 - chance * 0.6)) * step(0.5, chance.x);
	color += mix(tint.rgb, vec3(1.0), 0.5) * speck * (0.3 + 0.3 * sin(TIME + chance.y * 30.0)) * cone;
	color *= 1.0 - 0.45 * smoothstep(0.32, 0.75, length(UV - 0.5));
	COLOR = vec4(color, COLOR.a * framed(at));
}
