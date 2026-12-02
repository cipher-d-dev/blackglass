shader_type canvas_item;
// Full-screen overlay: vignette, a subtle cold-to-warm tint gradient and film
// grain. Draws on top of the scene; no SCREEN_TEXTURE read, so it is cheap
// and safe on the Compatibility renderer.

uniform float vignette_strength : hint_range(0.0, 1.0) = 0.55;
uniform float vignette_radius : hint_range(0.1, 1.5) = 0.85;
uniform vec4 shadow_tint : source_color = vec4(0.0, 0.02, 0.06, 1.0);
uniform float grain_amount : hint_range(0.0, 0.2) = 0.035;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV - 0.5;
	uv.x *= 1.6;
	float d = length(uv);
	float v = smoothstep(vignette_radius * 0.45, vignette_radius, d) * vignette_strength;
	float g = (hash(UV * 900.0 + fract(TIME) * 37.0) - 0.5) * grain_amount;
	COLOR = vec4(shadow_tint.rgb + vec3(g), clamp(v + abs(g), 0.0, 1.0));
}
