extends "res://scenes/zones/zone_base.gd"
## Prologo (Escena 0): Azotea de preparatoria japonesa (Okujo) — 2x Dark Manga Pixel Art fiel al Cap. 1.

var _jumped: bool = false
var _death_card: CanvasLayer
var _clouds_a: Sprite2D
var _clouds_b: Sprite2D
var _crows: Array[Dictionary] = []
var _rooftop_time: float = 0.0


func _ready() -> void:
	# Solo fila 1 es solida (valla metalica escolar + parapetos perimetrales)
	var solid: Array[Vector2i] = [
		Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1),
		Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1), Vector2i(7, 1),
	]
	setup_tilemap_stage("res://assets/tilesets/rooftop_pixel_tiles.png", 20, 12, solid, Color("#8E98AE"), 32)
	AudioManager.play_bgm(&"rooftop", 1.4, -14.0)
	AudioManager.play_sfx(&"door_creak", 0.02, -8.0)

	_add_skyline_and_atmosphere()
	_paint_rooftop_map()
	_add_japanese_school_props()
	_add_wind_particles()

	# Masamune sale de la puerta metalica escolar (escala real: la puerta es mas alta que el!)
	spawn_player_at_tile(4, 6, &"right")
	player.position = Vector2(304, 446)

	# Punto de interaccion principal: valla escolar norte mirando la ciudad gris (pag. 2-4 del manga!)
	var rail_pos := tile_to_world(12, 5)
	add_world_label(tile_to_world(12, 4) + Vector2(0, -44), "BARANDA DE LA AZOTEA", GameState.COLORS["ink_light"])
	add_interactable(rail_pos, 84.0, "[E] ACERCARSE A LA BARANDA", _trigger_rooftop_jump)


func on_zone_entered() -> void:
	if _jumped:
		return
	await get_tree().create_timer(0.40).timeout
	_play_intro()


func _add_skyline_and_atmosphere() -> void:
	# 1. Horizonte urbano japones 640x180 escalado 2x = 1280x360 (torres alta tension, cables, danchi)
	if ResourceLoader.exists("res://assets/art/backgrounds/bg_rooftop_skyline_px.png"):
		var sky := Sprite2D.new()
		sky.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sky.texture = load("res://assets/art/backgrounds/bg_rooftop_skyline_px.png")
		sky.centered = false
		sky.position = Vector2(0, 0)
		sky.scale = Vector2(2.0, 2.0)
		sky.z_index = -18
		add_child(sky)

	# 2. Nubes grises estratificadas con parallax horizontal lento
	if ResourceLoader.exists("res://assets/art/backgrounds/bg_rooftop_clouds_px.png"):
		var c_tex: Texture2D = load("res://assets/art/backgrounds/bg_rooftop_clouds_px.png")
		_clouds_a = Sprite2D.new()
		_clouds_a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_clouds_a.texture = c_tex
		_clouds_a.centered = false
		_clouds_a.position = Vector2(0, 12)
		_clouds_a.scale = Vector2(2.0, 2.0)
		_clouds_a.z_index = -17
		add_child(_clouds_a)

		_clouds_b = Sprite2D.new()
		_clouds_b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_clouds_b.texture = c_tex
		_clouds_b.centered = false
		_clouds_b.position = Vector2(1280, 12)
		_clouds_b.scale = Vector2(2.0, 2.0)
		_clouds_b.z_index = -17
		add_child(_clouds_b)

	# 3. Siluetas lejanas de cuervos cruzando el cielo nublado japones
	var crow_coords := [
		{"pos": Vector2(860, 88), "speed": 26.0, "phase": 0.0, "scale": 1.0},
		{"pos": Vector2(930, 110), "speed": 22.0, "phase": 1.7, "scale": 0.85},
		{"pos": Vector2(540, 74), "speed": 18.0, "phase": 3.2, "scale": 0.72},
	]
	for cc in crow_coords:
		var crow := Node2D.new()
		crow.position = cc["pos"]
		crow.scale = Vector2.ONE * float(cc["scale"])
		crow.z_index = -16
		var wing_l := Polygon2D.new()
		wing_l.polygon = PackedVector2Array([Vector2(0, 0), Vector2(-9, -4), Vector2(-4, 2)])
		wing_l.color = Color("#2A2F42")
		crow.add_child(wing_l)
		var wing_r := Polygon2D.new()
		wing_r.polygon = PackedVector2Array([Vector2(0, 0), Vector2(9, -4), Vector2(4, 2)])
		wing_r.color = Color("#2A2F42")
		crow.add_child(wing_r)
		add_child(crow)
		_crows.append({
			"node": crow, "wl": wing_l, "wr": wing_r,
			"speed": float(cc["speed"]), "phase": float(cc["phase"]),
			"base_y": (cc["pos"] as Vector2).y,
		})

	# 4. Velo atmosferico gris plomizo sutil para unificar cielo y azotea
	var haze := Polygon2D.new()
	haze.polygon = PackedVector2Array([
		Vector2(0, 260), Vector2(1280, 260),
		Vector2(1280, 720), Vector2(0, 720),
	])
	haze.color = Color(0.56, 0.62, 0.74, 0.06)
	haze.z_index = 4
	add_child(haze)


