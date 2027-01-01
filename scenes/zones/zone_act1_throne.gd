extends "res://scenes/zones/zone_base.gd"
## Acto I: Salon del Trono de Greyburk — Palacio Imperial Blanco 2x Pixel Art (100% fiel a Fotos 1-8 del manga).

var _saeki_npc: Node2D
var _ichijo_npc: Node2D
var _student_a_npc: Node2D
var _student_b_npc: Node2D
var _johannes_npc: Node2D
var _aries_npc: Node2D
var _elder_npc: Node2D
var _scene_cam: Camera2D
var _betrayal_dim: CanvasModulate
var _banish_circle: Node2D
var _banish_light: PointLight2D
var _banish_particles: CPUParticles2D
var _time: float = 0.0
var _dialog_line_idx: int = -1


func _ready() -> void:
	var solid: Array[Vector2i] = [
		Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1),
		Vector2i(1, 2), Vector2i(3, 2),
	]
	setup_tilemap_stage("res://assets/tilesets/throne_pixel_tiles.png", 20, 12, solid, Color("#2A2E40"), 32)
	AudioManager.play_bgm(&"throne", 1.0, -14.0)
	GameState.input_locked = true

	_paint_canonical_palace()
	_add_architecture_and_light()
	_spawn_cast()

	_scene_cam = Camera2D.new()
	_scene_cam.position = Vector2(640, 360)
	add_child(_scene_cam)
	_scene_cam.make_current()

	_betrayal_dim = CanvasModulate.new()
	_betrayal_dim.color = Color.WHITE
	add_child(_betrayal_dim)


func on_zone_entered() -> void:
	await get_tree().create_timer(0.38).timeout
	_start_throne_cutscene()


func _paint_canonical_palace() -> void:
	# 1. NAVE CENTRAL EN LOSAS CANONICAS DE MARMOL (x=2..17, Fotos 1, 2, 3, 6, 7!)
	for y in range(4, 11):
		for x in range(2, 18):
			if y == 4:
				set_floor(x, y, Vector2i(2, 0)) # Losa con sombra suave bajo el muro norte
			elif x == 2:
				set_floor(x, y, Vector2i(3, 0)) # Losa con sombra suave junto al escalon del pasillo oeste
			elif x == 17:
				set_floor(x, y, Vector2i(6, 1)) # Losa con sombra suave junto al escalon del pasillo este
			elif (x * 3 + y * 5) % 4 == 0:
				set_floor(x, y, Vector2i(1, 0)) # Losa pulida con veta sutil
			else:
				set_floor(x, y, Vector2i(0, 0)) # Losa canonica con juntas de pizarra y nodos

	# 2. PASILLOS LATERALES ELEVADOS CON ESCALON CONTINUO (las columnas largas van como sprites arquitectonicos 3/4!)
	for y in range(4, 11):
		if y == 4:
			set_floor(1, y, Vector2i(4, 2)) # Pasillo oeste sombreado bajo muro norte
			set_floor(18, y, Vector2i(5, 2)) # Pasillo este sombreado bajo muro norte
		else:
			set_floor(1, y, Vector2i(0, 2)) # Pasillo elevado oeste con escalon continuo
			set_floor(18, y, Vector2i(2, 2)) # Pasillo elevado este con escalon continuo

	# Muros exteriores en corte arquitectonico conectados al pixel con el techo y muro norte
	for y in range(4, 11):
		set_wall(0, y, Vector2i(1, 1))
		set_wall(19, y, Vector2i(2, 1))

	# Marco sur limpio en corte superior
	for x in range(0, 20):
		set_wall(x, 11, Vector2i(3, 1))

	# 3. Estrado Real Bajo y Elegante (x=5..14 = 320..960 px) + peldaño fino en y=5
	set_floor(5, 4, Vector2i(5, 0))
	set_floor(14, 4, Vector2i(6, 0))
	for x in range(6, 14):
		set_floor(x, 4, Vector2i(4, 0))

	set_floor(5, 5, Vector2i(4, 1))
	set_floor(14, 5, Vector2i(5, 1))
	for x in range(6, 14):
		set_floor(x, 5, Vector2i(7, 0))


