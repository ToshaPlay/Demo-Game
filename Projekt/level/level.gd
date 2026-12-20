extends Node2D
## Строит уровень из ASCII-карты, спавнит объекты и ведёт игровой цикл:
## таймер, урон, пауза, завершение уровня и переходы.

const LevelsData := preload("res://level/levels_data.gd")
const HeroScene := preload("res://Player/Hero.tscn")
const EnemyScene := preload("res://Mobs/enemy.tscn")
const CoinScene := preload("res://core/coin.tscn")
const SpikesScene := preload("res://core/spikes.tscn")
const PlatformScene := preload("res://core/moving_platform.tscn")
const GoalScene := preload("res://item.tscn")

const TILE := 16
const BRICK := Vector2i(4, 0)
const FILL := Vector2i(2, 1)
const ACCENT := Vector2i(3, 1)
const GRATE := Vector2i(7, 1)
const VINE := Vector2i(15, 0)
const VINE2 := Vector2i(1, 1)

var ui  # CanvasLayer со скриптом level_ui.gd
var player  # CharacterBody2D из Hero.tscn
var _tilemap: TileMap
var _decor: TileMap
var _rows: Array = []
var _playing := false
var _level_time := 0.0
var _prev_hp := 3


func _ready() -> void:
	var idx := clampi(GameState.level_idx, 0, LevelsData.LEVELS.size() - 1)
	var data: Dictionary = LevelsData.LEVELS[idx]
	_rows = data["rows"]

	_build_tiles()
	_spawn_objects()
	_setup_camera()

	# UI-слой уже есть в level.tscn (узел "UI" со скриптом level_ui.gd).
	ui = get_node("UI")
	_wire_ui()

	_prev_hp = player.hp
	GameState.on_level_started()
	AudioManager.set_in_game(true)
	_show_intro(str(data["name"]))
	_playing = true


func _process(delta: float) -> void:
	if not _playing:
		return
	_level_time += delta
	GameState.add_time(delta)
	ui.set_time(_level_time)


# --- построение карты ---------------------------------------------------------

func _build_tiles() -> void:
	_tilemap = TileMap.new()
	_tilemap.name = "TileMap"
	_tilemap.tile_set = _make_tileset()
	add_child(_tilemap)
	_decor = TileMap.new()
	_decor.name = "Decor"
	_decor.tile_set = _tilemap.tile_set
	_decor.z_index = -1
	add_child(_decor)

	for y in _rows.size():
		var line: String = _rows[y]
		for x in line.length():
			var ch := line[x]
			match ch:
				"#":
					var above := _char_at(x, y - 1)
					var atlas := BRICK if not _is_solid(above) else FILL
					_tilemap.set_cell(0, Vector2i(x, y), 0, atlas)
				"X":
					_tilemap.set_cell(0, Vector2i(x, y), 0, ACCENT)
				"=":
					_tilemap.set_cell(0, Vector2i(x, y), 0, GRATE)
				"~":
					_decor.set_cell(0, Vector2i(x, y), 0, _vine_at(x, y))
				_:
					pass

	# Висячая растительность под краями платформ и решёток (детерминированно).
	for y in _rows.size():
		if y + 1 >= _rows.size():
			break
		var line: String = _rows[y]
		for x in line.length():
			var src_ch := line[x]
			if src_ch != "=" and not _is_solid(src_ch):
				continue
			var below := _char_at(x, y + 1)
			if below == "." or below == " ":
				if abs(x * 928371 + y * 1237) % 100 < 30 and _decor.get_cell_source_id(0, Vector2i(x, y + 1)) == -1:
					_decor.set_cell(0, Vector2i(x, y + 1), 0, _vine_at(x, y + 1))


func _vine_at(x: int, y: int) -> Vector2i:
	return VINE if abs(x * 7 + y * 13) % 2 == 0 else VINE2


func _char_at(x: int, y: int) -> String:
	if y < 0 or y >= _rows.size():
		return "."
	var line: String = _rows[y]
	if x < 0 or x >= line.length():
		return "."
	return line[x]


func _is_solid(ch: String) -> bool:
	return ch == "#" or ch == "X"


