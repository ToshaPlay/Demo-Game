extends Node2D

const MAX_HP := 6
const SPIKE_X0 := 498.0
const SPIKE_X1 := 566.0
const SPIKE_TARGET := Vector2(534.0, 246.0)
const TAUNT_SEQ := ["exe_grin_0", "exe_grin_1", "exe_laugh_0", "exe_laugh_1"]

@onready var hero: CharacterBody2D = $Hero
@onready var top_bar: Control = $UI/TopBar
@onready var boss_bar: Control = $UI/BossBar
@onready var hp_bar: ProgressBar = $UI/BossBar/VBox/HP
@onready var status_label: Label = $UI/BossBar/VBox/Status
@onready var hp_ring: TextureRect = $UI/TopBar/HBox/HpRing
@onready var lives_label: Label = $UI/TopBar/HBox/LivesLabel
@onready var popup_label: Label = $UI/PopupLabel

var tex: Dictionary = {}
var exe_pos: Vector2 = Vector2(420.0, 210.0)
var exe_vel: Vector2 = Vector2.ZERO
var exe_dir: float = -1.0
var exe_hp: int = MAX_HP
var hardmode: bool = false
var max_hp: int = MAX_HP
var god_mode: bool = false
var arena_realm: String = "main" # main | void_ring
var realm_timer: float = 0.0
var god_beams: Array[Dictionary] = [] # p, ang, warn, life
var god_mist: Array[Dictionary] = [] # p, v, sz, rot, rv, life, max_life, f
var god_mist_cd: float = 0.0
var god_fire_t: float = 0.0
var god_wave_i: int = 0
var heal_ring: Dictionary = {"active": false, "p": Vector2(288.0, 126.0), "bob": 0.0}
var plat_mid_col: CollisionShape2D
var god_exec_hero_pos: Vector2 = Vector2(288.0, 224.0)
var hm_win_ring_y: float = 40.0
var hm_win_dawn_a: float = 0.0
var hm_win_exe_a: float = 1.0
var hm_win_hero_pos: Vector2 = Vector2(156.0, 240.0)
var hm_win_shards: Array[Dictionary] = []
var hm_win_fx_t: float = 0.0
# appear | chase | stalk | feint_blink | lunge_warn | lunge | double_lunge_warn | double_lunge | ring_barrage | storm | god_* | laugh | hurt | dead | grab_fly_in | grab_* | spike_impact | god_exec_* | hm_win_*
var exe_state: String = "appear"
var state_t: float = 1.0
var cycle: int = 0
var dash_left: int = 0
var hit_invuln: float = 0.0
var last_attack: String = ""
var stalk_bolt_cd: float = 0.0
var feint_next: String = ""
var t: float = 0.0
var popup_t: float = 0.0
var shockwaves: Array[Vector2] = [] # x, vx
var bolts: Array[Vector2] = [] # x, timer (<=0.5 strike!)
var orbs: Array[Dictionary] = [] # p, v, life
var afterimages: Array[Dictionary] = [] # p, dir, sname, a
var flash_a: float = 0.0
var grab_hero_pos: Vector2 = Vector2.ZERO
var grab_exe_start: Vector2 = Vector2.ZERO
var grab_fly_p: float = 0.0
var grab_fly_dur: float = 0.44
var grab_taunt_base: Vector2 = Vector2.ZERO
var throw_sfx_played: bool = false
var throw_start: Vector2 = Vector2.ZERO
var throw_p: float = 0.0
var shake_amt: float = 0.0
var impact_sparks: Array[Dictionary] = []
var lights_out: bool = false
var lights_alpha: float = 0.0
var lights_announced: bool = false
var phantoms: Array[Dictionary] = [] # p, dir, s, sc, a, life, max_life
var phantom_cd: float = 0.14
var fake_lives: Array[Dictionary] = [] # p, life, bob
var fake_life_cd: float = 2.6
var blast_rings: Array[Dictionary] = [] # p, r, max_r, life, max_life, col
var cinema_bar: float = 0.0
var cinema_fade: float = 0.0
var cinema_zoom: float = 1.0
var cinema_sub: String = ""
var secret_hero_pos: Vector2 = Vector2(288.0, 240.0)
var secret_zeike_pos: Vector2 = Vector2(288.0, 152.0)
var secret_orange_y: float = 84.0
var secret_orange_vy: float = 0.0
var secret_orange_hit: bool = false
var secret_static_a: float = 0.0
var orange_sparks: Array[Dictionary] = []
var embers: Array[Dictionary] = []
var hit_stop_t: float = 0.0
var glitch_t: float = 0.0
var bar_shattered: bool = false
var bar_shards: Array[Dictionary] = []
var static_t: float = 0.0
var static_overlay: Node2D
var dark_overlay: Node2D
var hero_glow_node: Node2D


func _ready() -> void:
	GameManager.is_playing = true
	GameManager.is_intro = false
	GameManager.is_dying = false
	GameManager.is_game_over = false
	GameManager.level_finished = false
	GameManager.exe_defeat_grab_pending = false
	throw_sfx_played = false
	last_attack = ""
	feint_next = ""
	stalk_bolt_cd = 0.0
	GameManager.health = GameManager.MAX_HEALTH
	GameManager.lives = GameManager.debug_lives_override if GameManager.debug_lives_override > 0 else maxi(GameManager.lives, GameManager.START_LIVES)
	GameManager.respawn_pos = Vector2(96.0, 232.0)
	hardmode = GameManager.exe_hardmode
	max_hp = 10 if hardmode else MAX_HP
	exe_hp = max_hp
	god_mode = false
	arena_realm = "main"
	god_beams.clear()
	heal_ring = {"active": false, "p": Vector2(288.0, 126.0), "bob": 0.0}
	var pm := StaticBody2D.new()
	pm.position = Vector2(288.0, 153.0)
	pm.collision_layer = 1
	pm.collision_mask = 0
	var ps := RectangleShape2D.new()
	ps.size = Vector2(88.0, 10.0)
	plat_mid_col = CollisionShape2D.new()
	plat_mid_col.shape = ps
	plat_mid_col.one_way_collision = true
	plat_mid_col.disabled = true
	pm.add_child(plat_mid_col)
	add_child(pm)
	var title_lbl := $UI/TopBar/HBox/Title as Label
	if title_lbl:
		title_lbl.text = "SONIC.EXE 2" if hardmode else "SONIC.EXE"
		title_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.28, 1.0) if hardmode else Color(1.0, 0.25, 0.32, 1.0))
	_update_exe_music()
	if hero and hero.has_method("configure_camera"):
		hero.visible = true
		hero.controls_locked = false
		hero.configure_camera(576, 324)
	for n in [
		"exe_cloud", "exe_idle_0", "exe_idle_1", "exe_appear_0", "exe_appear_1", "exe_appear_2",
		"exe_chase_0", "exe_chase_1", "exe_lunge_0", "exe_lunge_1",
		"exe_laugh_0", "exe_laugh_1", "exe_grin_0", "exe_grin_1",
		"exe_taunt_0", "exe_taunt_1", "exe_taunt_2",
		"hero_grabbed", "hero_ko", "hp_ring_0", "hp_ring_1", "hp_ring_2", "hp_ring_3", "hp_ring_exe",
		"exe_bg_sky", "exe_bg_cave1", "exe_bg_cave2", "exe_bg_cave3",
		"exe_ground_tile", "exe_plat_tile", "exe_pillar_tile",
		"exe_curtain_top", "exe_curtain_side",
		"exe_body_0", "exe_body_1", "exe_body_2", "exe_body_3",
		"exe_body_4", "exe_body_5", "exe_body_6", "exe_body_7",
		"exe_body_8", "exe_body_9", "exe_body_10", "exe_body_11",
		"exe_blood_0", "exe_blood_1", "exe_blood_2", "exe_blood_3",
		"exe_spikes", "exe_orb_0", "exe_orb_1", "exe_orb_2",
		"exe_wave_0", "exe_wave_1", "exe_bolt_warn", "exe_bolt_0", "exe_bolt_1",
		"exe_grab_hold_0", "exe_grab_hold_1", "exe_throw", "power_1up",
		"exe_twitch_0", "exe_twitch_1", "exe_twitch_2",
		"hero_victory_0", "hero_victory_1", "hero_taunt_0", "hero_idle_0",
		"hero_panic_idle_0", "hero_panic_idle_1", "hero_panic_idle_2", "hero_panic_idle_3",
		"zeike_idle_0", "zeike_idle_1", "zeike_hold", "zeike_drop", "giant_orange",
		"exe_fx_blast_red_0", "exe_fx_blast_red_1", "exe_fx_blast_red_2",
		"exe_fx_blast_gold_0", "exe_fx_blast_gold_1", "exe_fx_blast_gold_2",
		"exe_fx_spark_red_0", "exe_fx_spark_red_1",
		"exe_fx_spark_gold_0", "exe_fx_spark_gold_1",
		"exe_fx_ember_0", "exe_fx_ember_1",
		"exe_fx_slash_0", "exe_fx_slash_1",
		"exe_fx_arc_red_0", "exe_fx_arc_red_1",
		"exe_fx_arc_gold_0", "exe_fx_arc_gold_1",
		"exe_fx_halo_gold_0", "exe_fx_halo_gold_1",
		"exe_fx_sigil_0", "exe_fx_sigil_1",
		"exe_fx_reticle_0", "exe_fx_reticle_1",
		"exe_fx_beam_gold_0", "exe_fx_beam_gold_1",
		"exe_fx_aura_laugh_0", "exe_fx_aura_laugh_1",
		"exe_fx_crater", "exe_fx_heal_aura", "exe_fx_dawn_ring", "exe_fx_crack_overlay",
		"exe_fx_mist_0", "exe_fx_mist_1", "exe_fx_mist_2",
	]:
		var p := "res://Assets/Sprites/%s.png" % n
		if ResourceLoader.exists(p):
			tex[n] = load(p)

	# Darkness layer drawn ABOVE arena & floors, BELOW glowing Hero & Sonic.exe during Last Life!
	dark_overlay = Node2D.new()
	dark_overlay.z_index = 4
	dark_overlay.draw.connect(_draw_last_life_layer)
	add_child(dark_overlay)

	# Sudden CRT static burst + cinematic letterbox overlay pinned to viewport!
	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 10
	add_child(fx_layer)
	static_overlay = Node2D.new()
	static_overlay.scale = Vector2(2.0, 2.0)
	static_overlay.draw.connect(_draw_static_overlay)
	fx_layer.add_child(static_overlay)

	if hero:
		hero.z_index = 8
		hero_glow_node = Node2D.new()
		hero_glow_node.z_index = -1
		hero_glow_node.draw.connect(_draw_hero_glow)
		hero.add_child(hero_glow_node)

	hp_bar.max_value = max_hp
	hp_bar.value = exe_hp
	if boss_bar:
		boss_bar.visible = true
	if top_bar:
		top_bar.visible = true
		top_bar.modulate.a = 1.0
	bar_shattered = false
	bar_shards.clear()
	if popup_label:
		popup_label.visible = false
		popup_label.text = ""
	if status_label:
		status_label.visible = false
		status_label.text = ""
	for _e in range(30):
		embers.append({
			"p": Vector2(randf_range(0.0, 576.0), randf_range(0.0, 260.0)),
			"vy": randf_range(-42.0, -14.0),
			"vx": randf_range(-12.0, 12.0),
			"sz": randf_range(1.5, 3.2),
			"ph": randf() * TAU,
		})
	_refresh_hud()


func _start_grab_sequence() -> void:
	GameManager.exe_defeat_grab_pending = false
	GameManager.is_dying = false
	GameManager.health = 0
	GameManager.lives = 0
	GameManager.hud_updated.emit()
	throw_sfx_played = false
	if boss_bar:
		boss_bar.visible = false
	shockwaves.clear()
	bolts.clear()
	orbs.clear()
	god_beams.clear()
	god_mist.clear()
	god_mist_cd = 0.0
	afterimages.clear()
	fake_lives.clear()
	phantoms.clear()
	cinema_bar = 0.0
	cinema_fade = 0.0
	cinema_zoom = 1.0
	if arena_realm == "void_ring":
		_exit_void_ring_realm()
	# Keep the hero frozen RIGHT WHERE THEY STAND while Sonic.exe flies in to grab them!
	if hero:
		grab_hero_pos = Vector2(clampf(hero.global_position.x, 42.0, 466.0), clampf(hero.global_position.y, 92.0, 240.0))
		hero.global_position = grab_hero_pos
		hero.velocity = Vector2.ZERO
		hero.controls_locked = true
		hero.visible = true
	else:
		grab_hero_pos = Vector2(200.0, 224.0)
	AudioManager.stop_bgm()
	AudioManager.stop_all_sfx()
	grab_exe_start = exe_pos
	grab_fly_p = 0.0
	var target_grab := grab_hero_pos + Vector2(-24.0 if exe_pos.x < grab_hero_pos.x else 24.0, -4.0)
	var dist := grab_exe_start.distance_to(target_grab)
	grab_fly_dur = clampf(dist / 540.0, 0.28, 0.56)
	exe_dir = 1.0 if grab_hero_pos.x >= exe_pos.x else -1.0
	exe_state = "grab_fly_in"
	state_t = grab_fly_dur
	cinema_sub = "ТЫ ОСМЕЛИЛСЯ БРОСИТЬ ВЫЗОВ БОГУ..." if god_mode else "СТОЙ НА МЕСТЕ..."
	static_t = 0.34 if god_mode else 0.18
	flash_a = 0.65 if god_mode else 0.42
	AudioManager.play_sfx("exe_static" if god_mode else "exe_teleport", 0.72 if god_mode else 1.18)
	_show_popup("ОН ЛЕТИТ ЗА ТОБОЙ!", Color(1.0, 0.25, 0.30, 1.0))


func _spawn_afterimage(sname: String) -> void:
	afterimages.append({"p": exe_pos, "dir": exe_dir, "s": sname, "a": 0.62})


func _spawn_ring_barrage() -> void:
	if not hero:
		return
	exe_pos = Vector2(clampf(288.0 + (120.0 if hero.global_position.x < 288.0 else -120.0), 80.0, 470.0), 96.0)
	var base_dir := (hero.global_position - exe_pos).normalized()
	var base_ang := base_dir.angle()
	for i in range(-2, 3):
		var ang := base_ang + float(i) * 0.21
		orbs.append({
			"p": exe_pos,
			"v": Vector2.RIGHT.rotated(ang) * 245.0,
			"life": 3.0,
		})
	AudioManager.play_sfx("exe_teleport", 1.28)
	blast_rings.append({"p": exe_pos, "r": 8.0, "max_r": 76.0, "life": 0.34, "max_life": 0.34, "col": Color(1.0, 0.24, 0.38, 0.92)})
	for _rk in range(12):
		impact_sparks.append({
			"p": exe_pos,
			"v": Vector2.RIGHT.rotated(randf_range(0.0, TAU)) * randf_range(95.0, 210.0),
			"life": randf_range(0.24, 0.48),
		})
	_show_popup("КРОВАВЫЙ ЗАЛП!", Color(1.0, 0.30, 0.42, 1.0))


