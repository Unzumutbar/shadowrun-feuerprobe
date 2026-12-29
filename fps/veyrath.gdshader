shader_type spatial;
render_mode cull_disabled;
#include "res://drawn.gdshaderinc"
// Veyrath from tools/people/veyrath.cjs. The alpha of a point says what it is
// made of, UV where on his skin it lies: metres along and around the body, the
// share across and along a sheet of the wing, the place on an eye.
uniform float key = 0.55; // Light of its own from the upper left, as in a portrait.
uniform float flash = 0.0; // Lightning.
uniform float voice = 0.0; // The seams glow while he speaks.
uniform float slit = 0.16; // Width of the pupils.
uniform vec2 look = vec2(0.0); // Where the pupils turn: outwards and upwards.
const float PLATE = 3.0, SKIN = 5.0, HORN = 7.0, MOUTH = 8.0, EYE = 10.0, METAL = 19.0;
varying flat float kind;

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

void vertex() {
	kind = round(COLOR.a * 20.0);
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
	open = 1.0;
	swept = vec3(0.0);
	chrome = kind == METAL ? 1.0 : 0.0;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (dot(n, VIEW) < 0.0 && kind == SKIN) {
		n = -n;
	}
	NORMAL = n;
	vec3 c = COLOR.rgb;
	vec3 own = vec3(0.0);
	vec3 up = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float body = 1.0;
	if (kind == 0.0) {
		// Scales lie on each other like tiles and end in an arc.
		vec2 p = UV / vec2(0.23, 0.19);
		p.y += 0.5 * mod(floor(p.x), 2.0);
		vec2 cell = floor(p);
		vec2 q = fract(p) - vec2(0.08, 0.5);
		float far = length(q * vec2(1.0, 1.15));
		float near = smoothstep(0.55, 0.12, max(fwidth(UV.x) / 0.23, fwidth(UV.y) / 0.19));
		float edge_of = smoothstep(0.62, 0.72, far);
		float shine = smoothstep(0.36, 0.60, far) * (1.0 - edge_of);
		float tone = 0.72 + 0.62 * hash(cell);
		c *= mix(1.0, tone * (1.0 - 0.62 * edge_of), near);
		own = c * shine * near * 0.55;
	} else if (kind == PLATE) {
		// Broad plates with golden seams that bend down at the sides.
		float at = (UV.x + 0.16 * cos(UV.y * 1.6)) / 0.34;
		float seam = abs(fract(at) - 0.5) * 0.34;
		float wide = max(fwidth(UV.x), 0.012);
		float line = smoothstep(wide * 1.7, wide * 0.6, 0.17 - seam);
		c *= 0.78 + 0.5 * smoothstep(0.17, 0.02, seam) + 0.14 * noise(UV * 9.0);
		c = mix(c, vec3(0.62, 0.38, 0.10), line);
		own = vec3(1.0, 0.56, 0.13) * line * (0.42 + voice * (1.6 + 0.9 * sin(TIME * 7.0 - UV.x * 3.0)));
	} else if (kind == SKIN) {
		// Dark veins branch from the ribs, light from behind shines through.
		float u = fract(UV.x * 0.9999);
		float t = UV.y;
		float bow = sin(u * PI);
		float vein = abs(sin((u * 3.0 + 0.35 * sin(t * 7.0 + u * 3.0)) * PI));
		float fine = abs(noise(vec2(UV.x * 9.0 + t * 3.0, t * 7.0)) - 0.5);
		float dark = max(smoothstep(0.30, 0.02, vein) * 0.55, smoothstep(0.07, 0.01, fine) * 0.5 * bow);
		float flame = smoothstep(0.46, 0.62, noise(vec2(UV.x * 5.0 + 1.5 * t, t * 3.4 + UV.x)) + 0.12 * bow);
		c *= (0.55 + 0.75 * flame) * (1.0 - dark);
		own = c * (0.34 + 0.55 * bow * t) * (1.0 + 2.2 * flash);
		body = 0.45;
	} else if (kind == EYE) {
		vec2 p = vec2(UV.x > 5.0 ? UV.x - 10.0 : UV.x, UV.y) * 1.12 - look;
		float r = length(p);
		float turn = atan(p.y, p.x);
		float ray = noise(vec2(turn * 9.0, r * 3.0)) * 0.6 + noise(vec2(turn * 23.0 + 9.0, r * 5.0)) * 0.4;
		vec3 iris = mix(vec3(1.0, 0.80, 0.10), vec3(0.95, 0.20, 0.02), smoothstep(0.25, 0.92, r)) * (0.55 + 0.9 * ray);
		float pupil = smoothstep(slit + 0.03, slit - 0.03, abs(p.x) / sqrt(max(0.02, 1.0 - p.y * p.y * 1.75)));
		float ring = smoothstep(0.86, 0.98, r);
		vec2 g = p - vec2(-0.30, 0.34) + look;
		float glint = smoothstep(0.16, 0.12, length(g * vec2(1.0, 1.4)));
		c = mix(iris, vec3(0.01, 0.005, 0.0), max(pupil, ring));
		own = c * (1.5 + 0.8 * voice) + vec3(0.9, 0.95, 1.0) * glint * 0.9;
		c *= 0.2;
		body = 0.0;
	} else if (kind == HORN) {
		c *= 0.85 + 0.3 * noise(UV * 7.0);
	}
	vec3 glow = finish(c, n, VIEW, INV_VIEW_MATRIX);
	// A few flat tones, the shade is never quite black. The city glows from below.
	float front = dot(n, normalize(vec3(-0.45, 0.60, 0.66)));
	glow += c * key * body * (0.34 + 0.45 * smoothstep(0.02, 0.10, front) + 0.60 * smoothstep(0.58, 0.66, front));
	glow += (c + 0.02) * vec3(0.95, 0.28, 0.72) * smoothstep(0.15, 0.85, -up.y) * 0.30 * body;
	glow += (c * 1.2 + 0.03) * vec3(0.72, 0.80, 1.0) * flash * (0.5 + 0.5 * up.y) * 1.3;
	ALBEDO = c;
	EMISSION = glow + own;
	ROUGHNESS = 0.96;
	SPECULAR = 0.35;
}
