class_name GunsawGauntletRules
extends RefCounted

## Pure Gunsaw Gauntlet rules shared by the Godot runtime and its tests.
## The browser implementation in web/gg_rules.js mirrors these functions.
## No gameplay node or autoload is required here.

const SAVE_VERSION := 2
const HISTORY_LIMIT := 25
const TOTAL_WAVES := 20
const MAX_SAFE_INT := 9007199254740991
const ARENA_THEMES := ["rift", "xmas", "exe", "backrooms", "sfoth"]
const ARENA_MODES := ["rift", "xmas", "exe", "backrooms", "sfoth", "random"]
const HERO_SKINS := ["rift", "nut", "crow", "1x"]
const MOD_ORDER := ["melee_only", "one_shot", "turbo", "no_heal"]
const BOSS_RUSH_ORDER := [
	"experiment", "albino", "leapy", "chompy", "milky",
	"roza", "voyager", "chik", "crystal", "velvet",
	"icke", "orange", "shelly", "dune", "baron",
]
const POOL_EARLY := ["experiment", "albino", "leapy", "orange", "milky"]
const POOL_MID := ["experiment", "albino", "leapy", "orange", "milky", "roza", "chompy", "voyager", "chik", "crystal", "icke"]
const POOL_ALL := ["experiment", "albino", "leapy", "orange", "milky", "roza", "chompy", "voyager", "chik", "crystal", "icke", "velvet", "shelly", "dune", "baron"]
const POOL_ELITES := ["baron", "velvet", "shelly", "dune"]
const EVENTS := ["blackout", "blood_rain", "ambush", "low_grav", "storm", "phantoms", "gold_rush"]
# Time Money never adds phantoms or ambush reinforcements: its round always
# contains exactly the three enemies selected by build_wave().
const TIME_MONEY_EVENTS := ["blackout", "blood_rain", "low_grav", "storm", "gold_rush"]
const TIME_MONEY_DURATION := 97.0 # 1:37, shared by browser and Godot runtimes.
const TIME_MONEY_HP_BONUS := 30 # Added to each enemy's base species HP.
const TIME_MONEY_SPEED_SCALE := 1.35
const TIME_MONEY_JUMP_SCALE := 1.25
const TIME_MONEY_WALL_MIN := 24.0
const TIME_MONEY_WALL_MAX := 936.0
const TIME_MONEY_WALL_BOUNCE_VY := -390.0
const TIME_MONEY_WALL_BOUNCE_SPEED := 300.0
const TIME_MONEY_WALL_BOUNCE_MAX_SPEED := 720.0
const TIME_MONEY_WALL_BOUNCE_CLEARANCE := 42.0
const TIME_MONEY_WALL_BOUNCE_DURATION := 0.85
const TIME_MONEY_WALL_BOUNCE_RETREAT := 0.35
const TIME_MONEY_WALL_BOUNCE_COOLDOWN := 1.2
const TIME_MONEY_WALL_BOUNCE_GRAVITY := 860.0
const BARREL_TYPES := ["fire", "ice", "shock", "toxic"]
const SPAWN_POINTS := [
	[76.0, 260.0], [180.0, 260.0], [310.0, 260.0], [480.0, 260.0],
	[650.0, 260.0], [780.0, 260.0], [884.0, 260.0],
	[260.0, 160.0], [480.0, 172.0], [700.0, 160.0],
]
const BARREL_SPOTS := [150.0, 320.0, 480.0, 640.0, 810.0]
const HISTORY_ENTRY_FIELDS := [
	"record_key", "hero_skin", "arena_mode", "cur_arena", "mode", "seed", "daily_date", "result",
	"timestamp", "score", "wave", "combo", "rank", "duration_sec", "won", "hard_mode", "stats", "new_records",
]


## Godot 4.1's String()/bool() constructors do not accept every Variant
## received from JSON/ConfigFile (notably null and String).  Keep conversion
## total so a malformed save is sanitized instead of crashing the runtime.
static func string_value(value: Variant, fallback: String = "") -> String:
	if value == null:
		return fallback
	if value is String:
		return value
	if value is bool:
		return "true" if value else "false"
	if value is int or value is float:
		return str(value)
	if value is Array:
		var parts: Array = []
		for item in value:
			parts.append(string_value(item, ""))
		return ",".join(parts)
	if value is Dictionary:
		return "[object Object]"
	return str(value)


