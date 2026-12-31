extends "res://scenes/zones/zone_base.gd"
## Acto IV — Final Completo del Capítulo 2 (22x23 vertical Sur -> Norte en 2x Pixel Art):
##   Sur (y=16..21): Vestíbulo de piedra del Laberinto mirando de frente a las Puertas Gigantes talladas (Foto 1)
##   Centro (y=12..15): Puertas Gigantes con relieve, pilastras, 2 lámparas de globo -> Agujero circular limpio con Ola de Erosión
##   Norte (y=5..11): Gran Santuario Blanco despejado de mármol brillante, bastón flotante [La Ira de los Santos],
##                    emboscada de La Armadura Gigante (Nv. 400) y escalera alta en el muro norte (Foto 7)

const MAP_COLS := 22
const MAP_ROWS := 23
const CENTER_X := 704.0 # 11.0 * 64.0 (eje central simétrico del Santuario y Puertas Gigantes)

var _door_eroded: bool = false
var _passing_door: bool = false
var _armor_triggered: bool = false
var _armor_defeated: bool = false
var _staff_picked: bool = false
var _ending_triggered: bool = false

var _door_lbl: Label
var _door_interact: Area2D
var _eroded_hole_spr: Sprite2D
var _doors_overhead_mask: Sprite2D
var _eroded_light_spill: Polygon2D
var _hole_enter_area: Area2D
var _hole_exit_area: Area2D

var _staff_sprite: Sprite2D
var _staff_ring_outer: Line2D
var _staff_ring_inner: Line2D
var _staff_motes: CPUParticles2D
var _staff_lbl: Label
var _impact_cracks_spr: Sprite2D
var _armor_sprite: Sprite2D
var _ladder_lbl: Label
var _time: float = 0.0


func _ready() -> void:
	var solid: Array[Vector2i] = [
		Vector2i(3, 0),
		Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2),
		Vector2i(6, 2), Vector2i(7, 2),
	]
	setup_tilemap_stage("res://assets/tilesets/sanctuary_pixel_tiles.png", MAP_COLS, MAP_ROWS, solid, Color("#0D0C11"), 32)
	AudioManager.play_bgm(&"epilogue", 1.2, -13.0)

	_paint_sanctuary_stage()
	_add_architecture_and_lighting()

	# Masamune entra desde el pasillo sur mirando al NORTE hacia las Puertas Gigantes (Foto 1!)
	spawn_player_at_tile(10, 20, &"up")
	player.position = Vector2(CENTER_X, 20.4 * CELL_PX)

	_setup_props_and_interactions()


func on_zone_entered() -> void:
	GameState.input_locked = true
	await get_tree().create_timer(0.28).timeout
	if is_instance_valid(player):
		await player.call("walk_cutscene_to", Vector2(CENTER_X, 19.0 * CELL_PX), 0.72)
	await get_tree().create_timer(0.20).timeout
	_start_post_mimic_sequence()


func _paint_sanctuary_stage() -> void:
	for y in MAP_ROWS:
		for x in MAP_COLS:
			set_wall(x, y, Vector2i(3, 0))

	# 1. GRAN SANTUARIO BLANCO (Norte: x=2..19, y=5..11 — cámara amplia y despejada donde lucen muro norte, bastón y escalera!)
	for y in range(5, 12):
		walls_layer.erase_cell(Vector2i(1, y))
		walls_layer.erase_cell(Vector2i(20, y))
		set_wall(1, y, Vector2i(4, 1))
		set_wall(20, y, Vector2i(5, 1))
		for x in range(2, 20):
			walls_layer.erase_cell(Vector2i(x, y))
			if y == 5:
				set_floor(x, y, Vector2i(2, 0))
			elif x == 2:
				set_floor(x, y, Vector2i(6, 1))
			elif x == 19:
				set_floor(x, y, Vector2i(7, 1))
			elif (x == 10 or x == 11) and y == 11:
				set_floor(x, y, Vector2i(6, 0))
			elif (x == 10 or x == 11) and (y == 7 or y == 8):
				set_floor(x, y, Vector2i(7, 0))
			else:
				var mv := (x * 5 + y * 7) % 3
				var variants := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(4, 0)]
				set_floor(x, y, variants[mv])

	# 2. PASILLO INTERNO BAJO LAS PUERTAS GIGANTES (x=10..11, y=12..15 — sólido hasta lanzar Ola de Erosión!)
	for y in range(12, 16):
		for x in [10, 11]:
			set_floor(x, y, Vector2i(0, 3))

	# 3. VESTÍBULO DE PIEDRA DEL LABERINTO (Sur: x=5..16, y=16..21 — conecta con el Acto II!)
	for y in range(16, 22):
		set_wall(4, y, Vector2i(0, 2))
		set_wall(17, y, Vector2i(1, 2))
		for x in range(5, 17):
			walls_layer.erase_cell(Vector2i(x, y))
			if y == 16:
				set_floor(x, y, Vector2i(2, 1))
			elif x == 5:
				set_floor(x, y, Vector2i(3, 2))
			elif x == 16:
				set_floor(x, y, Vector2i(4, 2))
			else:
				set_floor(x, y, Vector2i(0, 1) if (x + y) % 2 == 0 else Vector2i(1, 1))

	for x in range(5, 17):
		set_wall(x, 22, Vector2i(2, 2))


