// The sky over the Dragon's Forge: ash clouds that roll over the volcanoes and glow from below, where the fire is.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/horizon.gdshaderinc"

uniform sampler2D mist : filter_linear_mipmap, repeat_enable; // clouds, veils

const vec3 ZENITH = vec3(0.012, 0.006, 0.012);
const vec3 LOW = vec3(0.24, 0.045, 0.016);
const vec3 ASH = vec3(0.034, 0.02, 0.024);
const vec3 LIT = vec3(0.85, 0.17, 0.035);
const float CEILING = 0.24; // the clouds hang in a flat layer: less brings them lower
const float DRIFT = 0.0035;
const float THICK = 0.05; // how far towards the fire the light is looked for

float ash(vec2 at) {
	float broad = textureLod(mist, at * 0.13 + TIME * DRIFT, 3.0).r;
	float lumps = textureLod(mist, at * 0.37 - TIME * DRIFT * 1.6, 2.5).r;
	float wisps = textureLod(mist, at * 1.1 + TIME * DRIFT * 2.5, 2.0).r;
	return broad * 0.5 + lumps * 0.33 + wisps * 0.17;
}

void vertex() {
	way = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - INV_VIEW_MATRIX[3].xyz;
}

void fragment() {
	vec2 at = looked_at();
	vec3 to = normalize(way);
	vec2 on_layer = to.xz / (max(to.y, 0.0) + CEILING);
	float here = ash(on_layer);
	float below = ash(on_layer * (1.0 + THICK));
	float low = exp(-max(at.y, 0.0) * 5.0);
	vec3 color = mix(ZENITH, LOW, low);
	float cover = smoothstep(0.3, 0.6, here);
	// The side of a cloud that looks down at the fire catches its light.
	float lit = clamp((here - below) * 6.0 + 0.1, 0.0, 1.0) * (0.12 + 0.88 * low);
	color = mix(color, ASH + LIT * lit, cover);
	ALBEDO = with_land(color, at);
}
