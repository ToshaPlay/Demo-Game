class_name GunsawRiftExt
extends RefCounted

# Shared Rift extension data: bestiary, challenge modifiers, elite titles, style ranks,
# and persistent stats/records (stored in user://gunsaw_rift_ext.cfg).

const SAVE_PATH := "user://gunsaw_rift_ext.cfg"

const MOD_ORDER := ["melee_only", "one_shot", "turbo", "no_heal"]
const MOD_INFO := {
	"melee_only": {"label": "ТОЛЬКО БЛИЖНИЙ БОЙ", "short": "БЛИЖ.", "desc": "Без энергии/волн; +1 к урону ударов и сабли."},
	"one_shot": {"label": "ОДИН ВЫСТРЕЛ — ТРУП", "short": "1-HIT", "desc": "И герой, и враги падают с 1 чистого удара."},
	"turbo": {"label": "УСКОРЕННЫЙ ТЕМП 1.25×", "short": "1.25×", "desc": "Весь бой ускорен на 25%."},
	"no_heal": {"label": "БЕЗ АПТЕЧЕК", "short": "БЕЗ ХИЛ.", "desc": "Капсулы и подарки CK не выпадают и не лечат."},
}

const STYLE_RANKS := [
	{"id": "D", "min": 0.0, "col": Color(0.68, 0.72, 0.80)},
	{"id": "C", "min": 18.0, "col": Color(0.45, 0.88, 0.65)},
	{"id": "B", "min": 38.0, "col": Color(0.42, 0.78, 1.0)},
	{"id": "A", "min": 60.0, "col": Color(1.0, 0.78, 0.28)},
	{"id": "S", "min": 85.0, "col": Color(1.0, 0.42, 0.24)},
	{"id": "SS", "min": 115.0, "col": Color(1.0, 0.20, 0.46)},
]

const COWARD_SPECIES := ["experiment", "albino", "chompy", "roza"]
const RAGE_SPECIES := ["baron", "crystal", "icke", "dune"]
const PROTECT_TANKS := ["orange", "baron"]
const PROTECT_VIP := ["experiment", "albino", "roza"]

const ELITE_TITLES := {
	"experiment": "ОБРАЗЕЦ-01",
	"albino": "ПРИЗРАК-АЛЬБИНОС",
	"orange": "КОЛОСС ОРАНЖ",
	"milky": "ТАКТИК МИЛКИ",
	"leapy": "КОМЕТА ЛИПИ",
	"chompy": "ГЛУБИННЫЙ ЧОМПИ",
	"roza": "ЛЕДЯНАЯ РОЗА",
	"voyager": "ТЕНЬ ВОЯДЖЕРА",
	"baron": "АЛЬФА-БАРОН",
	"chik": "ВАЛЬКИРИЯ ЧИК",
	"crystal": "ЖЕЛЕЗНАЯ КРИСТАЛ",
	"velvet": "ШЁЛКОВАЯ КОРОЛЕВА",
	"icke": "БЕРСЕРК ИК",
	"shelly": "СТРАЖ ШЕЛЛИ",
	"dune": "ХИЩНИК ДЮН",
}

const BESTIARY := {
	"experiment": {"name": "ЭКСПЕРИМЕНТ", "role": "Базовый боец", "weak": "Дропкик / бочки", "atk": "Короткая очередь", "tac": "Паникует последним."},
	"albino": {"name": "АЛЬБИНОС", "role": "Снайпер", "weak": "Сближение / рывок", "atk": "Элита: лазерный прицел", "tac": "Держит дистанцию; паникует."},
	"orange": {"name": "ОРАНЖ", "role": "Тяжёлый защитник", "weak": "Спина / парирование", "atk": "Дуплет дробовика", "tac": "Прикрывает раненых."},
	"milky": {"name": "МИЛКИ", "role": "Тактик • Реген", "weak": "Прервать перевязку", "atk": "Тройной залп", "tac": "Отступает лечиться."},
	"leapy": {"name": "ЛИПИ", "role": "Спринтер • Прыгун", "weak": "Срез пуль / тайминг", "atk": "Прыжковый залп", "tac": "Быстро меняет фланги."},
	"chompy": {"name": "ЧОМПИ", "role": "Водный стрелок", "weak": "Ближний бой", "atk": "Двойной залп", "tac": "Паникует в одиночестве."},
	"roza": {"name": "РОЗА", "role": "Криомант", "weak": "Оверкилл / пинок", "atk": "Криозалп (скользкий лёд!)", "tac": "Замораживает пол; паникует."},
	"voyager": {"name": "ВОЯДЖЕР", "role": "Охотник • Стелс", "weak": "Вспышки / сабля", "atk": "Выстрел из тени", "tac": "Точный, держит фланги."},
	"baron": {"name": "БАРОН", "role": "Тяжёлый танк", "weak": "Удар в спину / бочка", "atk": "Элита: лобовой щит", "tac": "Прикрывает; ярость в конце."},
	"chik": {"name": "ЧИК", "role": "Воздушный разведчик", "weak": "Прыжковый удар", "atk": "Пикирование с очередью", "tac": "Атакует сверху."},
	"crystal": {"name": "КРИСТАЛ", "role": "Грэпплер", "weak": "Отражение языка", "atk": "Захват языком", "tac": "Ярость последним."},
	"velvet": {"name": "ВЕЛЬВЕТ", "role": "Паук • Ловушки", "weak": "Вырываться A/D", "atk": "Элита: паутина на полу", "tac": "Ограничивает подвижность."},
	"icke": {"name": "ИК", "role": "Штурмовик • Ярость", "weak": "Парирование рывка", "atk": "Прыжок и пинок", "tac": "Ярость на низком HP."},
	"shelly": {"name": "ШЕЛЛИ", "role": "Броня • Кислота", "weak": "Бочки / удар сверху", "atk": "Кислотные дуги / кольцо", "tac": "Молчаливая стена."},
	"dune": {"name": "ДЮН", "role": "Дикий охотник", "weak": "Контратака / сабля", "atk": "Рывок с выстрелами", "tac": "Ярость в одиночестве."},
}

