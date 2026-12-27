// Polished gold and blue lacquer as a studio showed them on two balls (tools/godot/metal_art.py): a surface shines like the
// place of the ball that looks the same way.
uniform sampler2D metals : source_color, filter_linear_mipmap;

const float BALL = 0.485; // its radius as a share of its half, a little inside the edge

// `normal` in view space; `half_there` is 0 for gold and 1 for lacquer.
vec3 ball_at(vec3 normal, float half_there) {
	vec2 at = vec2(normal.x, -normal.y) * BALL + 0.5;
	return textureLod(metals, vec2((at.x + half_there) * 0.5, at.y), 0.0).rgb;
}

vec3 studio_gold(vec3 normal) {
	return ball_at(normal, 0.0);
}

vec3 studio_lacquer(vec3 normal) {
	return ball_at(normal, 1.0);
}
