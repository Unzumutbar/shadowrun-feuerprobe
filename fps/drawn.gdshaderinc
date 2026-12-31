// People and what they carry: two hard tones as in the portraits, coloured
// light along the edges and chrome that looks drawn.
uniform vec3 warm : source_color = vec3(1.0, 0.18, 0.55);
uniform vec3 cold : source_color = vec3(0.12, 0.90, 0.84);
uniform float edge = 0.30;
varying float chrome;
varying float open;
varying vec3 swept; // Of the red light after an alarm.
#ifdef SKIN
varying float tender; // 1 for skin.
const float FACE = 1.0; // Roughness of a painted face. Nothing else has it, see ink.gdshader.

// A face from the sheet over the colour of the skin. From afar its thin lines would
// fade away, so whatever is darker or lighter than its surroundings gets more so there.
vec3 painted_face(sampler2D sheet, vec2 place, vec3 bare) {
	vec4 fine = texture(sheet, place, -0.7);
	vec4 broad = texture(sheet, place, 2.0);
	vec3 seen = mix(bare, fine.rgb, fine.a);
	float far = smoothstep(0.4, 2.0, textureQueryLod(sheet, place).x);
	const vec3 LIGHT_OF = vec3(0.25, 0.60, 0.15);
	float here = dot(seen, LIGHT_OF), around = dot(mix(bare, broad.rgb, broad.a), LIGHT_OF);
	return seen * max(1.0 + (here - around) / max(here, 0.02) * far, 0.15);
}
#endif

// Changes the colour of metal and returns the light of its own.
vec3 finish(inout vec3 c, vec3 normal, vec3 view, mat4 back) {
	vec3 glow = mix(warm, cold, smoothstep(-0.25, 0.25, normal.x));
	float rim = 1.0 - clamp(dot(normal, view), 0.0, 1.0);
	glow *= smoothstep(0.55, 0.95, rim) * edge * (0.25 + c);
	if (chrome > 0.5) {
		// Dark and light bands follow the direction of the mirror image.
		vec3 r = (back * vec4(reflect(-view, normal), 0.0)).xyz;
		float band = smoothstep(-0.05, 0.02, sin(r.y * 7.0 + r.x * 2.5)) * 0.55
			+ smoothstep(0.72, 0.80, sin(r.y * 5.0 - r.x * 3.0 + 1.0)) * 0.9;
		c *= 0.10 + band * 0.85;
		glow += mix(warm, cold, smoothstep(-0.5, 0.5, r.x)) * smoothstep(0.80, 0.88, sin(r.y * 6.0 + 2.4)) * 0.20;
	}
	return glow * mix(0.35, 1.0, open) + (c * 1.4 + 0.06) * swept;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	// Surfaces that a lamp only grazes stay dark, their shadows would be ragged.
	float tone = smoothstep(0.11, 0.16, facing) * 0.30 + smoothstep(0.42, 0.49, facing) * 0.70;
#ifdef SKIN
	// Skin turns into the shade slowly, that keeps cheeks round.
	tone = mix(tone, smoothstep(0.05, 0.85, facing), tender);
#endif
	float glint = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), mix(24.0, 60.0, chrome));
	float shine = smoothstep(0.35, 0.50, glint) * mix(0.05, 0.60, chrome) * step(0.0, facing);
	// Whoever stands right below a lamp keeps the colour of the clothes.
	vec3 beam = ATTENUATION * LIGHT_COLOR * mix(0.05, 1.0, open) / PI;
	beam /= 1.0 + 0.45 * max(beam.r, max(beam.g, beam.b));
	DIFFUSE_LIGHT += tone * beam;
	SPECULAR_LIGHT += shine * beam;
}
