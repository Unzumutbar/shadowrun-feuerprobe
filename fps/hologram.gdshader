shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, world_vertex_coords;
// Somebody who is made of light. The first pass only fills the depth, so that
// nobody looks through a sleeve into the chest. The second one draws clothes
// and faces as shades of one colour, with lines that wander and a bright edge.
uniform bool veil = false;
uniform float power = 1.0; // 0 without a picture.
uniform float glitch = 0.0; // 1 while the signal breaks down.
instance uniform vec4 hue : source_color = vec4(0.30, 0.92, 1.0, 1.0);
varying float tone;
varying float glow;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void vertex() {
	// Slices of the picture jump to the side, rarely even without a fault.
	float beat = floor(TIME * 17.0);
	float slice = floor(VERTEX.y * 23.0 + hash(beat) * 9.0);
	float fault = step(1.0 - 0.5 * glitch - 0.0035, hash(slice * 3.1 + beat * 1.73));
	VERTEX += (hash(slice + beat * 7.3) - 0.5) * fault * (0.05 + 0.30 * glitch) * vec3(0.35, 0.0, 1.0);
	float kind = round(COLOR.a * 20.0);
	tone = dot(COLOR.rgb, vec3(0.30, 0.59, 0.11));
	glow = kind == 10.0 || kind == 7.0 ? 1.0 : 0.0;
}

void fragment() {
	if (veil) {
		ALBEDO = vec3(0.0);
		ALPHA = 0.0;
	} else {
		vec3 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float beat = floor(TIME * 17.0);
		float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		rim *= rim;
		float row = at.y * 88.0;
		float line = mix(0.62, 0.35 + 0.65 * smoothstep(0.15, 0.55, abs(fract(row - TIME * 1.3) - 0.5) * 2.0), smoothstep(0.75, 0.25, fwidth(row)));
		float band = smoothstep(0.90, 1.0, fract(at.y * 0.42 - TIME * 0.21));
		// Light from the upper left keeps the folds readable.
		float form = 0.45 + 0.55 * smoothstep(-0.2, 0.75, dot(NORMAL, normalize(vec3(-0.45, 0.65, 0.6))));
		vec3 pale = mix(hue.rgb, vec3(1.0), 0.45);
		vec3 c = mix(hue.rgb * 0.55, pale, smoothstep(0.05, 0.85, tone)) * (0.12 + 0.88 * tone) * form;
		c += mix(hue.rgb, vec3(1.0, 0.30, 0.75), 0.35) * rim * 0.85 + hue.rgb * (band * 0.40 + glow * 0.06);
		float shake = power * (1.0 - glitch * 0.75 * step(0.55, hash(beat * 2.9)));
		// Colours fall apart before the picture does.
		c = mix(c, c.gbr * vec3(1.5, 0.7, 1.3), step(0.72, hash(beat + floor(at.y * 11.0))) * glitch);
		ALBEDO = c * 1.25;
		ALPHA = clamp((0.62 + 0.35 * rim + 0.25 * tone) * line * shake, 0.0, 0.96);
	}
}
