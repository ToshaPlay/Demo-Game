extends SceneTree

## Focused runtime checks for wave-completion parity. The scene is real; only
## the current wave/enemy list is prepared so each boundary can be tested quickly.

var failures: Array = []


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		printerr("FAIL: " + message)


func completion_scenario(scene, boss: bool, endless: bool, wave: int, no_heal: bool) -> Dictionary:
	scene._start_fight()
	scene.phase = "fight"
	scene.hero_skin = "rift"
	scene.arena_mode = "rift"
	scene.cur_arena = "rift"
	scene.run_seed = "TEST-SEED"
	scene.daily_challenge = false
	scene.daily_date = ""
	scene.hard_mode = false
	scene.mods = {"melee_only": false, "one_shot": false, "turbo": false, "no_heal": no_heal}
	scene.boss_rush = boss
	scene.endless_mode = endless
	scene.wave_num = wave
	scene.pending_wave = wave
	scene.wave_delay_t = 0.0
	scene.hp = 10
	scene.hp_disp = 10.0
	scene.last_stand_used = true
	scene.last_stand_active = false
	scene.enemies.clear()
	scene.ambush_queue.clear()
	scene.projs.clear()
	scene.capsules.clear()
	scene.wave_event = ""
	scene.ext_store["achs"] = {}
	scene._process(0.0)
	return {
		"phase": scene.phase,
		"wave": scene.wave_num,
		"pending": scene.pending_wave,
		"hp": scene.hp,
		"achs": scene.ext_store.get("achs", {}),
	}


func _run() -> void:
	var packed = load("res://Levels/gunsaw_gauntlet.tscn")
	if packed == null:
		printerr("GAUNTLET_COMPLETION_LOAD_FAILED")
		quit(1)
		return
	var scene = packed.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var result := completion_scenario(scene, true, false, 3, true)
	check(int(result["hp"]) == 10, "boss rush no_heal must not heal")
	check(int(result["pending"]) == 4, "boss rush continues after wave 3")

	result = completion_scenario(scene, true, false, 3, false)
	check(int(result["hp"]) == 14, "boss rush heals before the final wave")
	check(int(result["pending"]) == 4, "boss rush normal continuation")

	result = completion_scenario(scene, true, false, 15, false)
	check(String(result["phase"]) == "win_cutscene", "boss rush final wave starts win cutscene")
	check(int(result["hp"]) == 10, "boss rush final wave does not heal")
	check(bool(result["achs"].get("boss_rush_win", false)), "boss rush completion achievement")

	result = completion_scenario(scene, false, true, 28, false)
	check(int(result["pending"]) == 29, "endless advances from 28 to 29")
	check(bool(result["achs"].get("endless_25", false)), "endless 25 achievement")
	check(not bool(result["achs"].get("endless_30", false)), "endless 30 not unlocked at wave 28")

	result = completion_scenario(scene, false, true, 29, false)
	check(int(result["pending"]) == 30, "endless advances from 29 to 30")
	check(bool(result["achs"].get("endless_30", false)), "endless 30 achievement on entering wave 30")

	if failures.is_empty():
		print("GAUNTLET_COMPLETION_TESTS=PASS")
		quit(0)
	else:
		printerr("GAUNTLET_COMPLETION_TESTS=FAIL count=%d" % failures.size())
		quit(1)


func _initialize() -> void:
	call_deferred("_run")
