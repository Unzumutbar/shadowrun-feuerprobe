shader_type spatial;
render_mode unshaded, fog_disabled, cull_front, depth_test_disabled, shadows_disabled;
// Air that can be seen, as a box with something moving in it: a whole room full
// of fog as it looks from outside, cold air that creeps over the floor, and the
// veil that falls out of a slot in the ceiling. Whoever stands in the fog has
// that of the environment instead.
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 tint : source_color = vec3(0.56, 0.58, 0.72);
uniform int steps = 10;
instance uniform vec3 low; // Corners of the box.
instance uniform vec3 high;
instance uniform float dense = 0.0; // Per metre.
instance uniform float kind = 0.0; // Room, floor or veil.
varying vec3 world;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f *= f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// How much of it is at this point?
float body(vec3 p) {
	if (kind < 0.5) {
		// Slow swathes, and waves instead of a flat surface.
		float swathe = noise(p.xz * 0.42 + vec2(TIME * 0.11, p.y * 0.7 - TIME * 0.06));
		float top = high.y - 0.15 - 0.85 * swathe;
		return (0.55 + 0.9 * swathe) * (1.0 - smoothstep(top - 0.45, top, p.y));
	}
	if (kind < 1.5) {
		float swathe = noise(p.xz * vec2(0.55, 0.85) + vec2(TIME * 0.34, TIME * 0.05)) * 0.68
			+ noise(p.xz * 1.9 + vec2(TIME * 0.55, -TIME * 0.17)) * 0.32;
		float top = low.y + (high.y - low.y) * (0.10 + 0.9 * swathe);
		return smoothstep(0.30, 0.62, swathe) * (1.0 - smoothstep(top - 0.16, top, p.y)) * smoothstep(low.x, low.x + 4.0, p.x);
	}
	// Streaks that fall out of the slot and dissolve on their way down.
	vec3 size = high - low;
	vec3 part = (p - (low + high) * 0.5) / size;
	bool wide = size.x > size.z;
	float along = wide ? part.x : part.z;
	float across = wide ? part.z : part.x;
	float fall = (high.y - p.y) / size.y;
	float u = (wide ? p.x : p.z) + 0.10 * sin(p.y * 3.0 + TIME * 2.1);
	float streak = smoothstep(0.38, 0.85, noise(vec2(u * 7.5, p.y * 0.55 + TIME * 1.7)) * 0.62 + noise(vec2(u * 17.0, p.y * 1.1 + TIME * 2.6)) * 0.38);
	streak *= 0.4 + 0.9 * noise(vec2(u * 1.6 + 7.0, p.y * 0.6 + TIME * 1.1));
	return 2.2 * streak * (1.0 - smoothstep(0.10, 0.18 + 0.32 * fall, abs(across))) * (1.0 - smoothstep(0.30, 0.48, abs(along))) * (1.0 - smoothstep(0.08, 0.92, fall));
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 way = normalize(world - eye);
	way += (1.0 - step(0.00001, abs(way))) * 0.00001;
	vec3 a = (low - eye) / way;
	vec3 b = (high - eye) / way;
	vec3 first = min(a, b);
	vec3 last = max(a, b);
	float from = max(max(first.x, first.y), max(first.z, 0.0));
	float to = min(last.x, min(last.y, last.z));
	// It ends at the first thing that stands in it.
	float d = texture(depth, SCREEN_UV).r;
	if (d > 0.0) {
		vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
		to = min(to, length(v.xyz / v.w));
	}
	if (kind > 0.5) {
		to = min(to, from + 5.0);
	}
	float part = max(to - from, 0.0) / float(steps);
	float sum = 0.0;
	float lit = 0.0;
	for (int i = 0; i < steps; i++) {
		vec3 p = eye + way * (from + part * (float(i) + 0.5));
		float here = body(p);
		lit += here * exp(-dense * sum * part) * smoothstep(low.y, high.y, p.y);
		sum += here;
	}
	float alpha = 1.0 - exp(-dense * sum * part);
	// A few flat tones, like everything that is drawn here.
	alpha = mix(alpha, floor(alpha * 7.0 + 0.5) / 7.0, kind > 1.5 ? 0.25 : 0.55);
	float bright = clamp(lit / max(sum, 0.001), 0.0, 1.0);
	bright = mix(bright, floor(bright * 4.0 + 0.5) / 4.0, 0.7);
	ALBEDO = tint * mix(0.78, 1.25, bright);
	ALPHA = alpha;
}
