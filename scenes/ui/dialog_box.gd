extends Control
## Caja de dialogo 16-Bit Dark Fantasy JRPG: marco 9-slice biselado, cinta flotante de nombre, retrato GBA y ritmo dramatico.

signal dialog_finished()
signal line_shown(line_index: int, entry: Dictionary)

const PORTRAIT_PATHS := {
	"masamune_school": "res://assets/art/portraits/masamune_school.png",
	"masamune_inverted": "res://assets/art/portraits/masamune_inverted.png",
	"aries_rage": "res://assets/art/portraits/aries_rage.png",
	"johannes": "res://assets/art/portraits/johannes.png",
	"saeki": "res://assets/art/portraits/saeki.png",
}

var _portraits: Dictionary = {}

var _panel: PanelContainer
var _nameplate_panel: PanelContainer
var _hbox: HBoxContainer
var _portrait_frame: PanelContainer
var _portrait_tex: TextureRect
var _portrait_sigil: Control
var _content_vbox: VBoxContainer
var _speaker_label: Label
var _mood_tag: Label
var _skip_btn: Button
var _hint_label: Label
var _text_label: RichTextLabel
var _continue_arrow: Label

var _queue: Array[Dictionary] = []
var _line_idx: int = -1
var _current_entry: Dictionary = {}
var _plain_text: String = ""
var _shown_chars: int = 0
var _char_accum: float = 0.0
var _pause_timer: float = 0.0
var _chars_per_sec: float = 38.0
var _blip_counter: int = 0
var _typing: bool = false
var _active: bool = false
var _anim_time: float = 0.0


func _ready() -> void:
	visible = false
	for k in PORTRAIT_PATHS.keys():
		var p: String = PORTRAIT_PATHS[k]
		if ResourceLoader.exists(p):
			_portraits[k] = load(p)
	_build_ui()
	GameState.language_changed.connect(_refresh_static_labels)


func _build_ui() -> void:
	var outer := Control.new()
	outer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	outer.offset_top = -226
	outer.offset_bottom = -14
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(outer)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.offset_top = 24
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_right", 44)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(margin)

	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"iron", false, 18, 14))
	_panel.gui_input.connect(_on_panel_gui_input)
	margin.add_child(_panel)

	# Cinta flotante JRPG de Nombre en el borde superior izquierdo del dialogo!
	_nameplate_panel = PanelContainer.new()
	_nameplate_panel.position = Vector2(68, 4)
	_nameplate_panel.custom_minimum_size = Vector2(280, 36)
	_nameplate_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nameplate_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"gold", false, 14, 5))
	outer.add_child(_nameplate_panel)

	var np_row := HBoxContainer.new()
	np_row.add_theme_constant_override("separation", 10)
	_nameplate_panel.add_child(np_row)

	_speaker_label = Label.new()
	UITheme.apply_serif(_speaker_label, 16)
	np_row.add_child(_speaker_label)

	_mood_tag = Label.new()
	UITheme.apply_sans(_mood_tag, 12)
	_mood_tag.add_theme_color_override("font_color", GameState.COLORS["ink_muted"])
	np_row.add_child(_mood_tag)

	_hbox = HBoxContainer.new()
	_hbox.add_theme_constant_override("separation", 18)
	_panel.add_child(_hbox)

	# Marco 9-slice remachado de retrato GBA (128x128 exacto 2x)
	_portrait_frame = PanelContainer.new()
	_portrait_frame.custom_minimum_size = Vector2(142, 142)
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_portrait_frame.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"gold", false, 7, 7))
	_hbox.add_child(_portrait_frame)

	var portrait_stack := Control.new()
	portrait_stack.custom_minimum_size = Vector2(128, 128)
	portrait_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_child(portrait_stack)

	_portrait_tex = TextureRect.new()
	_portrait_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_portrait_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_portrait_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_stack.add_child(_portrait_tex)

	_portrait_sigil = Control.new()
	_portrait_sigil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_portrait_sigil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_sigil.draw.connect(_draw_sigil)
	portrait_stack.add_child(_portrait_sigil)

	_content_vbox = VBoxContainer.new()
	_content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_vbox.add_theme_constant_override("separation", 4)
	_hbox.add_child(_content_vbox)

	var top_bar := HBoxContainer.new()
	top_bar.alignment = BoxContainer.ALIGNMENT_END
	top_bar.add_theme_constant_override("separation", 10)
	_content_vbox.add_child(top_bar)

	_hint_label = Label.new()
	UITheme.apply_sans(_hint_label, 12)
	_hint_label.add_theme_color_override("font_color", GameState.COLORS["ink_muted"])
	top_bar.add_child(_hint_label)

	_skip_btn = Button.new()
	_skip_btn.custom_minimum_size = Vector2(102, 28)
	UITheme.style_rpg_button(_skip_btn, &"iron", 11, false)
	_skip_btn.pressed.connect(_skip_all)
	top_bar.add_child(_skip_btn)

	_text_label = RichTextLabel.new()
	_text_label.bbcode_enabled = true
	_text_label.fit_content = true
	_text_label.scroll_active = false
	_text_label.custom_minimum_size = Vector2(0, 84)
	UITheme.apply_sans(_text_label, 20)
	_text_label.add_theme_color_override("default_color", GameState.COLORS["ink_light"])
	_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_vbox.add_child(_text_label)

	_continue_arrow = Label.new()
	_continue_arrow.text = "▼"
	_continue_arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UITheme.apply_serif(_continue_arrow, 13)
	_continue_arrow.add_theme_color_override("font_color", GameState.COLORS["gold_emissary"])
	_continue_arrow.visible = false
	_content_vbox.add_child(_continue_arrow)

	_refresh_static_labels()


