extends CharacterBody2D

const BASE_SPEED := 152.0
const GROUND_ACCEL := 1450.0
const GROUND_DECEL := 1650.0
const AIR_ACCEL := 980.0
const AIR_DECEL := 420.0
const JUMP_VELOCITY := -288.0
const DOUBLE_JUMP_VELOCITY := -268.0
const SPRING_VELOCITY := -435.0
const STOMP_BOUNCE := -250.0
const STOMP_BOUNCE_HIGH := -315.0
const GRAVITY := 820.0
const MAX_FALL_SPEED := 520.0
const COYOTE_TIME := 0.11
const JUMP_BUFFER_TIME := 0.12

@onready var anim: AnimatedSprite2D = $Sprite
@onready var cam: Camera2D = $Camera2D
@onready var col: CollisionShape2D = $CollisionShape2D

var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var jumps_left: int = 2
var invuln_timer: float = 0.0
var hurt_timer: float = 0.0
var shake_strength: float = 0.0
var level_bottom_limit: float = 480.0
var controls_locked: bool = false
var dust_cooldown: float = 0.0
var is_double_jumping: bool = false
var was_on_floor: bool = true
var land_timer: float = 0.0
var skid_timer: float = 0.0
var dropkick_timer: float = 0.0
var dropkick_recoil_timer: float = 0.0
var dropkick_cd: float = 0.0
var dropkick_dir: float = 1.0
var dropkick_used_in_air: bool = false
var taunt_timer: float = 0.0
var taunt_cd: float = 0.0
var taunt_flash: float = 0.0
var taunt_anim: String = "taunt_0"
var taunt_idx: int = 0
var taunt_panic: bool = false
var g_was_down: bool = false

# Defeat animation state
var dying: bool = false
var death_cause: String = ""
var death_timer: float = 0.0
var death_vel: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group("player")
	z_index = 10
	if anim:
		anim.material = GameManager.create_hero_skin_material()
	if not GameManager.hero_skin_changed.is_connected(_on_hero_skin_changed):
		GameManager.hero_skin_changed.connect(_on_hero_skin_changed)


func _on_hero_skin_changed(_skin: String) -> void:
	if anim and anim.material is ShaderMaterial:
		(anim.material as ShaderMaterial).set_shader_parameter("skin_id", GameManager.get_hero_skin_id())


func configure_camera(width_px: int, height_px: int) -> void:
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = width_px
	cam.limit_bottom = height_px
	level_bottom_limit = float(height_px + 48)


func _draw() -> void:
	if dying:
		return
	if GameManager.has_shield:
		draw_arc(Vector2(0, -1), 17.5, 0.0, TAU, 28, Color(0.35, 0.88, 1.0, 0.72), 2.0)
	if GameManager.magnet_timer > 0.0:
		var pulse := fmod(Time.get_ticks_msec() / 1000.0 * 2.2, 1.0)
		draw_arc(Vector2(0, -1), 14.0 + pulse * 30.0, 0.0, TAU, 28, Color(1.0, 0.45, 0.55, (1.0 - pulse) * 0.45), 1.5)
	if taunt_flash > 0.0:
		var k := clampf(taunt_flash / 0.34, 0.0, 1.0)
		var r_burst := 14.0 + (1.0 - k) * 24.0
		var fc := Color(1.0, 0.24, 0.34, 0.92 * k) if taunt_panic else Color(1.0, 0.92, 0.42, 0.95 * k)
		var fc2 := Color(1.0, 0.85, 0.88, 0.72 * k) if taunt_panic else Color(1.0, 1.0, 1.0, 0.85 * k)
		draw_circle(Vector2(0, -4), 10.0 + (1.0 - k) * 14.0, Color(fc2.r, fc2.g, fc2.b, 0.35 * k))
		draw_arc(Vector2(0, -4), r_burst, 0.0, TAU, 24, fc, 2.5 * k + 0.8)
		for i in range(8):
			var ang := float(i) * (TAU / 8.0) + (0.25 if taunt_panic else 0.0)
			var p0 := Vector2(0, -4) + Vector2.RIGHT.rotated(ang) * (r_burst * 0.65)
			var p1 := Vector2(0, -4) + Vector2.RIGHT.rotated(ang) * (r_burst + 9.0 * k)
			draw_line(p0, p1, fc2, 2.0 * k + 0.6)


