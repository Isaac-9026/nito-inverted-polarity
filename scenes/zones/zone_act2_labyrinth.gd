extends "res://scenes/zones/zone_base.gd"
## Acto II: Laberinto del Abismo (42x28 en 2x Pixel Art — Fiel al Cap. 2, sin mecánicas extra):
##   Sector 1 (SO): Gruta de Caída natural de tierra compacta, cráter, estalagmitas y roca estratificada (Foto 1)
##   Sector 2 (O/NO): Túneles de cueva con cámara de estalagmitas y pasaje de transición tierra -> losas rotas
##   Sector 3 (C/SE): Corredores y Sala de Pilares de piedra del laberinto antiguo (Foto 7)
##   Sector 4 (NE): Sala de los 3 Cofres 100% canónica (vigas/puntales de madera, pasillo oscuro este y los 3 cofres)

const MAP_COLS := 42
const MAP_ROWS := 28

var _walkable: Array = []

var _vault_discovered: bool = false
var _chest1_opened: bool = false
var _chest2_drunk: bool = false
var _chest3_triggered: bool = false

var _chest1_spr: Sprite2D
var _chest2_spr: Sprite2D
var _chest3_spr: Sprite2D
var _tex_chest_closed: Texture2D
var _tex_chest_open: Texture2D

var _chest2_light: PointLight2D
var _chest3_light: PointLight2D
var _chest1_lbl: Label
var _chest2_lbl: Label
var _chest3_lbl: Label
var _mimic_reveal: Sprite2D
var _shattered_vial: Node2D

var _base_torch_energy: float = 1.92
var _base_torch_scale: float = 2.95
var _base_torch_col: Color = Color(1.0, 0.83, 0.56, 1.0)
var _time: float = 0.0


func _ready() -> void:
	var solid: Array[Vector2i] = [
		Vector2i(3, 0),
		Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2),
		Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2), Vector2i(7, 2),
		Vector2i(1, 3), Vector2i(2, 3), Vector2i(5, 3),
	]
	setup_tilemap_stage("res://assets/tilesets/abyss_pixel_tiles.png", MAP_COLS, MAP_ROWS, solid, Color("#0D0C11"), 32)
	AudioManager.play_bgm(&"labyrinth", 1.2, -13.0)

	# Penumbra cavernaria cálida (el Cofre 2 amplifica la visión nocturna como en el Cap. 2!)
	enable_2d_lighting(Color(0.30, 0.28, 0.33, 1.0))
	add_drifting_fog(Color(0.20, 0.16, 0.24, 0.18), 0.38, 0.014)

	_carve_and_paint_labyrinth()
	_add_architecture_and_props()

	# Masamune inicia caminando en la Gruta de Caída (SO) portando la antorcha del Cap. 2
	spawn_player_at_tile(7, 22, &"up")
	player.call("set_torch_visible", true)
	player.call("set_light_enabled", true, _base_torch_energy, _base_torch_scale, _base_torch_col)

	_setup_vault_and_chests()


func on_zone_entered() -> void:
	GameState.input_locked = true
	await get_tree().create_timer(0.32).timeout
	if is_instance_valid(player):
		await player.call("walk_cutscene_to", tile_to_world(7, 21) + Vector2(0, 16), 0.45)
	await get_tree().create_timer(0.15).timeout
	_play_wake_dialogue()


func _carve_rect(x0: int, y0: int, x1: int, y1: int) -> void:
	for y in range(maxi(1, y0), mini(MAP_ROWS - 1, y1 + 1)):
		for x in range(maxi(1, x0), mini(MAP_COLS - 1, x1 + 1)):
			_walkable[y][x] = true


func _is_walk(x: int, y: int) -> bool:
	if x < 0 or x >= MAP_COLS or y < 0 or y >= MAP_ROWS:
		return false
	return _walkable[y][x]


