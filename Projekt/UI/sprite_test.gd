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
		"name": "Gunsaw (15 × 7)",
		"clips": [
			{"label": "01 Experiment", "fps": 1.8, "frames": ["gunsaw_experiment_idle", "gunsaw_experiment_alert", "gunsaw_experiment_move", "gunsaw_experiment_attack", "gunsaw_experiment_death", "gunsaw_experiment_panic_0", "gunsaw_experiment_panic_1"]},
			{"label": "02 Albino", "fps": 1.8, "frames": ["gunsaw_albino_idle", "gunsaw_albino_alert", "gunsaw_albino_move", "gunsaw_albino_attack", "gunsaw_albino_death", "gunsaw_albino_panic_0", "gunsaw_albino_panic_1"]},
			{"label": "03 Orange", "fps": 1.8, "frames": ["gunsaw_orange_idle", "gunsaw_orange_alert", "gunsaw_orange_move", "gunsaw_orange_attack", "gunsaw_orange_death", "gunsaw_orange_panic_0", "gunsaw_orange_panic_1"]},
			{"label": "04 Milky", "fps": 1.8, "frames": ["gunsaw_milky_idle", "gunsaw_milky_alert", "gunsaw_milky_move", "gunsaw_milky_attack", "gunsaw_milky_death", "gunsaw_milky_panic_0", "gunsaw_milky_panic_1"]},
			{"label": "05 Leapy", "fps": 1.8, "frames": ["gunsaw_leapy_idle", "gunsaw_leapy_alert", "gunsaw_leapy_move", "gunsaw_leapy_attack", "gunsaw_leapy_death", "gunsaw_leapy_panic_0", "gunsaw_leapy_panic_1"]},
			{"label": "06 Chompy", "fps": 1.8, "frames": ["gunsaw_chompy_idle", "gunsaw_chompy_alert", "gunsaw_chompy_move", "gunsaw_chompy_attack", "gunsaw_chompy_death", "gunsaw_chompy_panic_0", "gunsaw_chompy_panic_1"]},
			{"label": "07 Roza", "fps": 1.8, "frames": ["gunsaw_roza_idle", "gunsaw_roza_alert", "gunsaw_roza_move", "gunsaw_roza_attack", "gunsaw_roza_death", "gunsaw_roza_panic_0", "gunsaw_roza_panic_1"]},
			{"label": "08 Voyager", "fps": 1.8, "frames": ["gunsaw_voyager_idle", "gunsaw_voyager_alert", "gunsaw_voyager_move", "gunsaw_voyager_attack", "gunsaw_voyager_death", "gunsaw_voyager_panic_0", "gunsaw_voyager_panic_1"]},
			{"label": "09 Baron", "fps": 1.8, "frames": ["gunsaw_baron_idle", "gunsaw_baron_alert", "gunsaw_baron_move", "gunsaw_baron_attack", "gunsaw_baron_death", "gunsaw_baron_panic_0", "gunsaw_baron_panic_1"]},
			{"label": "10 Chik", "fps": 1.8, "frames": ["gunsaw_chik_idle", "gunsaw_chik_alert", "gunsaw_chik_move", "gunsaw_chik_attack", "gunsaw_chik_death", "gunsaw_chik_panic_0", "gunsaw_chik_panic_1"]},
			{"label": "11 Crystal", "fps": 1.8, "frames": ["gunsaw_crystal_idle", "gunsaw_crystal_alert", "gunsaw_crystal_move", "gunsaw_crystal_attack", "gunsaw_crystal_death", "gunsaw_crystal_panic_0", "gunsaw_crystal_panic_1"]},
			{"label": "12 Velvet", "fps": 1.8, "frames": ["gunsaw_velvet_idle", "gunsaw_velvet_alert", "gunsaw_velvet_move", "gunsaw_velvet_attack", "gunsaw_velvet_death", "gunsaw_velvet_panic_0", "gunsaw_velvet_panic_1"]},
			{"label": "13 Icke", "fps": 1.8, "frames": ["gunsaw_icke_idle", "gunsaw_icke_alert", "gunsaw_icke_move", "gunsaw_icke_attack", "gunsaw_icke_death", "gunsaw_icke_panic_0", "gunsaw_icke_panic_1"]},
			{"label": "14 Shelly", "fps": 1.8, "frames": ["gunsaw_shelly_idle", "gunsaw_shelly_alert", "gunsaw_shelly_move", "gunsaw_shelly_attack", "gunsaw_shelly_death", "gunsaw_shelly_panic_0", "gunsaw_shelly_panic_1"]},
			{"label": "15 Dune", "fps": 1.8, "frames": ["gunsaw_dune_idle", "gunsaw_dune_alert", "gunsaw_dune_move", "gunsaw_dune_attack", "gunsaw_dune_death", "gunsaw_dune_panic_0", "gunsaw_dune_panic_1"]},
		],
	},
	{
		"name": "Герой (Разлом Гансо)",
		"clips": [
			{"label": "gg_idle (2)", "fps": 5.0, "frames": ["gg_hero_idle_0", "gg_hero_idle_1"]},
			{"label": "gg_run (4)", "fps": 12.0, "frames": ["gg_hero_run_0", "gg_hero_run_1", "gg_hero_run_2", "gg_hero_run_3"]},
			{"label": "gg_jump / fall", "fps": 4.0, "frames": ["gg_hero_jump_0", "gg_hero_fall_0"]},
			{"label": "gg_double_jump (4)", "fps": 16.0, "frames": ["gg_hero_double_jump_0", "gg_hero_double_jump_1", "gg_hero_double_jump_2", "gg_hero_double_jump_3"]},
			{"label": "gg_poses", "fps": 2.0, "frames": ["gg_hero_crouch", "gg_hero_dropkick_0", "gg_hero_hurt", "gg_hero_ko"]},
			{"label": "gg_victory (2)", "fps": 5.0, "frames": ["gg_hero_victory_0", "gg_hero_victory_1"]},
			{"label": "gg_low_hp (18)", "fps": 8.0, "frames": ["gg_hero_low_idle_0", "gg_hero_low_idle_1", "gg_hero_low_run_0", "gg_hero_low_run_1", "gg_hero_low_run_2", "gg_hero_low_run_3", "gg_hero_low_jump_0", "gg_hero_low_fall_0", "gg_hero_low_crouch", "gg_hero_low_double_jump_0", "gg_hero_low_double_jump_1", "gg_hero_low_double_jump_2", "gg_hero_low_double_jump_3", "gg_hero_low_dropkick_0", "gg_hero_low_hurt", "gg_hero_low_ko", "gg_hero_low_victory_0", "gg_hero_low_victory_1"]},
			{"label": "gg_last_stand (20)", "fps": 8.0, "frames": ["gg_hero_ls_idle_0", "gg_hero_ls_idle_1", "gg_hero_ls_run_0", "gg_hero_ls_run_1", "gg_hero_ls_run_2", "gg_hero_ls_run_3", "gg_hero_ls_jump_0", "gg_hero_ls_fall_0", "gg_hero_ls_crouch", "gg_hero_ls_double_jump_0", "gg_hero_ls_double_jump_1", "gg_hero_ls_double_jump_2", "gg_hero_ls_double_jump_3", "gg_hero_ls_dropkick_0", "gg_hero_ls_hurt", "gg_hero_ls_ko", "gg_hero_ls_victory_0", "gg_hero_ls_victory_1", "gg_hero_ls_aura_0", "gg_hero_ls_aura_1"]},
			{"label": "gg_ls_low_hp (18)", "fps": 8.0, "frames": ["gg_hero_ls_low_idle_0", "gg_hero_ls_low_idle_1", "gg_hero_ls_low_run_0", "gg_hero_ls_low_run_1", "gg_hero_ls_low_run_2", "gg_hero_ls_low_run_3", "gg_hero_ls_low_jump_0", "gg_hero_ls_low_fall_0", "gg_hero_ls_low_crouch", "gg_hero_ls_low_double_jump_0", "gg_hero_ls_low_double_jump_1", "gg_hero_ls_low_double_jump_2", "gg_hero_ls_low_double_jump_3", "gg_hero_ls_low_dropkick_0", "gg_hero_ls_low_hurt", "gg_hero_ls_low_ko", "gg_hero_ls_low_victory_0", "gg_hero_ls_low_victory_1"]},
		],
	},
	{
		"name": "Глорикиллы (сцены 15)",
		"clips": [
			{"label": "all 15 scenes", "fps": 1.0, "frames": ["gk_scene_experiment", "gk_scene_albino", "gk_scene_orange", "gk_scene_milky", "gk_scene_leapy", "gk_scene_chompy", "gk_scene_roza", "gk_scene_voyager", "gk_scene_baron", "gk_scene_chik", "gk_scene_crystal", "gk_scene_velvet", "gk_scene_icke", "gk_scene_shelly", "gk_scene_dune"]},
		],
	},
	{
		"name": "Пчелки: Улей",
		"clips": [
			{"label": "bee_worker (2)", "fps": 10.0, "frames": ["bee_worker_0", "bee_worker_1"]},
			{"label": "bee_guard (2)", "fps": 10.0, "frames": ["bee_guard_0", "bee_guard_1"]},
			{"label": "bee_queen (2)", "fps": 8.0, "frames": ["bee_queen_0", "bee_queen_1"]},
			{"label": "bee_props (5)", "fps": 2.0, "frames": ["bee_stinger", "bee_honey_glob", "bee_jar", "bee_hex_plat", "bee_bg_cell"]},
		],
	},
	{
		"name": "Tails.exe (анимации)",
		"clips": [
			{"label": "idle (3)", "fps": 6.0, "frames": ["tx_idle_0", "tx_idle_1", "tx_idle_2"]},
			{"label": "appear (3)", "fps": 8.0, "frames": ["tx_appear_0", "tx_appear_1", "tx_appear_2"]},
			{"label": "chase / jump", "fps": 10.0, "frames": ["tx_chase_0", "tx_chase_1", "tx_jump_0", "tx_jump_1"]},
			{"label": "fly (4)", "fps": 12.0, "frames": ["tx_fly_0", "tx_fly_1", "tx_fly_2", "tx_fly_3"]},
			{"label": "lunge (4)", "fps": 12.0, "frames": ["tx_lunge_0", "tx_lunge_1", "tx_lunge_2", "tx_lunge_3"]},
			{"label": "loop (5)", "fps": 12.0, "frames": ["tx_loop_0", "tx_loop_1", "tx_loop_2", "tx_loop_3", "tx_loop_4"]},
			{"label": "palm (2)", "fps": 6.0, "frames": ["tx_palm_0", "tx_palm_1"]},
			{"label": "taunt_a (5)", "fps": 8.0, "frames": ["tx_taunt_a_0", "tx_taunt_a_1", "tx_taunt_a_2", "tx_taunt_a_3", "tx_taunt_a_4"]},
			{"label": "taunt_b (8)", "fps": 10.0, "frames": ["tx_taunt_b_0", "tx_taunt_b_1", "tx_taunt_b_2", "tx_taunt_b_3", "tx_taunt_b_4", "tx_taunt_b_5", "tx_taunt_b_6", "tx_taunt_b_7"]},
			{"label": "taunt_c (8)", "fps": 10.0, "frames": ["tx_taunt_c_0", "tx_taunt_c_1", "tx_taunt_c_2", "tx_taunt_c_3", "tx_taunt_c_4", "tx_taunt_c_5", "tx_taunt_c_6", "tx_taunt_c_7"]},
			{"label": "death (6)", "fps": 6.0, "frames": ["tx_death_0", "tx_death_1", "tx_death_2", "tx_death_3", "tx_death_4", "tx_death_5"]},
			{"label": "phantoms", "fps": 2.0, "frames": ["tx_phantom_fade", "tx_phantom_grey"]},
		],
	},
	{
		"name": "Tails.exe (FX и фон)",
		"clips": [
			{"label": "bg / flowers / props", "fps": 2.0, "frames": ["tx_bg_blood", "tx_flower_0", "tx_flower_1", "tx_flower_2", "tx_flower_3", "tx_spikes", "tx_tail_proj"]},
			{"label": "beam / slash / orb", "fps": 10.0, "frames": ["tx_fx_beam_red_0", "tx_fx_beam_red_1", "tx_fx_slash_0", "tx_fx_slash_1", "tx_fx_slash_2", "tx_fx_orb_0", "tx_fx_orb_1", "tx_fx_orb_2"]},
			{"label": "blood & geysers", "fps": 8.0, "frames": ["tx_fx_blood_burst_0", "tx_fx_blood_burst_1", "tx_fx_blood_burst_2", "tx_fx_blood_drop_0", "tx_fx_blood_drop_1", "tx_fx_blood_puddle", "tx_fx_geyser_base_0", "tx_fx_geyser_base_1", "tx_fx_geyser_col_0", "tx_fx_geyser_col_1", "tx_fx_geyser_col_2"]},
			{"label": "shock / ring / seed", "fps": 8.0, "frames": ["tx_fx_shockwave_0", "tx_fx_shockwave_1", "tx_fx_shockwave_2", "tx_fx_ring_blast_0", "tx_fx_ring_blast_1", "tx_fx_ring_blast_2", "tx_fx_seed_0", "tx_fx_seed_1", "tx_fx_seed_2"]},
			{"label": "vortex / warn / bone / eye", "fps": 6.0, "frames": ["tx_fx_vortex_0", "tx_fx_vortex_1", "tx_fx_warn_col_0", "tx_fx_warn_col_1", "tx_fx_bone_crack_0", "tx_fx_bone_crack_1", "tx_fx_eye_flash_0", "tx_fx_eye_flash_1"]},
		],
	},
	{
		"name": "Sonic.exe (доп. и FX)",
		"clips": [
			{"label": "extra frames", "fps": 4.0, "frames": ["exe_idle_2", "exe_jump_0", "exe_jump_1", "exe_lunge_2", "exe_cloud", "exe_title"]},
			{"label": "gold FX", "fps": 8.0, "frames": ["exe_fx_arc_gold_0", "exe_fx_arc_gold_1", "exe_fx_beam_gold_0", "exe_fx_beam_gold_1", "exe_fx_blast_gold_0", "exe_fx_blast_gold_1", "exe_fx_blast_gold_2", "exe_fx_halo_gold_0", "exe_fx_halo_gold_1", "exe_fx_spark_gold_0", "exe_fx_spark_gold_1"]},
			{"label": "red FX", "fps": 8.0, "frames": ["exe_fx_arc_red_0", "exe_fx_arc_red_1", "exe_fx_blast_red_0", "exe_fx_blast_red_1", "exe_fx_blast_red_2", "exe_fx_slash_0", "exe_fx_slash_1", "exe_fx_spark_red_0", "exe_fx_spark_red_1"]},
			{"label": "aura / sigil / mist", "fps": 6.0, "frames": ["exe_fx_aura_laugh_0", "exe_fx_aura_laugh_1", "exe_fx_sigil_0", "exe_fx_sigil_1", "exe_fx_reticle_0", "exe_fx_reticle_1", "exe_fx_mist_0", "exe_fx_mist_1", "exe_fx_mist_2", "exe_fx_ember_0", "exe_fx_ember_1", "exe_fx_heal_aura", "exe_fx_dawn_ring", "exe_fx_crater", "exe_fx_crack_overlay"]},
		],
	},
	{
		"name": "Враги и Босс (основные)",
		"clips": [
			{"label": "knight_red", "fps": 8.0, "frames": ["knight_red_idle", "knight_red_run_0", "knight_red_run_1", "knight_red_run_2", "knight_red_run_3", "knight_red_attack", "knight_red_dead_0", "knight_red_dead_1"]},
			{"label": "knight_axe", "fps": 8.0, "frames": ["knight_axe_idle", "knight_axe_run_0", "knight_axe_run_1", "knight_axe_run_2", "knight_axe_run_3", "knight_axe_dead"]},
			{"label": "boss", "fps": 8.0, "frames": ["boss_idle", "boss_run_0", "boss_run_1", "boss_run_2", "boss_run_3", "boss_windup", "boss_charge", "boss_dead"]},
			{"label": "bat (2)", "fps": 10.0, "frames": ["bat_0", "bat_1"]},
		],
	},
	{
		"name": "Мир / пропы / HUD",
		"clips": [
			{"label": "hud & collectibles", "fps": 2.0, "frames": ["orange_coin_0", "orange_coin_1", "heart_full", "heart_empty", "star_full", "star_empty", "key_gold", "locked_gate"]},
			{"label": "platforms & traps", "fps": 2.0, "frames": ["spring_idle", "spring_bounce", "checkpoint_off", "checkpoint_on_0", "checkpoint_on_1", "moving_platform", "crumble_block", "crumble_cracked"]},
			{"label": "hero extras & props", "fps": 2.0, "frames": ["hero_icon", "hero_crown", "hero_dec_head", "hero_dec_body", "hanging_lamp", "orange_tree", "goal_orange", "portal_glow"]},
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
