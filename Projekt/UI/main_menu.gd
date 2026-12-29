extends Control

@onready var btn_play: Button = $Center/Panel/VBox/BtnPlay
@onready var btn_levels: Button = $Center/Panel/VBox/BtnLevels
@onready var btn_sound: Button = $Center/Panel/VBox/BtnSound
@onready var btn_skin: Button = $Center/Panel/VBox/BtnSkin
@onready var btn_bonus: Button = $Center/Panel/VBox/BtnBonus
@onready var btn_survival: Button = $Center/Panel/VBox/BtnSurvival
@onready var btn_quit: Button = $Center/Panel/VBox/BtnQuit
@onready var hero_icon: TextureRect = $Center/Panel/VBox/Header/HeroIcon
@onready var orange_icon: TextureRect = $Center/Panel/VBox/Header/OrangeIcon
@onready var progress_label: Label = $Center/Panel/VBox/ProgressLabel

var t: float = 0.0


func _ready() -> void:
	AudioManager.play_bgm("menu")
	_refresh_sound_text()
	if hero_icon:
		hero_icon.material = GameManager.create_hero_skin_material()
	_refresh_skin_text()
	var stars := GameManager.total_stars_earned()
	progress_label.text = "Уровни: %d/%d  •  Звёзды: %d/%d  •  Апельсины: %d/%d  •  Концовки: %d/3" % [
		GameManager.unlocked_level,
		GameManager.LEVELS.size(),
		stars,
		GameManager.LEVELS.size() * 3,
		GameManager.total_best_oranges(),
		GameManager.TOTAL_GAME_ORANGES,
		GameManager.total_endings_unlocked(),
	]
	btn_play.grab_focus()


func _process(delta: float) -> void:
	t += delta
	if hero_icon:
		hero_icon.position.y = sin(t * 3.0) * 4.0
	if orange_icon:
		orange_icon.rotation = sin(t * 2.2) * 0.14


func _refresh_sound_text() -> void:
	btn_sound.text = "Звук: ВЫКЛ" if AudioManager.muted else "Звук: ВКЛ"


func _refresh_skin_text() -> void:
	if btn_skin:
		btn_skin.text = "Скин: %s" % GameManager.get_hero_skin_label()
	if hero_icon and hero_icon.material is ShaderMaterial:
		(hero_icon.material as ShaderMaterial).set_shader_parameter("skin_id", GameManager.get_hero_skin_id())


func _on_skin_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.cycle_hero_skin()
	_refresh_skin_text()


func _on_play_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.start_level(1, true)


func _on_levels_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.go_to_level_select()


func _on_sound_pressed() -> void:
	AudioManager.toggle_mute()
	AudioManager.play_sfx("click")
	_refresh_sound_text()


func _on_intro_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.go_to_intro()


func _on_bonus_pressed() -> void:
	AudioManager.play_sfx("click")
	get_tree().change_scene_to_file("res://UI/bonus_screen.tscn")


func _on_survival_pressed() -> void:
	AudioManager.play_sfx("click")
	get_tree().change_scene_to_file("res://UI/survival.tscn")


func _on_dev_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.go_to_dev_room()


func _on_quit_pressed() -> void:
	AudioManager.play_sfx("click")
	get_tree().quit()
