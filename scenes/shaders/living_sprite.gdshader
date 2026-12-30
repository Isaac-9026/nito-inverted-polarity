shader_type canvas_item;
// Deformacion organica sutil para dar vida a capas, ropa y tentaculos sin animar 60 frames.

uniform float speed : hint_range(0.0, 8.0) = 2.2;
uniform float sway_x : hint_range(0.0, 0.03) = 0.008;
uniform float sway_y : hint_range(0.0, 0.02) = 0.004;
uniform float freq : hint_range(1.0, 14.0) = 5.0;
// 0 = ondula mas abajo (capa/botas), 1 = ondula mas a la izquierda (tentaculos del Mimic)
uniform float left_bias : hint_range(0.0, 1.0) = 0.0;
uniform float glow_pulse : hint_range(0.0, 0.35) = 0.0;
uniform vec3 pulse_tint : source_color = vec3(0.91, 0.23, 0.37);

void fragment() {
	vec2 uv = UV;
	float weight_bottom = smoothstep(0.28, 0.96, uv.y);
	float weight_left = smoothstep(0.75, 0.05, uv.x);
	float w = mix(weight_bottom, max(weight_left, weight_bottom * 0.4), left_bias);

	float wave = sin(TIME * speed + uv.y * freq + uv.x * (freq * 0.7));
	float wave2 = cos(TIME * (speed * 0.73) + uv.x * (freq * 1.1));
	uv.x += wave * sway_x * w;
	uv.y += wave2 * sway_y * w;

	vec4 col = texture(TEXTURE, uv);
	if (glow_pulse > 0.001 && col.a > 0.1) {
		float p = 0.5 + 0.5 * sin(TIME * 3.4);
		col.rgb = mix(col.rgb, col.rgb + pulse_tint * 0.35, p * glow_pulse);
	}
	COLOR = col;
}
