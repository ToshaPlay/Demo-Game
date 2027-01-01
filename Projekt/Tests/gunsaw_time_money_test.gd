extends SceneTree

## Focused real-scene regression for the single-round Time Money mode.
## Run with an isolated HOME/XDG_DATA_HOME so result finalization cannot touch
## the player's save or settings.

const Rules = preload("res://Scripts/gunsaw_gauntlet_rules.gd")
const TimeMoneyLines = preload("res://Scripts/gunsaw_time_money_lines.gd")

var failures: Array = []
var audio_manager: Node = null


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		printerr("FAIL: " + message)


func prepare_fight(scene, seed_text: String) -> void:
	scene.ext_store = Rules.empty_store()
	scene.time_money = true
	scene.endless_mode = false
	scene.boss_rush = false
	scene.daily_challenge = false
	scene.hero_skin = "1x"
	scene.arena_mode = "rift"
	scene.cur_arena = "rift"
	scene.run_seed = seed_text
	scene.hard_mode = false
	scene.mods = {"melee_only": false, "one_shot": false, "turbo": false, "no_heal": true}
	scene._start_fight()
	scene.wave_delay_t = 0.0
	scene._materialize_wave()
	scene.invuln = 999.0
	scene.last_stand_used = true
	scene.hit_stop = 0.0
	scene.fin_slow_t = 0.0
	for enemy in scene.enemies:
		enemy["atk_cd"] = 999.0
		enemy["st_t"] = 999.0


func kill_enemy(scene, index: int) -> void:
	scene._hurt_enemy(scene.enemies[index], 9999, false, true)
	scene.hit_stop = 0.0
	scene.fin_slow_t = 0.0


func make_silent_stream() -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.stereo = false
	stream.data = PackedByteArray()
	stream.data.resize(2048)
	stream.data.fill(0)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = 2048
	return stream


func ensure_test_audio_streams() -> void:
	if audio_manager == null:
		return
	# Some headless test builds have no WAV import loaders. The actual WAV
	# files are checked by the browser test; use silent streams only as a
	# fixture when the engine could not import them.
	for bname in audio_manager.BGM_NAMES:
		if not audio_manager.bgm_streams.has(bname):
			audio_manager.bgm_streams[bname] = make_silent_stream()
	for stage in [3, 2, 1]:
		if not audio_manager.survival_layer_streams.has(stage):
			audio_manager.survival_layer_streams[stage] = make_silent_stream()


func check_layer_assets() -> void:
	if audio_manager == null:
		return
	for stage in [3, 2, 1]:
		var layer_path: String = audio_manager.TIME_MONEY_LAYER_PATHS[stage]
		var raw_exists := FileAccess.file_exists(layer_path)
		var resource_exists := ResourceLoader.exists(layer_path)
		check(raw_exists or resource_exists, "Godot layer asset exists: " + layer_path)
		# Imported projects can validate the real resource too. The existence
		# check above still runs in headless builds without an import cache.
		if resource_exists:
			var stream = load(layer_path)
			if stream != null:
				check(stream is AudioStreamWAV and stream.data.size() > 0, "Godot imports layer asset: " + layer_path)
				if stream is AudioStreamWAV:
					check(is_equal_approx(stream.get_length(), 98.0), "Godot layer has the expected duration: " + layer_path)


func check_layer_volumes(stage: int, label: String) -> void:
	if audio_manager == null:
		check(false, label + ": audio manager is missing")
		return
	check(audio_manager.time_money_layers_active, label + ": three-part group is active")
	check(audio_manager.survival_layer_players.size() == 3, label + ": exactly three players")
	if audio_manager.survival_layer_players.size() != 3:
		return
	for index in range(3):
		var player: AudioStreamPlayer = audio_manager.survival_layer_players[index]
		var expected_db := linear_to_db(0.20) if index == 3 - stage else -80.0
		check(is_equal_approx(player.volume_db, expected_db), "%s: part %d has the correct gain" % [label, index])
		check(is_equal_approx(player.pitch_scale, 1.0), "%s: part %d keeps unit pitch" % [label, index])


