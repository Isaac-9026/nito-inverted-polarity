shader_type canvas_item;
// Combat 2D Pixel-Art Shader for NITO // Polaridad Invertida (Godot 4.3-4.8 compatible)
// Combines: subtle breathing sway, crisp hit-flash, 4-neighbor silhouette status/polarity aura,
// and pixel-grid crimson erosion dissolve on boss defeat.

uniform float sway_speed : hint_range(0.0, 8.0) = 2.4;
uniform float sway_amp : hint_range(0.0, 0.025) = 0.004;
uniform float left_bias : hint_range(0.0, 1.0) = 0.0;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.96, 0.98, 1.0);

uniform float aura_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 aura_color : source_color = vec4(0.925, 0.282, 0.400, 1.0);
uniform float aura_width : hint_range(0.5, 3.0) = 1.25;

uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dissolve_edge_color : source_color = vec4(0.96, 0.22, 0.38, 1.0);
uniform float dissolve_pixel_size : hint_range(16.0, 160.0) = 56.0;

float pixel_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	// Subtle organic idle motion (keeps feet anchored at bottom/right)
	if (sway_amp > 0.0001) {
		float w_bot = smoothstep(0.18, 0.85, 1.0 - uv.y);
		float w_left = smoothstep(0.80, 0.08, uv.x);
		float w = mix(w_bot * 0.65, max(w_left, w_bot * 0.4), left_bias);
		uv.x += sin(TIME * sway_speed + uv.y * 5.0) * sway_amp * w;
		uv.y += cos(TIME * (sway_speed * 0.72) + uv.x * 4.5) * (sway_amp * 0.45) * w;
	}

	vec4 base = texture(TEXTURE, uv);
	float alpha = base.a;

	// 1. 4-neighbor pixel-crisp silhouette aura outline (for Guard, Polarity Ready, Boss Buff / Corrosion)
	if (aura_amount > 0.01 && alpha < 0.15) {
		vec2 px = TEXTURE_PIXEL_SIZE * aura_width;
		float nb = 0.0;
		nb = max(nb, texture(TEXTURE, uv + vec2(px.x, 0.0)).a);
		nb = max(nb, texture(TEXTURE, uv - vec2(px.x, 0.0)).a);
		nb = max(nb, texture(TEXTURE, uv + vec2(0.0, px.y)).a);
		nb = max(nb, texture(TEXTURE, uv - vec2(0.0, px.y)).a);
		if (nb > 0.35) {
			float pulse = 0.72 + 0.28 * sin(TIME * 5.2 + uv.y * 8.0);
			COLOR = vec4(aura_color.rgb * 1.15, aura_amount * pulse * aura_color.a);
		} else {
			COLOR = vec4(0.0);
		}
	} else {
		vec3 col = base.rgb;

		// Subtle inner rim tint when aura is strong
		if (aura_amount > 0.01 && alpha > 0.15) {
			float pulse = 0.5 + 0.5 * sin(TIME * 4.5);
			col = mix(col, col + aura_color.rgb * 0.22, aura_amount * (0.28 + 0.22 * pulse));
		}

		// 2. Crisp impact hit-flash (solid bright flash on hit, zero muddy tint)
		if (flash_amount > 0.001) {
			col = mix(col, flash_color.rgb, flash_amount);
		}

		// 3. Pixel-grid crimson erosion dissolve (boss defeat)
		if (dissolve_amount > 0.001 && alpha > 0.05) {
			vec2 cell = floor(uv * dissolve_pixel_size);
			float n = pixel_hash(cell) * 0.72 + (1.0 - uv.y) * 0.28;
			float cutoff = dissolve_amount * 1.18;
			if (n < cutoff - 0.10) {
				alpha = 0.0;
			} else if (n < cutoff) {
				col = dissolve_edge_color.rgb * 1.35;
			}
		}

		COLOR = vec4(col, alpha * COLOR.a);
	}
}
