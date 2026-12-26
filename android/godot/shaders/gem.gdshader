// A cut stone in its setting: every facet mirrors something else, deep blue inside and bright where it meets the light.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.16, 0.24, 0.95);

void fragment() {
	vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	vec3 view = normalize(VIEW);
	facet *= sign(dot(facet, view));
	vec3 mirrored = reflect(-view, facet);
	float light = pow(max(dot(mirrored, normalize(vec3(-0.35, 0.85, 0.4))), 0.0), 9.0);
	float inner = pow(max(dot(mirrored, normalize(vec3(0.5, -0.55, 0.65))), 0.0), 2.5);
	float edge = pow(1.0 - max(dot(facet, view), 0.0), 2.0);
	ALBEDO = tint * tint * 0.12 + tint * (inner * 0.55 + edge * 0.35) + mix(tint, vec3(1.0), 0.45) * light * 0.8;
}
