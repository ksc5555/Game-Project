shader_type canvas_item;
// Makes a skill's effect belong in the scene: the same tint as the fighters, less colour, a thin
// see-through outline instead of a black one, and it fades towards its edges and its end.
uniform vec3 tint = vec3(1.0);
uniform float tint_amount = 0.3;
uniform float mute = 0.3;             // 0..1 colour taken out
uniform float strength = 0.8;         // how solid it is
uniform float dim = 0.82;              // how bright it may be
uniform float ink = 0.3;              // how much of the dark outline is left

varying vec4 fade;                   // the sprite's own see-through amount (COLOR below already holds the picture)

void vertex() {
	fade = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float light = dot(c.rgb, vec3(0.3, 0.55, 0.15));
	vec3 o = mix(c.rgb, vec3(light), mute);
	o = mix(o, o * tint * 1.7, tint_amount);
	float dark = 1.0 - smoothstep(0.08, 0.2, light);
	float a = c.a * mix(strength * (0.72 + 0.45 * light), strength * ink, dark);
	COLOR = vec4(o * dim, clamp(a, 0.0, 1.0)) * fade;
}
