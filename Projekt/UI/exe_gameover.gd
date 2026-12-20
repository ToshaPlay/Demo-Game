extends Control

@onready var twitch_pic: TextureRect = $TwitchPic
@onready var title_lbl: Label = $Title
@onready var sub_lbl: Label = $Sub
@onready var bg: ColorRect = $BG

var frames: Array[Texture2D] = [
	preload("res://Assets/Sprites/exe_twitch_0.png"),
	preload("res://Assets/Sprites/exe_twitch_1.png"),
	preload("res://Assets/Sprites/exe_twitch_2.png"),
]
var t: float = 0.0
var is_god_death: bool = false


func _ready() -> void:
	is_god_death = GameManager.exe_god_death
	AudioManager.play_bgm("exe_fail")
	AudioManager.play_sfx("exe_laugh", 0.72 if is_god_death else 1.0)
	if is_god_death:
		if bg:
			bg.color = Color(0.06, 0.02, 0.09, 1.0)
		if title_lbl:
			title_lbl.text = "СУД БОГА"
			title_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.30, 1.0))
		if sub_lbl:
			sub_lbl.text = "«ПУСТОТА ПОГЛОТИЛА ТЕБЯ, СМЕРТНЫЙ...»"
			sub_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42, 1.0))
		twitch_pic.modulate = Color(1.0, 0.82, 0.48, 1.0)


func _process(delta: float) -> void:
	t += delta
	twitch_pic.texture = frames[int(t * (10.0 if is_god_death else 7.0)) % frames.size()]
	var jx := 8.0 if is_god_death else 5.0
	var jy := 5.0 if is_god_death else 3.0
	twitch_pic.position.x = 396.0 + randf_range(-jx, jx)
	twitch_pic.position.y = 104.0 + randf_range(-jy, jy)


func _on_retry_pressed() -> void:
	AudioManager.play_sfx("exe_teleport")
	GameManager.go_to_exe_arena()


func _on_menu_pressed() -> void:
	AudioManager.play_sfx("click")
	if GameManager.return_to_dev:
		GameManager.go_to_dev_room()
	else:
		GameManager.go_to_menu()
