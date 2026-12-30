extends Node2D

const PEDESTALS := [
	{"id": "normal", "x": 72.0, "label": "Обычная", "color": Color(1.0, 0.72, 0.25, 1.0), "sprite": "goal_orange"},
	{"id": "good", "x": 160.0, "label": "Хорошая", "color": Color(0.36, 0.94, 0.56, 1.0), "sprite": "orange_tree"},
	{"id": "true", "x": 248.0, "label": "Истинная\n100%", "color": Color(1.0, 0.9, 0.28, 1.0), "sprite": "hero_crown"},
	{"id": "well_done", "x": 336.0, "label": "WELL\nDONE", "color": Color(0.42, 0.85, 1.0, 1.0), "sprite": "portal_glow"},
	{"id": "boss_fail", "x": 424.0, "label": "Катсцена\nБосса", "color": Color(1.0, 0.36, 0.42, 1.0), "sprite": "boss_charge"},
	{"id": "reset", "x": 506.0, "label": "СБРОС", "color": Color(1.0, 0.25, 0.30, 1.0), "sprite": "spikes"},
]

@onready var hero: CharacterBody2D = $Hero
@onready var status_label: Label = $UI/TopBar/HBox/StatusLabel
@onready var prompt_label: Label = $UI/PromptLabel
@onready var notice_label: Label = $UI/NoticeLabel
@onready var confirm_panel: CenterContainer = $UI/ConfirmOverlay
@onready var debug_panel: CenterContainer = $UI/DebugOverlay
@onready var debug_lives_lbl: Label = $UI/DebugOverlay/Panel/VBox/LivesValue
@onready var debug_skin_lbl: Label = $UI/DebugOverlay/Panel/VBox/SkinTitle
@onready var btn_bee_god: Button = $UI/DebugOverlay/Panel/VBox/BtnBeeGod
@onready var btn_debug: Button = $UI/TopBar/HBox/BtnDebug

var textures: Dictionary = {}
var t: float = 0.0
var nearest_id: String = ""
var notice_timer: float = 0.0


func _ready() -> void:
	GameManager.is_playing = false
	GameManager.is_intro = false
	GameManager.is_dying = false
	GameManager.is_game_over = false
	GameManager.level_finished = false
	GameManager.boss_active = false
	AudioManager.play_bgm("gg_finale")
	if hero and hero.has_method("configure_camera"):
		hero.configure_camera(576, 324)
	for pd in PEDESTALS:
		var sp_name: String = str(pd["sprite"])
		var path := "res://Assets/Sprites/%s.png" % sp_name
		if ResourceLoader.exists(path):
			textures[sp_name] = load(path)
	_refresh_status()


func _process(delta: float) -> void:
	t += delta
	if notice_timer > 0.0:
		notice_timer -= delta
		notice_label.visible = notice_timer > 0.0
	nearest_id = ""
	if hero and not confirm_panel.visible and not debug_panel.visible:
		var best_d := 34.0
		for pd in PEDESTALS:
			var d := absf(hero.global_position.x - float(pd["x"]))
			if d < best_d:
				best_d = d
				nearest_id = str(pd["id"])
	if nearest_id != "":
		prompt_label.text = "[E / Enter] — Активировать: %s" % _title_for(nearest_id)
		prompt_label.visible = true
	else:
		prompt_label.visible = false
	queue_redraw()


func _title_for(pid: String) -> String:
	for pd in PEDESTALS:
		if str(pd["id"]) == pid:
			return str(pd["label"]).replace("\n", " ")
	return pid


