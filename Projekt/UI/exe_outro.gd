extends Control

@onready var exe_sprite: TextureRect = $ExeSprite
@onready var hero_sprite: TextureRect = $HeroSprite
@onready var title_lbl: Label = $Title
@onready var dlg: Label = $Dialogue/Label
@onready var bg: ColorRect = $BG

var hero_victory_frames: Array[Texture2D] = [
	preload("res://Assets/Sprites/hero_victory_0.png"),
	preload("res://Assets/Sprites/hero_victory_1.png"),
]
var taunt_frames: Array[Texture2D] = [
	preload("res://Assets/Sprites/exe_grin_0.png"),
	preload("res://Assets/Sprites/exe_grin_1.png"),
	preload("res://Assets/Sprites/exe_laugh_0.png"),
	preload("res://Assets/Sprites/exe_laugh_1.png"),
]
var t: float = 0.0
var is_hm: bool = false


func _ready() -> void:
	is_hm = GameManager.exe_hardmode
	if hero_sprite:
		hero_sprite.material = GameManager.create_hero_skin_material()
	AudioManager.play_bgm("ending_good")
	if is_hm:
		if bg:
			bg.color = Color(0.14, 0.10, 0.22, 1.0)
		if title_lbl:
			title_lbl.text = "БОГ ПУСТОТЫ ПОВЕРЖЕН!"
			title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.32, 1.0))
		dlg.text = "SONIC.EXE (РЕЖИМ БОГА) — ПОБЕЖДЁН!\n«Невозможно... мой золотой сигил рассыпался...\nВы покорили главное испытание игры!»"
	else:
		dlg.text = "SONIC.EXE:\n«...Хех. Неплохо, смертный. Ты победил меня!\nНо помни: я всегда буду ждать за левой стеной...»"


func _process(delta: float) -> void:
	t += delta
	exe_sprite.texture = taunt_frames[int(t * (14.0 if is_hm else 10.0)) % taunt_frames.size()]
	if is_hm:
		exe_sprite.modulate = Color(1.0, 0.84, 0.36, maxf(0.0, 1.0 - t * 0.42))
		exe_sprite.position.y = 210.0 - t * 18.0
	else:
		exe_sprite.modulate.a = maxf(0.15, 1.0 - t * 0.14)
	if hero_sprite:
		hero_sprite.texture = hero_victory_frames[int(t * 6.0) % hero_victory_frames.size()]


func _on_finish_pressed() -> void:
	AudioManager.play_sfx("click")
	if GameManager.return_to_dev:
		GameManager.go_to_dev_room()
	else:
		GameManager.go_to_menu()
