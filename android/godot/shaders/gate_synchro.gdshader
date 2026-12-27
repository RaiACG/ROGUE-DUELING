// The gate of a Synchro Summon: a flight through rings of green light, one for each Level of the Tuner, towards the stars
// that line up and become a beam.
shader_type canvas_item;

#include "res://shaders/gate.gdshaderinc"

uniform float count = 4.0; // the rings
uniform float stars_shown = 6.0;
uniform sampler2D star : source_color, repeat_disable, filter_linear_mipmap; // a golden one that turns (tools/godot/star_art.py)

const vec3 GREEN = vec3(0.12, 1.0, 0.42);
const vec3 DEEP = vec3(0.0, 0.16, 0.2);
const vec3 GOLD = vec3(1.0, 0.72, 0.2);
const float STEPS = 16.0; // of half a turn in the picture
const float STAR_ROOM = 1.05; // half the width of a step, by the star's size
const float LOOSE_STAR = 0.115; // the size of a star before it finds its place
const float TURNS = 2.6; // how often half around on the way
const float NEAREST_STAR = 0.52; // the size of the first in line; each further one is so much smaller
const float STAR_SHRINK = 0.76;
const float POINTED = 1.75; // how slender the points of a star are
const float FIRST_RING = 1.2; // how far away the first ring is, and the gap to the next
const float RING_GAP = 0.75;
const float FLIGHT = 6.5; // how far the view flies

// How far outside a star of five points a place is, by the star's own size: below 0 it lies within.
float beyond_star(vec2 p, float radius) {
	float angle = mod(atan(p.x, -p.y) + PI / 5.0, TAU / 5.0) - PI / 5.0;
	return (length(p) * cos(angle) + abs(length(p) * sin(angle)) * POINTED) / radius - 1.0;
}

// The golden star at `p`, by its size, `turn` half turns around.
vec4 gold_star(vec2 p, float turn) {
	vec2 at = clamp(p / STAR_ROOM * 0.5 + 0.5, vec2(0.02), vec2(0.98));
	float step_now = floor(fract(turn) * STEPS);
	vec4 now = textureLod(star, vec2((step_now + at.x) / STEPS, at.y), 0.0);
	vec4 next = textureLod(star, vec2((mod(step_now + 1.0, STEPS) + at.x) / STEPS, at.y), 0.0);
	return mix(now, next, fract(fract(turn) * STEPS));
}

void fragment() {
	vec2 p = gate_place(UV);
	float far = length(p);
	float flight = age * age * FLIGHT;
	// The walls of the tunnel are clouds that rush by.
	float turn = atan(p.y, p.x) / TAU;
	float deep = 0.5 / (far + 0.05);
	float wall = cloud(vec2(turn * 3.0 + age * 0.2, deep * 0.35 + flight * 0.35));
	float fine = cloud(vec2(turn * 8.0, deep * 0.12 + flight * 0.5));
	vec3 color = DEEP * (0.35 + 1.6 * wall * smoothstep(0.1, 1.2, far));
	color += GREEN * pow(smoothstep(0.5, 0.86, fine), 3.0) * smoothstep(0.15, 1.1, far) * 0.9;
	for (float i = 0.0; i < count; i++) {
		float away = FIRST_RING + i * RING_GAP - flight * 0.8;
		if (away < 0.12) {
			continue;
		}
		float radius = 0.78 / away;
		float near = smoothstep(4.5, 0.8, away) * smoothstep(0.12, 0.35, away);
		float wide = 0.012 / away;
		float shine = 0.75 + 0.45 * sin(turn * TAU * 3.0 + age * 14.0 + i * 1.7);
		color += GREEN * (glow(far - radius, wide) * 0.55 + smoothstep(wide * 2.6, wide * 1.4, abs(far - radius))) * near * shine;
		color += vec3(0.75, 1.0, 0.85) * smoothstep(wide, wide * 0.4, abs(far - radius)) * near * shine;
		// A finer ring inside it, set with marks.
		float inner = radius * 0.88;
		color += GREEN * smoothstep(wide, 0.0, abs(far - inner)) * near * step(0.35, fract(turn * 24.0 + age * 2.0)) * 0.7;
	}
	// The Levels: golden stars that turn into outlines of light and line up one behind the other, as a tunnel of stars.
	float gather = smoothstep(0.27, 0.57, age);
	float outlined = smoothstep(0.33, 0.43, age);
	float melt = smoothstep(0.62, 0.84, age);
	for (float i = 0.0; i < stars_shown; i++) {
		float step_wide = min(0.3, 1.5 / stars_shown);
		vec2 loose = vec2((i - (stars_shown - 1.0) * 0.5) * step_wide, sin(i * 2.4 + age * 6.0) * 0.12);
		vec2 spot = turned((1.0 - gather) * (age * 2.0 + i) + age * 1.2) * (p - loose * (1.0 - gather));
		float lined_up = NEAREST_STAR * pow(STAR_SHRINK, i) * (1.0 - 0.85 * melt);
		float beyond = beyond_star(spot, mix(LOOSE_STAR, lined_up, gather * gather));
		vec3 outline = GREEN * glow(beyond, 0.03) * 0.7 + mix(GREEN, vec3(1.0), 0.6) * smoothstep(0.045, 0.02, abs(beyond)) * 2.2;
		float there = smoothstep(0.0, 0.12, age) * (1.0 - outlined);
		vec4 solid = gold_star((p - loose * (1.0 - gather)) / LOOSE_STAR, age * TURNS + i * 0.37);
		color += GOLD * exp(-max(beyond, 0.0) * 3.5) * 0.35 * there;
		color = mix(color, unbent(solid.rgb), solid.a * there);
		color += outline * outlined * 0.85;
	}
	// The beam.
	float beam = smoothstep(0.55, 0.85, age);
	color += mix(GREEN, vec3(1.0), 0.6) * glow(p.y, 0.001 + 0.05 * beam) * beam * 0.9 + GREEN * glow(p.x, 0.001 + 0.02 * beam) * beam * 0.35;
	color += stars(p, 3.5, 120.0) * mix(GREEN, vec3(1.0), 0.6) * 1.4;
	COLOR = gate_picture(color, UV, vec3(0.6, 1.0, 0.75));
}
