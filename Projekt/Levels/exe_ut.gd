extends Control

# Undertale-style Sonic.exe battle — rendered at crisp 2x logical resolution (576x324 -> 1152x648)

const LOG_W := 576.0
const LOG_H := 324.0
const BOSS_MAX_HP := 180
const PLAYER_MAX_HP := 92
const MENU_RECT := Rect2(56.0, 132.0, 464.0, 112.0)
const BTN_LABELS := ["БОЙ", "ДЕЙСТВ.", "ВЕЩИ", "ПОЩАДА"]
const BTN_XS := [56.0, 176.0, 296.0, 416.0]
const BTN_Y := 280.0
const BTN_W := 104.0
const BTN_H := 32.0
const TAUNT_LINES := [
	"Я БОГ.",
	"НЕ УБЕЖИШЬ!",
	"ХА-ХА-ХА!",
	"СЛИШКОМ МЕДЛЕННО.",
	"ДУША МОЯ.",
	"ЭТО НЕ ИГРА.",
]

var tex: Dictionary = {}
var t: float = 0.0
var go_video_layer: CanvasLayer = null
var go_video_player: VideoStreamPlayer = null
var phase: String = "menu" # menu | sub_act | sub_item | sub_mercy | msg | fight_bar | slash | enemy_talk | dodge | win | shatter | gameover
var menu_idx: int = 0
var sub_idx: int = 0
var boss_hp: int = BOSS_MAX_HP
var player_hp: int = PLAYER_MAX_HP
var inv_t: float = 0.0
var hit_flash: float = 0.0
var shake_t: float = 0.0
var boss_bar_t: float = 0.0
var dmg_text: String = ""
var dmg_t: float = 0.0
var dmg_crit: bool = false
var msg_text: String = "* SONIC.EXE преграждает путь!"
var msg_next: String = "enemy_talk"
var speech_text: String = ""
var state_t: float = 0.0
var turn_i: int = 0
var taunt_count: int = 0
var atk_debuff: bool = false
var ring_boost: int = 0
var orange_left: int = 3
var juice_left: int = 1
var ring_left: int = 1
var zeike_cd: int = 0
var mercy_ready: bool = false
var cur_box: Rect2 = MENU_RECT
var tgt_box: Rect2 = MENU_RECT

# Fight bar
var bar_x: float = 0.0
var bar_dir: float = 1.0
var slash_t: float = 0.0
var pending_dmg: int = 0

# Bullet-hell dodge state
var soul_pos: Vector2 = Vector2(288.0, 190.0)
var cur_pat: String = "spikes_wave"
var pat_t: float = 0.0
var spawn_t: float = 0.0
var bullets: Array[Dictionary] = [] # p, v, r, kind
var beams: Array[Dictionary] = []   # horiz, pos, warn, life
var shards: Array[Dictionary] = []  # heart/boss shatter particles
var dust_t: float = 0.0
var boss_a: float = 1.0
var font: Font


func _ready() -> void:
	font = ThemeDB.fallback_font
	GameManager.is_playing = false
	GameManager.is_paused = false
	GameManager.is_intro = false
	GameManager.is_dying = false
	GameManager.is_game_over = false
	GameManager.boss_active = false
	GameManager.exe_arena_active = false
	get_tree().paused = false
	for n in [
		"exe_idle_0", "exe_idle_1", "exe_grin_0", "exe_grin_1",
		"exe_laugh_0", "exe_laugh_1", "exe_taunt_0", "exe_taunt_1", "exe_taunt_2",
		"exe_twitch_0", "exe_twitch_1", "exe_twitch_2",
	]:
		var p := "res://Assets/Sprites/%s.png" % n
		if ResourceLoader.exists(p):
			tex[n] = load(p)
	AudioManager.play_bgm("exe_chase")
	_reset_battle(false)


func _reset_battle(replay_bgm: bool = true) -> void:
	phase = "menu"
	menu_idx = 0
	sub_idx = 0
	boss_hp = BOSS_MAX_HP
	player_hp = PLAYER_MAX_HP
	inv_t = 0.0
	hit_flash = 0.0
	shake_t = 0.0
	boss_bar_t = 0.0
	dmg_t = 0.0
	msg_text = "* SONIC.EXE преграждает путь!"
	speech_text = ""
	turn_i = 0
	taunt_count = 0
	atk_debuff = false
	ring_boost = 0
	orange_left = 3
	juice_left = 1
	ring_left = 1
	zeike_cd = 0
	mercy_ready = false
	cur_box = MENU_RECT
	tgt_box = MENU_RECT
	bullets.clear()
	beams.clear()
	shards.clear()
	boss_a = 1.0
	if replay_bgm:
		AudioManager.play_bgm("exe_chase")


func _is_p2() -> bool:
	return boss_hp <= 90