func _process(delta: float) -> void:
	t += delta
	if flash_a > 0.0:
		flash_a = maxf(0.0, flash_a - delta * 2.4)
	if shake_amt > 0.0:
		shake_amt = maxf(0.0, shake_amt - delta * 22.0)
	if static_t > 0.0:
		static_t = maxf(0.0, static_t - delta)
	if glitch_t > 0.0:
		glitch_t = maxf(0.0, glitch_t - delta)
	if hit_invuln > 0.0:
		hit_invuln = maxf(0.0, hit_invuln - delta)
	if hit_stop_t > 0.0:
		hit_stop_t = maxf(0.0, hit_stop_t - delta)
		if dark_overlay:
			dark_overlay.queue_redraw()
		if static_overlay:
			static_overlay.queue_redraw()
		return
	popup_label.visible = false

	# Update crumbling Boss HP Bar shards
	for i in range(bar_shards.size() - 1, -1, -1):
		var sh: Dictionary = bar_shards[i]
		var sp_pos: Vector2 = sh["p"]
		var sp_vel: Vector2 = sh["v"]
		sp_pos += sp_vel * delta
		sp_vel.y += 460.0 * delta
		sh["p"] = sp_pos
		sh["v"] = sp_vel
		sh["rot"] = float(sh["rot"]) + float(sh["rv"]) * delta
		sh["life"] = float(sh["life"]) - delta
		if float(sh["life"]) <= 0.0:
			bar_shards.remove_at(i)

	# Keep top/bottom HUD clear during cinematic letterbox cutscenes
	if top_bar:
		var hide_top := exe_state.begins_with("secret_") or exe_state.begins_with("grab_") or exe_state == "spike_impact" or exe_state.begins_with("god_exec_") or exe_state.begins_with("hm_win_")
		top_bar.modulate.a = maxf(0.0, top_bar.modulate.a - delta * 3.8) if hide_top else minf(1.0, top_bar.modulate.a + delta * 4.0)
		top_bar.visible = top_bar.modulate.a > 0.01

	# Rising ambient hellfire embers / ash
	var e_spd := 1.65 if exe_hp <= 3 else 1.0
	for em in embers:
		var ep: Vector2 = em["p"]
		ep.y += float(em["vy"]) * e_spd * delta
		ep.x += (float(em["vx"]) + sin(t * 2.4 + float(em["ph"])) * 10.0) * delta
		if ep.y < -6.0:
			ep = Vector2(randf_range(0.0, 576.0), 264.0)
		if ep.x < -6.0:
			ep.x = 582.0
		elif ep.x > 582.0:
			ep.x = -6.0
		em["p"] = ep

	# Fade afterimages
	for i in range(afterimages.size() - 1, -1, -1):
		afterimages[i]["a"] = float(afterimages[i]["a"]) - delta * 2.4
		if float(afterimages[i]["a"]) <= 0.0:
			afterimages.remove_at(i)

	# Update spike impact sparks
	for i in range(impact_sparks.size() - 1, -1, -1):
		var sp: Dictionary = impact_sparks[i]
		var ip_pos: Vector2 = sp["p"]
		var ip_vel: Vector2 = sp["v"]
		ip_pos += ip_vel * delta
		ip_vel.y += 420.0 * delta
		sp["p"] = ip_pos
		sp["v"] = ip_vel
		sp["life"] = float(sp["life"]) - delta
		if float(sp["life"]) <= 0.0:
			impact_sparks.remove_at(i)

	# Last Life Blackout transition + frequent harmless translucent fake Sonic.exe hallucinations!
	lights_out = (GameManager.lives == 1) and not exe_state.begins_with("secret_") and not exe_state.begins_with("hm_win_") and not exe_state.begins_with("god_exec_")
	if exe_state.begins_with("secret_") or exe_state.begins_with("hm_win_"):
		lights_alpha = lerpf(lights_alpha, 0.30, minf(1.0, delta * 3.0))
		phantoms.clear()
		fake_lives.clear()
	elif lights_out:
		lights_alpha = minf(0.955, lights_alpha + delta * 2.1)
		if not lights_announced:
			lights_announced = true
			AudioManager.play_sfx("lamp_off")
			_show_popup("ПОСЛЕДНЯЯ ЖИЗНЬ! СВЕТ ПОГАС...", Color(1.0, 0.28, 0.38, 1.0))
		phantom_cd -= delta
		if phantom_cd <= 0.0:
			phantom_cd = randf_range(0.11, 0.29)
			var poses := ["exe_grin_0", "exe_grin_1", "exe_laugh_0", "exe_laugh_1", "exe_taunt_0", "exe_taunt_1", "exe_taunt_2", "exe_idle_0", "exe_chase_0"]
			var cnt := randi_range(2, 4)
			for _k in range(cnt):
				var lf := randf_range(0.10, 0.24)
				phantoms.append({
					"p": Vector2(randf_range(34.0, 542.0), randf_range(58.0, 240.0)),
					"dir": -1.0 if randf() < 0.5 else 1.0,
					"s": poses[randi() % poses.size()],
					"sc": randf_range(0.95, 1.65),
					"a": randf_range(0.08, 0.22),
					"life": lf,
					"max_life": lf,
				})
		# Fake 1UP life traps during Last Life (explode & knock back hard — ZERO damage!)
		fake_life_cd -= delta
		if fake_life_cd <= 0.0 and fake_lives.size() < 2 and not exe_state.begins_with("grab_") and exe_state != "spike_impact" and exe_state != "dead":
			fake_life_cd = randf_range(3.8, 6.0)
			var spots := [Vector2(116, 166), Vector2(446, 166), Vector2(190, 232), Vector2(310, 232), Vector2(390, 232)]
			var sp: Vector2 = spots[randi() % spots.size()]
			fake_lives.append({"p": sp, "life": 5.5, "bob": randf() * TAU})
	else:
		lights_alpha = maxf(0.0, lights_alpha - delta * 2.5)
		phantoms.clear()
		fake_lives.clear()

	for i in range(phantoms.size() - 1, -1, -1):
		phantoms[i]["life"] -= delta
		if phantoms[i]["life"] <= 0.0:
			phantoms.remove_at(i)

	for i in range(blast_rings.size() - 1, -1, -1):
		var br: Dictionary = blast_rings[i]
		br["life"] -= delta
		var p_norm: float = 1.0 - clampf(float(br["life"]) / maxf(0.01, float(br["max_life"])), 0.0, 1.0)
		br["r"] = lerpf(6.0, float(br["max_r"]), p_norm)
		if br["life"] <= 0.0:
			blast_rings.remove_at(i)

	for i in range(fake_lives.size() - 1, -1, -1):
		var fl: Dictionary = fake_lives[i]
		fl["life"] -= delta
		fl["bob"] += delta * 5.2
		if fl["life"] <= 0.0:
			fake_lives.remove_at(i)
		elif hero and not bool(hero.get("dying")) and not GameManager.is_dying and not exe_state.begins_with("grab_") and exe_state != "spike_impact" and exe_state != "dead":
			if hero.global_position.distance_to(fl["p"]) < 24.0:
				var fpos: Vector2 = fl["p"]
				var push_dir := -1.0 if hero.global_position.x < fpos.x else 1.0
				hero.velocity = Vector2(push_dir * 340.0, -310.0)
				shake_amt = maxf(shake_amt, 8.0)
				flash_a = maxf(flash_a, 0.55)
				AudioManager.play_sfx("exe_static")
				AudioManager.play_sfx("exe_laugh", 1.08)
				blast_rings.append({"p": fpos, "r": 6.0, "max_r": 76.0, "life": 0.42, "max_life": 0.42, "col": Color(1.0, 0.25, 0.35, 0.95)})
				for _k in range(22):
					impact_sparks.append({
						"p": fpos,
						"v": Vector2(randf_range(-210.0, 210.0), randf_range(-260.0, 40.0)),
						"life": randf_range(0.32, 0.65),
					})
				_show_popup("ОБМАНКА! ХА-ХА!", Color(0.48, 1.0, 0.58, 1.0))
				fake_lives.remove_at(i)

	_refresh_hud()
	if hero_glow_node:
		hero_glow_node.queue_redraw()
	if dark_overlay:
		dark_overlay.queue_redraw()
	if static_overlay:
		static_overlay.queue_redraw()
	if not hero:
		return

	# Intercept final defeat so Sonic.exe grabs us & throws us onto the spikes (or God-Mode execution)!
	if (GameManager.exe_defeat_grab_pending or GameManager.lives <= 0) and not exe_state.begins_with("grab_") and exe_state != "spike_impact" and exe_state != "dead" and not exe_state.begins_with("secret_") and not exe_state.begins_with("god_exec_") and not exe_state.begins_with("hm_win_"):
		_start_grab_sequence()

	# Special Phase 3 ("Режим Бога") Execution Death Cutscene!
	if exe_state.begins_with("god_exec_"):
		state_t -= delta
		cinema_bar = minf(36.0, cinema_bar + delta * 110.0)
		for i in range(god_mist.size() - 1, -1, -1):
			var mp: Dictionary = god_mist[i]
			var mp_pos: Vector2 = mp["p"]
			var mp_vel: Vector2 = mp["v"]
			mp_pos += mp_vel * delta
			mp_pos.x += sin(t * 4.2 + float(mp["ph"])) * 16.0 * delta
			mp_vel *= (1.0 - minf(1.0, delta * 1.15))
			mp_vel.y -= 18.0 * delta
			mp["p"] = mp_pos
			mp["v"] = mp_vel
			mp["rot"] = float(mp["rot"]) + float(mp["rv"]) * delta
			mp["sz"] = float(mp["sz"]) + delta * 24.0
			mp["life"] = float(mp["life"]) - delta
			if float(mp["life"]) <= 0.0:
				god_mist.remove_at(i)
		var cam_g: Camera2D = (hero.get_node_or_null("Camera2D") as Camera2D) if hero else null
		if cam_g:
			cam_g.global_position = Vector2(288.0, 166.0)
			cam_g.zoom = Vector2(2.0 * cinema_zoom, 2.0 * cinema_zoom)
		match exe_state:
			"god_exec_rise":
				cinema_zoom = minf(1.24, cinema_zoom + delta * 0.22)
				god_exec_hero_pos = god_exec_hero_pos.lerp(Vector2(288.0, 188.0), minf(1.0, delta * 3.2))
				if state_t <= 0.0:
					exe_state = "god_exec_sigil"
					state_t = 1.55
					cinema_sub = "ТВОЯ ДУША ПРИНАДЛЕЖИТ ПУСТОТЕ."
					shake_amt = 6.0
					AudioManager.play_sfx("exe_laugh", 0.76)
					AudioManager.play_sfx("lightning", 0.80)
			"god_exec_sigil":
				cinema_zoom = minf(1.34, cinema_zoom + delta * 0.08)
				shake_amt = maxf(shake_amt, 4.5 + (1.55 - maxf(0.0, state_t)) * 3.5)
				if state_t <= 0.0:
					exe_state = "god_exec_smite"
					state_t = 1.65
					flash_a = 1.75
					shake_amt = 17.0
					cinema_sub = "ИСПЕПЕЛЁН. НИ ПРАХА, НИ СЛЕДА."
					var vap_origin: Vector2 = god_exec_hero_pos
					god_exec_hero_pos = Vector2(288.0, 210.0)
					god_mist.clear()
					god_mist_cd = 0.05
					blast_rings.append({"p": vap_origin, "r": 12.0, "max_r": 200.0, "life": 0.65, "max_life": 0.65, "col": Color(1.0, 1.0, 1.0, 0.98)})
					blast_rings.append({"p": vap_origin, "r": 8.0, "max_r": 170.0, "life": 0.58, "max_life": 0.58, "col": Color(1.0, 0.16, 0.28, 0.98)})
					blast_rings.append({"p": vap_origin, "r": 6.0, "max_r": 140.0, "life": 0.52, "max_life": 0.52, "col": Color(1.0, 0.82, 0.24, 0.98)})
					# Vaporize hero into swirling crimson mist clouds!
					for _mk in range(38):
						var ang_m: float = randf_range(0.0, TAU)
						var spd_m: float = randf_range(18.0, 175.0)
						var m_life: float = randf_range(1.15, 2.35)
						god_mist.append({
							"p": vap_origin + Vector2(randf_range(-16.0, 16.0), randf_range(-20.0, 16.0)),
							"v": Vector2(cos(ang_m) * spd_m, sin(ang_m) * spd_m * 0.85 - randf_range(18.0, 68.0)),
							"sz": randf_range(18.0, 38.0),
							"rot": randf_range(0.0, TAU),
							"rv": randf_range(-1.8, 1.8),
							"ph": randf_range(0.0, TAU),
							"life": m_life,
							"max_life": m_life,
							"f": randi() % 3,
						})
					for _gk in range(56):
						impact_sparks.append({
							"p": vap_origin + Vector2(randf_range(-16.0, 16.0), randf_range(-20.0, 12.0)),
							"v": Vector2(randf_range(-300.0, 300.0), randf_range(-320.0, 140.0)),
							"life": randf_range(0.55, 1.35),
						})
					AudioManager.play_sfx("death_spikes")
					AudioManager.play_sfx("boss_defeat")
					AudioManager.play_sfx("exe_static")
			"god_exec_smite":
				cinema_zoom = maxf(1.14, cinema_zoom - delta * 0.20)
				god_mist_cd -= delta
				if god_mist_cd <= 0.0:
					god_mist_cd = 0.08
					var w_life: float = randf_range(0.95, 1.65)
					god_mist.append({
						"p": Vector2(288.0 + randf_range(-28.0, 28.0), 232.0 + randf_range(-14.0, 6.0)),
						"v": Vector2(randf_range(-30.0, 30.0), randf_range(-58.0, -24.0)),
						"sz": randf_range(18.0, 32.0),
						"rot": randf_range(0.0, TAU),
						"rv": randf_range(-1.4, 1.4),
						"ph": randf_range(0.0, TAU),
						"life": w_life,
						"max_life": w_life,
						"f": randi() % 3,
					})
				if state_t <= 0.0:
					exe_state = "god_exec_fade"
					state_t = 0.95
			"god_exec_fade":
				cinema_fade = minf(1.0, cinema_fade + delta * 1.18)
				if state_t <= 0.0:
					AudioManager.stop_all_sfx()
					GameManager.go_to_exe_gameover(true)
					return
		queue_redraw()
		return

	# New Hardmode Godfall Victory Cutscene!
	if exe_state.begins_with("hm_win_"):
		state_t -= delta
		hm_win_fx_t += delta
		cinema_bar = minf(34.0, cinema_bar + delta * 105.0)
		var cam_w: Camera2D = (hero.get_node_or_null("Camera2D") as Camera2D) if hero else null
		if cam_w:
			cam_w.global_position = Vector2(288.0, 164.0)
			cam_w.zoom = Vector2(2.0 * cinema_zoom, 2.0 * cinema_zoom)
		for i in range(hm_win_shards.size() - 1, -1, -1):
			var sh: Dictionary = hm_win_shards[i]
			var ws_pos: Vector2 = sh["p"]
			var ws_vel: Vector2 = sh["v"]
			ws_pos += ws_vel * delta
			ws_vel.y += (120.0 if exe_state in ["hm_win_ascend", "hm_win_dawn"] else 280.0) * delta
			sh["p"] = ws_pos
			sh["v"] = ws_vel
			sh["rot"] = float(sh["rot"]) + float(sh["rv"]) * delta
			sh["life"] = float(sh["life"]) - delta
			if float(sh["life"]) <= 0.0:
				hm_win_shards.remove_at(i)
		match exe_state:
			"hm_win_crack":
				cinema_zoom = minf(1.18, cinema_zoom + delta * 0.14)
				exe_pos = Vector2(372.0 + sin(t * 48.0) * 5.0, 162.0 + cos(t * 38.0) * 3.0)
				shake_amt = maxf(shake_amt, 4.0)
				if state_t <= 0.0:
					exe_state = "hm_win_shatter"
					state_t = 1.85
					flash_a = 1.45
					shake_amt = 15.0
					cinema_sub = "Я ВЕРНУСЬ... ИЗ САМОЙ... ПУСТОТЫ..."
					blast_rings.append({"p": exe_pos, "r": 12.0, "max_r": 240.0, "life": 0.85, "max_life": 0.85, "col": Color(1.0, 0.90, 0.42, 0.98)})
					blast_rings.append({"p": exe_pos, "r": 8.0, "max_r": 195.0, "life": 0.72, "max_life": 0.72, "col": Color(1.0, 1.0, 1.0, 0.98)})
					blast_rings.append({"p": exe_pos, "r": 6.0, "max_r": 150.0, "life": 0.58, "max_life": 0.58, "col": Color(1.0, 0.22, 0.36, 0.98)})
					for _wk in range(64):
						var wcol := Color(1.0, 0.86, 0.28, 1.0) if (_wk % 3 != 0) else (Color(1.0, 0.22, 0.38, 1.0) if (_wk % 2 == 0) else Color(1.0, 1.0, 1.0, 1.0))
						hm_win_shards.append({
							"p": exe_pos + Vector2(randf_range(-16.0, 16.0), randf_range(-20.0, 20.0)),
							"v": Vector2(randf_range(-260.0, 260.0), randf_range(-290.0, 60.0)),
							"sz": Vector2(randf_range(3.0, 8.0), randf_range(3.0, 8.0)),
							"rot": randf_range(0.0, TAU),
							"rv": randf_range(-10.0, 10.0),
							"col": wcol,
							"life": randf_range(0.85, 1.75),
							"max_life": 1.75,
						})
					AudioManager.play_sfx("boss_defeat")
					AudioManager.play_sfx("lightning", 1.35)
					AudioManager.play_sfx("exe_teleport", 0.60)
			"hm_win_shatter":
				hm_win_exe_a = maxf(0.0, hm_win_exe_a - delta * 0.62)
				exe_pos.y -= delta * 34.0
				cinema_zoom = maxf(1.04, cinema_zoom - delta * 0.10)
				if state_t <= 0.0:
					exe_state = "hm_win_ascend"
					state_t = 2.10
					hm_win_ring_y = 42.0
					cinema_sub = "РЕЖИМ БОГА СВЕРГНУТ."
					AudioManager.play_sfx("powerup")
					AudioManager.play_bgm("ending_good")
			"hm_win_ascend":
				hm_win_ring_y = lerpf(hm_win_ring_y, 198.0, minf(1.0, delta * 2.2))
				hm_win_hero_pos = hm_win_hero_pos.lerp(Vector2(258.0, 240.0), minf(1.0, delta * 2.4))
				if state_t <= 0.0:
					exe_state = "hm_win_dawn"
					state_t = 2.55
					blast_rings.append({"p": Vector2(288.0, 198.0), "r": 10.0, "max_r": 210.0, "life": 0.90, "max_life": 0.90, "col": Color(0.42, 1.0, 0.72, 0.95)})
					for _pk in range(44):
						hm_win_shards.append({
							"p": Vector2(288.0 + randf_range(-20.0, 20.0), 198.0 + randf_range(-16.0, 16.0)),
							"v": Vector2(randf_range(-180.0, 180.0), randf_range(-220.0, -30.0)),
							"sz": Vector2(randf_range(3.0, 6.0), randf_range(3.0, 6.0)),
							"rot": randf_range(0.0, TAU),
							"rv": randf_range(-6.0, 6.0),
							"col": Color(1.0, 0.92, 0.48, 1.0) if (_pk % 2 == 0) else Color(0.48, 1.0, 0.74, 1.0),
							"life": randf_range(1.10, 2.20),
							"max_life": 2.20,
						})
			"hm_win_dawn":
				if state_t < 1.0:
					hm_win_dawn_a = minf(0.88, hm_win_dawn_a + delta * 0.92)
				if state_t <= 0.0:
					GameManager.go_to_exe_outro(true)
					return
		queue_redraw()
		return

	if exe_state.begins_with("secret_"):
		state_t -= delta
		cinema_bar = minf(32.0, cinema_bar + delta * 105.0)
		var cam: Camera2D = (hero.get_node_or_null("Camera2D") as Camera2D) if hero else null
		for i in range(orange_sparks.size() - 1, -1, -1):
			var sp: Dictionary = orange_sparks[i]
			var op_pos: Vector2 = sp["p"]
			var op_vel: Vector2 = sp["v"]
			op_pos += op_vel * delta
			op_vel.y += 420.0 * delta
			sp["p"] = op_pos
			sp["v"] = op_vel
			sp["life"] = float(sp["life"]) - delta
			if float(sp["life"]) <= 0.0:
				orange_sparks.remove_at(i)
		if cam:
			cam.global_position = Vector2(288.0, 162.0)
			cam.zoom = Vector2(2.0 * cinema_zoom, 2.0 * cinema_zoom)
		match exe_state:
			"secret_breath":
				cinema_zoom = minf(1.06, cinema_zoom + delta * 0.14)
				secret_hero_pos = secret_hero_pos.lerp(Vector2(288.0, 240.0), minf(1.0, delta * 3.8))
				if state_t <= 0.0:
					exe_state = "secret_zeike_appear"
					state_t = 1.65
					secret_orange_y = 84.0
					secret_orange_vy = 0.0
					secret_orange_hit = false
					cinema_sub = "...Что? Кто это там наверху?!"
					AudioManager.play_sfx("exe_teleport", 0.72)
					_show_popup("КТО ЭТО?!", Color(1.0, 0.78, 0.30, 1.0))
			"secret_zeike_appear":
				cinema_zoom = minf(1.06, cinema_zoom + delta * 0.06)
				if state_t <= 0.0:
					exe_state = "secret_orange_drop"
					state_t = 1.30
					cinema_sub = "ОЙ."
					_show_popup("БЕРЕГИСЬ!", Color(1.0, 0.60, 0.18, 1.0))
			"secret_orange_drop":
				if not secret_orange_hit:
					secret_orange_vy += 980.0 * delta
					secret_orange_y += secret_orange_vy * delta
					if secret_orange_y >= 224.0:
						secret_orange_y = 224.0
						secret_orange_hit = true
						flash_a = 1.15
						shake_amt = 15.0
						cinema_sub = "*ХРЯСЬ!*"
						cinema_zoom = 1.08
						AudioManager.play_sfx("orange_drop")
						blast_rings.append({"p": Vector2(288.0, 236.0), "r": 10.0, "max_r": 135.0, "life": 0.58, "max_life": 0.58, "col": Color(1.0, 0.62, 0.12, 0.98)})
						for _k in range(38):
							orange_sparks.append({
								"p": Vector2(288.0 + randf_range(-18.0, 18.0), 232.0 + randf_range(-10.0, 8.0)),
								"v": Vector2(randf_range(-240.0, 240.0), randf_range(-290.0, -45.0)),
								"life": randf_range(0.45, 1.05),
							})
				else:
					cinema_zoom = maxf(1.04, cinema_zoom - delta * 0.18)
				if state_t <= 0.0:
					exe_state = "secret_static"
					state_t = 1.30
					secret_static_a = 0.0
					cinema_sub = ""
					AudioManager.play_sfx("exe_static")
			"secret_static":
				secret_static_a = minf(1.0, secret_static_a + delta * 1.45)
				if state_t <= 0.0:
					GameManager.go_to_exe_secret_ending()
					return
		queue_redraw()
		return

	if exe_state.begins_with("grab_") or exe_state == "spike_impact":
		state_t -= delta
		cinema_bar = minf(38.0, cinema_bar + delta * 115.0)
		var cam: Camera2D = (hero.get_node_or_null("Camera2D") as Camera2D) if hero else null
		if cam:
			var focus: Vector2 = grab_hero_pos.lerp(exe_pos, 0.28) if exe_state in ["grab_fly_in", "grab_throw", "spike_impact"] else exe_pos + Vector2(10.0, -8.0)
			cam.global_position = focus
			cam.zoom = Vector2(2.0 * cinema_zoom, 2.0 * cinema_zoom)
		match exe_state:
			"grab_fly_in":
				grab_fly_p = minf(1.0, grab_fly_p + delta / maxf(0.12, grab_fly_dur))
				var ease_p: float = 1.0 - pow(1.0 - grab_fly_p, 2.4)
				var side_off: float = -24.0 if grab_exe_start.x < grab_hero_pos.x else 24.0
				var catch_pos := grab_hero_pos + Vector2(side_off, -4.0)
				exe_pos = grab_exe_start.lerp(catch_pos, ease_p) + Vector2(0.0, -18.0 * sin(grab_fly_p * PI))
				exe_dir = 1.0 if grab_hero_pos.x >= exe_pos.x else -1.0
				cinema_zoom = minf(1.26, cinema_zoom + delta * 0.52)
				if int(t * 28.0) % 2 == 0:
					_spawn_afterimage("exe_lunge_1")
				if grab_fly_p >= 1.0:
					# Catch moment: freeze-impact flash, hide live hero node & show grabbed sprite!
					exe_pos = catch_pos
					if hero:
						hero.visible = false
					flash_a = 0.72
					shake_amt = 6.5
					blast_rings.append({"p": grab_hero_pos, "r": 6.0, "max_r": 68.0, "life": 0.34, "max_life": 0.34, "col": Color(1.0, 0.22, 0.30, 0.95)})
					AudioManager.play_sfx("exe_hit", 0.92)
					if god_mode:
						exe_state = "god_exec_rise"
						state_t = 1.45
						god_exec_hero_pos = grab_hero_pos
						exe_pos = Vector2(288.0, 92.0)
						exe_dir = 1.0
						static_t = 0.45
						flash_a = 0.90
						AudioManager.play_sfx("exe_static")
						AudioManager.play_sfx("exe_teleport", 0.65)
					else:
						exe_state = "grab_approach"
						state_t = 0.30
						cinema_sub = "ПОПАЛСЯ!"
						_show_popup("ОН СХВАТИЛ ТЕБЯ!", Color(1.0, 0.25, 0.30, 1.0))
			"grab_approach":
				cinema_zoom = minf(1.38, cinema_zoom + delta * 1.1)
				grab_hero_pos = exe_pos + Vector2(24.0 * exe_dir, -3.0)
				if state_t <= 0.0:
					exe_state = "grab_taunt"
					state_t = 1.65
					grab_taunt_base = Vector2(clampf(exe_pos.x, 76.0, 392.0), minf(exe_pos.y, 224.0))
					cinema_sub = "ХА-ХА-ХА... ПРЯМО НА ШИПЫ!"
					AudioManager.play_sfx("exe_laugh")
					_show_popup("ХА-ХА-ХА! НА ШИПЫ!", Color(1.0, 0.22, 0.28, 1.0))
			"grab_taunt":
				exe_dir = 1.0
				exe_pos = exe_pos.lerp(grab_taunt_base, minf(1.0, delta * 3.8))
				cinema_zoom = minf(1.48, cinema_zoom + delta * 0.16)
				grab_hero_pos = exe_pos + Vector2(24.0, -3.0 + sin(t * 28.0) * 3.0)
				if state_t <= 0.0:
					exe_state = "grab_throw"
					state_t = 0.62
					throw_p = 0.0
					throw_start = grab_hero_pos
					cinema_sub = "ПРОЩАЙ."
					if not throw_sfx_played:
						throw_sfx_played = true
						AudioManager.play_sfx("death_fall", 1.15)
			"grab_throw":
				throw_p = minf(1.0, throw_p + delta / 0.62)
				cinema_zoom = maxf(1.12, cinema_zoom - delta * 0.65)
				var arc_y := -104.0 * sin(throw_p * PI)
				grab_hero_pos = throw_start.lerp(SPIKE_TARGET, throw_p) + Vector2(0.0, arc_y)
				if throw_p >= 1.0:
					exe_state = "spike_impact"
					state_t = 1.55
					grab_hero_pos = SPIKE_TARGET
					flash_a = 1.25
					shake_amt = 13.0
					cinema_sub = "КОНЕЦ ИГРЫ."
					blast_rings.append({"p": SPIKE_TARGET, "r": 8.0, "max_r": 120.0, "life": 0.55, "max_life": 0.55, "col": Color(1.0, 0.18, 0.28, 0.98)})
					AudioManager.stop_sfx("death_fall")
					AudioManager.play_sfx("death_spikes")
					_show_popup("ПРОИГРЫШ...", Color(1.0, 0.18, 0.22, 1.0))
					for _k in range(34):
						impact_sparks.append({
							"p": SPIKE_TARGET + Vector2(randf_range(-12.0, 12.0), randf_range(-6.0, 4.0)),
							"v": Vector2(randf_range(-210.0, 140.0), randf_range(-280.0, -40.0)),
							"life": randf_range(0.45, 1.05),
						})
			"spike_impact":
				if state_t < 0.75:
					cinema_fade = minf(1.0, cinema_fade + delta * 1.45)
				if state_t <= 0.0:
					AudioManager.stop_all_sfx()
					GameManager.go_to_exe_gameover()
					return
		queue_redraw()
		return

	if exe_state == "dead":
		state_t -= delta
		if state_t <= 0.0:
			if hardmode:
				exe_state = "hm_win_crack"
				state_t = 1.80
				hm_win_ring_y = 42.0
				hm_win_dawn_a = 0.0
				hm_win_exe_a = 1.0
				hm_win_hero_pos = Vector2(clampf(hero.global_position.x, 86.0, 220.0), 240.0)
				hm_win_shards.clear()
				hm_win_fx_t = 0.0
				phantoms.clear()
				fake_lives.clear()
				god_beams.clear()
				cinema_bar = 0.0
				cinema_zoom = 1.0
				cinema_sub = "НЕВОЗМОЖНО... МОЯ СИЛА... ТРЕЩИТ?!"
				hero.controls_locked = true
				hero.velocity = Vector2.ZERO
				hero.visible = false
				static_t = 0.55
				AudioManager.stop_bgm()
				AudioManager.play_sfx("exe_static")
				AudioManager.play_sfx("crumble")
			elif GameManager.lives == 1:
				exe_state = "secret_breath"
				state_t = 1.65
				secret_hero_pos = hero.global_position
				secret_zeike_pos = Vector2(288.0, 152.0)
				secret_orange_y = 84.0
				secret_orange_vy = 0.0
				secret_orange_hit = false
				secret_static_a = 0.0
				orange_sparks.clear()
				phantoms.clear()
				fake_lives.clear()
				cinema_bar = 0.0
				cinema_zoom = 1.0
				cinema_sub = "Фух... Наконец-то всё кончено..."
				hero.controls_locked = true
				hero.velocity = Vector2.ZERO
				hero.visible = false
				_show_popup("Фух...", Color(0.75, 0.92, 1.0, 1.0))
			else:
				GameManager.go_to_exe_outro()
		queue_redraw()
		return

	var p2 := hardmode or exe_hp <= 3
	var gm := hardmode and exe_hp <= 5
	var hero_is_dying: bool = bool(hero.get("dying")) or GameManager.is_dying
	god_mode = gm
	_update_exe_music()
	state_t -= delta
	exe_dir = -1.0 if hero.global_position.x < exe_pos.x else 1.0

	match exe_state:
		"appear":
			if state_t <= 0.0:
				var atk: String = _pick_next_attack(p2, gm)
				last_attack = atk
				match atk:
					"god_x_slash":
						exe_state = "god_x_slash"
						exe_pos = Vector2(288.0, 92.0)
						state_t = 1.25
						god_beams.clear()
						for ang_deg in [48.0, 90.0, 132.0]:
							god_beams.append({"p": exe_pos, "ang": deg_to_rad(ang_deg), "warn": 0.65, "life": 0.42})
						AudioManager.play_sfx("exe_teleport", 1.35)
					"god_meteor_rain":
						exe_state = "god_meteor_rain"
						exe_pos = Vector2(288.0, 68.0)
						state_t = 2.05
						god_fire_t = 0.05
						bolts = [
							Vector2(clampf(hero.global_position.x - 110.0, 48.0, 480.0), 1.25),
							Vector2(clampf(hero.global_position.x + 110.0, 48.0, 480.0), 1.50),
						]
						AudioManager.play_sfx("lightning", 1.15)
					"god_realm_shift":
						_enter_void_ring_realm()
					"god_spiral_nova":
						exe_state = "god_spiral_nova"
						exe_pos = Vector2(288.0, 165.0)
						state_t = 1.35
						god_fire_t = 0.12
						god_wave_i = 0
						AudioManager.play_sfx("exe_teleport", 1.45)
					"double_lunge_warn":
						dash_left = 2
						exe_state = "double_lunge_warn"
						exe_pos = Vector2(72.0 if hero.global_position.x > 288.0 else 468.0, 232.0)
						state_t = 0.36
						AudioManager.play_sfx("exe_teleport")
						_show_popup("ДВОЙНОЙ РЫВОК!", Color(1.0, 0.32, 0.42, 1.0))
					"ring_barrage":
						exe_state = "ring_barrage"
						state_t = 1.15
						_spawn_ring_barrage()
					"storm":
						exe_state = "storm"
						state_t = 1.45
						var lead_x: float = clampf(hero.global_position.x + hero.velocity.x * 0.18, 44.0, 480.0)
						bolts = [
							Vector2(clampf(lead_x - 105.0, 44.0, 480.0), 1.10),
							Vector2(lead_x, 1.24),
							Vector2(clampf(lead_x + 105.0, 44.0, 480.0), 1.38),
							Vector2(clampf(lead_x + 210.0, 44.0, 480.0), 1.52),
						]
						AudioManager.play_sfx("lightning")
						_show_popup("ШКВАЛ МОЛНИЙ!", Color(1.0, 0.25, 0.35, 1.0))
					"stalk":
						exe_state = "stalk"
						state_t = 1.35 if p2 else 1.75
						stalk_bolt_cd = 0.62 if p2 else 0.90
						exe_pos = Vector2(clampf(hero.global_position.x + (92.0 if hero.global_position.x < 288.0 else -92.0), 54.0, 466.0), 92.0)
						AudioManager.play_sfx("exe_teleport", 0.88)
					"feint_blink":
						exe_state = "feint_blink"
						state_t = 0.26 if p2 else 0.36
						feint_next = "ring_barrage" if (p2 and randf() < 0.45) else "lunge_warn"
						_spawn_afterimage("exe_grin_0")
						var behind_x: float = clampf(hero.global_position.x + (-96.0 if hero.velocity.x >= 0.0 else 96.0), 52.0, 468.0)
						exe_pos = Vector2(behind_x, 128.0 if feint_next == "lunge_warn" else 174.0)
						blast_rings.append({"p": exe_pos, "r": 5.0, "max_r": 42.0, "life": 0.22, "max_life": 0.22, "col": Color(1.0, 0.22, 0.32, 0.82)})
						AudioManager.play_sfx("exe_teleport", 1.36)
					"lunge_warn":
						exe_state = "lunge_warn"
						exe_pos = Vector2(clampf(hero.global_position.x + (175.0 if hero.global_position.x < 288.0 else -175.0), 56.0, 468.0), 92.0)
						state_t = 0.62 if p2 else 0.82
						AudioManager.play_sfx("exe_teleport")
					_:
						exe_state = "chase"
						state_t = 1.25 if p2 else 1.95
						exe_vel = Vector2(exe_dir * (240.0 if p2 else 160.0), 0.0)
		"stalk":
			var target_sx: float = clampf(hero.global_position.x + hero.velocity.x * 0.22 + sin(t * 4.8) * 58.0, 46.0, 472.0)
			exe_pos.x = lerpf(exe_pos.x, target_sx, minf(1.0, delta * (4.6 if p2 else 3.2)))
			exe_pos.y = lerpf(exe_pos.y, 92.0 + cos(t * 5.2) * 14.0, minf(1.0, delta * 3.8))
			if p2 and int(t * 16.0) % 3 == 0:
				_spawn_afterimage("exe_idle_0")
			stalk_bolt_cd -= delta
			if stalk_bolt_cd <= 0.0:
				stalk_bolt_cd = 99.0
				var bx: float = clampf(hero.global_position.x + hero.velocity.x * 0.25, 48.0, 476.0)
				bolts.append(Vector2(bx, 1.05))
				AudioManager.play_sfx("lightning", 1.18)
			if state_t <= 0.0:
				exe_state = "lunge_warn"
				state_t = 0.42 if p2 else 0.58
				AudioManager.play_sfx("exe_teleport", 1.22)
		"feint_blink":
			exe_pos.y += sin(t * 22.0) * 18.0 * delta
			if state_t <= 0.0:
				if feint_next == "ring_barrage":
					exe_state = "ring_barrage"
					state_t = 1.05
					_spawn_ring_barrage()
				else:
					exe_state = "lunge_warn"
					state_t = 0.34 if p2 else 0.48
					AudioManager.play_sfx("exe_teleport", 1.42)
		"chase":
			var lead_cx: float = clampf(hero.global_position.x + hero.velocity.x * 0.28, 40.0, 476.0)
			var c_dir: float = -1.0 if lead_cx < exe_pos.x else 1.0
			var target_y := clampf(hero.global_position.y - 10.0 + sin(t * 6.5) * 16.0, 102.0, 238.0)
			var burst: float = 1.26 if (absf(lead_cx - exe_pos.x) > 150.0 and p2) else 1.0
			exe_pos.x = clampf(exe_pos.x + c_dir * (232.0 if p2 else 124.0) * burst * delta, 36.0, 476.0)
			exe_pos.y = lerpf(exe_pos.y, target_y, delta * (6.6 if p2 else 3.6))
			if (p2 or burst > 1.0) and int(t * 24.0) % 2 == 0:
				_spawn_afterimage("exe_chase_%d" % (int(t * 16.0) % 2))
			if state_t <= 0.0:
				if p2 and absf(hero.global_position.x - exe_pos.x) < 120.0 and randf() < 0.45:
					exe_state = "ring_barrage"
					state_t = 1.05
					_spawn_ring_barrage()
				else:
					_enter_laugh(p2)
		"lunge_warn":
			if state_t <= 0.0:
				exe_state = "lunge"
				var pred_x: float = clampf(hero.global_position.x + hero.velocity.x * 0.16, 48.0, 468.0)
				var dir_v := (Vector2(pred_x, 238.0) - exe_pos).normalized()
				exe_vel = dir_v * (460.0 if p2 else 270.0)
				state_t = 0.88 if p2 else 1.08
				AudioManager.play_sfx("dropkick", 0.90 if p2 else 0.78)
		"lunge":
			exe_pos += exe_vel * delta
			exe_pos.x = clampf(exe_pos.x, 36.0, 476.0)
			if p2:
				_spawn_afterimage("exe_lunge_1")
			if exe_pos.y >= 238.0 or state_t <= 0.0:
				exe_pos.y = 238.0
				flash_a = 0.48
				shake_amt = 6.2
				AudioManager.play_sfx("crumble")
				blast_rings.append({"p": Vector2(exe_pos.x, 248.0), "r": 8.0, "max_r": 96.0 if p2 else 70.0, "life": 0.34, "max_life": 0.34, "col": Color(1.0, 0.28, 0.30, 0.94)})
				for _lk in range(16 if p2 else 10):
					impact_sparks.append({
						"p": Vector2(exe_pos.x + randf_range(-10.0, 10.0), 252.0),
						"v": Vector2(randf_range(-210.0, 210.0), randf_range(-220.0, -50.0)),
						"life": randf_range(0.25, 0.56),
					})
				var sw_spd := 235.0 if p2 else 118.0
				shockwaves.append(Vector2(exe_pos.x - 10.0, -sw_spd))
				shockwaves.append(Vector2(exe_pos.x + 10.0, sw_spd))
				_enter_laugh(p2)
		"double_lunge_warn":
			if state_t <= 0.0:
				exe_state = "double_lunge"
				exe_vel = Vector2((465.0 if hero.global_position.x >= exe_pos.x else -465.0), 0.0)
				exe_dir = signf(exe_vel.x)
				state_t = 0.62
				dash_left -= 1
				AudioManager.play_sfx("dropkick", 0.98)
		"double_lunge":
			exe_pos.x = clampf(exe_pos.x + exe_vel.x * delta, 36.0, 476.0)
			_spawn_afterimage("exe_lunge_1")
			if state_t <= 0.0 or exe_pos.x <= 40.0 or exe_pos.x >= 472.0:
				flash_a = 0.48
				shake_amt = maxf(shake_amt, 6.0)
				shockwaves.append(Vector2(exe_pos.x, -225.0 if exe_pos.x > 250.0 else 225.0))
				blast_rings.append({"p": exe_pos, "r": 6.0, "max_r": 78.0, "life": 0.30, "max_life": 0.30, "col": Color(1.0, 0.32, 0.44, 0.94)})
				for _dk in range(14):
					impact_sparks.append({
						"p": exe_pos,
						"v": Vector2(randf_range(-200.0, 200.0), randf_range(-220.0, 80.0)),
						"life": randf_range(0.24, 0.52),
					})
				AudioManager.play_sfx("crumble", 1.25)
				if dash_left > 0:
					exe_state = "double_lunge_warn"
					exe_pos = Vector2(468.0 if exe_pos.x < 250.0 else 64.0, 232.0)
					state_t = 0.30
					AudioManager.play_sfx("exe_teleport", 1.35)
				else:
					_enter_laugh(p2)
		"ring_barrage":
			exe_pos.x += sin(t * 9.0) * 65.0 * delta
			if state_t <= 0.0:
				_enter_laugh(p2)
		"storm":
			exe_pos.x += sin(t * 10.0) * 48.0 * delta
			if state_t <= 0.0:
				_enter_laugh(p2)
		"god_x_slash":
			if state_t <= 0.0:
				_enter_laugh(true)
		"god_meteor_rain":
			exe_pos.x = 288.0 + sin(t * 4.2) * 140.0
			god_fire_t -= delta
			if god_fire_t <= 0.0:
				god_fire_t = 0.24
				var mx := randf_range(44.0, 520.0)
				orbs.append({"p": Vector2(mx, 28.0), "v": Vector2(clampf((hero.global_position.x - mx) * 0.45, -120.0, 120.0), 210.0), "life": 2.4})
				AudioManager.play_sfx("exe_teleport", 1.55)
			if state_t <= 0.0:
				_enter_laugh(true)
		"god_spiral_nova":
			god_fire_t -= delta
			if god_fire_t <= 0.0 and god_wave_i < 2:
				var off := 0.314 if god_wave_i == 1 else 0.0
				for k in range(10):
					var ang := off + float(k) * (TAU / 10.0)
					orbs.append({"p": exe_pos, "v": Vector2.RIGHT.rotated(ang) * 185.0, "life": 3.0})
				god_wave_i += 1
				god_fire_t = 0.42
				shake_amt = maxf(shake_amt, 5.5)
				AudioManager.play_sfx("exe_teleport", 1.25 + 0.15 * float(god_wave_i))
			if state_t <= 0.0:
				_enter_laugh(true)
		"god_realm_shift":
			realm_timer -= delta
			exe_pos.x = 288.0 + sin(t * 2.2) * 165.0
			exe_pos.y = 88.0 + cos(t * 3.1) * 14.0
			god_fire_t -= delta
			if god_fire_t <= 0.0:
				god_fire_t = 0.92
				var from_l := randf() < 0.5
				var ry: float = 238.0 if randf() < 0.5 else 178.0
				orbs.append({"p": Vector2(20.0 if from_l else 556.0, ry), "v": Vector2(185.0 if from_l else -185.0, 0.0), "life": 3.4})
				AudioManager.play_sfx("exe_teleport", 1.35)
			if bool(heal_ring["active"]):
				heal_ring["bob"] = float(heal_ring["bob"]) + delta * 5.0
				if not hero_is_dying and hero.global_position.distance_to(heal_ring["p"]) < 26.0:
					heal_ring["active"] = false
					if GameManager.health < GameManager.MAX_HEALTH:
						GameManager.health += 1
						GameManager.hud_updated.emit()
					else:
						GameManager.add_score(250)
					AudioManager.play_sfx("powerup")
					flash_a = 0.45
					blast_rings.append({"p": heal_ring["p"], "r": 6.0, "max_r": 72.0, "life": 0.45, "max_life": 0.45, "col": Color(0.32, 1.0, 0.64, 0.98)})
					for _hk in range(16):
						impact_sparks.append({
							"p": heal_ring["p"],
							"v": Vector2(randf_range(-160.0, 160.0), randf_range(-180.0, 40.0)),
							"life": randf_range(0.3, 0.62),
						})
			if realm_timer <= 0.0:
				_exit_void_ring_realm()
				_enter_laugh(true)
		"laugh":
			exe_pos.y = lerpf(exe_pos.y, 224.0, delta * 4.5)
			if p2 and hero:
				var away_dir: float = -1.0 if hero.global_position.x >= exe_pos.x else 1.0
				exe_pos.x = clampf(exe_pos.x + away_dir * 32.0 * delta, 56.0, 464.0)
			if state_t <= 0.0:
				cycle += 1
				exe_state = "appear"
				exe_pos = Vector2(randf_range(86.0, 452.0), randf_range(116.0, 206.0))
				state_t = 0.32 if p2 else 0.64
				AudioManager.play_sfx("exe_teleport", 1.2 if p2 else 1.0)
		"hurt":
			if state_t <= 0.0:
				cycle += 1
				exe_state = "appear"
				exe_pos = Vector2(96.0 if hero.global_position.x > 288.0 else 452.0, 124.0)
				state_t = 0.38 if p2 else 0.62
				AudioManager.play_sfx("exe_teleport", 1.2 if p2 else 1.0)

	hero_is_dying = bool(hero.get("dying")) or GameManager.is_dying

	# Right-corner deadly spikes hurt hero if walked onto directly! (Disabled in Void Ring Healing Arena!)
	if arena_realm != "void_ring" and not hero_is_dying and hero.global_position.x > SPIKE_X0 - 4.0 and hero.global_position.y > 234.0:
		hero.apply_damage(SPIKE_TARGET.x, -220.0, "spikes")
		hero_is_dying = bool(hero.get("dying")) or GameManager.is_dying

	# Update God Mode diagonal/vertical laser beams
	for i in range(god_beams.size() - 1, -1, -1):
		var bm: Dictionary = god_beams[i]
		if float(bm["warn"]) > 0.0:
			bm["warn"] = float(bm["warn"]) - delta
			if float(bm["warn"]) <= 0.0:
				shake_amt = maxf(shake_amt, 7.5)
				flash_a = maxf(flash_a, 0.45)
				AudioManager.play_sfx("lightning", 1.32)
		else:
			bm["life"] = float(bm["life"]) - delta
			if not hero_is_dying:
				var p0: Vector2 = bm["p"]
				var dir_b := Vector2.RIGHT.rotated(float(bm["ang"]))
				var rel := hero.global_position - p0
				var proj := clampf(rel.dot(dir_b), 0.0, 520.0)
				if hero.global_position.distance_to(p0 + dir_b * proj) < 13.0:
					hero.apply_damage(p0.x, -210.0, "spikes")
					hero_is_dying = bool(hero.get("dying")) or GameManager.is_dying
			if float(bm["life"]) <= 0.0:
				god_beams.remove_at(i)

	# Update crimson barrage orbs
	for i in range(orbs.size() - 1, -1, -1):
		var ob: Dictionary = orbs[i]
		ob["p"] = ob["p"] + ob["v"] * delta
		ob["life"] -= delta
		if ob["life"] <= 0.0 or ob["p"].x < -16.0 or ob["p"].x > 592.0 or ob["p"].y > 320.0:
			orbs.remove_at(i)
		elif not hero_is_dying and hero.global_position.distance_to(ob["p"]) < 14.0:
			hero.apply_damage(ob["p"].x, -210.0, "enemy")
			hero_is_dying = bool(hero.get("dying")) or GameManager.is_dying
			orbs.remove_at(i)

	# Update ground shockwaves
	for i in range(shockwaves.size() - 1, -1, -1):
		var sw: Vector2 = shockwaves[i]
		sw.x += sw.y * delta
		shockwaves[i] = sw
		if sw.x < -16.0 or sw.x > 592.0:
			shockwaves.remove_at(i)
		elif not hero_is_dying and absf(hero.global_position.x - sw.x) < 13.0 and absf(hero.global_position.y - 246.0) < 16.0:
			hero.apply_damage(sw.x, -210.0, "enemy")
			hero_is_dying = bool(hero.get("dying")) or GameManager.is_dying

	# Update storm lightning bolts
	for i in range(bolts.size() - 1, -1, -1):
		var b: Vector2 = bolts[i]
		var prev_by: float = b.y
		b.y -= delta
		bolts[i] = b
		if prev_by > 0.5 and b.y <= 0.5:
			shake_amt = maxf(shake_amt, 5.2)
			flash_a = maxf(flash_a, 0.28)
			blast_rings.append({"p": Vector2(b.x, 250.0), "r": 6.0, "max_r": 64.0, "life": 0.28, "max_life": 0.28, "col": Color(1.0, 0.86, 0.42, 0.92)})
			for _bk in range(10):
				impact_sparks.append({
					"p": Vector2(b.x + randf_range(-8.0, 8.0), 252.0),
					"v": Vector2(randf_range(-165.0, 165.0), randf_range(-240.0, -50.0)),
					"life": randf_range(0.22, 0.48),
				})
		if not hero_is_dying and b.y <= 0.5 and b.y > 0.05:
			if absf(hero.global_position.x - b.x) < 18.0:
				hero.apply_damage(b.x, -220.0, "spikes")
				hero_is_dying = bool(hero.get("dying")) or GameManager.is_dying
		if b.y <= 0.0:
			bolts.remove_at(i)

	# Player vs Sonic.exe collision (VULNERABLE ONLY during "laugh" animated taunt! Never interact while hero is dying or boss is dead!)
	if exe_state != "dead" and not hero_is_dying and hit_invuln <= 0.0 and exe_pos.distance_to(hero.global_position) < 26.0:
		var is_dropkick: bool = float(hero.get("dropkick_timer")) > 0.0
		var is_stomp: bool = (hero.velocity.y >= -10.0 and (hero.global_position.y + 4.0) < exe_pos.y) or is_dropkick
		if exe_state == "laugh" and is_stomp:
			exe_hp -= 1
			hp_bar.value = exe_hp
			hit_invuln = 0.55
			if is_dropkick and hero.has_method("trigger_dropkick_recoil"):
				hero.trigger_dropkick_recoil(true)
			else:
				hero.bounce_from_stomp()
			flash_a = 0.95
			shake_amt = 8.5 if is_dropkick else 7.2
			hit_stop_t = 0.075 if is_dropkick else 0.055
			glitch_t = 0.24
			AudioManager.play_sfx("exe_hit")
			blast_rings.append({"p": exe_pos, "r": 8.0, "max_r": 96.0, "life": 0.40, "max_life": 0.40, "col": Color(1.0, 0.90, 0.35, 0.98)})
			for _k in range(18):
				impact_sparks.append({
					"p": exe_pos,
					"v": Vector2(randf_range(-240.0, 240.0), randf_range(-240.0, 140.0)),
					"life": randf_range(0.24, 0.56),
				})
			if exe_hp <= 0:
				exe_state = "dead"
				state_t = 1.65
				shockwaves.clear()
				bolts.clear()
				orbs.clear()
				god_beams.clear()
				afterimages.clear()
				if arena_realm == "void_ring":
					_exit_void_ring_realm()
				_shatter_boss_bar()
				blast_rings.append({"p": exe_pos, "r": 12.0, "max_r": 180.0, "life": 0.72, "max_life": 0.72, "col": Color(1.0, 0.25, 0.36, 0.98)})
				AudioManager.stop_bgm()
				AudioManager.play_sfx("boss_defeat")
			else:
				exe_state = "hurt"
				state_t = 0.36 if (hardmode and exe_hp <= 5) else (0.40 if (hardmode or exe_hp <= 3) else 0.55)
				if hardmode and exe_hp == 5:
					god_mode = true
					static_t = 0.85
					hit_stop_t = 0.14
					glitch_t = 0.80
					shake_amt = 13.0
					flash_a = 1.15
					blast_rings.append({"p": exe_pos, "r": 12.0, "max_r": 210.0, "life": 0.65, "max_life": 0.65, "col": Color(1.0, 0.82, 0.24, 0.98)})
					var tl := $UI/TopBar/HBox/Title as Label
					if tl:
						tl.text = "SONIC.EXE — РЕЖИМ БОГА"
						tl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42, 1.0))
					AudioManager.play_sfx("exe_static")
					AudioManager.play_sfx("lightning", 0.85)
					_update_exe_music()
				elif not hardmode and exe_hp == 3:
					static_t = 0.65
					hit_stop_t = 0.095
					glitch_t = 0.48
					shake_amt = 11.5
					AudioManager.play_sfx("exe_static")
					_update_exe_music()
		elif exe_state != "laugh" and is_stomp:
			if is_dropkick and hero.has_method("trigger_dropkick_recoil"):
				hero.trigger_dropkick_recoil(true)
			else:
				hero.bounce_from_stomp()
			hit_invuln = 0.45
			glitch_t = 0.14
			shake_amt = maxf(shake_amt, 4.0)
			blast_rings.append({"p": exe_pos, "r": 6.0, "max_r": 54.0, "life": 0.26, "max_life": 0.26, "col": Color(1.0, 0.24, 0.34, 0.9)})
			AudioManager.play_sfx("exe_deflect")
		elif exe_state != "appear":
			hero.apply_damage(exe_pos.x, -230.0, "enemy")

	queue_redraw()


