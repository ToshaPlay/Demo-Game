extends Control

@onready var player: VideoStreamPlayer = $VideoStreamPlayer


func _ready() -> void:
	if player:
		player.finished.connect(_on_finish)
		player.play()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_on_finish()


func _on_finish() -> void:
	if GameManager.return_to_dev:
		GameManager.go_to_dev_room()
	else:
		GameManager.go_to_ending()
