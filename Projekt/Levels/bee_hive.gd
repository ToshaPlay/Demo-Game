extends Node2D

const ARENA_W := 576.0
const ARENA_H := 324.0
const FLOOR_Y := 256.0
const MAX_HP := 4
const QUEEN_MAX_HP := 10

const PLATFORMS := [
	Vector2(112.0, 192.0),
	Vector2(464.0, 192.0),
	Vector2(288.0, 148.0),
]

const INTRO_LINES := [
	{"speaker": "РАБОЧАЯ ПЧЕЛА", "text": "Эй! Стой! Мы всё слышали..."},
	{"speaker": "СТРАЖНИК УЛЬЯ", "text": "Кто-то здесь НЕ уважает пчелок!"},
	{"speaker": "МАТКА УЛЬЯ", "text": "Пчелок уважаешь?! Отвечай!"},
	{"speaker": "ГЕРОЙ", "text": "...Ой. Похоже, переговоры сорвались."},
]

const BEE_QUOTES := [
	"Пчелок уважаешь?",
	"Жу-жу, неуважение!",
	"А ну уважай!",
	"Не тот улей!",
	"Где уважение?!",
	"За мёд и двор!",
]

const GUARD_QUOTES := [
	"Пчелок уважаешь?!",
	"Сейчас пожалишься!",
	"Ни шагу без поклона!",
	"В атаку, рой!",
]

const QUEEN_QUOTES := [
	"Пчелок уважаешь?!",
	"ПОЛУЧАЙ УВАЖЕНИЕ!",
	"СЛАДКАЯ МЕСТЬ!",
	"КЛОНИСЬ ПЕРЕД УЛЬЕМ!",
]

@onready var hero: CharacterBody2D = $Hero
@onready var hp_label: Label = $UI/TopBar/HBox/HpLabel
@onready var wave_label: Label = $UI/TopBar/HBox/WaveLabel
@onready var score_label: Label = $UI/TopBar/HBox/ScoreLabel
@onready var boss_bar: PanelContainer = $UI/BossBar
@onready var boss_hp_bar: ProgressBar = $UI/BossBar/VBox/HP
@onready var dialog_box: PanelContainer = $UI/DialogOverlay
@onready var dialog_speaker: Label = $UI/DialogOverlay/VBox/Speaker
@onready var dialog_line: Label = $UI/DialogOverlay/VBox/Line
@onready var end_box: CenterContainer = $UI/EndOverlay
@onready var end_title: Label = $UI/EndOverlay/Panel/VBox/EndTitle
@onready var end_sub: Label = $UI/EndOverlay/Panel/VBox/EndSub

var tex: Dictionary = {}
var t: float = 0.0
var phase: String = "intro" # intro | play | win | defeat
var intro_idx: int = 0
var wave: int = 0
var wave_banner_t: float = 0.0
var wave_banner_txt: String = ""
var hp: int = MAX_HP
var score: int = 0
var jars_got: int = 0
var defeated_count: int = 0
var invuln_t: float = 0.0
var post_hit_grace_t: float = 0.0
var kick_t: float = 0.0
var kick_cd: float = 0.0
var kick_dir: float = 1.0
var hitstop_t: float = 0.0
var shake_t: float = 0.0
var shake_mag: float = 0.0
var queen_summoned: bool = false
var pollen: Array = []
var bees: Array = []
var projs: Array = []
var jars: Array = []
var sparks: Array = []
var popups: Array = []
var bubble_layer: Node2D = null
var bubble_panels: Array = []
var bubble_labels: Array = []
var banner_label: Label = null


func _ready() -> void:
	GameManager.is_playing = true
	GameManager.is_intro = false
	GameManager.is_dying = false
	GameManager.is_game_over = false
	GameManager.level_finished = false
	GameManager.boss_active = false
	AudioManager.play_bgm("level2")
	if hero and hero.has_method("configure_camera"):
		hero.configure_camera(int(ARENA_W), int(ARENA_H))
	_load_textures()
	_style_panels()
	_init_pollen()
	_build_overlay_helpers()
	_start_intro()


func _load_textures() -> void:
	var names := [
		"bee_worker_0", "bee_worker_1",
		"bee_guard_0", "bee_guard_1",
		"bee_queen_0", "bee_queen_1",
		"bee_stinger", "bee_honey_glob",
		"bee_jar", "bee_hex_plat", "bee_bg_cell",
	]
	for nm in names:
		var path := "res://Assets/Sprites/%s.png" % nm
		if ResourceLoader.exists(path):
			tex[nm] = load(path)


func _style_panels() -> void:
	var dbox := StyleBoxFlat.new()
	dbox.bg_color = Color(0.14, 0.08, 0.02, 0.94)
	dbox.border_color = Color(1.0, 0.78, 0.22, 0.95)
	dbox.set_border_width_all(2)
	dbox.set_corner_radius_all(8)
	dbox.set_content_margin_all(12)
	dialog_box.add_theme_stylebox_override("panel", dbox)
	boss_bar.add_theme_stylebox_override("panel", dbox.duplicate())
	var ebox := dbox.duplicate()
	ebox.set_content_margin_all(20)
	var ep: PanelContainer = $UI/EndOverlay/Panel
	ep.add_theme_stylebox_override("panel", ebox)


func _init_pollen() -> void:
	pollen.clear()
	for i in range(28):
		pollen.append({
			"x": randf_range(12.0, ARENA_W - 12.0),
			"y": randf_range(44.0, FLOOR_Y - 6.0),
			"vy": randf_range(-10.0, -24.0),
			"vx": randf_range(-8.0, 8.0),
			"r": randf_range(1.0, 2.2),
			"ph": randf_range(0.0, TAU),
		})


