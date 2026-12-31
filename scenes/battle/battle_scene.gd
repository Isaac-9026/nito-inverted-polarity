extends Control
## Combate tactico 16-Bit Pixel Art para AMBOS jefes del Cap. 2:
## 1) Imitador (Mimic Nv. 500) en la caverna del abismo
## 2) La Armadura Gigante (Nv. 400) en el santuario de marmol blanco (con Mejorar Defensa + Esfera 360° Olas de Erosion!)

signal victory_completed(enemy_id: StringName)
signal rematch_requested()
signal restart_demo_requested()

enum EnemyIntent { LIGHT_ATTACK, BUFF_STANCE, TELEGRAPH_HEAVY, HEAVY_ATTACK }

const MASA_POS := Vector2(305, 336)
const ENEMY_POS := Vector2(935, 320)

var _enemy_id: StringName = &"imitador_lv500"
var _dialog_box: Control = null

var _enemy_max_hp: int = 180
var _enemy_hp: int = 180
var _enemy_shield: int = 0
var _enemy_buff_turns: int = 0
var _enemy_corrosion_turns: int = 0
var _enemy_fracture_turns: int = 0
var _enemy_pattern_idx: int = 0
var _current_intent: EnemyIntent = EnemyIntent.LIGHT_ATTACK

var _player_guard_turns: int = 0
var _busy: bool = false
var _battle_over: bool = false
var _shown_triggers: Dictionary = {}

# Escenario 16-bit Pixel Art
var _stage: Node2D
var _bg_sprite: Sprite2D
var _masa_node: Node2D
var _masa_sprite: Sprite2D
var _masa_mat: ShaderMaterial
var _masa_def_circle: Line2D

var _enemy_node: Node2D
var _enemy_sprite: Sprite2D
var _enemy_mat: ShaderMaterial
var _enemy_aura_ring: Line2D

# UI
var _header_label: Label
var _turn_label: Label
var _log_label: RichTextLabel
var _intent_label: Label
var _masa_title_label: Label
var _masa_hp_bar: ProgressBar
var _masa_hp_text: Label
var _masa_polarity_label: Label
var _pol_pips: Array[TextureRect] = []
var _tex_pol_on: Texture2D
var _tex_pol_off: Texture2D
var _enemy_title_label: Label
var _enemy_hp_bar: ProgressBar
var _enemy_hp_text: Label
var _enemy_status_label: Label

var _btn_heal: Button
var _btn_erosion: Button
var _btn_pulse: Button
var _btn_guard: Button
var _btn_surge: Button

var _defeat_overlay: Control
var _defeat_tip: Label
# Game-feel: real-time quadratic trauma shake + overlap-safe hit-stop + zoom offset
var _trauma: float = 0.0
var _shake_t: float = 0.0
var _shake_last_usec: int = 0
var _shake_offset: Vector2 = Vector2.ZERO
var _zoom_offset: Vector2 = Vector2.ZERO
var _hitstop_until_usec: int = 0
var _hitstop_prev_scale: float = 1.0
var _masa_pop_tw: Tween
var _enemy_pop_tw: Tween
var _masa_hp_tw: Tween
var _enemy_hp_tw: Tween
var _time: float = 0.0


func setup_encounter(enemy_id: StringName, dialog_node: Control) -> void:
	_enemy_id = enemy_id
	_dialog_box = dialog_node


func _ready() -> void:
	_build_ui()
	GameState.language_changed.connect(_refresh_ui)
	call_deferred("start_encounter")


func _exit_tree() -> void:
	_restore_hitstop()
	_trauma = 0.0
	_shake_offset = Vector2.ZERO
	_zoom_offset = Vector2.ZERO
	if _stage != null:
		_stage.position = Vector2.ZERO
		_stage.scale = Vector2.ONE
		_stage.rotation = 0.0


func _is_armor_boss() -> bool:
	return _enemy_id == &"giant_armor_lv400"


func start_encounter() -> void:
	_enemy_max_hp = 260 if _is_armor_boss() else 180
	_enemy_hp = _enemy_max_hp
	_enemy_shield = 0
	_enemy_buff_turns = 0
	_enemy_corrosion_turns = 0
	_enemy_fracture_turns = 0
	_enemy_pattern_idx = 0
	_current_intent = EnemyIntent.LIGHT_ATTACK
	_player_guard_turns = 0
	_busy = true
	_battle_over = false
	_shown_triggers.clear()
	_defeat_overlay.visible = false

	_apply_boss_visuals()

	_masa_node.position = MASA_POS
	_masa_node.scale = Vector2.ONE
	_masa_node.modulate = Color.WHITE
	_masa_sprite.scale = Vector2(3.3, 3.3)
	_enemy_node.position = ENEMY_POS
	_enemy_node.scale = Vector2.ONE
	_enemy_node.modulate = Color.WHITE
	if _masa_mat != null:
		_masa_mat.set_shader_parameter("flash_amount", 0.0)
		_masa_mat.set_shader_parameter("dissolve_amount", 0.0)
	if _enemy_mat != null:
		_enemy_mat.set_shader_parameter("flash_amount", 0.0)
		_enemy_mat.set_shader_parameter("dissolve_amount", 0.0)

	AudioManager.play_bgm(&"boss_armor" if _is_armor_boss() else &"boss", 0.9, -12.0)
	GameState.start_battle(_enemy_id)
	_masa_hp_bar.max_value = GameState.player_max_hp
	_enemy_hp_bar.max_value = _enemy_max_hp

	var en := GameState.language == &"en"
	if _is_armor_boss():
		_set_log(
			"[color=#EAC262]The Giant Armor (Lv. 400)[/color] crashes onto the white marble floor!" if en
			else "¡[color=#EAC262]La Armadura Gigante (Nv. 400)[/color] golpea el mármol blanco con su gran espada!"
		)
	else:
		_set_log(
			"[color=#EAC262]Imitator (Mimic Lv. 500)[/color] lashes its crimson tongue in the dark!" if en
			else "¡El [color=#EAC262]Imitador (Mimic Nv. 500)[/color] extiende su lengua carmesí en la oscuridad!"
		)
	_refresh_ui()

	await _play_trigger_once(&"battle2_start" if _is_armor_boss() else &"battle1_start")
	_busy = false
	_refresh_ui()
	_btn_guard.grab_focus() if _is_armor_boss() else _btn_heal.grab_focus()


func _apply_boss_visuals() -> void:
	var bg_path := "res://assets/art/backgrounds/bg_battle_sanctuary_px.png" if _is_armor_boss() else "res://assets/art/backgrounds/bg_battle_abyss_px.png"
	if ResourceLoader.exists(bg_path):
		_bg_sprite.texture = load(bg_path)
	_bg_sprite.modulate = Color(0.95, 0.96, 1.0, 1.0) if _is_armor_boss() else Color(0.90, 0.90, 0.96, 1.0)

	var enemy_path := "res://assets/art/sprites/giant_armor_px.png" if _is_armor_boss() else "res://assets/art/sprites/mimic_lv500_px.png"
	if ResourceLoader.exists(enemy_path):
		_enemy_sprite.texture = load(enemy_path)
	_enemy_sprite.scale = Vector2(3.1, 3.1) if _is_armor_boss() else Vector2(3.3, 3.3)
	_enemy_aura_ring.default_color = GameState.COLORS["cyan_heal"] if _is_armor_boss() else GameState.COLORS["gold_emissary"]
	if _enemy_mat != null:
		_enemy_mat.set_shader_parameter("left_bias", 0.15 if _is_armor_boss() else 0.85)
		_enemy_mat.set_shader_parameter("sway_amp", 0.0022 if _is_armor_boss() else 0.0065)
		_enemy_mat.set_shader_parameter("sway_speed", 1.8 if _is_armor_boss() else 3.2)


