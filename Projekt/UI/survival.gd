extends Control

const GunsawDataScript = preload("res://Scripts/gunsaw_data.gd")

## ВЫЖИВАНИЕ — Survival Mode (1:1 with Web)
## 2v3 → 2v2 → 2v1, each phase 1:37, two heroes (player + bot), 20 HP each.
## Player can use enemy attacks. Music: 3×1:37 continuous, no restart.

const W := 576.0
const H := 324.0
const ARENA_W := 960.0
const FLOOR_Y := 274.0
const GRAVITY := 860.0
const MAX_HP := 20
const PHASE_TIME := 97.0 # 1:37

const HEROES := ["rift", "crow", "nut", "1x"]
const HERO_NAMES := {"rift": "RIFT", "crow": "CROW", "nut": "NUT", "1x": "1X"}
const HERO_COLORS := {
	"rift": Color(0.45, 0.85, 1.0),
	"crow": Color(1.0, 0.20, 0.30),
	"nut": Color(1.0, 0.54, 0.24),
	"1x": Color(0.24, 1.0, 0.38),
}
const ENEMY_POOL := [
	"experiment", "albino", "orange", "milky", "leapy", "chompy",
	"roza", "voyager", "baron", "chik", "crystal", "velvet", "icke", "shelly", "dune",
]
const PHASES := [
	{"tag": "2v3", "enemies": 3, "label": "2v3"},
	{"tag": "2v2", "enemies": 2, "label": "2v2"},
	{"tag": "2v1", "enemies": 1, "label": "2v1"},
]

var rng := RandomNumberGenerator.new()
var t: float = 0.0
var phase_idx: int = 0
var phase: String = "2v3"
var phase_timer: float = PHASE_TIME
var hit_stop: float = 0.0
var shake: float = 0.0
var flash_a: float = 0.0
var flash_col: Color = Color.WHITE
var combo: int = 0
var combo_t: float = 0.0
var score: float = 0.0
var kills: int = 0
var banner_t: float = 0.0
var banner_txt: String = ""
var banner_col: Color = Color(1.0, 0.38, 0.56)
var cam_x: float = W / 2.0
var over: bool = false
var over_t: float = 0.0
var victory: bool = false
var game_state: String = "menu"
var prev_enemy_ids: Array = []

var heroes: Array = []
var enemies: Array = []
var projs: Array = []
var particles: Array = []
var rings: Array = []
var popups: Array = []
var muzzles: Array = []
var speech_bubbles: Array = []
var ice_patches: Array = []
var embers: Array = []

var hero_tex := {}
var enemy_tex := {}

var _keys_down := {}
var _keys_pressed_this_frame := {}

var _font: Font = null
var _view_scale: float = 2.0
var _view_off: Vector2 = Vector2.ZERO

func _key_down(keycode: int) -> bool:
	return _keys_down.get(keycode, false)

func _key_pressed(keycode: int) -> bool:
	return _keys_pressed_this_frame.get(keycode, false)

func _clear_pressed() -> void:
	_keys_pressed_this_frame.clear()

func _dist(x1: float, y1: float, x2: float, y2: float) -> float:
	var dx: float = x2 - x1
	var dy: float = y2 - y1
	return sqrt(dx * dx + dy * dy)

func _ready() -> void:
	# Survival is a standalone mode. Do not inherit a paused tree from a level,
	# otherwise the preparation screen and the flash timer never advance.
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# The root Control must cover the viewport, not retain the size of the
	# previous scene. This also makes viewport resize events reliable.
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	clip_contents = false
	set_process(true)
	set_process_input(true)
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_update_view_metrics()
	rng.randomize()
	_font = get_theme_default_font()
	_load_textures()
	_init_embers()
	AudioManager.play_bgm("menu")
	game_state = "menu"
	queue_redraw()

func _load_textures() -> void:
	var h_keys := ["idle_0", "idle_1", "hurt", "hurt_0", "hurt_1", "jump_0", "ko"]
	for hk in h_keys:
		var gg_path: String = "res://Assets/Sprites/gg_hero_%s.png" % hk
		if ResourceLoader.exists(gg_path):
			hero_tex["rift_%s" % hk] = load(gg_path)
		var crow_path: String = "res://Assets/Sprites/gg_crow_%s.png" % hk
		if ResourceLoader.exists(crow_path):
			hero_tex["crow_%s" % hk] = load(crow_path)
		var nut_path: String = "res://Assets/Sprites/gg_nut_%s.png" % hk
		if ResourceLoader.exists(nut_path):
			hero_tex["nut_%s" % hk] = load(nut_path)
		var onex_path: String = "res://Assets/Sprites/gg_1x_%s.png" % hk
		if ResourceLoader.exists(onex_path):
			hero_tex["1x_%s" % hk] = load(onex_path)
	for sid in ENEMY_POOL:
		for st in ["idle", "idle_1", "hurt_0", "attack", "jump_0", "death"]:
			var p: String = "res://Assets/Sprites/gunsaw_%s_%s.png" % [sid, st]
			if ResourceLoader.exists(p):
				enemy_tex["%s_%s" % [sid, st]] = load(p)
		var bp: String = "res://Assets/Sprites/gunsaw_%s.png" % sid
		if ResourceLoader.exists(bp):
			enemy_tex[sid] = load(bp)

func _update_view_metrics() -> Vector2:
	# With canvas_items stretch, the Control's size can temporarily be the old
	# scene size. The window's content scale size is the stable design canvas.
	var vp: Vector2 = get_viewport_rect().size
	var base_size: Vector2i = get_window().content_scale_size
	if base_size.x >= 10 and base_size.y >= 10:
		vp = Vector2(float(base_size.x), float(base_size.y))
	elif vp.x < 10.0 or vp.y < 10.0:
		vp = size
	if vp.x < 10.0 or vp.y < 10.0:
		vp = Vector2(1152.0, 648.0)
	_view_scale = maxf(0.1, minf(vp.x / W, vp.y / H))
	_view_off = (vp - Vector2(W * _view_scale, H * _view_scale)) * 0.5
	return vp

func _on_viewport_size_changed() -> void:
	_update_view_metrics()
	queue_redraw()

func _init_embers() -> void:
	for i in range(50):
		embers.append({
			"x": rng.randf_range(0.0, ARENA_W),
			"y": rng.randf_range(0.0, FLOOR_Y),
			"vy": rng.randf_range(-28.0, -8.0),
			"vx": rng.randf_range(-10.0, 10.0),
			"s": rng.randf_range(1.0, 2.5),
			"a": rng.randf_range(0.35, 0.85),
			"col": [Color(1.0, 0.32, 0.55), Color(1.0, 0.60, 0.26)][rng.randi_range(0, 1)],
		})

func _hero_img(skin: String, hk: String) -> Texture2D:
	var key: String = "%s_%s" % [skin, hk]
	if hero_tex.has(key):
		return hero_tex[key]
	return hero_tex.get("rift_idle_0", null)

func _pick_heroes(prev_a: String, prev_b: String) -> Array:
	var pairs: Array = []
	var fallback: Array = []
	for a in HEROES:
		for b in HEROES:
			if a == b:
				continue
			var pair: Array = [a, b]
			fallback.append(pair)
			var same_pair: bool = (a == prev_a and b == prev_b) or (a == prev_b and b == prev_a)
			if not same_pair:
				pairs.append(pair)
	if pairs.is_empty():
		pairs = fallback
	var chosen: Array = pairs[rng.randi_range(0, pairs.size() - 1)]
	return chosen

func _pick_enemy_ids(count: int, prev: Array) -> Array:
	var ids: Array = []
	var candidates: Array = []
	for id in ENEMY_POOL:
		if not prev.has(id):
			candidates.append(id)
	if candidates.size() < count:
		candidates = ENEMY_POOL.duplicate()
	while ids.size() < count and not candidates.is_empty():
		var index: int = rng.randi_range(0, candidates.size() - 1)
		ids.append(candidates[index])
		candidates.remove_at(index)
	return ids

