extends Control

const STORY_LINES := [
	"ХРОНИКИ ЦИТРУСА...\nРыцарь-Капитан похитил Великий Апельсин,\nчтобы взломать древнюю Печать Гансо.",
	"Печать рухнула. Вспыхнул РАЗЛОМ.\nПятнадцать опасных видов хлынули в наш мир!",
	"210 золотых плодов разорвало по семи секторам —\nот заросших руин до Цитадели Барона.",
	"Собери осколки света, закрой Разлом\nи выстои в ПОСЛЕДНЕМ РУБЕЖЕ!",
]

@onready var story_label: Label = $StoryBox/StoryLabel
@onready var title_box: VBoxContainer = $TitleBox
@onready var skip_hint: Label = $SkipHint
@onready var flash_rect: ColorRect = $FlashRect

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
var orange_tex: Texture2D = preload("res://Assets/Sprites/goal_orange.png")

var elapsed: float = 0.0
var line_idx: int = 0
var char_pos: float = 0.0
var line_hold: float = 0.0
var pan_progress: float = 0.0 # 0 = street base, 1 = tower summit
var lightning_played: bool = false
var lightning_alpha: float = 0.0
var title_shown: bool = false
var stars: Array[Vector3] = []
var finished: bool = false


func _ready() -> void:
	AudioManager.play_bgm("intro")
	title_box.visible = false
	story_label.text = ""
	for i in range(65):
		stars.append(Vector3(randf() * 1152.0, randf() * 480.0, randf() * TAU))


func _process(delta: float) -> void:
	if finished:
		return
	elapsed += delta
	pan_progress = clampf(elapsed / 11.5, 0.0, 1.0)
	if lightning_alpha > 0.0:
		lightning_alpha = maxf(0.0, lightning_alpha - delta * 2.8)
	flash_rect.color = Color(0.95, 0.97, 1.0, lightning_alpha)

	# Dramatic lightning crack near summit reveal!
	if pan_progress >= 0.86 and not lightning_played:
		lightning_played = true
		lightning_alpha = 0.92
		AudioManager.play_sfx("lightning")

	# Typewriter story lines (Mega Man 2 style!)
	if line_idx < STORY_LINES.size():
		var full_line: String = STORY_LINES[line_idx]
		if char_pos < float(full_line.length()):
			var prev_i := int(char_pos)
			char_pos += delta * 28.0
			var cur_i := mini(full_line.length(), int(char_pos))
			story_label.text = full_line.substr(0, cur_i)
			if cur_i > prev_i and cur_i % 3 == 0:
				AudioManager.play_sfx("text_blip", randf_range(0.95, 1.08), -12.0)
		else:
			line_hold += delta
			if line_hold >= 1.55:
				line_hold = 0.0
				char_pos = 0.0
				line_idx += 1
				if line_idx >= STORY_LINES.size():
					story_label.text = ""
	elif not title_shown and pan_progress >= 0.98:
		title_shown = true
		title_box.visible = true
		skip_hint.text = "Нажмите Пробел / Enter — В ГЛАВНОЕ МЕНЮ"
		AudioManager.play_sfx("intro_sting")

	if elapsed >= 18.0:
		_finish()

	queue_redraw()


