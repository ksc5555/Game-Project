shader_type canvas_item;
// Whole-screen colour grade for the dark fantasy look: less saturation, a touch
// more contrast, slightly darker and colder. Values come from Cfg.GRADE_*.
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float saturation = 0.7;
uniform float contrast = 1.05;
uniform float brightness = 0.95;
uniform vec4 tint : source_color = vec4(0.97, 0.97, 1.0, 1.0);

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	c *= brightness * tint.rgb;
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