func _paint_rooftop_map() -> void:
	# 1. Pavimento de concreto desgastado en todo el patio interior (x=1..18, y=5..10)
	for y in range(5, 11):
		for x in range(1, 19):
			var tile := Vector2i(0, 0)
			if y == 5 and x >= 7:
				tile = Vector2i(7, 0) # Canaleta humeda + sombra diagonal de malla metalica
			elif y == 6 and x >= 1 and x <= 6:
				tile = Vector2i(3, 0) # Sombra profunda proyectada por la caseta de escaleras y AC
			elif y == 6 and x >= 7:
				tile = Vector2i(5, 0) # Sombra sutil de la valla escolar proyectada al sur
			elif x == 1:
				tile = Vector2i(4, 0) # Sombra del muro parapeto oeste
			elif (x == 9 and y == 8) or (x == 14 and y == 7) or (x == 5 and y == 9):
				tile = Vector2i(2, 0) # Grietas organicas con ligero musgo seco
			elif (x * 7 + y * 5) % 5 == 0:
				tile = Vector2i(1, 0) # Losa con manchas de lluvia
			set_floor(x, y, tile)

	# Desague metalico con humedad cerca de la esquina inferior derecha
	set_floor(18, 10, Vector2i(6, 0))

	# Decals no solidos sobre el concreto: charcos de lluvia reflejando el cielo gris, hojas y latas!
	set_decor(9, 7, Vector2i(0, 2))
	set_decor(10, 7, Vector2i(1, 2))
	set_decor(13, 9, Vector2i(0, 2))
	set_decor(14, 9, Vector2i(1, 2))
	set_decor(8, 9, Vector2i(3, 2))  # Hojas secas arrastradas por el viento
	set_decor(12, 6, Vector2i(3, 2))
	set_decor(3, 9, Vector2i(2, 2))  # Latas de jugo/soda tiradas (guiño al Cap. 1!)

	# 2. Valla alta escolar japonesa (malla metalica transparente sobre murete) en y=4
	for x in range(1, 19):
		var rail_tile := Vector2i(1, 1) if x % 3 == 0 else Vector2i(0, 1)
		set_wall(x, 4, rail_tile)

	# Pilares de concreto en las esquinas norte donde amarra la valla
	set_wall(0, 4, Vector2i(7, 1))
	set_wall(19, 4, Vector2i(7, 1))

	# 3. Parapetos perimetrales limpios (Oeste x=0, Este x=19, Sur y=11)
	for y in range(5, 11):
		set_wall(0, y, Vector2i(2, 1))
		set_wall(19, y, Vector2i(3, 1))
	for x in range(1, 19):
		set_wall(x, 11, Vector2i(4, 1))
	set_wall(0, 11, Vector2i(5, 1))
	set_wall(19, 11, Vector2i(6, 1))


