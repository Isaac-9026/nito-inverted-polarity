extends "res://scenes/zones/zone_base.gd"
## Prologo (Escena 0): Azotea de la escuela (16-Bit Pixel Art rediseñada, fiel a las paginas 2-4 del manga).

var _jumped: bool = false
var _death_card: CanvasLayer


func _ready() -> void:
	# Todas las filas 1, 2 y 3 son solidas (baranda, muros perimetrales, caseta y props)
	var solid: Array[Vector2i] = [
		Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1),
		Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1), Vector2i(7, 1),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2),
		Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2), Vector2i(7, 2),
		Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3),
	]
	setup_tilemap_stage("res://assets/tilesets/rooftop_pixel_tiles.png", 20, 12, solid, Color("#9CA6BC"))
	AudioManager.play_bgm(&"rooftop", 1.4, -14.0)
	AudioManager.play_sfx(&"door_creak", 0.02, -8.0)

	_add_skyline_panorama()
	_paint_rooftop_map()
	_add_wind_particles()

	# Masamune sale de la puerta metalica de la caseta mirando al patio de la azotea
	spawn_player_at_tile(4, 7, &"right")

	# Punto de interaccion principal: centro de la baranda norte frente a la ciudad gris (pag. 2 del manga!)
	var rail_pos := tile_to_world(12, 5)
	add_world_label(tile_to_world(12, 4) + Vector2(0, -48), "BARANDA DE LA AZOTEA", GameState.COLORS["ink_light"])
	add_interactable(rail_pos, 78.0, "[E] ACERCARSE A LA BARANDA", _trigger_rooftop_jump)
	# Pausa breve inicial para sentir el viento gris antes del primer dialogo
	await get_tree().create_timer(0.55).timeout
	_play_intro()


func _add_skyline_panorama() -> void:
	# Horizonte panoramico 320x80 escalado 4x nearest (1280x320) — CERO repeticion de tiles!
	if ResourceLoader.exists("res://assets/art/backgrounds/bg_rooftop_skyline_px.png"):
		var sky := Sprite2D.new()
		sky.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sky.texture = load("res://assets/art/backgrounds/bg_rooftop_skyline_px.png")
		sky.centered = false
		sky.position = Vector2(0, 0)
		sky.scale = Vector2(4.0, 4.0)
		sky.z_index = -15
		add_child(sky)


func _add_wind_particles() -> void:
	# Brisa gris sutil cruzando la azotea para dar vida atmosferica
	var wind := CPUParticles2D.new()
	wind.position = Vector2(1300, 340)
	wind.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	wind.emission_rect_extents = Vector2(20, 260)
	wind.direction = Vector2(-1, 0.14)
	wind.spread = 8.0
	wind.gravity = Vector2.ZERO
	wind.initial_velocity_min = 95.0
	wind.initial_velocity_max = 170.0
	wind.scale_amount_min = 3.0
	wind.scale_amount_max = 4.0
	wind.lifetime = 8.5
	wind.amount = 18
	wind.color = Color(0.88, 0.91, 0.96, 0.45)
	wind.z_index = 5
	add_child(wind)


