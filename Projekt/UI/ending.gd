extends Control

@onready var bg_rect: ColorRect = $BG
@onready var title_label: Label = $Title
@onready var badge_label: Label = $Badge
@onready var story_label: Label = $StoryPanel/Label
@onready var tree_sprite: TextureRect = $TreeSprite
@onready var hero_sprite: TextureRect = $HeroSprite
@onready var crown_sprite: TextureRect = $CrownSprite
@onready var boss_sprite: TextureRect = $BossSprite
@onready var orange_sprite: TextureRect = $OrangeSprite

var hero_idle_frames: Array[Texture2D] = [
	preload("res://Assets/Sprites/hero_idle_0.png"),
	preload("res://Assets/Sprites/hero_idle_1.png"),
	preload("res://Assets/Sprites/hero_idle_2.png"),
	preload("res://Assets/Sprites/hero_idle_3.png"),
]
var hero_victory_frames: Array[Texture2D] = [
	preload("res://Assets/Sprites/hero_victory_0.png"),
	preload("res://Assets/Sprites/hero_victory_1.png"),
]
var ending_id: String = "normal"
var t: float = 0.0
var fireworks: Array[Vector4] = []


func _ready() -> void:
	ending_id = GameManager.current_ending
	if GameManager.return_to_dev and has_node("BtnNext"):
		$BtnNext.text = "НАЗАД В DEV ROOM"
	var total_got := GameManager.total_best_oranges()
	var missing := maxi(0, GameManager.TOTAL_GAME_ORANGES - total_got)
	match ending_id:
		"true":
			AudioManager.play_bgm("ending_true")
			bg_rect.color = Color(0.06, 0.14, 0.26, 1.0)
			badge_label.text = "ИСТИННАЯ КОНЦОВКА (100% — ВСЕ 210 АПЕЛЬСИНОВ!)"
			badge_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.32, 1.0))
			title_label.text = "ПЕЧАТЬ ГАНСО ЗАКРЫТА!"
			story_label.text = "Все 210 золотых плодов слились в новое Ядро Цитруса!\nРыцарь-Капитан покаялся, а отряды Гансо отступили в Разлом.\nКоролевство короновало легенду, спасшую оба мира!"
			tree_sprite.visible = true
			crown_sprite.visible = true
			boss_sprite.visible = true
			for i in range(14):
				fireworks.append(Vector4(randf_range(120, 1030), randf_range(80, 290), randf() * TAU, float(i % 4)))
		"good":
			AudioManager.play_bgm("ending_good")
			bg_rect.color = Color(0.14, 0.26, 0.36, 1.0)
			badge_label.text = "ХОРОШАЯ КОНЦОВКА (%d / %d)" % [total_got, GameManager.TOTAL_GAME_ORANGES]
			badge_label.add_theme_color_override("font_color", Color(0.55, 0.96, 0.65, 1.0))
			title_label.text = "ХРАНИТЕЛЬ ЗОЛОТОЙ РОЩИ"
			story_label.text = "Золотая Роща вновь цветёт! Почти все плоды спасены.\nОсталось найти всего %d апельс., чтобы открыть\nИстинную секретную концовку!" % missing
			tree_sprite.visible = true
			crown_sprite.visible = false
			boss_sprite.visible = false
		_:
			AudioManager.play_bgm("ending_good")
			bg_rect.color = Color(0.24, 0.14, 0.20, 1.0)
			badge_label.text = "ОБЫЧНАЯ КОНЦОВКА (%d / %d)" % [total_got, GameManager.TOTAL_GAME_ORANGES]
			badge_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.45, 1.0))
			title_label.text = "СПАСИТЕЛЬ ЦИТРУСА"
			story_label.text = "Рыцарь-Капитан повержен, но Разлом Гансо всё ещё дышит!\n%d апельс. печати спрятаны в семи секторах.\nСобери все 210, чтобы навсегда закрыть Разлом!" % missing
			tree_sprite.visible = false
			crown_sprite.visible = false
			boss_sprite.visible = false


func _process(delta: float) -> void:
	t += delta
	orange_sprite.position.y = 140.0 + sin(t * 2.5) * 7.0
	hero_sprite.texture = (hero_victory_frames[int(t * 5.5) % hero_victory_frames.size()] if ending_id != "normal" else hero_idle_frames[int(t * 4.5) % hero_idle_frames.size()])
	hero_sprite.position.y = 326.0 + sin(t * 3.0) * 3.0
	crown_sprite.position.y = 304.0 + sin(t * 3.0) * 3.0
	queue_redraw()


func _draw() -> void:
	if ending_id != "true":
		return
	var palette := [
		Color(1.0, 0.85, 0.25, 0.9),
		Color(0.35, 0.92, 1.0, 0.9),
		Color(1.0, 0.45, 0.65, 0.9),
		Color(0.48, 1.0, 0.56, 0.9),
	]
	for fw in fireworks:
		var phase := fmod(t * 0.95 + fw.z, 1.0)
		var rad := phase * 76.0
		var col: Color = palette[int(fw.w) % palette.size()]
		col.a = (1.0 - phase) * 0.9
		for k in range(8):
			var ang := k * (TAU / 8.0) + fw.z
			var pt := Vector2(fw.x + cos(ang) * rad, fw.y + sin(ang) * rad)
			draw_circle(pt, 4.0 * (1.0 - phase * 0.5), col)


func _on_next_pressed() -> void:
	AudioManager.play_sfx("click")
	if GameManager.return_to_dev:
		GameManager.go_to_dev_room()
	else:
		get_tree().change_scene_to_file("res://UI/victory.tscn")
