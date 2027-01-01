extends SceneTree

const Rules = preload("res://Scripts/gunsaw_gauntlet_rules.gd")
const Ext = preload("res://Scripts/gunsaw_rift_ext.gd")

var failures: Array = []


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		printerr("FAIL: " + message)


func base_config() -> Dictionary:
	return {
		"hero_skin": "rift", "arena_mode": "random", "cur_arena": "rift",
		"mode": "standard", "hard_mode": false, "mods": {},
		"seed": "TEST-SEED", "daily_date": "",
	}


func run_tests() -> void:
	check(Rules.hash32("TEST-SEED") == 2206346221, "FNV-1a vector")
	check(Rules.seed_token("TEST-SEED") == "544553542d53454544", "seed token is UTF-8 hex")
	check(Rules.normalize_seed("🍊".repeat(20)) == "🍊".repeat(20), "seed limit counts Unicode code points")
	check(Rules.normalize_seed("a🍊".repeat(20)) == ("a🍊".repeat(20)).substr(0, 32), "mixed Unicode seed limit")
	check(Rules.seed_token("🍊".repeat(20)).length() == 160, "Unicode seed token uses complete UTF-8 sequences")
	check(Rules.normalize_seed("\u00a0abc\u2003\ufeff") == "abc", "Unicode seed edges are trimmed like JavaScript")
	var alias_config := {
		"heroSkin": "nut", "arenaMode": "xmas", "curArena": "exe", "hardMode": true,
		"dailyDate": "2026-12-19", "seed": "X",
	}
	var alias_id := Rules.identity(alias_config)
	check(String(alias_id["hero_skin"]) == "nut" and String(alias_id["arena_mode"]) == "xmas", "camelCase config aliases")
	check(String(alias_id["cur_arena"]) == "exe" and bool(alias_id["hard_mode"]), "camelCase arena and hard mode")
	check(String(alias_id["daily_date"]) == "2026-12-19", "camelCase daily date alias")
	var null_id := Rules.identity({"hero_skin": null, "arena_mode": null, "cur_arena": null, "seed": null})
	check(String(null_id["hero_skin"]) == "rift" and String(null_id["arena_mode"]) == "rift", "null config values use safe defaults")
	var base := base_config()
	var base_key := Rules.record_key(base)
	var variants := [
		{"hero_skin": "nut"}, {"arena_mode": "xmas"}, {"cur_arena": "xmas"},
		{"mode": "endless"}, {"hard_mode": true}, {"mods": {"turbo": true}},
		{"seed": "OTHER"}, {"daily_date": "2026-12-19", "mode": "daily"},
	]
	for variant in variants:
		var changed := base.duplicate(true)
		changed.merge(variant, true)
		check(Rules.record_key(changed) != base_key, "record key separates " + str(variant))

	var old_v2_record := Rules.sanitize_record({"wins": 2, "runs": 4, "best_score": 700})
	check(int(old_v2_record["completions"]) == 2, "legacy v2 wins initialize completions")

	var store := Rules.empty_store()
	var first := Rules.apply_run(store, base, {"kills": 2, "max_combo": 4, "max_rank": 2}, 100, 3, false, 100)
	check(not bool(first["had_previous"]), "first run has no previous category record")
	check(bool(first["flags"]["score"]) and bool(first["flags"]["wave"]), "score and wave detected independently")
	check(bool(first["flags"]["combo"]) and bool(first["flags"]["rank"]), "combo and rank detected independently")
	check(not bool(first["flags"]["mode_completion"]), "loss is not a completion")
	var second := Rules.apply_run(first["store"], base, {"max_combo": 9, "max_rank": 2}, 100, 3, true, 101)
	check(bool(second["had_previous"]), "second run sees the existing category record")
	check(bool(second["flags"]["combo"]) and not bool(second["flags"]["score"]), "only improved combo is new")
	check(bool(second["flags"]["mode_completion"]), "first mode completion is new")
	var third := Rules.apply_run(second["store"], base, {"max_combo": 9, "max_rank": 2}, 100, 3, true, 102)
	check(not bool(third["flags"]["mode_completion"]), "repeat completion is not a first-completion record")
	var null_completion := Rules.sanitize_record({"wins": 2, "completions": null})
	check(int(null_completion["completions"]) == 2, "null completions fall back to legacy wins")
	check(int(Rules.sanitize_record({"best_score": "9".repeat(40)})["best_score"]) == 0, "unsafe integers are rejected without overflow")
	check(not bool(Rules.new_record_flags({"wins": 2, "completions": null}, {}, 0, 1, true)["mode_completion"]), "null completions do not look like a first completion")
	var camel_stats := Rules.apply_run(Rules.empty_store(), base, {"overKills": 7, "eliteKills": 3, "barrelKills": 2, "maxCombo": 9, "maxRank": 4}, 10, 2, false, 103)
	check(int(camel_stats["record"]["best_overkills"]) == 7, "camelCase overKills statistic")
	check(int(camel_stats["record"]["best_elite_kills"]) == 3 and int(camel_stats["record"]["best_barrel_kills"]) == 2, "camelCase elite and barrel statistics")
	var history_store := Rules.empty_store()
	for i in range(30):
		history_store = Rules.apply_run(history_store, base, {"max_combo": i}, i, 1, false, i)["store"]
	check(history_store["history"].size() == Rules.HISTORY_LIMIT, "history is bounded to 25 runs")
	check(int(history_store["history"][0]["timestamp"]) == 29, "history keeps newest run first")

	var wave_a := Rules.build_wave("TEST-SEED", 3, "standard", "rift")
	var wave_b := Rules.build_wave("TEST-SEED", 3, "standard", "rift")
	check(JSON.stringify(wave_a) == JSON.stringify(wave_b), "same seed reproduces wave plan")
	check(wave_a["event"] == "ambush", "seeded event vector")
	check(Rules.build_wave("OTHER", 3, "standard", "rift")["event"] == "low_grav", "event selection follows the run seed")
	var time_money_wave := Rules.build_wave("TEST-SEED", 1, "time_money", "rift")
	check(time_money_wave["ids"].size() == 3, "Time Money always generates three enemies")
	check(time_money_wave["ids"] == ["dune", "shelly", "voyager"], "Time Money seeded enemy vector")
	check(time_money_wave["event"] == "blood_rain", "Time Money seeded event vector")
	check(not Rules.TIME_MONEY_EVENTS.has("ambush") and not Rules.TIME_MONEY_EVENTS.has("phantoms"), "Time Money cannot add ambush or phantom enemies")
	check(Rules.mode_for(false, false, "", true) == "time_money", "Time Money mode identity")
	check(is_equal_approx(Rules.time_money_timer_tick(97.0, 0.25, true), 96.75), "Time Money timer ticks once")
	check(Rules.time_money_timer_tick(42.0, 10.0, false) == 42.0, "inactive overlay preserves exact timer")
	check(Rules.time_money_timer_tick(42.0, -5.0, true) == 42.0, "negative delta cannot increase timer")
	check(Rules.time_money_music_stage(3) == 3 and Rules.time_money_music_stage(2) == 2 and Rules.time_money_music_stage(1) == 1, "3 to 2 to 1 music stages")
	check(Rules.time_money_evasive_direction(30.0, 500.0) == 1.0 and Rules.time_money_evasive_direction(930.0, 500.0) == -1.0, "evasive AI turns away from arena walls")
	check(Rules.time_money_wall_bounce_direction(24.0, 500.0) == 1.0 and Rules.time_money_wall_bounce_direction(936.0, 500.0) == -1.0, "wall bounce jumps inward from either wall")
	check(Rules.TIME_MONEY_WALL_BOUNCE_VY < 0.0 and Rules.TIME_MONEY_WALL_BOUNCE_SPEED > 0.0, "wall bounce has an immediate jump and retreat velocity")
	var center_bounce := Rules.time_money_wall_bounce_plan(24.0, 480.0)
	check(float(center_bounce["target_x"]) > 480.0 and float(center_bounce["speed"]) > 300.0 and float(center_bounce["vy"]) < -390.0, "wall plan reaches beyond a center hero with an airborne arc")
	var left_edge_bounce := Rules.time_money_wall_bounce_plan(24.0, 936.0)
	var right_edge_bounce := Rules.time_money_wall_bounce_plan(936.0, 24.0)
	check(bool(left_edge_bounce["edge_crossing"]) and float(left_edge_bounce["retreat_dir"]) == -1.0, "left-wall edge crossing retreats toward open arena")
	check(bool(right_edge_bounce["edge_crossing"]) and float(right_edge_bounce["retreat_dir"]) == 1.0, "right-wall edge crossing retreats toward open arena")
	var settings_store := Rules.sanitize_store({"settings": {"glory_kills": false, "music_volume": 0.4, "screen_shake": false}})
	check(not bool(settings_store["settings"]["glory_kills"]), "glory-kill setting is persisted independently")
	check(is_equal_approx(float(settings_store["settings"]["music_volume"]), 0.4) and not bool(settings_store["settings"]["screen_shake"]), "existing settings survive glory-kill setting")
	check(Rules.build_wave("TEST-SEED", 5, "boss_rush", "rift")["ids"].size() == 1, "boss rush remains one duelist")
	var daily := {"hero_skin": "nut", "arena_mode": "xmas", "cur_arena": "xmas", "mode": "daily", "hard_mode": true, "mods": {"turbo": true}, "seed": Rules.daily_seed("2026-12-19"), "daily_date": "2026-12-19"}
	var code := Rules.share_code(daily)
	var parsed := Rules.parse_share_code(code)
	check(not parsed.is_empty() and String(parsed["seed"]) == String(daily["seed"]), "daily share code round trip")
	check(Rules.parse_share_code("broken").is_empty(), "invalid share code rejected")
	check(not Rules._valid_date("2026-02-30"), "invalid calendar date rejected")
	check(Rules.parse_share_code("GG1:2026-02-30:nut:xmas:1:turbo").is_empty(), "invalid calendar date rejected")
	check(Rules.parse_share_code("GG1:2026-12-19:unknown:xmas:1:turbo").is_empty(), "invalid hero rejected")
	check(Rules.parse_share_code("GG1:2026-12-19:nut:xmas:1:turbo--no_heal").is_empty(), "empty modifier fields are rejected")
	check(Rules.parse_share_code("GG1:2026-12-19:nut:xmas:1:").is_empty(), "missing modifier field is rejected")
	check(not Rules.parse_share_code("GG1:2026-12-19:nut:xmas:1:none").is_empty(), "none modifier remains valid")

	var vector := {
		"hash": Rules.hash32("TEST-SEED"),
		"key": base_key,
		"wave": wave_a,
		"flags": first["flags"],
		"share": code,
	}
	print("GG_VECTOR=" + JSON.stringify(vector))


