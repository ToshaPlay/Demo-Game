extends Control

## РАЗЛОМ ГАНСО — Epic 20-Wave & Endless Gauntlet Overhaul
## Rift-Slayer hero sprites, Down+Jump Dropkick, 15 composite Glory Kill scenes,
## heavy VFX, overhauled Rift Arena, randomized 20 waves + toggleable Endless Mode.

const W := 576.0
const H := 324.0
const FLOOR_Y := 274.0
const GRAVITY := 860.0
const MAX_HP := 20
const TOTAL_WAVES := 20

const PLATS := [
	Rect2(54, 218, 86, 10),
	Rect2(436, 218, 86, 10),
	Rect2(228, 174, 120, 10),
	Rect2(248, 120, 80, 10),
]

const POOL_EARLY := ["experiment", "albino", "leapy", "orange", "milky"]
const POOL_MID := ["experiment", "albino", "leapy", "orange", "milky", "roza", "chompy", "voyager", "chik", "crystal", "icke"]
const POOL_ALL := ["experiment", "albino", "leapy", "orange", "milky", "roza", "chompy", "voyager", "chik", "crystal", "icke", "velvet", "shelly", "dune", "baron"]
const POOL_ELITES := ["baron", "velvet", "shelly", "dune"]

const DIALOGUE := [
	{"who": "baron", "name": "BARON", "col": Color(0.95, 0.30, 0.26), "txt": "Так вот он, хранитель Апельсина. Рыцарь-Капитан сломал нашу Печать — и теперь твой мир принадлежит Разлому."},
	{"who": "velvet", "name": "VELVET", "col": Color(1.0, 0.24, 0.26), "txt": "Как мило~ Прямо сам пришёл в нашу паутину. Детишки будут в восторге..."},
	{"who": "roza", "name": "ROZA", "col": Color(0.70, 0.97, 1.0), "txt": "Не замёрзни насмерть, герой. Хотя... здесь никто не платит за жалость."},
	{"who": "icke", "name": "ICKE", "col": Color(0.84, 0.54, 0.55), "txt": "Постойте в стороне! Я первым переломаю ему ноги!"},
	{"who": "hero", "name": "ГЕРОЙ", "col": Color(0.45, 0.90, 1.0), "txt": "Я вернул свет в Цитрус — закрою и ваш Разлом. Подходите все сразу!"},
	{"who": "baron", "name": "BARON", "col": Color(1.0, 0.78, 0.28), "txt": "Смелые слова. Пятнадцать бойцов. Двадцать волн. ПОКАЖИ НАМ СВОЮ ЧЕСТЬ!"},
]

const GLORY_KILLS := {
	"experiment": {"name": "КАЗНЬ В УПОР", "line": "Ничего личного... я повержен— погоди, ТЫ повержен!", "col": Color(1.0, 0.80, 0.57)},
	"albino": {"name": "БЕЛАЯ ВСПЫШКА", "line": "Глаза открыты... цель ликвидирована.", "col": Color(0.97, 0.94, 0.88)},
	"orange": {"name": "ТЯЖЁЛЫЙ УДАР И ЗАЛП", "line": "СЕГОДНЯ НЕ ТВОЙ ДЕНЬ, ПРИЯТЕЛЬ!", "col": Color(0.95, 0.75, 0.45)},
	"milky": {"name": "ЗАЧИСТКА ПРОТОКОЛ 03", "line": "Протокол 03 завершён. Противник нейтрализован.", "col": Color(0.86, 0.86, 0.86)},
	"leapy": {"name": "ПРЫЖОК НА БИС", "line": "ВРЕМЯ ШОУ! Камеры это сняли?!", "col": Color(0.88, 0.90, 0.42)},
	"chompy": {"name": "УКУС БЕЗДНЫ", "line": "Было ВЕСЕЛО! Обнимашки?", "col": Color(0.51, 0.58, 0.92)},
	"roza": {"name": "АБСОЛЮТНЫЙ НОЛЬ", "line": "Для тебя здесь... слишком холодно.", "col": Color(0.65, 0.96, 1.0)},
	"voyager": {"name": "ТЕНЕВОЙ ШКВАЛ", "line": "Хорошая работа... добыча...", "col": Color(0.82, 0.36, 0.72)},
	"baron": {"name": "КОРОЛЕВСКИЙ УДАР", "line": "Честь... восстановлена.", "col": Color(0.96, 0.32, 0.26)},
	"chik": {"name": "РЕЖУЩЕЕ ПИКЕ", "line": "Очередной инцидент на работе!", "col": Color(0.85, 0.36, 0.64)},
	"crystal": {"name": "БРОСОК ЯЗЫКОМ", "line": "Сложила тебя как раскладной стульчик! :33", "col": Color(0.40, 1.0, 0.55)},
	"velvet": {"name": "КОКОН ПАУТИНЫ", "line": "Из тебя выйдет отличный обед для деток~", "col": Color(1.0, 0.20, 0.24)},
	"icke": {"name": "КОМБО ПЕРЕЛОМА НОГ", "line": "Сильнее, быстрее и ЛУЧШЕ!", "col": Color(0.90, 0.50, 0.52)},
	"shelly": {"name": "КИСЛОТНЫЙ РАСПЛАВ", "line": "*стрекот* ...Кррк.", "col": Color(0.74, 1.0, 0.0)},
	"dune": {"name": "ПРЫЖОК ОХОТНИКА", "line": "Грррх.. Пещера.. Добыча..", "col": Color(0.82, 0.56, 0.56)},
}

const ENDLESS_BTN_RECT := Rect2(442, 6, 126, 20)

var hero_tex := {}
var gs_tex := {}
var gk_scene_tex := {}

var phase := "cutscene"  # cutscene | fight | glory_kill | gk_menu | win | gameover
var t := 0.0
var hit_stop := 0.0
var shake := 0.0
var flash_a := 0.0
var flash_col := Color.WHITE

# Cutscene
var dlg_idx := 0
var dlg_chars := 0.0

# Hero
var px := 110.0
var py := FLOOR_Y - 16.0
var vx := 0.0
var vy := 0.0
var facing := 1.0
var on_ground := true
var jumps_left := 2
var hp := MAX_HP
var hp_disp := float(MAX_HP)
var energy := 50.0
var invuln := 0.0
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := 1.0
var kick_t := 0.0
var kick_dir := 1.0
var kick_buf := 0.0
var frost_t := 0.0
var web_t := 0.0
var wave_r := -1.0
var wave_pos := Vector2.ZERO
var combo := 0
var combo_t := 0.0
var score := 0
var prev_on_ground := true

# Waves & Endless Mode
var wave_num := 1  # 1-based!
var wave_banner_t := 0.0
var wave_banner_txt := ""
var wave_banner_col := Color(1.0, 0.38, 0.56)
var endless_mode := false
var best_wave := 1
var rng := RandomNumberGenerator.new()

# Entities & VFX
var enemies: Array = []
var projs: Array = []
var capsules: Array = []
var popups: Array = []
var particles: Array = []
var afterimages: Array = []
var rings: Array = []
var flashes: Array = []
var bolts: Array = []
var embers: Array = []
var bolt_cd := 1.2
var after_cd := 0.0

# Glory Kill state
var gk_species := "baron"
var gk_t := 0.0
var gk_sel := 0

# Viewport scaling (logical 576x324 -> fills 1152x648 or any window size)
var _view_scale := 2.0
var _view_off := Vector2.ZERO
var _cur_off := Vector2.ZERO


func _update_view_metrics() -> Vector2:
	var vp := size
	if vp.x < 10.0 or vp.y < 10.0:
		vp = get_viewport_rect().size
	_view_scale = maxf(0.1, minf(vp.x / W, vp.y / H))
	_view_off = (vp - Vector2(W * _view_scale, H * _view_scale)) * 0.5
	return vp


func _screen_to_game(pos: Vector2) -> Vector2:
	_update_view_metrics()
	return (pos - _view_off) / _view_scale


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	set_process(true)
	set_process_input(true)
	rng.randomize()
	_update_view_metrics()
	_load_textures()
	_init_embers()
	AudioManager.play_bgm("gunsaw_boss")


func _load_textures() -> void:
	var h_keys := [
		"idle_0", "idle_1",
		"run_0", "run_1", "run_2", "run_3",
		"jump_0", "fall_0", "crouch",
		"dropkick_0", "hurt", "ko",
		"victory_0", "victory_1",
	]
	for hk in h_keys:
		var gg_path := "res://Assets/Sprites/gg_hero_%s.png" % hk
		var fb_path := "res://Assets/Sprites/hero_%s.png" % hk
		if ResourceLoader.exists(gg_path):
			hero_tex[hk] = load(gg_path)
		elif ResourceLoader.exists(fb_path):
			hero_tex[hk] = load(fb_path)

	for sid in GunsawData.ORDER:
		var d := {}
		for st in GunsawData.STATES:
			var sp_path: String = GunsawData.get_state_sprite_path(sid, st)
			if ResourceLoader.exists(sp_path):
				d[st] = load(sp_path)
		gs_tex[sid] = d
		var gkp := "res://Assets/Sprites/gk_scene_%s.png" % sid
		if ResourceLoader.exists(gkp):
			gk_scene_tex[sid] = load(gkp)