func _add_architecture_and_light() -> void:
	# 1. Gran Muro Norte Monumental 100% Canonico (Fotos 1 y 6 — galeria de estandartes y pilastras, sin ventanales atras!)
	if ResourceLoader.exists("res://assets/art/backgrounds/bg_throne_wall_px.png"):
		var wall := Sprite2D.new()
		wall.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		wall.texture = load("res://assets/art/backgrounds/bg_throne_wall_px.png")
		wall.centered = false
		wall.position = Vector2(0, 0)
		wall.scale = Vector2(2.0, 2.0)
		wall.z_index = -8
		add_child(wall)

	# 2. Iluminacion arquitectonica realista sincronizada con las 2 parejas de columnas largas:
	#    - Sombras diagonales proyectadas desde las basas reales (y_base = 448 y 676) hacia la nave central
	#    - Haces oblicuos de luz natural entrando por los ventanales ENTRE las columnas (y = 320 y 520, Foto 8!)
	for col_base_y in [444.0, 672.0]:
		var sh_l := Polygon2D.new()
		sh_l.polygon = PackedVector2Array([
			Vector2(118.0, col_base_y - 22.0), Vector2(118.0, col_base_y + 10.0),
			Vector2(308.0, col_base_y + 58.0), Vector2(288.0, col_base_y + 12.0),
		])
		sh_l.color = Color(0.15, 0.17, 0.27, 0.17)
		sh_l.z_index = -5
		add_child(sh_l)

		var sh_r := Polygon2D.new()
		sh_r.polygon = PackedVector2Array([
			Vector2(1162.0, col_base_y - 22.0), Vector2(1162.0, col_base_y + 10.0),
			Vector2(972.0, col_base_y + 58.0), Vector2(992.0, col_base_y + 12.0),
		])
		sh_r.color = Color(0.15, 0.17, 0.27, 0.17)
		sh_r.z_index = -5
		add_child(sh_r)

	# Haces de luz solar entrando desde los ventanales laterales entre las columnas largas
	for gap_y in [318.0, 524.0]:
		# Brillo sutil del ventanal en el borde del muro lateral
		var wl := ColorRect.new()
		wl.position = Vector2(56.0, gap_y - 36.0)
		wl.size = Vector2(8.0, 72.0)
		wl.color = Color(1.0, 0.99, 0.94, 0.55)
		wl.z_index = -4
		add_child(wl)
		var wr := ColorRect.new()
		wr.position = Vector2(1216.0, gap_y - 36.0)
		wr.size = Vector2(8.0, 72.0)
		wr.color = Color(1.0, 0.99, 0.94, 0.55)
		wr.z_index = -4
		add_child(wr)

		var bl := Polygon2D.new()
		bl.polygon = PackedVector2Array([
			Vector2(64.0, gap_y - 36.0), Vector2(64.0, gap_y + 36.0),
			Vector2(410.0, gap_y + 114.0), Vector2(362.0, gap_y + 18.0),
		])
		bl.color = Color(1.0, 0.99, 0.93, 0.15)
		bl.z_index = -4
		add_child(bl)

		var br := Polygon2D.new()
		br.polygon = PackedVector2Array([
			Vector2(1216.0, gap_y - 36.0), Vector2(1216.0, gap_y + 36.0),
			Vector2(870.0, gap_y + 114.0), Vector2(918.0, gap_y + 18.0),
		])
		br.color = Color(1.0, 0.99, 0.93, 0.15)
		br.z_index = -4
		add_child(br)

	# Columnatas monumentales de marmol acanalado largo (72x196 px) sobre los pasillos elevados oeste y este
	if ResourceLoader.exists("res://assets/art/sprites/throne_tall_column_px.png"):
		var col_tex: Texture2D = load("res://assets/art/sprites/throne_tall_column_px.png")
		for col_base_y in [448.0, 676.0]:
			for is_right in [false, true]:
				var col_sp := Sprite2D.new()
				col_sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				col_sp.texture = col_tex
				col_sp.centered = false
				col_sp.flip_h = is_right
				var cx := 1186.0 if is_right else 94.0
				# Ancla exacta en la base de la columna (y=94 en nativo = 188 px -> base al ras de col_base_y!)
				col_sp.position = Vector2(cx - 36.0, col_base_y - 188.0)
				col_sp.scale = Vector2(2.0, 2.0)
				col_sp.z_index = 1
				add_child(col_sp)

	# Penumbra sutil en las esquinas laterales para enfocar la mirada al Trono y a Masamune
	for sx_poly in [
		PackedVector2Array([Vector2(0, 256), Vector2(210, 256), Vector2(150, 720), Vector2(0, 720)]),
		PackedVector2Array([Vector2(1070, 256), Vector2(1280, 256), Vector2(1280, 720), Vector2(1130, 720)]),
	]:
		var vig := Polygon2D.new()
		vig.polygon = sx_poly
		vig.color = Color(0.10, 0.12, 0.20, 0.14)
		vig.z_index = -3
		add_child(vig)

	# Motas sutiles de polvo iluminado flotando en el aire del palacio
	var dust := CPUParticles2D.new()
	dust.position = Vector2(640, 340)
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(520, 180)
	dust.direction = Vector2(0.15, 0.85)
	dust.spread = 35.0
	dust.gravity = Vector2.ZERO
	dust.initial_velocity_min = 6.0
	dust.initial_velocity_max = 16.0
	dust.scale_amount_min = 2.0
	dust.scale_amount_max = 3.5
	dust.lifetime = 7.0
	dust.amount = 26
	dust.color = Color(1.0, 0.96, 0.84, 0.42)
	dust.z_index = 3
	add_child(dust)

	# 3. Gran Trono Imperial Tallado centrado limpiamente sobre el estrado bajo (aire claro bajo el tapiz!)
	if ResourceLoader.exists("res://assets/art/sprites/throne_grand_px.png"):
		var throne := Sprite2D.new()
		throne.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		throne.texture = load("res://assets/art/sprites/throne_grand_px.png")
		throne.position = Vector2(640, 254)
		throne.scale = Vector2(2.0, 2.0)
		throne.z_index = -2
		add_child(throne)

	# 4. Banderolas colgantes sujetas con tirantes hasta el techo superior (y=0 -> CERO flotacion!) + sombra en pasillo
	if ResourceLoader.exists("res://assets/art/sprites/throne_side_banner_px.png"):
		var sb_tex: Texture2D = load("res://assets/art/sprites/throne_side_banner_px.png")
		for bx in [96.0, 1184.0]:
			var sb := Sprite2D.new()
			sb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sb.texture = sb_tex
			sb.centered = false
			sb.position = Vector2(bx - 32.0, 0.0) # Tirantes suben directo desde la barra hasta y=0!
			sb.scale = Vector2(2.0, 2.0)
			sb.z_index = 2
			add_child(sb)
			# Sombra sutil proyectada en el pasillo elevado debajo de la banderola
			var bsh := Polygon2D.new()
			bsh.polygon = PackedVector2Array([
				Vector2(bx - 24.0, 268.0), Vector2(bx + 24.0, 268.0),
				Vector2(bx + 18.0, 286.0), Vector2(bx - 18.0, 286.0),
			])
			bsh.color = Color(0.14, 0.16, 0.24, 0.16)
			bsh.z_index = -4
			add_child(bsh)


