extends Node
## Autoload central de estado para NITO // Polaridad Invertida (Capítulos 1 y 2 completos, 100% Pixel Art).

signal zone_changed(zone_id: StringName)
signal player_state_changed()
signal reversal_awakened()
signal fx_requested(fx_name: StringName)
signal battle_started(enemy_id: StringName)
signal battle_finished(victory: bool, enemy_id: StringName)
signal touch_mode_changed(enabled: bool)
signal language_changed(lang: StringName)

const COLORS := {
	"bg_dark": Color("#0B0B12"),
	"bg_mid": Color("#161724"),
	"bg_panel": Color(0.043, 0.043, 0.071, 0.96),
	"ink_light": Color("#F2F4F8"),
	"ink_muted": Color("#8E9AB6"),
	"cyan_heal": Color("#44D8CC"),
	"crimson_invert": Color("#EC4866"),
	"violet_pact": Color("#A26EEC"),
	"gold_emissary": Color("#EAC262"),
}

const ZONE_TITLES := {
	&"act0_rooftop": "PRÓLOGO // AZOTEA DE LA ESCUELA",
	&"act1_throne": "ACTO I // SALÓN DEL TRONO (GREYBURK)",
	&"act2_labyrinth": "ACTO II // LABERINTO DEL ABISMO (3 COFRES)",
	&"act3_mimic_hall": "ACTO III // CÁMARA DEL IMITADOR",
	&"act4_epilogue": "ACTO IV // SANTUARIO DEL BASTÓN",
}

var current_zone: StringName = &"act0_rooftop"
var language: StringName = &"es"
var protagonist_name: String = "MASAMUNE"
var player_level: int = 1
var status_appraised: bool = false
var reversal_unlocked: bool = false
var defense_boost_unlocked: bool = false
var life_imitation_unlocked: bool = false
var holy_staff_obtained: bool = false
var divine_blessing_choice: StringName = &""
var current_enemy_id: StringName = &"imitador_lv500"

# HP tactico de combate (en StatusOverlay se muestran los valores canonicos exactos del manga)
var player_max_hp: int = 100
var player_hp: int = 100
var polarity_charges: int = 1
var max_polarity_charges: int = 2
var max_drain_uses: int = 5
var drain_uses_left: int = 5
var drain_cooldown: int = 0
var surge_used: bool = false

var battle_active: bool = false
var input_locked: bool = false

var turns_taken: int = 0
var inversions_used: int = 0
var buffs_inverted: int = 0
var total_battles_won: int = 0
var demo_result: StringName = &""

var is_touch_mode: bool = false
var touch_move_vector: Vector2 = Vector2.ZERO


func _ready() -> void:
	_ensure_input_actions()
	is_touch_mode = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	reset_run()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_T:
			set_touch_mode(not is_touch_mode)


func set_touch_mode(enabled: bool) -> void:
	if is_touch_mode == enabled:
		return
	is_touch_mode = enabled
	touch_move_vector = Vector2.ZERO
	touch_mode_changed.emit(is_touch_mode)


func reset_run() -> void:
	current_zone = &"act0_rooftop"
	protagonist_name = "MASAMUNE"
	player_level = 1
	status_appraised = false
	reversal_unlocked = false
	defense_boost_unlocked = false
	life_imitation_unlocked = false
	holy_staff_obtained = false
	divine_blessing_choice = &""
	current_enemy_id = &"imitador_lv500"
	player_max_hp = 100
	player_hp = 100
	polarity_charges = 1
	max_polarity_charges = 2
	max_drain_uses = 5
	drain_uses_left = max_drain_uses
	drain_cooldown = 0
	surge_used = false
	battle_active = false
	input_locked = false
	turns_taken = 0
	inversions_used = 0
	buffs_inverted = 0
	total_battles_won = 0
	demo_result = &""
	touch_move_vector = Vector2.ZERO
	player_state_changed.emit()


func set_zone(zone_id: StringName) -> void:
	current_zone = zone_id
	if zone_id in [&"act2_labyrinth", &"act3_mimic_hall", &"act4_epilogue"]:
		status_appraised = true
	if zone_id == &"act2_labyrinth" and not reversal_unlocked:
		player_hp = 60
		player_max_hp = 60
	zone_changed.emit(zone_id)
	player_state_changed.emit()


func appraise_healer_class() -> void:
	# Canon Cap. 1: al pronunciar «Estado» en el Salon del Trono se revela Ocupacion: Curador (Vita: 60)
	status_appraised = true
	if not reversal_unlocked:
		player_max_hp = 60
		player_hp = 60
	player_state_changed.emit()


func set_language(lang: StringName) -> void:
	if lang != &"es" and lang != &"en":
		return
	if language == lang:
		return
	language = lang
	language_changed.emit(language)
	player_state_changed.emit()


func toggle_language() -> void:
	set_language(&"en" if language == &"es" else &"es")


