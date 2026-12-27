shader_type spatial;
render_mode cull_disabled, depth_draw_never;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = world + 0.06 * sin(world.yx * 4.7 + TIME);
	float swell = sin(p.x * 4.0 + p.y * 9.0 + TIME * 1.3);
	float crosswave = sin(p.y * 16.0 - p.x * 3.4 - TIME * 1.8);
	float ripple = sin(p.y * 36.0 + swell * 2.2 + crosswave + TIME * 1.5);
	float glint = pow(max(0.0, (swell + crosswave + ripple) / 3.0), 5.0);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 aqua = mix(vec3(0.01, 0.32, 0.46), vec3(0.23, 0.74, 0.87), rim);
	ALBEDO = aqua;
	EMISSION = aqua * (0.50 + 0.08 * ripple) + vec3(0.6, 1.0, 1.0) * glint;
	ROUGHNESS = 0.16;
	ALPHA = 0.43 + 0.42 * rim + 0.14 * glint;
}
