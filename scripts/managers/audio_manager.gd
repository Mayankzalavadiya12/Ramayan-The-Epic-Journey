extends Node
## Plays music, background ambience and one-shot sounds.

const FOLDER := "res://assets/audio/%s.ogg"
const VOICES := 10

var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _flat: Array[AudioStreamPlayer] = []
var _spatial: Array[AudioStreamPlayer3D] = []
var _music_name := ""
var _next_flat := 0
var _next_spatial := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = _make_player("Music")
	_ambience = _make_player("Effects")
	for i in VOICES:
		_flat.append(_make_player("Effects"))
		var voice := AudioStreamPlayer3D.new()
		voice.bus = &"Effects"
		voice.unit_size = 6.0
		voice.max_distance = 45.0
		add_child(voice)
		_spatial.append(voice)

func _make_player(bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player

func play(sound: String, volume_db := 0.0, pitch_range := 0.06) -> void:
	var voice := _flat[_next_flat]
	_next_flat = (_next_flat + 1) % VOICES
	voice.stream = load(FOLDER % sound)
	voice.volume_db = volume_db
	voice.pitch_scale = randf_range(1.0 - pitch_range, 1.0 + pitch_range)
	voice.play()

func play_at(sound: String, position: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	var voice := _spatial[_next_spatial]
	_next_spatial = (_next_spatial + 1) % VOICES
	voice.stream = load(FOLDER % sound)
	voice.volume_db = volume_db
	voice.pitch_scale = pitch * randf_range(0.94, 1.06)
	voice.global_position = position
	voice.play()

func music(track: String) -> void:
	if track == _music_name:
		return
	_music_name = track
	var tween := create_tween()
	if _music.playing:
		tween.tween_property(_music, "volume_db", -45.0, 0.8)
	tween.tween_callback(func() -> void:
		_music.stop()
		if track.is_empty():
			return
		_music.stream = _looped(track)
		_music.volume_db = -30.0
		_music.play())
	tween.tween_property(_music, "volume_db", -9.0, 1.2)

func ambience(track: String) -> void:
	if track.is_empty():
		_ambience.stop()
		return
	_ambience.stream = _looped(track)
	_ambience.volume_db = -8.0
	_ambience.play()

func _looped(track: String) -> AudioStream:
	var stream: AudioStreamOggVorbis = load(FOLDER % track)
	stream.loop = true
	return stream