func _spawn_enemy(sid: String, sx: float) -> void:
	var sp: Dictionary = GunsawDataScript.get_spec(sid)
	var mhp: int = maxi(3, int(sp["hp"]) + 1)
	var e := {
		"id": sid, "sp": sp, "x": sx, "y": FLOOR_Y - 14.0,
		"vx": 0.0, "vy": 0.0, "dir": -1.0,
		"hp": mhp, "max_hp": mhp, "spd_mult": 1.0,
		"state": "alert", "st_t": 0.55,
		"atk_cd": float(sp["atk_cd"]) * rng.randf_range(0.55, 1.15),
		"burst": 0, "burst_t": 0.0, "flash": 0.0,
		"dead": false, "dead_t": 0.0, "tongue_t": 0.0,
		"rage": false, "say_cd": rng.randf_range(2.0, 4.0),
		"alive_t": 0.0, "hurt_t": 0.0, "grounded": true,
		"elite": false,
	}
	enemies.append(e)
	_sv_ring(sx, FLOOR_Y - 14.0, sp["color"], 40.0, 180.0, 3.0)
	_sv_particles(sx, FLOOR_Y - 14.0, 12, sp["color"], 40.0, 150.0, 120.0, 0.4, 2.2)

func _start_phase(idx: int) -> void:
	var ph: Dictionary = PHASES[idx]
	phase_idx = idx
	phase = ph["tag"]
	phase_timer = PHASE_TIME
	cam_x = ARENA_W * 0.5
	enemies.clear()
	projs.clear()
	var prev_a: String = heroes[0]["skin"] if heroes.size() > 0 else ""
	var prev_b: String = heroes[1]["skin"] if heroes.size() > 1 else ""
	var hs: Array = _pick_heroes(prev_a, prev_b)
	heroes.clear()
	heroes.append(_make_hero(hs[0], 220.0, 1.0, true))
	heroes.append(_make_hero(hs[1], ARENA_W - 220.0, -1.0, false))
	var ids: Array = _pick_enemy_ids(int(ph["enemies"]), prev_enemy_ids)
	prev_enemy_ids = ids.duplicate()
	for i in range(ids.size()):
		var sx: float = clampf(ARENA_W / 2.0 + (float(i) - float(ids.size() - 1) / 2.0) * 130.0, 80.0, ARENA_W - 80.0)
		_spawn_enemy(ids[i], sx)
	banner_t = 2.0
	banner_txt = "ФАЗА: %s" % ph["label"]
	banner_col = Color(1.0, 0.38, 0.56)
	shake = maxf(shake, 8.0)
	flash_a = 0.0
	AudioManager.play_sfx("powerup", 1.0)

func _make_hero(skin: String, x: float, facing: float, is_player: bool) -> Dictionary:
	return {
		"skin": skin, "x": x, "y": FLOOR_Y - 16.0,
		"vx": 0.0, "vy": 0.0, "facing": facing,
		"hp": MAX_HP, "hp_disp": float(MAX_HP),
		"on_ground": true, "jumps_left": 2,
		"atk_cd": 0.0, "enemy_atk_cd": 0.0, "attack_t": 0.0,
		"hero_hurt_t": 0.0, "invuln": 0.0, "state": "idle",
		"is_player": is_player, "frost_t": 0.0, "web_t": 0.0,
	}

func _nearest_hero(x: float, y: float) -> Dictionary:
	var best: Dictionary = {}
	var bd: float = 99999.0
	for h in heroes:
		if h["hp"] <= 0:
			continue
		var d: float = _dist(x, y, h["x"], h["y"])
		if d < bd:
			bd = d
			best = h
	return best

func _nearest_enemy(x: float, y: float) -> Dictionary:
	var best: Dictionary = {}
	var bd: float = 99999.0
	for e in enemies:
		if e["dead"]:
			continue
		var d: float = _dist(x, y, e["x"], e["y"])
		if d < bd:
			bd = d
			best = e
	return best

func _sv_ring(x: float, y: float, col: Color, max_r: float, spd: float, lw: float) -> void:
	rings.append({"x": x, "y": y, "r": 4.0, "max_r": max_r, "spd": spd, "lw": lw, "col": col})

func _sv_particles(x: float, y: float, count: int, col: Color, spd_min: float, spd_max: float, grav: float, life_max: float, sz: float) -> void:
	for i in range(count):
		var a: float = rng.randf_range(0.0, TAU)
		var sp: float = rng.randf_range(spd_min, spd_max)
		particles.append({
			"x": x, "y": y,
			"vx": cos(a) * sp, "vy": sin(a) * sp - 30.0,
			"g": grav, "life": life_max * rng.randf_range(0.6, 1.0), "max": life_max,
			"col": col, "s": sz,
		})

func _sv_muzzle(x: float, y: float, col: Color, rad: float) -> void:
	muzzles.append({"x": x, "y": y, "r": rad, "life": 0.12, "max": 0.12, "col": col})

func _sv_popup(x: float, y: float, txt: String, col: Color) -> void:
	popups.append({"x": x, "y": y, "txt": txt, "col": col, "life": 0.9, "max": 0.9})

func _lead_dir(e: Dictionary, proj_spd: float, hx: float, hy: float) -> Vector2:
	var dist: float = _dist(hx, hy - 4.0, e["x"], e["y"] - 4.0)
	var lt: float = minf(0.5, dist / maxf(80.0, proj_spd)) * 0.5
	var tx: float = clampf(hx, 24.0, ARENA_W - 24.0)
	var ty: float = clampf(hy, 42.0, FLOOR_Y - 12.0)
	var dx: float = tx - e["x"]
	var dy: float = ty - (e["y"] - 4.0)
	var ln: float = maxf(sqrt(dx * dx + dy * dy), 1.0)
	return Vector2(dx / ln, dy / ln)

func _add_proj(x: float, y: float, vx: float, vy: float, r: float, col: Color, kind: String, grav: float, dmg: int, ref: bool, life: float) -> void:
	projs.append({
		"x": x, "y": y, "vx": vx, "vy": vy, "r": r, "col": col,
		"kind": kind, "grav": grav, "src": "", "dmg": dmg, "ref": ref, "life": life,
	})

