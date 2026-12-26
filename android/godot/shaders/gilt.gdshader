// A golden moulding of the Celestial Sanctum (gilt.gdshaderinc).
shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "res://shaders/gilt.gdshaderinc"

uniform float strength = 1.0; // less for all that lies around the board

varying vec2 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	ALBEDO = gilt(normalize(NORMAL), normalize(VIEW)) * strength * (1.1 + glint_at(spot, TIME)) * mix(0.35, 1.0, pool_at(spot));
}
