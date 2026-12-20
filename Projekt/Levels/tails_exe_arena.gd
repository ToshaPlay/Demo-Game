extends Node2D

const MAX_HP := 15
const W := 576.0
const H := 324.0
const FLOOR_Y := 256.0
const HERO_Y := 238.0

const P1_ATTACKS := [
	"swoop_dive",
	"twin_tail_boomerang",
	"spike_erupt",
	"helix_orbs",
	"propeller_drop",
	"fake_blink",
]

const P2_ATTACKS := [
	"blood_geyser",
	"twin_phantoms",
	"tail_whip_fan",
	"mirror_swoop",
	"flower_barrage",
	"shadow_spike_wave",
	"crouch_ambush",
]

const P3_ATTACKS := [
	"triple_phantom_rush",
	"blood_rain",
	"void_cross_slash",
	"eruption_prison",
	"spiral_eyes",
	"predator_feint",
	"eyeball_storm",
]

const FLOWERS := [
	{"x": 64.0, "k": "tx_flower_0", "eye": true, "y": FLOOR_Y},
	{"x": 182.0, "k": "tx_flower_1", "eye": true, "y": FLOOR_Y},
	{"x": 394.0, "k": "tx_flower_3", "eye": true, "y": FLOOR_Y},
	{"x": 512.0, "k": "tx_flower_2", "eye": true, "y": FLOOR_Y},
]

@onready var hero: CharacterBody2D = $Hero
@onready var top_bar: Control = $UI/TopBar
@onready var boss_bar: Control = $UI/BossBar
@onready var hp_bar: ProgressBar = $UI/BossBar/VBox/HP
@onready var status_label: Label = $UI/BossBar/VBox/Status
@onready var hp_ring: TextureRect = $UI/TopBar/HBox/HpRing
@onready var lives_label: Label = $UI/TopBar/HBox/LivesLabel
@onready var popup_label: Label = $UI/PopupLabel

var tex: Dictionary = {}
var tx_pos: Vector2 = Vector2(420.0, 180.0)
var tx_vel: Vector2 = Vector2.ZERO
var tx_dir: float = -1.0
var tx_alpha: float = 1.0
var tx_hp: int = MAX_HP
var phase: int = 1
var tx_state: String = "appear"
var state_t: float = 1.2
var sub_step: int = 0
var sub_t: float = 0.0
var last_attack: String = ""
var target_pos: Vector2 = Vector2(120.0, 224.0)
var vulnerable: bool = false
var hit_invuln: float = 0.0
var t: float = 0.0
var hit_stop_t: float = 0.0
var shake_amt: float = 0.0
var flash_a: float = 0.0
var flash_col: Color = Color.WHITE
var popup_t: float = 0.0
var last_life_active: bool = false
var bg_blood_scroll: float = 0.0
var glitch_t: float = 0.0
var flower_glow: float = 0.0
var flower_eye_target: Vector2 = Vector2(96.0, 220.0)

# Entities
var projs: Array[Dictionary] = []        # p, v, life, kind (tail|orb|seed|drop), rot, grav, r, col, home_x, ret
var spikes: Array[Dictionary] = []       # x, warn, life, max_life, h, max_h
var geysers: Array[Dictionary] = []      # x, warn, life, max_life, w
var phantoms: Array[Dictionary] = []     # p, v, dir, life, max_life, sname, a
var beams: Array[Dictionary] = []        # p, ang, warn, life, max_life
var shockwaves: Array[Vector2] = []      # x, vx
var afterimages: Array[Dictionary] = []  # p, dir, sname, a, grey
var blast_rings: Array[Dictionary] = []  # p, r, max_r, life, max_life, col
var sparks: Array[Dictionary] = []       # p, v, life, col
var mist: Array[Dictionary] = []         # p, v, sz, rot, rv, life, max_life, f
var bursts: Array[Dictionary] = []       # p, life, max_life, sc
var slashes: Array[Dictionary] = []      # p, rot, flip, life, max_life, sc
var ash: Array[Dictionary] = []          # p, v, sz, a

# Cutscene / Death / Win state
var cinema_bar: float = 0.0
var cinema_zoom: float = 1.0
var cinema_focus: Vector2 = Vector2(288.0, 162.0)
var cinema_fade: float = 0.0
var cinema_sub: String = ""
var exec_hero_pos: Vector2 = Vector2(288.0, HERO_Y)
var exec_hero_facing: float = 1.0
var exec_hero_rot: float = 0.0
var exec_tails_pos: Vector2 = Vector2(240.0, HERO_Y)
var exec_tails_a: float = 0.0
var exec_snap_done: bool = false
var exec_snap_flash: float = 0.0
var exec_rip_done: bool = false
var exec_head_pos: Vector2 = Vector2(288.0, HERO_Y - 10.0)
var exec_head_vel: Vector2 = Vector2.ZERO
var exec_head_rot: float = 0.0
var exec_head_bounces: int = 0
var exec_body_pos: Vector2 = Vector2(288.0, HERO_Y + 6.0)
var exec_body_vel: Vector2 = Vector2.ZERO
var exec_body_rot: float = 0.0
var exec_puddle_a: float = 0.0
var exec_laugh_played: bool = false
var end_screen: String = "" # "" | "win" | "gameover"
var go_video_layer: CanvasLayer = null
var go_video_player: VideoStreamPlayer = null

var plat_mid_col: CollisionShape2D
var fx_layer: CanvasLayer
var fx_overlay: Node2D
var last_sc_x: float = 2.0
var base_xf_offs: Vector2 = Vector2.ZERO
var base_xf_zoom: float = 1.0


func _ready() -> void:
	GameManager.exe_arena_active = true
	GameManager.exe_defeat_grab_pending = false
	GameManager.is_playing = true
	GameManager.is_intro = false
	GameManager.is_dying = false
	GameManager.is_game_over = false
	GameManager.level_finished = false
	GameManager.health = GameManager.MAX_HEALTH
	GameManager.lives = GameManager.debug_lives_override if GameManager.debug_lives_override > 0 else maxi(GameManager.lives, GameManager.START_LIVES)
	GameManager.respawn_pos = Vector2(96.0, 232.0)

	var mid_body: Node = get_node_or_null("PlatMid")
	if mid_body:
		plat_mid_col = mid_body.get_node_or_null("Col") as CollisionShape2D
		if plat_mid_col:
			plat_mid_col.disabled = true

	if hero and hero.has_method("configure_camera"):
		hero.visible = true
		hero.controls_locked = false
		hero.configure_camera(576, 324)

	_preload_textures()

	fx_layer = CanvasLayer.new()
	fx_layer.layer = 10
	add_child(fx_layer)
	fx_overlay = Node2D.new()
	fx_overlay.scale = Vector2(2.0, 2.0)
	fx_overlay.draw.connect(_draw_fx_overlay)
	fx_layer.add_child(fx_overlay)

	if hp_bar:
		hp_bar.max_value = float(MAX_HP)
		hp_bar.value = float(MAX_HP)
	_update_music()
	_refresh_hud()
	_show_popup("TAILS.EXE  •  ФАЗА 1", Color(1.0, 0.56, 0.16, 1.0), 1.8)
	for _i in range(28):
		ash.append({
			"p": Vector2(randf_range(0.0, W), randf_range(0.0, H)),
			"v": Vector2(randf_range(-16.0, 16.0), randf_range(12.0, 40.0)),
			"sz": randf_range(1.5, 3.5),
			"a": randf_range(0.18, 0.55),
		})


func _preload_textures() -> void:
	var names: Array[String] = [
		"tx_bg_blood", "tx_spikes", "tx_palm_0", "tx_palm_1",
		"tx_flower_0", "tx_flower_1", "tx_flower_2", "tx_flower_3",
		"tx_tail_proj", "tx_phantom_grey", "tx_phantom_fade",
		"hp_ring_0", "hp_ring_1", "hp_ring_2", "hp_ring_3", "hp_ring_exe",
		"hero_sad_sit_0", "hero_sad_sit_1", "hero_hurt", "hero_ko", "hero_victory_0", "hero_victory_1",
		"hero_dec_head", "hero_dec_body",
		"exe_fx_blast_red_0", "exe_fx_blast_red_1", "exe_fx_blast_red_2",
		"exe_fx_mist_0", "exe_fx_mist_1", "exe_fx_mist_2",
		"exe_fx_spark_red_0", "exe_fx_spark_red_1",
		"exe_fx_reticle_0", "exe_fx_reticle_1",
		"exe_fx_beam_gold_0", "exe_fx_beam_gold_1",
		"tx_fx_blood_puddle",
		"tx_fx_orb_0", "tx_fx_orb_1", "tx_fx_orb_2",
		"tx_fx_blood_drop_0", "tx_fx_blood_drop_1",
		"tx_fx_seed_0", "tx_fx_seed_1", "tx_fx_seed_2",
		"tx_fx_shockwave_0", "tx_fx_shockwave_1", "tx_fx_shockwave_2",
		"tx_fx_geyser_col_0", "tx_fx_geyser_col_1", "tx_fx_geyser_col_2",
		"tx_fx_geyser_base_0", "tx_fx_geyser_base_1",
		"tx_fx_beam_red_0", "tx_fx_beam_red_1",
		"tx_fx_slash_0", "tx_fx_slash_1", "tx_fx_slash_2",
		"tx_fx_vortex_0", "tx_fx_vortex_1",
		"tx_fx_warn_col_0", "tx_fx_warn_col_1",
		"tx_fx_blood_burst_0", "tx_fx_blood_burst_1", "tx_fx_blood_burst_2",
		"tx_fx_bone_crack_0", "tx_fx_bone_crack_1",
		"tx_fx_eye_flash_0", "tx_fx_eye_flash_1",
		"tx_fx_ring_blast_0", "tx_fx_ring_blast_1", "tx_fx_ring_blast_2",
	]
	for i in range(3):
		names.append("tx_idle_%d" % i)
		names.append("tx_appear_%d" % i)
	for i in range(2):
		names.append("tx_jump_%d" % i)
		names.append("tx_chase_%d" % i)
	for i in range(4):
		names.append("tx_fly_%d" % i)
		names.append("tx_lunge_%d" % i)
	for i in range(5):
		names.append("tx_loop_%d" % i)
		names.append("tx_taunt_a_%d" % i)
	for i in range(8):
		names.append("tx_taunt_b_%d" % i)
		names.append("tx_taunt_c_%d" % i)
	for i in range(6):
		names.append("tx_death_%d" % i)
	for n in names:
		var path := "res://Assets/Sprites/%s.png" % n
		if ResourceLoader.exists(path):
			tex[n] = load(path)


func _update_music() -> void:
	if end_screen != "" or tx_state.begins_with("exec_") or tx_state == "win_seq":
		return
	if GameManager.lives <= 1:
		AudioManager.play_bgm("exe_last_life", 25.0)
	elif phase >= 2:
		AudioManager.play_bgm("exe_choke")
	else:
		AudioManager.play_bgm("exe_chase")


func _show_popup(msg: String, col: Color, dur: float = 1.6) -> void:
	if popup_label:
		popup_label.text = msg
		popup_label.add_theme_color_override("font_color", col)
		popup_label.visible = true
		popup_t = dur


