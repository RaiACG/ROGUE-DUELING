// An expanding shock ring (age 0 to 1): a clear edge that thins as it runs out, and a veil of fine streaks behind it.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/noise.gdshaderinc"
#include "res://shaders/temper.gdshaderinc"

uniform vec4 tint : source_color = vec4(1.0);
uniform float age = 0.0;

const float REACH = 0.92;
const float STREAKS = 11.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 way = p / max(r, 0.001);
	float at = (1.0 - pow(1.0 - age, 3.0)) * REACH;
	float edge = exp(-pow((r - at) * mix(14.0, 48.0, age), 2.0));
	// The veil hangs behind the edge, never before it.
	float behind = max(at - r, 0.0);
	float veil = exp(-behind * 7.0) * step(r, at) * smoothstep(0.0, 0.25, r);
	float streaks = noise3(vec3(way * STREAKS, r * 1.5));
	veil *= mix(0.15, 1.0, streaks * streaks * 1.6) * 0.5;
	float core = exp(-r * r * 9.0) * pow(1.0 - age, 2.0) * 1.6;
	ALBEDO = temper(tint.rgb, edge * (1.0 - age * 0.8) + core * 0.6) * 1.5;
	ALPHA = clamp((edge + veil + core) * (1.0 - age) * step(r, 1.0), 0.0, 1.0) * tint.a;
}
