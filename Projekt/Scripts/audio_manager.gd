extends Node

var sfx_streams: Dictionary = {}
var bgm_streams: Dictionary = {}
var sfx_players: Array[AudioStreamPlayer] = []
var bgm_player: AudioStreamPlayer
var bgm_tween: Tween
var bgm_bus_idx: int = 0
var muted: bool = false
var current_bgm: String = ""

const BGM_VOLUME_DB := {
	"exe_chase": -20.5,     # MP3s are ~10 dB hotter than synthesized WAVs; leveled smoothly (~70% target)
	"exe_choke": -20.5,
	"exe_last_life": -21.0,
	"gunsaw_boss": -20.5,
	"gg_tough": -20.5,
	"gg_last_stand": -20.0,
	"gg_make_it_count": -20.0,
	"gg_finale": -20.5,
	"gg_good_ending": -19.5,
	"gg_bad_ending": -19.5,
	"gg_nut_main": -20.0,
	"gg_nut_low": -19.5,
	"gg_1x_main": -19.5,
	"survival": -19.5,
}
const BGM_NO_LOOP := ["gg_good_ending", "gg_bad_ending"]
const DEFAULT_BGM_DB := -12.6 # ~70% linear amplitude of previous -9.5 dB

const SFX_NAMES := [
	"jump", "double_jump", "coin", "stomp", "hurt", "spring",
	"checkpoint", "key", "unlock", "crumble", "click",
	"boss_hit", "boss_defeat", "level_clear", "game_over", "victory",
	"powerup", "shield_break", "one_up", "tick", "lamp_off",
	"continue_yes", "death_fall", "death_spikes", "death_enemy", "life_lost",
	"text_blip", "lightning", "boss_laugh", "intro_sting",
	"exe_teleport", "exe_deflect", "exe_hit", "exe_static", "dropkick", "orange_drop", "taunt",
	"parry", "shockwave", "glory_kill", "neck_snap", "tx_screech",
	"bee_buzz", "bee_sting", "bee_honk",
	"sfx_1x_mass", "sfx_1x_entangle", "sfx_1x_eye", "sfx_1x_summon",
]

const SFX_MP3_NAMES := ["exe_laugh"]
const SFX_DEFAULT_DB := {
	"exe_laugh": -12.5, # User-supplied Sonic.exe Remake laugh — kept noticeably quieter
}

const BGM_LOOP_OFFSETS := {
	"exe_last_life": 25.0,
	"gg_1x_main": 36.0,
}