func _init_embers() -> void:
	embers.clear()
	for i in range(42):
		embers.append({
			"x": rng.randf_range(0.0, W),
			"y": rng.randf_range(0.0, FLOOR_Y),
			"vy": rng.randf_range(-28.0, -9.0),
			"vx": rng.randf_range(-10.0, 10.0),
			"s": rng.randf_range(1.0, 2.5),
			"col": Color(1.0, rng.randf_range(0.28, 0.72), rng.randf_range(0.45, 0.85), rng.randf_range(0.35, 0.85)),
		})


func _spawn_particles(pos: Vector2, count: int, col: Color, spd_min: float = 40.0, spd_max: float = 160.0, grav: float = 340.0, life_max: float = 0.52, sz: float = 2.4) -> void:
	if particles.size() > 260:
		return
	for i in range(count):
		var ang := rng.randf() * TAU
		var spd := rng.randf_range(spd_min, spd_max)
		particles.append({
			"x": pos.x,
			"y": pos.y,
			"vx": cos(ang) * spd,
			"vy": sin(ang) * spd - 24.0,
			"g": grav,
			"life": rng.randf_range(0.18, life_max),
			"max": life_max,
			"s": rng.randf_range(1.2, sz),
			"col": col,
		})


func _spawn_ring(pos: Vector2, col: Color, max_r: float = 46.0, spd: float = 220.0, lw: float = 3.0) -> void:
	rings.append({"x": pos.x, "y": pos.y, "r": 4.0, "max": max_r, "spd": spd, "lw": lw, "col": col})


func _spawn_muzzle(pos: Vector2, col: Color, rad: float = 14.0) -> void:
	flashes.append({"x": pos.x, "y": pos.y, "r": rad, "life": 0.11, "max": 0.11, "col": col})


func _spawn_afterimage(tint: Color) -> void:
	afterimages.append({
		"x": px,
		"y": py,
		"key": _hero_anim_key(),
		"flip": facing < 0.0,
		"life": 0.22,
		"max": 0.22,
		"col": tint,
	})


func _spawn_rift_bolt() -> void:
	var x0 := rng.randf_range(60.0, W - 60.0)
	var pts: PackedVector2Array = PackedVector2Array()
	var cx := x0
	var cy := 0.0
	pts.append(Vector2(cx, cy))
	for i in range(7):
		cy += rng.randf_range(26.0, 44.0)
		cx += rng.randf_range(-28.0, 28.0)
		pts.append(Vector2(cx, minf(cy, FLOOR_Y)))
	var cols := [Color(1.0, 0.28, 0.65), Color(0.55, 0.85, 1.0), Color(1.0, 0.72, 0.25)]
	bolts.append({"pts": pts, "life": 0.18, "max": 0.18, "col": cols[rng.randi() % cols.size()]})


func _toggle_endless() -> void:
	endless_mode = not endless_mode
	AudioManager.play_sfx("click", 1.25 if endless_mode else 0.85)
	_popup(Vector2(W * 0.5, 42.0), "БЕСКОНЕЧНЫЙ РЕЖИМ: %s" % ("ВКЛ" if endless_mode else "ВЫКЛ"), Color(0.45, 0.96, 1.0) if endless_mode else Color(1.0, 0.72, 0.42))
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mp: Vector2 = _screen_to_game(event.position)
		if mp.x >= ENDLESS_BTN_RECT.position.x and mp.x <= ENDLESS_BTN_RECT.end.x and mp.y >= ENDLESS_BTN_RECT.position.y and mp.y <= ENDLESS_BTN_RECT.end.y:
			if phase != "glory_kill" and phase != "gk_menu":
				_toggle_endless()
				return
		if phase == "cutscene":
			_advance_dialogue()
		elif phase == "gk_menu":
			_click_gk_menu(mp)
		return

	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.keycode

	if k == KEY_TAB or k == KEY_B:
		if phase != "glory_kill" and phase != "gk_menu":
			_toggle_endless()
			return

	if phase == "cutscene":
		if k == KEY_ESCAPE:
			_start_fight()
		elif k == KEY_SPACE or k == KEY_ENTER or k == KEY_Z or k == KEY_E:
			_advance_dialogue()
		return

	if phase == "gk_menu":
		var n: int = GunsawData.ORDER.size()
		if k == KEY_LEFT or k == KEY_A:
			gk_sel = (gk_sel - 1 + n) % n
		elif k == KEY_RIGHT or k == KEY_D:
			gk_sel = (gk_sel + 1) % n
		elif k == KEY_UP or k == KEY_W:
			gk_sel = (gk_sel - 5 + n) % n
		elif k == KEY_DOWN or k == KEY_S:
			gk_sel = (gk_sel + 5) % n
		elif k == KEY_ENTER or k == KEY_SPACE:
			_trigger_glory_kill(GunsawData.ORDER[gk_sel])
		elif k == KEY_ESCAPE or k == KEY_G:
			phase = "fight"
		return

	if k == KEY_ESCAPE:
		AudioManager.play_sfx("click", 0.9)
		GameManager.return_from_test_scene()
		return

	if k == KEY_R and (phase == "fight" or phase == "gameover" or phase == "win"):
		AudioManager.play_sfx("click", 1.1)
		_start_fight()
		return

	if k == KEY_G and (phase == "fight" or phase == "gameover" or phase == "win"):
		phase = "gk_menu"
		return

	if phase == "fight":
		var down_held := Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)
		var is_jump_key := (k == KEY_SPACE or k == KEY_W or k == KEY_UP)
		if k == KEY_SHIFT or k == KEY_Z or k == KEY_E:
			if dash_cd <= 0.0:
				dash_t = 0.19
				dash_cd = 0.52
				dash_dir = facing
				_spawn_ring(Vector2(px, py), Color(0.45, 0.96, 1.0, 0.85), 32.0, 190.0, 2.5)
				_spawn_particles(Vector2(px, py), 10, Color(0.45, 0.96, 1.0), 40.0, 140.0, 80.0, 0.28, 2.2)
				AudioManager.play_sfx("double_jump", 1.35)
		elif (k == KEY_C or k == KEY_X or (is_jump_key and down_held)) and kick_t <= 0.0:
			_trigger_dropkick()
		elif k == KEY_Q or k == KEY_F:
			if energy >= 100.0:
				_trigger_overdrive()
		elif is_jump_key and jumps_left > 0:
			vy = -305.0 if web_t > 0.0 else -365.0
			jumps_left -= 1
			on_ground = false
			_spawn_particles(Vector2(px, py + 12.0), 7, Color(0.75, 0.88, 1.0), 30.0, 95.0, 180.0, 0.28, 2.0)
			if jumps_left == 0:
				_spawn_ring(Vector2(px, py + 12.0), Color(0.45, 0.92, 1.0, 0.72), 24.0, 140.0, 2.0)
			AudioManager.play_sfx("jump" if jumps_left == 1 else "double_jump", 1.0)


func _trigger_dropkick() -> void:
	var dir_in := 0.0
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		dir_in += 1.0
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		dir_in -= 1.0
	if dir_in != 0.0:
		facing = dir_in
	kick_t = 0.30
	kick_dir = facing
	if on_ground:
		on_ground = false
		py -= 4.0
		vy = -175.0
	else:
		vy = -85.0
	vx = kick_dir * 425.0
	shake = maxf(shake, 3.0)
	_spawn_ring(Vector2(px, py), Color(1.0, 0.36, 0.42, 0.85), 34.0, 210.0, 2.5)
	_spawn_particles(Vector2(px, py), 12, Color(1.0, 0.56, 0.28), 55.0, 165.0, 110.0, 0.32, 2.4)
	AudioManager.play_sfx("dropkick", 1.02)


func _trigger_overdrive() -> void:
	energy = 0.0
	wave_r = 8.0
	wave_pos = Vector2(px, py)
	shake = 12.0
	hit_stop = 0.06
	flash_a = 0.65
	flash_col = Color(1.0, 0.86, 0.25)
	projs.clear()
	_spawn_ring(wave_pos, Color(1.0, 0.88, 0.28), 240.0, 560.0, 6.0)
	_spawn_ring(wave_pos, Color(0.45, 0.96, 1.0), 170.0, 420.0, 3.5)
	_spawn_particles(wave_pos, 32, Color(1.0, 0.90, 0.35), 90.0, 290.0, 120.0, 0.55, 3.2)
	_spawn_rift_bolt()
	AudioManager.play_sfx("shockwave", 1.0)
	for e in enemies:
		if not e["dead"]:
			_hurt_enemy(e, 2, true)


