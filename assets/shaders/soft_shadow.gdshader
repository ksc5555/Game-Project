shader_type canvas_item;
// A fighter's sprite as a shadow on the ground: dark and sharp at the feet, softer and paler towards the head.
// Drawn in whole art pixels that keep still under the feet, however the shadow leans.
uniform vec2 body = vec2(0.4, 0.93);  // top and bottom of the body, in cell fractions
uniform float low = 1.0;              // only this much of the picture, from the feet up
uniform mat2 lay = mat2(1.0);         // how the picture lies on the ground
uniform float px = 1.5;               // one art pixel
uniform float soft = 5.0;             // how wide the edge is at the head, in texels
uniform float fade = 0.75;
varying vec2 at;

void vertex() { at = VERTEX; }

void fragment() {
	vec2 g = lay * at;
	vec2 move = inverse(lay) * ((floor(g / px) + 0.5) * px - g);
	move.x *= sign(dFdx(UV.x) * dFdx(at.x));
	vec2 uv = UV + move * TEXTURE_PIXEL_SIZE;
	float h = clamp((body.y - uv.y) / max(body.y - body.x, 0.01), 0.0, 1.0);
	float a = 0.0;
	if (uv.y > body.y - low - soft * TEXTURE_PIXEL_SIZE.y) {      // the rest of the picture costs nothing
		vec2 r = mix(0.5, soft, sqrt(h)) * 0.8 * TEXTURE_PIXEL_SIZE;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 q = uv + vec2(float(x), float(y)) * r;
				a += step(0.5, texture(TEXTURE, q).a) * step(body.y - low, q.y);
			}
		}
		a = smoothstep(0.08, 0.92, a / 9.0) * (1.0 - fade * h);
	}
	COLOR = vec4(COLOR.rgb, COLOR.a * floor(a * 7.0 + 0.5) / 7.0);
}