func _is_cave_biome(x: int, _y: int) -> bool:
	# Todo el sector oeste (gruta de caida, tuneles de tierra y camara de estalagmitas) es cueva organica
	return x <= 17


func _near_cave_walkable(x: int, y: int, radius: int) -> bool:
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var nx := x + dx
			var ny := y + dy
			if _is_walk(nx, ny) and _is_cave_biome(nx, ny):
				return true
	return false


func _carve_and_paint_labyrinth() -> void:
	_walkable.clear()
	for _y in MAP_ROWS:
		var row: Array[bool] = []
		row.resize(MAP_COLS)
		row.fill(false)
		_walkable.append(row)

	# --- SECTOR 1: Gruta de Caída (SO — silueta orgánica de cueva de tierra y roca, Foto 1!) ---
	_carve_rect(4, 20, 12, 24)
	_carve_rect(5, 18, 11, 25)
	_carve_rect(3, 21, 4, 23)

	# --- SECTOR 2: Túneles de Cueva + Cámara de Estalagmitas (O / NO) ---
	_carve_rect(7, 13, 9, 18)     # Túnel principal subiendo desde la Gruta
	_carve_rect(5, 11, 13, 14)    # Bifurcación terrosa central
	_carve_rect(5, 8, 6, 11)      # Pasaje hacia la cámara noroeste
	_carve_rect(4, 4, 11, 8)      # Cámara de Estalagmitas (NO)
	_carve_rect(3, 5, 4, 7)       # Borde orgánico oeste de la cámara
	_carve_rect(5, 3, 10, 4)      # Techo curvo de la cámara NO

	# Pasaje de transición Cueva de Tierra -> Laberinto de Piedra (con ligero quiebre natural!)
	_carve_rect(13, 12, 17, 14)
	_carve_rect(16, 13, 22, 15)

	# --- SECTOR 3: Sala de Pilares y Galerías de Piedra del Laberinto (Centro-Este / SE — Foto 7!) ---
	_carve_rect(22, 13, 33, 19)   # Gran Sala de Pilares de piedra
	_carve_rect(22, 19, 24, 25)   # Galería sur-oeste
	_carve_rect(33, 16, 36, 25)   # Galería este-sur
	_carve_rect(22, 23, 36, 25)   # Corredor sur rodeando el bloque central de mampostería

	# --- SECTOR 4: LA SALA DE LOS 3 COFRES (NE — 100% canónica Cap. 2, acceso directo abierto!) ---
	_carve_rect(27, 10, 29, 13)   # Amplio corredor norte abierto entrando a la cámara
	_carve_rect(21, 6, 37, 10)    # Sala de los 3 Cofres (17x5 tiles bajo el muro norte de madera/ladrillo)

	# 1. Pintar pisos (tierra orgánica continua -> transición losas rotas -> losas desgastadas del manga)
	for y in MAP_ROWS:
		for x in MAP_COLS:
			if not _is_walk(x, y):
				continue
			var north_solid := not _is_walk(x, y - 1)
			var west_solid := not _is_walk(x - 1, y)
			var east_solid := not _is_walk(x + 1, y)

			if x <= 15:
				# Bioma Cueva de Tierra (tierra húmeda compacta sin costuras de rejilla!)
				if north_solid:
					set_floor(x, y, Vector2i(2, 1)) # Tierra con AO bajo risco de cueva
				elif west_solid:
					set_floor(x, y, Vector2i(3, 3))
				elif east_solid:
					set_floor(x, y, Vector2i(4, 3))
				elif (x == 10 and y == 23) or (x == 5 and y == 6) or (x == 12 and y == 13):
					set_floor(x, y, Vector2i(6, 3)) # Tierra con musgo húmedo sutil
				else:
					var h := (x * 7 + y * 13 + (x * y) % 5) % 4
					var earth_variants := [Vector2i(5, 0), Vector2i(6, 0), Vector2i(7, 0), Vector2i(7, 3)]
					set_floor(x, y, earth_variants[h])
			elif x <= 19:
				# Pasaje de transición natural: tierra compacta + losas antiguas medio enterradas!
				if north_solid:
					set_floor(x, y, Vector2i(2, 1) if x <= 17 else Vector2i(2, 0))
				elif x <= 17:
					set_floor(x, y, Vector2i(0, 1)) # Tierra con pocas losas rotas
				else:
					set_floor(x, y, Vector2i(1, 1)) # Tierra con losas densas -> enlaza con piedra!
			else:
				# Bioma Laberinto de Piedra (losas desgastadas suaves del manga — sin rejilla negra!)
				if north_solid:
					set_floor(x, y, Vector2i(2, 0))
				elif west_solid:
					set_floor(x, y, Vector2i(6, 1))
				elif east_solid:
					set_floor(x, y, Vector2i(7, 1))
				else:
					var sv := (x * 5 + y * 11) % 3
					var stone_variants := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(4, 0)]
					set_floor(x, y, stone_variants[sv])

	# Umbral de madera frente al pasillo oscuro de salida en la esquina noreste de la Sala de los 3 Cofres
	set_floor(35, 6, Vector2i(0, 3))
	set_floor(36, 6, Vector2i(0, 3))

	# 2. Pintar muros 3/4 de 2 tiles de altura (Roca estratificada en cueva + Ladrillos en laberinto)
	for y in MAP_ROWS:
		for x in MAP_COLS:
			if _is_walk(x, y):
				continue

			# Colisión sólida detrás del muro norte canónico de la Sala de los 3 Cofres (x=21..37, y=2..5)
			if x >= 21 and x <= 37 and y >= 2 and y <= 5:
				set_wall(x, y, Vector2i(3, 0))
				continue

			var floor_s := _is_walk(x, y + 1)
			var floor_s2 := _is_walk(x, y + 2)
			var floor_n := _is_walk(x, y - 1)
			var floor_e := _is_walk(x + 1, y)
			var floor_w := _is_walk(x - 1, y)
			var cave := _is_cave_biome(x, y)
			# Variante de risco dependiente solo de X para que techo y base de la roca coincidan pixel a pixel!
			var cliff_b := ((x + int(x / 3)) % 2) == 1

			if floor_s:
				if cave:
					set_wall(x, y, Vector2i(6, 2) if cliff_b else Vector2i(3, 2))
				elif (x * 5 + y * 11) % 7 == 0:
					set_wall(x, y, Vector2i(4, 2)) # Ladrillo con grieta y musgo sutil
				else:
					set_wall(x, y, Vector2i(1, 2))
			elif floor_s2:
				if cave:
					set_wall(x, y, Vector2i(5, 2) if cliff_b else Vector2i(2, 2))
				else:
					set_wall(x, y, Vector2i(0, 2))
			elif floor_e:
				set_wall(x, y, Vector2i(1, 3) if cave else Vector2i(4, 1))
			elif floor_w:
				set_wall(x, y, Vector2i(2, 3) if cave else Vector2i(5, 1))
			elif floor_n:
				set_wall(x, y, Vector2i(7, 2) if cave else Vector2i(3, 1))
			elif cave and _near_cave_walkable(x, y, 2):
				set_wall(x, y, Vector2i(5, 3)) # Anillo sutil de roca de techo subterráneo alrededor de la cueva
			else:
				set_wall(x, y, Vector2i(3, 0))