func check_wall_bounce_flight(scene, seed_text: String, left: bool, hero_x: float = 480.0) -> void:
	prepare_fight(scene, seed_text)
	scene.px = hero_x
	scene.py = 258.0
	scene.vx = 0.0
	scene.vy = 0.0
	scene.invuln = 999.0
	scene.hp = 20
	scene.projs.clear()
	for enemy in scene.enemies:
		enemy["atk_cd"] = 999.0
		enemy["st_t"] = 999.0
		enemy["jump_cd"] = 999.0
		enemy["dodge_cd"] = 999.0
	for i in range(1, scene.enemies.size()):
		var other: Dictionary = scene.enemies[i]
		other["freeze_t"] = 999.0
		other["x"] = (850.0 + i * 20.0) if left else (100.0 - i * 20.0)
		other["vx"] = 0.0
		other["vy"] = 0.0
	var enemy: Dictionary = scene.enemies[0]
	enemy["x"] = 23.9 if left else 936.1
	enemy["y"] = 260.0
	enemy["vx"] = -200.0 if left else 200.0
	enemy["vy"] = 0.0
	enemy["state"] = "move"
	enemy["st_t"] = 0.0
	enemy["grounded"] = true
	enemy["wall_bounce_t"] = 0.0
	enemy["wall_bounce_cd"] = 0.0
	enemy["wall_bounce_crossed"] = false
	var crossed := false
	var crossed_y := 9999.0
	var retreated := false
	for frame in range(260):
		scene.hit_stop = 0.0
		scene.fin_slow_t = 0.0
		scene.paused = false
		scene._process(1.0 / 60.0)
		if bool(enemy["wall_bounce_crossed"]) and not crossed:
			crossed = true
			crossed_y = float(enemy["y"])
		if crossed and float(enemy["wall_bounce_t"]) > 0.0 and signf(float(enemy["vx"])) == float(enemy["wall_bounce_retreat_dir"]):
			retreated = true
		if crossed and float(enemy["wall_bounce_t"]) <= 0.0:
			break
	check(crossed, "Godot wall bounce crosses the hero from " + ("left" if left else "right"))
	check(crossed_y < 220.0, "Godot wall bounce is airborne over the hero")
	check(retreated, "Godot wall bounce retreats after crossing")


func check_wall_bounce_attack(scene) -> void:
	prepare_fight(scene, "TIME-WALL-ATTACK")
	scene.px = 480.0
	scene.py = 258.0
	scene.vx = 0.0
	scene.vy = 0.0
	scene.invuln = 999.0
	scene.projs.clear()
	for other in scene.enemies:
		other["atk_cd"] = 999.0
		other["st_t"] = 999.0
	var enemy: Dictionary = scene.enemies[0]
	enemy["x"] = 24.0
	enemy["y"] = 260.0
	enemy["vx"] = -100.0
	enemy["vy"] = 0.0
	enemy["state"] = "move"
	enemy["st_t"] = 0.0
	enemy["atk_cd"] = 0.0
	enemy["glitch_t"] = 0.0
	enemy["wall_bounce_t"] = 0.0
	enemy["wall_bounce_cd"] = 0.0
	scene.hit_stop = 0.0
	scene.fin_slow_t = 0.0
	scene._process(1.0 / 60.0)
	check(float(enemy["atk_cd"]) > 0.0, "Godot wall impact does not disable enemy attacks")
	check(float(enemy["wall_bounce_t"]) > 0.0 and float(enemy["vy"]) < 0.0, "Godot attack does not cancel the wall jump")


func check_music_guards(scene) -> void:
	prepare_fight(scene, "TIME-MUSIC-GUARDS")
	if audio_manager == null or audio_manager.bgm_player == null:
		check(false, "Godot music guard requires a BGM player")
		return
	for player in audio_manager.survival_layer_players:
		player.pitch_scale = 1.5
	scene.paused = true
	scene._process(0.1)
	for player in audio_manager.survival_layer_players:
		check(is_equal_approx(player.pitch_scale, 1.0), "Godot pause resets every stale pitch")
	scene.paused = false
	for player in audio_manager.survival_layer_players:
		player.pitch_scale = 1.5
	scene.hp = 1
	scene.hp_disp = 1.0
	scene.trauma_a = 1.0
	scene._process(0.1)
	for player in audio_manager.survival_layer_players:
		check(is_equal_approx(player.pitch_scale, 1.0), "Godot low HP never warps Time Money BGM")
	check(audio_manager.current_bgm == "survival", "Godot low HP keeps the Survival track")

	prepare_fight(scene, "TIME-MUSIC-LAST-STAND")
	scene.hero_skin = "crow"
	scene.last_stand_used = false
	scene.hp = 1
	scene.invuln = 0.0
	scene._damage_hero("baron", 5, 100.0)
	check(scene.phase == "last_stand", "Godot Last Stand is reachable in Time Money")
	check(audio_manager.current_bgm == "survival", "Godot Last Stand does not replace Time Money music")
	scene.last_stand_t = 0.81
	scene._process(0.02)
	check(audio_manager.current_bgm == "survival", "Godot Last Stand transition keeps Survival")
	scene._finish_last_stand()
	check(scene.phase == "fight", "Godot returns from Last Stand to the fight")
	check(audio_manager.current_bgm == "survival", "Godot return from Last Stand keeps Survival")
	check(is_equal_approx(audio_manager.bgm_player.pitch_scale, 1.0), "Godot Last Stand return preserves unit pitch")
	check_layer_volumes(scene.time_money_music_stage, "Godot Last Stand return")
	audio_manager.bgm_player.pitch_scale = 1.5
	audio_manager.play_bgm("survival")
	check(is_equal_approx(audio_manager.bgm_player.pitch_scale, 1.0), "Godot cached Survival play resets pitch")
	scene._apply_time_money_music()
	check(audio_manager.time_money_layers_active, "Godot replaces a playing generic Survival track with Time Money layers")
	check_layer_volumes(scene.time_money_music_stage, "Godot generic Survival recovery")
	if audio_manager.bgm_streams.has("survival"):
		audio_manager.bgm_player.pitch_scale = 1.5
		audio_manager._start_bgm_with_fade("survival", 0.0)
		check(is_equal_approx(audio_manager.bgm_player.pitch_scale, 1.0), "Godot fade restart resets pitch")