func _enter_void_ring_realm() -> void:
	arena_realm = "void_ring"
	exe_state = "god_realm_shift"
	realm_timer = 6.5
	god_fire_t = 0.85
	static_t = 0.45
	flash_a = 0.95
	orbs.clear()
	shockwaves.clear()
	bolts.clear()
	god_beams.clear()
	heal_ring = {"active": true, "p": Vector2(288.0, 126.0), "bob": 0.0}
	if plat_mid_col:
		plat_mid_col.set_deferred("disabled", false)
	if hero:
		hero.global_position = Vector2(120.0, 170.0)
		hero.velocity = Vector2.ZERO
	AudioManager.play_sfx("exe_static")
	AudioManager.play_sfx("exe_teleport", 0.72)


func _exit_void_ring_realm() -> void:
	arena_realm = "main"
	orbs.clear()
	heal_ring["active"] = false
	static_t = 0.35
	flash_a = 0.65
	if plat_mid_col:
		plat_mid_col.set_deferred("disabled", true)
	AudioManager.play_sfx("exe_teleport", 1.1)


func _update_exe_music() -> void:
	# Priority: Last Life or God Mode (OVERTIME @ 0:25) > Phase 2 / Hardmode start (STRUGGLE) > Phase 1 (TIME OVER)
	if GameManager.lives == 1 or (hardmode and exe_hp <= 5):
		AudioManager.play_bgm("exe_last_life", 25.0)
	elif hardmode or exe_hp <= 3:
		AudioManager.play_bgm("exe_choke")
	else:
		AudioManager.play_bgm("exe_chase")


