shader_type canvas_item;
// The dark around the party's torch in the Labyrinth: clear near the torch, black far from it.
// It lies over the whole screen, so it has no edge that could show. scripts/world/labyrinth_scene.gd
uniform vec2 area = vec2(640.0, 360.0);     // px, size of the dark
uniform vec2 torch = vec2(320.0, 250.0);    // px, where the light is
uniform float reach = 700.0;                // px until it is as dark as it gets
uniform float amount = 0.6;                 // how dark that is
uniform float gloom = 0.0;                  // and how dark it is at least, right beside the torch

void fragment() {
	float d = distance(UV * area, torch) / reach;
	float a = d < 0.62 ? 0.8 * clamp((d - 0.22) / 0.4, 0.0, 1.0) : mix(0.8, 1.0, clamp((d - 0.62) / 0.38, 0.0, 1.0));
	COLOR = vec4(0.01, 0.01, 0.015, mix(gloom, 1.0, a * amount));
}
