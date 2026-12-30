extends Control
## Ventanas canonicas de "Estado" estilo grimorio 16-bit (con retrato GBA de Masamune integrado como en el manga!).

var _backdrop: ColorRect
var _center: CenterContainer

var _status_card: PanelContainer
var _portrait_frame: PanelContainer
var _portrait_tex: TextureRect
var _header_lbl: Label
var _sub_lbl: Label
var _left_rtl: RichTextLabel
var _right_rtl: RichTextLabel

var _syndrome_card: PanelContainer
var _s_lvl: Label
var _s_title: Label
var _s_desc: Label

var _blessing_card: PanelContainer
var _b_title: Label
var _b_sub: Label
var _b_btns: Array[Button] = []
var _blessing_cb: Callable


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_ui()


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.02, 0.022, 0.036, 0.62)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)

	_center = CenterContainer.new()
	_center.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_center.offset_top = 56
	_center.offset_bottom = 486
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_center)

	# 1. Ventana de Estado fiel al manga (Retrato GBA izq + 2 columnas de estadisticas)
	_status_card = PanelContainer.new()
	_status_card.custom_minimum_size = Vector2(840, 316)
	_status_card.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"cyan", false, 24, 18))
	_status_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_card.visible = false
	_center.add_child(_status_card)

	var tvbox := VBoxContainer.new()
	tvbox.add_theme_constant_override("separation", 8)
	_status_card.add_child(tvbox)

	_header_lbl = Label.new()
	_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_serif(_header_lbl, 20)
	_header_lbl.add_theme_color_override("font_color", GameState.COLORS["cyan_heal"])
	tvbox.add_child(_header_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_sans(_sub_lbl, 14)
	_sub_lbl.add_theme_color_override("font_color", GameState.COLORS["gold_emissary"])
	tvbox.add_child(_sub_lbl)

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 2)
	div.color = GameState.COLORS["gold_emissary"].darkened(0.35)
	tvbox.add_child(div)

	var body_row := HBoxContainer.new()
	body_row.add_theme_constant_override("separation", 22)
	tvbox.add_child(body_row)

	# Retrato GBA de Masamune dentro de la tarjeta de Estado (como en pag. 8 y Cap. 2 Nv. 212!)
	_portrait_frame = PanelContainer.new()
	_portrait_frame.custom_minimum_size = Vector2(142, 142)
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_portrait_frame.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"gold", false, 7, 7))
	body_row.add_child(_portrait_frame)

	_portrait_tex = TextureRect.new()
	_portrait_tex.custom_minimum_size = Vector2(128, 128)
	_portrait_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_tex.stretch_mode = TextureRect.STRETCH_SCALE
	if ResourceLoader.exists("res://assets/art/portraits/masamune_school.png"):
		_portrait_tex.texture = load("res://assets/art/portraits/masamune_school.png")
	_portrait_frame.add_child(_portrait_tex)

	_left_rtl = RichTextLabel.new()
	_left_rtl.bbcode_enabled = true
	_left_rtl.fit_content = true
	_left_rtl.scroll_active = false
	_left_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_sans(_left_rtl, 16)
	_left_rtl.add_theme_color_override("default_color", GameState.COLORS["ink_light"])
	body_row.add_child(_left_rtl)

	_right_rtl = RichTextLabel.new()
	_right_rtl.bbcode_enabled = true
	_right_rtl.fit_content = true
	_right_rtl.scroll_active = false
	_right_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_sans(_right_rtl, 16)
	_right_rtl.add_theme_color_override("default_color", GameState.COLORS["ink_light"])
	body_row.add_child(_right_rtl)

	# 2. Tarjeta negra del Sindrome (Cap. 1 pag. 15)
	_syndrome_card = PanelContainer.new()
	_syndrome_card.custom_minimum_size = Vector2(740, 232)
	_syndrome_card.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"violet", false, 26, 20))
	_syndrome_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_syndrome_card.visible = false
	_center.add_child(_syndrome_card)

	var svbox := VBoxContainer.new()
	svbox.alignment = BoxContainer.ALIGNMENT_CENTER
	svbox.add_theme_constant_override("separation", 10)
	_syndrome_card.add_child(svbox)

	_s_lvl = Label.new()
	_s_lvl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_serif(_s_lvl, 24)
	_s_lvl.add_theme_color_override("font_color", GameState.COLORS["ink_light"])
	svbox.add_child(_s_lvl)

	_s_title = Label.new()
	_s_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_sans(_s_title, 19)
	_s_title.add_theme_color_override("font_color", GameState.COLORS["violet_pact"].lightened(0.18))
	svbox.add_child(_s_title)

	var desc_panel := PanelContainer.new()
	desc_panel.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"iron", false, 16, 10))
	svbox.add_child(desc_panel)

	_s_desc = Label.new()
	_s_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_s_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UITheme.apply_sans(_s_desc, 17)
	_s_desc.add_theme_color_override("font_color", GameState.COLORS["ink_light"])
	desc_panel.add_child(_s_desc)

	# 3. Modal interactivo: PROTECCIÓN DIVINA DE LOS DIOSES (Cap. 2)
	_blessing_card = PanelContainer.new()
	_blessing_card.custom_minimum_size = Vector2(780, 365)
	_blessing_card.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(&"gold", false, 26, 22))
	_blessing_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_blessing_card.visible = false
	_center.add_child(_blessing_card)

	var bvbox := VBoxContainer.new()
	bvbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bvbox.add_theme_constant_override("separation", 12)
	_blessing_card.add_child(bvbox)

	_b_title = Label.new()
	_b_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_serif(_b_title, 20)
	_b_title.add_theme_color_override("font_color", GameState.COLORS["gold_emissary"])
	bvbox.add_child(_b_title)

	_b_sub = Label.new()
	_b_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_b_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UITheme.apply_sans(_b_sub, 16)
	_b_sub.add_theme_color_override("font_color", GameState.COLORS["ink_light"])
	bvbox.add_child(_b_sub)

	var ids: Array[StringName] = [&"camouflage", &"precious_chest", &"recovery_med"]
	var variants: Array[StringName] = [&"violet", &"gold", &"cyan"]
	for i in 3:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 62)
		UITheme.style_rpg_button(btn, variants[i], 16, false)
		var bid := ids[i]
		btn.pressed.connect(func() -> void: _on_blessing_picked(bid))
		bvbox.add_child(btn)
		_b_btns.append(btn)


