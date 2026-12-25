extends Node
## Plays the spoken lines in the chosen language.
##
## Every line has an id. Its recordings are assets/voice/en/<id>.ogg and
## assets/voice/hi/<id>.ogg, and its text is in localization/story.csv.
## To replace a voice, put a new recording with the same name in the folder.

signal line_started(speaker: String)
signal line_finished

const FOLDER := "res://assets/voice/%s/%s.ogg"
const TIMING := "res://assets/voice/%s/timing.json"

var speaker := ""
var _player: AudioStreamPlayer
var _analyzer: AudioEffectSpectrumAnalyzerInstance
var _timing := {}
var _level := 0.0

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = &"Voice"
	_player.finished.connect(_on_finished)
	add_child(_player)
	var bus := AudioServer.get_bus_index(&"Voice")
	if bus >= 0 and AudioServer.get_bus_effect_count(bus) > 0:
		_analyzer = AudioServer.get_bus_effect_instance(bus, 0) as AudioEffectSpectrumAnalyzerInstance

## True if this line can be heard now: voices are on and a recording exists.
func has_voice(id: String) -> bool:
	return SettingsManager.voice and not id.is_empty() and ResourceLoader.exists(_path(id))

## Starts a line and returns its length in seconds. Returns 0 without a recording.
func say(who: String, id: String) -> float:
	stop()
	speaker = who
	if not has_voice(id):
		return 0.0
	_player.stream = load(_path(id))
	_player.play()
	line_started.emit(who)
	return _player.stream.get_length()

func stop() -> void:
	if _player.playing:
		_player.stop()
		_on_finished()

func is_speaking() -> bool:
	return _player.playing or _player.stream_paused

## Seconds since the line started.
func position() -> float:
	return _player.get_playback_position() + AudioServer.get_time_since_last_mix() if _player.playing else 0.0

## How loud the voice is right now, from 0 to 1. Moves the lips.
func loudness() -> float:
	return _level

## The words of a line in the chosen language, or the given text if it is not translated.
func words(id: String, text: String) -> String:
	if id.is_empty():
		return tr(text)
	var translated := tr(id)
	return text if translated == id else translated

## When each sentence starts: an array of [seconds, first letter, last letter].
func sentences(id: String) -> Array:
	var language := SettingsManager.language
	if not _timing.has(language):
		var file: JSON = load(TIMING % language) if ResourceLoader.exists(TIMING % language) else null
		_timing[language] = file.data if file else {}
	return _timing[language].get(id, [])

func _path(id: String) -> String:
	return FOLDER % [SettingsManager.language, id]

func _on_finished() -> void:
	speaker = ""
	line_finished.emit()

func _process(delta: float) -> void:
	var wanted := 0.0
	if _player.playing and _analyzer:
		var size := _analyzer.get_magnitude_for_frequency_range(180.0, 3200.0).length()
		# The voice volume in Settings must not change how far the mouth opens.
		size /= maxf(SettingsManager.voice_volume, 0.05)
		wanted = clampf((linear_to_db(maxf(size, 0.00001)) + 46.0) / 26.0, 0.0, 1.0)
	_level = lerpf(_level, wanted, 1.0 - exp(-(26.0 if wanted > _level else 15.0) * delta))
