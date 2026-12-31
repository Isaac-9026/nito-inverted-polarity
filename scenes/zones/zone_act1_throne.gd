extends "res://scenes/zones/zone_base.gd"
## Acto I: Salon del Trono de Greyburk — Arquitectura Simetrica Norte-Sur 16-Bit JRPG (fiel al Cap. 1 del manga).

var _saeki_npc: Node2D
var _ichijo_npc: Node2D
var _classmate_l: Node2D
var _classmate_r: Node2D
var _johannes_npc: Node2D
var _aries_npc: Node2D
var _elder_npc: Node2D
var _scene_cam: Camera2D
var _betrayal_dim: CanvasModulate
var _summon_circle: Sprite2D
var _banish_circle: Node2D
var _banish_light: PointLight2D
var _banish_particles: CPUParticles2D
var _time: float = 0.0


func _ready() -> void:
	var solid: Array[Vector2i] = [
		Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1),
		Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1), Vector2i(7, 1),
		Vector2i(3, 2), Vector2i(6, 2), Vector2i(7, 2),
		Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3),
		Vector2i(4, 3), Vector2i(5, 3),
	]
	setup_tilemap_stage("res://assets/tilesets/throne_pixel_tiles.png", 20, 12, solid, Color("#0B0B12"))
	AudioManager.play_bgm(&"throne", 1.0, -14.0)
	GameState.input_locked = true

	_paint_symmetrical_palace()
	_add_centerpieces_and_light()
	_spawn_cast()

	# Camara fija perfectamente centrada en la nave real (con zoom dramatico en la traicion!)
	_scene_cam = Camera2D.new()
	_scene_cam.position = Vector2(640, 360)
	add_child(_scene_cam)
	_scene_cam.make_current()

	_betrayal_dim = CanvasModulate.new()
	_betrayal_dim.color = Color.WHITE
	add_child(_betrayal_dim)

	call_deferred("_start_throne_cutscene")


func _paint_symmetrical_palace() -> void:
	# 1. Piso ajedrezado blanco y negro en toda la nave (x=1..18, y=3..10)
	for y in range(3, 11):
		for x in range(1, 19):
			var is_white := (x + y) % 2 == 0
			if y == 3 or (y == 6 and x >= 6 and x <= 13):
				set_floor(x, y, Vector2i(2, 0) if is_white else Vector2i(3, 0))
			else:
				set_floor(x, y, Vector2i(0, 0) if is_white else Vector2i(1, 0))

	# 2. Techo abovedado oscuro en fila y=0 (detras del HUD superior para que nada tape vitrales ni estandartes!)
	for x in 20:
		set_wall(x, 0, Vector2i(0, 1))

	# 3. Gran Muro Norte de la Catedral Real (y=1 superior, y=2 inferior — simetria perfecta!)
	for x in range(1, 19):
		if x in [3, 16]:
			set_wall(x, 1, Vector2i(3, 1)) # Ventanal gotico alto TOP
			set_wall(x, 2, Vector2i(4, 1)) # Ventanal gotico alto BOTTOM
		elif x in [5, 14]:
			set_wall(x, 1, Vector2i(5, 1)) # Estandarte carmesi de Greyburk TOP
			set_wall(x, 2, Vector2i(6, 1)) # Estandarte carmesi BOTTOM
		elif x in [7, 12]:
			set_wall(x, 1, Vector2i(1, 1))
			set_wall(x, 2, Vector2i(7, 1)) # Antorcha dorada en muro
			add_point_light(tile_to_world(x, 2) + Vector2(0, 10), GameState.COLORS["gold_emissary"], 0.40, 1.35, true)
		else:
			set_wall(x, 1, Vector2i(1, 1)) # Friso de marmol
			set_wall(x, 2, Vector2i(2, 1)) # Panel de marmol con zocalo

	# 4. Marcos perimetrales limpios (Oeste x=0, Este x=19, Sur y=11)
	for y in range(1, 12):
		set_wall(0, y, Vector2i(0, 3))
		set_wall(19, y, Vector2i(1, 3))
	for x in range(1, 19):
		set_wall(x, 11, Vector2i(2, 3))

	# 5. Estrado Real Elevado Simetrico (x=6..13, y=3..4)
	for y in range(3, 5):
		set_floor(6, y, Vector2i(4, 2))  # Borde dorado oeste
		set_floor(13, y, Vector2i(5, 2)) # Borde dorado este
		for x in range(7, 13):
			if x == 9:
				set_floor(x, y, Vector2i(4, 0)) # Alfombra real sobre el estrado IZQ
			elif x == 10:
				set_floor(x, y, Vector2i(5, 0)) # Alfombra real sobre el estrado DER
			else:
				set_floor(x, y, Vector2i(7, 0)) # Marmol blanco elevado limpio

	# 6. Frente 3D del Estrado + Escalinata Horizontal mirando al SUR (y=5!)
	set_wall(6, 5, Vector2i(4, 3))  # Esquina SW del estrado con zocalo 3D
	set_wall(7, 5, Vector2i(3, 2))  # Zocalo de piedra tallada
	set_floor(8, 5, Vector2i(0, 2))  # Escalon de marmol IZQ
	set_floor(9, 5, Vector2i(1, 2))  # Escalon con alfombra real IZQ
	set_floor(10, 5, Vector2i(2, 2)) # Escalon con alfombra real DER
	set_floor(11, 5, Vector2i(0, 2)) # Escalon de marmol DER
	set_wall(12, 5, Vector2i(3, 2))  # Zocalo de piedra tallada
	set_wall(13, 5, Vector2i(5, 3))  # Esquina SE del estrado con zocalo 3D

	# 7. Gran Alfombra Real Carmesi y Oro bajando por el pasillo central (x=9..10, y=6..10)
	for y in range(6, 11):
		set_floor(9, y, Vector2i(4, 0))
		set_floor(10, y, Vector2i(5, 0))

	# 8. Columnata Simetrica de Marmol Acanalado (x=2 y x=17, enmarcando la nave sin estorbar personajes!)
	for px in [2, 17]:
		set_wall(px, 3, Vector2i(6, 2))
		set_wall(px, 4, Vector2i(7, 2))
		set_wall(px, 6, Vector2i(6, 2))
		set_wall(px, 7, Vector2i(7, 2))

	# 9. Braseros dorados flanqueando las esquinas exteriores del estrado (sin quedar detras de Ichijo/Saeki!)
	set_decor(6, 6, Vector2i(3, 3))
	set_decor(13, 6, Vector2i(3, 3))
	add_point_light(tile_to_world(6, 6), GameState.COLORS["gold_emissary"], 0.45, 1.4, true)
	add_point_light(tile_to_world(13, 6), GameState.COLORS["gold_emissary"], 0.45, 1.4, true)