func _set_card_theme(variant: StringName, header_col: Color, inverted_portrait: bool = false) -> void:
	_status_card.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(variant, false, 24, 18))
	_portrait_frame.add_theme_stylebox_override("panel", UITheme.make_rpg_frame(variant, false, 7, 7))
	_header_lbl.add_theme_color_override("font_color", header_col)
	var ppath := "res://assets/art/portraits/masamune_inverted.png" if inverted_portrait else "res://assets/art/portraits/masamune_school.png"
	if ResourceLoader.exists(ppath):
		_portrait_tex.texture = load(ppath)


func show_throne_status() -> void:
	var en := GameState.language == &"en"
	_set_card_theme(&"cyan", GameState.COLORS["cyan_heal"], false)
	_header_lbl.text = "STATUS // HIDAKA MASAMUNE" if en else "ESTADO // HIDAKA MASAMUNE"
	_sub_lbl.text = "GREYBURK SUMMONING APPRAISAL" if en else "EVALUACIÓN DE INVOCACIÓN — GREYBURK"
	_left_rtl.text = (
		"[color=#8E9AB6]Level:[/color] 1\n"
		+ "[color=#8E9AB6]Race:[/color] Human\n"
		+ "[color=#8E9AB6]HP (Vita):[/color] 60 / 60\n"
		+ "[color=#8E9AB6]Mana:[/color] 50 / 50\n"
		+ "[color=#8E9AB6]All Base Stats:[/color] 10"
	) if en else (
		"[color=#8E9AB6]Nivel:[/color] 1\n"
		+ "[color=#8E9AB6]Raza:[/color] Humano\n"
		+ "[color=#8E9AB6]Vita:[/color] 60 / 60\n"
		+ "[color=#8E9AB6]Maná:[/color] 50 / 50\n"
		+ "[color=#8E9AB6]Todas las Estadísticas:[/color] 10"
	)
	_right_rtl.text = (
		"[color=#8E9AB6]Occupation:[/color] [color=#44D8CC]Healer[/color]\n"
		+ "[color=#8E9AB6]Title:[/color] [color=#A26EEC]Reincarnated[/color]\n"
		+ "[color=#8E9AB6]Unique Skill:[/color]\nDivine Protection of the Gods\n"
		+ "[color=#8E9AB6]Magic Skill:[/color] [color=#44D8CC]Heal[/color]"
	) if en else (
		"[color=#8E9AB6]Ocupación:[/color] [color=#44D8CC]Curador[/color]\n"
		+ "[color=#8E9AB6]Título:[/color] [color=#A26EEC]Reencarnado[/color]\n"
		+ "[color=#8E9AB6]Habilidad Única:[/color]\nProtección Divina de los Dioses\n"
		+ "[color=#8E9AB6]Técnica Mágica:[/color] [color=#44D8CC]Sanar[/color]"
	)
	_show_only(_status_card, false)


func show_syndrome_status() -> void:
	var en := GameState.language == &"en"
	_s_lvl.text = "LV  1"
	_s_title.text = (
		"«Status» Foreign World Obsession Syndrome" if en
		else "«Estado» Síndrome de Obsesión por Otro Mundo"
	)
	_s_desc.text = (
		"The disorder afflicting someone who has longed desperately for a new world." if en
		else "El desorden que padece alguien que ha anhelado tanto un nuevo mundo."
	)
	_show_only(_syndrome_card, false)


