extends Area2D

@export var patrol_left: float = 0.0
@export var patrol_right: float = 120.0
@export var move_speed: float = 56.0

@onready var anim: AnimatedSprite2D = $Sprite

var dir: float = 1.0
var base_y: float = 0.0
var t: float = 0.0
var is_dead: bool = false


func _ready() -> void:
	base_y = global_position.y
	anim.play("fly")


func _physics_process(delta: float) -> void:
	if is_dead:
		global_position.y += 180.0 * delta
		return
	t += delta
	global_position.x += dir * move_speed * delta
	if global_position.x <= patrol_left:
		dir = 1.0
	elif global_position.x >= patrol_right:
		dir = -1.0
	global_position.y = base_y + sin(t * 3.8) * 14.0
	anim.flip_h = dir < 0.0


func _on_body_entered(body: Node2D) -> void:
	if is_dead or not body.is_in_group("player"):
		return
	var hero := body as CharacterBody2D
	var is_kick := float(hero.get("dropkick_timer")) > 0.0
	if is_kick or (hero.velocity.y >= -10.0 and hero.global_position.y < global_position.y - 2.0):
		if is_kick and hero.has_method("trigger_dropkick_recoil"):
			hero.trigger_dropkick_recoil(true)
		else:
			hero.bounce_from_stomp()
		is_dead = true
		GameManager.combo_count += 1
		GameManager.add_score(150 * GameManager.combo_count)
		AudioManager.play_sfx("stomp", 1.35)
		set_deferred("monitoring", false)
		anim.flip_v = true
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.45)
		tw.tween_callback(queue_free)
	elif hero.has_method("apply_damage"):
		hero.apply_damage(global_position.x, -220.0, "enemy")
