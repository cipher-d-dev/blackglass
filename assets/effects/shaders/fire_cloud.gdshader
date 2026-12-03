shader_type canvas_item;
// Billowing fire / smoke puff: domain-warped value noise shaped into a
// soft blob. heat 1 = white-hot fireball, 0 = dark smoke.

uniform float age = 0.0;
uniform float heat : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;
uniform float alpha : hint_range(0.0, 1.0) = 1.0;
uniform vec4 smoke_color : source_color = vec4(0.16, 0.13, 0.14, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 13.7) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.07; a *= 0.5; }
	return v;
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = length(uv);
	vec2 q = uv * 2.4 + vec2(seed, age * 0.7);
	float n = fbm(q + 1.6 * fbm(q * 1.3 - vec2(0.0, age * 0.5)));
	float shape = 1.0 - smoothstep(0.3, 0.98, r + (n - 0.5) * 0.8);
	float core = 1.0 - smoothstep(0.0, 0.75, r + (n - 0.5) * 0.6);
	float temp = clamp((core * 1.35 + (n - 0.45) * 0.7) * heat, 0.0, 1.0);
	vec3 fire = mix(vec3(0.42, 0.05, 0.02), vec3(1.0, 0.42, 0.07), smoothstep(0.08, 0.42, temp));
	fire = mix(fire, vec3(1.0, 0.82, 0.42), smoothstep(0.45, 0.78, temp));
	fire = mix(fire, vec3(1.0, 0.98, 0.9), smoothstep(0.82, 1.0, temp));
	vec3 smoke = smoke_color.rgb * (0.55 + n * 0.9);
	vec3 col = mix(smoke, fire, smoothstep(0.12, 0.4, temp));
	COLOR = vec4(col, shape * alpha);
}
