extends Control
## HUD superior 16-bit Dark Fantasy RPG: placa unificada 9-slice con mini-barra de HP + controles tactiles con safe areas.

var _safe_margin: MarginContainer
var _plaque_panel: PanelContainer
var _zone_label: Label
var _status_label: Label
var _hp_bar: ProgressBar
var _skill_label: Label
var _pad_holder: Control
var _pad_ring: Control
var _interact_btn: Button
var _mute_btn: Button
var _touch_toggle_btn: Button
var _lang_btn: Button

var _pad_touch_id: int = -1
var _pad_knob_offset: Vector2 = Vector2.ZERO
const PAD_RADIUS := 64.0
const KNOB_RADIUS := 24.0

var exploration_visible: bool = false


func _ready() -> void:
	_build_ui()
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	GameState.zone_changed.connect(_on_state_updated)
	GameState.player_state_changed.connect(_on_state_updated)
	GameState.language_changed.connect(_on_state_updated)
	GameState.touch_mode_changed.connect(_on_touch_mode_changed)
	_on_state_updated()
	_refresh_visibility()


func _build_ui() -> void:
	_safe_margin = MarginContainer.new()
	_safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_margin)

	var root_box := Control.new()
	root_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_margin.add_child(root_box)

	# Placa RPG unificada 9-slice en esquina superior izquierda (Zona + Nivel/HP bar + Habilidad!)
	_plaque_panel = PanelContainer.new()
	_plaque_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_plaque_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"gold", false, 14, 6))
	_plaque_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(_plaque_panel)

	var plaque_row := HBoxContainer.new()
	plaque_row.add_theme_constant_override("separation", 14)
	plaque_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plaque_panel.add_child(plaque_row)

	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 2)
	plaque_row.add_child(left_col)

	_zone_label = Label.new()
	UITheme.apply_serif(_zone_label, 12)
	_zone_label.add_theme_color_override("font_color", GameState.COLORS["gold_emissary"])
	left_col.add_child(_zone_label)

	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 8)
	left_col.add_child(hp_row)

	_status_label = Label.new()
	UITheme.apply_sans(_status_label, 13)
	_status_label.add_theme_color_override("font_color", GameState.COLORS["ink_light"])
	hp_row.add_child(_status_label)

	_hp_bar = UITheme.make_pixel_hp_bar(GameState.COLORS["cyan_heal"], 100.0, 12)
	_hp_bar.custom_minimum_size = Vector2(92, 12)
	_hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_row.add_child(_hp_bar)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(2, 28)
	sep.color = Color("#5A668A")
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plaque_row.add_child(sep)

	_skill_label = Label.new()
	_skill_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.apply_serif(_skill_label, 11)
	_skill_label.add_theme_color_override("font_color", GameState.COLORS["cyan_heal"])
	plaque_row.add_child(_skill_label)

	# Controles rapidos 9-slice en esquina superior derecha
	var top_right := HBoxContainer.new()
	top_right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_right.offset_left = -350
	top_right.offset_bottom = 42
	top_right.alignment = BoxContainer.ALIGNMENT_END
	top_right.add_theme_constant_override("separation", 6)
	root_box.add_child(top_right)

	_lang_btn = _make_small_button("ES", 56)
	_lang_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_move")
		GameState.toggle_language()
	)
	top_right.add_child(_lang_btn)

	_touch_toggle_btn = _make_small_button("TÁCTIL", 104)
	_touch_toggle_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_move")
		GameState.set_touch_mode(not GameState.is_touch_mode)
	)
	top_right.add_child(_touch_toggle_btn)

	_mute_btn = _make_small_button("AUDIO: ON", 104)
	_mute_btn.pressed.connect(func() -> void:
		AudioManager.set_muted(not AudioManager.muted)
		_mute_btn.text = "AUDIO: OFF" if AudioManager.muted else "AUDIO: ON"
		if not AudioManager.muted:
			AudioManager.play_sfx(&"ui_confirm")
	)
	top_right.add_child(_mute_btn)

	_pad_holder = Control.new()
	_pad_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pad_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(_pad_holder)

	_pad_ring = Control.new()
	_pad_ring.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_pad_ring.offset_left = 12
	_pad_ring.offset_top = -176
	_pad_ring.offset_right = 176
	_pad_ring.offset_bottom = -12
	_pad_ring.mouse_filter = Control.MOUSE_FILTER_STOP
	_pad_ring.draw.connect(_draw_pad)
	_pad_ring.gui_input.connect(_on_pad_input)
	_pad_holder.add_child(_pad_ring)

	_interact_btn = Button.new()
	_interact_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_interact_btn.offset_left = -124
	_interact_btn.offset_top = -124
	_interact_btn.offset_right = -16
	_interact_btn.offset_bottom = -16
	_interact_btn.text = "ACTUAR"
	UITheme.style_rpg_button(_interact_btn, &"cyan", 14, true)
	_interact_btn.button_down.connect(_on_interact_pressed)
	_pad_holder.add_child(_interact_btn)


