// A picture cut to a slanted window, fading at its ends. A duelist without a background stands before a coloured light.
shader_type canvas_item;

#include "res://shaders/framed.gdshaderinc"

uniform float slant = 0.12;
uniform vec4 window = vec4(0.0, 0.0, 1.0, 1.0); // the part of the picture that is shown
uniform vec4 light : source_color = vec4(0.0);

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float x = UV.x + (UV.y - 0.5) * slant;
	float edge = smoothstep(slant * 0.5, slant * 0.5 + 0.12, x) * smoothstep(1.0 - slant * 0.5, 0.88 - slant * 0.5, x);
	vec4 art = texture(TEXTURE, window.xy + UV * window.zw);
	art.rgb *= 1.08;
	if (light.a > 0.0) {
		vec3 stage = light.rgb * (0.12 + 0.75 * exp(-dot(UV - vec2(0.5, 0.4), UV - vec2(0.5, 0.4)) * 7.0));
		art = vec4(mix(stage, art.rgb, art.a), 1.0);
	}
	COLOR = vec4(art.rgb, art.a * edge * framed(at));
}
