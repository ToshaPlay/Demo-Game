extends CharacterBody2D

const GunsawDataScript = preload("res://Scripts/gunsaw_data.gd")

@export var species_id: String = "experiment"
@export var patrol_left: float = 0.0
@export var patrol_right: float = 120.0
@export var max_hp: int = 0
@export var patrol_speed: float = 0.0
@export var chase_speed: float = 0.0
@export var showcase_mode: bool = false
@export var label_visible: bool = false

const GRAVITY := 820.0

@onready var sprite: Sprite2D = $Sprite
@onready var body_col: CollisionShape2D = $CollisionShape2D
@onready var hitbox: Area2D = $Hitbox
@onready var stomp_box: Area2D = $StompBox

var spec: Dictionary = {}
var state_tex: Dictionary = {}
var hp: int = 2
var eff_max_hp: int = 2
var eff_patrol: float = 46.0
var eff_chase: float = 70.0
var dir: float = 1.0
var is_dead: bool = false
var anim_state: String = "idle" # idle | alert | move | attack | death
var forced_state: String = ""   # "", "idle", "alert", "move", "attack"
var alert_timer: float = 0.0
var alert_seen: bool = false
var attack_timer: float = 0.0
var attack_cd: float = 1.2
var burst_left: int = 0
var burst_t: float = 0.0
var hurt_flash: float = 0.0
var anim_t: float = 0.0
var hop_cd: float = 1.2
var regen_t: float = 0.0
var rage_active: bool = false
var cloak_dash_t: float = 0.0
var home_pos: Vector2 = Vector2.ZERO
var projectiles: Array = [] # {p:Vector2, v:Vector2, life:float, kind:String, col:Color, r:float, grav:float, hit:bool}
var tongue_t: float = 0.0
var tongue_len: float = 0.0
var quote_text: String = ""
var quote_timer: float = 0.0
var quote_cd: float = 0.0
var quote_stage: int = 0
var quote_color: Color = Color.WHITE
var name_label: Label = null
var state_label: Label = null
var speech_box: PanelContainer = null
var speech_label: Label = null


func _ready() -> void:
	home_pos = position
	spec = GunsawDataScript.get_spec(species_id)
	eff_max_hp = max_hp if max_hp > 0 else int(spec["hp"])
	hp = eff_max_hp
	eff_patrol = patrol_speed if patrol_speed > 0.0 else float(spec["speed"])
	eff_chase = chase_speed if chase_speed > 0.0 else float(spec["chase"])
	quote_color = spec["color"]
	attack_cd = float(spec.get("atk_cd", 2.0)) * randf_range(0.45, 0.9)

	for st in GunsawDataScript.STATES:
		var p: String = GunsawDataScript.get_state_sprite_path(species_id, st)
		if ResourceLoader.exists(p):
			state_tex[st] = load(p)
	if not state_tex.has("idle"):
		var fb: String = str(spec["sprite"])
		if ResourceLoader.exists(fb):
			state_tex["idle"] = load(fb)
	_apply_state_tex("idle")

	if label_visible or showcase_mode:
		name_label = Label.new()
		name_label.text = str(spec["name"])
		name_label.scale = Vector2(0.5, 0.5)
		name_label.position = Vector2(-42, -39)
		name_label.size = Vector2(168, 22)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_font_size_override("font_size", 16)
		name_label.add_theme_color_override("font_color", quote_color)
		name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
		name_label.add_theme_constant_override("outline_size", 3)
		add_child(name_label)

		state_label = Label.new()
		state_label.text = "[IDLE]"
		state_label.scale = Vector2(0.5, 0.5)
		state_label.position = Vector2(-42, -29)
		state_label.size = Vector2(168, 18)
		state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		state_label.add_theme_font_size_override("font_size", 13)
		state_label.add_theme_color_override("font_color", Color(0.86, 0.92, 1.0, 0.96))
		state_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
		state_label.add_theme_constant_override("outline_size", 3)
		add_child(state_label)

	# Crisp dialogue speech bubble (rendered at 2x font_size & 0.5x scale so it stays razor-sharp!)
	speech_box = PanelContainer.new()
	speech_box.z_index = 25
	speech_box.scale = Vector2(0.5, 0.5)
	speech_box.position = Vector2(-62, -62 if (label_visible or showcase_mode) else -44)
	speech_box.custom_minimum_size = Vector2(248, 34)
	speech_box.size = Vector2(248, 34)
	var sbox := StyleBoxFlat.new()
	sbox.bg_color = Color(0.05, 0.06, 0.12, 0.94)
	sbox.border_width_left = 2
	sbox.border_width_top = 2
	sbox.border_width_right = 2
	sbox.border_width_bottom = 2
	sbox.border_color = quote_color
	sbox.corner_radius_top_left = 6
	sbox.corner_radius_top_right = 6
	sbox.corner_radius_bottom_right = 6
	sbox.corner_radius_bottom_left = 6
	sbox.content_margin_left = 8.0
	sbox.content_margin_top = 4.0
	sbox.content_margin_right = 8.0
	sbox.content_margin_bottom = 4.0
	speech_box.add_theme_stylebox_override("panel", sbox)
	speech_label = Label.new()
	speech_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speech_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech_label.custom_minimum_size = Vector2(228, 22)
	speech_label.add_theme_font_size_override("font_size", 15)
	speech_label.add_theme_color_override("font_color", quote_color)
	speech_box.add_child(speech_label)
	speech_box.visible = false
	add_child(speech_box)

	if showcase_mode:
		say_category("alert", 3.6)