func _build_overlay_helpers() -> void:
	# Crisp floating banner right under top bar
	banner_label = Label.new()
	banner_label.position = Vector2(188.0, 48.0)
	banner_label.custom_minimum_size = Vector2(200.0, 24.0)
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.add_theme_font_size_override("font_size", 16)
	banner_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.42, 1.0))
	banner_label.add_theme_color_override("font_outline_color", Color(0.16, 0.08, 0.0, 1.0))
	banner_label.add_theme_constant_override("outline_size", 4)
	banner_label.visible = false
	$UI.add_child(banner_label)
	# Pool of crisp speech bubbles rendered at 2x font / 0.5x scale in world coords
	bubble_layer = Node2D.new()
	bubble_layer.z_index = 40
	add_child(bubble_layer)
	for i in range(6):
		var pc := PanelContainer.new()
		pc.scale = Vector2(0.5, 0.5)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.14, 0.08, 0.02, 0.92)
		sb.border_color = Color(1.0, 0.80, 0.24, 0.96)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		pc.add_theme_stylebox_override("panel", sb)
		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62, 1.0))
		pc.add_child(lbl)
		pc.visible = false
		bubble_layer.add_child(pc)
		bubble_panels.append(pc)
		bubble_labels.append(lbl)


func _start_intro() -> void:
	phase = "intro"
	intro_idx = 0
	wave = 0
	hp = MAX_HP
	score = 0
	jars_got = 0
	defeated_count = 0
	invuln_t = 0.0
	post_hit_grace_t = 0.0
	kick_t = 0.0
	kick_cd = 0.0
	hitstop_t = 0.0
	queen_summoned = false
	bees.clear()
	projs.clear()
	jars.clear()
	sparks.clear()
	popups.clear()
	end_box.visible = false
	boss_bar.visible = false
	if hero:
		hero.global_position = Vector2(96.0, 232.0)
		hero.velocity = Vector2.ZERO
		hero.set_physics_process(false)
	# Preview hovering angry bees during the intro dialogue
	bees.append(_make_bee("worker", 412.0, 128.0))
	bees.append(_make_bee("guard", 488.0, 152.0))
	bees.append(_make_bee("queen", 448.0, 88.0))
	_show_intro_line()
	AudioManager.play_sfx("bee_honk")
	_refresh_hud()


func _show_intro_line() -> void:
	var item: Dictionary = INTRO_LINES[intro_idx]
	dialog_speaker.text = str(item["speaker"])
	dialog_line.text = str(item["text"])
	dialog_box.visible = true


func _advance_intro() -> void:
	AudioManager.play_sfx("click")
	intro_idx += 1
	if intro_idx >= INTRO_LINES.size():
		dialog_box.visible = false
		phase = "play"
		bees.clear()
		if hero:
			hero.set_physics_process(true)
		_spawn_wave(1)
	else:
		_show_intro_line()


func _make_bee(kind: String, x: float, y: float) -> Dictionary:
	var max_hp_b := 1
	var rad := 12.0
	var quote := "Пчелок уважаешь?"
	if kind == "guard":
		max_hp_b = 2
		rad = 14.0
		quote = GUARD_QUOTES[randi() % GUARD_QUOTES.size()]
	elif kind == "queen":
		max_hp_b = QUEEN_MAX_HP
		rad = 24.0
		quote = "Пчелок уважаешь?!"
	else:
		quote = BEE_QUOTES[randi() % BEE_QUOTES.size()]
	return {
		"kind": kind,
		"x": x,
		"y": y,
		"bx": x,
		"by": y,
		"vx": 0.0,
		"vy": 0.0,
		"hp": max_hp_b,
		"max_hp": max_hp_b,
		"rad": rad,
		"ph": randf_range(0.0, TAU),
		"cd": randf_range(1.1, 2.2),
		"dash_t": 0.0,
		"tele_t": 0.0,
		"dizzy_t": 0.0,
		"hurt_t": 0.0,
		"spawn_grace": 0.65,
		"dash_dir": -1.0,
		"atk_idx": 0,
		"quote": quote,
		"quote_t": 2.4 if kind == "queen" else 1.8,
		"quote_cd": randf_range(2.6, 5.2),
		"facing": -1.0,
	}


func _spawn_wave(w: int) -> void:
	wave = w
	AudioManager.play_sfx("bee_buzz")
	if w == 1:
		wave_banner_txt = "ВОЛНА 1: «Пчелок уважаешь?»"
		wave_banner_t = 2.6
		bees.append(_make_bee("worker", 412.0, 114.0))
		bees.append(_make_bee("worker", 506.0, 152.0))
	elif w == 2:
		wave_banner_txt = "ВОЛНА 2: СТРАЖА УЛЬЯ!"
		wave_banner_t = 2.6
		bees.append(_make_bee("guard", 436.0, 126.0))
		bees.append(_make_bee("worker", 292.0, 96.0))
		bees.append(_make_bee("guard", 514.0, 178.0))
		_spawn_jar(288.0, 122.0)
	elif w == 3:
		wave_banner_txt = "ВОЛНА 3: РОЙ НАСТУПАЕТ!"
		wave_banner_t = 2.6
		bees.append(_make_bee("guard", 132.0, 122.0))
		bees.append(_make_bee("guard", 488.0, 122.0))
		bees.append(_make_bee("worker", 296.0, 88.0))
		bees.append(_make_bee("worker", 422.0, 168.0))
	else:
		wave_banner_txt = "БОСС: МАТКА УЛЬЯ!"
		wave_banner_t = 3.0
		AudioManager.play_sfx("bee_honk")
		bees.append(_make_bee("queen", 438.0, 108.0))
		boss_bar.visible = true
		boss_hp_bar.max_value = QUEEN_MAX_HP
		boss_hp_bar.value = QUEEN_MAX_HP
		_spawn_jar(112.0, 168.0)
	_refresh_hud()


