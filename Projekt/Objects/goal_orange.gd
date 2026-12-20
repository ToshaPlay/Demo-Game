extends Area2D

@onready var glow: Sprite2D = $Glow
@onready var sprite: Sprite2D = $Sprite

var base_y: float = 0.0
var t: float = 0.0
var triggered: bool = false


func _ready() -> void:
	base_y = position.y


func _process(delta: float) -> void:
	t += delta
	sprite.position.y = sin(t * 2.6) * 4.0
	glow.rotation += delta * 0.8
	var s := 1.0 + sin(t * 3.4) * 0.14
	glow.scale = Vector2(s, s) * 1.45


func _on_body_entered(body: Node2D) -> void:
	if triggered or not body.is_in_group("player"):
		return
	triggered = true
	set_deferred("monitoring", false)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "scale", Vector2(1.7, 1.7), 0.45)
	tw.tween_property(self, "modulate:a", 0.0, 0.45)
	GameManager.complete_level()
