extends Control

@onready var timer_label: Label = $CenterUI/TimerLabel
@onready var btn_continue: Button = $CenterUI/Buttons/BtnContinue
@onready var btn_give_up: Button = $CenterUI/Buttons/BtnGiveUp
@onready var hero_anim: AnimatedSprite2D = $SpotlightStage/HeroSit
@onready var lamp_pivot: Node2D = $SpotlightStage/LampPivot
@onready var light_cone: Polygon2D = $SpotlightStage/LampPivot/LightCone
@onready var floor_glow: Polygon2D = $SpotlightStage/FloorGlow

var time_left: float = 10.0
var last_sec: int = 10
var t: float = 0.0
var shutting_down: bool = false
var shutdown_t: float = 0.0


func _ready() -> void:
	AudioManager.play_bgm("continue")
	hero_anim.play("sit")
	btn_continue.grab_focus()


func _process(delta: float) -> void:
	t += delta
	# Gentle pendulum swing on the hanging lamp!
	lamp_pivot.rotation = sin(t * 1.15) * 0.085
	var flicker := 0.88 + sin(t * 19.0) * 0.05 + sin(t * 7.3) * 0.04
	if shutting_down:
		shutdown_t += delta
		var fade := maxf(0.0, 1.0 - shutdown_t * 2.2)
		light_cone.color.a = 0.22 * fade
		floor_glow.color.a = 0.28 * fade
		hero_anim.modulate = Color(fade, fade, fade, 1.0)
		if shutdown_t >= 0.72:
			GameManager.go_to_game_over()
		return

	light_cone.color.a = 0.22 * flicker
	floor_glow.color.a = 0.28 * flicker
	time_left = maxf(0.0, time_left - delta)
	var cur_sec := int(ceil(time_left))
	timer_label.text = str(cur_sec)
	if cur_sec < last_sec and cur_sec > 0:
		last_sec = cur_sec
		AudioManager.play_sfx("tick")
		var tw := create_tween()
		timer_label.scale = Vector2(1.22, 1.22)
		tw.tween_property(timer_label, "scale", Vector2.ONE, 0.18)
	if time_left <= 0.0:
		_start_shutdown()


func _unhandled_input(event: InputEvent) -> void:
	if shutting_down:
		return
	if event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
		_on_continue_pressed()


func _on_continue_pressed() -> void:
	if shutting_down:
		return
	AudioManager.play_sfx("continue_yes")
	GameManager.continue_game()


func _on_give_up_pressed() -> void:
	if shutting_down:
		return
	_start_shutdown()


func _start_shutdown() -> void:
	shutting_down = true
	shutdown_t = 0.0
	AudioManager.stop_bgm()
	AudioManager.play_sfx("lamp_off")
	btn_continue.disabled = true
	btn_give_up.disabled = true
