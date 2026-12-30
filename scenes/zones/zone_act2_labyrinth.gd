extends "res://scenes/zones/zone_base.gd"
## Acto II: Laberinto del Abismo — Sala de los 3 Cofres (Buch Dungeon CC0 + Zeldalike CC0 + Antorcha + Imitador Nv. 500).

var _chest1_opened: bool = false
var _chest2_drunk: bool = false
var _chest3_triggered: bool = false

var _chest2_light: PointLight2D
var _chest3_light: PointLight2D
var _chest1_lbl: Label
var _chest2_lbl: Label
var _chest3_lbl: Label
var _mimic_reveal: Sprite2D
var _time: float = 0.0


func _ready() -> void:
	var solid: Array[Vector2i] = [
		Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0),
		Vector2i(6, 0), Vector2i(7, 0), Vector2i(3, 1), Vector2i(1, 2)
	]
	setup_tilemap_stage("res://assets/tilesets/abyss_pixel_tiles.png", 24, 12, solid, Color("#05060A"))
	AudioManager.play_bgm(&"labyrinth", 1.2, -13.0)

	# Oscuridad densa del abismo iluminada por la antorcha de Masamune!
	enable_2d_lighting(Color(0.11, 0.12, 0.18, 1.0))
	add_drifting_fog(Color(0.24, 0.14, 0.36, 0.24), 0.50, 0.018)

	_paint_three_chest_room()
	spawn_player_at_tile(4, 7, &"right")
	player.call("set_torch_visible", true)
	player.call("set_light_enabled", true, 1.75, 2.25, Color(1.0, 0.86, 0.64, 1.0))

	_setup_three_chests()
	call_deferred("_play_wake_dialogue")


func _paint_three_chest_room() -> void:
	for y in 12:
		for x in 24:
			if y <= 1:
				set_wall(x, y, Vector2i(3, 0))
			elif y == 2:
				set_wall(x, y, Vector2i(5, 0) if x % 3 == 1 else Vector2i(4, 0))
			elif y == 11 or x == 0 or x == 23:
				set_wall(x, y, Vector2i(3, 1))
			elif y == 10:
				set_wall(x, y, Vector2i(3, 0))
			else:
				var f := Vector2i(0, 1) if (x * 11 + y * 7) % 13 == 0 else (Vector2i(1, 0) if (x + y) % 2 == 0 else Vector2i(0, 0))
				set_floor(x, y, f)

	# Crater de caida a la izquierda + restos
	set_floor(4, 7, Vector2i(1, 1))
	set_floor(7, 8, Vector2i(2, 1))

	# Pilares de piedra Buch Dungeon CC0 enmarcando la sala
	for px in [8, 20]:
		set_wall(px, 3, Vector2i(7, 0))
		set_wall(px, 4, Vector2i(6, 0))
		set_wall(px, 8, Vector2i(7, 0))
		set_wall(px, 9, Vector2i(6, 0))

	# LOS 3 COFRES DE MADERA DEL CAPITULO 2 (Zeldalike CC0) alineados contra el muro norte!
	set_decor(11, 5, Vector2i(6, 1)) # Cofre 1 (Vacio)
	set_decor(14, 5, Vector2i(6, 1)) # Cofre 2 (Medicina Secreta del Dios de la Venganza)
	set_decor(17, 5, Vector2i(6, 1)) # Cofre 3 (Imitador Nv. 500!)

	# Puerta sellada al este
	set_decor(22, 6, Vector2i(5, 1))


func _setup_three_chests() -> void:
	var c1 := tile_to_world(11, 5)
	_chest1_lbl = add_world_label(c1 + Vector2(0, -48), "COFRE 1", GameState.COLORS["ink_light"])
	add_interactable(c1, 64.0, "[E] ABRIR COFRE 1", _on_open_chest_1)

	var c2 := tile_to_world(14, 5)
	_chest2_light = add_point_light(c2, GameState.COLORS["violet_pact"], 1.35, 1.75, true)
	_chest2_lbl = add_world_label(c2 + Vector2(0, -48), "COFRE 2", GameState.COLORS["violet_pact"])
	add_interactable(c2, 64.0, "[E] ABRIR COFRE 2", _on_open_chest_2)

	var c3 := tile_to_world(17, 5)
	_chest3_light = add_point_light(c3, GameState.COLORS["gold_emissary"], 0.85, 1.5, true)
	_chest3_lbl = add_world_label(c3 + Vector2(0, -48), "COFRE 3", GameState.COLORS["gold_emissary"])
	add_interactable(c3, 64.0, "[E] ABRIR COFRE 3", _on_open_chest_3)

	# Sprite pixel-art del Imitador Nv. 500 oculto hasta abrir el Cofre 3!
	_mimic_reveal = Sprite2D.new()
	_mimic_reveal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/art/sprites/mimic_lv500_px.png"):
		_mimic_reveal.texture = load("res://assets/art/sprites/mimic_lv500_px.png")
	_mimic_reveal.position = c3 + Vector2(0, -24)
	_mimic_reveal.scale = Vector2(0.1, 0.1)
	_mimic_reveal.visible = false
	actors_layer.add_child(_mimic_reveal)


