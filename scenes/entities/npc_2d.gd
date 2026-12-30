extends Node2D
## Actor NPC top-down 16-bit Pixel Art (CC0 ArMM1998 4 direcciones x 4 frames de 16x32).

# Orden verificado en la hoja CC0 de ArMM1998 (64x128):
# Fila 0 = Abajo, Fila 1 = Derecha, Fila 2 = Arriba, Fila 3 = Izquierda
const DIR_ROWS := {
	&"down": 0,
	&"right": 1,
	&"up": 2,
	&"left": 3,
}

var anim_sprite: AnimatedSprite2D
var facing: StringName = &"down"


func setup(sheet_path: String, initial_dir: StringName = &"down", label_text: String = "", label_col: Color = Color.WHITE) -> void:
	facing = initial_dir
	anim_sprite = AnimatedSprite2D.new()
	anim_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anim_sprite.scale = Vector2(3.0, 3.0) # 16x32 -> 48x96 nitido (nearest)
	anim_sprite.position = Vector2(0, -34)
	anim_sprite.sprite_frames = build_frames_from_sheet(sheet_path)
	add_child(anim_sprite)
	face_dir(initial_dir)

	if label_text != "":
		var lbl := Label.new()
		lbl.text = label_text
		lbl.position = Vector2(-110, -96)
		lbl.custom_minimum_size = Vector2(220, 22)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UITheme.apply_serif(lbl, 11)
		lbl.add_theme_color_override("font_color", label_col)
		lbl.add_theme_color_override("font_outline_color", Color(0.043, 0.043, 0.071, 1.0))
		lbl.add_theme_constant_override("outline_size", 4)
		lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
		lbl.add_theme_constant_override("shadow_offset_x", 2)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
		add_child(lbl)


func face_dir(dir: StringName) -> void:
	facing = dir
	if anim_sprite != null:
		anim_sprite.play("idle_" + String(dir))


func walk_to(target_pos: Vector2, duration: float = 0.7) -> void:
	var delta := target_pos - position
	if absf(delta.x) > absf(delta.y):
		facing = &"right" if delta.x > 0.0 else &"left"
	else:
		facing = &"down" if delta.y > 0.0 else &"up"
	if anim_sprite != null:
		anim_sprite.play("walk_" + String(facing))
	var tw := create_tween()
	tw.tween_property(self, "position", target_pos, duration)
	await tw.finished
	face_dir(facing)


static func build_frames_from_sheet(sheet_path: String) -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation(&"default"):
		sf.remove_animation(&"default")
	if not ResourceLoader.exists(sheet_path):
		return sf
	var tex: Texture2D = load(sheet_path)
	for dir_name in DIR_ROWS.keys():
		var row: int = DIR_ROWS[dir_name]
		var idle_anim := StringName("idle_" + String(dir_name))
		sf.add_animation(idle_anim)
		sf.set_animation_speed(idle_anim, 2.0)
		sf.set_animation_loop(idle_anim, true)
		var idle_at := AtlasTexture.new()
		idle_at.atlas = tex
		idle_at.region = Rect2(0, row * 32, 16, 32)
		sf.add_frame(idle_anim, idle_at)

		var walk_anim := StringName("walk_" + String(dir_name))
		sf.add_animation(walk_anim)
		sf.set_animation_speed(walk_anim, 8.0)
		sf.set_animation_loop(walk_anim, true)
		for col in 4:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(col * 16, row * 32, 16, 32)
			sf.add_frame(walk_anim, at)
	return sf
