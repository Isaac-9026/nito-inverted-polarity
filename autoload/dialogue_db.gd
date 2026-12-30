extends Node
## Autoload que carga y sirve el guion bilingue (ES/EN) desde res://data/dialogues.json.

const DIALOGUES_PATH := "res://data/dialogues.json"

var _meta: Dictionary = {}
var _ui: Dictionary = {}
var _scenes: Dictionary = {}


func _ready() -> void:
	_load_json()


func _load_json() -> void:
	if not FileAccess.file_exists(DIALOGUES_PATH):
		push_error("DialogueDB: No se encontro %s" % DIALOGUES_PATH)
		return
	var file := FileAccess.open(DIALOGUES_PATH, FileAccess.READ)
	if file == null:
		push_error("DialogueDB: No se pudo abrir %s" % DIALOGUES_PATH)
		return
	var raw := file.get_as_text()
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("DialogueDB: JSON invalido en %s" % DIALOGUES_PATH)
		return
	var dict := parsed as Dictionary
	_meta = dict.get("meta", {})
	_ui = dict.get("ui", {})
	_scenes = dict.get("scenes", {})


func get_lang() -> String:
	return String(GameState.language)


func get_meta_title() -> String:
	return _pick_localized(_meta.get("title", "NITO // Polaridad Invertida"))


func get_ui(key: String, fallback: String = "") -> String:
	if not _ui.has(key):
		return fallback if fallback != "" else key
	return _pick_localized(_ui[key], fallback)


func has_scene(scene_id: StringName) -> bool:
	return _scenes.has(String(scene_id))


func get_scene_lines(scene_id: StringName) -> Array[Dictionary]:
	var key := String(scene_id)
	var result: Array[Dictionary] = []
	if not _scenes.has(key):
		push_warning("DialogueDB: Escena no encontrada: %s" % key)
		return result
	var raw_list: Variant = _scenes[key]
	if typeof(raw_list) == TYPE_ARRAY:
		for item in raw_list:
			if typeof(item) == TYPE_DICTIONARY:
				var entry := (item as Dictionary).duplicate(true)
				entry["text"] = _pick_localized(entry.get("text", ""))
				result.append(entry)
	return result


func _pick_localized(val: Variant, fallback: String = "") -> String:
	if typeof(val) == TYPE_STRING:
		return val as String
	if typeof(val) == TYPE_DICTIONARY:
		var d := val as Dictionary
		var lang := get_lang()
		if d.has(lang):
			return String(d[lang])
		if d.has("es"):
			return String(d["es"])
		if d.has("en"):
			return String(d["en"])
	return fallback