func _enemy_attack(e: Dictionary) -> void:
	var sid: String = e["id"]
	var sp: Dictionary = e["sp"]
	var d: float = e["dir"]
	e["state"] = "attack"
	e["st_t"] = 0.42
	e["atk_cd"] = float(sp["atk_cd"]) * rng.randf_range(0.85, 1.2)
	var target: Dictionary = _nearest_hero(e["x"], e["y"])
	if target.is_empty():
		return
	var px: float = e["x"] + d * 14.0
	var py: float = e["y"] - 4.0
	var muzzle_r: float = 16.0 if sid in ["orange", "baron"] else 11.0
	_sv_muzzle(px, py, sp["color"], muzzle_r)
	_sv_particles(px, py, 4, Color(1.0, 0.90, 0.55), 30.0, 95.0, 260.0, 0.28, 1.8)
	var proj_spd: float = 185.0
	if sid == "albino":
		proj_spd = 255.0
	elif sid == "orange":
		proj_spd = 138.0
	elif sid == "velvet":
		proj_spd = 150.0
	var ld: Vector2 = _lead_dir(e, proj_spd, target["x"], target["y"])
	var atk_mode: int = rng.randi_range(0, 2)
	if atk_mode == 0:
		if sid == "experiment":
			_add_proj(px, py, ld.x * 185.0, ld.y * 185.0, 3.5, sp["color"], "bullet", 0.0, 2, false, 2.6)
		elif sid == "albino":
			_add_proj(px, py, ld.x * 265.0, ld.y * 265.0, 3.5, Color(1.0, 0.96, 0.85), "bullet", 0.0, 3, false, 2.6)
		elif sid == "orange":
			_add_proj(px, py, d * 138.0, -30.0, 5.0, Color(1.0, 0.72, 0.36), "heavy", 0.0, 3, false, 2.6)
			_add_proj(px, py, d * 138.0, 22.0, 5.0, Color(1.0, 0.72, 0.36), "heavy", 0.0, 3, false, 2.6)
		elif sid == "milky":
			e["burst"] = 3
			e["burst_t"] = 0.0
		elif sid == "leapy":
			e["vy"] = -265.0
			_add_proj(px, py, d * 185.0, 48.0, 3.5, sp["color"], "bullet", 0.0, 2, false, 2.6)
		elif sid == "chompy":
			_add_proj(px, py, d * 132.0, -155.0, 5.0, Color(0.53, 0.78, 1.0), "bubble", 360.0, 3, false, 2.6)
			e["vx"] = d * 125.0
		elif sid == "roza":
			_add_proj(px, py, d * 175.0, 0.0, 4.4, Color(0.58, 0.96, 1.0), "frost", 0.0, 2, false, 2.6)
		elif sid == "voyager":
			var vd: float = 1.0 if target["x"] >= e["x"] else -1.0
			_add_proj(e["x"], e["y"] - 4.0, vd * 215.0, 0.0, 4.4, Color(0.92, 0.36, 0.90), "shadow", 0.0, 3, false, 2.0)
		elif sid == "baron":
			for vy0 in [-52.0, 0.0, 52.0]:
				var cc: Color = Color(1.0, 0.80, 0.28) if vy0 != 0.0 else Color(1.0, 0.30, 0.24)
				_add_proj(px, py, d * 165.0, vy0, 4.6, cc, "heavy", 0.0, 3, false, 2.6)
		elif sid == "chik":
			e["vy"] = -235.0
			_add_proj(px, py, d * 175.0, 14.0, 3.5, sp["color"], "bullet", 0.0, 2, false, 2.6)
			_add_proj(px, py, d * 175.0, 58.0, 3.5, sp["color"], "bullet", 0.0, 2, false, 2.6)
		elif sid == "crystal":
			e["tongue_t"] = 0.48
		elif sid == "velvet":
			_add_proj(px, py, d * 150.0, -70.0, 6.0, Color(0.95, 0.97, 1.0), "web", 220.0, 2, false, 2.8)
		elif sid == "icke":
			e["vy"] = -260.0
			e["vx"] = d * (185.0 if e["rage"] else 135.0)
			_add_proj(px, py, d * 215.0, 0.0, 5.0, Color(1.0, 0.45, 0.34), "heavy", 0.0, 3, false, 1.9)
		elif sid == "shelly":
			_add_proj(px, py, d * 125.0, -180.0, 5.6, Color(0.74, 1.0, 0.0), "acid", 420.0, 3, false, 1.35)
		elif sid == "dune":
			e["vy"] = -225.0
			e["burst"] = 2
			e["burst_t"] = 0.0
	else:
		AudioManager.play_sfx("tick", 0.78 if sid in ["orange", "baron", "shelly"] else 1.18)
		if sid == "experiment":
			if atk_mode == 1:
				e["vy"] = -165.0
				e["vx"] = -d * 95.0
				for a in [-0.26, 0.0, 0.26]:
					var cs: float = cos(a)
					var sn: float = sin(a)
					_add_proj(px, py, (ld.x * cs - ld.y * sn) * 165.0, (ld.x * sn + ld.y * cs) * 165.0, 3.6, sp["color"], "bullet", 0.0, 2, false, 2.4)
			else:
				e["vx"] = d * 145.0
				e["vy"] = -140.0
				_add_proj(px, py, ld.x * 210.0, ld.y * 210.0, 3.8, sp["color"], "bullet", 0.0, 2, false, 2.4)
				e["burst"] = 1
				e["burst_t"] = 0.14
		elif sid == "albino":
			if atk_mode == 1:
				_add_proj(px, py, ld.x * 255.0, ld.y * 255.0, 3.5, Color(1.0, 0.96, 0.85), "bullet", 0.0, 3, false, 2.4)
				e["burst"] = 1
				e["burst_t"] = 0.12
			else:
				e["vy"] = -180.0
				e["vx"] = -d * 120.0
				_add_proj(px, py, ld.x * 245.0, ld.y * 245.0 - 60.0, 4.2, Color(1.0, 0.96, 0.85), "heavy", 140.0, 3, false, 2.8)
		elif sid == "orange":
			if atk_mode == 1:
				for a in [-0.30, -0.10, 0.10, 0.30]:
					var cs2: float = cos(a)
					var sn2: float = sin(a)
					_add_proj(px, py, (ld.x * cs2 - ld.y * sn2) * 135.0, (ld.x * sn2 + ld.y * cs2) * 135.0, 4.8, Color(1.0, 0.72, 0.36), "heavy", 0.0, 3, false, 2.4)
			else:
				e["vx"] = d * 140.0
				_sv_ring(e["x"], e["y"] + 12.0, Color(1.0, 0.72, 0.36), 44.0, 220.0, 3.0)
				for s in [-1.0, 1.0]:
					_add_proj(e["x"], e["y"] + 8.0, s * 168.0, 0.0, 5.8, Color(1.0, 0.65, 0.25), "heavy", 0.0, 3, false, 2.3)
		elif sid == "milky":
			if atk_mode == 1:
				for a in [-0.22, 0.0, 0.22]:
					var cs3: float = cos(a)
					var sn3: float = sin(a)
					_add_proj(px, py, (ld.x * cs3 - ld.y * sn3) * 205.0, (ld.x * sn3 + ld.y * cs3) * 205.0, 3.6, Color(0.86, 0.96, 1.0), "bullet", 0.0, 2, false, 2.5)
			else:
				e["vy"] = -155.0
				e["vx"] = -d * 110.0
				_add_proj(px, py, ld.x * 165.0, -115.0, 4.5, Color(0.75, 0.95, 1.0), "bubble", 260.0, 2, false, 2.6)
				e["burst"] = 1
				e["burst_t"] = 0.16
		elif sid == "leapy":
			if atk_mode == 1:
				e["vy"] = -345.0
				for a in [0.18, 0.55, 0.92]:
					_add_proj(px, py, d * cos(a) * 165.0, sin(a) * 175.0, 3.8, sp["color"], "bullet", 0.0, 2, false, 2.4)
			else:
				e["vx"] = d * 210.0
				e["vy"] = -205.0
				for vy0 in [-32.0, 32.0]:
					_add_proj(px, py, d * 215.0, vy0, 3.8, sp["color"], "bullet", 0.0, 2, false, 2.4)
		elif sid == "chompy":
			if atk_mode == 1:
				for vy0 in [-45.0, -105.0, -165.0]:
					_add_proj(px, py, d * 145.0, vy0, 4.8, Color(0.53, 0.78, 1.0), "bubble", 310.0, 2, false, 2.8)
			else:
				e["vx"] = d * 175.0
				for s in [-1.0, 1.0]:
					_add_proj(e["x"], e["y"] + 8.0, s * 155.0, -15.0, 5.2, Color(0.52, 0.78, 1.0), "heavy", 0.0, 2, false, 2.3)
		elif sid == "roza":
			if atk_mode == 1:
				for a in [-0.20, 0.0, 0.20]:
					var cs4: float = cos(a)
					var sn4: float = sin(a)
					_add_proj(px, py, (ld.x * cs4 - ld.y * sn4) * 175.0, (ld.x * sn4 + ld.y * cs4) * 175.0, 4.2, Color(0.58, 0.96, 1.0), "frost", 0.0, 2, false, 2.6)
			else:
				for ox in [-24.0, 24.0]:
					_add_proj(clampf(target["x"] + ox, 20.0, ARENA_W - 20.0), 42.0, 0.0, 135.0, 5.0, Color(0.72, 0.98, 1.0), "frost", 0.0, 2, false, 2.6)
		elif sid == "baron":
			if atk_mode == 1:
				_sv_ring(e["x"], e["y"] + 12.0, Color(0.95, 0.28, 0.24), 56.0, 260.0, 4.0)
				for s in [-1.0, 1.0]:
					_add_proj(e["x"], e["y"] + 6.0, s * 185.0, 0.0, 6.2, Color(1.0, 0.32, 0.26), "heavy", 0.0, 3, false, 2.6)
			else:
				for a in [-0.28, -0.10, 0.10, 0.28]:
					var cs5: float = cos(a)
					var sn5: float = sin(a)
					_add_proj(px, py, (ld.x * cs5 - ld.y * sn5) * 195.0, (ld.x * sn5 + ld.y * cs5) * 195.0 - 20.0, 4.6, Color(1.0, 0.78, 0.28), "heavy", 0.0, 3, false, 2.8)
		elif sid == "velvet":
			if atk_mode == 1:
				for a in [-0.28, 0.0, 0.28]:
					var cs6: float = cos(a)
					var sn6: float = sin(a)
					_add_proj(px, py, (ld.x * cs6 - ld.y * sn6) * 152.0, (ld.x * sn6 + ld.y * cs6) * 152.0, 4.8, Color(0.95, 0.97, 1.0), "web", 140.0, 2, false, 2.8)
			else:
				e["vy"] = -235.0
				e["vx"] = d * 165.0
				_add_proj(e["x"], e["y"], 0.0, 65.0, 6.4, Color(0.96, 0.92, 1.0), "web", 180.0, 2, false, 2.6)
		elif sid == "icke":
			if atk_mode == 1:
				e["vy"] = -215.0
				e["vx"] = d * (255.0 if e["rage"] else 205.0)
				_add_proj(px, py, d * 240.0, 0.0, 5.4, Color(1.0, 0.45, 0.34), "heavy", 0.0, 3, false, 1.9)
			else:
				e["vy"] = -255.0
				for oy in [-8.0, 6.0]:
					_add_proj(px, py + oy, ld.x * 215.0, ld.y * 215.0, 4.2, Color(1.0, 0.56, 0.42), "bullet", 0.0, 2, false, 2.2)
		elif sid == "shelly":
			if atk_mode == 1:
				_sv_ring(e["x"], e["y"], Color(0.74, 1.0, 0.0), 50.0, 220.0, 3.5)
				for v in [[-1.0, 0.0], [1.0, 0.0], [-0.7, -0.7], [0.7, -0.7]]:
					_add_proj(e["x"], e["y"], v[0] * 165.0, v[1] * 165.0, 5.0, Color(0.74, 1.0, 0.0), "heavy", 0.0, 3, false, 2.4)
			else:
				for sm in [0.75, 1.0, 1.25]:
					_add_proj(px, py, d * 125.0 * sm, -145.0, 5.0, Color(0.74, 1.0, 0.0), "acid", 360.0, 2, false, 2.8)
		elif sid == "dune":
			if atk_mode == 1:
				e["vx"] = d * 235.0
				for oy in [-4.0, 5.0]:
					_add_proj(px, py + oy, d * 205.0, oy * 4.0, 4.2, sp["color"], "bullet", 0.0, 2, false, 2.3)
			else:
				e["vy"] = -235.0
				e["vx"] = d * 145.0
				for a in [-0.25, 0.0, 0.25]:
					var cs7: float = cos(a)
					var sn7: float = sin(a)
					_add_proj(px, py, (ld.x * cs7 - ld.y * sn7) * 175.0, (ld.x * sn7 + ld.y * cs7) * 175.0, 4.0, sp["color"], "bullet", 0.0, 2, false, 2.2)

