shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
#include "res://gloom.gdshaderinc"
// The back of the mirror glass: tinted, and whoever stands there looks through.
uniform vec2 size;
uniform vec3 ahead = vec3(0.0, 0.0, -1.0); // Towards the room behind the mirror.
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = (UV - 0.5) * size;
	float slope = (at.x - at.y * 0.8) / (size.x + size.y * 0.8) + 0.5;
	float streak = smoothstep(0.024, 0.021, abs(slope - 0.22)) + smoothstep(0.008, 0.006, abs(slope - 0.265));
	float open = light_at(world + ahead * 0.4).x;
	ALBEDO = mix(vec3(0.004, 0.012, 0.035), vec3(0.30, 0.75, 0.85), 0.35 * streak * open);
	ALPHA = 0.30 + 0.08 * streak * open;
}