func _make_small_button(label_text: String, min_w: int) -> Button:
	var b := Button.new()
	b.text = label_text
	b.custom_minimum_size = Vector2(min_w, 38)
	UITheme.style_rpg_button(b, &"iron", 12, false)
	return b


func set_exploration_mode(active: bool) -> void:
	exploration_visible = active
	_refresh_visibility()


func _refresh_visibility() -> void:
	visible = exploration_visible
	var show_pad := exploration_visible and GameState.is_touch_mode and not GameState.battle_active and not GameState.input_locked
	_pad_holder.visible = show_pad
	if not show_pad:
		_reset_pad()
	var en := GameState.language == &"en"
	_touch_toggle_btn.text = ("TOUCH: ON" if GameState.is_touch_mode else "TOUCH: OFF") if en else ("TÁCTIL: ON" if GameState.is_touch_mode else "TÁCTIL: OFF")


func _process(_delta: float) -> void:
	if exploration_visible:
		var should_show := GameState.is_touch_mode and not GameState.battle_active and not GameState.input_locked
		if _pad_holder.visible != should_show:
			_pad_holder.visible = should_show
			if not should_show:
				_reset_pad()


func _on_touch_mode_changed(_enabled: bool) -> void:
	_refresh_visibility()


func _on_state_updated(_arg: Variant = null) -> void:
	var en := GameState.language == &"en"
	_lang_btn.text = "EN" if en else "ES"
	_interact_btn.text = "ACT" if en else "ACTUAR"
	_zone_label.text = GameState.get_zone_title()

	if not GameState.status_appraised:
		_status_label.text = "HIDAKA MASAMUNE"
		_hp_bar.visible = false
		if GameState.current_zone == &"act0_rooftop":
			# Prologo en Japon: aun es un estudiante comun (sin nivel, sin HP ni clase RPG)
			_zone_label.add_theme_color_override("font_color", GameState.COLORS["ink_light"])
			_skill_label.text = "STUDENT" if en else "ESTUDIANTE"
			_skill_label.add_theme_color_override("font_color", GameState.COLORS["ink_muted"])
			_plaque_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"iron", false, 14, 6))
		else:
			# Recien invocado al Salon del Trono, antes de pronunciar «Estado»
			_zone_label.add_theme_color_override("font_color", GameState.COLORS["gold_emissary"])
			_skill_label.text = "CLASS: ???" if en else "CLASE: ???"
			_skill_label.add_theme_color_override("font_color", GameState.COLORS["gold_emissary"])
			_plaque_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"gold", false, 14, 6))
		_refresh_visibility()
		return

	_zone_label.add_theme_color_override("font_color", GameState.COLORS["gold_emissary"])
	_hp_bar.visible = true
	_status_label.text = "%s · %s %d · %d/%d" % [
		GameState.protagonist_name,
		"LV." if en else "NV.",
		GameState.player_level,
		GameState.player_hp,
		GameState.player_max_hp,
	]
	_hp_bar.max_value = maxf(1.0, float(GameState.player_max_hp))
	_hp_bar.value = float(GameState.player_hp)

	if GameState.holy_staff_obtained:
		_skill_label.text = "[WRATH OF THE SAINTS]" if en else "[LA IRA DE LOS SANTOS]"
		_skill_label.add_theme_color_override("font_color", GameState.COLORS["gold_emissary"])
		_plaque_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"gold", false, 14, 6))
	elif GameState.life_imitation_unlocked:
		_skill_label.text = "IMITATION OF LIFE" if en else "IMITACIÓN DE LA VIDA"
		_skill_label.add_theme_color_override("font_color", GameState.COLORS["violet_pact"])
		_plaque_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"violet", false, 14, 6))
	elif GameState.defense_boost_unlocked:
		_skill_label.text = "ENHANCE DEF // EROSION" if en else "MEJORAR DEF // EROSIÓN"
		_skill_label.add_theme_color_override("font_color", GameState.COLORS["cyan_heal"])
		_plaque_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"gold", false, 14, 6))
	elif GameState.reversal_unlocked:
		_skill_label.text = "MALICIOUS REVERSAL" if en else "REVERSIÓN MALICIOSA"
		_skill_label.add_theme_color_override("font_color", GameState.COLORS["crimson_invert"])
		_plaque_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"crimson", false, 14, 6))
	else:
		_skill_label.text = "CLASS: HEALER" if en else "CLASE: CURADOR"
		_skill_label.add_theme_color_override("font_color", GameState.COLORS["cyan_heal"])
		_plaque_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"gold", false, 14, 6))
	_refresh_visibility()