func get_zone_title() -> String:
	var key := "zone_" + String(current_zone)
	return DialogueDB.get_ui(key, ZONE_TITLES.get(current_zone, "LABERINTO DEL ABISMO"))


func set_mimic_bite_wound() -> void:
	# Canon Cap. 2: tras ser mordido en el brazo izquierdo por el Imitador (Vita 42/60)
	player_max_hp = 60
	player_hp = 42
	player_state_changed.emit()


func awaken_reversal() -> void:
	status_appraised = true
	reversal_unlocked = true
	player_max_hp = 100
	player_hp = 100
	polarity_charges = 1
	reversal_awakened.emit()
	player_state_changed.emit()


func awaken_level_150(blessing_id: StringName = &"precious_chest") -> void:
	# Canon Cap. 2: Tras derrotar al Imitador Nv. 500 -> Nv. 150 + Mejorar Defensa
	status_appraised = true
	player_level = 150
	reversal_unlocked = true
	defense_boost_unlocked = true
	divine_blessing_choice = blessing_id
	player_max_hp = 180
	player_hp = 180
	player_state_changed.emit()


func awaken_level_212() -> void:
	# Canon Fin Cap. 2: Tras derrotar a La Armadura Gigante Nv. 400 -> Nv. 212 + Imitacion de la Vida
	status_appraised = true
	player_level = 212
	life_imitation_unlocked = true
	player_max_hp = 240
	player_hp = 240
	player_state_changed.emit()


func obtain_holy_staff() -> void:
	holy_staff_obtained = true
	player_state_changed.emit()


func get_blessing_label() -> String:
	var en := language == &"en"
	match divine_blessing_choice:
		&"camouflage":
			return "[Camouflage]" if en else "[Camuflaje]"
		&"recovery_med":
			return "[Recovery Medicine]" if en else "[Medicina de Recuperación]"
		_:
			return "[A Precious Chest]" if en else "[Un Cofre Precioso]"


func add_polarity(amount: int) -> void:
	polarity_charges = clampi(polarity_charges + amount, 0, max_polarity_charges)
	player_state_changed.emit()


func heal_player(amount: int) -> int:
	var before := player_hp
	player_hp = clampi(player_hp + amount, 0, player_max_hp)
	player_state_changed.emit()
	return player_hp - before


func damage_player(amount: int) -> int:
	var before := player_hp
	player_hp = clampi(player_hp - maxi(amount, 0), 0, player_max_hp)
	player_state_changed.emit()
	return before - player_hp


func can_use_drain() -> bool:
	return polarity_charges >= 1 and drain_uses_left > 0 and drain_cooldown == 0


func consume_drain() -> bool:
	if not can_use_drain():
		return false
	polarity_charges -= 1
	drain_uses_left -= 1
	drain_cooldown = 1
	inversions_used += 1
	player_state_changed.emit()
	return true


func can_use_surge() -> bool:
	return not surge_used and player_hp > 15


func use_hatred_surge() -> bool:
	if not can_use_surge():
		return false
	surge_used = true
	player_hp = maxi(1, player_hp - 12)
	polarity_charges = max_polarity_charges
	drain_cooldown = 0
	player_state_changed.emit()
	return true


func tick_turn() -> void:
	turns_taken += 1
	if drain_cooldown > 0:
		drain_cooldown -= 1
	player_state_changed.emit()


func start_battle(enemy_id: StringName = &"imitador_lv500") -> void:
	current_enemy_id = enemy_id
	status_appraised = true
	reversal_unlocked = true
	battle_active = true
	if enemy_id == &"giant_armor_lv400":
		if player_level < 150:
			awaken_level_150(&"precious_chest")
		player_max_hp = 180
		player_hp = 180
		max_drain_uses = 6
	else:
		player_max_hp = 100
		player_hp = 100
		max_drain_uses = 5
	drain_uses_left = max_drain_uses
	drain_cooldown = 0
	polarity_charges = 1
	surge_used = false
	turns_taken = 0
	demo_result = &""
	player_state_changed.emit()
	battle_started.emit(enemy_id)


func finish_battle(victory: bool) -> void:
	battle_active = false
	if victory:
		total_battles_won += 1
	demo_result = &"victory" if victory else &"defeat"
	battle_finished.emit(victory, current_enemy_id)


func _ensure_input_actions() -> void:
	_bind_keys(&"move_left", [KEY_A, KEY_LEFT])
	_bind_keys(&"move_right", [KEY_D, KEY_RIGHT])
	_bind_keys(&"move_up", [KEY_W, KEY_UP])
	_bind_keys(&"move_down", [KEY_S, KEY_DOWN])
	_bind_keys(&"interact", [KEY_E, KEY_SPACE, KEY_ENTER])


func _bind_keys(action: StringName, keys: Array[Key]) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		if not InputMap.action_has_event(action, ev):
			InputMap.action_add_event(action, ev)
