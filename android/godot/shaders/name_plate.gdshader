// The ground under a summoned ace's name: dark glass that melts into the scene at both ends, between two hairlines of light in
// the attribute's colour. The lines run out from the middle, then a glint passes along them.
shader_type canvas_item;

uniform vec2 size = vec2(900.0, 90.0);
uniform vec4 tint : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform float age = 0.0; // 0 to 1 over the whole scene

const float GLASS = 0.72;
const float LINE = 1.1; // half of its width
const float OPENING = 0.14; // the share of the scene in which it opens
const vec3 NIGHT = vec3(0.012, 0.014, 0.035);

void fragment() {
	float across = abs(UV.x - 0.5) * 2.0;
	float opened = 1.0 - pow(1.0 - clamp(age / OPENING, 0.0, 1.0), 3.0);
	float reach = max(opened, 0.001);
	float ends = smoothstep(reach, reach * 0.35, across);
	float edge = min(UV.y, 1.0 - UV.y) * size.y;
	float glass = ends * GLASS * smoothstep(0.0, 1.5, edge);
	// A breath of the attribute's light lies on the glass near its lines.
	vec3 color = NIGHT + tint.rgb * 0.22 * exp(-edge / (size.y * 0.13)) * ends;
	float thin = smoothstep(reach, reach * 0.1, across);
	float line = smoothstep(LINE + 1.0, LINE, abs(edge - LINE - 1.0)) * thin;
	float glint = exp(-pow((UV.x - mix(-0.2, 1.3, clamp((age - OPENING) * 1.9, 0.0, 1.0))) * 9.0, 2.0));
	color = mix(color, mix(tint.rgb, vec3(1.0), 0.45 + 0.55 * glint), line);
	color += tint.rgb * glint * 0.12 * ends;
	COLOR = vec4(color, max(glass, line * (0.75 + 0.25 * glint)));
}