func _spawn_cast() -> void:
	# PUESTA EN ESCENA CANONICA DE LA FOTO 1 (sin clones duplicados y sin solapamientos de etiquetas!):
	# - Rey Johannes solo e imponente en el Trono central
	# - Princesa Aries sobre el estrado blanco a la izquierda del trono
	# - Sabio Real adelantado al borde derecho del estrado
	_johannes_npc = _spawn_npc_pos(Vector2(640, 326), "res://assets/spritesheets/npc_johannes_sheet.png", &"down", "REY JOHANNES", GameState.COLORS["gold_emissary"])
	if _johannes_npc.get("name_label") != null:
		(_johannes_npc.get("name_label") as Label).position.y = -154
	_aries_npc = _spawn_npc_pos(Vector2(516, 338), "res://assets/spritesheets/npc_aries_sheet.png", &"down", "PRINCESA ARIES", GameState.COLORS["crimson_invert"])
	_elder_npc = _spawn_npc_pos(Vector2(764, 348), "res://assets/spritesheets/npc_elder_sheet.png", &"down", "SABIO REAL", GameState.COLORS["ink_muted"])
	if _elder_npc.get("name_label") != null:
		(_elder_npc.get("name_label") as Label).position.y = -92

	# INVOCADOS EN LA NAVE CENTRAL DE MARMOL (bien espaciados sobre la caja de dialogo y=516, cero cruces con Aries/Sabio!)
	spawn_player_at_tile(9, 7, &"up")
	player.position = Vector2(640, 488)
	player.call("set_facing", &"up")

	_ichijo_npc = _spawn_npc_pos(Vector2(424, 492), "res://assets/spritesheets/npc_ichijo_sheet.png", &"up", "ICHIJO", GameState.COLORS["ink_light"])
	_saeki_npc = _spawn_npc_pos(Vector2(856, 492), "res://assets/spritesheets/npc_saeki_sheet.png", &"up", "SAEKI", GameState.COLORS["ink_light"])

	# Compañeros de clase invocados formando semicírculo exterior (sin etiqueta flotante para mantener foco en el elenco principal)
	_student_a_npc = _spawn_npc_pos(Vector2(306, 474), "res://assets/spritesheets/npc_student_a_sheet.png", &"up")
	_student_b_npc = _spawn_npc_pos(Vector2(974, 474), "res://assets/spritesheets/npc_student_b_sheet.png", &"up")

	# Circulo magico carmesi del "Sistema de Seguridad" bajo Masamune
	_banish_circle = Node2D.new()
	_banish_circle.position = Vector2(640, 488)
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

	_banish_light = add_point_light(Vector2(640, 488), GameState.COLORS["crimson_invert"], 0.0, 1.8)
	_banish_light.enabled = false

	_banish_particles = CPUParticles2D.new()
	_banish_particles.position = Vector2(640, 488)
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
	if _banish_circle and _banish_circle.visible:
		_banish_circle.rotation += delta * 4.0
		_banish_circle.scale = Vector2.ONE * (1.0 + sin(_time * 12.0) * 0.08)


