extends Node
## Autoload de UI 16-Bit Dark Fantasy / Manga: 9-Slice Pixel RPG Frames (StyleBoxTexture), Silkscreen + Pixelify Sans OFL.

var font_serif: Font
var font_sans: Font
var game_theme: Theme

var _frame_tex: Dictionary = {}
var _hover_tex: Dictionary = {}


func _ready() -> void:
	if ResourceLoader.exists("res://assets/fonts/Silkscreen-Bold.ttf"):
		font_serif = load("res://assets/fonts/Silkscreen-Bold.ttf")
	elif ResourceLoader.exists("res://assets/fonts/Silkscreen-Regular.ttf"):
		font_serif = load("res://assets/fonts/Silkscreen-Regular.ttf")

	if ResourceLoader.exists("res://assets/fonts/PixelifySans.ttf"):
		font_sans = load("res://assets/fonts/PixelifySans.ttf")

	for v in ["gold", "crimson", "cyan", "violet", "iron"]:
		var np := "res://assets/ui/frame_%s.png" % v
		var hp := "res://assets/ui/frame_hover_%s.png" % v
		if ResourceLoader.exists(np):
			_frame_tex[StringName(v)] = load(np)
		if ResourceLoader.exists(hp):
			_hover_tex[StringName(v)] = load(hp)

	game_theme = Theme.new()
	if font_sans != null:
		game_theme.default_font = font_sans
		game_theme.default_font_size = 16


func apply_serif(ctrl: Control, font_size: int = 20) -> void:
	var px_size := maxi(10, int(round(float(font_size) * 0.86)))
	if font_serif != null:
		ctrl.add_theme_font_override("font", font_serif)
	ctrl.add_theme_font_size_override("font_size", px_size)


func apply_sans(ctrl: Control, font_size: int = 16) -> void:
	if font_sans != null:
		ctrl.add_theme_font_override("font", font_sans)
		if ctrl is RichTextLabel:
			ctrl.add_theme_font_override("normal_font", font_sans)
			ctrl.add_theme_font_override("bold_font", font_serif if font_serif != null else font_sans)
	if ctrl is RichTextLabel:
		ctrl.add_theme_font_size_override("normal_font_size", font_size)
		ctrl.add_theme_font_size_override("bold_font_size", font_size)
	else:
		ctrl.add_theme_font_size_override("font_size", font_size)


func variant_from_color(col: Color) -> StringName:
	if col.r > 0.78 and col.g > 0.62 and col.b < 0.55:
		return &"gold"
	if col.r > 0.72 and col.g < 0.45:
		return &"crimson"
	if col.g > 0.65 and col.b > 0.65 and col.r < 0.50:
		return &"cyan"
	if col.b > 0.72 and col.r > 0.45:
		return &"violet"
	return &"iron"


func make_rpg_frame(variant: StringName = &"iron", is_hover: bool = false, pad_h: int = 14, pad_v: int = 10) -> StyleBox:
	var dict := _hover_tex if is_hover else _frame_tex
	if dict.has(variant):
		var sb := StyleBoxTexture.new()
		sb.texture = dict[variant]
		sb.texture_margin_left = 14.0
		sb.texture_margin_right = 14.0
		sb.texture_margin_top = 14.0
		sb.texture_margin_bottom = 14.0
		sb.content_margin_left = float(pad_h)
		sb.content_margin_right = float(pad_h)
		sb.content_margin_top = float(pad_v)
		sb.content_margin_bottom = float(pad_v)
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		return sb

	# Fallback seguro si se invoca antes de importar
	var fb := StyleBoxFlat.new()
	fb.bg_color = Color(0.055, 0.058, 0.10, 0.96)
	fb.border_color = Color("#EAC262")
	fb.set_border_width_all(2)
	fb.content_margin_left = float(pad_h)
	fb.content_margin_right = float(pad_h)
	fb.content_margin_top = float(pad_v)
	fb.content_margin_bottom = float(pad_v)
	return fb


func make_dark_panel(border_col: Color, _radius: int = 0, _border_w: int = 2) -> StyleBox:
	return make_rpg_frame(variant_from_color(border_col), false, 12, 8)


func style_rpg_button(btn: Button, variant: StringName, font_size: int = 15, use_serif: bool = true) -> void:
	if use_serif:
		apply_serif(btn, font_size)
	else:
		apply_sans(btn, font_size)
	var normal := make_rpg_frame(variant, false, 14, 8)
	var hover := make_rpg_frame(variant, true, 14, 8)
	var dis := make_rpg_frame(&"iron", false, 14, 8)
	if dis is StyleBoxTexture:
		(dis as StyleBoxTexture).modulate_color = Color(0.52, 0.54, 0.62, 0.78)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_color_override("font_color", GameState.COLORS["ink_light"])
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_focus_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_disabled_color", Color(0.46, 0.48, 0.56, 0.8))


func make_pixel_hp_bar(fill_col: Color, max_v: float, height: int = 16) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = max_v
	bar.value = max_v
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, height)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#090910")
	bg.border_color = Color("#5A668A")
	bg.set_border_width_all(2)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.border_color = fill_col.lightened(0.32)
	fill.border_width_top = 2
	fill.border_width_bottom = 2
	fill.border_color = fill_col.lightened(0.28)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return bar