func _advance_dialogue() -> void:
	var txt: String = DIALOGUE[dlg_idx]["txt"]
	if dlg_chars < txt.length():
		dlg_chars = txt.length()
	else:
		dlg_idx += 1
		dlg_chars = 0.0
		AudioManager.play_sfx("click", 1.05)
		if dlg_idx >= DIALOGUE.size():
			_start_fight()


func _click_gk_menu(mp: Vector2) -> void:
	for i in range(GunsawData.ORDER.size()):
		var ci := i % 5
		var ri := int(i / 5.0)
		var r := Rect2(54 + ci * 94, 86 + ri * 58, 86, 48)
		if r.has_point(mp):
			gk_sel = i
			_trigger_glory_kill(GunsawData.ORDER[i])
			return


func _start_fight() -> void:
	phase = "fight"
	px = 110.0
	py = FLOOR_Y - 16.0
	vx = 0.0
	vy = 0.0
	facing = 1.0
	on_ground = true
	prev_on_ground = true
	jumps_left = 2
	hp = MAX_HP
	hp_disp = float(MAX_HP)
	energy = 50.0
	invuln = 0.0
	dash_t = 0.0
	dash_cd = 0.0
	kick_t = 0.0
	frost_t = 0.0
	web_t = 0.0
	wave_r = -1.0
	combo = 0
	combo_t = 0.0
	score = 0
	wave_num = 1
	enemies.clear()
	projs.clear()
	capsules.clear()
	popups.clear()
	particles.clear()
	afterimages.clear()
	rings.clear()
	flashes.clear()
	bolts.clear()
	flash_a = 0.85
	flash_col = Color(1.0, 0.25, 0.35)
	_spawn_rift_bolt()
	_spawn_wave(1)


func _build_wave_list(wnum: int) -> Array:
	var list: Array = []
	var count := 3
	var pool: Array = POOL_EARLY
	if wnum <= 2:
		count = 2
		pool = POOL_EARLY
	elif wnum <= 4:
		count = 3
		pool = POOL_MID
	elif wnum <= 9:
		count = 3 if (wnum % 2 == 1) else 4
		pool = POOL_ALL
	elif wnum <= 14:
		count = 4
		pool = POOL_ALL
	elif wnum <= 19:
		count = 4 if (wnum % 2 == 1) else 5
		pool = POOL_ALL
	elif wnum == 20:
		list.append("baron")
		count = 4
		pool = POOL_ALL
	else:
		count = mini(6, 4 + int((wnum - 18) / 3.0))
		pool = POOL_ALL
		if wnum % 5 == 0:
			list.append("baron")
			count -= 1

	# Elite waves at 5, 10, 15 guaranteed boss-tier Gunsaw!
	if wnum < 20 and wnum % 5 == 0:
		list.append(POOL_ELITES[rng.randi() % POOL_ELITES.size()])
		count = maxi(1, count - 1)

	for i in range(count):
		list.append(pool[rng.randi() % pool.size()])
	return list


func _spawn_wave(wnum: int) -> void:
	wave_num = wnum
	if wnum > best_wave:
		best_wave = wnum
	var row := _build_wave_list(wnum)
	var is_boss := (wnum == 20 or (wnum % 5 == 0))
	wave_banner_t = 2.3
	if wnum == 20:
		wave_banner_txt = "ФИНАЛЬНАЯ ВОЛНА 20 / 20"
		wave_banner_col = Color(1.0, 0.78, 0.24)
	elif wnum > TOTAL_WAVES:
		wave_banner_txt = "БЕСКОНЕЧНО • ВОЛНА %d" % wnum
		wave_banner_col = Color(0.55, 0.94, 1.0)
	elif is_boss:
		wave_banner_txt = "ЭЛИТНАЯ ВОЛНА %d / %d" % [wnum, TOTAL_WAVES]
		wave_banner_col = Color(1.0, 0.42, 0.26)
	else:
		wave_banner_txt = "ВОЛНА %d / %d" % [wnum, TOTAL_WAVES]
		wave_banner_col = Color(1.0, 0.38, 0.56)

	var hp_bonus := int(wnum / 6.0)
	var speed_mult := 1.0 + minf(0.85, float(wnum - 1) * 0.032)
	var n := row.size()
	for i in range(n):
		var sid: String = row[i]
		var sp: Dictionary = GunsawData.get_spec(sid)
		var base_hp: int = sp["hp"] + (2 if sid == "baron" else 0) + hp_bonus
		var sx := 210.0 + (float(i) / maxf(1.0, float(n - 1))) * 310.0 if n > 1 else 380.0
		sx = clampf(sx + rng.randf_range(-20.0, 20.0), 160.0, 535.0)
		var sy := FLOOR_Y - 14.0
		if n >= 4 and i % 3 == 2:
			sy = 160.0  # Spawn some on mid platform for vertical chaos!
		enemies.append({
			"id": sid,
			"sp": sp,
			"x": sx,
			"y": sy,
			"vx": 0.0,
			"vy": 0.0,
			"dir": -1.0,
			"hp": base_hp,
			"max_hp": base_hp,
			"spd_mult": speed_mult,
			"state": "alert",
			"st_t": 0.55,
			"atk_cd": sp["atk_cd"] * rng.randf_range(0.55, 1.15) / speed_mult,
			"burst": 0,
			"burst_t": 0.0,
			"flash": 0.0,
			"dead": false,
			"dead_t": 0.0,
			"tongue_t": 0.0,
			"tongue_len": 0.0,
			"rage": false,
		})
		_spawn_ring(Vector2(sx, sy), sp["color"], 36.0, 175.0, 2.5)
		_spawn_particles(Vector2(sx, sy), 10, sp["color"], 35.0, 130.0, 110.0, 0.42, 2.4)

	if wnum > 1 and (is_boss or wnum > TOTAL_WAVES):
		capsules.append({"x": W * 0.5 + rng.randf_range(-80.0, 80.0), "y": 90.0, "vy": 0.0, "life": 12.0})
	_spawn_rift_bolt()
	AudioManager.play_sfx("lightning", 1.15 if is_boss else 1.0)
	shake = 7.0 if is_boss else 4.5


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	t += dt
	flash_a = maxf(0.0, flash_a - dt * 2.4)
	shake = maxf(0.0, shake - dt * 24.0)
	hp_disp = lerpf(hp_disp, float(hp), minf(1.0, dt * 9.0))
	if wave_banner_t > 0.0:
		wave_banner_t -= dt

	_update_vfx(dt)

	if phase == "cutscene":
		var txt: String = DIALOGUE[dlg_idx]["txt"]
		var prev := int(dlg_chars)
		dlg_chars = minf(txt.length(), dlg_chars + dt * 36.0)
		if int(dlg_chars) > prev and int(dlg_chars) % 3 == 0:
			var w: String = DIALOGUE[dlg_idx]["who"]
			AudioManager.play_sfx("text_blip", 1.05 if w == "hero" else 0.85)
		queue_redraw()
		return

	if phase == "glory_kill":
		gk_t += dt
		if gk_t >= 3.0:
			phase = "gameover"
		queue_redraw()
		return

	if phase != "fight":
		queue_redraw()
		return

	if hit_stop > 0.0:
		hit_stop -= dt
		queue_redraw()
		return

	invuln = maxf(0.0, invuln - dt)
	dash_cd = maxf(0.0, dash_cd - dt)
	frost_t = maxf(0.0, frost_t - dt)
	web_t = maxf(0.0, web_t - dt)
	if combo_t > 0.0:
		combo_t -= dt
		if combo_t <= 0.0:
			combo = 0
	if wave_r >= 0.0:
		wave_r += dt * 560.0
		if wave_r > 460.0:
			wave_r = -1.0

	_update_hero(dt)
	_update_enemies(dt)
	_update_projectiles(dt)
	_update_capsules(dt)
	_update_popups(dt)

	var alive := 0
	for e in enemies:
		if not e["dead"]:
			alive += 1
	if alive == 0:
		if wave_num < TOTAL_WAVES or endless_mode:
			_spawn_wave(wave_num + 1)
		else:
			phase = "win"
			flash_a = 0.9
			flash_col = Color(1.0, 0.90, 0.25)
			_spawn_particles(Vector2(px, py), 45, Color(1.0, 0.92, 0.35), 60.0, 260.0, 140.0, 0.85, 3.0)
			AudioManager.play_sfx("victory", 1.0)
			AudioManager.play_bgm("ending_true")
	queue_redraw()