func _spawn_jar(x: float, y: float) -> void:
	jars.append({"x": x, "y": y, "ph": randf_range(0.0, TAU)})


func _burst(x: float, y: float, col: Color, count: int) -> void:
	for i in range(count):
		var ang := randf_range(0.0, TAU)
		var spd := randf_range(38.0, 148.0)
		sparks.append({
			"x": x,
			"y": y,
			"vx": cos(ang) * spd,
			"vy": sin(ang) * spd - 24.0,
			"col": col,
			"life": randf_range(0.24, 0.56),
			"max": 0.56,
			"sz": randf_range(2.0, 4.0),
		})


func _popup(x: float, y: float, txt: String, col: Color) -> void:
	popups.append({"x": x, "y": y, "txt": txt, "col": col, "life": 0.9})


func _bee_box(kind: String) -> Dictionary:
	if kind == "queen":
		return {"off_y": 4.0, "dmg_rx": 13.0, "dmg_ry": 10.0, "atk_rx": 19.5, "atk_ry": 15.0}
	if kind == "guard":
		return {"off_y": 2.0, "dmg_rx": 9.0, "dmg_ry": 6.5, "atk_rx": 13.5, "atk_ry": 10.5}
	return {"off_y": 2.0, "dmg_rx": 7.0, "dmg_ry": 5.0, "atk_rx": 11.5, "atk_ry": 8.5}


func _hero_kick_active() -> bool:
	if kick_t > 0.0:
		return true
	if hero and float(hero.get("dropkick_timer")) > 0.0:
		return true
	return false


func _hero_kick_dir() -> float:
	if hero and float(hero.get("dropkick_timer")) > 0.0:
		return float(hero.get("dropkick_dir"))
	return kick_dir


func _refresh_hud() -> void:
	var hearts := ""
	for i in range(MAX_HP):
		hearts += "♥" if i < hp else "♡"
	var god_tag := " [GOD]" if GameManager.debug_bee_godmode else ""
	hp_label.text = "HP: %s%s" % [hearts, god_tag]
	if wave >= 4:
		wave_label.text = "БОСС: МАТКА"
	else:
		wave_label.text = "Волна %d/3" % maxi(1, wave)
	score_label.text = "Очки: %d" % score


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var kc: int = event.keycode
	if kc == KEY_ESCAPE:
		_on_menu_pressed()
		return
	if phase == "intro":
		if kc in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_F]:
			_advance_intro()
		return
	if phase in ["win", "defeat"]:
		if kc in [KEY_R, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			AudioManager.play_sfx("click")
			_start_intro()
		return
	if phase == "play" and kc in [KEY_X, KEY_C, KEY_SHIFT]:
		_trigger_kick()


func _input(event: InputEvent) -> void:
	if phase == "intro" and event is InputEventMouseButton and event.pressed:
		_advance_intro()


func _trigger_kick() -> void:
	if kick_cd > 0.0 or not hero:
		return
	kick_t = 0.28
	kick_cd = 0.42
	var hdir := Input.get_axis("move_left", "move_right")
	if absf(hdir) > 0.1:
		kick_dir = signf(hdir)
	else:
		var sp: AnimatedSprite2D = hero.get_node_or_null("Sprite")
		if sp:
			kick_dir = -1.0 if sp.flip_h else 1.0
		elif absf(hero.velocity.x) > 8.0:
			kick_dir = signf(hero.velocity.x)
	# Drive the Hero's native dropkick so velocity & animation aren't overwritten by Hero._physics_process
	hero.dropkick_dir = kick_dir
	hero.dropkick_timer = 0.28
	hero.dropkick_cd = 0.44
	hero.dropkick_recoil_timer = 0.0
	hero.velocity = Vector2(kick_dir * 320.0, minf(hero.velocity.y, -95.0))
	AudioManager.play_sfx("dropkick", 1.15)
	_burst(hero.global_position.x + kick_dir * 14.0, hero.global_position.y, Color(1.0, 0.88, 0.34, 1.0), 8)


func _hurt_hero(msg: String) -> void:
	if invuln_t > 0.0 or post_hit_grace_t > 0.0 or phase != "play":
		return
	if GameManager.debug_bee_godmode:
		invuln_t = 0.42
		AudioManager.play_sfx("parry", 1.1)
		if hero:
			_burst(hero.global_position.x, hero.global_position.y, Color(0.45, 1.0, 0.65, 1.0), 8)
			_popup(hero.global_position.x, hero.global_position.y - 18.0, "НЕУЯЗВИМОСТЬ", Color(0.45, 1.0, 0.65, 1.0))
		return
	hp = maxi(0, hp - 1)
	invuln_t = 1.25
	shake_t = 0.28
	shake_mag = 5.0
	AudioManager.play_sfx("hurt")
	if hero:
		hero.velocity.y = -150.0
		_burst(hero.global_position.x, hero.global_position.y, Color(1.0, 0.42, 0.22, 1.0), 12)
		_popup(hero.global_position.x, hero.global_position.y - 18.0, msg, Color(1.0, 0.56, 0.36, 1.0))
	_refresh_hud()
	if hp <= 0:
		_finish_level(false)


func _finish_level(won: bool) -> void:
	phase = "win" if won else "defeat"
	dialog_box.visible = false
	boss_bar.visible = false
	if hero:
		hero.set_physics_process(false)
		hero.velocity = Vector2.ZERO
	end_box.visible = true
	if won:
		AudioManager.play_sfx("victory")
		end_title.text = "УЛЕЙ ПРИЗНАЛ ТЕБЯ! ПЧЁЛКИ УВАЖЕНЫ!"
		end_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.24, 1.0))
		end_sub.text = "Ты официально уважаешь пчелок. Держи почётную банку мёда!\nОчки: %d  •  Побеждено пчёл: %d  •  Банок мёда: %d" % [score, defeated_count, jars_got]
	else:
		AudioManager.play_sfx("bee_honk")
		end_title.text = "ПЧЕЛОК НАДО БЫЛО УВАЖАТЬ!"
		end_title.add_theme_color_override("font_color", Color(1.0, 0.44, 0.32, 1.0))
		end_sub.text = "Улей не простил дерзости. Попробуй ещё раз!\nОчки: %d  •  Волна: %d  •  Побеждено: %d" % [score, mini(wave, 4), defeated_count]


