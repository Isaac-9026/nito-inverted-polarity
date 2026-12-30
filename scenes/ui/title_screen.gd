extends Control
## Pantalla de titulo 16-Bit Dark Seinen Manga: Key Art exclusivo + tipografia pura estilo Castlevania / Blasphemous (cero cajas ni barras laterales).

signal start_requested()
signal direct_battle_requested(enemy_id: StringName)

const COL_INK := Color("#08080C")
const COL_ASH := Color("#7E8699")
const COL_BONE := Color("#EAEEF4")
const COL_MIST := Color("#B8C0D0")
const COL_CRIMSON := Color("#C42438")

var _eyebrow: Label
var _title_main: Label
var _title_sub: Label
var _quote_lbl: Label
var _start_btn: Button
var _battle1_btn: Button
var _battle2_btn: Button
var _lang_btn: Button
var _footer: Label
var _pointer_left: TextureRect
var _active_underline: Control
var _menu_btns: Array[Button] = []
var _focused_btn: Button = null
var _time: float = 0.0


func _ready() -> void:
	_build_visuals()
	GameState.language_changed.connect(_refresh_texts)
	_refresh_texts()
	AudioManager.play_bgm(&"title", 1.4, -14.0)
	_start_btn.grab_focus()
	_focused_btn = _start_btn


