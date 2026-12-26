// A turning seal of rings, a star and runes, drawn in light. `p` runs from -1 to 1; `points` is the star's corners.
float seal_line(float away, float width) {
	return smoothstep(width, 0.0, abs(away)) + 0.35 * exp(-abs(away) * 26.0);
}

float seal_polygon(vec2 p, float corners, float radius, float turn) {
	float step_angle = TAU / corners;
	float angle = atan(p.y, p.x) + turn;
	float local = mod(angle, step_angle) - step_angle * 0.5;
	return length(p) * cos(local) - radius * cos(step_angle * 0.5);
}

// How far a place is from a stroke between two points.
float seal_stroke(vec2 p, vec2 from, vec2 to) {
	vec2 way = to - from;
	return length(p - from - way * clamp(dot(p - from, way) / dot(way, way), 0.0, 1.0));
}

// A rune in a field from -1 to 1: a stem, on one side or on both, and slanted branches that differ with `chance`.
float seal_rune(vec2 p, float chance) {
	vec4 pick = fract(chance * vec4(7.3, 13.7, 23.1, 31.9));
	float stem = pick.x < 0.5 ? -0.35 : 0.0;
	float away = seal_stroke(p, vec2(stem, -0.9), vec2(stem, 0.9));
	away = min(away, seal_stroke(p, vec2(stem, mix(0.3, 0.9, pick.y)), vec2(stem + 0.65, mix(-0.1, 0.5, pick.z))));
	if (pick.w > 0.35) {
		away = min(away, seal_stroke(p, vec2(stem, -mix(0.1, 0.8, pick.z)), vec2(stem + 0.65, mix(-0.9, 0.0, pick.y))));
	}
	if (pick.w > 0.75) {
		away = min(away, seal_stroke(p, vec2(stem + 0.65, -0.9), vec2(stem + 0.65, 0.9)));
	}
	return smoothstep(0.2, 0.08, away);
}

const float SEAL_RUNES = 30.0;

float seal(vec2 p, float points, float time) {
	float r = length(p);
	float angle = atan(p.y, p.x);
	// Of its rings one is strong, the others are fine.
	float light = seal_line(r - 0.95, 0.014) + (seal_line(r - 0.915, 0.005) + seal_line(r - 0.78, 0.007)) * 0.8;
	light += seal_line(r - 0.4, 0.009) + 0.6 * seal_line(r - 0.36, 0.004);
	light += seal_line(seal_polygon(p, points, 0.78, time * 0.5), 0.01);
	light += 0.75 * seal_line(seal_polygon(p, points, 0.78, time * 0.5 + PI / points), 0.007);
	light += 0.7 * seal_line(seal_polygon(p, points, 0.4, -time * 0.9), 0.008);
	float cell = (angle + time * 0.35) / TAU * SEAL_RUNES;
	float chance = fract(sin(mod(floor(cell), SEAL_RUNES) * 12.99 + 4.1) * 43758.5);
	light += seal_rune(vec2((fract(cell) - 0.5) * 3.2, (r - 0.848) / 0.043), chance) * step(abs(r - 0.848), 0.055) * 0.95;
	// A small ring sits on every tip of the star.
	float tip = TAU / points;
	float local = mod(angle + time * 0.5, tip) - tip * 0.5;
	vec2 bead = vec2(r * cos(abs(local) - tip * 0.5) - 0.78, r * sin(abs(local) - tip * 0.5));
	light += seal_line(length(bead) - 0.035, 0.008) * smoothstep(0.1, 0.045, length(bead));
	return light * smoothstep(1.0, 0.965, r);
}
