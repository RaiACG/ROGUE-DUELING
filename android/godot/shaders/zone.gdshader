// The light over a zone that can be chosen, with bright corner brackets; the zone itself is carved into the table.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

uniform vec4 rim : source_color = vec4(0.55, 0.8, 1.0, 0.7);
uniform vec2 size = vec2(1.5, 1.62);
uniform float lit = 0.0;

void fragment() {
	vec2 p = abs(UV - 0.5) * size;
	vec2 h = size * 0.5 - 0.03;
	float d = max(p.x - h.x, p.y - h.y);
	float w = fwidth(d);
	float bracket = smoothstep(0.02 + w, 0.02, abs(d + 0.022)) * step(h.x + h.y - 0.5, p.x + p.y) * step(d, 0.0);
	float inside = step(d, 0.0);
	float halo = inside * exp(d * 5.5);
	float pulse = 0.65 + 0.35 * sin(TIME * 5.0);
	bracket *= lit;
	ALBEDO = rim.rgb * (bracket * 1.2 + halo * lit * pulse * 1.3 + lit * 0.12 * inside);
	ALPHA = clamp(bracket * rim.a * 0.85 + inside * lit * pulse * halo, 0.0, 1.0);
}
