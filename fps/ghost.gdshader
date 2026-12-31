shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled;
// The guests of the last feast are made of starlight. The first pass only fills the
// depth, so that nobody looks through a sleeve into the chest. The second one paints
// them. In their shade one sees the night with its stars, a cold light runs along
// their edges, and below the seat they come apart into dust.
uniform sampler2D pictures : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool veil = false;
uniform float solid = 0.0; // 1 to look at the models themselves.
uniform vec3 night : source_color = vec3(0.045, 0.060, 0.150);
uniform vec3 starlight : source_color = vec3(0.62, 0.78, 1.0);
// Share of somebody who is there, the height of the floor, and a number of their own.
instance uniform vec3 being = vec3(1.0, 0.0, 0.0);
const float DUST = 170.0; // Grains per metre.
varying float kind;
varying vec3 at;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	kind = round(COLOR.a * 20.0);
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, being.y, 0.0);
}

void fragment() {
	float k = round(kind);
	// Faces are painted, hands are skin without a place in the picture.
	bool painted = (k > 13.5 && k < 16.5) || (k == 7.0 && UV.x + UV.y > 0.0);
	vec4 picture = painted ? texture(pictures, UV) : vec4(0.0);
	if (k == 15.0 && picture.a < 0.5) {
		discard;
	}
	// They gather from below, grain by grain, and never all the way down to the floor.
	float whole = min(being.x * 1.9 - 0.75 * clamp(at.y / 1.25, 0.0, 1.0), smoothstep(0.20, 0.42, at.y));
	vec3 cell = floor(at * DUST);
	float speck = hash(cell.xz + cell.y * 17.13 + being.z);
	if (solid < 0.5 && speck > whole * 1.02) {
		discard;
	}
	if (veil) {
		ALBEDO = vec3(0.0);
		ALPHA = 0.0;
	} else {
		vec3 c = k == 15.0 ? picture.rgb : mix(COLOR.rgb, picture.rgb, picture.a);
		float facing = dot(NORMAL, normalize(vec3(-0.45, 0.60, 0.66)));
		float tone = 0.50 * smoothstep(-0.02, 0.26, facing) + 0.50 * smoothstep(0.50, 0.78, facing);
		// Skin turns into the shade slowly, that keeps cheeks round.
		float skin = k == 7.0 ? 1.0 : (k == 16.0 ? 1.0 - picture.a : 0.0);
		tone = mix(tone, 0.22 + 0.78 * smoothstep(-0.35, 0.85, facing), skin);
		float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		if (k == 19.0) {
			vec3 r = reflect(-VIEW, NORMAL);
			c *= 0.35 + 0.9 * smoothstep(-0.05, 0.05, sin(r.y * 6.0 + r.x * 2.0)) + 1.2 * smoothstep(0.86, 0.94, sin(r.y * 6.0 + r.x * 3.0 + 1.0));
		}
		if (solid < 0.5) {
			// Moonlight takes a part of every colour, only faces stay as warm as they were.
			float grey = dot(c, vec3(0.30, 0.59, 0.11));
			c = mix(c, starlight * grey * 1.35, k == 10.0 ? 0.0 : 0.26 - 0.16 * skin);
			c = max(mix(vec3(grey), c, 1.0 + 0.20 * skin), vec3(0.0)) * (1.0 - 0.14 * skin);
		}
		vec3 lit = c * (0.25 + 0.85 * tone);
		if (k == 10.0) {
			lit = c * 2.4;
			tone = 1.0;
		}
		float there = clamp(being.x, 0.0, 1.0);
		if (solid < 0.5) {
			// Stars shine through where little light falls.
			vec2 spot = FRAGCOORD.xy / 13.0;
			vec2 id = floor(spot);
			vec2 way = fract(spot) - 0.2 - 0.6 * vec2(hash(id), hash(id + 7.7));
			float star = smoothstep(0.012, 0.0, dot(way, way)) * step(0.66, hash(id + 3.1)) * (0.45 + 0.55 * sin(TIME * (1.5 + 3.0 * hash(id + 1.9)) + 40.0 * hash(id)));
			lit = mix(lit + night * (1.0 - tone) * (1.0 - 0.6 * skin), lit, tone) + starlight * star * (1.0 - 0.8 * tone) * (0.9 - 0.6 * skin);
			lit += starlight * smoothstep(0.50, 0.92, rim) * mix(0.75, 0.34, skin);
			// What is just coming together or apart still glows.
			float loose = max(1.0 - smoothstep(0.80, 1.0, there), 0.6 * (1.0 - smoothstep(0.34, 0.46, at.y)));
			lit += starlight * smoothstep(0.16, 0.0, whole - speck) * 1.4 * loose;
		}
		ALBEDO = lit;
		// Faces are easy to make out, further down there is less and less of them.
		float near = smoothstep(0.35, 1.0, at.y);
		ALPHA = solid > 0.5 ? 1.0 : clamp(mix(0.52, 0.78, near) + 0.16 * tone + 0.32 * rim, 0.0, 0.97) * smoothstep(0.0, 0.25, there);
	}
}