func _add_architecture_and_lighting() -> void:
	# 1. MURO NORTE DEL SANTUARIO BLANCO + ESCALERA ALTA DE ESCAPE (x=1..20, y=0..4 -> 1280x320 px, Foto 7!)
	if ResourceLoader.exists("res://assets/art/backgrounds/bg_sanctuary_north_wall_px.png"):
		var nw := Sprite2D.new()
		nw.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		nw.texture = load("res://assets/art/backgrounds/bg_sanctuary_north_wall_px.png")
		nw.centered = false
		nw.position = Vector2(CELL_PX, 0.0)
		nw.scale = Vector2(2.0, 2.0)
		nw.z_index = -3
		add_child(nw)

	# 2. MURO MONUMENTAL DE LAS PUERTAS GIGANTES TALLADAS (x=1..20, y=12..15 -> 1280x256 px, Foto 1!)
	if ResourceLoader.exists("res://assets/art/backgrounds/bg_sanctuary_giant_doors_px.png"):
		var gd := Sprite2D.new()
		gd.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		gd.texture = load("res://assets/art/backgrounds/bg_sanctuary_giant_doors_px.png")
		gd.centered = false
		gd.position = Vector2(CELL_PX, 12.0 * CELL_PX)
		gd.scale = Vector2(2.0, 2.0)
		gd.z_index = -3
		add_child(gd)

	# 3. Agujero circular limpio de Ola de Erosión + máscara superior de las puertas para paso con oclusión real!
	_eroded_hole_spr = Sprite2D.new()
	_eroded_hole_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/art/sprites/sanctuary_eroded_hole_px.png"):
		_eroded_hole_spr.texture = load("res://assets/art/sprites/sanctuary_eroded_hole_px.png")
	_eroded_hole_spr.position = Vector2(CENTER_X, 16.0 * CELL_PX - 62.0)
	_eroded_hole_spr.scale = Vector2(2.0, 2.0)
	_eroded_hole_spr.z_index = -2
	_eroded_hole_spr.visible = false
	add_child(_eroded_hole_spr)

	_doors_overhead_mask = Sprite2D.new()
	_doors_overhead_mask.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/art/sprites/sanctuary_doors_arch_mask_px.png"):
		_doors_overhead_mask.texture = load("res://assets/art/sprites/sanctuary_doors_arch_mask_px.png")
	_doors_overhead_mask.centered = false
	_doors_overhead_mask.position = Vector2(CELL_PX, 12.0 * CELL_PX)
	_doors_overhead_mask.scale = Vector2(2.0, 2.0)
	_doors_overhead_mask.z_index = 2
	_doors_overhead_mask.visible = false
	add_child(_doors_overhead_mask)

	# Haz de luz blanca del Santuario derramándose hacia el vestíbulo oscuro al abrir el agujero circular!
	_eroded_light_spill = Polygon2D.new()
	_eroded_light_spill.polygon = PackedVector2Array([
		Vector2(CENTER_X - 46.0, 16.0 * CELL_PX - 6.0),
		Vector2(CENTER_X + 46.0, 16.0 * CELL_PX - 6.0),
		Vector2(CENTER_X + 104.0, 18.8 * CELL_PX),
		Vector2(CENTER_X - 104.0, 18.8 * CELL_PX),
	])
	_eroded_light_spill.vertex_colors = PackedColorArray([
		Color(0.96, 0.98, 1.0, 0.34), Color(0.96, 0.98, 1.0, 0.34),
		Color(0.96, 0.98, 1.0, 0.0),  Color(0.96, 0.98, 1.0, 0.0),
	])
	_eroded_light_spill.z_index = -2
	_eroded_light_spill.visible = false
	add_child(_eroded_light_spill)

	# 4. Penumbra sutil solo en el Vestíbulo Sur para resaltar la luz del Santuario Blanco
	var vest_shade := ColorRect.new()
	vest_shade.position = Vector2(4.0 * CELL_PX, 16.0 * CELL_PX)
	vest_shade.size = Vector2(14.0 * CELL_PX, 7.0 * CELL_PX)
	vest_shade.color = Color(0.06, 0.07, 0.13, 0.28)
	vest_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vest_shade.z_index = 2
	add_child(vest_shade)

	# 5. Haces diagonales suaves de luz celestial cayendo en el Santuario Blanco
	for bx in [360.0, 704.0, 1048.0]:
		var beam := Polygon2D.new()
		beam.polygon = PackedVector2Array([
			Vector2(bx - 42.0, 220.0), Vector2(bx + 42.0, 220.0),
			Vector2(bx + 94.0, 660.0), Vector2(bx - 64.0, 660.0),
		])
		beam.vertex_colors = PackedColorArray([
			Color(1.0, 0.99, 0.95, 0.11), Color(1.0, 0.99, 0.95, 0.11),
			Color(1.0, 0.99, 0.95, 0.0),  Color(1.0, 0.99, 0.95, 0.0),
		])
		beam.z_index = 2
		add_child(beam)

	# 6. Grietas y escombros de mármol blanco del impacto de la Armadura Gigante
	_impact_cracks_spr = Sprite2D.new()
	_impact_cracks_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/art/sprites/sanctuary_impact_cracks_px.png"):
		_impact_cracks_spr.texture = load("res://assets/art/sprites/sanctuary_impact_cracks_px.png")
	_impact_cracks_spr.position = Vector2(CENTER_X, 7.9 * CELL_PX)
	_impact_cracks_spr.scale = Vector2(2.0, 2.0)
	_impact_cracks_spr.z_index = -4
	_impact_cracks_spr.visible = false
	add_child(_impact_cracks_spr)

	# 7. Motas luminosas suaves flotando en el aire del Santuario Blanco
	var motes := CPUParticles2D.new()
	motes.position = Vector2(CENTER_X, 8.0 * CELL_PX)
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(520.0, 240.0)
	motes.direction = Vector2(0.0, -1.0)
	motes.spread = 35.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 6.0
	motes.initial_velocity_max = 16.0
	motes.scale_amount_min = 2.0
	motes.scale_amount_max = 3.0
	motes.lifetime = 5.5
	motes.amount = 36
	motes.color = Color(0.84, 0.92, 1.0, 0.42)
	motes.z_index = 3
	add_child(motes)