func _refresh_hud() -> void:
	var hp: int = maxi(0, GameManager.health)
	if lives_label:
		lives_label.text = "×%d" % maxi(0, GameManager.lives)
	if hp_ring:
		var rk: String = "hp_ring_%d" % mini(3, hp)
		if tex.has(rk):
			hp_ring.texture = tex[rk]
		hp_ring.modulate = Color.WHITE
	if hp_bar:
		hp_bar.value = float(maxi(0, tx_hp))
	if status_label:
		if end_screen == "" and not tx_state.begins_with("exec_"):
			var p_lbl: String = "ФАЗА %d / 3  •  HP %d / %d" % [phase, maxi(0, tx_hp), MAX_HP]
			if vulnerable:
				p_lbl += "  •  УДАРЬ!"
			status_label.text = p_lbl
			status_label.visible = true
		else:
			status_label.visible = false


func _clear_hazards() -> void:
	projs.clear()
	spikes.clear()
	geysers.clear()
	phantoms.clear()
	beams.clear()
	shockwaves.clear()


func _pick_next_attack() -> String:
	var pool: Array = P1_ATTACKS
	if phase == 2:
		pool = P2_ATTACKS
	elif phase >= 3:
		pool = P3_ATTACKS
	var choices: Array[String] = []
	for item in pool:
		var s: String = str(item)
		if s != last_attack:
			choices.append(s)
	if choices.is_empty():
		return str(pool[0])
	var pick: String = choices[randi() % choices.size()]
	last_attack = pick
	return pick


func _start_attack(atk: String) -> void:
	tx_state = atk
	sub_step = 0
	sub_t = 0.0
	vulnerable = false
	tx_alpha = 1.0
	var hp_x: float = hero.global_position.x if hero else 120.0
	var hp_y: float = hero.global_position.y if hero else HERO_Y
	target_pos = Vector2(hp_x, hp_y)
	tx_dir = -1.0 if hp_x < tx_pos.x else 1.0

	match atk:
		# --- Phase 1 (6) ---
		"swoop_dive":
			state_t = 2.6
			tx_pos = Vector2(clampf(hp_x + (180.0 if hp_x < 288.0 else -180.0), 60.0, 516.0), 86.0)
			AudioManager.play_sfx("exe_teleport", 1.1)
		"twin_tail_boomerang":
			state_t = 2.2
			tx_pos = Vector2(288.0 + (160.0 if hp_x < 288.0 else -160.0), 186.0)
			AudioManager.play_sfx("dropkick", 1.05)
		"spike_erupt":
			state_t = 2.4
			tx_pos = Vector2(288.0, 112.0)
			AudioManager.play_sfx("lightning", 0.9)
		"helix_orbs":
			state_t = 2.5
			tx_pos = Vector2(496.0 if hp_x < 288.0 else 80.0, 178.0)
			tx_dir = -1.0 if hp_x < 288.0 else 1.0
			AudioManager.play_sfx("exe_static", 1.0)
		"propeller_drop":
			state_t = 2.6
			tx_pos = Vector2(clampf(hp_x, 70.0, 506.0), 64.0)
			AudioManager.play_sfx("jump", 1.35)
		"fake_blink":
			state_t = 2.4
			AudioManager.play_sfx("exe_teleport", 0.92)
			phantoms.append({
				"p": tx_pos,
				"v": Vector2.ZERO,
				"dir": tx_dir,
				"life": 1.15,
				"max_life": 1.15,
				"sname": "tx_phantom_fade",
				"a": 0.9,
			})
			var behind_x: float = clampf(hp_x + (112.0 if hp_x < 288.0 else -112.0), 48.0, 528.0)
			tx_pos = Vector2(behind_x, 224.0)
			tx_dir = -1.0 if hp_x < behind_x else 1.0
			tx_alpha = 0.0

		# --- Phase 2 (7) ---
		"blood_geyser":
			state_t = 2.8
			tx_pos = Vector2(288.0, 96.0)
			AudioManager.play_sfx("tx_screech", 1.15, -11.0)
		"twin_phantoms":
			state_t = 2.6
			tx_pos = Vector2(288.0, 108.0)
			AudioManager.play_sfx("exe_teleport", 0.85)
			phantoms.append({"p": Vector2(-24.0, 224.0), "v": Vector2(235.0, 0.0), "dir": 1.0, "life": 2.8, "max_life": 2.8, "sname": "tx_phantom_grey", "a": 0.9})
			phantoms.append({"p": Vector2(600.0, 166.0), "v": Vector2(-225.0, 0.0), "dir": -1.0, "life": 2.8, "max_life": 2.8, "sname": "tx_phantom_grey", "a": 0.9})
		"tail_whip_fan":
			state_t = 2.8
			tx_pos = Vector2(288.0, 118.0)
			AudioManager.play_sfx("dropkick", 1.2)
		"mirror_swoop":
			state_t = 2.9
			tx_pos = Vector2(54.0, 220.0)
			tx_dir = 1.0
			AudioManager.play_sfx("exe_teleport", 1.08)
		"flower_barrage":
			state_t = 2.5
			flower_glow = 1.0
			tx_pos = Vector2(288.0, 92.0)
			AudioManager.play_sfx("exe_static", 1.2)
		"shadow_spike_wave":
			state_t = 2.6
			tx_pos = Vector2(490.0 if hp_x < 288.0 else 86.0, 110.0)
			AudioManager.play_sfx("lightning", 0.82)
		"crouch_ambush":
			state_t = 2.6
			AudioManager.play_sfx("exe_teleport", 0.8)
			tx_alpha = 0.0

		# --- Phase 3 (7) ---
		"triple_phantom_rush":
			state_t = 3.0
			glitch_t = 0.45
			AudioManager.play_sfx("tx_screech", 0.96, -9.0)
			var lanes: Array[float] = [226.0, 174.0, 130.0]
			for li in range(3):
				var from_left: bool = (li % 2 == 0)
				phantoms.append({
					"p": Vector2(-36.0 - li * 48.0 if from_left else 612.0 + li * 48.0, lanes[li]),
					"v": Vector2(285.0 if from_left else -285.0, 0.0),
					"dir": 1.0 if from_left else -1.0,
					"life": 3.4,
					"max_life": 3.4,
					"sname": "tx_phantom_grey",
					"a": 0.95,
				})
			tx_pos = Vector2(48.0 if hp_x > 288.0 else 528.0, 224.0)
			tx_dir = 1.0 if hp_x > 288.0 else -1.0
		"blood_rain":
			state_t = 3.1
			tx_pos = Vector2(288.0, 76.0)
			AudioManager.play_sfx("lightning", 0.72)
		"void_cross_slash":
			state_t = 2.8
			tx_pos = Vector2(288.0, 152.0)
			AudioManager.play_sfx("tx_screech", 0.88, -10.0)
			for ai in range(4):
				beams.append({
					"p": tx_pos,
					"ang": float(ai) * (PI * 0.25),
					"warn": 0.85,
					"life": 1.45,
					"max_life": 1.45,
				})
		"eruption_prison":
			state_t = 2.9
			tx_pos = Vector2(288.0, 92.0)
			AudioManager.play_sfx("lightning", 0.65)
			spikes.append({"x": 42.0, "warn": 0.25, "life": 2.4, "max_life": 2.4, "h": 0.0, "max_h": 68.0})
			spikes.append({"x": 534.0, "warn": 0.25, "life": 2.4, "max_life": 2.4, "h": 0.0, "max_h": 68.0})
		"spiral_eyes":
			state_t = 2.8
			tx_pos = Vector2(288.0, 146.0)
			AudioManager.play_sfx("exe_static", 0.95)
		"predator_feint":
			state_t = 2.7
			AudioManager.play_sfx("exe_teleport", 1.25)
			tx_alpha = 0.0
		"eyeball_storm":
			state_t = 3.4
			flower_glow = 1.0
			tx_pos = Vector2(288.0, 108.0)
			AudioManager.play_sfx("tx_screech", 1.05, -10.0)


func _start_exec_sequence() -> void:
	GameManager.exe_defeat_grab_pending = false
	GameManager.is_dying = true
	_clear_hazards()
	afterimages.clear()
	tx_state = "exec_fade"
	state_t = 1.45
	vulnerable = false
	tx_alpha = 1.0
	AudioManager.stop_bgm()
	AudioManager.stop_all_sfx()
	AudioManager.play_sfx("exe_static", 0.62, -6.0)
	if hero:
		hero.controls_locked = true
		hero.visible = false
		exec_hero_pos = Vector2(clampf(hero.global_position.x, 96.0, 480.0), HERO_Y)
		var sp: AnimatedSprite2D = hero.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		exec_hero_facing = -1.0 if (sp and sp.flip_h) else 1.0
	exec_hero_rot = 0.0
	exec_tails_pos = tx_pos
	exec_tails_a = 1.0
	exec_snap_done = false
	exec_snap_flash = 0.0
	exec_laugh_played = false
	cinema_focus = exec_hero_pos
	cinema_sub = "...Он исчез?"


func _enter_phase(new_phase: int) -> void:
	phase = new_phase
	_clear_hazards()
	hit_stop_t = 0.14
	glitch_t = 0.75
	shake_amt = 12.0
	flash_a = 0.9
	flash_col = Color(0.95, 0.25, 0.30, 1.0) if new_phase == 2 else Color(1.0, 0.12, 0.18, 1.0)
	AudioManager.play_sfx("tx_screech", 1.0 if new_phase == 2 else 0.78, -5.0)
	if plat_mid_col:
		plat_mid_col.disabled = false
	if new_phase == 2:
		_show_popup("ФАЗА 2: КУКЛА ПРОСНУЛАСЬ", Color(1.0, 0.42, 0.26, 1.0), 2.3)
		flower_glow = 0.85
	else:
		_show_popup("ФАЗА 3: СЛОМАННЫЙ МИР", Color(1.0, 0.18, 0.26, 1.0), 2.5)
		flower_glow = 1.0
	_update_music()
	_spawn_burst(tx_pos, 1.85, 0.40)
	_spawn_slash(tx_pos, 0.0, false, 1.9, 0.30)
	blast_rings.append({"p": tx_pos, "r": 12.0, "max_r": 190.0, "life": 0.65, "max_life": 0.65, "col": Color(1.0, 0.28, 0.30, 0.95)})
	for _k in range(28):
		sparks.append({
			"p": tx_pos,
			"v": Vector2(randf_range(-280.0, 280.0), randf_range(-240.0, 180.0)),
			"life": randf_range(0.32, 0.75),
			"col": Color(1.0, 0.45, 0.25, 1.0) if _k % 2 == 0 else Color(0.86, 0.86, 0.92, 1.0),
		})


func _spawn_afterimage(sname: String, grey: bool = false) -> void:
	afterimages.append({"p": tx_pos, "dir": tx_dir, "sname": sname, "a": 0.58, "grey": grey})


func _spawn_mist(pos: Vector2, count: int, spread: float = 130.0) -> void:
	for _i in range(count):
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(28.0, spread)
		mist.append({
			"p": pos + Vector2(randf_range(-8.0, 8.0), randf_range(-12.0, 6.0)),
			"v": Vector2(cos(ang) * spd, sin(ang) * spd - 35.0),
			"sz": randf_range(16.0, 38.0),
			"rot": randf_range(0.0, TAU),
			"rv": randf_range(-2.6, 2.6),
			"life": randf_range(0.55, 1.25),
			"max_life": 1.25,
			"f": randi() % 3,
		})


func _spawn_burst(pos: Vector2, sc: float = 1.0, dur: float = 0.28) -> void:
	bursts.append({"p": pos, "life": dur, "max_life": dur, "sc": sc})


func _spawn_slash(pos: Vector2, rot: float = 0.0, flip: bool = false, sc: float = 1.15, dur: float = 0.22) -> void:
	slashes.append({"p": pos, "rot": rot, "flip": flip, "life": dur, "max_life": dur, "sc": sc})


