// A card that breaks into solid pieces (card_shards.gd; age 0 to 1): its picture in front, its back behind, and edges that
// glow. UV2 is a piece's middle on the card, COLOR its own three random numbers.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform sampler2D back : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.7, 0.85, 1.0, 1.0);
uniform float age = 0.0;
uniform float settle_time = 0.0; // the seconds the shards take to fall on the table and lie still; 0: they fly away
uniform float lift = 0.0; // of the card above the table

const float GRAVITY = 15.0;
const float BOUNCE = 0.36;
const vec3 LAMP = vec3(-0.35, 0.8, 0.5); // where the light comes from, as the camera sees it
const float GONE = 0.72; // from this age on the pieces shrink

varying flat float side; // 1 for the front, -1 for the back, 0 for an edge

mat3 turn(vec3 axis, float angle) {
	axis = normalize(axis);
	float s = sin(angle);
	float c = cos(angle);
	float o = 1.0 - c;
	return mat3(
		vec3(o * axis.x * axis.x + c, o * axis.x * axis.y + axis.z * s, o * axis.z * axis.x - axis.y * s),
		vec3(o * axis.x * axis.y - axis.z * s, o * axis.y * axis.y + c, o * axis.y * axis.z + axis.x * s),
		vec3(o * axis.z * axis.x + axis.y * s, o * axis.y * axis.z - axis.x * s, o * axis.z * axis.z + c));
}

// The height of a shard thrown up at `speed`, which bounces twice, after `time`.
float bouncing(float speed, float time) {
	for (int i = 0; i < 3; i++) {
		float air = 2.0 * speed / GRAVITY;
		if (time < air) {
			return speed * time - 0.5 * GRAVITY * time * time;
		}
		time -= air;
		speed *= BOUNCE;
	}
	return 0.0;
}

void vertex() {
	vec3 middle = vec3(UV2, 0.0);
	vec3 rnd = COLOR.rgb;
	side = NORMAL.z;
	mat3 tumble = turn(rnd - 0.5, age * (3.0 + rnd.x * 7.0));
	float out_way = 1.0 - pow(1.0 - age, 2.5);
	vec3 fly = vec3(middle.xy * (1.2 + rnd.y * 2.2) + (rnd.xy - 0.5) * 1.2, 0.6 + rnd.z * 2.6) * out_way;
	fly.z -= age * age * 2.4;
	if (settle_time > 0.0) {
		// It spins ever slower and comes to lie flat.
		float still = pow(1.0 - min(age * 1.5, 1.0), 1.6);
		tumble = turn(rnd - 0.5, (1.0 - still) * TAU * floor(1.5 + rnd.x * 3.0));
		fly.xy *= 0.55 + rnd.x * 0.6;
		fly.z = bouncing(4.0 + rnd.z * 4.5, age * settle_time) - lift * min(age * 6.0, 1.0) + 0.05 + rnd.y * 0.03;
	}
	VERTEX = middle + tumble * (VERTEX - middle) * smoothstep(1.0, GONE, age) + fly;
	NORMAL = tumble * NORMAL;
}

void fragment() {
	float fresh = 1.0 - age;
	vec3 lamp = normalize(LAMP);
	float glint = pow(max(dot(reflect(-lamp, NORMAL), VIEW), 0.0), 12.0);
	vec4 front = texture(picture, UV);
	vec3 face = mix(texture(back, vec2(1.0 - UV.x, UV.y)).rgb, front.rgb, step(0.0, side));
	face = face * (0.55 + 0.6 * max(dot(NORMAL, lamp), 0.0)) + mix(tint.rgb, vec3(1.0), 0.5) * glint * 0.4;
	face += tint.rgb * pow(fresh, 14.0) * 1.2;
	// The light in the edges cools from white to a deep tone of its colour.
	vec3 deep = tint.rgb * tint.rgb * tint.rgb;
	vec3 edge = mix(deep, vec3(1.0), pow(fresh, 6.0)) * (0.45 + 1.6 * fresh * fresh) * (0.7 + 0.5 * dot(NORMAL, lamp));
	ALBEDO = mix(edge, face, step(0.5, abs(side)));
}
