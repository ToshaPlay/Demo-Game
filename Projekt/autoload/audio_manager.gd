extends Node
## Управление музыкой и звуковыми эффектами на протяжении всей игры.

const SFX := {
	"jump": "res://audio/sfx/jump.wav",
	"coin": "res://audio/sfx/coin.wav",
	"hurt": "res://audio/sfx/hurt.wav",
	"stomp": "res://audio/sfx/stomp.wav",
	"enemy_die": "res://audio/sfx/enemy_die.wav",
	"goal": "res://audio/sfx/goal.wav",
	"click": "res://audio/sfx/click.wav",
	"game_over": "res://audio/sfx/game_over.wav",
}
const MUSIC := {
	"menu": "res://audio/music/overtime.mp3",
	"level": "res://audio/music/time_over.mp3",
	"chase": "res://audio/music/struggle.mp3",
	"last_life": "res://audio/music/overtime.mp3",
}

var _streams := {}
var _music: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _current_track := ""
var _aggro_count := 0
var _low_hp := false
var _in_game := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = AudioStreamPlayer.new()
	_music.name = "Music"
	_music.volume_db = -7.0
	add_child(_music)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.name = "SFX%d" % i
		p.volume_db = -4.0
		add_child(p)
		_sfx_pool.append(p)
	for k in SFX:
		_streams[k] = load(SFX[k])
	for k in MUSIC:
		if not _streams.has(k):
			_streams[k] = load(MUSIC[k])
		var s = _streams[k]
		if s != null and s.get("loop") != null:
			s.set("loop", true)


# --- sfx ---------------------------------------------------------------------

func play_sfx(id: String, pitch_jitter := 0.08, volume_db := 0.0) -> void:
	if not _streams.has(id) or _streams[id] == null:
		return
	for p in _sfx_pool:
		if not p.playing:
			p.stream = _streams[id]
			p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
			p.volume_db = -4.0 + volume_db
			p.play()
			return


# --- музыика -----------------------------------------------------------------

func play_music(track: String) -> void:
	if track == _current_track:
		return
	if not _streams.has(track) or _streams[track] == null:
		return
	_current_track = track
	_music.stream = _streams[track]
	_music.play()


func stop_music() -> void:
	_current_track = ""
	_music.stop()


func set_in_game(v: bool) -> void:
	_in_game = v
	if not v:
		_aggro_count = 0
		_low_hp = false
	else:
		_update_music()


func set_aggro(active: bool) -> void:
	_aggro_count = max(0, _aggro_count + (1 if active else -1))
	if _in_game:
		_update_music()


func set_low_hp(active: bool) -> void:
	_low_hp = active
	if _in_game:
		_update_music()


func _update_music() -> void:
	if _aggro_count > 0:
		play_music("chase")
	elif _low_hp:
		play_music("last_life")
	else:
		play_music("level")
