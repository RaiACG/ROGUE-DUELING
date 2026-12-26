// A floating crystal: each face catches the light in its own way, a glow stands in its heart, and its edges shine. It
// turns by itself.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.35, 0.75, 1.0);
uniform float phase = 0.0;

const float HEART = 0.4;

void vertex() {
	float turn = TIME * 0.25 + phase;
	VERTEX.xz = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xz;
	NORMAL.xz = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * NORMAL.xz;
}

void fragment() {
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float edge = pow(1.0 - abs(dot(face, normalize(VIEW))), 1.6);
	float glint = pow(max(dot(reflect(-normalize(VIEW), face), normalize(vec3(0.4, 0.8, 0.5))), 0.0), 12.0);
	float lit = clamp(dot(face, normalize(vec3(-0.5, 0.7, 0.5))), 0.0, 1.0);
	float heart = pow(clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	vec3 deep = tint * tint * 0.25;
	vec3 color = mix(deep, tint * 0.8, lit * lit) + tint * edge * 0.55 + mix(tint, vec3(1.0), 0.45) * heart * HEART;
	ALBEDO = color + vec3(1.0) * glint * 0.9;
}
