extends Node2D

@export var level_index: int = 1
@export var level_name: String = "Уровень"
@export var level_subtitle: String = ""
@export var bgm_name: String = "level1"
@export var level_width_px: int = 1248
@export var level_height_px: int = 352
@export var is_boss_level: bool = false
@export var total_oranges: int = 0
@export var boss_arena_x0: int = 0
@export var boss_arena_x1: int = 0

@onready var hero: CharacterBody2D = $Hero
@onready var hud: CanvasLayer = $HUD

var boss_triggered: bool = false
var exe_triggered: bool = false
var exe_marker: Polygon2D = null


func _ready() -> void:
	if hero and hero.has_method("configure_camera"):
		hero.configure_camera(level_width_px, level_height_px)
	GameManager.current_level = level_index
	GameManager.init_level_state(total_oranges, hero.global_position if hero else Vector2(56, 260))
	if GameManager.respawn_pos != Vector2.ZERO and hero:
		hero.global_position = GameManager.respawn_pos
	if level_index == 1:
		exe_marker = Polygon2D.new()
		exe_marker.color = Color(0.85, 0.08, 0.14, 0.65)
		exe_marker.polygon = PackedVector2Array([-6, -24, 6, -18, 6, 18, -6, 22])
		exe_marker.position = Vector2(20, 266)
		add_child(exe_marker)
		var lbl := Label.new()
		lbl.text = "← ?"
		lbl.position = Vector2(18, 226)
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.25, 0.28, 0.9))
		add_child(lbl)
	if GameManager.is_intro and hud and hud.has_method("play_level_intro"):
		AudioManager.stop_bgm()
		AudioManager.play_sfx("intro_sting")
		hud.play_level_intro(level_index, total_oranges, func() -> void:
			AudioManager.play_bgm(bgm_name)
			if hud and hud.has_method("show_level_banner"):
				hud.show_level_banner("Уровень %d: %s" % [level_index, level_name], level_subtitle)
		)
	else:
		AudioManager.play_bgm(bgm_name)
		if hud and hud.has_method("show_level_banner"):
			hud.show_level_banner("Уровень %d: %s" % [level_index, level_name], level_subtitle)


func _process(_delta: float) -> void:
	if level_index == 1 and not exe_triggered and not GameManager.is_intro and hero:
		if exe_marker:
			exe_marker.color.a = 0.35 + 0.38 * absf(sin(Time.get_ticks_msec() / 220.0))
		if hero.global_position.x <= 28.0:
			exe_triggered = true
			AudioManager.play_sfx("exe_teleport")
			GameManager.go_to_exe_intro(false)
			return
	if is_boss_level and not boss_triggered and hero:
		if hero.global_position.x >= float(boss_arena_x0 + 24):
			boss_triggered = true
			var boss: Node = $Enemies.get_node_or_null("BossKnight")
			if boss and boss.has_method("activate"):
				boss.activate()
