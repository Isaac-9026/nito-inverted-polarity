extends Node
## Orquestador raiz de NITO // Polaridad Invertida (Capítulos 1 y 2 Completos, 100% 16-Bit Pixel Art).

const TITLE_SCENE := preload("res://scenes/ui/title_screen.tscn")
const DIALOG_SCENE := preload("res://scenes/ui/dialog_box.tscn")
const TOUCH_HUD_SCENE := preload("res://scenes/ui/touch_hud.tscn")
const BATTLE_SCENE := preload("res://scenes/battle/battle_scene.tscn")
const SCREEN_FX_SCRIPT := preload("res://scenes/ui/screen_fx.gd")
const STATUS_OVERLAY_SCRIPT := preload("res://scenes/ui/status_overlay.gd")

const ZONE_SCENES := {
	&"act0_rooftop": preload("res://scenes/zones/zone_act0_rooftop.tscn"),
	&"act1_throne": preload("res://scenes/zones/zone_act1_throne.tscn"),
	&"act2_labyrinth": preload("res://scenes/zones/zone_act2_labyrinth.tscn"),
	&"act3_mimic_hall": preload("res://scenes/zones/zone_act3_mimic_hall.tscn"),
	&"act4_epilogue": preload("res://scenes/zones/zone_act4_epilogue.tscn"),
}

var _world_root: Node2D
var _ui_layer: CanvasLayer
var _screen_fx: Control
var _fade_rect: ColorRect
var _act_banner: Control
var _act_eyebrow_lbl: Label
var _act_title_lbl: Label
var _act_line: ColorRect

var _title_screen: Control
var _dialog_box: Control
var _status_overlay: Control
var _touch_hud: Control
var _battle_scene: Control
var _chapter_end_overlay: Control
var _chapter_tag_label: Label
var _chapter_title_label: Label
var _chapter_quote_label: Label
var _chapter_stats_label: Label
var _chapter_rematch1_btn: Button
var _chapter_rematch2_btn: Button
var _chapter_title_btn: Button
var _current_zone_node: Node2D

var _pending_dialog_cb: Callable
var _transitioning: bool = false
var _defer_zone_intro: bool = false
var _direct_battle_mode: bool = false
var _active_enemy_id: StringName = &"imitador_lv500"


func _ready() -> void:
	_world_root = Node2D.new()
	add_child(_world_root)

	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 10
	add_child(_ui_layer)

	_touch_hud = TOUCH_HUD_SCENE.instantiate() as Control
	_ui_layer.add_child(_touch_hud)

	_status_overlay = Control.new()
	_status_overlay.set_script(STATUS_OVERLAY_SCRIPT)
	_ui_layer.add_child(_status_overlay)

	_dialog_box = DIALOG_SCENE.instantiate() as Control
	_dialog_box.connect("dialog_finished", _on_dialog_finished)
	_dialog_box.connect("line_shown", _on_dialog_line_shown)
	_ui_layer.add_child(_dialog_box)

	_build_chapter_end_overlay()

	_screen_fx = Control.new()
	_screen_fx.set_script(SCREEN_FX_SCRIPT)
	_ui_layer.add_child(_screen_fx)
	_screen_fx.call("register_shake_target", _world_root)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.03, 0.03, 0.05, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_fade_rect)

	_build_act_banner()
	_show_title_screen()


func _build_act_banner() -> void:
	_act_banner = Control.new()
	_act_banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	_act_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_act_banner.modulate.a = 0.0
	_act_banner.visible = false
	_ui_layer.add_child(_act_banner)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_act_banner.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 8)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(vbox)

	_act_eyebrow_lbl = Label.new()
	_act_eyebrow_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_sans(_act_eyebrow_lbl, 13)
	_act_eyebrow_lbl.add_theme_color_override("font_color", GameState.COLORS["gold_emissary"])
	vbox.add_child(_act_eyebrow_lbl)

	_act_line = ColorRect.new()
	_act_line.custom_minimum_size = Vector2(360, 2)
	_act_line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_act_line.color = GameState.COLORS["crimson_invert"]
	vbox.add_child(_act_line)

	_act_title_lbl = Label.new()
	_act_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_serif(_act_title_lbl, 26)
	_act_title_lbl.add_theme_color_override("font_color", GameState.COLORS["ink_light"])
	vbox.add_child(_act_title_lbl)


