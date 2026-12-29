shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// Sparks of mana that drift through the winter garden.
varying flat vec3 tint;
varying flat float bright;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM * TAU;
	float t = TIME * (0.16 + 0.14 * INSTANCE_CUSTOM.x);
	vec3 at = MODEL_MATRIX[3].xyz + vec3(sin(t * 2.1 + seed.y) * 0.55 + sin(t * 5.0 + seed.z) * 0.12, sin(t * 1.7 + seed.z) * 0.35, cos(t * 1.9 + seed.w) * 0.55 + sin(t * 4.3 + seed.x) * 0.12);
	tint = INSTANCE_CUSTOM.w < 0.55 ? vec3(0.45, 1.0, 0.62) : (INSTANCE_CUSTOM.w < 0.8 ? vec3(0.35, 0.95, 1.0) : vec3(1.0, 0.55, 0.85));
	bright = smoothstep(-0.2, 0.9, sin(TIME * (0.6 + INSTANCE_CUSTOM.y) + seed.x));
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0) + vec4(VERTEX.xy * (0.6 + 0.5 * INSTANCE_CUSTOM.z), 0.0, 0.0));
}

void fragment() {
	float far = length(UV - 0.5) * 2.0;
	float core = smoothstep(0.24, 0.10, far) * 2.2 + pow(max(0.0, 1.0 - far), 3.0) * 0.5;
	ALBEDO = tint * core * bright;
	ALPHA = clamp(core, 0.0, 1.0) * bright;
}