func _apply_state_tex(st: String) -> void:
	anim_state = st
	if state_tex.has(st):
		sprite.texture = state_tex[st]
	elif state_tex.has("idle"):
		sprite.texture = state_tex["idle"]
	if state_label:
		var lbl := st.to_upper()
		if st == "alert":
			lbl = "ALERT!"
		state_label.text = "[%s]" % lbl


func set_forced_state(st: String) -> void:
	if is_dead:
		return
	forced_state = st
	if st == "attack":
		_trigger_attack(true)
	elif st == "alert":
		_apply_state_tex("alert")
		alert_timer = 0.7
		say_category("alert", 2.4)
	elif st == "move":
		_apply_state_tex("move")
	elif st == "idle":
		_apply_state_tex("idle")
		projectiles.clear()
		tongue_t = 0.0
	else:
		forced_state = ""


func say_category(cat: String, duration: float = 3.2) -> void:
	var lines: Array = spec.get(cat, [])
	if lines.is_empty():
		return
	quote_text = str(lines[randi() % lines.size()])
	quote_timer = duration
	if speech_label and speech_box:
		speech_label.text = "\"%s\"" % quote_text
		speech_box.modulate = Color(1, 1, 1, 1)
		speech_box.visible = true
	queue_redraw()


func _spawn_proj(vx: float, vy: float, kind: String, col: Color, r: float = 3.5, grav: float = 0.0) -> void:
	projectiles.append({
		"p": global_position + Vector2(dir * 16.0, -6.0),
		"v": Vector2(vx, vy),
		"life": 1.4 if showcase_mode else 2.4,
		"kind": kind,
		"col": col,
		"r": r,
		"grav": grav,
		"hit": false,
	})


