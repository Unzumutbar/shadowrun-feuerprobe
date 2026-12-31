shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_test_disabled, shadows_disabled;
// Drawn over the finished rooms, before glass, signs and sparks: ink along
// the edges, strokes in the shade, the colours of the storey and the sky.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D normals : hint_normal_roughness_texture, repeat_disable, filter_nearest;
uniform float line = 1.0;
uniform float hatch = 1.0;
uniform float haze = 0.0; // Density of the fog, it hides the drawing as well.
uniform vec3 shade : source_color = vec3(0.05, 0.03, 0.12); // Lifts the darks.
uniform vec3 wash : source_color = vec3(1.0); // Tints everything.
uniform vec3 city : source_color = vec3(0.62, 0.16, 0.44); // Glow above the roofs.
uniform float daze = 0.0; // Everything twice, for tired eyes.

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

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

vec3 facing(vec2 uv) {
	return normalize(texture(normals, uv).rgb * 2.0 - 1.0);
}

// Strokes across the direction u, with ends and gaps along v. Their number
// per metre follows the size of a pixel, so they never get denser on screen.
float strokes(float u, float v, float pixel, float weight) {
	float level = log2(1.0 / (pixel * 9.0));
	float finer = fract(level);
	float result = 0.0;
	for (int i = 0; i < 2; i++) {
		float dense = exp2(floor(level) + float(i));
		float p = u * dense;
		float id = floor(p);
		float along = fract(v * dense * 0.07 + hash(vec2(id, float(i) * 17.0)) * 9.0);
		float width = weight * 0.42 * smoothstep(0.0, 0.18, along) * smoothstep(1.0, 0.72, along);
		float edge = max(pixel * dense * 0.75, 0.02);
		float core = 1.0 - smoothstep(width * 0.5 - edge * 0.5, width * 0.5 + edge, abs(p - id - 0.5));
		result = max(result, core * smoothstep(0.0, 0.10, width) * (i == 0 ? 1.0 : finer));
	}
	return result;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 colour = texture(screen, uv).rgb;
	if (daze > 0.0) {
		vec2 off = vec2(sin(TIME * 1.7), 0.5 * cos(TIME * 1.3)) * 0.014 * daze;
		colour = mix(colour, (texture(screen, uv + off).rgb + texture(screen, uv - off * 0.7).rgb) * 0.5, 0.62 * daze);
	}
	float bright = dot(colour, vec3(0.25, 0.60, 0.15));
	float d = texture(depth, uv).r;
	float zoom = max(1.0, VIEWPORT_SIZE.y / 900.0);
	vec2 px = 1.5 * zoom / VIEWPORT_SIZE;
	float left = texture(depth, uv - vec2(px.x, 0.0)).r;
	float right = texture(depth, uv + vec2(px.x, 0.0)).r;
	float top = texture(depth, uv - vec2(0.0, px.y)).r;
	float below = texture(depth, uv + vec2(0.0, px.y)).r;
	// Raw depth is linear on every plane, so its second difference only
	// answers at real edges. The line runs outside of whatever is nearer, thin
	// bars and lamps keep their colour.
	float closest = max(d, max(max(left, right), max(top, below)));
	float jump = max(left + right - 2.0 * d, top + below - 2.0 * d) / max(d, 0.25 * closest);
	float ink = smoothstep(0.012, 0.05, jump);
	vec2 front = (INV_PROJECTION_MATRIX * vec4(0.0, 0.0, closest, 1.0)).zw;
	float reach = -front.x / front.y;
	vec4 v = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, d, 1.0);
	vec3 view = v.xyz / v.w;
	vec3 toned;
	if (d <= 0.0) {
		// Low clouds over the city in a few flat tones.
		vec3 way = normalize((INV_VIEW_MATRIX * vec4(view, 0.0)).xyz);
		float high = max(way.y, 0.0);
		vec2 drift = way.xz / (high + 0.16) * 0.55 + TIME * 0.006;
		float cloud = noise(drift * vec2(1.0, 1.7)) * 0.6 + noise(drift * 3.1) * 0.4;
		cloud = floor(cloud * 5.0 + 0.5) / 5.0;
		float low = exp(-high * 4.5);
		toned = colour * (0.55 + 0.75 * cloud * (1.0 - high * 0.5)) + city * low * (0.10 + 0.34 * cloud);
	} else {
		float away = -view.z;
		vec4 surface = texture(normals, uv);
		// Faces are painted, see soft.gdshader. No line runs around a nose, only
		// where a chin, a hand or a horn is well in front of the skin.
		float face = step(0.985, surface.a);
		ink *= mix(1.0, smoothstep(0.022, 0.045, away - reach), face);
		vec3 n = normalize(surface.rgb * 2.0 - 1.0);
		float bend = max(1.0 - dot(facing(uv - vec2(px.x, 0.0) * 0.8), facing(uv + vec2(px.x, 0.0) * 0.8)),
			1.0 - dot(facing(uv - vec2(0.0, px.y) * 0.8), facing(uv + vec2(0.0, px.y) * 0.8)));
		ink = max(ink, smoothstep(0.25, 0.70, bend) * 0.75 * smoothstep(40.0, 12.0, away) * (1.0 - face));
		// Strokes lie on the surfaces and mark the way from light to shade. What
		// lies in the dark stays plain, so do people and the own hands.
		vec3 world = (INV_VIEW_MATRIX * vec4(view, 1.0)).xyz;
		vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
		vec3 an = abs(wn);
		vec2 plane = an.y > an.x && an.y > an.z ? world.xz : (an.x > an.z ? world.zy : world.xy);
		float a = plane.x + plane.y;
		float b = plane.x - plane.y;
		float near = away * 0.0011;
		float wa = clamp(length(vec2(dFdx(a), dFdy(a))), near * 0.4, near * 24.0) * zoom;
		float weight = smoothstep(0.024, 0.008, bright) * smoothstep(0.0015, 0.0060, bright);
		weight *= wn.y > 0.7 ? 0.38 : (wn.y < -0.7 ? 0.0 : mix(0.45, 0.85, smoothstep(0.5, 3.0, away)));
		float drawn = weight > 0.0 ? strokes(a, b, wa, weight) : 0.0;
		drawn *= hatch * smoothstep(26.0, 7.0, away) * smoothstep(0.25, 0.42, away) * step(surface.a, 0.9) * exp(-away * haze);
		toned = colour * wash + shade * pow(1.0 - clamp(bright * 2.2, 0.0, 1.0), 3.0);
		toned = mix(toned, toned * 0.55, drawn);
	}
	// Neon outshines the ink.
	ink *= line * smoothstep(62.0, 16.0, reach) * smoothstep(1.6, 0.7, bright) * exp(-reach * haze);
	ALBEDO = mix(toned, vec3(0.006, 0.005, 0.016), ink);
}