func _hurt_enemy(e: Dictionary, dmg: int) -> void:
	if e["dead"]:
		return
	e["hp"] -= dmg
	e["flash"] = 0.22
	if e["sp"].get("trait", "") == "rage" and e["hp"] > 0:
		e["rage"] = true
	if e["hp"] > 0:
		e["hurt_t"] = 0.28
	hit_stop = maxf(hit_stop, 0.032)
	shake = maxf(shake, 3.5)
	if e["hp"] <= 0:
		e["dead"] = true
		e["state"] = "death"
		e["vy"] = -175.0
		combo += 1
		combo_t = 4.2
		kills += 1
		var gain: float = 100.0 * (1.0 + float(combo) * 0.1)
		score += gain
		_sv_particles(e["x"], e["y"], 18, e["sp"]["color"], 60.0, 220.0, 140.0, 0.6, 3.0)
		_sv_ring(e["x"], e["y"], e["sp"]["color"], 50.0, 240.0, 4.0)
		_sv_popup(e["x"], e["y"] - 30.0, "+%d" % int(gain), Color(1.0, 0.88, 0.28))
		AudioManager.play_sfx("stomp", 0.8)
		if combo >= 5:
			_sv_popup(e["x"], e["y"] - 50.0, "КОМБО x%d!" % combo, Color(1.0, 0.38, 0.56))
	else:
		_sv_particles(e["x"], e["y"], 6, Color(1.0, 0.28, 0.35), 40.0, 130.0, 160.0, 0.3, 2.0)
		AudioManager.play_sfx("hurt", 0.7)

func _hurt_hero(h: Dictionary, dmg: int, src_x: float) -> void:
	if h["hp"] <= 0 or h["invuln"] > 0.0:
		return
	h["hero_hurt_t"] = 0.36
	h["hp"] = maxi(0, h["hp"] - dmg)
	h["invuln"] = 0.72
	shake = maxf(shake, 5.4)
	if h["is_player"]:
		flash_a = maxf(flash_a, 0.08)
		flash_col = Color(0.90, 0.14, 0.21)
	h["vx"] = (1.0 if h["x"] >= src_x else -1.0) * 165.0
	h["vy"] = -175.0
	_sv_particles(h["x"], h["y"], 8, Color(1.0, 0.28, 0.35), 45.0, 160.0, 180.0, 0.34, 2.2)
	AudioManager.play_sfx("hurt", 1.0)
	if h["hp"] <= 0:
		h["state"] = "ko"
		var hc: Color = HERO_COLORS.get(h["skin"], Color(1.0, 0.20, 0.30))
		_sv_popup(h["x"], h["y"] - 30.0, "НОКАУТ!", hc)
		AudioManager.play_sfx("stomp", 0.7)
		_sv_ring(h["x"], h["y"], hc, 60.0, 260.0, 4.0)

func _hero_basic_attack(h: Dictionary) -> void:
	if h["atk_cd"] > 0.0 or h["hp"] <= 0:
		return
	var e: Dictionary = _nearest_enemy(h["x"], h["y"])
	if e.is_empty():
		return
	h["atk_cd"] = 0.45
	h["attack_t"] = 0.2
	var dx: float = e["x"] - h["x"]
	var dy: float = (e["y"] - 4.0) - h["y"]
	var ln: float = maxf(sqrt(dx * dx + dy * dy), 1.0)
	var px: float = h["x"] + h["facing"] * 14.0
	var py: float = h["y"] - 4.0
	_sv_muzzle(px, py, Color(1.0, 0.90, 0.55), 11.0)
	_sv_particles(px, py, 4, Color(1.0, 0.90, 0.55), 30.0, 95.0, 260.0, 0.24, 1.8)
	_add_proj(px, py, (dx / ln) * 320.0, (dy / ln) * 320.0, 3.5, Color(1.0, 0.90, 0.55), "bullet", 0.0, 2, true, 2.0)
	AudioManager.play_sfx("tick", 1.0)

