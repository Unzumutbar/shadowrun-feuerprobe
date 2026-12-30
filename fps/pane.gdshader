shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
#include "res://calm.gdshaderinc"
// Glass of the outer walls. Rain hangs on it in beads and runs down in lines,
// on roofs it leaves rings.
uniform vec4 tint : source_color = vec4(0.34, 0.77, 0.84, 0.13);
uniform float wet = 1.0;
varying vec3 world;
varying vec3 facing;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	open = 1.0;
}

// One drop per column and cell, with the trail that it leaves above itself.
float runs(vec2 p, float wide, float seed) {
	vec2 q = vec2(p.x / wide, p.y * 0.52);
	float column = floor(q.x);
	float own = hash(vec2(column, seed));
	q.y += TIME * (0.07 + 0.16 * own) + own * 9.0;
	float cell = hash(vec2(column + seed, floor(q.y)));
	float up = fract(q.y);
	float x = fract(q.x) - 0.5 - (cell - 0.5) * 0.45 - 0.10 * sin(p.y * 8.0 + cell * 30.0);
	float head = smoothstep(0.012, 0.004, length(vec2(x * wide, (up - 0.12) / 0.52 * 0.55)));
	float trail = smoothstep(0.0050, 0.0012, abs(x * wide)) * smoothstep(0.12, 0.16, up) * smoothstep(0.85, 0.2, up);
	return max(head, trail * 0.55) * step(0.42, cell);
}

void fragment() {
	float rain = 0.0;
	if (wet > 0.5 && (world.y > -8.0 || world.y < -420.0)) {
		if (abs(facing.y) < 0.6) {
			vec2 p = vec2(abs(facing.x) > abs(facing.z) ? world.z : world.x, world.y);
			float near = smoothstep(0.012, 0.003, fwidth(p.x) + fwidth(p.y));
			if (near > 0.0) {
				vec2 cell = floor(p * 19.0);
				float seed = hash(cell);
				vec2 q = fract(p * 19.0) - 0.5 - (vec2(seed, hash(cell.yx + 3.0)) - 0.5) * 0.5;
				float bead = smoothstep(0.05 + 0.17 * seed, 0.02 + 0.10 * seed, length(q)) * step(0.62, hash(cell + 11.0));
				rain = near * max(max(runs(p, 0.085, 1.0), runs(p + 0.37, 0.052, 5.0) * 0.8), bead * 0.42);
			}
		} else {
			vec2 q = world.xz * 2.6;
			vec2 cell = floor(q);
			float seed = hash(cell);
			float age = fract(TIME * (0.8 + 0.5 * seed) + seed * 7.0);
			float far = length(fract(q) - 0.5 - (vec2(seed, hash(cell.yx + 5.0)) - 0.5) * 0.4);
			rain = 0.5 * smoothstep(0.05, 0.01, abs(far - age * 0.36)) * (1.0 - age) * smoothstep(0.03, 0.008, fwidth(q.x));
		}
	}
	ALBEDO = tint.rgb;
	EMISSION = vec3(0.50, 0.66, 0.95) * rain * 0.36;
	// Clear from the front, so that the city shows, and a mirror from the side.
	float flat_on = abs(dot(NORMAL, VIEW));
	ALPHA = clamp(tint.a + 0.36 * pow(1.0 - flat_on, 2.5) + rain * 0.35, 0.0, 0.9);
	ROUGHNESS = 0.18;
	METALLIC = 0.22;
}
