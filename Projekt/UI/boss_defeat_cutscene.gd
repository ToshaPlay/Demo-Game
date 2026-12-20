extends Control

const LINES := [
	"РЫЦАРЬ-КАПИТАН:\n«Глупец! Я не украл Апельсин — я пытался УДЕРЖАТЬ Печать!»",
	"РЫЦАРЬ-КАПИТАН:\n«Теперь Разлом Гансо открыт... и Барон идёт за тобой!»",
]

@onready var dialogue: Label = $DialoguePanel/Label
@onready var boss_sprite: TextureRect = $BossSprite
@onready var hero_sprite: TextureRect = $HeroSprite
@onready var orange_sprite: TextureRect = $OrangeSprite
@onready var flash_rect: ColorRect = $FlashRect

var elapsed: float = 0.0
var line_idx: int = 0
var char_pos: float = 0.0
var hold_t: float = 0.0
var flash_a: float = 0.85
var laugh_played: bool = false
var done: bool = false


func _ready() -> void:
	AudioManager.play_bgm("boss_fail")
	AudioManager.play_sfx("lightning")
	dialogue.text = ""


func _process(delta: float) -> void:
	if done:
		return
	elapsed += delta
	if flash_a > 0.0:
		flash_a = maxf(0.0, flash_a - delta * 2.4)
	flash_rect.color = Color(1.0, 0.25, 0.25, flash_a * 0.55)

	if not laugh_played and elapsed >= 0.45:
		laugh_played = true
		AudioManager.play_sfx("boss_laugh")

	boss_sprite.position.y = 148.0 + sin(elapsed * 4.5) * 6.0
	orange_sprite.position.y = 170.0 + sin(elapsed * 2.6) * 8.0
	hero_sprite.position.y = 358.0 + sin(elapsed * 1.8) * 2.0

	if line_idx < LINES.size():
		var txt: String = LINES[line_idx]
		if char_pos < float(txt.length()):
			var prev := int(char_pos)
			char_pos += delta * 30.0
			var cur := mini(txt.length(), int(char_pos))
			dialogue.text = txt.substr(0, cur)
			if cur > prev and cur % 3 == 0:
				AudioManager.play_sfx("text_blip", 0.65, -10.0)
		else:
			hold_t += delta
			if hold_t >= 1.65:
				hold_t = 0.0
				char_pos = 0.0
				line_idx += 1
				if line_idx == 1:
					flash_a = 0.65
					AudioManager.play_sfx("lightning")
	else:
		_finish()


func _unhandled_input(event: InputEvent) -> void:
	if done:
		return
	if event.is_action_pressed("jump") or event.is_action_pressed("pause") or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		_finish()
	elif event is InputEventMouseButton and event.pressed:
		_finish()


func _finish() -> void:
	if done:
		return
	done = true
	if GameManager.return_to_dev:
		GameManager.go_to_dev_room()
	else:
		GameManager.go_to_continue_screen()
