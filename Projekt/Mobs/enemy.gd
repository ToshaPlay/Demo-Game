extends CharacterBody2D

@export var enemy_kind: String = "red"  # "red" or "axe"
@export var patrol_left: float = 0.0
@export var patrol_right: float = 100.0
@export var max_hp: int = 1
@export var patrol_speed: float = 46.0
@export var chase_speed: float = 72.0

const GRAVITY := 820.0

@onready var anim: AnimatedSprite2D = $Sprite
@onready var body_col: CollisionShape2D = $CollisionShape2D
@onready var hitbox: Area2D = $Hitbox
@onready var stomp_box: Area2D = $StompBox

var hp: int = 1
var dir: float = 1.0
var is_dead: bool = false
var hurt_flash: float = 0.0
var chase_range: float = 128.0


func _ready() -> void:
	hp = max_hp
	if enemy_kind == "axe":
		anim.play("axe_run")
		chase_range = 148.0
	else:
		anim.play("red_run")


func _physics_process(delta: float) -> void:
	if is_dead:
		velocity.y += GRAVITY * delta
		move_and_slide()
		return

	if hurt_flash > 0.0:
		hurt_flash = maxf(0.0, hurt_flash - delta)
		anim.modulate = Color(1.0, 0.35, 0.35, 1.0) if hurt_flash > 0.0 else Color.WHITE
	else:
		anim.modulate = Color.WHITE

	if not is_on_floor():
		velocity.y += GRAVITY * delta

	var speed := patrol_speed
	var hero := get_tree().get_first_node_in_group("player") as Node2D
	if hero and not GameManager.level_finished and not GameManager.is_game_over:
		var dx := hero.global_position.x - global_position.x
		var dy := absf(hero.global_position.y - global_position.y)
		if absf(dx) < chase_range and dy < 42.0 and hero.global_position.x >= patrol_left - 16.0 and hero.global_position.x <= patrol_right + 16.0:
			dir = 1.0 if dx > 0.0 else -1.0
			speed = chase_speed

	if global_position.x <= patrol_left:
		dir = 1.0
	elif global_position.x >= patrol_right:
		dir = -1.0

	velocity.x = dir * speed
	anim.flip_h = dir < 0.0
	move_and_slide()

	if is_on_wall():
		dir = -dir


func _on_stomp_box_body_entered(body: Node2D) -> void:
	if is_dead or not body.is_in_group("player"):
		return
	var hero := body as CharacterBody2D
	if float(hero.get("dropkick_timer")) > 0.0:
		if hero.has_method("trigger_dropkick_recoil"):
			hero.trigger_dropkick_recoil(true)
		take_hit()
		return
	if hero.velocity.y >= -10.0 and hero.global_position.y < global_position.y + 4.0:
		hero.bounce_from_stomp()
		take_hit()


func _on_hitbox_body_entered(body: Node2D) -> void:
	if is_dead or not body.is_in_group("player"):
		return
	var hero := body as CharacterBody2D
	if float(hero.get("dropkick_timer")) > 0.0:
		if hero.has_method("trigger_dropkick_recoil"):
			hero.trigger_dropkick_recoil(true)
		take_hit()
		return
	# Give stomp priority if player is descending onto enemy head
	if hero.velocity.y > 15.0 and hero.global_position.y < global_position.y - 2.0:
		return
	if hero.has_method("apply_damage"):
		hero.apply_damage(global_position.x, -220.0, "enemy")


func take_hit() -> void:
	hp -= 1
	hurt_flash = 0.25
	if hp <= 0:
		_die()
	else:
		AudioManager.play_sfx("stomp", 1.25)
		velocity.x = -dir * 45.0


func _die() -> void:
	is_dead = true
	GameManager.combo_count += 1
	var base_pts := 250 if enemy_kind == "axe" else 100
	var pts := base_pts * GameManager.combo_count
	GameManager.add_score(pts)
	AudioManager.play_sfx("stomp", minf(1.6, 0.95 + GameManager.combo_count * 0.12))
	hitbox.set_deferred("monitoring", false)
	stomp_box.set_deferred("monitoring", false)
	body_col.set_deferred("disabled", true)
	anim.play("axe_dead" if enemy_kind == "axe" else "red_dead")
	velocity = Vector2(dir * 60.0, -180.0)
	var tw := create_tween()
	tw.tween_interval(0.55)
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_callback(queue_free)