func _hero_enemy_attack(h: Dictionary) -> void:
	if h["enemy_atk_cd"] > 0.0 or h["hp"] <= 0:
		return
	var e: Dictionary = _nearest_enemy(h["x"], h["y"])
	if e.is_empty():
		return
	h["enemy_atk_cd"] = 2.2
	h["attack_t"] = 0.3
	var sp: Dictionary = e["sp"]
	var sid: String = e["id"]
	var d: float = h["facing"]
	var px: float = h["x"] + d * 14.0
	var py: float = h["y"] - 4.0
	_sv_muzzle(px, py, sp["color"], 16.0)
	_sv_particles(px, py, 8, Color(1.0, 0.90, 0.55), 40.0, 130.0, 260.0, 0.3, 2.0)
	_sv_ring(px, py, sp["color"], 40.0, 220.0, 3.0)
	_sv_popup(h["x"], h["y"] - 34.0, "АТАКА: %s!" % sp["name"].to_upper(), sp["color"])
	AudioManager.play_sfx("sfx_1x_mass", 0.9)
	shake = maxf(shake, 4.0)
	var ldx: float = e["x"] - h["x"]
	var ldy: float = (e["y"] - 4.0) - h["y"]
	var ld_len: float = maxf(sqrt(ldx * ldx + ldy * ldy), 1.0)
	var ld_x: float = ldx / ld_len
	var ld_y: float = ldy / ld_len
	if sid == "baron":
		for vy0 in [-52.0, 0.0, 52.0]:
			var cc: Color = Color(1.0, 0.80, 0.28) if vy0 != 0.0 else Color(1.0, 0.30, 0.24)
			_add_proj(px, py, ld_x * 200.0, ld_y * 200.0 + vy0, 4.6, cc, "heavy", 0.0, 3, true, 2.4)
	elif sid == "orange":
		for a in [-0.30, -0.10, 0.10, 0.30]:
			var cs: float = cos(a)
			var sn: float = sin(a)
			_add_proj(px, py, (ld_x * cs - ld_y * sn) * 180.0, (ld_x * sn + ld_y * cs) * 180.0, 4.8, Color(1.0, 0.72, 0.36), "heavy", 0.0, 3, true, 2.4)
	elif sid == "milky":
		for a in [-0.22, 0.0, 0.22]:
			var cs2: float = cos(a)
			var sn2: float = sin(a)
			_add_proj(px, py, (ld_x * cs2 - ld_y * sn2) * 220.0, (ld_x * sn2 + ld_y * cs2) * 220.0, 3.6, Color(0.86, 0.96, 1.0), "bullet", 0.0, 2, true, 2.5)
	elif sid == "shelly":
		for v in [[-1.0, 0.0], [1.0, 0.0], [-0.7, -0.7], [0.7, -0.7]]:
			_add_proj(px, py, v[0] * 180.0, v[1] * 180.0, 5.0, Color(0.74, 1.0, 0.0), "heavy", 0.0, 3, true, 2.4)
	elif sid == "roza":
		for a in [-0.20, 0.0, 0.20]:
			var cs3: float = cos(a)
			var sn3: float = sin(a)
			_add_proj(px, py, (ld_x * cs3 - ld_y * sn3) * 200.0, (ld_x * sn3 + ld_y * cs3) * 200.0, 4.2, Color(0.58, 0.96, 1.0), "frost", 0.0, 2, true, 2.6)
	elif sid == "velvet":
		for a in [-0.28, 0.0, 0.28]:
			var cs4: float = cos(a)
			var sn4: float = sin(a)
			_add_proj(px, py, (ld_x * cs4 - ld_y * sn4) * 170.0, (ld_x * sn4 + ld_y * cs4) * 170.0, 4.8, Color(0.95, 0.97, 1.0), "web", 140.0, 2, true, 2.8)
	elif sid == "dune":
		for a in [-0.25, 0.0, 0.25]:
			var cs5: float = cos(a)
			var sn5: float = sin(a)
			_add_proj(px, py, (ld_x * cs5 - ld_y * sn5) * 200.0, (ld_x * sn5 + ld_y * cs5) * 200.0, 4.0, sp["color"], "bullet", 0.0, 2, true, 2.2)
	elif sid == "albino":
		_add_proj(px, py, ld_x * 280.0, ld_y * 280.0, 3.5, Color(1.0, 0.96, 0.85), "bullet", 0.0, 3, true, 2.4)
	else:
		for a in [-0.18, 0.0, 0.18]:
			var cs6: float = cos(a)
			var sn6: float = sin(a)
			_add_proj(px, py, (ld_x * cs6 - ld_y * sn6) * 240.0, (ld_x * sn6 + ld_y * cs6) * 240.0, 3.8, sp["color"], "bullet", 0.0, 2, true, 2.4)

func _update_projs(dt: float) -> void:
	for i in range(projs.size() - 1, -1, -1):
		var p: Dictionary = projs[i]
		p["life"] -= dt
		p["vy"] += p["grav"] * dt
		p["x"] += p["vx"] * dt
		p["y"] += p["vy"] * dt
		if p["life"] <= 0.0 or p["x"] < -20.0 or p["x"] > ARENA_W + 20.0 or p["y"] > FLOOR_Y + 20.0:
			if p["kind"] == "frost" and not p["ref"]:
				ice_patches.append({"x": clampf(p["x"], 36.0, ARENA_W - 36.0), "w": 68.0, "life": 5.5})
			projs.remove_at(i)
			continue
		if p["ref"]:
			var hit: bool = false
			for e in enemies:
				if not e["dead"] and _dist(p["x"], p["y"], e["x"], e["y"]) < 18.0:
					_hurt_enemy(e, p["dmg"])
					hit = true
					break
			if hit:
				projs.remove_at(i)
		else:
			var hit2: bool = false
			for h in heroes:
				if h["hp"] <= 0:
					continue
				if _dist(p["x"], p["y"], h["x"], h["y"]) < p["r"] + 11.0:
					_hurt_hero(h, p["dmg"], p["x"])
					hit2 = true
					break
			if hit2:
				projs.remove_at(i)

func _update_bot(h: Dictionary, dt: float) -> void:
	if h["hp"] <= 0:
		h["vx"] *= 0.8
		return
	var e: Dictionary = _nearest_enemy(h["x"], h["y"])
	if e.is_empty():
		h["vx"] *= 0.7
		return
	var dx: float = e["x"] - h["x"]
	var dist: float = absf(dx)
	h["facing"] = 1.0 if dx >= 0.0 else -1.0
	if dist > 140.0:
		h["vx"] = h["facing"] * 120.0
	elif dist < 80.0:
		h["vx"] = -h["facing"] * 80.0
	else:
		h["vx"] = h["facing"] * 40.0
	if h["on_ground"] and rng.randf() < dt * 0.8:
		h["vy"] = -380.0
	h["atk_cd"] -= dt
	h["enemy_atk_cd"] -= dt
	if h["enemy_atk_cd"] <= 0.0 and dist < 320.0 and rng.randf() < dt * 0.25:
		_hero_enemy_attack(h)
	elif h["atk_cd"] <= 0.0 and dist < 360.0 and rng.randf() < dt * 1.2:
		_hero_basic_attack(h)

func _end_game(vic: bool) -> void:
	if over:
		return
	over = true
	victory = vic
	over_t = 0.0
	banner_t = 3.0
	banner_txt = "ВЫЖИЛИ! SURVIVED!" if vic else "ПРОВАЛ — ПЕРЕБИТЫ"
	banner_col = Color(0.24, 1.0, 0.38) if vic else Color(1.0, 0.16, 0.28)
	shake = maxf(shake, 10.0)
	flash_a = 0.0
	AudioManager.play_sfx("powerup" if vic else "hurt", 1.2)

func _begin_game() -> void:
	get_tree().paused = false
	game_state = "playing"
	over = false
	victory = false
	over_t = 0.0
	hit_stop = 0.0
	shake = 0.0
	flash_a = 0.0
	banner_t = 0.0
	score = 0.0
	kills = 0
	combo = 0
	combo_t = 0.0
	phase_idx = 0
	prev_enemy_ids = []
	heroes.clear()
	enemies.clear()
	projs.clear()
	particles.clear()
	rings.clear()
	popups.clear()
	muzzles.clear()
	speech_bubbles.clear()
	ice_patches.clear()
	_keys_down.clear()
	_clear_pressed()
	_start_phase(0)
	AudioManager.play_bgm("survival", 0.0)
	AudioManager.play_sfx("powerup", 1.0)
	queue_redraw()

func _show_preparation() -> void:
	game_state = "menu"
	over = false
	victory = false
	over_t = 0.0
	hit_stop = 0.0
	flash_a = 0.0
	banner_t = 0.0
	heroes.clear()
	enemies.clear()
	projs.clear()
	particles.clear()
	rings.clear()
	popups.clear()
	muzzles.clear()
	speech_bubbles.clear()
	ice_patches.clear()
	_keys_down.clear()
	_clear_pressed()
	AudioManager.play_bgm("menu")
	queue_redraw()

