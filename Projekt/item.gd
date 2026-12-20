extends Area2D

var triggered: bool = false


func _on_body_entered(body: Node2D) -> void:
	if triggered or not body.is_in_group("player"):
		return
	triggered = true
	GameManager.complete_level()