func _place_ground_decal(tex_path: String, world_pos: Vector2, flip_h: bool = false, z_ord: int = -4) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var sp := Sprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.texture = load(tex_path)
	sp.position = world_pos
	sp.scale = Vector2(2.0, 2.0)
	sp.flip_h = flip_h
	sp.z_index = z_ord
	add_child(sp)


func _place_rock_prop(tex_path: String, world_pos: Vector2, col_size: Vector2, y_off: float, flip_h: bool = false) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	# Anclar el nodo contenedor en la base real del prop para que el Y-Sort de actors_layer sea 100% exacto!
	var holder := Node2D.new()
	holder.position = world_pos + Vector2(0.0, 12.0)
	actors_layer.add_child(holder)

	var sp := Sprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.texture = load(tex_path)
	sp.position = Vector2(0.0, y_off - 12.0)
	sp.scale = Vector2(2.0, 2.0)
	sp.flip_h = flip_h
	holder.add_child(sp)

	if col_size.x > 0.0:
		var body := StaticBody2D.new()
		body.position = world_pos + Vector2(0, 6.0)
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = col_size
		cs.shape = rect
		body.add_child(cs)
		add_child(body)


func _add_architecture_and_props() -> void:
	# 1. MURO NORTE CANÓNICO DE LA SALA DE LOS 3 COFRES (x=21..37, y=2..5 -> pos 1344, 128!)
	if ResourceLoader.exists("res://assets/art/backgrounds/bg_abyss_vault_wall_px.png"):
		var vw := Sprite2D.new()
		vw.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		vw.texture = load("res://assets/art/backgrounds/bg_abyss_vault_wall_px.png")
		vw.centered = false
		vw.position = Vector2(21.0 * CELL_PX, 2.0 * CELL_PX)
		vw.scale = Vector2(2.0, 2.0)
		vw.z_index = -3
		add_child(vw)

	# 2. Cráter de caída en tierra compacta + haz tenue y frío difuminado suavemente hacia el suelo (cero cortes duros!)
	var c_pos := tile_to_world(7, 22)
	_place_ground_decal("res://assets/art/sprites/abyss_crater_px.png", c_pos + Vector2(0, -4), false, -4)
	var rift := Polygon2D.new()
	rift.polygon = PackedVector2Array([
		c_pos + Vector2(-54, -340), c_pos + Vector2(54, -340),
		c_pos + Vector2(96, 56), c_pos + Vector2(-96, 56),
	])
	rift.vertex_colors = PackedColorArray([
		Color(0.56, 0.60, 0.86, 0.13), Color(0.56, 0.60, 0.86, 0.13),
		Color(0.56, 0.60, 0.86, 0.0),  Color(0.56, 0.60, 0.86, 0.0),
	])
	rift.z_index = 2
	add_child(rift)
	add_point_light(c_pos, Color(0.60, 0.64, 0.88, 1.0), 0.62, 2.2, false)

	# 3. Charcos subterráneos, polvo/tierra derramada en la transición y grietas estilo manga
	_place_ground_decal("res://assets/art/sprites/abyss_puddle_px.png", tile_to_world(10, 23) + Vector2(-8, 4), false, -4)
	_place_ground_decal("res://assets/art/sprites/abyss_puddle_px.png", tile_to_world(8, 6) + Vector2(10, 2), true, -4)
	_place_ground_decal("res://assets/art/sprites/abyss_puddle_px.png", tile_to_world(28, 24) + Vector2(0, 4), false, -4)

	# Tierra y grava polvorienta rompiendo orgánicamente la unión cueva -> losas de piedra!
	_place_ground_decal("res://assets/art/sprites/abyss_dirt_spill_px.png", tile_to_world(16, 14) + Vector2(12, 4), false, -4)
	_place_ground_decal("res://assets/art/sprites/abyss_dirt_spill_px.png", tile_to_world(19, 13) + Vector2(26, 10), true, -4)
	_place_ground_decal("res://assets/art/sprites/abyss_dirt_spill_px.png", tile_to_world(19, 15) + Vector2(20, -6), false, -4)
	_place_ground_decal("res://assets/art/sprites/abyss_dirt_spill_px.png", tile_to_world(34, 24) + Vector2(-12, -4), true, -4)

	# Grietas estilo manga (Foto 1 "PASO PASO" + Foto 7!) en puntos clave del recorrido
	_place_ground_decal("res://assets/art/sprites/abyss_fissure_px.png", tile_to_world(8, 16), false, -4)
	_place_ground_decal("res://assets/art/sprites/abyss_fissure_px.png", tile_to_world(25, 16), true, -4)
	_place_ground_decal("res://assets/art/sprites/abyss_fissure_px.png", tile_to_world(31, 8) + Vector2(0, 12), false, -4)

	# 4. Estalagmitas, rocas de cueva y montículos de tierra/derrumbe (puramente ambientales!)
	_place_rock_prop("res://assets/art/sprites/abyss_stalagmite_a_px.png", tile_to_world(4, 20), Vector2(46, 26), -36.0, false)
	_place_rock_prop("res://assets/art/sprites/abyss_stalagmite_b_px.png", tile_to_world(11, 20), Vector2(64, 28), -18.0, false)
	_place_rock_prop("res://assets/art/sprites/abyss_stalagmite_b_px.png", tile_to_world(4, 24), Vector2(60, 26), -18.0, true)

	# Cámara de Estalagmitas (NO), bifurcación y rocas naturales enmarcando el paso cueva -> piedra!
	_place_rock_prop("res://assets/art/sprites/abyss_stalagmite_a_px.png", tile_to_world(4, 5), Vector2(46, 26), -36.0, true)
	_place_rock_prop("res://assets/art/sprites/abyss_stalagmite_a_px.png", tile_to_world(10, 5), Vector2(46, 26), -36.0, false)
	_place_rock_prop("res://assets/art/sprites/abyss_rubble_mound_px.png", tile_to_world(7, 4), Vector2(92, 34), -18.0, false)
	_place_rock_prop("res://assets/art/sprites/abyss_stalagmite_b_px.png", tile_to_world(12, 11), Vector2(60, 26), -18.0, false)
	_place_rock_prop("res://assets/art/sprites/abyss_stalagmite_b_px.png", tile_to_world(18, 15) + Vector2(-12, 16), Vector2(48, 22), -18.0, true)

	# Derrumbe natural en la esquina del corredor sur de piedra
	_place_rock_prop("res://assets/art/sprites/abyss_rubble_mound_px.png", tile_to_world(35, 24), Vector2(88, 34), -18.0, true)

	# 5. Pilares cuadrados de ladrillo de piedra (exacto Foto 7!) con Y-Sort real en actors_layer y colision solida en TODOS!
	if ResourceLoader.exists("res://assets/art/sprites/abyss_pillar_px.png"):
		var pil_tex: Texture2D = load("res://assets/art/sprites/abyss_pillar_px.png")
		var pillar_tiles: Array[Vector2i] = [
			Vector2i(18, 13),                   # Jamba de piedra incrustada contra el muro norte en el portal cueva->piedra
			Vector2i(24, 17), Vector2i(31, 17), # Par principal de pilares en la Gran Sala (cero solapamiento!)
			Vector2i(28, 25),                   # Pilar central en la galería sur
			Vector2i(22, 9),  Vector2i(36, 9),  # Pilares flanqueando la Sala de los 3 Cofres
		]
		for pt in pillar_tiles:
			var ppos := tile_to_world(pt.x, pt.y)
			# Si es la jamba del portal cueva->piedra, la pegamos al muro norte para bloquear atras sin cerrar el pasillo!
			if pt == Vector2i(18, 13):
				ppos += Vector2(-24.0, -24.0)
			var py_base := ppos.y + 24.0
			var psh := Polygon2D.new()
			psh.polygon = PackedVector2Array([
				Vector2(ppos.x - 22.0, py_base - 14.0), Vector2(ppos.x + 26.0, py_base - 14.0),
				Vector2(ppos.x + 64.0, py_base + 18.0), Vector2(ppos.x + 12.0, py_base + 18.0),
			])
			psh.color = Color(0.03, 0.03, 0.06, 0.30)
			psh.z_index = -3
			add_child(psh)

			# Anclar el pilar en su base exacta dentro de actors_layer (y_sort_enabled=true -> Masamune delante si pasa al sur!)
			var pil_holder := Node2D.new()
			pil_holder.position = Vector2(ppos.x, py_base)
			actors_layer.add_child(pil_holder)

			var pil := Sprite2D.new()
			pil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pil.texture = pil_tex
			pil.centered = false
			pil.position = Vector2(-36.0, -196.0)
			pil.scale = Vector2(2.0, 2.0)
			pil_holder.add_child(pil)

			# Colisión sólida en TODOS los pilares (incluyendo 18,13!) cubriendo toda la basa de piedra
			var body := StaticBody2D.new()
			body.position = Vector2(ppos.x, py_base - 16.0)
			var cs := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(66.0, 32.0)
			cs.shape = rect
			body.add_child(cs)
			add_child(body)

	# 6. Luces ambientales muy sutiles en pasaje de piedra y corredor este de la bóveda
	add_point_light(tile_to_world(28, 16), Color(0.76, 0.68, 0.56, 1.0), 0.44, 2.3, true)
	add_point_light(tile_to_world(35, 6) + Vector2(32, -16), Color(0.62, 0.66, 0.84, 1.0), 0.42, 1.6, false)

	# 7. Motas de polvo subterráneo flotando en el aire
	var dust := CPUParticles2D.new()
	dust.position = Vector2(MAP_COLS * CELL_PX * 0.5, MAP_ROWS * CELL_PX * 0.5)
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(MAP_COLS * CELL_PX * 0.48, MAP_ROWS * CELL_PX * 0.46)
	dust.direction = Vector2(0.08, -0.92)
	dust.spread = 45.0
	dust.gravity = Vector2.ZERO
	dust.initial_velocity_min = 4.0
	dust.initial_velocity_max = 12.0
	dust.scale_amount_min = 2.0
	dust.scale_amount_max = 3.0
	dust.lifetime = 7.0
	dust.amount = 75
	dust.color = Color(0.86, 0.82, 0.76, 0.24)
	dust.z_index = 3
	add_child(dust)


