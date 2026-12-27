// Two arms of light, drawn in fine streaks, that wind into the centre and burst out again (age 0 to 1).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/noise.gdshaderinc"

uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 other : source_color = vec4(1.0, 0.5, 0.2, 1.0);
uniform float age = 0.0;

const float STREAKS = 9.0; // how finely the arms are drawn
const float GATHERED = 0.6; // the age at which the arms have met

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float turn = atan(p.y, p.x) + 5.0 * log(r + 0.08) + age * 14.0;
	float arm = 0.5 + 0.5 * cos(turn);
	float across = 0.5 - 0.5 * cos(turn);
	float reach = mix(1.0, 0.12, smoothstep(0.0, GATHERED, age));
	float inside = smoothstep(reach, reach * 0.55, r);
	float out_at = smoothstep(GATHERED, 1.0, age);
	float wave = exp(-pow((r - out_at * 0.95) * 26.0, 2.0)) * step(GATHERED, age) * (1.0 - out_at);
	// Streaks run along the spiral: where the winding angle is the same, so is the light.
	vec2 way = vec2(cos(turn), sin(turn));
	float streak = smoothstep(0.35, 0.8, noise3(vec3(way * STREAKS, r * 2.0)) * 0.7 + noise3(vec3(way * STREAKS * 2.6, r * 3.0)) * 0.4);
	vec3 arms = (tint.rgb * pow(arm, 3.0) + other.rgb * pow(across, 3.0)) * mix(0.12, 1.0, streak);
	float core = exp(-r * r * 70.0) * smoothstep(0.2, GATHERED, age) * (1.0 - out_at);
	ALBEDO = arms * 2.0 * inside * (1.0 - out_at) + mix(tint.rgb, other.rgb, 0.5 + 0.5 * sin(turn)) * wave * 2.4 + vec3(core * 3.0);
	ALPHA = smoothstep(0.0, 0.1, age) * smoothstep(1.0, 0.85, r) * tint.a;
}
