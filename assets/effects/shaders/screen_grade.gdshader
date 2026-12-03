shader_type canvas_item;
// Full-screen overlay: vignette, a subtle cold-to-warm tint gradient and film
// grain. Draws on top of the scene; no SCREEN_TEXTURE read, so it is cheap
// and safe on the Compatibility renderer.

uniform float vignette_strength : hint_range(0.0, 1.0) = 0.55;
uniform float vignette_radius : hint_range(0.1, 1.5) = 0.85;
uniform vec4 shadow_tint : source_color = vec4(0.0, 0.02, 0.06, 1.0);
uniform float grain_amount : hint_range(0.0, 0.2) = 0.035;

// Sine-free hash (cheap on mobile GPUs, same uniform grain).
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV - 0.5;
	uv.x *= 1.6;
	float d = length(uv);
	float v = smoothstep(vignette_radius * 0.45, vignette_radius, d) * vignette_strength;
	float g = (hash(UV * 900.0 + fract(TIME) * 37.0) - 0.5) * grain_amount;
	COLOR = vec4(shadow_tint.rgb + vec3(g), clamp(v + abs(g), 0.0, 1.0));
}
