extends Control

const CARD_W := 212.0
const CARD_GAP := 16.0
const CARDS_PER_PAGE := 4
const PAGE_STEP := int((CARD_W + CARD_GAP) * CARDS_PER_PAGE)

@onready var scroll: ScrollContainer = $Center/Panel/VBox/CarouselRow/Scroll
@onready var row: HBoxContainer = $Center/Panel/VBox/CarouselRow/Scroll/Row
@onready var btn_prev: Button = $Center/Panel/VBox/CarouselRow/BtnPrev
@onready var btn_next: Button = $Center/Panel/VBox/CarouselRow/BtnNext
@onready var page_label: Label = $Center/Panel/VBox/PagerRow/PageLabel

var star_full: Texture2D = preload("res://Assets/Sprites/star_full.png")
var star_empty: Texture2D = preload("res://Assets/Sprites/star_empty.png")
var scroll_tween: Tween = null
var total_cards: int = 0
var target_scroll_x: int = 0


func _ready() -> void:
	for lv in GameManager.LEVELS:
		var idx: int = int(lv["index"])
		var unlocked: bool = idx <= GameManager.unlocked_level
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(CARD_W, 138)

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

		row.add_child(card)
		total_cards += 1

	var ex_card := PanelContainer.new()
	ex_card.custom_minimum_size = Vector2(CARD_W, 138)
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
	row.add_child(ex_card)
	total_cards += 1

	var hbar := scroll.get_h_scroll_bar()
	if hbar:
		hbar.value_changed.connect(func(_v: float) -> void: _update_pager())
		hbar.changed.connect(func() -> void: _update_pager())
	call_deferred("_update_pager")


func _max_scroll_x() -> int:
	var hbar := scroll.get_h_scroll_bar()
	if hbar:
		return maxi(0, int(hbar.max_value - hbar.page))
	var content_w := int(total_cards * CARD_W + maxf(0.0, float(total_cards - 1)) * CARD_GAP)
	return maxi(0, content_w - int(scroll.size.x))


func _scroll_to_x(x: int) -> void:
	target_scroll_x = clampi(x, 0, _max_scroll_x())
	if scroll_tween and scroll_tween.is_running():
		scroll_tween.kill()
	scroll_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	scroll_tween.tween_property(scroll, "scroll_horizontal", target_scroll_x, 0.24)
	scroll_tween.tween_callback(_update_pager)


func _scroll_by(delta_x: int) -> void:
	var cur := target_scroll_x if (scroll_tween and scroll_tween.is_running()) else scroll.scroll_horizontal
	_scroll_to_x(cur + delta_x)


func _update_pager() -> void:
	var max_x := _max_scroll_x()
	var total_pages := maxi(1, int(ceil(float(total_cards) / float(CARDS_PER_PAGE))))
	var cur_x := scroll.scroll_horizontal
	var cur_page := 1
	if max_x > 0 and total_pages > 1:
		cur_page = clampi(int(round(float(cur_x) / float(PAGE_STEP))) + 1, 1, total_pages)
	page_label.text = "%d / %d   •   листайте стрелками, колесом мыши или ←/→" % [cur_page, total_pages]
	btn_prev.disabled = cur_x <= 2
	btn_next.disabled = cur_x >= max_x - 2


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll_by(int(CARD_W + CARD_GAP))
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll_by(-int(CARD_W + CARD_GAP))


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var kc: int = event.keycode
	if kc in [KEY_RIGHT, KEY_D, KEY_PAGEDOWN]:
		AudioManager.play_sfx("click", 1.05)
		_scroll_by(PAGE_STEP)
	elif kc in [KEY_LEFT, KEY_A, KEY_PAGEUP]:
		AudioManager.play_sfx("click", 0.95)
		_scroll_by(-PAGE_STEP)
	elif kc == KEY_ESCAPE:
		_on_back_pressed()


func _on_prev_pressed() -> void:
	AudioManager.play_sfx("click", 0.95)
	_scroll_by(-PAGE_STEP)


func _on_next_pressed() -> void:
	AudioManager.play_sfx("click", 1.05)
	_scroll_by(PAGE_STEP)


func _on_back_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.go_to_menu()
