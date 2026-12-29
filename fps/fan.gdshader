shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Beams of a rotating alarm light in the haze of the room. They turn just as
// fast as the light on the walls, see sweep() in gloom.gdshaderinc.
varying float fade;

void vertex() {
	float turn = TIME * 3.6 + INSTANCE_CUSTOM.x;
	VERTEX.xz = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xz;
	fade = 1.0 - UV.x;
}

void fragment() {
	float side = 1.0 - abs(UV.y - 0.5) * 2.0;
	ALBEDO = vec3(1.0, 0.10, 0.06) * fade * fade * smoothstep(0.0, 0.8, side) * 0.42;
}