func _soul_color() -> Color:
	var sk := GameManager.hero_skin
	if sk == "orange":
		return Color(1.0, 0.56, 0.14, 1.0)
	if sk == "mono_red":
		return Color(1.0, 0.14, 0.24, 1.0)
	return Color(1.0, 0.08, 0.14, 1.0)


func _process(delta: float) -> void:
	t += delta
	if inv_t > 0.0:
		inv_t = maxf(0.0, inv_t - delta)
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
	if shake_t > 0.0:
		shake_t = maxf(0.0, shake_t - delta)
	if boss_bar_t > 0.0:
		boss_bar_t = maxf(0.0, boss_bar_t - delta)
	if dmg_t > 0.0:
		dmg_t = maxf(0.0, dmg_t - delta)

	# Smooth Battle Box morphing
	cur_box.position = cur_box.position.lerp(tgt_box.position, minf(1.0, delta * 11.0))
	cur_box.size = cur_box.size.lerp(tgt_box.size, minf(1.0, delta * 11.0))

	for i in range(shards.size() - 1, -1, -1):
		var sh: Dictionary = shards[i]
		var sp_p: Vector2 = sh["p"]
		var sp_v: Vector2 = sh["v"]
		sp_p += sp_v * delta
		sp_v.y += 220.0 * delta
		sh["p"] = sp_p
		sh["v"] = sp_v
		sh["life"] = float(sh["life"]) - delta
		if float(sh["life"]) <= 0.0:
			shards.remove_at(i)

	match phase:
		"fight_bar":
			bar_x += bar_dir * 420.0 * delta
			if bar_x > 446.0:
				bar_x = 446.0
				_resolve_fight_hit(false)
		"slash":
			slash_t -= delta
			if slash_t <= 0.0:
				if boss_hp <= 0:
					_enter_win(false)
				else:
					_start_enemy_talk()
		"enemy_talk":
			state_t -= delta
			if state_t <= 0.0:
				_start_dodge_turn()
		"dodge":
			_update_dodge(delta)
		"win":
			dust_t += delta
			boss_a = maxf(0.0, boss_a - delta * 0.55)
		"shatter":
			state_t -= delta
			if state_t <= 0.0:
				_start_go_video()
		"go_video":
			pass

	queue_redraw()


