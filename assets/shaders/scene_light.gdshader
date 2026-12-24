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
uniform float burn = 0.0;             // 0..1 on fire: small charred patches with glowing edges creep up the body
uniform sampler2D burn_mask : filter_nearest, hint_default_white;      // white = body: weapons do not burn
uniform vec4 bleed = vec4(0.0);        // the colour of their blood, and 0..1: a few pixels of it here and there
uniform float sick = 0.0;              // 0..1 poisoned: dull green pixels here and there that come and go
uniform float bite = 0.0;              // 0..1 the poison hurts right now: all its pixels light up, and more of them
uniform float burn_seed = 0.0;        // so no two people burn alike
uniform float flash = 0.0;            // 0..1 red, when hit
uniform float flare = 0.0;            // 0..1 demon fire burning brighter, before a blow

float spot(vec2 p) {
	return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5);
}

float cloud(vec2 p) {                 // soft noise, 0..1
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, p - i);
	return mix(mix(spot(i), spot(i + vec2(1, 0)), f.x), mix(spot(i + vec2(0, 1)), spot(i + vec2(1, 1)), f.x), f.y);
}

bool flesh(vec2 uv) {
	return texture(burn_mask, uv).r > 0.5;
}

bool solid(sampler2D tex, vec2 uv) {
	return uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0 && texture(tex, uv).a > 0.5;
}

// Two things upon somebody at once: fewer pixels of each.
float share() {
	return step(0.01, burn) + step(0.01, bleed.a) + step(0.01, sick) > 1.5 ? 0.62 : 1.0;
}

// Little tongues of fire, three to four pixels wide, that grow, lean and let go. 0 = none, 1 dull .. 3 hot.
float tongues(vec2 at) {
	float best = 0.0;
	for (int k = 0; k < 2; k++) {
		vec2 cell = vec2(8.0, 12.0);
		vec2 p = at + vec2(burn_seed + float(k) * 4.0, float(k) * 6.0);
		vec2 id = floor(p / cell);
		float r = spot(id + float(k) * 17.0);
		float life = fract(TIME * (0.75 + 0.5 * r) + r * 7.0);
		float turn = floor(TIME * (0.75 + 0.5 * r) + r * 7.0);
		if (spot(id + turn * 3.1 + 5.0) > 0.43 * burn * share()) continue;             // not everywhere at once
		vec2 q = p - id * cell;
		float tall = 9.0 * sin(3.1416 * min(1.0, life * 1.15));
		float up = (cell.y - 1.5 - life * 2.0) - q.y;                // above the root of this flame
		if (tall < 0.6 || up < -1.0 || up > tall) continue;
		float v = max(up, 0.0) / tall;
		float mid = 4.0 + (r - 0.5) * 2.0 + 1.3 * v * sin(TIME * 6.0 + r * 20.0 - v * 3.0);
		float half_ = (up < 0.0 ? 1.0 : 2.1 * pow(1.0 - v, 0.75) + 0.2);
		float d = abs(q.x + 0.5 - mid);
		float most = tall < 3.0 ? 1.0 : (tall < 5.0 ? 2.0 : 3.0);      // it is born from one dull pixel, and ends as one
		if (tall < 3.0) half_ = min(half_, 1.1);
		if (d < half_) best = max(best, min(most, d < half_ * 0.42 && v < 0.4 ? 3.0 : (d < half_ * 0.72 && v < 0.7 ? 2.0 : 1.0)));
	}
	return best;
}

