shader_type spatial;
#include "res://calm.gdshaderinc"
// The stairwell. Its 122 storeys look alike, so the shader knows where every
// lamp hangs. Those near the camera are real and light the people as well. All
// others are calculated here, which makes the view into the depth cheap.
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 lamp : source_color = vec3(1.0, 0.85, 0.64);
uniform vec3 cold : source_color = vec3(0.8, 0.86, 1.0); // Lamps of the guarded storey below the gala,
uniform vec3 gold : source_color = vec3(1.0, 0.78, 0.49); // and those of the penthouse.
uniform float strength = 2.3;
uniform float eye = 0.0; // Height of the camera.
uniform float rush = 0.0; // Pace of a ride, from 0 to 1. Nothing may flicker then.
uniform float outage = 0.0; // 1 while the power is off.
uniform float cut = 1000.0; // Nothing is drawn above this height.
uniform sampler2D gaps : source_color, filter_nearest, repeat_disable; // Light below the door of every storey.
// Real lamps fade out between these distances, the calculated ones fade in.
const float NEAR = 9.0;
const float FAR = 15.0;
const float LOW = -480.0;
const float TOP = 8.0;
const float RANGE = 4.4;
// Light of its own, then what sort: 1 lamp, 2 tenant, 3 trim, 4 rope. Without
// light 5 are stripes, 6 armour and 7 lacquer.
varying vec3 kind;
varying vec3 world;

void vertex() {
	kind = INSTANCE_CUSTOM.xyz;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (world.y > cut) {
		VERTEX = (inverse(MODEL_MATRIX) * vec4(world.x, cut, world.z, 1.0)).xyz;
	}
}

float falloff(float d) {
	float x = d / RANGE;
	x = max(1.0 - x * x * x * x, 0.0);
	return x * x * pow(max(d, 0.05), -0.65);
}

// Share of a real lamp at this height that is missing here.
float missing(float y) {
	return 1.0 - (1.0 - smoothstep(NEAR, FAR, abs(y - eye))) * (1.0 - rush);
}

// Of a lamp that hangs at this height, see ZONES in stairs.gd.
vec3 shade(float y) {
	return mix(y > -0.5 ? gold : (y > -4.5 ? cold : lamp), lamp, outage);
}

vec3 lamps(vec3 p, vec3 n) {
	float sum = 0.0;
	vec3 mixed = vec3(0.0);
	for (int j = 0; j < 2; j++) {
		vec2 at = j == 0 ? vec2(2.7, -7.3) : vec2(4.35, -3.9);
		float first = floor((p.y - at.x) / 4.0) * 4.0 + at.x;
		for (int k = 0; k < 2; k++) {
			float y = first + float(k) * 4.0;
			if (y < LOW || y > TOP + 3.0) {
				continue;
			}
			vec3 way = vec3(-5.55, y, at.y) - p;
			float d = length(way);
			float share = max(dot(n, way / d), 0.0) * falloff(d) * missing(y);
			sum += share;
			mixed += shade(y) * share;
		}
	}
	mixed /= max(sum, 0.0001);
	// At full pace every wall is as bright as the average of a storey.
	sum = mix(sum, 0.30, rush);
	mixed = mix(mixed, shade(p.y + 1.5), rush);
	return mixed * strength * sum / (1.0 + 0.45 * strength * sum);
}

