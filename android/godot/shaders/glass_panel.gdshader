// A panel: dark glass with two cut corners, a thin line around it and a bright bar at its near side. `solid` turns it into
// the metal face of a main button, over which light runs. `fine`, for a computer's large display: a frame of real metal
// around deeper glass.
shader_type canvas_item;

#include "res://shaders/metal.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec2 size = vec2(200.0, 60.0);
uniform vec4 rim : source_color = vec4(0.35, 0.75, 1.0, 0.9);
uniform vec4 fill : source_color = vec4(0.03, 0.045, 0.085, 0.9);
uniform vec4 fill_end : source_color = vec4(0.05, 0.08, 0.15, 0.9);
uniform float cut = 10.0;
uniform float phase = 0.0;
uniform float solid = 0.0;
uniform float fine = 0.0;
uniform float hover = 0.0; // the mouse is over it

const float BLUR = 3.4;
const float SEE_THROUGH = 0.3;
const float BAR = 3.0;
const float HORIZON = 0.55; // of a main button, as a share of its height
const float GROOVE = 4.2; // how far within its edge
const float FRAME = 2.6; // how wide the metal is
const float SEAM = 1.3; // the dark line within it

void fragment() {
	vec2 p = UV * size;
	float edge = cut_edge(p, size, cut);
	vec3 behind = textureLod(screen, SCREEN_UV, BLUR).rgb;
	vec4 paint = mix(fill, fill_end, UV.y);
	vec3 color = mix(behind, paint.rgb, paint.a * (1.0 - SEE_THROUGH) + 0.16);
	color += rim.rgb * exp(-p.x * 0.03) * 0.1 * rim.a;
	float gleam = fract(TIME * 0.09 + phase) * 5.0 - 1.0;
	float passing = smoothstep(0.1, 0.0, abs(UV.x + UV.y * 0.3 - gleam));
	color += vec3(0.1, 0.13, 0.18) * passing;
	if (fine > 0.0) {
		// Light falls in from above and gathers along the frame; the glass darkens towards its foot.
		color *= mix(1.3, 0.8, UV.y);
		color += rim.rgb * (exp(-p.y * 0.07) * 0.13 + exp(-edge * 0.16) * 0.1) * rim.a;
		color *= smoothstep(-SEAM, SEAM * 2.0, edge - FRAME);
		float bevel = 1.25 - 0.5 * smoothstep(0.0, FRAME, edge);
		color = mix(color, metal(UV, rim.rgb) * bevel, smoothstep(FRAME + 0.3, FRAME - 0.3, edge) * rim.a);
	} else {
		color = mix(color, rim.rgb, smoothstep(BAR + 0.6, BAR - 0.4, p.x) * rim.a);
		color = mix(color, mix(rim.rgb, vec3(1.0), 0.1), smoothstep(1.7, 0.9, edge) * rim.a * 0.65);
	}
	if (solid > 0.0) {
		// A bar of brushed metal: light from above, a horizon mirrored in its middle, a groove within its bevelled edge.
		vec3 deep = rim.rgb * rim.rgb * vec3(0.72, 0.6, 0.5);
		vec3 pale = mix(rim.rgb, vec3(1.0, 0.97, 0.86), 0.55);
		vec3 face = mix(pale, rim.rgb * 0.94, smoothstep(0.05, 0.46, UV.y));
		face = mix(face, mix(deep, rim.rgb, 0.52), smoothstep(HORIZON - 0.03, HORIZON + 0.05, UV.y));
		face = mix(face, rim.rgb * 0.98, smoothstep(HORIZON + 0.05, 1.0, UV.y));
		face *= 0.97 + 0.06 * fract(sin(floor(p.y * 1.5) * 91.7) * 4375.5);
		face *= 0.9 + 0.16 * exp(-pow((UV.x - 0.5) * 2.2, 2.0));
		face += vec3(0.5, 0.46, 0.34) * smoothstep(0.16, 0.0, abs(UV.x + UV.y * 0.25 - gleam)) * 0.8;
		face = mix(face, deep * 0.75, smoothstep(0.9, 0.2, abs(edge - GROOVE)) * 0.8);
		face = mix(face, mix(pale, rim.rgb * 0.7, UV.y), smoothstep(GROOVE - 0.6, GROOVE - 1.4, edge));
		color = mix(color, face, solid);
	}
	color += rim.rgb * (0.1 + 0.4 * exp(-edge * 0.14)) * hover;
	COLOR = vec4(color, COLOR.a * smoothstep(-0.5, 0.6, edge));
}