func _apply_safe_area() -> void:
	var base := 12
	var safe := DisplayServer.get_display_safe_area()
	var win := DisplayServer.window_get_size()
	var left_m := base
	var right_m := base
	var top_m := base
	var bottom_m := base
	if win.x > 0 and win.y > 0 and safe.size.x > 0 and safe.size.y > 0:
		var vp := get_viewport_rect().size
		var sx := vp.x / float(win.x)
		var sy := vp.y / float(win.y)
		left_m = maxi(base, int(safe.position.x * sx) + 10)
		top_m = maxi(base, int(safe.position.y * sy) + 10)
		right_m = maxi(base, int((win.x - (safe.position.x + safe.size.x)) * sx) + 10)
		bottom_m = maxi(base, int((win.y - (safe.position.y + safe.size.y)) * sy) + 10)

	_safe_margin.add_theme_constant_override("margin_left", left_m)
	_safe_margin.add_theme_constant_override("margin_right", right_m)
	_safe_margin.add_theme_constant_override("margin_top", top_m)
	_safe_margin.add_theme_constant_override("margin_bottom", bottom_m)


func _draw_pad() -> void:
	var center := _pad_ring.size * 0.5
	_pad_ring.draw_circle(center, PAD_RADIUS, Color(0.043, 0.043, 0.071, 0.65))
	_pad_ring.draw_arc(center, PAD_RADIUS, 0.0, TAU, 36, GameState.COLORS["gold_emissary"], 2.0, false)
	var knob_pos := center + _pad_knob_offset
	_pad_ring.draw_circle(knob_pos, KNOB_RADIUS, GameState.COLORS["crimson_invert"] if GameState.reversal_unlocked else GameState.COLORS["cyan_heal"])
	_pad_ring.draw_arc(knob_pos, KNOB_RADIUS, 0.0, TAU, 24, GameState.COLORS["ink_light"], 2.0, false)


func _on_pad_input(event: InputEvent) -> void:
	var center := _pad_ring.size * 0.5
	if event is InputEventScreenTouch:
		if event.pressed and _pad_touch_id == -1:
			_pad_touch_id = event.index
			_update_pad(event.position - center)
		elif not event.pressed and event.index == _pad_touch_id:
			_reset_pad()
	elif event is InputEventScreenDrag and event.index == _pad_touch_id:
		_update_pad(event.position - center)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pad_touch_id = 0
			_update_pad(event.position - center)
		else:
			_reset_pad()
	elif event is InputEventMouseMotion and _pad_touch_id == 0:
		_update_pad(event.position - center)


func _update_pad(delta_pos: Vector2) -> void:
	var clamped := delta_pos.limit_length(PAD_RADIUS - 10.0)
	_pad_knob_offset = clamped
	GameState.touch_move_vector = clamped / (PAD_RADIUS - 10.0)
	_pad_ring.queue_redraw()


func _reset_pad() -> void:
	_pad_touch_id = -1
	_pad_knob_offset = Vector2.ZERO
	GameState.touch_move_vector = Vector2.ZERO
	if _pad_ring:
		_pad_ring.queue_redraw()


func _on_interact_pressed() -> void:
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	var rel := InputEventAction.new()
	rel.action = &"interact"
	rel.pressed = false
	Input.parse_input_event(rel)