func _process(delta: float) -> void:
	t += delta
	bg_blood_scroll = fmod(bg_blood_scroll + delta * (12.0 + float(phase) * 9.0), 64.0)
	shake_amt = maxf(0.0, shake_amt - delta * 24.0)
	flash_a = maxf(0.0, flash_a - delta * 2.1)
	glitch_t = maxf(0.0, glitch_t - delta)
	flower_glow = maxf(0.0, flower_glow - delta * 0.6)
	exec_snap_flash = maxf(0.0, exec_snap_flash - delta * 2.8)
	if hit_invuln > 0.0:
		hit_invuln -= delta
	if popup_t > 0.0:
		popup_t -= delta
		if popup_t <= 0.0 and popup_label:
			popup_label.visible = false

	# Last-life monochrome eclipse check
	var now_last: bool = GameManager.lives == 1 and end_screen == "" and not tx_state.begins_with("exec_")
	if now_last and not last_life_active:
		last_life_active = true
		_update_music()
		_show_popup("ПОСЛЕДНЯЯ ЖИЗНЬ  •  СЕРОЕ ЗАТМЕНИЕ", Color(0.95, 0.25, 0.30, 1.0), 2.4)
		AudioManager.play_sfx("tx_screech", 0.72, -8.0)
	elif not now_last:
		last_life_active = false

	if hero:
		flower_eye_target = hero.global_position

	# Floating ash particles
	for a in ash:
		var ap: Vector2 = a["p"]
		var av: Vector2 = a["v"]
		ap += av * delta
		if ap.y > H + 4.0:
			ap.y = -4.0
			ap.x = randf_range(0.0, W)
		if ap.x < -6.0:
			ap.x = W + 6.0
		elif ap.x > W + 6.0:
			ap.x = -6.0
		a["p"] = ap

	_update_fx_particles(delta)

	if hit_stop_t > 0.0:
		hit_stop_t -= delta
		queue_redraw()
		if fx_overlay:
			fx_overlay.queue_redraw()
		return

	# Check hero defeat trigger -> special Tails.exe neck-snap death cutscene!
	if end_screen == "" and not tx_state.begins_with("exec_") and tx_state != "win_seq":
		if GameManager.exe_defeat_grab_pending or GameManager.lives <= 0:
			_start_exec_sequence()

	if tx_state.begins_with("exec_"):
		_process_exec(delta)
	elif tx_state == "win_seq":
		_process_win(delta)
	elif end_screen == "":
		_process_battle(delta)

	_refresh_hud()
	queue_redraw()
	if fx_overlay:
		fx_overlay.queue_redraw()


func _update_fx_particles(delta: float) -> void:
	for i in range(afterimages.size() - 1, -1, -1):
		afterimages[i]["a"] = float(afterimages[i]["a"]) - delta * 2.8
		if float(afterimages[i]["a"]) <= 0.0:
			afterimages.remove_at(i)
	for i in range(blast_rings.size() - 1, -1, -1):
		var br: Dictionary = blast_rings[i]
		br["life"] = float(br["life"]) - delta
		var prog: float = 1.0 - clampf(float(br["life"]) / float(br["max_life"]), 0.0, 1.0)
		br["r"] = lerpf(8.0, float(br["max_r"]), prog)
		if float(br["life"]) <= 0.0:
			blast_rings.remove_at(i)
	for i in range(sparks.size() - 1, -1, -1):
		var sp: Dictionary = sparks[i]
		sp["life"] = float(sp["life"]) - delta
		var sv: Vector2 = sp["v"]
		sv.y += 420.0 * delta
		sp["v"] = sv
		sp["p"] = (sp["p"] as Vector2) + sv * delta
		if float(sp["life"]) <= 0.0:
			sparks.remove_at(i)
	for i in range(mist.size() - 1, -1, -1):
		var m: Dictionary = mist[i]
		m["life"] = float(m["life"]) - delta
		var mv: Vector2 = m["v"]
		mv *= (1.0 - delta * 1.4)
		mv.y -= 18.0 * delta
		m["v"] = mv
		m["p"] = (m["p"] as Vector2) + mv * delta
		m["rot"] = float(m["rot"]) + float(m["rv"]) * delta
		if float(m["life"]) <= 0.0:
			mist.remove_at(i)
	for i in range(bursts.size() - 1, -1, -1):
		bursts[i]["life"] = float(bursts[i]["life"]) - delta
		if float(bursts[i]["life"]) <= 0.0:
			bursts.remove_at(i)
	for i in range(slashes.size() - 1, -1, -1):
		slashes[i]["life"] = float(slashes[i]["life"]) - delta
		if float(slashes[i]["life"]) <= 0.0:
			slashes.remove_at(i)


func _process_exec(delta: float) -> void:
	cinema_bar = minf(1.0, cinema_bar + delta * 2.6)
	state_t -= delta

	match tx_state:
		"exec_fade":
			var p: float = 1.0 - clampf(state_t / 1.45, 0.0, 1.0)
			exec_tails_a = maxf(0.0, 1.0 - p * 1.25)
			if randf() < 0.34 and exec_tails_a > 0.05:
				_spawn_mist(exec_tails_pos, 1, 58.0)
			cinema_zoom = lerpf(1.0, 1.15, p)
			cinema_focus = exec_hero_pos
			if state_t <= 0.0:
				tx_state = "exec_sit"
				state_t = 1.65
				exec_tails_a = 0.0
				exec_puddle_a = 0.0
				cinema_sub = "Тишина... Неужели всё кончилось?"
		"exec_sit":
			var p2: float = 1.0 - clampf(state_t / 1.65, 0.0, 1.0)
			cinema_zoom = lerpf(1.15, 1.48, p2)
			cinema_focus = exec_hero_pos + Vector2(0.0, -8.0)
			if state_t <= 0.0:
				tx_state = "exec_creep"
				state_t = 1.45
				exec_tails_pos = Vector2(exec_hero_pos.x - exec_hero_facing * 42.0, HERO_Y - 2.0)
				tx_dir = exec_hero_facing
				exec_tails_a = 0.0
				AudioManager.play_sfx("exe_static", 0.45, -10.0)
				cinema_sub = "...НЕ ОБОРАЧИВАЙСЯ."
		"exec_creep":
			var p3: float = 1.0 - clampf(state_t / 1.45, 0.0, 1.0)
			exec_tails_a = clampf(p3 * 1.35, 0.0, 1.0)
			exec_tails_pos.x = lerpf(exec_hero_pos.x - exec_hero_facing * 42.0, exec_hero_pos.x - exec_hero_facing * 14.0, p3)
			cinema_zoom = lerpf(1.48, 1.62, p3)
			if state_t <= 0.0:
				tx_state = "exec_snap"
				state_t = 1.15
				exec_snap_done = false
				exec_rip_done = false
				exec_tails_pos = Vector2(exec_hero_pos.x - exec_hero_facing * 8.0, HERO_Y - 4.0)
				cinema_sub = ""
		"exec_snap":
			if not exec_snap_done and state_t <= 0.94:
				exec_snap_done = true
				exec_snap_flash = 1.0
				exec_puddle_a = 0.65
				shake_amt = 18.0
				hit_stop_t = 0.14
				exec_hero_rot = exec_hero_facing * 1.18
				AudioManager.play_sfx("neck_snap", 1.0, 0.0)
				cinema_sub = "ХРУСТЬ."
				_spawn_mist(exec_hero_pos + Vector2(0.0, -8.0), 22, 165.0)
				_spawn_burst(exec_hero_pos + Vector2(0.0, -9.0), 1.35, 0.34)
				_spawn_slash(exec_hero_pos + Vector2(0.0, -8.0), 0.15, exec_hero_facing < 0.0, 1.35, 0.24)
				blast_rings.append({"p": exec_hero_pos + Vector2(0.0, -10.0), "r": 10.0, "max_r": 130.0, "life": 0.45, "max_life": 0.45, "col": Color(1.0, 0.14, 0.20, 0.98)})
				for _k in range(28):
					sparks.append({
						"p": exec_hero_pos + Vector2(0.0, -10.0),
						"v": Vector2(randf_range(-260.0, 260.0), randf_range(-240.0, 120.0)),
						"life": randf_range(0.32, 0.72),
						"col": Color(1.0, 0.18, 0.22, 1.0) if _k % 2 == 0 else Color.WHITE,
					})
			if state_t <= 0.0:
				tx_state = "exec_rip_toss"
				state_t = 1.95
				exec_rip_done = true
				exec_puddle_a = 1.0
				shake_amt = 14.0
				flash_a = 0.52
				flash_col = Color(0.95, 0.08, 0.14, 1.0)
				cinema_sub = "...И ГОЛОВА С ПЛЕЧ."
				AudioManager.play_sfx("exe_hit", 0.78, -2.0)
				AudioManager.play_sfx("dropkick", 1.15, -3.0)
				exec_head_pos = exec_hero_pos + Vector2(0.0, -10.0)
				exec_head_vel = Vector2(exec_hero_facing * 275.0, -245.0)
				exec_head_rot = 0.0
				exec_head_bounces = 0
				exec_body_pos = exec_hero_pos + Vector2(0.0, 6.0)
				exec_body_vel = Vector2(-exec_hero_facing * 42.0, -95.0)
				exec_body_rot = 0.0
				_spawn_mist(exec_hero_pos + Vector2(0.0, -6.0), 26, 175.0)
				_spawn_burst(exec_hero_pos + Vector2(0.0, -8.0), 1.65, 0.36)
				_spawn_slash(exec_hero_pos + Vector2(exec_hero_facing * 8.0, -10.0), -0.35 * exec_hero_facing, exec_hero_facing < 0.0, 1.65, 0.28)
		"exec_rip_toss":
			var pr: float = 1.0 - clampf(state_t / 1.95, 0.0, 1.0)
			cinema_zoom = lerpf(1.62, 1.06, clampf(pr * 1.35, 0.0, 1.0))
			cinema_focus = exec_focus_blend(pr)
			# Detached head flies in a spinning arc across the screen and off the edge!
			exec_head_vel.y += 520.0 * delta
			exec_head_pos += exec_head_vel * delta
			exec_head_rot += exec_hero_facing * 14.5 * delta
			if exec_head_pos.y >= FLOOR_Y - 10.0 and exec_head_vel.y > 0.0 and exec_head_bounces < 1:
				exec_head_pos.y = FLOOR_Y - 10.0
				exec_head_vel.y = -175.0
				exec_head_vel.x *= 1.12
				exec_head_bounces += 1
				_spawn_burst(exec_head_pos, 1.05, 0.26)
				shake_amt = maxf(shake_amt, 6.0)
				AudioManager.play_sfx("stomp", 1.25, -5.0)
			if randf() < 0.55:
				_spawn_mist(exec_head_pos, 1, 48.0)
			if randf() < 0.35:
				sparks.append({
					"p": exec_head_pos,
					"v": Vector2(-exec_head_vel.x * 0.15 + randf_range(-35.0, 35.0), randf_range(-50.0, 20.0)),
					"life": randf_range(0.24, 0.52),
					"col": Color(0.92, 0.10, 0.16, 1.0),
				})
			# Headless body pops briefly and falls completely off the bottom of the screen!
			exec_body_vel.y += 540.0 * delta
			exec_body_pos += exec_body_vel * delta
			exec_body_rot -= exec_hero_facing * 4.8 * delta
			if exec_body_pos.y < FLOOR_Y + 60.0 and randf() < 0.45:
				_spawn_mist(exec_body_pos + Vector2(0.0, -8.0), 1, 40.0)
			if state_t <= 0.0:
				tx_state = "exec_collapse"
				state_t = 1.95
				exec_tails_pos = Vector2(exec_hero_pos.x - exec_hero_facing * 18.0, HERO_Y)
				cinema_sub = "ГОЛОВА В ТЕМНОТЕ. ТЫ — СЛЕДУЮЩИЙ."
				if not exec_laugh_played:
					exec_laugh_played = true
					AudioManager.play_sfx("exe_laugh", 0.88, -10.0)
		"exec_collapse":
			var p4: float = 1.0 - clampf(state_t / 1.95, 0.0, 1.0)
			cinema_zoom = lerpf(1.06, 1.0, p4)
			cinema_fade = clampf((p4 - 0.52) / 0.48, 0.0, 1.0)
			if state_t <= 0.0:
				_start_go_video()
		"exec_video":
			cinema_fade = 1.0