func _play_trigger_once(scene_id: StringName) -> void:
	if _shown_triggers.has(scene_id):
		return
	_shown_triggers[scene_id] = true
	if _dialog_box != null and is_instance_valid(_dialog_box) and DialogueDB.has_scene(scene_id):
		_dialog_box.call("show_scene", scene_id)
		await _dialog_box.dialog_finished


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#0B0B12")
	add_child(bg)

	_stage = Node2D.new()
	add_child(_stage)

	# Fondo 320x180 16-bit pixel art escalado 4.2x nearest (con margen para screen shake)
	_bg_sprite = Sprite2D.new()
	_bg_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bg_sprite.position = Vector2(640, 360)
	_bg_sprite.scale = Vector2(4.2, 4.2)
	_stage.add_child(_bg_sprite)

	# Particulas pixel cuadradas ambientales
	var embers := CPUParticles2D.new()
	embers.position = Vector2(640, 560)
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(580, 36)
	embers.direction = Vector2(0, -1)
	embers.spread = 18.0
	embers.gravity = Vector2(0, -10)
	embers.initial_velocity_min = 16.0
	embers.initial_velocity_max = 40.0
	embers.scale_amount_min = 4.0
	embers.scale_amount_max = 4.0
	embers.lifetime = 5.2
	embers.amount = 24
	embers.color = Color(0.92, 0.28, 0.40, 0.36)
	_stage.add_child(embers)

	_build_combatants()

	# Barra superior + Log
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.offset_bottom = 114
	top_margin.add_theme_constant_override("margin_left", 36)
	top_margin.add_theme_constant_override("margin_right", 36)
	top_margin.add_theme_constant_override("margin_top", 12)
	add_child(top_margin)

	var top_vbox := VBoxContainer.new()
	top_vbox.add_theme_constant_override("separation", 6)
	top_margin.add_child(top_vbox)

	var title_panel := PanelContainer.new()
	title_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"gold", false, 14, 6))
	top_vbox.add_child(title_panel)

	var title_row := HBoxContainer.new()
	title_panel.add_child(title_row)

	_header_label = Label.new()
	_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_serif(_header_label, 14)
	_header_label.add_theme_color_override("font_color", GameState.COLORS["gold_emissary"])
	title_row.add_child(_header_label)

	_turn_label = Label.new()
	UITheme.apply_serif(_turn_label, 14)
	_turn_label.add_theme_color_override("font_color", GameState.COLORS["crimson_invert"])
	title_row.add_child(_turn_label)

	var log_panel := PanelContainer.new()
	log_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"iron", false, 16, 8))
	top_vbox.add_child(log_panel)

	_log_label = RichTextLabel.new()
	_log_label.bbcode_enabled = true
	_log_label.fit_content = true
	_log_label.scroll_active = false
	UITheme.apply_sans(_log_label, 17)
	_log_label.add_theme_color_override("default_color", GameState.COLORS["ink_light"])
	log_panel.add_child(_log_label)

	_build_status_panels()
	_build_action_deck()
	_build_defeat_overlay()


func _build_combatants() -> void:
	# Masamune Hidaka (Uniforme escolar manga roto en la manga izquierda, 16-bit Pixel Art)
	_masa_node = Node2D.new()
	_masa_node.position = MASA_POS
	_stage.add_child(_masa_node)

	var n_shadow := Polygon2D.new()
	n_shadow.polygon = _ellipse(82.0, 18.0, 20)
	n_shadow.position = Vector2(0, 126)
	n_shadow.color = Color(0.04, 0.04, 0.07, 0.65)
	_masa_node.add_child(n_shadow)

	# Circulo magico en los pies al activar "Mejorar Defensa" / "Guardia" (fiel al Cap. 2!)
	_masa_def_circle = Line2D.new()
	_masa_def_circle.points = _ellipse_closed(104.0, 26.0, 24)
	_masa_def_circle.position = Vector2(0, 122)
	_masa_def_circle.width = 4.0
	_masa_def_circle.default_color = GameState.COLORS["cyan_heal"]
	_masa_def_circle.visible = false
	_masa_node.add_child(_masa_def_circle)

	_masa_sprite = Sprite2D.new()
	_masa_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/art/sprites/masamune_battle_px.png"):
		_masa_sprite.texture = load("res://assets/art/sprites/masamune_battle_px.png")
	_masa_sprite.scale = Vector2(3.3, 3.3)
	_masa_sprite.position = Vector2(0, -10)
	if ResourceLoader.exists("res://scenes/shaders/combat_sprite_fx.gdshader"):
		_masa_mat = ShaderMaterial.new()
		_masa_mat.shader = load("res://scenes/shaders/combat_sprite_fx.gdshader")
		_masa_mat.set_shader_parameter("sway_amp", 0.0032)
		_masa_mat.set_shader_parameter("sway_speed", 2.3)
		_masa_sprite.material = _masa_mat
	_masa_node.add_child(_masa_sprite)

	# Jefe (Imitador Nv. 500 o La Armadura Gigante Nv. 400 — 16-bit Pixel Art)
	_enemy_node = Node2D.new()
	_enemy_node.position = ENEMY_POS
	_stage.add_child(_enemy_node)

	var m_shadow := Polygon2D.new()
	m_shadow.polygon = _ellipse(132.0, 22.0, 22)
	m_shadow.position = Vector2(6, 142)
	m_shadow.color = Color(0.04, 0.04, 0.07, 0.68)
	_enemy_node.add_child(m_shadow)

	_enemy_aura_ring = Line2D.new()
	_enemy_aura_ring.points = _ellipse_closed(150.0, 32.0, 28)
	_enemy_aura_ring.position = Vector2(6, 138)
	_enemy_aura_ring.width = 3.0
	_enemy_aura_ring.default_color = GameState.COLORS["gold_emissary"]
	_enemy_node.add_child(_enemy_aura_ring)

	_enemy_sprite = Sprite2D.new()
	_enemy_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_enemy_sprite.scale = Vector2(3.3, 3.3)
	_enemy_sprite.position = Vector2(0, -16)
	if ResourceLoader.exists("res://scenes/shaders/combat_sprite_fx.gdshader"):
		_enemy_mat = ShaderMaterial.new()
		_enemy_mat.shader = load("res://scenes/shaders/combat_sprite_fx.gdshader")
		_enemy_sprite.material = _enemy_mat
	_enemy_node.add_child(_enemy_sprite)


