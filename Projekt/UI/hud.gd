extends CanvasLayer

@onready var hearts_box: HBoxContainer = $TopBar/HBox/Hearts
@onready var lives_label: Label = $TopBar/HBox/LivesLabel
@onready var oranges_label: Label = $TopBar/HBox/OrangesLabel
@onready var keys_label: Label = $TopBar/HBox/KeysLabel
@onready var buffs_label: Label = $TopBar/HBox/BuffsLabel
@onready var score_label: Label = $TopBar/HBox/ScoreLabel
@onready var time_label: Label = $TopBar/HBox/TimeLabel
@onready var btn_mute: Button = $TopBar/HBox/BtnMute

@onready var banner: PanelContainer = $Banner
@onready var banner_title: Label = $Banner/VBox/BannerTitle
@onready var banner_sub: Label = $Banner/VBox/BannerSub

@onready var boss_bar_wrap: PanelContainer = $BossBar
@onready var boss_name_label: Label = $BossBar/VBox/BossName
@onready var boss_progress: ProgressBar = $BossBar/VBox/BossHP

@onready var pause_panel: CenterContainer = $PauseOverlay
@onready var win_panel: CenterContainer = $WinOverlay
@onready var win_title: Label = $WinOverlay/Panel/VBox/WinTitle
@onready var win_stats: Label = $WinOverlay/Panel/VBox/WinStats
@onready var win_stars: HBoxContainer = $WinOverlay/Panel/VBox/WinStars
@onready var btn_next: Button = $WinOverlay/Panel/VBox/BtnNext

@onready var intro_overlay: ColorRect = $LevelIntro
@onready var intro_kicker: Label = $LevelIntro/Center/VBox/Kicker
@onready var intro_title: Label = $LevelIntro/Center/VBox/Title
@onready var intro_story: Label = $LevelIntro/Center/VBox/Story
@onready var intro_foe: TextureRect = $LevelIntro/Center/VBox/StageRow/FoeIcon
@onready var intro_meta: Label = $LevelIntro/Center/VBox/Meta

var intro_callback: Callable = Callable()
var intro_timer: float = 0.0
var intro_active: bool = false

var hp_ring_tex: Array[Texture2D] = [
	preload("res://Assets/Sprites/hp_ring_0.png"),
	preload("res://Assets/Sprites/hp_ring_1.png"),
	preload("res://Assets/Sprites/hp_ring_2.png"),
	preload("res://Assets/Sprites/hp_ring_3.png"),
]
var star_full: Texture2D = preload("res://Assets/Sprites/star_full.png")
var star_empty: Texture2D = preload("res://Assets/Sprites/star_empty.png")
var hp_ring_rect: TextureRect
var hp_ring_t: float = 0.0
var hp_ring_glow: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hp_ring_rect = TextureRect.new()
	hp_ring_rect.custom_minimum_size = Vector2(36, 36)
	hp_ring_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hp_ring_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hp_ring_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hp_ring_rect.texture = hp_ring_tex[3]
	hearts_box.add_child(hp_ring_rect)
	GameManager.hud_updated.connect(_refresh_hud)
	GameManager.boss_updated.connect(_on_boss_updated)
	GameManager.level_completed.connect(_on_level_completed)
	GameManager.life_lost_notice.connect(_on_life_lost_notice)
	GameManager.pause_changed.connect(_on_pause_changed)
	_refresh_hud()
	_refresh_mute_btn()


func _process(delta: float) -> void:
	hp_ring_t += delta
	if hp_ring_rect:
		var hp := clampi(GameManager.health, 0, 3)
		if hp == 1:
			var p := 0.85 + 0.15 * sin(hp_ring_t * 10.0)
			hp_ring_rect.modulate = Color(1.0, p, p, 1.0)
		elif hp == 0:
			hp_ring_rect.modulate = Color(0.68, 0.70, 0.76, 0.92)
		else:
			hp_ring_rect.modulate = Color.WHITE
	var sec := int(GameManager.level_time)
	time_label.text = "%02d:%02d" % [sec / 60, sec % 60]
	if intro_active:
		intro_timer -= delta
		if intro_timer <= 0.0:
			_finish_level_intro()


func _unhandled_input(event: InputEvent) -> void:
	if intro_active:
		if event.is_action_pressed("jump") or event.is_action_pressed("pause") or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
			_finish_level_intro()
		elif event is InputEventMouseButton and event.pressed:
			_finish_level_intro()