func _pick_next_attack(p2: bool, gm: bool) -> String:
	var pool: Array[String] = []
	if gm:
		pool = ["god_x_slash", "god_meteor_rain", "god_realm_shift", "god_spiral_nova", "feint_blink"]
	elif p2:
		pool = ["chase", "double_lunge_warn", "ring_barrage", "storm", "stalk", "feint_blink"]
	else:
		pool = ["chase", "stalk", "feint_blink", "lunge_warn"]
	pool.erase(last_attack)
	if hero:
		var dx: float = absf(hero.global_position.x - exe_pos.x)
		# Bias predatory choices based on where the hero plays!
		if hero.global_position.x > 372.0 and not gm:
			pool.append("double_lunge_warn" if p2 else "lunge_warn")
			pool.append("feint_blink")
		elif hero.global_position.y < 185.0 and p2 and not gm:
			pool.append("storm")
			pool.append("stalk")
		elif dx < 110.0:
			pool.append("feint_blink")
	return pool[randi() % pool.size()]


func _enter_laugh(p2: bool) -> void:
	exe_state = "laugh"
	state_t = 1.30 if (hardmode and exe_hp <= 5) else (1.55 if p2 else 2.35)
	AudioManager.play_sfx("exe_laugh")
	_show_popup("", Color.WHITE)