func _build_status_panels() -> void:
	if ResourceLoader.exists("res://assets/ui/icon_pol_on.png"):
		_tex_pol_on = load("res://assets/ui/icon_pol_on.png")
	if ResourceLoader.exists("res://assets/ui/icon_pol_off.png"):
		_tex_pol_off = load("res://assets/ui/icon_pol_off.png")

	var intent_panel := PanelContainer.new()
	intent_panel.position = Vector2(675, 114)
	intent_panel.custom_minimum_size = Vector2(560, 40)
	intent_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"crimson", false, 14, 6))
	add_child(intent_panel)

	var intent_row := HBoxContainer.new()
	intent_row.alignment = BoxContainer.ALIGNMENT_CENTER
	intent_row.add_theme_constant_override("separation", 8)
	intent_panel.add_child(intent_row)

	if ResourceLoader.exists("res://assets/ui/icon_intent.png"):
		var w_ico := TextureRect.new()
		w_ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		w_ico.texture = load("res://assets/ui/icon_intent.png")
		w_ico.custom_minimum_size = Vector2(22, 22)
		w_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		w_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		w_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		intent_row.add_child(w_ico)

	_intent_label = Label.new()
	_intent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_sans(_intent_label, 14)
	intent_row.add_child(_intent_label)

	# Panel Masamune (marco 9-slice cian + gemas de Polaridad!)
	var n_panel := PanelContainer.new()
	n_panel.position = Vector2(36, 480)
	n_panel.custom_minimum_size = Vector2(460, 102)
	n_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"cyan", false, 16, 10))
	add_child(n_panel)

	var n_box := VBoxContainer.new()
	n_box.add_theme_constant_override("separation", 6)
	n_panel.add_child(n_box)

	_masa_title_label = Label.new()
	UITheme.apply_serif(_masa_title_label, 13)
	_masa_title_label.add_theme_color_override("font_color", GameState.COLORS["ink_light"])
	n_box.add_child(_masa_title_label)

	_masa_hp_bar = UITheme.make_pixel_hp_bar(GameState.COLORS["cyan_heal"], GameState.player_max_hp, 18)
	n_box.add_child(_masa_hp_bar)

	var n_row := HBoxContainer.new()
	n_row.add_theme_constant_override("separation", 6)
	n_box.add_child(n_row)

	_masa_hp_text = Label.new()
	_masa_hp_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_sans(_masa_hp_text, 14)
	_masa_hp_text.add_theme_color_override("font_color", GameState.COLORS["ink_light"])
	n_row.add_child(_masa_hp_text)

	for _p in 2:
		var gem := TextureRect.new()
		gem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		gem.custom_minimum_size = Vector2(18, 18)
		gem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		gem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if _tex_pol_on:
			gem.texture = _tex_pol_on
		n_row.add_child(gem)
		_pol_pips.append(gem)

	_masa_polarity_label = Label.new()
	UITheme.apply_sans(_masa_polarity_label, 13)
	_masa_polarity_label.add_theme_color_override("font_color", GameState.COLORS["crimson_invert"])
	n_row.add_child(_masa_polarity_label)

	# Panel Jefe (marco 9-slice dorado)
	var e_panel := PanelContainer.new()
	e_panel.position = Vector2(764, 480)
	e_panel.custom_minimum_size = Vector2(480, 102)
	e_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"gold", false, 16, 10))
	add_child(e_panel)

	var e_box := VBoxContainer.new()
	e_box.add_theme_constant_override("separation", 6)
	e_panel.add_child(e_box)

	_enemy_title_label = Label.new()
	UITheme.apply_serif(_enemy_title_label, 13)
	_enemy_title_label.add_theme_color_override("font_color", GameState.COLORS["gold_emissary"])
	e_box.add_child(_enemy_title_label)

	_enemy_hp_bar = UITheme.make_pixel_hp_bar(GameState.COLORS["gold_emissary"], _enemy_max_hp, 18)
	e_box.add_child(_enemy_hp_bar)

	var e_row := HBoxContainer.new()
	e_box.add_child(e_row)

	_enemy_hp_text = Label.new()
	_enemy_hp_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_sans(_enemy_hp_text, 14)
	_enemy_hp_text.add_theme_color_override("font_color", GameState.COLORS["ink_light"])
	e_row.add_child(_enemy_hp_text)

	_enemy_status_label = Label.new()
	UITheme.apply_sans(_enemy_status_label, 13)
	_enemy_status_label.add_theme_color_override("font_color", GameState.COLORS["ink_muted"])
	e_row.add_child(_enemy_status_label)


func _build_action_deck() -> void:
	var deck_margin := MarginContainer.new()
	deck_margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	deck_margin.offset_top = -126
	deck_margin.offset_bottom = -14
	deck_margin.add_theme_constant_override("margin_left", 36)
	deck_margin.add_theme_constant_override("margin_right", 36)
	add_child(deck_margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	deck_margin.add_child(hbox)

	_btn_heal = _make_action_btn("SANAR", &"cyan", "res://assets/ui/icon_heal.png")
	_btn_heal.pressed.connect(_on_action_heal)
	hbox.add_child(_btn_heal)

	_btn_erosion = _make_action_btn("OLAS DE EROSIÓN", &"crimson", "res://assets/ui/icon_erosion.png")
	_btn_erosion.pressed.connect(_on_action_erosion)
	hbox.add_child(_btn_erosion)

	_btn_pulse = _make_action_btn("PULSO INVERTIDO", &"iron", "res://assets/ui/icon_pulse.png")
	_btn_pulse.pressed.connect(_on_action_pulse)
	hbox.add_child(_btn_pulse)

	_btn_guard = _make_action_btn("MEJORAR DEFENSA", &"gold", "res://assets/ui/icon_defense.png")
	_btn_guard.pressed.connect(_on_action_guard)
	hbox.add_child(_btn_guard)

	_btn_surge = _make_action_btn("DESBORDE RENCOR", &"violet", "res://assets/ui/icon_surge.png")
	_btn_surge.pressed.connect(_on_action_surge)
	hbox.add_child(_btn_surge)


func _make_action_btn(label_text: String, variant: StringName, icon_path: String = "") -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 92)
	btn.expand_icon = true
	if icon_path != "" and ResourceLoader.exists(icon_path):
		btn.icon = load(icon_path)
		btn.add_theme_constant_override("icon_max_width", 32)
		btn.add_theme_constant_override("h_separation", 8)
	UITheme.style_rpg_button(btn, variant, 14, false)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT if icon_path != "" else HORIZONTAL_ALIGNMENT_CENTER
	return btn


func _unhandled_input(event: InputEvent) -> void:
	if _busy or _battle_over or GameState.input_locked:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				_on_action_heal()
			KEY_2:
				_on_action_erosion()
			KEY_3:
				_on_action_pulse()
			KEY_4:
				_on_action_guard()
			KEY_5:
				_on_action_surge()


func _build_defeat_overlay() -> void:
	_defeat_overlay = Control.new()
	_defeat_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_defeat_overlay.visible = false
	add_child(_defeat_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.03, 0.06, 0.88)
	_defeat_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_defeat_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(600, 290)
	var sb := UITheme.make_dark_panel(GameState.COLORS["crimson_invert"], 0, 3)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "CAÍDO EN EL ABISMO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_serif(title, 26)
	title.add_theme_color_override("font_color", GameState.COLORS["crimson_invert"])
	vbox.add_child(title)

	_defeat_tip = Label.new()
	_defeat_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_defeat_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UITheme.apply_sans(_defeat_tip, 16)
	_defeat_tip.add_theme_color_override("font_color", GameState.COLORS["ink_light"])
	vbox.add_child(_defeat_tip)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vbox.add_child(row)

	var retry := _make_action_btn("REINTENTAR COMBATE", &"cyan")
	retry.custom_minimum_size = Vector2(0, 56)
	retry.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_confirm")
		rematch_requested.emit()
	)
	row.add_child(retry)

	var back := _make_action_btn("VOLVER AL TÍTULO", &"crimson")
	back.custom_minimum_size = Vector2(0, 56)
	back.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_confirm")
		restart_demo_requested.emit()
	)
	row.add_child(back)


