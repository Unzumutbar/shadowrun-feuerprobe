// Rooms without light. Lamps shine through walls, so every surface asks for
// itself whether it lies in the dark. Doorways let some light in.
uniform int dark_count = 0;
uniform vec4 dark_from[12]; // Lowest corner of the room and how dark it is.
uniform vec4 dark_to[12]; // Highest corner.
uniform int door_count = 0;
uniform vec4 doorway[12]; // Middle of an open doorway and how far its light reaches.
uniform vec4 beacon : source_color = vec4(1.0, 1.0, 1.0, 0.0); // Emergency or alarm light.
uniform int beam_count = 0;
uniform vec4 beam_at[3]; // Rotating alarm light and where its turn begins.
uniform vec4 beam_from[3]; // Corners of its room, no beam goes through a wall.
uniform vec4 beam_to[3];

// Two red beams on opposite sides that sweep over whatever is in the room.
vec3 sweep(vec3 p, vec3 normal) {
	float sum = 0.0;
	for (int i = 0; i < beam_count; i++) {
		vec3 inside = step(beam_from[i].xyz, p) * step(p, beam_to[i].xyz);
		if (inside.x * inside.y * inside.z > 0.5) {
			vec3 way = beam_at[i].xyz - p;
			float far = length(way);
			float turn = TIME * 3.6 + beam_at[i].w;
			float ray = abs(dot(way.xz, vec2(cos(turn), sin(turn)))) / max(length(way.xz), 0.001);
			sum += pow(ray, 22.0) * (0.22 + 0.78 * max(dot(normal, way / far), 0.0)) * smoothstep(19.0, 2.0, far);
		}
	}
	return vec3(1.0, 0.06, 0.035) * sum;
}

// 1 in the light, 0 in the dark. The second value leaves out the doorways.
vec2 light_at(vec3 p) {
	float light = 1.0;
	for (int i = 0; i < dark_count; i++) {
		vec3 inside = step(dark_from[i].xyz, p) * step(p, dark_to[i].xyz);
		light = min(light, 1.0 - inside.x * inside.y * inside.z * dark_from[i].w);
	}
	float own = light;
	if (light < 1.0) {
		for (int i = 0; i < door_count; i++) {
			light = max(light, 0.8 * smoothstep(doorway[i].w, 0.4, distance(p, doorway[i].xyz)));
		}
	}
	return vec2(light, own);
}
