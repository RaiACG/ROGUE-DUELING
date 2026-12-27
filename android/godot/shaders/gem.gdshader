// A cut sapphire in its setting, filmed from above while the light goes round it (tools/godot/stone_art.py): its facets
// flash one after another.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D film : filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.16, 0.24, 0.95);
uniform float size = 0.2; // the stone's radius

const vec2 CELLS = vec2(8.0, 4.0);
const float SPEED = 2.5; // steps a second
const float APART = 2.3; // how far stones in different places are apart in the film
const float DEEP = 0.14; // the stone's own colour where no light comes through
const float BODY = 1.25;
const float SPARK = 0.7;

varying vec2 across;
varying flat float phase;

void vertex() {
	across = VERTEX.xz / size * 0.5 + 0.5;
	phase = dot(MODEL_MATRIX[3].xz, vec2(APART, APART * APART));
}

float step_at(float number) {
	float index = mod(number, CELLS.x * CELLS.y);
	vec2 cell = vec2(mod(index, CELLS.x), floor(index / CELLS.x));
	return textureGrad(film, (cell + across) / CELLS, dFdx(across) / CELLS, dFdy(across) / CELLS).r;
}

void fragment() {
	float now = TIME * SPEED + phase;
	float light = mix(step_at(floor(now)), step_at(floor(now) + 1.0), fract(now));
	ALBEDO = tint * tint * DEEP + tint * light * BODY + vec3(light * light * light * SPARK);
}
