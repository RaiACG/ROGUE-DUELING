// The light out of an opened booster: a white heart and long uneven rays that turn slowly, over what lies behind.
shader_type canvas_item;
render_mode blend_add;

#include "res://shaders/noise.gdshaderinc"

uniform vec2 heart = vec2(0.5);
uniform vec2 size = vec2(900.0, 600.0);
uniform float power = 0.0;
uniform vec4 tint : source_color = vec4(0.5, 0.75, 1.0, 1.0);

const float REACH = 420.0; // how far the light carries, in points

// A ring of rays of uneven strength.
float rays(float angle, float count, float turn) {
	float along = fract(angle / TAU + turn) * count;
	float strength = mix(hash3(vec3(floor(along), count, 7.0)), hash3(vec3(mod(floor(along) + 1.0, count), count, 7.0)), smoothstep(0.0, 1.0, fract(along)));
	return smoothstep(0.35, 0.95, strength);
}

void fragment() {
	vec2 from = (UV - heart) * size;
	float far = length(from) / REACH;
	float angle = atan(from.y, from.x);
	float beams = rays(angle, 26.0, TIME * 0.012) * 0.7 + rays(angle, 61.0, -TIME * 0.02) * 0.35;
	float fall = exp(-far * 1.7);
	vec3 color = tint.rgb * (beams * fall * smoothstep(0.03, 0.3, far) * 0.8 + fall * fall * 0.5);
	color += mix(tint.rgb, vec3(1.0), 0.75) * exp(-far * far * 26.0) * 0.9;
	COLOR = vec4(color * power, 1.0);
}
