shader_type spatial;
render_mode cull_disabled, shadows_disabled;
#include "res://gloom.gdshaderinc"
#include "res://calm.gdshaderinc"
// Broken glass. A shard flashes when the eye passes the right angle.
varying flat float phase;
varying vec3 world;

void vertex() {
	phase = INSTANCE_CUSTOM.x;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	open = light_at(world).x;
	vec3 view = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float turn = sin(dot(view, vec3(7.1, 3.3, 5.7)) * 2.2 + phase * 40.0);
	float glint = smoothstep(0.93, 0.985, turn);
	ALBEDO = COLOR.rgb * 0.6;
	EMISSION = COLOR.rgb * (0.10 + 0.16 * phase + glint * 1.9) * mix(0.10, 1.0, open);
	ROUGHNESS = 0.14;
}