func _start_throne_cutscene() -> void:
	request_dialog_scene.emit(&"act1_throne_summon", _play_banishment_drop)


func on_dialog_line(idx: int, _entry: Dictionary) -> void:
	_dialog_line_idx = idx
	if idx == 3:
		GameState.appraise_healer_class()
		request_status_card.emit(&"throne")
	elif idx == 5:
		request_status_card.emit(&"hide")
		var en := GameState.language == &"en"
		if is_instance_valid(_saeki_npc):
			_saeki_npc.call("set_label", "SAEKI (SAGE)" if en else "SAEKI (SABIO)", GameState.COLORS["gold_emissary"])
			_saeki_npc.call("walk_to", Vector2(744, 488), 0.60, &"left")
		if is_instance_valid(_ichijo_npc):
			_ichijo_npc.call("set_label", "ICHIJO (HERO)" if en else "ICHIJO (HÉROE)", GameState.COLORS["cyan_heal"])
			_ichijo_npc.call("face_dir", &"right")
		if is_instance_valid(_student_a_npc):
			_student_a_npc.call("face_dir", &"right")
		if is_instance_valid(_student_b_npc):
			_student_b_npc.call("face_dir", &"left")
	elif idx == 7:
		AudioManager.play_sfx(&"royal_gong", 0.0, -6.0)
		if is_instance_valid(_aries_npc):
			# dx (58) > dy (46) para que Aries use su caminata lateral de vestido real y luego mire al sur!
			_aries_npc.call("walk_to", Vector2(574, 384), 0.68, &"down")
		if is_instance_valid(_betrayal_dim):
			var dtw := create_tween()
			dtw.tween_property(_betrayal_dim, "color", Color(0.66, 0.62, 0.72, 1.0), 0.75)
	elif idx == 8:
		_banish_circle.visible = true
		_banish_light.enabled = true
		_banish_light.energy = 2.0
		_banish_particles.emitting = true
		# Al activarse el circulo bajo Masamune, Saeki da un solo paso corto atras para no tocarlo, pero sigue observando!
		if is_instance_valid(_saeki_npc):
			_saeki_npc.call("walk_to", Vector2(788, 492), 0.38, &"left")
		if is_instance_valid(_betrayal_dim):
			var dtw2 := create_tween()
			dtw2.tween_property(_betrayal_dim, "color", Color(0.42, 0.30, 0.38, 1.0), 0.50)
		if is_instance_valid(_scene_cam):
			var ztw := create_tween().set_parallel(true)
			ztw.tween_property(_scene_cam, "zoom", Vector2(1.12, 1.12), 0.70).set_ease(Tween.EASE_OUT)
			ztw.tween_property(_scene_cam, "position", Vector2(640, 412), 0.70).set_ease(Tween.EASE_OUT)
	elif idx == 9:
		# Canon Cap. 1 ("Nadie se mueve"):
		# Nadie da la espalda ni interviene: Ichijo se queda inmóvil observando fijamente a Masamune,
		# igual que Saeki y el resto de compañeros invocados, mientras Masamune busca ayuda a ambos lados.
		if is_instance_valid(_ichijo_npc):
			_ichijo_npc.call("face_dir", &"right")
		if is_instance_valid(_saeki_npc):
			_saeki_npc.call("face_dir", &"left")
		if is_instance_valid(_student_a_npc):
			_student_a_npc.call("face_dir", &"right")
		if is_instance_valid(_student_b_npc):
			_student_b_npc.call("face_dir", &"left")
		# Masamune busca ayuda mirando desesperado a ambos lados antes de quedarse solo
		_play_masamune_plea_glances()
	elif idx == 10:
		# Masamune vuelve la mirada al frente ("¡¡¡LOS MATARÉ!!!") clavando los ojos en Aries y el Rey!
		if is_instance_valid(player):
			player.call("set_facing", &"up")


func _play_masamune_plea_glances() -> void:
	if not is_instance_valid(player):
		return
	player.call("set_facing", &"right")
	await get_tree().create_timer(0.45).timeout
	if is_instance_valid(player) and _dialog_line_idx == 9:
		player.call("set_facing", &"left")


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