func _make_ring(radius: float, col: Color, width_px: float) -> Line2D:
	var ring := Line2D.new()
	ring.width = width_px
	ring.default_color = col
	ring.closed = true
	var pts := PackedVector2Array()
	for i in 36:
		var a := (float(i) / 36.0) * TAU
		pts.append(Vector2(cos(a) * radius, sin(a) * radius * 0.45))
	ring.points = pts
	return ring


func _setup_props_and_interactions() -> void:
	# 1. PUERTAS GIGANTES TALLADAS (interacción frente al centro de las puertas, y=16.6!)
	var door_pos := Vector2(CENTER_X, 16.6 * CELL_PX)
	_door_lbl = add_world_label(Vector2(CENTER_X, 12.25 * CELL_PX), "PUERTAS GIGANTES", GameState.COLORS["gold_emissary"])
	_door_interact = add_interactable(door_pos, 96.0, "[E] USAR OLA DE EROSIÓN", _on_erode_cathedral_door)

	# Portales físicos justo en el agujero circular (muro de la puerta se mantiene SÓLIDO para jamás caminar encima!)
	_hole_enter_area = Area2D.new()
	_hole_enter_area.position = Vector2(CENTER_X, 16.0 * CELL_PX + 20.0)
	_hole_enter_area.collision_layer = 0
	_hole_enter_area.collision_mask = 1
	var hcs := CollisionShape2D.new()
	var hrect := RectangleShape2D.new()
	hrect.size = Vector2(76.0, 32.0)
	hcs.shape = hrect
	_hole_enter_area.add_child(hcs)
	_hole_enter_area.body_entered.connect(_on_hole_enter_from_south)
	add_child(_hole_enter_area)

	_hole_exit_area = Area2D.new()
	_hole_exit_area.position = Vector2(CENTER_X, 12.0 * CELL_PX - 20.0)
	_hole_exit_area.collision_layer = 0
	_hole_exit_area.collision_mask = 1
	var ecs := CollisionShape2D.new()
	var erect := RectangleShape2D.new()
	erect.size = Vector2(88.0, 32.0)
	ecs.shape = erect
	_hole_exit_area.add_child(ecs)
	_hole_exit_area.body_entered.connect(_on_hole_exit_to_south)
	add_child(_hole_exit_area)

	# 2. BASTÓN SAGRADO FLOTANTE [LA IRA DE LOS SANTOS] (en el centro del Santuario, visible junto al muro norte y escalera!)
	var staff_pos := Vector2(CENTER_X, 7.6 * CELL_PX)

	_staff_ring_outer = _make_ring(52.0, Color(0.56, 0.86, 0.96, 0.46), 2.0)
	_staff_ring_outer.position = staff_pos + Vector2(0, 26.0)
	_staff_ring_outer.z_index = -3
	add_child(_staff_ring_outer)

	_staff_ring_inner = _make_ring(30.0, Color(0.92, 0.84, 0.56, 0.58), 2.0)
	_staff_ring_inner.position = staff_pos + Vector2(0, 26.0)
	_staff_ring_inner.z_index = -3
	add_child(_staff_ring_inner)

	_staff_motes = CPUParticles2D.new()
	_staff_motes.position = staff_pos + Vector2(0, 8.0)
	_staff_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_staff_motes.emission_sphere_radius = 28.0
	_staff_motes.direction = Vector2(0, -1)
	_staff_motes.spread = 30.0
	_staff_motes.gravity = Vector2.ZERO
	_staff_motes.initial_velocity_min = 12.0
	_staff_motes.initial_velocity_max = 28.0
	_staff_motes.scale_amount_min = 2.0
	_staff_motes.scale_amount_max = 4.0
	_staff_motes.lifetime = 1.8
	_staff_motes.amount = 18
	_staff_motes.color = Color(0.76, 0.94, 1.0, 0.72)
	_staff_motes.z_index = 2
	add_child(_staff_motes)

	_staff_sprite = Sprite2D.new()
	_staff_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/art/sprites/holy_staff_px.png"):
		_staff_sprite.texture = load("res://assets/art/sprites/holy_staff_px.png")
	_staff_sprite.position = staff_pos + Vector2(0, -24.0)
	_staff_sprite.scale = Vector2(2.0, 2.0)
	actors_layer.add_child(_staff_sprite)

	_staff_lbl = add_world_label(staff_pos + Vector2(0, -104.0), "BASTÓN FLOTANTE", GameState.COLORS["gold_emissary"])
	add_interactable(staff_pos + Vector2(0, 12.0), 84.0, "[E] ACERCARSE AL BASTÓN", _on_interact_staff)

	# 3. Sprite oculto de La Armadura Gigante (caerá rompiendo el techo justo frente al bastón!)
	_armor_sprite = Sprite2D.new()
	_armor_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/art/sprites/giant_armor_px.png"):
		_armor_sprite.texture = load("res://assets/art/sprites/giant_armor_px.png")
	_armor_sprite.position = Vector2(CENTER_X, -220.0)
	_armor_sprite.scale = Vector2(2.1, 2.1)
	_armor_sprite.visible = false
	actors_layer.add_child(_armor_sprite)

	# 4. ESCALERA ALTA CONTRA EL MURO BLANCO NORTE (x=928 = centro exacto de la escalera en el mural, Foto 7!)
	var ladder_pos := Vector2(928.0, 5.5 * CELL_PX)
	_ladder_lbl = add_world_label(Vector2(928.0, 4.15 * CELL_PX), "ESCALERA HACIA ARRIBA ↑", GameState.COLORS["cyan_heal"])
	add_interactable(ladder_pos, 84.0, "[E] SUBIR POR LA ESCALERA", _on_interact_ladder)


