shader_type canvas_item;
// Makes a skill's effect belong in the scene: the same tint as the fighters, less colour, a thin
// see-through outline instead of a black one, and it fades towards its edges and its end.
uniform vec3 tint = vec3(1.0);
uniform float tint_amount = 0.3;
uniform float mute = 0.3;             // 0..1 colour taken out
uniform float strength = 0.8;         // how solid it is
uniform float dim = 0.82;              // how bright it may be
uniform float ink = 0.3;              // how much of the dark outline is left

uniform float lift = 1.1;             // how much lighter than painted; dark pieces get more
// The characters' own strength: anything louder is pressed together above these two.
uniform float most_colour = 0.25;
uniform float most_light = 0.72;

uniform float soft = 0.0;             // 0..1 how much its rim melts into the scene

varying vec4 fade;                   // the sprite's own see-through amount (COLOR below already holds the picture)

void vertex() {
	fade = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float light = dot(c.rgb, vec3(0.3, 0.55, 0.15));
	vec3 o = mix(c.rgb, vec3(light), mute);
	o = mix(o, o * tint * 1.7, tint_amount);
	o *= lift;
	float top = max(o.r, max(o.g, o.b));
	float colour = top - min(o.r, min(o.g, o.b));
	if (colour > most_colour) {
		float grey = dot(o, vec3(0.3, 0.55, 0.15));
		o = mix(vec3(grey), o, (most_colour + (colour - most_colour) * 0.48) / colour);
		top = max(o.r, max(o.g, o.b));
	}
	if (top > most_light) {
		o *= (most_light + (top - most_light) * 0.6) / top;
	}
	float dark = 1.0 - smoothstep(0.08, 0.2, light);
	float a = c.a * mix(strength * (0.72 + 0.45 * light), strength * ink, dark);
	if (soft > 0.0) {
		vec2 p = TEXTURE_PIXEL_SIZE;
		float near = 0.25 * (texture(TEXTURE, UV + vec2(p.x, 0.0)).a + texture(TEXTURE, UV - vec2(p.x, 0.0)).a + texture(TEXTURE, UV + vec2(0.0, p.y)).a + texture(TEXTURE, UV - vec2(0.0, p.y)).a);
		a *= mix(1.0, 0.3 + 0.7 * near * near, soft);
	}
	COLOR = vec4(o * dim, clamp(a, 0.0, 1.0)) * fade;
}
