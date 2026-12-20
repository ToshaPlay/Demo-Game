extends Node

signal hud_updated
signal boss_updated(active: bool, hp: int, max_hp: int, boss_name: String)
signal level_completed(stars: int, oranges: int, total_oranges: int, time_sec: float, level_score: int, is_last: bool)
signal life_lost_notice(lives_left: int, cause: String)
signal pause_changed(is_paused: bool)
signal boss_defeated
signal hero_skin_changed(skin: String)

const HERO_SKINS := ["default", "mono_red", "orange"]
const HERO_SKIN_LABELS := {
	"default": "Классика",
	"mono_red": "Монохром",
	"orange": "Апельсин",
}
const HERO_SKIN_SHADER := preload("res://Player/hero_skin.gdshader")

const SAVE_PATH := "user://orange_quest_save.cfg"

const LEVELS := [
	{
		"index": 1,
		"name": "Руины Джунглей",
		"subtitle": "Первая трещина",
		"story": "Следы взломанной Печати Гансо ведут\nчерез заросшие руины Цитруса...",
		"intro_foe": "knight_red_idle",
		"intro_tint": Color(0.14, 0.34, 0.22, 1.0),
		"bgm": "level1",
		"max_oranges": 32,
		"path": "res://Levels/level_1.tscn",
	},
	{
		"index": 2,
		"name": "Забытая Канализация",
		"subtitle": "Коллектор сигнала",
		"story": "Под землёй гудит маяк Разлома.\nНайди ключ и прорвись сквозь стражу!",
		"intro_foe": "knight_axe_idle",
		"intro_tint": Color(0.10, 0.20, 0.32, 1.0),
		"bgm": "level2",
		"max_oranges": 36,
		"path": "res://Levels/level_2.tscn",
	},
	{
		"index": 3,
		"name": "Библиотека Теней",
		"subtitle": "Архив Протокола",
		"story": "В древних свитках хранится истина:\nКапитан выпустил виды Гансо не один...",
		"intro_foe": "bat_0",
		"intro_tint": Color(0.24, 0.14, 0.30, 1.0),
		"bgm": "level3",
		"max_oranges": 28,
		"path": "res://Levels/level_3.tscn",
	},
	{
		"index": 4,
		"name": "Цитадель Рыцарей",
		"subtitle": "Сломленный страж",
		"story": "Капитан ждёт на вершине, чтобы скрыть\nсвою ошибку. Верни Великий Апельсин!",
		"intro_foe": "boss_idle",
		"intro_tint": Color(0.32, 0.10, 0.14, 1.0),
		"bgm": "level4",
		"max_oranges": 24,
		"path": "res://Levels/level_4.tscn",
	},
	{
		"index": 5,
		"name": "Аванпост Гансо",
		"subtitle": "Вторжение",
		"story": "За стенами Цитадели — лагерь Разлома.\nExperiment, Albino, Orange, Milky и Leapy!",
		"intro_foe": "gunsaw_experiment",
		"intro_tint": Color(0.36, 0.24, 0.12, 1.0),
		"bgm": "level1",
		"max_oranges": 30,
		"path": "res://Levels/level_5.tscn",
	},
	{
		"index": 6,
		"name": "Морозный Сектор",
		"subtitle": "Охота в буре",
		"story": "Крио-пули Roza, невидимка Voyager и\nхваталка Crystal стерегут второй ключ!",
		"intro_foe": "gunsaw_roza",
		"intro_tint": Color(0.10, 0.26, 0.36, 1.0),
		"bgm": "level2",
		"max_oranges": 30,
		"path": "res://Levels/level_6.tscn",
	},
	{
		"index": 7,
		"name": "Цитадель Барона",
		"subtitle": "Логово элиты",
		"story": "Baron, Velvet, Icke, Shelly и Dune!\nПозади них — дверь в Последний Рубеж.",
		"intro_foe": "gunsaw_baron",
		"intro_tint": Color(0.34, 0.08, 0.12, 1.0),
		"bgm": "level4",
		"max_oranges": 30,
		"path": "res://Levels/level_7.tscn",
	},
]

