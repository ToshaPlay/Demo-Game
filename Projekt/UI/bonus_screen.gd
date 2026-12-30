extends Control

# БОНУСЫ: досье на каждого персонажа Разлома — у каждого своя отдельная страница
# (отличительные черты, лор, цитаты и рендеринг/артворк героя).

const HERO_DATA := [
	{
		"id": "rift", "name": "РИФТ", "tag": "КЛАССИЧЕСКИЙ РЫЦАРЬ ЦИТРУСА",
		"col": Color(0.45, 0.96, 1.0),
		"features": "20 HP • 2 прыжка • Блок / Пара / Удар / Шторм — сбалансированный классик без особых шмоток. На нём и начинается путь в Разлом.",
		"abilities": [
			"БЛОК — держит щит перед собой, отражает летящие снаряды и снижает урон в полном объёме.",
			"ПАРА — идеальный пар заставляет врага отступить, вернуть снаряд и нанести урон.",
			"УДАР — мощная сабля в ближнем бою: сбивает с ног и открывает брешь в защите.",
			"ШТОРМ — бросает волну-шторм вперёд, зачищая линию и отражая снаряды.",
		],
		"lore": "Рыцарь-Капитан, сломавший Печать Цитруса. Когда разорвалась равновесная печать, Рифт снова взял копьё в руки — чтобы вернуть свет и закрывать чужие разломы. Без лишней магии, только честная сталь, крыло и решимость.",
		"quotes": [
			"«Я вернул свет в Цитрус — закрою и ваш Разлом. Держитесь крепче!»",
			"«Разлом закрывается. Мне пора возвращаться домой.»",
			"«Покойтесь с миром... совианцы Разлома.»",
		],
	},
	{
		"id": "crow", "name": "ВОРОН", "tag": "КРОВАВАЯ ПЕЧАТЬ И СТАЯ.EXE",
		"col": Color(0.92, 0.30, 0.36),
		"features": "20 HP • 3 прыжка • Стая.EXE — трёх прыжковый ас с пернатым парением. Парирует и мчится по ветру, как ворона из чёрного мира EXE.",
		"abilities": [
			"ТРИ ПЫЖКА — парение по ветру: три прыжка подряд с пернатым подъёмом, как у чёрного мира EXE.",
			"ПАРИРОВКА — когти парируют снаряды, срывают атаку и перенаправляют их врагам.",
			"СТАЯ.EXE — взмах крыльев посылает кровавые перья, которые пробивают врагов на дистанции.",
			"КРОВАВЫЙ ГЛАЗ — вспышка алого глаза ошеломляет врагов, открывая окно для атаки.",
		],
		"lore": "Убежавший из чёрного мира EXE ворон с одним горящим глазом, как Кровавая Печать. Тьма внутри него — не проклятие, а инструмент: перья летят в цель, а оба глаза вспыхивают алым, когда Стая.EXE требует крови.",
		"quotes": [
			"«Не путай меня с теми демонами. Я прошёл их всех — и ваш Разлом закрою тоже.»",
			"«Тьма внутри — лишь инструмент. Печать цела, а мне пора обратно в тень.»",
			"«Покойтесь с миром... совианцы Разлома.»",
		],
	},
	{
		"id": "nut", "name": "ЩЕЛКУНЧИК", "tag": "ЗАВОДНАЯ ДУША И ТАРАН",
		"col": Color(1.0, 0.22, 0.30),
		"features": "30 HP • 1 прыжок • ТАРАН и Сабля-Пара — неудержимая игрушка: несётся клином, режет вспышкой, лечит подарочками. Блоком не пользуется — ему это и не нужно.",
		"abilities": [
			"ТАРАН — неудержимый рывок вперёд: прошибает стены, сбивает врагов и не останавливается.",
			"САБЛЯ-ПАРА — разрез вспышки поражает врагов в ближнем бою и парирует снаряды в рубке.",
			"ПОДАРОЧЕК — жёлтый подарочек возвращает здоровье союзникам и герою, срывая давление.",
			"ЗАВОДНАЯ ДУША — 30 HP и ключ на спине: пока ключ крутится, Щелкунчик не останавливается.",
		],
		"lore": "Заводная кукла от Санты с ключом на спине и гигантской деревянной саблей. В его груди — не металл, а заводная душа: пока ключ крутится, он идёт вперёд, не глядя на стены. Подарочки в бою возвращают здоровье тем, кто стоит на его пути.",
		"quotes": [
			"«ХИ-ХИ-ХИ! ОТ САНТЫ! Подарочек уже идёт... ШАГОМ МАРШ!»",
			"«САМАЯ КРУТАЯ ИГРУШКА К РОЖДЕСТВУ!! ЕЩЁ РАЗОК — НА ТАРАН!»",
			"«Хи-хи-хи... С Новым Годом, совианцы!»",
		],
	},
	{
		"id": "1x", "name": "1x1x1x1", "tag": "ЧЕТВЁРТОЕ ИЗМЕРЕНИЕ И ЗОМБИ",
		"col": Color(0.24, 1.0, 0.36),
		"features": "22 HP • ГЛИТЧ • Зомби-призывы и Глаз — разум из 4-го измерения. ГЛИТЧ обезвреживает врагов, мёртвые встают за него, а рёбра просвечивают сквозь зелёный торс.",
		"abilities": [
			"ГЛИТЧ — хаос 4-го измерения: обезвреживает вражеские атаки и снаряды на время глитча.",
			"ГЛАЗ — луч зелёного глаза пробивает врагов и ошеломляет тех, кто в его линии огня.",
			"ЗОМБИ-ПРИЗЫВ — мёртвые совианцы встают его мёртвыми пешками и идут в атаку за него.",
			"MASS INFECTION — Масса Заражения: волна гниющего кода несётся по арене, разрывая врагов.",
		],
		"lore": "Злоба, вырванная из Shedletsky, затаившаяся в клетке 4-го измерения. Его код гниёт вместе с миром: Масса Заражения несётся по арене, ВеномошаНК вплетяется в врагов, а мёртвые совианцы встают его мёртвыми пешками. Даемоншенк уже ждет зова.",
		"quotes": [
			"«Я — злоба, вырванная из Shedletsky. Мой код гниёт... как и ваш.»",
			"«Daemonshank ждёт. Падите — и вы встанете моими мёртвыми пешками.»",
			"«Эта клетка не удержит четвёртое измерение. Заражение только началось.»",
		],
	},
]

