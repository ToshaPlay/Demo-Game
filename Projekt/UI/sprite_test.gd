extends Control

const GROUPS := [
	{
		"name": "Герой",
		"clips": [
			{"label": "idle (4)", "fps": 6.0, "frames": ["hero_idle_0", "hero_idle_1", "hero_idle_2", "hero_idle_3"]},
			{"label": "run (6)", "fps": 12.0, "frames": ["hero_run_0", "hero_run_1", "hero_run_2", "hero_run_3", "hero_run_4", "hero_run_5"]},
			{"label": "dash (2)", "fps": 14.0, "frames": ["hero_dash_0", "hero_dash_1"]},
			{"label": "jump (2)", "fps": 8.0, "frames": ["hero_jump_0", "hero_jump_1"]},
			{"label": "double_jump (4)", "fps": 16.0, "frames": ["hero_double_jump_0", "hero_double_jump_1", "hero_double_jump_2", "hero_double_jump_3"]},
			{"label": "fall (2)", "fps": 8.0, "frames": ["hero_fall_0", "hero_fall_1"]},
			{"label": "dropkick (3)", "fps": 10.0, "frames": ["hero_dropkick_0", "hero_dropkick_1", "hero_dropkick_back"]},
			{"label": "taunts (4)", "fps": 2.0, "frames": ["hero_taunt_0", "hero_taunt_1", "hero_taunt_2", "hero_taunt_panic"]},
			{"label": "victory (2)", "fps": 6.0, "frames": ["hero_victory_0", "hero_victory_1"]},
			{"label": "sad_sit (2)", "fps": 3.0, "frames": ["hero_sad_sit_0", "hero_sad_sit_1"]},
			{"label": "poses", "fps": 2.0, "frames": ["hero_land", "hero_skid", "hero_crouch", "hero_hurt", "hero_grabbed", "hero_ko"]},
		],
	},
	{
		"name": "Паника (1 жизнь)",
		"clips": [
			{"label": "panic_idle (4)", "fps": 10.0, "frames": ["hero_panic_idle_0", "hero_panic_idle_1", "hero_panic_idle_2", "hero_panic_idle_3"]},
			{"label": "panic_run (4)", "fps": 15.0, "frames": ["hero_panic_run_0", "hero_panic_run_1", "hero_panic_run_2", "hero_panic_run_3"]},
		],
	},
	{
		"name": "Sonic.exe",
		"clips": [
			{"label": "idle (2)", "fps": 6.0, "frames": ["exe_idle_0", "exe_idle_1"]},
			{"label": "appear (3)", "fps": 10.0, "frames": ["exe_appear_0", "exe_appear_1", "exe_appear_2"]},
			{"label": "chase (2)", "fps": 12.0, "frames": ["exe_chase_0", "exe_chase_1"]},
			{"label": "lunge (2)", "fps": 12.0, "frames": ["exe_lunge_0", "exe_lunge_1"]},
			{"label": "laugh taunt (4)", "fps": 11.0, "frames": ["exe_grin_0", "exe_grin_1", "exe_laugh_0", "exe_laugh_1"]},
			{"label": "grab & throw (3)", "fps": 4.0, "frames": ["exe_grab_hold_0", "exe_grab_hold_1", "exe_throw"]},
			{"label": "taunt (3)", "fps": 10.0, "frames": ["exe_taunt_0", "exe_taunt_1", "exe_taunt_2"]},
			{"label": "twitch (3)", "fps": 10.0, "frames": ["exe_twitch_0", "exe_twitch_1", "exe_twitch_2"]},
		],
	},
	{
		"name": "Атаки и шипы",
		"clips": [
			{"label": "exe_spikes", "fps": 1.0, "frames": ["exe_spikes"]},
			{"label": "exe_orb (3)", "fps": 10.0, "frames": ["exe_orb_0", "exe_orb_1", "exe_orb_2"]},
			{"label": "exe_wave (2)", "fps": 10.0, "frames": ["exe_wave_0", "exe_wave_1"]},
			{"label": "exe_bolt_warn", "fps": 1.0, "frames": ["exe_bolt_warn"]},
			{"label": "exe_bolt (2)", "fps": 12.0, "frames": ["exe_bolt_0", "exe_bolt_1"]},
		],
	},
	{
		"name": "Фон / тела / кровь",
		"clips": [
			{"label": "backgrounds", "fps": 1.0, "frames": ["exe_bg_sky", "exe_bg_cave1", "exe_bg_cave2", "exe_bg_cave3"]},
			{"label": "tiles / curtains", "fps": 1.0, "frames": ["exe_ground_tile", "exe_plat_tile", "exe_pillar_tile", "exe_curtain_top", "exe_curtain_side"]},
			{"label": "bodies (12)", "fps": 2.0, "frames": ["exe_body_0", "exe_body_1", "exe_body_2", "exe_body_3", "exe_body_4", "exe_body_5", "exe_body_6", "exe_body_7", "exe_body_8", "exe_body_9", "exe_body_10", "exe_body_11"]},
			{"label": "blood (4)", "fps": 2.0, "frames": ["exe_blood_0", "exe_blood_1", "exe_blood_2", "exe_blood_3"]},
		],
	},
	{
		"name": "Кольца HP / иконки",
		"clips": [
			{"label": "hp_ring", "fps": 2.0, "frames": ["hp_ring_3", "hp_ring_2", "hp_ring_1", "hp_ring_0", "hp_ring_exe"]},
			{"label": "powerups", "fps": 2.0, "frames": ["power_shield", "power_speed", "power_magnet", "power_feather", "power_1up"]},
		],
	},
	{
		"name": "Секрет (Zeike)",
		"clips": [
			{"label": "zeike_idle (2)", "fps": 4.0, "frames": ["zeike_idle_0", "zeike_idle_1"]},
			{"label": "zeike_drop (2)", "fps": 2.0, "frames": ["zeike_hold", "zeike_drop"]},
			{"label": "giant_orange", "fps": 1.0, "frames": ["giant_orange"]},
		],
	},
	{
		"name": "Gunsaw (15 × 5)",
		"clips": [
			{"label": "01 Experiment", "fps": 1.6, "frames": ["gunsaw_experiment_idle", "gunsaw_experiment_alert", "gunsaw_experiment_move", "gunsaw_experiment_attack", "gunsaw_experiment_death"]},
			{"label": "02 Albino", "fps": 1.6, "frames": ["gunsaw_albino_idle", "gunsaw_albino_alert", "gunsaw_albino_move", "gunsaw_albino_attack", "gunsaw_albino_death"]},
			{"label": "03 Orange", "fps": 1.6, "frames": ["gunsaw_orange_idle", "gunsaw_orange_alert", "gunsaw_orange_move", "gunsaw_orange_attack", "gunsaw_orange_death"]},
			{"label": "04 Milky", "fps": 1.6, "frames": ["gunsaw_milky_idle", "gunsaw_milky_alert", "gunsaw_milky_move", "gunsaw_milky_attack", "gunsaw_milky_death"]},
			{"label": "05 Leapy", "fps": 1.6, "frames": ["gunsaw_leapy_idle", "gunsaw_leapy_alert", "gunsaw_leapy_move", "gunsaw_leapy_attack", "gunsaw_leapy_death"]},
			{"label": "06 Chompy", "fps": 1.6, "frames": ["gunsaw_chompy_idle", "gunsaw_chompy_alert", "gunsaw_chompy_move", "gunsaw_chompy_attack", "gunsaw_chompy_death"]},
			{"label": "07 Roza", "fps": 1.6, "frames": ["gunsaw_roza_idle", "gunsaw_roza_alert", "gunsaw_roza_move", "gunsaw_roza_attack", "gunsaw_roza_death"]},
			{"label": "08 Voyager", "fps": 1.6, "frames": ["gunsaw_voyager_idle", "gunsaw_voyager_alert", "gunsaw_voyager_move", "gunsaw_voyager_attack", "gunsaw_voyager_death"]},
			{"label": "09 Baron", "fps": 1.6, "frames": ["gunsaw_baron_idle", "gunsaw_baron_alert", "gunsaw_baron_move", "gunsaw_baron_attack", "gunsaw_baron_death"]},
			{"label": "10 Chik", "fps": 1.6, "frames": ["gunsaw_chik_idle", "gunsaw_chik_alert", "gunsaw_chik_move", "gunsaw_chik_attack", "gunsaw_chik_death"]},
			{"label": "11 Crystal", "fps": 1.6, "frames": ["gunsaw_crystal_idle", "gunsaw_crystal_alert", "gunsaw_crystal_move", "gunsaw_crystal_attack", "gunsaw_crystal_death"]},
			{"label": "12 Velvet", "fps": 1.6, "frames": ["gunsaw_velvet_idle", "gunsaw_velvet_alert", "gunsaw_velvet_move", "gunsaw_velvet_attack", "gunsaw_velvet_death"]},
			{"label": "13 Icke", "fps": 1.6, "frames": ["gunsaw_icke_idle", "gunsaw_icke_alert", "gunsaw_icke_move", "gunsaw_icke_attack", "gunsaw_icke_death"]},
			{"label": "14 Shelly", "fps": 1.6, "frames": ["gunsaw_shelly_idle", "gunsaw_shelly_alert", "gunsaw_shelly_move", "gunsaw_shelly_attack", "gunsaw_shelly_death"]},
			{"label": "15 Dune", "fps": 1.6, "frames": ["gunsaw_dune_idle", "gunsaw_dune_alert", "gunsaw_dune_move", "gunsaw_dune_attack", "gunsaw_dune_death"]},
		],
	},
]