func _draw() -> void:
	# Blueprint twilight developer room backdrop
	draw_rect(Rect2(0, 0, 576, 324), Color(0.06, 0.09, 0.16, 1.0))
	for gx in range(0, 576, 24):
		draw_line(Vector2(gx, 0), Vector2(gx, 256), Color(0.14, 0.22, 0.36, 0.35), 1.0)
	for gy in range(0, 256, 24):
		draw_line(Vector2(0, gy), Vector2(576, gy), Color(0.14, 0.22, 0.36, 0.35), 1.0)

	# Stone floor platform & border walls
	draw_rect(Rect2(0, 256, 576, 68), Color(0.14, 0.17, 0.25, 1.0))
	draw_rect(Rect2(0, 256, 576, 4), Color(0.42, 0.56, 0.78, 1.0))
	draw_rect(Rect2(0, 0, 12, 324), Color(0.12, 0.15, 0.22, 1.0))
	draw_rect(Rect2(564, 0, 12, 324), Color(0.12, 0.15, 0.22, 1.0))

	# Draw all 6 interactive pedestals!
	for pd in PEDESTALS:
		var px: float = float(pd["x"])
		var col: Color = pd["color"]
		var active: bool = str(pd["id"]) == nearest_id
		var pulse := 0.55 + 0.35 * sin(t * 4.2 + px * 0.05)
		if active:
			draw_rect(Rect2(px - 26.0, 180.0, 52.0, 76.0), Color(col.r, col.g, col.b, 0.18))
		# Pedestal base
		draw_rect(Rect2(px - 20.0, 242.0, 40.0, 14.0), Color(0.22, 0.26, 0.38, 1.0))
		draw_rect(Rect2(px - 22.0, 240.0, 44.0, 3.0), col)
		# Floating glow & sprite icon
		var bob := sin(t * 3.4 + px * 0.1) * 3.0
		draw_circle(Vector2(px, 214.0 + bob), 14.0 if not active else 18.0, Color(col.r, col.g, col.b, 0.22 * pulse))
		var sp_name: String = str(pd["sprite"])
		if textures.has(sp_name):
			var tex: Texture2D = textures[sp_name]
			var tw := float(tex.get_width())
			var th := float(tex.get_height())
			var sc := minf(24.0 / maxf(1.0, tw), 24.0 / maxf(1.0, th))
			var dw := tw * sc
			var dh := th * sc
			draw_texture_rect(tex, Rect2(px - dw * 0.5, 214.0 + bob - dh * 0.5, dw, dh), false)


func _unhandled_input(event: InputEvent) -> void:
	if debug_panel.visible:
		if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			_on_debug_close()
		return
	if confirm_panel.visible:
		if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			_on_cancel_reset()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_E, KEY_F, KEY_ENTER, KEY_KP_ENTER] and nearest_id != "":
			_trigger(nearest_id)
		elif event.keycode == KEY_ESCAPE:
			_on_menu_pressed()


func _trigger(pid: String) -> void:
	AudioManager.play_sfx("click")
	match pid:
		"normal":
			GameManager.preview_ending("normal")
		"good":
			GameManager.preview_ending("good")
		"true":
			GameManager.preview_ending("true")
		"well_done":
			GameManager.preview_well_done()
		"boss_fail":
			GameManager.preview_boss_defeat()
		"reset":
			confirm_panel.visible = true


func _refresh_status() -> void:
	var dbg_str := ("  •  Жизни: %d" % GameManager.debug_lives_override) if GameManager.debug_lives_override > 0 else ""
	if GameManager.debug_bee_godmode:
		dbg_str += "  •  Пчёлки: GOD"
	status_label.text = "DEV ROOM  •  Ур: %d/7  •  Звёзды: %d/21  •  Ап: %d/210  •  Конц: %d/3%s" % [
		GameManager.unlocked_level,
		GameManager.total_stars_earned(),
		GameManager.total_best_oranges(),
		GameManager.total_endings_unlocked(),
		dbg_str,
	]
	if btn_debug:
		btn_debug.text = ("ДЕБАГ (%d)" % GameManager.debug_lives_override) if GameManager.debug_lives_override > 0 else "ДЕБАГ"
	if debug_lives_lbl:
		if GameManager.debug_lives_override > 0:
			debug_lives_lbl.text = "Жизни: %d (ДЕБАГ)" % GameManager.debug_lives_override
			debug_lives_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.32, 1.0))
		else:
			debug_lives_lbl.text = "Жизни: АВТО (%d)" % GameManager.START_LIVES
			debug_lives_lbl.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0, 1.0))
	if debug_skin_lbl:
		debug_skin_lbl.text = "Скин: %s" % GameManager.get_hero_skin_label()
	if btn_bee_god:
		if GameManager.debug_bee_godmode:
			btn_bee_god.text = "Неуязвимость (Пчёлки): ВКЛ"
			btn_bee_god.add_theme_color_override("font_color", Color(0.42, 1.0, 0.56, 1.0))
		else:
			btn_bee_god.text = "Неуязвимость (Пчёлки): ВЫКЛ"
			btn_bee_god.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36, 1.0))


