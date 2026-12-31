shader_type spatial;
#define SKIN
#include "res://gloom.gdshaderinc"
#include "res://drawn.gdshaderinc"
// The people from tools/model.cjs. Every point brings its colour along in sRGB,
// its alpha says what it is made of: 5 coat, 7 skin, 8 hair, 10 light and 19
// metal, of 20. Faces are painted: skin that has a place on the picture. The costumes
// from Vinsalt have pictures as well: 14 on cloth, 15 on cloth that ends where the
// picture is clear, 16 on cloth that lets the skin through.
uniform sampler2D pictures : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying flat float woven;
instance uniform vec4 coat : source_color = vec4(0.0); // Alpha 1 for a disguise, a half to dye grey cloth.
instance uniform vec4 skin : source_color = vec4(0.0);
instance uniform vec4 hair : source_color = vec4(0.0);
instance uniform vec4 signal : source_color = vec4(0.38, 0.96, 0.93, 1.0);
// Light of its own from the upper left, as in a portrait. Clothes keep their
// colour below the lamps of the gala.
instance uniform float key = 0.0;
const float GREY = 0.3185;
varying float lamp;

void vertex() {
	float kind = round(COLOR.a * 20.0);
	chrome = step(18.5, kind);
	tender = kind == 7.0 || kind == 16.0 ? 1.0 : 0.0;
	lamp = kind == 10.0 ? 1.0 : 0.0;
	vec3 c = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
	if (kind == 5.0 && coat.a > 0.25) {
		c = coat.a > 0.75 ? coat.rgb : c * coat.rgb / GREY;
	} else if ((kind == 7.0 || kind == 16.0) && skin.a > 0.25) {
		c *= skin.rgb / GREY;
	} else if (kind == 8.0 && hair.a > 0.25) {
		c *= hair.rgb / GREY;
	}
	COLOR.rgb = mix(c, signal.rgb, lamp);
	woven = kind > 13.5 && kind < 16.5 ? kind : (kind == 7.0 && UV.x + UV.y > 0.0 ? 7.0 : 0.0);
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	open = light_at(at).x;
	swept = beam_count > 0 ? sweep(at, normalize(mat3(MODEL_MATRIX) * NORMAL)) : vec3(0.0);
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (woven == 7.0) {
		c = painted_face(pictures, UV, c);
	} else if (woven > 0.0) {
		vec4 picture = texture(pictures, UV);
		if (woven == 15.0 && picture.a < 0.5) {
			discard;
		}
		c = woven == 15.0 ? picture.rgb : mix(c, picture.rgb, picture.a);
	}
	vec3 glow = finish(c, NORMAL, VIEW, INV_VIEW_MATRIX);
	ALBEDO = c;
	float front = dot(NORMAL, normalize(vec3(-0.45, 0.60, 0.66)));
	float drawn = 0.45 * smoothstep(0.10, 0.18, front) + 0.55 * smoothstep(0.62, 0.70, front);
	glow += c * key * open * (0.30 + mix(drawn, smoothstep(-0.30, 0.85, front), tender));
	EMISSION = mix(glow, c * 2.6, lamp);
	AO = mix(0.55, 1.0, open);
	ROUGHNESS = woven == 7.0 ? FACE : 0.96;
	SPECULAR = 0.35;
}