func _update_vfx(dt: float) -> void:
	bolt_cd -= dt
	if bolt_cd <= 0.0:
		bolt_cd = rng.randf_range(0.85, 2.4)
		_spawn_rift_bolt()

	for em in embers:
		em["x"] += em["vx"] * dt + sin(t * 2.1 + em["y"] * 0.05) * 8.0 * dt
		em["y"] += em["vy"] * dt
		if em["y"] < -4.0:
			em["y"] = FLOOR_Y + 4.0
			em["x"] = rng.randf_range(0.0, W)

	var alive_p: Array = []
	for p in particles:
		p["life"] -= dt
		p["vy"] += p["g"] * dt
		p["x"] += p["vx"] * dt
		p["y"] += p["vy"] * dt
		if p["life"] > 0.0:
			alive_p.append(p)
	particles = alive_p

	var alive_af: Array = []
	for af in afterimages:
		af["life"] -= dt
		if af["life"] > 0.0:
			alive_af.append(af)
	afterimages = alive_af

	var alive_r: Array = []
	for r in rings:
		r["r"] += r["spd"] * dt
		if r["r"] < r["max"]:
			alive_r.append(r)
	rings = alive_r

	var alive_f: Array = []
	for fl in flashes:
		fl["life"] -= dt
		if fl["life"] > 0.0:
			alive_f.append(fl)
	flashes = alive_f

	var alive_b: Array = []
	for bl in bolts:
		bl["life"] -= dt
		if bl["life"] > 0.0:
			alive_b.append(bl)
	bolts = alive_b


func _update_hero(dt: float) -> void:
	var spd := 228.0
	if frost_t > 0.0:
		spd *= 0.68
	if web_t > 0.0:
		spd *= 0.60
	var inp := 0.0
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		inp += 1.0
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		inp -= 1.0
	if inp != 0.0 and dash_t <= 0.0 and kick_t <= 0.0:
		facing = inp

	after_cd -= dt
	if dash_t > 0.0:
		dash_t -= dt
		vx = dash_dir * 455.0
		vy = 0.0
		if after_cd <= 0.0:
			after_cd = 0.032
			_spawn_afterimage(Color(0.38, 0.96, 1.0, 0.68))
	elif kick_t > 0.0:
		kick_t -= dt
		vx = kick_dir * 405.0
		vy += GRAVITY * 0.42 * dt
		if after_cd <= 0.0:
			after_cd = 0.032
			_spawn_afterimage(Color(1.0, 0.34, 0.44, 0.65))
	else:
		vx = lerpf(vx, inp * spd, minf(1.0, dt * 15.0))
		vy += GRAVITY * dt

	var prev_y := py
	px = clampf(px + vx * dt, 18.0, W - 18.0)
	py += vy * dt

	prev_on_ground = on_ground
	on_ground = false
	var drop_held := Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)
	if vy >= 0.0 and not drop_held:
		for pl in PLATS:
			if px >= pl.position.x - 6.0 and px <= pl.end.x + 6.0 and prev_y + 15.0 <= pl.position.y + 8.0 and py + 15.0 >= pl.position.y:
				py = pl.position.y - 15.0
				vy = 0.0
				on_ground = true
				jumps_left = 2
				kick_t = 0.0
				break

	if py + 15.0 >= FLOOR_Y:
		py = FLOOR_Y - 15.0
		vy = 0.0
		on_ground = true
		jumps_left = 2
		kick_t = 0.0

	if on_ground and not prev_on_ground:
		_spawn_particles(Vector2(px, py + 14.0), 6, Color(0.88, 0.62, 0.85), 25.0, 85.0, 180.0, 0.25, 2.0)

	# Dropkick / Dash attack hitbox
	var atk_r := 32.0 if kick_t > 0.0 else (26.0 if dash_t > 0.0 else 0.0)
	for e in enemies:
		if e["dead"]:
			continue
		var d := Vector2(px - e["x"], py - e["y"]).length()
		if atk_r > 0.0 and d < atk_r and e["flash"] <= 0.0:
			var dmg := 2 if (kick_t > 0.0 and dash_t <= 0.0) else 1
			_hurt_enemy(e, dmg, false)
			_spawn_ring(Vector2(e["x"], e["y"]), Color(1.0, 0.84, 0.35), 36.0, 210.0, 3.0)
			if kick_t > 0.0:
				vy = -245.0
				vx = -kick_dir * 135.0
				kick_t = 0.0
		elif vy > 40.0 and absf(px - e["x"]) < 20.0 and py + 12.0 > e["y"] - 18.0 and py < e["y"] + 4.0 and e["flash"] <= 0.0:
			_hurt_enemy(e, 1, false)
			vy = -295.0
			jumps_left = 1


func _update_enemies(dt: float) -> void:
	var alive_list: Array = []
	for e in enemies:
		e["flash"] = maxf(0.0, e["flash"] - dt)
		if e["dead"]:
			e["dead_t"] += dt
			e["vy"] += GRAVITY * dt
			e["y"] += e["vy"] * dt
			if e["dead_t"] < 0.72:
				alive_list.append(e)
			continue

		var sid: String = e["id"]
		var sp: Dictionary = e["sp"]
		var sm: float = e["spd_mult"]
		var dx: float = px - float(e["x"])
		var dist := absf(dx)
		e["dir"] = 1.0 if dx >= 0.0 else -1.0

		if e["st_t"] > 0.0:
			e["st_t"] -= dt
			if e["st_t"] <= 0.0:
				e["state"] = "move"

		var move_s: float = float(sp["speed"]) * sm * (1.55 if e["rage"] else 1.0)
		var pref: float = 165.0 if sid in ["orange", "albino", "baron", "shelly", "velvet"] else 86.0
		if e["state"] == "move":
			if dist > pref + 22.0:
				e["vx"] = float(e["dir"]) * move_s
			elif dist < pref - 24.0:
				e["vx"] = -float(e["dir"]) * move_s * 0.65
			else:
				e["vx"] = 0.0
			e["x"] = clampf(float(e["x"]) + float(e["vx"]) * dt, 24.0, W - 24.0)

		var gm: float = 0.48 if (sp["trait"] == "glide" and float(e["vy"]) > 0.0) else 1.0
		e["vy"] = float(e["vy"]) + GRAVITY * gm * dt
		var prev_ey: float = e["y"]
		e["y"] = float(e["y"]) + float(e["vy"]) * dt
		var grounded := false
		if e["vy"] >= 0.0:
			for pl in PLATS:
				if e["x"] >= pl.position.x - 4.0 and e["x"] <= pl.end.x + 4.0 and prev_ey + 14.0 <= pl.position.y + 8.0 and e["y"] + 14.0 >= pl.position.y:
					e["y"] = pl.position.y - 14.0
					e["vy"] = 0.0
					grounded = true
					break
		if e["y"] + 14.0 >= FLOOR_Y:
			e["y"] = FLOOR_Y - 14.0
			e["vy"] = 0.0
			grounded = true

		if e["tongue_t"] > 0.0:
			e["tongue_t"] -= dt
			e["tongue_len"] = sin(clampf(float(e["tongue_t"]) / 0.45, 0.0, 1.0) * PI) * 165.0
			if absf((float(e["x"]) + float(e["dir"]) * float(e["tongue_len"])) - px) < 22.0 and absf(float(e["y"]) - py) < 28.0:
				_damage_hero(sid, 2, e["x"])
				e["tongue_t"] = 0.0
				e["tongue_len"] = 0.0
		else:
			e["tongue_len"] = 0.0

		if e["burst"] > 0:
			e["burst_t"] -= dt
			if e["burst_t"] <= 0.0:
				_fire_enemy(e)
				e["burst"] -= 1
				e["burst_t"] = 0.14
		else:
			e["atk_cd"] -= dt
			if e["atk_cd"] <= 0.0:
				e["state"] = "attack"
				e["st_t"] = 0.34
				e["atk_cd"] = float(sp["atk_cd"]) * rng.randf_range(0.85, 1.2) / (1.35 if e["rage"] else sm)
				if sid == "leapy" and grounded:
					e["vy"] = -295.0
					_fire_enemy(e)
				elif sid == "chik" and grounded:
					e["vy"] = -255.0
					e["vx"] = float(e["dir"]) * 185.0
					_fire_enemy(e)
				elif sid == "crystal":
					e["tongue_t"] = 0.48
					AudioManager.play_sfx("click", 0.55)
				elif sid == "milky":
					_fire_enemy(e)
					e["burst"] = 2
					e["burst_t"] = 0.14
				elif sid == "dune":
					if grounded:
						e["vy"] = -225.0
					_fire_enemy(e)
					e["burst"] = 1
					e["burst_t"] = 0.16
				elif sid == "voyager":
					var side: float = -1.0 if px > W * 0.5 else 1.0
					e["x"] = clampf(px + side * 72.0, 36.0, W - 36.0)
					e["dir"] = 1.0 if px >= float(e["x"]) else -1.0
					_fire_enemy(e)
				else:
					_fire_enemy(e)

		if Vector2(px - float(e["x"]), py - float(e["y"])).length() < 20.0 and dash_t <= 0.0 and kick_t <= 0.0 and vy <= 40.0:
			_damage_hero(sid, 2 if sp["trait"] == "rage" else 1, e["x"])

		alive_list.append(e)
	enemies = alive_list