func _start_go_video() -> void:
	if tx_state == "exec_video":
		return
	tx_state = "exec_video"
	cinema_fade = 1.0
	cinema_sub = ""
	AudioManager.stop_bgm()
	AudioManager.stop_all_sfx()
	var vpath: String = "res://exe_gameover.ogv"
	if not ResourceLoader.exists(vpath):
		_finish_go_video()
		return
	go_video_layer = CanvasLayer.new()
	go_video_layer.layer = 30
	add_child(go_video_layer)
	var bg_r := ColorRect.new()
	bg_r.color = Color.BLACK
	bg_r.set_anchors_preset(Control.PRESET_FULL_RECT)
	go_video_layer.add_child(bg_r)
	go_video_player = VideoStreamPlayer.new()
	go_video_player.stream = load(vpath)
	go_video_player.expand = true
	go_video_player.set_anchors_preset(Control.PRESET_FULL_RECT)
	go_video_player.finished.connect(_finish_go_video)
	go_video_layer.add_child(go_video_player)
	var btn := Button.new()
	btn.text = "ПРОПУСТИТЬ (Esc)"
	btn.position = Vector2(938.0, 594.0)
	btn.custom_minimum_size = Vector2(194.0, 40.0)
	btn.pressed.connect(_finish_go_video)
	go_video_layer.add_child(btn)
	go_video_player.play()


func _finish_go_video() -> void:
	if tx_state != "exec_video":
		return
	tx_state = "exec_done"
	if go_video_player:
		go_video_player.stop()
		go_video_player = null
	if go_video_layer:
		go_video_layer.queue_free()
		go_video_layer = null
	end_screen = "gameover"
	cinema_fade = 0.0
	GameManager.is_dying = false
	GameManager.is_game_over = true


func exec_focus_blend(pr: float) -> Vector2:
	return Vector2(lerpf(exec_hero_pos.x, 288.0, clampf(pr * 1.4, 0.0, 1.0)), lerpf(exec_hero_pos.y - 8.0, 162.0, clampf(pr * 1.4, 0.0, 1.0)))


func _process_win(delta: float) -> void:
	state_t -= delta
	cinema_bar = minf(1.0, cinema_bar + delta * 1.6)
	tx_pos.y += sin(t * 24.0) * 18.0 * delta
	if randf() < 0.35:
		_spawn_mist(tx_pos, 2, 120.0)
	if state_t <= 0.0:
		end_screen = "win"
		GameManager.level_finished = true
		AudioManager.play_bgm("ending_true")