static func bool_value(value: Variant) -> bool:
	if value == null:
		return false
	if value is bool:
		return value
	if value is int or value is float:
		if value is float and value != value:
			return false
		return value != 0
	if value is String:
		return value != ""
	# JavaScript Boolean([]) and Boolean({}) are both true.
	return true


static func first_truthy(config: Dictionary, keys: Array, fallback: Variant) -> Variant:
	for key in keys:
		if config.has(key) and bool_value(config[key]):
			return config[key]
	return fallback


static func first_nonnull(config: Dictionary, keys: Array, fallback: Variant) -> Variant:
	for key in keys:
		if config.has(key) and config[key] != null:
			return config[key]
	return fallback


static func _is_trim_codepoint(cp: int) -> bool:
	return cp == 0x20 or (cp >= 0x09 and cp <= 0x0d) or cp == 0xa0 or cp == 0x1680 \
		or (cp >= 0x2000 and cp <= 0x200a) or cp == 0x2028 or cp == 0x2029 \
		or cp == 0x202f or cp == 0x205f or cp == 0x3000 or cp == 0xfeff


static func trim_unicode(value: String) -> String:
	# String.strip_edges() in Godot 4.1 only handles its built-in ASCII set,
	# while JavaScript trim() also handles Unicode whitespace and BOM.
	var start := 0
	var end := value.length()
	while start < end and _is_trim_codepoint(value.unicode_at(start)):
		start += 1
	while end > start and _is_trim_codepoint(value.unicode_at(end - 1)):
		end -= 1
	return value.substr(start, end - start)


## A small, explicitly specified 32-bit PRNG.  Godot and JavaScript both use
## unsigned 32-bit arithmetic, so a seed produces the same wave plan in both.
class Rng:
	var state: int

	func _init(seed_value: int = 1) -> void:
		state = seed_value & 0xffffffff
		if state == 0:
			state = 0x6d2b79f5

	func next() -> int:
		var x: int = state
		x = x ^ ((x << 13) & 0xffffffff)
		x = x ^ (x >> 17)
		x = x ^ ((x << 5) & 0xffffffff)
		state = x & 0xffffffff
		return state

	func next_float() -> float:
		return float(next()) / 4294967296.0

	func index(count: int) -> int:
		if count <= 1:
			return 0
		return mini(count - 1, int(next_float() * float(count)))

	func shuffle(values: Array) -> void:
		for i in range(values.size() - 1, 0, -1):
			var j := index(i + 1)
			var tmp = values[i]
			values[i] = values[j]
			values[j] = tmp


static func hash32(text: String) -> int:
	var h: int = 2166136261
	for b in text.to_utf8_buffer():
		h = (h ^ int(b)) & 0xffffffff
		h = (h * 16777619) & 0xffffffff
	return h


static func rng_for(seed_text: String, salt: String = "") -> Rng:
	return Rng.new(hash32(seed_text + "|" + salt))


static func normalize_seed(value: String) -> String:
	var cleaned := trim_unicode(value).replace("\n", " ").replace("\r", " ").replace("\t", " ")
	if cleaned.length() > 32:
		cleaned = cleaned.substr(0, 32)
	return cleaned


static func seed_token(value: String) -> String:
	return normalize_seed(value).to_utf8_buffer().hex_encode()


static func mods_token(mods: Variant) -> String:
	if not (mods is Dictionary):
		return "none"
	var parts: Array = []
	for key in MOD_ORDER:
		if bool_value(mods.get(key, false)):
			parts.append(string_value(key))
	# Unknown future modifiers still participate in the category key.
	var known := MOD_ORDER.duplicate()
	var extra: Array = []
	for key in mods.keys():
		var key_text := string_value(key)
		if bool_value(mods[key]) and not known.has(key_text):
			extra.append(key_text)
	extra.sort()
	parts.append_array(extra)
	return "-".join(parts) if not parts.is_empty() else "none"