func _reorder_ui_layers() -> void:
	if is_instance_valid(_battle_scene):
		_ui_layer.move_child(_battle_scene, 0)
	_ui_layer.move_child(_touch_hud, _ui_layer.get_child_count() - 1)
	_ui_layer.move_child(_status_overlay, _ui_layer.get_child_count() - 1)
	_ui_layer.move_child(_dialog_box, _ui_layer.get_child_count() - 1)
	if is_instance_valid(_title_screen):
		_ui_layer.move_child(_title_screen, _ui_layer.get_child_count() - 1)
	_ui_layer.move_child(_chapter_end_overlay, _ui_layer.get_child_count() - 1)
	_ui_layer.move_child(_screen_fx, _ui_layer.get_child_count() - 1)
	_ui_layer.move_child(_fade_rect, _ui_layer.get_child_count() - 1)
	_ui_layer.move_child(_act_banner, _ui_layer.get_child_count() - 1)


func _show_title_screen() -> void:
	_clear_world_and_battle()
	_chapter_end_overlay.visible = false
	_direct_battle_mode = false
	GameState.reset_run()
	_touch_hud.call("set_exploration_mode", false)

	_title_screen = TITLE_SCENE.instantiate() as Control
	_title_screen.connect("start_requested", _on_start_prologue)
	_title_screen.connect("direct_battle_requested", _on_start_direct_battle)
	_ui_layer.add_child(_title_screen)
	_reorder_ui_layers()


func _on_start_prologue() -> void:
	if _transitioning:
		return
	_direct_battle_mode = false
	GameState.input_locked = true
	await _fade_to(1.0, 0.42)
	if is_instance_valid(_title_screen):
		_title_screen.queue_free()
		_title_screen = null
	GameState.reset_run()
	await _transition_to_loaded_zone(&"act0_rooftop", true)


func _on_start_direct_battle(enemy_id: StringName = &"imitador_lv500") -> void:
	if _transitioning:
		return
	_direct_battle_mode = true
	await _fade_to(1.0, 0.36)
	if is_instance_valid(_title_screen):
		_title_screen.queue_free()
		_title_screen = null
	GameState.reset_run()
	GameState.awaken_reversal()
	if enemy_id == &"giant_armor_lv400":
		GameState.awaken_level_150(&"precious_chest")
		GameState.set_zone(&"act4_epilogue")
	else:
		GameState.set_zone(&"act3_mimic_hall")
	_spawn_battle_scene(enemy_id)
	await get_tree().process_frame
	await _fade_to(0.0, 0.44)


func _load_zone(zone_id: StringName) -> void:
	if is_instance_valid(_current_zone_node):
		_current_zone_node.queue_free()
		_current_zone_node = null
	if not ZONE_SCENES.has(zone_id):
		return

	GameState.set_zone(zone_id)
	var zone_inst := (ZONE_SCENES[zone_id] as PackedScene).instantiate() as Node2D
	zone_inst.connect("request_dialog_scene", _on_zone_request_dialog_scene)
	zone_inst.connect("request_dialog_lines", _on_zone_request_dialog_lines)
	zone_inst.connect("request_zone", _on_zone_request_change)
	zone_inst.connect("request_battle", _on_zone_request_battle)
	zone_inst.connect("request_status_card", _on_status_card_requested)
	zone_inst.connect("request_blessing_choice", _on_blessing_choice_requested)
	zone_inst.connect("request_chapter_end", _on_chapter_end_requested)
	_world_root.add_child(zone_inst)
	_current_zone_node = zone_inst
	if is_instance_valid(zone_inst.get("player")):
		zone_inst.get("player").call("snap_camera")
	if not _defer_zone_intro and zone_inst.has_method("on_zone_entered"):
		zone_inst.call_deferred("on_zone_entered")


