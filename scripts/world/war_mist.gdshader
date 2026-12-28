shader_type canvas_item;
// The mist of the war map: heaps of black smoke that roll slowly, lit from the upper left like everything else.
// Where we have been they part; along that border they stand higher, catch a little light, and throw a shadow on the map.
// clouds: heights, red = large heaps, green = small ones. clear = what has been explored.
uniform sampler2D clear : filter_linear, repeat_disable;
uniform sampler2D clouds : filter_nearest, repeat_enable;
const vec2 SIZE = vec2(344.0, 192.0);
const vec3 TONES[6] = { vec3(0.020, 0.018, 0.022), vec3(0.043, 0.038, 0.045), vec3(0.074, 0.065, 0.074), vec3(0.115, 0.101, 0.110), vec3(0.172, 0.150, 0.155), vec3(0.250, 0.218, 0.212) };

float heap(vec2 p) {
	float a = texture(clouds, (p + floor(vec2(TIME * 1.6, 0.0))) / SIZE).r;
	float b = texture(clouds, (p - floor(vec2(TIME * 1.1, TIME * 0.3))) / SIZE + 0.37).g;
	return a * 0.75 + b * 0.25;
}

float grain(vec2 p) {                 // a fine chequer between two tones, as in our paintings
	return mod(p.x + p.y, 2.0) * 0.5 - 0.25;
}

void fragment() {
	vec2 p = floor(UV * SIZE);
	float h = heap(p);
	float known = texture(clear, (p + 0.5) / SIZE).r;
	float body = (1.0 - known) * 2.0 - 1.4 + (h - 0.5) * 2.4 * (1.0 - abs(known * 2.0 - 1.0)) + (known < 0.02 ? 1.0 : 0.0);     // above 0 = smoke; the heaps break the border
	float lit = (h - heap(p + vec2(-3.0, -4.0))) * 5.0;                   // light from the upper left
	float rim = smoothstep(0.0, 0.45, known) * 1.3;
	float tone = clamp(0.8 + h * 1.7 + lit + rim + grain(p) * 0.35, 0.0, 5.0);
	float under = texture(clear, (p + vec2(-5.0, -5.0) + 0.5) / SIZE).r;
	float shade = clamp((1.0 - min(under, known)) * 1.5 - 0.1, 0.0, 0.75);  // its shadow on the map
	COLOR = body > 0.0 ? vec4(TONES[int(tone + 0.5)], 1.0) : vec4(0.02, 0.016, 0.02, floor(shade * 8.0 + 0.5) / 8.0);
}
