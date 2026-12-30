extends Control
## Capa global de direccion escenica y tension psicologica: viñeta dinamica, pulsos, shake y shader invert_screen.

var _flash_rect: ColorRect
var _invert_copy: BackBufferCopy
var _invert_rect: ColorRect
var _invert_mat: ShaderMaterial
var _vignette_rect: ColorRect
var _vignette_mat: ShaderMaterial
var _vig_intensity: float = 0.52
var _vig_tightness: float = 0.28
var _vig_tint: Vector3 = Vector3(0.02, 0.02, 0.04)

var _shake_strength: float = 0.0
var _shake_targets: Array[Node] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_layers()
	GameState.fx_requested.connect(play_fx)


func register_shake_target(node: Node) -> void:
	if node != null and not _shake_targets.has(node):
		_shake_targets.append(node)


func _build_layers() -> void:
	# 1. Viñeta dinamica (se tiñe y estrecha en momentos de traicion, agonia o susurro del abismo)
	_vignette_rect = ColorRect.new()
	_vignette_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vig_shader := Shader.new()
	vig_shader.code = """shader_type canvas_item;
uniform float intensity : hint_range(0.0, 1.0) = 0.52;
uniform float tightness : hint_range(0.05, 0.6) = 0.28;
uniform vec3 tint_col = vec3(0.02, 0.02, 0.04);
void fragment() {
	vec2 d = UV - vec2(0.5);
	float v = smoothstep(tightness, 0.78, length(d));
	COLOR = vec4(tint_col, v * intensity);
}
"""
	_vignette_mat = ShaderMaterial.new()
	_vignette_mat.shader = vig_shader
	_vignette_mat.set_shader_parameter("intensity", _vig_intensity)
	_vignette_mat.set_shader_parameter("tightness", _vig_tightness)
	_vignette_mat.set_shader_parameter("tint_col", _vig_tint)
	_vignette_rect.material = _vignette_mat
	add_child(_vignette_rect)

	# 2. BackBufferCopy + Shader de Inversion de Pantalla (Reversal)
	_invert_copy = BackBufferCopy.new()
	_invert_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_invert_copy.visible = false
	add_child(_invert_copy)

	_invert_rect = ColorRect.new()
	_invert_rect.position = Vector2.ZERO
	_invert_rect.size = Vector2(2560, 1440)
	_invert_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var inv_shader := Shader.new()
	inv_shader.code = """shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec2 center = vec2(0.5, 0.5);

void fragment() {
	vec2 uv = SCREEN_UV;
	float dist = distance(uv, center);
	float ring = smoothstep(amount * 1.35, amount * 1.05 - 0.06, dist);
	vec2 chroma = normalize(uv - center + vec2(0.0001)) * (0.007 * amount);
	float r = texture(screen_tex, uv + chroma).r;
	float g = texture(screen_tex, uv).g;
	float b = texture(screen_tex, uv - chroma).b;
	vec3 base = vec3(r, g, b);
	vec3 inv = vec3(1.0) - base;
	inv = mix(inv, vec3(inv.r * 1.18, inv.g * 0.35, inv.b * 0.68), 0.42);
	float mask = clamp(amount * (0.45 + 0.65 * ring), 0.0, 1.0);
	COLOR = vec4(mix(base, inv, mask), 1.0);
}
"""
	_invert_mat = ShaderMaterial.new()
	_invert_mat.shader = inv_shader
	_invert_rect.material = _invert_mat
	_invert_copy.add_child(_invert_rect)

	# 3. Flash de impacto / teletransporte
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.color = Color(0.91, 0.23, 0.37, 0.0)
	add_child(_flash_rect)


func _process(delta: float) -> void:
	if _shake_strength > 0.15:
		var offset := Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
		_apply_offset(offset)
		_shake_strength = lerpf(_shake_strength, 0.0, delta * 11.0)
	elif _shake_strength > 0.0:
		_shake_strength = 0.0
		_apply_offset(Vector2.ZERO)


