shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://calm.gdshaderinc"
// Warm air above a shaft. The picture turns towards the eye but stays upright.
varying float seed;

void vertex() {
	seed = INSTANCE_CUSTOM.x * 40.0;
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 way = CAMERA_POSITION_WORLD - foot;
	vec2 side = normalize(vec2(way.z, -way.x) + vec2(0.0001, 0.0));
	float size = length(MODEL_MATRIX[1].xyz);
	// It spreads and leans with the wind.
	float up = VERTEX.y / 2.4;
	float wide = VERTEX.x * (0.55 + 1.5 * up);
	vec3 at = foot + vec3(side.x * wide, VERTEX.y, side.y * wide) * size + vec3(0.9, 0.0, 0.35) * up * up * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}

void fragment() {
	vec2 p = vec2(UV.x * 2.2, UV.y * 3.4 + TIME * 0.34) + seed;
	float cloud = noise(p * 1.6 + noise(p * 3.1) * 0.7) * 0.65 + noise(p * 4.3) * 0.35;
	float form = smoothstep(0.5, 0.12, abs(UV.x - 0.5)) * smoothstep(0.0, 0.45, UV.y) * smoothstep(1.02, 0.86, UV.y);
	ALBEDO = mix(vec3(0.42, 0.28, 0.58), vec3(0.62, 0.66, 0.86), cloud);
	ALPHA = smoothstep(0.30, 0.85, cloud) * form * 0.42;
}