func _process(delta: float) -> void:
	# Overlap-safe real-time hit-stop release (game-feel Pattern 2)
	if _hitstop_until_usec > 0 and Time.get_ticks_usec() >= _hitstop_until_usec:
		_restore_hitstop()

	_time += delta
	if _masa_node and not _busy:
		_masa_node.position.y = MASA_POS.y + roundf(sin(_time * 2.4) * 3.0)
	if _masa_def_circle and _masa_def_circle.visible:
		_masa_def_circle.scale = Vector2.ONE * (1.0 + sin(_time * 5.0) * 0.04)

	if _enemy_node and not _battle_over:
		var low := _enemy_hp <= int(_enemy_max_hp * 0.35)
		if not _busy:
			_enemy_node.position.y = ENEMY_POS.y + roundf(sin(_time * 2.8) * 3.5)
			_enemy_node.position.x = ENEMY_POS.x + (sin(_time * 34.0) * 2.0 if low else 0.0)
		_enemy_aura_ring.scale = Vector2.ONE * (1.0 + sin(_time * 2.2) * 0.04)

	# Real-time quadratic trauma screen shake (game-feel Pattern 1 — decays smoothly even at time_scale ~0!)
	if _trauma > 0.0:
		var now := Time.get_ticks_usec()
		var real_dt := clampf(float(now - _shake_last_usec) / 1_000_000.0, 0.0, 0.05)
		_shake_last_usec = now
		_trauma = maxf(_trauma - 1.55 * real_dt, 0.0)
		var sq := _trauma * _trauma
		_shake_t += real_dt * 34.0
		_shake_offset = Vector2(
			roundf(sin(_shake_t * 1.73) * 18.0 * sq),
			roundf(sin(_shake_t * 2.31) * 13.0 * sq)
		)
	else:
		_shake_offset = Vector2.ZERO

	if _stage != null:
		_stage.position = _zoom_offset + _shake_offset


func _on_action_heal() -> void:
	if _busy or _battle_over:
		return
	_busy = true
	_refresh_ui()
	AudioManager.play_sfx(&"heal")
	var heal_amt := 52 if _is_armor_boss() else 34
	var healed := GameState.heal_player(heal_amt)
	GameState.add_polarity(1)
	_pop_masa(Vector2(0.88, 1.14), 0.22)
	_flash_material(_masa_mat, GameState.COLORS["cyan_heal"], 0.20)
	_trigger_feedback(&"small")
	_spawn_pixel_ring(MASA_POS + Vector2(0, 96), GameState.COLORS["cyan_heal"], 120.0, 0.42)
	_spawn_burst(MASA_POS, GameState.COLORS["cyan_heal"], 22)
	_spawn_floating_text(MASA_POS + Vector2(0, -135), "+%d HP  +1 POL" % healed, GameState.COLORS["cyan_heal"])
	_set_log("Masamune canaliza [color=#44D8CC]Sanación[/color] (+%d HP) y carga [color=#44D8CC]+1 Polaridad[/color]." % healed)
	await _end_player_turn()