func _physics_process(delta: float) -> void:
	queue_redraw()
	if dying:
		_process_death_animation(delta)
		return

	if GameManager.is_intro or GameManager.level_finished or GameManager.is_game_over:
		velocity.x = move_toward(velocity.x, 0.0, GROUND_DECEL * delta)
		if not is_on_floor():
			velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
		move_and_slide()
		_update_animation(is_on_floor())
		return

	if Input.is_action_just_pressed("pause"):
		GameManager.toggle_pause()
		return
	if Input.is_action_just_pressed("restart"):
		GameManager.restart_level()
		return

	# Magnet pulls nearby oranges smoothly toward hero!
	if GameManager.magnet_timer > 0.0:
		for coin in get_tree().get_nodes_in_group("orange_coin"):
			if coin is Node2D and is_instance_valid(coin):
				var d := global_position.distance_to(coin.global_position)
				if d < 108.0 and d > 2.0:
					coin.global_position = coin.global_position.move_toward(global_position, 260.0 * delta)

	# Timers
	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)
		anim.modulate.a = 0.45 if int(invuln_timer * 18.0) % 2 == 0 else 1.0
	else:
		anim.modulate.a = 1.0

	if hurt_timer > 0.0:
		hurt_timer = maxf(0.0, hurt_timer - delta)
	if dropkick_cd > 0.0:
		dropkick_cd = maxf(0.0, dropkick_cd - delta)
	if dropkick_recoil_timer > 0.0:
		dropkick_recoil_timer = maxf(0.0, dropkick_recoil_timer - delta)
	if taunt_cd > 0.0:
		taunt_cd = maxf(0.0, taunt_cd - delta)
	if taunt_flash > 0.0:
		taunt_flash = maxf(0.0, taunt_flash - delta)
	if taunt_timer > 0.0:
		taunt_timer = maxf(0.0, taunt_timer - delta)
	anim.scale = anim.scale.lerp(Vector2.ONE, minf(1.0, delta * 14.0))

	# Purely cosmetic TAUNT on G (3 stylish variations + exclusive Last-Life panic pose!)
	var g_down := Input.is_key_pressed(KEY_G)
	var g_pressed := g_down and not g_was_down
	g_was_down = g_down
	if g_pressed and not controls_locked and taunt_cd <= 0.0 and dropkick_timer <= 0.0 and hurt_timer <= 0.0:
		if GameManager.lives == 1:
			taunt_anim = "taunt_panic"
			taunt_panic = true
			AudioManager.play_sfx("taunt", 0.82)
			_spawn_dust(global_position + Vector2(0, -4), Color(1.0, 0.30, 0.40, 0.95), 7)
		else:
			taunt_anim = "taunt_%d" % taunt_idx
			taunt_idx = (taunt_idx + 1) % 3
			taunt_panic = false
			AudioManager.play_sfx("taunt", randf_range(0.96, 1.08))
			_spawn_dust(global_position + Vector2(0, -4), Color(1.0, 0.92, 0.45, 0.95), 7)
		taunt_timer = 0.38
		taunt_cd = 0.48
		taunt_flash = 0.34
		anim.scale = Vector2(1.24, 0.82)

	if shake_strength > 0.0:
		shake_strength = maxf(0.0, shake_strength - delta * 28.0)
		cam.offset = Vector2(
			randf_range(-shake_strength, shake_strength),
			randf_range(-shake_strength, shake_strength)
		)
	else:
		cam.offset = Vector2.ZERO

	# Power-up multipliers
	var speed := BASE_SPEED * (1.42 if GameManager.speed_timer > 0.0 else 1.0)
	var max_jumps := 3 if GameManager.feather_timer > 0.0 else 2
	var jump_mult := 1.12 if GameManager.feather_timer > 0.0 else 1.0

	# Ground / coyote reset
	var on_floor := is_on_floor()
	if on_floor:
		if not was_on_floor:
			land_timer = 0.11
			is_double_jumping = false
			_spawn_dust(global_position + Vector2(0, 12), Color(0.92, 0.90, 0.80, 0.72), 4)
		coyote_timer = COYOTE_TIME
		jumps_left = max_jumps
		dropkick_used_in_air = false
		if GameManager.combo_count > 0 and velocity.y >= 0.0:
			GameManager.combo_count = 0
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	was_on_floor = on_floor
	if land_timer > 0.0:
		land_timer = maxf(0.0, land_timer - delta)
	if skid_timer > 0.0:
		skid_timer = maxf(0.0, skid_timer - delta)

	# Active flying dropkick! Recoil happens ONLY on hitting an enemy!
	if dropkick_timer > 0.0:
		dropkick_timer -= delta
		velocity.x = dropkick_dir * 345.0
		velocity.y = minf(velocity.y + GRAVITY * 0.25 * delta, 120.0)
		move_and_slide()
		dust_cooldown -= delta
		if dust_cooldown <= 0.0:
			dust_cooldown = 0.045
			_spawn_dust(global_position + Vector2(-dropkick_dir * 8.0, 2.0), Color(1.0, 0.88, 0.38, 0.92), 2)
		if is_on_wall():
			dropkick_timer = 0.0
			velocity.x = 0.0
		elif dropkick_timer <= 0.0:
			dropkick_timer = 0.0
			velocity.x *= 0.45
		_update_animation(is_on_floor())
		if global_position.y > level_bottom_limit:
			_trigger_pit_fall()
		return

	# Jump buffer (+ Crouch + Jump => DROPKICK, max 1 per airtime until touching ground!)
	var holding_down: bool = Input.is_action_pressed("ui_down") or Input.is_action_pressed("crouch") or Input.is_key_pressed(KEY_S)
	if Input.is_action_just_pressed("jump") and not controls_locked:
		if holding_down and dropkick_cd <= 0.0 and not dropkick_used_in_air and hurt_timer <= 0.0:
			dropkick_timer = 0.28
			dropkick_cd = 0.48
			dropkick_used_in_air = true
			dropkick_recoil_timer = 0.0
			dropkick_dir = -1.0 if anim.flip_h else 1.0
			velocity = Vector2(dropkick_dir * 345.0, -95.0)
			jump_buffer_timer = 0.0
			coyote_timer = 0.0
			is_double_jumping = false
			AudioManager.play_sfx("dropkick")
			add_shake(2.2)
			_spawn_dust(global_position + Vector2(-dropkick_dir * 6.0, 10.0), Color(0.45, 0.90, 1.0, 0.92), 6)
			_update_animation(false)
			return
		jump_buffer_timer = JUMP_BUFFER_TIME
	else:
		jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)

	if jump_buffer_timer > 0.0 and hurt_timer <= 0.0:
		if coyote_timer > 0.0:
			velocity.y = JUMP_VELOCITY * jump_mult
			coyote_timer = 0.0
			jump_buffer_timer = 0.0
			jumps_left = max_jumps - 1
			is_double_jumping = false
			AudioManager.play_sfx("jump")
			_spawn_dust(global_position + Vector2(0, 12), Color(0.92, 0.90, 0.80, 0.85), 5)
		elif jumps_left > 0:
			velocity.y = DOUBLE_JUMP_VELOCITY * jump_mult
			jump_buffer_timer = 0.0
			jumps_left -= 1
			is_double_jumping = true
			AudioManager.play_sfx("double_jump", 1.15 if GameManager.feather_timer > 0.0 else 1.0)
			var col_d := Color(0.65, 0.95, 1.0, 0.95) if GameManager.feather_timer > 0.0 else Color(0.45, 0.78, 1.0, 0.9)
			_spawn_dust(global_position + Vector2(0, 12), col_d, 7)

	# Variable jump height
	if Input.is_action_just_released("jump") and velocity.y < -95.0:
		velocity.y *= 0.52

	# Horizontal movement
	var direction := 0.0
	if not controls_locked and hurt_timer <= 0.0:
		direction = Input.get_axis("move_left", "move_right")
	if on_floor and direction != 0.0 and absf(velocity.x) > 85.0 and signf(direction) != signf(velocity.x):
		skid_timer = 0.14
	var accel := GROUND_ACCEL if on_floor else AIR_ACCEL
	var decel := GROUND_DECEL if on_floor else AIR_DECEL
	if direction != 0.0:
		velocity.x = move_toward(velocity.x, direction * speed, accel * delta)
		anim.flip_h = direction < 0.0
	else:
		var stop_decel := decel * 1.45 if (holding_down and on_floor) else decel
		velocity.x = move_toward(velocity.x, 0.0, stop_decel * delta)

	move_and_slide()

	if absf(velocity.x) > 85.0 and (on_floor or GameManager.speed_timer > 0.0):
		dust_cooldown -= delta
		if dust_cooldown <= 0.0:
			dust_cooldown = 0.09 if GameManager.speed_timer > 0.0 else 0.22
			var dc := Color(1.0, 0.86, 0.35, 0.75) if GameManager.speed_timer > 0.0 else Color(0.85, 0.82, 0.72, 0.6)
			_spawn_dust(global_position + Vector2(0, 12), dc, 2)

	_update_animation(on_floor)

	# Fall into pit -> defeat animation ("fall")
	if global_position.y > level_bottom_limit:
		_trigger_pit_fall()


