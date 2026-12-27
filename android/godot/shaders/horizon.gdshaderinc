// The mountains at an arena's horizon (tools/godot/horizon_art.py), seen on the inside of a dome around everything.
uniform sampler2D horizon : source_color, filter_linear_mipmap, repeat_enable; // halfway around; transparent sky
uniform float turned = 0.0; // how far the land is turned around the arena, in radians
uniform vec3 haze; // of the ground where it meets the sky, in linear light

const float LAND_TOP = 0.3927; // how high the picture reaches, in radians
const float LAND_FOOT = -0.095; // the arena is high above the ground, so its end lies below the eye

varying vec3 way;

// The place at which the eye looks, in radians: along the horizon, 0 straight ahead of the duel's camera, and up.
vec2 looked_at() {
	vec3 to = normalize(way);
	return vec2(atan(to.x, -to.z), asin(clamp(to.y, -1.0, 1.0)));
}

// The sky with the land before it, whose feet stand in the haze.
vec3 with_land(vec3 sky, vec2 at) {
	// The other half around is mirrored, so that no seam shows.
	float along = 1.0 - abs(fract((at.x + turned + PI * 0.5) / TAU) * 2.0 - 1.0);
	float up = at.y - LAND_FOOT;
	vec4 land = textureLod(horizon, vec2(along, 1.0 - max(up, 0.001) / LAND_TOP), 0.0);
	vec3 color = mix(sky, land.rgb, land.a * step(up, LAND_TOP * 0.995));
	return mix(haze, color, smoothstep(-0.005, 0.05, up));
}
