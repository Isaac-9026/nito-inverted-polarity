extends "res://scenes/zones/zone_base.gd"
## Acto III (respaldo directo si se carga la camara): Camara del Imitador Nv. 500 en 2x Pixel Art.

var _mimic_reveal: Sprite2D
var _ambushed: bool = false


func _ready() -> void:
	var solid: Array[Vector2i] = [
		Vector2i(3, 0), Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1),
	]
	setup_tilemap_stage("res://assets/tilesets/abyss_pixel_tiles.png", 20, 12, solid, Color("#0A0B12"), 32)
	AudioManager.play_bgm(&"labyrinth", 0.9, -12.0)
	enable_2d_lighting(Color(0.24, 0.24, 0.34, 1.0))

	if ResourceLoader.exists("res://assets/art/backgrounds/bg_abyss_vault_wall_px.png"):
		var wall := Sprite2D.new()
		wall.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		wall.texture = load("res://assets/art/backgrounds/bg_abyss_vault_wall_px.png")
		wall.centered = false
		wall.position = Vector2(64, 0)
		wall.scale = Vector2(2.0, 2.0)
		wall.z_index = -2
		add_child(wall)

	for y in range(0, 4):
		for x in range(0, 20):
			set_wall(x, y, Vector2i(3, 0))
	for y in range(4, 11):
		set_wall(0, y, Vector2i(4, 1))
		set_wall(19, y, Vector2i(5, 1))
	for x in range(0, 20):
		set_wall(x, 11, Vector2i(3, 1))

	for y in range(4, 11):
		for x in range(1, 19):
			set_floor(x, y, Vector2i(2, 0) if y == 4 else (Vector2i(1, 0) if (x + y) % 2 == 0 else Vector2i(0, 0)))

	spawn_player_at_tile(4, 6, &"right")
	player.call("set_torch_visible", true)
	player.call("set_light_enabled", true, 1.8, 2.6, Color(0.95, 0.78, 0.84, 1.0))

	_mimic_reveal = Sprite2D.new()
	_mimic_reveal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/art/sprites/mimic_lv500_px.png"):
		_mimic_reveal.texture = load("res://assets/art/sprites/mimic_lv500_px.png")
	_mimic_reveal.position = tile_to_world(14, 6) + Vector2(0, -24)
	_mimic_reveal.scale = Vector2(2.1, 2.1)
	actors_layer.add_child(_mimic_reveal)

	add_world_label(tile_to_world(14, 6) + Vector2(0, -90), "IMITADOR (NV. 500)", GameState.COLORS["crimson_invert"])
	add_interactable(tile_to_world(14, 6), 88.0, "[E] ENFRENTAR IMITADOR", _start_fight)


func _start_fight() -> void:
	if _ambushed:
		return
	_ambushed = true
	request_battle.emit(&"imitador_lv500")
