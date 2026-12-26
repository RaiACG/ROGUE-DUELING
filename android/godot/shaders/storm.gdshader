// The power of a summoned ace's attribute (elements.gdshaderinc) and a storm in its colour, with rays and stars: the ground
// of its scene (reveal.gdshader), which gets how far it covers the table as its alpha. Soft light, drawn with fewer points
// than the display has (summon_storm.gd).
shader_type canvas_item;
render_mode blend_disabled;

#include "res://shaders/elements.gdshaderinc"

uniform vec2 size = vec2(951.0, 669.0);
uniform vec4 tint : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform int attribute = 16; // light and the divine keep the storm and its rays alone
uniform float age = 0.0; // 0 to 1 over the whole scene
uniform vec2 middle = vec2(0.5, 0.46); // of the storm
uniform float mirrored = 0.0; // 1: the opponent's turns the other way

const float TWIST = 2.6;
const float RAYS = 9.0;
const float STORM_BESIDE = 0.3; // how much of the storm is left beside another power

void fragment() {
	float shorter = min(size.x, size.y);
	vec2 p = (UV - middle) * size / shorter * 2.0;
	p.x *= mix(1.0, -1.0, mirrored);
	float far = length(p);
	// The storm: clouds wound around the middle, torn into long arms.
	float turn = TWIST * log(far + 0.25) - age * 2.6;
	vec2 wound = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	float arms = cloud(wound * vec2(1.3, 3.6) + 4.0);
	arms *= 0.45 + cloud(wound * 0.9 + 11.0);
	float storm = smoothstep(0.24, 0.72, arms) * exp(-far * 0.95) * 2.1;
	bool elemental = attribute == EARTH || attribute == WATER || attribute == FIRE || attribute == WIND || attribute == DARK;
	storm *= elemental ? STORM_BESIDE : 1.0;
	float heart = exp(-far * far * 1.3);
	vec3 rich = tint.rgb * tint.rgb * 0.9 + tint.rgb * 0.12;
	vec3 color = rich * (storm * 0.85 + heart * 0.5) + mix(tint.rgb, vec3(1.0), 0.4) * pow(storm, 3.0) * 0.16;
	vec2 power = power_of(attribute, p, age) * smoothstep(0.0, 0.12, age);
	color += rich * power.x * 1.25 + core_of(attribute, tint.rgb) * power.y * 0.9;
	// Rays that sweep around behind the monster.
	vec2 way = p / max(far, 0.001);
	float ray = pow(noise(way * RAYS * 0.4 + age * 1.2) * noise(way * RAYS - age * 0.9 + 5.0), 1.6);
	color += tint.rgb * ray * smoothstep(0.1, 0.8, far) * exp(-far * 0.7) * 1.2;
	// Stars that fly outwards.
	for (float layer = 0.0; layer < 2.0; layer++) {
		vec2 grid = p * (3.2 + layer * 2.4) * (1.25 - age * 0.45) + layer * 7.3;
		vec2 cell = floor(grid);
		float chance = hash(cell + layer);
		vec2 off = fract(grid) - 0.5 - (vec2(hash(cell + 3.0), hash(cell + 5.0)) - 0.5) * 0.6;
		float spark = 0.012 / (abs(off.x * off.y) * 60.0 + dot(off, off) * 3.0 + 0.012);
		color += mix(tint.rgb, vec3(1.0), 0.6) * spark * step(0.78, chance) * (0.35 + 0.65 * abs(sin(age * 9.0 + chance * 40.0))) * smoothstep(0.5, 0.2, length(off));
	}
	color += mix(tint.rgb, vec3(1.0), 0.6) * pow(1.0 - age, 14.0) * exp(-far * 1.2) * 1.6;
	COLOR = vec4(color, clamp(0.84 + (storm + power.x) * 0.3, 0.0, 1.0));
}