func show_reversal_status() -> void:
	var en := GameState.language == &"en"
	_set_card_theme(&"crimson", GameState.COLORS["crimson_invert"], true)
	_header_lbl.text = "UNIQUE SKILL AWAKENED!" if en else "¡HABILIDAD ÚNICA DESPERTADA!"
	_sub_lbl.text = "SECRET MEDICINE OF THE GOD OF VENGEANCE" if en else "MEDICINA SECRETA DEL DIOS DE LA VENGANZA"
	_left_rtl.text = (
		"[color=#8E9AB6]Hidaka Masamune:[/color] Lv. 1\n"
		+ "[color=#8E9AB6]HP (Vita):[/color] [color=#EC4866]42 / 60[/color]\n"
		+ "[color=#8E9AB6]Mana:[/color] 38 / 50\n"
		+ "[color=#8E9AB6]Unique Skill:[/color]\n[color=#EC4866]Malice of the God of Vengeance[/color]"
	) if en else (
		"[color=#8E9AB6]Hidaka Masamune:[/color] Nv. 1\n"
		+ "[color=#8E9AB6]Vita:[/color] [color=#EC4866]42 / 60[/color]\n"
		+ "[color=#8E9AB6]Maná:[/color] 38 / 50\n"
		+ "[color=#8E9AB6]Habilidad Única:[/color]\n[color=#EC4866]Malicia del Dios de la Venganza[/color]"
	)
	_right_rtl.text = (
		"[color=#8E9AB6]Unlocked Art:[/color]\n[color=#EC4866]Malicious Reversal (Advanced)[/color]\n"
		+ "[color=#8E9AB6]Inversion Rule:[/color]\nReverses recovery into decay.\n"
		+ "[color=#44D8CC]Heal[/color] → [color=#EC4866]Waves of Erosion (360°)[/color]"
	) if en else (
		"[color=#8E9AB6]Arte Desbloqueada:[/color]\n[color=#EC4866]Reversión Maliciosa (Avanzada)[/color]\n"
		+ "[color=#8E9AB6]Efecto:[/color]\nInvierte la sanación en corrosión.\n"
		+ "[color=#44D8CC]Sanación[/color] → [color=#EC4866]Olas de Erosión (360°)[/color]"
	)
	_show_only(_status_card, false)


func show_level_150_status() -> void:
	var en := GameState.language == &"en"
	_set_card_theme(&"gold", GameState.COLORS["gold_emissary"], false)
	_header_lbl.text = "LEVEL UP!!  LV. 1  →  LV. 150" if en else "¡¡SUBIDA DE NIVEL!!  NV. 1  →  NV. 150"
	_sub_lbl.text = "CONQUERED: IMITATOR (MIMIC LV. 500)" if en else "CONQUISTADO: IMITADOR (MIMIC NV. 500)"
	_left_rtl.text = (
		"[color=#8E9AB6]Name:[/color] Hidaka Masamune\n"
		+ "[color=#8E9AB6]Level:[/color] [color=#EAC262]150[/color]\n"
		+ "[color=#8E9AB6]HP (Vita):[/color] [color=#44D8CC]9000 / 9000[/color]\n"
		+ "[color=#8E9AB6]Mana:[/color] [color=#44D8CC]7500 / 7500[/color]\n"
		+ "[color=#8E9AB6]All Stats:[/color] 1500"
	) if en else (
		"[color=#8E9AB6]Nombre:[/color] Hidaka Masamune\n"
		+ "[color=#8E9AB6]Nivel:[/color] [color=#EAC262]150[/color]\n"
		+ "[color=#8E9AB6]Vita:[/color] [color=#44D8CC]9000 / 9000[/color]\n"
		+ "[color=#8E9AB6]Maná:[/color] [color=#44D8CC]7500 / 7500[/color]\n"
		+ "[color=#8E9AB6]Todas las Stats:[/color] 1500"
	)
	_right_rtl.text = (
		"[color=#8E9AB6]Divine Blessing:[/color]\n[color=#EAC262]%s[/color]\n"
		+ "[color=#8E9AB6]Magic Skills:[/color]\n[color=#44D8CC]Heal Lv. MAX[/color]\n"
		+ "[color=#44D8CC]Enhance Defense[/color] / [color=#EC4866]Waves of Erosion[/color]"
	) % GameState.get_blessing_label() if en else (
		"[color=#8E9AB6]Protección Divina:[/color]\n[color=#EAC262]%s[/color]\n"
		+ "[color=#8E9AB6]Técnicas Mágicas:[/color]\n[color=#44D8CC]Sanación Nv. MÁX[/color]\n"
		+ "[color=#44D8CC]Mejorar Defensa[/color] / [color=#EC4866]Olas de Erosión[/color]"
	) % GameState.get_blessing_label()
	_show_only(_status_card, false)