func _process_battle(delta: float) -> void:
	state_t -= delta
	sub_t += delta
	var hx: float = hero.global_position.x if hero else 120.0
	var hy: float = hero.global_position.y if hero else HERO_Y
	var hero_is_dying: bool = (bool(hero.get("dying")) if hero else false) or GameManager.is_dying

	match tx_state:
		"appear":
			tx_pos.y = 148.0 + sin(t * 3.0) * 12.0
			tx_alpha = clampf(1.0 - state_t / 1.2, 0.0, 1.0)
			if state_t <= 0.0:
				_start_attack(_pick_next_attack())

		"taunt_open":
			vulnerable = true
			tx_pos.y = lerpf(tx_pos.y, 224.0, delta * 7.0)
			tx_dir = -1.0 if hx < tx_pos.x else 1.0
			if state_t <= 0.0:
				vulnerable = false
				_start_attack(_pick_next_attack())

		"hurt":
			vulnerable = false
			tx_pos.x = clampf(tx_pos.x - tx_dir * 95.0 * delta, 48.0, 528.0)
			if state_t <= 0.0:
				if tx_hp == 10 and phase == 1:
					_enter_phase(2)
					tx_state = "taunt_open"
					state_t = 0.35
					vulnerable = false
				elif tx_hp == 5 and phase == 2:
					_enter_phase(3)
					tx_state = "taunt_open"
					state_t = 0.35
					vulnerable = false
				else:
					_start_attack(_pick_next_attack())

		# === PHASE 1 ATTACKS (6) ===
		"swoop_dive":
			if sub_step == 0:
				tx_pos.y = 84.0 + sin(t * 8.0) * 5.0
				target_pos = Vector2(hx, HERO_Y)
				tx_dir = -1.0 if hx < tx_pos.x else 1.0
				if sub_t >= 0.62:
					sub_step = 1
					sub_t = 0.0
					var dvec: Vector2 = (target_pos - tx_pos).normalized()
					tx_vel = dvec * 310.0
					AudioManager.play_sfx("dropkick", 1.1)
			elif sub_step == 1:
				tx_pos += tx_vel * delta
				if randf() < 0.6:
					_spawn_afterimage("tx_fly_%d" % (int(t * 16.0) % 4))
				if tx_pos.y >= 224.0:
					tx_pos.y = 224.0
					tx_vel = Vector2(tx_dir * 215.0, 0.0)
					sub_step = 2
					sub_t = 0.0
					shake_amt = maxf(shake_amt, 4.5)
					AudioManager.play_sfx("stomp", 0.85)
			else:
				tx_pos.x = clampf(tx_pos.x + tx_vel.x * delta, 48.0, 528.0)
				tx_vel.x *= (1.0 - delta * 2.2)
				vulnerable = sub_t > 0.25
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.45

		"twin_tail_boomerang":
			if sub_step == 0 and sub_t >= 0.35:
				sub_step = 1
				var spd_dir: float = -1.0 if hx < tx_pos.x else 1.0
				projs.append({"p": tx_pos, "v": Vector2(spd_dir * 240.0, -35.0), "life": 2.4, "kind": "tail", "rot": 0.0, "grav": 0.0, "r": 11.0, "col": Color(1, 0.65, 0.15), "ret": true, "home_x": tx_pos.x})
				projs.append({"p": tx_pos + Vector2(0, -18), "v": Vector2(spd_dir * 210.0, 35.0), "life": 2.4, "kind": "tail", "rot": 1.6, "grav": 0.0, "r": 11.0, "col": Color(1, 0.65, 0.15), "ret": true, "home_x": tx_pos.x})
				AudioManager.play_sfx("exe_deflect", 1.1)
			vulnerable = sub_t > 0.9
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.4

		"spike_erupt":
			if sub_step == 0 and sub_t >= 0.25:
				sub_step = 1
				for off in [-96.0, 0.0, 96.0]:
					spikes.append({"x": clampf(hx + float(off), 36.0, 540.0), "warn": 0.68, "life": 1.8, "max_life": 1.8, "h": 0.0, "max_h": 48.0})
				AudioManager.play_sfx("exe_static", 1.15)
			vulnerable = sub_t > 1.25
			tx_pos.y = lerpf(tx_pos.y, 224.0 if vulnerable else 112.0, delta * 5.0)
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.4

		"helix_orbs":
			if sub_step < 5 and sub_t >= 0.24 * float(sub_step + 1):
				sub_step += 1
				var oy: float = 190.0 + sin(float(sub_step) * 1.45) * 46.0
				projs.append({"p": Vector2(tx_pos.x, oy), "v": Vector2(tx_dir * 185.0, 0.0), "life": 3.4, "kind": "orb", "rot": 0.0, "grav": 0.0, "r": 8.0, "col": Color(1.0, 0.28, 0.22), "ret": false, "home_x": tx_pos.x})
				AudioManager.play_sfx("tick", 0.9 + float(sub_step) * 0.1)
			vulnerable = sub_step >= 5
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.35

		"propeller_drop":
			if sub_step == 0:
				tx_pos.x = lerpf(tx_pos.x, hx, delta * 4.5)
				tx_pos.y = 66.0
				if sub_t >= 0.82:
					sub_step = 1
					sub_t = 0.0
					tx_vel = Vector2(0.0, 390.0)
					AudioManager.play_sfx("dropkick", 0.86)
			elif sub_step == 1:
				tx_pos.y += tx_vel.y * delta
				if tx_pos.y >= 224.0:
					tx_pos.y = 224.0
					sub_step = 2
					sub_t = 0.0
					shake_amt = 8.5
					flash_a = 0.28
					AudioManager.play_sfx("stomp", 0.72)
					_spawn_burst(Vector2(tx_pos.x, FLOOR_Y - 8.0), 1.4, 0.30)
					_spawn_slash(Vector2(tx_pos.x, FLOOR_Y - 14.0), -PI * 0.5, false, 1.3, 0.22)
					blast_rings.append({"p": Vector2(tx_pos.x, FLOOR_Y - 6.0), "r": 10.0, "max_r": 120.0, "life": 0.42, "max_life": 0.42, "col": Color(1.0, 0.45, 0.20, 0.95)})
					shockwaves.append(Vector2(tx_pos.x, 195.0))
					shockwaves.append(Vector2(tx_pos.x, -195.0))
			else:
				vulnerable = true
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.55

		"fake_blink":
			if sub_step == 0:
				tx_alpha = clampf(sub_t / 0.55, 0.0, 1.0)
				if sub_t >= 0.65:
					sub_step = 1
					sub_t = 0.0
					tx_alpha = 1.0
					tx_vel = Vector2((1.0 if hx >= tx_pos.x else -1.0) * 285.0, 0.0)
					AudioManager.play_sfx("dropkick", 1.18)
			else:
				tx_pos.x = clampf(tx_pos.x + tx_vel.x * delta, 44.0, 532.0)
				tx_vel.x *= (1.0 - delta * 2.4)
				if randf() < 0.55:
					_spawn_afterimage("tx_lunge_2", true)
				vulnerable = sub_t > 0.35
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.4

		# === PHASE 2 ATTACKS (7) ===
		"blood_geyser":
			if sub_step < 2 and sub_t >= float(sub_step) * 0.95:
				sub_step += 1
				var xs: Array[float] = []
				if sub_step == 1:
					xs.assign([84.0, 200.0, 316.0, 432.0, 512.0])
				else:
					xs.assign([140.0, 256.0, 372.0, 476.0])
				for gx in xs:
					geysers.append({"x": gx, "warn": 0.68, "life": 1.32, "max_life": 1.32, "w": 30.0})
				AudioManager.play_sfx("exe_static", 0.92)
			vulnerable = sub_t > 1.85
			tx_pos.y = lerpf(tx_pos.y, 224.0 if vulnerable else 96.0, delta * 5.0)
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.35

		"twin_phantoms":
			tx_pos.y = 108.0 + sin(t * 7.0) * 8.0
			if sub_step == 0 and sub_t >= 1.2:
				sub_step = 1
				vulnerable = true
				tx_pos.y = 224.0
				AudioManager.play_sfx("exe_teleport", 1.15)
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.4

		"tail_whip_fan":
			if sub_step == 0 and sub_t >= 0.48:
				sub_step = 1
				for fi in range(5):
					var ang: float = lerpf(PI * 0.16, PI * 0.84, float(fi) / 4.0)
					projs.append({"p": tx_pos, "v": Vector2(cos(ang) * 205.0, sin(ang) * 195.0), "life": 2.6, "kind": "tail", "rot": float(fi), "grav": 0.0, "r": 10.0, "col": Color(1.0, 0.56, 0.16), "ret": false, "home_x": tx_pos.x})
				AudioManager.play_sfx("exe_deflect", 0.95)
			vulnerable = sub_t > 1.1
			if vulnerable:
				tx_pos.y = lerpf(tx_pos.y, 224.0, delta * 6.0)
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.65

		"mirror_swoop":
			if sub_step == 0:
				tx_pos.x += 340.0 * delta
				if randf() < 0.65:
					_spawn_afterimage("tx_chase_%d" % (int(t * 16.0) % 2))
				if tx_pos.x > 550.0:
					sub_step = 1
					tx_pos = Vector2(548.0, 168.0)
					tx_dir = -1.0
					AudioManager.play_sfx("dropkick", 1.12)
			else:
				tx_pos.x -= 355.0 * delta
				if randf() < 0.65:
					_spawn_afterimage("tx_chase_%d" % (int(t * 16.0) % 2))
				if tx_pos.x < 46.0:
					tx_pos.x = 46.0
					tx_pos.y = 224.0
					vulnerable = true
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.35

		"flower_barrage":
			if sub_step == 0 and sub_t >= 0.45:
				sub_step = 1
				flower_glow = 1.0
				for fl in FLOWERS:
					var fp: Vector2 = Vector2(float(fl["x"]), FLOOR_Y - 46.0)
					var dv: Vector2 = (Vector2(hx, hy) - fp).normalized()
					projs.append({"p": fp, "v": dv * 175.0, "life": 3.0, "kind": "seed", "rot": 0.0, "grav": 0.0, "r": 7.0, "col": Color(0.88, 0.90, 0.96), "ret": false, "home_x": fp.x})
				AudioManager.play_sfx("exe_hit", 1.35)
			vulnerable = sub_t > 1.1
			tx_pos.y = lerpf(tx_pos.y, 224.0 if vulnerable else 92.0, delta * 5.0)
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.35

		"shadow_spike_wave":
			if sub_step < 8 and sub_t >= float(sub_step) * 0.16:
				var sx: float = 70.0 + float(sub_step) * 62.0
				if absf(sx - 288.0) > 36.0:
					spikes.append({"x": sx, "warn": 0.48, "life": 1.15, "max_life": 1.15, "h": 0.0, "max_h": 54.0})
				sub_step += 1
				AudioManager.play_sfx("tick", 1.0 + float(sub_step) * 0.06)
			vulnerable = sub_t > 1.4
			tx_pos.y = lerpf(tx_pos.y, 224.0 if vulnerable else 110.0, delta * 5.0)
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.35

		"crouch_ambush":
			if sub_step == 0 and sub_t >= 0.65:
				sub_step = 1
				sub_t = 0.0
				tx_alpha = 1.0
				var on_right: bool = hx < 288.0
				tx_pos = Vector2(464.0 if on_right else 112.0, 174.0)
				tx_dir = -1.0 if on_right else 1.0
				AudioManager.play_sfx("exe_teleport", 1.0)
			elif sub_step == 1 and sub_t >= 0.42:
				sub_step = 2
				sub_t = 0.0
				tx_vel = Vector2(tx_dir * 320.0, 120.0)
				AudioManager.play_sfx("dropkick", 1.02)
			elif sub_step == 2:
				tx_pos = Vector2(clampf(tx_pos.x + tx_vel.x * delta, 44.0, 532.0), minf(224.0, tx_pos.y + tx_vel.y * delta))
				if randf() < 0.65:
					_spawn_afterimage("tx_taunt_c_0")
				vulnerable = sub_t > 0.35
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.3

		# === PHASE 3 ATTACKS (7) ===
		"triple_phantom_rush":
			if sub_step == 0 and sub_t >= 0.85:
				sub_step = 1
				sub_t = 0.0
				tx_vel = Vector2(tx_dir * 375.0, 0.0)
				AudioManager.play_sfx("dropkick", 0.92)
			elif sub_step == 1:
				tx_pos.x = clampf(tx_pos.x + tx_vel.x * delta, 42.0, 534.0)
				if randf() < 0.7:
					_spawn_afterimage("tx_lunge_3")
				vulnerable = sub_t > 0.6
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.25

		"blood_rain":
			if sub_step < 10 and sub_t >= float(sub_step) * 0.22:
				sub_step += 1
				var rx: float = randf_range(38.0, 538.0)
				projs.append({"p": Vector2(rx, 46.0), "v": Vector2(randf_range(-55.0, 55.0), 215.0), "life": 2.4, "kind": "drop" if sub_step % 3 != 0 else "tail", "rot": 0.0, "grav": 45.0, "r": 7.0 if sub_step % 3 != 0 else 10.0, "col": Color(1.0, 0.16, 0.20), "ret": false, "home_x": rx})
				AudioManager.play_sfx("tick", 0.78 + randf() * 0.28)
			vulnerable = sub_t > 2.2
			tx_pos.y = lerpf(tx_pos.y, 224.0 if vulnerable else 78.0, delta * 4.5)
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.25

		"void_cross_slash":
			for bm in beams:
				bm["ang"] = float(bm["ang"]) + delta * 0.45
			vulnerable = sub_t > 1.75
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.25

		"eruption_prison":
			if sub_step < 3 and sub_t >= 0.48 * float(sub_step + 1):
				sub_step += 1
				geysers.append({"x": clampf(hx, 82.0, 494.0), "warn": 0.62, "life": 1.15, "max_life": 1.15, "w": 36.0})
				AudioManager.play_sfx("exe_static", 1.1)
			vulnerable = sub_t > 1.85
			tx_pos.y = lerpf(tx_pos.y, 224.0 if vulnerable else 94.0, delta * 5.0)
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.3

		"spiral_eyes":
			if sub_step < 10 and sub_t >= float(sub_step) * 0.14:
				var a_ang: float = float(sub_step) * 0.68 + t * 2.0
				projs.append({"p": tx_pos, "v": Vector2(cos(a_ang) * 180.0, sin(a_ang) * 180.0), "life": 3.2, "kind": "orb", "rot": 0.0, "grav": 0.0, "r": 7.5, "col": Color(1.0, 0.22, 0.24), "ret": false, "home_x": tx_pos.x})
				sub_step += 1
				AudioManager.play_sfx("tick", 1.18)
			vulnerable = sub_step >= 10
			if vulnerable:
				tx_pos.y = lerpf(tx_pos.y, 224.0, delta * 6.0)
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.3

		"predator_feint":
			if sub_step == 0 and sub_t >= 0.42:
				sub_step = 1
				sub_t = 0.0
				phantoms.append({"p": Vector2(clampf(hx - 90.0, 48.0, 528.0), 224.0), "v": Vector2.ZERO, "dir": 1.0, "life": 0.7, "max_life": 0.7, "sname": "tx_phantom_fade", "a": 0.9})
				AudioManager.play_sfx("exe_teleport", 1.28)
			elif sub_step == 1 and sub_t >= 0.48:
				sub_step = 2
				sub_t = 0.0
				tx_alpha = 1.0
				var lx: float = clampf(hx + (150.0 if hx < 288.0 else -150.0), 46.0, 530.0)
				tx_pos = Vector2(lx, 224.0)
				tx_dir = -1.0 if hx < lx else 1.0
				tx_vel = Vector2(tx_dir * 420.0, 0.0)
				AudioManager.play_sfx("dropkick", 1.25)
			elif sub_step == 2:
				tx_pos.x = clampf(tx_pos.x + tx_vel.x * delta, 40.0, 536.0)
				tx_vel.x *= (1.0 - delta * 2.1)
				if randf() < 0.72:
					_spawn_afterimage("tx_lunge_2", true)
				vulnerable = sub_t > 0.38
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.35

		"eyeball_storm":
			if sub_step == 0 and sub_t >= 0.35:
				sub_step = 1
				flower_glow = 1.0
				for fl in FLOWERS:
					var fp2: Vector2 = Vector2(float(fl["x"]), FLOOR_Y - 46.0)
					var dv2: Vector2 = (Vector2(hx, hy) - fp2).normalized()
					projs.append({"p": fp2, "v": dv2 * 190.0, "life": 3.0, "kind": "seed", "rot": 0.0, "grav": 0.0, "r": 7.0, "col": Color(1.0, 0.30, 0.36), "ret": false, "home_x": fp2.x})
				projs.append({"p": Vector2(560.0, 224.0), "v": Vector2(-245.0, 0.0), "life": 3.0, "kind": "tail", "rot": 0.0, "grav": 0.0, "r": 11.0, "col": Color(1.0, 0.65, 0.15), "ret": false, "home_x": 560.0})
				projs.append({"p": Vector2(16.0, 174.0), "v": Vector2(235.0, 0.0), "life": 3.0, "kind": "tail", "rot": 1.2, "grav": 0.0, "r": 11.0, "col": Color(1.0, 0.65, 0.15), "ret": false, "home_x": 16.0})
				AudioManager.play_sfx("exe_deflect", 0.9)
			elif sub_step == 1 and sub_t >= 1.45:
				sub_step = 2
				tx_pos = Vector2(288.0, 224.0)
				vulnerable = true
				shake_amt = 6.5
				AudioManager.play_sfx("stomp", 0.78)
			if state_t <= 0.0:
				tx_state = "taunt_open"
				state_t = 1.65

	# --- Update Hazards ---
	for i in range(projs.size() - 1, -1, -1):
		var pr: Dictionary = projs[i]
		pr["life"] = float(pr["life"]) - delta
		var pv: Vector2 = pr["v"]
		pv.y += float(pr["grav"]) * delta
		if bool(pr["ret"]) and float(pr["life"]) < 1.55:
			var dx_ret: float = float(pr["home_x"]) - (pr["p"] as Vector2).x
			pv.x += signf(dx_ret) * 420.0 * delta
		pr["v"] = pv
		pr["p"] = (pr["p"] as Vector2) + pv * delta
		pr["rot"] = float(pr["rot"]) + delta * 14.0
		var pp: Vector2 = pr["p"]
		if float(pr["life"]) <= 0.0 or pp.x < -30.0 or pp.x > W + 30.0 or pp.y > H + 30.0:
			projs.remove_at(i)
		elif str(pr["kind"]) == "drop" and pp.y >= FLOOR_Y - 2.0:
			_spawn_burst(Vector2(pp.x, FLOOR_Y - 6.0), 0.72, 0.22)
			projs.remove_at(i)
		elif hero and not hero_is_dying and hero.global_position.distance_to(pp) < float(pr["r"]) + 8.0:
			_spawn_burst(pp, 0.9, 0.24)
			hero.apply_damage(pp.x, -210.0, "enemy")
			hero_is_dying = bool(hero.get("dying")) or GameManager.is_dying
			projs.remove_at(i)

	for i in range(spikes.size() - 1, -1, -1):
		var spk: Dictionary = spikes[i]
		if float(spk["warn"]) > 0.0:
			spk["warn"] = float(spk["warn"]) - delta
			if float(spk["warn"]) <= 0.0:
				_spawn_burst(Vector2(float(spk["x"]), FLOOR_Y - 8.0), 0.95, 0.26)
				shake_amt = maxf(shake_amt, 3.2)
		else:
			spk["life"] = float(spk["life"]) - delta
			spk["h"] = minf(float(spk["max_h"]), float(spk["h"]) + 380.0 * delta)
			if not hero_is_dying and hero and absf(hx - float(spk["x"])) < 18.0 and hy > FLOOR_Y - float(spk["h"]) - 8.0:
				hero.apply_damage(float(spk["x"]), -235.0, "spikes")
				hero_is_dying = bool(hero.get("dying")) or GameManager.is_dying
			if float(spk["life"]) <= 0.0:
				spikes.remove_at(i)

	for i in range(geysers.size() - 1, -1, -1):
		var gy: Dictionary = geysers[i]
		if float(gy["warn"]) > 0.0:
			gy["warn"] = float(gy["warn"]) - delta
			if float(gy["warn"]) <= 0.0:
				_spawn_burst(Vector2(float(gy["x"]), FLOOR_Y - 12.0), 1.35, 0.30)
				_spawn_mist(Vector2(float(gy["x"]), FLOOR_Y - 10.0), 4, 95.0)
				shake_amt = maxf(shake_amt, 5.2)
		else:
			gy["life"] = float(gy["life"]) - delta
			if not hero_is_dying and hero and absf(hx - float(gy["x"])) < float(gy["w"]) * 0.52 and hy > 102.0:
				hero.apply_damage(float(gy["x"]), -240.0, "enemy")
				hero_is_dying = bool(hero.get("dying")) or GameManager.is_dying
			if float(gy["life"]) <= 0.0:
				geysers.remove_at(i)

	for i in range(phantoms.size() - 1, -1, -1):
		var ph: Dictionary = phantoms[i]
		ph["life"] = float(ph["life"]) - delta
		ph["p"] = (ph["p"] as Vector2) + (ph["v"] as Vector2) * delta
		var phv: Vector2 = ph["v"]
		if phv.length() > 10.0 and hero and not hero_is_dying and hero.global_position.distance_to(ph["p"]) < 20.0:
			hero.apply_damage((ph["p"] as Vector2).x, -210.0, "enemy")
			hero_is_dying = bool(hero.get("dying")) or GameManager.is_dying
		if float(ph["life"]) <= 0.0:
			phantoms.remove_at(i)

	for i in range(beams.size() - 1, -1, -1):
		var bm: Dictionary = beams[i]
		if float(bm["warn"]) > 0.0:
			bm["warn"] = float(bm["warn"]) - delta
			if float(bm["warn"]) <= 0.0:
				shake_amt = maxf(shake_amt, 7.5)
				flash_a = maxf(flash_a, 0.35)
				AudioManager.play_sfx("lightning", 1.15)
		else:
			bm["life"] = float(bm["life"]) - delta
			if hero and not hero_is_dying:
				var bp: Vector2 = bm["p"]
				var dir_b: Vector2 = Vector2.from_angle(float(bm["ang"]))
				var rel: Vector2 = hero.global_position - bp
				var dist_perp: float = absf(rel.x * dir_b.y - rel.y * dir_b.x)
				if dist_perp < 12.0:
					hero.apply_damage(bp.x, -220.0, "enemy")
					hero_is_dying = bool(hero.get("dying")) or GameManager.is_dying
			if float(bm["life"]) <= 0.0:
				beams.remove_at(i)

	for i in range(shockwaves.size() - 1, -1, -1):
		var sw: Vector2 = shockwaves[i]
		sw.x += sw.y * delta
		shockwaves[i] = sw
		if sw.x < -20.0 or sw.x > W + 20.0:
			shockwaves.remove_at(i)
		elif hero and not hero_is_dying and absf(hx - sw.x) < 14.0 and absf(hy - 242.0) < 18.0:
			hero.apply_damage(sw.x, -210.0, "enemy")
			hero_is_dying = bool(hero.get("dying")) or GameManager.is_dying

	# --- Hero vs Tails.exe collision ---
	if hero and not hero_is_dying and hit_invuln <= 0.0 and tx_alpha > 0.45 and tx_pos.distance_to(hero.global_position) < 28.0:
		var is_dropkick: bool = float(hero.get("dropkick_timer")) > 0.0
		var is_stomp: bool = (hero.velocity.y >= -10.0 and (hero.global_position.y + 4.0) < tx_pos.y) or is_dropkick
		if vulnerable and is_stomp:
			tx_hp -= 1
			hit_invuln = 0.55
			if is_dropkick and hero.has_method("trigger_dropkick_recoil"):
				hero.trigger_dropkick_recoil(true)
			else:
				hero.bounce_from_stomp()
			flash_a = 0.72
			flash_col = Color(1.0, 0.88, 0.35, 1.0)
			shake_amt = 8.5 if is_dropkick else 6.8
			hit_stop_t = 0.07 if is_dropkick else 0.05
			glitch_t = 0.25
			AudioManager.play_sfx("exe_hit")
			_spawn_burst(tx_pos, 1.35 if is_dropkick else 1.05, 0.28)
			_spawn_slash(tx_pos, -0.45, false, 1.25 if is_dropkick else 0.95, 0.20)
			blast_rings.append({"p": tx_pos, "r": 8.0, "max_r": 96.0, "life": 0.38, "max_life": 0.38, "col": Color(1.0, 0.76, 0.24, 0.95)})
			for _k in range(16):
				sparks.append({
					"p": tx_pos,
					"v": Vector2(randf_range(-240.0, 240.0), randf_range(-230.0, 120.0)),
					"life": randf_range(0.24, 0.56),
					"col": Color(1.0, 0.65, 0.22, 1.0) if _k % 2 == 0 else Color.WHITE,
				})
			if tx_hp <= 0:
				tx_state = "win_seq"
				state_t = 2.6
				_clear_hazards()
				vulnerable = false
				AudioManager.stop_bgm()
				AudioManager.play_sfx("boss_defeat")
				blast_rings.append({"p": tx_pos, "r": 12.0, "max_r": 210.0, "life": 0.75, "max_life": 0.75, "col": Color(1.0, 0.85, 0.35, 0.98)})
			else:
				tx_state = "hurt"
				state_t = 0.38
		elif not vulnerable:
			hero.apply_damage(tx_pos.x, -210.0, "enemy")