vec3 fire_color(float n) {
	return n > 2.5 ? vec3(0.76, 0.48, 0.26) : (n > 1.5 ? vec3(0.6, 0.28, 0.15) : vec3(0.4, 0.16, 0.11));
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 uv = (floor(UV / px) + 0.5) * px;
	float waist = mix(body.x, body.y, 0.62);
	if (breath > 0.5 && uv.y < waist) {
		uv.y -= px.y;
	}
	vec4 c = texture(TEXTURE, uv);
	float air = 0.0;                      // a flame beside the body, 1 dull .. 3 hot
	if (c.a < 0.5) {
		float n = 0.0;                    // flames stand out a little above arms, shoulders and back
		if (burn > 0.02 && uv.y > mix(body.x, body.y, 0.2)) {
			for (float d = 1.0; d < 6.0; d += 1.0) {
				if (flesh(uv + vec2(0.0, d * px.y)) || (d < 3.0 && (flesh(uv + vec2(d * px.x, 0.0)) || flesh(uv - vec2(d * px.x, 0.0))))) {
					n = tongues(floor(UV / px));
					break;
				}
			}
		}
		if (n < 0.5) discard;
		air = n;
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
	if (bleed.a > 0.0 && !line && !glow && h > 0.34 && flesh(uv)) {      // never on the face, never on a weapon
		vec2 at = floor(UV / px) + burn_seed;
		vec2 id = floor(at / 6.0);
		vec2 q = at - id * 6.0;
		float r = spot(id + 3.0);
		vec2 dot_ = floor(vec2(spot(id + 11.0), spot(id + 23.0)) * vec2(5.0, 4.0));
		if (r < 0.34 * bleed.a * share() && q.x == dot_.x && (q.y == dot_.y || (r < 0.17 && q.y == dot_.y + 1.0))) {
			o = mix(o, bleed.rgb * (0.75 + 0.7 * min(light, 0.5)), 0.9);
		}
	}
	if (max(sick, bite) > 0.0 && !line && !glow && h > 0.34 && flesh(uv)) {
		vec2 at = floor(UV / px) + burn_seed + 31.0;
		vec2 id = floor(at / 6.0);
		vec2 q = at - id * 6.0;
		float r = spot(id + 7.0);
		vec2 dot_ = floor(vec2(spot(id + 13.0), spot(id + 29.0)) * vec2(4.0, 4.0));
		bool wide = spot(id + 37.0) > 0.45;                         // one pixel, or a small sore of three
		bool here = q == dot_ || (wide && (q == dot_ + vec2(1.0, 0.0) || q == dot_ + vec2(0.0, 1.0)));
		if (r < (0.44 + 0.2 * bite) * share() && here) {
			float come = floor((0.5 + 0.5 * sin(TIME * 1.5 + r * 90.0)) * 4.0 + 0.5) / 4.0;
			come = max(come, bite);
			vec3 green = (1.0 + 0.12 * bite) * (q == dot_ ? vec3(0.5, 0.58, 0.24) : vec3(0.31, 0.38, 0.17));
			o = mix(o, green * (0.8 + 0.6 * min(light, 0.5)), 0.9 * come * max(sick, bite));
		}
	}
	if (burn > 0.0 && !glow) {
		vec2 at = floor(UV / px);
		float low = smoothstep(0.2, 0.42, h);               // never on the face
		if (!line) {
			if (cloud(vec2((at.x + burn_seed) / 5.0, at.y / 6.0)) > 0.6) o *= 1.0 - 0.35 * low * burn;      // scorched
			float warm = floor((0.55 + 0.3 * sin(TIME * 7.3 + burn_seed) * sin(TIME * 4.1)) * 6.0) / 6.0;
			o += (o * 0.2 + 0.012) * vec3(0.95, 0.45, 0.18) * warm * burn * (0.35 + 0.65 * h);          // firelight
		}
		float n = tongues(at);
		if (n < 0.5 && !line && low > 0.6 && flesh(uv)) {      // the skin right beside a flame catches its light
			float by = max(max(tongues(at + vec2(1.0, 0.0)), tongues(at - vec2(1.0, 0.0))), max(tongues(at + vec2(0.0, 1.0)), tongues(at - vec2(0.0, 1.0))));
			float further = max(tongues(at + vec2(2.0, 0.0)), tongues(at - vec2(2.0, 0.0)));
			float shine = by > 1.5 ? 0.34 : (max(by, further) > 1.5 ? 0.17 : 0.0);
			o += (o * 0.8 + 0.03) * vec3(0.95, 0.44, 0.16) * shine;
		}
		if (n > 0.5 && low > 0.6 && flesh(uv)) {
			// its edge lets the cloth or skin below through, and folds in shadow keep it darker
			o = mix(o, fire_color(n) * (0.82 + 0.4 * min(light, 0.6)), n > 2.5 ? 0.95 : (n > 1.5 ? 0.82 : 0.5));
		}
	}
	o = mix(o, vec3(0.66, 0.17, 0.12), flash * 0.65);
	COLOR = air > 0.5 ? vec4(mix(fire_color(air), haze.rgb, haze.a), air > 2.5 ? 0.95 : (air > 1.5 ? 0.82 : 0.5)) : vec4(o, 1.0);
}