func _process(delta: float) -> void:
	t += delta
	for p in pollen:
		p["x"] = float(p["x"]) + (float(p["vx"]) + sin(t * 1.8 + float(p["ph"])) * 8.0) * delta
		p["y"] = float(p["y"]) + float(p["vy"]) * delta
		if float(p["y"]) < 42.0:
			p["y"] = FLOOR_Y - 4.0
			p["x"] = randf_range(12.0, ARENA_W - 12.0)
	if shake_t > 0.0:
		shake_t = maxf(0.0, shake_t - delta)
	if invuln_t > 0.0:
		invuln_t = maxf(0.0, invuln_t - delta)
	if post_hit_grace_t > 0.0:
		post_hit_grace_t = maxf(0.0, post_hit_grace_t - delta)
	if kick_t > 0.0:
		kick_t = maxf(0.0, kick_t - delta)
	if kick_cd > 0.0:
		kick_cd = maxf(0.0, kick_cd - delta)
	if hitstop_t > 0.0:
		hitstop_t = maxf(0.0, hitstop_t - delta)
		queue_redraw()
		return
	if wave_banner_t > 0.0:
		wave_banner_t = maxf(0.0, wave_banner_t - delta)
		banner_label.visible = true
		banner_label.text = wave_banner_txt
	else:
		banner_label.visible = false

	# Keep hero softly tinted during invulnerability, godmode, or kick
	if hero:
		if invuln_t > 0.0 and not GameManager.debug_bee_godmode and int(t * 16.0) % 2 == 0:
			hero.modulate = Color(1.0, 0.65, 0.55, 0.55)
		elif _hero_kick_active():
			hero.modulate = Color(1.0, 0.94, 0.58, 1.0)
		elif GameManager.debug_bee_godmode:
			hero.modulate = Color(0.84, 1.0, 0.88, 1.0)
		else:
			hero.modulate = Color(1, 1, 1, 1)

	if phase == "intro":
		for b in bees:
			b["ph"] = float(b["ph"]) + delta * 3.0
			b["y"] = float(b["by"]) + sin(float(b["ph"])) * 7.0
			b["quote_t"] = maxf(0.0, float(b["quote_t"]) - delta)
	elif phase == "play":
		_update_bees(delta)
		_update_projs(delta)
		_update_jars(delta)
		if bees.is_empty():
			if wave < 4:
				_spawn_wave(wave + 1)
			else:
				_finish_level(true)

	# Sparks & popups
	var new_sparks: Array = []
	for s in sparks:
		s["life"] = float(s["life"]) - delta
		if float(s["life"]) > 0.0:
			s["x"] = float(s["x"]) + float(s["vx"]) * delta
			s["y"] = float(s["y"]) + float(s["vy"]) * delta
			s["vy"] = float(s["vy"]) + 280.0 * delta
			new_sparks.append(s)
	sparks = new_sparks

	var new_pops: Array = []
	for pp in popups:
		pp["life"] = float(pp["life"]) - delta
		if float(pp["life"]) > 0.0:
			pp["y"] = float(pp["y"]) - 28.0 * delta
			new_pops.append(pp)
	popups = new_pops

	_update_bubbles()
	queue_redraw()