func _get_tails_sprite() -> String:
	match tx_state:
		"appear":
			return "tx_appear_%d" % mini(2, int(t * 6.0) % 3)
		"hurt":
			return "tx_taunt_a_3" if int(t * 20.0) % 2 == 0 else "tx_death_0"
		"win_seq":
			var idx: int = mini(5, int((2.6 - state_t) * 2.5))
			return "tx_death_%d" % idx
		"taunt_open":
			if phase == 3:
				return "tx_taunt_c_%d" % (int(t * 10.0) % 8)
			elif phase == 2:
				return "tx_taunt_b_%d" % (int(t * 8.0) % 8)
			return "tx_idle_%d" % (int(t * 7.0) % 3)
		"swoop_dive", "mirror_swoop":
			return "tx_fly_%d" % (int(t * 14.0) % 4) if sub_step == 1 else "tx_chase_%d" % (int(t * 14.0) % 2)
		"propeller_drop", "tail_whip_fan", "spiral_eyes":
			return "tx_loop_%d" % (int(t * 18.0) % 5)
		"fake_blink", "predator_feint":
			return "tx_lunge_%d" % (int(t * 12.0) % 4) if sub_step >= 1 else "tx_taunt_a_1"
		"crouch_ambush":
			return "tx_taunt_c_%d" % (int(t * 12.0) % 4) if sub_step >= 1 else "tx_taunt_b_0"
		"void_cross_slash":
			return "tx_death_5"
		"twin_phantoms", "triple_phantom_rush":
			return "tx_taunt_b_%d" % (int(t * 10.0) % 4) if sub_step == 0 else "tx_lunge_%d" % (int(t * 14.0) % 4)
		"blood_rain", "blood_geyser", "eruption_prison":
			return "tx_taunt_c_3" if int(t * 8.0) % 2 == 0 else "tx_taunt_a_4"
		"spike_erupt", "shadow_spike_wave":
			return "tx_jump_%d" % (int(t * 8.0) % 2)
		"helix_orbs", "twin_tail_boomerang":
			return "tx_taunt_a_4"
		"flower_barrage", "eyeball_storm":
			return "tx_death_4" if int(t * 10.0) % 2 == 0 else "tx_idle_2"
		"exec_fade":
			var p: float = 1.0 - clampf(state_t / 1.45, 0.0, 1.0)
			if p < 0.35:
				return "tx_taunt_a_0"
			elif p < 0.7:
				return "tx_taunt_a_1"
			return "tx_taunt_a_3"
		"exec_creep":
			var p2: float = 1.0 - clampf(state_t / 1.55, 0.0, 1.0)
			if p2 < 0.45:
				return "tx_phantom_fade"
			return "tx_taunt_b_0"
		"exec_snap":
			return "tx_lunge_2" if not exec_snap_done else "tx_taunt_c_3"
		"exec_rip_toss":
			return "tx_lunge_3" if state_t > 1.45 else "tx_taunt_c_0"
		"exec_collapse":
			return "tx_taunt_c_%d" % (int(t * 10.0) % 8)
		_:
			return "tx_idle_%d" % (int(t * 6.0) % 3)


func _draw_spr(k: String, pos: Vector2, flip_h: bool = false, sc: float = 1.0, mod: Color = Color.WHITE, rot: float = 0.0) -> void:
	if not tex.has(k):
		return
	var im: Texture2D = tex[k]
	var sz: Vector2 = im.get_size() * sc
	var sx_dir: float = -1.0 if flip_h else 1.0
	draw_set_transform(pos * base_xf_zoom + base_xf_offs, rot, Vector2(sx_dir * base_xf_zoom, base_xf_zoom))
	draw_texture_rect(im, Rect2(-sz * 0.5, sz), false, mod)
	draw_set_transform(base_xf_offs, 0.0, Vector2(base_xf_zoom, base_xf_zoom))


