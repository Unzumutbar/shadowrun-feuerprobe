shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://gloom.gdshaderinc"
// Mirror glass. The living picture was seen through the pane by an eye behind
// the wall. The calm one was taken once from its middle, without people. It is
// laid over the walls of the room, so that it moves along with the viewer.
uniform sampler2D seen : repeat_disable, filter_linear, hint_default_black;
uniform sampler2D calm : repeat_disable, filter_linear, hint_default_black;
uniform float live = 0.0;
uniform float ready = 0.0; // Is there a calm picture already?
uniform vec3 low; // Corners of the room.
uniform vec3 high;
uniform vec3 spot; // Where the calm picture was taken,
uniform vec3 ahead; // which way it looks
uniform vec3 right;
uniform vec2 wide; // and how much it holds at a distance of one.
uniform vec2 size;
uniform float cut = 0.0; // Slanted corners. Below zero the mirror is an oval.
uniform vec4 fog; // Its colour and, last, how dense it is per metre.
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = (UV - 0.5) * size;
	vec2 rim = size * 0.5 - abs(at);
	float edge = cut < 0.0 ? (0.5 - length(UV - 0.5)) * min(size.x, size.y) : min(rim.x, rim.y);
	if (edge < 0.0 || abs(at.x) + abs(at.y) > (size.x + size.y) * 0.5 - max(cut, 0.0)) {
		discard;
	}
	float open = light_at(world + ahead * 0.4).x;
	float gap = distance(world, CAMERA_POSITION_WORLD);
	vec3 mist = pow(fog.rgb, vec3(2.2));
	vec3 c = vec3(0.0);
	if (live < 1.0) {
		vec3 way = reflect(normalize(world - CAMERA_POSITION_WORLD), ahead);
		vec3 t = max((low - world) / way, (high - world) / way);
		float deep = min(t.x, min(t.y, t.z));
		vec3 hit = world + way * deep - spot;
		float far = max(dot(hit, ahead), 0.05);
		vec2 place = vec2(dot(hit, right), -dot(hit, cross(right, ahead))) / far / wide * 0.5 + 0.5;
		vec3 room = texture(calm, place).rgb * mix(0.16, 1.0, open);
		c = mix(vec3(0.035, 0.05, 0.10) * mix(0.3, 1.0, open), room, ready);
		c = mix(mist, c, exp(-fog.a * (gap + deep)));
	}
	if (live > 0.0) {
		c = mix(c, texture(seen, vec2(1.0 - UV.x, UV.y)).rgb, live);
	}
	c *= vec3(0.86, 0.93, 0.98);
	// Two slanted streaks and a bright rim, as every drawn pane has them.
	float slope = (at.x - at.y * 0.8) / (size.x + size.y * 0.8) + 0.5;
	float streak = smoothstep(0.050, 0.045, abs(slope - 0.30)) * 0.8 + smoothstep(0.016, 0.012, abs(slope - 0.39)) * 0.6;
	streak += smoothstep(0.022, 0.012, edge) * 1.4;
	ALBEDO = c + vec3(0.30, 0.62, 0.80) * streak * 0.075 * mix(0.15, 1.0, open) * exp(-fog.a * gap);
	ALPHA = 1.0;
}