func _shatter_boss_bar() -> void:
	if bar_shattered:
		return
	bar_shattered = true
	if boss_bar:
		boss_bar.visible = false
	var palette := [
		Color(1.0, 0.18, 0.28, 1.0),
		Color(0.22, 0.16, 0.24, 1.0),
		Color(1.0, 0.88, 0.62, 1.0),
		Color(0.95, 0.95, 0.98, 1.0),
	]
	for _i in range(44):
		var max_lf := randf_range(0.75, 1.45)
		bar_shards.append({
			"p": Vector2(randf_range(168.0, 408.0), randf_range(296.0, 316.0)),
			"v": Vector2(randf_range(-130.0, 130.0), randf_range(-210.0, -35.0)),
			"sz": Vector2(randf_range(4.0, 12.0), randf_range(3.0, 8.0)),
			"rot": randf_range(0.0, TAU),
			"rv": randf_range(-11.0, 11.0),
			"col": palette[randi() % palette.size()],
			"life": max_lf,
			"max_life": max_lf,
		})


func _show_popup(_msg: String, _col: Color) -> void:
	# Playable build: zero battle callout popups or hints!
	popup_label.visible = false
	popup_label.text = ""
	popup_t = 0.0


func _refresh_hud() -> void:
	var hp := clampi(GameManager.health, 0, 3)
	if exe_state.begins_with("grab_") or exe_state == "spike_impact":
		if tex.has("hp_ring_exe"):
			hp_ring.texture = tex["hp_ring_exe"]
	else:
		var rk := "hp_ring_%d" % hp
		if tex.has(rk):
			hp_ring.texture = tex[rk]
	hp_ring.modulate = Color(0.68, 0.70, 0.76, 0.92) if hp == 0 and not exe_state.begins_with("grab_") else Color.WHITE
	lives_label.text = "×%d" % maxi(0, GameManager.lives)
	status_label.visible = false
	status_label.text = ""


func _draw_hero_glow() -> void:
	if lights_alpha <= 0.05 or not hero_glow_node:
		return
	var a := lights_alpha
	hero_glow_node.draw_circle(Vector2.ZERO, 38.0 + sin(t * 6.0) * 3.0, Color(0.28, 0.80, 1.0, 0.16 * a))
	hero_glow_node.draw_circle(Vector2.ZERO, 22.0, Color(0.65, 0.92, 1.0, 0.32 * a))


func _draw_fx_rot(canvas: CanvasItem, k: String, pos: Vector2, rot: float, sc: float, shake: Vector2, mod: Color = Color.WHITE) -> void:
	if not tex.has(k):
		return
	var im: Texture2D = tex[k]
	var w: float = float(im.get_width()) * sc
	var h: float = float(im.get_height()) * sc
	canvas.draw_set_transform(pos + shake, rot, Vector2.ONE)
	canvas.draw_texture_rect(im, Rect2(-w * 0.5, -h * 0.5, w, h), false, mod)
	canvas.draw_set_transform(shake, 0.0, Vector2.ONE)


func _draw_fx_beam(canvas: CanvasItem, p0: Vector2, p1: Vector2, width_px: float, shake: Vector2, alpha: float = 1.0) -> void:
	var bk: String = "exe_fx_beam_gold_%d" % (int(t * 22.0) % 2)
	if not tex.has(bk):
		canvas.draw_line(p0, p1, Color(1.0, 0.84, 0.28, 0.90 * alpha), width_px * 0.65)
		return
	var im: Texture2D = tex[bk]
	var dv: Vector2 = p1 - p0
	var length: float = dv.length()
	if length < 1.0:
		return
	canvas.draw_set_transform(p0 + shake, dv.angle() - PI * 0.5, Vector2.ONE)
	var yy: float = 0.0
	var th: float = 64.0
	while yy < length:
		var seg_h: float = minf(th, length - yy)
		canvas.draw_texture_rect(im, Rect2(-width_px * 0.5, yy, width_px, seg_h), false, Color(1.0, 1.0, 1.0, alpha))
		yy += th
	canvas.draw_set_transform(shake, 0.0, Vector2.ONE)


func _draw_fx_blast(canvas: CanvasItem, br: Dictionary, shake: Vector2) -> void:
	var ka: float = clampf(float(br["life"]) / maxf(0.01, float(br["max_life"])), 0.0, 1.0)
	var bc: Color = br["col"]
	var is_gold: bool = bc.g > 0.55
	var fi: int = clampi(int((1.0 - ka) * 3.0), 0, 2)
	var bk: String = ("exe_fx_blast_gold_%d" if is_gold else "exe_fx_blast_red_%d") % fi
	if tex.has(bk):
		var im: Texture2D = tex[bk]
		var diam: float = maxf(24.0, float(br["r"]) * 2.2)
		var pos: Vector2 = br["p"]
		canvas.draw_texture_rect(im, Rect2(pos.x - diam * 0.5, pos.y - diam * 0.5, diam, diam), false, Color(1.0, 1.0, 1.0, minf(1.0, ka * 1.25)))
	else:
		canvas.draw_arc(br["p"], float(br["r"]), 0.0, TAU, 36, Color(bc.r, bc.g, bc.b, bc.a * ka), 3.6 * ka + 1.0)
	canvas.draw_set_transform(shake, 0.0, Vector2.ONE)