func _process(delta: float) -> void:
	super._process(delta)
	_time += delta
	if _chest3_triggered and _mimic_reveal and _mimic_reveal.visible:
		_mimic_reveal.position.y = tile_to_world(17, 5).y - 26.0 + roundf(sin(_time * 12.0) * 3.0)


func _play_wake_dialogue() -> void:
	request_dialog_scene.emit(&"act2_abyss_wake", func() -> void:
		request_status_card.emit(&"hide")
	)


func on_dialog_line(idx: int, entry: Dictionary) -> void:
	var spk: String = entry.get("speaker", "")
	if not _chest2_drunk and idx == 1 and (spk.begins_with("SISTEMA") or spk.begins_with("SYSTEM")):
		request_status_card.emit(&"syndrome")
	elif not _chest2_drunk and idx >= 2:
		request_status_card.emit(&"hide")
	# En el Cofre 2: cuando la Voz del Abismo susurra, la luz se estrecha a violeta opresivo!
	if not _chest2_drunk and not _chest3_triggered and (spk.begins_with("VOZ") or spk.begins_with("VOICE")):
		player.call("set_light_enabled", true, 1.15, 1.55, Color(0.65, 0.38, 0.95, 1.0))
	# En el Cofre 3: tras la mordida e inversion, mostrar la ventana de Reversion Maliciosa!
	if _chest3_triggered and idx == 3 and (spk.begins_with("SISTEMA") or spk.begins_with("SYSTEM")):
		request_status_card.emit(&"reversal")


func _on_open_chest_1() -> void:
	if _chest1_opened:
		return
	_chest1_opened = true
	set_decor(11, 5, Vector2i(7, 1)) # Cofre abierto vacio
	_chest1_lbl.text = "COFRE 1 (VACÍO)"
	_chest1_lbl.add_theme_color_override("font_color", GameState.COLORS["ink_muted"])
	request_dialog_scene.emit(&"act2_chest_1_empty", Callable())


func _on_open_chest_2() -> void:
	if _chest2_drunk:
		return
	set_decor(14, 5, Vector2i(7, 1))
	request_dialog_scene.emit(&"act2_chest_2_medicine", _on_medicine_drunk)


func _on_medicine_drunk() -> void:
	_chest2_drunk = true
	_chest2_light.energy = 0.35
	_chest2_lbl.text = "COFRE 2 (BEBIDO)"
	_chest2_lbl.add_theme_color_override("font_color", GameState.COLORS["ink_muted"])
	_chest3_lbl.text = "COFRE 3 (!)"
	_chest3_lbl.add_theme_color_override("font_color", GameState.COLORS["crimson_invert"])
	_chest3_light.color = GameState.COLORS["crimson_invert"]
	_chest3_light.energy = 1.65

	# Canon Cap. 2: Tras beber la Medicina Secreta, la vision nocturna de Masamune mejora y vuelve el ambiente!
	AudioManager.play_bgm(&"labyrinth", 1.2, -13.0)
	player.call("set_light_enabled", true, 1.95, 2.85, Color(0.96, 0.82, 0.90, 1.0))


func _on_open_chest_3() -> void:
	if _chest3_triggered:
		return
	if not _chest2_drunk:
		request_dialog_scene.emit(&"act2_chest_need_bottle", Callable())
		return

	_chest3_triggered = true
	GameState.input_locked = true
	GameState.set_mimic_bite_wound()
	decor_layer.erase_cell(Vector2i(17, 5))

	# El Imitador Nv. 500 brota del tercer cofre!
	_mimic_reveal.visible = true
	var pop := create_tween()
	pop.tween_property(_mimic_reveal, "scale", Vector2(2.0, 2.0), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_chest3_lbl.text = "¡IMITADOR (NV. 500)!"
	_chest3_lbl.add_theme_color_override("font_color", GameState.COLORS["crimson_invert"])

	# Masamune retrocede herido del brazo izquierdo
	if is_instance_valid(player):
		player.call("walk_cutscene_to", tile_to_world(15, 7), 0.25)

	request_dialog_scene.emit(&"act2_chest_3_mimic_ambush", func() -> void:
		request_status_card.emit(&"hide")
		GameState.awaken_reversal()
		request_battle.emit(&"imitador_lv500")
	)