func _set_debug_lives(val: int) -> void:
	AudioManager.play_sfx("click")
	GameManager.set_debug_lives(val)
	_refresh_status()


func _on_btn_debug() -> void:
	AudioManager.play_sfx("click")
	confirm_panel.visible = false
	debug_panel.visible = not debug_panel.visible
	_refresh_status()


func _on_debug_close() -> void:
	AudioManager.play_sfx("click")
	debug_panel.visible = false


func _on_debug_minus() -> void:
	var cur := GameManager.debug_lives_override if GameManager.debug_lives_override > 0 else GameManager.START_LIVES
	_set_debug_lives(maxi(1, cur - 1))


func _on_debug_plus() -> void:
	var cur := GameManager.debug_lives_override if GameManager.debug_lives_override > 0 else GameManager.START_LIVES
	_set_debug_lives(mini(99, cur + 1))


func _on_debug_preset_1() -> void: _set_debug_lives(1)
func _on_debug_preset_3() -> void: _set_debug_lives(3)
func _on_debug_preset_5() -> void: _set_debug_lives(5)
func _on_debug_preset_9() -> void: _set_debug_lives(9)
func _on_debug_preset_99() -> void: _set_debug_lives(99)
func _on_debug_auto() -> void: _set_debug_lives(0)
func _on_skin_default() -> void:
	AudioManager.play_sfx("click")
	GameManager.set_hero_skin("default")
	_refresh_status()
func _on_skin_mono() -> void:
	AudioManager.play_sfx("click")
	GameManager.set_hero_skin("mono_red")
	_refresh_status()
func _on_skin_orange() -> void:
	AudioManager.play_sfx("click")
	GameManager.set_hero_skin("orange")
	_refresh_status()
func _on_debug_bee_god() -> void:
	AudioManager.play_sfx("powerup" if not GameManager.debug_bee_godmode else "click")
	GameManager.set_debug_bee_godmode(not GameManager.debug_bee_godmode)
	_refresh_status()


func _show_notice(msg: String) -> void:
	notice_label.text = msg
	notice_label.visible = true
	notice_timer = 2.4


func _on_btn_normal() -> void: _trigger("normal")
func _on_btn_good() -> void: _trigger("good")
func _on_btn_true() -> void: _trigger("true")
func _on_btn_well_done() -> void: _trigger("well_done")
func _on_btn_boss() -> void: _trigger("boss_fail")
func _on_btn_exe() -> void:
	AudioManager.play_sfx("exe_teleport")
	GameManager.go_to_exe_intro(true, false)
func _on_btn_exe2() -> void:
	AudioManager.play_sfx("exe_static")
	GameManager.go_to_exe_arena(true)
func _on_btn_tails_exe() -> void:
	AudioManager.play_sfx("tx_screech", 1.0, -8.0)
	GameManager.go_to_tails_exe_arena(true)
func _on_btn_exe_ut() -> void:
	AudioManager.play_sfx("exe_teleport")
	GameManager.go_to_exe_ut(true)
func _on_btn_gunsaw_test() -> void:
	AudioManager.play_sfx("click")
	GameManager.go_to_gunsaw_test()
func _on_btn_gauntlet() -> void:
	AudioManager.play_sfx("glory_kill")
	GameManager.go_to_gunsaw_gauntlet(true)
func _on_btn_bee_hive() -> void:
	AudioManager.play_sfx("bee_honk")
	GameManager.go_to_bee_hive(true)
func _on_btn_sprites() -> void:
	AudioManager.play_sfx("click")
	GameManager.go_to_sprite_test()
func _on_btn_reset() -> void: _trigger("reset")


func _on_unlock_all() -> void:
	AudioManager.play_sfx("one_up")
	GameManager.unlock_all_progress()
	_refresh_status()
	_show_notice("Открыто всё: 7 уровней, 210/210 апельсинов, все 3 концовки!")


func _on_confirm_reset() -> void:
	AudioManager.play_sfx("lamp_off")
	GameManager.reset_progress()
	confirm_panel.visible = false
	_refresh_status()
	_show_notice("Весь прогресс сброшен!")


func _on_cancel_reset() -> void:
	AudioManager.play_sfx("click")
	confirm_panel.visible = false


func _on_menu_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.go_to_menu()