func _transition_to_loaded_zone(target_zone: StringName, show_card: bool = true) -> void:
	_transitioning = true
	GameState.input_locked = true
	_defer_zone_intro = true
	_load_zone(target_zone)
	_touch_hud.call("set_exploration_mode", true)
	_reorder_ui_layers()
	_defer_zone_intro = false

	# Deja que la nueva cámara y luces se asienten 2 frames mientras la pantalla sigue en negro
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(_current_zone_node) and is_instance_valid(_current_zone_node.get("player")):
		_current_zone_node.get("player").call("snap_camera")

	if show_card:
		await _play_act_banner(target_zone)
	else:
		await get_tree().create_timer(0.14).timeout

	await _fade_to(0.0, 0.52)
	if is_instance_valid(_current_zone_node) and _current_zone_node.has_method("on_zone_entered"):
		_current_zone_node.call("on_zone_entered")


func _play_act_banner(zone_id: StringName) -> void:
	var raw := DialogueDB.get_ui("zone_" + String(zone_id))
	if raw.is_empty():
		await get_tree().create_timer(0.16).timeout
		return
	var parts := raw.split("//")
	if parts.size() >= 2:
		_act_eyebrow_lbl.text = parts[0].strip_edges()
		_act_title_lbl.text = parts[1].strip_edges()
	else:
		_act_eyebrow_lbl.text = "NITO // POLARIDAD INVERTIDA"
		_act_title_lbl.text = raw.strip_edges()

	_act_banner.visible = true
	_act_banner.modulate.a = 0.0
	_act_line.scale.x = 0.15
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_act_banner, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_act_line, "scale:x", 1.0, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw.finished
	await get_tree().create_timer(0.62).timeout
	var tw_out := create_tween()
	tw_out.tween_property(_act_banner, "modulate:a", 0.0, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tw_out.finished
	_act_banner.visible = false


func _on_status_card_requested(mode: StringName) -> void:
	if not is_instance_valid(_status_overlay):
		return
	match mode:
		&"throne":
			_status_overlay.call("show_throne_status")
		&"syndrome":
			_status_overlay.call("show_syndrome_status")
		&"reversal":
			_status_overlay.call("show_reversal_status")
		&"lvl150":
			_status_overlay.call("show_level_150_status")
		&"lvl212":
			_status_overlay.call("show_level_212_status")
		_:
			_status_overlay.call("hide_status")


func _on_blessing_choice_requested(on_chosen: Callable) -> void:
	if is_instance_valid(_status_overlay):
		_status_overlay.call("show_blessing_choice", on_chosen)


func _on_zone_request_change(target_zone: StringName) -> void:
	if _transitioning:
		return
	GameState.input_locked = true
	await _fade_to(1.0, 0.45)
	await _transition_to_loaded_zone(target_zone, true)


func _on_zone_request_dialog_scene(scene_id: StringName, on_complete: Callable) -> void:
	_pending_dialog_cb = on_complete
	_dialog_box.call("show_scene", scene_id)


func _on_zone_request_dialog_lines(lines: Array[Dictionary], on_complete: Callable) -> void:
	_pending_dialog_cb = on_complete
	_dialog_box.call("show_lines", lines)


func _on_dialog_line_shown(idx: int, entry: Dictionary) -> void:
	if is_instance_valid(_current_zone_node) and _current_zone_node.has_method("on_dialog_line"):
		_current_zone_node.call("on_dialog_line", idx, entry)


func _on_dialog_finished() -> void:
	var cb := _pending_dialog_cb
	_pending_dialog_cb = Callable()
	if cb.is_valid():
		cb.call()


func _on_zone_request_battle(enemy_id: StringName) -> void:
	if _transitioning:
		return
	_transitioning = true
	GameState.input_locked = true

	# Transición cinematográfica de encuentro RPG: flash de impacto + zoom de cámara + fundido suave!
	var fx_tag := &"flash_white" if enemy_id == &"giant_armor_lv400" else &"flash_crimson"
	GameState.fx_requested.emit(fx_tag)
	GameState.fx_requested.emit(&"shake")
	if is_instance_valid(_current_zone_node) and is_instance_valid(_current_zone_node.get("player")):
		await _current_zone_node.get("player").call("play_encounter_zoom", 0.42)
	else:
		await get_tree().create_timer(0.28).timeout

	await _fade_to(1.0, 0.36)
	await get_tree().create_timer(0.14).timeout
	_spawn_battle_scene(enemy_id)
	if is_instance_valid(_current_zone_node) and is_instance_valid(_current_zone_node.get("player")):
		_current_zone_node.get("player").call("reset_camera_zoom")
	await get_tree().process_frame
	await _fade_to(0.0, 0.46)


func _spawn_battle_scene(enemy_id: StringName) -> void:
	_active_enemy_id = enemy_id
	_touch_hud.call("set_exploration_mode", false)
	if is_instance_valid(_current_zone_node):
		_current_zone_node.visible = false
	if is_instance_valid(_battle_scene):
		_battle_scene.queue_free()

	_battle_scene = BATTLE_SCENE.instantiate() as Control
	_battle_scene.call("setup_encounter", enemy_id, _dialog_box)
	_battle_scene.connect("victory_completed", _on_battle_victory)
	_battle_scene.connect("rematch_requested", _on_battle_rematch)
	_battle_scene.connect("restart_demo_requested", _on_restart_demo)
	_ui_layer.add_child(_battle_scene)
	_reorder_ui_layers()


func _on_battle_victory(enemy_id: StringName) -> void:
	if _transitioning:
		return
	await get_tree().create_timer(0.22).timeout
	await _fade_to(1.0, 0.48)
	if is_instance_valid(_battle_scene):
		_battle_scene.queue_free()
		_battle_scene = null

	if _direct_battle_mode:
		if enemy_id == &"giant_armor_lv400":
			GameState.awaken_level_212()
			GameState.obtain_holy_staff()
		else:
			GameState.awaken_level_150(&"precious_chest")
		_open_chapter_end_card()
		await _fade_to(0.0, 0.45)
	elif enemy_id == &"giant_armor_lv400" and is_instance_valid(_current_zone_node) and _current_zone_node.has_method("on_giant_armor_defeated"):
		_current_zone_node.visible = true
		_touch_hud.call("set_exploration_mode", true)
		if is_instance_valid(_current_zone_node.get("player")):
			_current_zone_node.get("player").call("reset_camera_zoom")
			_current_zone_node.get("player").call("snap_camera")
		await get_tree().process_frame
		await _fade_to(0.0, 0.50)
		await get_tree().create_timer(0.25).timeout
		_current_zone_node.call("on_giant_armor_defeated")
	else:
		await _transition_to_loaded_zone(&"act4_epilogue", true)


func _on_chapter_end_requested() -> void:
	if _transitioning:
		return
	await _fade_to(1.0, 0.52)
	await get_tree().create_timer(0.20).timeout
	_touch_hud.call("set_exploration_mode", false)
	_open_chapter_end_card()
	await _fade_to(0.0, 0.55)


func _open_chapter_end_card() -> void:
	AudioManager.play_sfx(&"victory", 0.0, -3.0)
	var en := GameState.language == &"en"
	_chapter_tag_label.text = DialogueDB.get_ui("chapter_end_tag")
	_chapter_title_label.text = DialogueDB.get_ui("chapter_end_title")
	_chapter_quote_label.text = DialogueDB.get_ui("chapter_end_quote")
	_chapter_rematch1_btn.text = DialogueDB.get_ui("btn_rematch")
	_chapter_rematch2_btn.text = DialogueDB.get_ui("btn_rematch_2")
	_chapter_title_btn.text = DialogueDB.get_ui("btn_back_title")
	var staff_txt := "[Wrath of the Saints]" if en else "[La Ira de los Santos]"
	_chapter_stats_label.text = (
		("Hidaka Masamune  |  Level: %d  |  Blessing: %s\n"
		+ "Magic Tool: %s  |  Waves of Erosion: %d  |  Buffs Inverted: %d") if en else
		("Hidaka Masamune  |  Nivel: %d  |  Protección: %s\n"
		+ "Herramienta Mágica: %s  |  Olas de Erosión: %d  |  Estados Invertidos: %d")
	) % [
		GameState.player_level,
		GameState.get_blessing_label(),
		staff_txt if GameState.holy_staff_obtained else "—",
		GameState.inversions_used,
		GameState.buffs_inverted,
	]
	_chapter_end_overlay.visible = true
	_reorder_ui_layers()


func _build_chapter_end_overlay() -> void:
	_chapter_end_overlay = Control.new()
	_chapter_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chapter_end_overlay.visible = false
	_ui_layer.add_child(_chapter_end_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.032, 0.052, 0.96)
	_chapter_end_overlay.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chapter_end_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(820, 440)
	var sb := UITheme.make_dark_panel(GameState.COLORS["gold_emissary"], 0, 3)
	sb.content_margin_left = 38
	sb.content_margin_right = 38
	sb.content_margin_top = 32
	sb.content_margin_bottom = 32
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	_chapter_tag_label = Label.new()
	_chapter_tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_sans(_chapter_tag_label, 14)
	_chapter_tag_label.add_theme_color_override("font_color", GameState.COLORS["gold_emissary"])
	vbox.add_child(_chapter_tag_label)

	_chapter_title_label = Label.new()
	_chapter_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_serif(_chapter_title_label, 30)
	_chapter_title_label.add_theme_color_override("font_color", GameState.COLORS["ink_light"])
	vbox.add_child(_chapter_title_label)

	_chapter_quote_label = Label.new()
	_chapter_quote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_sans(_chapter_quote_label, 18)
	_chapter_quote_label.add_theme_color_override("font_color", GameState.COLORS["crimson_invert"].lerp(GameState.COLORS["ink_light"], 0.35))
	vbox.add_child(_chapter_quote_label)

	_chapter_stats_label = Label.new()
	_chapter_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_sans(_chapter_stats_label, 15)
	_chapter_stats_label.add_theme_color_override("font_color", GameState.COLORS["cyan_heal"])
	vbox.add_child(_chapter_stats_label)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(spacer)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	_chapter_rematch1_btn = _make_end_btn("REVANCHA: IMITADOR", GameState.COLORS["gold_emissary"])
	_chapter_rematch1_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_confirm")
		_chapter_end_overlay.visible = false
		_on_start_direct_battle(&"imitador_lv500")
	)
	btn_row.add_child(_chapter_rematch1_btn)

	_chapter_rematch2_btn = _make_end_btn("REVANCHA: ARMADURA", GameState.COLORS["violet_pact"])
	_chapter_rematch2_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_confirm")
		_chapter_end_overlay.visible = false
		_on_start_direct_battle(&"giant_armor_lv400")
	)
	btn_row.add_child(_chapter_rematch2_btn)

	_chapter_title_btn = _make_end_btn("VOLVER AL TÍTULO", GameState.COLORS["crimson_invert"])
	_chapter_title_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_confirm")
		_chapter_end_overlay.visible = false
		_on_restart_demo()
	)
	btn_row.add_child(_chapter_title_btn)


