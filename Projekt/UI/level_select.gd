extends Control

@onready var grid: GridContainer = $Center/Panel/VBox/Grid

var star_full: Texture2D = preload("res://Assets/Sprites/star_full.png")
var star_empty: Texture2D = preload("res://Assets/Sprites/star_empty.png")


func _ready() -> void:
	for lv in GameManager.LEVELS:
		var idx: int = int(lv["index"])
		var unlocked: bool = idx <= GameManager.unlocked_level
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(212, 138)

		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 8)
		card.add_child(vb)

		var title := Label.new()
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 19)
		title.text = "Уровень %d: %s" % [idx, str(lv["name"])]
		vb.add_child(title)

		var sub := Label.new()
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_size_override("font_size", 14)
		sub.modulate = Color(0.82, 0.88, 1.0, 0.88)
		var bo: int = int(GameManager.best_oranges.get(idx, 0))
		var mo: int = int(lv.get("max_oranges", 0))
		sub.text = ("%s\nАпельсины: %d / %d" % [str(lv["subtitle"]), bo, mo]) if unlocked else "Пройдите предыдущий уровень"
		vb.add_child(sub)

		var stars_row := HBoxContainer.new()
		stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
		stars_row.add_theme_constant_override("separation", 6)
		var earned: int = int(GameManager.best_stars.get(idx, 0))
		for s in range(3):
			var st := TextureRect.new()
			st.custom_minimum_size = Vector2(24, 24)
			st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			st.texture = star_full if s < earned else star_empty
			stars_row.add_child(st)
		vb.add_child(stars_row)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(160, 36)
		btn.disabled = not unlocked
		btn.text = "ИГРАТЬ" if unlocked else "ЗАКРЫТО"
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("click")
			GameManager.start_level(idx, false)
		)
		vb.add_child(btn)

		grid.add_child(card)

	var ex_card := PanelContainer.new()
	ex_card.custom_minimum_size = Vector2(212, 138)
	var ex_vb := VBoxContainer.new()
	ex_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	ex_vb.add_theme_constant_override("separation", 6)
	ex_card.add_child(ex_vb)
	var ex_t := Label.new()
	ex_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ex_t.add_theme_font_size_override("font_size", 18)
	ex_t.add_theme_color_override("font_color", Color(1.0, 0.42, 0.68))
	ex_t.text = "ЭКСТРА: РАЗЛОМ ГАНСО"
	ex_vb.add_child(ex_t)
	var ex_s := Label.new()
	ex_s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ex_s.add_theme_font_size_override("font_size", 13)
	ex_s.modulate = Color(1.0, 0.88, 0.64)
	ex_s.text = "15 видов • 5 волн\nMegaMan HP • Glory Kills"
	ex_vb.add_child(ex_s)
	var ex_btn := Button.new()
	ex_btn.custom_minimum_size = Vector2(160, 36)
	ex_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	ex_btn.text = "В РАЗЛОМ!"
	ex_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("glory_kill")
		GameManager.go_to_gunsaw_gauntlet(false)
	)
	ex_vb.add_child(ex_btn)
	grid.add_child(ex_card)


func _on_back_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.go_to_menu()
