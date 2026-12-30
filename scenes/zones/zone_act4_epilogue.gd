extends "res://scenes/zones/zone_base.gd"
## Acto IV — Final Completo del Capítulo 2 (16-Bit Pixel Art):
## 1) Elección de Protección Divina -> Subida a Nivel 150
## 2) Puertas gigantes de la catedral -> Agujero circular con Ola de Erosión
## 3) Santuario blanco + Bastón flotante [La Ira de los Santos] -> Emboscada de La Armadura Gigante (Nv. 400)
## 4) Victoria -> Nivel 212 + Recoger Bastón + Escalera hacia arriba ("...Bien. Algún día será útil.")

var _door_eroded: bool = false
var _armor_triggered: bool = false
var _armor_defeated: bool = false
var _staff_picked: bool = false
var _ending_triggered: bool = false

var _door_lbl: Label
var _staff_sprite: Sprite2D
var _staff_light: PointLight2D
var _staff_lbl: Label
var _armor_sprite: Sprite2D
var _ladder_lbl: Label
var _time: float = 0.0


func _ready() -> void:
	# (6,1) = Puerta cerrada (solida!), (7,1) = Puerta erosionada con agujero (transitable!)
	var solid: Array[Vector2i] = [
		Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0),
		Vector2i(6, 0), Vector2i(7, 0), Vector2i(2, 1), Vector2i(3, 1), Vector2i(6, 1)
	]
	setup_tilemap_stage("res://assets/tilesets/sanctuary_pixel_tiles.png", 26, 12, solid, Color("#0E1018"))
	AudioManager.play_bgm(&"epilogue", 1.2, -13.0)
	_paint_sanctuary_hall()

	spawn_player_at_tile(3, 6, &"right")
	_setup_props_and_interactions()
	call_deferred("_start_post_mimic_sequence")


func _paint_sanctuary_hall() -> void:
	for y in 12:
		for x in 26:
			if x == 0 or x == 25 or y == 11:
				set_wall(x, y, Vector2i(3, 1))
			elif x < 7:
				# Vestibulo oscuro antes de las puertas gigantes
				if y <= 2 or y == 10:
					set_wall(x, y, Vector2i(2, 1))
				else:
					set_floor(x, y, Vector2i(0, 1))
			elif x == 7:
				# Muro con las ENORMES PUERTAS TALLADAS (y=5..7)
				if y >= 5 and y <= 7:
					set_floor(x, y, Vector2i(0, 0))
					set_wall(x, y, Vector2i(6, 1)) # Cerradas inicialmente
				else:
					set_wall(x, y, Vector2i(4, 0))
			else:
				# SANTUARIO DE MARMOL BLANCO LUMINOSO (Cap. 2 paginas finales!)
				if y == 0:
					set_wall(x, y, Vector2i(3, 0))
				elif y == 1:
					if x == 22:
						set_wall(x, y, Vector2i(5, 1)) # Parte superior de la escalera de escape!
					elif x in [10, 14, 18]:
						set_wall(x, y, Vector2i(5, 0)) # Arcos luminosos
					else:
						set_wall(x, y, Vector2i(4, 0))
				elif y == 2:
					if x == 22:
						set_wall(x, y, Vector2i(4, 1)) # Tramo medio de la escalera
					else:
						set_wall(x, y, Vector2i(4, 0))
				elif y == 10:
					set_wall(x, y, Vector2i(3, 0))
				else:
					var m := Vector2i(0, 0) if (x + y) % 2 == 0 else Vector2i(1, 0)
					set_floor(x, y, m)

	# Columnas blancas de marmol
	for px in [11, 19]:
		set_wall(px, 3, Vector2i(7, 0))
		set_wall(px, 4, Vector2i(6, 0))
		set_wall(px, 8, Vector2i(7, 0))
		set_wall(px, 9, Vector2i(6, 0))

	# Pedestal dorado donde flota [La Ira de los Santos]
	set_floor(16, 6, Vector2i(1, 1))