func _fire_enemy(e: Dictionary) -> void:
	var sid: String = e["id"]
	var sp: Dictionary = e["sp"]
	var pmult: float = 1.0 + minf(0.45, float(wave_num - 1) * 0.02)
	var d := Vector2(px - float(e["x"]), py - float(e["y"])).normalized()
	if d.length() < 0.1:
		d = Vector2(float(e["dir"]), 0.0)
	var mpos := Vector2(float(e["x"]) + float(e["dir"]) * 12.0, float(e["y"]) - 4.0)
	_spawn_muzzle(mpos, sp["color"], 16.0 if sid in ["orange", "baron"] else 11.0)
	_spawn_particles(mpos, 4, Color(1.0, 0.90, 0.55), 30.0, 95.0, 260.0, 0.28, 1.8)

	if sid == "baron":
		for a in [-0.30, -0.15, 0.0, 0.15, 0.30]:
			var spd_b := 185.0 * pmult
			projs.append({"x": mpos.x, "y": mpos.y, "vx": d.rotated(a).x * spd_b, "vy": d.rotated(a).y * spd_b, "col": sp["color"], "r": 5.2, "src": sid, "fx": "fire", "life": 3.2, "parried": false})
	elif sid == "orange":
		var spd_o := 148.0 * pmult
		for a in [-0.14, 0.14]:
			projs.append({"x": mpos.x, "y": mpos.y, "vx": d.rotated(a).x * spd_o, "vy": d.rotated(a).y * spd_o, "col": Color(1.0, 0.72, 0.36), "r": 7.0, "src": sid, "fx": "heavy", "life": 3.2, "parried": false})
	elif sid == "albino":
		var spd_a := 265.0 * pmult
		projs.append({"x": mpos.x, "y": mpos.y, "vx": d.x * spd_a, "vy": d.y * spd_a, "col": Color(1.0, 0.96, 0.85), "r": 4.4, "src": sid, "fx": "heavy", "life": 3.0, "parried": false})
	elif sid == "roza":
		var spd_r := 185.0 * pmult
		projs.append({"x": mpos.x, "y": mpos.y, "vx": d.x * spd_r, "vy": d.y * spd_r, "col": Color(0.58, 0.96, 1.0), "r": 5.8, "src": sid, "fx": "frost", "life": 3.2, "parried": false})
	elif sid == "velvet":
		var spd_v := 155.0 * pmult
		projs.append({"x": mpos.x, "y": mpos.y, "vx": d.x * spd_v, "vy": d.y * spd_v, "col": Color(0.95, 0.97, 1.0), "r": 6.4, "src": sid, "fx": "web", "life": 3.2, "parried": false})
	elif sid == "shelly":
		var spd_s := 142.0 * pmult
		projs.append({"x": mpos.x, "y": mpos.y, "vx": d.x * spd_s, "vy": d.y * spd_s - 95.0, "col": Color(0.74, 1.0, 0.0), "r": 6.2, "src": sid, "fx": "acid", "life": 3.4, "parried": false})
	elif sid == "icke":
		var spd_i := 225.0 * pmult
		projs.append({"x": mpos.x, "y": mpos.y, "vx": d.x * spd_i, "vy": d.y * spd_i, "col": Color(1.0, 0.45, 0.34), "r": 5.6, "src": sid, "fx": "heavy", "life": 2.6, "parried": false})
	else:
		var spd_d := 195.0 * pmult
		projs.append({"x": mpos.x, "y": mpos.y, "vx": d.x * spd_d, "vy": d.y * spd_d, "col": sp["color"], "r": 4.8, "src": sid, "fx": "none", "life": 3.0, "parried": false})
	AudioManager.play_sfx("tick", 0.72 if sid in ["orange", "baron"] else (1.35 if sid == "albino" else 1.05))


func _update_projectiles(dt: float) -> void:
	var alive: Array = []
	for p in projs:
		p["life"] -= dt
		if p["fx"] == "acid":
			p["vy"] += 260.0 * dt
		p["x"] += p["vx"] * dt
		p["y"] += p["vy"] * dt
		if p["life"] <= 0.0 or p["x"] < -20.0 or p["x"] > W + 20.0 or p["y"] > FLOOR_Y + 6.0:
			if p["y"] >= FLOOR_Y and p["fx"] == "acid":
				_spawn_particles(Vector2(p["x"], FLOOR_Y), 8, Color(0.74, 1.0, 0.0), 30.0, 100.0, 200.0, 0.35, 2.2)
			continue

		if p["parried"]:
			var hit_e := false
			for e in enemies:
				if not e["dead"] and Vector2(p["x"] - e["x"], p["y"] - e["y"]).length() < 18.0:
					_hurt_enemy(e, 3, false)
					_spawn_ring(Vector2(e["x"], e["y"]), Color(0.45, 0.96, 1.0), 42.0, 240.0, 3.5)
					hit_e = true
					break
			if hit_e:
				continue
		else:
			var dp := Vector2(p["x"] - px, p["y"] - py).length()
			if dp < p["r"] + 16.0 and dash_t > 0.0:
				p["parried"] = true
				p["vx"] = -p["vx"] * 1.65
				p["vy"] = -p["vy"] * 1.65
				p["col"] = Color(0.45, 0.96, 1.0)
				energy = minf(100.0, energy + 24.0)
				hit_stop = 0.05
				shake = 5.5
				flash_a = 0.3
				flash_col = Color(0.45, 0.96, 1.0)
				_spawn_ring(Vector2(p["x"], p["y"]), Color(0.45, 0.96, 1.0), 44.0, 250.0, 3.5)
				_spawn_particles(Vector2(p["x"], p["y"]), 14, Color(0.55, 0.98, 1.0), 60.0, 190.0, 90.0, 0.35, 2.4)
				_popup(Vector2(px, py - 24.0), "PARRY!", Color(0.45, 0.98, 1.0))
				AudioManager.play_sfx("parry", 1.1)
			elif dp < p["r"] + 10.0:
				var dmg := 2 if p["fx"] == "heavy" else 1
				if p["fx"] == "frost":
					frost_t = 2.6
					_popup(Vector2(px, py - 26.0), "ЗАМОРОЗКА!", Color(0.65, 0.96, 1.0))
				elif p["fx"] == "web":
					web_t = 2.8
					_popup(Vector2(px, py - 26.0), "ПАУТИНА!", Color(0.95, 0.97, 1.0))
				_spawn_particles(Vector2(p["x"], p["y"]), 10, p["col"], 40.0, 145.0, 160.0, 0.32, 2.4)
				_damage_hero(p["src"], dmg, p["x"])
				continue
		alive.append(p)
	projs = alive


func _update_capsules(dt: float) -> void:
	var alive: Array = []
	for c in capsules:
		c["life"] -= dt
		c["vy"] += GRAVITY * 0.65 * dt
		c["y"] = minf(FLOOR_Y - 8.0, c["y"] + c["vy"] * dt)
		if Vector2(c["x"] - px, c["y"] - py).length() < 22.0:
			hp = mini(MAX_HP, hp + 5)
			energy = minf(100.0, energy + 28.0)
			_spawn_ring(Vector2(c["x"], c["y"]), Color(0.35, 0.92, 1.0), 34.0, 180.0, 2.5)
			_spawn_particles(Vector2(c["x"], c["y"]), 14, Color(0.45, 0.96, 1.0), 40.0, 140.0, 60.0, 0.42, 2.2)
			_popup(Vector2(c["x"], c["y"] - 18.0), "+5 HP  +EN", Color(0.4, 0.95, 1.0))
			AudioManager.play_sfx("one_up", 1.25)
			continue
		if c["life"] > 0.0:
			alive.append(c)
	capsules = alive


func _update_popups(dt: float) -> void:
	var alive: Array = []
	for pp in popups:
		pp["life"] -= dt
		pp["y"] -= 28.0 * dt
		if pp["life"] > 0.0:
			alive.append(pp)
	popups = alive


func _hurt_enemy(e: Dictionary, dmg: int, is_wave: bool) -> void:
	if e["dead"]:
		return
	e["hp"] -= dmg
	e["flash"] = 0.22
	if e["sp"]["trait"] == "rage" and e["hp"] > 0:
		e["rage"] = true
	if not is_wave:
		energy = minf(100.0, energy + 15.0)
	hit_stop = 0.032
	shake = maxf(shake, 4.0)
	var epos := Vector2(e["x"], e["y"])
	_spawn_particles(epos, 12 if e["hp"] <= 0 else 7, e["sp"]["color"], 45.0, 180.0, 190.0, 0.42, 2.6)
	if e["hp"] <= 0:
		e["dead"] = true
		e["state"] = "death"
		e["vy"] = -175.0
		e["tongue_t"] = 0.0
		combo += 1
		combo_t = 4.2
		var pts := (200 + int(e["max_hp"]) * 60) * mini(12, combo)
		score += pts
		_spawn_ring(epos, e["sp"]["color"], 52.0, 260.0, 4.0)
		_spawn_particles(epos, 24, e["sp"]["color"], 70.0, 240.0, 210.0, 0.56, 3.0)
		_popup(epos + Vector2(0, -24), "+%d ×%d" % [pts, combo], e["sp"]["color"])
		AudioManager.play_sfx("stomp", minf(1.55, 0.95 + combo * 0.07))
		if rng.randf() < 0.72 or hp <= 9:
			capsules.append({"x": e["x"], "y": e["y"] - 10.0, "vy": -160.0, "life": 9.5})
	else:
		AudioManager.play_sfx("stomp", 1.25)
		_popup(epos + Vector2(0, -24), "-%d" % dmg, Color(1.0, 0.95, 0.55))