func show_level_212_status() -> void:
	var en := GameState.language == &"en"
	_set_card_theme(&"gold", GameState.COLORS["gold_emissary"], true)
	_header_lbl.text = "LEVEL UP!!  LV. 150  →  LV. 212" if en else "¡¡SUBIDA DE NIVEL!!  NV. 150  →  NV. 212"
	_sub_lbl.text = "CONQUERED: MIMIC \"THE GIANT ARMOR\" (LV. 400)" if en else "CONQUISTADO: IMITA «LA ARMADURA GIGANTE» (NV. 400)"
	_left_rtl.text = (
		"[color=#8E9AB6]Name:[/color] Hidaka Masamune\n"
		+ "[color=#8E9AB6]Level:[/color] [color=#EAC262]212[/color]\n"
		+ "[color=#8E9AB6]HP (Vita):[/color] [color=#44D8CC]12720 / 12720[/color]\n"
		+ "[color=#8E9AB6]Mana:[/color] [color=#44D8CC]10600 / 10600[/color]\n"
		+ "[color=#8E9AB6]All Base Stats:[/color] 2120"
	) if en else (
		"[color=#8E9AB6]Nombre:[/color] Hidaka Masamune\n"
		+ "[color=#8E9AB6]Nivel:[/color] [color=#EAC262]212[/color]\n"
		+ "[color=#8E9AB6]Vita:[/color] [color=#44D8CC]12720 / 12720[/color]\n"
		+ "[color=#8E9AB6]Maná:[/color] [color=#44D8CC]10600 / 10600[/color]\n"
		+ "[color=#8E9AB6]Todas las Stats:[/color] 2120"
	)
	_right_rtl.text = (
		"[color=#8E9AB6]Rare Skill Received:[/color]\n[color=#A26EEC]Imitation of Life[/color] (Forge Status)\n"
		+ "[color=#8E9AB6]Loot Drops:[/color]\nHigh-Grade Knight Greatsword & Shield\n"
		+ "[color=#8E9AB6]Magic Tool Ahead:[/color] [color=#EAC262][Wrath of the Saints][/color]"
	) if en else (
		"[color=#8E9AB6]Habilidad Rara Recibida:[/color]\n[color=#A26EEC]Imitación de la Vida[/color] (Falsificar Estado)\n"
		+ "[color=#8E9AB6]Botín:[/color]\nGran Espada y Gran Escudo de Caballero\n"
		+ "[color=#8E9AB6]En el Santuario:[/color] [color=#EAC262][La Ira de los Santos][/color]"
	)
	_show_only(_status_card, false)


func show_blessing_choice(on_chosen: Callable) -> void:
	_blessing_cb = on_chosen
	var en := GameState.language == &"en"
	_b_title.text = "DIVINE PROTECTION OF THE GODS" if en else "PROTECCIÓN DIVINA DE LOS DIOSES"
	_b_sub.text = (
		"Choose one divine reward for conquering the Lv. 500 Imitator:" if en
		else "Elige una recompensa divina por conquistar al Imitador Nv. 500:"
	)
	if en:
		_b_btns[0].text = "[Camouflage]  —  Conceal your presence & status from enemies"
		_b_btns[1].text = "[A Precious Chest]  —  Infinite spatial storage (Canon Choice)"
		_b_btns[2].text = "[Recovery Medicine]  —  High-grade emergency healing elixir"
	else:
		_b_btns[0].text = "[Camuflaje]  —  Oculta tu presencia y rastro ante enemigos"
		_b_btns[1].text = "[Un Cofre Precioso]  —  Almacén espacial portátil (Elección Canon)"
		_b_btns[2].text = "[Medicina de Recuperación]  —  Elixir de recuperación de alto grado"
	GameState.input_locked = true
	_show_only(_blessing_card, true)
	_b_btns[1].grab_focus()


func _on_blessing_picked(blessing_id: StringName) -> void:
	AudioManager.play_sfx(&"victory", 0.02, -4.0)
	hide_status()
	var cb := _blessing_cb
	_blessing_cb = Callable()
	if cb.is_valid():
		cb.call(blessing_id)


func hide_status() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_card.visible = false
	_syndrome_card.visible = false
	_blessing_card.visible = false


func _show_only(card: Control, interactive: bool) -> void:
	_status_card.visible = (card == _status_card)
	_syndrome_card.visible = (card == _syndrome_card)
	_blessing_card.visible = (card == _blessing_card)
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	visible = true
	AudioManager.play_sfx(&"status_chime", 0.02, -7.0)
	card.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.22).set_ease(Tween.EASE_OUT)
