extends CanvasLayer
## HUD и игровые панели: пауза, поражение, прохождение уровня, вступление.

signal pause_requested
signal resume_requested
signal restart_requested
signal retry_requested
signal menu_requested
signal continue_requested

const LIFE_TEX := preload("res://Player/Life_icon.png")
const COIN_TEX := preload("res://sprites/coin.png")

var hud: Control
var hearts: Array[TextureRect] = []
var score_label: Label
var time_label: Label
var level_label: Label
var vignette: ColorRect
var intro_box: Control
var pause_panel: Control
var game_over_panel: Control
var complete_panel: Control

var _time_value := ""
var _score_value := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_build()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if game_over_panel.visible or complete_panel.visible:
			return
		if pause_panel.visible:
			resume_requested.emit()
		else:
			pause_requested.emit()
		get_viewport().set_input_as_handled()


# --- строительство -------------------------------------------------------------

func _sb(color: Color, radius := 10, border := Color(0, 0, 0, 0), bw := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	if bw > 0:
		sb.border_color = border
		sb.set_border_width_all(bw)
	return sb


func _label(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 5)
	return l


func _button(text: String, cb: Callable, width := 320.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 56)
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_stylebox_override("normal", _sb(Color(0.1, 0.14, 0.2, 0.96), 12, Color(0.32, 0.44, 0.56), 2))
	b.add_theme_stylebox_override("hover", _sb(Color(0.16, 0.23, 0.31, 0.98), 12, Color(1.0, 0.62, 0.12), 2))
	b.add_theme_stylebox_override("pressed", _sb(Color(0.07, 0.1, 0.15, 0.98), 12, Color(1.0, 0.62, 0.12), 2))
	b.add_theme_stylebox_override("focus", _sb(Color(0, 0, 0, 0), 12, Color(1.0, 0.8, 0.3), 2))
	b.pressed.connect(func():
		AudioManager.play_sfx("click")
		cb.call())
	return b


func _full_rect(parent: Control) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


func _build() -> void:
	# --- виньетка урона ---
	vignette = ColorRect.new()
	vignette.color = Color(0.75, 0.05, 0.05, 0.0)
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.z_index = 5
	add_child(vignette)

	_build_hud()
	_build_intro()
	_build_pause()
	_build_game_over()
	_build_complete()


func _build_hud() -> void:
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)

	# сердца слева сверху
	var hearts_box := HBoxContainer.new()
	hearts_box.position = Vector2(16, 12)
	hearts_box.add_theme_constant_override("separation", 6)
	hearts_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hearts_box)
	for i in 3:
		var t := TextureRect.new()
		t.texture = LIFE_TEX
		t.custom_minimum_size = Vector2(32, 32)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hearts_box.add_child(t)
		hearts.append(t)

	# название уровня по центру
	level_label = _label("1 · Канализация", 22, Color(0.95, 0.97, 1.0))
	level_label.anchor_left = 0.5
	level_label.anchor_right = 0.5
	level_label.anchor_top = 0.0
	level_label.anchor_bottom = 0.0
	level_label.offset_left = -240.0
	level_label.offset_right = 240.0
	level_label.offset_top = 14.0
	level_label.offset_bottom = 46.0
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(level_label)

	# счёт и время справа сверху
	var score_box := HBoxContainer.new()
	score_box.anchor_left = 1.0
	score_box.anchor_right = 1.0
	score_box.anchor_top = 0.0
	score_box.anchor_bottom = 0.0
	score_box.offset_left = -196.0
	score_box.offset_right = -16.0
	score_box.offset_top = 12.0
	score_box.offset_bottom = 46.0
	score_box.alignment = BoxContainer.ALIGNMENT_END
	score_box.add_theme_constant_override("separation", 8)
	score_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(score_box)
	var coin_icon := TextureRect.new()
	coin_icon.texture = COIN_TEX
	coin_icon.custom_minimum_size = Vector2(28, 28)
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_box.add_child(coin_icon)
	score_label = _label("000000", 26, Color(1.0, 0.87, 0.3))
	score_box.add_child(score_label)

	time_label = _label("00:00.00", 20, Color(0.8, 0.87, 0.95))
	time_label.anchor_left = 1.0
	time_label.anchor_right = 1.0
	time_label.anchor_top = 0.0
	time_label.anchor_bottom = 0.0
	time_label.offset_left = -140.0
	time_label.offset_right = -16.0
	time_label.offset_top = 52.0
	time_label.offset_bottom = 80.0
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud.add_child(time_label)


func _panel_root() -> Dictionary:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	root.z_index = 10
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.07, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(430, 0)
	panel.add_theme_stylebox_override("panel", _sb(Color(0.07, 0.1, 0.15, 0.97), 16, Color(1.0, 0.62, 0.12), 2))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vbox)
	return {"root": root, "vbox": vbox}


