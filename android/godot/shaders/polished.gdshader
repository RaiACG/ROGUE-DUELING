// Letters of polished metal: bright above, tinted below a sharp horizon, with a sheen that crosses them once.
shader_type canvas_item;

uniform vec2 size = vec2(900.0, 90.0); // of the label
uniform vec2 rows = vec2(0.2, 0.8); // where its letters begin and end, as shares of its height
uniform vec4 tint : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform float age = 0.0; // 0 to 1 over the whole scene

const float HORIZON = 0.56;

varying vec2 spot;

void vertex() {
	spot = VERTEX / size;
}

void fragment() {
	float down = clamp((spot.y - rows.x) / (rows.y - rows.x), 0.0, 1.0);
	vec3 pale = mix(tint.rgb, vec3(1.0), 0.82);
	vec3 deep = mix(tint.rgb, vec3(1.0), 0.42);
	vec3 metal = down < HORIZON ? mix(vec3(1.0), pale, down / HORIZON) : mix(deep, vec3(1.0), (down - HORIZON) / (1.0 - HORIZON) * 0.75);
	float sheen = exp(-pow((spot.x + (spot.y - 0.5) * 0.08 - mix(-0.1, 1.2, clamp((age - 0.2) * 2.2, 0.0, 1.0))) * 16.0, 2.0));
	metal = mix(metal, vec3(1.0), sheen);
	// The outline and the shadow arrive dark, the letters white: only these are of metal.
	float letter = max(COLOR.r, max(COLOR.g, COLOR.b));
	COLOR.rgb = mix(COLOR.rgb, metal * (1.0 + sheen * 0.5), letter);
}
