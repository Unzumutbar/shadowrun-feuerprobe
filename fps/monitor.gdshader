shader_type spatial;
render_mode unshaded, shadows_disabled;

// A screen of the building security: the picture of a camera in cool colours,
// with lines and a dark edge. Without a signal it shows a faint pattern.
uniform sampler2D seen : filter_linear, repeat_disable;
uniform float on = 0.0;
uniform float lit = 0.0;
uniform vec3 frame : source_color = vec3(0.33,0.97,0.92);

void fragment() {
	vec2 at = UV;
	vec3 shot = pow(texture(seen,at).rgb,vec3(2.2));
	float grey = dot(shot,vec3(0.3,0.59,0.11));
	shot = mix(vec3(grey),shot,0.55)*vec3(0.86,1.05,1.12)*1.5;
	float line = 0.86+0.14*sin(at.y*540.0);
	float edge = smoothstep(0.0,0.10,min(min(at.x,1.0-at.x),min(at.y,1.0-at.y)*0.6));
	vec3 idle = vec3(0.010,0.022,0.034)+0.012*step(0.5,fract(at.y*14.0+at.x*3.0));
	vec3 colour = mix(idle,shot*line*mix(0.55,1.0,edge),on);
	vec2 rim = min(at,1.0-at)*vec2(1.78,1.0);
	float border = 1.0-smoothstep(0.012,0.02,min(rim.x,rim.y));
	ALBEDO = mix(colour,frame,border*(0.10+0.75*lit));
}
