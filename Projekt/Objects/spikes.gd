extends Area2D


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("apply_damage"):
		body.apply_damage(global_position.x, -255.0, "spikes")
