shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// The sky above Vinsalt: dusk along the roofs, two kinds of stars, the band of
// the Milky Way and Madamal, the moon. It moves along with the camera.
uniform float far = 150.0;
uniform vec3 moon = vec3(0.45, 0.75, 0.5); // Where it stands.
varying vec3 way;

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
	way = VERTEX;
	VERTEX = VERTEX * far + CAMERA_POSITION_WORLD;
}

// Points of light in the squares of a net, small ones twinkle.
vec3 stars(vec2 p, float pixel, float dense, float size, float seed) {
	vec2 cell = floor(p * dense);
	vec2 at = fract(p * dense) - 0.5;
	float luck = hash(cell + seed);
	vec2 off = (vec2(hash(cell.yx + seed + 3.0), hash(cell + seed + 11.0)) - 0.5) * 0.7;
	float d = length(at - off) / dense;
	float mag = pow(fract(luck * 37.0), 3.0);
	float wide = max(size * (0.45 + mag), pixel * 0.7);
	float glint = smoothstep(wide, wide * 0.3, d) * step(0.62, luck) * (0.35 + 0.65 * mag);
	// The brightest have four rays, as if somebody had drawn them.
	vec2 arm = abs(at - off) / dense;
	float ray = max(smoothstep(wide * 0.35, 0.0, arm.x) * smoothstep(wide * 4.5, 0.0, arm.y), smoothstep(wide * 0.35, 0.0, arm.y) * smoothstep(wide * 4.5, 0.0, arm.x));
	glint += ray * step(0.93, mag) * step(0.62, luck) * 0.7;
	glint *= 0.72 + 0.28 * sin(TIME * (1.0 + 3.0 * fract(luck * 91.0)) + luck * 40.0);
	return glint * mix(vec3(0.72, 0.82, 1.0), vec3(1.0, 0.86, 0.66), fract(luck * 53.0));
}

void fragment() {
	vec3 v = normalize(way);
	float pixel = length(fwidth(v)) * 0.7;
	float high = v.y;
	vec3 c = mix(vec3(0.066, 0.036, 0.110), vec3(0.018, 0.026, 0.092), smoothstep(0.02, 0.30, high));
	c = mix(c, vec3(0.003, 0.006, 0.030), smoothstep(0.22, 0.85, high));
	// A last bit of the evening in the north-east.
	float glow = exp(-abs(high - 0.02) * 9.0) * pow(max(dot(normalize(vec3(v.x, 0.0, v.z)), normalize(vec3(0.55, 0.0, -0.83))), 0.0), 3.0);
	c += vec3(0.150, 0.055, 0.110) * glow;
	// A few flat bands of thin cloud.
	float cloud = noise(vec2(v.x * 3.4 + v.z * 2.3 + TIME * 0.003, high * 22.0 + v.z * 3.1)) * 0.6 + noise(vec2(v.z * 7.6 - v.x * 5.2, high * 46.0 + v.x * 4.3)) * 0.4;
	c += vec3(0.050, 0.035, 0.080) * floor(cloud * 5.0) / 5.0 * smoothstep(0.42, 0.10, high) * smoothstep(-0.05, 0.05, high);
	// Six faces of a cube carry the net of the stars.
	vec3 a = abs(v);
	vec2 p = a.y >= a.x && a.y >= a.z ? v.xz / a.y : (a.x > a.z ? v.zy / a.x + 7.0 : v.xy / a.z + 13.0);
	float band = v.x * 0.62 + v.y * 0.35 + v.z * 0.70 - 0.12;
	// The haze must not know the edges of that cube.
	vec2 drift = v.xz * 1.5 + v.y * vec2(0.6, -0.4);
	float milk = exp(-band * band * 16.0) * (0.45 + 0.55 * noise(drift * 5.0)) * smoothstep(0.35, 0.65, noise(drift * 2.3 + 4.0) + 0.25);
	c += vec3(0.045, 0.052, 0.110) * milk * smoothstep(0.05, 0.35, high);
	float clear = smoothstep(0.0, 0.22, high) * (1.0 - 0.6 * smoothstep(0.42, 0.10, high) * cloud);
	c += (stars(p, pixel, 26.0, 0.0026, 1.0) * 1.5 + stars(p, pixel, 60.0, 0.0012, 5.0) * (0.6 + milk * 1.6)) * clear;
	// Madamal, full.
	vec3 m = normalize(moon);
	float d = length(v - m);
	float disc = smoothstep(0.047, 0.045, d);
	vec2 spot = (v - m).xy * 60.0;
	vec3 face = vec3(1.05, 1.02, 0.90) * (0.72 + 0.28 * step(0.45, noise(spot * 1.3 + 3.0))) ;
	c = mix(c, face, disc);
	c += vec3(0.11, 0.125, 0.21) * exp(-d * 7.0) * (1.0 - disc);
	ALBEDO = c;
}