func _trigger_attack(is_demo: bool = false) -> void:
	_apply_state_tex("attack")
	attack_timer = 0.42
	attack_cd = float(spec.get("atk_cd", 2.0)) * (0.68 if rage_active else 1.0)
	var d := dir
	match species_id:
		"experiment":
			_spawn_proj(d * 185.0, 0.0, "bullet", quote_color, 3.0, 0.0)
		"albino":
			_spawn_proj(d * 245.0, 0.0, "bullet", Color(1.0, 0.96, 0.85, 1.0), 3.0, 0.0)
		"orange":
			_spawn_proj(d * 135.0, -24.0, "heavy", Color(1.0, 0.72, 0.36, 1.0), 5.0, 0.0)
			_spawn_proj(d * 135.0, 22.0, "heavy", Color(1.0, 0.72, 0.36, 1.0), 5.0, 0.0)
		"milky":
			burst_left = 3
			burst_t = 0.0
		"leapy":
			if is_on_floor():
				velocity.y = -255.0
			_spawn_proj(d * 175.0, 58.0, "bullet", quote_color, 3.2, 0.0)
		"chompy":
			_spawn_proj(d * 130.0, -145.0, "bubble", Color(0.55, 0.78, 1.0, 1.0), 4.6, 360.0)
			if not is_demo and not showcase_mode:
				velocity.x = d * 125.0
		"roza":
			_spawn_proj(d * 175.0, 0.0, "frost", Color(0.58, 0.96, 1.0, 1.0), 4.2, 0.0)
		"voyager":
			cloak_dash_t = 0.5
			_spawn_proj(d * 215.0, 0.0, "shadow", Color(0.90, 0.36, 0.88, 1.0), 4.2, 0.0)
			if not is_demo and not showcase_mode:
				global_position.x = clampf(global_position.x + d * 42.0, patrol_left + 8.0, patrol_right - 8.0)
		"baron":
			_spawn_proj(d * 155.0, -48.0, "heavy", Color(1.0, 0.82, 0.28, 1.0), 4.0, 0.0)
			_spawn_proj(d * 175.0, 0.0, "heavy", Color(1.0, 0.32, 0.26, 1.0), 4.5, 0.0)
			_spawn_proj(d * 155.0, 48.0, "heavy", Color(1.0, 0.82, 0.28, 1.0), 4.0, 0.0)
		"chik":
			velocity.y = -215.0
			_spawn_proj(d * 175.0, 20.0, "bullet", quote_color, 3.0, 0.0)
			_spawn_proj(d * 155.0, 62.0, "bullet", quote_color, 3.0, 0.0)
		"crystal":
			tongue_t = 0.48
			tongue_len = 0.0
		"velvet":
			_spawn_proj(d * 150.0, -65.0, "web", Color(0.95, 0.97, 1.0, 1.0), 5.5, 220.0)
		"icke":
			if is_on_floor():
				velocity.y = -265.0
			_spawn_proj(d * (225.0 if rage_active else 190.0), 0.0, "kick", Color(1.0, 0.46, 0.36, 1.0), 4.8, 0.0)
			if not is_demo and not showcase_mode:
				velocity.x = d * (155.0 if rage_active else 115.0)
		"shelly":
			_spawn_proj(d * 120.0, -170.0, "acid", Color(0.737, 1.0, 0.0, 1.0), 5.2, 420.0)
		"dune":
			if is_on_floor():
				velocity.y = -210.0
			burst_left = 2
			burst_t = 0.0
		_:
			_spawn_proj(d * 185.0, 0.0, "bullet", quote_color, 3.0, 0.0)
	if not is_demo and randf() < 0.55 and quote_cd <= 0.0:
		say_category("spot", 2.0)
		quote_cd = 3.2


func _update_projectiles(delta: float, hero: Node2D) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var pr: Dictionary = projectiles[i]
		pr["life"] = float(pr["life"]) - delta
		pr["v"] = (pr["v"] as Vector2) + Vector2(0.0, float(pr["grav"]) * delta)
		pr["p"] = (pr["p"] as Vector2) + (pr["v"] as Vector2) * delta
		if float(pr["life"]) <= 0.0:
			# Shelly acid splits on expire into 2 tiny globs!
			if pr["kind"] == "acid":
				var pos: Vector2 = pr["p"]
				for sx in [-58.0, 58.0]:
					projectiles.append({
						"p": pos, "v": Vector2(sx, -110.0), "life": 0.65,
						"kind": "acid_mini", "col": pr["col"], "r": 2.6, "grav": 360.0, "hit": false,
					})
			projectiles.remove_at(i)
			continue
		if not showcase_mode and hero and not GameManager.level_finished and not GameManager.is_game_over:
			var dist: float = (pr["p"] as Vector2).distance_to(hero.global_position)
			if dist < float(pr["r"]) + 10.0:
				var k: String = str(pr["kind"])
				if k == "frost" or k == "web":
					# Slow effect via temporary velocity damp (safe, readable!)
					hero.velocity.x *= 0.35
				if hero.has_method("apply_damage"):
					hero.apply_damage((pr["p"] as Vector2).x, -185.0, "enemy")
				projectiles.remove_at(i)