func _draw_last_life_layer() -> void:
	var shake := Vector2(randf_range(-shake_amt, shake_amt), randf_range(-shake_amt, shake_amt)) if shake_amt > 0.0 else Vector2.ZERO
	dark_overlay.draw_set_transform(shake, 0.0, Vector2.ONE)

	# Full blackout veil during Last Life!
	if lights_alpha > 0.01:
		dark_overlay.draw_rect(Rect2(-20, -20, 616, 364), Color(0.01, 0.0, 0.02, lights_alpha))

	# Harmless strongly-translucent fake Sonic.exe hallucinations with CRT glitch tears!
	for ph in phantoms:
		if tex.has(ph["s"]):
			var pim: Texture2D = tex[ph["s"]]
			var k := clampf(float(ph["life"]) / maxf(0.01, float(ph["max_life"])), 0.0, 1.0)
			var al := float(ph["a"]) * (0.4 + 0.6 * k)
			var pw := float(pim.get_width()) * float(ph["sc"])
			var phh := float(pim.get_height()) * float(ph["sc"])
			var pp: Vector2 = ph["p"]
			# Subtle CRT static scanline slices behind/across each phantom
			dark_overlay.draw_rect(Rect2(pp.x - pw * 0.68, pp.y - 6.0 + randf_range(-10.0, 10.0), pw * 1.36, 3.0), Color(0.92, 0.88, 0.94, al * 0.85))
			dark_overlay.draw_rect(Rect2(pp.x - pw * 0.56, pp.y + 8.0 + randf_range(-8.0, 8.0), pw * 1.12, 2.0), Color(1.0, 0.16, 0.26, al * 0.95))
			if float(ph["dir"]) < 0.0:
				dark_overlay.draw_set_transform(pp + shake, 0.0, Vector2(-1.0, 1.0))
				dark_overlay.draw_texture_rect(pim, Rect2(-pw * 0.5, -phh * 0.5, pw, phh), false, Color(1.0, 0.88, 0.92, al))
				dark_overlay.draw_set_transform(shake, 0.0, Vector2.ONE)
			else:
				dark_overlay.draw_texture_rect(pim, Rect2(pp.x - pw * 0.5, pp.y - phh * 0.5, pw, phh), false, Color(1.0, 0.88, 0.92, al))

	# Warning & Sega Genesis lightning bolts (always pierce the dark!)
	for b in bolts:
		if b.y > 0.5:
			var pulse := 0.35 + 0.35 * sin(t * 28.0)
			if tex.has("exe_bolt_warn"):
				dark_overlay.draw_texture_rect(tex["exe_bolt_warn"], Rect2(b.x - 12.0, 0.0, 24.0, 256.0), false, Color(1.0, 0.92, 0.92, pulse))
			else:
				dark_overlay.draw_rect(Rect2(b.x - 10.0, 0, 20.0, 256), Color(1.0, 0.25, 0.25, 0.22 + 0.15 * sin(t * 24.0)))
		else:
			var bk := "exe_bolt_%d" % (int(t * 22.0) % 2)
			if tex.has(bk):
				var bm: Texture2D = tex[bk]
				var yy := 0.0
				while yy < 256.0:
					dark_overlay.draw_texture_rect(bm, Rect2(b.x - 15.0, yy, 30.0, 64.0), false)
					yy += 64.0
			else:
				dark_overlay.draw_rect(Rect2(b.x - 14.0, 0, 28.0, 256), Color(1.0, 0.85, 0.88, 0.95))

	# Lunge telegraph line
	if exe_state in ["lunge_warn", "double_lunge_warn"] and hero:
		var ty := exe_pos.y if exe_state == "double_lunge_warn" else 240.0
		dark_overlay.draw_line(exe_pos, Vector2(hero.global_position.x, ty), Color(1.0, 0.28, 0.30, 0.85), 2.5)

	# Sega spinning crimson barrage orbs (glow brightly in dark!)
	for ob in orbs:
		var ok := "exe_orb_%d" % (int(t * 14.0) % 3)
		if tex.has(ok):
			var om: Texture2D = tex[ok]
			dark_overlay.draw_texture_rect(om, Rect2(ob["p"].x - 11.0, ob["p"].y - 11.0, 22.0, 22.0), false)
		else:
			dark_overlay.draw_circle(ob["p"], 10.0, Color(1.0, 0.12, 0.24, 0.38))
			dark_overlay.draw_circle(ob["p"], 6.0, Color(1.0, 0.24, 0.34, 0.95))
			dark_overlay.draw_circle(ob["p"], 3.0, Color(1.0, 0.88, 0.90, 1.0))

	# Sega crescent ground shockwaves
	for sw in shockwaves:
		var wk := "exe_wave_%d" % (int(t * 14.0) % 2)
		if tex.has(wk):
			var wm: Texture2D = tex[wk]
			if sw.y < 0.0:
				dark_overlay.draw_set_transform(Vector2(sw.x, 246.0) + shake, 0.0, Vector2(-1.0, 1.0))
				dark_overlay.draw_texture_rect(wm, Rect2(-14.0, -10.0, 28.0, 20.0), false)
				dark_overlay.draw_set_transform(shake, 0.0, Vector2.ONE)
			else:
				dark_overlay.draw_texture_rect(wm, Rect2(sw.x - 14.0, 236.0, 28.0, 20.0), false)
		else:
			dark_overlay.draw_circle(Vector2(sw.x, 248.0), 13.0, Color(1.0, 0.16, 0.26, 0.36))
			dark_overlay.draw_circle(Vector2(sw.x, 248.0), 9.5, Color(1.0, 0.22, 0.32, 0.95))
			dark_overlay.draw_circle(Vector2(sw.x, 248.0), 4.5, Color(1.0, 0.85, 0.85, 1.0))

	# Phase 2 crimson afterimages
	for ai in afterimages:
		if tex.has(ai["s"]):
			var aim: Texture2D = tex[ai["s"]]
			var aw := float(aim.get_width())
			var ah := float(aim.get_height())
			var col := Color(1.0, 0.18, 0.28, ai["a"])
			if ai["dir"] < 0.0:
				dark_overlay.draw_set_transform(ai["p"] + shake, 0.0, Vector2(-1.0, 1.0))
				dark_overlay.draw_texture_rect(aim, Rect2(-aw * 0.5, -ah * 0.5, aw, ah), false, col)
				dark_overlay.draw_set_transform(shake, 0.0, Vector2.ONE)
			else:
				dark_overlay.draw_texture_rect(aim, Rect2(ai["p"].x - aw * 0.5, ai["p"].y - ah * 0.5, aw, ah), false, col)

	if exe_state.begins_with("secret_"):
		var hk := "hero_ko" if secret_orange_hit else ("hero_panic_idle_%d" % (int(t * (10.0 if exe_state == "secret_zeike_appear" else 5.0)) % 4))
		if tex.has(hk):
			var hms: Texture2D = tex[hk]
			var sy := 0.55 if secret_orange_hit else (1.0 + sin(t * 7.5) * 0.04)
			var sx := 1.25 if secret_orange_hit else 1.0
			dark_overlay.draw_set_transform(secret_hero_pos + shake + Vector2(0.0, 12.0 if secret_orange_hit else 0.0), 0.0, Vector2(sx, sy))
			dark_overlay.draw_texture_rect(hms, Rect2(-hms.get_width() * 0.5, -hms.get_height() * 0.5, hms.get_width(), hms.get_height()), false)
			dark_overlay.draw_set_transform(shake, 0.0, Vector2.ONE)
		if exe_state in ["secret_zeike_appear", "secret_orange_drop", "secret_static"]:
			var zk: String = "zeike_drop" if exe_state in ["secret_orange_drop", "secret_static"] else ("zeike_hold" if state_t < 1.05 else "zeike_idle_%d" % (int(t * 4.0) % 2))
			if tex.has(zk):
				var ztex: Texture2D = tex[zk]
				var z_al := clampf(1.0 - maxf(0.0, (state_t - 1.35) / 0.3), 0.0, 1.0) if exe_state == "secret_zeike_appear" else 1.0
				var zw := float(ztex.get_width()) * 1.12
				var zh := float(ztex.get_height()) * 1.12
				dark_overlay.draw_circle(secret_zeike_pos, 38.0, Color(1.0, 0.65, 0.16, 0.22 * z_al))
				dark_overlay.draw_texture_rect(ztex, Rect2(secret_zeike_pos.x - zw * 0.5, secret_zeike_pos.y - zh * 0.5, zw, zh), false, Color(1, 1, 1, z_al))
			if (exe_state in ["secret_orange_drop", "secret_static"]) or (exe_state == "secret_zeike_appear" and state_t < 1.05):
				if tex.has("giant_orange"):
					var gom: Texture2D = tex["giant_orange"]
					var sc_x := 1.24 if secret_orange_hit else 1.06
					var sc_y := 0.90 if secret_orange_hit else 1.06
					var gw := float(gom.get_width()) * sc_x
					var gh := float(gom.get_height()) * sc_y
					dark_overlay.draw_texture_rect(gom, Rect2(288.0 - gw * 0.5, secret_orange_y - gh * 0.5, gw, gh), false)
		for osp in orange_sparks:
			var oa := clampf(osp["life"] / 0.85, 0.0, 1.0)
			dark_overlay.draw_rect(Rect2(osp["p"].x, osp["p"].y, 4.0, 4.0), Color(1.0, 0.64, 0.14, oa))
		dark_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if flash_a > 0.0:
			dark_overlay.draw_rect(Rect2(0, 0, 576, 324), Color(1.0, 0.68, 0.18, minf(0.85, flash_a * 0.55)))
		return

	# Special Phase 3 ("Режим Бога") Execution Death Cutscene!
	if exe_state.begins_with("god_exec_"):
		dark_overlay.draw_rect(Rect2(-20, -20, 616, 364), Color(0.05, 0.01, 0.09, 0.90))
		# Radial pulsing void vignette rays behind Sonic.exe
		for _vr in range(12):
			var va := t * 0.9 + float(_vr) * (TAU / 12.0)
			var vc := Color(1.0, 0.62, 0.18, 0.10) if _vr % 2 == 0 else Color(0.95, 0.14, 0.34, 0.11)
			dark_overlay.draw_line(exe_pos, exe_pos + Vector2.RIGHT.rotated(va) * 420.0, vc, 12.0)
		# Radiant Sega god halo & hexagram behind Sonic.exe
		var hr: float = 48.0 + sin(t * 14.0) * 6.0
		_draw_fx_rot(dark_overlay, "exe_fx_halo_gold_%d" % (int(t * 10.0) % 2), exe_pos, t * 0.85, 1.32 + sin(t * 9.0) * 0.08, shake, Color(1.0, 1.0, 1.0, 0.94))
		# Vertical crimson-gold soul extraction tethers connecting hero -> Sonic.exe
		if exe_state in ["god_exec_rise", "god_exec_sigil"]:
			for _tr in range(3):
				var off_x := (float(_tr) - 1.0) * 14.0
				var mid := (god_exec_hero_pos + exe_pos) * 0.5 + Vector2(sin(t * 14.0 + float(_tr) * 2.1) * 18.0 + off_x, 0.0)
				_draw_fx_beam(dark_overlay, god_exec_hero_pos, mid, 10.0, shake, 0.48)
				_draw_fx_beam(dark_overlay, mid, exe_pos, 10.0, shake, 0.58)
		# Sega pixel-art execution sigil circling the suspended hero
		var sig_sc: float = 0.96 if exe_state == "god_exec_rise" else (1.36 + 0.07 * sin(t * 18.0))
		_draw_fx_rot(dark_overlay, "exe_fx_sigil_%d" % (int(t * 9.0) % 2), god_exec_hero_pos, -t * 1.4, sig_sc, shake, Color(1.0, 1.0, 1.0, 0.95))
		# 3 converging judgment beams locking onto hero then slamming down as Sega pillars!
		if exe_state in ["god_exec_sigil", "god_exec_smite"]:
			for orig in [Vector2(288.0, 0.0), Vector2(0.0, 62.0), Vector2(576.0, 62.0)]:
				if exe_state == "god_exec_sigil":
					var lp := 0.45 + 0.55 * sin(t * 48.0)
					_draw_fx_beam(dark_overlay, orig, god_exec_hero_pos, 10.0, shake, 0.55 + 0.35 * lp)
				else:
					_draw_fx_beam(dark_overlay, orig, god_exec_hero_pos, 34.0, shake, 0.98)
		# Sega pixel-art glowing crater & fracture cracks after smite impact
		if exe_state in ["god_exec_smite", "god_exec_fade"] and tex.has("exe_fx_crater"):
			var cr_im: Texture2D = tex["exe_fx_crater"]
			dark_overlay.draw_texture_rect(cr_im, Rect2(288.0 - 72.0, 228.0, 144.0, 48.0), false)
		# Floating God Sonic.exe sprite
		var ek_name: String = "exe_twitch_%d" % (int(t * 14.0) % 3) if exe_state == "god_exec_smite" else "exe_taunt_%d" % (int(t * 16.0) % 3)
		if tex.has(ek_name):
			var em_t: Texture2D = tex[ek_name]
			var ew := float(em_t.get_width()) * 1.45
			var eh := float(em_t.get_height()) * 1.45
			dark_overlay.draw_texture_rect(em_t, Rect2(exe_pos.x - ew * 0.5, exe_pos.y - eh * 0.5, ew, eh), false)
		# Hero suspended during rise/sigil, then INCINERATED into crimson mist during smite/fade!
		if exe_state in ["god_exec_rise", "god_exec_sigil"]:
			if tex.has("hero_grabbed"):
				var hm_g: Texture2D = tex["hero_grabbed"]
				var jx: float = sin(t * 42.0) * (4.0 if exe_state == "god_exec_sigil" else 1.5)
				var jy: float = cos(t * 36.0) * 2.0
				dark_overlay.draw_texture_rect(hm_g, Rect2(god_exec_hero_pos.x + jx - hm_g.get_width() * 0.5, god_exec_hero_pos.y + jy - hm_g.get_height() * 0.5, hm_g.get_width(), hm_g.get_height()), false)
		elif exe_state == "god_exec_smite" and state_t > 1.48 and tex.has("hero_grabbed"):
			# Blinding white-crimson vaporization flash silhouette for a split second!
			var hms_v: Texture2D = tex["hero_grabbed"]
			dark_overlay.draw_texture_rect(hms_v, Rect2(god_exec_hero_pos.x - hms_v.get_width() * 0.5, god_exec_hero_pos.y - hms_v.get_height() * 0.5, hms_v.get_width(), hms_v.get_height()), false, Color(3.0, 0.55, 0.65, clampf((state_t - 1.48) / 0.17, 0.0, 1.0)))
		# Billowing 16-bit Sega crimson mist where the hero used to be!
		if exe_state in ["god_exec_smite", "god_exec_fade"]:
			dark_overlay.draw_circle(Vector2(288.0, 214.0), 64.0 + sin(t * 7.0) * 8.0, Color(0.72, 0.06, 0.14, 0.24))
		for mp in god_mist:
			var ma: float = clampf(float(mp["life"]) / maxf(0.01, float(mp["max_life"])), 0.0, 1.0)
			var mkey: String = "exe_fx_mist_%d" % int(mp["f"])
			if tex.has(mkey):
				var mim: Texture2D = tex[mkey]
				var msc: float = float(mp["sz"]) / float(mim.get_width())
				_draw_fx_rot(dark_overlay, mkey, mp["p"], float(mp["rot"]), msc, shake, Color(1.0, 1.0, 1.0, ma * 0.92))
			else:
				dark_overlay.draw_circle(mp["p"], float(mp["sz"]) * 0.5, Color(0.85, 0.10, 0.20, ma * 0.72))
		# Expanding Sega shockwave sprites & golden star sparks on top
		for br in blast_rings:
			_draw_fx_blast(dark_overlay, br, shake)
		var gsp_k: String = "exe_fx_spark_gold_%d" % (int(t * 18.0) % 2)
		for sp in impact_sparks:
			var sa := clampf(sp["life"] / 0.9, 0.0, 1.0)
			if tex.has(gsp_k):
				var gim: Texture2D = tex[gsp_k]
				var gsz: float = 10.0 + 6.0 * sa
				dark_overlay.draw_texture_rect(gim, Rect2(sp["p"].x - gsz * 0.5, sp["p"].y - gsz * 0.5, gsz, gsz), false, Color(1.0, 1.0, 1.0, sa))
		dark_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if flash_a > 0.0:
			dark_overlay.draw_rect(Rect2(0, 0, 576, 324), Color(1.0, 0.88, 0.52, minf(0.90, flash_a * 0.62)))
		return

	# Special Phase 3 ("Режим Бога") Hardmode VICTORY Cutscene!
	if exe_state.begins_with("hm_win_"):
		dark_overlay.draw_rect(Rect2(-20, -20, 616, 364), Color(0.08, 0.04, 0.14, 0.65 if exe_state in ["hm_win_crack", "hm_win_shatter"] else 0.42))
		# Golden sunrise light column + Sega dawn ring burst
		if exe_state in ["hm_win_ascend", "hm_win_dawn"]:
			_draw_fx_rot(dark_overlay, "exe_fx_dawn_ring", Vector2(288.0, hm_win_ring_y), t * 0.65, 2.35 + sin(t * 6.0) * 0.14, shake, Color(1.0, 1.0, 1.0, 0.72))
			_draw_fx_beam(dark_overlay, Vector2(288.0, 0.0), Vector2(288.0, 260.0), 84.0, shake, 0.34)
		# Shattering Sonic.exe with Sega fracture web overlay
		if hm_win_exe_a > 0.02 and tex.has("exe_taunt_2"):
			var ex_im: Texture2D = tex["exe_taunt_2"]
			var ex_w := float(ex_im.get_width()) * 1.45
			var ex_h := float(ex_im.get_height()) * 1.45
			_draw_fx_rot(dark_overlay, "exe_fx_halo_gold_%d" % (int(t * 12.0) % 2), exe_pos, -t * 1.2, 1.05, shake, Color(1.0, 1.0, 1.0, 0.65 * hm_win_exe_a))
			dark_overlay.draw_texture_rect(ex_im, Rect2(exe_pos.x - ex_w * 0.5, exe_pos.y - ex_h * 0.5, ex_w, ex_h), false, Color(1.0, 0.95, 0.85, hm_win_exe_a))
			if exe_state == "hm_win_crack":
				_draw_fx_rot(dark_overlay, "exe_fx_crack_overlay", exe_pos, sin(t * 24.0) * 0.06, 1.28, shake, Color(1.0, 1.0, 1.0, 0.96))
		# Giant golden victory ring
		if tex.has("hp_ring_3"):
			var gr_im: Texture2D = tex["hp_ring_3"]
			_draw_fx_rot(dark_overlay, "exe_fx_aura_laugh_%d" % (int(t * 10.0) % 2), Vector2(288.0, hm_win_ring_y), t * 1.2, 1.08, shake, Color(1.0, 1.0, 1.0, 0.92))
			dark_overlay.draw_texture_rect(gr_im, Rect2(266.0, hm_win_ring_y - 22.0, 44.0, 44.0), false)
		# Golden / crimson shards
		for sh in hm_win_shards:
			var sl := clampf(float(sh["life"]) / maxf(0.01, float(sh["max_life"])), 0.0, 1.0)
			var sc: Color = sh["col"]
			var sz: Vector2 = sh["sz"]
			dark_overlay.draw_set_transform(sh["p"] + shake, float(sh["rot"]), Vector2.ONE)
			dark_overlay.draw_rect(Rect2(-sz.x * 0.5, -sz.y * 0.5, sz.x, sz.y), Color(sc.r, sc.g, sc.b, sl))
		if not hm_win_shards.is_empty():
			dark_overlay.draw_set_transform(shake, 0.0, Vector2.ONE)
		# Victorious hero sprite
		var vk: String = "hero_victory_%d" % (int(t * 6.0) % 2) if exe_state in ["hm_win_ascend", "hm_win_dawn"] else "hero_idle_0"
		if tex.has(vk):
			var vim: Texture2D = tex[vk]
			dark_overlay.draw_texture_rect(vim, Rect2(hm_win_hero_pos.x - vim.get_width() * 0.5, hm_win_hero_pos.y - vim.get_height() * 0.5, vim.get_width(), vim.get_height()), false)
		dark_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if flash_a > 0.0:
			dark_overlay.draw_rect(Rect2(0, 0, 576, 324), Color(1.0, 0.94, 0.68, minf(0.85, flash_a * 0.58)))
		return

	# Glowing Sega Genesis hellfire ember sprites rising across the battlefield!
	var em_p2 := exe_hp <= 3
	var em_k: String = "exe_fx_ember_1" if (em_p2 or lights_out) else "exe_fx_ember_0"
	for em in embers:
		var ep: Vector2 = em["p"]
		var esz: float = float(em["sz"]) * 3.4
		var ea: float = 0.55 + 0.40 * sin(t * 5.0 + float(em["ph"]))
		if tex.has(em_k):
			var em_tex: Texture2D = tex[em_k]
			dark_overlay.draw_texture_rect(em_tex, Rect2(ep.x - esz * 0.5, ep.y - esz * 0.5, esz, esz), false, Color(1.0, 1.0, 1.0, ea))

	# Pulsing crimson/gold ground energy fissure line in Phase 2 & God Mode!
	if god_mode or em_p2:
		var fy := 256.0
		var fc := Color(1.0, 0.80, 0.26, 0.55 + 0.28 * sin(t * 9.0)) if god_mode else Color(1.0, 0.18, 0.28, 0.42 + 0.24 * sin(t * 7.0))
		dark_overlay.draw_rect(Rect2(0.0, fy - 1.5, 576.0, 3.0), fc)
		for _we in range(5):
			var wx := fmod(t * (180.0 if god_mode else 120.0) + float(_we) * 130.0, 620.0) - 22.0
			var wy := 44.0 + float(_we) * 44.0
			dark_overlay.draw_line(Vector2(wx, wy), Vector2(wx + 24.0, wy), Color(fc.r, fc.g, fc.b, 0.18), 1.5)

	# Render God Mode crimson-gold diagonal laser beams (Sega tiled beam sprites!)
	for bm in god_beams:
		var bp0: Vector2 = bm["p"]
		var bp1: Vector2 = bp0 + Vector2.RIGHT.rotated(float(bm["ang"])) * 520.0
		if float(bm["warn"]) > 0.0:
			var lp := 0.45 + 0.55 * sin(t * 42.0)
			_draw_fx_beam(dark_overlay, bp0, bp1, 8.0, shake, 0.30 + 0.35 * lp)
		else:
			_draw_fx_beam(dark_overlay, bp0, bp1, 26.0, shake, 0.96)

	# Glowing collectible HEALING GOLDEN RING in Void Ring Realm!
	if arena_realm == "void_ring" and bool(heal_ring["active"]):
		var rp: Vector2 = heal_ring["p"] + Vector2(0.0, sin(float(heal_ring["bob"])) * 5.0)
		_draw_fx_rot(dark_overlay, "exe_fx_heal_aura", rp, t * 1.4, 1.15 + sin(t * 7.0) * 0.08, shake, Color(1.0, 1.0, 1.0, 0.92))
		if tex.has("hp_ring_3"):
			var rtex: Texture2D = tex["hp_ring_3"]
			dark_overlay.draw_texture_rect(rtex, Rect2(rp.x - 14.0, rp.y - 14.0, 28.0, 28.0), false)

	# Glowing Sonic.exe aura + diegetic Sega sprite cues on TOP of darkness layer!
	var draw_pos := exe_pos
	if god_mode and exe_state != "dead" and not exe_state.begins_with("secret_") and not exe_state.begins_with("hm_win_") and not exe_state.begins_with("god_exec_"):
		_draw_fx_rot(dark_overlay, "exe_fx_halo_gold_%d" % (int(t * 10.0) % 2), draw_pos, t * 0.9, 0.98 + sin(t * 9.0) * 0.06, shake, Color(1.0, 1.0, 1.0, 0.88))
	if exe_state == "hurt":
		_draw_fx_rot(dark_overlay, "exe_fx_slash_%d" % (int(t * 20.0) % 2), draw_pos, 0.0, 1.28 + sin(t * 36.0) * 0.08, shake, Color.WHITE)
	if god_mode or exe_state in ["lunge_warn", "double_lunge_warn", "stalk"]:
		var ak: String = ("exe_fx_arc_gold_%d" if god_mode else "exe_fx_arc_red_%d") % (int(t * 18.0) % 2)
		for _la in range(2 if god_mode else 1):
			var aa: float = t * 5.2 + float(_la) * PI
			_draw_fx_rot(dark_overlay, ak, draw_pos + Vector2.RIGHT.rotated(aa) * 24.0, aa + PI * 0.5, 0.95, shake, Color(1.0, 1.0, 1.0, 0.90))
	if exe_state in ["lunge_warn", "double_lunge_warn"]:
		# Diegetic crimson telegraph beam showing exact rush trajectory!
		var ly := draw_pos.y
		var lx_end := 576.0 if exe_dir > 0.0 else 0.0
		var lp := 0.45 + 0.55 * sin(t * 42.0)
		dark_overlay.draw_line(Vector2(draw_pos.x, ly), Vector2(lx_end, ly), Color(1.0, 0.12, 0.22, 0.28 + 0.35 * lp), 10.0)
		dark_overlay.draw_line(Vector2(draw_pos.x, ly), Vector2(lx_end, ly), Color(1.0, 0.85, 0.85, 0.72 * lp), 2.0)
	if exe_state == "laugh":
		draw_pos.y += absf(sin(t * 14.0)) * -4.0
		_draw_fx_rot(dark_overlay, "exe_fx_aura_laugh_%d" % (int(t * 12.0) % 2), draw_pos, t * 1.1, 1.18 + sin(t * 14.0) * 0.06, shake, Color.WHITE)
	elif exe_state == "grab_taunt":
		draw_pos.y += absf(sin(t * 16.0)) * -3.5
		_draw_fx_rot(dark_overlay, "exe_fx_blast_red_%d" % (int(t * 10.0) % 2), draw_pos, t * 0.8, 1.42, shake, Color(1.0, 1.0, 1.0, 0.76))
	elif exe_state != "dead" and exe_state != "spike_impact":
		if lights_alpha > 0.05:
			dark_overlay.draw_circle(draw_pos, 44.0 + sin(t * 8.0) * 4.0, Color(1.0, 0.12, 0.22, 0.22 * lights_alpha))
		_draw_fx_rot(dark_overlay, "exe_fx_reticle_%d" % (int(t * 8.0) % 2), draw_pos, t * 0.4, 1.06, shake, Color(1.0, 1.0, 1.0, 0.55))

	var sname := "exe_idle_0"
	match exe_state:
		"appear", "grab_approach": sname = "exe_appear_%d" % (int(t * 10.0) % 3)
		"grab_fly_in": sname = "exe_lunge_1" if tex.has("exe_lunge_1") else "exe_chase_%d" % (int(t * 16.0) % 2)
		"chase": sname = "exe_chase_%d" % (int(t * (16.0 if exe_hp <= 3 else 12.0)) % 2)
		"stalk": sname = "exe_idle_%d" % (int(t * 7.0) % 2)
		"feint_blink": sname = "exe_grin_%d" % (int(t * 14.0) % 2)
		"lunge_warn", "double_lunge_warn": sname = "exe_lunge_0"
		"lunge", "double_lunge": sname = "exe_lunge_1"
		"ring_barrage", "storm", "god_x_slash", "god_meteor_rain", "god_spiral_nova": sname = "exe_taunt_%d" % (int(t * 18.0) % 3)
		"god_realm_shift": sname = "exe_grin_%d" % (int(t * 10.0) % 2)
		"laugh":
			sname = TAUNT_SEQ[int(t * 11.0) % TAUNT_SEQ.size()]
		"grab_taunt":
			sname = "exe_grab_hold_%d" % (int(t * 9.0) % 2) if tex.has("exe_grab_hold_0") else TAUNT_SEQ[int(t * 11.0) % TAUNT_SEQ.size()]
		"grab_throw", "spike_impact":
			sname = "exe_throw" if tex.has("exe_throw") else TAUNT_SEQ[int(t * 11.0) % TAUNT_SEQ.size()]
		"hurt": sname = "exe_taunt_%d" % (int(t * 16.0) % 3)
		"dead": sname = "exe_taunt_%d" % (int(t * 20.0) % 3)
		_: sname = "exe_idle_%d" % (int(t * 6.0) % 2)

	if tex.has(sname):
		var im: Texture2D = tex[sname]
		var w := float(im.get_width())
		var h := float(im.get_height())
		var mod_s := Color(2.0, 1.7, 1.4, 1.0) if exe_state == "hurt" else Color.WHITE
		if exe_dir < 0.0:
			dark_overlay.draw_set_transform(draw_pos + shake, 0.0, Vector2(-1.0, 1.0))
			dark_overlay.draw_texture_rect(im, Rect2(-w * 0.5, -h * 0.5, w, h), false, mod_s)
			dark_overlay.draw_set_transform(shake, 0.0, Vector2.ONE)
		else:
			dark_overlay.draw_texture_rect(im, Rect2(draw_pos.x - w * 0.5, draw_pos.y - h * 0.5, w, h), false, mod_s)

	# Fake 1UP life traps glowing brightly in Last Life darkness (subtle red glitch blink reveals the trap!)
	for fl in fake_lives:
		var fp: Vector2 = fl["p"] + Vector2(0.0, sin(fl["bob"]) * 4.5)
		var glitch: bool = fmod(t + float(fl["bob"]), 0.95) < 0.09
		var glow_col := Color(1.0, 0.16, 0.24, 0.34) if glitch else Color(0.28, 1.0, 0.56, 0.26)
		dark_overlay.draw_circle(fp, 20.0 + sin(t * 7.0) * 3.0, glow_col)
		if tex.has("power_1up"):
			var fm: Texture2D = tex["power_1up"]
			var ft := Color(1.0, 0.28, 0.36, 0.92) if glitch else Color.WHITE
			dark_overlay.draw_texture_rect(fm, Rect2(fp.x - fm.get_width() * 0.5, fp.y - fm.get_height() * 0.5, fm.get_width(), fm.get_height()), false, ft)

	# Expanding Sega shockwave sprites (fake-life traps, lunge slams, bolt strikes, spike impact!)
	for br in blast_rings:
		_draw_fx_blast(dark_overlay, br, shake)

	# Grabbed / Thrown / Impaled Hero drawn glowing above darkness!
	if exe_state == "grab_fly_in":
		var ret_sc: float = lerpf(1.75, 0.88, grab_fly_p)
		_draw_fx_rot(dark_overlay, "exe_fx_reticle_%d" % (int(t * 14.0) % 2), grab_hero_pos, t * 2.4, ret_sc, shake, Color.WHITE)
	if exe_state in ["grab_approach", "grab_taunt", "grab_throw", "spike_impact"]:
		var hkey := "hero_ko" if exe_state == "spike_impact" else "hero_grabbed"
		if lights_alpha > 0.05:
			dark_overlay.draw_circle(grab_hero_pos, 26.0, Color(0.45, 0.85, 1.0, 0.30 * lights_alpha))
		if tex.has(hkey):
			var hm: Texture2D = tex[hkey]
			var rot := (throw_p * TAU * 2.5) if exe_state == "grab_throw" else (sin(t * 32.0) * 0.14 if exe_state == "grab_taunt" else 0.0)
			dark_overlay.draw_set_transform(grab_hero_pos + shake, rot, Vector2.ONE)
			dark_overlay.draw_texture_rect(hm, Rect2(-hm.get_width() * 0.5, -hm.get_height() * 0.5, hm.get_width(), hm.get_height()), false)
			dark_overlay.draw_set_transform(shake, 0.0, Vector2.ONE)

	# Sega pixel-art spark flares (crimson/gold)
	var spk_k: String = ("exe_fx_spark_gold_%d" if god_mode else "exe_fx_spark_red_%d") % (int(t * 20.0) % 2)
	for sp in impact_sparks:
		var a := clampf(sp["life"] / 0.8, 0.0, 1.0)
		if tex.has(spk_k):
			var sim: Texture2D = tex[spk_k]
			var ssz: float = 9.0 + 5.0 * a
			dark_overlay.draw_texture_rect(sim, Rect2(sp["p"].x - ssz * 0.5, sp["p"].y - ssz * 0.5, ssz, ssz), false, Color(1.0, 1.0, 1.0, a))
		else:
			dark_overlay.draw_rect(Rect2(sp["p"].x, sp["p"].y, 3.0, 3.0), Color(1.0, 0.16, 0.24, a))

	dark_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if flash_a > 0.0:
		dark_overlay.draw_rect(Rect2(0, 0, 576, 324), Color(1.0, 0.16, 0.22, minf(0.85, flash_a * 0.55)))


