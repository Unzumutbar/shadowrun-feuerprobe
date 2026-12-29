shader_type spatial;
render_mode depth_draw_never, shadows_disabled, cull_disabled;
#include "res://gloom.gdshaderinc"
#include "res://calm.gdshaderinc"
// What a round leaves in a wall: a dark hole, a bright rim and whatever this
// material does around it. The number of the material is that of matter.gd.
const int PLASTER = 0, WOOD = 1, METAL = 2, GLASS = 3, STONE = 4, CLOTH = 5, LACQUER = 6;
instance uniform int stuff = 0;
instance uniform float seed = 0.0;
instance uniform vec4 tone : source_color = vec4(1.0);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Thin lines that run outwards and bend a little. Gives their strength.
float cracks(vec2 p, float count, float wide, float bend, float long) {
	float r = length(p);
	float way = atan(p.y, p.x) / TAU + 0.5 + (noise(vec2(r * 5.0, seed * 31.0)) - 0.5) * bend;
	float ray = way * count;
	float id = mod(floor(ray), count);
	float off = (hash(vec2(id, seed * 53.0)) - 0.5) * 0.6;
	float gap = abs(fract(ray) - 0.5 - off) / count * TAU * r;
	float reach = long * (0.45 + 0.55 * hash(vec2(id + 9.0, seed * 17.0)));
	float thin = wide * (1.0 - r / reach);
	return smoothstep(thin + 0.012, thin, gap) * step(r, reach);
}

void fragment() {
	open = light_at(world).x;
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float jag = noise(vec2(a * 2.2 + 9.0, seed * 91.0)) * 0.5 + noise(vec2(a * 5.5 + 30.0, seed * 47.0)) * 0.5;
	vec3 c = vec3(0.0);
	float cover = 0.0;
	float glow = 0.0;
	if (stuff == PLASTER || stuff == STONE) {
		// The paint has come off, below it the wall is pale and crumbly.
		float rim = 0.26 + 0.28 * jag;
		float core = 0.11 + 0.05 * jag;
		float line = cracks(p, 7.0, stuff == STONE ? 0.045 : 0.038, 0.10, 1.0);
		cover = max(line * 0.92, smoothstep(rim + 0.02, rim - 0.02, r));
		c = mix(vec3(0.012), tone.rgb * (0.72 + 0.5 * noise(p * 9.0 + seed * 40.0)), step(r, rim));
		c = mix(c, vec3(0.006), smoothstep(core + 0.05, core, r));
		c = mix(c, tone.rgb * 1.25, smoothstep(0.05, 0.0, abs(r - rim + 0.04)) * 0.7);
		glow = 0.10 * step(core, r) * step(r, rim);
	} else if (stuff == WOOD) {
		// Splinters stand up along the grain.
		vec2 q = vec2(p.x * 2.3, p.y);
		float d = length(q);
		float comb = noise(vec2(p.x * 16.0, seed * 23.0));
		float rim = 0.30 + 0.62 * comb * comb * abs(sin(atan(q.y, q.x)));
		cover = smoothstep(rim + 0.03, rim - 0.03, d);
		c = tone.rgb * (0.8 + 0.7 * noise(vec2(p.x * 24.0, p.y * 3.0 + seed * 11.0)));
		c = mix(c, vec3(0.010, 0.006, 0.004), smoothstep(0.24, 0.17, d));
		glow = 0.10 * step(0.2, d);
	} else if (stuff == GLASS) {
		// A white star with rings between its rays.
		float line = cracks(p, 11.0, 0.016, 0.05, 1.0);
		float ring = 0.0;
		for (int i = 0; i < 3; i++) {
			float at = 0.20 + 0.21 * float(i) + 0.05 * hash(vec2(float(i), seed * 7.0));
			float side = 0.03 * cos(a * 11.0 + float(i));
			ring = max(ring, smoothstep(0.014, 0.004, abs(r - at + side)) * step(0.42, noise(vec2(a * 3.0 + float(i) * 5.0, seed * 61.0))));
		}
		float dust = smoothstep(0.17, 0.05, r + 0.04 * jag);
		cover = max(max(line, ring * 0.8), dust * 0.85) * smoothstep(1.0, 0.75, r);
		c = tone.rgb;
		glow = 0.55;
		if (r < 0.045) {
			c = vec3(0.004);
			cover = 1.0;
			glow = 0.0;
		}
	} else if (stuff == METAL) {
		// A dent with a raised, shining edge and scratches around it.
		float rim = 0.36 + 0.07 * jag;
		cover = max(smoothstep(rim + 0.05, rim, r), smoothstep(0.95, 0.35, r) * 0.55);
		float edge = smoothstep(0.07, 0.03, abs(r - rim + 0.05));
		c = mix(vec3(0.02, 0.021, 0.026), tone.rgb * 1.3, edge);
		c = mix(c, vec3(0.004), smoothstep(0.27, 0.22, r));
		float line = cracks(p, 9.0, 0.012, 0.0, 0.8) * step(rim, r);
		c = mix(c, tone.rgb, line);
		cover = max(cover, line * 0.8);
		glow = edge * 0.55 + line * 0.25;
	} else if (stuff == 10) {
		// Soot of an explosion, its tongues point away from the middle.
		float tongue = noise(vec2(a * 3.0 + 11.0, seed * 37.0)) * 0.55 + noise(vec2(a * 9.0 + 41.0, seed * 19.0)) * 0.45;
		float rim = 0.38 + 0.58 * tongue;
		cover = smoothstep(rim, rim * 0.35, r) * 0.96;
		c = tone.rgb;
	} else {
		// Cloth and lacquer: a small hole with a frayed light edge.
		float rim = 0.40 + 0.22 * jag;
		cover = smoothstep(rim + 0.05, rim - 0.02, r);
		c = mix(tone.rgb * 1.1, vec3(0.006), smoothstep(0.31, 0.24, r - 0.06 * jag));
		glow = 0.14 * step(0.3, r);
		if (stuff == LACQUER) {
			float line = cracks(p, 6.0, 0.022, 0.12, 1.0);
			c = mix(c, tone.rgb, line * step(rim, r));
			cover = max(cover, line * 0.85);
		}
	}
	if (cover < 0.02) {
		discard;
	}
	ALBEDO = c;
	EMISSION = c * glow * mix(0.12, 1.0, open);
	ALPHA = clamp(cover, 0.0, 1.0);
	ROUGHNESS = stuff == METAL ? 0.3 : 0.9;
}
