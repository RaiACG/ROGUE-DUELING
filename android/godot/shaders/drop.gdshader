// A drop of water in the air: dark in its middle, bright along its edge, with one clear glint, as an anime draws it.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(0.2, 0.55, 1.0, 1.0);

const vec3 GLINT_WAY = vec3(-0.45, 0.6, 0.66);
const float GLINT = 0.93; // how near to that way its surface must look

void fragment() {
	vec3 way = normalize(NORMAL);
	float edge = 1.0 - max(dot(way, normalize(VIEW)), 0.0);
	vec3 color = mix(tint.rgb * tint.rgb * 0.5, tint.rgb, smoothstep(0.1, 0.6, edge));
	color = mix(color, mix(tint.rgb, vec3(1.0), 0.75), smoothstep(0.55, 0.8, edge));
	ALBEDO = mix(color, vec3(1.3), smoothstep(GLINT - 0.05, GLINT, dot(way, normalize(GLINT_WAY))));
}