static func mode_for(endless_mode: bool, boss_rush: bool, daily_date: String = "", time_money: bool = false) -> String:
	if daily_date != "":
		return "daily"
	if time_money:
		return "time_money"
	if boss_rush:
		return "boss_rush"
	if endless_mode:
		return "endless"
	return "standard"


static func identity(config: Dictionary) -> Dictionary:
	var arena := string_value(first_truthy(config, ["arena_mode", "arenaMode"], "rift"))
	var theme := string_value(first_truthy(config, ["cur_arena", "curArena"], arena))
	if theme == "" or theme == "random":
		theme = arena if arena != "random" else "rift"
	var mode := string_value(first_truthy(config, ["mode"], "standard"))
	var daily := string_value(first_truthy(config, ["daily_date", "dailyDate"], ""))
	if mode == "daily" and daily == "":
		daily = string_value(first_truthy(config, ["date"], ""))
	return {
		"hero_skin": string_value(first_truthy(config, ["hero_skin", "heroSkin", "hero"], "rift")),
		"arena_mode": arena,
		"cur_arena": theme,
		"mode": mode,
		"hard_mode": bool_value(first_nonnull(config, ["hard_mode", "hard", "hardMode"], false)),
		"mods": mods_token(first_truthy(config, ["mods"], {})),
		"seed": normalize_seed(string_value(first_truthy(config, ["seed"], ""))),
		"daily_date": daily,
	}


static func record_key(config: Dictionary) -> String:
	var id := identity(config)
	# Hex encoding makes arbitrary custom seeds safe in keys and share data.
	return "v2_%s_%s_%s_%s_%s_%s_%s_%s" % [
		id["hero_skin"], id["arena_mode"], id["cur_arena"], id["mode"],
		("1" if bool_value(id["hard_mode"]) else "0"), string_value(id["mods"]).replace("-", "_"),
		seed_token(string_value(id["seed"])), string_value(id["daily_date"]).replace("-", "_"),
	]


static func blank_record(config: Dictionary) -> Dictionary:
	var rec := identity(config)
	rec.merge({
		"version": SAVE_VERSION,
		"best_wave": 0,
		"best_score": 0,
		"best_combo": 0,
		"best_rank": 0,
		"best_kills": 0,
		"best_overkills": 0,
		"best_parries": 0,
		"best_elite_kills": 0,
		"best_barrel_kills": 0,
		"wins": 0,
		"runs": 0,
		"completions": 0,
		"first_completion": 0,
		"completion_wave": 0,
		"completion_score": 0,
		"last_result": "",
		"last_played": 0,
	}, true)
	return rec


static func empty_store() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"records": {},
		"legacy_records": {},
		"history": [],
		"bestiary": {},
		"achs": {},
		"fx_skin": "default",
		"settings": {
			"reduced_effects": false,
			"screen_shake": true,
			"music_volume": 1.0,
			"sfx_volume": 1.0,
			"high_contrast": false,
			"auto_continue": true,
			"intermission": true,
			"intermission_mode": "auto",
			"glory_kills": true,
		},
	}


static func _nonnegative_int(value: Variant, fallback: int = 0) -> int:
	if value == null:
		return fallback
	if value is int:
		if value > MAX_SAFE_INT or value < -MAX_SAFE_INT:
			return fallback
		return maxi(0, value)
	if value is float:
		if value != value or value == INF or value == -INF or value > MAX_SAFE_INT or value < -MAX_SAFE_INT:
			return fallback
		return maxi(0, int(value))
	if value is String:
		var text := trim_unicode(value)
		var digits := text
		if digits.begins_with("+") or digits.begins_with("-"):
			digits = digits.substr(1)
		if digits.is_empty() or digits.length() > 16:
			return fallback
		for i in range(digits.length()):
			if digits[i] < "0" or digits[i] > "9":
				return fallback
		var parsed := int(text)
		if parsed > MAX_SAFE_INT or parsed < -MAX_SAFE_INT:
			return fallback
		return maxi(0, parsed)
	return fallback


