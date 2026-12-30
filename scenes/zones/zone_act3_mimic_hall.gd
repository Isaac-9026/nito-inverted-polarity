extends "res://scenes/zones/zone_base.gd"
## Acto III (respaldo directo si se carga la camara): Camara del Imitador Nv. 500 en 16-Bit Pixel Art.

var _mimic_reveal: Sprite2D
var _ambushed: bool = false


func _ready() -> void:
	var solid: Array[Vector2i] = [
		Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0),
		Vector2i(6, 0), Vector2i(7, 0), Vector2i(3, 1)
	]
	setup_tilemap_stage("res://assets/tilesets/abyss_pixel_tiles.png", 20, 12, solid, Color("#06060B"))
	AudioManager.play_bgm(&"labyrinth", 0.9, -12.0)
	enable_2d_lighting(Color(0.14, 0.12, 0.18, 1.0))

	for y in 12:
		for x in 20:
			if y <= 1:
				set_wall(x, y, Vector2i(3, 0))
			elif y == 2:
				set_wall(x, y, Vector2i(4, 0))
			elif y == 11 or x == 0 or x == 19:
				set_wall(x, y, Vector2i(3, 1))
			else:
				set_floor(x, y, Vector2i(1, 0) if (x + y) % 2 == 0 else Vector2i(0, 0))

	spawn_player_at_tile(4, 6, &"right")
	player.call("set_light_enabled", true, 1.6, 2.4, Color(0.95, 0.76, 0.84, 1.0))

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