func _draw_static_overlay() -> void:
	if not static_overlay:
		return
	var p2 := hardmode or exe_hp <= 3
	var pulse_freq := 8.5 if lights_out else (7.0 if god_mode else (5.4 if p2 else 2.6))
	var hb := 0.5 + 0.5 * sin(t * pulse_freq)

	# Atmospheric Phase 2 crimson / Phase 3 God-Mode crimson-gold color-grade wash
	if god_mode and not exe_state.begins_with("secret_") and not exe_state.begins_with("hm_win_") and not exe_state.begins_with("god_exec_"):
		static_overlay.draw_rect(Rect2(0, 0, 576, 324), Color(0.62, 0.08, 0.22, 0.15 + 0.06 * hb))
	elif p2 and not exe_state.begins_with("secret_") and not exe_state.begins_with("hm_win_") and not exe_state.begins_with("god_exec_"):
		static_overlay.draw_rect(Rect2(0, 0, 576, 324), Color(0.55, 0.02, 0.08, 0.11 + 0.05 * hb))

	# Pulsing dark-crimson heartbeat vignette around viewport edges
	var vig_a := (0.28 if lights_out else (0.22 if p2 else 0.14)) + 0.10 * hb
	var vig_c := Color(0.32, 0.0, 0.05, vig_a) if (p2 or lights_out) else Color(0.05, 0.0, 0.04, vig_a)
	static_overlay.draw_rect(Rect2(0, 0, 576, 26), vig_c)
	static_overlay.draw_rect(Rect2(0, 298, 576, 26), vig_c)
	static_overlay.draw_rect(Rect2(0, 0, 32, 324), vig_c)
	static_overlay.draw_rect(Rect2(544, 0, 32, 324), vig_c)
	static_overlay.draw_rect(Rect2(0, 0, 576, 10), Color(0.02, 0.0, 0.03, vig_a * 0.9))
	static_overlay.draw_rect(Rect2(0, 314, 576, 10), Color(0.02, 0.0, 0.03, vig_a * 0.9))
	static_overlay.draw_rect(Rect2(0, 0, 12, 324), Color(0.02, 0.0, 0.03, vig_a * 0.9))
	static_overlay.draw_rect(Rect2(564, 0, 12, 324), Color(0.02, 0.0, 0.03, vig_a * 0.9))

	# Radial Sega/Anime speed lines during intense attacks, Phase 2 chase, grab fly-in & God Mode bursts!
	var action_hot: bool = exe_state in ["lunge", "double_lunge", "storm", "ring_barrage", "hurt", "grab_fly_in", "god_x_slash", "god_spiral_nova", "god_meteor_rain", "god_exec_sigil", "god_exec_smite"] or (p2 and exe_state == "chase") or flash_a > 0.25
	if action_hot and not exe_state.begins_with("secret_"):
		var sl_a: float = 0.30 + (0.26 if exe_state in ["lunge", "double_lunge", "hurt", "grab_fly_in", "god_exec_smite"] else 0.0)
		var center := Vector2(288.0, 162.0)
		for _sl in range(22 if god_mode else 18):
			var ang := randf_range(0.0, TAU)
			var r0 := randf_range(158.0, 232.0)
			var r1 := 348.0
			var sc := Color(1.0, 0.90, 0.42, sl_a * 0.85) if (exe_state == "hurt" or god_mode or exe_state.begins_with("god_exec_")) else Color(1.0, 0.16, 0.26, sl_a)
			static_overlay.draw_line(center + Vector2.RIGHT.rotated(ang) * r0, center + Vector2.RIGHT.rotated(ang) * r1, sc, randf_range(1.2, 2.8))

	# Authentic retro CRT horizontal scanlines
	var scan_a := 0.14 if lights_out else (0.11 if p2 else 0.075)
	var sy_i := 0
	while sy_i < 324:
		static_overlay.draw_rect(Rect2(0, sy_i, 576, 1), Color(0.0, 0.0, 0.0, scan_a))
		sy_i += 3

	# Occasional Chromatic Aberration / RGB horizontal glitch tears
	var tear_chance := 0.45 if (glitch_t > 0.0 or lights_out) else (0.18 if p2 else 0.06)
	if randf() < tear_chance and not exe_state.begins_with("secret_"):
		var n_tears := 4 if glitch_t > 0.0 else (2 if (p2 or lights_out) else 1)
		for _tr in range(n_tears):
			var ty := randf_range(0.0, 318.0)
			var th := randf_range(1.5, 4.5 if glitch_t > 0.0 else 2.5)
			var ox := randf_range(-10.0, 10.0)
			static_overlay.draw_rect(Rect2(ox, ty, 576.0, th), Color(1.0, 0.08, 0.22, 0.22))
			static_overlay.draw_rect(Rect2(-ox, ty + 1.0, 576.0, th), Color(0.10, 0.90, 1.0, 0.16))

	# Subtle film grain / VHS static specks
	var grain_n := 26 if (p2 or lights_out) else 12
	for _gr in range(grain_n):
		var gx := randf_range(0.0, 572.0)
		var gy := randf_range(0.0, 320.0)
		var gv := randf_range(0.6, 1.0)
		static_overlay.draw_rect(Rect2(gx, gy, randf_range(2.0, 6.0), 1.0), Color(gv, gv, gv, 0.14 if p2 else 0.09))

	# Cinematic black letterbox bars & blood vignette during Sonic.exe defeat sequence!
	if cinema_bar > 0.5:
		static_overlay.draw_rect(Rect2(0, 0, 576, cinema_bar), Color(0, 0, 0, 1))
		static_overlay.draw_rect(Rect2(0, 324 - cinema_bar, 576, cinema_bar), Color(0, 0, 0, 1))
		static_overlay.draw_rect(Rect2(0, 0, 18, 324), Color(0.55, 0.0, 0.08, 0.28))
		static_overlay.draw_rect(Rect2(558, 0, 18, 324), Color(0.55, 0.0, 0.08, 0.28))
		if cinema_sub != "":
			var sub_col := Color(1.0, 0.88, 0.42, 1.0) if (exe_state.begins_with("secret_") or exe_state.begins_with("hm_win_") or exe_state.begins_with("god_exec_")) else Color(1.0, 0.30, 0.36, 1.0)
			static_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
			static_overlay.draw_string(ThemeDB.fallback_font, Vector2(0.0, (324.0 - cinema_bar * 0.5 + 5.0) * 2.0), cinema_sub, HORIZONTAL_ALIGNMENT_CENTER, 1152.0, 28, sub_col)
			static_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Crumbling Boss HP bar shards drawn above cinema bars
	for sh in bar_shards:
		var sa_sh := clampf(float(sh["life"]) / maxf(0.01, float(sh["max_life"])), 0.0, 1.0)
		var sc_sh: Color = sh["col"]
		var sz: Vector2 = sh["sz"]
		static_overlay.draw_set_transform(sh["p"], float(sh["rot"]), Vector2.ONE)
		static_overlay.draw_rect(Rect2(-sz.x * 0.5, -sz.y * 0.5, sz.x, sz.y), Color(sc_sh.r, sc_sh.g, sc_sh.b, sa_sh))
	if not bar_shards.is_empty():
		static_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if cinema_fade > 0.01:
		static_overlay.draw_rect(Rect2(0, 0, 576, 324), Color(0.02, 0.0, 0.02, cinema_fade))
	if hm_win_dawn_a > 0.01:
		static_overlay.draw_rect(Rect2(0, 0, 576, 324), Color(1.0, 0.92, 0.64, hm_win_dawn_a))
	# Fullscreen grayscale TV snow / static noise for the secret orange ending!
	if secret_static_a > 0.01:
		var sa := secret_static_a
		static_overlay.draw_rect(Rect2(0, 0, 576, 324), Color(0.08, 0.08, 0.09, sa))
		for _i in range(int(70 + 180 * sa)):
			var ny := randf_range(0.0, 320.0)
			var nh := randf_range(2.0, 7.0)
			var gv := randf_range(0.0, 1.0)
			static_overlay.draw_rect(Rect2(0.0, ny, 576.0, nh), Color(gv, gv, gv, 0.45 * sa))
		for _j in range(int(180 + 360 * sa)):
			var sx := randf_range(0.0, 566.0)
			var sy := randf_range(0.0, 316.0)
			var sw := randf_range(4.0, 22.0)
			var sh := randf_range(2.0, 6.0)
			var sv := randf_range(0.0, 1.0)
			static_overlay.draw_rect(Rect2(sx, sy, sw, sh), Color(sv, sv, sv, 0.90 * sa))
	if static_t <= 0.0:
		return
	var k := clampf(static_t / 0.65, 0.0, 1.0)
	static_overlay.draw_rect(Rect2(0, 0, 576, 324), Color(0.05, 0.01, 0.02, 0.58 + 0.35 * k))
	for i in range(40):
		var y := randf_range(0.0, 320.0)
		var h := randf_range(2.0, 9.0)
		var br := randf_range(0.25, 1.0)
		var col := Color(br, br * 0.85, br * 0.85, 0.65 * k) if randf() > 0.28 else Color(br, 0.08, 0.14, 0.72 * k)
		static_overlay.draw_rect(Rect2(0.0, y, 576.0, h), col)
	for j in range(110):
		var bx := randf_range(0.0, 560.0)
		var by := randf_range(0.0, 316.0)
		var bw := randf_range(6.0, 34.0)
		var bh := randf_range(2.0, 8.0)
		var v := randf_range(0.0, 1.0)
		var c := Color(v, v, v, 0.85 * k) if randf() > 0.22 else Color(1.0, 0.12, 0.20, 0.75 * k)
		static_overlay.draw_rect(Rect2(bx, by, bw, bh), c)
	for bar in range(3):
		var gy := fmod(t * 920.0 + float(bar) * 108.0, 324.0)
		static_overlay.draw_rect(Rect2(0.0, gy, 576.0, 6.0), Color(1.0, 0.92, 0.94, 0.55 * k))


