extends Node2D
## Base RPG 2D 16-bit Pixel Art en Godot 4: TileMapLayer 16x16 (4x nearest = 64x64), colisiones reales, Y-Sort y PointLight2D.

signal request_dialog_scene(scene_id: StringName, on_complete: Callable)
signal request_dialog_lines(lines: Array[Dictionary], on_complete: Callable)
signal request_zone(zone_id: StringName)
signal request_battle(enemy_id: StringName)
signal request_status_card(mode: StringName)
signal request_blessing_choice(on_chosen: Callable)
signal request_chapter_end()

const PLAYER_SCENE := preload("res://scenes/entities/player_2d.tscn")
const NPC_SCRIPT := preload("res://scenes/entities/npc_2d.gd")

const TILE_PX := 16
const WORLD_SCALE := 4.0 # Cada tile 16x16 pixel art se renderiza a 64x64 nitido (nearest)
const CELL_PX := 64.0

var floor_layer: TileMapLayer
var walls_layer: TileMapLayer
var decor_layer: TileMapLayer
var actors_layer: Node2D
var player: CharacterBody2D

var _canvas_mod: CanvasModulate
var _flicker_lights: Array[Dictionary] = []
var _env_time: float = 0.0
var _map_pixel_size: Vector2 = Vector2(1280, 720)


func setup_tilemap_stage(
	tileset_tex_path: String,
	cols: int,
	rows: int,
	solid_atlas_coords: Array[Vector2i],
	bg_clear_col: Color,
	tile_px: int = TILE_PX
) -> void:
	_map_pixel_size = Vector2(float(cols) * CELL_PX, float(rows) * CELL_PX)
	var layer_scale := CELL_PX / float(tile_px)

	var void_bg := Polygon2D.new()
	void_bg.polygon = PackedVector2Array([
		Vector2(-600, -600), Vector2(_map_pixel_size.x + 600, -600),
		Vector2(_map_pixel_size.x + 600, _map_pixel_size.y + 600), Vector2(-600, _map_pixel_size.y + 600)
	])
	void_bg.color = bg_clear_col
	void_bg.z_index = -30
	add_child(void_bg)

	var ts := _build_tileset(tileset_tex_path, solid_atlas_coords, tile_px)

	floor_layer = TileMapLayer.new()
	floor_layer.tile_set = ts
	floor_layer.scale = Vector2(layer_scale, layer_scale)
	floor_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	floor_layer.z_index = -10
	add_child(floor_layer)

	walls_layer = TileMapLayer.new()
	walls_layer.tile_set = ts
	walls_layer.scale = Vector2(layer_scale, layer_scale)
	walls_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	walls_layer.z_index = -5
	add_child(walls_layer)

	decor_layer = TileMapLayer.new()
	decor_layer.tile_set = ts
	decor_layer.scale = Vector2(layer_scale, layer_scale)
	decor_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	decor_layer.z_index = -2
	add_child(decor_layer)

	actors_layer = Node2D.new()
	actors_layer.y_sort_enabled = true
	actors_layer.z_index = 0
	add_child(actors_layer)


func spawn_player_at_tile(tx: int, ty: int, facing: StringName = &"down") -> CharacterBody2D:
	player = PLAYER_SCENE.instantiate() as CharacterBody2D
	player.position = tile_to_world(tx, ty)
	actors_layer.add_child(player)
	player.call("set_camera_bounds", Rect2(Vector2.ZERO, _map_pixel_size))
	player.call("set_facing", facing)
	return player


func spawn_npc_at_tile(
	tx: int,
	ty: int,
	sheet_path: String,
	facing: StringName = &"down",
	label_text: String = "",
	label_col: Color = Color.WHITE
) -> Node2D:
	var npc := Node2D.new()
	npc.set_script(NPC_SCRIPT)
	npc.position = tile_to_world(tx, ty)
	actors_layer.add_child(npc)
	npc.call("setup", sheet_path, facing, label_text, label_col)
	return npc


func tile_to_world(tx: int, ty: int) -> Vector2:
	return Vector2((float(tx) + 0.5) * CELL_PX, (float(ty) + 0.5) * CELL_PX)


func set_floor(tx: int, ty: int, atlas_coord: Vector2i) -> void:
	floor_layer.set_cell(Vector2i(tx, ty), 0, atlas_coord)


