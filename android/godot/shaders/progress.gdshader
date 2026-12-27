// How far a wait has come: a dark track with a slanted end, filled with gold that glows where it grows.
shader_type canvas_item;

uniform vec2 size = vec2(320.0, 18.0);
uniform float share = 0.0;

const vec3 GOLD = vec3(1.0, 0.72, 0.25);
const vec3 DEEP_GOLD = vec3(0.62, 0.3, 0.05);
const float HALF_HEIGHT = 3.5; // of the bar; the rest is room for its light
const float LEAN = 0.8;

void fragment() {
	vec2 at = UV * size;
	float off = at.y - size.y * 0.5;
	float along = at.x + off * LEAN;
	float left = size.y * 0.5;
	float right = size.x - size.y * 0.5;
	float tip = mix(left, right, share);
	float row = clamp(HALF_HEIGHT + 0.5 - abs(off), 0.0, 1.0);
	float track = row * clamp(along - left + 0.5, 0.0, 1.0) * clamp(right - along + 0.5, 0.0, 1.0);
	float full = track * clamp(tip - along + 0.5, 0.0, 1.0);
	vec3 gold = mix(vec3(1.0, 0.9, 0.62), DEEP_GOLD, smoothstep(-HALF_HEIGHT, HALF_HEIGHT, off));
	gold = mix(gold, GOLD, 0.45) + vec3(1.0, 0.85, 0.5) * pow(fract(along / size.x - TIME * 0.6), 12.0) * 0.6;
	float near_tip = exp(-length(vec2((along - tip) * 0.35, off)) * 0.55) * step(0.001, share);
	vec3 color = mix(vec3(0.01, 0.02, 0.05), gold, full);
	color += vec3(1.0, 0.88, 0.6) * near_tip;
	COLOR = vec4(color, max(track * mix(0.72, 1.0, full), near_tip));
}