func _start_go_video() -> void:
	if phase == "go_video":
		return
	phase = "go_video"
	AudioManager.stop_bgm()
	AudioManager.stop_all_sfx()
	var vpath: String = "res://exe_gameover.ogv"
	if not ResourceLoader.exists(vpath):
		phase = "gameover"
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
	if phase != "go_video":
		return
	if go_video_player:
		go_video_player.stop()
		go_video_player = null
	if go_video_layer:
		go_video_layer.queue_free()
		go_video_layer = null
	phase = "gameover"


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if phase == "go_video":
			return
		var mp := (event.position as Vector2) * 0.5
		_handle_click(mp)
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.keycode
	if phase == "go_video":
		if k in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER]:
			_finish_go_video()
		return
	if k == KEY_ESCAPE:
		if phase in ["sub_act", "sub_item", "sub_mercy"]:
			AudioManager.play_sfx("click")
			phase = "menu"
		else:
			_exit_to_dev()
		return
	if phase in ["win", "gameover"]:
		if k in [KEY_Z, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			AudioManager.play_sfx("click")
			_reset_battle(true)
		elif k == KEY_X:
			_exit_to_dev()
		return
	if phase == "menu":
		if k in [KEY_LEFT, KEY_A]:
			menu_idx = (menu_idx + 3) % 4
			AudioManager.play_sfx("click")
		elif k in [KEY_RIGHT, KEY_D]:
			menu_idx = (menu_idx + 1) % 4
			AudioManager.play_sfx("click")
		elif k in [KEY_Z, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_activate_menu(menu_idx)
	elif phase in ["sub_act", "sub_item", "sub_mercy"]:
		var max_n: int = 3 if phase in ["sub_act", "sub_item"] else 2
		if k in [KEY_UP, KEY_W]:
			sub_idx = (sub_idx + max_n - 1) % max_n
			AudioManager.play_sfx("click")
		elif k in [KEY_DOWN, KEY_S]:
			sub_idx = (sub_idx + 1) % max_n
			AudioManager.play_sfx("click")
		elif k == KEY_X:
			AudioManager.play_sfx("click")
			phase = "menu"
		elif k in [KEY_Z, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_activate_sub()
	elif phase == "msg":
		if k in [KEY_Z, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			AudioManager.play_sfx("click")
			if msg_next == "win_mercy":
				_enter_win(true)
			else:
				_start_enemy_talk()
	elif phase == "fight_bar":
		if k in [KEY_Z, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_resolve_fight_hit(true)


func _handle_click(mp: Vector2) -> void:
	if phase in ["win", "gameover"]:
		if Rect2(160.0, 198.0, 120.0, 30.0).has_point(mp):
			AudioManager.play_sfx("click")
			_reset_battle(true)
		elif Rect2(296.0, 198.0, 120.0, 30.0).has_point(mp):
			_exit_to_dev()
		return
	if phase == "fight_bar":
		_resolve_fight_hit(true)
		return
	if phase == "msg":
		AudioManager.play_sfx("click")
		if msg_next == "win_mercy":
			_enter_win(true)
		else:
			_start_enemy_talk()
		return
	if mp.y >= BTN_Y and mp.y <= BTN_Y + BTN_H:
		for i in range(4):
			if mp.x >= BTN_XS[i] and mp.x <= BTN_XS[i] + BTN_W:
				menu_idx = i
				if phase in ["menu", "sub_act", "sub_item", "sub_mercy"]:
					_activate_menu(i)
				return
	if phase in ["sub_act", "sub_item", "sub_mercy"]:
		var max_n: int = 3 if phase in ["sub_act", "sub_item"] else 2
		for i in range(max_n):
			var r := Rect2(74.0, 146.0 + float(i) * 30.0, 420.0, 26.0)
			if r.has_point(mp):
				sub_idx = i
				_activate_sub()
				return


func _activate_menu(idx: int) -> void:
	AudioManager.play_sfx("click")
	sub_idx = 0
	if idx == 0:
		phase = "fight_bar"
		bar_x = 18.0
		bar_dir = 1.0
		tgt_box = MENU_RECT
	elif idx == 1:
		phase = "sub_act"
	elif idx == 2:
		phase = "sub_item"
	else:
		phase = "sub_mercy"


func _activate_sub() -> void:
	if phase == "sub_act":
		if sub_idx == 0:
			msg_text = "* SONIC.EXE — АТК 99 ЗАЩ 10.\n* Ухмыляется и ждёт твоей ошибки."
			msg_next = "enemy_talk"
			AudioManager.play_sfx("click")
			phase = "msg"
		elif sub_idx == 1:
			taunt_count += 1
			atk_debuff = true
			if taunt_count >= 3:
				mercy_ready = true
			AudioManager.play_sfx("taunt")
			msg_text = "* Ты поддразниваешь SONIC.EXE!\n* Его атака на этот ход ослабла." if taunt_count < 3 else "* Ты довёл SONIC.EXE до ярости!\n* Кажется, открылась ПОЩАДА..."
			msg_next = "enemy_talk"
			phase = "msg"
		else:
			if zeike_cd <= 0:
				zeike_cd = 2
				var gain := mini(18, PLAYER_MAX_HP - player_hp)
				player_hp += gain
				AudioManager.play_sfx("powerup")
				msg_text = "* Где-то вдалеке пахнет апельсином...\n* Восстановлено %d ОЗ!" % gain
			else:
				AudioManager.play_sfx("click")
				msg_text = "* Зейк пока ещё занят апельсинами."
			msg_next = "enemy_talk"
			phase = "msg"
	elif phase == "sub_item":
		if sub_idx == 0:
			if orange_left > 0:
				orange_left -= 1
				var g1 := mini(36, PLAYER_MAX_HP - player_hp)
				player_hp += g1
				AudioManager.play_sfx("powerup")
				msg_text = "* Ты съел сочный Апельсин!\n* Восстановлено %d ОЗ." % g1
				msg_next = "enemy_talk"
				phase = "msg"
			else:
				AudioManager.play_sfx("click")
				msg_text = "* Апельсины закончились!"
				msg_next = "enemy_talk"
				phase = "msg"
		elif sub_idx == 1:
			if juice_left > 0:
				juice_left -= 1
				var g2 := mini(70, PLAYER_MAX_HP - player_hp)
				player_hp += g2
				AudioManager.play_sfx("powerup", 1.15)
				msg_text = "* Ты выпил Золотой сок!\n* Восстановлено %d ОЗ!" % g2
				msg_next = "enemy_talk"
				phase = "msg"
			else:
				AudioManager.play_sfx("click")
				msg_text = "* Золотой сок уже выпит!"
				msg_next = "enemy_talk"
				phase = "msg"
		else:
			if ring_left > 0:
				ring_left -= 1
				ring_boost += 14
				AudioManager.play_sfx("one_up")
				msg_text = "* Ты сжал Сломанное кольцо.\n* Следующий удар нанесёт +14 урона!"
				msg_next = "enemy_talk"
				phase = "msg"
			else:
				AudioManager.play_sfx("click")
				msg_text = "* Кольца больше нет."
				msg_next = "enemy_talk"
				phase = "msg"
	elif phase == "sub_mercy":
		if sub_idx == 0:
			if mercy_ready:
				AudioManager.play_sfx("powerup")
				msg_text = "* SONIC.EXE устал и отступает...\n* ...Ты победил через НАСМЕШКИ."
				msg_next = "win_mercy"
			else:
				AudioManager.play_sfx("exe_laugh")
				msg_text = "* SONIC.EXE смеётся.\n* «ПОЩАДА? В МОЁМ МИРЕ?!»"
				msg_next = "enemy_talk"
			phase = "msg"
		else:
			AudioManager.play_sfx("click")
			msg_text = "* Ты пытаешься сбежать...\n* ...Но дверь заперта."
			msg_next = "enemy_talk"
			phase = "msg"


func _resolve_fight_hit(pressed: bool) -> void:
	if not pressed:
		pending_dmg = 0
		dmg_text = "МИМО"
		dmg_crit = false
		AudioManager.play_sfx("click")
	else:
		var dist := absf(bar_x - 232.0) / 214.0
		var mult := maxf(0.25, 1.0 - dist * 0.85)
		dmg_crit = dist < 0.09
		pending_dmg = int(round((24.0 * mult + (12.0 if dmg_crit else 0.0) + float(ring_boost))))
		ring_boost = 0
		boss_hp = maxi(0, boss_hp - pending_dmg)
		dmg_text = "%d%s" % [pending_dmg, "!" if dmg_crit else ""]
		hit_flash = 0.25
		shake_t = 0.32 if dmg_crit else 0.18
		boss_bar_t = 1.05
		AudioManager.play_sfx("exe_hit", 1.15 if dmg_crit else 0.95)
		if boss_hp <= 90:
			AudioManager.play_bgm("exe_choke")
	dmg_t = 0.95
	slash_t = 0.58
	phase = "slash"


func _start_enemy_talk() -> void:
	if zeike_cd > 0:
		zeike_cd -= 1
	speech_text = TAUNT_LINES[(turn_i + (1 if _is_p2() else 0)) % TAUNT_LINES.size()]
	phase = "enemy_talk"
	state_t = 0.95
	AudioManager.play_sfx("exe_laugh", 0.95 if not _is_p2() else 1.12)
	var pats := ["spikes_wave", "ring_rain", "x_beams", "spiral_box", "dash_slash"]
	cur_pat = pats[turn_i % pats.size()]
	tgt_box = Rect2(146.0, 132.0, 284.0, 114.0) if cur_pat == "spikes_wave" else Rect2(174.0, 132.0, 228.0, 114.0)


func _start_dodge_turn() -> void:
	speech_text = ""
	phase = "dodge"
	pat_t = 4.6 if _is_p2() else 4.0
	spawn_t = 0.12
	bullets.clear()
	beams.clear()
	soul_pos = tgt_box.position + tgt_box.size * 0.5


func _update_dodge(delta: float) -> void:
	pat_t -= delta
	spawn_t -= delta
	var inp := Vector2(
		(1.0 if (Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) else 0.0) -
		(1.0 if (Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)) else 0.0),
		(1.0 if (Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)) else 0.0) -
		(1.0 if (Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)) else 0.0)
	)
	if inp.length() > 1.0:
		inp = inp.normalized()
	soul_pos += inp * 138.0 * delta
	soul_pos.x = clampf(soul_pos.x, tgt_box.position.x + 10.0, tgt_box.end.x - 10.0)
	soul_pos.y = clampf(soul_pos.y, tgt_box.position.y + 10.0, tgt_box.end.y - 10.0)

	var p2 := _is_p2()
	if spawn_t <= 0.0:
		match cur_pat:
			"spikes_wave":
				spawn_t = 0.58 if p2 else 0.72
				var from_l := randf() < 0.5
				var sx := tgt_box.position.x - 6.0 if from_l else tgt_box.end.x + 6.0
				var vx := (148.0 if p2 else 118.0) * (1.0 if from_l else -1.0)
				var gap_y := randf_range(tgt_box.position.y + 24.0, tgt_box.end.y - 24.0)
				for k in range(5):
					var by := tgt_box.position.y + 14.0 + float(k) * 21.0
					if absf(by - gap_y) > 20.0:
						bullets.append({"p": Vector2(sx, by), "v": Vector2(vx, 0.0), "r": 5.5, "kind": "bone"})
			"ring_rain":
				spawn_t = 0.24 if p2 else 0.34
				var rx := randf_range(tgt_box.position.x + 14.0, tgt_box.end.x - 14.0)
				bullets.append({"p": Vector2(rx, tgt_box.position.y - 8.0), "v": Vector2((soul_pos.x - rx) * 0.45, 138.0 if p2 else 110.0), "r": 5.5, "kind": "orb"})
			"x_beams":
				spawn_t = 0.85 if p2 else 1.05
				var hz := randf() < 0.5
				var pos_v := clampf(soul_pos.y if hz else soul_pos.x, (tgt_box.position.y + 16.0) if hz else (tgt_box.position.x + 16.0), (tgt_box.end.y - 16.0) if hz else (tgt_box.end.x - 16.0))
				beams.append({"horiz": hz, "pos": pos_v, "warn": 0.56, "life": 0.26})
				AudioManager.play_sfx("exe_teleport", 1.35)
			"spiral_box":
				spawn_t = 0.62 if p2 else 0.80
				var c := tgt_box.position + tgt_box.size * 0.5
				var cnt := 8 if p2 else 6
				for k in range(cnt):
					var ang := t * 1.9 + float(k) * (TAU / float(cnt))
					var sp := Vector2(c.x + cos(ang) * 112.0, c.y + sin(ang) * 76.0)
					var vel := (c - sp).normalized() * (102.0 if p2 else 84.0)
					bullets.append({"p": sp, "v": vel, "r": 5.5, "kind": "orb"})
			"dash_slash":
				spawn_t = 0.68 if p2 else 0.85
				var c := tgt_box.position + tgt_box.size * 0.5
				var ang := randf_range(-0.6, 0.6)
				for side in [-1.0, 1.0]:
					var start_p := Vector2(tgt_box.position.x - 12.0 if side > 0 else tgt_box.end.x + 12.0, clampf(soul_pos.y + sin(ang) * side * 36.0, tgt_box.position.y + 12.0, tgt_box.end.y - 12.0))
					bullets.append({"p": start_p, "v": Vector2(side * (175.0 if p2 else 142.0), 0.0), "r": 6.0, "kind": "slash"})
				AudioManager.play_sfx("exe_teleport", 1.15)

	# Update bullets
	for i in range(bullets.size() - 1, -1, -1):
		var b: Dictionary = bullets[i]
		b["p"] = b["p"] + b["v"] * delta
		if not tgt_box.grow(140.0).has_point(b["p"]):
			bullets.remove_at(i)
		elif b["p"].distance_to(soul_pos) < float(b["r"]) + 4.5:
			_hurt_soul(12 if p2 else 10)
			bullets.remove_at(i)

	# Update telegraph beams
	for i in range(beams.size() - 1, -1, -1):
		var bm: Dictionary = beams[i]
		if float(bm["warn"]) > 0.0:
			bm["warn"] = float(bm["warn"]) - delta
			if float(bm["warn"]) <= 0.0:
				AudioManager.play_sfx("lightning", 1.25)
				shake_t = maxf(shake_t, 0.16)
		else:
			bm["life"] = float(bm["life"]) - delta
			var hit := absf(soul_pos.y - float(bm["pos"])) < 10.0 if bool(bm["horiz"]) else absf(soul_pos.x - float(bm["pos"])) < 10.0
			if hit:
				_hurt_soul(15 if p2 else 12)
			if float(bm["life"]) <= 0.0:
				beams.remove_at(i)

	if pat_t <= 0.0 and phase == "dodge":
		bullets.clear()
		beams.clear()
		atk_debuff = false
		turn_i += 1
		tgt_box = MENU_RECT
		phase = "menu"
		msg_text = "* SONIC.EXE ухмыляется в темноте." if _is_p2() else "* Твой ход! Что будешь делать?"


func _hurt_soul(base_dmg: int) -> void:
	if inv_t > 0.0 or phase != "dodge":
		return
	var d := maxi(4, int(round(float(base_dmg) * (0.65 if atk_debuff else 1.0))))
	player_hp = maxi(0, player_hp - d)
	inv_t = 0.85
	shake_t = 0.24
	AudioManager.play_sfx("hurt")
	if player_hp <= 0:
		AudioManager.stop_bgm()
		AudioManager.play_sfx("death_spikes")
		phase = "shatter"
		state_t = 1.15
		bullets.clear()
		beams.clear()
		shards.clear()
		var sc := _soul_color()
		for _i in range(10):
			shards.append({"p": soul_pos, "v": Vector2(randf_range(-140.0, 140.0), randf_range(-170.0, -40.0)), "col": sc, "life": 1.1})


func _enter_win(mercy: bool) -> void:
	AudioManager.stop_bgm()
	AudioManager.play_sfx("boss_defeat" if not mercy else "powerup")
	phase = "win"
	dust_t = 0.0
	tgt_box = MENU_RECT
	msg_text = "* ТЫ ПОБЕДИЛ! (%s)\n* Получено 0 ОП и 9999 апельсинов!" % ("ПОЩАДА" if mercy else "БОЙ")
	for _i in range(42):
		shards.append({
			"p": Vector2(288.0 + randf_range(-24.0, 24.0), 66.0 + randf_range(-26.0, 26.0)),
			"v": Vector2(randf_range(-130.0, 130.0), randf_range(-160.0, 40.0)),
			"col": Color(0.95, 0.95, 0.98, 1.0) if (_i % 3 != 0) else Color(1.0, 0.24, 0.34, 1.0),
			"life": randf_range(0.7, 1.6),
		})


func _exit_to_dev() -> void:
	AudioManager.play_sfx("click")
	if GameManager.return_to_dev:
		GameManager.go_to_dev_room()
	else:
		GameManager.go_to_menu()


func _draw_txt(pos: Vector2, text: String, align: int, width: float, fsize: int, col: Color) -> void:
	var sc := size.x / LOG_W
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_string(font, pos * sc, text, align, width * sc, int(round(fsize * sc)), col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sc, sc))


func _draw_mtxt(pos: Vector2, text: String, align: int, width: float, fsize: int, max_lines: int, col: Color) -> void:
	var sc := size.x / LOG_W
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_multiline_string(font, pos * sc, text, align, width * sc, int(round(fsize * sc)), max_lines, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sc, sc))