func _damage_hero(src_id: String, dmg: int, src_x: float) -> void:
	if invuln > 0.0 or dash_t > 0.0 or phase != "fight":
		return
	hp = maxi(0, hp - dmg)
	invuln = 0.72
	shake = 7.5
	flash_a = 0.42
	flash_col = Color(1.0, 0.18, 0.24)
	vx = (1.0 if px >= src_x else -1.0) * 168.0
	vy = -178.0
	_spawn_particles(Vector2(px, py), 14, Color(1.0, 0.28, 0.36), 45.0, 170.0, 180.0, 0.38, 2.5)
	AudioManager.play_sfx("hurt", 1.0)
	if hp <= 0:
		_trigger_glory_kill(src_id)


func _trigger_glory_kill(sid: String) -> void:
	gk_species = sid if GLORY_KILLS.has(sid) else "baron"
	phase = "glory_kill"
	gk_t = 0.0
	shake = 12.0
	flash_a = 0.92
	flash_col = GLORY_KILLS[gk_species]["col"]
	projs.clear()
	_spawn_particles(Vector2(W * 0.5, H * 0.5), 36, flash_col, 70.0, 260.0, 120.0, 0.65, 3.0)
	AudioManager.play_sfx("glory_kill", 1.0)


func _popup(pos: Vector2, txt: String, col: Color) -> void:
	popups.append({"x": pos.x, "y": pos.y, "txt": txt, "col": col, "life": 0.92})


func _hero_anim_key() -> String:
	if hp <= 0:
		return "ko"
	if kick_t > 0.0:
		return "dropkick_0"
	if not on_ground:
		return "jump_0" if vy < 0.0 else "fall_0"
	if absf(vx) > 8.0:
		return "run_%d" % (int(t * 11.0) % 4)
	if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S):
		return "crouch"
	return "idle_%d" % (int(t * 5.0) % 2)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var vp := _update_view_metrics()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2.ZERO, vp), Color.BLACK)

	var sx := rng.randf_range(-shake, shake)
	var sy := rng.randf_range(-shake, shake)
	_cur_off = _view_off + Vector2(sx, sy) * _view_scale
	draw_set_transform(_cur_off, 0.0, Vector2(_view_scale, _view_scale))

	_draw_rift_arena()

	if phase == "glory_kill":
		_draw_glory_kill(font)
		_cur_off = _view_off
		draw_set_transform(_cur_off, 0.0, Vector2(_view_scale, _view_scale))
		if flash_a > 0.01:
			draw_rect(Rect2(0, 0, W, H), Color(flash_col.r, flash_col.g, flash_col.b, flash_a))
		return

	# Afterimages
	for af in afterimages:
		var k: String = af["key"]
		if hero_tex.has(k):
			var al: float = (af["life"] / af["max"]) * 0.55
			var c: Color = af["col"]
			_draw_spr(hero_tex[k], Vector2(af["x"], af["y"]), af["flip"], 1.0, Color(c.r, c.g, c.b, al))

	# Capsules
	for c in capsules:
		draw_circle(Vector2(c["x"], c["y"]), 8.5 + sin(t * 8.0) * 1.5, Color(0.32, 0.88, 1.0, 0.34))
		draw_rect(Rect2(c["x"] - 5, c["y"] - 6, 10, 12), Color(0.22, 0.65, 1.0))
		draw_rect(Rect2(c["x"] - 4, c["y"] - 5, 8, 10), Color(0.10, 0.28, 0.55))
		draw_string(font, Vector2(c["x"] - 3, c["y"] + 4), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)

	# Shockwave rings
	for r in rings:
		var ra: float = 1.0 - (float(r["r"]) / float(r["max"]))
		var rc: Color = r["col"]
		draw_arc(Vector2(r["x"], r["y"]), r["r"], 0.0, TAU, 36, Color(rc.r, rc.g, rc.b, ra * 0.85), r["lw"])

	if wave_r >= 0.0:
		draw_arc(wave_pos, wave_r, 0.0, TAU, 48, Color(1.0, 0.90, 0.28, 0.88), 6.0)
		draw_arc(wave_pos, maxf(2.0, wave_r - 12.0), 0.0, TAU, 40, Color(0.45, 0.96, 1.0, 0.65), 3.0)

	# Enemies
	for e in enemies:
		var sid: String = e["id"]
		var st: String = "death" if e["dead"] else e["state"]
		var tex_dict: Dictionary = gs_tex.get(sid, {})
		var tex: Texture2D = tex_dict.get(st, tex_dict.get("idle", null))
		if tex != null:
			var col := Color.WHITE
			if e["flash"] > 0.0:
				col = Color(2.2, 2.2, 2.2, 1.0)
			elif e["sp"]["trait"] == "cloak":
				col.a = 0.52 + 0.36 * sin(t * 4.5)
			if e["rage"]:
				col = Color(1.45, 0.65, 0.65, 1.0)
			_draw_spr(tex, Vector2(e["x"], e["y"]), e["dir"] < 0.0, 1.0, col)
		if e["tongue_len"] > 2.0:
			var p0 := Vector2(e["x"], e["y"] - 4.0)
			var p1 := Vector2(e["x"] + e["dir"] * e["tongue_len"], e["y"] - 4.0)
			draw_line(p0, p1, Color(1.0, 0.42, 0.72), 4.5)
			draw_circle(p1, 4.5, Color(1.0, 0.68, 0.88))
		if not e["dead"]:
			var br := Rect2(e["x"] - 12, e["y"] - 24, 24, 3.5)
			draw_rect(br, Color(0, 0, 0, 0.82))
			var pct := clampf(float(e["hp"]) / maxf(1.0, float(e["max_hp"])), 0.0, 1.0)
			draw_rect(Rect2(br.position.x + 1, br.position.y + 1, 22.0 * pct, 1.8), e["sp"]["color"])

	# Projectiles & Muzzle flashes
	for p in projs:
		var pc: Color = p["col"]
		var pp := Vector2(p["x"], p["y"])
		draw_circle(pp, p["r"] + 2.5, Color(pc.r, pc.g, pc.b, 0.36))
		draw_circle(pp, p["r"], pc)
		draw_circle(pp, p["r"] * 0.45, Color(1.0, 1.0, 1.0, 0.85))
	for fl in flashes:
		var fa: float = fl["life"] / fl["max"]
		var fc: Color = fl["col"]
		draw_circle(Vector2(fl["x"], fl["y"]), fl["r"] * (1.3 - fa * 0.4), Color(fc.r, fc.g, fc.b, fa * 0.6))
		draw_circle(Vector2(fl["x"], fl["y"]), fl["r"] * 0.45, Color(1.0, 1.0, 0.9, fa))

	# Rift-Slayer Hero
	var h_key := _hero_anim_key()
	if hero_tex.has(h_key):
		var blink_a := 0.42 if (invuln > 0.0 and int(t * 20.0) % 2 == 0) else 1.0
		if dash_t > 0.0:
			draw_circle(Vector2(px, py), 18.0, Color(0.45, 0.96, 1.0, 0.38))
		if kick_t > 0.0:
			draw_circle(Vector2(px, py), 16.0, Color(1.0, 0.38, 0.46, 0.34))
		_draw_spr(hero_tex[h_key], Vector2(px, py), facing < 0.0, 1.0, Color(1.0, 1.0, 1.0, blink_a))

	# Particles
	for pt in particles:
		var pa: float = clampf(pt["life"] / pt["max"], 0.0, 1.0)
		var pc2: Color = pt["col"]
		var s: float = pt["s"]
		draw_rect(Rect2(pt["x"] - s * 0.5, pt["y"] - s * 0.5, s, s), Color(pc2.r, pc2.g, pc2.b, pa))

	# Status overlays
	if frost_t > 0.0:
		draw_rect(Rect2(0, 0, W, H), Color(0.55, 0.94, 1.0, 0.25), false, 8.0)
	if web_t > 0.0:
		for i in range(6):
			draw_line(Vector2(0, i * 54.0), Vector2(W, H - i * 40.0), Color(0.95, 0.97, 1.0, 0.22), 1.5)

	# Popups
	for pp in popups:
		var pc3: Color = pp["col"]
		draw_string(font, Vector2(pp["x"] - 22, pp["y"]), pp["txt"], HORIZONTAL_ALIGNMENT_CENTER, 48, 8, Color(pc3.r, pc3.g, pc3.b, clampf(pp["life"], 0.0, 1.0)))

	_cur_off = _view_off
	draw_set_transform(_cur_off, 0.0, Vector2(_view_scale, _view_scale))

	if phase == "fight":
		_draw_hud(font)
		_draw_endless_btn(font)
	elif phase == "cutscene":
		_draw_cutscene(font)
		_draw_endless_btn(font)
	elif phase == "win":
		_draw_win(font)
		_draw_endless_btn(font)
	elif phase == "gameover":
		_draw_gameover(font)
		_draw_endless_btn(font)
	elif phase == "gk_menu":
		_draw_gk_menu(font)

	if flash_a > 0.01:
		draw_rect(Rect2(0, 0, W, H), Color(flash_col.r, flash_col.g, flash_col.b, flash_a))


