shader_type spatial;
render_mode cull_disabled, depth_draw_never;
#include "res://gloom.gdshaderinc"
#include "res://calm.gdshaderinc"
// Water of the pool. The way that the eye looks through it decides how much of
// the ground is left to see. A bright line runs around everything that rises
// out of it, and the lights of the city lie on top.
uniform sampler2D behind : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 shallow : source_color = vec3(0.10, 0.72, 0.78);
uniform vec3 far_down : source_color = vec3(0.01, 0.13, 0.30);
uniform vec3 foam : source_color = vec3(0.62, 1.0, 0.98);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float height(vec2 p) {
	vec2 q = p + 0.05 * sin(p.yx * 4.7 + TIME);
	return sin(q.x * 4.0 + q.y * 6.5 + TIME * 1.3) * 0.5 + sin(q.y * 9.0 - q.x * 3.4 - TIME * 1.7) * 0.3 + sin(q.x * 15.0 + q.y * 11.0 + TIME * 2.3) * 0.2;
}

// Rings that the rain leaves.
vec2 rain(vec2 p) {
	vec2 slope = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		vec2 q = p * (1.7 + float(i) * 1.1) + float(i) * 7.3;
		vec2 cell = floor(q);
		float seed = hash(cell + float(i) * 31.0);
		float age = fract(TIME * (0.8 + 0.4 * seed) + seed * 9.0);
		vec2 way = fract(q) - 0.5 - (vec2(seed, hash(cell.yx + 5.0)) - 0.5) * 0.4;
		float far = length(way);
		slope += way / max(far, 0.02) * sin((far - age * 0.42) * 46.0) * smoothstep(0.09, 0.0, abs(far - age * 0.42)) * (1.0 - age);
	}
	return slope;
}

void fragment() {
	open = light_at(world).x;
	vec2 p = world.xz;
	float step_size = 0.03;
	float here = height(p);
	float fine = smoothstep(0.06, 0.01, max(fwidth(p.x), fwidth(p.y)));
	vec2 slope = vec2(here - height(p + vec2(step_size, 0.0)), here - height(p + vec2(0.0, step_size))) / step_size * 0.035;
	slope += rain(p) * 0.22 * fine;
	vec3 up = normalize(vec3(slope.x, 1.0, slope.y)) * (FRONT_FACING ? 1.0 : -1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	ROUGHNESS = 0.08;
	if (!FRONT_FACING) {
		// Seen by somebody who dives.
		ALBEDO = far_down;
		EMISSION = mix(shallow * 0.35, foam, smoothstep(0.35, 0.8, here) * 0.55) * open;
		ALPHA = clamp(0.35 + rim * 0.6, 0.0, 0.95);
	} else {
		vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(behind, SCREEN_UV).r, 1.0);
		seen.xyz /= seen.w;
		float way = distance(seen.xyz, VERTEX);
		float below = world.y - (INV_VIEW_MATRIX * vec4(seen.xyz, 1.0)).y;
		float murky = 1.0 - exp(-way * 0.75);
		// One firm line and a broken one that runs away from it.
		float wobble = 0.016 * noise(p * 9.0 + TIME * 0.6);
		float edge = smoothstep(0.034 + wobble, 0.022 + wobble, below);
		float second = 0.085 + 0.02 * sin(TIME * 1.6);
		edge = max(edge, smoothstep(0.012, 0.004, abs(below - second)) * step(0.46, noise(p * 5.0 - TIME * 0.4)) * 0.7);
		edge *= step(0.0, below + 0.01) * smoothstep(24.0, 9.0, -VERTEX.z);
		// Lights of the city, drawn out into streaks that the waves break up.
		vec3 look = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
		float turn = atan(look.x, look.z) * 9.0 + slope.x * 2.2;
		float column = hash(vec2(floor(turn), 3.0));
		float gap = world.z * 7.0 + here * 1.6 + column * 9.0;
		float broken = mix(smoothstep(0.30, 0.55, abs(fract(gap) - 0.5) * 2.0), 0.6, smoothstep(0.12, 0.5, fwidth(gap)));
		float window = step(0.50, column) * smoothstep(0.42, 0.12, abs(fract(turn) - 0.5)) * broken;
		vec3 hue = column < 0.68 ? vec3(1.0, 0.25, 0.62) : (column < 0.84 ? vec3(0.25, 0.95, 0.92) : vec3(1.0, 0.68, 0.28));
		float glint = pow(max(0.0, here), 4.0) * 0.5 + smoothstep(0.10, 0.22, length(slope)) * 0.35 * fine;
		vec3 aqua = mix(shallow, far_down, murky);
		ALBEDO = aqua * 0.6;
		EMISSION = (aqua * (0.30 + 0.12 * here) + hue * window * rim * 1.3 + foam * glint * 0.32) * mix(0.25, 1.0, open) + foam * edge * 1.15 * mix(0.35, 1.0, open);
		ALPHA = clamp(0.16 + murky * 0.62 + rim * 0.30 + window * rim * 0.4 + glint * 0.18 + edge, 0.0, 0.97);
	}
}
