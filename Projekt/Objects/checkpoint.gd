extends Area2D

@onready var anim: AnimatedSprite2D = $Sprite

var activated: bool = false


func _ready() -> void:
	anim.play("off")


func _on_body_entered(body: Node2D) -> void:
	if activated or not body.is_in_group("player"):
		return
	activated = true
	anim.play("on")
	GameManager.set_checkpoint(global_position + Vector2(0, -4))
	AudioManager.play_sfx("checkpoint")
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.22, 1.22), 0.14)
	tw.tween_property(self, "scale", Vector2.ONE, 0.18)
