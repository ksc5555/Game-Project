shader_type canvas_item;
// Lights a fighter to match the scene behind them, so the same sprite belongs in any backdrop:
// scene tint, softer outline, edge light on the side facing the light, shade on the far side,
// a one-pixel breath, a red flash when hit. Demon eyes and fire keep their full colour.
// The values come from the scene's entry in Cfg.BATTLE_SCENES.
uniform vec3 tint = vec3(1.0);
uniform float tint_amount = 0.3;
uniform float brightness = 1.0;
uniform vec3 rim_color = vec3(1.0);
uniform float rim_amount = 0.5;
uniform float light_side = -1.0;      // -1 light from the left of the picture, 1 right, 0 from behind (both edges)
uniform vec3 ink = vec3(0.15, 0.1, 0.1);
uniform vec3 shade_color = vec3(0.13, 0.09, 0.1);
uniform float shade_amount = 0.34;
uniform vec4 haze = vec4(0.0);        // rgb, amount: thin air in front of the back row
uniform vec2 body = vec2(0.4, 0.93);  // top and bottom of the body, in cell fractions
uniform float mute = 0.0;             // 0..1 colour taken out, and a little light with it (heroes beside city people)
uniform vec4 earth = vec4(0.0);        // rgb, amount: the colour of the place in their greys (demons); their reds stay
uniform float gold = 0.0;             // 1 = bright gold is not muted (the sun on the Dawnlit Staff)
uniform float breath = 0.0;           // 1 = the upper body sits one pixel lower
uniform vec4 lit = vec4(0.0);         // rgb, amount: light from a spell or a fire beside them
uniform float flash = 0.0;            // 0..1 red, when hit
uniform float flare = 0.0;            // 0..1 demon fire burning brighter, before a blow

bool solid(sampler2D tex, vec2 uv) {
	return uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0 && texture(tex, uv).a > 0.5;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 uv = (floor(UV / px) + 0.5) * px;
	float waist = mix(body.x, body.y, 0.62);
	if (breath > 0.5 && uv.y < waist) {
		uv.y -= px.y;
	}
	vec4 c = texture(TEXTURE, uv);
	if (c.a < 0.5) {
		discard;
	}
	float light = max(c.r, max(c.g, c.b));
	bool glow = c.r > 0.78 && c.g < 0.59 && c.b < 0.43;
	bool line = light < 0.133;
	float h = clamp((uv.y - body.x) / max(body.y - body.x, 0.01), 0.0, 1.0);
	vec3 own = c.rgb;
	if (earth.a > 0.0) {                  // dust of the road: more of it towards the feet
		float red = smoothstep(0.1, 0.26, c.r - max(c.g, c.b));
		own = mix(own, dot(own, vec3(0.3, 0.59, 0.11)) * earth.rgb, earth.a * (0.8 + 0.4 * h) * (1.0 - red));
		own *= 1.0 - earth.a * (1.0 - red) * (0.12 + 0.5 * smoothstep(0.25, 0.75, light));      // pale skin takes less light
	}
	vec3 o = mix(own, own * tint * 1.7, tint_amount) * brightness * (1.06 - 0.22 * h);

	// edge light, just inside the outline
	float rim = 0.0;
	if (!line) {
		if (light_side <= 0.0 && (!solid(TEXTURE, uv - vec2(2.0 * px.x, 0.0)) || !solid(TEXTURE, uv - vec2(3.0 * px.x, 0.0)))) rim = 0.9;
		if (light_side >= 0.0 && (!solid(TEXTURE, uv + vec2(2.0 * px.x, 0.0)) || !solid(TEXTURE, uv + vec2(3.0 * px.x, 0.0)))) rim = 0.9;
		if (!solid(TEXTURE, uv - vec2(0.0, 2.0 * px.y))) rim = max(rim, 0.8);
	}
	float w = rim * rim_amount * clamp(1.15 - h, 0.25, 1.0);
	o = o * (1.0 - w * 0.65) + rim_color * w * (0.45 + 0.55 * light);
	if (line) {
		o = ink;
	}

	// shade on the side away from the light, in two flat steps
	float dark = 0.0;
	if (light_side != 0.0) {
		float d = -sign(light_side);
		if (!solid(TEXTURE, uv + vec2(d * 5.0 * px.x, 0.0))) dark = 1.0;
		else if (!solid(TEXTURE, uv + vec2(d * 11.0 * px.x, 0.0))) dark = 0.5;
	} else if (solid(TEXTURE, uv + vec2(7.0 * px.x, 0.0)) && solid(TEXTURE, uv - vec2(7.0 * px.x, 0.0))) {
		dark = 1.0;
	}
	o = mix(o, shade_color, dark * shade_amount);
	float quiet = mute * (1.0 - gold * step(0.7, c.r) * step(0.35, c.r - c.b));
	o = mix(o, vec3(dot(o, vec3(0.333))), quiet) * (1.0 - 0.3 * quiet);
	o = mix(o, haze.rgb, haze.a);
	if (glow) {
		o = min(c.rgb * (0.95 + 0.07 * sin(TIME * 3.1) + 0.45 * flare), vec3(1.0));
	}
	if (!line) {
		o += (o * 1.1 + 0.07) * lit.rgb * lit.a;
	}
	o = mix(o, vec3(0.66, 0.17, 0.12), flash * 0.65);
	COLOR = vec4(o, 1.0);
}