func _run() -> void:
	var packed = load("res://Levels/gunsaw_gauntlet.tscn")
	if packed == null:
		printerr("GODOT_TIME_MONEY_LOAD_FAILED")
		quit(1)
		return
	var scene = packed.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	audio_manager = root.get_node_or_null("/root/AudioManager")
	check_layer_assets()
	ensure_test_audio_streams()
	scene.set_process(false)

	prepare_fight(scene, "TIME-SEED")
	check(audio_manager != null and audio_manager.bgm_player != null, "Godot BGM player is available")
	check_layer_volumes(3, "stage three")
	check(scene.phase == "fight" and scene._current_mode() == "time_money", "Time Money starts directly in its own mode")
	check(scene.enemies.size() == 3 and scene.pending_spawns.is_empty() and scene.ambush_queue.is_empty(), "exactly three enemies and no reinforcements")
	var ids: Array = []
	for enemy in scene.enemies:
		ids.append(String(enemy["id"]))
		var expected_hp: int = Rules.TIME_MONEY_HP_BONUS + int(enemy["sp"]["hp"]) + (2 if String(enemy["id"]) == "baron" else 0)
		check(int(enemy["hp"]) == expected_hp, "Time Money HP includes the base species HP")
		check(int(enemy["max_hp"]) == expected_hp, "Time Money max HP uses the same formula")
	check(ids.size() == 3 and ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2], "three random enemies are distinct")
	check(TimeMoneyLines.LINES.size() == 15, "all species have a Time Money-only dialogue pool")
	for enemy in scene.enemies:
		var pack: Dictionary = TimeMoneyLines.LINES.get(String(enemy["id"]), {})
		for kind in ["spawn", "attack", "dodge", "hurt", "death", "wall_bounce", "blackout", "blood_rain", "low_grav", "storm", "gold_rush"]:
			var mode_arr: Array = pack.get(kind, [])
			check(not mode_arr.is_empty(), "Time Money dialogue category is populated: " + kind)
	scene.speech_bubbles.clear()
	scene._enemy_say(scene.enemies[0], "wall_bounce", true)
	check(not scene.speech_bubbles.is_empty(), "Godot wall bounce has an exclusive reaction")

	scene.wave_delay_t = 5.0
	var intermission_before: float = scene.time_money_timer
	scene._process(0.1)
	check(scene.time_money_timer == intermission_before, "spawn/intermission overlay preserves the exact timer")
	scene.wave_delay_t = 0.0

	var before: float = scene.time_money_timer
	scene._process(0.25)
	check(scene.time_money_timer < before, "active timer ticks")
	var after_tick: float = scene.time_money_timer
	kill_enemy(scene, 0)
	check(scene.time_money_music_stage == 2, "three-to-two enemies selects music stage two before hit-stop")
	check_layer_volumes(2, "stage two immediate switch")
	scene._process(0.1)
	check(scene.time_money_timer < after_tick, "a kill never resets the continuous timer")
	kill_enemy(scene, 1)
	check(scene.time_money_music_stage == 1, "two-to-one enemies selects music stage one before hit-stop")
	check_layer_volumes(1, "stage one immediate switch")
	scene._process(0.1)
	if audio_manager != null:
		for player in audio_manager.survival_layer_players:
			player.pitch_scale = 1.5
		scene.paused = true
		scene._process(0.1)
		for player in audio_manager.survival_layer_players:
			check(is_equal_approx(player.pitch_scale, 1.0), "pause never preserves a stale pitch")
		scene.paused = false

	scene.paused = true
	var paused_before: float = scene.time_money_timer
	scene._process(1.0)
	check(scene.time_money_timer == paused_before, "pause preserves the exact remaining value")
	scene.paused = false
	scene.hit_stop = 0.5
	var hit_before: float = scene.time_money_timer
	scene._process(0.1)
	check(scene.time_money_timer == hit_before, "hit-stop preserves the exact remaining value")
	scene.hit_stop = 0.0
	scene.fin_slow_t = 0.5
	var slow_before: float = scene.time_money_timer
	scene._process(0.1)
	check(scene.time_money_timer == slow_before, "slow-motion animation preserves the exact remaining value")

	scene.fin_slow_t = 0.0
	kill_enemy(scene, 2)
	scene._process(0.02)
	check(scene.phase == "time_money_result" and scene.time_money_outcome == "clear", "last enemy completes the round")
	check(scene.run_finalized and scene.ext_store["history"].size() == 1, "completion finalizes exactly one record")

	# Exercise the real final-kill path: _hurt_enemy starts fin_slow_t, and the
	# next process frame must not consume the round timer during that animation.
	prepare_fight(scene, "TIME-FINAL-SLOW")
	scene.enemies[0]["dead"] = true
	scene.enemies[1]["dead"] = true
	scene._hurt_enemy(scene.enemies[2], 9999, false, true)
	scene.hit_stop = 0.0
	check(scene.fin_slow_t > 0.0, "final kill starts slow-motion")
	var final_slow_before: float = scene.time_money_timer
	scene._process(0.1)
	check(scene.time_money_timer == final_slow_before, "final-kill slow-motion freezes the timer")
	check(scene.fin_slow_t < 0.34, "slow-motion animation still advances")
	check(scene.phase == "time_money_result" and scene.time_money_outcome == "clear", "final slow-motion still completes the round")

	prepare_fight(scene, "TIME-TIMEOUT")
	scene.time_money_timer = 0.05
	scene._process(0.1)
	check(scene.phase == "time_money_result" and scene.time_money_outcome == "timeout", "zero timer has a dedicated failure result")

	prepare_fight(scene, "TIME-DEATH")
	scene.ext_store["settings"]["glory_kills"] = false
	scene.hero_skin = "1x"
	scene.last_stand_used = true
	scene.hp = 1
	scene.invuln = 0.0
	scene._damage_hero("baron", 5, 100.0)
	check(scene.phase == "time_money_result" and scene.time_money_outcome == "death", "disabled glory-kill death finishes the round")

	prepare_fight(scene, "TIME-GK")
	scene.ext_store["settings"]["glory_kills"] = true
	scene.hero_skin = "1x"
	scene.last_stand_used = true
	scene.hp = 1
	scene.invuln = 0.0
	scene._damage_hero("baron", 5, 100.0)
	check(scene.phase == "glory_kill" and scene.gk_time_money_run, "enabled glory-kill keeps its cinematic")
	var glory_before: float = scene.time_money_timer
	scene._process(0.2)
	check(scene.time_money_timer == glory_before, "glory-kill overlay preserves the timer")
	scene._finish_glory_kill()
	check(scene.phase == "time_money_result" and scene.time_money_outcome == "death", "glory-kill death uses the Time Money result")

	prepare_fight(scene, "TIME-WALL")
	scene.px = 100.0
	scene.py = 258.0
	scene.vx = 0.0
	scene.vy = 0.0
	var wall_enemy: Dictionary = scene.enemies[0]
	wall_enemy["x"] = 24.0
	wall_enemy["y"] = 260.0
	wall_enemy["vx"] = -200.0
	wall_enemy["vy"] = 0.0
	wall_enemy["st_t"] = 0.0
	wall_enemy["atk_cd"] = 999.0
	wall_enemy["state"] = "move"
	wall_enemy["grounded"] = true
	wall_enemy["wall_bounce_t"] = 0.0
	wall_enemy["wall_bounce_cd"] = 0.0
	scene.speech_bubbles.clear()
	scene._update_enemies(0.016)
	check(float(wall_enemy["wall_bounce_t"]) > 0.0, "Godot crossing the left wall starts a wall bounce")
	check(float(wall_enemy["vy"]) < 0.0, "Godot wall bounce starts an immediate upward jump")
	check(float(wall_enemy["vx"]) > 0.0, "Godot left-wall bounce moves inward over the hero")
	check(not scene.speech_bubbles.is_empty(), "Godot wall impact speaks a Time Money-only line")
	for hero_x in [18.0, 24.0, 100.0, 480.0, 900.0, 936.0, 942.0]:
		check_wall_bounce_flight(scene, "TIME-WALL-LEFT-%d" % int(hero_x), true, hero_x)
		check_wall_bounce_flight(scene, "TIME-WALL-RIGHT-%d" % int(hero_x), false, hero_x)
	check_wall_bounce_attack(scene)
	check_music_guards(scene)

	if failures.is_empty():
		print("GODOT_TIME_MONEY_TESTS=PASS")
		quit(0)
	else:
		printerr("GODOT_TIME_MONEY_TESTS=FAIL count=%d" % failures.size())
		quit(1)


func _initialize() -> void:
	call_deferred("_run")