// Stripes of warning, plates of armour with bolts, or lacquer with a thin inlay.
vec3 coat(vec3 c, vec3 facing) {
	vec2 q = abs(facing.y) > 0.5 ? world.xz : (abs(facing.x) > 0.5 ? world.zy : world.xy);
	float thin = max(length(fwidth(q)), 0.0005);
	if (kind.y < 5.5) {
		float side = abs(fract((q.x + q.y) * 4.0) - 0.5) * 2.0;
		return mix(c, c * 0.05, smoothstep(-thin * 6.0, thin * 6.0, side - 0.5));
	}
	vec2 size = kind.y < 6.5 ? vec2(0.94, 1.0) : vec2(0.82, 2.0);
	if (kind.y < 6.5) {
		q.x += mod(floor(q.y), 2.0) * 0.47;
	}
	vec2 cell = floor(q / size);
	vec2 rim = q - cell * size;
	rim = min(rim, size - rim);
	float edge = min(rim.x, rim.y);
	c *= 0.90 + 0.20 * hash(cell);
	// The gap between two panels, wide enough to be seen from the next landing.
	c *= mix(0.22, 1.0, smoothstep(0.006, 0.006 + thin * 1.5, edge));
	if (kind.y < 6.5) {
		c *= 1.0 + 0.45 * (1.0 - smoothstep(0.0, thin * 1.5, abs(edge - 0.016)));
		return c * (1.0 + 0.9 * (1.0 - smoothstep(0.016, 0.016 + thin * 1.5, length(rim - 0.075))));
	}
	float inlay = 1.0 - smoothstep(0.003, 0.003 + thin * 1.2, abs(edge - 0.085));
	return mix(c, vec3(0.70, 0.49, 0.22), inlay * 0.8);
}

void fragment() {
	open = 1.0;
	vec3 c = tint * COLOR.rgb;
	vec3 facing = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float away = length(world - CAMERA_POSITION_WORLD);
	float grain = noise(world.xz * 3.1 + world.y * 1.7) * 0.6 + noise(world.zy * 7.3) * 0.4;
	c *= mix(0.86 + 0.24 * grain, 1.0, max(kind.x, smoothstep(10.0, 24.0, away)));
	if (kind.x == 0.0 && kind.y > 4.5) {
		c = coat(c, facing);
	}
	float storey = floor((world.y + 0.03 - LOW) / 4.0);
	vec3 gap = texelFetch(gaps, ivec2(int(clamp(storey, 0.0, 122.0)), 0), 0).rgb * (1.0 - outage);
	ROUGHNESS = mix(facing.y > 0.9 ? 0.38 : (kind.y > 6.5 ? 0.30 : 0.55), 0.8, kind.x);
	ALBEDO = c;
	if (kind.x > 0.0) {
		float glow = 2.6;
		if (kind.y > 3.5) {
			glow = 1.5;
		} else if (kind.y > 2.5) {
			// Trim. A thin line far away would only flicker, and one that races
			// past the eyes as well.
			glow = mix(1.5, 0.5, smoothstep(12.0, 70.0, away)) * (1.0 - 0.85 * rush * smoothstep(9.0, 3.0, away)) * mix(1.0, 0.45, outage);
		} else if (kind.y > 1.5) {
			c = gap;
			glow = 2.2;
		} else if (kind.y > 0.5) {
			c = mix(c, lamp, outage);
			glow = mix(2.6, 1.6, outage) * (1.0 - 0.7 * rush * smoothstep(9.0, 3.0, away));
		}
		ALBEDO = c;
		EMISSION = c * kind.x * glow;
	} else {
		EMISSION = c * lamps(world + facing * 0.01, facing);
		// What falls through the gap below a door runs out over the floor.
		float over = fract((world.y + 0.03 - LOW) / 4.0) * 4.0 - 0.03;
		vec2 off = vec2(world.x + 3.9, max(abs(world.z + 7.32) - 0.42, 0.0));
		float spill = exp(-length(off) * 3.6) * smoothstep(0.35, 0.0, over);
		EMISSION += (c + 0.10) * gap * spill * 1.1;
	}
	// The depth drowns in the haze of the shaft.
	float haze = 1.0 - exp(-pow(max(away - 14.0, 0.0) / 150.0, 1.4));
	vec3 dust = lamp * strength * mix(0.034, 0.022, outage);
	EMISSION = mix(EMISSION, dust, haze);
	ALBEDO *= 1.0 - haze;
}
