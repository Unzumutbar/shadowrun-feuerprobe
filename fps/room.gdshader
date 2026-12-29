shader_type spatial;
#include "res://gloom.gdshaderinc"
#include "res://calm.gdshaderinc"
// Walls, floors and furnishing. Merged boxes bring colour and kind along per
// instance, single ones have a material of their own.
uniform vec3 tint : source_color = vec3(1.0);
uniform float lit = 0.0; // Neon strip or screen.
uniform float ground = 0.0; // 1 polished tiles, 2 deck in the rain, 3 damp concrete.
uniform float power = 2.6;
uniform vec3 sky : source_color = vec3(0.32, 0.16, 0.42);
uniform float drops = 1.0;
varying vec3 kind; // Lit, finish of the floor, 1 lamp or 2 with a battery.
varying vec3 world;

void vertex() {
	kind = vec3(lit, ground, 0.0) + INSTANCE_CUSTOM.xyz;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Slope of the rings that rain drops leave in a puddle.
vec2 rings(vec2 p, float t) {
	vec2 slope = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		vec2 q = p * (2.1 + float(i) * 1.3) + float(i) * 7.3;
		vec2 cell = floor(q);
		float seed = hash(cell + float(i) * 31.0);
		float age = fract(t * (0.9 + 0.5 * seed) + seed * 9.0);
		vec2 way = fract(q) - 0.5 - (vec2(seed, hash(cell.yx + 5.0)) - 0.5) * 0.4;
		float far = length(way);
		float wave = sin((far - age * 0.42) * 46.0) * smoothstep(0.09, 0.0, abs(far - age * 0.42)) * (1.0 - age);
		slope += way / max(far, 0.02) * wave;
	}
	return slope;
}

void fragment() {
	vec3 c = tint * COLOR.rgb;
	vec3 facing = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float up = facing.y;
	vec2 lit_here = light_at(world + facing * 0.12);
	open = lit_here.x;
	float rough = up < -0.9 ? 0.85 : (up > 0.9 ? 0.34 : 0.46);
	vec3 shine = vec3(0.0);
	if (kind.y > 0.5 && up > 0.9) {
		vec2 pixel = fwidth(world.xz);
		float size = kind.y > 2.5 ? 4.8 : (kind.y > 1.5 ? 2.4 : 1.2);
		vec2 tile = world.xz / size;
		vec2 gap = abs(fract(tile - 0.5) - 0.5) * size;
		float width = kind.y > 1.5 ? 0.012 : 0.007;
		vec2 seam = (1.0 - smoothstep(vec2(width), width + pixel * 1.4, gap)) * (1.0 - smoothstep(0.03, 0.16, pixel));
		float joint = max(seam.x, seam.y);
		float shade = hash(floor(tile - 0.5) + 3.0);
		c *= (0.9 + 0.2 * shade) * (1.0 - (kind.y > 1.5 ? 0.8 : 0.55) * joint);
		rough = 0.17 + 0.1 * shade;
		if (kind.y > 1.5) {
			// Rain stands in shallow puddles, the rest of the deck is damp.
			float puddle = smoothstep(0.46, 0.60, noise(world.xz * 0.42) * 0.75 + noise(world.xz * 1.7) * 0.25);
			vec2 slope = vec2(0.0);
			if (kind.y < 2.5) {
				slope = drops * rings(world.xz, TIME) * puddle * smoothstep(0.05, 0.01, max(pixel.x, pixel.y)) * 0.16;
			}
			NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz);
			float grazing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
			c *= mix(0.8, 0.42, puddle);
			rough = mix(0.30, 0.05, puddle);
			shine = sky * grazing * mix(0.14, 0.85, puddle) * (1.0 - 0.6 * joint);
		}
	}
	// Lamps go out in a dark room, neon trim keeps a faint glow and small
	// signal lights stay as they are.
	float glow = power;
	if (kind.z > 0.5 && kind.z < 1.5) {
		c = mix(c, beacon.rgb, beacon.a);
		glow *= lit_here.y * (1.0 - 0.45 * beacon.a);
	} else if (kind.z < 0.5) {
		glow *= mix(0.18, 1.0, open);
	}
	ALBEDO = c;
	ROUGHNESS = mix(rough, 0.8, kind.x);
	EMISSION = c * kind.x * glow + shine * open;
	if (beam_count > 0) {
		EMISSION += (c * 1.6 + 0.10) * sweep(world, facing);
	}
	AO = mix(0.42, 1.0, open);
}
