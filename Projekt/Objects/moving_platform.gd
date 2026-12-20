extends AnimatableBody2D

@export var end_offset: Vector2 = Vector2(96, 0)
@export var move_speed: float = 52.0

var start_pos: Vector2
var end_pos: Vector2
var to_end: bool = true


func _ready() -> void:
	start_pos = position
	end_pos = start_pos + end_offset


func _physics_process(delta: float) -> void:
	var target := end_pos if to_end else start_pos
	position = position.move_toward(target, move_speed * delta)
	if position.distance_to(target) < 0.8:
		to_end = not to_end
