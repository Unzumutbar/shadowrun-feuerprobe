shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// The display as light on a lens: bent, split into its colours towards the edge,
// with a glow and a soft shade behind it. The blurred versions of the picture
// come from its mipmaps, so all of it costs only a few reads per pixel.
uniform sampler2D ink : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float bend = 0.045;
uniform float wide = 1.35;
uniform float split = 0.0018;
uniform float glow = 0.50;
uniform float shade = 0.88;
uniform float strain = 0.0;
uniform bool plain = false; // No glow and no shade.

float bright(vec4 c) { return max(max(c.r, c.g), c.b); }

float rand(float x) { return fract(sin(x * 91.7) * 4375.5); }

vec4 at(vec2 uv, float level) {
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	return textureLod(ink, uv, level) * inside.x * inside.y;
}

void fragment() {
	vec2 d = SCREEN_UV - 0.5;
	float r = d.x * d.x * wide * wide + d.y * d.y;
	vec2 uv = d * (1.0 + bend * (r * 2.2 - 0.35)) + 0.5;
	if (strain > 0.0) {
		// Whole bands jump to the side, ever new ones.
		float beat = floor(TIME * 22.0);
		float band = floor(SCREEN_UV.y * 46.0);
		float hit = step(rand(band * 1.7 + beat), strain * 0.34);
		uv.x += hit * (rand(band + beat * 3.1) - 0.5) * 0.05 * strain;
	}
	// The same width on every screen. Where nothing is drawn, nothing is read.
	float level = log2(1.0 / SCREEN_PIXEL_SIZE.y / 900.0);
	vec4 wash = plain ? vec4(1.0) : at(uv, 4.3 + level);
	if (wash.a < 0.002)
		discard;
	vec2 off = d * r * (split + strain * 0.010);
	vec4 red = at(uv + off, 0.0);
	vec4 mid = at(uv, 0.0);
	vec4 blue = at(uv - off, 0.0);
	vec3 line = vec3(red.r, mid.g, blue.b);
	float cover = max(mid.a, max(red.a, blue.a) * 0.8);
	float scan = 0.95 + 0.05 * sin(SCREEN_UV.y / SCREEN_PIXEL_SIZE.y * 2.1);
	float dim = 1.0 - strain * 0.35 * rand(floor(TIME * 31.0));
	if (plain) {
		if (cover < 0.002)
			discard;
		COLOR = vec4(line * scan * dim, cover);
	} else {
		vec4 near = at(uv, 2.0 + level);
		vec4 far = at(uv, 3.2 + level);
		vec3 halo = (near.rgb * 0.5 + far.rgb * 0.8) * glow;
		// Soft dark ground that is drawn on purpose does not count twice.
		float dark = clamp(bright(near) * 1.1 + bright(far) * 2.3 + bright(wash) * 2.4, 0.0, 1.0) * shade;
		COLOR = vec4((line * scan + halo) * dim, max(cover, dark));
	}
}