func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	flash_a = maxf(0.0, flash_a - delta * 2.2)
	shake = maxf(0.0, shake - delta * 22.0)
	if hit_stop > 0.0:
		hit_stop -= delta
		return
	if banner_t > 0.0:
		banner_t -= delta
	if combo_t > 0.0:
		combo_t -= delta
		if combo_t <= 0.0:
			combo = 0
	for em in embers:
		em["x"] += em["vx"] * delta + sin(t * 2.1 + em["y"] * 0.05) * 8.0 * delta
		em["y"] += em["vy"] * delta
		if em["y"] < -4.0:
			em["y"] = FLOOR_Y + 4.0
			em["x"] = rng.randf_range(0.0, ARENA_W)
	for i in range(particles.size() - 1, -1, -1):
		var pt: Dictionary = particles[i]
		pt["life"] -= delta
		pt["vy"] += pt["g"] * delta
		pt["x"] += pt["vx"] * delta
		pt["y"] += pt["vy"] * delta
		if pt["life"] <= 0.0:
			particles.remove_at(i)
	for i in range(rings.size() - 1, -1, -1):
		rings[i]["r"] += rings[i]["spd"] * delta
		if rings[i]["r"] >= rings[i]["max_r"]:
			rings.remove_at(i)
	for i in range(muzzles.size() - 1, -1, -1):
		muzzles[i]["life"] -= delta
		if muzzles[i]["life"] <= 0.0:
			muzzles.remove_at(i)
	for i in range(popups.size() - 1, -1, -1):
		popups[i]["life"] -= delta
		popups[i]["y"] -= 12.0 * delta
		if popups[i]["life"] <= 0.0:
			popups.remove_at(i)
	for i in range(ice_patches.size() - 1, -1, -1):
		ice_patches[i]["life"] -= delta
		if ice_patches[i]["life"] <= 0.0:
			ice_patches.remove_at(i)
	if game_state != "playing":
		_clear_pressed()
		return
	if over:
		over_t += delta
		_clear_pressed()
		return
	phase_timer -= delta
	if phase_timer <= 0.0:
		if phase_idx >= PHASES.size() - 1:
			_end_game(true)
			return
		_start_phase(phase_idx + 1)
		return
	for h in heroes:
		h["hp_disp"] += (float(h["hp"]) - h["hp_disp"]) * minf(1.0, delta * 9.0)
		h["hero_hurt_t"] = maxf(0.0, h["hero_hurt_t"] - delta)
		h["invuln"] = maxf(0.0, h["invuln"] - delta)
		h["attack_t"] = maxf(0.0, h["attack_t"] - delta)
		h["frost_t"] = maxf(0.0, h["frost_t"] - delta)
		if h["web_t"] > 0.0:
			h["web_t"] = maxf(0.0, h["web_t"] - delta)
		if h["hp"] <= 0:
			h["vx"] *= 0.85
			h["vy"] += GRAVITY * delta
			h["y"] += h["vy"] * delta
			if h["y"] >= FLOOR_Y - 16.0:
				h["y"] = FLOOR_Y - 16.0
				h["vy"] = 0.0
			continue
		if h["is_player"]:
			var move_in: float = (1.0 if _key_down(KEY_D) or _key_down(KEY_RIGHT) else 0.0) - (1.0 if _key_down(KEY_A) or _key_down(KEY_LEFT) else 0.0)
			var sp_mult: float = 0.68 if h["frost_t"] > 0.0 else (0.60 if h["web_t"] > 0.0 else 1.0)
			h["vx"] = move_in * 150.0 * sp_mult
			if h["on_ground"]:
				h["vy"] += GRAVITY * delta
				h["y"] += h["vy"] * delta
				if (_key_pressed(KEY_SPACE) or _key_pressed(KEY_W) or _key_pressed(KEY_UP)) and h["jumps_left"] > 0:
					h["vy"] = -380.0
					h["on_ground"] = false
					h["jumps_left"] -= 1
					AudioManager.play_sfx("jump", 0.9)
				if h["y"] >= FLOOR_Y - 16.0:
					h["y"] = FLOOR_Y - 16.0
					h["vy"] = 0.0
					h["on_ground"] = true
			else:
				h["vy"] += GRAVITY * delta
				h["y"] += h["vy"] * delta
				if h["y"] >= FLOOR_Y - 16.0:
					h["y"] = FLOOR_Y - 16.0
					h["vy"] = 0.0
					h["on_ground"] = true
					h["jumps_left"] = 2
			if move_in != 0.0:
				h["facing"] = move_in
			if _key_down(KEY_F) or _key_down(KEY_J):
				_hero_basic_attack(h)
			if _key_down(KEY_E) or _key_down(KEY_K):
				_hero_enemy_attack(h)
		else:
			_update_bot(h, delta)
			h["vy"] += GRAVITY * delta
			h["y"] += h["vy"] * delta
			if h["y"] >= FLOOR_Y - 16.0:
				h["y"] = FLOOR_Y - 16.0
				h["vy"] = 0.0
				h["on_ground"] = true
				h["jumps_left"] = 2
			else:
				h["on_ground"] = false
		h["x"] = clampf(h["x"] + h["vx"] * delta, 24.0, ARENA_W - 24.0)
		if h["hp"] <= 0:
			h["state"] = "ko"
		elif h["hero_hurt_t"] > 0.0:
			h["state"] = "hurt"
		elif not h["on_ground"]:
			h["state"] = "jump"
		else:
			h["state"] = "idle_1" if (int(t * 4.0) % 2 == 1) else "idle_0"
	for e in enemies:
		if e["dead"]:
			e["dead_t"] = (e.get("dead_t", 0.0)) + delta
			e["vy"] += GRAVITY * delta
			e["y"] += e["vy"] * delta
			if e["y"] >= FLOOR_Y - 14.0:
				e["y"] = FLOOR_Y - 14.0
				e["vy"] = 0.0
			continue
		e["alive_t"] += delta
		e["hurt_t"] = maxf(0.0, e["hurt_t"] - delta)
		e["flash"] = maxf(0.0, e["flash"] - delta)
		e["say_cd"] = maxf(0.0, e["say_cd"] - delta)
		e["st_t"] = maxf(0.0, e["st_t"] - delta)
		e["atk_cd"] = maxf(0.0, e["atk_cd"] - delta)
		e["tongue_t"] = maxf(0.0, e["tongue_t"] - delta)
		e["burst_t"] = maxf(0.0, e["burst_t"] - delta)
		if e["burst"] > 0 and e["burst_t"] <= 0.0:
			e["burst"] -= 1
			e["burst_t"] = 0.12
			var tgt: Dictionary = _nearest_hero(e["x"], e["y"])
			if not tgt.is_empty():
				var dx2: float = tgt["x"] - e["x"]
				var dy2: float = (tgt["y"] - 4.0) - e["y"]
				var ln2: float = maxf(sqrt(dx2 * dx2 + dy2 * dy2), 1.0)
				_add_proj(e["x"] + e["dir"] * 14.0, e["y"] - 4.0, (dx2 / ln2) * 200.0, (dy2 / ln2) * 200.0, 3.5, e["sp"]["color"], "bullet", 0.0, 2, false, 2.0)
		var tgt2: Dictionary = _nearest_hero(e["x"], e["y"])
		if tgt2.is_empty():
			e["vx"] *= 0.8
			continue
		var dx3: float = tgt2["x"] - e["x"]
		e["dir"] = 1.0 if dx3 >= 0.0 else -1.0
		var dist2: float = absf(dx3)
		var atk_range: float = float(e["sp"].get("atk_range", 175.0))
		var chase_spd: float = float(e["sp"].get("chase", 60.0))
		var spd: float = chase_spd * e["spd_mult"] * (1.3 if e["rage"] else 1.0)
		if dist2 > atk_range:
			e["vx"] = e["dir"] * spd
		else:
			e["vx"] *= 0.6
			if e["atk_cd"] <= 0.0 and e["st_t"] <= 0.0:
				_enemy_attack(e)
		if e["sp"].get("trait", "") == "regen" and e["hp"] < e["max_hp"] and rng.randf() < delta * 0.3:
			e["hp"] = mini(e["max_hp"], e["hp"] + 1)
		if e["sp"].get("trait", "") == "rage" and e["hp"] < e["max_hp"] * 0.4 and not e["rage"]:
			e["rage"] = true
		e["vy"] += GRAVITY * delta
		e["y"] += e["vy"] * delta
		if e["y"] >= FLOOR_Y - 14.0:
			e["y"] = FLOOR_Y - 14.0
			e["vy"] = 0.0
			e["grounded"] = true
		else:
			e["grounded"] = false
		e["x"] = clampf(e["x"] + e["vx"] * delta, 30.0, ARENA_W - 30.0)
	for i in range(enemies.size() - 1, -1, -1):
		if enemies[i]["dead"] and enemies[i].get("dead_t", 0.0) > 1.5:
			enemies.remove_at(i)
	_update_projs(delta)
	var live_count: int = 0
	for e in enemies:
		if not e["dead"]:
			live_count += 1
	if live_count == 0 and not over:
		if phase_idx >= PHASES.size() - 1:
			_end_game(true)
		else:
			_start_phase(phase_idx + 1)
		return
	var all_dead: bool = true
	for h in heroes:
		if h["hp"] > 0:
			all_dead = false
			break
	if all_dead and not over:
		_end_game(false)
		return
	var focus_x: float = heroes[0]["x"]
	if heroes.size() > 1:
		focus_x = (heroes[0]["x"] + heroes[1]["x"]) / 2.0
	cam_x += (clampf(focus_x, W / 2.0, ARENA_W - W / 2.0) - cam_x) * minf(1.0, delta * 5.0)
	_clear_pressed()

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		var kc: int = key_event.keycode
		if kc != KEY_UNKNOWN:
			if key_event.pressed and not key_event.echo:
				_keys_down[kc] = true
				_keys_pressed_this_frame[kc] = true
			elif not key_event.pressed:
				_keys_down[kc] = false
		if key_event.pressed and not key_event.echo:
			if kc == KEY_ESCAPE:
				AudioManager.play_sfx("click", 0.9)
				AudioManager.play_bgm("menu")
				get_tree().paused = false
				get_tree().change_scene_to_file("res://UI/main_menu.tscn")
				return
			if game_state == "menu" and (kc == KEY_SPACE or kc == KEY_ENTER):
				_begin_game()
				return
			if over and (kc == KEY_SPACE or kc == KEY_ENTER):
				_show_preparation()
				return
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if game_state == "menu" and mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			_begin_game()
			return

