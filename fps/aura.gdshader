shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled;

// What somebody awakened sees around an enchanted piece.
uniform vec3 tint : source_color = vec3(0.88, 0.67, 1.0);
uniform float power = 1.0;

void fragment() {
	float rim = 1.0 - abs(dot(NORMAL, VIEW));
	vec3 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float smoke = sin(at.x * 7.0 + TIME * 0.7) + sin(at.y * 9.0 - TIME * 1.3) + sin(at.z * 8.0 + TIME * 0.9);
	float veins = smoothstep(0.25, 0.0, abs(fract(at.y * 2.2 - TIME * 0.22 + 0.13 * smoke) - 0.5));
	ALBEDO = tint * (0.16 + 0.75 * pow(rim, 2.0) + 0.35 * veins * rim) * power;
	ALPHA = 1.0;
}
