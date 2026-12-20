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
	position.y = base_y + sin(t * 3.2) * 2.5


func _on_body_entered(body: Node2D) -> void:
	if taken or not body.is_in_group("player"):
		return
	taken = true
	GameManager.heal()
	AudioManager.play_sfx("checkpoint", 1.2)
	set_deferred("monitoring", false)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "position:y", position.y - 20.0, 0.35)
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(queue_free)
