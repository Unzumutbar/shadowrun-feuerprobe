shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// A searchlight that sways across the clouds and grows faint on its way up.
varying float up;
varying float tone;

void vertex() {
	up = VERTEX.y / 170.0 + 0.5;
	tone = INSTANCE_CUSTOM.y;
	VERTEX.y += 85.0;
	float a = 0.34 * sin(TIME * 0.17 + INSTANCE_CUSTOM.x * 6.3), b = 0.30 * cos(TIME * 0.13 + INSTANCE_CUSTOM.x * 11.0);
	VERTEX.x += VERTEX.y * a;
	VERTEX.z += VERTEX.y * b;
}

void fragment() {
	float edge = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(vec3(0.55, 0.75, 1.0), vec3(1.0, 0.45, 0.85), tone) * edge * edge * (1.0 - up) * (1.0 - up) * 0.16;
}