func _update_animation(on_floor: bool) -> void:
	var panicking := GameManager.lives == 1
	if GameManager.level_finished:
		anim.position.x = 0.0
		anim.play("victory")
	elif hurt_timer > 0.0:
		anim.position.x = 0.0
		anim.play("hurt")
	elif dropkick_timer > 0.0:
		anim.position.x = 0.0
		anim.play("dropkick")
	elif dropkick_recoil_timer > 0.0 and not on_floor:
		anim.position.x = 0.0
		anim.play("dropkick_back")
	elif taunt_timer > 0.0:
		anim.position.x = randf_range(-1.6, 1.6) if taunt_panic else 0.0
		anim.play(taunt_anim)
	elif not on_floor:
		anim.position.x = 0.0
		if is_double_jumping and velocity.y < 110.0:
			anim.play("double_jump")
		elif velocity.y < 0.0:
			anim.play("jump")
		else:
			is_double_jumping = false
			anim.play("fall")
	elif land_timer > 0.0 and absf(velocity.x) < 40.0:
		anim.position.x = 0.0
		anim.play("land")
	elif skid_timer > 0.0:
		anim.position.x = 0.0
		anim.play("skid")
	elif (Input.is_action_pressed("ui_down") or Input.is_action_pressed("crouch") or Input.is_key_pressed(KEY_S)) and absf(velocity.x) < 48.0 and not controls_locked:
		anim.position.x = 0.0
		anim.play("crouch")
	elif absf(velocity.x) > 12.0:
		anim.position.x = 0.0
		if panicking:
			anim.play("panic_run")
		else:
			anim.play("dash" if GameManager.speed_timer > 0.0 else "run")
	else:
		if panicking:
			anim.position.x = randf_range(-1.2, 1.2)
			anim.play("panic_idle")
		else:
			anim.position.x = 0.0
			anim.play("idle")