func _add_japanese_school_props() -> void:
	# 1. Caseta de escaleras a escala real (328x272 px) + Tanque de agua elevado (Chosuiso) + Puerta escolar alta!
	if ResourceLoader.exists("res://assets/art/sprites/rooftop_shed_px.png"):
		var shed := Sprite2D.new()
		shed.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		shed.texture = load("res://assets/art/sprites/rooftop_shed_px.png")
		shed.centered = false
		shed.position = Vector2(92, 134) # Base apoyada limpiamente en y=406 (encima de la fila 6!)
		shed.scale = Vector2(2.0, 2.0)
		shed.z_index = -3
		add_child(shed)
		_add_static_box(Vector2(256, 356), Vector2(316, 98))

	# 2. Unidad exterior industrial de aire acondicionado conectada al costado derecho de la caseta
	if ResourceLoader.exists("res://assets/art/sprites/rooftop_ac_unit_px.png"):
		var ac := Sprite2D.new()
		ac.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ac.texture = load("res://assets/art/sprites/rooftop_ac_unit_px.png")
		ac.centered = false
		ac.position = Vector2(404, 308)
		ac.scale = Vector2(2.0, 2.0)
		ac.z_index = -3
		add_child(ac)
		_add_static_box(Vector2(452, 370), Vector2(82, 58))

	# 3. Banca escolar de madera + latas de jugo/soda (Y-sorted en actors_layer para caminar detras y delante!)
	if ResourceLoader.exists("res://assets/art/sprites/rooftop_bench_px.png"):
		var bench_holder := Node2D.new()
		bench_holder.position = Vector2(1018, 596)
		actors_layer.add_child(bench_holder)

		var bench := Sprite2D.new()
		bench.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bench.texture = load("res://assets/art/sprites/rooftop_bench_px.png")
		bench.position = Vector2(0, -34)
		bench.scale = Vector2(2.0, 2.0)
		bench_holder.add_child(bench)
		_add_static_box(Vector2(1018, 590), Vector2(154, 36))


func _add_static_box(center: Vector2, box_size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 1
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = box_size
	col.shape = rect
	body.add_child(col)
	add_child(body)


func _add_wind_particles() -> void:
	var wind := CPUParticles2D.new()
	wind.position = Vector2(1300, 340)
	wind.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	wind.emission_rect_extents = Vector2(20, 280)
	wind.direction = Vector2(-1, 0.14)
	wind.spread = 8.0
	wind.gravity = Vector2.ZERO
	wind.initial_velocity_min = 95.0
	wind.initial_velocity_max = 175.0
	wind.scale_amount_min = 2.0
	wind.scale_amount_max = 3.5
	wind.lifetime = 8.5
	wind.amount = 22
	wind.color = Color(0.88, 0.91, 0.96, 0.42)
	wind.z_index = 5
	add_child(wind)


func _process(delta: float) -> void:
	super._process(delta)
	_rooftop_time += delta
	# Parallax lento de nubes grises
	if _clouds_a and _clouds_b:
		_clouds_a.position.x -= delta * 7.0
		_clouds_b.position.x -= delta * 7.0
		if _clouds_a.position.x <= -1280.0:
			_clouds_a.position.x = _clouds_b.position.x + 1280.0
		if _clouds_b.position.x <= -1280.0:
			_clouds_b.position.x = _clouds_a.position.x + 1280.0

	# Cuervos lejanos planeando sobre la ciudad gris
	for c in _crows:
		var node: Node2D = c["node"]
		var wl: Polygon2D = c["wl"]
		var wr: Polygon2D = c["wr"]
		node.position.x -= delta * float(c["speed"])
		node.position.y = float(c["base_y"]) + sin(_rooftop_time * 1.4 + float(c["phase"])) * 6.0
		var flap := sin(_rooftop_time * 4.8 + float(c["phase"])) * 0.42
		wl.rotation = flap
		wr.rotation = -flap
		if node.position.x < -40.0:
			node.position.x = 1320.0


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
	# Mantener _death_card cubriendo la azotea hasta que main.gd libere la escena bajo el fundido (cero parpadeo!)
	request_zone.emit(&"act1_throne")
