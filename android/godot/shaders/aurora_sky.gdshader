// The sky over the Aurora Glacier: stars, and curtains of northern light that hang in the air and wander.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/horizon.gdshaderinc"
#include "res://shaders/stars.gdshaderinc"

uniform sampler2D mist : filter_linear_mipmap, repeat_enable; // clouds, veils

const vec3 ZENITH = vec3(0.002, 0.006, 0.022);
const vec3 LOW = vec3(0.007, 0.036, 0.062);
const vec3 STARLIGHT = vec3(0.7, 0.85, 1.0);
const vec3 FOOT = vec3(0.06, 1.0, 0.5); // the curtains from below to above
const vec3 MIDDLE = vec3(0.04, 0.55, 0.85);
const vec3 HEAD = vec3(0.6, 0.12, 0.85);
const int STEPS = 32; // up along a curtain
const float TALL = 0.75;
const vec2 PLACE = vec2(0.95, 0.1); // where in the picture they hang, so that they are seen behind the peaks
const float FOLD = 0.062; // how wide the folds are
const float BRIGHT = 0.42;

// How brightly a curtain shines over a place of the ground far below it: thin bright lines that fold.
float curtain(vec2 at) {
	vec2 sway = textureLod(mist, at * 0.045 + TIME * 0.0012, 2.0).rg - 0.5;
	float line = textureLod(mist, at * FOLD + sway * 0.55 + PLACE + vec2(TIME * 0.0004, 0.0), 2.0).r;
	return pow(1.0 - clamp(abs(line - 0.5) * 6.0, 0.0, 1.0), 2.0);
}

void vertex() {
	way = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - INV_VIEW_MATRIX[3].xyz;
}

void fragment() {
	vec2 at = looked_at();
	vec3 to = normalize(way);
	vec3 color = mix(LOW, ZENITH, smoothstep(0.0, 0.8, at.y));
	color += STARLIGHT * stars(vec2(at.x * cos(at.y), at.y)) * smoothstep(0.05, 0.3, at.y);
	if (to.y > 0.0) {
		vec3 light = vec3(0.0);
		// Each pixel begins a little higher than its neighbour, so that the steps melt together.
		float begin = fract(52.9829 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671106, 0.0058372))));
		for (int i = 0; i < STEPS; i++) {
			float high = (float(i) + begin) / float(STEPS);
			vec2 spot = to.xz * (1.0 + high * TALL) / (to.y + 0.13);
			vec3 tone = mix(mix(FOOT, MIDDLE, smoothstep(0.1, 0.5, high)), HEAD, smoothstep(0.45, 1.0, high));
			light += tone * curtain(spot) * pow(1.0 - high, 1.6) * smoothstep(0.0, 0.1, high);
		}
		color += light / float(STEPS) * BRIGHT * 14.0 * smoothstep(0.02, 0.2, to.y) * smoothstep(1.0, 0.45, to.y);
	}
	ALBEDO = with_land(color, at);
}