func trigger_dropkick_recoil(strong: bool = true) -> void:
	dropkick_timer = 0.0
	dropkick_recoil_timer = 0.24
	velocity = Vector2(-dropkick_dir * (215.0 if strong else 155.0), -225.0 if strong else -175.0)
	jumps_left = 1
	is_double_jumping = false
	add_shake(3.4 if strong else 1.8)
	_spawn_dust(global_position + Vector2(dropkick_dir * 10.0, 4.0), Color(1.0, 0.88, 0.36, 0.96), 8 if strong else 4)


func bounce_from_stomp() -> void:
	var holding := Input.is_action_pressed("jump")
	velocity.y = STOMP_BOUNCE_HIGH if holding else STOMP_BOUNCE
	jumps_left = 2 if GameManager.feather_timer > 0.0 else 1
	add_shake(2.6)
	_spawn_dust(global_position + Vector2(0, 12), Color(1.0, 0.88, 0.45, 0.9), 6)


func bounce_from_spring() -> void:
	velocity.y = SPRING_VELOCITY
	jumps_left = 2 if GameManager.feather_timer > 0.0 else 1
	coyote_timer = 0.0
	add_shake(3.0)
	AudioManager.play_sfx("spring")
	_spawn_dust(global_position + Vector2(0, 12), Color(1.0, 0.78, 0.35, 0.95), 8)


func apply_damage(source_x: float, knock_up: float = -220.0, cause: String = "enemy") -> void:
	if dying or invuln_timer > 0.0 or GameManager.level_finished or GameManager.is_game_over:
		return
	taunt_timer = 0.0
	if cause == "enemy" and dropkick_timer > 0.0:
		trigger_dropkick_recoil(true)
		return
	if GameManager.consume_shield():
		invuln_timer = 1.25
		hurt_timer = 0.16
		var pd := -1.0 if global_position.x < source_x else 1.0
		velocity = Vector2(pd * 140.0, -180.0)
		add_shake(3.5)
		_spawn_dust(global_position, Color(0.35, 0.88, 1.0, 0.95), 14)
		return

	var zero_health := GameManager.take_health_damage(cause)
	add_shake(5.5)
	if zero_health:
		if GameManager.exe_arena_active and GameManager.lives <= 1:
			start_defeat_animation("exe_freeze", source_x)
		else:
			start_defeat_animation(cause, source_x)
	else:
		AudioManager.play_sfx("hurt")
		invuln_timer = 1.35
		hurt_timer = 0.24
		var push_dir := -1.0 if global_position.x < source_x else 1.0
		velocity = Vector2(push_dir * 160.0, knock_up)
		_spawn_dust(global_position, Color(1.0, 0.35, 0.35, 0.9), 8)


func _trigger_pit_fall() -> void:
	if dying:
		return
	# Falling into a pit immediately drains ALL health hearts!
	if GameManager.trigger_instant_health_loss("fall"):
		start_defeat_animation("fall", global_position.x)


