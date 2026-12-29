shader_type canvas_item;
// One flat colour in the shape of the picture: copies of it, a step to every side, make the line round a fighter (fighter.gd).
uniform vec4 line : source_color = vec4(1.0, 0.8, 0.36, 1.0);

void fragment() {
	COLOR = vec4(line.rgb, line.a * step(0.5, texture(TEXTURE, UV).a));
}
