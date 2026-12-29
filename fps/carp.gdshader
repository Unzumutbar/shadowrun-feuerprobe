shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://calm.gdshaderinc"
// A carp of light as long as a truck. Its body bends from the head to the tail.
uniform vec3 hue : source_color = vec3(1.0, 0.4, 0.2);
varying vec3 rest;
varying flat int kind;

void vertex() {
	rest = VERTEX;
	kind = int(round(COLOR.a * 20.0));
	float back = smoothstep(-0.45, 0.65, VERTEX.z);
	float wave = sin(TIME * 2.1 - VERTEX.z * 5.2);
	VERTEX.x += wave * 0.085 * back * back + 0.012 * sin(TIME * 2.1 + 2.0);
	// Fins trail behind, the wide ones beat slowly.
	if (kind == 2) {
		VERTEX.y += 0.030 * sin(TIME * 2.6 + abs(VERTEX.x) * 9.0) * smoothstep(0.06, 0.25, abs(VERTEX.x));
		VERTEX.x += 0.018 * sin(TIME * 4.3 - VERTEX.z * 13.0 + VERTEX.y * 8.0) * smoothstep(0.30, 0.60, VERTEX.z);
	}
}

void fragment() {
	float rim = 1.0 - abs(dot(NORMAL, VIEW));
	vec3 pale = mix(hue, vec3(1.0), 0.80);
	// Big patches from the back down to the flanks, a pale belly.
	float patches = smoothstep(0.46, 0.50, noise(vec2(rest.z * 4.6 + 3.0, rest.y * 5.0 + abs(rest.x) * 4.0)) + 1.4 * rest.y);
	vec3 c = mix(pale * 0.62, hue * 1.15, patches);
	float solid = 0.80;
	if (kind == 1) {
		// Rows of scales, drawn as arcs. Far away they melt into the colour.
		vec2 p = vec2(rest.z * 21.0, atan(rest.y, abs(rest.x) + 0.001) * 4.0);
		p.x += 0.5 * mod(floor(p.y), 2.0);
		vec2 q = fract(p) - vec2(0.10, 0.5);
		float arc = smoothstep(0.17, 0.05, abs(length(q * vec2(1.0, 1.1)) - 0.55)) * step(0.0, q.x);
		float near = smoothstep(0.16, 0.05, max(fwidth(p.x), length(vec2(dFdx(rest.y), dFdy(rest.y))) * 40.0)) * smoothstep(-0.36, -0.28, rest.z);
		c *= mix(1.0, 0.68 + 0.75 * arc, near);
		c *= 0.72 + 0.45 * smoothstep(-0.08, 0.10, rest.y);
	} else if (kind == 2) {
		// Rays in the fins.
		float ray = sin(atan(rest.y + 0.02, rest.z - 0.30) * 30.0 + abs(rest.x) * 50.0) * 0.5 + 0.5;
		c = mix(hue, pale, 0.45) * (0.45 + 0.75 * smoothstep(0.5, 0.95, ray));
		solid = 0.42 + 0.30 * smoothstep(0.5, 0.95, ray);
	} else {
		c = vec3(0.01, 0.02, 0.03);
	}
	float line = 0.78 + 0.22 * sin(rest.y * 300.0 - TIME * 4.0);
	line = mix(0.92, line, smoothstep(0.007, 0.003, fwidth(rest.y)));
	float beat = floor(TIME * 13.0);
	float drop = 1.0 - 0.75 * step(0.988, hash(vec2(beat, 3.0))) - 0.35 * step(0.94, hash(vec2(floor(rest.z * 14.0), beat)));
	ALBEDO = (c + hue * rim * rim * 0.9) * line;
	ALPHA = clamp((solid + 0.25 * rim) * drop * mix(1.0, line, 0.5), 0.0, 0.95);
}
