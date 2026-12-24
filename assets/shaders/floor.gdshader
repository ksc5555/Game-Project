shader_type canvas_item;
// The floor of a scene. Where it meets the wall it moves with the wall, at people's feet with the people;
// between the two it speeds up row by row, so nothing slides along the seam. Set in battle_scene.gd _camera().
uniform float seam = 0.83;     // v of the floor's first row
uniform float feet = 0.88;     // v of the row people stand on
uniform float wide = 688.0;    // width in scene px
uniform float back = 0.0;      // px the wall lags behind the floor
uniform float zoom = 1.0;      // wall's scale / floor's scale
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float far = 1.0 - clamp((UV.y - seam) / max(feet - seam, 0.001), 0.0, 1.0);
	float x = 0.5 + ((UV.x - 0.5) - back / wide * far) / mix(1.0, zoom, far);
	COLOR = texture(TEXTURE, vec2(clamp(x, 0.0005, 0.9995), UV.y)) * tint;
}
