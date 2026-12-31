shader_type spatial;
#define SKIN
#include "res://gloom.gdshaderinc"
#include "res://drawn.gdshaderinc"
// The guests of the gala. A whole kind of them is one mesh, so there are no
// skeletons: every point knows its two joints and is moved right here.
uniform vec3 rest[20]; // Joints of this kind, in the order of tools/people/joints.cjs.
uniform vec3 coats[10] : source_color;
uniform vec3 skins[6] : source_color;
uniform vec3 hairs[6] : source_color;
uniform float clock = 0.0;
uniform float tempo = 7.9; // Turns of the legs while running.
uniform float stride = 0.40; // Metres from the hip to the farthest foot.
// Painted faces, two for every kind. The second one lies this far beside the first.
uniform sampler2D pictures : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
const float TWIN = 252.0 / 2048.0;
varying flat float painted;
const float GREY = 0.3185;

mat3 nod(float a) {
	float c = cos(a), s = sin(a);
	return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c));
}

mat3 spin(float a) {
	float c = cos(a), s = sin(a);
	return mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c));
}

// Goes on from one joint to the next, which turns by r.
void link(inout mat3 b, inout vec3 o, vec3 at, mat3 r) {
	o += b * (at - r * at);
	b = b * r;
}

void joint(int j, float who, float duck, float run, out mat3 b, out vec3 o) {
	float seed = who * 3.47;
	float still = (1.0 - duck) * (1.0 - run);
	float cycle = clock * tempo + seed;
	b = mat3(1.0);
	o = vec3(0.0);
	float drop = 0.40 * duck + run * (0.055 + 0.03 * cos(2.0 * cycle)) + 0.006 * still * (0.5 + 0.5 * sin(clock * 0.6 + seed));
	if (j >= 12 && j < 18) {
		// Hip and foot are given, the knee follows. Soles on the floor move as fast as the floor.
		int first = j < 15 ? 12 : 15;
		float side = j < 15 ? 0.0 : 0.5;
		float u = fract(cycle / 6.2832 + side), swing = max(0.0, (u - 0.38) / 0.62);
		float ahead = run * stride * (swing > 0.0 ? 1.0 - 2.0 * smoothstep(0.0, 1.0, swing) : 2.0 * u / 0.38 - 1.0);
		float up = run * 0.5 * stride * sin(swing * PI);
		vec3 hip = rest[first], foot = rest[first + 2];
		vec2 way = vec2(foot.z - hip.z + ahead, foot.y - hip.y + drop + up);
		float reach = min(length(way), 0.818);
		float lean = atan(-way.x, -way.y), knee = acos(reach / 0.822);
		o = vec3(0.0, -drop, 0.0);
		link(b, o, hip, nod(lean + knee));
		if (j > first) {
			link(b, o, rest[first + 1], nod(-2.0 * knee));
		}
		if (j > first + 1) {
			link(b, o, foot, nod(knee - lean - run * 1.75 * stride * sin(swing * PI)));
		}
		return;
	}
	o = vec3(0.0, -drop, 0.0);
	if (j == 0) {
		return;
	}
	// Whose turn is it to speak? They lean into the circle.
	float group = floor(who / 5.0), member = who - group * 5.0;
	float beat = mod(clock + group * 1.7 - member * 3.4, 17.0);
	float speak = (smoothstep(0.0, 0.8, beat) - smoothstep(2.6, 3.4, beat)) * still;
	float sway = sin(clock * 0.9 + seed) * still;
	link(b, o, rest[1], spin(0.07 * sway + run * 0.12 * cos(cycle)) * nod(-0.62 * duck - 0.20 * run - 0.07 * speak + 0.012 * sin(clock * 1.5 + seed)));
	if (j == 1 || j == 18) {
		return;
	}
	if (j < 4) {
		link(b, o, rest[2], spin(0.31 * sin(clock * 1.31 + seed) * still) * nod(0.20 * run + 0.10 * duck + 0.05 * speak * sin(clock * 5.0)));
		return;
	}
	float hand = j < 8 ? 1.0 : -1.0;
	int root = j < 8 ? 4 : 8;
	bool glass = hand > 0.0 && mod(who, 3.0) > 0.5;
	float talk = 0.5 + 0.5 * sin(clock * 1.7 + seed + hand);
	float wave = (hand < 0.0 || !glass ? 1.0 : 0.15) * max(speak * (0.55 + 0.45 * sin(clock * 6.0 + seed)), 0.0);
	float lift = still * (glass ? 0.10 + 0.04 * talk : 0.03 + 0.45 * wave) + run * (0.10 - 0.62 * hand * cos(cycle)) + duck * 1.75;
	float bend = still * (glass ? 0.62 + 0.10 * talk : -0.50 + 1.15 * wave + 0.10 * talk) + run * 0.75 + duck * 1.25;
	float into = hand * (still * (glass ? 0.62 : 0.15 + 0.35 * wave) + 0.18 * run + 0.55 * duck);
	link(b, o, rest[root], nod(lift) * spin(into));
	if (j > root) {
		link(b, o, rest[root + 1], nod(bend));
	}
	if (j > root + 1) {
		// Whoever holds a glass holds it upright.
		link(b, o, rest[root + 2], glass ? nod(-0.55 * still) : mat3(1.0));
	}
}

void vertex() {
	float who = INSTANCE_CUSTOM.x, duck = INSTANCE_CUSTOM.y, run = INSTANCE_CUSTOM.z;
	float kind = round(COLOR.a * 20.0);
	chrome = step(18.5, kind);
	vec3 c = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
	int number = int(round(who));
	tender = kind == 7.0 ? 1.0 : 0.0;
	painted = kind == 7.0 && UV.x + UV.y > 0.0 ? 1.0 : 0.0;
	UV.x += TWIN * painted * step(0.5, fract(who * 0.618));
	if (kind == 5.0) {
		c *= coats[(number * 7) % 10] / GREY;
	} else if (kind == 7.0) {
		c *= skins[(number * 3 + number / 5) % 6] / GREY;
	} else if (kind == 8.0) {
		c *= hairs[(number * 5) % 6] / GREY;
	}
	COLOR.rgb = c;
	// Not everybody has a glass, and nobody runs with one.
	if (kind == 12.0 && (number % 3 == 0 || duck + run > 0.2)) {
		VERTEX = rest[6];
	}
	int code = int(round(UV2.x));
	mat3 a, b;
	vec3 p, q;
	joint(code % 32, who, duck, run, a, p);
	joint(code / 32, who, duck, run, b, q);
	VERTEX = mix(b * VERTEX + q, a * VERTEX + p, UV2.y);
	NORMAL = normalize(mix(b * NORMAL, a * NORMAL, UV2.y));
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	open = light_at(at).x;
	swept = beam_count > 0 ? sweep(at, normalize(mat3(MODEL_MATRIX) * NORMAL)) : vec3(0.0);
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (painted > 0.5) {
		c = painted_face(pictures, UV, c);
	}
	EMISSION = finish(c, NORMAL, VIEW, INV_VIEW_MATRIX);
	ALBEDO = c;
	AO = mix(0.55, 1.0, open);
	ROUGHNESS = painted > 0.5 ? FACE : 0.96;
	SPECULAR = 0.35;
}