func _draw_txt_overlay(pos: Vector2, text: String, align: int, width: float, fsize: int, col: Color) -> void:
	fx_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
	fx_overlay.draw_string(ThemeDB.fallback_font, pos * 2.0, text, align, width * 2.0, fsize * 2, col)
	fx_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
	var shake_v: Vector2 = Vector2(randf_range(-shake_amt, shake_amt), randf_range(-shake_amt, shake_amt))
	if tx_state.begins_with("exec_") and cinema_zoom > 1.001:
		base_xf_zoom = cinema_zoom
		base_xf_offs = Vector2(W * 0.5, H * 0.5) - cinema_focus * cinema_zoom + shake_v
	else:
		base_xf_zoom = 1.0
		base_xf_offs = shake_v
	draw_set_transform(base_xf_offs, 0.0, Vector2(base_xf_zoom, base_xf_zoom))

	# --- Special Background from sprite_randomness_1 sheet ---
	draw_rect(Rect2(-32, -32, W + 64, H + 64), Color(0.08, 0.01, 0.02, 1.0))
	if tex.has("tx_bg_blood"):
		var bg_tint: Color = Color(1.0, 0.90, 0.90, 1.0)
		if phase == 2:
			bg_tint = Color(1.0, 0.65, 0.68, 1.0)
		elif phase >= 3:
			bg_tint = Color(1.0, 0.42, 0.46, 1.0)
		if last_life_active:
			var hb: float = 0.5 + 0.5 * sin(t * 7.0)
			bg_tint = Color(0.68 + hb * 0.16, 0.42, 0.42, 1.0)
		draw_texture_rect(tex["tx_bg_blood"], Rect2(0, 14, W, 248), false, bg_tint)

	# Animated boiling blood shimmer bands over the ocean horizon
	var ocean_pulse: float = 0.16 + 0.08 * sin(t * 3.5)
	for ri in range(5):
		var ry: float = 198.0 + float(ri) * 11.0
		var rx: float = fmod(bg_blood_scroll * (1.0 + float(ri) * 0.25), 96.0) - 96.0
		while rx < W:
			draw_rect(Rect2(rx, ry, 42.0, 2.0), Color(0.95, 0.12, 0.16, ocean_pulse))
			rx += 96.0

	# Dead grey palm trees at arena flanks
	if tex.has("tx_palm_1"):
		draw_texture_rect(tex["tx_palm_1"], Rect2(-10, 102, 71, 156), false, Color(0.85, 0.85, 0.88, 0.96))
	if tex.has("tx_palm_0"):
		draw_texture_rect(tex["tx_palm_0"], Rect2(514, 156, 71, 100), false, Color(0.85, 0.85, 0.88, 0.96))

	# Dead grey eyeball flowers whose pupils track the hero!
	for fl in FLOWERS:
		var fk: String = str(fl["k"])
		var fx: float = float(fl["x"])
		var fy: float = float(fl["y"])
		if tex.has(fk):
			var fim: Texture2D = tex[fk]
			var fw: float = float(fim.get_width())
			var fh: float = float(fim.get_height())
			var fm: Color = Color(1.0, 0.45 + 0.55 * (1.0 - flower_glow), 0.45 + 0.55 * (1.0 - flower_glow), 1.0)
			draw_texture_rect(fim, Rect2(fx - fw * 0.5, fy - fh, fw, fh), false, fm)
			if bool(fl["eye"]):
				var eye_c: Vector2 = Vector2(fx, fy - fh + (13.0 if fh < 60.0 else 18.0))
				var look: Vector2 = (flower_eye_target - eye_c).normalized() * 2.5
				var pcol: Color = Color(1.0, 0.08, 0.14, 0.95) if (flower_glow > 0.15 or last_life_active or phase >= 3) else Color(0.08, 0.02, 0.04, 0.95)
				draw_circle(eye_c + look, 2.2, pcol)

	# Ground built from grey checkerboard edge of tx_spikes.png + blood rim
	draw_rect(Rect2(0, FLOOR_Y, W, 68), Color(0.11, 0.08, 0.10, 1.0))
	for gx in range(0, 576, 24):
		for gy in range(0, 3):
			var is_dark: bool = ((gx / 24) + gy) % 2 == 0
			draw_rect(Rect2(float(gx), FLOOR_Y + float(gy) * 14.0, 24.0, 14.0), Color(0.06, 0.05, 0.06, 1.0) if is_dark else Color(0.24, 0.22, 0.24, 1.0))
	draw_rect(Rect2(0, FLOOR_Y, W, 3), Color(0.86, 0.12, 0.18, 0.95))

	# Platforms
	var plat_list: Array[Rect2] = [Rect2(68, 187, 88, 10), Rect2(420, 187, 88, 10)]
	if phase >= 2:
		plat_list.append(Rect2(244, 143, 88, 10))
	for pr in plat_list:
		draw_rect(pr, Color(0.18, 0.16, 0.20, 1.0))
		draw_rect(Rect2(pr.position.x, pr.position.y, pr.size.x, 2.5), Color(0.82, 0.22, 0.26, 0.95))

	# Blood geysers (Sega Genesis tiled boiling blood column + danger warning + splash crown)
	for gy in geysers:
		var gxx: float = float(gy["x"])
		var gw: float = float(gy["w"])
		if float(gy["warn"]) > 0.0:
			var wf: String = "tx_fx_warn_col_%d" % (int(t * 14.0) % 2)
			if tex.has(wf):
				var wy: float = 42.0 + fmod(t * 95.0, 48.0) - 48.0
				while wy < FLOOR_Y:
					draw_texture_rect(tex[wf], Rect2(gxx - gw * 0.5, wy, gw, 48.0), false, Color(1.0, 1.0, 1.0, 0.75))
					wy += 48.0
		else:
			var gf: String = "tx_fx_geyser_col_%d" % (int(t * 18.0) % 3)
			if tex.has(gf):
				var gy_off: float = fmod(t * 210.0, 48.0)
				var cy_g: float = FLOOR_Y - 48.0 + gy_off
				while cy_g > 32.0:
					var top_y: float = maxf(42.0, cy_g)
					var bot_y: float = minf(FLOOR_Y, cy_g + 48.0)
					if bot_y > top_y:
						draw_texture_rect(tex[gf], Rect2(gxx - 18.0, top_y, 36.0, bot_y - top_y), false, Color.WHITE)
					cy_g -= 48.0
			var bf: String = "tx_fx_geyser_base_%d" % (int(t * 16.0) % 2)
			if tex.has(bf):
				draw_texture_rect(tex[bf], Rect2(gxx - 22.0, FLOOR_Y - 18.0, 44.0, 20.0), false, Color.WHITE)

	# Void cross beams (Phase 3 — Sega Genesis crackling beam strip)
	for bm in beams:
		var bp: Vector2 = bm["p"]
		var ang: float = float(bm["ang"])
		var p_a: Vector2 = bp - Vector2.from_angle(ang) * 420.0
		var p_b: Vector2 = bp + Vector2.from_angle(ang) * 420.0
		if float(bm["warn"]) > 0.0:
			draw_line(p_a, p_b, Color(1.0, 0.24, 0.26, 0.48 + 0.42 * sin(t * 30.0)), 2.5)
		else:
			var bmk: String = "tx_fx_beam_red_%d" % (int(t * 22.0) % 2)
			if tex.has(bmk):
				for seg in range(-8, 9):
					var sc_pos: Vector2 = bp + Vector2.from_angle(ang) * (float(seg) * 46.0)
					_draw_spr(bmk, sc_pos, false, 1.0, Color.WHITE, ang)
			else:
				draw_line(p_a, p_b, Color(1.0, 0.12, 0.16, 0.88), 14.0)
				draw_line(p_a, p_b, Color(1.0, 0.92, 0.88, 0.95), 5.0)

	# Grey spikes from sprite_randomness_1 sheet + Genesis danger warning!
	for spk in spikes:
		var sx: float = float(spk["x"])
		if float(spk["warn"]) > 0.0:
			var swf: String = "tx_fx_warn_col_%d" % (int(t * 14.0) % 2)
			if tex.has(swf):
				draw_texture_rect(tex[swf], Rect2(sx - 18.0, FLOOR_Y - 48.0, 36.0, 48.0), false, Color(1.0, 1.0, 1.0, 0.82))
		elif tex.has("tx_spikes"):
			var sh: float = float(spk["h"])
			draw_texture_rect_region(tex["tx_spikes"], Rect2(sx - 18.0, FLOOR_Y - sh, 36.0, sh), Rect2(0, 0, 36, 36))

	# Ground shockwaves (Sega Genesis flame-crest wave sprite!)
	for sw in shockwaves:
		var swk: String = "tx_fx_shockwave_%d" % (int(t * 18.0) % 3)
		if tex.has(swk):
			_draw_spr(swk, Vector2(sw.x, FLOOR_Y - 12.0), sw.y < 0.0, 1.15, Color.WHITE)
		else:
			draw_circle(Vector2(sw.x, FLOOR_Y - 8.0), 12.0, Color(1.0, 0.18, 0.22, 0.65))

	# Phantoms & Afterimages
	for af in afterimages:
		var af_mod: Color = Color(0.85, 0.85, 0.9, float(af["a"])) if bool(af["grey"]) else Color(1.0, 0.45, 0.22, float(af["a"]))
		_draw_spr(str(af["sname"]), af["p"], float(af["dir"]) > 0.0, 1.0, af_mod)
	for ph in phantoms:
		var ph_a: float = clampf(float(ph["life"]) / float(ph["max_life"]), 0.0, 1.0) * float(ph["a"])
		_draw_spr(str(ph["sname"]), ph["p"], float(ph["dir"]) > 0.0, 1.0, Color(1.0, 1.0, 1.0, ph_a))

	# Projectiles (all Genesis pixel sprites!)
	for pr in projs:
		var pp: Vector2 = pr["p"]
		var pk: String = str(pr["kind"])
		if pk == "tail" and tex.has("tx_tail_proj"):
			_draw_spr("tx_tail_proj", pp, false, 1.25, Color.WHITE, float(pr["rot"]))
		elif pk == "drop":
			var dk: String = "tx_fx_blood_drop_%d" % (int(t * 14.0) % 2)
			_draw_spr(dk, pp, false, 1.15, Color.WHITE)
		elif pk == "seed":
			var sdk: String = "tx_fx_seed_%d" % (int(t * 16.0) % 3)
			_draw_spr(sdk, pp, false, 1.1, Color.WHITE, float(pr["rot"]) * 0.25)
		else:
			var obk: String = "tx_fx_orb_%d" % (int(t * 16.0) % 3)
			_draw_spr(obk, pp, false, 1.15, Color.WHITE)

	# --- Cutscene vs Normal Boss & Hero Rendering ---
	if exec_puddle_a > 0.02 and tx_state.begins_with("exec_"):
		_draw_spr("tx_fx_blood_puddle", Vector2(exec_hero_pos.x, FLOOR_Y - 2.0), false, 1.15, Color(1.0, 1.0, 1.0, exec_puddle_a))

	if tx_state.begins_with("exec_"):
		if tx_state == "exec_rip_toss" or tx_state == "exec_collapse":
			# Headless body tumbles and falls completely off the bottom of the screen!
			if exec_body_pos.y < H + 64.0:
				_draw_spr("hero_dec_body", exec_body_pos, exec_hero_facing < 0.0, 1.0, Color.WHITE, exec_body_rot)
			# Detached head spins wildly across the screen and flies off the edge!
			if exec_head_pos.x > -48.0 and exec_head_pos.x < W + 48.0 and exec_head_pos.y < H + 48.0:
				_draw_spr("hero_dec_head", exec_head_pos, exec_hero_facing < 0.0, 1.05, Color.WHITE, exec_head_rot)
		else:
			var hk: String = "hero_sad_sit_%d" % (int(t * 2.5) % 2)
			var hy_off: float = 0.0
			if tx_state == "exec_snap" and exec_snap_done:
				hk = "hero_hurt"
				hy_off = -3.0
			_draw_spr(hk, exec_hero_pos + Vector2(0.0, hy_off), exec_hero_facing < 0.0, 1.0, Color.WHITE, exec_hero_rot if tx_state == "exec_snap" else 0.0)
		# Creeping / snapping / laughing Tails.exe behind the hero!
		if exec_tails_a > 0.02:
			var tk: String = _get_tails_sprite()
			var tmod: Color = Color(1.0, 1.0, 1.0, exec_tails_a)
			if tx_state == "exec_creep":
				tmod = Color(0.85, 0.85, 0.90, exec_tails_a)
			_draw_spr(tk, exec_tails_pos, tx_dir > 0.0, 1.05, tmod)
			if tx_state == "exec_creep":
				var efk: String = "tx_fx_eye_flash_%d" % (int(t * 10.0) % 2)
				_draw_spr(efk, exec_tails_pos + Vector2(tx_dir * 4.0, -9.0), false, 1.05, Color(1.0, 1.0, 1.0, exec_tails_a))
		# Genesis bone-crack starburst right at the neck on snap!
		if tx_state == "exec_snap" and exec_snap_done and exec_snap_flash > 0.05:
			var np: Vector2 = exec_hero_pos + Vector2(0.0, -8.0)
			var bck: String = "tx_fx_bone_crack_%d" % (0 if exec_snap_flash > 0.5 else 1)
			_draw_spr(bck, np, false, 1.35, Color(1.0, 1.0, 1.0, exec_snap_flash))
	else:
		# Aim reticle warning before swoop_dive or predator_feint
		if (tx_state == "swoop_dive" and sub_step == 0) or (tx_state == "predator_feint" and sub_step == 1):
			var rk: String = "exe_fx_reticle_%d" % (int(t * 10.0) % 2)
			if tex.has(rk) and hero:
				_draw_spr(rk, hero.global_position, false, 1.0, Color(1.0, 0.3, 0.3, 0.85))
		if tx_state == "propeller_drop" and sub_step == 0:
			var pwk: String = "tx_fx_warn_col_%d" % (int(t * 14.0) % 2)
			if tex.has(pwk):
				var pwy: float = tx_pos.y + 12.0
				while pwy < FLOOR_Y:
					draw_texture_rect(tex[pwk], Rect2(tx_pos.x - 16.0, pwy, 32.0, minf(48.0, FLOOR_Y - pwy)), false, Color(1.0, 1.0, 1.0, 0.65))
					pwy += 48.0

		# Flower eye flare during flower_barrage / eyeball_storm
		if flower_glow > 0.15:
			var fgk: String = "tx_fx_eye_flash_%d" % (int(t * 12.0) % 2)
			for fl2 in FLOWERS:
				var fy2: float = float(fl2["y"]) - (56.0 if str(fl2["k"]) in ["tx_flower_0", "tx_flower_2"] else 38.0)
				_draw_spr(fgk, Vector2(float(fl2["x"]), fy2), false, 0.9, Color(1.0, 1.0, 1.0, flower_glow))

		# Boss sprite + Genesis propeller vortex / eye flare
		if tx_alpha > 0.02 and (end_screen != "win"):
			if tx_state in ["propeller_drop", "tail_whip_fan", "spiral_eyes", "swoop_dive"]:
				var vk: String = "tx_fx_vortex_%d" % (int(t * 18.0) % 2)
				_draw_spr(vk, tx_pos + Vector2(0.0, 14.0), false, 1.0, Color(1.0, 1.0, 1.0, 0.85 * tx_alpha))
			var b_mod: Color = Color(1.0, 1.0, 1.0, tx_alpha)
			if vulnerable:
				var vp: float = 0.72 + 0.28 * sin(t * 18.0)
				b_mod = Color(1.0, vp, vp, tx_alpha)
				var r_idle: String = "tx_fx_ring_blast_%d" % (int(t * 10.0) % 3)
				_draw_spr(r_idle, tx_pos, false, 1.05, Color(1.0, 0.88, 0.35, 0.55 * vp))
			if tx_state == "hurt":
				b_mod = Color(1.0, 0.35, 0.35, 1.0)
			_draw_spr(_get_tails_sprite(), tx_pos, tx_dir > 0.0, 1.0, b_mod)
			if tx_state in ["swoop_dive", "mirror_swoop", "fake_blink", "crouch_ambush", "predator_feint", "triple_phantom_rush"] and sub_step >= 1:
				var lsk: String = "tx_fx_slash_%d" % (int(t * 16.0) % 3)
				_draw_spr(lsk, tx_pos + Vector2(tx_dir * 16.0, 0.0), tx_dir < 0.0, 1.05, Color(1.0, 1.0, 1.0, 0.85))
			if tx_state == "win_seq":
				draw_rect(Rect2(tx_pos.x - 10, 0, 20, FLOOR_Y), Color(1.0, 0.94, 0.78, 0.45 + 0.35 * sin(t * 32.0)))

	# Genesis blast rings, slashes, blood bursts, mist & sparks
	for br in blast_rings:
		var prog_br: float = 1.0 - clampf(float(br["life"]) / float(br["max_life"]), 0.0, 1.0)
		var rbf: int = mini(2, int(prog_br * 3.0))
		var rbk: String = "tx_fx_ring_blast_%d" % rbf
		if tex.has(rbk):
			_draw_spr(rbk, br["p"], false, maxf(0.4, float(br["r"]) / 18.0), Color(1.0, 1.0, 1.0, 1.0 - prog_br))
	for sl in slashes:
		var psl: float = 1.0 - clampf(float(sl["life"]) / float(sl["max_life"]), 0.0, 1.0)
		var slk: String = "tx_fx_slash_%d" % mini(2, int(psl * 3.0))
		_draw_spr(slk, sl["p"], bool(sl["flip"]), float(sl["sc"]), Color(1.0, 1.0, 1.0, 1.0 - psl * 0.7), float(sl["rot"]))
	for bst in bursts:
		var pbst: float = 1.0 - clampf(float(bst["life"]) / float(bst["max_life"]), 0.0, 1.0)
		var bsk: String = "tx_fx_blood_burst_%d" % mini(2, int(pbst * 3.0))
		_draw_spr(bsk, bst["p"], false, float(bst["sc"]), Color(1.0, 1.0, 1.0, 1.0 - pbst * 0.35))
	for m in mist:
		var mk: String = "exe_fx_mist_%d" % int(m["f"])
		var ma: float = clampf(float(m["life"]) / float(m["max_life"]), 0.0, 1.0)
		if tex.has(mk):
			_draw_spr(mk, m["p"], false, float(m["sz"]) / 28.0, Color(1.0, 0.28, 0.32, ma * 0.85), float(m["rot"]))
	for sp in sparks:
		draw_rect(Rect2((sp["p"] as Vector2) - Vector2(2, 2), Vector2(4, 4)), sp["col"])

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_fx_overlay() -> void:
	if not fx_overlay:
		return

	# Special Last-Life Effect: Monochrome Eclipse (desaturated grey-crimson nightmare + VHS tear + ash!)
	if last_life_active:
		var hb: float = 0.5 + 0.5 * sin(t * 6.5)
		fx_overlay.draw_rect(Rect2(0, 0, W, H), Color(0.14, 0.14, 0.16, 0.36))
		# Thick VHS scanlines
		var sy: float = 0.0
		while sy < H:
			fx_overlay.draw_rect(Rect2(0, sy, W, 1.0), Color(0.0, 0.0, 0.0, 0.24))
			sy += 3.0
		# Erratic horizontal grey/red tear slices
		if randf() < 0.32:
			var ty: float = randf_range(24.0, H - 30.0)
			fx_overlay.draw_rect(Rect2(0, ty, W, randf_range(2.0, 7.0)), Color(0.85, 0.85, 0.90, 0.18))
		# Crimson heartbeat border rim
		var vc: Color = Color(0.75, 0.05, 0.10, 0.32 + hb * 0.22)
		fx_overlay.draw_rect(Rect2(0, 0, W, 22), vc)
		fx_overlay.draw_rect(Rect2(0, H - 22, W, 22), vc)
		fx_overlay.draw_rect(Rect2(0, 0, 26, H), vc)
		fx_overlay.draw_rect(Rect2(W - 26, 0, 26, H), vc)
		# Floating grey ash
		for a in ash:
			var sz: float = float(a["sz"])
			fx_overlay.draw_rect(Rect2(a["p"], Vector2(sz, sz)), Color(0.86, 0.86, 0.90, float(a["a"])))
		# Ghostly phantom blink in far corner
		if sin(t * 2.1) > 0.92 and tex.has("tx_phantom_fade"):
			var gx: float = 48.0 if int(t) % 2 == 0 else 528.0
			fx_overlay.draw_texture_rect(tex["tx_phantom_fade"], Rect2(gx - 24, 178, 48, 48), false, Color(1, 1, 1, 0.24))

	if glitch_t > 0.0:
		for _gi in range(5):
			var gy: float = randf_range(0.0, H)
			fx_overlay.draw_rect(Rect2(0, gy, W, randf_range(2.0, 10.0)), Color(0.95, 0.22, 0.26, 0.22))

	if flash_a > 0.01:
		fx_overlay.draw_rect(Rect2(0, 0, W, H), Color(flash_col.r, flash_col.g, flash_col.b, flash_a))

	if exec_snap_flash > 0.02:
		fx_overlay.draw_rect(Rect2(0, 0, W, H), Color(1.0, 0.16, 0.18, exec_snap_flash * 0.72))

	# Letterbox bars & subtitles for cinematic death / win
	if cinema_bar > 0.01:
		var bh: float = 42.0 * cinema_bar
		fx_overlay.draw_rect(Rect2(0, 0, W, bh), Color.BLACK)
		fx_overlay.draw_rect(Rect2(0, H - bh, W, bh), Color.BLACK)
	if cinema_sub != "" and end_screen == "":
		_draw_txt_overlay(Vector2(0, H - 18), cinema_sub, HORIZONTAL_ALIGNMENT_CENTER, W, 13, Color(1.0, 0.88, 0.88, 1.0))

	if cinema_fade > 0.01:
		fx_overlay.draw_rect(Rect2(0, 0, W, H), Color(0.0, 0.0, 0.0, cinema_fade))

	if end_screen == "win":
		fx_overlay.draw_rect(Rect2(0, 0, W, H), Color(0.06, 0.04, 0.02, 0.72))
		_draw_txt_overlay(Vector2(0, 118), "TAILS.EXE УНИЧТОЖЕН!", HORIZONTAL_ALIGNMENT_CENTER, W, 24, Color(1.0, 0.82, 0.28, 1.0))
		_draw_txt_overlay(Vector2(0, 152), "Кровавое море затихло. Все 3 фазы пройдены!", HORIZONTAL_ALIGNMENT_CENTER, W, 12, Color.WHITE)
		_draw_txt_overlay(Vector2(0, 210), "R — реванш   •   ESC — в Dev Room", HORIZONTAL_ALIGNMENT_CENTER, W, 11, Color(0.85, 0.90, 1.0, 1.0))
	elif end_screen == "gameover":
		fx_overlay.draw_rect(Rect2(0, 0, W, H), Color(0.04, 0.0, 0.01, 0.88))
		_draw_txt_overlay(Vector2(0, 112), "ШЕЯ СЛОМАНА", HORIZONTAL_ALIGNMENT_CENTER, W, 26, Color(1.0, 0.16, 0.22, 1.0))
		_draw_txt_overlay(Vector2(0, 148), "Голова улетела в темноту, а тело поглотило море...", HORIZONTAL_ALIGNMENT_CENTER, W, 12, Color(0.92, 0.86, 0.86, 1.0))
		_draw_txt_overlay(Vector2(0, 210), "R / ENTER — ещё раз   •   ESC — в Dev Room", HORIZONTAL_ALIGNMENT_CENTER, W, 11, Color(0.85, 0.88, 0.95, 1.0))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if tx_state == "exec_video":
			if event.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER]:
				_finish_go_video()
			return
		if event.keycode == KEY_ESCAPE:
			_on_menu_pressed()
		elif end_screen != "" and event.keycode in [KEY_R, KEY_ENTER, KEY_SPACE]:
			GameManager.go_to_tails_exe_arena(GameManager.return_to_dev)


func _on_menu_pressed() -> void:
	AudioManager.stop_bgm()
	AudioManager.play_sfx("click")
	if GameManager.return_to_dev:
		GameManager.go_to_dev_room()
	else:
		GameManager.go_to_menu()
