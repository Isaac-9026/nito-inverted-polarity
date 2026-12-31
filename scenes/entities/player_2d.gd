extends CharacterBody2D
## Protagonista Masamune Hidaka 16-bit Pixel Art (uniforme escolar Cap. 1-2, ArMM1998 4-dir, antorcha y PointLight2D).

const NPC_HELPER := preload("res://scenes/entities/npc_2d.gd")
const MOVE_SPEED := 235.0

var _camera: Camera2D
var _anim: AnimatedSprite2D
var _point_light: PointLight2D
var _torch_node: Node2D
var _torch_flame: Polygon2D
var _reversal_orbs: Node2D
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _interact_area: Area2D
var _dust: CPUParticles2D

var _nearby_interactables: Array[Node] = []
var _step_timer: float = 0.0
var _facing: StringName = &"down"
var _torch_time: float = 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	_build_body()
	GameState.reversal_awakened.connect(_refresh_appearance)
	GameState.player_state_changed.connect(_refresh_appearance)
	_refresh_appearance()


func set_camera_bounds(bounds: Rect2) -> void:
	if _camera == null:
		return
	_camera.limit_left = int(bounds.position.x)
	_camera.limit_top = int(bounds.position.y)
	_camera.limit_right = int(bounds.position.x + bounds.size.x)
	_camera.limit_bottom = int(bounds.position.y + bounds.size.y)


func set_light_enabled(enabled: bool, energy: float = 1.2, scale_factor: float = 2.0, col: Color = Color(1.0, 0.86, 0.68, 1.0)) -> void:
	if _point_light == null:
		return
	_point_light.enabled = enabled
	_point_light.energy = energy
	_point_light.texture_scale = scale_factor
	_point_light.color = col


func set_torch_visible(enabled: bool) -> void:
	if _torch_node != null:
		_torch_node.visible = enabled


func set_facing(dir: StringName) -> void:
	_facing = dir
	if _anim != null:
		_anim.play("idle_" + String(_facing))


func walk_cutscene_to(target_pos: Vector2, duration: float = 0.85) -> void:
	var delta := target_pos - position
	if absf(delta.x) > absf(delta.y):
		_facing = &"right" if delta.x > 0.0 else &"left"
	else:
		_facing = &"down" if delta.y > 0.0 else &"up"
	_anim.play("walk_" + String(_facing))
	var tw := create_tween()
	tw.tween_property(self, "position", target_pos, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	set_facing(_facing)


func climb_ladder_to(target_y: float, duration: float = 1.15) -> void:
	_facing = &"up"
	if _anim != null:
		_anim.play(&"walk_up")
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "position:y", target_y, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "modulate:a", 0.15, duration * 0.45).set_delay(duration * 0.55)
	# Disparar los pasos como callbacks dentro del propio tween (imposible que haga deadlock!)
	var step_tw := create_tween()
	var steps := maxi(2, int(duration / 0.28))
	for i in steps:
		step_tw.tween_callback(func() -> void: AudioManager.play_sfx(&"step", 0.08, -11.0))
		if i < steps - 1:
			step_tw.tween_interval(duration / float(steps))
	await tw.finished
	if step_tw.is_valid():
		step_tw.kill()


func snap_camera() -> void:
	if _camera != null:
		_camera.reset_smoothing()