static func sanitize_record(value: Variant, config: Dictionary = {}) -> Dictionary:
	if not (value is Dictionary):
		return blank_record(config)
	var src: Dictionary = value
	var rec := blank_record(config)
	for key in ["best_wave", "best_score", "best_combo", "best_rank", "best_kills", "best_overkills", "best_parries", "best_elite_kills", "best_barrel_kills", "wins", "runs", "completions", "first_completion", "completion_wave", "completion_score", "last_played"]:
		rec[key] = _nonnegative_int(src.get(key, rec.get(key, 0)), int(rec.get(key, 0)))
	if (not src.has("completions") or src["completions"] == null) and src.has("wins"):
		rec["completions"] = _nonnegative_int(src["wins"])
	for key in ["hero_skin", "arena_mode", "cur_arena", "mode", "mods", "seed", "daily_date", "last_result"]:
		if src.has(key) and src[key] != null:
			rec[key] = string_value(src[key])
	var hard_value = src.get("hard_mode", null)
	rec["hard_mode"] = bool_value(hard_value if hard_value != null else rec.get("hard_mode", false))
	return rec


static func _sanitize_history_entry(value: Variant) -> Dictionary:
	if not (value is Dictionary):
		return {}
	var src: Dictionary = value
	# Reject arbitrary objects instead of displaying a blank history record.
	# Partial legacy rows are retained when they contain a known history field.
	var has_known_field := false
	for field in HISTORY_ENTRY_FIELDS:
		if src.has(field):
			has_known_field = true
			break
	if not has_known_field:
		return {}
	var out := src.duplicate(true)
	for key in ["timestamp", "score", "wave", "combo", "rank", "duration_sec"]:
		out[key] = _nonnegative_int(src.get(key, 0))
	for key in ["record_key", "hero_skin", "arena_mode", "cur_arena", "mode", "seed", "daily_date", "result"]:
		out[key] = string_value(src.get(key, ""), "")
	var won_value = src.get("won", null)
	out["won"] = bool_value(won_value) if won_value != null else string_value(src.get("result", "")) == "win"
	out["hard_mode"] = bool_value(src.get("hard_mode", false))
	var raw_stats = src.get("stats", {})
	var stats: Dictionary = raw_stats.duplicate(true) if raw_stats is Dictionary else {}
	for key in ["kills", "overkills", "overKills", "parries", "elite_kills", "eliteKills", "barrel_kills", "barrelKills", "saber_slices", "saberSlices", "dmg_taken", "dmgTaken", "max_combo", "maxCombo", "max_rank", "maxRank"]:
		if stats.has(key):
			stats[key] = _nonnegative_int(stats[key])
	out["stats"] = stats
	var raw_flags = src.get("new_records", {})
	var flags: Dictionary = raw_flags.duplicate(true) if raw_flags is Dictionary else {}
	for key in ["score", "wave", "combo", "rank", "mode_completion"]:
		flags[key] = bool_value(flags.get(key, false))
	out["new_records"] = flags
	return out