func _add_centerpieces_and_light() -> void:
	# 1. Gran Vitral Gotico Roseton detras del Trono (x=8..11, y=1..2 -> centrado en x=640!)
	if ResourceLoader.exists("res://assets/art/sprites/stained_glass_px.png"):
		var sg := Sprite2D.new()
		sg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sg.texture = load("res://assets/art/sprites/stained_glass_px.png")
		sg.position = Vector2(640, 128)
		sg.scale = Vector2(3.6, 3.6)
		sg.z_index = -4
		add_child(sg)

	# 2. Haz central solemne de luz solar cayendo desde el roseton sobre el Trono y el pasillo
	var center_beam := Polygon2D.new()
	center_beam.polygon = PackedVector2Array([
		Vector2(548, 176), Vector2(732, 176),
		Vector2(800, 520), Vector2(480, 520),
	])
	center_beam.color = Color(0.99, 0.95, 0.80, 0.08)
	center_beam.z_index = -3
	add_child(center_beam)

	# Haces laterales suaves desde los ventanales (x=3 y x=16)
	for wx in [3, 16]:
		var ox := tile_to_world(wx, 2).x
		var beam := Polygon2D.new()
		beam.polygon = PackedVector2Array([
			Vector2(ox - 20, 184), Vector2(ox + 20, 184),
			Vector2(ox + 44, 480), Vector2(ox - 44, 480),
		])
		beam.color = Color(0.98, 0.95, 0.84, 0.065)
		beam.z_index = -3
		add_child(beam)

	# 3. Gran Trono Real Dorado mirando al SUR, centrado sobre el estrado!
	if ResourceLoader.exists("res://assets/art/sprites/throne_grand_px.png"):
		var throne := Sprite2D.new()
		throne.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		throne.texture = load("res://assets/art/sprites/throne_grand_px.png")
		throne.position = Vector2(640, 224)
		throne.scale = Vector2(2.6, 2.6)
		throne.z_index = -2
		add_child(throne)

	# 4. Dos Guardias Ceremoniales de Plata con Alabardas flanqueando el estrado con simetria!
	if ResourceLoader.exists("res://assets/art/sprites/royal_guard_px.png"):
		var g_tex: Texture2D = load("res://assets/art/sprites/royal_guard_px.png")
		for gx in [424.0, 856.0]:
			var g := Sprite2D.new()
			g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			g.texture = g_tex
			g.position = Vector2(gx, 242.0)
			g.scale = Vector2(2.5, 2.5)
			g.flip_h = (gx < 640.0) # Alabardas hacia afuera en perfecta simetria!
			g.z_index = -1
			add_child(g)

	# 5. UNICO Gran Circulo Magico de Invocacion en el centro de la nave (perspectiva 3/4)
	if ResourceLoader.exists("res://assets/art/sprites/summoning_circle_px.png"):
		_summon_circle = Sprite2D.new()
		_summon_circle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_summon_circle.texture = load("res://assets/art/sprites/summoning_circle_px.png")
		_summon_circle.position = Vector2(640, 444)
		_summon_circle.scale = Vector2(3.1, 1.85)
		_summon_circle.z_index = -3
		add_child(_summon_circle)


