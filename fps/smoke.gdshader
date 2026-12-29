shader_type spatial;
render_mode shadows_disabled;
#include "res://gloom.gdshaderinc"
#include "res://calm.gdshaderinc"
// One ball of a cloud: three flat tones, lumps that crawl over it and dots
// instead of transparency where it ends or comes too close to the eye.
varying flat float phase;
varying flat float thin;
varying vec3 world;

void vertex() {
	phase = INSTANCE_CUSTOM.x;
	thin = INSTANCE_CUSTOM.y;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float lump = sin(at.x * 4.1 + TIME * 0.7 + phase * 9.0) * sin(at.y * 4.7 - TIME * 0.9) * sin(at.z * 4.3 + TIME * 0.6);
	float fine = sin(at.x * 9.3 - TIME * 0.8) * sin(at.y * 8.7 + phase * 5.0) * sin(at.z * 9.9 + TIME * 0.5);
	VERTEX += NORMAL * (0.15 * lump + 0.06 * fine);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float keep = min(smoothstep(0.35, 1.7, length(VERTEX)), 1.0 - thin);
	vec2 cell = fract(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * FRAGCOORD.xy / 7.0) - 0.5;
	if (length(cell) * 1.36 > keep) {
		discard;
	}
	open = light_at(world).x;
	vec3 facing = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float swirl = noise(vec2(world.x + world.z, world.y * 1.3 - TIME * 0.25) * 2.4 + phase * 9.0);
	float shade = facing.y * 0.5 + 0.5 + 0.34 * (swirl - 0.5);
	float band = 0.5 * smoothstep(0.44, 0.48, shade) + 0.5 * smoothstep(0.72, 0.76, shade);
	vec3 c = mix(vec3(0.13, 0.12, 0.21), vec3(0.60, 0.58, 0.70), band);
	ALBEDO = c;
	EMISSION = c * 0.16 * mix(0.15, 1.0, open);
	ROUGHNESS = 1.0;
}