func _setup_vault_and_chests() -> void:
	# 1. Trigger automático al entrar a la Sala de los 3 Cofres ("Cuando me di cuenta, ya estaba en esta habitación...")
	var vault_trigger := Area2D.new()
	vault_trigger.position = Vector2(28.5 * CELL_PX, 10.2 * CELL_PX)
	vault_trigger.collision_layer = 0
	vault_trigger.collision_mask = 1
	var vcs := CollisionShape2D.new()
	var vrect := RectangleShape2D.new()
	vrect.size = Vector2(200.0, 56.0)
	vcs.shape = vrect
	vault_trigger.add_child(vcs)
	vault_trigger.body_entered.connect(func(b: Node2D) -> void:
		if b == player and not _vault_discovered:
			_vault_discovered = true
			request_dialog_scene.emit(&"act2_vault_discover", Callable())
	)
	add_child(vault_trigger)

	# 2. LOS 3 COFRES CANÓNICOS DEL CAP. 2 (x=21..37, y=6..10 — centrados entre los postes de madera!)
	if ResourceLoader.exists("res://assets/art/sprites/abyss_chest_closed_px.png"):
		_tex_chest_closed = load("res://assets/art/sprites/abyss_chest_closed_px.png")
	if ResourceLoader.exists("res://assets/art/sprites/abyss_chest_open_px.png"):
		_tex_chest_open = load("res://assets/art/sprites/abyss_chest_open_px.png")

	# Muro norte de la Sala termina en y=6*64 = 384 px; cofres en y=428 px, espaciados 96 px (fila cerrada canónica!)
	var chest_y := 428.0
	var c1 := Vector2(1682.0, chest_y)
	_chest1_spr = _spawn_chest_prop(c1)
	_chest1_lbl = add_world_label(c1 + Vector2(0, -80), "COFRE 1", GameState.COLORS["ink_light"])
	add_interactable(c1 + Vector2(0, 28), 64.0, "[E] ABRIR COFRE 1", _on_open_chest_1)

	var c2 := Vector2(1778.0, chest_y)
	_chest2_spr = _spawn_chest_prop(c2)
	_chest2_light = add_point_light(c2 + Vector2(0, -6), GameState.COLORS["violet_pact"], 1.15, 1.90, true)
	_chest2_lbl = add_world_label(c2 + Vector2(0, -80), "COFRE 2", GameState.COLORS["violet_pact"])
	add_interactable(c2 + Vector2(0, 28), 64.0, "[E] ABRIR COFRE 2", _on_open_chest_2)

	var c3 := Vector2(1874.0, chest_y)
	_chest3_spr = _spawn_chest_prop(c3)
	_chest3_light = add_point_light(c3 + Vector2(0, -6), GameState.COLORS["gold_emissary"], 0.78, 1.55, true)
	_chest3_lbl = add_world_label(c3 + Vector2(0, -80), "COFRE 3", GameState.COLORS["gold_emissary"])
	add_interactable(c3 + Vector2(0, 28), 64.0, "[E] ABRIR COFRE 3", _on_open_chest_3)

	# Frasco roto de la Medicina Secreta en el suelo (visible tras beber Cofre 2)
	_shattered_vial = Node2D.new()
	_shattered_vial.position = c2 + Vector2(18.0, 42.0)
	_shattered_vial.visible = false
	for shard in [Vector2(-6, 0), Vector2(4, -3), Vector2(9, 4), Vector2(-2, 5)]:
		var r := ColorRect.new()
		r.position = shard
		r.size = Vector2(4, 3)
		r.color = Color(0.76, 0.56, 0.96, 0.85)
		_shattered_vial.add_child(r)
	add_child(_shattered_vial)

	# Imitador Nv. 500 oculto hasta abrir el Cofre 3
	_mimic_reveal = Sprite2D.new()
	_mimic_reveal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/art/sprites/mimic_lv500_px.png"):
		_mimic_reveal.texture = load("res://assets/art/sprites/mimic_lv500_px.png")
	_mimic_reveal.position = c3 + Vector2(0, -18)
	_mimic_reveal.scale = Vector2(0.1, 0.1)
	_mimic_reveal.visible = false
	actors_layer.add_child(_mimic_reveal)


