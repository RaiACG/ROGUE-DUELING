// A whirlwind (age 0 to 1), drawn like an anime's: blades of air that wind up around it in clean strokes, each with a bright
// spine and a thin tail. A cylinder of height 1 is bent into it.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/noise.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.3, 0.95, 0.5, 1.0);
uniform vec4 heart : source_color = vec4(0.9, 1.0, 0.92, 1.0);
uniform float age = 0.0;
uniform float seed = 0.0;
uniform float foot = 0.4; // its radius at the table
uniform float height = 4.2;

const float SIDE = 0.5; // the share of a cylinder's picture that is its side
const float MOUTH = 3.6; // its radius at the top, by that at the foot
const float SWAY = 0.35;
const float CLIMB = 3.0; // strokes side by side that wind around it; whole, so that they meet behind it
const float SPIN = 2.6; // turns while it stands

varying float up;

void vertex() {
	up = 1.0 - UV.y / SIDE;
	float grown = 1.0 - pow(1.0 - min(age * 2.6, 1.0), 3.0);
	float radius = foot * mix(1.0, MOUTH, pow(up, 1.5)) * mix(0.4, 1.0 + age * 0.4, grown);
	VERTEX.xz = normalize(VERTEX.xz) * radius;
	VERTEX.x += sin(up * 4.0 + age * 9.0 + seed) * SWAY * up;
	VERTEX.z += cos(up * 3.0 + age * 8.0 + seed) * SWAY * up;
	VERTEX.y = up * height * grown;
}

// The strokes of one layer: how much ink is here (x), and how near its spine (y).
vec2 blades(float around, float rows, float speed, float number) {
	float climb = up * rows - around * CLIMB;
	float strand = floor(climb);
	// The way along the stroke goes on behind the whirl.
	float along = around + strand / CLIMB + age * speed;
	float here = noise3(vec3(along * 3.4, mod(strand, CLIMB) * 7.0 + number, seed));
	float width = smoothstep(0.42, 0.75, here) * 0.42;
	float away = abs(climb - strand - 0.5);
	float soft = fwidth(climb) + 0.02;
	return vec2(smoothstep(width + soft, width - soft, away) * step(0.01, width), smoothstep(width * 0.55, width * 0.2, away));
}

void fragment() {
	vec2 near = blades(UV.x, 9.0, SPIN, 0.0);
	vec2 far = blades(UV.x, 5.0, SPIN * 0.7, 40.0);
	float ink = max(near.x, far.x * 0.6);
	float spine = near.x * near.y;
	vec3 color = mix(tint.rgb * tint.rgb * 0.55, tint.rgb, near.x);
	ALBEDO = mix(color, heart.rgb * 1.2, spine);
	float ends = smoothstep(0.0, 0.06, up) * smoothstep(1.0, 0.7, up);
	// It runs out at the foot first, as if it lifted off.
	float gone = smoothstep(0.5, 1.0, age);
	ALPHA = ink * ends * smoothstep(gone * 1.1 - 0.15, gone * 1.1, up + 0.001) * smoothstep(1.0, 0.8, age) * tint.a;
}
