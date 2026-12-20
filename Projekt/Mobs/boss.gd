extends CharacterBody2D

@export var patrol_left: float = 0.0
@export var patrol_right: float = 300.0
@export var max_hp: int = 5

const GRAVITY := 820.0

@onready var anim: AnimatedSprite2D = $Sprite
@onready var body_col: CollisionShape2D = $CollisionShape2D
@onready var hitbox: Area2D = $Hitbox
@onready var stomp_box: Area2D = $StompBox

enum State { IDLE, PATROL, WINDUP, CHARGE, STUN, DEAD }

var state: State = State.IDLE
var hp: int = 5
var dir: float = -1.0
var state_timer: float = 1.2
var invuln_timer: float = 0.0
var active: bool = false


func _ready() -> void:
	hp = max_hp
	anim.play("idle")


func activate() -> void:
	if active or state == State.DEAD:
		return
	active = true
	state = State.PATROL
	state_timer = 1.8
	AudioManager.play_bgm("boss")
	GameManager.notify_boss_state(true, hp, max_hp, "Рыцарь-Капитан")


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		velocity.y += GRAVITY * delta
		move_and_slide()
		return

	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)
		anim.modulate = Color(1.0, 0.35, 0.35, 1.0) if int(invuln_timer * 18.0) % 2 == 0 else Color.WHITE
	else:
		anim.modulate = Color.WHITE

	if not is_on_floor():
		velocity.y += GRAVITY * delta

	var hero := get_tree().get_first_node_in_group("player") as Node2D
	var enraged := hp <= 2
	state_timer -= delta

	match state:
		State.IDLE:
			velocity.x = 0.0
			anim.play("idle")
		State.PATROL:
			var sp := 86.0 if enraged else 62.0
			velocity.x = dir * sp
			anim.play("run")
			if global_position.x <= patrol_left:
				dir = 1.0
			elif global_position.x >= patrol_right:
				dir = -1.0
			if state_timer <= 0.0 and hero:
				dir = 1.0 if hero.global_position.x >= global_position.x else -1.0
				state = State.WINDUP
				state_timer = 0.55 if enraged else 0.78
				velocity.x = 0.0
				anim.play("windup")
		State.WINDUP:
			velocity.x = 0.0
			# Flash gold warning before dashing
			anim.modulate = Color(1.0, 0.85, 0.25, 1.0) if int(state_timer * 16.0) % 2 == 0 else Color(1.0, 0.45, 0.25, 1.0)
			if state_timer <= 0.0:
				state = State.CHARGE
				state_timer = 0.95
				anim.play("charge")
				velocity.y = -215.0 if enraged else -120.0
		State.CHARGE:
			var csp := 205.0 if enraged else 155.0
			velocity.x = dir * csp
			if global_position.x <= patrol_left:
				dir = 1.0
				state = State.STUN
				state_timer = 0.75
			elif global_position.x >= patrol_right:
				dir = -1.0
				state = State.STUN
				state_timer = 0.75
			elif state_timer <= 0.0:
				state = State.STUN
				state_timer = 0.7
		State.STUN:
			velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
			anim.play("idle")
			if state_timer <= 0.0:
				state = State.PATROL
				state_timer = 1.3 if enraged else 1.9

	anim.flip_h = dir < 0.0
	move_and_slide()


func _on_stomp_box_body_entered(body: Node2D) -> void:
	if state == State.DEAD or invuln_timer > 0.0 or not body.is_in_group("player"):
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
	if state == State.DEAD or not body.is_in_group("player"):
		return
	var hero := body as CharacterBody2D
	if float(hero.get("dropkick_timer")) > 0.0:
		if hero.has_method("trigger_dropkick_recoil"):
			hero.trigger_dropkick_recoil(true)
		if invuln_timer <= 0.0:
			take_hit()
		return
	if hero.velocity.y > 15.0 and hero.global_position.y < global_position.y - 4.0:
		return
	if hero.has_method("apply_damage"):
		hero.apply_damage(global_position.x, -250.0, "enemy")


func take_hit() -> void:
	if state == State.DEAD or invuln_timer > 0.0:
		return
	hp -= 1
	invuln_timer = 0.65
	GameManager.notify_boss_state(true, maxi(0, hp), max_hp, "Рыцарь-Капитан")
	if hp <= 0:
		state = State.DEAD
		GameManager.add_score(1000)
		AudioManager.play_sfx("boss_defeat")
		hitbox.set_deferred("monitoring", false)
		stomp_box.set_deferred("monitoring", false)
		body_col.set_deferred("disabled", true)
		anim.play("dead")
		velocity = Vector2(-dir * 85.0, -240.0)
		GameManager.notify_boss_defeated()
		var tw := create_tween()
		tw.tween_interval(1.1)
		tw.tween_property(self, "modulate:a", 0.0, 0.5)
		tw.tween_callback(queue_free)
	else:
		AudioManager.play_sfx("boss_hit")
		state = State.STUN
		state_timer = 0.55
		velocity = Vector2(-dir * 75.0, -110.0)