func _build_visuals() -> void:
	var bg_col := ColorRect.new()
	bg_col.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_col.color = COL_INK
	add_child(bg_col)

	if ResourceLoader.exists("res://assets/art/backgrounds/bg_title_pixel.png"):
		var bg_tex := TextureRect.new()
		bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bg_tex.texture = load("res://assets/art/backgrounds/bg_title_pixel.png")
		bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_tex.stretch_mode = TextureRect.STRETCH_SCALE
		add_child(bg_tex)

	# Ceniza gris lenta cayendo por el rayo de luz de la catedral abismal
	var light_ash := CPUParticles2D.new()
	light_ash.position = Vector2(310, -10)
	light_ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	light_ash.emission_rect_extents = Vector2(120, 10)
	light_ash.direction = Vector2(0.10, 1.0)
	light_ash.spread = 14.0
	light_ash.gravity = Vector2(0, 6)
	light_ash.initial_velocity_min = 12.0
	light_ash.initial_velocity_max = 30.0
	light_ash.scale_amount_min = 3.0
	light_ash.scale_amount_max = 4.0
	light_ash.lifetime = 9.0
	light_ash.amount = 20
	light_ash.color = Color(0.82, 0.85, 0.91, 0.34)
	add_child(light_ash)

	# Volutas sutiles carmesi elevandose desde la mano derecha de Masamune
	var wisps := CPUParticles2D.new()
	wisps.position = Vector2(432, 520)
	wisps.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	wisps.emission_rect_extents = Vector2(36, 16)
	wisps.direction = Vector2(0.22, -1.0)
	wisps.spread = 24.0
	wisps.gravity = Vector2(0, -10)
	wisps.initial_velocity_min = 14.0
	wisps.initial_velocity_max = 34.0
	wisps.scale_amount_min = 3.0
	wisps.scale_amount_max = 4.0
	wisps.lifetime = 4.5
	wisps.amount = 14
	wisps.color = Color(0.80, 0.16, 0.24, 0.55)
	add_child(wisps)

	# Selector de idioma puramente tipografico en esquina superior derecha
	_lang_btn = Button.new()
	_lang_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_lang_btn.offset_left = -132
	_lang_btn.offset_top = 22
	_lang_btn.offset_right = -28
	_lang_btn.offset_bottom = 52
	_style_pure_text_btn(_lang_btn, 13, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_lang_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_move")
		GameState.toggle_language()
	)
	add_child(_lang_btn)

	# Bloque editorial puro sobre el espacio negro de la derecha (cero cajas ni barras!)
	var right_col := VBoxContainer.new()
	right_col.position = Vector2(688, 132)
	right_col.custom_minimum_size = Vector2(520, 500)
	right_col.add_theme_constant_override("separation", 8)
	add_child(right_col)

	_eyebrow = Label.new()
	UITheme.apply_sans(_eyebrow, 13)
	_eyebrow.add_theme_color_override("font_color", COL_ASH)
	right_col.add_child(_eyebrow)

	_title_main = Label.new()
	_title_main.text = "NITO"
	UITheme.apply_serif(_title_main, 64)
	_title_main.add_theme_color_override("font_color", COL_BONE)
	_title_main.add_theme_color_override("font_shadow_color", Color(0.42, 0.05, 0.11, 0.9))
	_title_main.add_theme_constant_override("shadow_offset_x", 3)
	_title_main.add_theme_constant_override("shadow_offset_y", 3)
	right_col.add_child(_title_main)

	_title_sub = Label.new()
	UITheme.apply_serif(_title_sub, 19)
	_title_sub.add_theme_color_override("font_color", COL_CRIMSON)
	right_col.add_child(_title_sub)

	# Ornamento clasico gotico de 1px con diamante central (estilo Castlevania / Blasphemous)
	var ornament := Control.new()
	ornament.custom_minimum_size = Vector2(460, 14)
	ornament.draw.connect(func() -> void:
		var y := 7.0
		ornament.draw_line(Vector2(0, y), Vector2(216, y), Color(0.42, 0.45, 0.54, 0.7), 1.0)
		ornament.draw_line(Vector2(244, y), Vector2(460, y), Color(0.42, 0.45, 0.54, 0.7), 1.0)
		var dia := PackedVector2Array([Vector2(230, 2), Vector2(236, y), Vector2(230, 12), Vector2(224, y)])
		ornament.draw_colored_polygon(dia, COL_CRIMSON)
		ornament.draw_rect(Rect2(229, 6, 2, 2), COL_BONE)
	)
	right_col.add_child(ornament)

	_quote_lbl = Label.new()
	_quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UITheme.apply_sans(_quote_lbl, 17)
	_quote_lbl.add_theme_color_override("font_color", COL_MIST)
	right_col.add_child(_quote_lbl)

	var menu_spacer := Control.new()
	menu_spacer.custom_minimum_size = Vector2(0, 46)
	right_col.add_child(menu_spacer)

	var btn_col := VBoxContainer.new()
	btn_col.add_theme_constant_override("separation", 16)
	right_col.add_child(btn_col)

	_start_btn = _make_menu_item()
	_start_btn.pressed.connect(_trigger_start)
	btn_col.add_child(_start_btn)

	_battle1_btn = _make_menu_item()
	_battle1_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_confirm")
		direct_battle_requested.emit(&"imitador_lv500")
	)
	btn_col.add_child(_battle1_btn)

	_battle2_btn = _make_menu_item()
	_battle2_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_confirm")
		direct_battle_requested.emit(&"giant_armor_lv400")
	)
	btn_col.add_child(_battle2_btn)

	_menu_btns = [_start_btn, _battle1_btn, _battle2_btn]
	for b in _menu_btns:
		b.focus_entered.connect(func() -> void:
			_focused_btn = b
			AudioManager.play_sfx(&"ui_move", 0.03, -10.0)
			if _active_underline:
				_active_underline.queue_redraw()
		)
		b.mouse_entered.connect(func() -> void:
			_focused_btn = b
			b.grab_focus()
		)

	# Subrayado gotico fino de 1px con puntas de diamante bajo la opcion activa (CERO rectangulos!)
	_active_underline = Control.new()
	_active_underline.size = Vector2(460, 10)
	_active_underline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_active_underline.draw.connect(_draw_active_underline)
	add_child(_active_underline)

	# Puntero pixel gotico (lanza/rombo carmesi-hueso) flotando a la izquierda del texto seleccionado
	_pointer_left = TextureRect.new()
	_pointer_left.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/ui/title_pointer_px.png"):
		_pointer_left.texture = load("res://assets/ui/title_pointer_px.png")
	_pointer_left.custom_minimum_size = Vector2(28, 24)
	_pointer_left.size = Vector2(28, 24)
	_pointer_left.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pointer_left.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pointer_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pointer_left)

	_footer = Label.new()
	_footer.position = Vector2(688, 662)
	_footer.custom_minimum_size = Vector2(540, 26)
	UITheme.apply_sans(_footer, 13)
	_footer.add_theme_color_override("font_color", Color("#586074"))
	add_child(_footer)


