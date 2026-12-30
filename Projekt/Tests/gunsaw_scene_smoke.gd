extends SceneTree

## Integration smoke test for the real Gauntlet scene. Run with an isolated
## XDG_DATA_HOME/HOME so this does not touch the player's save or settings.
func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed = load("res://Levels/gunsaw_gauntlet.tscn")
	if packed == null:
		push_error("GAUNTLET_SCENE_LOAD_FAILED")
		quit(1)
		return
	var scene = packed.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	if scene.phase != "setup":
		push_error("GAUNTLET_UNEXPECTED_PHASE: " + String(scene.phase))
		quit(1)
		return

	scene.run_seed = "TEST-SEED"
	scene.daily_challenge = false
	scene.arena_mode = "random"
	scene._start_fight()
	await process_frame
	if scene.phase != "fight" or scene.active_run_config.is_empty():
		push_error("GAUNTLET_FIGHT_START_FAILED")
		quit(1)
		return
	if String(scene.active_run_config.get("seed", "")) != "TEST-SEED":
		push_error("GAUNTLET_SEED_NOT_CONSUMED")
		quit(1)
		return
	if String(scene.active_run_config.get("cur_arena", "")) == "random":
		push_error("GAUNTLET_ARENA_NOT_RESOLVED")
		quit(1)
		return

	scene.score = 100
	scene.wave_num = 3
	scene._finalize_run_record(false)
	if scene.ext_store.get("history", []).size() != 1:
		push_error("GAUNTLET_HISTORY_NOT_WRITTEN")
		quit(1)
		return
	if String(scene.last_rec_key).is_empty():
		push_error("GAUNTLET_RECORD_KEY_MISSING")
		quit(1)
		return
	print("GAUNTLET_SCENE_SMOKE=PASS")
	quit(0)