func _process(delta: float) -> void:
	super._process(delta)
	_time += delta
	var staff_base_y := 7.6 * CELL_PX - 24.0
	if _staff_sprite and _staff_sprite.visible:
		_staff_sprite.position.y = staff_base_y + roundf(sin(_time * 2.8) * 6.0)
	if _staff_ring_outer and _staff_ring_outer.visible:
		var pulse := 1.0 + sin(_time * 2.4) * 0.06
		_staff_ring_outer.scale = Vector2(pulse, pulse)
		_staff_ring_inner.scale = Vector2(1.0 - sin(_time * 3.2) * 0.07, 1.0 - sin(_time * 3.2) * 0.07)

	# Auto-disparar emboscada de La Armadura Gigante al avanzar hacia el bastón!
	if _door_eroded and not _armor_triggered and is_instance_valid(player) and player.position.y < 9.8 * CELL_PX:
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
	if is_instance_valid(player):
		await player.call("walk_cutscene_to", Vector2(CENTER_X, 17.3 * CELL_PX), 0.34)
		player.call("set_facing", &"up")
	request_dialog_scene.emit(&"act4_erode_door", func() -> void:
		if _eroded_hole_spr == null or not _eroded_hole_spr.visible:
			_reveal_eroded_breach(true)
		GameState.input_locked = false
	)