func _spawn_chest_prop(pos: Vector2) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _tex_chest_closed != null:
		sp.texture = _tex_chest_closed
	sp.position = pos + Vector2(0, -24.0)
	sp.scale = Vector2(2.0, 2.0)
	actors_layer.add_child(sp)

	var body := StaticBody2D.new()
	body.position = pos + Vector2(0, -6.0)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(76.0, 34.0)
	cs.shape = rect
	body.add_child(cs)
	add_child(body)
	return sp


func _process(delta: float) -> void:
	super._process(delta)
	_time += delta
	if is_instance_valid(player):
		var flicker := sin(_time * 8.3) * 0.08 + sin(_time * 14.7) * 0.05
		player.call("set_light_enabled", true, _base_torch_energy + flicker, _base_torch_scale + flicker * 0.16, _base_torch_col)

	if _chest3_triggered and _mimic_reveal and _mimic_reveal.visible:
		_mimic_reveal.position.y = 410.0 + roundf(sin(_time * 12.0) * 3.0)


func _play_wake_dialogue() -> void:
	request_dialog_scene.emit(&"act2_abyss_wake", func() -> void:
		request_status_card.emit(&"hide")
	)


func on_dialog_line(idx: int, entry: Dictionary) -> void:
	var spk: String = entry.get("speaker", "")
	if not _vault_discovered and not _chest2_drunk and idx == 1 and (spk.begins_with("SISTEMA") or spk.begins_with("SYSTEM")):
		request_status_card.emit(&"syndrome")
	elif not _chest2_drunk and idx >= 2:
		request_status_card.emit(&"hide")
	if not _chest2_drunk and not _chest3_triggered and (spk.begins_with("VOZ") or spk.begins_with("VOICE")):
		_base_torch_energy = 1.25
		_base_torch_scale = 1.75
		_base_torch_col = Color(0.68, 0.42, 0.96, 1.0)
	if _chest3_triggered and idx == 3 and (spk.begins_with("SISTEMA") or spk.begins_with("SYSTEM")):
		request_status_card.emit(&"reversal")


