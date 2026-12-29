// What rooms and furniture have in common: grain and the soft light.
varying float open; // 1 in the light, 0 in the dark.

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

// Soft light that stays calm right beside a lamp instead of burning out.
void light() {
	float facing = dot(NORMAL, LIGHT) * ATTENUATION * mix(0.05, 1.0, open);
	if (facing > 0.0) {
		vec3 beam = LIGHT_COLOR * facing / PI;
		DIFFUSE_LIGHT += beam / (1.0 + 0.45 * max(beam.r, max(beam.g, beam.b)));
		if (ROUGHNESS < 0.8) {
			vec3 middle = normalize(LIGHT + VIEW);
			float square = ROUGHNESS * ROUGHNESS;
			float sharp = 2.0 / max(square * square, 0.0004) - 2.0;
			float away = 1.0 - max(dot(VIEW, middle), 0.0);
			float mirror = 0.04 + 0.96 * away * away * away * away * away;
			SPECULAR_LIGHT += beam * min(pow(max(dot(NORMAL, middle), 0.0), sharp) * (sharp + 8.0) * 0.04 * mirror, 6.0);
		}
	}
}
