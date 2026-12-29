shader_type spatial;
#include "res://gloom.gdshaderinc"
#include "res://calm.gdshaderinc"
// Ground of the winter garden: moss, a path of broken slabs and pebbles along
// the water. The path is laid stone by stone, so its edge is never straight.
// Red and blue of a point tell how far away water and path are, green is a bed.
uniform vec2 course[14];
uniform vec2 spur[3];
uniform vec3 places[4];
uniform float wide = 0.85;
uniform float level = -0.07;
uniform vec3 glow : source_color = vec3(0.33, 0.95, 0.86);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float to_line(vec2 p, vec2 a, vec2 b) {
	vec2 way = b - a;
	return length(p - a - way * clamp(dot(p - a, way) / max(dot(way, way), 0.0001), 0.0, 1.0));
}

// Metres to the path, less than 0 on it.
float off_path(vec2 p) {
	float far = 99.0;
	for (int i = 1; i < 14; i++) {
		far = min(far, to_line(p, course[i - 1], course[i]) - wide);
	}
	for (int i = 1; i < 3; i++) {
		far = min(far, to_line(p, spur[i - 1], spur[i]) - wide * 0.8);
	}
	for (int i = 0; i < 4; i++) {
		far = min(far, distance(p, places[i].xy) - places[i].z);
	}
	return far;
}

vec2 centre(vec2 cell, float spread) {
	return cell + 0.5 + spread * (vec2(hash(cell), hash(cell.yx + 9.0)) - 0.5);
}

// Nearest of some scattered points and how far its border is.
vec3 broken(vec2 p, float spread) {
	vec2 cell = floor(p);
	vec2 best = vec2(0.0);
	float near = 99.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 at = centre(cell + vec2(float(x), float(y)), spread);
			float far = dot(p - at, p - at);
			if (far < near) {
				near = far;
				best = at;
			}
		}
	}
	float gap = 99.0;
	vec2 home = floor(best);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			if (x != 0 || y != 0) {
				vec2 at = centre(home + vec2(float(x), float(y)), spread);
				gap = min(gap, dot((best + at) * 0.5 - p, normalize(at - best)));
			}
		}
	}
	return vec3(best, gap);
}

void fragment() {
	vec3 facing = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	open = light_at(world + vec3(0.0, 0.1, 0.0)).x;
	vec2 p = world.xz;
	float shore = (COLOR.r - 0.5) * 2.0; // Metres to the water.
	float pixel = max(fwidth(p.x), fwidth(p.y));
	float near = smoothstep(0.05, 0.012, pixel);

	// Moss in soft cushions, darker between them.
	float broad = noise(p * 1.3 + 4.0);
	float tuft = noise(p * 9.0) * 0.6 + noise(p * 23.0) * 0.4;
	vec3 c = mix(vec3(0.022, 0.095, 0.058), vec3(0.070, 0.255, 0.095), tuft * 0.75 + broad * 0.3);
	c = mix(c, vec3(0.150, 0.330, 0.080), smoothstep(0.58, 0.85, broad) * smoothstep(0.35, 0.7, tuft) * 0.7);
	// Soil shows where nothing grows.
	c = mix(c, vec3(0.055, 0.040, 0.045), smoothstep(0.60, 0.72, noise(p * 2.7 + 31.0)) * (0.55 + 0.35 * COLOR.g));
	float rough = 0.9;
	vec3 own = vec3(0.0);

	// Slabs. Moss grows over their edges. Only where the path ends somebody has
	// to ask for the middle of every stone whether it belongs to it.
	float way = (COLOR.b - 0.5) * 2.0;
	float stone = 0.0;
	vec2 home = vec2(0.0);
	float gap = 0.0;
	float ragged = 0.0;
	if (way < 0.55 && COLOR.g < 0.5) {
		vec3 slab = broken(p * 1.55, 0.72);
		gap = slab.z / 1.55;
		home = floor(slab.xy);
		float laid = step(0.10, shore);
		if (way > -0.55) {
			laid *= step(off_path(slab.xy / 1.55), -0.06);
		}
		ragged = 0.016 + 0.022 * noise(p * 13.0);
		stone = laid * smoothstep(ragged, ragged + max(pixel, 0.006), gap);
	}
	if (stone > 0.001) {
		float shade = hash(home + 3.0);
		vec3 rock = mix(vec3(0.085, 0.110, 0.175), vec3(0.170, 0.205, 0.290), shade * 0.7 + 0.3 * noise(p * 6.0));
		rock *= 0.82 + 0.30 * noise(p * 31.0) * near + 0.12 * step(0.62, noise(p * 3.1 + shade * 19.0));
		// The rim catches some light, a few stones carry a line of their own.
		rock *= 1.0 + 0.5 * smoothstep(0.03, 0.0, gap - ragged) * near;
		c = mix(c, rock, stone);
		rough = mix(rough, 0.30 + 0.25 * shade, stone);
		float line = smoothstep(0.005 + pixel, 0.004, abs(gap - 0.085)) * step(0.90, hash(home + 17.0)) * step(0.45, shore);
		own += glow * line * stone * 1.2;
	}

	// Pebbles along the water and on its ground.
	float beach = smoothstep(0.20, 0.10, shore + 0.12 * (noise(p * 4.0) - 0.5));
	if (beach > 0.001) {
		vec3 pebble = broken(p * 11.0, 0.8);
		float shade = hash(floor(pebble.xy));
		vec3 grit = mix(vec3(0.060, 0.075, 0.115), vec3(0.260, 0.290, 0.360), shade * shade) * smoothstep(0.0, 0.16, pebble.z);
		grit = mix(vec3(0.10, 0.12, 0.17), grit, smoothstep(0.06, 0.02, pixel));
		c = mix(c, grit, beach);
		rough = mix(rough, 0.25, beach);
	}
	float under = smoothstep(level + 0.01, level - 0.03, world.y);
	if (under > 0.0) {
		// Light dances over whatever lies below the surface.
		float t = TIME * 0.9;
		float net = 1.0 - abs(noise(p * 5.0 + vec2(t, -t * 0.7)) + noise(p * 7.0 - vec2(t * 0.8, t)) - 1.0) * 3.2;
		c *= vec3(0.55, 0.85, 0.90);
		own += under * open * glow * (0.05 + 0.40 * smoothstep(0.35, 1.0, net));
	}

	// Sparks of mana in the moss.
	vec2 q = p * 7.0;
	vec2 cell = floor(q);
	float seed = hash(cell + 71.0);
	vec2 at = fract(q) - 0.5 - (vec2(hash(cell + 5.0), hash(cell.yx + 11.0)) - 0.5) * 0.6;
	float spark = step(0.965, seed) * smoothstep(0.13, 0.03, length(at)) * near * (1.0 - stone) * (1.0 - beach);
	own += mix(glow, vec3(0.70, 1.0, 0.35), step(0.985, seed)) * spark * (0.9 + 0.7 * sin(TIME * (0.7 + seed) + seed * 400.0));

	ALBEDO = c;
	ROUGHNESS = rough;
	EMISSION = own + c * 0.05 * open;
	if (beam_count > 0) {
		EMISSION += (c * 1.6 + 0.08) * sweep(world, facing);
	}
	AO = mix(0.42, 1.0, open);
}
