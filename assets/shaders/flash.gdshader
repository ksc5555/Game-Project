shader_type canvas_item;
// Hit feedback: a brief dull-red tint over the sprite when a unit takes a blow.
// (No longer a white flash: the user found the white light distracting.)
uniform float flash = 0.0;
uniform vec4 hit_tint : source_color = vec4(0.55, 0.12, 0.08, 1.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	c.rgb = mix(c.rgb, c.rgb * hit_tint.rgb * 1.6, flash * 0.6);
	COLOR = c;
}