func _animate_door_erosion() -> void:
	# Esfera oscura/carmesí de [Ola de Erosión] expandiéndose contra la puerta y disolviendo el agujero circular!
	AudioManager.play_sfx(&"door_erode", 0.02, -3.0)
	AudioManager.play_sfx(&"invert", 0.02, -5.0)
	GameState.fx_requested.emit(&"rumble_heavy")

	var breach_pos := Vector2(CENTER_X, 16.0 * CELL_PX - 62.0)
	var sphere := Node2D.new()
	sphere.position = breach_pos
	sphere.scale = Vector2(0.08, 0.08)
	sphere.z_index = 4
	add_child(sphere)

	var pts := PackedVector2Array()
	for i in 32:
		var a := (float(i) / 32.0) * TAU
		pts.append(Vector2(cos(a) * 64.0, sin(a) * 64.0))

	var fill := Polygon2D.new()
	fill.polygon = pts
	fill.color = Color(0.07, 0.03, 0.08, 0.92)
	sphere.add_child(fill)

	var rim := Line2D.new()
	rim.points = pts
	rim.closed = true
	rim.width = 5.0
	rim.default_color = GameState.COLORS["crimson_invert"]
	sphere.add_child(rim)

	var grow_tw := create_tween()
	grow_tw.tween_property(sphere, "scale", Vector2(1.08, 1.08), 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	await grow_tw.finished

	_reveal_eroded_breach(true)
	if _eroded_hole_spr != null:
		_eroded_hole_spr.modulate.a = 0.0
		_eroded_hole_spr.scale = Vector2(1.35, 1.35)
		var htw := create_tween().set_parallel(true)
		htw.tween_property(_eroded_hole_spr, "modulate:a", 1.0, 0.28).set_ease(Tween.EASE_OUT)
		htw.tween_property(_eroded_hole_spr, "scale", Vector2(2.0, 2.0), 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _eroded_light_spill != null:
		_eroded_light_spill.modulate.a = 0.0
		var ltw := create_tween()
		ltw.tween_property(_eroded_light_spill, "modulate:a", 1.0, 0.48).set_ease(Tween.EASE_OUT)

	var fade_tw := create_tween().set_parallel(true)
	fade_tw.tween_property(sphere, "scale", Vector2(1.42, 1.42), 0.32).set_ease(Tween.EASE_OUT)
	fade_tw.tween_property(sphere, "modulate:a", 0.0, 0.32)
	fade_tw.finished.connect(sphere.queue_free)


func _reveal_eroded_breach(with_vfx: bool = false) -> void:
	# Mantener la colisión del muro de las Puertas Gigantes SÓLIDA para que Masamune JAMÁS camine por encima;
	# el paso se realiza únicamente entrando físicamente por el agujero circular (_on_hole_enter_from_south)!
	set_floor(10, 16, Vector2i(5, 2))
	set_floor(11, 16, Vector2i(5, 2))
	if _eroded_hole_spr != null:
		_eroded_hole_spr.visible = true
	if _eroded_light_spill != null:
		_eroded_light_spill.visible = true
	if _door_lbl != null:
		_door_lbl.text = "AGUJERO DE EROSIÓN ↑"
		_door_lbl.add_theme_color_override("font_color", GameState.COLORS["crimson_invert"])
	if is_instance_valid(_door_interact):
		_door_interact.queue_free()

	if with_vfx:
		var burst := CPUParticles2D.new()
		burst.position = Vector2(CENTER_X, 16.0 * CELL_PX - 56.0)
		burst.emission_shape = CPUParticles2D.EMISSION_SHAPE_RING
		burst.emission_ring_radius = 48.0
		burst.emission_ring_inner_radius = 34.0
		burst.direction = Vector2(0, -1)
		burst.spread = 180.0
		burst.gravity = Vector2(0, -24)
		burst.initial_velocity_min = 30.0
		burst.initial_velocity_max = 90.0
		burst.scale_amount_min = 4.0
		burst.scale_amount_max = 7.0
		burst.amount = 34
		burst.lifetime = 0.75
		burst.one_shot = true
		burst.color = Color(0.92, 0.28, 0.42, 0.85)
		burst.z_index = 4
		add_child(burst)
		burst.emitting = true


func _on_hole_enter_from_south(body: Node2D) -> void:
	if body != player or not _door_eroded or _passing_door or GameState.input_locked:
		return
	_passing_door = true
	GameState.input_locked = true
	if _doors_overhead_mask != null:
		_doors_overhead_mask.visible = true

	# Masamune se alinea y entra físicamente POR EL AGUJERO CIRCULAR (ocultándose detrás del marco tallado superior!)
	AudioManager.play_sfx(&"step", 0.06, -10.0)
	await player.call("walk_cutscene_to", Vector2(CENTER_X, 16.0 * CELL_PX - 46.0), 0.30)
	var fade_in := create_tween()
	fade_in.tween_property(player, "modulate:a", 0.0, 0.14)
	await fade_in.finished

	# Emerge suavemente en el umbral de mármol blanco del Santuario (lado norte de la puerta)
	if _doors_overhead_mask != null:
		_doors_overhead_mask.visible = false
	player.position = Vector2(CENTER_X, 11.75 * CELL_PX)
	var fade_out := create_tween()
	fade_out.tween_property(player, "modulate:a", 1.0, 0.18)
	AudioManager.play_sfx(&"step", 0.06, -10.0)
	await player.call("walk_cutscene_to", Vector2(CENTER_X, 10.8 * CELL_PX), 0.32)
	player.modulate.a = 1.0
	GameState.input_locked = false
	_passing_door = false


func _on_hole_exit_to_south(body: Node2D) -> void:
	if body != player or not _door_eroded or _passing_door or GameState.input_locked:
		return
	_passing_door = true
	GameState.input_locked = true
	var fade_in := create_tween()
	fade_in.tween_property(player, "modulate:a", 0.0, 0.14)
	await fade_in.finished

	if _doors_overhead_mask != null:
		_doors_overhead_mask.visible = true
	player.position = Vector2(CENTER_X, 16.0 * CELL_PX - 42.0)
	var fade_out := create_tween()
	fade_out.tween_property(player, "modulate:a", 1.0, 0.16)
	AudioManager.play_sfx(&"step", 0.06, -10.0)
	await player.call("walk_cutscene_to", Vector2(CENTER_X, 16.9 * CELL_PX), 0.32)
	if _doors_overhead_mask != null:
		_doors_overhead_mask.visible = false
	player.modulate.a = 1.0
	GameState.input_locked = false
	_passing_door = false


func _on_interact_staff() -> void:
	if not _armor_defeated:
		_trigger_giant_armor_ambush()
		return
	if _staff_picked:
		return
	_staff_picked = true
	_staff_sprite.visible = false
	_staff_ring_outer.visible = false
	_staff_ring_inner.visible = false
	_staff_motes.emitting = false
	_staff_lbl.text = "[LA IRA DE LOS SANTOS] OBTENIDO"
	_staff_lbl.add_theme_color_override("font_color", GameState.COLORS["cyan_heal"])
	GameState.obtain_holy_staff()
	request_dialog_scene.emit(&"act4_pickup_staff", Callable())


func _trigger_giant_armor_ambush() -> void:
	if _armor_triggered:
		return
	_armor_triggered = true
	GameState.input_locked = true
	if is_instance_valid(player):
		player.call("set_facing", &"up")

	request_dialog_scene.emit(&"act4_sanctuary_ambush", func() -> void:
		request_battle.emit(&"giant_armor_lv400")
	)


func on_dialog_line(idx: int, entry: Dictionary) -> void:
	var txt: String = entry.get("text", "")
	# En la línea 1 de act4_erode_door ("Un agujero circular limpio..."), animar la esfera disolviendo la puerta!
	if _door_eroded and not _armor_triggered and idx == 1 and (_eroded_hole_spr == null or not _eroded_hole_spr.visible):
		_animate_door_erosion()
	if _armor_triggered and not _armor_defeated and idx == 1:
		_drop_giant_armor_from_ceiling()
	if _armor_defeated and not _staff_picked:
		if idx == 1:
			request_status_card.emit(&"lvl212")
		elif idx >= 3 or txt.contains("débil") or txt.contains("weakest"):
			request_status_card.emit(&"hide")


func _drop_giant_armor_from_ceiling() -> void:
	AudioManager.play_sfx(&"ceiling_crash", 0.0, -2.0)
	var dust := CPUParticles2D.new()
	dust.position = Vector2(CENTER_X, 4.8 * CELL_PX)
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(140, 16)
	dust.direction = Vector2(0, 1)
	dust.spread = 20.0
	dust.gravity = Vector2(0, 480)
	dust.initial_velocity_min = 60.0
	dust.initial_velocity_max = 190.0
	dust.scale_amount_min = 4.0
	dust.scale_amount_max = 8.0
	dust.amount = 42
	dust.lifetime = 0.95
	dust.one_shot = true
	dust.color = Color("#E8ECF6")
	dust.z_index = 4
	add_child(dust)
	dust.emitting = true

	await get_tree().create_timer(0.45).timeout
	_armor_sprite.visible = true
	var target_y := 7.9 * CELL_PX - 38.0
	var tw := create_tween()
	tw.tween_property(_armor_sprite, "position:y", target_y, 0.28).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		AudioManager.play_sfx(&"armor_slam", 0.0, -1.0)
		AudioManager.play_sfx(&"metal_clash", 0.04, -4.0)
		GameState.fx_requested.emit(&"rumble_heavy")
		_reveal_impact_damage()
	)


func _reveal_impact_damage() -> void:
	if _impact_cracks_spr != null:
		_impact_cracks_spr.visible = true
	set_floor(10, 7, Vector2i(5, 0))
	set_floor(11, 7, Vector2i(5, 0))
	set_floor(10, 8, Vector2i(5, 0))
	set_floor(11, 8, Vector2i(5, 0))


func on_giant_armor_defeated() -> void:
	_armor_defeated = true
	_armor_sprite.visible = false
	_reveal_impact_damage()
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
	if is_instance_valid(player):
		await player.call("walk_cutscene_to", Vector2(928.0, 5.3 * CELL_PX), 0.36)
		player.call("set_facing", &"up")
	request_dialog_scene.emit(&"act4_ladder_ending", func() -> void:
		GameState.input_locked = true
		if is_instance_valid(_ladder_lbl):
			_ladder_lbl.visible = false
		if is_instance_valid(player):
			await player.call("climb_ladder_to", 2.0 * CELL_PX, 1.20)
		else:
			await get_tree().create_timer(0.65).timeout
		request_chapter_end.emit()
	)
