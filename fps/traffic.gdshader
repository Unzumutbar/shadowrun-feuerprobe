shader_type spatial;
render_mode unshaded, shadows_disabled;
// Cars on their lanes. An instance says where on the lane it is, how fast it
// flies, how long the lane is and which paint it has.
const vec3 PAINT[7] = {vec3(0.10, 0.12, 0.20), vec3(0.30, 0.05, 0.10), vec3(0.42, 0.30, 0.06), vec3(0.04, 0.22, 0.26), vec3(0.20, 0.08, 0.30), vec3(0.34, 0.36, 0.42), vec3(0.05, 0.10, 0.30)};
const vec3 NEON[7] = {vec3(0.1, 0.9, 1.0), vec3(1.0, 0.2, 0.55), vec3(1.0, 0.7, 0.2), vec3(0.2, 1.0, 0.7), vec3(0.7, 0.4, 1.0), vec3(0.1, 0.9, 1.0), vec3(1.0, 0.25, 0.6)};
uniform float sway = 1.0;
varying vec3 own;
varying vec3 body;

void vertex() {
	float share = fract(INSTANCE_CUSTOM.x + TIME * INSTANCE_CUSTOM.y / INSTANCE_CUSTOM.z);
	float kind = round(COLOR.a * 20.0);
	int number = int(INSTANCE_CUSTOM.w + 0.5);
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	body = kind == 1.0 ? PAINT[number] : c * 0.6;
	own = kind == 7.0 ? c * 3.2 : (kind == 20.0 ? NEON[number] * 1.8 : vec3(0.0));
	// Nobody appears out of thin air, not even far away.
	VERTEX *= smoothstep(0.0, 0.015, share) * smoothstep(1.0, 0.985, share);
	VERTEX.z -= share * INSTANCE_CUSTOM.z;
	VERTEX.y += sway * 0.4 * sin(TIME * 0.7 + INSTANCE_CUSTOM.x * 61.0);
	VERTEX.x += sway * 0.6 * sin(TIME * 0.31 + INSTANCE_CUSTOM.x * 97.0);
}

void fragment() {
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// The glow of the city comes from below.
	ALBEDO = own + body * (0.55 + 0.35 * up.y) + vec3(0.30, 0.10, 0.34) * (0.25 * max(0.0, -up.y) + 0.35 * rim * rim);
}
