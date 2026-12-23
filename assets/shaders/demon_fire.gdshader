shader_type canvas_item;
// Brand fire on the demons: the burning pixels flicker and throw a soft red glow
// around them. The light on the body is already painted in the sprite; this adds
// only what moves. fire_mask is the "<sprite>_fire.png" saved next to each sprite
// (same size, bright where the fire is). Raise flare to 1 for an attack.
uniform sampler2D fire_mask : filter_nearest, repeat_disable;
uniform vec4 glow_color : source_color = vec4(0.88, 0.2, 0.12, 1.0);
uniform float glow_strength = 0.45;
uniform float glow_radius = 4.0;      // sprite pixels
uniform float flare = 0.0;            // 0 = idle, 1 = attack
uniform float seed = 0.0;             // a different number per demon, so they don't flicker together

float mask_at(vec2 uv) {
	// nothing outside the cell, or the edge would smear
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	vec4 m = texture(fire_mask, uv);
	return m.r * m.a * inside.x * inside.y;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	// snap to whole sprite pixels, so the glow is as chunky as the art
	vec2 uv = (floor(UV / TEXTURE_PIXEL_SIZE) + 0.5) * TEXTURE_PIXEL_SIZE;
	float t = TIME + seed * 7.3;
	float flicker = 0.85 + 0.1 * sin(t * 3.1) + 0.05 * sin(t * 11.7);
	float power = flicker * (1.0 + flare);

	// three rings of eight samples, weaker the further out
	float g = 0.0;
	float total = 0.0;
	for (int r = 1; r <= 3; r++) {
		float w = 1.0 - float(r) / 4.0;
		for (int i = 0; i < 8; i++) {
			float a = (float(i) + 0.5 * float(r)) * 0.7854;
			g += w * mask_at(uv + vec2(cos(a), sin(a)) * glow_radius * float(r) / 3.0 * TEXTURE_PIXEL_SIZE);
			total += w;
		}
	}
	g = clamp(g / total * glow_strength * power * 1.8, 0.0, 0.75);

	float core = mask_at(uv);
	vec3 lit = c.rgb + glow_color.rgb * (g * 0.6 + core * 0.25 * power);
	float alpha = max(c.a, g);
	COLOR = vec4(mix(glow_color.rgb, min(lit, vec3(1.0)), c.a), alpha);
}
