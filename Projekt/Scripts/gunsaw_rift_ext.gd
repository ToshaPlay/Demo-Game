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

const BARREL_TYPES := ["fire", "ice", "shock", "toxic"]
const EVENT_ORDER := ["", "blackout", "blood_rain", "ambush", "low_grav", "storm", "phantoms", "gold_rush"]
const EVENT_LABELS := {
	"": "НЕТ",
	"blackout": "ТЬМА",
	"blood_rain": "ДОЖДЬ",
	"ambush": "ЗАСАДА",
	"low_grav": "ГРАВИТ.",
	"storm": "БУРЯ",
	"phantoms": "ФАНТОМЫ",
	"gold_rush": "ЗОЛОТО",
}
const BOSS_RUSH_ORDER := [
	"experiment", "albino", "leapy", "chompy", "milky",
	"roza", "voyager", "chik", "crystal", "velvet",
	"icke", "orange", "shelly", "dune", "baron",
]
const ACHIEVEMENTS := [
	{"id": "first_kill",    "title": "ПЕРВАЯ КРОВЬ",      "desc": "Убей первого врага в Разломе.",        "col": Color(1.0, 0.52, 0.52)},
	{"id": "combo_10",      "title": "СЕРИЯ ×10",         "desc": "Достигни комбо ×10.",                  "col": Color(1.0, 0.65, 0.85)},
	{"id": "combo_20",      "title": "НЕОСТАНОВИМЫЙ",     "desc": "Достигни комбо ×20.",                  "col": Color(1.0, 0.42, 0.72)},
	{"id": "overkill_10",   "title": "В ЩЕПКИ!",          "desc": "Сделай 10 оверкиллов за забег.",       "col": Color(1.0, 0.86, 0.25)},
	{"id": "parry_10",      "title": "СТАЛЬНАЯ СТЕНА",    "desc": "Сделай 10 парри/блоков за забег.",     "col": Color(0.55, 0.95, 1.0)},
	{"id": "barrel_king",   "title": "КОРОЛЬ БОЧЕК",      "desc": "Убей 5 врагов бочками за забег.",      "col": Color(1.0, 0.56, 0.22)},
	{"id": "ice_breaker",   "title": "АБСОЛЮТНЫЙ НОЛЬ",   "desc": "Заморозь 3+ врагов ледяной бочкой.",   "col": Color(0.46, 0.90, 1.0)},
	{"id": "shock_chain",   "title": "ВЫСОКОЕ НАПР.",     "desc": "Порази 3+ врагов цепной молнией.",     "col": Color(0.98, 0.94, 0.34)},
	{"id": "toxic_melt",    "title": "ХИМИЧЕСКАЯ АТАКА",  "desc": "Добей врага токсичным облаком.",       "col": Color(0.62, 1.0, 0.30)},
	{"id": "blind_win",     "title": "В ТЕМНОТЕ НАОЩУПЬ", "desc": "Пройди волну с событием ЗАТЕМНЕНИЕ.",  "col": Color(0.75, 0.58, 1.0)},
	{"id": "rank_s",        "title": "МАСТЕР СТИЛЯ",      "desc": "Достигни ранга стиля S.",              "col": Color(1.0, 0.42, 0.24)},
	{"id": "rank_ss",       "title": "ЛЕГЕНДА РАЗЛОМА",   "desc": "Достигни ранга стиля SS.",             "col": Color(1.0, 0.20, 0.46)},
	{"id": "phase2_baron",  "title": "ГНЕВ БАРОНА",       "desc": "Доведи Альфа-Барона до 2-й фазы.",     "col": Color(1.0, 0.30, 0.25)},
	{"id": "boss_rush_win", "title": "ПАЛАЧ ЭЛИТ",        "desc": "Пройди режим БОСС-РАШ (15 боссов).",   "col": Color(1.0, 0.80, 0.26)},
	{"id": "hard_win",      "title": "ЗАКАЛЁННЫЙ АДОМ",   "desc": "Пройди 20 волн в ХАРДМОДЕ.",           "col": Color(1.0, 0.22, 0.36)},
	{"id": "endless_30",    "title": "СКВОЗЬ ВЕЧНОСТЬ",   "desc": "Дойди до 30-й волны в Бескон.",        "col": Color(0.45, 0.98, 1.0)},
	# --- 50 bonus & joke achievements! ---
	{"id": "ice_roza",        "title": "ЛЕДЯНОЙ БУКЕТ",      "desc": "Убей Розу ледяным взрывом.",           "col": Color(0.55, 0.95, 1.0)},
	{"id": "self_boom",       "title": "ТБ? НЕ СЛЫШАЛ",      "desc": "Подорви самого себя бочкой.",          "col": Color(1.0, 0.45, 0.25)},
	{"id": "ketchup_witness", "title": "ПРИЯТНОГО АППЕТИТА", "desc": "Увидеть, как Наблюдатель пьёт кетчуп.", "col": Color(1.0, 0.26, 0.26)},
	{"id": "watcher_rain",    "title": "ЗОНТ ОТ КРОВИ",      "desc": "Наблюдатель открыл зонт под дождём.",  "col": Color(0.84, 0.36, 0.36)},
	{"id": "watcher_void",    "title": "ГДЕ ЛИЦО?!",         "desc": "Наблюдатель остался без лица во тьме.", "col": Color(0.72, 0.56, 1.0)},
	{"id": "watcher_hype",    "title": "СПАМ В ЧАТЕ [=)]",   "desc": "Довести Наблюдателя до хайп-спама.",   "col": Color(1.0, 0.24, 0.34)},
	{"id": "watcher_flower",  "title": "НУ, ЗАТО ЦВЕТОЧЕК",  "desc": "Наблюдатель протянул вялый цветок.",   "col": Color(0.98, 0.85, 0.34)},
	{"id": "watcher_cross",   "title": "ОН УЛЫБАЕТСЯ...",    "desc": "Наблюдатель скрестил клинки.",         "col": Color(0.95, 0.30, 0.38)},
	{"id": "watcher_palm",    "title": "РУКАЛИЦО В ЦЕПЯХ",   "desc": "Наблюдатель закрыл лицо от твоей игры.", "col": Color(0.68, 0.72, 0.96)},
	{"id": "watcher_laugh",   "title": "СМЕХ ЗА КАДРОМ",     "desc": "Наблюдатель хохочет от хаоса.",        "col": Color(0.90, 0.92, 1.0)},
	{"id": "paparazzi",       "title": "ПАПАРАЦЦИ",          "desc": "Сделай скриншот в фото-режиме [P+S].", "col": Color(0.62, 0.98, 0.78)},
	{"id": "photo_fan",       "title": "КИНЕМАТОГРАФ",       "desc": "Скрой HUD в фото-режиме [P+H].",       "col": Color(0.60, 0.88, 1.0)},
	{"id": "lab_rat",         "title": "КРЫСА ИЗ ЛАБЫ",      "desc": "Зайди в Полигон [T].",                 "col": Color(0.55, 1.0, 0.70)},
	{"id": "one_hp_clutch",   "title": "НА ВОЛОСКЕ",         "desc": "Зачисти волну с ровно 1 HP!",          "col": Color(1.0, 0.28, 0.38)},
	{"id": "no_hit_wave",     "title": "НЕПРИКАСАЕМЫЙ",      "desc": "Пройди волну без единого удара.",      "col": Color(0.65, 1.0, 0.88)},
	{"id": "no_hit_3",        "title": "ПРИЗРАК РАЗЛОМА",    "desc": "3 волны подряд без получения урона!",  "col": Color(0.45, 0.95, 1.0)},
	{"id": "wave_5",          "title": "РАЗМИНКА",           "desc": "Пройди 5-ю волну.",                    "col": Color(0.98, 0.84, 0.50)},
	{"id": "wave_10",         "title": "ЭКВАТОР АДА",        "desc": "Пройди 10-ю волну.",                   "col": Color(1.0, 0.68, 0.35)},
	{"id": "wave_15",         "title": "ПОЧТИ ДОШЁЛ",        "desc": "Пройди 15-ю волну.",                   "col": Color(1.0, 0.48, 0.38)},
	{"id": "wave_20",         "title": "ПОКОРИТЕЛЬ РАЗЛОМА", "desc": "Пройди все 20 волн!",                  "col": Color(1.0, 0.86, 0.24)},
	{"id": "endless_25",      "title": "ЧЕТВЕРТЬ СОТНИ",     "desc": "Дойди до 25-й волны в Бескон.",        "col": Color(0.58, 0.92, 1.0)},
	{"id": "kill_50",         "title": "МЯСОРУБКА",          "desc": "Убей 50 врагов за забег.",             "col": Color(1.0, 0.36, 0.36)},
	{"id": "kill_100",        "title": "ЛЕГЕНДА АРЕНЫ",      "desc": "Убей 100 врагов за забег.",            "col": Color(1.0, 0.18, 0.42)},
	{"id": "air_kill_5",      "title": "НЕБЕСНЫЙ ПИНОК",     "desc": "Добей 5 врагов в прыжке за забег.",    "col": Color(0.55, 0.92, 1.0)},
	{"id": "dash_spam",       "title": "ЭЛЕКТРОВЕНИК",       "desc": "Сделай 20 рывков за забег.",           "col": Color(0.45, 0.98, 0.92)},
	{"id": "combo_30",        "title": "БОГ КОМБО",          "desc": "Достигни комбо ×30!",                  "col": Color(1.0, 0.32, 0.78)},
	{"id": "overkill_25",     "title": "ИЗВИНИТЕ, ПЕРЕБОР",  "desc": "Сделай 25 оверкиллов за забег.",       "col": Color(1.0, 0.90, 0.22)},
	{"id": "barrel_10",       "title": "ПОДРЫВНИК ГОДА",     "desc": "10 убийств бочками за забег.",         "col": Color(1.0, 0.50, 0.18)},
	{"id": "chain_boom",      "title": "ЭФФЕКТ ДОМИНО",      "desc": "Взорви бочку цепной реакцией!",        "col": Color(1.0, 0.66, 0.26)},
	{"id": "elite_boom",      "title": "БОМБА ДЛЯ БОССА",    "desc": "Прикончи элитного врага бочкой.",      "col": Color(1.0, 0.78, 0.24)},
	{"id": "freeze_baron",    "title": "КОРОЛЬ НА ЛЬДУ",     "desc": "Заморозь Альфа-Барона.",               "col": Color(0.48, 0.92, 1.0)},
	{"id": "shock_baron",     "title": "БАРОН ПОД ТОКОМ",    "desc": "Ударь Альфа-Барона цепной молнией.",   "col": Color(1.0, 0.95, 0.36)},
	{"id": "toxic_baron",     "title": "ДИХЛОФОС",           "desc": "Потрави Барона токсичным облаком.",    "col": Color(0.62, 1.0, 0.28)},
	{"id": "fire_milky",      "title": "КИПЯЧЁНОЕ МОЛОКО",   "desc": "Убей Milky огненной бочкой.",          "col": Color(1.0, 0.58, 0.26)},
	{"id": "shock_orange",    "title": "ВЫЖАТЫЙ ЦИТРУС",     "desc": "Убей Orange шоковой бочкой.",          "col": Color(1.0, 0.72, 0.20)},
	{"id": "toxic_shelly",    "title": "КИСЛОТНЫЙ ПАНЦИРЬ",  "desc": "Убей Shelly токсичной бочкой.",        "col": Color(0.58, 1.0, 0.42)},
	{"id": "ice_dune",        "title": "СНЕЖНАЯ ПУСТЫНЯ",    "desc": "Убей Dune ледяной бочкой.",            "col": Color(0.65, 0.94, 1.0)},
	{"id": "kill_velvet",     "title": "ТАПКОМ ПО ПАУКУ",    "desc": "Убей Velvet.",                         "col": Color(0.92, 0.36, 0.58)},
	{"id": "kill_crystal",    "title": "ХРУСТАЛЬНЫЙ ЗВОН",   "desc": "Убей Crystal.",                        "col": Color(0.38, 0.98, 0.80)},
	{"id": "kill_baron",      "title": "ЦАРЕУБИЙЦА",         "desc": "Убей Альфа-Барона.",                   "col": Color(0.44, 0.98, 0.44)},
	{"id": "kill_chik",       "title": "ЖАРЕНЫЙ ЦЫПЛЁНОК",   "desc": "Убей Chik.",                           "col": Color(1.0, 0.74, 0.42)},
	{"id": "kill_chompy",     "title": "К СТОМАТОЛОГУ!",     "desc": "Убей Chompy.",                         "col": Color(1.0, 0.32, 0.38)},
	{"id": "nut_slash_10",    "title": "СКРИПКА ИЗ ЩЕПОК",   "desc": "10 убийств саблей Щелкунчика.",        "col": Color(1.0, 0.30, 0.44)},
	{"id": "nut_win",         "title": "РОЖДЕСТВО СПАСЕНО",  "desc": "Пройди 20 волн за Щелкунчика.",        "col": Color(1.0, 0.84, 0.30)},
	{"id": "crow_win",        "title": "ЧЁРНОЕ ПЕРО",        "desc": "Пройди 20 волн за Кроу.",              "col": Color(0.96, 0.30, 0.46)},
	{"id": "heal_taunt",      "title": "ЗАВОДНАЯ МУЗЫКА",    "desc": "Подлечись насмешкой Щелкунчика [F].",  "col": Color(1.0, 0.88, 0.32)},
	{"id": "coin_10",         "title": "КАПИТАЛИСТ",         "desc": "Собери 10 монет Золотой лихорадки.",   "col": Color(1.0, 0.92, 0.24)},
	{"id": "storm_win",       "title": "ПРОТИВ ВЕТРА",       "desc": "Пройди волну в событии БУРЯ.",         "col": Color(0.65, 0.84, 1.0)},
	{"id": "low_grav_win",    "title": "КОСМОНАВТ",          "desc": "Пройди волну с НИЗКОЙ ГРАВИТАЦИЕЙ.",   "col": Color(0.45, 0.96, 1.0)},
	{"id": "phantom_win",     "title": "ОХОТНИК НА МИРАЖИ",  "desc": "Пройди волну с ФАНТОМАМИ.",            "col": Color(0.76, 0.56, 1.0)},
	{"id": "one_x_win",       "title": "ЧЕТВЁРТОЕ ИЗМЕРЕНИЕ", "desc": "Пройди Разлом за 1x1x1x1.",            "col": Color(0.24, 1.0, 0.36)},
	{"id": "one_x_army",      "title": "НЕКРОМАНТ",           "desc": "Призови 3+ зомби с 1x1x1x1.",          "col": Color(0.32, 0.92, 0.42)},
	{"id": "one_x_entangle",  "title": "СЮДА, КЛОУН",         "desc": "Притяни врага мечом Entanglement.",    "col": Color(0.95, 0.24, 0.36)},
	{"id": "one_x_mass",      "title": "ЗАРАЖЕНИЕ КОДА",      "desc": "Задень 3+ врагов волной Mass Infect.", "col": Color(0.45, 1.0, 0.55)},
]
const ACH_PER_PAGE := 16
const FX_SKINS := [
	{"id": "default", "name": "КЛАССИКА", "req": 0,  "trail": Color(0.45, 0.94, 1.0), "saber": Color(1.0, 0.88, 0.30), "frame": Color(0.45, 0.88, 1.0)},
	{"id": "crimson", "name": "АЛЫЙ",     "req": 3,  "trail": Color(1.0, 0.22, 0.34), "saber": Color(1.0, 0.32, 0.44), "frame": Color(1.0, 0.24, 0.36)},
	{"id": "gold",    "name": "ЗОЛОТО",   "req": 6,  "trail": Color(1.0, 0.84, 0.22), "saber": Color(1.0, 0.94, 0.46), "frame": Color(1.0, 0.82, 0.24)},
	{"id": "neon",    "name": "НЕОН",     "req": 10, "trail": Color(0.26, 1.0, 0.82), "saber": Color(0.38, 1.0, 0.92), "frame": Color(0.28, 1.0, 0.84)},
	{"id": "void",    "name": "БЕЗДНА",   "req": 14, "trail": Color(0.76, 0.34, 1.0), "saber": Color(0.88, 0.48, 1.0), "frame": Color(0.78, 0.38, 1.0)},
]

static func fx_skin_def(sid: String) -> Dictionary:
	for s in FX_SKINS:
		if String(s["id"]) == sid:
			return s
	return FX_SKINS[0]

static func load_store() -> Dictionary:
	var data := {"records": {}, "bestiary": {}, "achs": {}, "fx_skin": "default"}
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
		elif sec == "achs":
			for k in cfg.get_section_keys(sec):
				if bool(cfg.get_value(sec, k, false)):
					data["achs"][k] = true
		elif sec == "prefs":
			data["fx_skin"] = String(cfg.get_value(sec, "fx_skin", "default"))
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
	for ak in data.get("achs", {}).keys():
		if bool(data["achs"][ak]):
			cfg.set_value("achs", String(ak), true)
	cfg.set_value("prefs", "fx_skin", String(data.get("fx_skin", "default")))
	cfg.save(SAVE_PATH)
