extends Control

const LINES := [
	"???:\n«Привет... Ты не должен был идти налево.»",
	"SONIC.EXE:\n«Хочешь поиграть? Здесь правила диктую Я!»",
	"ПОДСКАЗКА:\n«Атаковать можно ТОЛЬКО когда он смеётся!»",
]

@onready var title_pic: TextureRect = $TitlePic
@onready var cloud_bg: TextureRect = $CloudBG
@onready var twitch_pic: TextureRect = $TwitchPic
@onready var dlg_label: Label = $Dialogue/Label
@onready var flash_rect: ColorRect = $FlashRect
@onready var hard_btn: Button = $BtnHardmode

var twitch_frames: Array[Texture2D] = [
	preload("res://Assets/Sprites/exe_twitch_0.png"),
	preload("res://Assets/Sprites/exe_twitch_1.png"),
	preload("res://Assets/Sprites/exe_twitch_2.png"),
]

var elapsed: float = 0.0
var line_idx: int = 0
var char_pos: float = 0.0
var hold_t: float = 0.0
var flash_a: float = 0.0
var reveal_done: bool = false
var done: bool = false


func _ready() -> void:
	dlg_label.text = ""
	cloud_bg.visible = false
	twitch_pic.visible = false
	title_pic.visible = true
	_refresh_hardmode_btn()
	AudioManager.play_sfx("exe_teleport")


func _refresh_hardmode_btn() -> void:
	if not hard_btn:
		return
	if GameManager.exe_hardmode:
		hard_btn.text = "ХАРДМОД: ВКЛ (10 HP • ФАЗА 3)"
		hard_btn.add_theme_color_override("font_color", Color(1.0, 0.80, 0.28, 1.0))
	else:
		hard_btn.text = "ХАРДМОД: ВЫКЛ (6 HP)"
		hard_btn.add_theme_color_override("font_color", Color(0.86, 0.88, 0.96, 1.0))


func _on_hardmode_toggled() -> void:
	GameManager.exe_hardmode = not GameManager.exe_hardmode
	AudioManager.play_sfx("exe_static" if GameManager.exe_hardmode else "click")
	_refresh_hardmode_btn()


func _process(delta: float) -> void:
	if done:
		return
	elapsed += delta
	if flash_a > 0.0:
		flash_a = maxf(0.0, flash_a - delta * 2.6)
	flash_rect.color = Color(1.0, 0.14, 0.18, flash_a * 0.72)

	if not reveal_done and elapsed >= 1.9:
		reveal_done = true
		title_pic.visible = false
		cloud_bg.visible = true
		twitch_pic.visible = true
		flash_a = 1.0
		AudioManager.play_sfx("lightning")
		AudioManager.play_sfx("exe_laugh")
		AudioManager.play_bgm("exe_fail")

	if reveal_done:
		var idx := int(elapsed * 8.0) % twitch_frames.size()
		twitch_pic.texture = twitch_frames[idx]
		twitch_pic.position.x = 392.0 + randf_range(-4.0, 4.0)
		twitch_pic.position.y = 70.0 + randf_range(-3.0, 3.0)

	if line_idx < LINES.size():
		var txt: String = LINES[line_idx]
		if char_pos < float(txt.length()):
			var prev := int(char_pos)
			char_pos += delta * 28.0
			var cur := mini(txt.length(), int(char_pos))
			dlg_label.text = txt.substr(0, cur)
			if cur > prev and cur % 3 == 0:
				AudioManager.play_sfx("text_blip", 0.58 if line_idx < 2 else 1.0, -10.0)
		else:
			hold_t += delta
			if hold_t >= 1.45:
				hold_t = 0.0
				char_pos = 0.0
				line_idx += 1
				if line_idx == 1:
					flash_a = 0.65
					AudioManager.play_sfx("exe_teleport")
	else:
		_start_battle()


func _unhandled_input(event: InputEvent) -> void:
	if done:
		return
	if event.is_action_pressed("jump") or event.is_action_pressed("pause") or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		_start_battle()
	elif event is InputEventMouseButton and event.pressed:
		_start_battle()


func _start_battle() -> void:
	if done:
		return
	done = true
	AudioManager.play_sfx("lightning")
	GameManager.go_to_exe_arena()
