extends Node
## Plays music and sound effects by name. Drop audio files into:
##   res://assets/audio/music/<name>.ogg|.wav|.mp3
##   res://assets/audio/sfx/<name>.ogg|.wav|.mp3
## Missing files are skipped silently, so the game runs before audio exists.
## See assets/audio/README.md for the names the game asks for.

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const EXTENSIONS := [".ogg", ".wav", ".mp3"]

var _music: AudioStreamPlayer
var _sfx: Array[AudioStreamPlayer] = []
var _current_track: String = ""
var _cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = AudioStreamPlayer.new()
	_music.volume_db = -8.0
	add_child(_music)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx.append(p)
	GameState.photo_piece_collected.connect(func(_n, _t): play_sfx("memory"))


## Starts a looping track (or just retunes it if it's already playing).
## pitch < 1.0 makes the music box sound slower and more out of tune.
func play_music(track: String, pitch: float = 1.0, fade_seconds: float = 1.0) -> void:
	if track == _current_track and _music.playing:
		create_tween().tween_property(_music, "pitch_scale", pitch, fade_seconds)
		return
	var stream := _load(MUSIC_DIR, track)
	if stream == null:
		stop_music(fade_seconds)
		return
	_set_loop(stream)
	_current_track = track
	_music.stream = stream
	_music.pitch_scale = pitch
	_music.volume_db = -40.0
	_music.play()
	create_tween().tween_property(_music, "volume_db", -8.0, fade_seconds)


func stop_music(fade_seconds: float = 1.0) -> void:
	_current_track = ""
	if not _music.playing:
		return
	var tween := create_tween()
	tween.tween_property(_music, "volume_db", -40.0, fade_seconds)
	tween.tween_callback(_music.stop)


func play_sfx(sfx_name: String, volume_db: float = 0.0, pitch_jitter: float = 0.06) -> void:
	var stream := _load(SFX_DIR, sfx_name)
	if stream == null:
		return
	for p in _sfx:
		if not p.playing:
			p.stream = stream
			p.volume_db = volume_db
			p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
			p.play()
			return


func _load(dir: String, file_name: String) -> AudioStream:
	var key := dir + file_name
	if _cache.has(key):
		return _cache[key]
	var stream: AudioStream = null
	for ext in EXTENSIONS:
		if ResourceLoader.exists(dir + file_name + ext):
			stream = load(dir + file_name + ext)
			break
	_cache[key] = stream
	return stream


func _set_loop(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(stream as AudioStreamWAV).loop_end = int((stream as AudioStreamWAV).get_length() * (stream as AudioStreamWAV).mix_rate)
	elif "loop" in stream:
		stream.set("loop", true)