static func sanitize_store(value: Variant) -> Dictionary:
	var out := empty_store()
	if not (value is Dictionary):
		return out
	var src: Dictionary = value
	var records: Dictionary = {}
	var legacy: Dictionary = {}
	var raw_records = src.get("records", {})
	if raw_records is Dictionary:
		for key in raw_records.keys():
			if raw_records[key] is Dictionary:
				records[string_value(key)] = sanitize_record(raw_records[key])
	var raw_legacy = src.get("legacy_records", {})
	if raw_legacy is Dictionary:
		for key in raw_legacy.keys():
			if raw_legacy[key] is Dictionary:
				legacy[string_value(key)] = sanitize_record(raw_legacy[key])
	# A v1 store may have been copied into a v2 dictionary by an older tool.
	# Keep those records in a clearly labelled legacy bucket, never merge them
	# into a newly selected arena/mode/seed category.
	for key in records.keys():
		if not string_value(key).begins_with("v2_"):
			legacy[string_value(key)] = records[key]
			records.erase(key)
	out["records"] = records
	out["legacy_records"] = legacy
	var raw_bestiary = src.get("bestiary", {})
	if raw_bestiary is Dictionary:
		for sid in raw_bestiary.keys():
			if raw_bestiary[sid] is Dictionary:
				out["bestiary"][string_value(sid)] = {
					"kills": _nonnegative_int(raw_bestiary[sid].get("kills", 0)),
					"deaths": _nonnegative_int(raw_bestiary[sid].get("deaths", 0)),
				}
	var raw_achs = first_truthy(src, ["achs", "achievements"], {})
	if raw_achs is Dictionary:
		for aid in raw_achs.keys():
			if bool_value(raw_achs[aid]):
				out["achs"][string_value(aid)] = true
	if src.has("fx_skin") and src["fx_skin"] != null:
		out["fx_skin"] = string_value(src["fx_skin"])
	elif src.has("fxSkin") and src["fxSkin"] != null:
		out["fx_skin"] = string_value(src["fxSkin"])
	var raw_settings = src.get("settings", {})
	if raw_settings is Dictionary:
		for key in out["settings"].keys():
			if not raw_settings.has(key):
				continue
			var setting_value = raw_settings[key]
			if key in ["music_volume", "sfx_volume"]:
				if setting_value is float or setting_value is int:
					out["settings"][key] = clampf(float(setting_value), 0.0, 1.0)
			elif key == "intermission_mode":
				if string_value(setting_value) in ["auto", "manual"]:
					out["settings"][key] = string_value(setting_value)
			elif setting_value is bool:
				out["settings"][key] = setting_value
	var raw_history = src.get("history", [])
	if raw_history is Array:
		for i in range(mini(raw_history.size(), HISTORY_LIMIT)):
			var clean_entry := _sanitize_history_entry(raw_history[i])
			if not clean_entry.is_empty():
				out["history"].append(clean_entry)
	return out


static func _stat_value(stats: Dictionary, field: String) -> int:
	var names := {
		"kills": ["kills"],
		"overkills": ["overkills", "overKills"],
		"parries": ["parries"],
		"elite_kills": ["elite_kills", "eliteKills"],
		"barrel_kills": ["barrel_kills", "barrelKills"],
		"max_combo": ["max_combo", "maxCombo"],
		"max_rank": ["max_rank", "maxRank"],
	}
	for key in names.get(field, [field]):
		if stats.has(key) and stats[key] != null:
			return _nonnegative_int(stats[key])
	return 0


static func _completions_value(record: Dictionary) -> int:
	var value = record.get("completions", null)
	if value == null:
		value = record.get("wins", 0)
	return _nonnegative_int(value)


static func new_record_flags(previous: Dictionary, stats: Dictionary, score_value: int, wave_value: int, won: bool) -> Dictionary:
	return {
		"score": score_value > _nonnegative_int(previous.get("best_score", 0)),
		"wave": wave_value > _nonnegative_int(previous.get("best_wave", 0)),
		"combo": _stat_value(stats, "max_combo") > _nonnegative_int(previous.get("best_combo", 0)),
		"rank": _stat_value(stats, "max_rank") > _nonnegative_int(previous.get("best_rank", 0)),
		"mode_completion": won and _completions_value(previous) == 0,
	}


