extends Area2D
## Выход уровня: апельсин-цель. Касание завершает уровень.

signal reached

var _t := randf() * TAU
var _base_y := 0.0
var _done := false

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	collision_mask = 2
	body_entered.connect(_on_body)
	_base_y = position.y


func _process(delta: float) -> void:
	_t += delta
	position.y = _base_y + sin(_t * 2.0) * 3.0
	var pulse := 1.0 + sin(_t * 4.0) * 0.06
	sprite.scale = Vector2(0.0634, 0.0655) * pulse
	sprite.modulate = Color(1.0, 0.97 + sin(_t * 4.0) * 0.05, 0.9)
	if fmod(_t, 1.1) < delta:
		Fx.sparkle(get_parent(), global_position + Vector2(randf_range(-18.0, 18.0), randf_range(-20.0, 14.0)))


func _on_body(body: Node) -> void:
	if _done or not body.is_in_group("player"):
		return
	_done = true
	set_deferred("monitoring", false)
	reached.emit()
