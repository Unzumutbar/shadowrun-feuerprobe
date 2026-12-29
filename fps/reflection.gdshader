shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, blend_add, depth_draw_never;
// Faint reflection in a pane of the glass lift. The city behind it stays
// visible, only at a flat angle the pane turns into a mirror.
uniform sampler2D seen : repeat_disable, filter_linear, hint_default_black;
uniform float strength = 1.0;

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 c = texture(seen, vec2(1.0 - UV.x, UV.y)).rgb;
	// Bright lamps would cover the view.
	c /= 1.0 + 0.55 * max(c.r, max(c.g, c.b));
	ALBEDO = c * mix(0.34, 0.80, edge) * strength;
	ALPHA = 1.0;
}