func _refresh_static_labels(_lang: Variant = null) -> void:
	if _hint_label:
		_hint_label.text = DialogueDB.get_ui("dialog_hint", "[E / CLIC]")
	if _skip_btn:
		_skip_btn.text = DialogueDB.get_ui("skip_scene", "SALTAR >>")


func is_active() -> bool:
	return _active


func show_scene(scene_id: StringName) -> void:
	show_lines(DialogueDB.get_scene_lines(scene_id))


func show_lines(lines: Array[Dictionary]) -> void:
	if lines.is_empty():
		dialog_finished.emit()
		return
	_queue = lines.duplicate(true)
	_line_idx = -1
	_active = true
	visible = true
	GameState.input_locked = true
	_advance_line()


func _process(delta: float) -> void:
	if not _active:
		return
	_anim_time += delta
	if _portrait_sigil.visible:
		_portrait_sigil.queue_redraw()

	var mood: String = _current_entry.get("mood", "cold")
	if _portrait_tex.visible and (mood == "agony" or mood == "inverted" or mood == "mocking"):
		var amp := 2.2 if mood == "agony" else 1.2
		_portrait_tex.position = Vector2(roundf(randf_range(-amp, amp)), roundf(randf_range(-amp, amp)))
	else:
		_portrait_tex.position = Vector2.ZERO

	if _typing:
		_continue_arrow.visible = false
		if _pause_timer > 0.0:
			_pause_timer -= delta
			return
		_char_accum += _chars_per_sec * delta
		var total := _text_label.get_total_character_count()
		while _char_accum >= 1.0 and _shown_chars < total:
			_char_accum -= 1.0
			_shown_chars += 1
			_text_label.visible_characters = _shown_chars
			if _shown_chars - 1 < _plain_text.length():
				var ch := _plain_text.substr(_shown_chars - 1, 1)
				if ch != " " and ch != "\n":
					_blip_counter += 1
					if _blip_counter % 3 == 1:
						AudioManager.play_voice_blip(_current_entry.get("speaker", ""), mood)
				if ch == "." or ch == "!" or ch == "?" or ch == "…":
					_pause_timer = 0.20 if (ch == "." and _shown_chars >= 2 and _plain_text.substr(_shown_chars - 2, 1) == ".") else 0.14
					break
				elif ch == "—":
					_pause_timer = 0.22
					break
				elif ch == "," or ch == ":":
					_pause_timer = 0.07
					break
		if _shown_chars >= total:
			_text_label.visible_characters = -1
			_typing = false
			_continue_arrow.visible = true
	else:
		_continue_arrow.visible = true
		_continue_arrow.modulate.a = 0.45 + 0.55 * absf(sin(_anim_time * 4.5))


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		_handle_advance_input()


