extends Control

@onready var stats_label: Label = $Center/Panel/VBox/Stats


func _ready() -> void:
	AudioManager.play_bgm("gameover")
	var lv_name := ""
	if GameManager.current_level >= 1 and GameManager.current_level <= GameManager.LEVELS.size():
		lv_name = str(GameManager.LEVELS[GameManager.current_level - 1]["name"])
	stats_label.text = "Уровень %d: %s\nАпельсины: %d / %d\nСчёт: %d\nВсего звёзд: %d / %d" % [
		GameManager.current_level,
		lv_name,
		GameManager.level_oranges,
		GameManager.level_total_oranges,
		GameManager.score,
		GameManager.total_stars_earned(),
		GameManager.LEVELS.size() * 3,
	]


func _on_retry_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.start_level(1, true, false)


func _on_menu_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.go_to_menu()