static func style_rank_idx(pts: float) -> int:
	var idx := 0
	for i in range(STYLE_RANKS.size()):
		if pts >= float(STYLE_RANKS[i]["min"]):
			idx = i
	return idx

static func mods_key(mods: Dictionary) -> String:
	var parts: Array = []
	for k in MOD_ORDER:
		if bool(mods.get(k, false)):
			parts.append(k[0])
	return "".join(parts)

static func record_key(hero_skin: String, hard_mode: bool, mods: Dictionary) -> String:
	var mk := mods_key(mods)
	return "%s_%s%s" % [hero_skin, "hard" if hard_mode else "norm", ("_m" + mk) if mk != "" else ""]

static func load_store() -> Dictionary:
	var data := {"records": {}, "bestiary": {}}
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return data
	for sec in cfg.get_sections():
		if sec.begins_with("rec_"):
			var rk := sec.substr(4)
			data["records"][rk] = {
				"best_wave": int(cfg.get_value(sec, "best_wave", 0)),
				"best_score": int(cfg.get_value(sec, "best_score", 0)),
				"best_combo": int(cfg.get_value(sec, "best_combo", 0)),
				"best_rank": int(cfg.get_value(sec, "best_rank", 0)),
				"wins": int(cfg.get_value(sec, "wins", 0)),
				"runs": int(cfg.get_value(sec, "runs", 0)),
			}
		elif sec.begins_with("best_"):
			var sid := sec.substr(5)
			data["bestiary"][sid] = {
				"kills": int(cfg.get_value(sec, "kills", 0)),
				"deaths": int(cfg.get_value(sec, "deaths", 0)),
			}
	return data

const ENEMY_EYES := {
	"experiment": {"dx": 2.0, "dy": -3.2, "col": Color(1.0, 0.58, 0.13), "mode": "one"},
	"albino":     {"dx": 2.0, "dy": -3.2, "col": Color(1.0, 0.68, 0.27), "mode": "one"},
	"orange":     {"dx": 2.0, "dy": -4.7, "col": Color(0.99, 0.62, 0.76), "mode": "one"},
	"milky":      {"dx": 2.0, "dy":  0.6, "col": Color(0.34, 0.87, 1.0),  "mode": "one"},
	"leapy":      {"dx": 2.0, "dy": -4.0, "col": Color(1.0, 0.66, 0.13), "mode": "one"},
	"chompy":     {"dx": 2.0, "dy": -3.1, "col": Color(0.95, 0.16, 0.22), "mode": "one"},
	"roza":       {"dx": 2.0, "dy": -3.0, "col": Color(0.24, 0.77, 1.0),  "mode": "one"},
	"voyager":    {"dx": 2.0, "dy": -2.8, "col": Color(1.0, 0.91, 0.23), "mode": "one"},
	"baron":      {"dx": 2.0, "dy": -5.8, "col": Color(0.30, 0.93, 0.38), "mode": "one"},
	"chik":       {"dx": 2.0, "dy": -2.3, "col": Color(0.91, 0.64, 0.42), "mode": "one"},
	"crystal":    {"dx": 2.0, "dy": -3.7, "col": Color(0.32, 0.95, 0.78), "mode": "one"},
	"velvet":     {"dx": 2.0, "dy": -4.0, "col": Color(0.95, 0.11, 0.24), "mode": "six"},
	"icke":       {"dx": 2.0, "dy": -1.5, "col": Color(1.0, 0.76, 0.24), "mode": "one"},
	"shelly":     {"dx": 2.0, "dy": -4.7, "col": Color(0.46, 1.0, 0.35),  "mode": "four"},
	"dune":       {"dx": 2.0, "dy": -4.0, "col": Color(1.0, 1.0, 1.0),    "mode": "slit"},
}

static func save_store(data: Dictionary) -> void:
	var cfg := ConfigFile.new()
	for rk in data.get("records", {}).keys():
		var r: Dictionary = data["records"][rk]
		var sec := "rec_" + String(rk)
		for f in ["best_wave", "best_score", "best_combo", "best_rank", "wins", "runs"]:
			cfg.set_value(sec, f, int(r.get(f, 0)))
	for sid in data.get("bestiary", {}).keys():
		var b: Dictionary = data["bestiary"][sid]
		var sec := "best_" + String(sid)
		cfg.set_value(sec, "kills", int(b.get("kills", 0)))
		cfg.set_value(sec, "deaths", int(b.get("deaths", 0)))
	cfg.save(SAVE_PATH)
