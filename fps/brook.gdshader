shader_type spatial;
render_mode cull_disabled, depth_draw_never;
#include "res://gloom.gdshaderinc"
#include "res://calm.gdshaderinc"
// The stream of the winter garden. U runs along it, V across, both in metres.
// Red: a pond without a current, green: water that falls, blue: foam.
uniform sampler2D behind : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 shallow : source_color = vec3(0.10, 0.72, 0.70);
uniform vec3 far_down : source_color = vec3(0.01, 0.16, 0.24);
uniform vec3 foam : source_color = vec3(0.72, 1.0, 0.98);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Long waves that travel with the current.
float current(vec2 way) {
	return noise(vec2(way.x * 2.4 - TIME * 2.1, way.y * 9.0)) * 0.6 + noise(vec2(way.x * 5.0 - TIME * 3.3, way.y * 17.0 + 5.0)) * 0.4;
}

float calm(vec2 p) {
	vec2 q = p + 0.06 * sin(p.yx * 5.3 + TIME * 0.8);
	return 0.5 + 0.28 * sin(q.x * 6.0 + q.y * 8.0 + TIME * 1.1) + 0.22 * sin(q.y * 13.0 - q.x * 5.0 - TIME * 1.4);
}

float height(vec2 p, vec2 way, float still) {
	float a = still < 0.99 ? current(way) : 0.0;
	return mix(a, calm(p), still);
}

void fragment() {
	open = light_at(world + vec3(0.0, 0.1, 0.0)).x;
	float still = COLOR.r, fall = COLOR.g, churn = COLOR.b;
	vec2 p = world.xz;
	float here = height(p, UV, still);
	float step_size = 0.025;
	vec2 slope = vec2(here - height(p, UV + vec2(step_size, 0.0), still), here - height(p, UV + vec2(0.0, step_size), still)) * mix(0.9, 0.15, still);
	slope += vec2(here - height(p + vec2(step_size, 0.0), UV, still), here - height(p + vec2(0.0, step_size), UV, still)) * still * 1.6;
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz * (FRONT_FACING ? 1.0 : -1.0);
	up = normalize(up + vec3(slope.x, 0.0, slope.y) * (1.0 - fall));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.4);
	float shine = mix(0.25, 1.0, open);
	ROUGHNESS = 0.08;

	// Threads of a waterfall.
	float white = 0.0;
	if (fall > 0.0) {
		float thread = noise(vec2(UV.y * 21.0, UV.x * 1.5 - TIME * 2.6)) * 0.55 + noise(vec2(UV.y * 47.0 + 3.0, UV.x * 3.4 - TIME * 4.3)) * 0.45;
		white = smoothstep(0.48, 0.74, thread + churn * 0.28);
	}

	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(behind, SCREEN_UV).r, 1.0);
	seen.xyz /= seen.w;
	float below = world.y - (INV_VIEW_MATRIX * vec4(seen.xyz, 1.0)).y;
	float murky = 1.0 - exp(-distance(seen.xyz, VERTEX) * 1.9);
	float wobble = 0.014 * noise(p * 11.0 + TIME * 0.7);
	float edge = smoothstep(0.022 + wobble, 0.012 + wobble, below) * step(0.0, below + 0.01) * smoothstep(20.0, 8.0, -VERTEX.z) * (1.0 - fall);
	// Bright streaks where the current runs over stones, bubbles below the fall.
	float streak = smoothstep(0.66, 0.80, here) * (1.0 - still) * 0.75;
	float bubble = 0.0;
	if (churn > 0.01) {
		bubble = smoothstep(0.52 - 0.25 * churn, 0.62, noise(p * 15.0 + vec2(TIME * 0.7, -TIME * 1.1)) * 0.6 + noise(p * 31.0 - TIME) * 0.4) * churn;
	}
	float glint = smoothstep(0.80, 0.98, here) * still * 0.55;
	vec3 aqua = mix(shallow, far_down, murky);
	vec3 light_of = aqua * (0.30 + 0.16 * here) + shallow * rim * 0.35 + foam * (streak * 0.35 + glint * 0.40 + bubble * 0.75 + edge * 0.85);
	float dense = clamp(0.22 + murky * 0.45 + rim * 0.30 + streak * 0.35 + glint * 0.3 + bubble * 0.7 + edge * 0.8, 0.0, 0.95);
	ALBEDO = mix(aqua * 0.6, foam * 0.5, fall * white);
	EMISSION = mix(light_of, shallow * 0.30 + foam * white * 0.62, fall) * shine;
	ALPHA = mix(dense, 0.34 + 0.56 * white, fall);
}