func test_storage() -> void:
	var path := "user://gg_rules_test_storage.cfg"
	var corrupt_path := "user://gg_rules_test_corrupt.cfg"
	var future_path := "user://gg_rules_test_future.cfg"
	var unversioned_path := "user://gg_rules_test_unversioned.cfg"
	var invalid_version_path := "user://gg_rules_test_invalid_version.cfg"
	var malformed_legacy_path := "user://gg_rules_test_malformed_legacy.cfg"
	var empty_path := "user://gg_rules_test_empty.cfg"
	for p in [path, corrupt_path, future_path, unversioned_path, invalid_version_path, malformed_legacy_path, empty_path]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	var legacy := ConfigFile.new()
	legacy.set_value("rec_old", "best_wave", 7)
	legacy.set_value("rec_old", "best_score", 700)
	legacy.set_value("rec_old", "best_combo", 8)
	legacy.set_value("rec_old", "best_rank", 3)
	legacy.set_value("rec_old", "wins", 2)
	legacy.set_value("rec_old", "runs", 4)
	legacy.set_value("best_experiment", "kills", 12)
	legacy.set_value("best_experiment", "deaths", 3)
	legacy.set_value("achs", "first_kill", true)
	legacy.set_value("prefs", "fx_skin", "gold")
	check(legacy.save(path) == OK, "write legacy fixture")
	var migrated := Ext.load_store_with_status(path)
	check(String(migrated["status"]) == "migrated", "legacy status")
	check(migrated["data"]["legacy_records"].has("old"), "legacy record retained")
	check(int(migrated["data"]["legacy_records"]["old"]["best_score"]) == 700, "legacy score retained")
	check(int(migrated["data"]["bestiary"]["experiment"]["kills"]) == 12, "bestiary retained")
	check(bool(migrated["data"]["achs"]["first_kill"]), "achievement retained")
	check(String(migrated["data"]["fx_skin"]) == "gold", "FX unlock retained")
	check(String(migrated["backup"]) != "", "legacy backup created")
	check(Ext.save_store(migrated["data"], path), "atomic v2 save")
	var loaded := Ext.load_store_with_status(path)
	check(String(loaded["status"]) == "loaded", "v2 reload")
	check(int(loaded["data"]["legacy_records"]["old"]["best_score"]) == 700, "v2 legacy data survives reload")
	var malformed_legacy := ConfigFile.new()
	malformed_legacy.set_value("rec_old", "best_score", "bad")
	malformed_legacy.set_value("rec_old", "wins", null)
	malformed_legacy.set_value("achs", "first_kill", "bad")
	malformed_legacy.set_value("prefs", "fx_skin", null)
	check(malformed_legacy.save(malformed_legacy_path) == OK, "write malformed legacy fixture")
	var malformed_result := Ext.load_store_with_status(malformed_legacy_path)
	check(String(malformed_result["status"]) == "migrated", "malformed legacy values are migrated safely")
	check(int(malformed_result["data"]["legacy_records"]["old"]["best_score"]) == 0, "invalid legacy number falls back to zero")
	check(bool(malformed_result["data"]["achs"].get("first_kill", false)), "legacy achievement uses safe boolean conversion")
	var f := FileAccess.open(corrupt_path, FileAccess.WRITE)
	f.store_string("this is not a ConfigFile")
	f.close()
	var corrupt := Ext.load_store_with_status(corrupt_path)
	check(String(corrupt["status"]) == "corrupt", "corrupt status")
	check(String(corrupt["backup"]) != "" and FileAccess.file_exists(corrupt_path), "corrupt original and backup retained")
	var future := ConfigFile.new()
	future.set_value("meta", "version", 99)
	future.set_value("store", "data", "{}")
	check(future.save(future_path) == OK, "write future version fixture")
	var unsupported := Ext.load_store_with_status(future_path)
	check(String(unsupported["status"]) == "corrupt", "future save version rejected")
	check(FileAccess.file_exists(future_path), "future original retained")
	var unversioned := ConfigFile.new()
	unversioned.set_value("store", "data", "{}")
	check(unversioned.save(unversioned_path) == OK, "write unversioned payload fixture")
	check(String(Ext.load_store_with_status(unversioned_path)["status"]) == "corrupt", "unversioned payload rejected")
	check(FileAccess.file_exists(unversioned_path), "unversioned original retained")
	var invalid_version := ConfigFile.new()
	invalid_version.set_value("meta", "version", [])
	invalid_version.set_value("store", "data", "{}")
	check(invalid_version.save(invalid_version_path) == OK, "write invalid version fixture")
	check(String(Ext.load_store_with_status(invalid_version_path)["status"]) == "corrupt", "non-scalar save version is corrupt")
	check(FileAccess.file_exists(invalid_version_path), "invalid version original retained")
	var empty_file := FileAccess.open(empty_path, FileAccess.WRITE)
	check(empty_file != null, "write empty save fixture")
	if empty_file != null:
		empty_file.close()
	var empty_result := Ext.load_store_with_status(empty_path)
	check(String(empty_result["status"]) == "corrupt", "empty existing save is corrupt")
	check(String(empty_result["backup"]) != "" and FileAccess.file_exists(empty_path), "empty save original and backup retained")
	var dirty := Rules.sanitize_store({"history": [{"timestamp": "4", "stats": "bad", "new_records": "bad"}, {"bad": true}], "settings": {"music_volume": 4, "sfx_volume": "bad", "intermission_mode": "manual", "auto_continue": "yes"}})
	check(dirty["history"].size() == 1, "malformed history object is rejected")
	check(int(dirty["history"][0]["timestamp"]) == 4, "history numeric sanitization")
	check(dirty["history"][0]["stats"] is Dictionary and dirty["history"][0]["new_records"] is Dictionary, "history nested sanitization")
	check(float(dirty["settings"]["music_volume"]) == 1.0 and float(dirty["settings"]["sfx_volume"]) == 1.0, "settings sanitization")
	check(String(dirty["settings"]["intermission_mode"]) == "manual" and bool(dirty["settings"]["auto_continue"]), "settings type fallback")
	var fallback_store := Rules.sanitize_store({"achs": null, "achievements": {"first_kill": true}, "fx_skin": null, "fxSkin": "gold", "history": [{"timestamp": " 4 "}]})
	check(bool(fallback_store["achs"].get("first_kill", false)), "null achievements fall back to legacy field")
	check(String(fallback_store["fx_skin"]) == "gold", "null fx_skin falls back to legacy field")
	check(int(fallback_store["history"][0]["timestamp"]) == 4, "numeric strings allow surrounding whitespace")
	for p in [path, corrupt_path, future_path, unversioned_path, invalid_version_path, malformed_legacy_path, empty_path]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _initialize() -> void:
	run_tests()
	test_storage()
	if failures.is_empty():
		print("GODOT_GAUNTLET_TESTS=PASS")
		quit(0)
	else:
		printerr("GODOT_GAUNTLET_TESTS=FAIL count=%d" % failures.size())
		quit(1)