func _setup_props_and_interactions() -> void:
	# 1. Puertas gigantes talladas (x=7, y=6)
	var door_pos := tile_to_world(6, 6)
	_door_lbl = add_world_label(tile_to_world(7, 6) + Vector2(0, -68), "PUERTAS GIGANTES", GameState.COLORS["gold_emissary"])
	add_interactable(door_pos, 72.0, "[E] USAR OLA DE EROSIÓN", _on_erode_cathedral_door)

	# 2. Bastón sagrado flotante [La Ira de los Santos] (x=16, y=6)
	var staff_pos := tile_to_world(16, 6)
	_staff_light = add_point_light(staff_pos, GameState.COLORS["gold_emissary"], 0.35, 1.35, true)
	_staff_sprite = Sprite2D.new()
	_staff_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/art/sprites/holy_staff_px.png"):
		_staff_sprite.texture = load("res://assets/art/sprites/holy_staff_px.png")
	_staff_sprite.position = staff_pos + Vector2(0, -34)
	_staff_sprite.scale = Vector2(2.0, 2.0)
	actors_layer.add_child(_staff_sprite)

	_staff_lbl = add_world_label(staff_pos + Vector2(0, -102), "BASTÓN FLOTANTE", GameState.COLORS["gold_emissary"])
	add_interactable(staff_pos, 84.0, "[E] ACERCARSE AL BASTÓN", _on_interact_staff)

	# 3. Sprite oculto de La Armadura Gigante (caera del techo!)
	_armor_sprite = Sprite2D.new()
	_armor_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/art/sprites/giant_armor_px.png"):
		_armor_sprite.texture = load("res://assets/art/sprites/giant_armor_px.png")
	_armor_sprite.position = tile_to_world(18, 6) + Vector2(0, -480)
	_armor_sprite.scale = Vector2(2.0, 2.0)
	_armor_sprite.visible = false
	actors_layer.add_child(_armor_sprite)

	# 4. Escalera alta contra el muro blanco (x=22, y=3)
	var ladder_pos := tile_to_world(22, 3)
	_ladder_lbl = add_world_label(ladder_pos + Vector2(0, -56), "ESCALERA HACIA ARRIBA ↑", GameState.COLORS["cyan_heal"])
	add_interactable(ladder_pos, 84.0, "[E] SUBIR POR LA ESCALERA", _on_interact_ladder)


func _process(delta: float) -> void:
	super._process(delta)
	_time += delta
	if _staff_sprite and _staff_sprite.visible:
		_staff_sprite.position.y = tile_to_world(16, 6).y - 34.0 + roundf(sin(_time * 3.0) * 5.0)
	# Auto-disparar emboscada de La Armadura Gigante al caminar cerca del baston flotante!
	if _door_eroded and not _armor_triggered and player and player.position.x > tile_to_world(13, 6).x:
		_trigger_giant_armor_ambush()


func _start_post_mimic_sequence() -> void:
	GameState.input_locked = true
	request_dialog_scene.emit(&"act4_post_mimic_blessing", func() -> void:
		request_blessing_choice.emit(_on_blessing_chosen)
	)


func _on_blessing_chosen(blessing_id: StringName) -> void:
	GameState.awaken_level_150(blessing_id)
	AudioManager.play_sfx(&"level_up_beep", 0.0, -3.0)
	request_status_card.emit(&"lvl150")
	request_dialog_scene.emit(&"act4_level_150_reveal", func() -> void:
		request_status_card.emit(&"hide")
	)


func _on_erode_cathedral_door() -> void:
	if _door_eroded:
		return
	_door_eroded = true
	GameState.input_locked = true
	request_dialog_scene.emit(&"act4_erode_door", func() -> void:
		# Erosiona las puertas dejando un agujero circular limpio (tile 7,1 transitable!)
		AudioManager.play_sfx(&"door_erode", 0.02, -3.0)
		AudioManager.play_sfx(&"invert", 0.02, -5.0)
		walls_layer.erase_cell(Vector2i(7, 5))
		walls_layer.erase_cell(Vector2i(7, 6))
		walls_layer.erase_cell(Vector2i(7, 7))
		set_decor(7, 6, Vector2i(7, 1))
		_door_lbl.text = "AGUJERO DE EROSIÓN →"
		_door_lbl.add_theme_color_override("font_color", GameState.COLORS["crimson_invert"])
		GameState.input_locked = false
	)


