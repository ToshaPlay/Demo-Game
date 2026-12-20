extends Area2D

@onready var anim: AnimatedSprite2D = $Sprite

var cooldown: float = 0.0


func _process(delta: float) -> void:
	if cooldown > 0.0:
		cooldown -= delta
		if cooldown <= 0.0:
			anim.play("idle")


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	if body.has_method("bounce_from_spring"):
		body.bounce_from_spring()
		anim.play("bounce")
		cooldown = 0.35