func _draw_sprite_bottom(tex: Texture2D, bottom_center: Vector2, flip: bool, mod: Color) -> void:
	if tex == null:
		return
	var zs: float = _view_scale
	var center: Vector2 = bottom_center - Vector2(0.0, float(tex.get_height()) * 0.5)
	var xform_pos: Vector2 = _view_off + center * zs
	var xscale := Vector2(-zs, zs) if flip else Vector2(zs, zs)
	draw_set_transform(xform_pos, 0.0, xscale)
	draw_texture_rect(tex, Rect2(-float(tex.get_width()) * 0.5, -float(tex.get_height()) * 0.5, float(tex.get_width()), float(tex.get_height())), false, mod)
	draw_set_transform(_view_off, 0.0, Vector2(zs, zs))

func _draw_menu() -> void:
	draw_rect(Rect2(0.0, 0.0, W, H), Color(0.039, 0.024, 0.048))
	draw_rect(Rect2(0.0, FLOOR_Y, W, H - FLOOR_Y), Color(0.102, 0.063, 0.094))
	draw_rect(Rect2(0.0, FLOOR_Y, W, 4), Color(0.165, 0.094, 0.125))
	for em in embers:
		var ea: float = em["a"] * minf(1.0, (em["y"] + 4.0) / FLOOR_Y)
		var ex: float = fmod(float(em["x"]), W)
		draw_rect(Rect2(ex - em["s"] / 2.0, em["y"], em["s"], em["s"]), Color(em["col"].r, em["col"].g, em["col"].b, ea), true)
	var pulse: float = 0.5 + 0.5 * sin(t * 2.6)
	if _font != null:
		draw_string(_font, Vector2(0.0, 50.0), "ВЫЖИВАНИЕ", HORIZONTAL_ALIGNMENT_CENTER, int(W), 44, Color(1.0, 0.40, 0.58))
		draw_string(_font, Vector2(0.0, 84.0), "2v3 → 2v2 → 2v1 • 1:37 на фазу • 20 HP на героя", HORIZONTAL_ALIGNMENT_CENTER, int(W), 12, Color(0.74, 0.78, 0.88))
	var chips: Array = ["2v3", "2v2", "2v1"]
	for i in range(chips.size()):
		var cx: float = W / 2.0 - 78.0 + float(i) * 78.0
		draw_rect(Rect2(cx - 30.0, 104.0, 60.0, 18.0), Color(0.0, 0.0, 0.0, 0.55), true)
		draw_rect(Rect2(cx - 30.0, 104.0, 60.0, 18.0), Color(1.0, 0.38, 0.56), false, 2.0)
		if _font != null:
			draw_string(_font, Vector2(cx - 30.0, 117.0), chips[i], HORIZONTAL_ALIGNMENT_CENTER, 60, 11, Color(1.0, 0.88, 0.28))
	var hxs: Array = [W / 2.0 - 165.0, W / 2.0 - 55.0, W / 2.0 + 55.0, W / 2.0 + 165.0]
	for i in range(HEROES.size()):
		var skin: String = HEROES[i]
		var him: Texture2D = _hero_img(skin, "idle_0")
		var ix: float = hxs[i]
		if him != null:
			var sc: float = 46.0 / float(him.get_height())
			var iw: float = float(him.get_width()) * sc
			var ih: float = float(him.get_height()) * sc
			draw_texture_rect(him, Rect2(ix - iw / 2.0, 168.0 - ih, iw, ih), false, Color.WHITE)
		if _font != null:
			draw_string(_font, Vector2(ix - 50.0, 180.0), str(HERO_NAMES.get(skin, skin)), HORIZONTAL_ALIGNMENT_CENTER, 100, 9, Color(0.74, 0.78, 0.88))
	if _font != null:
		var ctrl_l: Array = ["A/D или ←/→ — движение", "Пробел / W / ↑ — прыжок (2×)", "F / J — выстрел"]
		var ctrl_r: Array = ["E / K — атака врага", "Esc — главное меню", "Space / Enter — подготовка"]
		for i in range(3):
			draw_string(_font, Vector2(48.0, 214.0 + float(i) * 18.0), ctrl_l[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.82, 0.86, 0.95))
			draw_string(_font, Vector2(330.0, 214.0 + float(i) * 18.0), ctrl_r[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.82, 0.86, 0.95))
	draw_rect(Rect2(W / 2.0 - 130.0, 288.0, 260.0, 26.0), Color(0.0, 0.0, 0.0, 0.55), true)
	draw_rect(Rect2(W / 2.0 - 130.0, 288.0, 260.0, 26.0), Color(1.0, 0.88, 0.28), false, 2.0)
	if _font != null:
		draw_string(_font, Vector2(W / 2.0 - 130.0, 304.0), "НАЧАТЬ — ПРОБЕЛ / ЛКМ", HORIZONTAL_ALIGNMENT_CENTER, 260, 15, Color(1.0, 0.88, 0.28, 0.55 + 0.45 * pulse))