func _physics_process(delta: float) -> void:
	anim_t += delta
	if quote_timer > 0.0:
		quote_timer -= delta
		if speech_box:
			speech_box.modulate.a = clampf(quote_timer / 0.45, 0.0, 1.0)
			if quote_timer <= 0.0:
				speech_box.visible = false
	elif showcase_mode and anim_t > 2.5 and quote_cd <= 0.0 and not is_dead:
		say_category("spot" if randf() < 0.5 else "alert", 3.0)
		quote_cd = 4.2
	if quote_cd > 0.0:
		quote_cd -= delta
	if hurt_flash > 0.0:
		hurt_flash = maxf(0.0, hurt_flash - delta)
	if cloak_dash_t > 0.0:
		cloak_dash_t = maxf(0.0, cloak_dash_t - delta)

	var hero := get_tree().get_first_node_in_group("player") as Node2D
	_update_projectiles(delta, hero)

	# Burst multi-shot queue (Milky 3-burst / Dune 2-burst)
	if burst_left > 0 and not is_dead:
		burst_t -= delta
		if burst_t <= 0.0:
			burst_left -= 1
			burst_t = 0.14
			_spawn_proj(dir * 205.0, 0.0, "bullet", quote_color, 3.0, 0.0)

	# Crystal extendable sticky tongue
	if tongue_t > 0.0 and not is_dead:
		tongue_t -= delta
		var prog := 1.0 - absf(tongue_t / 0.24 - 1.0)
		tongue_len = clampf(prog, 0.0, 1.0) * 116.0
		if not showcase_mode and hero and tongue_len > 28.0:
			var tip := global_position + Vector2(dir * tongue_len, -6.0)
			if tip.distance_to(hero.global_position) < 18.0:
				hero.velocity.x = -dir * 240.0
				hero.velocity.y = -135.0
				tongue_t = 0.0
	else:
		tongue_len = 0.0

	if is_dead:
		_apply_state_tex("death")
		velocity.y += GRAVITY * delta
		move_and_slide()
		queue_redraw()
		return

	var trait_id: String = str(spec["trait"])
	if trait_id == "regen" and hp < eff_max_hp:
		regen_t += delta
		if regen_t > 5.0:
			regen_t = 0.0
			hp = mini(eff_max_hp, hp + 1)

	# Gravity & glide
	if not is_on_floor():
		var g_mult := 0.48 if (trait_id == "glide" and velocity.y > 0.0) else 1.0
		velocity.y += GRAVITY * g_mult * delta

	var speed := 0.0
	var notice_r := float(spec.get("notice", 165.0))
	var atk_r := float(spec.get("atk_range", 175.0))
	var next_state := "idle"

	if forced_state != "":
		next_state = forced_state
		if forced_state == "attack":
			attack_cd -= delta
			if attack_cd <= 0.0:
				_trigger_attack(true)
				attack_cd = 1.35
		elif forced_state == "move":
			if not showcase_mode:
				speed = eff_patrol
			sprite.position.y = -2.0 + sin(anim_t * 12.0) * 1.4
		elif forced_state == "alert":
			sprite.position.y = -2.0 - absf(sin(anim_t * 7.0)) * 2.0
		else:
			sprite.position.y = -2.0 + sin(anim_t * 3.5) * 0.5
	elif attack_timer > 0.0:
		attack_timer -= delta
		next_state = "attack"
		sprite.position.y = -2.0
	elif alert_timer > 0.0:
		alert_timer -= delta
		next_state = "alert"
		sprite.position.y = -3.5
	elif showcase_mode:
		# Live showcase cycle: smoothly rotates through IDLE -> ALERT -> MOVE -> ATTACK!
		if hero:
			dir = 1.0 if hero.global_position.x >= global_position.x else -1.0
			var dist := absf(hero.global_position.x - global_position.x)
			attack_cd -= delta
			if dist < 96.0 and attack_cd <= 0.0:
				_trigger_attack(true)
				attack_cd = float(spec.get("atk_cd", 2.1))
				next_state = "attack"
			elif dist < 130.0 and not alert_seen:
				alert_seen = true
				alert_timer = 0.65
				say_category("alert", 2.2)
				next_state = "alert"
			elif dist >= 165.0:
				alert_seen = false
				next_state = "idle"
			else:
				next_state = "move" if fmod(anim_t, 4.0) > 1.8 else "idle"
		sprite.position.y = -2.0 + sin(anim_t * (10.0 if next_state == "move" else 4.0)) * (1.2 if next_state == "move" else 0.6)
	else:
		speed = eff_patrol
		next_state = "move"
		if hero and not GameManager.level_finished and not GameManager.is_game_over:
			var dx := hero.global_position.x - global_position.x
			var dy := absf(hero.global_position.y - global_position.y)
			var dist := absf(dx)
			if dist < notice_r and dy < 72.0:
				dir = 1.0 if dx >= 0.0 else -1.0
				if not alert_seen:
					alert_seen = true
					alert_timer = 0.42
					say_category("alert", 2.0)
					_apply_state_tex("alert")
					velocity.x = 0.0
					move_and_slide()
					queue_redraw()
					return
				speed = eff_chase * (1.35 if rage_active else 1.0)
				attack_cd -= delta
				if dist < atk_r and dy < 68.0 and attack_cd <= 0.0:
					_trigger_attack(false)
					next_state = "attack"
			elif dist > notice_r + 50.0:
				alert_seen = false
		if global_position.x <= patrol_left:
			dir = 1.0
		elif global_position.x >= patrol_right:
			dir = -1.0
		hop_cd -= delta
		if (trait_id == "leap" or trait_id == "glide" or (trait_id == "rage" and rage_active)) and is_on_floor() and hop_cd <= 0.0:
			velocity.y = -245.0 if trait_id == "leap" else -205.0
			hop_cd = 1.5 if trait_id == "leap" else 1.9
		sprite.position.y = -2.0 + sin(anim_t * 10.0) * 1.1

	_apply_state_tex(next_state)

	# Visual tint & cloak shimmer
	var mod := Color.WHITE
	if hurt_flash > 0.0:
		mod = Color(1.0, 0.32, 0.32, 1.0)
	elif trait_id == "rage" and rage_active:
		mod = Color(1.0, 0.58, 0.50, 1.0)
	elif trait_id == "frost":
		mod = Color(0.86, 0.98, 1.0, 1.0)
	if trait_id == "cloak":
		mod.a = 0.22 if cloak_dash_t > 0.0 else (0.48 + 0.42 * (0.5 + 0.5 * sin(anim_t * 3.1)))
	sprite.modulate = mod

	if not showcase_mode:
		velocity.x = 0.0 if (next_state == "attack" and attack_timer > 0.28 and species_id != "icke" and species_id != "chompy") else dir * speed
	else:
		velocity.x = 0.0
	sprite.flip_h = dir < 0.0
	move_and_slide()
	if not showcase_mode and is_on_wall():
		dir = -dir
	queue_redraw()


