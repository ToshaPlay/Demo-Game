extends SceneTree
## Смоук-тест: меню → уровень → движение → прыжок → цель →
## поражение → рестарт → пауза → победа. Запуск:
##   godot --headless --path Projekt -s res://tests/smoke.gd

var _total := 0
var _phase := 0
var _wait := 0
var _mark_x := 0.0
var _start_y := 0.0
var _min_y := 0.0
var _failed := false


func _fail(msg: String) -> void:
	print("SMOKE FAIL: ", msg)
	_failed = true
	quit(1)


func _ok(msg: String) -> void:
	print("SMOKE ok: ", msg)


## Скрипт -s компилируется до регистрации autoload, поэтому
## обращаемся к GameState только через дерево сцен.
func _gs() -> Node:
	return root.get_node("GameState")


func _initialize() -> void:
	print("SMOKE: started")
	# В headless кадры idle идут быстрее физики — ограничиваем FPS,
	# чтобы счётчики кадров в тесте соответствовали игровому времени.
	Engine.max_fps = 60
	if root.get_node_or_null("GameState") == null:
		_fail("autoload GameState отсутствует")
		return
	if root.get_node_or_null("AudioManager") == null:
		_fail("autoload AudioManager отсутствует")
		return
	var f = ThemeDB.fallback_font
	print("SMOKE: cyrillic font support: ", f != null and f.has_char(0x0416))
	change_scene_to_file("res://node_2d.tscn")
	_phase = 0
	_wait = 0


func _process(_delta: float) -> bool:
	_total += 1
	if _total > 6000:
		_fail("таймаут по кадрам")
		return true
	if _failed:
		return true

	var sc = current_scene

	match _phase:
		0: # меню
			if sc != null and _total > 15:
				var buttons: Array = sc.find_children("*", "Button", true, false)
				var labels: Array = sc.find_children("*", "Label", true, false)
				var has_title := false
				for l in labels:
					if str(l.get("text")).find("СИНИЙ") >= 0:
						has_title = true
				if buttons.size() < 3:
					_fail("в меню меньше 3 кнопок: %d" % buttons.size())
					return true
				if not has_title:
					_fail("заголовок меню не найден (кириллица?)")
					return true
				_ok("меню: %d кнопок, заголовок на месте" % buttons.size())
				_gs().start_new_run()
				_phase = 1
				_wait = 0
		1: # загрузка уровня
			_wait += 1
			if sc != null and sc.name == "Level":
				_phase = 2
				_wait = 0
			elif _wait > 300:
				_fail("уровень не загрузился")
				return true
		2: # физика и структура
			_wait += 1
			if _wait == 40:
				var p = sc.player
				if p == null:
					_fail("игрок не создан")
					return true
				if not p.is_on_floor():
					_fail("игрок не на полу после спавна")
					return true
				if p.hp != 3:
					_fail("hp != 3")
					return true
				var elist: Array = get_nodes_in_group("enemies")
				if elist.size() < 1:
					_fail("нет врагов")
					return true
				var coins := 0
				for c in sc.get_children():
					var s = c.get_script()
					if s != null and str(s.get("resource_path")).find("coin.gd") >= 0:
						coins += 1
				if coins < 1:
					_fail("нет монет")
					return true
				var cam = p.get_node("Camera2D")
				if cam.limit_right < 1000:
					_fail("лимиты камеры не заданы")
					return true
				_ok("уровень: игрок на полу, врагов %d, монет %d, ширина %d" % [elist.size(), coins, cam.limit_right])
				_mark_x = p.global_position.x
				Input.action_press("move_right")
				_phase = 3
				_wait = 0
		3: # движение
			_wait += 1
			if _wait == 40:
				Input.action_release("move_right")
				var p3 = sc.player
				if p3.global_position.x < _mark_x + 30.0:
					_fail("игрок не двигался вправо (%.1f -> %.1f)" % [_mark_x, p3.global_position.x])
					return true
				_ok("движение вправо: %.1f px" % (p3.global_position.x - _mark_x))
				_start_y = p3.global_position.y
				_min_y = _start_y
				Input.action_press("jump")
				_phase = 4
				_wait = 0
		4: # прыжок
			_wait += 1
			var p4 = sc.player
			_min_y = minf(_min_y, p4.global_position.y)
			if _wait == 12:
				Input.action_release("jump")
			if _wait == 55:
				if _min_y > _start_y - 25.0:
					_fail("прыжок слишком низкий (start=%.1f min=%.1f)" % [_start_y, _min_y])
					return true
				_ok("прыжок: поднялся на %.1f px" % (_start_y - _min_y))
				_phase = 5
				_wait = 0
		5: # цель
			_wait += 1
			if _wait == 1:
				var goal = null
				for c in sc.get_children():
					var s = c.get_script()
					if s != null and str(s.get("resource_path")).find("item.gd") >= 0:
						goal = c
				if goal == null:
					_fail("цель (апельсин) не найдена")
					return true
				sc.player.global_position = goal.global_position
				_ok("телепорт к цели")
			if _wait == 75:
				var ui5 = sc.get_node("UI")
				if ui5 == null or not ui5.complete_panel.visible:
					_fail("панель завершения уровня не появилась")
					return true
				_ok("уровень пройден: панель показана")
				_gs().continue_after_level()
				_phase = 6
				_wait = 0
		6: # уровень 2 + поражение
			_wait += 1
			if sc != null and sc.name == "Level" and sc.get("player") != null:
				if _gs().level_idx != 1:
					_fail("level_idx != 1 после continue")
					return true
				if _wait == 40:
					_ok("уровень 2 загружен")
					sc.player.die()
				if _wait == 120:
					var ui6 = sc.get_node("UI")
					if ui6 == null or not ui6.game_over_panel.visible:
						_fail("панель поражения не появилась")
						return true
					_ok("поражение: панель показана")
					_gs().retry_level()
					_phase = 7
					_wait = 0
			elif _wait > 300:
				_fail("уровень 2 не загрузился")
				return true
		7: # рестарт + пауза
			_wait += 1
			if sc != null and sc.name == "Level" and sc.get("player") != null:
				if _wait == 30:
					if sc.player.hp != 3:
						_fail("после рестарта hp != 3")
						return true
					_ok("рестарт уровня работает")
					sc.get_node("UI").pause_requested.emit()
				if _wait == 45:
					if not paused:
						_fail("пауза не включилась")
						return true
					_ok("пауза включена")
					sc.get_node("UI").resume_requested.emit()
				if _wait == 60:
					if paused:
						_fail("пауза не выключилась")
						return true
					_ok("пауза выключена")
					_gs().go_to_menu()
					_phase = 8
					_wait = 0
			elif _wait > 300:
				_fail("уровень не перезагрузился после рестарта")
				return true
		8: # меню → победа
			_wait += 1
			if sc != null and sc.name == "Node2D" and _wait > 10:
				_gs().go_to_victory()
				_phase = 9
				_wait = 0
			elif _wait > 300:
				_fail("меню не вернулось")
				return true
		9: # финал
			_wait += 1
			if sc != null and _wait > 10:
				if sc.get_class() != "VideoStreamPlayer":
					_fail("экран победы не загрузился: " + sc.get_class())
					return true
				_ok("экран победы загружен")
				print("SMOKE: ALL OK")
				quit(0)
				return true
			elif _wait > 300:
				_fail("экран победы не загрузился")
				return true
	return false
