// The stage of a summoned ace: the power of its attribute (elements.gdshaderinc) and a storm in its colour behind it, with
// rays and stars, over the darkened table. A monster that does not come out of its card is shown in a slanted pane with edges of light.
shader_type canvas_item;

#include "res://shaders/elements.gdshaderinc"

uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform vec4 window = vec4(0.0, 0.0, 1.0, 1.0); // of the artwork on the picture
uniform vec2 size = vec2(951.0, 669.0);
uniform vec4 tint : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform int attribute = 16; // light and the divine keep the storm and its rays alone
uniform float age = 0.0; // 0 to 1 over the whole scene
uniform float open = 1.0;
uniform float pane = 1.0; // 0: no pane, the monster stands there itself
uniform vec2 edges = vec2(0.16, 0.84); // of the pane, along the display's longer side
uniform vec2 middle = vec2(0.5, 0.46); // of the storm
uniform float mirrored = 0.0; // 1: the opponent's turns the other way

const float LEAN = 0.16;
const float TWIST = 2.6;
const float TITLE_SHADE = 0.8; // how dark the scene is where the title stands
const vec3 NIGHT = vec3(0.01, 0.01, 0.028);
const float RAYS = 9.0;
const float STORM_BESIDE = 0.3; // how much of the storm is left beside another power

vec3 art(vec2 at) {
	return texture(picture, window.xy + clamp(at, vec2(0.01), vec2(0.99)) * window.zw).rgb;
}

void fragment() {
	bool tall = size.y > size.x;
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
	float shade = clamp(0.84 + (storm + power.x) * 0.3, 0.0, 1.0);
	if (pane > 0.0) {
		float along = tall ? UV.y + (UV.x - 0.5) * LEAN : UV.x + (UV.y - 0.5) * LEAN * mix(-1.0, 1.0, mirrored); // its foot leans away from the title
		float centre = (edges.x + edges.y) * 0.5;
		vec2 at = tall ? vec2(0.5, centre) : vec2(centre, 0.5);
		float side = (edges.y - edges.x + LEAN) * (tall ? size.y : size.x);
		side = max(side, tall ? size.x : size.y);
		vec2 on_art = (UV - at) * size / side * mix(0.97, 0.88, age) + 0.5;
		float inside = smoothstep(-0.0015, 0.0015, along - edges.x) * smoothstep(-0.0015, 0.0015, edges.y - along);
		float glint = exp(-pow((along - mix(-0.4, 1.5, age * 1.6)) * 14.0, 2.0));
		color = mix(color, art(on_art) * 1.06 + glint * 0.35, inside);
		shade = max(shade, inside);
		float rim = min(abs(along - edges.x), abs(along - edges.y));
		color += mix(tint.rgb, vec3(1.0), 0.75) * (smoothstep(0.0042, 0.0022, rim) + 0.45 * exp(-rim * 60.0));
	}
	// The scene sinks into the night toward the title, without an edge.
	float beside = tall ? smoothstep(0.52, 0.86, UV.y) : smoothstep(0.62, 0.08, mix(UV.x, 1.0 - UV.x, mirrored)) * smoothstep(-0.1, 0.75, UV.y);
	color = mix(color, NIGHT, beside * TITLE_SHADE);
	shade = max(shade, beside * TITLE_SHADE);
	// Fully open it covers the table, which then need not be drawn (monster_reveal.gd).
	COLOR = vec4(color, mix(shade, 1.0, open) * open);
}
