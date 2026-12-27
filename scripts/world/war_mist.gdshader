shader_type canvas_item;
// The mist of the war map: black where nobody has been, and pale wisps that drift over it, thickest at the
// edge of what we know. clouds: red = long veils, green = small curls. clear = what has been explored.
uniform sampler2D clear : filter_linear, repeat_disable;
uniform sampler2D clouds : filter_nearest, repeat_enable;
uniform vec3 black = vec3(0.010, 0.010, 0.014);
uniform vec3 pale = vec3(0.34, 0.34, 0.38);

void fragment() {
	vec2 size = vec2(344.0, 192.0);
	vec2 cell = (floor(UV * size) + 0.5) / size;
	float veil = texture(clouds, cell + floor(vec2(TIME * 2.6, 0.0)) / size).r;
	float curl = texture(clouds, cell - floor(vec2(TIME * 1.7, TIME * 0.4)) / size + 0.37).g;
	float known = texture(clear, cell).r;
	float edge = 1.0 - abs(known * 2.0 - 1.0);            // 1 along the border, 0 far from it
	float thick = (1.0 - known) * 1.75 - 0.38 + (veil * 0.5 + curl * 0.5 - 0.5) * 1.6 * edge;
	float wisp = veil * 0.55 + curl * 0.45;
	wisp = smoothstep(0.36, 0.95, wisp) * (0.60 + 0.45 * edge);
	wisp = floor(wisp * 20.0 + 0.5) / 20.0;
	COLOR = vec4(mix(black, pale, wisp), clamp(floor(thick * 6.0 + 0.5) / 6.0, 0.0, 1.0));
}