func play_encounter_zoom(duration: float = 0.44) -> void:
	if _camera == null:
		return
	var tw := create_tween()
	tw.tween_property(_camera, "zoom", Vector2(1.20, 1.20), duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tw.finished


func reset_camera_zoom() -> void:
	if _camera != null:
		_camera.zoom = Vector2.ONE


func _build_body() -> void:
	_camera = Camera2D.new()
	_camera.enabled = true
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 7.0
	add_child(_camera)

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 14.0
	col.shape = shape
	add_child(col)

	_dust = CPUParticles2D.new()
	_dust.position = Vector2(0, 8)
	_dust.emitting = false
	_dust.amount = 10
	_dust.lifetime = 0.35
	_dust.direction = Vector2(0, -1)
	_dust.spread = 48.0
	_dust.gravity = Vector2.ZERO
	_dust.initial_velocity_min = 8.0
	_dust.initial_velocity_max = 18.0
	_dust.scale_amount_min = 3.0
	_dust.scale_amount_max = 4.0
	_dust.color = Color(0.55, 0.62, 0.76, 0.45)
	add_child(_dust)

	_reversal_orbs = Node2D.new()
	_reversal_orbs.position = Vector2(0, -46)
	add_child(_reversal_orbs)
	for i in 2:
		var shard := Polygon2D.new()
		shard.polygon = PackedVector2Array([Vector2(0, -4), Vector2(4, 0), Vector2(0, 4), Vector2(-4, 0)])
		shard.position = Vector2(-28 + i * 56, 0)
		shard.color = GameState.COLORS["crimson_invert"]
		_reversal_orbs.add_child(shard)

	# AnimatedSprite2D Dark Manga Pixel Art (uniforme escolar canonico 4x4 de 64x112)
	_anim = AnimatedSprite2D.new()
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	NPC_HELPER.configure_sprite_for_sheet(_anim, "res://assets/spritesheets/masamune_school_sheet.png")
	add_child(_anim)
	_anim.play(&"idle_down")

	# Antorcha pixel art (Cap. 2 en el laberinto oscuro!)
	_torch_node = Node2D.new()
	_torch_node.position = Vector2(20, -46)
	_torch_node.visible = false
	add_child(_torch_node)

	var handle := Polygon2D.new()
	handle.polygon = PackedVector2Array([Vector2(-2, 0), Vector2(2, 0), Vector2(2, 16), Vector2(-2, 16)])
	handle.color = Color("#62402C")
	_torch_node.add_child(handle)

	_torch_flame = Polygon2D.new()
	_torch_flame.polygon = PackedVector2Array([Vector2(0, -10), Vector2(5, -2), Vector2(3, 2), Vector2(-3, 2), Vector2(-5, -2)])
	_torch_flame.color = Color("#EAC262")
	_torch_node.add_child(_torch_flame)

	_point_light = PointLight2D.new()
	_point_light.position = Vector2(0, -14)
	_point_light.enabled = false
	_point_light.energy = 1.25
	_point_light.texture_scale = 2.0
	if ResourceLoader.exists("res://assets/lights/radial_light.png"):
		_point_light.texture = load("res://assets/lights/radial_light.png")
	add_child(_point_light)

	_interact_area = Area2D.new()
	_interact_area.collision_layer = 0
	_interact_area.collision_mask = 2
	var ia_shape := CollisionShape2D.new()
	var ia_circle := CircleShape2D.new()
	ia_circle.radius = 58.0
	ia_shape.shape = ia_circle
	_interact_area.add_child(ia_shape)
	_interact_area.area_entered.connect(_on_interactable_entered)
	_interact_area.area_exited.connect(_on_interactable_exited)
	add_child(_interact_area)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.position = Vector2(-94, -124)
	_prompt_panel.custom_minimum_size = Vector2(188, 28)
	var psb := UITheme.make_dark_panel(GameState.COLORS["cyan_heal"], 0, 2)
	psb.content_margin_left = 8
	psb.content_margin_right = 8
	psb.content_margin_top = 3
	psb.content_margin_bottom = 3
	_prompt_panel.add_theme_stylebox_override("panel", psb)
	_prompt_panel.visible = false
	add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.text = "[E] ACTUAR"
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.apply_sans(_prompt_label, 13)
	_prompt_label.add_theme_color_override("font_color", GameState.COLORS["cyan_heal"])
	_prompt_panel.add_child(_prompt_label)


func _refresh_appearance(_arg: Variant = null) -> void:
	if _reversal_orbs:
		_reversal_orbs.visible = GameState.reversal_unlocked


func _physics_process(delta: float) -> void:
	_torch_time += delta
	if _reversal_orbs and _reversal_orbs.visible:
		_reversal_orbs.rotation += delta * 2.4
	if _torch_node and _torch_node.visible:
		_torch_flame.scale = Vector2(1.0 + sin(_torch_time * 16.0) * 0.14, 1.0 + cos(_torch_time * 20.0) * 0.18)
		_torch_node.position.x = -20.0 if _facing == &"left" else 20.0

	if GameState.input_locked or GameState.battle_active:
		velocity = Vector2.ZERO
		_dust.emitting = false
		_prompt_panel.visible = false
		return

	var input_vec := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if GameState.touch_move_vector.length() > 0.12:
		input_vec = GameState.touch_move_vector
	if input_vec.length() > 1.0:
		input_vec = input_vec.normalized()

	velocity = input_vec * MOVE_SPEED
	move_and_slide()

	var moving := velocity.length() > 10.0
	_dust.emitting = moving
	if moving:
		if absf(velocity.x) > absf(velocity.y):
			_facing = &"right" if velocity.x > 0.0 else &"left"
		else:
			_facing = &"down" if velocity.y > 0.0 else &"up"
		var walk_anim := StringName("walk_" + String(_facing))
		if _anim.animation != walk_anim:
			_anim.play(walk_anim)
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.27
			AudioManager.play_sfx(&"step", 0.12, -13.0)
	else:
		var idle_anim := StringName("idle_" + String(_facing))
		if _anim.animation != idle_anim:
			_anim.play(idle_anim)

	var nearest := _get_nearest_interactable()
	_prompt_panel.visible = nearest != null
	if nearest != null and nearest.has_method("get_prompt_text"):
		_prompt_label.text = nearest.get_prompt_text()


func _unhandled_input(event: InputEvent) -> void:
	if GameState.input_locked or GameState.battle_active:
		return
	if event.is_action_pressed(&"interact"):
		var nearest := _get_nearest_interactable()
		if nearest != null and nearest.has_method("interact"):
			get_viewport().set_input_as_handled()
			AudioManager.play_sfx(&"ui_confirm", 0.03, -6.0)
			nearest.interact()


func _on_interactable_entered(area: Area2D) -> void:
	if area.is_in_group(&"interactable") and not _nearby_interactables.has(area):
		_nearby_interactables.append(area)


func _on_interactable_exited(area: Area2D) -> void:
	_nearby_interactables.erase(area)


func _get_nearest_interactable() -> Node:
	var best: Node = null
	var best_dist := INF
	for i in range(_nearby_interactables.size() - 1, -1, -1):
		var node := _nearby_interactables[i]
		if not is_instance_valid(node):
			_nearby_interactables.remove_at(i)
			continue
		var d := global_position.distance_squared_to((node as Node2D).global_position)
		if d < best_dist:
			best_dist = d
			best = node
	return best