func _update_bees(delta: float) -> void:
	if not hero:
		return
	var hx: float = hero.global_position.x
	var hy: float = hero.global_position.y
	var alive: Array = []
	var kick_on := _hero_kick_active()
	var kdir := _hero_kick_dir()
	var kick_cx: float = hx + kdir * 10.0
	for b in bees:
		b["ph"] = float(b["ph"]) + delta * 3.6
		b["hurt_t"] = maxf(0.0, float(b["hurt_t"]) - delta)
		b["spawn_grace"] = maxf(0.0, float(b.get("spawn_grace", 0.0)) - delta)
		b["quote_t"] = maxf(0.0, float(b["quote_t"]) - delta)
		b["quote_cd"] = float(b["quote_cd"]) - delta
		var kind: String = str(b["kind"])
		var bx: float = float(b["x"])
		var by: float = float(b["y"])
		if float(b["dash_t"]) <= 0.0 and float(b["tele_t"]) <= 0.0:
			b["facing"] = -1.0 if hx < bx else 1.0

		if float(b["quote_cd"]) <= 0.0 and float(b["quote_t"]) <= 0.0:
			if kind == "queen":
				b["quote"] = QUEEN_QUOTES[randi() % QUEEN_QUOTES.size()]
			elif kind == "guard":
				b["quote"] = GUARD_QUOTES[randi() % GUARD_QUOTES.size()]
			else:
				b["quote"] = BEE_QUOTES[randi() % BEE_QUOTES.size()]
			b["quote_t"] = 2.0
			b["quote_cd"] = randf_range(3.6, 6.2)

		if kind == "worker":
			var tx: float = hx + sin(float(b["ph"]) * 0.7) * 110.0
			tx = clampf(tx, 34.0, ARENA_W - 34.0)
			var ty: float = clampf(float(b["by"]) + sin(float(b["ph"])) * 18.0, 62.0, 212.0)
			bx = lerpf(bx, tx, delta * 1.4)
			by = lerpf(by, ty, delta * 2.4)
			if float(b["spawn_grace"]) <= 0.0:
				b["cd"] = float(b["cd"]) - delta
				if float(b["cd"]) <= 0.0:
					b["cd"] = randf_range(2.2, 3.0)
					_shoot_stinger(bx, by + 2.0, hx, hy, 165.0)
		elif kind == "guard":
			if float(b["tele_t"]) > 0.0:
				b["tele_t"] = float(b["tele_t"]) - delta
				by += sin(t * 48.0) * 1.0
				if float(b["tele_t"]) <= 0.0:
					b["dash_t"] = 0.65
					var dd := signf(hx - bx)
					if dd == 0.0:
						dd = -1.0
					b["dash_dir"] = dd
					b["facing"] = dd
					b["vx"] = dd * 230.0
					b["vy"] = clampf((hy - by) * 1.5, -88.0, 88.0)
					AudioManager.play_sfx("bee_buzz", 1.25)
			elif float(b["dash_t"]) > 0.0:
				b["dash_t"] = float(b["dash_t"]) - delta
				bx += float(b["vx"]) * delta
				by += float(b["vy"]) * delta
				bx = clampf(bx, 28.0, ARENA_W - 28.0)
				by = clampf(by, 58.0, FLOOR_Y - 16.0)
			else:
				var gx: float = clampf(float(b["bx"]) + sin(float(b["ph"]) * 0.6) * 90.0, 42.0, ARENA_W - 42.0)
				var gy: float = clampf(float(b["by"]) + cos(float(b["ph"])) * 16.0, 66.0, 216.0)
				bx = lerpf(bx, gx, delta * 1.8)
				by = lerpf(by, gy, delta * 2.6)
				b["cd"] = float(b["cd"]) - delta
				if float(b["cd"]) <= 0.0:
					b["cd"] = randf_range(2.4, 3.4)
					b["tele_t"] = 0.55
					b["dash_dir"] = -1.0 if hx < bx else 1.0
					b["facing"] = float(b["dash_dir"])
					b["quote"] = "Пчелок уважаешь?!"
					b["quote_t"] = 1.6
		elif kind == "queen":
			boss_hp_bar.value = float(b["hp"])
			if int(b["hp"]) <= 5 and not queen_summoned:
				queen_summoned = true
				b["quote"] = "ВСЕМ УЛЬЕМ В АТАКУ!"
				b["quote_t"] = 2.6
				AudioManager.play_sfx("bee_honk")
				var sx_help: float = 500.0 if hx < ARENA_W * 0.5 else 76.0
				alive.append(_make_bee("worker", sx_help, 92.0))
				_spawn_jar(464.0 if hx < ARENA_W * 0.5 else 112.0, 166.0)
			if float(b["dizzy_t"]) > 0.0:
				b["dizzy_t"] = float(b["dizzy_t"]) - delta
				by = lerpf(by, 222.0, delta * 3.0)
			elif float(b["tele_t"]) > 0.0:
				b["tele_t"] = float(b["tele_t"]) - delta
				by = lerpf(by, 220.0, delta * 4.2)
				if float(b["tele_t"]) <= 0.0:
					b["dash_t"] = 0.96
					var qd: float = float(b.get("dash_dir", -1.0))
					b["facing"] = qd
					b["vx"] = qd * 255.0
					AudioManager.play_sfx("bee_honk")
			elif float(b["dash_t"]) > 0.0:
				b["dash_t"] = float(b["dash_t"]) - delta
				bx += float(b["vx"]) * delta
				by = clampf(by, 66.0, 222.0)
				if bx < 44.0 or bx > ARENA_W - 44.0:
					bx = clampf(bx, 44.0, ARENA_W - 44.0)
					b["dash_t"] = 0.0
					b["dizzy_t"] = 1.85
					shake_t = 0.25
					shake_mag = 5.0
					_popup(bx, by - 26.0, "ОЙ!", Color(1.0, 0.92, 0.36, 1.0))
				elif float(b["dash_t"]) <= 0.0:
					b["dizzy_t"] = 1.65
			else:
				var qx: float = 288.0 + sin(float(b["ph"]) * 0.6) * 160.0
				var qy: float = 104.0 + sin(float(b["ph"]) * 1.3) * 22.0
				bx = clampf(lerpf(bx, qx, delta * 1.6), 44.0, ARENA_W - 44.0)
				by = clampf(lerpf(by, qy, delta * 2.0), 66.0, 222.0)
				b["cd"] = float(b["cd"]) - delta
				if float(b["cd"]) <= 0.0:
					var ai: int = int(b["atk_idx"]) % 3
					b["atk_idx"] = int(b["atk_idx"]) + 1
					b["cd"] = 2.65
					if ai == 0:
						b["quote"] = "ПОЛУЧАЙ УВАЖЕНИЕ!"
						b["quote_t"] = 2.0
						var ang := atan2(hy - (by + 4.0), hx - bx)
						for spread in [-0.26, 0.0, 0.26]:
							projs.append({
								"kind": "stinger",
								"x": bx,
								"y": by + 4.0,
								"vx": cos(ang + spread) * 178.0,
								"vy": sin(ang + spread) * 178.0,
								"grav": 0.0,
								"life": 3.4,
							})
						AudioManager.play_sfx("bee_sting")
					elif ai == 1:
						b["quote"] = "СЛАДКАЯ МЕСТЬ!"
						b["quote_t"] = 2.0
						for gx_off in [-120.0, -40.0, 40.0, 120.0]:
							projs.append({
								"kind": "glob",
								"x": clampf(hx + gx_off, 28.0, ARENA_W - 28.0),
								"y": 54.0,
								"vx": randf_range(-16.0, 16.0),
								"vy": randf_range(24.0, 58.0),
								"grav": 210.0,
								"life": 4.2,
							})
						AudioManager.play_sfx("bee_buzz", 0.85)
					else:
						b["quote"] = "ПЧЕЛОК УВАЖАЕШЬ?!"
						b["quote_t"] = 2.2
						b["tele_t"] = 0.78
						var qdir := 1.0 if bx < 96.0 else (-1.0 if bx > ARENA_W - 96.0 else (-1.0 if hx < bx else 1.0))
						b["dash_dir"] = qdir
						b["facing"] = qdir
						AudioManager.play_sfx("bee_buzz", 0.72)

		bx = clampf(bx, 28.0 if kind != "queen" else 44.0, ARENA_W - (28.0 if kind != "queen" else 44.0))
		by = clampf(by, 56.0, FLOOR_Y - (14.0 if kind != "queen" else 22.0))
		b["x"] = bx
		b["y"] = by

		# Tight body hurtbox vs generous attack hitbox (aligned to sprite body ellipse!)
		var box := _bee_box(kind)
		var b_cy: float = by + float(box["off_y"])
		var atk_rx: float = float(box["atk_rx"])
		var atk_ry: float = float(box["atk_ry"])
		var dmg_rx: float = float(box["dmg_rx"])
		var dmg_ry: float = float(box["dmg_ry"])
		var can_hit_bee := float(b["hurt_t"]) <= 0.0
		var kick_overlap := kick_on and absf(kick_cx - bx) < (atk_rx + 16.5) and absf(hy - b_cy) < (atk_ry + 15.0)
		var stomp_overlap := hero.velocity.y >= -10.0 and absf(hx - bx) < (atk_rx + 8.5) and absf(hy - b_cy) < (atk_ry + 13.0) and hy < b_cy + 2.0
		var dmg_overlap := absf(hx - bx) < (dmg_rx + 6.5) and absf(hy - b_cy) < (dmg_ry + 10.5)

		if kick_overlap and can_hit_bee:
			b["hp"] = int(b["hp"]) - 1
			b["hurt_t"] = 0.50
			if kind == "queen" and float(b["dizzy_t"]) > 0.0:
				b["dizzy_t"] = maxf(0.25, float(b["dizzy_t"]) - 0.20)
			kick_t = 0.0
			post_hit_grace_t = 0.24
			hitstop_t = 0.045
			if hero.has_method("trigger_dropkick_recoil"):
				hero.dropkick_dir = kdir
				hero.trigger_dropkick_recoil(true)
			else:
				hero.velocity.x = -kdir * 165.0
				hero.velocity.y = -210.0
			AudioManager.play_sfx("stomp", 1.08)
			_burst(bx, b_cy, Color(1.0, 0.86, 0.28, 1.0), 14)
			_popup(bx, b_cy - 18.0, "ШЛЁП!", Color(1.0, 0.96, 0.48, 1.0))
			if kind == "queen":
				boss_hp_bar.value = float(maxi(0, int(b["hp"])))
		elif stomp_overlap and can_hit_bee:
			b["hp"] = int(b["hp"]) - 1
			b["hurt_t"] = 0.48
			if kind == "queen" and float(b["dizzy_t"]) > 0.0:
				b["dizzy_t"] = maxf(0.25, float(b["dizzy_t"]) - 0.20)
			post_hit_grace_t = 0.22
			hitstop_t = 0.035
			if hero.has_method("bounce_from_stomp"):
				hero.bounce_from_stomp()
			else:
				hero.velocity.y = -265.0
			AudioManager.play_sfx("stomp")
			_burst(bx, b_cy, Color(1.0, 0.86, 0.28, 1.0), 12)
			_popup(bx, b_cy - 18.0, "БОНК!", Color(1.0, 0.96, 0.48, 1.0))
			if kind == "queen":
				boss_hp_bar.value = float(maxi(0, int(b["hp"])))
		elif dmg_overlap and can_hit_bee and float(b["spawn_grace"]) <= 0.0 and not (kind == "queen" and float(b["dizzy_t"]) > 0.0):
			_hurt_hero("ПЧЕЛОК УВАЖАЙ!")

		if int(b["hp"]) > 0:
			alive.append(b)
		else:
			defeated_count += 1
			var pts := 1000 if kind == "queen" else (250 if kind == "guard" else 150)
			score += pts
			_burst(bx, b_cy, Color(1.0, 0.78, 0.20, 1.0), 24 if kind == "queen" else 14)
			_popup(bx, b_cy - 18.0, "+%d" % pts, Color(1.0, 0.94, 0.42, 1.0))
			AudioManager.play_sfx("boss_defeat" if kind == "queen" else "coin")
			if kind == "queen":
				boss_hp_bar.value = 0.0
				projs.clear()
			elif kind == "guard" and randf() < 0.45:
				_spawn_jar(bx, minf(by, FLOOR_Y - 18.0))
			_refresh_hud()
	bees = alive


