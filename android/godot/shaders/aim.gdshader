// The arrow of light from an attacking monster to its target: a blade that swells from a thread to its barbed head, with
// light streaming along it.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(0.3, 0.8, 1.0, 1.0);
uniform float span = 4.0; // its length, by its width
uniform float reach = 1.0; // how much of it has shot out
uniform float seen = 1.0;

const float HEAD = 1.0; // the head's length, by the arrow's width
const float BARB = 0.16; // how far its corners lie back
const float HEAD_HALF = 0.7; // half its width, of 1
const float TAIL = 0.05;
const float NECK = 0.34;
const float PACE = 1.5; // streams of light that pass in a second
const float SPACING = 1.7; // between them, by the arrow's width
const float EDGE = 0.055;

void fragment() {
	float side = abs(UV.y - 0.5) * 2.0;
	float before_tip = (reach - UV.x) * span;
	float grown = clamp(UV.x / max(reach, 0.01), 0.0, 1.0);
	float shaft = mix(TAIL, NECK, grown * grown) - side;
	float head = min(HEAD_HALF * before_tip / HEAD - side, (HEAD - BARB + side * BARB / HEAD_HALF - before_tip) * 0.9);
	float inside = max(before_tip > HEAD * 0.6 ? shaft : -1.0, head);
	float soft = max(fwidth(inside), 0.004);
	float body = smoothstep(-soft, soft, inside);
	float rim = smoothstep(EDGE + soft, EDGE - soft, inside) * body;
	float halo = exp(inside * 9.0) * step(inside, 0.0) * smoothstep(1.0, 0.7, side) * step(-0.3, before_tip);
	// Each stream is a swept wedge with a bright front.
	float run = fract((UV.x * span - side * 0.55) / SPACING - TIME * PACE);
	float stream = pow(run, 3.0) * smoothstep(1.0, 0.97, run);
	vec3 strong = pow(tint.rgb, vec3(2.2));
	vec3 color = strong * mix(0.7, 1.15, grown);
	color = mix(color, mix(tint.rgb, vec3(1.0), 0.35) * 1.2, stream);
	color = mix(color, mix(tint.rgb, vec3(1.0), 0.75) * 1.4, rim);
	color = mix(strong * 1.5, color, body);
	ALBEDO = color;
	float begins = smoothstep(0.0, 0.22, UV.x);
	ALPHA = clamp(max(body * mix(0.9, 1.0, max(rim, stream)), halo * 0.6) * begins, 0.0, 1.0) * seen;
}
