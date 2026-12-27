// Light breaks out (age 0 to 1): a white heart swells and opens into a ring while golden shafts sweep out of it. A single
// pane turned to the camera, where a fireball's lumps would make light look solid.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/temper.gdshaderinc"

uniform vec4 tint : source_color = vec4(1.0);
uniform float age = 0.0;
uniform float seed = 0.0;

const float BROAD_SHAFTS = 9.0;
const float FINE_SHAFTS = 26.0;
const float SWEEP = 0.045; // how far the shafts turn in their time, in rounds
const float HEART = 0.19; // the size of the heart at its largest
const float RING_WIDTH = 0.05;
const float TWINKLE = 0.012; // half the width of the long cross of light

float hash(float n) {
	return fract(sin(n * 91.7 + seed) * 43758.5453);
}

// `count` shafts around the middle, each of its own width and length: how bright they are here.
float shafts(float turn, float far, float count, float run) {
	float place = turn * count;
	float number = mod(floor(place), count) + count * 3.0;
	float reach = mix(0.35, 1.0, hash(number)) * run;
	float width = mix(0.16, 0.42, hash(number + 5.0));
	float edge = abs(fract(place) - 0.5);
	// It fades along its whole length: cut off, it would look like a paper fan.
	float along = clamp(1.0 - far / max(reach, 0.001), 0.0, 1.0);
	return smoothstep(width, width * 0.3, edge) * along * sqrt(along);
}

void vertex() {
	// Turned to the camera wherever it stands.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p);
	float turn = atan(p.y, p.x) / TAU + 0.5;
	float run = 1.0 - pow(1.0 - age, 5.0);
	float fade = 1.0 - smoothstep(0.35, 1.0, age);
	float broad = shafts(fract(turn + age * SWEEP), far, BROAD_SHAFTS, run);
	float fine = shafts(fract(turn - age * SWEEP), far, FINE_SHAFTS, run);
	// The heart has no edge: it frays into the shafts, and opens from its middle until only its rim is left. It never
	// has no size at all, which would make it as large as the pane.
	float size = max(HEART * run * (1.0 + age * 0.9), 0.001);
	float frayed = far / (size * (0.8 + 0.5 * broad + 0.35 * fine));
	float heart = exp(-frayed * frayed * 1.8);
	heart *= smoothstep(size * 1.2 * (age - 0.22), size * 1.5 * (age - 0.12) + 0.01, far);
	float halo = exp(-max(far - size, 0.0) * 9.0) * 0.6;
	float ring_far = abs(far - run * 0.82);
	float ring = smoothstep(RING_WIDTH * (1.0 - age), 0.0, ring_far);
	float cross_near = min(abs(p.x), abs(p.y));
	float cross = smoothstep(TWINKLE * (1.0 - far) * fade, 0.0, cross_near) * run;

	vec3 color = temper(tint.rgb, 0.62) * (broad * 1.15 + fine * 0.8 + halo + ring * 0.9);
	color += mix(tint.rgb, vec3(1.0), 0.35 + 0.5 * heart) * heart * 1.5 + mix(tint.rgb, vec3(1.0), 0.8) * cross * 1.4;
	float shown = fade * smoothstep(1.0, 0.85, far) * tint.a;
	ALBEDO = color * shown;
	// It hides a little of what is behind, so that its gold stays gold over a violet sky.
	ALPHA = clamp(heart + (broad + fine) * 0.3 + halo * 0.6 + cross, 0.0, 1.0) * shown;
}