func set_wall(tx: int, ty: int, atlas_coord: Vector2i) -> void:
	walls_layer.set_cell(Vector2i(tx, ty), 0, atlas_coord)


func set_decor(tx: int, ty: int, atlas_coord: Vector2i) -> void:
	decor_layer.set_cell(Vector2i(tx, ty), 0, atlas_coord)


func enable_2d_lighting(ambient_color: Color) -> void:
	_canvas_mod = CanvasModulate.new()
	_canvas_mod.color = ambient_color
	add_child(_canvas_mod)


func add_point_light(pos: Vector2, col: Color, energy: float = 1.2, scale_f: float = 1.6, flicker: bool = false) -> PointLight2D:
	var light := PointLight2D.new()
	light.position = pos
	light.color = col
	light.energy = energy
	light.texture_scale = scale_f
	if ResourceLoader.exists("res://assets/lights/radial_light.png"):
		light.texture = load("res://assets/lights/radial_light.png")
	add_child(light)
	if flicker:
		_flicker_lights.append({"light": light, "base": energy, "phase": randf() * TAU})
	return light


func add_drifting_fog(fog_col: Color, density: float = 0.5, speed_x: float = 0.022) -> void:
	if not ResourceLoader.exists("res://scenes/shaders/drifting_fog.gdshader"):
		return
	var fog := ColorRect.new()
	fog.position = Vector2.ZERO
	fog.size = _map_pixel_size
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog.z_index = 6
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scenes/shaders/drifting_fog.gdshader")
	mat.set_shader_parameter("fog_color", fog_col)
	mat.set_shader_parameter("density", density)
	mat.set_shader_parameter("speed_x", speed_x)
	fog.material = mat
	add_child(fog)


func add_interactable(pos: Vector2, radius: float, prompt_text: String, on_interact: Callable) -> Area2D:
	var area := Area2D.new()
	area.position = pos
	area.collision_layer = 2
	area.collision_mask = 0
	area.add_to_group(&"interactable")
	area.set_script(_create_interactable_script())
	area.set("prompt_text", prompt_text)
	area.set("callback", on_interact)

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	col.shape = shape
	area.add_child(col)
	add_child(area)
	return area


func add_world_label(pos: Vector2, text_val: String, col: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.position = pos - Vector2(150, 0)
	lbl.custom_minimum_size = Vector2(300, 26)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_serif(lbl, 12)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.043, 0.043, 0.071, 1.0))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.z_index = 8
	add_child(lbl)
	return lbl


func on_dialog_line(_idx: int, _entry: Dictionary) -> void:
	pass


func _process(delta: float) -> void:
	_env_time += delta
	for entry in _flicker_lights:
		var l: PointLight2D = entry["light"]
		if is_instance_valid(l):
			var base: float = entry["base"]
			var ph: float = entry["phase"]
			l.energy = base * (0.90 + 0.10 * sin(_env_time * 9.5 + ph) + 0.05 * cos(_env_time * 17.0 + ph))


func _build_tileset(tex_path: String, solid_coords: Array[Vector2i], tile_px: int = TILE_PX) -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(tile_px, tile_px)
	ts.add_physics_layer(0)
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 1)

	if not ResourceLoader.exists(tex_path):
		return ts

	var atlas := TileSetAtlasSource.new()
	atlas.texture = load(tex_path)
	atlas.texture_region_size = Vector2i(tile_px, tile_px)
	ts.add_source(atlas, 0)

	var half := float(tile_px) * 0.5
	var full_box := PackedVector2Array([
		Vector2(-half, -half), Vector2(half, -half),
		Vector2(half, half), Vector2(-half, half)
	])

	for y in 4:
		for x in 8:
			var coord := Vector2i(x, y)
			atlas.create_tile(coord)
			if solid_coords.has(coord):
				var td := atlas.get_tile_data(coord, 0)
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, full_box)

	return ts


func _create_interactable_script() -> GDScript:
	var scr := GDScript.new()
	scr.source_code = """extends Area2D
var prompt_text: String = "[E] ACTUAR"
var callback: Callable

func get_prompt_text() -> String:
	return prompt_text

func interact() -> void:
	if callback.is_valid():
		callback.call()
"""
	scr.reload()
	return scr
