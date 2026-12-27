// Rock that breaks out of the table: hard facets in light and shade, split by jagged cracks that glow from its foot upwards.
shader_type spatial;
render_mode cull_back, shadows_disabled;

#include "res://shaders/noise.gdshaderinc"

uniform vec4 tint : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform vec4 stone : source_color = vec4(0.2, 0.15, 0.36, 1.0);
uniform float tall = 2.0;

const float LEDGES = 5.0; // how often its outline breaks between foot and tip
const float CRACKS = 2.6; // how many blocks the cracks part it into
const float CRACK_WIDTH = 0.07;

varying vec3 spot;
varying flat float grain_seed; // no two rocks are alike

void vertex() {
	spot = VERTEX;
	grain_seed = fract(dot(MODEL_MATRIX[0].xyz, vec3(3.1, 5.7, 7.9))) * 40.0;
	// Every side of every ledge juts out by its own amount.
	float up = VERTEX.y / tall + 0.5;
	vec2 side = floor(normalize(VERTEX.xz + vec2(0.0001)) * 2.4);
	float jut = hash3(vec3(side + 9.0, floor(up * LEDGES) + grain_seed));
	VERTEX.xz *= mix(0.62, 1.55, jut);
}

// How near a place is to the border between two blocks: 0 on the crack itself.
float crack_distance(vec3 p) {
	vec3 cell = floor(p - 0.5);
	float nearest = 8.0;
	float second = 8.0;
	for (int i = 0; i < 8; i++) {
		vec3 block = cell + vec3(float(i & 1), float((i >> 1) & 1), float(i >> 2));
		vec3 heart = block + 0.15 + 0.7 * fract(hash3(block + grain_seed) * vec3(1.0, 17.3, 91.7));
		float away = distance(p, heart);
		second = min(second, max(away, nearest));
		nearest = min(nearest, away);
	}
	return second - nearest;
}

void fragment() {
	vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = faceforward(facet, -VIEW, facet);
	float up = spot.y / tall + 0.5;
	float grain = clouds(spot * vec3(7.0, 3.0, 7.0) + grain_seed);
	// Its facets are painted in two tones, as in an anime.
	float toward = dot(NORMAL, normalize(vec3(-0.45, 0.75, 0.5)));
	ALBEDO = stone.rgb * (0.75 + grain * 0.7) * mix(0.55, 1.7, smoothstep(0.25, 0.4, toward));
	ROUGHNESS = 0.6;
	float away = crack_distance(spot * vec3(CRACKS, CRACKS * 0.6, CRACKS) + (grain - 0.5) * 0.25);
	float heat = smoothstep(1.0, 0.0, up);
	float crack = smoothstep(CRACK_WIDTH, 0.0, away) + 0.25 * exp(-away * 9.0);
	EMISSION = tint.rgb * (crack * (0.35 + heat * 1.9) + heat * heat * heat * 0.8);
}
