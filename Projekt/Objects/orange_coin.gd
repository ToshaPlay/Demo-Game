extends Area2D

@onready var anim: AnimatedSprite2D = $Sprite

var base_y: float = 0.0
var t: float = 0.0
var collected: bool = false


func _ready() -> void:
	add_to_group("orange_coin")
	base_y = position.y
	t = randf() * TAU
	anim.play("spin")


func _process(delta: float) -> void:
	if collected:
		return
	t += delta
	position.y = base_y + sin(t * 3.6) * 2.5


func _on_body_entered(body: Node2D) -> void:
	if collected or not body.is_in_group("player"):
		return
	collected = true
	GameManager.add_orange()
	AudioManager.play_sfx("coin", randf_range(0.95, 1.12))
	set_deferred("monitoring", false)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "position:y", position.y - 18.0, 0.28)
	tw.tween_property(self, "scale", Vector2(1.4, 1.4), 0.28)
	tw.tween_property(self, "modulate:a", 0.0, 0.28)
	tw.chain().tween_callback(queue_free)