const TOTAL_GAME_ORANGES := 210
const MAX_HEALTH := 3
const START_LIVES := 3
const MAX_LIVES := 9

var current_level: int = 1
var score: int = 0
var total_score: int = 0
var health: int = MAX_HEALTH
var lives: int = START_LIVES
var level_oranges: int = 0
var level_total_oranges: int = 0
var run_oranges: int = 0
var keys_held: int = 0
var level_time: float = 0.0
var is_playing: bool = false
var is_paused: bool = false
var is_intro: bool = false
var level_finished: bool = false
var is_dying: bool = false
var is_game_over: bool = false
var boss_active: bool = false
var exe_arena_active: bool = false
var exe_defeat_grab_pending: bool = false
var respawn_pos: Vector2 = Vector2.ZERO
var level_spawn_pos: Vector2 = Vector2.ZERO
var combo_count: int = 0
var last_death_cause: String = "enemy"
var current_ending: String = "normal"
var return_to_dev: bool = false
var secret_exe_defeated: bool = false
var exe_hardmode_defeated: bool = false
var exe_hardmode: bool = false
var exe_god_death: bool = false
var hero_skin: String = "default"
var debug_lives_override: int = 0 # 0 = off (default 3), 1..99 = forced starting lives
var debug_bee_godmode: bool = false # Dev Room toggle: invincibility in Hive bonus level

# Power-up states
var has_shield: bool = false
var speed_timer: float = 0.0
var magnet_timer: float = 0.0
var feather_timer: float = 0.0

var unlocked_level: int = 1
var best_stars: Dictionary = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0}
var best_scores: Dictionary = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0}
var best_oranges: Dictionary = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0}
var unlocked_endings: Dictionary = {"normal": false, "good": false, "true": false}
var resume_at_checkpoint: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_progress()


func _process(delta: float) -> void:
	if is_playing and not is_paused and not is_intro and not level_finished and not is_game_over and not is_dying:
		level_time += delta
		var changed := false
		if speed_timer > 0.0:
			speed_timer = maxf(0.0, speed_timer - delta)
			changed = true
		if magnet_timer > 0.0:
			magnet_timer = maxf(0.0, magnet_timer - delta)
			changed = true
		if feather_timer > 0.0:
			feather_timer = maxf(0.0, feather_timer - delta)
			changed = true
		if changed:
			hud_updated.emit()


func reset_powerups() -> void:
	has_shield = false
	speed_timer = 0.0
	magnet_timer = 0.0
	feather_timer = 0.0


func get_hero_skin_id() -> int:
	var idx := HERO_SKINS.find(hero_skin)
	return maxi(0, idx)


func get_hero_skin_label() -> String:
	return str(HERO_SKIN_LABELS.get(hero_skin, "Классика"))


func set_hero_skin(skin: String) -> void:
	if not HERO_SKINS.has(skin):
		skin = "default"
	hero_skin = skin
	save_progress()
	hero_skin_changed.emit(hero_skin)


func cycle_hero_skin() -> void:
	var idx := (HERO_SKINS.find(hero_skin) + 1) % HERO_SKINS.size()
	set_hero_skin(HERO_SKINS[idx])


func create_hero_skin_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = HERO_SKIN_SHADER
	mat.set_shader_parameter("skin_id", get_hero_skin_id())
	return mat


func _starting_lives() -> int:
	return debug_lives_override if debug_lives_override > 0 else START_LIVES


func set_debug_lives(val: int) -> void:
	debug_lives_override = 0 if val <= 0 else clampi(val, 1, 99)
	if debug_lives_override > 0:
		lives = debug_lives_override


func set_debug_bee_godmode(enabled: bool) -> void:
	debug_bee_godmode = enabled
	else:
		lives = START_LIVES
	hud_updated.emit()