func _on_open_chest_1() -> void:
	if _chest1_opened:
		return
	_chest1_opened = true
	if _chest1_spr != null and _tex_chest_open != null:
		_chest1_spr.texture = _tex_chest_open
		_chest1_spr.position.y -= 6.0
	_chest1_lbl.text = "COFRE 1 (VACÍO)"
	_chest1_lbl.add_theme_color_override("font_color", GameState.COLORS["ink_muted"])
	request_dialog_scene.emit(&"act2_chest_1_empty", Callable())


func _on_open_chest_2() -> void:
	if _chest2_drunk:
		return
	if _chest2_spr != null and _tex_chest_open != null:
		_chest2_spr.texture = _tex_chest_open
		_chest2_spr.position.y -= 6.0
	request_dialog_scene.emit(&"act2_chest_2_medicine", _on_medicine_drunk)


func _on_medicine_drunk() -> void:
	_chest2_drunk = true
	if _shattered_vial != null:
		_shattered_vial.visible = true
	_chest2_light.energy = 0.28
	_chest2_lbl.text = "COFRE 2 (BEBIDO)"
	_chest2_lbl.add_theme_color_override("font_color", GameState.COLORS["ink_muted"])
	_chest3_lbl.text = "COFRE 3 (!)"
	_chest3_lbl.add_theme_color_override("font_color", GameState.COLORS["crimson_invert"])
	_chest3_light.color = GameState.COLORS["crimson_invert"]
	_chest3_light.energy = 1.85

	# Canon Cap. 2 ("¿Mi visión... mejoró?"): se ilumina claramente toda la cámara y el laberinto!
	AudioManager.play_bgm(&"labyrinth", 1.2, -13.0)
	_base_torch_energy = 2.18
	_base_torch_scale = 3.45
	_base_torch_col = Color(0.96, 0.89, 0.94, 1.0)
	if _canvas_mod != null:
		var tw := create_tween()
		tw.tween_property(_canvas_mod, "color", Color(0.52, 0.52, 0.60, 1.0), 0.75).set_ease(Tween.EASE_OUT)


func _on_open_chest_3() -> void:
	if _chest3_triggered:
		return
	if not _chest2_drunk:
		request_dialog_scene.emit(&"act2_chest_need_bottle", Callable())
		return

	_chest3_triggered = true
	GameState.input_locked = true
	GameState.set_mimic_bite_wound()
	if _chest3_spr != null:
		_chest3_spr.visible = false

	GameState.fx_requested.emit(&"flash_crimson")
	_mimic_reveal.visible = true
	var pop := create_tween()
	pop.tween_property(_mimic_reveal, "scale", Vector2(2.15, 2.15), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_chest3_lbl.text = "¡IMITADOR (NV. 500)!"
	_chest3_lbl.add_theme_color_override("font_color", GameState.COLORS["crimson_invert"])

	if is_instance_valid(player):
		player.call("walk_cutscene_to", Vector2(1778.0, 560.0), 0.25)

	request_dialog_scene.emit(&"act2_chest_3_mimic_ambush", func() -> void:
		request_status_card.emit(&"hide")
		GameState.awaken_reversal()
		request_battle.emit(&"imitador_lv500")
	)
