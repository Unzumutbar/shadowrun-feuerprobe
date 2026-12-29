shader_type spatial;
render_mode unshaded, blend_mul, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The shadow of Veyrath. A box around the place where it falls: whatever is
// drawn inside of it gets darker where his outline from above covers it.
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D form : repeat_disable, filter_linear_mipmap;
uniform float dark = 0.7;
varying flat mat4 back;

void vertex() {
	back = inverse(MODEL_MATRIX);
}

void fragment() {
	float d = texture(depth, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	vec3 at = (back * INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	if (d <= 0.0 || max(max(abs(at.x), abs(at.y)), abs(at.z)) > 0.5) {
		discard;
	}
	float cover = textureLod(form, at.xz + 0.5, 1.0).r;
	float soft = smoothstep(0.5, 0.32, abs(at.y));
	ALBEDO = mix(vec3(1.0), vec3(0.10, 0.07, 0.20), smoothstep(0.25, 0.7, cover) * soft * dark);
}
