extends Control

const GunsawDataScript = preload("res://Scripts/gunsaw_data.gd")

const W := 576.0
const H := 324.0
const FLOOR_Y := 274.0
const GRAVITY := 860.0
const MAX_HP := 20

const WAVES := [
	["experiment", "albino", "leapy"],
	["orange", "milky", "roza"],
	["chompy", "voyager", "chik"],
	["crystal", "velvet", "icke"],
	["shelly", "dune", "baron"],
]

const PLATS := [
	Rect2(96, 212, 92, 10),
	Rect2(242, 174, 92, 10),
	Rect2(388, 212, 92, 10),
]

const DIALOGUE := [
	{"who": "baron", "name": "BARON", "col": Color(0.95, 0.30, 0.26), "txt": "Так вот он, хранитель Апельсина. Рыцарь-Капитан сломал нашу Печать — и теперь твой мир принадлежит Разлому."},
	{"who": "velvet", "name": "VELVET", "col": Color(1.0, 0.24, 0.24), "txt": "Как мило~ Прямо сам пришёл в нашу паутину. Детишки будут в восторге..."},
	{"who": "roza", "name": "ROZA", "col": Color(0.70, 0.97, 1.0), "txt": "Не замёрзни насмерть, герой. Хотя... здесь никто не платит за жалость."},
	{"who": "icke", "name": "ICKE", "col": Color(0.84, 0.54, 0.55), "txt": "Постойте в стороне! Я первым переломаю ему ноги!"},
	{"who": "hero", "name": "ГЕРОЙ", "col": Color(0.45, 0.85, 1.0), "txt": "Я вернул свет в Цитрус — закрою и ваш Разлом. Подходите все сразу!"},
	{"who": "baron", "name": "BARON", "col": Color(1.0, 0.78, 0.28), "txt": "Смелые слова. Пятнадцать бойцов. Пять волн. ПОКАЖИ НАМ СВОЮ ЧЕСТЬ!"},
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

var phase: String = "cutscene" # cutscene | fight | glory_kill | win | gameover | gk_menu
var t: float = 0.0
var dlg_idx: int = 0
var dlg_chars: float = 0.0
var hit_stop: float = 0.0
var shake: float = 0.0
var flash_a: float = 0.0
var flash_col: Color = Color.WHITE

# Hero MegaMan state
var px: float = 110.0
var py: float = FLOOR_Y - 16.0
var vx: float = 0.0
var vy: float = 0.0
var facing: float = 1.0
var on_ground: bool = true
var jumps_left: int = 2
var hp: int = MAX_HP
var hp_disp: float = float(MAX_HP)
var energy: float = 40.0
var invuln: float = 0.0
var dash_t: float = 0.0
var dash_cd: float = 0.0
var dash_dir: float = 1.0
var kick_t: float = 0.0
var kick_dir: float = 1.0
var frost_t: float = 0.0
var web_t: float = 0.0
var shockwave_r: float = -1.0
var shockwave_p: Vector2 = Vector2.ZERO
var combo: int = 0
var combo_t: float = 0.0
var score: int = 0

# Waves & entities
var wave_idx: int = 0
var wave_banner_t: float = 0.0
var enemies: Array = []
var projs: Array = []
var capsules: Array = [] # MegaMan E-capsules!
var popups: Array = []
var last_attacker: String = "baron"
var gk_t: float = 0.0
var gk_species: String = "baron"
var gk_sel: int = 0
var tex: Dictionary = {}
var skin_mat: ShaderMaterial = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	skin_mat = GameManager.create_hero_skin_material()
	_preload_textures()
	AudioManager.play_bgm("gunsaw_boss")
	_start_cutscene()


func _preload_textures() -> void:
	for k in ["hero_idle_0", "hero_idle_1", "hero_run_0", "hero_run_1", "hero_run_2", "hero_run_3",
			  "hero_jump_0", "hero_fall_0", "hero_crouch", "hero_dropkick_0", "hero_hurt", "hero_ko", "hero_victory_0", "hero_victory_1"]:
		var p := "res://Assets/Sprites/%s.png" % k
		if ResourceLoader.exists(p):
			tex[k] = load(p)
	for sid in GunsawDataScript.ORDER:
		for st in GunsawDataScript.STATES:
			var p := GunsawDataScript.get_state_sprite_path(sid, st)
			if ResourceLoader.exists(p):
				tex["gunsaw_%s_%s" % [sid, st]] = load(p)


func _start_cutscene() -> void:
	phase = "cutscene"
	dlg_idx = 0
	dlg_chars = 0.0
	t = 0.0
	queue_redraw()


func _start_fight() -> void:
	phase = "fight"
	px = 110.0
	py = FLOOR_Y - 16.0
	vx = 0.0
	vy = 0.0
	facing = 1.0
	hp = MAX_HP
	hp_disp = float(MAX_HP)
	energy = 50.0
	invuln = 0.0
	dash_t = 0.0
	dash_cd = 0.0
	kick_t = 0.0
	frost_t = 0.0
	web_t = 0.0
	shockwave_r = -1.0
	combo = 0
	score = 0
	wave_idx = 0
	enemies.clear()
	projs.clear()
	capsules.clear()
	popups.clear()
	flash_a = 0.85
	AudioManager.play_bgm("gunsaw_boss")
	flash_col = Color(1.0, 0.25, 0.35)
	_spawn_wave(0)


func _spawn_wave(idx: int) -> void:
	wave_idx = idx
	wave_banner_t = 2.1
	var row: Array = WAVES[idx]
	for i in range(row.size()):
		var sid: String = str(row[i])
		var sp := GunsawDataScript.get_spec(sid)
		var sx := 280.0 + i * 115.0 if i < 3 else 450.0
		var mhp := int(sp["hp"]) + (2 if sid == "baron" else (1 if idx >= 3 else 0))
		enemies.append({
			"id": sid, "spec": sp, "x": clampf(sx, 180.0, 520.0), "y": FLOOR_Y - 14.0,
			"vx": 0.0, "vy": 0.0, "dir": -1.0, "hp": mhp, "max_hp": mhp,
			"state": "alert", "st_t": 0.55, "atk_cd": float(sp["atk_cd"]) * (0.55 + i * 0.22),
			"burst": 0, "burst_t": 0.0, "flash": 0.0, "dead": false, "dead_t": 0.0,
			"tongue_t": 0.0, "tongue_len": 0.0, "rage": false, "quote": "", "qt": 0.0,
		})
	AudioManager.play_sfx("lightning", 1.1)
	shake = 5.0


func _spawn_popup(pos: Vector2, txt: String, col: Color) -> void:
	popups.append({"p": pos, "txt": txt, "col": col, "life": 0.85})


func _trigger_glory_kill(sid: String) -> void:
	gk_species = sid if GLORY_KILLS.has(sid) else "baron"
	phase = "glory_kill"
	gk_t = 0.0
	shake = 10.0
	flash_a = 0.9
	flash_col = GLORY_KILLS[gk_species]["col"]
	AudioManager.play_sfx("glory_kill", 1.0)
	projs.clear()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = event.keycode
		if phase == "cutscene":
			if kc == KEY_ESCAPE:
				_start_fight()
			elif kc in [KEY_SPACE, KEY_ENTER, KEY_Z, KEY_E]:
				var full_txt: String = str(DIALOGUE[dlg_idx]["txt"])
				if dlg_chars < full_txt.length():
					dlg_chars = full_txt.length()
				else:
					dlg_idx += 1
					dlg_chars = 0.0
					AudioManager.play_sfx("click", 1.05)
					if dlg_idx >= DIALOGUE.size():
						_start_fight()
			return
		if phase == "gk_menu":
			if kc in [KEY_LEFT, KEY_A]: gk_sel = (gk_sel - 1 + GunsawDataScript.ORDER.size()) % GunsawDataScript.ORDER.size()
			elif kc in [KEY_RIGHT, KEY_D]: gk_sel = (gk_sel + 1) % GunsawDataScript.ORDER.size()
			elif kc in [KEY_UP, KEY_W]: gk_sel = (gk_sel - 5 + GunsawDataScript.ORDER.size()) % GunsawDataScript.ORDER.size()
			elif kc in [KEY_DOWN, KEY_S]: gk_sel = (gk_sel + 5) % GunsawDataScript.ORDER.size()
			elif kc in [KEY_ENTER, KEY_SPACE]: _trigger_glory_kill(GunsawDataScript.ORDER[gk_sel])
			elif kc in [KEY_ESCAPE, KEY_G]: phase = "fight"
			return
		if kc == KEY_ESCAPE:
			AudioManager.play_sfx("click", 0.9)
			GameManager.go_to_dev_room()
			return
		if kc == KEY_R and phase in ["fight", "gameover", "win"]:
			AudioManager.play_sfx("click", 1.1)
			_start_fight()
			return
		if kc == KEY_G and phase in ["fight", "gameover"]:
			phase = "gk_menu"
			return
		if phase == "fight":
			if kc in [KEY_SHIFT, KEY_Z, KEY_E] and dash_cd <= 0.0:
				dash_t = 0.18
				dash_cd = 0.55
				dash_dir = facing
				AudioManager.play_sfx("double_jump", 1.35)
			elif kc in [KEY_C, KEY_X] and not on_ground and kick_t <= 0.0:
				kick_t = 0.28
				kick_dir = facing
				vy = -70.0
				AudioManager.play_sfx("dropkick", 1.0)
			elif kc in [KEY_Q, KEY_F] and energy >= 100.0:
				energy = 0.0
				shockwave_r = 8.0
				shockwave_p = Vector2(px, py)
				AudioManager.play_sfx("shockwave", 1.0)
				shake = 9.0
				flash_a = 0.55
				flash_col = Color(1.0, 0.86, 0.25)
				projs.clear()
				for e in enemies:
					if not e["dead"]:
						_hurt_enemy(e, 2, true)
			elif kc in [KEY_SPACE, KEY_W, KEY_UP] and jumps_left > 0:
				vy = -305.0 if web_t > 0.0 else -355.0
				jumps_left -= 1
				on_ground = false
				AudioManager.play_sfx("jump" if jumps_left == 1 else "double_jump", 1.0)


func _hurt_enemy(e: Dictionary, dmg: int, is_wave: bool = false) -> void:
	if e["dead"]:
		return
	e["hp"] = int(e["hp"]) - dmg
	e["flash"] = 0.22
	if str(e["spec"]["trait"]) == "rage" and e["hp"] > 0:
		e["rage"] = true
	energy = minf(100.0, energy + (0.0 if is_wave else 14.0))
	hit_stop = 0.032
	shake = maxf(shake, 3.5)
	if int(e["hp"]) <= 0:
		e["dead"] = true
		e["state"] = "death"
		e["vy"] = -160.0
		e["tongue_t"] = 0.0
		combo += 1
		combo_t = 4.0
		var pts: int = (200 + int(e["max_hp"]) * 60) * mini(10, combo)
		score += pts
		_spawn_popup(Vector2(e["x"], e["y"] - 24), "+%d ×%d" % [pts, combo], e["spec"]["color"])
		AudioManager.play_sfx("stomp", minf(1.55, 0.95 + combo * 0.08))
		# Drop MegaMan E-capsule!
		if randf() < 0.72 or hp <= 9:
			capsules.append({"p": Vector2(e["x"], e["y"] - 10), "vy": -160.0, "life": 9.0})
	else:
		AudioManager.play_sfx("stomp", 1.25)
		_spawn_popup(Vector2(e["x"], e["y"] - 24), "-%d" % dmg, Color(1.0, 0.95, 0.55))


func _damage_hero(src_id: String, dmg: int, src_x: float) -> void:
	if invuln > 0.0 or dash_t > 0.0 or phase != "fight":
		return
	last_attacker = src_id
	hp = maxi(0, hp - dmg)
	invuln = 0.72
	shake = 6.5
	flash_a = 0.35
	flash_col = Color(1.0, 0.18, 0.24)
	vx = (1.0 if px >= src_x else -1.0) * 165.0
	vy = -175.0
	AudioManager.play_sfx("hurt", 1.0)
	if hp <= 0:
		_trigger_glory_kill(src_id)


func _enemy_attack(e: Dictionary) -> void:
	var sid: String = str(e["id"])
	var sp: Dictionary = e["spec"]
	var d: float = float(e["dir"])
	e["state"] = "attack"
	e["st_t"] = 0.42
	e["atk_cd"] = float(sp["atk_cd"]) * (0.66 if e["rage"] else 1.0)
	var pos := Vector2(float(e["x"]) + d * 14.0, float(e["y"]) - 4.0)
	match sid:
		"experiment": projs.append({"p": pos, "v": Vector2(d * 185.0, 0), "r": 3.5, "col": sp["color"], "kind": "bullet", "grav": 0.0, "src": sid, "dmg": 2, "ref": false, "life": 2.4})
		"albino": projs.append({"p": pos, "v": Vector2(d * 255.0, 0), "r": 3.5, "col": Color(1, 0.96, 0.85), "kind": "bullet", "grav": 0.0, "src": sid, "dmg": 3, "ref": false, "life": 2.2})
		"orange":
			for vy0 in [-30.0, 22.0]: projs.append({"p": pos, "v": Vector2(d * 138.0, vy0), "r": 5.0, "col": Color(1, 0.72, 0.36), "kind": "heavy", "grav": 0.0, "src": sid, "dmg": 3, "ref": false, "life": 2.6})
		"milky": e["burst"] = 3; e["burst_t"] = 0.0
		"leapy":
			e["vy"] = -265.0
			projs.append({"p": pos, "v": Vector2(d * 185.0, 48.0), "r": 3.5, "col": sp["color"], "kind": "bullet", "grav": 0.0, "src": sid, "dmg": 2, "ref": false, "life": 2.2})
		"chompy":
			projs.append({"p": pos, "v": Vector2(d * 132.0, -155.0), "r": 5.0, "col": Color(0.55, 0.78, 1.0), "kind": "bubble", "grav": 360.0, "src": sid, "dmg": 3, "ref": false, "life": 2.6})
			e["vx"] = d * 125.0
		"roza": projs.append({"p": pos, "v": Vector2(d * 175.0, 0), "r": 4.4, "col": Color(0.58, 0.96, 1.0), "kind": "frost", "grav": 0.0, "src": sid, "dmg": 2, "ref": false, "life": 2.5})
		"voyager":
			e["x"] = clampf(px + (-1.0 if px > 288 else 1.0) * 68.0, 36.0, W - 36.0)
			projs.append({"p": Vector2(e["x"], e["y"] - 4), "v": Vector2((1.0 if px >= e["x"] else -1.0) * 215.0, 0), "r": 4.4, "col": Color(0.92, 0.36, 0.90), "kind": "shadow", "grav": 0.0, "src": sid, "dmg": 3, "ref": false, "life": 2.0})
		"baron":
			for vy0 in [-52.0, 0.0, 52.0]: projs.append({"p": pos, "v": Vector2(d * 165.0, vy0), "r": 4.6, "col": Color(1, 0.80, 0.28) if vy0 != 0.0 else Color(1, 0.30, 0.24), "kind": "heavy", "grav": 0.0, "src": sid, "dmg": 3, "ref": false, "life": 2.6})
		"chik":
			e["vy"] = -235.0
			for vy0 in [14.0, 58.0]: projs.append({"p": pos, "v": Vector2(d * 175.0, vy0), "r": 3.5, "col": sp["color"], "kind": "bullet", "grav": 0.0, "src": sid, "dmg": 2, "ref": false, "life": 2.2})
		"crystal": e["tongue_t"] = 0.48
		"velvet": projs.append({"p": pos, "v": Vector2(d * 150.0, -70.0), "r": 6.0, "col": Color(0.95, 0.97, 1.0), "kind": "web", "grav": 220.0, "src": sid, "dmg": 2, "ref": false, "life": 2.8})
		"icke":
			e["vy"] = -260.0
			e["vx"] = d * (185.0 if e["rage"] else 135.0)
			projs.append({"p": pos, "v": Vector2(d * 215.0, 0), "r": 5.0, "col": Color(1, 0.45, 0.34), "kind": "heavy", "grav": 0.0, "src": sid, "dmg": 3, "ref": false, "life": 1.9})
		"shelly": projs.append({"p": pos, "v": Vector2(d * 125.0, -180.0), "r": 5.6, "col": Color(0.74, 1.0, 0.0), "kind": "acid", "grav": 420.0, "src": sid, "dmg": 3, "ref": false, "life": 1.35})
		"dune":
			e["vy"] = -225.0
			e["burst"] = 2; e["burst_t"] = 0.0


func _process(delta: float) -> void:
	t += delta
	flash_a = maxf(0.0, flash_a - delta * 2.2)
	shake = maxf(0.0, shake - delta * 22.0)
	hp_disp = lerpf(hp_disp, float(hp), minf(1.0, delta * 9.0))
	if wave_banner_t > 0.0: wave_banner_t -= delta

	if phase == "cutscene":
		var full_txt: String = str(DIALOGUE[dlg_idx]["txt"])
		var prev_i := int(dlg_chars)
		dlg_chars = minf(float(full_txt.length()), dlg_chars + delta * 36.0)
		if int(dlg_chars) > prev_i and int(dlg_chars) % 3 == 0:
			AudioManager.play_sfx("text_blip", 1.05 if DIALOGUE[dlg_idx]["who"] == "hero" else 0.85)
		queue_redraw()
		return

	if phase == "glory_kill":
		gk_t += delta
		if gk_t >= 2.8:
			phase = "gameover"
		queue_redraw()
		return

	if phase != "fight":
		queue_redraw()
		return

	if hit_stop > 0.0:
		hit_stop -= delta
		queue_redraw()
		return

	invuln = maxf(0.0, invuln - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	frost_t = maxf(0.0, frost_t - delta)
	web_t = maxf(0.0, web_t - delta)
	if combo_t > 0.0:
		combo_t -= delta
		if combo_t <= 0.0: combo = 0
	if shockwave_r >= 0.0:
		shockwave_r += delta * 520.0
		if shockwave_r > 420.0: shockwave_r = -1.0

	var move_in := (1.0 if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D) else 0.0) - (1.0 if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A) else 0.0)
	var spd_mult := 0.55 if frost_t > 0.0 else (0.68 if web_t > 0.0 else 1.0)
	if dash_t > 0.0:
		dash_t -= delta
		vx = dash_dir * 340.0
		vy = 0.0
	elif kick_t > 0.0:
		kick_t -= delta
		vx = kick_dir * 295.0
	else:
		vx = move_in * 172.0 * spd_mult
		if move_in != 0.0: facing = move_in

	var prev_y := py
	vy += GRAVITY * (1.0 if dash_t <= 0.0 else 0.0) * delta
	px = clampf(px + vx * delta, 44.0, W - 24.0)
	py += vy * delta
	on_ground = false
	for pl in PLATS:
		if vy >= 0.0 and prev_y + 15.0 <= pl.position.y + 4.0 and py + 15.0 >= pl.position.y and px >= pl.position.x - 6.0 and px <= pl.end.x + 6.0:
			py = pl.position.y - 15.0
			vy = 0.0
			on_ground = true
			jumps_left = 2
	if py >= FLOOR_Y - 15.0:
		py = FLOOR_Y - 15.0
		vy = 0.0
		on_ground = true
		jumps_left = 2

	# Enemies AI
	var alive := 0
	for e in enemies:
		if e["flash"] > 0.0: e["flash"] = maxf(0.0, float(e["flash"]) - delta)
		if e["dead"]:
			e["dead_t"] += delta
			e["vy"] += GRAVITY * delta
			e["y"] = minf(FLOOR_Y - 12.0, float(e["y"]) + float(e["vy"]) * delta)
			continue
		alive += 1
		e["dir"] = 1.0 if px >= float(e["x"]) else -1.0
		if e["burst"] > 0:
			e["burst_t"] -= delta
			if e["burst_t"] <= 0.0:
				e["burst"] -= 1; e["burst_t"] = 0.14
				projs.append({"p": Vector2(e["x"], e["y"] - 4), "v": Vector2(float(e["dir"]) * 210.0, 0), "r": 3.5, "col": e["spec"]["color"], "kind": "bullet", "grav": 0.0, "src": e["id"], "dmg": 2, "ref": false, "life": 2.2})
		if e["tongue_t"] > 0.0:
			e["tongue_t"] -= delta
			e["tongue_len"] = (1.0 - absf(float(e["tongue_t"]) / 0.24 - 1.0)) * 124.0
			var tip := Vector2(float(e["x"]) + float(e["dir"]) * float(e["tongue_len"]), float(e["y"]) - 4.0)
			if tip.distance_to(Vector2(px, py)) < 16.0:
				vx = -float(e["dir"]) * 230.0; vy = -150.0; e["tongue_t"] = 0.0
				_damage_hero(str(e["id"]), 2, float(e["x"]))
		else:
			e["tongue_len"] = 0.0
		e["st_t"] -= delta
		e["atk_cd"] -= delta
		if e["atk_cd"] <= 0.0:
			_enemy_attack(e)
		elif e["st_t"] <= 0.0:
			e["state"] = "move"
			var sp_v := float(e["spec"]["chase"]) * (1.35 if e["rage"] else 0.72)
			e["x"] = clampf(float(e["x"]) + float(e["dir"]) * sp_v * delta + float(e["vx"]) * delta, 56.0, W - 26.0)
			e["vx"] *= 0.9
		var gm: float = 0.48 if (str(e["spec"]["trait"]) == "glide" and float(e["vy"]) > 0.0) else 1.0
		e["vy"] += GRAVITY * gm * delta
		e["y"] = minf(FLOOR_Y - 14.0, float(e["y"]) + float(e["vy"]) * delta)
		if float(e["y"]) >= FLOOR_Y - 14.0 and float(e["vy"]) > 0.0: e["vy"] = 0.0

		# Contact stomp / dropkick / hurt
		var dpos := Vector2(px - float(e["x"]), py - float(e["y"]))
		if absf(dpos.x) < 18.0 and absf(dpos.y) < 22.0:
			if kick_t > 0.0:
				kick_t = 0.0; vx = -kick_dir * 195.0; vy = -215.0; jumps_left = 1
				_hurt_enemy(e, 2 if str(e["spec"]["trait"]) != "armor" else 1)
			elif vy > 8.0 and py < float(e["y"]) - 3.0:
				vy = -275.0; jumps_left = 1
				_hurt_enemy(e, 1)
			elif dash_t <= 0.0:
				_damage_hero(str(e["id"]), 2, float(e["x"]))

	# Projectiles (dash-parry reflects them back!)
	for i in range(projs.size() - 1, -1, -1):
		var pr: Dictionary = projs[i]
		pr["life"] -= delta
		pr["v"] = (pr["v"] as Vector2) + Vector2(0, float(pr["grav"]) * delta)
		pr["p"] = (pr["p"] as Vector2) + (pr["v"] as Vector2) * delta
		var ppos: Vector2 = pr["p"]
		if pr["life"] <= 0.0 or ppos.x < -10.0 or ppos.x > W + 10.0:
			if pr["kind"] == "acid" and not pr["ref"]:
				for sx in [-64.0, 64.0]:
					projs.append({"p": ppos, "v": Vector2(sx, -110.0), "r": 3.0, "col": pr["col"], "kind": "acid_mini", "grav": 360.0, "src": pr["src"], "dmg": 2, "ref": false, "life": 0.7})
			projs.remove_at(i); continue
		if pr["ref"]:
			for e in enemies:
				if not e["dead"] and ppos.distance_to(Vector2(e["x"], e["y"])) < 18.0:
					_hurt_enemy(e, 2); projs.remove_at(i); break
		elif ppos.distance_to(Vector2(px, py)) < float(pr["r"]) + 11.0:
			if dash_t > 0.0:
				pr["ref"] = true
				pr["v"] = -(pr["v"] as Vector2) * 1.65
				pr["col"] = Color(0.45, 0.96, 1.0)
				energy = minf(100.0, energy + 24.0)
				hit_stop = 0.045
				shake = 4.5
				AudioManager.play_sfx("parry", 1.1)
				_spawn_popup(ppos, "PARRY!", Color(0.45, 0.98, 1.0))
			else:
				if pr["kind"] == "frost": frost_t = 2.0
				elif pr["kind"] == "web": web_t = 2.4
				_damage_hero(str(pr["src"]), int(pr["dmg"]), ppos.x)
				projs.remove_at(i)

	# MegaMan E-capsules
	for i in range(capsules.size() - 1, -1, -1):
		var cp: Dictionary = capsules[i]
		cp["life"] -= delta
		cp["vy"] += GRAVITY * delta
		cp["p"] = Vector2(cp["p"].x, minf(FLOOR_Y - 7.0, float(cp["p"].y) + float(cp["vy"]) * delta))
		if (cp["p"] as Vector2).distance_to(Vector2(px, py)) < 20.0:
			hp = mini(MAX_HP, hp + 5)
			AudioManager.play_sfx("one_up", 1.25)
			_spawn_popup(cp["p"], "+5 HP", Color(0.45, 0.96, 1.0))
			capsules.remove_at(i)
		elif float(cp["life"]) <= 0.0:
			capsules.remove_at(i)

	for i in range(popups.size() - 1, -1, -1):
		popups[i]["life"] -= delta
		popups[i]["p"] += Vector2(0, -28.0 * delta)
		if popups[i]["life"] <= 0.0: popups.remove_at(i)

	if alive == 0:
		enemies.clear()
		if wave_idx + 1 < WAVES.size():
			_spawn_wave(wave_idx + 1)
		else:
			phase = "win"
			flash_a = 0.95
			flash_col = Color(1.0, 0.92, 0.45)
			AudioManager.play_sfx("victory", 1.0)
			AudioManager.play_bgm("ending_true")
	queue_redraw()


