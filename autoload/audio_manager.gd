extends Node
## Gestor de audio 100% grabado / foley real CC0 (CERO osciladores sinteticos ni pitidos generados).

const POOL_SIZE := 10

const BGM_PATHS := {
	&"title": "res://assets/audio/bgm/dark_ambience.ogg",
	&"rooftop": "res://assets/audio/bgm/rooftop_lament.ogg",
	&"throne": "res://assets/audio/bgm/throne_choir.ogg",
	&"labyrinth": "res://assets/audio/bgm/labyrinth_ambience.ogg",
	&"boss": "res://assets/audio/bgm/boss_battle.ogg",
	&"boss_armor": "res://assets/audio/bgm/boss_armor.ogg",
	&"epilogue": "res://assets/audio/bgm/sanctuary_harp.ogg",
}

const SFX_PATHS := {
	&"ui_move": "res://assets/audio/sfx/ui_move.ogg",
	&"ui_confirm": "res://assets/audio/sfx/ui_confirm.ogg",
	&"text_tick": "res://assets/audio/sfx/text_tick.ogg",
	&"step": "res://assets/audio/sfx/step.ogg",
	&"hit": "res://assets/audio/sfx/hit.ogg",
	&"guard": "res://assets/audio/sfx/guard.wav",
	&"heal": "res://assets/audio/sfx/heal.wav",
	&"pact": "res://assets/audio/sfx/pact.wav",
	&"chest": "res://assets/audio/sfx/chest.ogg",
	&"potion": "res://assets/audio/sfx/potion.wav",
	&"monster": "res://assets/audio/sfx/monster.wav",
	&"invert": "res://assets/audio/sfx/invert.wav",
	&"invert_flip": "res://assets/audio/sfx/invert_flip.wav",
	&"summon": "res://assets/audio/sfx/summon.wav",
	&"victory": "res://assets/audio/sfx/victory.ogg",
	&"defeat": "res://assets/audio/sfx/defeat.ogg",
	&"level_up_beep": "res://assets/audio/sfx/level_up_beep.ogg",
	&"heartbeat": "res://assets/audio/sfx/heartbeat.ogg",
	&"ceiling_crash": "res://assets/audio/sfx/ceiling_crash.ogg",
	&"armor_slam": "res://assets/audio/sfx/armor_slam.ogg",
	&"metal_clash": "res://assets/audio/sfx/metal_clash.ogg",
	&"door_erode": "res://assets/audio/sfx/door_erode.ogg",
	&"door_creak": "res://assets/audio/sfx/door_creak.ogg",
	&"status_chime": "res://assets/audio/sfx/status_chime.ogg",
	&"royal_gong": "res://assets/audio/sfx/royal_gong.ogg",
	&"banish_boom": "res://assets/audio/sfx/banish_boom.ogg",
}

var _sfx_streams: Dictionary = {}
var _bgm_streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0

var _bgm_a: AudioStreamPlayer
var _bgm_b: AudioStreamPlayer
var _active_bgm_a: bool = true
var _current_bgm_id: StringName = &""

var muted: bool = false


func _ready() -> void:
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)

	_bgm_a = AudioStreamPlayer.new()
	_bgm_a.bus = &"Master"
	_bgm_a.volume_db = -14.0
	add_child(_bgm_a)

	_bgm_b = AudioStreamPlayer.new()
	_bgm_b.bus = &"Master"
	_bgm_b.volume_db = -40.0
	add_child(_bgm_b)

	_load_cc0_audio()


func set_muted(is_muted: bool) -> void:
	muted = is_muted
	var bus_idx := AudioServer.get_bus_index(&"Master")
	if bus_idx >= 0:
		AudioServer.set_bus_mute(bus_idx, muted)


func play_bgm(track_id: StringName, fade_sec: float = 1.0, target_db: float = -13.0) -> void:
	if _current_bgm_id == track_id:
		return
	if not _bgm_streams.has(track_id):
		return
	_current_bgm_id = track_id

	var incoming := _bgm_b if _active_bgm_a else _bgm_a
	var outgoing := _bgm_a if _active_bgm_a else _bgm_b
	_active_bgm_a = not _active_bgm_a

	var stream: AudioStream = _bgm_streams[track_id]
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	incoming.stream = stream
	incoming.volume_db = -42.0
	incoming.play()

	var tw := create_tween().set_parallel(true)
	tw.tween_property(incoming, "volume_db", target_db, fade_sec)
	if outgoing.playing:
		tw.tween_property(outgoing, "volume_db", -42.0, fade_sec)
		tw.chain().tween_callback(outgoing.stop)


func stop_bgm(fade_sec: float = 0.6) -> void:
	_current_bgm_id = &""
	var tw := create_tween().set_parallel(true)
	if _bgm_a.playing:
		tw.tween_property(_bgm_a, "volume_db", -46.0, fade_sec)
		tw.chain().tween_callback(_bgm_a.stop)
	if _bgm_b.playing:
		tw.tween_property(_bgm_b, "volume_db", -46.0, fade_sec)
		tw.chain().tween_callback(_bgm_b.stop)


func duck_bgm(target_db: float = -26.0, fade_sec: float = 0.5) -> void:
	var active := _bgm_b if not _active_bgm_a else _bgm_a
	if active.playing:
		var tw := create_tween()
		tw.tween_property(active, "volume_db", target_db, fade_sec)


func play_voice_blip(speaker: String, _mood: String) -> void:
	# Tick acustico suave real (hoja de pergamino / tinta foley de Kenney CC0), cero pitidos sinteticos!
	if muted or not _sfx_streams.has(&"text_tick"):
		return
	var base_pitch := 1.05
	if speaker.begins_with("SISTEMA") or speaker.begins_with("SYSTEM"):
		base_pitch = 1.32
	elif speaker.begins_with("VOZ") or speaker.begins_with("VOICE"):
		base_pitch = 0.68
	elif speaker.contains("JOHANNES") or speaker.contains("SABIO"):
		base_pitch = 0.86
	elif speaker.contains("ARIES") or speaker.contains("PRINCESA"):
		base_pitch = 1.24
	elif speaker.contains("SAEKI"):
		base_pitch = 1.12
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % POOL_SIZE
	p.stream = _sfx_streams[&"text_tick"]
	p.volume_db = -21.0
	p.pitch_scale = base_pitch + randf_range(-0.05, 0.05)
	p.play()


func play_sfx(id: StringName, pitch_jitter: float = 0.04, volume_db: float = -5.0) -> void:
	if muted or not _sfx_streams.has(id):
		return
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % POOL_SIZE
	p.stream = _sfx_streams[id]
	p.volume_db = volume_db
	var base_pitch := 0.72 if id == &"heartbeat" else 1.0
	p.pitch_scale = base_pitch + (randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 0.0)
	p.play()


func _load_cc0_audio() -> void:
	for k in BGM_PATHS.keys():
		var path: String = BGM_PATHS[k]
		if ResourceLoader.exists(path):
			_bgm_streams[k] = load(path)
	for k in SFX_PATHS.keys():
		var path: String = SFX_PATHS[k]
		if ResourceLoader.exists(path):
			_sfx_streams[k] = load(path)
