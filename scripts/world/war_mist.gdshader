shader_type canvas_item;
// The black mist of the war map. TEXTURE = the clouds (alpha = height), clear = what has been explored.
uniform sampler2D clear : filter_linear, repeat_disable;
uniform sampler2D clouds : filter_nearest, repeat_enable;

void fragment() {
	vec2 cell = (floor(UV * vec2(344.0, 192.0)) + 0.5) / vec2(344.0, 192.0);
	vec2 drift = floor(vec2(TIME * 1.6, TIME * 0.5)) / vec2(344.0, 192.0);
	vec4 a = texture(clouds, cell + drift);
	vec4 b = texture(clouds, cell * vec2(1.0, 1.0) - drift * 0.7 + 0.37);
	float thick = (1.0 - texture(clear, cell).r) * 1.75 - 0.38 + (a.a * 0.55 + b.a * 0.45 - 0.45) * 1.9 * (1.0 - abs(texture(clear, cell).r * 2.0 - 1.0) * 0.75);
	COLOR = vec4(a.rgb, clamp(floor(thick * 5.0 + 0.5) / 5.0, 0.0, 0.97));
}