var last_sc: float = 2.0
var last_shake: Vector2 = Vector2.ZERO


func _draw_txt(pos: Vector2, text: String, align: int, width: float, fsize: int, col: Color) -> void:
	draw_set_transform(last_shake * last_sc, 0.0, Vector2.ONE)
	draw_string(ThemeDB.fallback_font, pos * last_sc, text, align, width * last_sc, int(round(fsize * last_sc)), col)
	draw_set_transform(last_shake * last_sc, 0.0, Vector2(last_sc, last_sc))


func _draw_mtxt(pos: Vector2, text: String, align: int, width: float, fsize: int, max_lines: int, col: Color) -> void:
	draw_set_transform(last_shake * last_sc, 0.0, Vector2.ONE)
	draw_multiline_string(ThemeDB.fallback_font, pos * last_sc, text, align, width * last_sc, int(round(fsize * last_sc)), max_lines, col)
	draw_set_transform(last_shake * last_sc, 0.0, Vector2(last_sc, last_sc))


func _draw_spr(k: String, pos: Vector2, flip_h: bool = false, sc: float = 1.0, mod: Color = Color.WHITE) -> void:
	if not tex.has(k): return
	var im: Texture2D = tex[k]
	var sz := im.get_size() * sc
	var sx_dir := -1.0 if flip_h else 1.0
	draw_set_transform((pos + last_shake) * last_sc, 0.0, Vector2(sx_dir * last_sc, last_sc))
	draw_texture_rect(im, Rect2(-sz * 0.5, sz), false, mod)
	draw_set_transform(last_shake * last_sc, 0.0, Vector2(last_sc, last_sc))


