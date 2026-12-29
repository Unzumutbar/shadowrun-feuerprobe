shader_type spatial;
render_mode unshaded, shadows_disabled;
// Red lights on the roofs. Every one keeps its own time.
varying float lit;

void vertex() {
	lit = smoothstep(0.0, 0.25, sin(TIME * 2.4 + INSTANCE_CUSTOM.x * 6.28) + 0.1);
}

void fragment() {
	ALBEDO = mix(vec3(0.10, 0.01, 0.015), vec3(3.4, 0.16, 0.12), lit);
}
