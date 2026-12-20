extends Area2D
## Монета: покачивание, вращение и сбор за очки.

var _t := randf() * TAU
var _base_y := 0.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	collision_mask = 2
	body_entered.connect(_on_body)
	_base_y = position.y


func _process(delta: float) -> void:
	_t += delta
	sprite.scale.x = 0.5 * maxf(0.14, absf(cos(_t * 3.2)))
	sprite.scale.y = 0.5
	position.y = _base_y + sin(_t * 2.2) * 2.0


func _on_body(body: Node) -> void:
	if body.is_in_group("player"):
		GameState.add_score(10)
		GameState.coins_total += 1
		AudioManager.play_sfx("coin")
		Fx.coin(get_parent(), global_position)
		queue_free()