func _on_action_erosion() -> void:
	if _busy or _battle_over or not GameState.can_use_drain():
		return
	_busy = true
	_refresh_ui()
	GameState.consume_drain()

	var flipped_buff := _enemy_buff_turns > 0
	if _is_armor_boss():
		if _enemy_hp <= 95:
			await _play_trigger_once(&"battle2_final_wave")
		elif flipped_buff:
			await _play_trigger_once(&"battle2_sword_stuck")
	else:
		if flipped_buff:
			await _play_trigger_once(&"battle1_regen_flip")
		else:
			await _play_trigger_once(&"battle1_first_erosion")

	var lunge := create_tween()
	lunge.tween_property(_masa_node, "position:x", MASA_POS.x + 56.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop_masa(Vector2(1.18, 0.86), 0.18)
	await lunge.finished

	# ICONICA ESFERA 360° DE OLAS DE EROSION + SHADER POST-FX DE POLARIDAD INVERTIDA (Cap. 2!)
	GameState.fx_requested.emit(&"invert_screen")
	_camera_punch_zoom(ENEMY_POS, 1.13, 0.34)
	_spawn_360_erosion_sphere(MASA_POS + Vector2(20, -10))

	var base_dmg := 76 if _is_armor_boss() else 52
	if flipped_buff:
		AudioManager.play_sfx(&"invert_flip", 0.02, -1.5)
		_enemy_shield = 0
		_enemy_buff_turns = 0
		_enemy_corrosion_turns = 2
		GameState.buffs_inverted += 1
		base_dmg = 98 if _is_armor_boss() else 66
		_trigger_feedback(&"large")
		_spawn_burst(ENEMY_POS, GameState.COLORS["crimson_invert"], 46)
		var flip_txt := "¡ARMADURA CORROÍDA!" if _is_armor_boss() else "¡REGENERACIÓN INVERTIDA!"
		_spawn_floating_text(ENEMY_POS + Vector2(0, -150), flip_txt, GameState.COLORS["crimson_invert"])
		_set_log("[color=#EC4866]¡OLAS DE EROSIÓN (360°)![/color] La energía oscura deshace la defensa enemiga e inflige [color=#EC4866]Corrosión[/color].")
	else:
		AudioManager.play_sfx(&"invert", 0.02, -2.5)
		_trigger_feedback(&"large")
		_spawn_burst(ENEMY_POS, GameState.COLORS["crimson_invert"], 36)
		_set_log("Masamune expande [color=#EC4866]¡Olas de Erosión![/color] en 360°, corroyendo al enemigo desde el centro.")

	await get_tree().create_timer(0.18, true, false, true).timeout
	_apply_damage_to_enemy(base_dmg, GameState.COLORS["crimson_invert"], true, true)
	var drained := GameState.heal_player(22 if _is_armor_boss() else 16)
	if drained > 0:
		_spawn_floating_text(MASA_POS + Vector2(36, -110), "+%d DRENADO" % drained, GameState.COLORS["cyan_heal"])

	var back := create_tween()
	back.tween_property(_masa_node, "position:x", MASA_POS.x, 0.18).set_ease(Tween.EASE_IN_OUT)
	await back.finished
	await _end_player_turn()


func _on_action_pulse() -> void:
	if _busy or _battle_over:
		return
	_busy = true
	_refresh_ui()
	AudioManager.play_sfx(&"hit")
	_pop_masa(Vector2(1.14, 0.90), 0.16)
	_spawn_slash_beam(MASA_POS + Vector2(80, -24), ENEMY_POS + Vector2(-70, -10), GameState.COLORS["crimson_invert"])
	await get_tree().create_timer(0.12, true, false, true).timeout
	_trigger_feedback(&"medium")
	_spawn_burst(ENEMY_POS, GameState.COLORS["ink_light"], 18)
	_apply_damage_to_enemy(26 if _is_armor_boss() else 18, GameState.COLORS["ink_light"], true, false)
	_set_log("Masamune dispara un [color=#F2F4F8]Pulso Invertido[/color] rápido.")
	await _end_player_turn()


func _on_action_guard() -> void:
	if _busy or _battle_over:
		return
	_busy = true
	_refresh_ui()
	_player_guard_turns = 2 if _is_armor_boss() else 1
	AudioManager.play_sfx(&"guard")
	_pop_masa(Vector2(1.16, 0.86), 0.20)
	_flash_material(_masa_mat, GameState.COLORS["cyan_heal"], 0.22)
	_trigger_feedback(&"small")
	_spawn_pixel_ring(MASA_POS + Vector2(0, 118), GameState.COLORS["cyan_heal"], 125.0, 0.40)
	if _is_armor_boss():
		_spawn_floating_text(MASA_POS + Vector2(0, -135), "MEJORAR DEFENSA (2 TURNOS)", GameState.COLORS["cyan_heal"])
		_set_log("Masamune activa [color=#44D8CC]Mejorar Defensa[/color] (2 turnos, -70% daño; +1 Polaridad al resistir golpes pesados).")
	else:
		_spawn_floating_text(MASA_POS + Vector2(0, -135), "GUARDIA (-65%)", GameState.COLORS["cyan_heal"])
		_set_log("Masamune levanta [color=#44D8CC]Guardia de Maná[/color] (-65% daño; +1 Polaridad ante Fauces Devoradoras).")
	await _end_player_turn()


func _on_action_surge() -> void:
	if _busy or _battle_over or not GameState.can_use_surge():
		return
	_busy = true
	GameState.use_hatred_surge()
	_enemy_fracture_turns = 2
	AudioManager.play_sfx(&"summon", 0.02, -3.0)
	GameState.fx_requested.emit(&"flash_crimson")
	_pop_masa(Vector2(0.84, 1.20), 0.24)
	_flash_material(_masa_mat, GameState.COLORS["violet_pact"], 0.26)
	_flash_material(_enemy_mat, GameState.COLORS["violet_pact"], 0.24)
	_trigger_feedback(&"medium")
	_spawn_burst(MASA_POS, GameState.COLORS["violet_pact"], 26)
	_spawn_burst(ENEMY_POS, GameState.COLORS["violet_pact"], 20)
	_spawn_floating_text(MASA_POS + Vector2(0, -135), "-12 HP  ¡POLARIDAD MÁX!", GameState.COLORS["violet_pact"])
	_spawn_floating_text(ENEMY_POS + Vector2(0, -145), "FRACTURA (+25% DAÑO)", GameState.COLORS["violet_pact"])
	_set_log("[color=#A26EEC]¡Desborde de Rencor![/color] Polaridad máxima, sin enfriamiento y enemigo fracturado. [color=#44D8CC]¡Sigue siendo tu turno![/color]")
	await get_tree().create_timer(0.30).timeout
	_busy = false
	_refresh_ui()
	_btn_erosion.grab_focus()


func _end_player_turn() -> void:
	_refresh_ui()
	if _enemy_hp <= 0:
		await _handle_victory()
		return

	if not _is_armor_boss() and _enemy_hp <= 65:
		await _play_trigger_once(&"battle1_low_hp")

	await get_tree().create_timer(0.38).timeout
	await _run_enemy_turn()

	if _battle_over:
		return

	if _player_guard_turns > 0:
		_player_guard_turns -= 1
	if _enemy_fracture_turns > 0:
		_enemy_fracture_turns -= 1
	GameState.tick_turn()
	_busy = false
	_refresh_ui()


func _run_enemy_turn() -> void:
	if _enemy_corrosion_turns > 0:
		_enemy_corrosion_turns -= 1
		AudioManager.play_sfx(&"invert", 0.06, -5.0)
		_spawn_burst(ENEMY_POS, GameState.COLORS["crimson_invert"], 22)
		var dot := 24 if _is_armor_boss() else 18
		_apply_damage_to_enemy(dot, GameState.COLORS["crimson_invert"], false)
		_spawn_floating_text(ENEMY_POS + Vector2(0, -145), "CORROSIÓN -%d" % dot, GameState.COLORS["crimson_invert"])
		_refresh_ui()
		if _enemy_hp <= 0:
			await _handle_victory()
			return
		await get_tree().create_timer(0.34).timeout
	elif _enemy_buff_turns > 0 and not _is_armor_boss():
		_enemy_buff_turns -= 1
		var regen := mini(14, _enemy_max_hp - _enemy_hp)
		_enemy_hp += regen
		if regen > 0:
			_spawn_floating_text(ENEMY_POS + Vector2(0, -135), "+%d REGEN" % regen, GameState.COLORS["gold_emissary"])
		_refresh_ui()
		await get_tree().create_timer(0.28).timeout

	match _current_intent:
		EnemyIntent.LIGHT_ATTACK:
			if _is_armor_boss():
				_set_log("La Armadura Gigante descarga un [color=#EAC262]Tajo de Gran Espada[/color] (¡su hoja queda atascada en el mármol!).")
				await _animate_enemy_lunge(32, false)
				_enemy_buff_turns = 1
			else:
				_set_log("El Imitador Nv. 500 ataca con [color=#EAC262]Mordida Abismal[/color].")
				await _animate_enemy_lunge(19, false)
		EnemyIntent.BUFF_STANCE:
			if _is_armor_boss():
				AudioManager.play_sfx(&"guard", 0.02, -3.0)
				_enemy_shield += 34
				_enemy_buff_turns = 2
				_spawn_pixel_ring(ENEMY_POS, GameState.COLORS["gold_emissary"], 150.0, 0.42)
				_spawn_floating_text(ENEMY_POS + Vector2(0, -145), "GRAN ESCUDO +34", GameState.COLORS["gold_emissary"])
				_set_log("La Armadura Gigante alza su [color=#EAC262]Gran Escudo[/color]. [color=#EC4866]¡Usa Olas de Erosión para corroerlo![/color]")
			else:
				AudioManager.play_sfx(&"heal", 0.02, -4.0)
				_enemy_shield += 26
				_enemy_buff_turns = 2
				_spawn_pixel_ring(ENEMY_POS, GameState.COLORS["gold_emissary"], 145.0, 0.42)
				_spawn_floating_text(ENEMY_POS + Vector2(0, -145), "CAPARAZÓN +26 & REGEN", GameState.COLORS["gold_emissary"])
				_set_log("El Imitador activa [color=#EAC262]Caparazón Regenerativo[/color]. [color=#EC4866]¡Usa Olas de Erosión para invertirlo![/color]")
			await get_tree().create_timer(0.42).timeout
		EnemyIntent.TELEGRAPH_HEAVY:
			AudioManager.play_sfx(&"monster", 0.04, -4.0)
			_enemy_shield += 10
			var swell := create_tween()
			swell.tween_property(_enemy_node, "scale", Vector2(1.10, 1.10), 0.22).set_ease(Tween.EASE_OUT)
			swell.tween_property(_enemy_node, "scale", Vector2.ONE, 0.20)
			_spawn_burst(ENEMY_POS, GameState.COLORS["gold_emissary"], 20)
			if _is_armor_boss():
				_spawn_floating_text(ENEMY_POS + Vector2(0, -145), "¡CARGANDO PATADA DEMOLEDORA!", GameState.COLORS["crimson_invert"])
				_set_log("La Armadura Gigante se impulsa para su [color=#EC4866]¡Patada contra el Muro![/color] ¡Activa [color=#44D8CC]Mejorar Defensa[/color]!")
			else:
				_spawn_floating_text(ENEMY_POS + Vector2(0, -145), "¡ABRIENDO FAUCES!", GameState.COLORS["crimson_invert"])
				_set_log("Las fauces del Imitador Nv. 500 se abren al máximo: [color=#EC4866]¡Fauces Devoradoras el próximo turno![/color]")
			await get_tree().create_timer(0.42).timeout
		EnemyIntent.HEAVY_ATTACK:
			if _is_armor_boss():
				_set_log("¡La Armadura Gigante lanza [color=#EC4866]Patada Demoledora[/color] contra el muro!")
				await _animate_enemy_lunge(64, true)
				if GameState.player_hp > 0:
					await _play_trigger_once(&"battle2_armor_kick")
			else:
				_set_log("¡El Imitador Nv. 500 desata [color=#EC4866]Fauces Devoradoras[/color]!")
				await _animate_enemy_lunge(36, true)

	_refresh_ui()
	if GameState.player_hp <= 0:
		await get_tree().create_timer(0.38).timeout
		_handle_defeat()
		return

	_advance_enemy_intent()
	await get_tree().create_timer(0.24).timeout


func _animate_enemy_lunge(raw_dmg: int, is_heavy: bool) -> void:
	AudioManager.play_sfx(&"monster", 0.06, -2.0 if is_heavy else -5.0)
	var lunge_tw := create_tween().set_parallel(true)
	lunge_tw.tween_property(_enemy_node, "position:x", MASA_POS.x + 175.0, 0.20).set_ease(Tween.EASE_IN)
	lunge_tw.tween_property(_enemy_node, "scale", Vector2(1.12 if is_heavy else 1.06, 0.94), 0.20)
	await lunge_tw.finished

	AudioManager.play_sfx(&"metal_clash" if _is_armor_boss() else &"hit", 0.04, -1.0 if is_heavy else -3.0)
	if is_heavy:
		_camera_punch_zoom(MASA_POS, 1.12, 0.24)
	_spawn_fang_slashes(MASA_POS)
	_apply_damage_to_player(raw_dmg, is_heavy)
	_trigger_feedback(&"large" if is_heavy else &"medium")
	await get_tree().create_timer(0.14 if is_heavy else 0.10, true, false, true).timeout

	var ret_tw := create_tween().set_parallel(true)
	ret_tw.tween_property(_enemy_node, "position:x", ENEMY_POS.x, 0.22).set_ease(Tween.EASE_OUT)
	ret_tw.tween_property(_enemy_node, "scale", Vector2.ONE, 0.22)
	await ret_tw.finished


func _advance_enemy_intent() -> void:
	var seq: Array[EnemyIntent] = [
		EnemyIntent.LIGHT_ATTACK,
		EnemyIntent.BUFF_STANCE,
		EnemyIntent.TELEGRAPH_HEAVY,
		EnemyIntent.HEAVY_ATTACK,
	]
	_enemy_pattern_idx = (_enemy_pattern_idx + 1) % seq.size()
	_current_intent = seq[_enemy_pattern_idx]


func _apply_damage_to_enemy(base_amount: int, col: Color, recoil: bool = true, is_heavy: bool = false) -> void:
	var amount := base_amount
	if _enemy_fracture_turns > 0:
		amount = int(round(float(amount) * 1.25))

	var remaining := amount
	if _enemy_shield > 0:
		var absorbed := mini(_enemy_shield, remaining)
		_enemy_shield -= absorbed
		remaining -= absorbed
	if remaining > 0:
		_enemy_hp = maxi(0, _enemy_hp - remaining)

	_spawn_floating_text(ENEMY_POS + Vector2(randf_range(-24, 24), -120), "-%d" % amount, col, is_heavy)
	_flash_material(_enemy_mat, Color(1.0, 0.96, 0.98, 1.0) if not is_heavy else GameState.COLORS["crimson_invert"], 0.18 if is_heavy else 0.12)
	if recoil:
		_pop_enemy(Vector2(0.84, 1.18) if is_heavy else Vector2(0.90, 1.10), 0.22)
		var kb := 42.0 if is_heavy else 26.0
		var tw := create_tween()
		tw.set_ignore_time_scale(true)
		tw.tween_property(_enemy_node, "position:x", ENEMY_POS.x + kb, 0.06).set_ease(Tween.EASE_OUT)
		tw.tween_property(_enemy_node, "position:x", ENEMY_POS.x, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _apply_damage_to_player(raw_dmg: int, is_heavy: bool) -> void:
	var final_dmg := raw_dmg
	if _player_guard_turns > 0:
		var factor := 0.30 if _is_armor_boss() else 0.35
		final_dmg = int(round(float(raw_dmg) * factor))
		if is_heavy:
			GameState.add_polarity(1)
			_spawn_floating_text(MASA_POS + Vector2(0, -162), "¡BLOQUEADO! +1 POL", GameState.COLORS["cyan_heal"], true)
	GameState.damage_player(final_dmg)
	_spawn_burst(MASA_POS, GameState.COLORS["crimson_invert"], 28 if is_heavy else 18)
	_spawn_floating_text(MASA_POS + Vector2(0, -124), "-%d" % final_dmg, GameState.COLORS["crimson_invert"], is_heavy)
	_flash_material(_masa_mat, Color(1.0, 0.92, 0.94, 1.0), 0.16 if is_heavy else 0.11)
	_pop_masa(Vector2(0.82, 1.18) if is_heavy else Vector2(0.90, 1.10), 0.20)

	var kb := 34.0 if is_heavy else 22.0
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(_masa_node, "position:x", MASA_POS.x - kb, 0.06).set_ease(Tween.EASE_OUT)
	tw.tween_property(_masa_node, "position:x", MASA_POS.x, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _handle_victory() -> void:
	_battle_over = true
	_busy = true
	_refresh_ui()
	AudioManager.play_sfx(&"invert_flip", 0.0, -2.0)
	_trigger_feedback(&"large")
	_flash_material(_enemy_mat, Color(1.0, 0.96, 0.98, 1.0), 0.22)
	_spawn_burst(ENEMY_POS, GameState.COLORS["crimson_invert"], 56)
	_spawn_burst(ENEMY_POS, GameState.COLORS["gold_emissary"], 30)

	# Pixel-grid crimson erosion dissolve shader (godot-shaders!)
	if _enemy_mat != null:
		_enemy_mat.set_shader_parameter("dissolve_edge_color", GameState.COLORS["crimson_invert"])
		var dtw := create_tween().set_parallel(true)
		dtw.set_ignore_time_scale(true)
		dtw.tween_method(func(v: float) -> void:
			_enemy_mat.set_shader_parameter("dissolve_amount", v)
		, 0.0, 1.0, 0.82).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		dtw.tween_property(_enemy_aura_ring, "modulate:a", 0.0, 0.45)
		await dtw.finished
	else:
		var die_tw := create_tween().set_parallel(true)
		die_tw.tween_property(_enemy_node, "scale", Vector2(0.05, 1.55), 0.65).set_ease(Tween.EASE_IN)
		die_tw.tween_property(_enemy_node, "modulate:a", 0.0, 0.65)
		await die_tw.finished

	GameState.finish_battle(true)
	await get_tree().create_timer(0.40, true, false, true).timeout
	victory_completed.emit(_enemy_id)


func _handle_defeat() -> void:
	_battle_over = true
	_busy = true
	AudioManager.play_sfx(&"defeat", 0.0, -3.0)
	GameState.finish_battle(false)
	_defeat_tip.text = (
		"Mantén activo [Mejorar Defensa] antes de su Patada Demoledora y corroe su Gran Escudo con [Olas de Erosión]."
		if _is_armor_boss() else
		"Usa [Guardia de Maná] ante Fauces Devoradoras y guarda [Olas de Erosión] para invertir su Caparazón Regenerativo."
	)
	_defeat_overlay.visible = true
	_refresh_ui()


func _refresh_ui(_arg: Variant = null) -> void:
	var en := GameState.language == &"en"
	_header_label.text = (
		("ACT IV // WHITE SANCTUARY — GUARDIAN" if en else "ACTO IV // SANTUARIO BLANCO — GUARDIÁN")
		if _is_armor_boss() else
		("ACT III // DEPTHS OF THE ABYSS" if en else "ACTO III // PROFUNDIDADES DEL ABISMO")
	)
	_turn_label.text = ("TURN %d" if en else "TURNO %d") % (GameState.turns_taken + 1)

	_masa_title_label.text = (
		"MASAMUNE (LV.%d) // MALICIOUS REVERSAL" if en else "MASAMUNE (NV.%d) // REVERSIÓN MALICIOSA"
	) % GameState.player_level
	_enemy_title_label.text = (
		("THE GIANT ARMOR // LV. 400" if en else "LA ARMADURA GIGANTE // NV. 400")
		if _is_armor_boss() else
		("IMITATOR (MIMIC) // LV. 500" if en else "IMITADOR (MIMIC) // NV. 500")
	)

	_tween_bar(_masa_hp_bar, float(GameState.player_hp), true)
	_masa_hp_text.text = "HP %d / %d%s" % [
		GameState.player_hp,
		GameState.player_max_hp,
		("  [DEF+%d]" % _player_guard_turns) if _player_guard_turns > 0 else "",
	]
	for i in _pol_pips.size():
		if _tex_pol_on and _tex_pol_off:
			_pol_pips[i].texture = _tex_pol_on if i < GameState.polarity_charges else _tex_pol_off
	_masa_polarity_label.text = "%s %d" % [
		"EROSION" if en else "EROSIÓN",
		GameState.drain_uses_left,
	]
	_masa_def_circle.visible = _player_guard_turns > 0

	_tween_bar(_enemy_hp_bar, float(_enemy_hp), false)
	_enemy_hp_text.text = "HP %d / %d%s" % [_enemy_hp, _enemy_max_hp, ("  (+%d ESC)" % _enemy_shield) if _enemy_shield > 0 else ""]
	_sync_combat_auras()

	var tags: Array[String] = []
	if _enemy_buff_turns > 0:
		tags.append("ESCUDADO" if _is_armor_boss() else "REGEN (%dt)" % _enemy_buff_turns)
	if _enemy_corrosion_turns > 0:
		tags.append("CORROSIÓN (%dt)" % _enemy_corrosion_turns)
	if _enemy_fracture_turns > 0:
		tags.append("FRACTURA (+25%)")
	_enemy_status_label.text = "  |  ".join(tags) if not tags.is_empty() else "—"

	match _current_intent:
		EnemyIntent.LIGHT_ATTACK:
			_intent_label.text = (
				"PRÓXIMO: TAJO DE GRAN ESPADA (32)" if _is_armor_boss() else "PRÓXIMO: MORDIDA ABISMAL (19)"
			)
			_intent_label.add_theme_color_override("font_color", GameState.COLORS["ink_light"])
		EnemyIntent.BUFF_STANCE:
			_intent_label.text = (
				"PRÓXIMO: GRAN ESCUDO (+34) — ¡CORRÓELO!" if _is_armor_boss() else "PRÓXIMO: CAPARAZÓN REGEN — ¡INVIÉRTELO!"
			)
			_intent_label.add_theme_color_override("font_color", GameState.COLORS["gold_emissary"])
		EnemyIntent.TELEGRAPH_HEAVY:
			_intent_label.text = (
				"PRÓXIMO: PREPARA PATADA DEMOLEDORA — ¡USA MEJORAR DEFENSA!" if _is_armor_boss() else "PRÓXIMO: ABRIENDO FAUCES (CARGA)"
			)
			_intent_label.add_theme_color_override("font_color", GameState.COLORS["gold_emissary"])
		EnemyIntent.HEAVY_ATTACK:
			_intent_label.text = (
				"¡PELIGRO!: PATADA DEMOLEDORA (64) — ¡ACTIVA MEJORAR DEFENSA!" if _is_armor_boss() else "¡PELIGRO!: FAUCES DEVORADORAS (36) — ¡USA GUARDIA!"
			)
			_intent_label.add_theme_color_override("font_color", GameState.COLORS["crimson_invert"])

	var locked := _busy or _battle_over
	_btn_heal.disabled = locked
	_btn_pulse.disabled = locked
	_btn_guard.disabled = locked
	_btn_erosion.disabled = locked or not GameState.can_use_drain()
	_btn_surge.disabled = locked or not GameState.can_use_surge()

	_btn_heal.text = "[1] SANAR\n+%d HP · +1 Pol." % (52 if _is_armor_boss() else 34)
	_btn_pulse.text = "[3] PULSO INV.\n%d Daño · Gratis" % (26 if _is_armor_boss() else 18)
	_btn_guard.text = (
		"[4] MEJORAR DEF.\n2 Turnos (-70%)" if _is_armor_boss() else "[4] GUARDIA\n-65% · +1 Pol."
	)
	var drain_hint := "CD:%d" % GameState.drain_cooldown if GameState.drain_cooldown > 0 else ("×%d" % GameState.drain_uses_left)
	if _enemy_buff_turns > 0 and GameState.can_use_drain():
		_btn_erosion.text = "[2] ¡EROSIÓN 360°!\n¡CORROER! (%s)" % drain_hint
	else:
		_btn_erosion.text = "[2] EROSIÓN 360°\n%d Daño (%s)" % [76 if _is_armor_boss() else 52, drain_hint]
	_btn_surge.text = "[5] RENCOR\n%s" % ("YA USADO" if GameState.surge_used else "-12 HP: +2 Pol.")


func _set_log(bbcode: String) -> void:
	_log_label.text = bbcode


func _add_trauma(amount: float) -> void:
	if _trauma <= 0.0:
		_shake_last_usec = Time.get_ticks_usec()
	_trauma = minf(_trauma + maxf(0.0, amount), 1.0)


func _request_hitstop(duration: float, slow: float = 0.05) -> void:
	if duration <= 0.0 or not is_inside_tree():
		return
	if _hitstop_until_usec == 0:
		_hitstop_prev_scale = Engine.time_scale
	_hitstop_until_usec = maxi(_hitstop_until_usec, Time.get_ticks_usec() + ceili(duration * 1_000_000.0))
	Engine.time_scale = minf(Engine.time_scale, maxf(slow, 0.0))


func _restore_hitstop() -> void:
	if _hitstop_until_usec > 0:
		Engine.time_scale = _hitstop_prev_scale
		_hitstop_until_usec = 0


func _trigger_feedback(tier: StringName) -> void:
	match tier:
		&"small":
			_add_trauma(0.18)
		&"medium":
			_add_trauma(0.45)
			_request_hitstop(0.048, 0.06)
		&"large":
			_add_trauma(0.86)
			_request_hitstop(0.115, 0.05)


func _flash_material(mat: ShaderMaterial, col: Color, dur: float = 0.14) -> void:
	if mat == null:
		return
	mat.set_shader_parameter("flash_color", col)
	mat.set_shader_parameter("flash_amount", 1.0)
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_method(func(v: float) -> void:
		mat.set_shader_parameter("flash_amount", v)
	, 1.0, 0.0, dur).set_ease(Tween.EASE_OUT)


func _pop_masa(stretch: Vector2, dur: float = 0.18) -> void:
	if _masa_sprite == null:
		return
	var base := Vector2(3.3, 3.3)
	if _masa_pop_tw != null and _masa_pop_tw.is_valid():
		_masa_pop_tw.kill()
	_masa_sprite.scale = base * stretch
	_masa_pop_tw = create_tween()
	_masa_pop_tw.set_ignore_time_scale(true)
	_masa_pop_tw.tween_property(_masa_sprite, "scale", base, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pop_enemy(stretch: Vector2, dur: float = 0.20) -> void:
	if _enemy_sprite == null:
		return
	var base := Vector2(3.1, 3.1) if _is_armor_boss() else Vector2(3.3, 3.3)
	if _enemy_pop_tw != null and _enemy_pop_tw.is_valid():
		_enemy_pop_tw.kill()
	_enemy_sprite.scale = base * stretch
	_enemy_pop_tw = create_tween()
	_enemy_pop_tw.set_ignore_time_scale(true)
	_enemy_pop_tw.tween_property(_enemy_sprite, "scale", base, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _tween_bar(bar: ProgressBar, target_val: float, is_player: bool) -> void:
	if bar == null:
		return
	if is_player:
		if _masa_hp_tw != null and _masa_hp_tw.is_valid():
			_masa_hp_tw.kill()
		_masa_hp_tw = create_tween()
		_masa_hp_tw.set_ignore_time_scale(true)
		_masa_hp_tw.tween_property(bar, "value", target_val, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		if _enemy_hp_tw != null and _enemy_hp_tw.is_valid():
			_enemy_hp_tw.kill()
		_enemy_hp_tw = create_tween()
		_enemy_hp_tw.set_ignore_time_scale(true)
		_enemy_hp_tw.tween_property(bar, "value", target_val, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _sync_combat_auras() -> void:
	if _masa_mat != null:
		if _player_guard_turns > 0:
			_masa_mat.set_shader_parameter("aura_color", GameState.COLORS["cyan_heal"])
			_masa_mat.set_shader_parameter("aura_amount", 0.92)
		elif GameState.can_use_drain():
			_masa_mat.set_shader_parameter("aura_color", GameState.COLORS["crimson_invert"])
			_masa_mat.set_shader_parameter("aura_amount", 0.72)
		else:
			_masa_mat.set_shader_parameter("aura_amount", 0.0)

	if _enemy_mat != null:
		if _enemy_corrosion_turns > 0:
			_enemy_mat.set_shader_parameter("aura_color", GameState.COLORS["crimson_invert"])
			_enemy_mat.set_shader_parameter("aura_amount", 0.95)
		elif _enemy_buff_turns > 0:
			_enemy_mat.set_shader_parameter("aura_color", GameState.COLORS["gold_emissary"])
			_enemy_mat.set_shader_parameter("aura_amount", 0.88)
		elif _current_intent == EnemyIntent.HEAVY_ATTACK or _current_intent == EnemyIntent.TELEGRAPH_HEAVY:
			_enemy_mat.set_shader_parameter("aura_color", GameState.COLORS["crimson_invert"])
			_enemy_mat.set_shader_parameter("aura_amount", 0.55)
		else:
			_enemy_mat.set_shader_parameter("aura_amount", 0.0)


func _camera_punch_zoom(focus_pos: Vector2, zoom_amt: float, duration: float) -> void:
	if _stage == null:
		return
	var target_offset := focus_pos * (1.0 - zoom_amt)
	var tw := create_tween().set_parallel(true)
	tw.set_ignore_time_scale(true)
	tw.tween_property(_stage, "scale", Vector2.ONE * zoom_amt, duration * 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: Vector2) -> void: _zoom_offset = v, _zoom_offset, target_offset, duration * 0.34).set_ease(Tween.EASE_OUT)
	tw.chain().set_parallel(true)
	tw.tween_property(_stage, "scale", Vector2.ONE, duration * 0.66).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(v: Vector2) -> void: _zoom_offset = v, target_offset, Vector2.ZERO, duration * 0.66).set_ease(Tween.EASE_IN_OUT)


func _spawn_360_erosion_sphere(center_pos: Vector2) -> void:
	# Iconic Chapter 2 expanding 360-degree jagged black-and-crimson Waves of Erosion sphere!
	var sphere := Node2D.new()
	sphere.position = center_pos
	sphere.z_index = 20
	_stage.add_child(sphere)

	var core := Polygon2D.new()
	core.polygon = _jagged_circle(76.0, 28, 12.0)
	core.color = Color(0.043, 0.043, 0.071, 0.84)
	sphere.add_child(core)

	var outer := Line2D.new()
	outer.points = _jagged_circle_closed(80.0, 28, 14.0)
	outer.width = 8.0
	outer.default_color = GameState.COLORS["crimson_invert"]
	sphere.add_child(outer)

	var inner := Line2D.new()
	inner.points = _jagged_circle_closed(62.0, 24, 9.0)
	inner.width = 4.0
	inner.default_color = Color("#0B0B12")
	sphere.add_child(inner)

	sphere.scale = Vector2(0.15, 0.15)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(sphere, "scale", Vector2(10.5, 10.5), 0.44).set_ease(Tween.EASE_OUT)
	tw.tween_property(sphere, "rotation", 0.65, 0.44)
	tw.tween_property(sphere, "modulate:a", 0.0, 0.44).set_delay(0.14)
	tw.chain().tween_callback(sphere.queue_free)


func _spawn_fang_slashes(center_pos: Vector2) -> void:
	for i in 3:
		var slash := Line2D.new()
		var off := float(i - 1) * 32.0
		slash.points = PackedVector2Array([
			center_pos + Vector2(-72, -62 + off),
			center_pos + Vector2(0, off),
			center_pos + Vector2(72, 62 + off),
		])
		slash.width = 7.0
		slash.default_color = GameState.COLORS["crimson_invert"] if i == 1 else GameState.COLORS["ink_light"]
		_stage.add_child(slash)
		var tw := create_tween()
		tw.tween_property(slash, "modulate:a", 0.0, 0.22).set_delay(0.05)
		tw.tween_callback(slash.queue_free)


func _spawn_slash_beam(from_pos: Vector2, to_pos: Vector2, col: Color) -> void:
	var line := Line2D.new()
	line.points = PackedVector2Array([from_pos, to_pos])
	line.width = 7.0
	line.default_color = col
	_stage.add_child(line)
	var tw := create_tween()
	tw.tween_property(line, "width", 0.0, 0.22)
	tw.tween_callback(line.queue_free)


func _spawn_pixel_ring(pos: Vector2, col: Color, target_r: float, dur: float) -> void:
	var ring := Line2D.new()
	ring.points = _ellipse_closed(18.0, 7.0, 20)
	ring.position = pos
	ring.width = 4.0
	ring.default_color = col
	_stage.add_child(ring)
	var factor := target_r / 18.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(factor, factor), dur).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, dur)
	tw.chain().tween_callback(ring.queue_free)


func _spawn_burst(pos: Vector2, col: Color, amount: int) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = amount
	p.lifetime = 0.48
	p.spread = 180.0
	p.gravity = Vector2(0, 120)
	p.initial_velocity_min = 85.0
	p.initial_velocity_max = 260.0
	p.scale_amount_min = 4.0
	p.scale_amount_max = 8.0
	p.color = col
	_stage.add_child(p)
	p.emitting = true
	get_tree().create_timer(0.8).timeout.connect(p.queue_free)


func _spawn_floating_text(pos: Vector2, text_val: String, col: Color, is_crit: bool = false) -> void:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.position = pos - Vector2(150, 0)
	lbl.custom_minimum_size = Vector2(300, 36)
	lbl.pivot_offset = Vector2(150, 18)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_serif(lbl, 22 if is_crit else 17)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.07, 1.0))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.scale = Vector2(0.55, 0.55)
	add_child(lbl)
	var tw := create_tween().set_parallel(true)
	tw.set_ignore_time_scale(true)
	tw.tween_property(lbl, "scale", Vector2(1.18, 1.18) if is_crit else Vector2(1.06, 1.06), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.16).set_delay(0.14).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:y", lbl.position.y - (58.0 if is_crit else 46.0), 0.88).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.35).set_delay(0.52)
	tw.chain().tween_callback(lbl.queue_free)


func _ellipse(rx: float, ry: float, segs: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segs:
		var a := (float(i) / float(segs)) * TAU
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _ellipse_closed(rx: float, ry: float, segs: int) -> PackedVector2Array:
	var pts := _ellipse(rx, ry, segs)
	pts.append(pts[0])
	return pts


func _jagged_circle(r: float, segs: int, amp: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segs:
		var a := (float(i) / float(segs)) * TAU
		var rr := r + (amp if i % 2 == 0 else -amp * 0.55)
		pts.append(Vector2(cos(a) * rr, sin(a) * rr))
	return pts


func _jagged_circle_closed(r: float, segs: int, amp: float) -> PackedVector2Array:
	var pts := _jagged_circle(r, segs, amp)
	pts.append(pts[0])
	return pts
