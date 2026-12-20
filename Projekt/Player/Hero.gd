extends CharacterBody2D
## Игрок: отзывчивый платформинг (coyote time, буфер прыжка, обрыв),
## здоровье с неуязвимостью, удар в прыжке и добивание сверху.

signal hp_changed(hp: int)
signal died

const SPEED := 168.0
const ACCEL := 1600.0
const FRICTION := 1900.0
const JUMP_VELOCITY := -372.0
const JUMP_CUT := 0.42
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.15
const STOMP_BOUNCE := -310.0
const MAX_HP := 3
const INV_TIME := 1.2
const ATTACK_COOLDOWN := 0.35
const ATTACK_TIME := 0.16
const KNOCKBACK := 230.0

var hp := MAX_HP
var kill_y := 100000.0
var invincible := false
var frozen := false
var _dead := false
var _coyote := 0.0
var _jump_buffer := 0.0
var _attack_timer := 0.0
var _attack_cd := 0.0
var _inv_timer := 0.0
var _was_floor := false
var _squash := 0.0
var _facing := 1.0
var _shake := 0.0
var _dust_timer := 0.0
var _vy_before := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var attack_area: Area2D = $AttackArea
@onready var attack_shape: CollisionShape2D = $AttackArea/Shape
@onready var camera: Camera2D = $Camera2D

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")


func _ready() -> void:
	add_to_group("player")
	attack_area.body_entered.connect(_on_attack_body)
	hp_changed.emit(hp)


func _physics_process(delta: float) -> void:
	if _dead or frozen:
		return

	# --- таймеры ---
	_attack_cd = maxf(0.0, _attack_cd - delta)
	if _attack_timer > 0.0:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			attack_shape.set_deferred("disabled", true)
	if _jump_buffer > 0.0:
		_jump_buffer -= delta
	if invincible:
		_inv_timer -= delta
		sprite.modulate.a = 0.35 if fmod(_inv_timer, 0.2) < 0.1 else 1.0
		if _inv_timer <= 0.0:
			invincible = false
			sprite.modulate.a = 1.0

	# --- гравитация ---
	if is_on_floor():
		_coyote = COYOTE_TIME
	else:
		_coyote = maxf(0.0, _coyote - delta)
		velocity.y += gravity * delta

	# --- прыжок: буфер ввода + coyote time + обрыв при отпускании ---
	if Input.is_action_just_pressed("jump"):
		_jump_buffer = JUMP_BUFFER
	if _jump_buffer > 0.0 and _cooyote_ok():
		velocity.y = JUMP_VELOCITY
		_jump_buffer = 0.0
		_coyote = 0.0
		_squash = -0.18
		AudioManager.play_sfx("jump", 0.06)
		Fx.dust(get_parent(), global_position + Vector2(0, 13), 4)
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= JUMP_CUT

	# --- горизонталь с ускорением/трением ---
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		velocity.x = move_toward(velocity.x, dir * SPEED, ACCEL * delta)
		_facing = dir
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

	# --- атака ---
	if Input.is_action_just_pressed("attack") and _attack_cd <= 0.0:
		_start_attack()

	_vy_before = velocity.y
	move_and_slide()

	# --- пыль при беге ---
	if is_on_floor() and absf(velocity.x) > 120.0:
		_dust_timer -= delta
		if _dust_timer <= 0.0:
			_dust_timer = 0.14
			Fx.dust(get_parent(), global_position + Vector2(-signf(velocity.x) * 6.0, 13.0), 1)

	# --- приземление: сплющивание и пыль ---
	if is_on_floor() and not _was_floor:
		_squash = 0.2
		if absf(_vy_before) > 240.0:
			Fx.dust(get_parent(), global_position + Vector2(0, 13.0), 5)
	_was_floor = is_on_floor()

	# --- падение в пропасть ---
	if global_position.y > kill_y:
		die()
		return

	_update_animation()
	_update_visuals(delta)


func _cooyote_ok() -> bool:
	return _coyote > 0.0


# --- атака -------------------------------------------------------------------

func _start_attack() -> void:
	_attack_cd = ATTACK_COOLDOWN
	_attack_timer = ATTACK_TIME
	attack_shape.set_deferred("disabled", false)
	attack_shape.position.x = 14.0 * _facing
	velocity.x = _facing * maxf(absf(velocity.x), SPEED * 0.9)
	_squash = 0.14
	AudioManager.play_sfx("click", 0.3, -6.0)
	Fx.slash(get_parent(), global_position + Vector2(_facing * 16.0, -2.0), _facing)


func _on_attack_body(body) -> void:
	if body != self and body.has_method("take_damage"):
		body.take_damage(1, global_position.x)


# --- урон и смерть ------------------------------------------------------------

func hurt(from_x: float) -> void:
	if invincible or _dead or frozen:
		return
	hp -= 1
	hp_changed.emit(hp)
	AudioManager.play_sfx("hurt")
	AudioManager.set_low_hp(hp == 1)
	var away := signf(global_position.x - from_x)
	if away == 0.0:
		away = -_facing
	velocity = Vector2(away * KNOCKBACK, -240.0)
	shake(7.0)
	Fx.hit(get_parent(), global_position)
	if hp <= 0:
		die()
		return
	invincible = true
	_inv_timer = INV_TIME


func stomp_bounce() -> void:
	velocity.y = STOMP_BOUNCE
	_coyote = 0.0
	_squash = -0.15
	AudioManager.play_sfx("stomp", 0.1)


func die() -> void:
	if _dead:
		return
	_dead = true
	hp = 0
	hp_changed.emit(hp)
	velocity = Vector2.ZERO
	sprite.modulate = Color(1.0, 0.45, 0.45)
	AudioManager.play_sfx("game_over")
	AudioManager.set_low_hp(false)
	died.emit()


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _process(delta: float) -> void:
	if _shake > 0.01:
		_shake = lerpf(_shake, 0.0, 10.0 * delta)
		camera.offset = Vector2.from_angle(randf() * TAU) * _shake
	else:
		shake(0.0)
		camera.offset = Vector2.ZERO


# --- визуал ------------------------------------------------------------------

func _update_animation() -> void:
	if not is_on_floor():
		if velocity.y < -30.0:
			sprite.play("Jump")
		else:
			sprite.play("Fall")
	elif absf(velocity.x) > 12.0:
		sprite.play("Run")
	else:
		sprite.play("Idle")
	sprite.flip_h = _facing < 0.0


func _update_visuals(delta: float) -> void:
	if _squash != 0.0:
		_squash = move_toward(_squash, 0.0, delta * 1.7)
		sprite.scale = Vector2(1.0 + _squash, 1.0 - _squash * 0.85)
	var target_y := -9.0
	if sprite.animation == &"Run" and is_on_floor():
		target_y = -9.0 + sin(Time.get_ticks_msec() * 0.02) * 1.2
	sprite.position.y = lerpf(sprite.position.y, target_y, 12.0 * delta)
