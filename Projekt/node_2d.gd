extends Node2D
## Главное меню: заголовок, кнопки, экран управления и рекорд.

const HERO_TEX := preload("res://sprites/hero_idle.png")

var _controls: Control


func _ready() -> void:
	AudioManager.set_in_game(false)
	AudioManager.play_music("menu")
	_build()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _controls != null and _controls.visible:
		_controls.visible = false
		AudioManager.play_sfx("click")


# --- элементы -----------------------------------------------------------------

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


func _button(text: String, cb: Callable, width := 340.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 60)
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_stylebox_override("normal", _sb(Color(0.1, 0.14, 0.2, 0.96), 14, Color(0.32, 0.44, 0.56), 2))
	b.add_theme_stylebox_override("hover", _sb(Color(0.16, 0.23, 0.31, 0.98), 14, Color(1.0, 0.62, 0.12), 2))
	b.add_theme_stylebox_override("pressed", _sb(Color(0.07, 0.1, 0.15, 0.98), 14, Color(1.0, 0.62, 0.12), 2))
	b.add_theme_stylebox_override("focus", _sb(Color(0, 0, 0, 0), 14, Color(1.0, 0.8, 0.3), 2))
	b.pressed.connect(func():
		AudioManager.play_sfx("click")
		cb.call())
	return b


# --- сборка -------------------------------------------------------------------

func _build() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.08, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(vbox)

	# герой над заголовком (покачивание масштабом)
	var hero := TextureRect.new()
	hero.texture = HERO_TEX
	hero.custom_minimum_size = Vector2(99, 132)
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(hero)
	var tw := create_tween().set_loops()
	tw.tween_property(hero, "scale", Vector2(1.07, 1.07), 0.9) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(hero, "scale", Vector2.ONE, 0.9) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var title := _label("СИНИЙ ПОБЕГ", 76, Color(0.5, 0.78, 1.0))
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.1))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(title)

	var subtitle := _label("Побег из канализации", 26, Color(0.88, 0.92, 0.97))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(spacer)

	var play_btn := _button("Играть", _on_play)
	vbox.add_child(play_btn)
	vbox.add_child(_button("Управление", _on_controls))
	vbox.add_child(_button("Выход", _on_quit))

	# нижние подписи
	var best := _label("Рекорд: %d" % GameState.best_score, 22, Color(1.0, 0.87, 0.4))
	best.anchor_top = 1.0
	best.anchor_bottom = 1.0
	best.offset_left = 18.0
	best.offset_top = -46.0
	best.offset_right = 320.0
	best.offset_bottom = -12.0
	root.add_child(best)

	var ver := _label("Godot 4 · версия 2.0", 20, Color(0.7, 0.78, 0.88))
	ver.anchor_left = 1.0
	ver.anchor_right = 1.0
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.offset_left = -280.0
	ver.offset_right = -18.0
	ver.offset_top = -44.0
	ver.offset_bottom = -12.0
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(ver)

	_build_controls(root)
	play_btn.grab_focus()


func _build_controls(root: Control) -> void:
	_controls = Control.new()
	_controls.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controls.visible = false
	_controls.z_index = 10
	root.add_child(_controls)

	var dimc := ColorRect.new()
	dimc.color = Color(0.02, 0.04, 0.07, 0.66)
	dimc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controls.add_child(dimc)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_controls.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(480, 0)
	panel.add_theme_stylebox_override("panel",
		_sb(Color(0.07, 0.1, 0.15, 0.97), 16, Color(1.0, 0.62, 0.12), 2))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var t := _label("УПРАВЛЕНИЕ", 40, Color(1.0, 0.8, 0.35))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(t)

	var rows := [
		"← →  или  A / D — движение",
		"Пробел, W или ↑ — прыжок",
		"J или X — удар",
		"Esc — пауза",
	]
	for row in rows:
		var l := _label(str(row), 26)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(l)

	vbox.add_child(_button("Назад", func(): _controls.visible = false, 300.0))


# --- действия -----------------------------------------------------------------

func _on_play() -> void:
	GameState.start_new_run()


func _on_controls() -> void:
	_controls.visible = true


func _on_quit() -> void:
	get_tree().quit()
