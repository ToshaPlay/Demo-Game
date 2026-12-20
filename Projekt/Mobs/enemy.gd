extends CharacterBody2D
## Враг: патрулирование с разворотами у стен/краёв, преследование героя
## с проверкой видимости, контактный урон и смерть от прыжка/удара.

signal aggro_changed(active: bool)
signal defeated

const PATROL_SPEED := 40.0
const CHASE_SPEED := 98.0
const DETECT_RANGE := 150.0
const DETECT_HEIGHT := 64.0
const PATROL_LIMIT := 96.0
const CONTACT_X := 18.0
const CONTACT_Y := 26.0

var hp := 1
var dead := false
var kill_y := 100000.0
var _aggro := false
var _dir := -1.0
var _home := Vector2.ZERO

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var shape: CollisionShape2D = $CollisionShape2D
@onready var wall_l: RayCast2D = $WallL
@onready var wall_r: RayCast2D = $WallR
@onready var ledge_l: RayCast2D = $LedgeL
@onready var ledge_r: RayCast2D = $LedgeR

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")


func _ready() -> void:
	add_to_group("enemies")
	_home = global_position


func _physics_process(delta: float) -> void:
	if dead:
		velocity.x = 0.0
		if not is_on_floor():
			velocity.y += gravity * delta
		move_and_slide()
		if global_position.y > kill_y:
			queue_free()
		return

	if not is_on_floor():
		velocity.y += gravity * delta

	var hero = get_tree().get_first_node_in_group("player")
	var can_chase := false
	if hero != null:
		var d: Vector2 = hero.global_position - global_position
		if absf(d.x) < DETECT_RANGE and absf(d.y) < DETECT_HEIGHT and _can_see(hero):
			can_chase = true
			if not _aggro:
				_aggro = true
				aggro_changed.emit(true)
		elif _aggro and (absf(d.x) > DETECT_RANGE * 1.4 or absf(d.y) > DETECT_HEIGHT * 1.6):
			_aggro = false
			aggro_changed.emit(false)
	elif _aggro:
		_aggro = false
		aggro_changed.emit(false)

	var blocked := false
	if _aggro and hero != null and can_chase:
		var dx: float = hero.global_position.x - global_position.x
		if absf(dx) > 4.0:
			_dir = signf(dx)
		blocked = (_dir < 0.0 and wall_l.is_colliding()) or (_dir > 0.0 and wall_r.is_colliding())
		velocity.x = 0.0 if blocked else _dir * CHASE_SPEED
	else:
		_patrol()
		velocity.x = _dir * PATROL_SPEED

	anim.play("Run")
	anim.flip_h = _dir < 0.0

	move_and_slide()

	if hero != null and not dead:
		_check_contact(hero)


# --- поведение ---------------------------------------------------------------

func _patrol() -> void:
	if not is_on_floor():
		return
	var wall := (wall_l.is_colliding() and _dir < 0.0) or (wall_r.is_colliding() and _dir > 0.0)
	var ledge := (not ledge_l.is_colliding() and _dir < 0.0) or (not ledge_r.is_colliding() and _dir > 0.0)
	var drift := absf(global_position.x - _home.x) > PATROL_LIMIT and signf(_home.x - global_position.x) != _dir
	if wall or ledge or drift:
		_dir = -_dir


func _can_see(hero) -> bool:
	var q := PhysicsRayQueryParameters2D.create(
		global_position + Vector2(0, -4.0),
		hero.global_position + Vector2(0, -4.0))
	q.exclude = [get_rid()]
	q.collide_with_areas = false
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or hit.get("collider") == hero


# --- контакт с игроком --------------------------------------------------------

func _check_contact(hero) -> void:
	var d: Vector2 = hero.global_position - global_position
	if absf(d.x) >= CONTACT_X or absf(d.y) >= CONTACT_Y:
		return
	# Прыжок на голову: герой сверху и падает.
	if d.y < -6.0 and hero.velocity.y > 40.0:
		hero.stomp_bounce()
		take_damage(1, hero.global_position.x)
		return
	# Иначе — касание боком/снизу: урон герою.
	hero.hurt(global_position.x)


# --- урон ---------------------------------------------------------------------

func take_damage(amount: int, from_x: float) -> void:
	if dead:
		return
	hp -= amount
	if hp <= 0:
		die()
	else:
		velocity.x = signf(global_position.x - from_x) * 120.0


func die() -> void:
	if dead:
		return
	dead = true
	if _aggro:
		_aggro = false
		aggro_changed.emit(false)
	defeated.emit()
	GameState.add_score(50)
	GameState.enemies_total += 1
	AudioManager.play_sfx("enemy_die")
	shape.set_deferred("disabled", true)
	set_collision_layer_value(3, false)
	velocity.y = -130.0
	anim.play("dead")
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)
