extends Node2D

const GunsawDataScript = preload("res://Scripts/gunsaw_data.gd")
const GunsawScene = preload("res://Mobs/gunsaw_enemy.tscn")

const ARENA_W := 1780
const FLOOR_Y := 272.0
const START_X := 112.0
const SPACING := 108.0

@onready var hero: CharacterBody2D = $Hero
@onready var enemies_root: Node2D = $Enemies


func _ready() -> void:
	GameManager.level_finished = false
	GameManager.is_game_over = false
	GameManager.health = GameManager.MAX_HEALTH
	GameManager.shield_charges = 2
	GameManager.invuln_timer = 0.0
	if hero and hero.has_method("configure_camera"):
		hero.configure_camera(ARENA_W, 324)
	if hero:
		hero.global_position = Vector2(46, FLOOR_Y - 20)
	AudioManager.play_bgm("level3")
	_spawn_all_species()


func _spawn_all_species() -> void:
	for c in enemies_root.get_children():
		c.queue_free()
	for i in range(GunsawDataScript.ORDER.size()):
		var sid: String = str(GunsawDataScript.ORDER[i])
		var e := GunsawScene.instantiate()
		e.species_id = sid
		e.showcase_mode = true
		e.label_visible = true
		e.position = Vector2(START_X + i * SPACING, FLOOR_Y - 14)
		enemies_root.add_child(e)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			AudioManager.play_sfx("click", 1.1)
			if hero:
				hero.global_position = Vector2(46, FLOOR_Y - 17)
				hero.velocity = Vector2.ZERO
			_spawn_all_species()
		elif event.keycode == KEY_ESCAPE:
			AudioManager.play_sfx("click", 0.9)
			GameManager.go_to_dev_room()
		elif event.keycode in [KEY_0, KEY_1, KEY_2, KEY_3, KEY_4]:
			var st_map := {KEY_0: "", KEY_1: "idle", KEY_2: "alert", KEY_3: "move", KEY_4: "attack"}
			var st: String = str(st_map[event.keycode])
			AudioManager.play_sfx("click", 1.05)
			for e in enemies_root.get_children():
				if e.has_method("set_forced_state"):
					e.set_forced_state(st)


func _draw() -> void:
	# Clean laboratory testing bay background
	draw_rect(Rect2(0, 0, ARENA_W, 324), Color(0.06, 0.07, 0.11, 1.0))
	for x in range(0, ARENA_W, 32):
		draw_line(Vector2(x, 0), Vector2(x, FLOOR_Y), Color(0.11, 0.13, 0.20, 0.55), 1.0)
	for y in range(0, int(FLOOR_Y), 32):
		draw_line(Vector2(0, y), Vector2(ARENA_W, y), Color(0.11, 0.13, 0.20, 0.55), 1.0)

	# Species numbered bay markers
	var font := ThemeDB.fallback_font
	for i in range(GunsawDataScript.ORDER.size()):
		var sid: String = str(GunsawDataScript.ORDER[i])
		var spec := GunsawDataScript.get_spec(sid)
		var cx := START_X + i * SPACING
		var col: Color = spec["color"]
		draw_rect(Rect2(cx - 46, 86, 92, FLOOR_Y - 86), Color(col.r, col.g, col.b, 0.05))
		draw_rect(Rect2(cx - 46, 86, 92, 2), Color(col.r, col.g, col.b, 0.45))
		draw_line(Vector2(cx - 46, 86), Vector2(cx - 46, FLOOR_Y), Color(col.r, col.g, col.b, 0.14), 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
		draw_string(font, Vector2((cx - 44.0) * 2.0, 102.0 * 2.0), "#%02d %s" % [i + 1, str(spec["name"])], HORIZONTAL_ALIGNMENT_CENTER, 176.0, 17, col)
		draw_string(font, Vector2((cx - 44.0) * 2.0, 114.0 * 2.0), "%s · HP %d" % [str(spec["role"]), int(spec["hp"])], HORIZONTAL_ALIGNMENT_CENTER, 176.0, 13, Color(0.82, 0.86, 0.96, 0.92))
		draw_string(font, Vector2((cx - 46.0) * 2.0, 126.0 * 2.0), "ATK: %s" % str(spec.get("ability", "Pistol")), HORIZONTAL_ALIGNMENT_CENTER, 184.0, 12, Color(1.0, 0.90, 0.54, 0.95))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Floor slab
	draw_rect(Rect2(0, FLOOR_Y, ARENA_W, 56), Color(0.14, 0.16, 0.22, 1.0))
	draw_rect(Rect2(0, FLOOR_Y, ARENA_W, 4), Color(0.45, 0.92, 0.58, 0.85))
	draw_rect(Rect2(0, 0, 12, 324), Color(0.20, 0.22, 0.30, 1.0))
	draw_rect(Rect2(ARENA_W - 12, 0, 12, 324), Color(0.20, 0.22, 0.30, 1.0))