func start_defeat_animation(cause: String, source_x: float) -> void:
	dying = true
	death_cause = cause
	death_timer = 0.0
	controls_locked = true
	col.set_deferred("disabled", true)
	anim.modulate = Color.WHITE
	anim.play("hurt")
	match cause:
		"exe_freeze":
			velocity = Vector2.ZERO
			death_vel = Vector2.ZERO
			anim.rotation = 0.0
			anim.scale = Vector2.ONE
			anim.position = Vector2(0, -5)
			anim.modulate = Color(1.0, 0.88, 0.90, 1.0)
			anim.pause()
			GameManager.exe_defeat_grab_pending = true
			_spawn_dust(global_position, Color(1.0, 0.22, 0.30, 0.9), 10)
		"fall":
			AudioManager.play_sfx("death_fall")
			death_vel = Vector2(0.0, 260.0)
			_spawn_dust(global_position, Color(0.85, 0.92, 1.0, 0.9), 10)
		"spikes":
			AudioManager.play_sfx("death_spikes")
			death_vel = Vector2(0.0, -175.0)
			_spawn_dust(global_position, Color(1.0, 0.22, 0.22, 0.95), 14)
		_:
			AudioManager.play_sfx("death_enemy")
			var kd := -1.0 if global_position.x < source_x else 1.0
			death_vel = Vector2(kd * 145.0, -290.0)
			_spawn_dust(global_position, Color(1.0, 0.84, 0.32, 0.95), 14)


func _process_death_animation(delta: float) -> void:
	death_timer += delta
	match death_cause:
		"exe_freeze":
			# Frozen right where we stood while Sonic.exe flies in to grab us!
			velocity = Vector2.ZERO
			anim.position.x = sin(death_timer * 52.0) * 1.1 if death_timer < 0.28 else 0.0
			return
		"fall":
			# Tumble downward fast with spin
			global_position.y += death_vel.y * delta
			death_vel.y = minf(death_vel.y + 420.0 * delta, 560.0)
			anim.rotation += 10.0 * delta
			anim.scale = Vector2(0.9, 1.15)
			if death_timer >= 0.85:
				_end_defeat_animation()
		"spikes":
			# Sharp upward shock jolt, crimson vibrate & slump
			if death_timer < 0.22:
				global_position.y += death_vel.y * delta
				death_vel.y += 780.0 * delta
				anim.position.x = randf_range(-3.0, 3.0)
				anim.modulate = Color(1.0, 0.25, 0.25, 1.0)
			else:
				anim.position.x = 0.0
				global_position.y += 180.0 * delta
				anim.rotation = minf(anim.rotation + 5.0 * delta, PI * 0.5)
				anim.modulate = Color(1.0, 0.35, 0.35, maxf(0.0, 1.0 - (death_timer - 0.22) * 1.1))
			if death_timer >= 1.05:
				_end_defeat_animation()
		_:
			# Classic arcade KO launch & spin!
			global_position += death_vel * delta
			death_vel.y += 760.0 * delta
			anim.rotation += 12.5 * delta
			anim.modulate = Color(1.0, 0.85, 0.85, 1.0) if int(death_timer * 18.0) % 2 == 0 else Color(1.0, 0.35, 0.35, 1.0)
			if death_timer >= 1.15:
				_end_defeat_animation()


func _end_defeat_animation() -> void:
	dying = false
	anim.rotation = 0.0
	anim.scale = Vector2.ONE
	anim.position = Vector2(0, -5)
	anim.modulate = Color.WHITE
	var respawn := GameManager.finish_defeat_animation(death_cause)
	if respawn != Vector2.ZERO:
		global_position = respawn
		velocity = Vector2.ZERO
		col.set_deferred("disabled", false)
		controls_locked = false
		invuln_timer = 1.6


func add_shake(amount: float) -> void:
	shake_strength = maxf(shake_strength, amount)


func _spawn_dust(pos: Vector2, col_val: Color, count: int) -> void:
	var parent_node := get_parent()
	if not parent_node:
		return
	for i in range(count):
		var p := ColorRect.new()
		p.color = col_val
		p.size = Vector2(3, 3)
		p.position = pos - Vector2(1.5, 1.5)
		p.z_index = 20
		parent_node.add_child(p)
		var tw := create_tween()
		var off := Vector2(randf_range(-20, 20), randf_range(-24, -4))
		tw.set_parallel(true)
		tw.tween_property(p, "position", p.position + off, 0.32)
		tw.tween_property(p, "modulate:a", 0.0, 0.32)
		tw.chain().tween_callback(p.queue_free)