func _draw_rift_arena() -> void:
	# Deep multi-layer dimensional sky
	draw_rect(Rect2(0, 0, W, H), Color(0.05, 0.02, 0.10))
	draw_rect(Rect2(0, 0, W, 195), Color(0.09, 0.03, 0.16, 0.65))
	draw_rect(Rect2(0, 195, W, 80), Color(0.14, 0.04, 0.18, 0.55))

	# Pulsing dimensional tear eye in sky
	var pulse := 0.5 + 0.5 * sin(t * 2.6)
	draw_circle(Vector2(W * 0.5, 118.0), 148.0 + pulse * 18.0, Color(0.48, 0.08, 0.34, 0.14))
	draw_circle(Vector2(W * 0.5, 118.0), 96.0 + pulse * 12.0, Color(0.88, 0.16, 0.36, 0.18))
	draw_circle(Vector2(W * 0.5, 118.0), 54.0 + pulse * 8.0, Color(1.0, 0.42, 0.28, 0.16))
	# Vertical tear fissure seam
	draw_line(Vector2(W * 0.5, 22.0), Vector2(W * 0.5 + sin(t * 4.0) * 6.0, 118.0), Color(1.0, 0.55, 0.85, 0.48), 3.0)
	draw_line(Vector2(W * 0.5 + sin(t * 4.0) * 6.0, 118.0), Vector2(W * 0.5 - sin(t * 3.2) * 5.0, 214.0), Color(1.0, 0.55, 0.85, 0.35), 2.0)

	# Parallax broken obsidian rift pillars
	var pillars := [Rect2(24, 52, 26, 222), Rect2(142, 92, 22, 182), Rect2(412, 86, 22, 188), Rect2(526, 48, 28, 226)]
	for pr in pillars:
		draw_rect(pr, Color(0.08, 0.06, 0.14, 0.92))
		draw_rect(Rect2(pr.position.x + 2, pr.position.y, 3, pr.size.y), Color(0.32, 0.18, 0.44, 0.65))
		draw_rect(Rect2(pr.end.x - 4, pr.position.y, 2, pr.size.y), Color(0.95, 0.25, 0.48, 0.32))
		# Glowing rune ticks on pillars
		for ry in range(int(pr.position.y) + 22, int(FLOOR_Y) - 18, 28):
			draw_rect(Rect2(pr.position.x + 8, ry, 10, 2), Color(1.0, 0.32, 0.58, 0.32 + pulse * 0.28))

	# Sky lightning bolts
	for bl in bolts:
		var ba: float = bl["life"] / bl["max"]
		var bc: Color = bl["col"]
		draw_polyline(bl["pts"], Color(bc.r, bc.g, bc.b, ba * 0.95), 2.2)

	# Rising rift embers
	for em in embers:
		draw_rect(Rect2(em["x"], em["y"], em["s"], em["s"]), em["col"])

	# Perspective cracked neon rift floor
	draw_rect(Rect2(0, FLOOR_Y, W, H - FLOOR_Y), Color(0.09, 0.06, 0.15))
	for gx in range(-120, int(W) + 160, 48):
		draw_line(Vector2(W * 0.5 + (gx - W * 0.5) * 0.65, FLOOR_Y), Vector2(gx, H), Color(0.95, 0.22, 0.52, 0.24), 1.0)
	draw_line(Vector2(0, FLOOR_Y + 14), Vector2(W, FLOOR_Y + 14), Color(0.95, 0.22, 0.52, 0.22), 1.0)
	draw_line(Vector2(0, FLOOR_Y + 32), Vector2(W, FLOOR_Y + 32), Color(0.42, 0.86, 1.0, 0.16), 1.0)
	draw_rect(Rect2(0, FLOOR_Y, W, 4), Color(1.0, 0.28, 0.54))
	draw_rect(Rect2(0, FLOOR_Y + 4, W, 2), Color(0.45, 0.92, 1.0, 0.55))

	# 4 Tactical glowing runestone platforms
	for pl in PLATS:
		draw_rect(Rect2(pl.position.x, pl.position.y + 4, pl.size.x, pl.size.y), Color(0.06, 0.04, 0.12, 0.72))
		draw_rect(pl, Color(0.18, 0.19, 0.34))
		draw_rect(Rect2(pl.position.x, pl.position.y, pl.size.x, 3), Color(0.45, 0.92, 1.0))
		draw_rect(Rect2(pl.position.x + 2, pl.end.y - 2, pl.size.x - 4, 2), Color(1.0, 0.30, 0.58, 0.78))


func _draw_endless_btn(font: Font) -> void:
	var bg := Color(0.10, 0.38, 0.48, 0.92) if endless_mode else Color(0.18, 0.12, 0.24, 0.86)
	var bd := Color(0.42, 0.96, 1.0) if endless_mode else Color(0.62, 0.42, 0.68)
	draw_rect(ENDLESS_BTN_RECT, bg)
	draw_rect(ENDLESS_BTN_RECT, bd, false, 1.5)
	var txt := "БЕСКОН: ВКЛ [B]" if endless_mode else "БЕСКОН: ВЫКЛ [B]"
	draw_string(font, ENDLESS_BTN_RECT.position + Vector2(0, 13), txt, HORIZONTAL_ALIGNMENT_CENTER, int(ENDLESS_BTN_RECT.size.x), 8, Color(0.75, 1.0, 1.0) if endless_mode else Color(0.86, 0.78, 0.95))


func _draw_hud(font: Font) -> void:
	_draw_mm_bar(Vector2(14, 72), hp_disp, float(MAX_HP), Color(1.0, 0.94, 0.32), Color(1.0, 0.42, 0.14), "HP", font)
	_draw_mm_bar(Vector2(32, 72), energy, 100.0, Color(0.40, 0.96, 1.0), Color(0.20, 0.48, 1.0), "EN", font)
	var w_lbl := ("БЕСКОНЕЧНО • ВОЛНА %d" % wave_num) if endless_mode and wave_num > TOTAL_WAVES else ("ВОЛНА %d / %d" % [wave_num, TOTAL_WAVES])
	draw_string(font, Vector2(0, 18), "РАЗЛОМ ГАНСО  •  %s  •  ОЧКИ: %d" % [w_lbl, score], HORIZONTAL_ALIGNMENT_CENTER, W - 124, 10, Color(1.0, 0.88, 0.45))
	if combo >= 2:
		draw_string(font, Vector2(W - 140, 44), "КОМБО ×%d" % combo, HORIZONTAL_ALIGNMENT_CENTER, 128, 12, Color(1.0, 0.42, 0.72))
	draw_string(font, Vector2(0, 315), "A/D: Бег • SPACE: Прыжок • ↓+SPACE / C: Дропкик • SHIFT: Рывок/PARRY • Q: OVERDRIVE • G: Глорикиллы • B: Бескон.", HORIZONTAL_ALIGNMENT_CENTER, W, 7, Color(0.84, 0.90, 1.0, 0.88))
	if wave_banner_t > 0.0:
		var a := minf(1.0, wave_banner_t)
		draw_rect(Rect2(0, 126, W, 40), Color(0, 0, 0, 0.76 * a))
		draw_line(Vector2(0, 126), Vector2(W, 126), Color(wave_banner_col.r, wave_banner_col.g, wave_banner_col.b, a), 2.0)
		draw_line(Vector2(0, 166), Vector2(W, 166), Color(wave_banner_col.r, wave_banner_col.g, wave_banner_col.b, a), 2.0)
		draw_string(font, Vector2(0, 152), wave_banner_txt, HORIZONTAL_ALIGNMENT_CENTER, W, 19, Color(wave_banner_col.r, wave_banner_col.g, wave_banner_col.b, a))