func _spawn_cast() -> void:
	# REALEZA EN EL ESTRADO (mirando al SUR hacia los heroes invocados, CERO solapamiento!)
	_johannes_npc = _spawn_npc_pos(Vector2(640, 290), "res://assets/spritesheets/npc_johannes_sheet.png", &"down", "REY JOHANNES", GameState.COLORS["gold_emissary"])
	_aries_npc = _spawn_npc_pos(Vector2(760, 304), "res://assets/spritesheets/npc_aries_sheet.png", &"down", "PRINCESA ARIES", GameState.COLORS["crimson_invert"])
	_elder_npc = _spawn_npc_pos(Vector2(520, 304), "res://assets/spritesheets/npc_elder_sheet.png", &"down", "SABIO REAL", GameState.COLORS["ink_muted"])

	# CLASE INVOCADA EN SEMICIRCULO MIRANDO AL NORTE (100% visible encima de la caja de dialogo!)
	spawn_player_at_tile(9, 7, &"up")
	player.position = Vector2(640, 450) # Exactamente al centro del circulo de invocacion!
	player.call("set_facing", &"up")

	_saeki_npc = _spawn_npc_pos(Vector2(792, 456), "res://assets/spritesheets/npc_saeki_sheet.png", &"up", "SAEKI", GameState.COLORS["ink_light"])
	_ichijo_npc = _spawn_npc_pos(Vector2(488, 456), "res://assets/spritesheets/npc_ichijo_sheet.png", &"up", "ICHIJO", GameState.COLORS["ink_light"])
	_classmate_l = _spawn_npc_pos(Vector2(376, 476), "res://assets/spritesheets/npc_ichijo_sheet.png", &"up")
	_classmate_r = _spawn_npc_pos(Vector2(904, 476), "res://assets/spritesheets/npc_saeki_sheet.png", &"up")

	# Circulo magico carmesi del "Sistema de Seguridad" bajo Masamune
	_banish_circle = Node2D.new()
	_banish_circle.position = Vector2(640, 450)
	_banish_circle.visible = false
	_banish_circle.z_index = -1
	add_child(_banish_circle)

	var ring := Line2D.new()
	var pts := PackedVector2Array()
	for i in 29:
		var a := (float(i) / 28.0) * TAU
		pts.append(Vector2(cos(a) * 58.0, sin(a) * 34.0))
	ring.points = pts
	ring.width = 4.0
	ring.default_color = GameState.COLORS["crimson_invert"]
	_banish_circle.add_child(ring)

	_banish_light = add_point_light(Vector2(640, 450), GameState.COLORS["crimson_invert"], 0.0, 1.8)
	_banish_light.enabled = false

	_banish_particles = CPUParticles2D.new()
	_banish_particles.position = Vector2(640, 450)
	_banish_particles.emitting = false
	_banish_particles.amount = 38
	_banish_particles.lifetime = 0.72
	_banish_particles.direction = Vector2(0, -1)
	_banish_particles.spread = 26.0
	_banish_particles.gravity = Vector2(0, -45)
	_banish_particles.initial_velocity_min = 65.0
	_banish_particles.initial_velocity_max = 175.0
	_banish_particles.scale_amount_min = 4.0
	_banish_particles.scale_amount_max = 6.0
	_banish_particles.color = GameState.COLORS["crimson_invert"]
	add_child(_banish_particles)


func _spawn_npc_pos(pos: Vector2, sheet_path: String, facing: StringName, label_text: String = "", label_col: Color = Color.WHITE) -> Node2D:
	var npc := Node2D.new()
	npc.set_script(NPC_SCRIPT)
	npc.position = pos
	actors_layer.add_child(npc)
	npc.call("setup", sheet_path, facing, label_text, label_col)
	return npc


func _process(delta: float) -> void:
	super._process(delta)
	_time += delta
	if _summon_circle:
		_summon_circle.modulate.a = 0.84 + sin(_time * 2.2) * 0.14
	if _banish_circle and _banish_circle.visible:
		_banish_circle.rotation += delta * 4.0
		_banish_circle.scale = Vector2.ONE * (1.0 + sin(_time * 12.0) * 0.08)