const HERO_TEX := {
	"rift": preload("res://Assets/Sprites/gg_bonus_rift.png"),
	"crow": preload("res://Assets/Sprites/gg_bonus_crow.png"),
	"nut": preload("res://Assets/Sprites/gg_bonus_nut.png"),
	"1x": preload("res://Assets/Sprites/gg_bonus_1x.png"),
}

const HERO_FACE := {
	"rift": preload("res://Assets/Sprites/gg_face_idle_0.png"),
	"crow": preload("res://Assets/Sprites/gg_crow_face_idle_0.png"),
	"nut": preload("res://Assets/Sprites/gg_nut_face_idle_0.png"),
	"1x": preload("res://Assets/Sprites/gg_1x_face_idle_0.png"),
}

var t: float = 0.0
var cur_idx: int = 0
var art_rect: TextureRect = null
var face_rect: TextureRect = null
var chip_btns: Array = []
var name_label: Label = null
var tag_label: Label = null
var feat_label: Label = null
var lore_label: Label = null
var quotes_label: Label = null


func _ready() -> void:
	AudioManager.play_bgm("menu")
	_build_ui()
	_render_page(0)


func _process(delta: float) -> void:
	t += delta
	if art_rect:
		# Gentle floating bob + subtle sway + micro scale pulse for the hand-drawn sprite
		art_rect.position.y = sin(t * 3.0) * 6.0
		art_rect.position.x = sin(t * 1.3) * 1.5
		art_rect.scale = Vector2(1.0 + 0.015 * sin(t * 2.4), 1.0 + 0.015 * sin(t * 2.4))