func _draw_heart(p: Vector2, sz: float, col: Color) -> void:
	var pts := PackedVector2Array([
		p + Vector2(0.0, sz * 0.95),
		p + Vector2(-sz * 0.95, 0.0),
		p + Vector2(-sz * 0.95, -sz * 0.55),
		p + Vector2(-sz * 0.45, -sz * 0.95),
		p + Vector2(0.0, -sz * 0.45),
		p + Vector2(sz * 0.45, -sz * 0.95),
		p + Vector2(sz * 0.95, -sz * 0.55),
		p + Vector2(sz * 0.95, 0.0),
	])
	draw_colored_polygon(pts, col)


func _draw() -> void:
	var sx := Vector2(randf_range(-4.0, 4.0), randf_range(-3.0, 3.0)) if shake_t > 0.0 else Vector2.ZERO
	draw_set_transform(sx * 2.0, 0.0, Vector2(2.0, 2.0))
	draw_rect(Rect2(0, 0, LOG_W, LOG_H), Color(0, 0, 0, 1))
	if _is_p2() and phase != "win":
		draw_circle(Vector2(288.0, 68.0), 82.0 + sin(t * 6.0) * 6.0, Color(0.55, 0.02, 0.10, 0.22))

	# Sonic.exe sprite
	if boss_a > 0.02 and phase not in ["shatter", "gameover"]:
		var sname := "exe_idle_%d" % (int(t * 5.0) % 2)
		if hit_flash > 0.0 or phase == "win":
			sname = "exe_twitch_%d" % (int(t * 18.0) % 3)
		elif phase == "enemy_talk" or phase == "dodge":
			sname = "exe_grin_%d" % (int(t * 9.0) % 2) if _is_p2() else "exe_laugh_%d" % (int(t * 8.0) % 2)
		elif atk_debuff:
			sname = "exe_taunt_0"
		if tex.has(sname):
			var im: Texture2D = tex[sname]
			var sc := 1.55
			var dw := float(im.get_width()) * sc
			var dh := float(im.get_height()) * sc
			var bob := sin(t * (7.0 if _is_p2() else 3.2)) * 3.0
			var jx := sin(t * 55.0) * 4.0 if hit_flash > 0.0 else 0.0
			var mod := Color(1.0, 0.4, 0.4, boss_a) if hit_flash > 0.0 else Color(1.0, 1.0, 1.0, boss_a)
			draw_texture_rect(im, Rect2(288.0 - dw * 0.5 + jx, 70.0 - dh * 0.5 + bob, dw, dh), false, mod)

	# Boss HP bar & slash FX
	if boss_bar_t > 0.0:
		draw_rect(Rect2(218, 12, 140, 10), Color(0.22, 0.22, 0.24, 1.0))
		draw_rect(Rect2(218, 12, 140.0 * clampf(float(boss_hp) / float(BOSS_MAX_HP), 0.0, 1.0), 10), Color(0.18, 0.96, 0.24, 1.0))
		draw_rect(Rect2(218, 12, 140, 10), Color(1, 1, 1, 1), false, 1.5)
	if phase == "slash":
		var p := 1.0 - clampf(slash_t / 0.58, 0.0, 1.0)
		draw_line(Vector2(246, 36), Vector2(246 + 84 * p, 36 + 68 * p), Color(1.0, 0.95, 0.95, 1.0 - p * 0.5), 4.0)
	if dmg_t > 0.0 and dmg_text != "":
		var dy := 44.0 - (0.95 - dmg_t) * 28.0
		var dc := Color(1.0, 0.90, 0.24, 1.0) if dmg_crit else (Color(0.75, 0.78, 0.85, 1.0) if dmg_text == "МИМО" else Color(1.0, 0.20, 0.26, 1.0))
		_draw_txt(Vector2(240, dy), dmg_text, HORIZONTAL_ALIGNMENT_CENTER, 96.0, 20, dc)

	# Speech bubble
	if speech_text != "" and phase == "enemy_talk":
		draw_rect(Rect2(354, 34, 148, 36), Color(1, 1, 1, 1))
		draw_colored_polygon(PackedVector2Array([Vector2(354, 48), Vector2(342, 54), Vector2(354, 60)]), Color(1, 1, 1, 1))
		_draw_txt(Vector2(360, 56), speech_text, HORIZONTAL_ALIGNMENT_CENTER, 136.0, 12, Color(0, 0, 0, 1))

	# Battle Box
	if phase not in ["shatter", "gameover"]:
		draw_rect(cur_box, Color(0, 0, 0, 1))
		draw_rect(cur_box, Color(1, 1, 1, 1), false, 3.0)

	# Battle Box contents
	if phase in ["menu", "msg", "enemy_talk", "win"]:
		_draw_mtxt(Vector2(cur_box.position.x + 16.0, cur_box.position.y + 34.0), msg_text, HORIZONTAL_ALIGNMENT_LEFT, 432.0, 15, 4, Color(1, 1, 1, 1))
	elif phase == "sub_act":
		var items := ["* ОСМОТР", "* НАСМЕШКА (%d/3)" % taunt_count, "* ПОЗВАТЬ ЗЕЙКА"]
		for i in range(items.size()):
			var yy := 162.0 + float(i) * 30.0
			if sub_idx == i:
				_draw_heart(Vector2(82.0, yy - 5.0), 5.5, _soul_color())
			_draw_txt(Vector2(96.0, yy), items[i], HORIZONTAL_ALIGNMENT_LEFT, 380.0, 15, Color(1, 1, 0.35, 1) if sub_idx == i else Color(1, 1, 1, 1))
	elif phase == "sub_item":
		var items := ["* Апельсин (+36 ОЗ) ×%d" % orange_left, "* Золотой сок (+70 ОЗ) ×%d" % juice_left, "* Сломанное кольцо (+14 АТК) ×%d" % ring_left]
		for i in range(items.size()):
			var yy := 162.0 + float(i) * 30.0
			if sub_idx == i:
				_draw_heart(Vector2(82.0, yy - 5.0), 5.5, _soul_color())
			_draw_txt(Vector2(96.0, yy), items[i], HORIZONTAL_ALIGNMENT_LEFT, 380.0, 15, Color(1, 1, 0.35, 1) if sub_idx == i else Color(1, 1, 1, 1))
	elif phase == "sub_mercy":
		var items := ["* ПОЩАДИТЬ", "* ПОБЕГ"]
		for i in range(items.size()):
			var yy := 162.0 + float(i) * 30.0
			var mc := Color(1.0, 0.92, 0.25, 1.0) if (i == 0 and mercy_ready) else (Color(1, 1, 0.45, 1) if sub_idx == i else Color(1, 1, 1, 1))
			if sub_idx == i:
				_draw_heart(Vector2(82.0, yy - 5.0), 5.5, _soul_color())
			_draw_txt(Vector2(96.0, yy), items[i], HORIZONTAL_ALIGNMENT_LEFT, 380.0, 15, mc)
	elif phase == "fight_bar":
		# Classic Undertale target oval meter!
		var gx := cur_box.position.x
		var gy := cur_box.position.y
		draw_rect(Rect2(gx + 16, gy + 16, 432, 80), Color(0.08, 0.08, 0.10, 1.0))
		draw_rect(Rect2(gx + 16, gy + 16, 432, 80), Color(0.95, 0.35, 0.30, 0.35))
		draw_rect(Rect2(gx + 132, gy + 16, 200, 80), Color(1.0, 0.85, 0.25, 0.42))
		draw_rect(Rect2(gx + 210, gy + 16, 44, 80), Color(0.24, 1.0, 0.36, 0.72))
		draw_rect(Rect2(gx + bar_x - 3.0, gy + 12.0, 6.0, 88.0), Color(1, 1, 1, 1))
		_draw_txt(Vector2(gx, gy + 106.0), "НАЖМИ Z / ENTER / ПРОБЕЛ!", HORIZONTAL_ALIGNMENT_CENTER, 464.0, 11, Color(1, 0.9, 0.5, 0.85))
	elif phase == "dodge":
		for bm in beams:
			if bool(bm["horiz"]):
				var y := float(bm["pos"])
				if float(bm["warn"]) > 0.0:
					draw_line(Vector2(cur_box.position.x, y), Vector2(cur_box.end.x, y), Color(1.0, 0.85, 0.25, 0.75), 2.0)
				else:
					draw_rect(Rect2(cur_box.position.x, y - 8.0, cur_box.size.x, 16.0), Color(1.0, 0.14, 0.24, 0.72))
					draw_rect(Rect2(cur_box.position.x, y - 4.0, cur_box.size.x, 8.0), Color(1.0, 1.0, 1.0, 0.96))
			else:
				var x := float(bm["pos"])
				if float(bm["warn"]) > 0.0:
					draw_line(Vector2(x, cur_box.position.y), Vector2(x, cur_box.end.y), Color(1.0, 0.85, 0.25, 0.75), 2.0)
				else:
					draw_rect(Rect2(x - 8.0, cur_box.position.y, 16.0, cur_box.size.y), Color(1.0, 0.14, 0.24, 0.72))
					draw_rect(Rect2(x - 4.0, cur_box.position.y, 8.0, cur_box.size.y), Color(1.0, 1.0, 1.0, 0.96))
		for b in bullets:
			var bp: Vector2 = b["p"]
			if not cur_box.grow(6.0).has_point(bp):
				continue
			if str(b["kind"]) == "bone":
				draw_rect(Rect2(bp.x - 4.0, bp.y - 7.0, 8.0, 14.0), Color(1, 1, 1, 1))
			elif str(b["kind"]) == "slash":
				draw_line(bp + Vector2(-8, -8), bp + Vector2(8, 8), Color(1.0, 0.18, 0.28, 1.0), 3.0)
				draw_line(bp + Vector2(8, -8), bp + Vector2(-8, 8), Color(1.0, 0.9, 0.9, 1.0), 2.0)
			else:
				draw_circle(bp, float(b["r"]), Color(1.0, 0.18, 0.28, 1.0))
				draw_circle(bp, float(b["r"]) * 0.45, Color(1, 1, 1, 1))
		if inv_t <= 0.0 or int(t * 20.0) % 2 == 0:
			_draw_heart(soul_pos, 6.0, _soul_color())

	# Shatter shards
	for sh in shards:
		var sa := clampf(float(sh["life"]) / 1.0, 0.0, 1.0)
		var sc: Color = sh["col"]
		draw_rect(Rect2(sh["p"].x - 2.0, sh["p"].y - 2.0, 4.0, 4.0), Color(sc.r, sc.g, sc.b, sa))

	# Game Over / Victory buttons
	if phase in ["win", "gameover"]:
		if phase == "gameover":
			_draw_txt(Vector2(0, 134), "НЕ СДАВАЙСЯ, СМЕРТНЫЙ!", HORIZONTAL_ALIGNMENT_CENTER, LOG_W, 24, Color(1, 1, 1, 1))
			_draw_txt(Vector2(0, 162), "Сохрани решимость...", HORIZONTAL_ALIGNMENT_CENTER, LOG_W, 14, Color(1, 0.85, 0.35, 1))
		for bi in [[Rect2(160, 198, 120, 30), "ЗАНОВО"], [Rect2(296, 198, 120, 30), "В DEV ROOM"]]:
			draw_rect(bi[0], Color(0, 0, 0, 1))
			draw_rect(bi[0], Color(1, 0.86, 0.28, 1), false, 2.0)
			_draw_txt(Vector2(bi[0].position.x, bi[0].position.y + 20.0), bi[1], HORIZONTAL_ALIGNMENT_CENTER, bi[0].size.x, 14, Color(1, 0.9, 0.35, 1))

	# Bottom RPG HUD bar
	_draw_txt(Vector2(56, 270), "ГЕРОЙ  УР 19", HORIZONTAL_ALIGNMENT_LEFT, 160.0, 13, Color(1, 1, 1, 1))
	_draw_txt(Vector2(218, 270), "ОЗ", HORIZONTAL_ALIGNMENT_LEFT, 32.0, 13, Color(1, 1, 1, 1))
	draw_rect(Rect2(246, 258, 92, 13), Color(0.75, 0.08, 0.14, 1.0))
	draw_rect(Rect2(246, 258, 92.0 * clampf(float(player_hp) / float(PLAYER_MAX_HP), 0.0, 1.0), 13), Color(1.0, 0.92, 0.14, 1.0))
	_draw_txt(Vector2(346, 270), "%d / %d" % [player_hp, PLAYER_MAX_HP], HORIZONTAL_ALIGNMENT_LEFT, 90.0, 13, Color(1, 1, 1, 1))
	if _is_p2():
		_draw_txt(Vector2(444, 270), "ФАЗА 2", HORIZONTAL_ALIGNMENT_RIGHT, 76.0, 12, Color(1.0, 0.24, 0.30, 1.0))

	# 4 Action Buttons
	for i in range(4):
		var sel: bool = (menu_idx == i and phase in ["menu", "sub_act", "sub_item", "sub_mercy"])
		var bcol := Color(1.0, 0.92, 0.24, 1.0) if sel else Color(1.0, 0.56, 0.12, 1.0)
		var r := Rect2(BTN_XS[i], BTN_Y, BTN_W, BTN_H)
		draw_rect(r, Color(0, 0, 0, 1))
		draw_rect(r, bcol, false, 2.5)
		if sel:
			_draw_heart(Vector2(r.position.x + 14.0, r.position.y + 16.0), 5.0, _soul_color())
		_draw_txt(Vector2(r.position.x + (12.0 if sel else 0.0), r.position.y + 21.0), BTN_LABELS[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x - (12.0 if sel else 0.0), 13, bcol)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