func _draw_mm_bar(pos: Vector2, val: float, max_v: float, c_top: Color, c_bot: Color, lbl: String, font: Font) -> void:
	var segs := 20
	var bw := 12.0
	var bh := 124.0
	var sh := bh / float(segs) - 1.2
	draw_rect(Rect2(pos.x - 1, pos.y - 2, bw + 2, bh + 4), Color(0, 0, 0, 0.88))
	var filled := int(round(clampf(val / max_v, 0.0, 1.0) * float(segs)))
	for i in range(segs):
		var sy := pos.y + bh - (i + 1) * (bh / float(segs))
		if i < filled:
			var col := c_bot.lerp(c_top, float(i) / float(segs))
			draw_rect(Rect2(pos.x + 1, sy, bw - 2, sh), col)
			draw_rect(Rect2(pos.x + 2, sy + 1, 2, sh - 2), Color(1, 1, 1, 0.52))
		else:
			draw_rect(Rect2(pos.x + 1, sy, bw - 2, sh), Color(0.12, 0.14, 0.22, 0.82))
	draw_string(font, Vector2(pos.x - 2, pos.y - 6), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, c_top)


func _draw_cutscene(font: Font) -> void:
	draw_rect(Rect2(0, 0, W, 42), Color(0, 0, 0, 1.0))
	draw_rect(Rect2(0, H - 102, W, 102), Color(0, 0, 0, 1.0))
	var d: Dictionary = DIALOGUE[dlg_idx]
	var box := Rect2(44, H - 90, W - 88, 76)
	draw_rect(box, Color(0.05, 0.04, 0.09, 0.96))
	draw_rect(box, d["col"], false, 2.0)
	var ptex: Texture2D = hero_tex.get("idle_0", null) if d["who"] == "hero" else gs_tex.get(d["who"], {}).get("alert", null)
	if ptex != null:
		_draw_spr(ptex, Vector2(82, H - 52), false, 1.9, Color.WHITE)
	draw_string(font, Vector2(124, H - 70), d["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, d["col"])
	var shown: String = String(d["txt"]).substr(0, int(dlg_chars))
	draw_multiline_string(font, Vector2(124, H - 50), shown, HORIZONTAL_ALIGNMENT_LEFT, 384, 9, -1, Color.WHITE)
	draw_string(font, Vector2(315, H - 20), "SPACE / клик — далее  •  ESC — в бой", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.75, 0.80, 0.92))


func _draw_glory_kill(font: Font) -> void:
	var gkd: Dictionary = GLORY_KILLS[gk_species]
	var col: Color = gkd["col"]
	var p := clampf(gk_t / 3.0, 0.0, 1.0)
	draw_rect(Rect2(0, 0, W, H), Color(0.04, 0.01, 0.04))
	draw_rect(Rect2(0, 0, W, 38), Color.BLACK)
	draw_rect(Rect2(0, H - 56, W, 56), Color.BLACK)

	# Draw our bespoke composite Glory Kill scene (hero + enemy together!)
	var sc_tex: Texture2D = gk_scene_tex.get(gk_species, null)
	if sc_tex != null:
		var punch := lerpf(1.18, 1.0, minf(1.0, p * 4.0))
		var dw := 346.0 * punch
		var dh := 211.0 * punch
		var jx := sin(gk_t * 48.0) * (5.0 * (1.0 - p))
		var jy := cos(gk_t * 42.0) * (3.5 * (1.0 - p))
		var dest := Rect2(W * 0.5 - dw * 0.5 + jx, H * 0.5 - 9.0 - dh * 0.5 + jy, dw, dh)
		draw_rect(dest.grow(4.0), Color(col.r, col.g, col.b, 0.28 + 0.2 * sin(gk_t * 22.0)))
		draw_texture_rect(sc_tex, dest, false)

	draw_string(font, Vector2(0, 26), "GLORY KILL  —  %s" % gkd["name"], HORIZONTAL_ALIGNMENT_CENTER, W, 13, col)
	draw_string(font, Vector2(0, H - 28), "%s: \"%s\"" % [gk_species.to_upper(), gkd["line"]], HORIZONTAL_ALIGNMENT_CENTER, W, 11, Color.WHITE)


func _draw_win(font: Font) -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.05, 0.04, 0.02, 0.78))
	if hero_tex.has("victory_0"):
		_draw_spr(hero_tex["victory_0"], Vector2(W * 0.5, 128), false, 2.3, Color.WHITE)
	draw_string(font, Vector2(0, 186), "РАЗЛОМ ГАНСО ЗАКРЫТ!", HORIZONTAL_ALIGNMENT_CENTER, W, 22, Color(1.0, 0.92, 0.35))
	draw_string(font, Vector2(0, 214), "Все 20 волн пройдены!  Счёт: %d  •  Рекорд волны: %d" % [score, best_wave], HORIZONTAL_ALIGNMENT_CENTER, W, 12, Color.WHITE)
	draw_string(font, Vector2(0, 246), "R — заново  •  B — Бесконечный режим  •  G — глорикиллы  •  ESC — выход", HORIZONTAL_ALIGNMENT_CENTER, W, 9, Color(0.85, 0.90, 1.0))


func _draw_gameover(font: Font) -> void:
	var gkd: Dictionary = GLORY_KILLS[gk_species]
	draw_rect(Rect2(0, 0, W, H), Color(0.08, 0.02, 0.04, 0.85))
	draw_string(font, Vector2(0, 108), "ПОРАЖЕНИЕ", HORIZONTAL_ALIGNMENT_CENTER, W, 24, Color(1.0, 0.25, 0.32))
	draw_string(font, Vector2(0, 138), "Волна: %d  •  Рекорд: %d  •  Счёт: %d" % [wave_num, best_wave, score], HORIZONTAL_ALIGNMENT_CENTER, W, 11, Color(1.0, 0.86, 0.48))
	draw_string(font, Vector2(0, 168), "Добивание: %s — %s" % [gk_species.to_upper(), gkd["name"]], HORIZONTAL_ALIGNMENT_CENTER, W, 12, gkd["col"])
	draw_string(font, Vector2(0, 194), "\"%s\"" % gkd["line"], HORIZONTAL_ALIGNMENT_CENTER, W, 10, Color.WHITE)
	draw_string(font, Vector2(0, 236), "R — заново  •  G — все 15 глорикиллов  •  B — Бескон.  •  ESC — выход", HORIZONTAL_ALIGNMENT_CENTER, W, 9, Color(0.90, 0.92, 1.0))


func _draw_gk_menu(font: Font) -> void:
	draw_rect(Rect2(36, 42, W - 72, H - 84), Color(0.04, 0.03, 0.08, 0.96))
	draw_rect(Rect2(36, 42, W - 72, H - 84), Color(1.0, 0.32, 0.56), false, 2.0)
	draw_string(font, Vector2(0, 68), "ГАЛЕРЕЯ ГЛОРИКИЛЛОВ (ВЫБЕРИ СЦЕНУ)", HORIZONTAL_ALIGNMENT_CENTER, W, 13, Color(1.0, 0.84, 0.38))
	for i in range(GunsawData.ORDER.size()):
		var sid: String = GunsawData.ORDER[i]
		var ci := i % 5
		var ri := int(i / 5.0)
		var r := Rect2(54 + ci * 94, 86 + ri * 58, 86, 48)
		var sel := (i == gk_sel)
		draw_rect(r, Color(0.25, 0.10, 0.18) if sel else Color(0.10, 0.10, 0.18))
		draw_rect(r, Color(1.0, 0.92, 0.35) if sel else Color(0.35, 0.38, 0.55), false, 1.8 if sel else 1.2)
		var sc: Texture2D = gk_scene_tex.get(sid, null)
		if sc != null:
			draw_texture_rect(sc, Rect2(r.position.x + 3, r.position.y + 3, 80, 34), false)
		draw_string(font, r.position + Vector2(3, 45), sid.to_upper().substr(0, 10), HORIZONTAL_ALIGNMENT_CENTER, 80, 7, GLORY_KILLS[sid]["col"])
	draw_string(font, Vector2(0, H - 54), "Стрелки/клик — выбор  •  ENTER — смотреть сцену глорикилла  •  ESC — назад", HORIZONTAL_ALIGNMENT_CENTER, W, 9, Color(0.85, 0.90, 1.0))


func _draw_spr(tex: Texture2D, pos: Vector2, flip_x: bool, sc: float, mod: Color) -> void:
	var sz := tex.get_size() * sc
	if flip_x:
		draw_set_transform(_cur_off + pos * _view_scale, 0.0, Vector2(-_view_scale, _view_scale))
		draw_texture_rect(tex, Rect2(-sz.x * 0.5, -sz.y * 0.5, sz.x, sz.y), false, mod)
		draw_set_transform(_cur_off, 0.0, Vector2(_view_scale, _view_scale))
	else:
		draw_texture_rect(tex, Rect2(pos.x - sz.x * 0.5, pos.y - sz.y * 0.5, sz.x, sz.y), false, mod)