func _apply_offset(offset: Vector2) -> void:
	for i in range(_shake_targets.size() - 1, -1, -1):
		var t := _shake_targets[i]
		if not is_instance_valid(t):
			_shake_targets.remove_at(i)
			continue
		if t is Node2D:
			(t as Node2D).position = offset


func play_fx(fx_name: StringName) -> void:
	match fx_name:
		&"none", &"":
			return
		&"shake":
			trigger_shake(11.0)
		&"rumble_heavy":
			trigger_shake(18.0)
		&"flash_crimson":
			trigger_flash(GameState.COLORS["crimson_invert"], 0.44, 0.50)
			trigger_shake(8.0)
		&"flash_cyan":
			trigger_flash(GameState.COLORS["cyan_heal"], 0.30, 0.40)
		&"flash_gold":
			trigger_flash(GameState.COLORS["gold_emissary"], 0.40, 0.50)
		&"flash_white":
			trigger_flash(Color(0.96, 0.97, 1.0, 1.0), 0.72, 0.55)
		&"invert_screen":
			trigger_invert_pulse(Vector2(0.5, 0.5), 0.85)
			trigger_shake(13.0)
		&"tension_crimson":
			set_tension_vignette(Vector3(0.32, 0.03, 0.07), 0.86, 0.14, 0.55)
		&"tension_abyss":
			set_tension_vignette(Vector3(0.14, 0.04, 0.24), 0.88, 0.12, 0.55)
		&"tension_dark":
			set_tension_vignette(Vector3(0.01, 0.01, 0.02), 0.86, 0.14, 0.60)
		&"tension_clear":
			set_tension_vignette(Vector3(0.02, 0.02, 0.04), 0.52, 0.28, 0.55)
		&"heartbeat_agony":
			AudioManager.play_sfx(&"heartbeat", 0.0, -2.0)
			trigger_flash(GameState.COLORS["crimson_invert"], 0.34, 0.48)
			trigger_shake(10.0)
			set_tension_vignette(Vector3(0.36, 0.02, 0.06), 0.88, 0.12, 0.35)


func set_tension_vignette(tint: Vector3, target_intensity: float, target_tight: float, dur: float = 0.5) -> void:
	if _vignette_mat == null:
		return
	var cur_i := _vig_intensity
	var cur_t := _vig_tightness
	var cur_c := _vig_tint
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(v: float) -> void:
		_vig_intensity = v
		_vignette_mat.set_shader_parameter("intensity", v)
	, cur_i, target_intensity, dur)
	tw.tween_method(func(v: float) -> void:
		_vig_tightness = v
		_vignette_mat.set_shader_parameter("tightness", v)
	, cur_t, target_tight, dur)
	tw.tween_method(func(v: Vector3) -> void:
		_vig_tint = v
		_vignette_mat.set_shader_parameter("tint_col", v)
	, cur_c, tint, dur)


func trigger_shake(intensity: float) -> void:
	_shake_strength = maxf(_shake_strength, intensity)


func trigger_flash(col: Color, peak_alpha: float = 0.4, duration: float = 0.4) -> void:
	_flash_rect.color = Color(col.r, col.g, col.b, peak_alpha)
	var tw := create_tween()
	tw.tween_property(_flash_rect, "color:a", 0.0, duration).set_ease(Tween.EASE_OUT)


func trigger_invert_pulse(uv_center: Vector2 = Vector2(0.5, 0.5), duration: float = 0.78) -> void:
	_invert_copy.visible = true
	_invert_mat.set_shader_parameter("center", uv_center)
	_invert_mat.set_shader_parameter("amount", 0.0)
	var tw := create_tween()
	tw.tween_method(_set_invert_amount, 0.0, 1.0, duration * 0.28).set_ease(Tween.EASE_OUT)
	tw.tween_method(_set_invert_amount, 1.0, 0.85, duration * 0.22)
	tw.tween_method(_set_invert_amount, 0.85, 0.0, duration * 0.50).set_ease(Tween.EASE_IN)
	tw.finished.connect(func() -> void:
		_invert_copy.visible = false
	)


func _set_invert_amount(val: float) -> void:
	_invert_mat.set_shader_parameter("amount", val)
