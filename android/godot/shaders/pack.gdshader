// A booster pack of foil: its picture bulges, crinkles and catches light. A line of light cuts it open below its upper
// seam; then `part` draws the strip that comes off or what is left of the pack.
shader_type canvas_item;

#include "res://shaders/noise.gdshaderinc"

const float STRIP = 1.0;
const float SEAM = 0.1; // where it is cut, from the top
const float TEETH = 46.0;
const float TOOTH = 0.006;
const float LEAN = 1.5; // the steepest of `creases`
const float DARKEST = 0.38; // the picture in the folds, and where the foil faces the light
const float BRIGHTEST = 1.22;

uniform sampler2D creases : filter_linear_mipmap; // of a pouch full of air (tools/godot/foil_art.py)
uniform float part = 0.0; // 0 for the whole pack, STRIP, or 2 for the rest of it
uniform float cut = 0.0; // how far the light has cut, from left to right
uniform float glow = 0.0; // the light that comes out of the opening
uniform vec4 tint : source_color = vec4(0.6, 0.85, 1.0, 1.0);

// The way the foil faces at a place; the welded ends lie flatter.
vec3 foil(vec2 at, float weld) {
	vec2 lean = (texture(creases, at).rg - 0.5) * 2.0 * LEAN;
	return normalize(vec3(lean * (1.0 - 0.75 * weld), 1.0));
}

void fragment() {
	vec2 at = UV;
	float torn = SEAM + (noise3(vec3(at.x * 34.0, 3.0, 0.0)) - 0.5) * 0.012;
	float line = at.y - torn;
	// Both ends are pinked.
	float tooth = abs(fract(at.x * TEETH) - 0.5) * 2.0 * TOOTH;
	float shape = smoothstep(0.0, 0.0015, at.y - tooth) * smoothstep(0.0, 0.0015, 1.0 - at.y - tooth);
	if (part == STRIP) {
		shape *= smoothstep(0.001, -0.001, line);
	} else if (part > STRIP) {
		shape *= smoothstep(-0.001, 0.001, line);
	}
	vec3 color = texture(TEXTURE, at).rgb;
	float weld = smoothstep(0.055, 0.045, min(at.y, 1.0 - at.y));
	vec3 normal = foil(at, weld);
	vec3 light = normalize(vec3(-0.45 + 0.5 * sin(TIME * 0.7), -0.55, 0.8));
	float shade = dot(normal, light);
	color *= mix(DARKEST, BRIGHTEST, smoothstep(0.1, 1.0, shade));
	float mirrored = max(reflect(-light, normal).z, 0.0);
	color += vec3(1.0, 0.98, 0.94) * (pow(mirrored, 40.0) * 0.55 + pow(mirrored, 7.0) * 0.12);
	// The welded ends are ribbed.
	color *= 1.0 - weld * 0.22 * (0.5 + 0.5 * sin(at.y * 900.0));
	float passing = fract(TIME * 0.22) * 3.4 - 1.2;
	color += vec3(0.5, 0.56, 0.62) * smoothstep(0.16, 0.0, abs(at.x + at.y * 0.45 - passing)) * 0.5;
	// The cut burns behind the light that makes it.
	float done = step(at.x, cut);
	float head = exp(-length(vec2((at.x - cut) * 5.0, line * 9.0)) * 4.0) * step(0.001, cut) * step(cut, 0.999);
	color += tint.rgb * exp(-abs(line) * 120.0) * done * 2.0 + vec3(1.0) * head * 2.5;
	color += tint.rgb * glow * exp(-max(line, 0.0) * 9.0);
	COLOR = vec4(color, shape * COLOR.a);
}