func _draw_active_underline() -> void:
	var w := 420.0
	var y := 4.0
	_active_underline.draw_line(Vector2(0, y), Vector2(w, y), Color(0.77, 0.14, 0.22, 0.85), 1.0)
	_active_underline.draw_rect(Rect2(-2, y - 2, 4, 4), COL_BONE)
	_active_underline.draw_rect(Rect2(w - 2, y - 1, 3, 3), COL_CRIMSON)


func _make_menu_item() -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(490, 40)
	_style_pure_text_btn(btn, 16, true, HORIZONTAL_ALIGNMENT_LEFT)
	return btn


func _style_pure_text_btn(btn: Button, font_size: int, use_serif: bool, align: HorizontalAlignment) -> void:
	if use_serif:
		UITheme.apply_serif(btn, font_size)
	else:
		UITheme.apply_sans(btn, font_size)
	btn.alignment = align

	# 100% transparente: CERO cuadros rellenos, CERO rayas laterales de estilo web!
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 36.0 if align == HORIZONTAL_ALIGNMENT_LEFT else 4.0
	empty.content_margin_right = 6.0
	empty.content_margin_top = 4.0
	empty.content_margin_bottom = 6.0

	btn.add_theme_stylebox_override("normal", empty)
	btn.add_theme_stylebox_override("hover", empty)
	btn.add_theme_stylebox_override("focus", empty)
	btn.add_theme_stylebox_override("pressed", empty)
	btn.add_theme_color_override("font_color", COL_ASH)
	btn.add_theme_color_override("font_hover_color", COL_BONE)
	btn.add_theme_color_override("font_focus_color", COL_BONE)
	btn.add_theme_color_override("font_pressed_color", COL_CRIMSON)


func _refresh_texts(_lang: Variant = null) -> void:
	var en := GameState.language == &"en"
	_lang_btn.text = "EN / ES" if en else "ES / EN"
	_eyebrow.text = "CHAPTERS 1 & 2  //  16-BIT RPG DEMO" if en else "CAPÍTULOS 1 Y 2  //  DEMO RPG 16-BIT"
	_title_sub.text = "INVERTED POLARITY" if en else "POLARIDAD INVERTIDA"
	_quote_lbl.text = DialogueDB.get_ui("title_quote")
	_start_btn.text = DialogueDB.get_ui("btn_start_prologue")
	_battle1_btn.text = DialogueDB.get_ui("btn_direct_battle")
	_battle2_btn.text = DialogueDB.get_ui("btn_direct_battle_2", "BOSS 2: GIANT ARMOR LV. 400" if en else "JEFE 2: ARMADURA GIGANTE NV. 400")
	_footer.text = "WASD / Arrows · E / Enter · [T] Touch HUD" if en else "WASD / Flechas · E / Enter · [T] HUD Táctil"


func _process(delta: float) -> void:
	_time += delta
	if is_instance_valid(_focused_btn):
		var gr := _focused_btn.get_global_rect()
		var bob := roundf(sin(_time * 6.0) * 3.0)
		if _pointer_left:
			_pointer_left.global_position = Vector2(gr.position.x + bob, gr.position.y + (gr.size.y * 0.5) - 13.0)
		if _active_underline:
			_active_underline.global_position = Vector2(gr.position.x + 36.0, gr.position.y + gr.size.y - 2.0)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"interact"):
		if _focused_btn == _battle1_btn:
			get_viewport().set_input_as_handled()
			AudioManager.play_sfx(&"ui_confirm")
			direct_battle_requested.emit(&"imitador_lv500")
		elif _focused_btn == _battle2_btn:
			get_viewport().set_input_as_handled()
			AudioManager.play_sfx(&"ui_confirm")
			direct_battle_requested.emit(&"giant_armor_lv400")
		else:
			get_viewport().set_input_as_handled()
			_trigger_start()


func _trigger_start() -> void:
	AudioManager.play_sfx(&"ui_confirm", 0.02, -4.0)
	start_requested.emit()
