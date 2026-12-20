extends VideoStreamPlayer
## Экран победы: финальное видео, статистика забега и кнопки.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioManager.stop_music()
	GameState.save_best_if_needed()
	play()
	_build()


func _sb(color: Color, radius := 12, border := Color(0, 0, 0, 0), bw := 0) -> StyleBoxFlat:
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
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 58)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_stylebox_override("normal", _sb(Color(0.1, 0.14, 0.2, 0.96), 14, Color(0.32, 0.44, 0.56), 2))
	b.add_theme_stylebox_override("hover", _sb(Color(0.16, 0.23, 0.31, 0.98), 14, Color(1.0, 0.62, 0.12), 2))
	b.add_theme_stylebox_override("pressed", _sb(Color(0.07, 0.1, 0.15, 0.98), 14, Color(1.0, 0.62, 0.12), 2))
	b.pressed.connect(func():
		AudioManager.play_sfx("click")
		cb.call())
	return b


func _build() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.02, 0.05, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 0)
	panel.add_theme_stylebox_override("panel",
		_sb(Color(0.05, 0.08, 0.13, 0.94), 18, Color(1.0, 0.7, 0.2), 2))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vbox)

	vbox.add_child(_label("ПОБЕДА!", 64, Color(1.0, 0.78, 0.3)))
	vbox.add_child(_label("Ты выбрался на поверхность!", 28, Color(0.85, 0.95, 1.0)))

	var stats := _label("Счёт: %d    Время: %s\nМонеты: %d    Враги: %d" % [
		GameState.score,
		GameState.format_time(GameState.run_time),
		GameState.coins_total,
		GameState.enemies_total,
	], 26, Color(0.95, 0.9, 0.75))
	vbox.add_child(stats)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	vbox.add_child(row)
	row.add_child(_button("Ещё раз", func(): GameState.start_new_run()))
	row.add_child(_button("В меню", func(): GameState.go_to_menu()))
