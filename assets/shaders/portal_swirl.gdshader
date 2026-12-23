shader_type canvas_item;
// The moving inside of the demon portal: red arms winding into a dark middle, drawn in
// chunky pixels and a few flat shades like the rest of the art.
uniform vec2 size = vec2(108.0, 156.0);   // picture pixels
uniform float speed = 0.55;
uniform float deep = 0.0;                 // 1 = dark and smoky, a hole and not a wheel (the Raid Captain's gate)
uniform float flare = 0.0;                // 1 = something is coming through

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = (floor(UV * size) + 0.5) / size * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float a = atan(p.y, p.x);
	float t = floor(TIME * 12.0) / 12.0 * speed;
	float turn = a + 3.6 * log(r + 0.12) + t * 3.0;
	float v = 0.5 + 0.5 * sin(turn * 3.0);
	v = mix(v, noise(vec2(cos(turn), sin(turn)) * 2.6 + r * 5.0 - t), 0.5);
	v += 0.34 * smoothstep(0.55, 0.0, abs(r - 0.36)) - 0.55 * smoothstep(0.24, 0.0, r) - 0.25 * smoothstep(0.7, 1.0, r) + 0.35 * flare;
	vec3 c = vec3(0.085, 0.035, 0.045);
	if (v > 0.30) c = vec3(0.24, 0.05, 0.05);
	if (v > 0.46) c = vec3(0.45, 0.09, 0.06);
	if (v > 0.62) c = vec3(0.69, 0.17, 0.08);
	if (v > 0.80) c = vec3(0.90, 0.36, 0.14);
	if (v > 1.00) c = vec3(0.98, 0.62, 0.30);
	if (deep > 0.5) {
		float in_ = 1.0 / (r + 0.22);                       // falling inward, wound a little
		vec2 q = vec2(cos(a + in_ * 0.9 + t), sin(a + in_ * 0.9 + t));
		float smoke = noise(q * 2.2 + vec2(in_ * 1.3 + t * 1.6, 3.0)) * 0.6 + noise(q * 5.0 + vec2(7.0, in_ * 2.4 + t * 2.4)) * 0.4;
		float vein = 1.0 - smoothstep(0.0, 0.07, abs(smoke - 0.5));
		float w = smoke * 0.62 + vein * 0.26 * smoothstep(0.2, 0.6, r) + 0.34 * smoothstep(0.6, 1.0, r) - 0.5 * smoothstep(0.55, 0.0, r) + 0.3 * flare;
		c = vec3(0.035, 0.016, 0.022);
		if (w > 0.16) c = vec3(0.090, 0.028, 0.034);
		if (w > 0.30) c = vec3(0.175, 0.043, 0.043);
		if (w > 0.44) c = vec3(0.300, 0.066, 0.052);
		if (w > 0.58) c = vec3(0.460, 0.105, 0.066);
		if (w > 0.74) c = vec3(0.660, 0.190, 0.096);
		if (w > 0.90) c = vec3(0.840, 0.360, 0.180);
	}
	COLOR = vec4(c, 1.0);
}
