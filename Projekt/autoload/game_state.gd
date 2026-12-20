extends Node
## Глобальное состояние забега: счёт, уровень, рекорд, управление сценами.

signal score_changed(new_score: int)
signal level_changed(idx: int)

const LEVEL_NAMES := ["Канализация", "Насосная станция", "Ядро"]
const MAIN_MENU_SCENE := "res://node_2d.tscn"
const LEVEL_SCENE := "res://level/level.tscn"
const VICTORY_SCENE := "res://WELL DONE.tscn"
const SAVE_PATH := "user://save.cfg"

var score := 0
var level_idx := 0
var level_start_score := 0
var run_time := 0.0
var best_score := 0
var coins_total := 0
var enemies_total := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_load_best()


func _setup_input() -> void:
	# Раскладка-независимые действия (физические клавиши).
	_bind_keys("move_left", [KEY_A, KEY_LEFT])
	_bind_keys("move_right", [KEY_D, KEY_RIGHT])
	_bind_keys("jump", [KEY_SPACE, KEY_W, KEY_UP])
	_bind_keys("attack", [KEY_J, KEY_X])
	_bind_keys("pause", [KEY_ESCAPE])


func _bind_keys(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.4)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


# --- забег -------------------------------------------------------------------

func start_new_run() -> void:
	score = 0
	level_idx = 0
	run_time = 0.0
	coins_total = 0
	enemies_total = 0
	level_start_score = 0
	score_changed.emit(score)
	_go_to_level()


func on_level_started() -> void:
	level_start_score = score
	level_changed.emit(level_idx)


func add_score(v: int) -> void:
	score += v
	score_changed.emit(score)


func add_time(dt: float) -> void:
	run_time += dt


## Вызывается при достижении цели. true — есть следующий уровень.
func complete_level() -> bool:
	if level_idx + 1 < LEVEL_NAMES.size():
		level_idx += 1
		return true
	return false


func retry_level() -> void:
	score = level_start_score
	score_changed.emit(score)
	_go_to_level()


func continue_after_level() -> void:
	if level_idx + 1 < LEVEL_NAMES.size():
		level_idx += 1
		_go_to_level()
	else:
		go_to_victory()


# --- переходы между сценами ---------------------------------------------------

func _go_to_level() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(LEVEL_SCENE)


func go_to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func go_to_victory() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(VICTORY_SCENE)


# --- рекорд ------------------------------------------------------------------

func save_best_if_needed() -> void:
	if score > best_score:
		best_score = score
		var cfg := ConfigFile.new()
		cfg.set_value("scores", "best", best_score)
		cfg.save(SAVE_PATH)


func _load_best() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best_score = int(cfg.get_value("scores", "best", 0))


# --- утилиты -----------------------------------------------------------------

static func format_time(t: float) -> String:
	var m := int(t) / 60
	var s := int(t) % 60
	var ms := int(fmod(t, 1.0) * 100)
	return "%02d:%02d.%02d" % [m, s, ms]