func _shoot_stinger(x: float, y: float, tx: float, ty: float, spd: float) -> void:
	var ang := atan2(ty - y, tx - x)
	projs.append({
		"kind": "stinger",
		"x": x,
		"y": y,
		"vx": cos(ang) * spd,
		"vy": sin(ang) * spd,
		"grav": 0.0,
		"life": 3.4,
	})
	AudioManager.play_sfx("bee_sting", randf_range(0.92, 1.12))


func _update_projs(delta: float) -> void:
	if not hero:
		return
	var hx: float = hero.global_position.x
	var hy: float = hero.global_position.y
	var kick_on := _hero_kick_active()
	var kdir := _hero_kick_dir()
	var kick_cx: float = hx + kdir * 10.0
	var keep: Array = []
	for p in projs:
		p["life"] = float(p["life"]) - delta
		p["vy"] = float(p["vy"]) + float(p["grav"]) * delta
		p["x"] = float(p["x"]) + float(p["vx"]) * delta
		p["y"] = float(p["y"]) + float(p["vy"]) * delta
		var px: float = float(p["x"])
		var py: float = float(p["y"])
		if float(p["life"]) <= 0.0 or px < -20.0 or px > ARENA_W + 20.0 or py > FLOOR_Y + 6.0:
			continue
		if kick_on and absf(px - kick_cx) < 20.0 and absf(py - hy) < 18.0:
			_burst(px, py, Color(1.0, 0.90, 0.42, 1.0), 6)
			_popup(px, py - 10.0, "ПАРИ!", Color(1.0, 0.96, 0.56, 1.0))
			AudioManager.play_sfx("parry")
			score += 25
			_refresh_hud()
			continue
		if absf(px - hx) < 9.5 and absf(py - hy) < 12.0:
			_hurt_hero("ЖАЛО!")
			continue
		keep.append(p)
	projs = keep


