shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// The rest of the city as only somebody in the air can see it: blocks, streets
// full of lights and, further out, nothing but haze. It fades in with height, so
// no window has to know about it.
uniform vec3 roofs : source_color = vec3(0.075, 0.07, 0.24);
uniform vec3 haze : source_color = vec3(0.33, 0.11, 0.40);
uniform float share = 0.0;
varying vec3 world;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world.xz;
	float away = length(at - vec2(15.75, -2.5));
	// Blocks of different size, turned a little from district to district.
	vec2 district = floor(at / 420.0);
	float turn = (hash(district) - 0.5) * 0.5;
	vec2 p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * at;
	vec2 size = vec2(46.0, 62.0) + 26.0 * vec2(hash(district + 3.1), hash(district + 7.7));
	vec2 cell = floor(p / size);
	vec2 inside = fract(p / size);
	vec2 edge = min(inside, 1.0 - inside) * size;
	float wide = fwidth(p.x) + fwidth(p.y);
	float block = smoothstep(2.2, 3.0 + wide, min(edge.x, edge.y));
	float high = hash(cell + 11.0);
	vec3 colour = roofs * (0.55 + 0.9 * high);
	// Smaller houses within a block.
	vec2 house = floor(inside * vec2(3.0, 4.0));
	colour *= 0.8 + 0.4 * hash(cell * 7.0 + house);
	// Windows and signs as sparks.
	vec2 spark = floor(p / 3.6);
	float lamp = step(0.95, hash(spark)) * (1.0 - smoothstep(2.0, 6.0, wide));
	vec3 tint = mix(vec3(0.10, 0.75, 0.85), vec3(1.0, 0.45, 0.18), step(0.55, hash(spark + 5.0)));
	colour += tint * lamp * 0.55;
	// Headlights along the streets, brighter on the wide ones.
	float street = 1.0 - block;
	float flow = 0.5 + 0.5 * sin((edge.x < edge.y ? p.y : p.x) * 0.16 + TIME * 1.2 * (hash(cell) > 0.5 ? 1.0 : -1.0));
	vec3 glow = mix(vec3(0.95, 0.42, 0.16), vec3(0.35, 0.25, 0.95), step(0.62, hash(vec2(edge.x < edge.y ? cell.x : cell.y, 2.0))));
	colour = mix(colour, glow * (0.05 + 0.17 * flow), street * 0.85);
	colour = mix(colour, haze, smoothstep(280.0, 1500.0, away));
	ALBEDO = colour;
	ALPHA = share * (1.0 - smoothstep(1500.0, 2200.0, away));
}