func start_level(level_idx: int, reset_total: bool = false, keep_checkpoint: bool = false) -> void:
	current_level = clampi(level_idx, 1, LEVELS.size())
	if reset_total:
		total_score = 0
		run_oranges = 0
		lives = _starting_lives()
	if not keep_checkpoint:
		resume_at_checkpoint = false
	if debug_lives_override > 0 and not keep_checkpoint:
		lives = debug_lives_override
	elif lives <= 0:
		lives = _starting_lives()
	health = MAX_HEALTH
	score = 0
	level_oranges = 0
	keys_held = 0
	level_time = 0.0
	combo_count = 0
	boss_active = false
	exe_arena_active = false
	reset_powerups()
	level_finished = false
	is_dying = false
	is_game_over = false
	is_paused = false
	is_intro = not keep_checkpoint
	is_playing = true
	get_tree().paused = false
	boss_updated.emit(false, 0, 1, "")
	var path: String = LEVELS[current_level - 1]["path"]
	get_tree().change_scene_to_file(path)


func continue_game() -> void:
	lives = _starting_lives()
	health = MAX_HEALTH
	reset_powerups()
	boss_active = false
	is_dying = false
	is_game_over = false
	is_paused = false
	is_intro = false
	is_playing = true
	resume_at_checkpoint = true
	get_tree().paused = false
	var path: String = LEVELS[current_level - 1]["path"]
	get_tree().change_scene_to_file(path)


func restart_level() -> void:
	lives = debug_lives_override if debug_lives_override > 0 else maxi(lives, START_LIVES)
	start_level(current_level, false, false)


func next_level() -> void:
	if current_level < LEVELS.size():
		start_level(current_level + 1, false, false)
	else:
		is_playing = false
		get_tree().paused = false
		AudioManager.stop_bgm()
		get_tree().change_scene_to_file("res://WELL DONE.tscn")


func go_to_intro() -> void:
	is_playing = false
	is_paused = false
	is_intro = false
	boss_active = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://UI/opening_intro.tscn")


func go_to_menu() -> void:
	is_playing = false
	is_paused = false
	is_intro = false
	level_finished = false
	is_dying = false
	is_game_over = false
	boss_active = false
	exe_arena_active = false
	get_tree().paused = false
	AudioManager.play_bgm("menu")
	get_tree().change_scene_to_file("res://UI/main_menu.tscn")


func go_to_level_select() -> void:
	is_playing = false
	is_paused = false
	is_intro = false
	boss_active = false
	get_tree().paused = false
	AudioManager.play_bgm("menu")
	get_tree().change_scene_to_file("res://UI/level_select.tscn")


func go_to_boss_defeat_cutscene() -> void:
	is_playing = false
	is_paused = false
	is_dying = false
	is_intro = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://UI/boss_defeat_cutscene.tscn")


func go_to_continue_screen() -> void:
	is_playing = false
	is_paused = false
	is_dying = false
	is_intro = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://UI/continue.tscn")


func go_to_game_over() -> void:
	is_playing = false
	is_paused = false
	is_dying = false
	is_intro = false
	is_game_over = true
	boss_active = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://UI/game_over.tscn")


func go_to_ending() -> void:
	is_playing = false
	is_paused = false
	is_intro = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://UI/ending.tscn")


func go_to_dev_room() -> void:
	is_playing = false
	is_paused = false
	is_intro = false
	level_finished = false
	is_dying = false
	is_game_over = false
	boss_active = false
	exe_arena_active = false
	return_to_dev = false
	get_tree().paused = false
	AudioManager.play_bgm("menu")
	get_tree().change_scene_to_file("res://Levels/dev_room.tscn")


func go_to_sprite_test() -> void:
	is_playing = false
	is_paused = false
	is_intro = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://UI/sprite_test.tscn")


func preview_ending(kind: String) -> void:
	current_ending = kind
	return_to_dev = true
	is_playing = false
	is_paused = false
	is_intro = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://UI/ending.tscn")


func preview_well_done() -> void:
	return_to_dev = true
	is_playing = false
	is_paused = false
	is_intro = false
	get_tree().paused = false
	AudioManager.stop_bgm()
	get_tree().change_scene_to_file("res://WELL DONE.tscn")