func _draw() -> void:
	# Speech bubble pointer tail toward enemy head
	if speech_box and speech_box.visible:
		var ty_top: float = speech_box.position.y + speech_box.size.y * speech_box.scale.y - 1.0
		var tail_pts := PackedVector2Array([Vector2(-4, ty_top), Vector2(4, ty_top), Vector2(0, ty_top + 6.0)])
		draw_colored_polygon(tail_pts, Color(0.05, 0.06, 0.12, speech_box.modulate.a * 0.94))
		draw_line(tail_pts[0], tail_pts[2], Color(quote_color.r, quote_color.g, quote_color.b, speech_box.modulate.a), 1.0)
		draw_line(tail_pts[1], tail_pts[2], Color(quote_color.r, quote_color.g, quote_color.b, speech_box.modulate.a), 1.0)

	# HP bar
	if not is_dead and eff_max_hp > 1:
		var bw := 24.0
		var x0 := -bw * 0.5
		var y0 := -23.0
		draw_rect(Rect2(x0 - 1, y0 - 1, bw + 2, 4), Color(0.05, 0.04, 0.08, 0.85))
		draw_rect(Rect2(x0, y0, bw * clampf(float(hp) / float(eff_max_hp), 0.0, 1.0), 2), quote_color)

	# Crystal extendable sticky tongue
	if tongue_len > 2.0:
		var end_pt := Vector2(dir * tongue_len, -6.0)
		draw_line(Vector2(dir * 8.0, -6.0), end_pt, Color(1.0, 0.42, 0.72, 0.96), 4.0)
		draw_circle(end_pt, 4.5, Color(1.0, 0.72, 0.86, 1.0))

	# Projectiles rendered in local space
	for pr in projectiles:
		var lp: Vector2 = (pr["p"] as Vector2) - global_position
		var col: Color = pr["col"]
		var r: float = float(pr["r"])
		var k: String = str(pr["kind"])
		if k == "web":
			draw_circle(lp, r, Color(0.95, 0.97, 1.0, 0.35))
			draw_line(lp + Vector2(-r, -r), lp + Vector2(r, r), col, 1.2)
			draw_line(lp + Vector2(r, -r), lp + Vector2(-r, r), col, 1.2)
		elif k == "frost":
			draw_circle(lp, r + 1.5, Color(0.45, 0.90, 1.0, 0.35))
			draw_rect(Rect2(lp.x - r, lp.y - r, r * 2, r * 2), col)
		elif k == "shadow":
			draw_circle(lp, r + 1.5, Color(0.45, 0.12, 0.42, 0.5))
			draw_circle(lp, r, col)
		elif k == "bubble":
			draw_circle(lp, r, Color(col.r, col.g, col.b, 0.42))
			draw_arc(lp, r, 0.0, TAU, 12, Color.WHITE, 1.2)
		else:
			draw_circle(lp, r + 1.2, Color(col.r, col.g, col.b, 0.32))
			draw_circle(lp, r, col)