func _draw() -> void:
	var shake := Vector2(randf_range(-shake_amt, shake_amt), randf_range(-shake_amt, shake_amt)) if shake_amt > 0.0 else Vector2.ZERO
	draw_set_transform(shake, 0.0, Vector2.ONE)
	var p2 := hardmode or exe_hp <= 3

	# VOID RING HEALING ARENA (Phase 3 Realm Shift!)
	if arena_realm == "void_ring":
		draw_rect(Rect2(0, 0, 576, 324), Color(0.05, 0.03, 0.12, 1.0))
		# Giant rotating Sega pixel-art arcane sigil in cosmic void sky!
		_draw_fx_rot(self, "exe_fx_sigil_%d" % (int(t * 6.0) % 2), Vector2(288.0, 148.0), t * 0.55, 2.35, shake, Color(1.0, 1.0, 1.0, 0.72))
		# Floating golden stardust
		for _st in range(28):
			var sx_s := fmod(float(_st) * 73.0 + t * 14.0, 576.0)
			var sy_s := fmod(float(_st) * 41.0 + sin(t * 2.0 + float(_st)) * 18.0, 260.0)
			draw_rect(Rect2(sx_s, sy_s, 2.5, 2.5), Color(1.0, 0.90, 0.56, 0.65))
		# Glowing obsidian/gold floor + 3 floating platforms (NO corner spikes!)
		draw_rect(Rect2(0, 256, 576, 68), Color(0.08, 0.05, 0.16, 1.0))
		draw_rect(Rect2(0, 256, 576, 4), Color(1.0, 0.76, 0.28, 0.92))
		for pf in [Vector2(116.0, 184.0), Vector2(288.0, 148.0), Vector2(446.0, 184.0)]:
			draw_rect(Rect2(pf.x - 44.0, pf.y, 88.0, 12.0), Color(0.14, 0.08, 0.26, 1.0))
			draw_rect(Rect2(pf.x - 44.0, pf.y, 88.0, 3.0), Color(1.0, 0.78, 0.30, 0.96))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return

	# Classic Round 1 Fiery Sunset Sky
	if tex.has("exe_bg_sky"):
		var sky_tint := Color(0.92, 0.44, 0.46, 1.0) if p2 else Color.WHITE
		draw_texture_rect(tex["exe_bg_sky"], Rect2(0, 0, 576, 260), false, sky_tint)
	elif tex.has("exe_cloud"):
		draw_texture_rect(tex["exe_cloud"], Rect2(0, 0, 576, 260), false, Color(0.95, 0.42, 0.46, 0.92))
	else:
		draw_rect(Rect2(0, 0, 576, 324), Color(0.18, 0.03, 0.06, 1.0))

	# Far cavern ridges (exe_bg_cave3) + jagged amber cavern framing (exe_bg_cave2 / cave1 in P2)
	if tex.has("exe_bg_cave3"):
		var ox := fmod(t * (14.0 if p2 else 6.0), 576.0)
		var c3_tint := Color(0.85, 0.28, 0.32, 0.85) if p2 else Color(1, 1, 1, 0.62)
		draw_texture_rect(tex["exe_bg_cave3"], Rect2(-ox, 0, 576, 262), false, c3_tint)
		draw_texture_rect(tex["exe_bg_cave3"], Rect2(576.0 - ox, 0, 576, 262), false, c3_tint)

	if tex.has("exe_bg_cave2"):
		var c2_tint := Color(0.82, 0.32, 0.32, 0.92) if p2 else Color(1, 1, 1, 0.86)
		draw_texture_rect(tex["exe_bg_cave2"], Rect2(0, -10, 576, 276), false, c2_tint)

	if p2 and tex.has("exe_bg_cave1"):
		draw_texture_rect(tex["exe_bg_cave1"], Rect2(0, -12, 576, 280), false, Color(0.95, 0.26, 0.30, 0.58))

	# Distant checkered Green Hill pillars flanking stage edges
	if tex.has("exe_pillar_tile"):
		var ptint := Color(0.62, 0.28, 0.30, 0.82) if p2 else Color(0.75, 0.56, 0.52, 0.78)
		draw_texture_rect(tex["exe_pillar_tile"], Rect2(14, 128, 60, 134), false, ptint)
		draw_texture_rect(tex["exe_pillar_tile"], Rect2(502, 128, 60, 134), false, ptint)

	# Crimson Theater Curtain top valance framing arena
	if tex.has("exe_curtain_top"):
		var ct := Color(0.85, 0.42, 0.45, 0.95) if p2 else Color(1, 1, 1, 0.92)
		draw_texture_rect(tex["exe_curtain_top"], Rect2(0, 34, 576, 24), false, ct)

	# Phase 2 Horror Background Props (revealed abruptly after CRT static burst!)
	if p2:
		var bg_poles := [
			["exe_body_8", 218.0, 260.0, 1.0, 1.0],
			["exe_body_10", 316.0, 260.0, 1.0, 9.0],
			["exe_body_11", 372.0, 260.0, 1.08, 0.0],
		]
		for item in bg_poles:
			if tex.has(item[0]):
				var bm: Texture2D = tex[item[0]]
				var sc: float = item[3]
				var pad: float = item[4] * sc
				var bw := bm.get_width() * sc
				var bh := bm.get_height() * sc
				draw_texture_rect(bm, Rect2(item[1] - bw * 0.5, item[2] - bh + pad, bw, bh), false, Color(0.86, 0.65, 0.65, 0.96))

	# Surface floor tiled with classic Round 1 checkered earth!
	if tex.has("exe_ground_tile"):
		var gt: Texture2D = tex["exe_ground_tile"]
		var gx := 0.0
		while gx < 576.0:
			draw_texture_rect(gt, Rect2(gx, 256, 128, 72), false)
			gx += 128.0
	else:
		draw_rect(Rect2(0, 256, 576, 68), Color(0.10, 0.04, 0.08, 1.0))
		draw_rect(Rect2(0, 256, 576, 4), Color(0.85, 0.22, 0.28, 1.0))

	# Two dodging platforms tiled with classic orange crust + checkered underside
	for px in [116.0, 446.0]:
		if tex.has("exe_plat_tile"):
			draw_texture_rect(tex["exe_plat_tile"], Rect2(px - 44.0, 184.0, 88.0, 22.0), false)
		else:
			draw_rect(Rect2(px - 44.0, 184.0, 88.0, 10.0), Color(0.24, 0.12, 0.18, 1.0))
			draw_rect(Rect2(px - 44.0, 184.0, 88.0, 3.0), Color(0.92, 0.35, 0.38, 1.0))

	# Phase 2 Bodies & Blood scattered along the floor & platforms!
	if p2:
		var floor_blood := [
			["exe_blood_2", 68.0, 256.0],
			["exe_blood_0", 174.0, 258.0],
			["exe_blood_3", 272.0, 256.0],
			["exe_blood_1", 394.0, 257.0],
			["exe_blood_2", 468.0, 256.0],
			["exe_blood_1", 116.0, 184.0],
			["exe_blood_0", 446.0, 184.0],
		]
		for bl in floor_blood:
			if tex.has(bl[0]):
				var bm: Texture2D = tex[bl[0]]
				draw_texture_rect(bm, Rect2(bl[1] - bm.get_width() * 0.5, bl[2] - bm.get_height() * 0.5, bm.get_width(), bm.get_height()), false)

		var floor_bodies := [
			["exe_body_0", 54.0, 262.0, 16.0],
			["exe_body_1", 162.0, 262.0, 16.0],
			["exe_body_2", 256.0, 262.0, 15.0],
			["exe_body_5", 342.0, 262.0, 15.0],
			["exe_body_6", 424.0, 262.0, 12.0],
			["exe_body_9", 108.0, 187.0, 14.0],
			["exe_body_4", 448.0, 187.0, 17.0],
		]
		for bd in floor_bodies:
			if tex.has(bd[0]):
				var bm: Texture2D = tex[bd[0]]
				draw_texture_rect(bm, Rect2(bd[1] - bm.get_width() * 0.5, bd[2] - bm.get_height() + bd[3], bm.get_width(), bm.get_height()), false)

	# Deadly Sega Genesis chrome-steel crimson-tipped spike bed on right corner!
	if tex.has("exe_spikes"):
		var spm: Texture2D = tex["exe_spikes"]
		draw_texture_rect(spm, Rect2(SPIKE_X0, 232.0, 48.0, 24.0), false)
		draw_texture_rect(spm, Rect2(SPIKE_X0 + 48.0, 232.0, 24.0, 24.0), false)
	else:
		var sx := SPIKE_X0
		while sx < SPIKE_X1:
			draw_colored_polygon(PackedVector2Array([
				Vector2(sx, 256.0),
				Vector2(sx + 6.0, 238.0),
				Vector2(sx + 12.0, 256.0),
			]), Color(0.76, 0.78, 0.86, 1.0))
			draw_colored_polygon(PackedVector2Array([
				Vector2(sx + 3.0, 247.0),
				Vector2(sx + 6.0, 238.0),
				Vector2(sx + 9.0, 247.0),
			]), Color(0.94, 0.16, 0.22, 1.0))
			sx += 11.3

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _on_menu_pressed() -> void:
	AudioManager.play_sfx("click")
	if GameManager.return_to_dev:
		GameManager.go_to_dev_room()
	else:
		GameManager.go_to_menu()