func preview_boss_defeat() -> void:
	return_to_dev = true
	is_playing = false
	is_paused = false
	is_intro = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://UI/boss_defeat_cutscene.tscn")


func go_to_exe_intro(from_dev: bool = false, hardmode: bool = false) -> void:
	return_to_dev = from_dev
	exe_hardmode = hardmode
	is_playing = false
	is_paused = false
	is_intro = false
	boss_active = false
	get_tree().paused = false
	AudioManager.stop_bgm()
	get_tree().change_scene_to_file("res://UI/exe_intro.tscn")


func go_to_exe_arena(hardmode: Variant = null) -> void:
	if hardmode != null:
		exe_hardmode = bool(hardmode)
	is_playing = false
	is_paused = false
	is_intro = false
	is_dying = false
	is_game_over = false
	boss_active = false
	exe_arena_active = false
	exe_defeat_grab_pending = false
	exe_god_death = false
	lives = debug_lives_override if debug_lives_override > 0 else maxi(lives, START_LIVES)
	health = MAX_HEALTH
	reset_powerups()
	exe_arena_active = true
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Levels/exe_arena.tscn")


func go_to_exe_outro(hardmode_win: bool = false) -> void:
	exe_arena_active = false
	exe_defeat_grab_pending = false
	exe_god_death = false
	secret_exe_defeated = true
	if hardmode_win:
		exe_hardmode_defeated = true
	save_progress()
	is_playing = false
	is_paused = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://UI/exe_outro.tscn")


func go_to_exe_secret_ending() -> void:
	exe_arena_active = false
	exe_defeat_grab_pending = false
	secret_exe_defeated = true
	current_ending = "secret_orange"
	save_progress()
	is_playing = false
	is_paused = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://UI/exe_secret_ending.tscn")


func go_to_exe_gameover(god_death: bool = false) -> void:
	exe_arena_active = false
	exe_defeat_grab_pending = false
	exe_god_death = god_death
	is_playing = false
	is_paused = false
	is_game_over = true
	get_tree().paused = false
	get_tree().change_scene_to_file("res://UI/exe_gameover.tscn")


func go_to_gunsaw_test() -> void:
	return_to_dev = true
	exe_arena_active = false
	exe_defeat_grab_pending = false
	is_playing = true
	is_paused = false
	is_game_over = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Levels/gunsaw_test.tscn")


func go_to_gunsaw_gauntlet(from_dev: bool = true) -> void:
	return_to_dev = from_dev
	exe_arena_active = false
	exe_defeat_grab_pending = false
	is_playing = false
	is_paused = false
	is_game_over = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Levels/gunsaw_gauntlet.tscn")


func go_to_exe_ut(from_dev: bool = true) -> void:
	return_to_dev = from_dev
	exe_arena_active = false
	exe_defeat_grab_pending = false
	is_playing = false
	is_paused = false
	is_intro = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Levels/exe_ut.tscn")


func go_to_tails_exe_arena(from_dev: bool = true) -> void:
	return_to_dev = from_dev
	exe_arena_active = true
	exe_defeat_grab_pending = false
	is_playing = true
	is_paused = false
	is_intro = false
	is_dying = false
	is_game_over = false
	level_finished = false
	boss_active = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Levels/tails_exe_arena.tscn")


func go_to_bee_hive(from_dev: bool = true) -> void:
	return_to_dev = from_dev
	exe_arena_active = false
	exe_defeat_grab_pending = false
	is_playing = true
	is_paused = false
	is_intro = false
	is_dying = false
	is_game_over = false
	level_finished = false
	boss_active = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Levels/bee_hive.tscn")


func unlock_all_progress() -> void:
	unlocked_level = LEVELS.size()
	for lv in LEVELS:
		var idx: int = int(lv["index"])
		best_stars[idx] = 3
		best_oranges[idx] = int(lv.get("max_oranges", 0))
	for k in ["normal", "good", "true"]:
		unlocked_endings[k] = true
	secret_exe_defeated = true
	exe_hardmode_defeated = true
	save_progress()
	hud_updated.emit()