const BGM_NAMES := [
	"menu", "main", "intro", "level1", "level2", "level3", "level4",
	"boss", "boss_fail", "continue", "gameover", "ending_good", "ending_true",
	"exe_boss", "exe_fail", "exe_chase", "exe_choke", "exe_last_life", "gunsaw_boss", "gg_tough", "gg_last_stand", "gg_make_it_count", "gg_finale", "gg_good_ending", "gg_bad_ending", "gg_nut_main", "gg_nut_low", "gg_1x_main", "survival",
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sfx_id in SFX_NAMES:
		var path: String = "res://Assets/Audio/%s.wav" % sfx_id
		if ResourceLoader.exists(path):
			var wst: Resource = load(path)
			if wst is AudioStreamWAV:
				wst.loop_mode = AudioStreamWAV.LOOP_DISABLED
			sfx_streams[sfx_id] = wst
	for sfx_id in SFX_MP3_NAMES:
		var mpath: String = "res://Assets/Audio/%s.mp3" % sfx_id
		if ResourceLoader.exists(mpath):
			var st: Resource = load(mpath)
			if st is AudioStreamMP3:
				st.loop = false
			sfx_streams[sfx_id] = st
	for bname in BGM_NAMES:
		var bpath_mp3: String = "res://Assets/Audio/bgm_%s.mp3" % bname
		var bpath_wav: String = "res://Assets/Audio/bgm_%s.wav" % bname
		var stream: Resource
		if ResourceLoader.exists(bpath_mp3):
			var s_mp3: Resource = load(bpath_mp3)
			if s_mp3 != null:
				stream = s_mp3
		if stream == null and ResourceLoader.exists(bpath_wav):
			var s_wav: Resource = load(bpath_wav)
			if s_wav != null:
				stream = s_wav
		if stream == null:
			continue
		if stream is AudioStreamWAV:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = int(stream.get_length() * stream.mix_rate)
		elif stream is AudioStreamMP3:
			stream.loop = not (bname in BGM_NO_LOOP)
			if BGM_LOOP_OFFSETS.has(bname):
				stream.loop_offset = float(BGM_LOOP_OFFSETS[bname])
		bgm_streams[bname] = stream
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		sfx_players.append(p)
	bgm_bus_idx = AudioServer.get_bus_index("BGM")
	if bgm_bus_idx == -1:
		AudioServer.add_bus()
		bgm_bus_idx = AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(bgm_bus_idx, "BGM")
		AudioServer.set_bus_send(bgm_bus_idx, "Master")
	bgm_player = AudioStreamPlayer.new()
	bgm_player.bus = "BGM"
	bgm_player.volume_db = -9.5
	add_child(bgm_player)


func get_bgm_bus_idx() -> int:
	return bgm_bus_idx


func reset_bgm_fx() -> void:
	if bgm_player != null:
		bgm_player.pitch_scale = 1.0
	if bgm_bus_idx >= 0 and bgm_bus_idx < AudioServer.get_bus_count():
		for i in range(AudioServer.get_bus_effect_count(bgm_bus_idx)):
			var eff := AudioServer.get_bus_effect(bgm_bus_idx, i)
			if eff is AudioEffectDistortion:
				eff.drive = 0.0
				eff.pre_gain = 0.0
				eff.post_gain = 0.0
			elif eff is AudioEffectLowPassFilter:
				eff.cutoff_hz = 20500.0


func play_sfx(sfx_name: String, pitch: float = 1.0, volume_db: float = 999.0) -> void:
	if muted or not sfx_streams.has(sfx_name):
		return
	var target_db: float = volume_db if volume_db < 900.0 else float(SFX_DEFAULT_DB.get(sfx_name, -4.0))
	for p in sfx_players:
		if not p.playing:
			p.stream = sfx_streams[sfx_name]
			p.pitch_scale = pitch
			p.volume_db = target_db
			p.play()
			return
	var fallback: AudioStreamPlayer = sfx_players[0]
	fallback.stream = sfx_streams[sfx_name]
	fallback.pitch_scale = pitch
	fallback.volume_db = target_db
	fallback.play()


func stop_sfx(sfx_name: String) -> void:
	if not sfx_streams.has(sfx_name):
		return
	var target: Resource = sfx_streams[sfx_name]
	for p in sfx_players:
		if p.playing and p.stream == target:
			p.stop()


func stop_all_sfx() -> void:
	for p in sfx_players:
		if p.playing:
			p.stop()


func _start_bgm_with_fade(bgm_name: String, offset: float) -> void:
	if bgm_tween and bgm_tween.is_valid():
		bgm_tween.kill()
	# Survival is the Time Money soundtrack. Apply the invariant here too, so
	# a delayed/fade restart cannot inherit a pitch warp from another mode.
	if bgm_name == "survival" and bgm_player != null:
		bgm_player.pitch_scale = 1.0
	var target_db := float(BGM_VOLUME_DB.get(bgm_name, DEFAULT_BGM_DB))
	var fade_dur := 0.16 if bgm_name == "exe_last_life" else 0.72
	bgm_player.stream = bgm_streams[bgm_name]
	bgm_player.volume_db = target_db - (14.0 if bgm_name == "exe_last_life" else 24.0)
	bgm_player.play(offset)
	bgm_tween = create_tween()
	bgm_tween.tween_property(bgm_player, "volume_db", target_db, fade_dur)


func play_bgm(bgm_name: String, start_offset: float = -1.0) -> void:
	# Also cover the cached-player early return and mute/unmute restarts.
	if bgm_name == "survival" and bgm_player != null:
		bgm_player.pitch_scale = 1.0
	if current_bgm == bgm_name and bgm_player.playing:
		return
	current_bgm = bgm_name
	if muted or not bgm_streams.has(bgm_name):
		if bgm_tween and bgm_tween.is_valid():
			bgm_tween.kill()
		bgm_player.stop()
		return
	var off: float = start_offset if start_offset >= 0.0 else float(BGM_LOOP_OFFSETS.get(bgm_name, 0.0))
	_start_bgm_with_fade(bgm_name, off)


func stop_bgm() -> void:
	current_bgm = ""
	if bgm_tween and bgm_tween.is_valid():
		bgm_tween.kill()
	bgm_player.stop()
	reset_bgm_fx()


func toggle_mute() -> bool:
	muted = not muted
	if muted:
		if bgm_tween and bgm_tween.is_valid():
			bgm_tween.kill()
		bgm_player.stop()
	elif current_bgm != "" and bgm_streams.has(current_bgm):
		var off := float(BGM_LOOP_OFFSETS.get(current_bgm, 0.0))
		_start_bgm_with_fade(current_bgm, off)
	return muted
