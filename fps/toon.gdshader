shader_type spatial;
#include "res://gloom.gdshaderinc"
#include "res://drawn.gdshaderinc"
// Weapons, cases, drones and everything else that people carry.
uniform vec3 tint : source_color = vec3(1.0);
uniform float metal = 0.0;

void vertex() {
	chrome = metal + INSTANCE_CUSTOM.x;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	open = light_at(at).x;
	swept = beam_count > 0 ? sweep(at, normalize(mat3(MODEL_MATRIX) * NORMAL)) : vec3(0.0);
}

void fragment() {
	vec3 c = tint * COLOR.rgb;
	EMISSION = finish(c, NORMAL, VIEW, INV_VIEW_MATRIX);
	ALBEDO = c;
	AO = mix(0.55, 1.0, open);
	// The ink pass tells people by this value and leaves them without strokes.
	ROUGHNESS = 0.96;
	SPECULAR = 0.35;
}
