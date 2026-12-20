extends Area2D
## Шипы: наносят урон при касании.

func _ready() -> void:
	collision_mask = 2
	body_entered.connect(_on_body)


func _on_body(body) -> void:
	if body.is_in_group("player"):
		body.hurt(global_position.x)


func _draw() -> void:
	var w := 16.0
	var n := 3
	var seg := w / n
	for i in n:
		var x0 := -w * 0.5 + i * seg
		draw_colored_polygon(PackedVector2Array([
			Vector2(x0, 6.0),
			Vector2(x0 + seg * 0.5, -6.0),
			Vector2(x0 + seg, 6.0),
		]), Color(0.74, 0.77, 0.82))
		draw_colored_polygon(PackedVector2Array([
			Vector2(x0 + seg * 0.5, -6.0),
			Vector2(x0 + seg * 0.72, 6.0),
			Vector2(x0 + seg * 0.5, 6.0),
		]), Color(0.5, 0.53, 0.58))
	draw_rect(Rect2(-8.0, 5.0, 16.0, 3.0), Color(0.3, 0.32, 0.36))