func _on_panel_gui_input(event: InputEvent) -> void:
	if not _active:
		return
	if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed):
		_handle_advance_input()


func _handle_advance_input() -> void:
	if _typing:
		_text_label.visible_characters = -1
		_typing = false
		_pause_timer = 0.0
		_continue_arrow.visible = true
		AudioManager.play_sfx(&"ui_move", 0.02, -10.0)
	else:
		AudioManager.play_sfx(&"ui_confirm", 0.03, -7.0)
		_advance_line()


func _skip_all() -> void:
	if not _active:
		return
	AudioManager.play_sfx(&"ui_confirm", 0.02, -7.0)
	_queue.clear()
	_close()
	dialog_finished.emit()


func _advance_line() -> void:
	if _queue.is_empty():
		_close()
		dialog_finished.emit()
		return
	_line_idx += 1
	_current_entry = _queue.pop_front()
	_apply_entry(_current_entry)
	_plain_text = _text_label.get_parsed_text()
	_shown_chars = 0
	_char_accum = 0.0
	_pause_timer = 0.08
	_blip_counter = 0
	_text_label.visible_characters = 0
	_continue_arrow.visible = false
	_typing = true
	line_shown.emit(_line_idx, _current_entry)


func _apply_entry(entry: Dictionary) -> void:
	var speaker: String = entry.get("speaker", "")
	var mood: String = entry.get("mood", "cold")
	var side: String = entry.get("side", "left")
	var col := _resolve_speaker_color(speaker, mood)
	var variant := _resolve_frame_variant(speaker, mood)

	match mood:
		"hollow", "eerie":
			_chars_per_sec = 28.0
		"cold":
			_chars_per_sec = 38.0
		"agony", "inverted", "mocking":
			_chars_per_sec = 46.0
		"system":
			_chars_per_sec = 54.0
		_:
			_chars_per_sec = 38.0

	_speaker_label.text = speaker
	_speaker_label.add_theme_color_override("font_color", col)
	_mood_tag.text = _format_mood_tag(mood)
	_text_label.text = entry.get("text", "")

	if side == "right":
		_hbox.move_child(_portrait_frame, 1)
	else:
		_hbox.move_child(_portrait_frame, 0)

	# Marco 9-slice dinamico acorde al tono dramatico!
	_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(variant, false, 18, 14))
	_nameplate_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(variant, false, 14, 5))
	_portrait_frame.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(variant, false, 7, 7))

	var tex := _pick_portrait_texture(speaker, mood)
	if tex != null:
		_portrait_tex.texture = tex
		_portrait_tex.visible = true
		_portrait_sigil.visible = false
		_portrait_tex.modulate = Color(1.18, 0.72, 0.76, 1.0) if mood == "agony" else Color.WHITE
	else:
		_portrait_tex.visible = false
		_portrait_sigil.visible = true
		_portrait_sigil.queue_redraw()

	var bgm_cue: String = entry.get("bgm", "")
	if bgm_cue == "silence":
		AudioManager.stop_bgm(0.55)
	elif bgm_cue == "duck":
		AudioManager.duck_bgm(-26.0, 0.45)

	var sfx_id: String = entry.get("sfx", "")
	if sfx_id != "" and sfx_id != "none":
		AudioManager.play_sfx(StringName(sfx_id), 0.03, -5.0)

	var fx_id: String = entry.get("fx", "none")
	if fx_id != "" and fx_id != "none":
		GameState.fx_requested.emit(StringName(fx_id))


func _resolve_frame_variant(speaker: String, mood: String) -> StringName:
	if mood == "inverted" or mood == "agony":
		return &"crimson"
	if speaker.begins_with("SISTEMA") or speaker.begins_with("SYSTEM"):
		return &"cyan"
	if speaker.begins_with("VOZ") or speaker.begins_with("VOICE"):
		return &"violet"
	if speaker.contains("ARIES") or speaker.contains("PRINCESA"):
		return &"crimson" if mood == "mocking" else &"gold"
	if speaker.contains("JOHANNES") or speaker.contains("SAEKI"):
		return &"gold"
	return &"iron"


