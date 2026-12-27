// A card's front or back: the picture with rounded corners, its finish, a moving sheen and the glow of a card that can be used.
shader_type spatial;
render_mode unshaded, cull_back;

#include "res://shaders/finish.gdshaderinc"

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic;
uniform float corner = 0.035;
uniform float aspect = 1.46;
uniform float sheen = 0.0;
uniform float dim = 0.0;
uniform float flash = 0.0;
uniform float shroud = 0.0; // how deep a set card lies in the dark (smoke.gdshader)
uniform float gone = 0.0; // how much of it has turned into light, from its lower edge up
const vec3 EMBER = vec3(0.45, 0.72, 1.0); // the light it turns into
const float TORN = 0.45; // how uneven the edge between card and light is
const vec3 NIGHT = vec3(0.7, 0.62, 0.86);
const float NIGHT_EDGE = 0.4; // how much of the light is left at the rim of a set card
void fragment() {
	vec2 p = UV * vec2(1.0, aspect);
	vec2 edge = max(vec2(corner) - min(p, vec2(1.0, aspect) - p), vec2(0.0));
	if (length(edge) > corner) discard;
	float left = 1.0;
	if (gone > 0.0) {
		float ragged = smooth_noise(p * 6.0) * 0.7 + smooth_noise(p * 17.0) * 0.3;
		left = 1.0 - UV.y + (ragged - 0.5) * TORN - mix(-TORN * 0.5, 1.0 + TORN * 0.5, gone);
		if (left < 0.0) discard;
	}
	vec2 lean = vec2(dot(VIEW, TANGENT), dot(VIEW, BINORMAL));
	lean += vec2(sin(TIME * 0.8 + phase), cos(TIME * 0.63 + phase)) * 0.25;
	vec3 color = finished(picture, UV, lean, TIME);
	float grey = dot(color, vec3(0.3, 0.55, 0.15));
	vec2 rim = min(p, vec2(1.0, aspect) - p);
	float dusk = mix(NIGHT_EDGE, 1.0, smoothstep(0.0, 0.3, min(rim.x, rim.y)));
	color = mix(color, mix(vec3(grey), color, 0.9) * NIGHT * dusk, shroud);
	float band = smoothstep(0.16, 0.0, abs(fract((UV.x + UV.y * 0.6) * 0.5 - TIME * 0.16) - 0.5));
	color += sheen * band * vec3(0.35, 0.45, 0.6);
	color = mix(color, vec3(1.0), flash);
	// Where it burns away it glows: white at the very edge, in the light's colour above it.
	float ember = smoothstep(0.3, 0.0, left);
	color = mix(color, EMBER * 1.3, ember * ember * 0.85) + vec3(smoothstep(0.03, 0.0, left));
	// Unshaded: a scan must stay readable, whatever light the arena throws on it.
	ALBEDO = color * mix(0.96, 2.0, flash) * (1.0 - dim);
}
