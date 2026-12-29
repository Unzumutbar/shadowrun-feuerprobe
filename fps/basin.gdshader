shader_type spatial;
#include "res://gloom.gdshaderinc"
#include "res://calm.gdshaderinc"
// Small tiles of the pool. Below the surface light dances over them.
uniform float surface = 4.44;
uniform vec3 deep : source_color = vec3(0.03, 0.22, 0.33);
uniform vec3 pale : source_color = vec3(0.10, 0.47, 0.56);
uniform vec3 dance : source_color = vec3(0.45, 1.0, 0.95);
varying vec3 world;
varying vec3 facing;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

// Bright net of lines, the borders between moving bubbles.
float net(vec2 p, float t) {
	float first = 9.0;
	float second = 9.0;
	vec2 cell = floor(p);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 o = c + 0.5 + 0.42 * sin(t + 6.28 * vec2(hash(c), hash(c.yx + 7.0)));
			float d = distance(p, o);
			second = min(max(first, d), second);
			first = min(first, d);
		}
	}
	return smoothstep(0.16, 0.0, second - first);
}

void fragment() {
	open = light_at(world + facing * 0.12).x;
	vec2 p = abs(facing.y) > 0.6 ? world.xz : (abs(facing.x) > 0.6 ? world.zy : world.xy);
	const float SIZE = 0.2;
	vec2 pixel = fwidth(p);
	vec2 gap = abs(fract(p / SIZE - 0.5) - 0.5) * SIZE;
	vec2 seam = (1.0 - smoothstep(vec2(0.004), 0.004 + pixel * 1.3, gap)) * (1.0 - smoothstep(0.012, 0.05, pixel));
	float shade = hash(floor(p / SIZE) + 11.0);
	vec3 c = mix(deep, pale, shade * shade * 0.85) * (1.0 - 0.55 * max(seam.x, seam.y));
	float under = smoothstep(0.0, 0.08, surface - world.y);
	float light = net(p * 1.9, TIME * 0.8) * 0.75 + net(p * 3.1 + 4.0, -TIME * 0.6) * 0.35;
	ALBEDO = c;
	ROUGHNESS = 0.22;
	EMISSION = (c * 0.55 + dance * light * 0.5) * under * mix(0.2, 1.0, open);
}