func _make_end_btn(txt: String, accent: Color) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(240, 56)
	UITheme.style_rpg_button(btn, UITheme.variant_from_color(accent), 13, true)
	return btn


func _on_battle_rematch() -> void:
	if is_instance_valid(_battle_scene):
		_battle_scene.call("start_encounter")


func _on_restart_demo() -> void:
	if _transitioning:
		return
	await _fade_to(1.0, 0.24)
	_show_title_screen()
	await _fade_to(0.0, 0.26)


func _clear_world_and_battle() -> void:
	if is_instance_valid(_status_overlay):
		_status_overlay.call("hide_status")
	if is_instance_valid(_current_zone_node):
		_current_zone_node.queue_free()
		_current_zone_node = null
	if is_instance_valid(_battle_scene):
		_battle_scene.queue_free()
		_battle_scene = null
	if is_instance_valid(_title_screen):
		_title_screen.queue_free()
		_title_screen = null


func _fade_to(alpha: float, dur: float) -> void:
	_transitioning = true
	var tw := create_tween()
	var ease_mode := Tween.EASE_IN_OUT if alpha > 0.5 else Tween.EASE_OUT
	tw.tween_property(_fade_rect, "color:a", alpha, dur).set_trans(Tween.TRANS_CUBIC).set_ease(ease_mode)
	await tw.finished
	_transitioning = false
