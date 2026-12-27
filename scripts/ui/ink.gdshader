shader_type canvas_item;
render_mode blend_mul;
// Ink on paper: it darkens the paper instead of covering it, so the grain stays; and no stroke is quite even.
varying vec2 at;

float rnd(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 p = at / 2.0;                                              // the art's own pixel
	float fine = rnd(floor(p));
	vec2 q = p / 9.0;                                               // larger patches: the quill runs dry
	vec2 f = smoothstep(0.0, 1.0, fract(q));
	float wide = mix(mix(rnd(floor(q)), rnd(floor(q) + vec2(1, 0)), f.x), mix(rnd(floor(q) + vec2(0, 1)), rnd(floor(q) + vec2(1, 1)), f.x), f.y);
	float a = COLOR.a * (0.70 + 0.14 * fine + 0.20 * wide);
	COLOR = vec4(mix(vec3(1.0), COLOR.rgb, clamp(a, 0.0, 1.0)), 1.0);
}
