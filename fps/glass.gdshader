shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
#include "res://gloom.gdshaderinc"
#include "res://calm.gdshaderinc"
// Everything that can be looked through: clear glass, holograms, beams of
// light, paint and stickers. The alpha of a point says what it is.
uniform sampler2D pictures : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
const float LAMP = 7.0, PICTURE = 10.0, SCREEN = 11.0, HOLO = 19.0;
varying flat float kind;
varying flat float broken; // The device below has been shot to pieces.
varying vec3 world;

void vertex() {
	kind = round(COLOR.a * 20.0);
	broken = step(1.5, INSTANCE_CUSTOM.a);
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	open = light_at(world).x;
	if (kind == HOLO) {
		// Fine lines run through the picture, now and then it jumps.
		float jump = step(0.985, hash(vec2(floor(TIME * 9.0), floor(world.x * 0.7)))) * (hash(vec2(floor(world.y * 60.0), floor(TIME * 24.0))) - 0.5);
		vec4 seen = texture(pictures, UV + vec2(jump * 0.004, 0.0));
		float scan = 0.74 + 0.26 * sin(world.y * 260.0 - TIME * 5.0);
		scan = mix(0.86, scan, smoothstep(0.010, 0.003, fwidth(world.y)));
		ALBEDO = vec3(0.0);
		EMISSION = seen.rgb * COLOR.rgb * scan * (1.55 + 0.12 * sin(TIME * 13.0 + world.x));
		ALPHA = clamp(seen.a * 0.88, 0.0, 0.92);
		ROUGHNESS = 1.0;
	} else if (kind == LAMP) {
		// A beam grows faint on its way.
		ALBEDO = vec3(0.0);
		EMISSION = COLOR.rgb * 1.1;
		ALPHA = 0.20 * (1.0 - UV.y) * (1.0 - UV.y) + 0.02;
		ROUGHNESS = 1.0;
	} else if (kind == PICTURE || kind == SCREEN) {
		vec4 seen = texture(pictures, UV);
		ALBEDO = kind == SCREEN ? vec3(0.0) : seen.rgb * COLOR.rgb;
		EMISSION = seen.rgb * COLOR.rgb * (kind == SCREEN ? 1.9 : 0.06 * open);
		ALPHA = seen.a;
		ROUGHNESS = 0.7;
	} else {
		float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		// Two slanted streaks, as every drawn pane has them.
		float way = world.x + world.z + world.y * 0.8;
		float streak = smoothstep(0.42, 0.46, abs(fract(way * 0.55) - 0.5)) * 0.10 + smoothstep(0.48, 0.49, abs(fract(way * 0.55 + 0.14) - 0.5)) * 0.12;
		ALBEDO = COLOR.rgb * 0.5;
		EMISSION = COLOR.rgb * (streak + rim * rim * 0.35) * mix(0.12, 1.0, open);
		ALPHA = clamp(0.07 + streak + rim * rim * 0.42, 0.0, 0.8);
		ROUGHNESS = 0.05;
	}
	if (broken > 0.5 && kind != PICTURE && kind != 0.0) {
		// Its hologram only comes back for a moment, in strips.
		float beat = floor(TIME * 12.0);
		ALPHA *= step(0.93, hash(vec2(beat, 7.0))) * step(0.5, hash(vec2(floor(world.y * 40.0), beat))) * 0.7;
	}
}