func _update_jars(delta: float) -> void:
	if not hero:
		return
	var hx: float = hero.global_position.x
	var hy: float = hero.global_position.y
	var keep: Array = []
	for j in jars:
		j["ph"] = float(j["ph"]) + delta * 3.8
		var jx: float = float(j["x"])
		var jy: float = float(j["y"]) + sin(float(j["ph"])) * 3.5
		if absf(jx - hx) < 18.0 and absf(jy - hy) < 20.0:
			jars_got += 1
			score += 100
			hp = mini(MAX_HP, hp + 1)
			AudioManager.play_sfx("powerup")
			_burst(jx, jy, Color(1.0, 0.88, 0.24, 1.0), 12)
			_popup(jx, jy - 14.0, "МЁД! +1 HP", Color(1.0, 0.94, 0.44, 1.0))
			_refresh_hud()
			continue
		keep.append(j)
	jars = keep


func _update_bubbles() -> void:
	var idx := 0
	for b in bees:
		if idx >= bubble_panels.size():
			break
		if float(b["quote_t"]) > 0.0 and str(b["quote"]) != "":
			var pc: PanelContainer = bubble_panels[idx]
			var lbl: Label = bubble_labels[idx]
			lbl.text = str(b["quote"])
			pc.reset_size()
			var bw: float = pc.size.x * 0.5
			var bh: float = pc.size.y * 0.5
			var bx: float = clampf(float(b["x"]) - bw * 0.5, 14.0, ARENA_W - bw - 14.0)
			var by: float = maxf(46.0, float(b["y"]) - float(b["rad"]) - bh - 6.0)
			pc.position = Vector2(bx, by)
			pc.visible = true
			idx += 1
	for i in range(idx, bubble_panels.size()):
		bubble_panels[i].visible = false


