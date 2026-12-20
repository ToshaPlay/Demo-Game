extends AnimatableBody2D
## Движущаяся платформа: плавное качание вдоль оси.

var axis := Vector2.RIGHT
var distance := 64.0
var speed := 55.0

var _t := 0.0
var _origin := Vector2.ZERO


func _ready() -> void:
	_origin = position
	_t = fmod(position.x * 0.7 + position.y * 1.3, TAU)


func _physics_process(delta: float) -> void:
	_t += delta * PI * speed / maxf(distance, 1.0)
	position = _origin + axis * (sin(_t) * distance * 0.5)


func _draw() -> void:
	draw_rect(Rect2(-24.0, -6.0, 48.0, 12.0), Color(0.17, 0.23, 0.29))
	draw_rect(Rect2(-24.0, -6.0, 48.0, 3.0), Color(1.0, 0.6, 0.1))
	draw_circle(Vector2(-16.0, 2.0), 1.6, Color(0.55, 0.6, 0.66))
	draw_circle(Vector2(0.0, 2.0), 1.6, Color(0.55, 0.6, 0.66))
	draw_circle(Vector2(16.0, 2.0), 1.6, Color(0.55, 0.6, 0.66))