func play_level_intro(level_idx: int, total_oranges: int, on_done: Callable) -> void:
	var info: Dictionary = GameManager.LEVELS[clampi(level_idx - 1, 0, GameManager.LEVELS.size() - 1)]
	intro_kicker.text = "УРОВЕНЬ %d" % level_idx
	intro_title.text = str(info["name"]).to_upper()
	intro_story.text = str(info["story"])
	intro_meta.text = "Апельсинов: %d  •  Собери все %d для Истинной концовки!" % [total_oranges, GameManager.TOTAL_GAME_ORANGES]
	var foe_name: String = str(info.get("intro_foe", "knight_red_idle"))
	var fpath := "res://Assets/Sprites/%s.png" % foe_name
	if ResourceLoader.exists(fpath):
		intro_foe.texture = load(fpath)
	intro_overlay.color = info.get("intro_tint", Color(0.10, 0.16, 0.28, 1.0))
	intro_overlay.visible = true
	intro_overlay.modulate.a = 1.0
	intro_active = true
	intro_timer = 2.65
	intro_callback = on_done
	GameManager.is_intro = true


func _finish_level_intro() -> void:
	if not intro_active:
		return
	intro_active = false
	GameManager.is_intro = false
	intro_overlay.visible = false
	if intro_callback.is_valid():
		intro_callback.call()
		intro_callback = Callable()


func show_level_banner(title_text: String, subtitle_text: String) -> void:
	banner_title.text = title_text
	banner_sub.text = subtitle_text
	banner.visible = true
	banner.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(banner, "modulate:a", 1.0, 0.35)
	tw.tween_interval(1.9)
	tw.tween_property(banner, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func() -> void: banner.visible = false)


func _on_life_lost_notice(lives_left: int, cause: String) -> void:
	var cause_ru := "Падение!" if cause == "fall" else ("Шипы!" if cause == "spikes" else "Нокаут!")
	show_level_banner("ЖИЗНЬ −1 (%s)" % cause_ru, "Осталось жизней: %d" % lives_left)


func _refresh_hud() -> void:
	var hp := clampi(GameManager.health, 0, 3)
	if hp_ring_rect:
		hp_ring_rect.texture = hp_ring_tex[hp]
		if hp == 0:
			hp_ring_rect.modulate = Color(0.68, 0.70, 0.76, 0.92)
		else:
			hp_ring_rect.modulate = Color.WHITE
	lives_label.text = "×%d" % GameManager.lives
	oranges_label.text = "%d/%d" % [GameManager.level_oranges, GameManager.level_total_oranges]
	keys_label.text = "Ключ: %d" % GameManager.keys_held
	keys_label.visible = GameManager.keys_held > 0
	var buffs: Array[String] = []
	if GameManager.has_shield:
		buffs.append("🛡")
	if GameManager.speed_timer > 0.0:
		buffs.append("⚡%d" % int(ceil(GameManager.speed_timer)))
	if GameManager.magnet_timer > 0.0:
		buffs.append("🧲%d" % int(ceil(GameManager.magnet_timer)))
	if GameManager.feather_timer > 0.0:
		buffs.append("🪶%d" % int(ceil(GameManager.feather_timer)))
	buffs_label.text = " ".join(buffs)
	buffs_label.visible = buffs.size() > 0
	score_label.text = "Очки: %d" % GameManager.score


func _refresh_mute_btn() -> void:
	btn_mute.text = "🔇" if AudioManager.muted else "🔊"


func _on_boss_updated(active: bool, hp: int, max_hp: int, boss_name: String) -> void:
	boss_bar_wrap.visible = active
	if active:
		boss_name_label.text = boss_name
		boss_progress.max_value = float(max_hp)
		boss_progress.value = float(hp)


func _on_pause_changed(paused: bool) -> void:
	pause_panel.visible = paused


func _on_level_completed(stars: int, oranges: int, total_oranges: int, time_sec: float, level_score: int, is_last: bool) -> void:
	win_panel.visible = true
	win_title.text = "Цитадель пройдена!" if is_last else "Уровень пройден!"
	var s := int(time_sec)
	win_stats.text = "Апельсины: %d / %d  •  Время: %02d:%02d  •  Очки: %d" % [
		oranges, total_oranges, s / 60, s % 60, level_score
	]
	for c in win_stars.get_children():
		c.queue_free()
	for i in range(3):
		var st := TextureRect.new()
		st.custom_minimum_size = Vector2(36, 36)
		st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		st.texture = star_full if i < stars else star_empty
		win_stars.add_child(st)
	btn_next.text = "WELL DONE! (Автозапуск…)" if is_last else "СЛЕДУЮЩИЙ УРОВЕНЬ"
	if is_last:
		var tw := create_tween()
		tw.tween_interval(1.8)
		tw.tween_callback(func() -> void:
			if win_panel.visible and GameManager.current_level >= GameManager.LEVELS.size():
				GameManager.next_level()
		)


func _on_btn_pause_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.toggle_pause()


func _on_btn_mute_pressed() -> void:
	AudioManager.toggle_mute()
	_refresh_mute_btn()


func _on_resume_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.toggle_pause()


func _on_restart_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.restart_level()


func _on_menu_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.go_to_menu()


func _on_next_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.next_level()
