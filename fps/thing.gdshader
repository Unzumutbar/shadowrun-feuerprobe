shader_type spatial;
#include "res://gloom.gdshaderinc"
#include "res://calm.gdshaderinc"
// Furniture, fittings and works of art from tools/things.cjs. Every point
// brings its colour along in sRGB, its alpha says what it is made of.
uniform sampler2D pictures : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float power = 2.6;
uniform vec4 bower = vec4(0.0); // Corners of the winter garden, x and z.
instance uniform vec4 paint : source_color = vec4(0.0); // Dye of whatever is not drawn in a batch.
const float CLOTH = 1.0, DYE = 2.0, WOOD = 3.0, METAL = 4.0, CHROME = 5.0, GLOSS = 6.0, LAMP = 7.0, SIGNAL = 8.0, MARBLE = 9.0, PICTURE = 10.0, SCREEN = 11.0, WATER = 12.0, FLAME = 13.0, LEAF = 14.0, GOLD = 15.0, WAVE = 16.0, STONE = 17.0, PAINT = 18.0, NEON = 20.0;
varying flat float kind;
varying vec3 world;
varying flat float phase;
varying flat float broken; // Somebody has shot at its lamps or its screen.

void vertex() {
	kind = round(COLOR.a * 20.0);
	vec3 c = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
	if (kind == DYE || kind == PAINT || kind == NEON) {
		c *= INSTANCE_CUSTOM.rgb + paint.rgb;
	}
	COLOR.rgb = c;
	phase = fract(MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.73);
	broken = step(1.5, INSTANCE_CUSTOM.a);
	if (kind == FLAME) {
		// Tongues of fire lick upwards, their foot stays on the wood.
		float up = 1.0 - UV.y;
		VERTEX.x += sin(TIME * 7.3 + VERTEX.y * 11.0 + VERTEX.z * 23.0) * 0.035 * up;
		VERTEX.y += (sin(TIME * 9.1 + VERTEX.x * 31.0) + sin(TIME * 5.7 + VERTEX.z * 17.0)) * 0.03 * up;
	}
	if (kind == LEAF) {
		// Nothing that grows stands quite still, its tips the least.
		float reach = 0.003 + 0.007 * abs(VERTEX.y);
		VERTEX.xz += reach * vec2(sin(TIME * 1.1 + phase * 41.0 + VERTEX.x * 1.7 + VERTEX.y), cos(TIME * 0.9 + phase * 23.0 + VERTEX.z * 1.9 + VERTEX.y * 0.7));
		vec2 root = MODEL_MATRIX[3].xz;
		if (all(greaterThan(root, bower.xy)) && all(lessThan(root, bower.zw))) {
			// Whatever would grow through a wall or a pane bends back from it.
			vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
			vec2 over = max(at.xz - bower.zw + 0.055, 0.0) - max(bower.xy + 0.055 - at.xz, 0.0);
			if (any(notEqual(over, vec2(0.0)))) {
				at.xz -= over * 1.06;
				VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
			}
		}
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Broken glass: rays and rings around the nearest of some scattered points.
float cracks(vec2 p) {
	vec2 cell = floor(p);
	vec2 best = vec2(9.0);
	float seed = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 at = cell + vec2(float(x), float(y));
			vec2 way = p - at - 0.5 - 0.7 * (vec2(hash(at), hash(at.yx + 17.0)) - 0.5);
			if (length(way) < length(best)) {
				best = way;
				seed = hash(at + 5.0);
			}
		}
	}
	float r = length(best);
	float turn = atan(best.y, best.x) / TAU + 0.5;
	float ray = turn * 9.0 + (noise(vec2(r * 5.0, seed * 31.0)) - 0.5) * 0.22;
	float id = mod(floor(ray), 9.0);
	float line = abs(fract(ray) - 0.5 - (hash(vec2(id, seed * 53.0)) - 0.5) * 0.6) / 9.0 * TAU * r;
	float web = 9.0;
	for (int i = 0; i < 3; i++) {
		float at = 0.13 + 0.17 * float(i) + 0.06 * hash(vec2(id, seed * 9.0 + float(i)));
		web = min(web, abs(r - at) + step(hash(vec2(id + 3.0, seed * 5.0 + float(i))), 0.35));
	}
	float wide = max(0.007, fwidth(p.y) * 0.8);
	return max(smoothstep(wide * 1.3, wide * 0.3, min(line, web)), 0.8 * smoothstep(0.07, 0.02, r));
}

