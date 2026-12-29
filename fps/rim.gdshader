shader_type canvas_item;
render_mode unshaded;
// Red light from the edge of the view, strongest where the danger is.
uniform float level = 0.0;
uniform float side = 0.0; // Clockwise from above.
uniform float around = 0.0; // Share that comes from everywhere.

void fragment() {
	vec2 e = (UV - 0.5) * 2.0;
	float rim = smoothstep(0.66, 1.36, length(e * vec2(0.98, 1.06)));
	float toward = max(0.0, dot(normalize(e + 0.0001), vec2(sin(side), -cos(side))));
	COLOR = vec4(1.0, 0.15, 0.11, clamp(rim * mix(0.12 + 0.88 * toward, 1.0, around) * level * 0.78, 0.0, 1.0));
}