func _paint_rooftop_map() -> void:
	# 1. Piso de concreto limpio en el area interior (x=1..18, y=5..10)
	for y in range(5, 11):
		for x in range(1, 19):
			var tile := Vector2i(0, 0)
			if y == 5 and x >= 7:
				tile = Vector2i(7, 0) # Canaleta sutil paralela a la baranda norte
			elif y == 6 and x >= 2 and x <= 5:
				tile = Vector2i(3, 0) # Sombra proyectada por la caseta de escaleras
			elif x == 1 and y == 5:
				tile = Vector2i(5, 0)
			elif x == 1:
				tile = Vector2i(4, 0) # Sombra proyectada por el muro oeste
			elif (x == 10 and y == 8) or (x == 15 and y == 7):
				tile = Vector2i(2, 0) # Dos grietas discretas naturales
			elif (x * 5 + y * 3) % 4 == 0:
				tile = Vector2i(1, 0)
			set_floor(x, y, tile)

	# Un unico desague discreto pegado a la esquina inferior derecha
	set_floor(18, 10, Vector2i(6, 0))

	# 2. Baranda metalica japonesa a lo largo de TODO el borde norte (y=4, transparente hacia el skyline!)
	for x in range(1, 19):
		if x >= 2 and x <= 5:
			continue # Aqui va la caseta de acceso a las escaleras
		var rail_tile := Vector2i(1, 1) if x % 3 == 0 else Vector2i(0, 1)
		set_wall(x, 4, rail_tile)

	# Pilares de esquina norte donde la baranda une con los muros laterales
	set_wall(0, 4, Vector2i(7, 1))
	set_wall(19, 4, Vector2i(7, 1))

	# 3. Caseta de acceso a escaleras (3/4 top-down limpia en x=2..5, y=4..5)
	set_wall(2, 4, Vector2i(0, 2)) # Techo izq
	set_wall(3, 4, Vector2i(1, 2)) # Techo centro
	set_wall(4, 4, Vector2i(1, 2)) # Techo centro
	set_wall(5, 4, Vector2i(2, 2)) # Techo der

	set_wall(2, 5, Vector2i(4, 2)) # Muro concreto izq
	set_wall(3, 5, Vector2i(5, 2)) # Muro concreto centro
	set_wall(4, 5, Vector2i(6, 2)) # Puerta metalica con ventana y manija!
	set_wall(5, 5, Vector2i(7, 2)) # Muro concreto der sombreado

	# 4. Props realistas de azotea escolar japonesa (unidad AC + ducto + banca)
	set_wall(6, 5, Vector2i(0, 3))   # Unidad exterior de aire acondicionado pegada a la caseta
	set_decor(2, 4, Vector2i(1, 3))  # Ducto metalico en el techo de la caseta
	set_wall(15, 9, Vector2i(2, 3))  # Banca escolar izquierda
	set_wall(16, 9, Vector2i(3, 3))  # Banca escolar derecha

	# 5. Parapetos perimetrales limpios (Oeste x=0, Este x=19, Sur y=11 — NADA flotando en el cielo!)
	for y in range(5, 11):
		set_wall(0, y, Vector2i(2, 1))
		set_wall(19, y, Vector2i(3, 1))
	for x in range(1, 19):
		set_wall(x, 11, Vector2i(4, 1))
	set_wall(0, 11, Vector2i(5, 1))
	set_wall(19, 11, Vector2i(6, 1))


func _play_intro() -> void:
	request_dialog_scene.emit(&"act0_rooftop_intro", Callable())


func _trigger_rooftop_jump() -> void:
	if _jumped:
		return
	_jumped = true
	GameState.input_locked = true
	await player.call("walk_cutscene_to", tile_to_world(12, 5), 0.35)
	player.call("set_facing", &"up")
	request_dialog_scene.emit(&"act0_rooftop_jump", _play_fall_sequence)


func _play_fall_sequence() -> void:
	GameState.input_locked = true
	# Silencio tenso antes de dar el paso hacia la baranda mirando el horizonte gris
	await get_tree().create_timer(0.45).timeout
	await player.call("walk_cutscene_to", tile_to_world(12, 4) + Vector2(0, 12), 0.65)
	await get_tree().create_timer(0.40).timeout
	AudioManager.play_sfx(&"invert", 0.0, -5.0)

	var jump_tw := create_tween()
	jump_tw.tween_property(player, "position:y", player.position.y - 36.0, 0.28).set_ease(Tween.EASE_OUT)
	await jump_tw.finished

	var fall_tw := create_tween().set_parallel(true)
	fall_tw.tween_property(player, "position:y", player.position.y - 78.0, 0.62).set_ease(Tween.EASE_IN)
	fall_tw.tween_property(player, "scale", Vector2(0.50, 0.50), 0.62)
	fall_tw.tween_property(player, "modulate:a", 0.0, 0.58)
	await fall_tw.finished

	_death_card = CanvasLayer.new()
	_death_card.layer = 15
	add_child(_death_card)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.043, 0.043, 0.071, 0.0)
	_death_card.add_child(bg)

	var lbl := Label.new()
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.text = "That day, Hidaka Masamune died." if GameState.language == &"en" else "Ese día, Hidaka Masamune murió."
	UITheme.apply_serif(lbl, 26)
	lbl.add_theme_color_override("font_color", GameState.COLORS["ink_light"])
	lbl.modulate.a = 0.0
	_death_card.add_child(lbl)

	var tw := create_tween()
	tw.tween_property(bg, "color:a", 1.0, 0.55)
	tw.tween_interval(0.35)
	tw.tween_property(lbl, "modulate:a", 1.0, 0.70)
	tw.tween_interval(1.65)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.50)
	await tw.finished

	GameState.fx_requested.emit(&"tension_clear")
	GameState.fx_requested.emit(&"flash_white")
	AudioManager.play_sfx(&"heal", 0.0, -3.0)
	await get_tree().create_timer(0.42).timeout
	_death_card.queue_free()
	request_zone.emit(&"act1_throne")
