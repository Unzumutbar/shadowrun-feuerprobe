shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://calm.gdshaderinc"
// Banks of cloud above the roofs. Every picture turns towards the eye, thins
// out when the eye flies through it and takes the glow of the city from below.
uniform float flash = 0.0;
varying flat float seed;
varying float near;

void vertex() {
	seed = INSTANCE_CUSTOM.x * 40.0;
	vec3 middle = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 at = middle + (right * VERTEX.x * 1.5 + up * VERTEX.y) * size;
	near = distance(middle, CAMERA_POSITION_WORLD) / size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * vec2(2.6, 1.9) + seed;
	float broad = noise(p);
	float fine = noise(p * 2.7 + broad * 1.3 + TIME * 0.03);
	float lump = broad * 0.65 + fine * 0.35;
	float form = 1.0 - length((UV - 0.5) * vec2(2.0, 2.1));
	// Nothing may be left at the edge of the picture.
	float thick = smoothstep(0.02, 0.42, form + (lump - 0.5) * 0.75) * smoothstep(0.0, 0.24, form);
	// Lit from below by the city, two soft steps as in the sky.
	float tone = lump * 0.7 + UV.y * 0.55;
	tone = mix(tone, smoothstep(0.38, 0.46, tone) * 0.45 + smoothstep(0.68, 0.76, tone) * 0.55, 0.6);
	vec3 c = mix(vec3(0.045, 0.026, 0.105), vec3(0.160, 0.066, 0.205), tone);
	ALBEDO = c * (1.0 + 2.6 * flash);
	ALPHA = thick * 0.8 * smoothstep(0.25, 0.8, near);
}