func _draw() -> void:
	var sx := 0.0
	var sy := 0.0
	if shake_t > 0.0:
		sx = randf_range(-shake_mag, shake_mag)
		sy = randf_range(-shake_mag, shake_mag)
	draw_set_transform(Vector2(sx, sy), 0.0, Vector2.ONE)

	# Warm golden honeycomb backdrop
	draw_rect(Rect2(0, 0, ARENA_W, ARENA_H), Color(0.18, 0.10, 0.03, 1.0))
	if tex.has("bee_bg_cell"):
		var bg: Texture2D = tex["bee_bg_cell"]
		for gx in range(0, int(ARENA_W) + 64, 64):
			for gy in range(0, int(FLOOR_Y) + 56, 56):
				draw_texture(bg, Vector2(gx, gy), Color(1.0, 0.96, 0.84, 0.9))
	# Soft amber glow beams
	draw_circle(Vector2(288.0, 96.0), 160.0, Color(1.0, 0.72, 0.14, 0.10))
	draw_circle(Vector2(108.0, 128.0), 80.0, Color(1.0, 0.68, 0.12, 0.07))
	draw_circle(Vector2(468.0, 128.0), 80.0, Color(1.0, 0.68, 0.12, 0.07))

	# Floating golden pollen motes
	for p in pollen:
		draw_circle(Vector2(float(p["x"]), float(p["y"])), float(p["r"]), Color(1.0, 0.90, 0.42, 0.52))

	# Elevated honeycomb platforms
	for pl in PLATFORMS:
		if tex.has("bee_hex_plat"):
			draw_texture(tex["bee_hex_plat"], Vector2(pl.x - 44.0, pl.y - 6.0))
		else:
			draw_rect(Rect2(pl.x - 44.0, pl.y - 5.0, 88.0, 10.0), Color(0.95, 0.72, 0.18, 1.0))

	# Floor & walls
	draw_rect(Rect2(0, FLOOR_Y, ARENA_W, ARENA_H - FLOOR_Y), Color(0.28, 0.15, 0.04, 1.0))
	draw_rect(Rect2(0, FLOOR_Y, ARENA_W, 5.0), Color(1.0, 0.82, 0.24, 1.0))
	draw_rect(Rect2(0, FLOOR_Y + 5.0, ARENA_W, 4.0), Color(0.84, 0.48, 0.08, 1.0))
	for hx_i in range(0, int(ARENA_W), 24):
		draw_rect(Rect2(hx_i + 4, FLOOR_Y + 12, 16, 10), Color(0.42, 0.24, 0.06, 0.85))
	draw_rect(Rect2(0, 0, 12, ARENA_H), Color(0.22, 0.11, 0.03, 1.0))
	draw_rect(Rect2(ARENA_W - 12, 0, 12, ARENA_H), Color(0.22, 0.11, 0.03, 1.0))

	# Honey jars
	for j in jars:
		var jy: float = float(j["y"]) + sin(float(j["ph"])) * 3.5
		draw_circle(Vector2(float(j["x"]), jy), 13.0, Color(1.0, 0.82, 0.20, 0.22))
		if tex.has("bee_jar"):
			draw_texture(tex["bee_jar"], Vector2(float(j["x"]) - 10.0, jy - 11.0))

	# Bees & Queen
	var flap := 0 if int(t * 14.0) % 2 == 0 else 1
	for b in bees:
		var kind: String = str(b["kind"])
		var key := "bee_%s_%d" % [kind, flap]
		var bx: float = float(b["x"])
		var by: float = float(b["y"])
		var rad: float = float(b["rad"])
		if float(b["tele_t"]) > 0.0:
			var qd_draw: float = float(b.get("dash_dir", -1.0))
			var pulse_col := Color(1.0, 0.28, 0.16, 0.35 + 0.25 * sin(t * 32.0))
			var box_d := _bee_box(kind)
			draw_circle(Vector2(bx, by + float(box_d["off_y"])), float(box_d["atk_rx"]) + 4.0, pulse_col)
			var line_end_x := clampf(bx + qd_draw * (160.0 if kind == "queen" else 90.0), 20.0, ARENA_W - 20.0)
			draw_line(Vector2(bx, by + float(box_d["off_y"])), Vector2(line_end_x, by + float(box_d["off_y"])), Color(1.0, 0.38, 0.18, 0.85), 2.5)
			draw_line(Vector2(line_end_x, by + float(box_d["off_y"])), Vector2(line_end_x - qd_draw * 9.0, by + float(box_d["off_y"]) - 6.0), Color(1.0, 0.88, 0.24, 0.95), 2.0)
			draw_line(Vector2(line_end_x, by + float(box_d["off_y"])), Vector2(line_end_x - qd_draw * 9.0, by + float(box_d["off_y"]) + 6.0), Color(1.0, 0.88, 0.24, 0.95), 2.0)
		if float(b["dizzy_t"]) > 0.0:
			draw_circle(Vector2(bx + cos(t * 10.0) * 14.0, by - rad - 4.0), 3.0, Color(1.0, 0.96, 0.42, 0.9))
			draw_circle(Vector2(bx - cos(t * 10.0) * 14.0, by - rad - 4.0), 3.0, Color(1.0, 0.96, 0.42, 0.9))
		if tex.has(key):
			var bt: Texture2D = tex[key]
			var bw := float(bt.get_width())
			var bh := float(bt.get_height())
			var flip_x := float(b["facing"]) > 0.0
			var mod := Color(1.0, 0.40, 0.36, 1.0) if float(b["hurt_t"]) > 0.0 else Color(1, 1, 1, 1)
			var rect := Rect2(bx + bw * 0.5, by - bh * 0.5, -bw, bh) if flip_x else Rect2(bx - bw * 0.5, by - bh * 0.5, bw, bh)
			draw_texture_rect(bt, rect, false, mod)

	# Projectiles
	for p in projs:
		var pkey := "bee_stinger" if str(p["kind"]) == "stinger" else "bee_honey_glob"
		if tex.has(pkey):
			var pt: Texture2D = tex[pkey]
			var pw := float(pt.get_width())
			var ph := float(pt.get_height())
			draw_texture_rect(pt, Rect2(float(p["x"]) - pw * 0.5, float(p["y"]) - ph * 0.5, pw, ph), false)

	# Kick aura arc (reflects native hero dropkick OR X/C/Shift kick!)
	if _hero_kick_active() and hero:
		draw_circle(Vector2(hero.global_position.x + _hero_kick_dir() * 14.0, hero.global_position.y), 15.0, Color(1.0, 0.90, 0.34, 0.44))

	# Sparks
	for s in sparks:
		var alpha := clampf(float(s["life"]) / float(s["max"]), 0.0, 1.0)
		var col: Color = s["col"]
		var sz: float = float(s["sz"])
		draw_rect(Rect2(float(s["x"]) - sz * 0.5, float(s["y"]) - sz * 0.5, sz, sz), Color(col.r, col.g, col.b, alpha))

	# Popups (small crisp world labels)
	var font := ThemeDB.fallback_font
	for pp in popups:
		if font:
			var pcol: Color = pp["col"]
			pcol.a = clampf(float(pp["life"]) / 0.9, 0.0, 1.0)
			draw_string(font, Vector2(float(pp["x"]) - 28.0, float(pp["y"])), str(pp["txt"]), HORIZONTAL_ALIGNMENT_CENTER, 56, 11, pcol)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _on_menu_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.go_to_dev_room()