func _start_throne_cutscene() -> void:
	request_dialog_scene.emit(&"act1_throne_summon", _play_banishment_drop)


func on_dialog_line(idx: int, _entry: Dictionary) -> void:
	# Coreografia dramatica sincronizada con las 11 lineas del Cap. 1:
	# Linea 3: Ventana de Estado (Curador · Reencarnado)
	# Linea 5: Saeki se acerca burlandose; los compañeros miran hacia otro lado
	# Linea 7: Princesa Aries baja las escaleras del estrado (silencio y penumbra creciente!)
	# Linea 8: Sistema de Seguridad -> circulo carmesi + zoom de camara + oscuridad opresiva!
	# Linea 9-10: Los demas retroceden en silencio mientras Masamune jura venganza!
	if idx == 3:
		GameState.appraise_healer_class()
		request_status_card.emit(&"throne")
	elif idx == 5:
		request_status_card.emit(&"hide")
		var en := GameState.language == &"en"
		if is_instance_valid(_saeki_npc):
			_saeki_npc.call("set_label", "SAEKI (SAGE)" if en else "SAEKI (SABIO)", GameState.COLORS["gold_emissary"])
			_saeki_npc.call("walk_to", Vector2(716, 452), 0.55)
			_saeki_npc.call("face_dir", &"left")
		if is_instance_valid(_ichijo_npc):
			_ichijo_npc.call("set_label", "ICHIJO (HERO)" if en else "ICHIJO (HÉROE)", GameState.COLORS["cyan_heal"])
			_ichijo_npc.call("face_dir", &"left")
	elif idx == 7:
		AudioManager.play_sfx(&"royal_gong", 0.0, -6.0)
		if is_instance_valid(_aries_npc):
			_aries_npc.call("walk_to", Vector2(688, 376), 0.65)
			_aries_npc.call("face_dir", &"down")
		if is_instance_valid(_betrayal_dim):
			var dtw := create_tween()
			dtw.tween_property(_betrayal_dim, "color", Color(0.66, 0.62, 0.72, 1.0), 0.75)
	elif idx == 8:
		_banish_circle.visible = true
		_banish_light.enabled = true
		_banish_light.energy = 2.0
		_banish_particles.emitting = true
		if is_instance_valid(_betrayal_dim):
			var dtw2 := create_tween()
			dtw2.tween_property(_betrayal_dim, "color", Color(0.42, 0.30, 0.38, 1.0), 0.50)
		if is_instance_valid(_scene_cam):
			var ztw := create_tween().set_parallel(true)
			ztw.tween_property(_scene_cam, "zoom", Vector2(1.12, 1.12), 0.70).set_ease(Tween.EASE_OUT)
			ztw.tween_property(_scene_cam, "position", Vector2(640, 396), 0.70).set_ease(Tween.EASE_OUT)
	elif idx == 9:
		# Los compañeros dan un paso atras mirando hacia otro lado ("espectadores otra vez")
		if is_instance_valid(_saeki_npc):
			_saeki_npc.call("walk_to", Vector2(812, 466), 0.45)
			_saeki_npc.call("face_dir", &"left")
		if is_instance_valid(_ichijo_npc):
			_ichijo_npc.call("walk_to", Vector2(452, 466), 0.45)
		if is_instance_valid(_classmate_l):
			_classmate_l.call("face_dir", &"left")
		if is_instance_valid(_classmate_r):
			_classmate_r.call("face_dir", &"right")


func _play_banishment_drop() -> void:
	if not GameState.status_appraised:
		GameState.appraise_healer_class()
	request_status_card.emit(&"hide")
	GameState.input_locked = true
	_banish_circle.visible = true
	_banish_particles.emitting = true
	await get_tree().create_timer(0.35).timeout
	AudioManager.play_sfx(&"banish_boom", 0.0, -3.0)
	AudioManager.play_sfx(&"invert_flip", 0.02, -4.0)
	GameState.fx_requested.emit(&"flash_crimson")

	if is_instance_valid(player):
		var tw := create_tween().set_parallel(true)
		tw.tween_property(player, "scale", Vector2(0.05, 2.0), 0.72).set_ease(Tween.EASE_IN)
		tw.tween_property(player, "modulate", GameState.COLORS["crimson_invert"], 0.45)
		await tw.finished

	await get_tree().create_timer(0.55).timeout
	GameState.fx_requested.emit(&"tension_clear")
	request_zone.emit(&"act2_labyrinth")
