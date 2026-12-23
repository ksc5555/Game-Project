shader_type canvas_item;
// A fighter's sprite as a flat shadow, fading out towards the head. scripts/battle/fighter.gd
// lays it on the ground; all shadows sit in one group so overlaps do not get darker.
uniform vec2 body = vec2(0.4, 0.93);  // top and bottom of the body, in cell fractions

uniform float low = 1.0;              // only this much of the picture, from the feet up

void fragment() {
	float a = step(0.5, texture(TEXTURE, UV).a);
	float h = clamp((body.y - UV.y) / max(body.y - body.x, 0.01), 0.0, 1.0);
	a *= step(body.y - low, UV.y);
	COLOR = vec4(COLOR.rgb, a * (1.0 - 0.62 * h));
}