func reset_progress() -> void:
	unlocked_level = 1
	best_stars = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0}
	best_scores = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0}
	best_oranges = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0}
	unlocked_endings = {"normal": false, "good": false, "true": false}
	secret_exe_defeated = false
	exe_hardmode_defeated = false
	exe_god_death = false
	total_score = 0
	run_oranges = 0
	score = 0
	lives = START_LIVES
	health = MAX_HEALTH
	current_ending = "normal"
	resume_at_checkpoint = false
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	hud_updated.emit()


func toggle_pause() -> void:
	if not is_playing or is_intro or level_finished or is_game_over or is_dying:
		return
	is_paused = not is_paused
	get_tree().paused = is_paused
	pause_changed.emit(is_paused)


func init_level_state(total_oranges: int, spawn_pos: Vector2) -> void:
	level_total_oranges = total_oranges
	level_spawn_pos = spawn_pos
	if not resume_at_checkpoint or respawn_pos == Vector2.ZERO:
		respawn_pos = spawn_pos
	resume_at_checkpoint = false
	is_dying = false
	boss_active = false
	hud_updated.emit()


func set_checkpoint(pos: Vector2) -> void:
	respawn_pos = pos


func add_orange() -> void:
	level_oranges += 1
	score += 50
	hud_updated.emit()


func add_score(points: int) -> void:
	score += points
	hud_updated.emit()


func add_key() -> void:
	keys_held += 1
	score += 200
	hud_updated.emit()


func use_key() -> bool:
	if keys_held > 0:
		keys_held -= 1
		hud_updated.emit()
		return true
	return false


func heal() -> void:
	if health < MAX_HEALTH:
		health += 1
	else:
		score += 200
	hud_updated.emit()


func apply_powerup(kind: String) -> void:
	match kind:
		"shield":
			has_shield = true
			score += 150
			AudioManager.play_sfx("powerup")
		"speed":
			speed_timer = 8.0
			score += 150
			AudioManager.play_sfx("powerup", 1.15)
		"magnet":
			magnet_timer = 10.0
			score += 150
			AudioManager.play_sfx("powerup", 0.92)
		"feather":
			feather_timer = 10.0
			score += 150
			AudioManager.play_sfx("powerup", 1.25)
		"oneup":
			lives = mini(maxi(MAX_LIVES, debug_lives_override), lives + 1)
			score += 300
			AudioManager.play_sfx("one_up")
	hud_updated.emit()


func consume_shield() -> bool:
	if has_shield:
		has_shield = false
		AudioManager.play_sfx("shield_break")
		hud_updated.emit()
		return true
	return false


func take_health_damage(cause: String = "enemy") -> bool:
	"""Returns true if health hit 0 and a life should be lost (play defeat animation!)."""
	if level_finished or is_game_over or is_dying:
		return false
	last_death_cause = cause
	health = maxi(0, health - 1)
	combo_count = 0
	hud_updated.emit()
	if health <= 0:
		is_dying = true
		return true
	return false


func trigger_instant_health_loss(cause: String = "fall") -> bool:
	"""Pit falls immediately drain ALL health hearts and play the defeat animation!"""
	if level_finished or is_game_over or is_dying:
		return false
	last_death_cause = cause
	health = 0
	combo_count = 0
	is_dying = true
	hud_updated.emit()
	return true


func finish_defeat_animation(cause: String) -> Vector2:
	"""Called after defeat animation completes. Returns respawn pos if lives remain, or ZERO."""
	is_dying = false
	lives = maxi(0, lives - 1)
	reset_powerups()
	hud_updated.emit()
	if lives > 0:
		health = MAX_HEALTH
		AudioManager.play_sfx("life_lost")
		life_lost_notice.emit(lives, cause)
		hud_updated.emit()
		return respawn_pos
	else:
		if exe_arena_active:
			exe_defeat_grab_pending = true
			return Vector2.ZERO
		elif boss_active:
			go_to_boss_defeat_cutscene()
		else:
			go_to_continue_screen()
		return Vector2.ZERO


func notify_boss_state(active: bool, hp: int, max_hp: int, boss_name: String = "Рыцарь-Капитан") -> void:
	boss_active = active
	boss_updated.emit(active, hp, max_hp, boss_name)