func _build_intro() -> void:
	intro_box = Control.new()
	intro_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	intro_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro_box.z_index = 8
	intro_box.visible = false
	add_child(intro_box)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro_box.add_child(center)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(vbox)
	var t1 := _label("УРОВЕНЬ 1", 30, Color(1.0, 0.75, 0.3))
	t1.name = "Title"
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(t1)
	var t2 := _label("Канализация", 54, Color.WHITE)
	t2.name = "Subtitle"
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(t2)


func _build_pause() -> void:
	var d := _panel_root()
	pause_panel = d["root"]
	var vbox: VBoxContainer = d["vbox"]
	var title := _label("ПАУЗА", 44, Color(1.0, 0.8, 0.35))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	vbox.add_child(_button("Продолжить", func(): resume_requested.emit()))
	vbox.add_child(_button("Начать заново", func(): restart_requested.emit()))
	vbox.add_child(_button("В меню", func(): menu_requested.emit()))


func _build_game_over() -> void:
	var d := _panel_root()
	game_over_panel = d["root"]
	var vbox: VBoxContainer = d["vbox"]
	var title := _label("ПОРАЖЕНИЕ", 44, Color(1.0, 0.4, 0.4))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	var score_l := _label("Счёт: 0", 26)
	score_l.name = "Score"
	score_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(score_l)
	var best_l := _label("Рекорд: 0", 22, Color(0.8, 0.87, 0.95))
	best_l.name = "Best"
	best_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(best_l)
	vbox.add_child(_button("Ещё раз", func(): retry_requested.emit()))
	vbox.add_child(_button("В меню", func(): menu_requested.emit()))


func _build_complete() -> void:
	var d := _panel_root()
	complete_panel = d["root"]
	var vbox: VBoxContainer = d["vbox"]
	var title := _label("УРОВЕНЬ ПРОЙДЕН", 40, Color(0.55, 0.95, 0.55))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	var stats := _label("Время: 00:00.00\nСчёт: 0\nМонеты: 0\nВраги: 0", 24)
	stats.name = "Stats"
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(stats)
	vbox.add_child(_button("Далее", func(): continue_requested.emit()))


# --- обновление ----------------------------------------------------------------

func set_hp(hp: int) -> void:
	for i in hearts.size():
		hearts[i].visible = i < hp


func set_score(v: int) -> void:
	_score_value = v
	if score_label:
		score_label.text = "%06d" % v


func set_time(t: float) -> void:
	_time_value = GameState.format_time(t)
	if time_label:
		time_label.text = _time_value


func set_level(idx: int) -> void:
	if level_label:
		var names: Array = GameState.LEVEL_NAMES
		level_label.text = "%d · %s" % [idx + 1, names[clampi(idx, 0, names.size() - 1)]]


func flash_damage() -> void:
	if vignette == null:
		return
	vignette.color.a = 0.4
	var tw := create_tween()
	tw.tween_property(vignette, "color:a", 0.0, 0.5)


# --- панели --------------------------------------------------------------------

func show_intro(title: String, subtitle: String) -> void:
	var t = intro_box.find_child("Title", true, false)
	var s = intro_box.find_child("Subtitle", true, false)
	if t:
		t.text = title
	if s:
		s.text = subtitle
	intro_box.visible = true
	intro_box.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.5)
	tw.tween_property(intro_box, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func(): intro_box.visible = false)


func show_pause(v: bool) -> void:
	pause_panel.visible = v
	if v:
		var btns := _buttons_in(pause_panel)
		if btns.size() > 0:
			btns[0].grab_focus()


func show_game_over(score: int, best: int) -> void:
	var s = game_over_panel.find_child("Score", true, false)
	var b = game_over_panel.find_child("Best", true, false)
	if s:
		s.text = "Счёт: %d" % score
	if b:
		b.text = "Рекорд: %d" % best
	game_over_panel.visible = true
	var btns := _buttons_in(game_over_panel)
	if btns.size() > 0:
		btns[0].grab_focus()


func show_level_complete(time: float, score: int, coins: int, enemies: int) -> void:
	var st = complete_panel.find_child("Stats", true, false)
	if st:
		st.text = "Время: %s\nСчёт: %d\nМонеты: %d\nВраги: %d" % [
			GameState.format_time(time), score, coins, enemies]
	complete_panel.visible = true
	var btns := _buttons_in(complete_panel)
	if btns.size() > 0:
		btns[0].grab_focus()


func _buttons_in(root: Node) -> Array:
	var out: Array = []
	_collect_buttons(root, out)
	return out


func _collect_buttons(node: Node, out: Array) -> void:
	for c in node.get_children():
		if c is Button:
			out.append(c)
		else:
			_collect_buttons(c, out)
