class_name Fx
extends RefCounted
## Мелкие боевые эффекты: частицы пыли, удара, монет.

const DOT := "res://sprites/fx_dot.png"

static var _dot: Texture2D = null


static func _texture() -> Texture2D:
	if _dot == null:
		_dot = load(DOT)
	return _dot


static func _burst(parent: Node, pos: Vector2, amount: int, lifetime: float,
		direction: Vector2, spread: float, gravity: Vector2,
		vel_min: float, vel_max: float, size_min: float, size_max: float,
		color: Color) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = amount
	p.lifetime = lifetime
	p.explosiveness = 1.0
	p.direction = direction
	p.spread = spread
	p.gravity = gravity
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.scale_amount_min = size_min
	p.scale_amount_max = size_max
	p.color = color
	p.texture = _texture()
	p.position = pos
	p.z_index = 5
	parent.add_child(p)
	parent.get_tree().create_timer(lifetime + 0.5, true).timeout.connect(p.queue_free)


static func dust(parent: Node, pos: Vector2, count: int = 4) -> void:
	_burst(parent, pos, count, 0.35, Vector2.UP, 75.0, Vector2(0, 60),
		18.0, 45.0, 1.5, 2.6, Color(0.78, 0.8, 0.85, 0.9))


static func coin(parent: Node, pos: Vector2) -> void:
	_burst(parent, pos, 10, 0.5, Vector2.UP, 65.0, Vector2(0, 320),
		50.0, 120.0, 1.6, 3.0, Color(1.0, 0.85, 0.2, 1.0))


static func hit(parent: Node, pos: Vector2) -> void:
	_burst(parent, pos, 9, 0.4, Vector2.UP, 85.0, Vector2(0, 420),
		50.0, 130.0, 1.6, 3.0, Color(1.0, 0.5, 0.45, 1.0))


static func death(parent: Node, pos: Vector2) -> void:
	_burst(parent, pos, 14, 0.55, Vector2.UP, 100.0, Vector2(0, 380),
		40.0, 140.0, 1.8, 3.6, Color(0.85, 0.2, 0.25, 1.0))


static func slash(parent: Node, pos: Vector2, facing: float) -> void:
	_burst(parent, pos, 6, 0.25, Vector2(facing, -0.3).normalized(), 30.0, Vector2(0, 60),
		80.0, 150.0, 1.5, 2.6, Color(1.0, 0.95, 0.7, 1.0))


static func sparkle(parent: Node, pos: Vector2) -> void:
	_burst(parent, pos, 8, 0.6, Vector2.UP, 160.0, Vector2(0, -30),
		20.0, 60.0, 1.4, 2.6, Color(1.0, 0.9, 0.4, 0.95))
