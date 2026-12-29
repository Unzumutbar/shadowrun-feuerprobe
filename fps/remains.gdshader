shader_type spatial;
render_mode depth_draw_never, shadows_disabled, cull_disabled;
#include "res://gloom.gdshaderinc"
#include "res://calm.gdshaderinc"
// What is left of a pane in its frame: teeth of glass along the edges.
instance uniform vec3 extent = vec3(1.0);
instance uniform float phase = 0.0;
varying vec3 spot;
varying vec3 world;

void vertex() {
	spot = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Teeth of different width and length along one edge.
float teeth(float along, float seed) {
	float x = along * 3.1 + seed * 17.0;
	float cell = floor(x);
	float tip = 0.25 + 0.5 * hash(vec2(cell, seed));
	float way = fract(x);
	float peak = way < tip ? way / tip : (1.0 - way) / (1.0 - tip);
	float tall = hash(vec2(cell + 7.0, seed + 3.0));
	return 0.025 + peak * tall * tall * 0.30;
}

void fragment() {
	open = light_at(world).x;
	// Some panes lie flat.
	bool lies = extent.y < min(extent.x, extent.z);
	float along = extent.x < extent.z && !lies ? spot.z : spot.x;
	float wide = lies ? extent.x : max(extent.x, extent.z);
	float up = lies ? spot.z : spot.y;
	float high = lies ? extent.z : extent.y;
	vec4 gap = vec4(along + wide * 0.5, wide * 0.5 - along, up + high * 0.5, high * 0.5 - up);
	vec4 tall = vec4(teeth(up, phase), teeth(up, phase + 0.31), teeth(along, phase + 0.57), teeth(along, phase + 0.83));
	vec4 inside = tall - gap;
	float depth = max(max(inside.x, inside.y), max(inside.z, inside.w));
	if (depth < 0.0) {
		discard;
	}
	float edge = smoothstep(0.022, 0.006, depth);
	ALBEDO = vec3(0.30, 0.62, 0.68);
	EMISSION = vec3(0.45, 0.95, 1.0) * edge * mix(0.12, 0.8, open);
	ALPHA = 0.26 + 0.6 * edge;
	ROUGHNESS = 0.1;
}