static func apply_run(store_value: Dictionary, config: Dictionary, stats_value: Dictionary, score_value: int, wave_value: int, won: bool, timestamp: int = 0) -> Dictionary:
	var store := sanitize_store(store_value)
	var stats: Dictionary = stats_value.duplicate(true) if stats_value is Dictionary else {}
	var id := identity(config)
	var key := record_key(config)
	var records: Dictionary = store["records"]
	var had_previous := records.has(key)
	var previous: Dictionary = records.get(key, blank_record(config)).duplicate(true)
	var flags := new_record_flags(previous, stats, score_value, wave_value, won)
	var next := previous.duplicate(true)
	for key_name in id.keys():
		next[key_name] = id[key_name]
	next["version"] = SAVE_VERSION
	next["best_wave"] = maxi(int(next.get("best_wave", 0)), wave_value)
	next["best_score"] = maxi(int(next.get("best_score", 0)), score_value)
	next["best_combo"] = maxi(int(next.get("best_combo", 0)), _stat_value(stats, "max_combo"))
	next["best_rank"] = maxi(int(next.get("best_rank", 0)), _stat_value(stats, "max_rank"))
	for field_name in ["kills", "overkills", "parries", "elite_kills", "barrel_kills"]:
		var field: String = string_value(field_name)
		var stat_value := _stat_value(stats, field)
		next["best_" + field] = maxi(int(next.get("best_" + field, 0)), stat_value)
	next["runs"] = _nonnegative_int(previous.get("runs", 0)) + 1
	next["wins"] = _nonnegative_int(previous.get("wins", 0)) + (1 if won else 0)
	next["completions"] = _completions_value(previous) + (1 if won else 0)
	next["last_result"] = "win" if won else "loss"
	next["last_played"] = timestamp
	if won and _completions_value(previous) == 0:
		next["first_completion"] = timestamp
		next["completion_wave"] = wave_value
		next["completion_score"] = score_value
	records[key] = next
	store["records"] = records
	var entry := id.duplicate(true)
	entry.merge({
		"record_key": key,
		"timestamp": timestamp,
		"score": score_value,
		"wave": wave_value,
		"combo": _stat_value(stats, "max_combo"),
		"rank": _stat_value(stats, "max_rank"),
		"stats": stats,
		"won": won,
		"result": "win" if won else "loss",
		"new_records": flags.duplicate(true),
		"duration_sec": _nonnegative_int(config.get("duration_sec", 0)),
	}, true)
	var history: Array = store["history"]
	history.push_front(entry)
	while history.size() > HISTORY_LIMIT:
		history.pop_back()
	store["history"] = history
	return {"store": store, "record": next, "previous": previous, "had_previous": had_previous, "flags": flags, "entry": entry, "key": key}


static func history_for_key(store: Dictionary, key: String) -> Array:
	var result: Array = []
	for entry in store.get("history", []):
		if entry is Dictionary and string_value(entry.get("record_key", "")) == key:
			result.append(entry)
	return result


static func daily_seed(date: String) -> String:
	return "DAILY-" + date