func notify_boss_defeated() -> void:
	boss_active = false
	boss_updated.emit(false, 0, 1, "")
	boss_defeated.emit()


func calc_stars() -> int:
	if level_total_oranges <= 0:
		return 3
	var ratio := float(level_oranges) / float(level_total_oranges)
	if ratio >= 0.85 and lives >= 2:
		return 3
	elif ratio >= 0.5:
		return 2
	return 1


func total_best_oranges() -> int:
	var s := 0
	for i in range(1, LEVELS.size() + 1):
		s += int(best_oranges.get(i, 0))
	return s


func total_endings_unlocked() -> int:
	var c := 0
	for k in unlocked_endings.keys():
		if bool(unlocked_endings[k]):
			c += 1
	return c


func compute_ending() -> String:
	var bo := total_best_oranges()
	if bo >= TOTAL_GAME_ORANGES or run_oranges >= TOTAL_GAME_ORANGES:
		return "true"
	if bo >= 90 or run_oranges >= 90:
		return "good"
	return "normal"


func complete_level() -> void:
	if level_finished or is_game_over or is_dying:
		return
	level_finished = true
	is_playing = false
	boss_active = false
	var time_bonus := maxi(0, int((150.0 - level_time) * 5.0))
	var life_bonus := lives * 150 + health * 100
	score += 500 + time_bonus + life_bonus
	total_score += score
	run_oranges += level_oranges
	var stars := calc_stars()
	if stars > int(best_stars.get(current_level, 0)):
		best_stars[current_level] = stars
	if score > int(best_scores.get(current_level, 0)):
		best_scores[current_level] = score
	if level_oranges > int(best_oranges.get(current_level, 0)):
		best_oranges[current_level] = level_oranges
	if current_level >= unlocked_level and current_level < LEVELS.size():
		unlocked_level = current_level + 1
	var is_last := current_level >= LEVELS.size()
	if is_last:
		current_ending = compute_ending()
		unlocked_endings[current_ending] = true
	save_progress()
	AudioManager.stop_bgm()
	AudioManager.play_sfx("victory" if is_last else "level_clear")
	hud_updated.emit()
	level_completed.emit(stars, level_oranges, level_total_oranges, level_time, score, is_last)


func total_stars_earned() -> int:
	var s := 0
	for k in best_stars.keys():
		s += int(best_stars[k])
	return s


func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked_level", unlocked_level)
	for i in range(1, LEVELS.size() + 1):
		cfg.set_value("stars", str(i), int(best_stars.get(i, 0)))
		cfg.set_value("scores", str(i), int(best_scores.get(i, 0)))
		cfg.set_value("oranges", str(i), int(best_oranges.get(i, 0)))
	for k in ["normal", "good", "true"]:
		cfg.set_value("endings", k, bool(unlocked_endings.get(k, false)))
	cfg.set_value("secrets", "exe_defeated", secret_exe_defeated)
	cfg.set_value("secrets", "exe_hardmode_defeated", exe_hardmode_defeated)
	cfg.set_value("settings", "hero_skin", hero_skin)
	cfg.save(SAVE_PATH)


func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	unlocked_level = int(cfg.get_value("progress", "unlocked_level", 1))
	for i in range(1, LEVELS.size() + 1):
		best_stars[i] = int(cfg.get_value("stars", str(i), 0))
		best_scores[i] = int(cfg.get_value("scores", str(i), 0))
		best_oranges[i] = int(cfg.get_value("oranges", str(i), 0))
	for k in ["normal", "good", "true"]:
		unlocked_endings[k] = bool(cfg.get_value("endings", k, false))
	secret_exe_defeated = bool(cfg.get_value("secrets", "exe_defeated", false))
	exe_hardmode_defeated = bool(cfg.get_value("secrets", "exe_hardmode_defeated", false))
	var sk := str(cfg.get_value("settings", "hero_skin", "default"))
	hero_skin = sk if HERO_SKINS.has(sk) else "default"