func _build_ui() -> void:
	var center := CenterContainer.new()
	center.anchors_preset = Control.PRESET_FULL_RECT
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.11, 0.18, 0.88)
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(0.96, 0.68, 0.22, 0.95)
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_right = 14
	sb.corner_radius_bottom_left = 14
	sb.content_margin_left = 26.0
	sb.content_margin_top = 20.0
	sb.content_margin_right = 26.0
	sb.content_margin_bottom = 20.0
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
	title.text = "БОНУСЫ — ПЕРСОНАЖИ РАЗЛОМА"
	vb.add_child(title)

	# Pager chips (one per hero)
	var pager := HBoxContainer.new()
	pager.alignment = BoxContainer.ALIGNMENT_CENTER
	pager.add_theme_constant_override("separation", 10)
	vb.add_child(pager)
	for i in range(HERO_DATA.size()):
		var chip := Button.new()
		chip.custom_minimum_size = Vector2(120, 38)
		chip.add_theme_font_size_override("font_size", 15)
		chip.text = str(HERO_DATA[i]["name"])
		chip.pressed.connect(func() -> void: _on_chip_pressed(i))
		pager.add_child(chip)
		chip_btns.append(chip)

	# Stage: artwork + dossier info
	var stage := HBoxContainer.new()
	stage.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_theme_constant_override("separation", 20)
	vb.add_child(stage)

	var art_wrap := PanelContainer.new()
	art_wrap.custom_minimum_size = Vector2(180, 220)
	var art_sb := StyleBoxFlat.new()
	art_sb.bg_color = Color(0.05, 0.08, 0.14, 0.95)
	art_sb.border_width_left = 3
	art_sb.border_width_top = 3
	art_sb.border_width_right = 3
	art_sb.border_width_bottom = 3
	art_sb.border_color = Color(0.35, 0.42, 0.58, 0.9)
	art_sb.corner_radius_top_left = 10
	art_sb.corner_radius_top_right = 10
	art_sb.corner_radius_bottom_right = 10
	art_sb.corner_radius_bottom_left = 10
	art_wrap.add_theme_stylebox_override("panel", art_sb)
	art_wrap.anchors_preset = Control.PRESET_FULL_RECT
	stage.add_child(art_wrap)

	art_rect = TextureRect.new()
	art_rect.anchors_preset = Control.PRESET_FULL_RECT
	art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art_wrap.add_child(art_rect)

	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 8)
	stage.add_child(info)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	info.add_child(name_row)

	face_rect = TextureRect.new()
	face_rect.custom_minimum_size = Vector2(34, 34)
	face_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	name_row.add_child(face_rect)

	name_label = Label.new()
	name_label.add_theme_font_size_override("font_size", 22)
	name_row.add_child(name_label)

	tag_label = Label.new()
	tag_label.add_theme_font_size_override("font_size", 13)
	tag_label.modulate = Color(0.85, 0.9, 1.0, 0.9)
	info.add_child(tag_label)

	feat_label = Label.new()
	feat_label.add_theme_font_size_override("font_size", 13)
	info.add_child(feat_label)

	lore_label = Label.new()
	lore_label.add_theme_font_size_override("font_size", 13)
	lore_label.modulate = Color(0.82, 0.88, 1.0, 0.95)
	info.add_child(lore_label)

	quotes_label = Label.new()
	quotes_label.add_theme_font_size_override("font_size", 12)
	quotes_label.modulate = Color(0.62, 0.7, 0.88, 0.95)
	info.add_child(quotes_label)

	# Navigation
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 14)
	vb.add_child(nav)

	var btn_prev := Button.new()
	btn_prev.custom_minimum_size = Vector2(150, 42)
	btn_prev.add_theme_font_size_override("font_size", 16)
	btn_prev.text = "◀ ПРЕДЫДУЩИЙ"
	btn_prev.pressed.connect(func() -> void: _on_prev_pressed())
	nav.add_child(btn_prev)

	var btn_next := Button.new()
	btn_next.custom_minimum_size = Vector2(150, 42)
	btn_next.add_theme_font_size_override("font_size", 16)
	btn_next.text = "СЛЕДУЮЩИЙ ▶"
	btn_next.pressed.connect(func() -> void: _on_next_pressed())
	nav.add_child(btn_next)

	var btn_back := Button.new()
	btn_back.custom_minimum_size = Vector2(150, 42)
	btn_back.add_theme_font_size_override("font_size", 16)
	btn_back.text = "НАЗАД В МЕНЮ"
	btn_back.pressed.connect(func() -> void: _on_back_pressed())
	nav.add_child(btn_back)


func _render_page(idx: int) -> void:
	cur_idx = clampi(idx, 0, HERO_DATA.size() - 1)
	var h: Dictionary = HERO_DATA[cur_idx]
	var hrid: String = str(h["id"])

	for i in range(chip_btns.size()):
		var chip: Button = chip_btns[i]
		var active: bool = i == cur_idx
		chip.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34) if active else Color(0.82, 0.88, 1.0, 0.85))
		chip.modulate = Color(1.0, 0.9, 0.55) if active else Color(1.0, 1.0, 1.0, 0.7)

	if art_rect and HERO_TEX.has(hrid):
		art_rect.texture = HERO_TEX[hrid]
	if face_rect and HERO_FACE.has(hrid):
		face_rect.texture = HERO_FACE[hrid]

	if name_label:
		name_label.text = str(h["name"])
		name_label.add_theme_color_override("font_color", Color(h["col"]))
	if tag_label:
		tag_label.text = str(h["tag"])
	if feat_label:
		feat_label.text = "ОТЛИЧИТЕЛЬНЫЕ ЧЕРТЫ\n" + str(h["features"])
	if lore_label:
		lore_label.text = "ЛОР\n" + str(h["lore"])
	if quotes_label:
		var lines := PackedStringArray()
		lines.append("СПОСОБНОСТИ")
		for a in h["abilities"]:
			lines.append(str(a))
		lines.append("")
		lines.append("ЦИТАТЫ")
		for q in h["quotes"]:
			lines.append(str(q))
		quotes_label.text = "\n".join(lines)


func _on_chip_pressed(idx: int) -> void:
	AudioManager.play_sfx("click")
	_render_page(idx)


func _on_prev_pressed() -> void:
	AudioManager.play_sfx("click")
	_render_page(cur_idx - 1)


func _on_next_pressed() -> void:
	AudioManager.play_sfx("click")
	_render_page(cur_idx + 1)


func _on_back_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.go_to_menu()
