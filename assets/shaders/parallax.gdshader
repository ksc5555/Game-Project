shader_type canvas_item;
// Landscape layer lit for the time of day: multiply by light, then fade toward fog.
uniform vec4 light : source_color = vec4(1.0);
uniform vec4 fog : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform float fog_amt = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec3 lit = mix(c.rgb * light.rgb, fog.rgb, fog_amt);
	COLOR = vec4(lit, c.a * COLOR.a);
}