@onready var cat_label: Label = $Margin/VBox/Top/CatLabel
@onready var info_label: Label = $Margin/VBox/Info
@onready var preview: TextureRect = $Margin/VBox/Stage/Preview
@onready var play_btn: Button = $Margin/VBox/Controls/BtnPlay

var g_idx: int = 0
var c_idx: int = 0
var f_idx: int = 0
var playing: bool = true
var zoom: int = 3
var t: float = 0.0
var tex_cache: Dictionary = {}


func _ready() -> void:
	_refresh()


func _process(delta: float) -> void:
	if not playing:
		return
	var clip: Dictionary = _current_clip()
	var frames: Array = clip["frames"]
	if frames.size() <= 1:
		return
	t += delta
	var step: float = 1.0 / maxf(0.5, float(clip["fps"]))
	if t >= step:
		t = fmod(t, step)
		f_idx = (f_idx + 1) % frames.size()
		_refresh()


func _current_clip() -> Dictionary:
	return GROUPS[g_idx]["clips"][c_idx]


func _load_tex(n: String) -> Texture2D:
	if not tex_cache.has(n):
		var p := "res://Assets/Sprites/%s.png" % n
		if ResourceLoader.exists(p):
			tex_cache[n] = load(p)
		else:
			tex_cache[n] = null
	return tex_cache[n]


