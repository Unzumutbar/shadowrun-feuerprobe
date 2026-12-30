shader_type spatial;
render_mode unshaded, shadows_disabled;
// Rows of lamps behind black glass. The picture holds one dot for every lamp and
// moves on by whole columns, as such a band does.
uniform sampler2D words : source_color, filter_nearest, repeat_disable;
uniform vec2 lamps = vec2(120.0, 9.0); // How many there are across and down.
uniform float pace = 34.0; // Columns per second.
uniform float power = 3.0;

vec3 lamp(vec2 cell, float step_) {
	ivec2 size = textureSize(words, 0);
	int row = int(cell.y) - 1;
	if (row < 0 || row >= size.y) {
		return vec3(0.0);
	}
	return texelFetch(words, ivec2(int(mod(cell.x + step_, float(size.x))), row), 0).rgb;
}

void fragment() {
	vec2 p = UV * lamps;
	vec2 cell = floor(p);
	float way = TIME * pace;
	// A lamp that goes out glows on for a moment.
	vec3 c = mix(lamp(cell, floor(way) - 1.0), lamp(cell, floor(way)), smoothstep(0.0, 0.55, fract(way)));
	// Seen from afar the dots flow into each other.
	float r = length(fract(p) - 0.5);
	float soft = fwidth(p.y);
	float dot_ = mix(1.0 - smoothstep(0.40 - soft, 0.40 + soft, r), 0.52, smoothstep(0.35, 0.8, soft));
	ALBEDO = vec3(0.010, 0.011, 0.018) + (vec3(0.030, 0.024, 0.020) + c * power) * dot_;
}
