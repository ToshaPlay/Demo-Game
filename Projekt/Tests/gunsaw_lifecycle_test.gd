extends SceneTree

const Rules = preload("res://Scripts/gunsaw_gauntlet_rules.gd")

## Real-scene regression for ambush release, intermission, and run finalization.
## The scene process callback is disabled so each manual _process step is exact.

var failures: Array = []


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		printerr("FAIL: " + message)


func living_count(scene) -> int:
	var count := 0
	for enemy in scene.enemies:
		if not bool(enemy.get("dead", true)):
			count += 1
	return count


func prepare_fight(scene) -> void:
	scene.ext_store = Rules.empty_store()
	scene._start_fight()
	scene.phase = "fight"
	scene.hero_skin = "rift"
	scene.arena_mode = "rift"
	scene.cur_arena = "rift"
	scene.run_seed = "LIFECYCLE-SEED"
	scene.daily_challenge = false
	scene.daily_date = ""
	scene.hard_mode = false
	scene.boss_rush = false
	scene.endless_mode = false
	scene.mods = {"melee_only": false, "one_shot": false, "turbo": false, "no_heal": true}
	scene.hp = 10
	scene.hp_disp = 10.0
	scene.invuln = 999.0
	scene.last_stand_used = true
	scene.last_stand_active = false
	scene.paused = false
	scene.hit_stop = 0.0
	scene.fin_slow_t = 0.0
	scene.web_t = 0.0
	scene.projs.clear()
	scene.capsules.clear()
	scene.barrels.clear()
	scene.ext_store["achs"] = {}


func prepare_ambush(scene) -> void:
	prepare_fight(scene)
	# Wave 6 has four planned enemies. Two start active and two are queued.
	scene._queue_wave(6, 0.0)
	scene.wave_event = "ambush"
	scene.pending_spawns = scene.pending_spawns.slice(0, 4)
	scene._materialize_wave()
	check(scene.enemies.size() == 2 and scene.ambush_queue.size() == 2, "ambush setup must have two active and two queued enemies")
	for enemy in scene.enemies:
		enemy["hp"] = 1
		scene._hurt_enemy(enemy, 2, true, true)
	scene.ambush_t = 0.001
	scene.hit_stop = 0.0
	scene.fin_slow_t = 0.0


func _run() -> void:
	var packed = load("res://Levels/gunsaw_gauntlet.tscn")
	if packed == null:
		printerr("GAUNTLET_LIFECYCLE_LOAD_FAILED")
		quit(1)
		return
	var scene = packed.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	scene.set_process(false)

	prepare_ambush(scene)
	scene._process(0.02)
	check(scene.ambush_queue.size() == 1, "browser/Godot ambush cadence must release one enemy per tick")
	check(living_count(scene) == 1, "first ambush release must leave one living enemy")
	check(scene.wave_num == 6 and scene.pending_wave == 6, "first ambush release must not clear the wave")
	if not failures.is_empty():
		printerr("GAUNTLET_LIFECYCLE_TESTS=FAIL count=%d" % failures.size())
		quit(1)
		return

	# Kill the active enemy, then release the final queued enemy. It must count
	# as alive before the wave-clear transition is evaluated.
	for enemy in scene.enemies:
		if not bool(enemy.get("dead", true)):
			enemy["hp"] = 1
			scene._hurt_enemy(enemy, 2, true, true)
	scene.ambush_t = 0.001
	scene.hit_stop = 0.0
	scene.fin_slow_t = 0.0
	scene._process(0.02)
	check(scene.ambush_queue.is_empty(), "last ambush enemy must be released")
	check(living_count(scene) == 1, "last released ambush enemy must remain alive")
	check(scene.wave_num == 6 and scene.pending_wave == 6, "last ambush release must not clear the wave early")

	for enemy in scene.enemies:
		if not bool(enemy.get("dead", true)):
			enemy["hp"] = 1
			scene._hurt_enemy(enemy, 2, true, true)
	scene.hit_stop = 0.0
	scene.fin_slow_t = 0.0
	scene._process(0.02)
	check(scene.wave_num == 7 and scene.pending_wave == 7, "clearing the last enemy must queue exactly one next wave")
	check(scene.wave_delay_t > 0.0 and scene.enemies.is_empty(), "next wave must start in intermission")
	check(scene.ext_store.get("history", []).is_empty(), "wave clear must not finalize the run")

	# Manual intermission holds its timer and Space materializes the wave once.
	scene.ext_store["settings"]["intermission_mode"] = "manual"
	var held_delay: float = scene.wave_delay_t
	scene._process(0.1)
	check(is_equal_approx(scene.wave_delay_t, held_delay), "manual intermission must not auto-advance")
	var continue_event := InputEventKey.new()
	continue_event.keycode = KEY_SPACE
	continue_event.pressed = true
	scene._input(continue_event)
	check(scene.wave_delay_t == 0.0 and scene.pending_spawns.is_empty(), "manual Space must consume the pending wave")
	check(not scene.enemies.is_empty(), "manual Space must materialize enemies")

	# Auto intermission advances through the normal process callback.
	prepare_fight(scene)
	scene.ext_store["settings"]["intermission_mode"] = "auto"
	scene._queue_wave(7, 0.05)
	scene._process(0.06)
	check(scene.wave_delay_t == 0.0 and not scene.enemies.is_empty(), "auto intermission must materialize the next wave")

	# Repeated entry calls and process frames must not duplicate a run record.
	prepare_fight(scene)
	scene.score = 123
	scene.wave_num = 4
	scene._enter_gameover()
	scene._enter_gameover()
	scene._process(0.02)
	check(scene.phase == "gameover" and scene.run_finalized, "gameover must be finalized")
	check(scene.ext_store.get("history", []).size() == 1, "repeated gameover entry must write one history entry")
	scene._start_fight()
	scene._enter_win()
	scene._enter_win()
	scene._process(0.02)
	check(scene.phase == "win" and scene.run_finalized, "win must be finalized")
	check(scene.ext_store.get("history", []).size() == 2, "repeated win entry must write exactly one additional history entry")

	if failures.is_empty():
		print("GAUNTLET_LIFECYCLE_TESTS=PASS")
		quit(0)
	else:
		printerr("GAUNTLET_LIFECYCLE_TESTS=FAIL count=%d" % failures.size())
		quit(1)


func _initialize() -> void:
	call_deferred("_run")