func _refresh() -> void:
	var grp: Dictionary = GROUPS[g_idx]
	var clip: Dictionary = _current_clip()
	var frames: Array = clip["frames"]
	f_idx = f_idx % maxi(1, frames.size())
	var fname: String = str(frames[f_idx])
	var tx := _load_tex(fname)
	preview.texture = tx
	if tx:
		var bw := float(tx.get_width()) * float(zoom)
		var bh := float(tx.get_height()) * float(zoom)
		var sc := minf(1.0, minf(440.0 / maxf(1.0, bw), 190.0 / maxf(1.0, bh)))
		preview.custom_minimum_size = Vector2(bw * sc, bh * sc)
	cat_label.text = "%s  —  %s" % [grp["name"], clip["label"]]
	info_label.text = "%s.png  •  Кадр %d/%d  •  %.0f FPS  •  Масштаб %d×" % [fname, f_idx + 1, frames.size(), float(clip["fps"]), zoom]
	play_btn.text = "ПАУЗА" if playing else "ИГРАТЬ"


func _on_prev_cat() -> void:
	g_idx = (g_idx - 1 + GROUPS.size()) % GROUPS.size(); c_idx = 0; f_idx = 0; t = 0.0; _refresh()
func _on_next_cat() -> void:
	g_idx = (g_idx + 1) % GROUPS.size(); c_idx = 0; f_idx = 0; t = 0.0; _refresh()
func _on_prev_clip() -> void:
	var cs: Array = GROUPS[g_idx]["clips"]
	c_idx = (c_idx - 1 + cs.size()) % cs.size(); f_idx = 0; t = 0.0; _refresh()
func _on_next_clip() -> void:
	var cs: Array = GROUPS[g_idx]["clips"]
	c_idx = (c_idx + 1) % cs.size(); f_idx = 0; t = 0.0; _refresh()
func _on_prev_frame() -> void:
	var fs: Array = _current_clip()["frames"]
	playing = false; f_idx = (f_idx - 1 + fs.size()) % fs.size(); _refresh()
func _on_next_frame() -> void:
	var fs: Array = _current_clip()["frames"]
	playing = false; f_idx = (f_idx + 1) % fs.size(); _refresh()
func _on_play_toggle() -> void:
	playing = not playing; _refresh()
func _on_zoom_toggle() -> void:
	zoom = 2 if zoom == 4 else zoom + 1; _refresh()
func _on_back() -> void:
	AudioManager.play_sfx("click")
	GameManager.go_to_dev_room()
