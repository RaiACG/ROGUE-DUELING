// The mark on a card the player may choose: golden brackets that breathe around it, light that runs round its edge and a
// glow that spills onto the table.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.78, 0.3, 1.0);
uniform vec2 card = vec2(0.5, 0.73); // half the card
uniform vec2 size = vec2(1.0, 1.2); // half this quad
uniform float shown = 1.0;

const float BEAT = 4.2;
const float APART = 0.07; // the brackets from the card
const float SWAY = 0.035;
const float FROM_AFAR = 0.35; // they close in from here
const float ARM = 0.3; // of a bracket, along each side
const float THICK = 0.034;

float box(vec2 p, vec2 half_size) {
	vec2 off = abs(p) - half_size;
	return length(max(off, vec2(0.0))) + min(max(off.x, off.y), 0.0);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * size;
	float beat = 0.5 + 0.5 * sin(TIME * BEAT);
	float apart = APART + SWAY * beat + (1.0 - shown) * FROM_AFAR;
	float ring = box(p, card + apart);
	float soft = fwidth(ring);
	vec2 corner = card + apart - abs(p);
	float near_corner = step(max(corner.x, corner.y), ARM + 0.1) * step(min(corner.x, corner.y), ARM);
	float bracket = smoothstep(THICK + soft, THICK - soft, abs(ring)) * near_corner;
	float ink = smoothstep(THICK * 2.1 + soft, THICK * 1.4, abs(ring)) * near_corner;
	float edge = box(p, card);
	float outside = step(0.0, edge);
	float turn = atan(p.y / size.y, p.x / size.x) / TAU;
	float run = pow(fract(turn * 2.0 - TIME * 0.55), 5.0);
	float line = smoothstep(0.03 + soft, 0.012, abs(edge - 0.012));
	float fade = smoothstep(0.0, 0.22, min(size.x - abs(p.x), size.y - abs(p.y)));
	float glow = exp(-max(edge, 0.0) * 7.0) * outside * mix(0.55, 0.9, beat) * fade;
	vec3 bright = mix(tint.rgb, vec3(1.0), 0.35) * 1.5;
	vec3 color = tint.rgb * 1.3;
	color = mix(color, bright, max(line * run, glow * 0.3));
	color = mix(color, vec3(0.03, 0.015, 0.0), ink * 0.8);
	color = mix(color, bright, bracket);
	ALBEDO = color;
	ALPHA = clamp(max(max(glow, line * mix(0.5, 1.0, run)), max(ink * 0.75, bracket)), 0.0, 1.0) * shown;
}