func _pick_portrait_texture(speaker: String, mood: String) -> Texture2D:
	if speaker.begins_with("SISTEMA") or speaker.begins_with("VOZ") or speaker.begins_with("SYSTEM") or speaker.begins_with("VOICE"):
		return null
	if speaker.contains("ARIES") or speaker.contains("PRINCESA"):
		return _portraits.get("aries_rage", null)
	if speaker.contains("JOHANNES"):
		return _portraits.get("johannes", null)
	if speaker.contains("SAEKI"):
		return _portraits.get("saeki", null)
	if mood == "inverted" and _portraits.has("masamune_inverted"):
		return _portraits["masamune_inverted"]
	if _portraits.has("masamune_school"):
		return _portraits["masamune_school"]
	return null


func _resolve_speaker_color(speaker: String, mood: String) -> Color:
	if mood == "inverted":
		return GameState.COLORS["crimson_invert"]
	if speaker.begins_with("SISTEMA") or speaker.begins_with("SYSTEM"):
		return GameState.COLORS["cyan_heal"]
	if speaker.begins_with("VOZ") or speaker.begins_with("VOICE"):
		return GameState.COLORS["violet_pact"]
	if speaker.contains("JOHANNES") or speaker.contains("ARIES") or speaker.contains("PRINCESA"):
		return GameState.COLORS["gold_emissary"]
	if speaker.contains("SAEKI"):
		return Color("#EAC262")
	return GameState.COLORS["ink_light"]


func _format_mood_tag(mood: String) -> String:
	var en := GameState.language == &"en"
	match mood:
		"hollow":
			return "· HOLLOW" if en else "· VACÍO"
		"agony":
			return "· AGONY" if en else "· AGONÍA"
		"cold":
			return "· COLD" if en else "· FRÍO"
		"inverted":
			return "· REVERSAL" if en else "· REVERSIÓN"
		"mocking":
			return "· CONTEMPT" if en else "· DESPRECIO"
		"eerie":
			return "· ABYSS" if en else "· ABISMO"
		"system":
			return "· SYSTEM" if en else "· SISTEMA"
		_:
			return ""


func _draw_sigil() -> void:
	var c := _portrait_sigil
	var mid := c.size * 0.5
	var speaker: String = _current_entry.get("speaker", "")
	var mood: String = _current_entry.get("mood", "system")
	var accent := _resolve_speaker_color(speaker, mood)
	var pulse := sin(_anim_time * 3.5)

	c.draw_rect(Rect2(mid - Vector2(44, 44), Vector2(88, 88)), Color(accent.r, accent.g, accent.b, 0.10))
	if speaker.begins_with("VOZ") or speaker.begins_with("VOICE"):
		for r_i in 3:
			var s := 20.0 + float(r_i) * 14.0 + floorf(pulse * 2.0)
			c.draw_rect(Rect2(mid - Vector2(s, s), Vector2(s * 2.0, s * 2.0)), Color(accent.r, accent.g, accent.b, 0.75 - r_i * 0.2), false, 2.0)
		var eye := PackedVector2Array([mid + Vector2(-24, 0), mid + Vector2(0, -10), mid + Vector2(24, 0), mid + Vector2(0, 10)])
		c.draw_colored_polygon(eye, accent)
		c.draw_rect(Rect2(mid - Vector2(4, 4), Vector2(8, 8)), GameState.COLORS["bg_dark"])
	else:
		var pts := PackedVector2Array()
		for i in 7:
			var a := (float(i) / 6.0) * TAU + _anim_time * 0.45
			pts.append(mid + Vector2(cos(a), sin(a)) * 34.0)
		c.draw_polyline(pts, accent, 2.0, false)
		c.draw_rect(Rect2(mid - Vector2(10, 10), Vector2(20, 20)), accent, false, 2.0)
		c.draw_rect(Rect2(mid - Vector2(4, 4), Vector2(8, 8)), accent)


func _close() -> void:
	_active = false
	_typing = false
	visible = false
	GameState.input_locked = false
