shader_type canvas_item;
// A band of mist that drifts sideways for ever. The texture tiles left to right.
uniform float speed = 0.02;           // widths per second

void fragment() {
	COLOR = texture(TEXTURE, vec2(fract(UV.x + TIME * speed), UV.y)) * COLOR;
}