func _make_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	ts.add_physics_layer()
	var src := TileSetAtlasSource.new()
	src.texture = preload("res://Levels/Sewers.png")
	src.texture_region_size = Vector2i(TILE, TILE)
	var coords := [BRICK, FILL, ACCENT, GRATE, VINE, VINE2]
	for c in coords:
		src.create_tile(c)
	ts.add_source(src, 0)

	var square := PackedVector2Array([
		Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8),
	])
	for c in [BRICK, FILL, ACCENT]:
		var td := src.get_tile_data(c, 0)
		td.add_collision_polygon(0)
		td.set_collision_polygon_points(0, 0, square)
	# Сетчатая платформа — проходим снизу, встаём сверху.
	var td_g := src.get_tile_data(GRATE, 0)
	td_g.add_collision_polygon(0)
	td_g.set_collision_polygon_points(0, 0, square)
	td_g.set_collision_polygon_one_way(0, 0, true)
	return ts


# --- спавн --------------------------------------------------------------------

func _cell(x: int, y: int) -> Vector2:
	return Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5)


func _spawn_objects() -> void:
	for y in _rows.size():
		var line: String = _rows[y]
		for x in line.length():
			var pos := _cell(x, y)
			match line[x]:
				"P":
					player = HeroScene.instantiate()
					player.position = pos
					add_child(player)
				"E":
					var e = EnemyScene.instantiate()
					e.position = pos
					add_child(e)
					e.aggro_changed.connect(_on_enemy_aggro)
				"C":
					var c = CoinScene.instantiate()
					c.position = pos
					add_child(c)
				"^":
					var s = SpikesScene.instantiate()
					s.position = pos
					add_child(s)
				"O":
					var goal = GoalScene.instantiate()
					goal.position = pos
					add_child(goal)
					goal.reached.connect(_on_goal)
				"M":
					var pm = PlatformScene.instantiate()
					pm.position = pos
					pm.axis = Vector2.RIGHT
					pm.distance = 64.0
					pm.speed = 55.0
					add_child(pm)
				"V":
					var pv = PlatformScene.instantiate()
					pv.position = pos
					pv.axis = Vector2.UP
					pv.distance = 64.0
					pv.speed = 46.0
					add_child(pv)
				_:
					pass
	if player == null:
		push_error("На карте нет точки старта 'P'")
		player = HeroScene.instantiate()
		player.position = _cell(2, 20)
		add_child(player)


func _setup_camera() -> void:
	var w := 0
	for r in _rows:
		w = maxi(w, str(r).length())
	var world_w := w * TILE
	var world_h := _rows.size() * TILE
	var cam: Camera2D = player.get_node("Camera2D")
	cam.zoom = Vector2(1.8, 1.8)
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = world_w
	cam.limit_bottom = world_h
	player.kill_y = world_h + 40.0
	var elist: Array = get_tree().get_nodes_in_group("enemies")
	for e in elist:
		e.kill_y = world_h + 40.0


# --- связи UI -----------------------------------------------------------------

func _wire_ui() -> void:
	player.hp_changed.connect(_on_hp)
	player.died.connect(_on_died)
	ui.pause_requested.connect(_on_pause_toggle)
	ui.resume_requested.connect(_on_pause_toggle)
	ui.restart_requested.connect(func(): GameState.retry_level())
	ui.retry_requested.connect(func(): GameState.retry_level())
	ui.menu_requested.connect(func(): GameState.go_to_menu())
	ui.continue_requested.connect(func():
		GameState.continue_after_level())
	ui.set_hp(player.hp)
	ui.set_score(GameState.score)
	ui.set_level(GameState.level_idx)


func _on_hp(new_hp: int) -> void:
	ui.set_hp(new_hp)
	if new_hp < _prev_hp:
		ui.flash_damage()
	_prev_hp = new_hp


func _on_enemy_aggro(active: bool) -> void:
	AudioManager.set_aggro(active)


func _on_pause_toggle() -> void:
	if not _playing:
		return
	var paused := not get_tree().paused
	get_tree().paused = paused
	ui.show_pause(paused)
	AudioManager.play_sfx("click")


func _on_died() -> void:
	_playing = false
	AudioManager.set_in_game(false)
	GameState.save_best_if_needed()
	get_tree().create_timer(0.9, true).timeout.connect(func():
		ui.show_game_over(GameState.score, GameState.best_score))


func _on_goal() -> void:
	if not _playing:
		return
	_playing = false
	player.frozen = true
	AudioManager.play_sfx("goal")
	AudioManager.set_in_game(false)
	for i in 3:
		Fx.sparkle(self, player.global_position + Vector2(randf_range(-20, 20), randf_range(-24, 16)))
	get_tree().create_timer(0.7, true).timeout.connect(func():
		ui.show_level_complete(_level_time, GameState.score, GameState.coins_total, GameState.enemies_total))


func _show_intro(level_name: String) -> void:
	ui.show_intro("УРОВЕНЬ %d" % (GameState.level_idx + 1), level_name)
