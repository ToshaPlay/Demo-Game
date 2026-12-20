extends Area2D

var base_y: float = 0.0
var t: float = 0.0
var taken: bool = false


func _ready() -> void:
	base_y = position.y


func _process(delta: float) -> void:
	if taken:
		return
	t += delta
	position.y = base_y + sin(t * 4.0) * 3.0


func _on_body_entered(body: Node2D) -> void:
	if taken or not body.is_in_group("player"):
		return
	taken = true
	GameManager.add_key()
	AudioManager.play_sfx("key")
	set_deferred("monitoring", false)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "position:y", position.y - 24.0, 0.4)
	tw.tween_property(self, "scale", Vector2(1.6, 1.6), 0.4)
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.chain().tween_callback(queue_free)