static func _valid_date(date: String) -> bool:
	if date.length() != 10 or date[4] != "-" or date[7] != "-":
		return false
	for i in range(date.length()):
		if i == 4 or i == 7:
			continue
		if date[i] < "0" or date[i] > "9":
			return false
	var year := int(date.substr(0, 4))
	var month := int(date.substr(5, 2))
	var day := int(date.substr(8, 2))
	if year < 1 or month < 1 or month > 12 or day < 1:
		return false
	var leap := year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)
	var days := [31, 29 if leap else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	return day <= int(days[month - 1])


static func share_code(config: Dictionary) -> String:
	var id := identity(config)
	var date := string_value(id["daily_date"])
	if date == "":
		date = string_value(first_truthy(config, ["date"], ""))
	if not _valid_date(date) or not HERO_SKINS.has(string_value(id["hero_skin"])) or not ARENA_MODES.has(string_value(id["arena_mode"])):
		return ""
	var mod_text := string_value(id["mods"])
	if mod_text != "none":
		for part in mod_text.split("-", true):
			if part == "" or not MOD_ORDER.has(string_value(part)):
				return ""
	return "GG1:%s:%s:%s:%s:%s" % [date, id["hero_skin"], id["arena_mode"], ("1" if bool_value(id["hard_mode"]) else "0"), mod_text]


static func parse_share_code(code: String) -> Dictionary:
	# Keep empty fields: silently dropping them can turn a malformed code into
	# a different valid challenge (for example, turbo--no_heal).
	var parts := trim_unicode(code).split(":", true)
	if parts.size() != 6 or string_value(parts[0]) != "GG1" or not _valid_date(string_value(parts[1])):
		return {}
	var date := string_value(parts[1])
	var hero := string_value(parts[2])
	var arena := string_value(parts[3])
	if not HERO_SKINS.has(hero) or not ARENA_MODES.has(arena) or (string_value(parts[4]) != "0" and string_value(parts[4]) != "1"):
		return {}
	var mod_text := string_value(parts[5])
	if mod_text == "":
		return {}
	var mods := {}
	for key in MOD_ORDER:
		mods[key] = false
	if mod_text != "none":
		for part in mod_text.split("-", true):
			if part == "" or not MOD_ORDER.has(string_value(part)):
				return {}
			mods[string_value(part)] = true
	return {
		"hero_skin": hero,
		"arena_mode": arena,
		"cur_arena": arena,
		"mode": "daily",
		"hard_mode": string_value(parts[4]) == "1",
		"mods": mods,
		"seed": daily_seed(date),
		"daily_date": date,
	}


static func event_for_wave(wnum: int, mode: String, seed_text: String = "", theme: String = "") -> String:
	if mode == "boss_rush":
		return ""
	# Events are selected by the run seed, not by a fixed EVENTS cycle.  The
	# optional arguments keep the old two-argument API useful for tools.
	var event_rng := rng_for(seed_text if seed_text != "" else "rift-events", "event|%d|%s|%s" % [wnum, mode, theme if theme != "" else "rift"])
	if mode == "time_money":
		return String(TIME_MONEY_EVENTS[event_rng.index(TIME_MONEY_EVENTS.size())])
	if wnum < 3:
		return ""
	var has_event: bool = wnum % 3 == 0 if wnum <= TOTAL_WAVES else wnum % 2 == 1
	if not has_event:
		return ""
	return String(EVENTS[event_rng.index(EVENTS.size())])


static func build_wave(seed_text: String, wnum: int, mode: String, theme: String) -> Dictionary:
	var r := rng_for(seed_text, "wave|%d|%s|%s" % [wnum, mode, theme])
	var row: Array = []
	if mode == "time_money":
		# A single round: three distinct random enemies from the complete pool.
		var time_money_pool: Array = POOL_ALL.duplicate()
		r.shuffle(time_money_pool)
		for i in range(mini(3, time_money_pool.size())):
			row.append(String(time_money_pool[i]))
	elif mode == "boss_rush":
		row.append(String(BOSS_RUSH_ORDER[clampi(wnum - 1, 0, BOSS_RUSH_ORDER.size() - 1)]))
	else:
		var count := 3
		var pool: Array = POOL_EARLY
		if wnum <= 2:
			count = 2
			pool = POOL_EARLY
		elif wnum <= 4:
			count = 3
			pool = POOL_MID
		elif wnum <= 9:
			count = 3 if wnum % 2 == 1 else 4
			pool = POOL_ALL
		elif wnum <= 14:
			count = 4
			pool = POOL_ALL
		elif wnum <= 19:
			count = 4 if wnum % 2 == 1 else 5
			pool = POOL_ALL
		elif wnum == 20:
			row.append("baron")
			count = 4
			pool = POOL_ALL
		else:
			count = mini(6, 4 + int((wnum - 18) / 3.0))
			pool = POOL_ALL
			if wnum % 5 == 0:
				row.append("baron")
				count -= 1
		var elite := ""
		if mode != "time_money" and wnum < TOTAL_WAVES and wnum % 5 == 0:
			elite = String(POOL_ELITES[r.index(POOL_ELITES.size())])
		for i in range(count):
			var choices: Array = pool.duplicate()
			if wnum == TOTAL_WAVES:
				var without_baron: Array = []
				for candidate in choices:
					if String(candidate) != "baron":
						without_baron.append(candidate)
				choices = without_baron
			if not row.is_empty() and choices.size() > 1:
				var without_last: Array = []
				for candidate in choices:
					if String(candidate) != String(row[row.size() - 1]):
						without_last.append(candidate)
				if not without_last.is_empty():
					choices = without_last
			if elite != "":
				var without_elite: Array = []
				for candidate in choices:
					if String(candidate) != elite:
						without_elite.append(candidate)
				if not without_elite.is_empty():
					choices = without_elite
			if choices.is_empty():
				choices = pool.duplicate()
			row.append(String(choices[r.index(choices.size())]))
		if elite != "":
			row.append(elite)
	var order: Array = []
	for i in range(SPAWN_POINTS.size()):
		order.append(i)
	r.shuffle(order)
	var spawns: Array = []
	for i in range(row.size()):
		spawns.append({
			"id": String(row[i]),
			"point": int(order[i % order.size()]),
			"offset": round((r.next_float() * 48.0 - 24.0) * 1000000.0) / 1000000.0,
		})
	var barrel_order: Array = []
	for i in range(BARREL_SPOTS.size()):
		barrel_order.append(i)
	r.shuffle(barrel_order)
	var barrel_types: Array = BARREL_TYPES.duplicate()
	r.shuffle(barrel_types)
	var barrels: Array = []
	var barrel_count := 3 if (mode == "boss_rush" or wnum == TOTAL_WAVES or wnum % 5 == 0) else 2
	for i in range(mini(barrel_count, barrel_order.size())):
		barrels.append({
			"spot": int(barrel_order[i]),
			"offset": round((r.next_float() * 52.0 - 26.0) * 1000000.0) / 1000000.0,
			"kind": String(barrel_types[i % barrel_types.size()]),
		})
	return {
		"wave": wnum,
		"mode": mode,
		"theme": theme,
		"ids": row,
		"event": event_for_wave(wnum, mode, seed_text, theme),
		"spawns": spawns,
		"barrels": barrels,
	}


static func time_money_timer_tick(remaining: float, delta: float, active: bool = true) -> float:
	var current := maxf(0.0, remaining) if remaining == remaining and remaining != INF and remaining != -INF else TIME_MONEY_DURATION
	# Inactive frames (pause, glory-kill and other overlays) preserve the exact
	# remaining value. Kills never call this function with a reset value.
	if not active:
		return current
	return maxf(0.0, current - maxf(0.0, delta if delta == delta and delta != INF and delta != -INF else 0.0))


static func time_money_music_stage(living_count: int) -> int:
	if living_count >= 3:
		return 3
	if living_count == 2:
		return 2
	return 1


static func time_money_evasive_direction(x: float, player_x: float, min_x: float = 24.0, max_x: float = 936.0) -> float:
	# Move away from the player, but turn toward the arena center near a wall
	# instead of running into it. This also creates a dodge lane past the hero.
	if x <= min_x + 48.0:
		return 1.0
	if x >= max_x - 48.0:
		return -1.0
	return 1.0 if x >= player_x else -1.0


static func time_money_wall_bounce_direction(x: float, player_x: float, min_x: float = TIME_MONEY_WALL_MIN, max_x: float = TIME_MONEY_WALL_MAX) -> float:
	# Always leave the impacted wall toward the arena interior. The target is
	# beyond the hero, so this is a jump over the hero, not a wall clamp.
	if x <= min_x + 48.0:
		return 1.0
	if x >= max_x - 48.0:
		return -1.0
	return 1.0 if player_x >= x else -1.0


static func time_money_wall_bounce_plan(x: float, player_x: float, min_x: float = TIME_MONEY_WALL_MIN, max_x: float = TIME_MONEY_WALL_MAX) -> Dictionary:
	var dir := time_money_wall_bounce_direction(x, player_x, min_x, max_x)
	# The hero can stand at the outer edge of the arena while the enemy's
	# center is constrained a little further inside. Use the same playable
	# interval for both when calculating the crossing target.
	var hero_x := clampf(player_x, min_x, max_x)
	var desired_target := hero_x + dir * TIME_MONEY_WALL_BOUNCE_CLEARANCE
	var target_x := clampf(desired_target, min_x, max_x)
	var edge_crossing := absf(desired_target - target_x) > 0.001
	var distance := absf(target_x - x)
	# Cross the hero while airborne, even when the hero is near the opposite
	# side of the arena. The extra flight margin covers discrete frames.
	var speed := clampf(maxf(TIME_MONEY_WALL_BOUNCE_SPEED, distance / 0.72), TIME_MONEY_WALL_BOUNCE_SPEED, TIME_MONEY_WALL_BOUNCE_MAX_SPEED)
	var flight_time := maxf(TIME_MONEY_WALL_BOUNCE_DURATION, distance / speed + 0.20)
	var vy := -maxf(-TIME_MONEY_WALL_BOUNCE_VY, TIME_MONEY_WALL_BOUNCE_GRAVITY * flight_time * 0.5)
	# Usually retreat continues past the hero. At an outer-edge hero there is
	# no room beyond that hero, so retreat toward the arena center instead of
	# getting stuck against the opposite wall.
	var retreat_dir := (-1.0 if target_x >= (min_x + max_x) * 0.5 else 1.0) if edge_crossing else dir
	return {"dir": dir, "target_x": target_x, "retreat_dir": retreat_dir, "edge_crossing": edge_crossing, "speed": speed, "flight_time": flight_time, "vy": vy}
