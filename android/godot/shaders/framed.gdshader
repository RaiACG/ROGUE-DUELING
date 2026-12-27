// A picture lying on a panel, cut to the panel's shape. A figure without a background (`rim` set) catches the light of its
// stage along its upper edges and sinks into the shade at its feet.
shader_type canvas_item;

#include "res://shaders/framed.gdshaderinc"

uniform vec4 rim : source_color = vec4(0.0);
uniform vec2 body = vec2(0.0, 1.0); // where the figure begins and ends in its picture

const vec2 REACH = vec2(0.006, 0.011); // how far the light reaches over the edges, by the picture's size
const float MELT = 0.84; // from here down it melts away, for the drawings end at the waist or knee
const float SHADE = 0.45; // at the feet

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	if (rim.a > 0.0) {
		float left = textureLod(TEXTURE, UV - REACH, 1.5).a;
		float right = textureLod(TEXTURE, UV + REACH * vec2(1.0, -1.0), 1.5).a;
		float edge = clamp(1.0 - min(left, right), 0.0, 1.0);
		float down = (UV.y - body.x) / (body.y - body.x);
		COLOR.a *= smoothstep(1.0, MELT, down);
		COLOR.rgb *= 1.0 - SHADE * smoothstep(0.55, 1.0, down);
		COLOR.rgb += rim.rgb * edge * rim.a * smoothstep(1.0, 0.4, down);
	}
	COLOR.a *= framed(at);
}