void fragment() {
	vec3 c = COLOR.rgb;
	vec3 facing = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec2 lit_here = light_at(world + facing * 0.12);
	open = lit_here.x;
	float rough = 0.5;
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 own = vec3(0.0);
	if (kind == CLOTH || kind == DYE) {
		rough = 0.86;
		own = c * rim * rim * 0.22 * open;
	} else if (kind == WOOD) {
		vec2 p = UV * vec2(1.6, 22.0);
		float grain = noise(p + noise(UV * vec2(1.1, 4.0)) * 3.0) * 0.6 + noise(p * vec2(2.3, 2.9)) * 0.4;
		c *= mix(1.0, 0.66 + 0.62 * grain, smoothstep(0.05, 0.012, fwidth(UV.y)));
		rough = 0.38;
	} else if (kind == METAL || kind == CHROME || kind == GOLD) {
		// Dark and light bands follow the direction of the mirror image.
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float band = smoothstep(-0.12, 0.10, sin(r.y * 5.2 + r.x * 1.9)) * 0.6 + smoothstep(0.62, 0.84, sin(r.y * 4.1 - r.x * 2.4 + 1.0)) * 0.8;
		float hard = kind == CHROME ? 1.0 : (kind == GOLD ? 0.75 : 0.42);
		c *= mix(1.0, 0.16 + band, hard);
		own = c * band * (kind == METAL ? 0.05 : 0.16) * mix(0.15, 1.0, open);
		rough = kind == METAL ? 0.36 : 0.2;
	} else if (kind == GLOSS || kind == PAINT) {
		// A window that is not there shines in the glaze.
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		own = (c * 0.5 + 0.12) * smoothstep(0.80, 0.90, r.y) * 0.4 * open + c * rim * rim * 0.12 * open;
		rough = 0.16;
	} else if (kind == LAMP || kind == NEON) {
		own = c * power * mix(0.03, 1.0, lit_here.y);
	} else if (kind == SIGNAL) {
		own = c * power * (0.55 + 0.45 * step(0.35, fract(TIME * (0.35 + 0.5 * hash(floor(UV * 41.0) + phase)) + hash(floor(UV * 23.0) + 5.0))));
	} else if (kind == MARBLE) {
		vec2 p = UV * 1.5 + phase * 7.0;
		float bend = noise(p * 1.7) * 1.5;
		float vein = abs(noise(p + bend) + 0.5 * noise(p * 2.7 + bend) - 0.75);
		float line = 1.0 - smoothstep(0.0, 0.07, vein);
		// Black marble has golden veins, light marble dark ones.
		c = dot(c, vec3(0.333)) < 0.06 ? c * (0.8 + 0.5 * noise(p * 0.8)) + vec3(0.42, 0.25, 0.10) * line * line : c * mix(1.0, 0.62, line) * (0.93 + 0.12 * noise(p * 0.8));
		rough = 0.14;
	} else if (kind == PICTURE) {
		vec4 seen = texture(pictures, UV);
		c = mix(c * 0.96, seen.rgb, seen.a);
		rough = 0.6;
		own = c * 0.10 * open;
	} else if (kind == SCREEN) {
		vec4 seen = texture(pictures, UV);
		own = seen.rgb * c * 1.5;
		c *= 0.02;
		rough = 0.2;
	} else if (kind == WATER) {
		vec2 p = world.xz * 5.0;
		vec2 slope = vec2(noise(p + TIME * 0.5) - noise(p + vec2(0.4, 0.0) + TIME * 0.5), noise(p.yx - TIME * 0.4) - noise(p.yx + vec2(0.4, 0.0) - TIME * 0.4));
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz * 0.5);
		own = c * (0.18 + 0.7 * smoothstep(0.14, 0.24, abs(slope.x + slope.y))) * open;
		rough = 0.06;
	} else if (kind == FLAME) {
		own = c * (2.2 + 0.7 * sin(TIME * 11.0 + world.x * 9.0));
	} else if (kind == LEAF) {
		c *= 0.86 + 0.28 * noise(UV * 9.0 + phase * 5.0);
		// Blossoms glow by themselves.
		own = c * (0.05 + rim * 0.16 + 0.38 * smoothstep(0.15, 0.45, c.r - c.g)) * open;
		rough = 0.46;
	} else if (kind == WAVE) {
		// Light runs along the rods.
		float beat = pow(0.5 + 0.5 * sin(world.y * 3.1 - TIME * 1.7 + world.x * 1.3 + world.z * 2.1), 3.0);
		own = c * (0.35 + 2.4 * beat);
	} else if (kind == STONE) {
		c *= 0.80 + 0.34 * noise(UV * 34.0) + 0.10 * noise(UV * 7.0);
		rough = 0.78;
	}
	if (kind == LAMP || kind == NEON || kind == SIGNAL || kind == FLAME || kind == WAVE) {
		rough = 0.8;
	}
	if (broken > 0.5 && (kind == LAMP || kind == NEON || kind == SIGNAL || kind == SCREEN || kind == WAVE)) {
		// Dead glass. A few rows of the picture still flicker now and then.
		vec2 p = abs(facing.y) > 0.7 ? world.xz : vec2(dot(world.xz, vec2(facing.z, -facing.x)), world.y);
		float beat = floor(TIME * 14.0);
		float spark = step(0.90, hash(vec2(beat, phase * 91.0))) * step(0.72, hash(vec2(floor(world.y * 55.0), beat)));
		float line = cracks(p * 3.4);
		c = vec3(0.012, 0.015, 0.022) + line * vec3(0.30, 0.36, 0.40);
		own = own * spark * 0.55 + line * vec3(0.10, 0.13, 0.15) * open;
		rough = 0.25;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	EMISSION = own;
	if (beam_count > 0) {
		EMISSION += (c * 1.6 + 0.08) * sweep(world, facing);
	}
	AO = mix(0.42, 1.0, open);
}
