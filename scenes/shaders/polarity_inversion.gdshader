shader_type canvas_item;
// Polaridad Invertida (Reversion Maliciosa) Full-Screen Shockwave & Manga Inversion Post-FX
// Godot 4.3-4.8 compatible (uses hint_screen_texture + SCREEN_UV, never legacy SCREEN_TEXTURE).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float shock_radius : hint_range(0.0, 1.8) = 0.0;
uniform float shock_width : hint_range(0.02, 0.35) = 0.12;
uniform vec2 center = vec2(0.5, 0.5);
uniform vec4 invert_tint : source_color = vec4(0.925, 0.24, 0.39, 1.0);

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 diff = uv - center;
	// Aspect-corrected radial distance for 16:9 viewport
	vec2 aspect_diff = vec2(diff.x * 1.7778, diff.y);
	float dist = length(aspect_diff);
	vec2 dir = normalize(aspect_diff + vec2(0.0001));

	// Expanding shockwave refraction band
	float wave_band = 1.0 - smoothstep(0.0, shock_width, abs(dist - shock_radius));
	vec2 refracted_uv = uv - dir * (wave_band * 0.018 * amount);

	// Chromatic RGB split amplified along the shockwave ring
	vec2 chroma = dir * ((0.005 + wave_band * 0.012) * amount);
	float r = texture(screen_tex, clamp(refracted_uv + chroma, vec2(0.001), vec2(0.999))).r;
	float g = texture(screen_tex, clamp(refracted_uv, vec2(0.001), vec2(0.999))).g;
	float b = texture(screen_tex, clamp(refracted_uv - chroma, vec2(0.001), vec2(0.999))).b;
	vec3 base = vec3(r, g, b);

	// Stark Dark-Manga high-contrast inversion inside the expanding shockwave (bone-white & obsidian ink, never pastel pink!)
	float inside_wave = 1.0 - smoothstep(shock_radius - 0.06, shock_radius + 0.04, dist);
	vec3 inv = vec3(1.0) - base;
	float luma = dot(inv, vec3(0.299, 0.587, 0.114));
	float manga_contrast = smoothstep(0.14, 0.88, luma);
	vec3 manga_inv = mix(vec3(0.05, 0.03, 0.08), vec3(0.94, 0.92, 0.95), manga_contrast);
	// Preserve deep crimson highlights on inverted accents without washing dark areas pink
	manga_inv = mix(manga_inv, inv * vec3(1.05, 0.82, 0.88), 0.28);

	float mask = clamp(amount * (0.20 + 0.80 * inside_wave), 0.0, 1.0);
	vec3 out_col = mix(base, manga_inv, mask);

	// Razor crimson-white shockwave rim burning along the expanding ring
	out_col = mix(out_col, invert_tint.rgb * 1.35, clamp(wave_band * amount * 0.82, 0.0, 0.85));

	COLOR = vec4(out_col, 1.0);
}