func _draw() -> void:
	# Night sky gradient (deep indigo -> midnight blue)
	draw_rect(Rect2(0, 0, 1152, 648), Color(0.03, 0.04, 0.11, 1.0))
	draw_rect(Rect2(0, 0, 1152, 260), Color(0.02, 0.02, 0.07, 1.0))

	# Twinkling stars parallax
	for st in stars:
		var sy: float = fmod(st.y + pan_progress * 110.0, 520.0)
		var tw := 0.45 + 0.55 * absf(sin(elapsed * 2.4 + st.z))
		draw_rect(Rect2(st.x, sy, 3.0, 3.0), Color(0.95, 0.97, 1.0, tw))

	# Crescent moon descending gently as camera climbs
	var moon_pos := Vector2(930.0, 120.0 + pan_progress * 65.0)
	draw_circle(moon_pos, 46.0, Color(1.0, 0.94, 0.72, 0.92))
	draw_circle(moon_pos + Vector2(18.0, -10.0), 42.0, Color(0.02, 0.03, 0.09, 1.0))

	# Tall pixel-art brick castle tower scrolling DOWN as camera pans UP (Mega Man 2!)
	var tower_w := 340.0
	var tower_x := 406.0
	var scroll_y := pan_progress * 640.0
	var summit_y := -240.0 + scroll_y # starts above screen, lands at y = 400!

	# Tower body
	var body_top := summit_y + 24.0
	draw_rect(Rect2(tower_x, body_top, tower_w, 1200.0), Color(0.11, 0.13, 0.21, 1.0))
	draw_rect(Rect2(tower_x, body_top, 14.0, 1200.0), Color(0.17, 0.20, 0.30, 1.0))
	draw_rect(Rect2(tower_x + tower_w - 14.0, body_top, 14.0, 1200.0), Color(0.06, 0.07, 0.12, 1.0))

	# Brick seams & glowing amber windows
	var row := 0
	var by := body_top + 18.0
	while by < 700.0:
		draw_line(Vector2(tower_x, by), Vector2(tower_x + tower_w, by), Color(0.06, 0.08, 0.14, 1.0), 2.0)
		if row % 3 == 1 and by > body_top + 48.0:
			for wx in [tower_x + 76.0, tower_x + tower_w - 104.0]:
				var flick := 0.72 + 0.22 * sin(elapsed * 5.0 + row)
				draw_rect(Rect2(wx, by - 36.0, 28.0, 42.0), Color(0.05, 0.05, 0.09, 1.0))
				draw_rect(Rect2(wx + 4.0, by - 30.0, 20.0, 32.0), Color(1.0, 0.68, 0.22, flick * 0.75))
		by += 36.0
		row += 1

	# Tower battlements / parapet
	for i in range(6):
		draw_rect(Rect2(tower_x + i * 60.0 - 4.0, summit_y, 38.0, 28.0), Color(0.18, 0.21, 0.32, 1.0))
	draw_rect(Rect2(tower_x - 10.0, summit_y + 24.0, tower_w + 20.0, 16.0), Color(0.24, 0.27, 0.40, 1.0))

	# Hero standing boldly atop the tower summit (animated breathing, scarf & victory pose!)
	var hero_tex: Texture2D = hero_victory_frames[int(elapsed * 5.0) % hero_victory_frames.size()] if title_shown else hero_idle_frames[int(elapsed * 5.0) % hero_idle_frames.size()]
	if hero_tex and summit_y > -90.0:
		var hscale := 4.4
		var hw := hero_tex.get_width() * hscale
		var hh := hero_tex.get_height() * hscale
		var hx := 576.0 - hw * 0.5
		var hy := summit_y - hh + 8.0 + sin(elapsed * 3.5) * 2.0
		# Heroic moonlight silhouette aura when title appears
		if title_shown:
			draw_circle(Vector2(576.0, hy + hh * 0.5), 62.0 + sin(elapsed * 4.0) * 6.0, Color(0.28, 0.68, 1.0, 0.22))
		draw_texture_rect(hero_tex, Rect2(hx, hy, hw, hh), false)

	# Glowing distant Great Orange atop citadel horizon!
	if orange_tex and title_shown:
		draw_texture_rect(orange_tex, Rect2(860.0, 322.0 + sin(elapsed * 2.8) * 6.0, 74.0, 74.0), false)


func _unhandled_input(event: InputEvent) -> void:
	if finished:
		return
	if event.is_action_pressed("jump") or event.is_action_pressed("pause") or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		_finish()
	elif event is InputEventMouseButton and event.pressed:
		_finish()


func _finish() -> void:
	if finished:
		return
	finished = true
	AudioManager.play_sfx("click")
	GameManager.go_to_menu()
