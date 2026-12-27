// The ribbon behind something that flies. UV.x is how long ago it passed (0: now, 1: the light is out), UV.y runs across.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/temper.gdshaderinc"

uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	float rest = 1.0 - clamp(UV.x, 0.0, 1.0);
	float off = abs(UV.y * 2.0 - 1.0);
	// A thread of light inside a wide, faint glow; both draw together towards the end.
	float glow = exp(-off * off * mix(26.0, 5.0, rest)) * smoothstep(1.0, 0.6, off);
	float thread = smoothstep(0.03 + 0.17 * rest, 0.0, off);
	float light = (glow * 0.4 + thread * 0.75) * rest * rest;
	ALBEDO = temper(tint.rgb, clamp(thread * rest + glow * 0.35, 0.0, 1.0)) * 1.7;
	ALPHA = clamp(light * smoothstep(0.0, 0.04, UV.x), 0.0, 1.0) * tint.a;
}
