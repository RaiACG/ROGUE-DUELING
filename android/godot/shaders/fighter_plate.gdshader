// The plate under a duelist's name before a duel: dark glass that begins at the display's edge and ends in a slant, with a
// bright line in the duelist's colour above and below.
shader_type canvas_item;

uniform vec4 tint : source_color = vec4(0.2, 0.5, 1.0, 1.0);
uniform vec2 size = vec2(500.0, 84.0);
uniform float mirrored = 0.0;
uniform float age = 0.0; // light runs over it once

const float SLANT = 34.0;
const float LINE = 2.5;

void fragment() {
	vec2 at = vec2(mix(UV.x, 1.0 - UV.x, mirrored), UV.y) * size;
	float left = size.x - SLANT * at.y / size.y - at.x; // to its slanted end
	float inside = clamp(left + 0.5, 0.0, 1.0);
	vec3 color = mix(vec3(0.005, 0.01, 0.025), tint.rgb * 0.16, UV.y);
	float edge = min(at.y, size.y - at.y);
	float line = smoothstep(LINE, LINE * 0.4, edge);
	line = max(line, smoothstep(LINE * 2.2, LINE * 1.4, left));
	color = mix(color, mix(tint.rgb, vec3(1.0), 0.35), line);
	color += tint.rgb * 0.35 * exp(-edge * 0.16);
	float run = (at.x + at.y * 0.4) / size.x - mix(-0.2, 1.3, age);
	color += mix(tint.rgb, vec3(1.0), 0.5) * exp(-run * run * 260.0) * 0.5;
	COLOR = vec4(color, inside * mix(0.86, 1.0, line));
}
