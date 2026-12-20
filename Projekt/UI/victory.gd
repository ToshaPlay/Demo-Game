extends Control

@onready var summary_label: Label = $Center/Panel/VBox/Summary
@onready var orange_icon: TextureRect = $Center/Panel/VBox/Orange

var t: float = 0.0


func _ready() -> void:
	AudioManager.play_sfx("victory")
	var en_ru := "Истинная (100%)" if GameManager.current_ending == "true" else ("Хорошая" if GameManager.current_ending == "good" else "Обычная")
	summary_label.text = "Концовка: %s\n\nАпельсины (лучший сбор): %d / %d\nОткрыто концовок: %d / 3\nВсего звёзд: %d / %d\nИтоговый счёт: %d" % [
		en_ru,
		GameManager.total_best_oranges(),
		GameManager.TOTAL_GAME_ORANGES,
		GameManager.total_endings_unlocked(),
		GameManager.total_stars_earned(),
		GameManager.LEVELS.size() * 3,
		GameManager.total_score,
	]


func _process(delta: float) -> void:
	t += delta
	if orange_icon:
		orange_icon.scale = Vector2.ONE * (1.0 + sin(t * 3.5) * 0.1)


func _on_video_pressed() -> void:
	AudioManager.stop_bgm()
	get_tree().change_scene_to_file("res://WELL DONE.tscn")


func _on_ending_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.go_to_ending()


func _on_replay_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.start_level(1, true)


func _on_menu_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.go_to_menu()