func _draw() -> void:
	var vp: Vector2 = _update_view_metrics()
	var zs: float = _view_scale
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.039, 0.024, 0.048))
	draw_set_transform(_view_off, 0.0, Vector2(zs, zs))
	if game_state == "menu":
		_draw_menu()
		return
	var shx: float = (rng.randf_range(-1.0, 1.0) * shake) if shake > 0.0 else 0.0
	var shy: float = (rng.randf_range(-1.0, 1.0) * shake) if shake > 0.0 else 0.0
	draw_rect(Rect2(-20, -20, W + 40, H + 40), Color(0.039, 0.024, 0.048))
	draw_rect(Rect2(0.0, FLOOR_Y, W, H - FLOOR_Y), Color(0.102, 0.063, 0.094))
	draw_rect(Rect2(0.0, FLOOR_Y, W, 4), Color(0.165, 0.094, 0.125))
	var cam_off := Vector2(W * 0.5 - cam_x + shx, shy)
	for em in embers:
		var a: float = em["a"] * minf(1.0, (em["y"] + 4.0) / FLOOR_Y)
		draw_rect(Rect2(em["x"] + cam_off.x - em["s"] / 2.0, em["y"] + cam_off.y, em["s"], em["s"]), Color(em["col"].r, em["col"].g, em["col"].b, a), true)
	for ip in ice_patches:
		draw_rect(Rect2(ip["x"] + cam_off.x - ip["w"] / 2.0, FLOOR_Y - 2.0 + cam_off.y, ip["w"], 4), Color(0.47, 0.86, 1.0, 0.15), true)
	for e in enemies:
		var st: String = "idle"
		if e["dead"]:
			st = "death"
		elif e["hurt_t"] > 0.0:
			st = "hurt_0"
		elif e["state"] == "attack":
			st = "attack"
		elif not e["grounded"]:
			st = "jump_0"
		else:
			st = "idle_1" if (int(t * 6.0 + e["x"]) % 2 == 1) else "idle"
		var im: Texture2D = enemy_tex.get("%s_%s" % [e["id"], st], null)
		if im == null:
			im = enemy_tex.get(e["id"], null)
		if im != null:
			var bottom := Vector2(float(e["x"]) + cam_off.x, float(e["y"]) + cam_off.y + 14.0)
			_draw_sprite_bottom(im, bottom, float(e["dir"]) < 0.0, Color.WHITE)
			var rect := Rect2(bottom.x - float(im.get_width()) * 0.5, bottom.y - float(im.get_height()), float(im.get_width()), float(im.get_height()))
			if e["flash"] > 0.0:
				draw_rect(rect, Color(1.0, 1.0, 1.0, e["flash"] * 2.0), false, 1.0)
		if not e["dead"] and e["hp"] < e["max_hp"]:
			var bw: float = 30.0
			draw_rect(Rect2(e["x"] + cam_off.x - bw / 2.0, e["y"] + cam_off.y - 38.0, bw, 4), Color(0.0, 0.0, 0.0, 0.6), true)
			draw_rect(Rect2(e["x"] + cam_off.x - bw / 2.0, e["y"] + cam_off.y - 38.0, bw * (float(e["hp"]) / float(e["max_hp"])), 4), e["sp"]["color"], true)
	for h in heroes:
		var hk: String = "idle_0"
		if h["state"] == "ko":
			hk = "ko"
		elif h["state"] == "hurt":
			hk = "hurt"
		elif h["state"] == "jump":
			hk = "jump_0"
		elif h["state"] == "idle_1":
			hk = "idle_1"
		var him: Texture2D = _hero_img(h["skin"], hk)
		if him != null:
			var bottom := Vector2(float(h["x"]) + cam_off.x, float(h["y"]) + cam_off.y + 16.0)
			_draw_sprite_bottom(him, bottom, float(h["facing"]) < 0.0, Color.WHITE)
			var hrect := Rect2(bottom.x - float(him.get_width()) * 0.5, bottom.y - float(him.get_height()), float(him.get_width()), float(him.get_height()))
			if h["hero_hurt_t"] > 0.0 and int(t * 24.0) % 2 == 0:
				draw_rect(hrect, Color(1.0, 1.0, 1.0, 0.3), false, 1.0)
		var hcol: Color = HERO_COLORS.get(h["skin"], Color(0.45, 0.85, 1.0))
		var hbw: float = 50.0
		draw_rect(Rect2(h["x"] + cam_off.x - hbw / 2.0, h["y"] + cam_off.y - 46.0, hbw, 6), Color(0.0, 0.0, 0.0, 0.7), true)
		draw_rect(Rect2(h["x"] + cam_off.x - hbw / 2.0, h["y"] + cam_off.y - 46.0, hbw * (float(h["hp"]) / float(MAX_HP)), 6), hcol, true)
		draw_rect(Rect2(h["x"] + cam_off.x - hbw / 2.0, h["y"] + cam_off.y - 46.0, hbw, 6), Color(1.0, 1.0, 1.0, 0.7), false)
		if _font != null:
			draw_string(_font, Vector2(h["x"] + cam_off.x - 50.0, h["y"] + cam_off.y - 50.0), "%s %d/20" % [HERO_NAMES.get(h["skin"], "HERO"), h["hp"]], HORIZONTAL_ALIGNMENT_CENTER, 100, 7, hcol)
			if h["is_player"] and h["hp"] > 0:
				draw_string(_font, Vector2(h["x"] + cam_off.x - 30.0, h["y"] + cam_off.y - 58.0), "ТЫ", HORIZONTAL_ALIGNMENT_CENTER, 60, 8, Color(1.0, 0.88, 0.28))
	for p in projs:
		draw_circle(Vector2(p["x"] + cam_off.x, p["y"] + cam_off.y), p["r"], p["col"])
		draw_circle(Vector2(p["x"] + cam_off.x, p["y"] + cam_off.y), p["r"] * 0.4, Color(1.0, 1.0, 1.0, 0.5))
	for r in rings:
		draw_arc(Vector2(r["x"] + cam_off.x, r["y"] + cam_off.y), r["r"], 0.0, TAU, 64, r["col"], r["lw"])
	for m in muzzles:
		var ma: float = m["life"] / m["max"]
		draw_circle(Vector2(m["x"] + cam_off.x, m["y"] + cam_off.y), m["r"] * (1.0 + (1.0 - ma) * 0.8), Color(m["col"].r, m["col"].g, m["col"].b, ma))
	for pt in particles:
		var pa: float = minf(1.0, pt["life"] / pt["max"])
		draw_rect(Rect2(pt["x"] + cam_off.x - pt["s"] / 2.0, pt["y"] + cam_off.y - pt["s"] / 2.0, pt["s"], pt["s"]), Color(pt["col"].r, pt["col"].g, pt["col"].b, pa), true)
	for pp in popups:
		var pa2: float = minf(1.0, pp["life"] / pp["max"])
		if _font != null:
			draw_string(_font, Vector2(pp["x"] + cam_off.x - 80.0, pp["y"] + cam_off.y), pp["txt"], HORIZONTAL_ALIGNMENT_CENTER, 160, 10, Color(pp["col"].r, pp["col"].g, pp["col"].b, pa2))
	# HUD
	var tm: float = maxf(0.0, phase_timer)
	var mm: int = int(tm / 60.0)
	var ss: int = int(tm - mm * 60.0)
	var timer_str: String = "%d:%02d" % [mm, ss]
	draw_rect(Rect2(W / 2.0 - 90.0, 12.0, 180.0, 34.0), Color(0.0, 0.0, 0.0, 0.6), true)
	var tcol: Color = Color(1.0, 0.16, 0.28) if phase_timer < 15.0 else Color(1.0, 0.38, 0.56)
	draw_rect(Rect2(W / 2.0 - 90.0, 12.0, 180.0, 34.0), tcol, false, 2.0)
	if _font != null:
		draw_string(_font, Vector2(W / 2.0 - 90.0, 36.0), "%s  %s" % [phase, timer_str], HORIZONTAL_ALIGNMENT_CENTER, 180, 22, tcol)
	for i in range(PHASES.size()):
		var ix: float = W / 2.0 - 36.0 + float(i) * 36.0
		var ic: Color = Color(1.0, 0.38, 0.56) if i == phase_idx else (Color(0.24, 1.0, 0.38) if i < phase_idx else Color(1.0, 1.0, 1.0, 0.2))
		draw_rect(Rect2(ix, 52.0, 24.0, 4.0), ic, true)
	if _font != null:
		draw_string(_font, Vector2(16.0, 28.0), "ОЧКИ: %d" % int(score), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.88, 0.28))
		if combo >= 2:
			draw_string(_font, Vector2(16.0, 44.0), "КОМБО x%d" % combo, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.38, 0.56))
		draw_string(_font, Vector2(16.0, H - 16.0), "A/D: движение • Space: прыжок • F: выстрел • E: атака врага • Esc: выход", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.74, 0.78, 0.88))
	if banner_t > 0.0:
		var ba: float = minf(1.0, banner_t / 0.5)
		draw_rect(Rect2(0.0, H / 2.0 - 40.0, W, 80.0), Color(0.0, 0.0, 0.0, 0.5 * ba), true)
		if _font != null:
			draw_string(_font, Vector2(0.0, H / 2.0 + 10.0), banner_txt, HORIZONTAL_ALIGNMENT_CENTER, int(W), 32, Color(banner_col.r, banner_col.g, banner_col.b, ba))
	if flash_a > 0.0:
		# Keep hit feedback local: a full-screen Color with alpha=1 used to
		# leave a solid red frame when the tree was paused or a phase repeated.
		draw_rect(Rect2(2.0, 2.0, W - 4.0, H - 4.0), Color(flash_col.r, flash_col.g, flash_col.b, clampf(flash_a, 0.0, 1.0)), false, 3.0)
	if over:
		draw_rect(Rect2(0.0, 0.0, W, H), Color(0.0, 0.0, 0.0, 0.75), true)
		var vc: Color = Color(0.24, 1.0, 0.38) if victory else Color(1.0, 0.16, 0.28)
		if _font != null:
			draw_string(_font, Vector2(0.0, H / 2.0 - 10.0), "ВЫЖИВАНИЕ ЗАВЕРШЕНО" if victory else "ТЫ ПРОИГРАЛ", HORIZONTAL_ALIGNMENT_CENTER, int(W), 36, vc)
			draw_string(_font, Vector2(0.0, H / 2.0 + 20.0), "ОЧКИ: %d  •  УБИЙСТВА: %d" % [int(score), kills], HORIZONTAL_ALIGNMENT_CENTER, int(W), 18, Color(1.0, 0.88, 0.28))
			draw_string(_font, Vector2(0.0, H / 2.0 + 50.0), "Space / Enter — подготовка  •  Esc — главное меню", HORIZONTAL_ALIGNMENT_CENTER, int(W), 12, Color(0.74, 0.78, 0.88))