func _on_interact_staff() -> void:
	if not _armor_defeated:
		_trigger_giant_armor_ambush()
		return
	if _staff_picked:
		return
	_staff_picked = true
	_staff_sprite.visible = false
	_staff_light.energy = 0.25
	_staff_lbl.text = "[LA IRA DE LOS SANTOS] OBTENIDO"
	_staff_lbl.add_theme_color_override("font_color", GameState.COLORS["cyan_heal"])
	GameState.obtain_holy_staff()
	request_dialog_scene.emit(&"act4_pickup_staff", Callable())


func _trigger_giant_armor_ambush() -> void:
	if _armor_triggered:
		return
	_armor_triggered = true
	GameState.input_locked = true

	request_dialog_scene.emit(&"act4_sanctuary_ambush", func() -> void:
		request_battle.emit(&"giant_armor_lv400")
	)


func on_dialog_line(idx: int, entry: Dictionary) -> void:
	var txt: String = entry.get("text", "")
	# En la linea 1 de act4_sanctuary_ambush, La Armadura Gigante cae rompiendo el techo!
	if _armor_triggered and not _armor_defeated and idx == 1:
		_drop_giant_armor_from_ceiling()
	# Tras derrotar a la armadura, mostrar la ventana de Nivel 212!
	if _armor_defeated and not _staff_picked:
		if idx == 1:
			request_status_card.emit(&"lvl212")
		elif idx >= 3 or txt.contains("débil") or txt.contains("weakest"):
			request_status_card.emit(&"hide")


func _drop_giant_armor_from_ceiling() -> void:
	# Polvo y escombros cayendo del techo del santuario antes del impacto brutal!
	AudioManager.play_sfx(&"ceiling_crash", 0.0, -2.0)
	var dust := CPUParticles2D.new()
	dust.position = tile_to_world(18, 2)
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(120, 12)
	dust.direction = Vector2(0, 1)
	dust.spread = 18.0
	dust.gravity = Vector2(0, 460)
	dust.initial_velocity_min = 60.0
	dust.initial_velocity_max = 180.0
	dust.scale_amount_min = 4.0
	dust.scale_amount_max = 8.0
	dust.amount = 36
	dust.lifetime = 0.9
	dust.one_shot = true
	dust.color = Color("#DCE2EE")
	add_child(dust)
	dust.emitting = true

	await get_tree().create_timer(0.45).timeout
	_armor_sprite.visible = true
	var target_y := tile_to_world(18, 6).y - 36.0
	var tw := create_tween()
	tw.tween_property(_armor_sprite, "position:y", target_y, 0.28).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		AudioManager.play_sfx(&"armor_slam", 0.0, -1.0)
		AudioManager.play_sfx(&"metal_clash", 0.04, -4.0)
		GameState.fx_requested.emit(&"rumble_heavy")
		set_floor(17, 6, Vector2i(2, 0))
		set_floor(18, 6, Vector2i(2, 0))
		set_floor(18, 5, Vector2i(2, 0))
		set_floor(18, 7, Vector2i(2, 0))
	)


func on_giant_armor_defeated() -> void:
	_armor_defeated = true
	_armor_sprite.visible = false
	GameState.awaken_level_212()
	_staff_lbl.text = "[E] RECOGER: LA IRA DE LOS SANTOS"
	_staff_lbl.add_theme_color_override("font_color", GameState.COLORS["gold_emissary"])
	AudioManager.play_bgm(&"epilogue", 1.2, -13.0)
	request_dialog_scene.emit(&"act4_post_armor_status", func() -> void:
		request_status_card.emit(&"hide")
	)


func _on_interact_ladder() -> void:
	if _ending_triggered:
		return
	if not _staff_picked:
		request_dialog_scene.emit(&"act4_ladder_need_staff", Callable())
		return
	_ending_triggered = true
	GameState.input_locked = true
	player.call("set_facing", &"up")
	request_dialog_scene.emit(&"act4_ladder_ending", func() -> void:
		await get_tree().create_timer(0.65).timeout
		request_chapter_end.emit()
	)
