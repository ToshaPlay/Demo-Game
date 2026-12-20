extends Control

@onready var twitch_pic: TextureRect = $TwitchPic
@onready var title_lbl: Label = $Title
@onready var sub_lbl: Label = $Sub
@onready var bg: ColorRect = $BG
@onready var video_overlay: Control = $VideoOverlay
@onready var video_player: VideoStreamPlayer = $VideoOverlay/VideoPlayer

var frames: Array[Texture2D] = [
	preload("res://Assets/Sprites/exe_twitch_0.png"),
	preload("res://Assets/Sprites/exe_twitch_1.png"),
	preload("res://Assets/Sprites/exe_twitch_2.png"),
]
var t: float = 0.0
var is_god_death: bool = false
var showing_video: bool = false


func _ready() -> void:
	is_god_death = GameManager.exe_god_death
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

	if video_overlay and video_player and video_player.stream != null:
		showing_video = true
		video_overlay.visible = true
		AudioManager.stop_bgm()
		AudioManager.stop_all_sfx()
		video_player.finished.connect(_on_skip_video)
		video_player.play()
	else:
		_show_gameover_screen()


func _show_gameover_screen() -> void:
	showing_video = false
	if video_overlay:
		video_overlay.visible = false
	AudioManager.play_bgm("exe_fail")
	AudioManager.play_sfx("exe_laugh", 0.72 if is_god_death else 1.0)


func _on_skip_video() -> void:
	if not showing_video:
		return
	if video_player:
		video_player.stop()
	_show_gameover_screen()


func _unhandled_input(event: InputEvent) -> void:
	if showing_video and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER]:
			_on_skip_video()


func _process(delta: float) -> void:
	if showing_video:
		return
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
