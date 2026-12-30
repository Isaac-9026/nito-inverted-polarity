shader_type canvas_item;
// Niebla atmosferica multicapa desplazandose suavemente en el Laberinto y la Arena de Combate.

uniform vec4 fog_color : source_color = vec4(0.18, 0.14, 0.28, 0.24);
uniform float speed_x : hint_range(-0.2, 0.2) = 0.024;
uniform float density : hint_range(0.0, 1.0) = 0.55;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.05;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv1 = UV * vec2(4.2, 2.2) + vec2(TIME * speed_x, TIME * 0.006);
	vec2 uv2 = UV * vec2(6.5, 3.0) + vec2(-TIME * (speed_x * 0.65), TIME * 0.01);
	float n = fbm(uv1) * 0.62 + fbm(uv2) * 0.38;
	float vertical_fade = smoothstep(0.15, 0.92, UV.y);
	float alpha = smoothstep(0.35, 0.82, n) * vertical_fade * density * fog_color.a;
	COLOR = vec4(fog_color.rgb, alpha);
}