func _on_stomp_box_body_entered(body: Node2D) -> void:
	if is_dead or not body.is_in_group("player"):
		return
	var hero := body as CharacterBody2D
	if float(hero.get("dropkick_timer")) > 0.0:
		if hero.has_method("trigger_dropkick_recoil"):
			hero.trigger_dropkick_recoil(true)
		take_hit(2 if str(spec["trait"]) != "armor" else 1)
		return
	if hero.velocity.y >= -10.0 and hero.global_position.y < global_position.y + 4.0:
		hero.bounce_from_stomp()
		take_hit(1)


func _on_hitbox_body_entered(body: Node2D) -> void:
	if is_dead or not body.is_in_group("player"):
		return
	var hero := body as CharacterBody2D
	if float(hero.get("dropkick_timer")) > 0.0:
		if hero.has_method("trigger_dropkick_recoil"):
			hero.trigger_dropkick_recoil(true)
		take_hit(2 if str(spec["trait"]) != "armor" else 1)
		return
	if hero.velocity.y > 15.0 and hero.global_position.y < global_position.y - 2.0:
		return
	if showcase_mode:
		_trigger_attack(true)
		return
	if hero.has_method("apply_damage"):
		var kb := -285.0 if (species_id == "baron" or species_id == "icke") else -220.0
		hero.apply_damage(global_position.x, kb, "enemy")


func take_hit(dmg: int = 1) -> void:
	hp -= dmg
	hurt_flash = 0.24
	if str(spec["trait"]) == "rage" and hp > 0:
		rage_active = true
	if hp <= 0:
		_die()
	else:
		AudioManager.play_sfx("stomp", 1.2)
		say_category("reload", 2.0)
		quote_cd = 2.4
		if not showcase_mode:
			velocity.x = -dir * 48.0


func _die() -> void:
	is_dead = true
	forced_state = ""
	projectiles.clear()
	tongue_t = 0.0
	_apply_state_tex("death")
	say_category("death", 2.8)
	GameManager.combo_count += 1
	var pts := (120 + eff_max_hp * 40) * GameManager.combo_count
	GameManager.add_score(pts)
	AudioManager.play_sfx("stomp", minf(1.6, 0.95 + GameManager.combo_count * 0.12))
	hitbox.set_deferred("monitoring", false)
	stomp_box.set_deferred("monitoring", false)
	body_col.set_deferred("disabled", true)
	velocity = Vector2(dir * 45.0, -135.0)
	var tw := create_tween()
	tw.tween_interval(1.15)
	tw.tween_property(self, "modulate:a", 0.0, 0.45)
	tw.tween_callback(queue_free)
