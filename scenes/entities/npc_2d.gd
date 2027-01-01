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
var name_label: Label
var facing: StringName = &"down"


func setup(sheet_path: String, initial_dir: StringName = &"down", label_text: String = "", label_col: Color = Color.WHITE) -> void:
	facing = initial_dir
	anim_sprite = AnimatedSprite2D.new()
	anim_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	configure_sprite_for_sheet(anim_sprite, sheet_path)
	add_child(anim_sprite)
	face_dir(initial_dir)

	if label_text != "":
		var is_hires := is_hires_sheet(sheet_path)
		var cell_h := get_sheet_cell_height(sheet_path)
		name_label = Label.new()
		name_label.text = label_text
		name_label.position = Vector2(-110, -(cell_h + 12.0) if is_hires else -96.0)
		name_label.custom_minimum_size = Vector2(220, 22)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UITheme.apply_serif(name_label, 11)
		name_label.add_theme_color_override("font_color", label_col)
		name_label.add_theme_color_override("font_outline_color", Color(0.043, 0.043, 0.071, 1.0))
		name_label.add_theme_constant_override("outline_size", 4)
		name_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
		name_label.add_theme_constant_override("shadow_offset_x", 2)
		name_label.add_theme_constant_override("shadow_offset_y", 2)
		add_child(name_label)


func set_label(new_text: String, new_col: Color = Color.TRANSPARENT) -> void:
	if name_label != null:
		name_label.text = new_text
		if new_col.a > 0.0:
			name_label.add_theme_color_override("font_color", new_col)


func face_dir(dir: StringName) -> void:
	facing = dir
	if anim_sprite != null:
		anim_sprite.play("idle_" + String(dir))


func walk_to(target_pos: Vector2, duration: float = 0.7, final_dir: StringName = &"") -> void:
	var delta := target_pos - position
	if absf(delta.x) > absf(delta.y):
		facing = &"right" if delta.x > 0.0 else &"left"
	else:
		facing = &"down" if delta.y > 0.0 else &"up"
	if anim_sprite != null:
		anim_sprite.play("walk_" + String(facing))
	var tw := create_tween()
	tw.tween_property(self, "position", target_pos, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	face_dir(final_dir if final_dir != &"" else facing)


static func get_sheet_cell_height(sheet_path: String) -> int:
	if not ResourceLoader.exists(sheet_path):
		return 32
	var tex: Texture2D = load(sheet_path)
	if tex == null:
		return 32
	return int(tex.get_height() / 4)


static func is_hires_sheet(sheet_path: String) -> bool:
	return get_sheet_cell_height(sheet_path) >= 80


static func configure_sprite_for_sheet(anim: AnimatedSprite2D, sheet_path: String) -> void:
	anim.sprite_frames = build_frames_from_sheet(sheet_path)
	if is_hires_sheet(sheet_path):
		# Hojas Dark Manga 4x4 (64x112 o 64x120 nativas, escala 1:1 con pies alineados al suelo!)
		var cell_h := float(get_sheet_cell_height(sheet_path))
		anim.scale = Vector2(1.0, 1.0)
		anim.position = Vector2(0, -(cell_h * 0.5) + 4.0)
	else:
		# Hojas clasicas 4x4 de 16x32 escaladas 3x -> 48x96
		anim.scale = Vector2(3.0, 3.0)
		anim.position = Vector2(0, -34)


static func build_frames_from_sheet(sheet_path: String) -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation(&"default"):
		sf.remove_animation(&"default")
	if not ResourceLoader.exists(sheet_path):
		return sf
	var tex: Texture2D = load(sheet_path)
	var fw: int = maxi(1, int(tex.get_width() / 4))
	var fh: int = maxi(1, int(tex.get_height() / 4))
	for dir_name in DIR_ROWS.keys():
		var row: int = DIR_ROWS[dir_name]
		var idle_anim := StringName("idle_" + String(dir_name))
		sf.add_animation(idle_anim)
		sf.set_animation_speed(idle_anim, 2.0)
		sf.set_animation_loop(idle_anim, true)
		var idle_at := AtlasTexture.new()
		idle_at.atlas = tex
		idle_at.region = Rect2(0, row * fh, fw, fh)
		sf.add_frame(idle_anim, idle_at)

		var walk_anim := StringName("walk_" + String(dir_name))
		sf.add_animation(walk_anim)
		sf.set_animation_speed(walk_anim, 7.5)
		sf.set_animation_loop(walk_anim, true)
		for col in 4:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(col * fw, row * fh, fw, fh)
			sf.add_frame(walk_anim, at)
	return sf
