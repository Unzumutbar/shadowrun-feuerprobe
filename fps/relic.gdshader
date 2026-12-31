shader_type spatial;
// A weapon in front of the own eyes. Painted like the furniture, see
// thing.gdshader, but with the field of view of the hands and in front of every
// wall.
uniform sampler2D pictures : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float field = 60.0;
const float CLOTH = 1.0, WOOD = 3.0, METAL = 4.0, CHROME = 5.0, GLOSS = 6.0, LAMP = 7.0, PICTURE = 10.0, GOLD = 15.0;
varying flat float kind;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f *= f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	kind = round(COLOR.a * 20.0);
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
	float flip = sign(PROJECTION_MATRIX[1][1]);
	float aspect = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0];
	float f = flip / tan(field * PI / 360.0);
	PROJECTION_MATRIX[0][0] = f / aspect;
	PROJECTION_MATRIX[1][1] = f;
	Z_CLIP_SCALE = 0.25;
}

void fragment() {
	vec3 c = COLOR.rgb;
	vec3 own = vec3(0.0);
	float rough = 0.55;
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// Dark and light bands wander over the metal while the hand moves.
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float band = smoothstep(-0.12, 0.10, sin(r.y * 5.2 + r.x * 1.9)) * 0.6 + smoothstep(0.62, 0.84, sin(r.y * 4.1 - r.x * 2.4 + 1.0)) * 0.8;
	if (kind == METAL || kind == GOLD || kind == CHROME) {
		c *= mix(1.0, 0.2 + band, kind == GOLD ? 0.6 : 0.42);
		own = c * band * (kind == METAL ? 0.06 : 0.14);
		rough = 0.34;
	} else if (kind == GLOSS) {
		c *= 0.55 + 0.6 * band;
		own = c * (0.06 + 0.22 * smoothstep(0.70, 0.95, r.y));
		rough = 0.2;
	} else if (kind == WOOD) {
		vec2 p = UV * vec2(1.6, 22.0);
		float grain = noise(p + noise(UV * vec2(1.1, 4.0)) * 3.0) * 0.6 + noise(p * vec2(2.3, 2.9)) * 0.4;
		c *= 0.66 + 0.62 * grain;
		rough = 0.42;
	} else if (kind == CLOTH) {
		own = c * rim * rim * 0.2;
		rough = 0.86;
	} else if (kind == PICTURE) {
		vec4 seen = texture(pictures, UV);
		c = mix(c * 0.96, seen.rgb, seen.a);
		own = c * 0.08;
	} else if (kind == LAMP) {
		own = c * 1.7;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	EMISSION = own;
}