func _draw_megaman_bar(x: float, y: float, val: float, max_val: float, c_top: Color, c_bot: Color, lbl: String) -> void:
	var segs := 20
	var bw := 12.0
	var seg_h := 4.0
	var gap := 1.0
	var total_h := segs * (seg_h + gap) + 4.0
	draw_rect(Rect2(x - 2, y - 2, bw + 4, total_h + 2), Color(0.05, 0.07, 0.14, 0.94))
	draw_rect(Rect2(x - 2, y - 2, bw + 4, total_h + 2), Color(0.75, 0.84, 1.0, 0.85), false, 1.0)
	var fill_n := int(ceil((val / max_val) * segs))
	for i in range(segs):
		var sy := y + (segs - 1 - i) * (seg_h + gap) + 1.0
		if i < fill_n:
			var col := c_top.lerp(c_bot, float(i) / float(segs))
			draw_rect(Rect2(x + 1, sy, bw - 2, seg_h), col)
			draw_rect(Rect2(x + 2, sy + 1, 2, seg_h - 2), Color(1, 1, 1, 0.65))
		else:
			draw_rect(Rect2(x + 1, sy, bw - 2, seg_h), Color(0.12, 0.14, 0.22, 0.8))
	_draw_txt(Vector2(x - 4, y - 5), lbl, HORIZONTAL_ALIGNMENT_CENTER, 20, 7, c_top)


func _draw() -> void:
	var sc := size.x / W
	var sx := randf_range(-shake, shake)
	var sy := randf_range(-shake, shake)
	last_sc = sc
	last_shake = Vector2(sx, sy)
	draw_set_transform(last_shake * sc, 0.0, Vector2(sc, sc))
	var font := ThemeDB.fallback_font

	# Rift Arena background
	draw_rect(Rect2(0, 0, W, H), Color(0.06, 0.04, 0.11))
	var pulse := 0.5 + 0.5 * sin(t * 2.8)
	draw_circle(Vector2(288, 128), 118 + pulse * 18, Color(0.55, 0.10, 0.35, 0.16))
	draw_circle(Vector2(288, 128), 72 + pulse * 10, Color(0.95, 0.22, 0.32, 0.18))
	for i in range(6):
		var lx := fmod(i * 107.0 + t * 18.0, W)
		draw_line(Vector2(lx, 0), Vector2(lx + sin(t + i) * 28.0, FLOOR_Y), Color(0.75, 0.20, 0.45, 0.09), 2.0)

	# Floor & MegaMan-style floating platforms
	draw_rect(Rect2(0, FLOOR_Y, W, 56), Color(0.11, 0.09, 0.18))
	draw_rect(Rect2(0, FLOOR_Y, W, 4), Color(1.0, 0.32, 0.55, 0.92))
	for pl in PLATS:
		draw_rect(pl, Color(0.20, 0.22, 0.36))
		draw_rect(Rect2(pl.position.x, pl.position.y, pl.size.x, 3), Color(0.45, 0.90, 1.0))

	if phase == "glory_kill":
		_draw_glory_kill(font)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return

	# Capsules & Shockwave
	for cp in capsules:
		var p: Vector2 = cp["p"]
		draw_circle(p, 7.0, Color(0.32, 0.88, 1.0, 0.32))
		draw_rect(Rect2(p.x - 5, p.y - 6, 10, 12), Color(0.22, 0.65, 1.0))
		_draw_txt(Vector2(p.x - 5, p.y + 3), "E", HORIZONTAL_ALIGNMENT_CENTER, 10, 8, Color.WHITE)
	if shockwave_r >= 0.0:
		draw_arc(shockwave_p, shockwave_r, 0.0, TAU, 36, Color(1.0, 0.88, 0.28, 0.9), 5.0)

	# Enemies
	for e in enemies:
		var st: String = "death" if bool(e["dead"]) else str(e["state"])
		var k: String = "gunsaw_%s_%s" % [str(e["id"]), st]
		var mod := Color(1, 0.4, 0.4) if float(e["flash"]) > 0.0 else Color.WHITE
		if str(e["spec"]["trait"]) == "cloak": mod.a = 0.55 + 0.35 * sin(t * 4.0)
		_draw_spr(k, Vector2(e["x"], e["y"]), float(e["dir"]) < 0.0, 1.0, mod)
		if float(e["tongue_len"]) > 2.0:
			var ep := Vector2(float(e["x"]) + float(e["dir"]) * float(e["tongue_len"]), float(e["y"]) - 4.0)
			draw_line(Vector2(e["x"], float(e["y"]) - 4.0), ep, Color(1.0, 0.42, 0.72), 4.0)
			draw_circle(ep, 4.0, Color(1.0, 0.78, 0.88))
		if not e["dead"]:
			draw_rect(Rect2(float(e["x"]) - 12, float(e["y"]) - 24, 24, 3), Color(0, 0, 0, 0.8))
			draw_rect(Rect2(float(e["x"]) - 11, float(e["y"]) - 23, 22 * (float(e["hp"]) / float(e["max_hp"])), 1.5), e["spec"]["color"])

	# Projectiles
	for pr in projs:
		var p: Vector2 = pr["p"]; var r: float = float(pr["r"])
		draw_circle(p, r + 1.5, Color(pr["col"].r, pr["col"].g, pr["col"].b, 0.35))
		draw_circle(p, r, pr["col"])

	# Hero (supports crouching on S / Down when standing still!)
	var crouch_held: bool = Input.is_action_pressed("ui_down") or Input.is_action_pressed("crouch") or Input.is_key_pressed(KEY_S)
	var hk := "hero_ko" if hp <= 0 else ("hero_dropkick_0" if kick_t > 0.0 else ("hero_jump_0" if not on_ground else ("hero_run_%d" % (int(t * 11) % 4) if absf(vx) > 8.0 else ("hero_crouch" if crouch_held else "hero_idle_%d" % (int(t * 5) % 2)))))
	var hmod := Color(0.55, 0.92, 1.0) if frost_t > 0.0 else Color.WHITE
	if invuln > 0.0 and int(t * 20) % 2 == 0: hmod.a = 0.45
	if dash_t > 0.0:
		draw_circle(Vector2(px, py), 16.0, Color(0.45, 0.96, 1.0, 0.42))
	_draw_spr(hk, Vector2(px, py), facing < 0.0, 1.0, hmod)

	# Popups
	for pp in popups:
		_draw_txt(pp["p"] - Vector2(28, 0), str(pp["txt"]), HORIZONTAL_ALIGNMENT_CENTER, 56, 8, pp["col"])

	# Elemental screen rim
	if frost_t > 0.0: draw_rect(Rect2(0, 0, W, H), Color(0.55, 0.94, 1.0, 0.25), false, 8.0)
	if web_t > 0.0:
		for i in range(6): draw_line(Vector2(0, i * 54), Vector2(W, H - i * 40), Color(0.95, 0.97, 1.0, 0.22), 1.5)

	# MegaMan vertical HP & EN bars (ONLY in this level!)
	if phase == "fight":
		_draw_megaman_bar(14, 72, hp_disp, float(MAX_HP), Color(1.0, 0.94, 0.32), Color(1.0, 0.42, 0.14), "HP")
		_draw_megaman_bar(32, 72, energy, 100.0, Color(0.40, 0.96, 1.0), Color(0.20, 0.48, 1.0), "EN")
		_draw_txt(Vector2(0, 18), "РАЗЛОМ ГАНСО  •  ВОЛНА %d / 5  •  ОЧКИ: %d" % [wave_idx + 1, score], HORIZONTAL_ALIGNMENT_CENTER, W, 11, Color(1.0, 0.88, 0.45))
		_draw_txt(Vector2(0, 314), "A/D: Бег  •  S/↓: Присед  •  SPACE: Прыжок  •  C: Дропкик  •  SHIFT: PARRY  •  Q: OVERDRIVE  •  G: Глорикиллы", HORIZONTAL_ALIGNMENT_CENTER, W, 7, Color(0.84, 0.90, 1.0, 0.9))
		if wave_banner_t > 0.0:
			draw_rect(Rect2(0, 126, W, 38), Color(0, 0, 0, 0.72 * minf(1.0, wave_banner_t)))
			_draw_txt(Vector2(0, 150), "ВОЛНА %d / 5" % (wave_idx + 1), HORIZONTAL_ALIGNMENT_CENTER, W, 20, Color(1.0, 0.38, 0.56))

	# Cinematic Dialogue Cutscene!
	if phase == "cutscene":
		draw_rect(Rect2(0, 0, W, 42), Color.BLACK)
		draw_rect(Rect2(0, H - 102, W, 102), Color.BLACK)
		var d: Dictionary = DIALOGUE[dlg_idx]
		var box := Rect2(44, H - 90, W - 88, 76)
		draw_rect(box, Color(0.05, 0.04, 0.09, 0.95))
		draw_rect(box, d["col"], false, 2.0)
		var pk: String = "hero_idle_0" if str(d["who"]) == "hero" else "gunsaw_%s_alert" % str(d["who"])
		_draw_spr(pk, Vector2(82, H - 52), false, 1.9, Color.WHITE)
		_draw_txt(Vector2(124, H - 70), str(d["name"]), HORIZONTAL_ALIGNMENT_LEFT, 360, 12, d["col"])
		_draw_mtxt(Vector2(124, H - 50), str(d["txt"]).substr(0, int(dlg_chars)), HORIZONTAL_ALIGNMENT_LEFT, 385, 9, 4, Color.WHITE)
		_draw_txt(Vector2(350, H - 20), "SPACE — далее   •   ESC — в бой", HORIZONTAL_ALIGNMENT_LEFT, 180, 7, Color(0.75, 0.80, 0.92))

	if phase == "win":
		draw_rect(Rect2(0, 0, W, H), Color(0.06, 0.05, 0.02, 0.72))
		_draw_spr("hero_victory_0", Vector2(288, 128), false, 2.2)
		_draw_txt(Vector2(0, 186), "РАЗЛОМ ГАНСО ЗАКРЫТ!", HORIZONTAL_ALIGNMENT_CENTER, W, 22, Color(1.0, 0.92, 0.35))
		_draw_txt(Vector2(0, 212), "Все 15 видов повержены!  Счёт: %d" % score, HORIZONTAL_ALIGNMENT_CENTER, W, 12, Color.WHITE)
		_draw_txt(Vector2(0, 244), "R — сыграть снова   •   ESC — в Dev Room", HORIZONTAL_ALIGNMENT_CENTER, W, 10, Color(0.85, 0.90, 1.0))

	if phase == "gameover":
		draw_rect(Rect2(0, 0, W, H), Color(0.08, 0.02, 0.04, 0.80))
		var gkd: Dictionary = GLORY_KILLS[gk_species]
		_draw_txt(Vector2(0, 118), "ПОРАЖЕНИЕ", HORIZONTAL_ALIGNMENT_CENTER, W, 24, Color(1.0, 0.25, 0.32))
		_draw_txt(Vector2(0, 152), "Добивание: %s — %s" % [gk_species.to_upper(), gkd["name"]], HORIZONTAL_ALIGNMENT_CENTER, W, 12, gkd["col"])
		_draw_txt(Vector2(0, 178), "\"%s\"" % gkd["line"], HORIZONTAL_ALIGNMENT_CENTER, W, 10, Color.WHITE)
		_draw_txt(Vector2(0, 232), "R — заново   •   G — все 15 глорикиллов   •   ESC — Dev Room", HORIZONTAL_ALIGNMENT_CENTER, W, 10, Color(0.90, 0.92, 1.0))

	if phase == "gk_menu":
		draw_rect(Rect2(36, 42, W - 72, H - 84), Color(0.04, 0.03, 0.08, 0.96))
		draw_rect(Rect2(36, 42, W - 72, H - 84), Color(1.0, 0.32, 0.56), false, 2.0)
		_draw_txt(Vector2(0, 68), "ГАЛЕРЕЯ ГЛОРИКИЛЛОВ (ВЫБЕРИ ВРАГА)", HORIZONTAL_ALIGNMENT_CENTER, W, 13, Color(1.0, 0.84, 0.38))
		for i in range(GunsawDataScript.ORDER.size()):
			var sid: String = str(GunsawDataScript.ORDER[i])
			var col_i := i % 5; var row_i := i / 5
			var r := Rect2(54 + col_i * 94, 86 + row_i * 58, 86, 48)
			draw_rect(r, Color(0.25, 0.10, 0.18) if i == gk_sel else Color(0.10, 0.10, 0.18))
			draw_rect(r, Color(1, 0.92, 0.35) if i == gk_sel else Color(0.35, 0.38, 0.55), false, 1.5)
			_draw_spr("gunsaw_%s_attack" % sid, r.position + Vector2(22, 24), false, 0.9)
			_draw_txt(r.position + Vector2(36, 28), sid.capitalize().substr(0, 7), HORIZONTAL_ALIGNMENT_LEFT, 48, 7, GLORY_KILLS[sid]["col"])
		_draw_txt(Vector2(0, H - 54), "Стрелки — выбор  •  ENTER — смотреть глорикилл  •  ESC — назад", HORIZONTAL_ALIGNMENT_CENTER, W, 9, Color(0.85, 0.90, 1.0))

	if flash_a > 0.01:
		draw_rect(Rect2(0, 0, W, H), Color(flash_col.r, flash_col.g, flash_col.b, flash_a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_glory_kill(font: Font) -> void:
	var gkd: Dictionary = GLORY_KILLS[gk_species]
	var col: Color = gkd["col"]
	var p := clampf(gk_t / 2.8, 0.0, 1.0)
	draw_rect(Rect2(0, 0, W, H), Color(0.05, 0.01, 0.03))
	# Letterbox bars
	draw_rect(Rect2(0, 0, W, 46), Color.BLACK)
	draw_rect(Rect2(0, H - 72, W, 72), Color.BLACK)
	# Dynamic backdrop FX per species!
	var cx := 288.0; var cy := 152.0
	if p < 0.72:
		var pulse := 0.5 + 0.5 * sin(gk_t * 28.0)
		draw_circle(Vector2(cx, cy), 68.0 + pulse * 44.0, Color(col.r, col.g, col.b, 0.20))
		if gk_species in ["voyager", "chik", "dune"]:
			for s in range(5):
				var sy0 := 60.0 + s * 36.0
				draw_line(Vector2(40, sy0), Vector2(W - 40, sy0 + 48.0 * sin(gk_t * 14.0 + s)), col, 3.0)
		elif gk_species == "velvet":
			for s in range(8):
				var a := s * TAU / 8.0
				draw_line(Vector2(cx, cy), Vector2(cx + cos(a) * 240, cy + sin(a) * 160), Color(0.95, 0.97, 1.0, 0.55), 2.0)
		elif gk_species == "roza":
			draw_rect(Rect2(cx + 38, cy - 38, 66, 78), Color(0.55, 0.94, 1.0, 0.45))
		elif gk_species == "crystal":
			draw_line(Vector2(cx - 56, cy), Vector2(cx + 68 + sin(gk_t * 18.0) * 24, cy), Color(1.0, 0.42, 0.74), 7.0)
		elif gk_species == "shelly":
			draw_circle(Vector2(cx + 66, cy + 28), 32.0 + sin(gk_t * 16.0) * 18.0, Color(0.74, 1.0, 0.0, 0.42))
		elif gk_species in ["experiment", "albino", "milky"]:
			draw_line(Vector2(cx - 40, cy - 4), Vector2(cx + 80, cy - 4), Color(1.0, 0.22, 0.24, 0.75), 3.0)
	# Big dramatic attacker + hero sprites!
	var ax := lerpf(160.0, 236.0, minf(1.0, p * 2.2))
	var hx := 340.0 + (sin(gk_t * 42.0) * 6.0 if p < 0.7 else 0.0)
	var h_key := "hero_hurt" if p < 0.62 else "hero_ko"
	_draw_spr("gunsaw_%s_%s" % [gk_species, "attack" if p < 0.68 else "idle"], Vector2(ax, 152), false, 3.0)
	_draw_spr(h_key, Vector2(hx, 158 if p < 0.62 else 174), true, 2.7, Color(1, 0.55, 0.55) if p < 0.62 else Color(0.7, 0.6, 0.6))
	_draw_txt(Vector2(0, 30), "GLORY KILL  —  %s" % gkd["name"], HORIZONTAL_ALIGNMENT_CENTER, W, 13, col)
	_draw_txt(Vector2(0, H - 36), "%s: \"%s\"" % [gk_species.to_upper(), gkd["line"]], HORIZONTAL_ALIGNMENT_CENTER, W, 11, Color.WHITE)
