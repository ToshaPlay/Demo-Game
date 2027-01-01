extends Control

## РАЗЛОМ ГАНСО — Epic 20-Wave & Endless Gauntlet Overhaul
## Rift-Slayer hero sprites, Down+Jump Dropkick, 15 composite Glory Kill scenes,
## heavy VFX, overhauled Rift Arena, randomized 20 waves + toggleable Endless Mode.

const W := 576.0
const H := 324.0
const ARENA_W := 960.0
const FLOOR_Y := 274.0
const GRAVITY := 860.0
const MAX_HP := 20
const TOTAL_WAVES := 20

const PLATS := [
	Rect2(48, 218, 96, 10),
	Rect2(204, 174, 112, 10),
	Rect2(140, 122, 84, 10),
	Rect2(408, 186, 144, 10),
	Rect2(436, 118, 88, 10),
	Rect2(644, 174, 112, 10),
	Rect2(736, 122, 84, 10),
	Rect2(816, 218, 96, 10),
]

const SPAWN_PTS := [
	Vector2(76, FLOOR_Y - 14),
	Vector2(180, FLOOR_Y - 14),
	Vector2(310, FLOOR_Y - 14),
	Vector2(480, FLOOR_Y - 14),
	Vector2(650, FLOOR_Y - 14),
	Vector2(780, FLOOR_Y - 14),
	Vector2(884, FLOOR_Y - 14),
	Vector2(260, 160),
	Vector2(480, 172),
	Vector2(700, 160),
]

const ARENA_MODES := ["rift", "xmas", "exe", "backrooms", "sfoth", "random"]
const ARENA_LABELS := {
	"rift": "РАЗЛОМ",
	"xmas": "НОВЫЙ ГОД",
	"exe": "EXE ЦВЕТЫ",
	"backrooms": "БЭКРУМС",
	"sfoth": "SFOTH",
	"random": "СЛУЧ.",
}

const POOL_EARLY := ["experiment", "albino", "leapy", "orange", "milky"]
const POOL_MID := ["experiment", "albino", "leapy", "orange", "milky", "roza", "chompy", "voyager", "chik", "crystal", "icke"]
const POOL_ALL := ["experiment", "albino", "leapy", "orange", "milky", "roza", "chompy", "voyager", "chik", "crystal", "icke", "velvet", "shelly", "dune", "baron"]
const POOL_ELITES := ["baron", "velvet", "shelly", "dune"]

const DIALOGUE := [
	{"who": "baron", "name": "BARON", "col": Color(0.95, 0.30, 0.26), "txt": "Тихо всем. Рыцарь-Капитан сломал нашу Печать — нам не нужен лишний кровопролит, но Разлом затянул тебя сюда."},
	{"who": "velvet", "name": "VELVET", "col": Color(1.0, 0.24, 0.26), "txt": "Не слушай старого козла, сладенький~ Шесть моих глаз уже оценили, какой ты... свеженький."},
	{"who": "roza", "name": "ROZA", "col": Color(0.70, 0.97, 1.0), "txt": "Ч-чёрт, руки опять мёрзнут... Пожалуйста, не подходи близко — я правда не хочу никого замораживать!"},
	{"who": "icke", "name": "ICKE", "col": Color(0.84, 0.54, 0.55), "txt": "Да заткнитесь вы! Я первым ему ноги переломаю — гляди, бинты даже новые надел!"},
	{"who": "hero", "name": "ГЕРОЙ", "col": Color(0.45, 0.90, 1.0), "txt": "Я вернул свет в Цитрус — закрою и ваш Разлом. Держитесь крепче!"},
	{"who": "baron", "name": "BARON", "col": Color(1.0, 0.78, 0.28), "txt": "Стой ровно, путник. Пятнадцать совианцев. Двадцать волн. Да победит справедливость."},
]

const GLORY_KILLS := {
	"experiment": {"name": "МЯСОРУБКА КОМПАНИИ", "line": "Э-э... я реально победил?! Хрень какая-то, ща меня стошнит!", "col": Color(1.0, 0.80, 0.57)},
	"albino": {"name": "РЕЦЕССИВНАЯ ВСПЫШКА", "line": "И-и это я ещё слабее обычного Экспи! Не путай меня с Милки!", "col": Color(0.97, 0.94, 0.88)},
	"orange": {"name": "ДОБРЫЙ БАБАХ", "line": "ОЙ, ПРОСТИ, ПРИЯТЕЛЬ! Я не хотел так сильно дробовиком...", "col": Color(0.95, 0.75, 0.45)},
	"milky": {"name": "ПРОТОКОЛ 03", "line": "Протокол 03 завершён. Зафиксируй: я НЕ милый.", "col": Color(0.86, 0.86, 0.86)},
	"leapy": {"name": "ШОУ НА БИС", "line": "ВИДЕЛ МОИ ЛИСТОВЫЕ ХВОСТИКИ?! Аплодисменты! ...Эй, ты чё, не встаёшь?", "col": Color(0.88, 0.90, 0.42)},
	"chompy": {"name": "МОКРЫЙ КУСЬ", "line": "Ой, прости, я опять хвостом всё сбил! Обнимашки?", "col": Color(0.51, 0.58, 0.92)},
	"roza": {"name": "ЛЕДЯНОЙ СВИНЕЦ", "line": "П-прости! Я запаниковала и пули замёрзли... и я НЕ Чомпи!", "col": Color(0.65, 0.96, 1.0)},
	"voyager": {"name": "ТЕНЕВОЙ ШКВАЛ", "line": "Достойно для не-совианца. Только... никогда больше не трогай мой нос.", "col": Color(0.82, 0.36, 0.72)},
	"baron": {"name": "СУД БЕЗ ГОРДЫНИ", "line": "Прости, путник. Я приму эту ношу. Покойся с миром.", "col": Color(0.96, 0.32, 0.26)},
	"chik": {"name": "НЕРВНОЕ ПИКЕ", "line": "ФУ, ЖЁЛТЫЙ, КРАСНЫЙ — ВСЁ В КРОВИ! Кто это теперь убирать будет?!", "col": Color(0.85, 0.36, 0.64)},
	"crystal": {"name": "БРОСОК ЯЗЫКОМ", "line": "Ай, язык свело! Зато двадцать метров — прямо в цель :33", "col": Color(0.40, 1.0, 0.55)},
	"velvet": {"name": "ШЁЛКОВОЕ МЕНЮ", "line": "Не бойся, сладенький~ Сначала поболтаем... потом поужинаю~", "col": Color(1.0, 0.20, 0.24)},
	"icke": {"name": "ПИНОК НА АДРЕНАЛИНЕ", "line": "ХА! Сильнее, быстрее и круче! Бинты даже не испачкал!", "col": Color(0.90, 0.50, 0.52)},
	"shelly": {"name": "НЕОНО-ЖАЛО", "line": "*спокойный жест руками* ... *тихое неоновое сияние*", "col": Color(0.74, 1.0, 0.0)},
	"dune": {"name": "ГОЛОДНЫЙ КУСЬ", "line": "Дюн... на-шёл... е-ду! Дру-же-ский... ку-сь?", "col": Color(0.82, 0.56, 0.56)},
}

const DIALOGUE_CROW := [
	{"who": "baron", "name": "BARON", "col": Color(0.95, 0.30, 0.26), "txt": "Погодите... Стоять всем. Почему у этого путника один глаз горит как Кровавая Печать?"},
	{"who": "velvet", "name": "VELVET", "col": Color(1.0, 0.24, 0.26), "txt": "М-м-м, пёрышки и красный глаз~ Неужели ты сам сбежал из чёрного мира EXE, воробушек?"},
	{"who": "roza", "name": "ROZA", "col": Color(0.70, 0.97, 1.0), "txt": "У-ух, от него веет чем-то жутким... Даже мой лёд рядом с ним дрожит!"},
	{"who": "icke", "name": "ICKE", "col": Color(0.84, 0.54, 0.55), "txt": "Хмф! Птиц в плаще ещё не хватало! Ну давай, покажи свои когти!"},
	{"who": "hero", "name": "ВОРОН", "col": Color(0.92, 0.30, 0.36), "txt": "Не путай меня с теми демонами. Я прошёл их всех — и ваш Разлом закрою тоже."},
	{"who": "baron", "name": "BARON", "col": Color(1.0, 0.78, 0.28), "txt": "Стой ровно, Ворон. Двадцать волн... и постарайся не будить то, что спит в твоём глазу."},
]

const SETUP_SKIN_RECT := Rect2(202, 82, 240, 22)
const SETUP_ARENA_RECT := Rect2(202, 108, 240, 22)
const SETUP_ENDLESS_RECT := Rect2(202, 134, 240, 22)
const SETUP_HARD_RECT := Rect2(202, 160, 118, 22)
const SETUP_BOSSRUSH_RECT := Rect2(324, 160, 118, 22)
const SETUP_TIME_MONEY_RECT := Rect2(126, 188, 180, 22)
const SETUP_GLORY_RECT := Rect2(314, 188, 128, 22)
const SETUP_MODS_RECT := Rect2(126, 214, 76, 22)
const SETUP_BEST_RECT := Rect2(206, 214, 76, 22)
const SETUP_ACH_RECT := Rect2(286, 214, 76, 22)
const SETUP_SAND_RECT := Rect2(366, 214, 76, 22)
const SETUP_START_RECT := Rect2(134, 248, 308, 32)
const TIME_MONEY_MUSIC := {
	3: {"volume": 0.20},
	2: {"volume": 0.20},
	1: {"volume": 0.20},
}

const GunsawRiftLines = preload("res://Scripts/gunsaw_rift_lines.gd")
const GunsawTimeMoneyLines = preload("res://Scripts/gunsaw_time_money_lines.gd")
const GunsawRiftExt = preload("res://Scripts/gunsaw_rift_ext.gd")
const GunsawData = preload("res://Scripts/gunsaw_data.gd")
const GauntletRules = preload("res://Scripts/gunsaw_gauntlet_rules.gd")

const DIALOGUE_NUT := [
	{"who": "baron", "name": "BARON", "col": Color(0.95, 0.30, 0.26), "txt": "Погодите... Что это за красная игрушка? Почему у него на спине крутится заводной ключ?!"},
	{"who": "velvet", "name": "VELVET", "col": Color(1.0, 0.24, 0.26), "txt": "Ой, какой жуткий солдатик~ А эта гигантская сабля... она точно из дерева, милашка?"},
	{"who": "roza", "name": "ROZA", "col": Color(0.70, 0.97, 1.0), "txt": "К-когда он улыбается, мне кажется, он сейчас всех нас пополам перегрызёт!"},
	{"who": "icke", "name": "ICKE", "col": Color(0.84, 0.54, 0.55), "txt": "И что за «CK» у тебя на поясе?! Чё ты стоишь и хихикаешь?!"},
	{"who": "hero", "name": "ЩЕЛКУНЧИК", "col": Color(1.0, 0.22, 0.30), "txt": "ХИ-ХИ-ХИ! ОТ САНТЫ! Подарочек уже идёт... ШАГОМ МАРШ!"},
	{"who": "baron", "name": "BARON", "col": Color(1.0, 0.78, 0.28), "txt": "Держите дистанцию, совианцы! Эта кукла не остановится, пока не дойдёт до стены!"},
]

const WIN_DIALOGUE_NUT := [
	{"who": "baron", "name": "BARON", "col": Color(1.0, 0.72, 0.25), "txt": "Мой щит... даже колокол пробил. Стой, заводная душа — бой закончен."},
	{"who": "roza", "name": "ROZA", "col": Color(1.0, 0.45, 0.75), "txt": "Ой, а жёлтый подарочек правда лечил... странный ты, Щелкунчик..."},
	{"who": "experiment", "name": "ЭКСПЕРИМЕНТ", "col": Color(0.95, 0.90, 0.35), "txt": "Пять урона за взмах и ноль тормозов... Ты вообще не человек, да, приятель?"},
	{"who": "hero", "name": "ЩЕЛКУНЧИК", "col": Color(1.0, 0.22, 0.30), "txt": "САМАЯ КРУТАЯ ИГРУШКА К РОЖДЕСТВУ!! ЕЩЁ РАЗОК — НА ТАРАН!"},
	{"who": "baron", "name": "BARON", "col": Color(1.0, 0.72, 0.25), "txt": "Уходи с миром под звон колоколов... и не заводи свой ключ слишком громко."},
	{"who": "hero", "name": "ЩЕЛКУНЧИК", "col": Color(1.0, 0.22, 0.30), "txt": "Хи-хи-хи... С Новым Годом, совианцы!"},
]

const DIALOGUE_1X := [
	{"who": "baron", "name": "BARON", "col": Color(1.0, 0.72, 0.25), "txt": "Четвёртое измерение трещит... кто ты, тварь с короной Домино?!"},
	{"who": "hero", "name": "1x1x1x1", "col": Color(0.28, 1.0, 0.42), "txt": "Я — злоба, вырванная из Shedletsky. Мой код гниёт... как и ваш."},
	{"who": "experiment", "name": "ЭКСПЕРИМЕНТ", "col": Color(0.95, 0.90, 0.35), "txt": "Эй! У него рёбра сквозь зелёный торс просвечивают! И глаз горит!"},
	{"who": "hero", "name": "1x1x1x1", "col": Color(0.28, 1.0, 0.42), "txt": "Daemonshank ждёт. Падите — и вы встанете моими мёртвыми пешками."},
]
const WIN_DIALOGUE_1X := [
	{"who": "roza", "name": "ROZA", "col": Color(1.0, 0.45, 0.75), "txt": "Д-даже зомби... ты правда всех нас поднял против нас самих..."},
	{"who": "baron", "name": "BARON", "col": Color(1.0, 0.72, 0.25), "txt": "Чудовище из Necrobloxicon... забирай свой Разлом и уходи."},
	{"who": "hero", "name": "1x1x1x1", "col": Color(0.28, 1.0, 0.42), "txt": "Эта клетка не удержит четвёртое измерение. Заражение только началось."},
]

var one_x_tex := {}
var one_x_face_tex: Dictionary = {}
var one_x_wave_tex: Array = []
var one_x_minion_tex: Array = []
var one_x_sword_tex: Texture2D = null
var cockatiel_tex: Array = []
var one_x_slash_t := 0.0
var one_x_throw_t := 0.0
var one_x_eye_anim_t := 0.0
var one_x_summon_t := 0.0
var one_x_mass_cd := 0.0
var one_x_entangle_cd := 0.0
var one_x_eye_cd := 0.0
var one_x_eye_t := 0.0
var one_x_waves: Array = []
var one_x_swords: Array = []
var one_x_minions: Array = []
var nut_tex := {}
var nut_face_tex: Dictionary = {}
var nut_gift_tex: Texture2D = null
var nut_ram_t := 0.0
var nut_ram_dir := 1.0
var nut_slash_t := 0.0
var nut_slash_cd := 0.0
var nut_slash_dir := 1.0
var nut_slash_hits: Array = []
var nut_taunt_cd := 0.0
var nut_music_low := false
var nut_gifts: Array = []
var hard_mode := false
var mods := {"melee_only": false, "one_shot": false, "turbo": false, "no_heal": false}
var ext_store := {"records": {}, "bestiary": {}}
var setup_sub := ""  # "", "mods", "bestiary"
var best_idx := 0
var run_stats := {"kills": 0, "overkills": 0, "parries": 0, "barrel_kills": 0, "elite_kills": 0, "saber_slices": 0, "max_combo": 0, "max_rank": 0, "dmg_taken": 0}
var last_rec_is_new := false
var last_rec_snap := {}
var last_rec_prev := {}
var last_rec_flags := {}
var last_rec_key := ""
var last_run_entry := {}
var active_run_config := {}
var run_seed := ""
var seed_source := "auto"  # auto | custom | daily | share
var daily_challenge := false
var daily_date := ""
var run_finalized := false
var run_started_unix := 0
var run_elapsed := 0.0
var save_notice := ""
var history_idx := 0
var history_page := 0
var seed_editing := false
var seed_edit_mode := "seed"  # seed | code
var seed_buffer := ""

# Style rank (D..SS)
var style_pts := 0.0
var last_style_act := ""
var style_flash := 0.0

# Living arena hazards & wave events
var barrels: Array = []
var ice_patches: Array = []
var web_traps: Array = []
var rain_drops: Array = []
var wave_event := ""  # "", "blackout", "blood_rain", "ambush"
var ambush_queue: Array = []
var ambush_t := 0.0
var spot_x := 280.0
var spot_dir := 1.0

# Dynamic camera & final-kill slow-mo & trauma
var cam_zoom_kick := 0.0
var fin_slow_t := 0.0
var fin_slow_used := false
var trauma_a := 0.0
var hb_player: AudioStreamPlayer = null
var blackout_tex: ImageTexture = null

# Sandbox mode
var sb_sel := 0
var sb_ai := true
var sb_panel_open := true
var sb_wave_idx := 0
var sb_barrel_idx := 0

# Iter 73: Boss Rush (5), 4 Sega barrel types + anims (8), 4 new events (9), Achievements + FX skins (11), Pause/Photo (13)
var boss_rush := false
var barrel_tex := {}
var barrel_anims: Array = []
var toxic_clouds: Array = []
var shock_arcs: Array = []
var wind_dir := 1.0
var wind_t := 0.0
var gold_coins: Array = []
var coin_cd := 0.0
var ach_toasts: Array = []
var ach_scroll := 0
var paused := false
var photo_hide_hud := false
var photo_zoom := 1.0
var photo_pan := Vector2.ZERO
var photo_msg := ""
var photo_msg_t := 0.0

var hero_tex := {}
var crow_tex := {}
var crow_l_tex := {}
var gs_tex := {}
var gk_scene_tex := {}
var env_tex := {}
var orange_tex: Texture2D = null

var phase := "setup"  # setup | cutscene | fight | glory_kill | gk_menu | win | gameover | roza_ending
var t := 0.0
var hit_stop := 0.0
var shake := 0.0
var flash_a := 0.0
var flash_col := Color.WHITE

# Cutscene
var dlg_idx := 0
var dlg_chars := 0.0

# Hero
var px := 110.0
var py := FLOOR_Y - 16.0
var vx := 0.0
var vy := 0.0
var facing := 1.0
var on_ground := true
var jumps_left := 2
var hp := MAX_HP
var hp_disp := float(MAX_HP)
var energy := 50.0
var invuln := 0.0
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := 1.0
var kick_t := 0.0
var kick_dir := 1.0
var kick_buf := 0.0
var frost_t := 0.0
var web_t := 0.0
var web_break := 0.0
var web_last_dir := 0
var web_wiggle := 0.0
var block_t := 0.0
var block_hit_t := 0.0
var blocking := false
var parry_t := 0.0
var heal_t := 0.0
var hero_hurt_t := 0.0
var hero_blood: Array = []
var go_t := 0.0
var go_timer := 15.0
var go_zero_t := 0.0
var go_thud := false
var go_dust: Array = []
var roza_t := 0.0
var roza_step := 0
var roza_petals: Array = []
var wave_r := -1.0
var wave_pos := Vector2.ZERO
var combo := 0
var combo_t := 0.0
var score := 0
var prev_on_ground := true

# Waves & Endless Mode
var wave_num := 1  # 1-based!
var wave_banner_t := 0.0
var wave_banner_txt := ""
var wave_banner_col := Color(1.0, 0.38, 0.56)
var wave_delay_t := 0.0
var pending_wave := 0
var pending_spawns: Array = []
var wave_barrel_plan: Array = []
var endless_mode := false
var time_money := false
var time_money_timer := GauntletRules.TIME_MONEY_DURATION
var time_money_music_stage := 3
var time_money_music_position := 0.0
var time_money_outcome := ""
var best_wave := 1
var rng := RandomNumberGenerator.new()

# Victory sunset cutscene dialogue
const WIN_DIALOGUE := [
	{"who": "baron", "name": "БАРОН", "col": Color(1.0, 0.72, 0.25), "txt": "Фух... этот шрам и за шесть дней не сойдёт... Ты заслужил тишину, путник."},
	{"who": "roza", "name": "РОЗА", "col": Color(1.0, 0.45, 0.75), "txt": "Б-больше никто не стреляет... даже холод отступает. Спасибо... что не добил нас со зла."},
	{"who": "experiment", "name": "ЭКСПЕРИМЕНТ", "col": Color(0.95, 0.90, 0.35), "txt": "Впервые... не мясорубка Компании. Нам пора. И не забывай — шоколад нам нельзя!"},
	{"who": "hero", "name": "ГЕРОЙ", "col": Color(0.45, 0.96, 1.0), "txt": "Разлом закрывается. Мне пора возвращаться домой."},
	{"who": "baron", "name": "БАРОН", "col": Color(1.0, 0.72, 0.25), "txt": "Иди с миром. Там, за краем неба... ждёт твой закат."},
	{"who": "hero", "name": "ГЕРОЙ", "col": Color(0.45, 0.96, 1.0), "txt": "Покойтесь с миром... совианцы Разлома."},
]

const WIN_DIALOGUE_CROW := [
	{"who": "baron", "name": "BARON", "col": Color(1.0, 0.72, 0.25), "txt": "Невероятно... Когда оба глаза вспыхнули алым, я думал, мир рухнет. Ты сдержал зверя, Ворон."},
	{"who": "roza", "name": "ROZA", "col": Color(1.0, 0.45, 0.75), "txt": "М-мне было так страшно в Последнем Стенде... но ты даже не тронул нас со зла."},
	{"who": "experiment", "name": "ЭКСПЕРИМЕНТ", "col": Color(0.95, 0.90, 0.35), "txt": "Перья, красные искры и нуль страха. Крутой из тебя охотник, птичий брат..."},
	{"who": "hero", "name": "ВОРОН", "col": Color(0.92, 0.30, 0.36), "txt": "Тьма внутри — лишь инструмент. Печать цела, а мне пора обратно в тень."},
	{"who": "baron", "name": "BARON", "col": Color(1.0, 0.72, 0.25), "txt": "Иди с миром. Если снова услышишь шёпот EXE... не отвечай ему."},
	{"who": "hero", "name": "ВОРОН", "col": Color(0.92, 0.30, 0.36), "txt": "Покойтесь с миром... совианцы Разлома."},
]

var hero_skin := "rift"
var crow_face_tex: Dictionary = {}

# Last Stand (Holy Orange resurrection) & dynamic music state
var last_stand_used := false
var last_stand_active := false
var last_stand_t := 0.0
var last_stand_stage := 0
var tough_music_started := false
var make_it_count_started := false
var cam_zoom := 1.0
var cam_focus := Vector2(W * 0.5, H * 0.5)
var cam_x := ARENA_W * 0.5

# Dropkick charge state
var kick_charging := false
var kick_charge := 0.0
var kick_charge_key := 0
var kick_dmg := 2

# Arena theme state
var arena_mode := "rift"
var cur_arena := "rift"
var backrooms_dip_cd := 5.2
var backrooms_dip_t := 0.0
var backrooms_dim := 0.0
var snow_flakes: Array = []
var exe_flowers: Array = []

# Victory sunset cutscene state
var win_dlg_idx := 0
var win_dlg_chars := 0.0
var win_walking := false
var win_walk_t := 0.0

# Entities & VFX
var enemies: Array = []
var projs: Array = []
var capsules: Array = []
var popups: Array = []
var particles: Array = []
var afterimages: Array = []
var rings: Array = []
var flashes: Array = []
var bolts: Array = []
var embers: Array = []
var speech_bubbles: Array = []
var delayed_says: Array = []
var gibs: Array = []
var yellow_stains: Array = []
var bolt_cd := 1.2
var after_cd := 0.0

# Glory Kill state
var gk_species := "baron"
var gk_t := 0.0
var gk_sel := 0
var gk_from_menu := false
var gk_prev_phase := "fight"
var gk_sfx_stage := 0
var gk_time_money_run := false

# Viewport scaling (logical 576x324 -> fills 1152x648 or any window size)
var _view_scale := 2.0
var _view_off := Vector2.ZERO
var _cur_off := Vector2.ZERO
var _cur_scale := 2.0
var zeike_tex: Dictionary = {}
var proj_tex: Dictionary = {}
var gib_tex: Dictionary = {}
const WATCHER_POS := Vector2(332.0, 68.0)

var face_tex: Dictionary = {}
var lamp_tex: Texture2D = null
var watcher_tex: Dictionary = {}
var nut_slash_fx_tex: Array = []
var watcher_check_t := 0.0
var watcher_ketchup_t := 0.0
var watcher_react_mode := ""
var watcher_react_t := 0.0
var watcher_tossed := false
var watcher_gulped := false
var watcher_bottles: Array = []
var ach_page := 0
var wave_dmg_taken := 0
var no_hit_streak := 0
var dash_cnt := 0
var air_kills := 0
var nut_slash_kills := 0
var gold_coins_got := 0

# Music-reactive visualizer (BGM bus ONLY) + HP distortion + low-HP state
var spec_inst: AudioEffectSpectrumAnalyzerInstance = null
var bgm_dist: AudioEffectDistortion = null
var bgm_lpf: AudioEffectLowPassFilter = null
var spec_bands: PackedFloat32Array = PackedFloat32Array()
var music_bass := 0.0
var music_mid := 0.0
var music_high := 0.0
var beat_pulse := 0.0
var prev_bass := 0.0
var low_hp_warned := false
var low_hp_say_cd := 0.0


func _update_view_metrics() -> Vector2:
	var vp := size
	if vp.x < 10.0 or vp.y < 10.0:
		vp = get_viewport_rect().size
	_view_scale = maxf(0.1, minf(vp.x / W, vp.y / H))
	_view_off = (vp - Vector2(W * _view_scale, H * _view_scale)) * 0.5
	return vp


func _screen_to_game(pos: Vector2) -> Vector2:
	_update_view_metrics()
	return (pos - _view_off) / _view_scale


func _today_date() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


func _make_auto_seed() -> String:
	var alphabet := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	var r := GauntletRules.rng_for("%d-%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()], "auto-seed")
	var result := ""
	for i in range(8):
		result += alphabet.substr(r.index(alphabet.length()), 1)
	return result


func _save_ext_store() -> bool:
	var saved := GunsawRiftExt.save_store(ext_store)
	if not saved:
		save_notice = "ОШИБКА СОХРАНЕНИЯ: данные не записаны"
	return saved


func _current_mode() -> String:
	return GauntletRules.mode_for(endless_mode, boss_rush, daily_date if daily_challenge else "", time_money)


func _glory_kills_enabled() -> bool:
	var settings = ext_store.get("settings", {})
	return not (settings is Dictionary and bool(settings.get("glory_kills", true)) == false)


func _toggle_glory_kills() -> void:
	if not (ext_store.get("settings", {}) is Dictionary):
		ext_store["settings"] = {}
	var settings: Dictionary = ext_store["settings"]
	settings["glory_kills"] = not bool(settings.get("glory_kills", true))
	ext_store["settings"] = settings
	_save_ext_store()
	save_notice = "ГЛОРИКИЛЛЫ: " + ("ВКЛ" if bool(settings["glory_kills"]) else "ВЫКЛ")
	AudioManager.play_sfx("click", 1.15 if bool(settings["glory_kills"]) else 0.85)
	queue_redraw()


func _toggle_time_money() -> void:
	time_money = not time_money
	if time_money:
		endless_mode = false
		boss_rush = false
		daily_challenge = false
		run_seed = _make_auto_seed()
		seed_source = "auto"
		time_money_timer = GauntletRules.TIME_MONEY_DURATION
		time_money_music_stage = 3
		time_money_music_position = 0.0
	AudioManager.play_sfx("click", 1.25 if time_money else 0.85)
	_popup(Vector2(W * 0.5, 42.0), "ВРЕМЯ ДЕНЬГИ: %s" % ("3 ВРАГА • 1:37 • ОДИН РАУНД" if time_money else "ВЫКЛ"), Color(1.0, 0.82, 0.28) if time_money else Color(0.75, 0.82, 0.92))
	queue_redraw()


func _save_time_money_music_position() -> void:
	if not time_money or AudioManager.current_bgm != "survival" or AudioManager.bgm_player == null:
		return
	time_money_music_position = maxf(0.0, AudioManager.bgm_player.get_playback_position())


func _guard_time_money_music() -> void:
	if not time_money:
		return
	# Guard every part, not only the audible one. No HP effect, pause, overlay,
	# or asynchronous transition may leave a non-unit pitch on any player.
	AudioManager.guard_time_money_music()


func _apply_time_money_music() -> void:
	if not time_money:
		return
	_guard_time_money_music()
	var living := 0
	for enemy in enemies:
		if not bool(enemy.get("dead", false)):
			living += 1
	living += pending_spawns.size() + ambush_queue.size()
	time_money_music_stage = GauntletRules.time_money_music_stage(living)
	if phase != "fight" or paused:
		return
	var music_def: Dictionary = TIME_MONEY_MUSIC.get(time_money_music_stage, TIME_MONEY_MUSIC[1])
	var volume := float(music_def["volume"])
	# A generic Survival track is only a fallback for a missing layer asset.
	# Do not mistake that fallback for an already-active three-part group: an
	# ordinary Survival play() must be replaced when Time Money asks for layers.
	if AudioManager.survival_layer_streams.size() < 3:
		if AudioManager.current_bgm != "survival":
			AudioManager.play_bgm("survival", time_money_music_position)
		if AudioManager.bgm_player != null:
			AudioManager.bgm_player.pitch_scale = 1.0
			AudioManager.bgm_player.volume_db = linear_to_db(volume)
	elif AudioManager.current_bgm != "survival" or not AudioManager.time_money_layers_active:
		AudioManager.play_time_money_bgm(time_money_music_position, volume, time_money_music_stage)
	else:
		# Kill-driven stage changes only switch gains. Never call play() or seek.
		AudioManager.set_time_money_music_stage(time_money_music_stage, volume)
	if bgm_dist != null:
		bgm_dist.drive = 0.0
		bgm_dist.pre_gain = 0.0
		bgm_dist.post_gain = 0.0
	if bgm_lpf != null:
		bgm_lpf.cutoff_hz = 20500.0


func _update_time_money_timer(delta: float, active: bool) -> bool:
	if not time_money:
		return false
	time_money_timer = GauntletRules.time_money_timer_tick(time_money_timer, delta, active)
	return active and time_money_timer <= 0.0


func _start_from_setup() -> void:
	if time_money:
		# Time Money skips the 20-wave story and starts its single round directly.
		_start_fight()
	else:
		phase = "cutscene"
		dlg_idx = 0
		dlg_chars = 0.0
		AudioManager.play_sfx("click", 1.15)
	queue_redraw()


func _restart_time_money() -> void:
	if not time_money:
		return
	run_seed = _make_auto_seed()
	seed_source = "auto"
	_start_fight()


func _end_time_money(won: bool, reason: String = "") -> void:
	if not time_money or phase == "time_money_result":
		return
	time_money_outcome = "clear" if won else (reason if reason != "" else "timeout")
	_finalize_run_record(won)
	phase = "time_money_result"
	projs.clear()
	pending_spawns.clear()
	ambush_queue.clear()
	paused = false
	AudioManager.reset_bgm_fx()
	AudioManager.play_bgm("gg_finale" if won else "gg_bad_ending")
	AudioManager.play_sfx("powerup" if won else "hurt", 1.15 if won else 0.8)
	queue_redraw()


func _finish_glory_kill() -> void:
	if gk_time_money_run:
		gk_time_money_run = false
		_end_time_money(false, "death")
	elif gk_from_menu:
		phase = "gk_menu"
	else:
		_enter_gameover()


func _intermission_mode() -> String:
	var settings = ext_store.get("settings", {})
	if settings is Dictionary and String(settings.get("intermission_mode", "auto")) == "manual":
		return "manual"
	return "auto"


func _toggle_intermission_mode() -> void:
	if not (ext_store.get("settings", {}) is Dictionary):
		ext_store["settings"] = {}
	var settings: Dictionary = ext_store["settings"]
	var next_mode := "auto" if _intermission_mode() == "manual" else "manual"
	settings["intermission_mode"] = next_mode
	settings["auto_continue"] = next_mode == "auto"
	settings["intermission"] = true
	ext_store["settings"] = settings
	_save_ext_store()
	save_notice = "ИНТЕРМИССИЯ: " + ("АВТО" if next_mode == "auto" else "РУЧНО [SPACE]")
	AudioManager.play_sfx("click", 1.1)


func _make_run_config(duration_sec: int = 0) -> Dictionary:
	return {
		"hero_skin": hero_skin,
		"arena_mode": arena_mode,
		"cur_arena": cur_arena,
		"mode": _current_mode(),
		"hard_mode": hard_mode,
		"mods": mods.duplicate(true),
		"seed": run_seed,
		"daily_date": daily_date if daily_challenge else "",
		"duration_sec": duration_sec,
	}


func _resolve_run_seed() -> void:
	if daily_challenge:
		if daily_date == "":
			daily_date = _today_date()
		run_seed = GauntletRules.daily_seed(daily_date)
		seed_source = "daily"
	elif run_seed.strip_edges() == "":
		run_seed = _make_auto_seed()
		seed_source = "auto"
	else:
		run_seed = GauntletRules.normalize_seed(run_seed)


func _begin_seed_edit(mode: String = "seed") -> void:
	seed_edit_mode = mode
	seed_buffer = run_seed if mode == "seed" else ""
	seed_editing = true
	setup_sub = ""
	AudioManager.play_sfx("click", 1.05)
	queue_redraw()


func _commit_seed_edit() -> void:
	if seed_edit_mode == "code":
		var parsed := GauntletRules.parse_share_code(seed_buffer)
		if parsed.is_empty():
			save_notice = "НЕВЕРНЫЙ КОД: формат GG1:дата:герой:арена:hard:моды"
			AudioManager.play_sfx("tick", 0.7)
			return
		hero_skin = String(parsed["hero_skin"])
		arena_mode = String(parsed["arena_mode"])
		cur_arena = String(parsed["cur_arena"])
		hard_mode = bool(parsed["hard_mode"])
		mods = parsed["mods"]
		daily_challenge = true
		daily_date = String(parsed["daily_date"])
		run_seed = String(parsed["seed"])
		seed_source = "share"
		endless_mode = false
		boss_rush = false
		time_money = false
		save_notice = "ЧЕЛЛЕНДЖ ИМПОРТИРОВАН: " + daily_date
	else:
		run_seed = GauntletRules.normalize_seed(seed_buffer)
		daily_challenge = false
		if run_seed == "":
			run_seed = _make_auto_seed()
			seed_source = "auto"
		else:
			seed_source = "custom"
		daily_date = _today_date()
	seed_editing = false
	AudioManager.play_sfx("click", 1.2)
	_popup(Vector2(W * 0.5, 42.0), "СИД: " + run_seed, Color(0.55, 0.94, 1.0))
	queue_redraw()


func _toggle_daily_challenge() -> void:
	daily_challenge = not daily_challenge
	if daily_challenge:
		daily_date = _today_date()
		run_seed = GauntletRules.daily_seed(daily_date)
		seed_source = "daily"
		endless_mode = false
		boss_rush = false
		time_money = false
	else:
		run_seed = _make_auto_seed()
		seed_source = "auto"
		daily_date = _today_date()
	AudioManager.play_sfx("click", 1.2 if daily_challenge else 0.85)
	_popup(Vector2(W * 0.5, 42.0), "ЕЖЕДНЕВНЫЙ ЧЕЛЛЕНДЖ: %s" % ("ВКЛ" if daily_challenge else "ВЫКЛ"), Color(1.0, 0.84, 0.32) if daily_challenge else Color(0.75, 0.82, 0.92))
	queue_redraw()


func _new_auto_seed() -> void:
	daily_challenge = false
	run_seed = _make_auto_seed()
	seed_source = "auto"
	AudioManager.play_sfx("click", 1.1)
	_popup(Vector2(W * 0.5, 42.0), "НОВЫЙ СИД: " + run_seed, Color(0.55, 0.94, 1.0))
	queue_redraw()


func _share_daily_code() -> void:
	if not daily_challenge:
		save_notice = "ВКЛЮЧИТЕ ЕЖЕДНЕВНЫЙ ЧЕЛЛЕНДЖ [D]"
		return
	var code := GauntletRules.share_code(_make_run_config())
	if code == "":
		save_notice = "НЕ ВОЗМОЖНО СОЗДАТЬ КОД"
		return
	DisplayServer.clipboard_set(code)
	save_notice = "КОД СКОПИРОВАН: " + code
	AudioManager.play_sfx("one_up", 1.1)
	queue_redraw()


func _open_history() -> void:
	setup_sub = "history"
	var count: int = ext_store.get("history", []).size()
	history_idx = clampi(history_idx, 0, maxi(0, count - 1))
	history_page = int(history_idx / 6.0)
	AudioManager.play_sfx("click", 1.05)
	queue_redraw()


func _history_time_label(timestamp: int) -> String:
	if timestamp <= 0:
		return "—"
	var d := Time.get_datetime_dict_from_unix_time(timestamp)
	return "%02d-%02d %02d:%02d" % [int(d["day"]), int(d["month"]), int(d["hour"]), int(d["minute"])]


func _new_record_label(flags: Dictionary) -> String:
	var names: Array = []
	for key in ["score", "wave", "combo", "rank", "mode_completion"]:
		if bool(flags.get(key, false)):
			names.append(String(key))
	return ", ".join(names) if not names.is_empty() else "—"


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	set_process(true)
	set_process_input(true)
	rng.randomize()
	_update_view_metrics()
	_init_music_analyzer()
	_load_textures()
	_init_embers()
	var load_info := GunsawRiftExt.load_store_with_status()
	ext_store = load_info["data"]
	if bool(load_info.get("migrated", false)) and String(load_info.get("backup", "")) != "":
		if not _save_ext_store():
			save_notice = "МИГРАЦИЯ: не удалось записать v2; исходник сохранён"
	elif bool(load_info.get("migrated", false)):
		save_notice = "МИГРАЦИЯ: резервная копия не создана; исходник не затёрт"
	elif String(load_info.get("status", "")) == "corrupt":
		save_notice = "ПОВРЕЖДЁННЫЙ СЕЙВ: оригинал сохранён в резервной копии"
	run_seed = _make_auto_seed()
	daily_date = _today_date()
	_init_heartbeat_and_blackout()
	for i in range(44):
		rain_drops.append({"x": rng.randf_range(0.0, ARENA_W), "y": rng.randf_range(0.0, FLOOR_Y), "spd": rng.randf_range(240.0, 390.0), "len": rng.randf_range(7.0, 14.0)})
	AudioManager.play_bgm("gunsaw_boss")


func _init_music_analyzer() -> void:
	spec_bands.resize(16)
	for i in range(16):
		spec_bands[i] = 0.0
	# Attach analyzer BEFORE distortion/lowpass on dedicated BGM bus ONLY (never SFX!)
	var bus_idx := AudioManager.get_bgm_bus_idx()
	var spec_idx := -1
	bgm_dist = null
	bgm_lpf = null
	for i in range(AudioServer.get_bus_effect_count(bus_idx)):
		var e := AudioServer.get_bus_effect(bus_idx, i)
		if e is AudioEffectSpectrumAnalyzer and spec_idx == -1:
			spec_idx = i
		elif e is AudioEffectDistortion and bgm_dist == null:
			bgm_dist = e
		elif e is AudioEffectLowPassFilter and bgm_lpf == null:
			bgm_lpf = e
	if spec_idx == -1:
		var eff := AudioEffectSpectrumAnalyzer.new()
		eff.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_512
		AudioServer.add_bus_effect(bus_idx, eff, 0)
		spec_idx = 0
	if bgm_dist == null:
		bgm_dist = AudioEffectDistortion.new()
		bgm_dist.mode = AudioEffectDistortion.MODE_OVERDRIVE
		bgm_dist.drive = 0.0
		bgm_dist.pre_gain = 0.0
		bgm_dist.post_gain = 0.0
		AudioServer.add_bus_effect(bus_idx, bgm_dist)
	if bgm_lpf == null:
		bgm_lpf = AudioEffectLowPassFilter.new()
		bgm_lpf.cutoff_hz = 20500.0
		bgm_lpf.resonance = 0.5
		AudioServer.add_bus_effect(bus_idx, bgm_lpf)
	var inst := AudioServer.get_bus_effect_instance(bus_idx, spec_idx)
	if inst is AudioEffectSpectrumAnalyzerInstance:
		spec_inst = inst


func _exit_tree() -> void:
	if hb_player != null:
		hb_player.stop()
	AudioManager.reset_bgm_fx()


func _init_heartbeat_and_blackout() -> void:
	hb_player = AudioStreamPlayer.new()
	var hb_path := "res://Assets/Audio/heartbeatloop.mp3"
	if ResourceLoader.exists(hb_path):
		var st := load(hb_path)
		if st is AudioStreamMP3:
			st.loop = true
		hb_player.stream = st
	hb_player.volume_db = -28.0
	add_child(hb_player)
	# Pitch-black radial spotlight mask (128x128 RGBA): clear hero center -> solid black (alpha 1.0) outside!
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for iy in range(sz):
		for ix in range(sz):
			var d := Vector2(float(ix) + 0.5 - half, float(iy) + 0.5 - half).length() / half
			var a := 0.0
			if d >= 0.30:
				var u := clampf((d - 0.30) / 0.66, 0.0, 1.0)
				a = u * u * (3.0 - 2.0 * u)
			img.set_pixel(ix, iy, Color(0.0, 0.0, 0.0, a))
	blackout_tex = ImageTexture.create_from_image(img)


func _load_textures() -> void:
	var h_keys := [
		"idle_0", "idle_1",
		"run_0", "run_1", "run_2", "run_3",
		"jump_0", "fall_0", "crouch",
		"double_jump_0", "double_jump_1", "double_jump_2", "double_jump_3",
		"dropkick_0", "hurt", "ko",
		"victory_0", "victory_1",
		"low_idle_0", "low_idle_1", "low_run_0", "low_run_1", "low_run_2", "low_run_3",
		"low_jump_0", "low_fall_0", "low_crouch",
		"low_double_jump_0", "low_double_jump_1", "low_double_jump_2", "low_double_jump_3",
		"low_dropkick_0", "low_hurt", "low_ko", "low_victory_0", "low_victory_1",
		"ls_idle_0", "ls_idle_1", "ls_run_0", "ls_run_1", "ls_run_2", "ls_run_3",
		"ls_jump_0", "ls_fall_0", "ls_crouch",
		"ls_double_jump_0", "ls_double_jump_1", "ls_double_jump_2", "ls_double_jump_3",
		"ls_dropkick_0", "ls_hurt", "ls_ko", "ls_victory_0", "ls_victory_1",
		"ls_aura_0", "ls_aura_1",
		"ls_low_idle_0", "ls_low_idle_1", "ls_low_run_0", "ls_low_run_1", "ls_low_run_2", "ls_low_run_3",
		"ls_low_jump_0", "ls_low_fall_0", "ls_low_crouch",
		"ls_low_double_jump_0", "ls_low_double_jump_1", "ls_low_double_jump_2", "ls_low_double_jump_3",
		"ls_low_dropkick_0", "ls_low_hurt", "ls_low_ko", "ls_low_victory_0", "ls_low_victory_1",
		"block", "block_hit", "block_hit_0", "block_hit_1", "block_hit_2",
		"block_walk_0", "block_walk_1", "block_walk_2", "block_walk_3", "hurt_0", "hurt_1",
		"low_block", "low_block_hit", "low_block_hit_0", "low_block_hit_1", "low_block_hit_2",
		"low_block_walk_0", "low_block_walk_1", "low_block_walk_2", "low_block_walk_3", "low_hurt_0", "low_hurt_1",
		"ls_block", "ls_block_hit", "ls_block_hit_0", "ls_block_hit_1", "ls_block_hit_2",
		"ls_block_walk_0", "ls_block_walk_1", "ls_block_walk_2", "ls_block_walk_3", "ls_hurt_0", "ls_hurt_1",
		"ls_low_block", "ls_low_block_hit", "ls_low_block_hit_0", "ls_low_block_hit_1", "ls_low_block_hit_2",
		"ls_low_block_walk_0", "ls_low_block_walk_1", "ls_low_block_walk_2", "ls_low_block_walk_3", "ls_low_hurt_0", "ls_low_hurt_1",
		"kick_charge_walk_0", "kick_charge_walk_1", "kick_charge_walk_2", "kick_charge_walk_3", "kick_charge_air_0", "kick_charge_air_1",
		"low_kick_charge_walk_0", "low_kick_charge_walk_1", "low_kick_charge_walk_2", "low_kick_charge_walk_3", "low_kick_charge_air_0", "low_kick_charge_air_1",
		"ls_kick_charge_walk_0", "ls_kick_charge_walk_1", "ls_kick_charge_walk_2", "ls_kick_charge_walk_3", "ls_kick_charge_air_0", "ls_kick_charge_air_1",
		"ls_low_kick_charge_walk_0", "ls_low_kick_charge_walk_1", "ls_low_kick_charge_walk_2", "ls_low_kick_charge_walk_3", "ls_low_kick_charge_air_0", "ls_low_kick_charge_air_1",
		"idle_2", "idle_3", "parry_0", "parry_1",
		"low_idle_2", "low_idle_3", "low_parry_0", "low_parry_1",
		"ls_idle_2", "ls_idle_3", "ls_parry_0", "ls_parry_1",
		"ls_low_idle_2", "ls_low_idle_3", "ls_low_parry_0", "ls_low_parry_1",
	]
	for hk in h_keys:
		var gg_path: String = "res://Assets/Sprites/gg_hero_%s.png" % hk
		var fb_path: String = "res://Assets/Sprites/hero_%s.png" % hk
		if ResourceLoader.exists(gg_path):
			hero_tex[hk] = load(gg_path)
		elif ResourceLoader.exists(fb_path):
			hero_tex[hk] = load(fb_path)
		var cw_path: String = "res://Assets/Sprites/gg_crow_%s.png" % hk
		if ResourceLoader.exists(cw_path):
			crow_tex[hk] = load(cw_path)
		var cwl_path: String = "res://Assets/Sprites/gg_crow_l_%s.png" % hk
		if ResourceLoader.exists(cwl_path):
			crow_l_tex[hk] = load(cwl_path)
		var nt_path: String = "res://Assets/Sprites/gg_nut_%s.png" % hk
		if ResourceLoader.exists(nt_path):
			nut_tex[hk] = load(nt_path)
	for n_extra in ["ram_0", "ram_1", "ram_2", "ram_3", "slash_0", "slash_1", "low_ram_0", "low_ram_1", "low_ram_2", "low_ram_3", "low_slash_0", "low_slash_1"]:
		var nep: String = "res://Assets/Sprites/gg_nut_%s.png" % n_extra
		if ResourceLoader.exists(nep):
			nut_tex[n_extra] = load(nep)
	if ResourceLoader.exists("res://Assets/Sprites/gg_nut_gift.png"):
		nut_gift_tex = load("res://Assets/Sprites/gg_nut_gift.png")
	for oxk in ["idle_0", "idle_1", "idle_2", "idle_3", "run_0", "run_1", "run_2", "run_3", "jump_0", "fall_0", "double_jump_0", "double_jump_1", "double_jump_2", "double_jump_3", "crouch", "hurt", "hurt_0", "hurt_1", "slash_0", "slash_1", "throw_0", "throw_1", "eye_0", "eye_1", "summon_0", "summon_1", "ko", "victory_0", "victory_1"]:
		var oxp: String = "res://Assets/Sprites/gg_1x_%s.png" % oxk
		if ResourceLoader.exists(oxp):
			one_x_tex[oxk] = load(oxp)
	for oxf in ["idle_0", "idle_1", "hurt", "low_0", "low_1", "eye", "summon", "ko"]:
		var oxfp: String = "res://Assets/Sprites/gg_1x_face_%s.png" % oxf
		if ResourceLoader.exists(oxfp):
			one_x_face_tex[oxf] = load(oxfp)
	for oxwp in ["res://Assets/Sprites/gg_1x_wave_0.png", "res://Assets/Sprites/gg_1x_wave_1.png"]:
		if ResourceLoader.exists(oxwp):
			one_x_wave_tex.append(load(oxwp))
	for oxmp in ["res://Assets/Sprites/gg_1x_minion_0.png", "res://Assets/Sprites/gg_1x_minion_1.png"]:
		if ResourceLoader.exists(oxmp):
			one_x_minion_tex.append(load(oxmp))
	if ResourceLoader.exists("res://Assets/Sprites/gg_1x_sword.png"):
		one_x_sword_tex = load("res://Assets/Sprites/gg_1x_sword.png")
	for ctp in ["res://Assets/Sprites/gg_cockatiel_0.png", "res://Assets/Sprites/gg_cockatiel_1.png"]:
		if ResourceLoader.exists(ctp):
			cockatiel_tex.append(load(ctp))

	for sid in GunsawData.ORDER:
		var d := {}
		for st in GunsawData.STATES:
			var sp_path: String = GunsawData.get_state_sprite_path(sid, st)
			if ResourceLoader.exists(sp_path):
				d[st] = load(sp_path)
		for pst in ["idle_1", "idle_2", "idle_3", "move_1", "move_2", "move_3", "jump_0", "jump_1", "hurt_0", "hurt_1", "panic_0", "panic_1", "panic_idle_0", "panic_idle_1", "panic_idle_2", "panic_idle_3", "panic_move_0", "panic_move_1", "panic_move_2", "panic_move_3"]:
			var pp: String = "res://Assets/Sprites/gunsaw_%s_%s.png" % [sid, pst]
			if ResourceLoader.exists(pp):
				d[pst] = load(pp)
		gs_tex[sid] = d
		var gkp: String = "res://Assets/Sprites/gk_scene_%s.png" % sid
		if ResourceLoader.exists(gkp):
			gk_scene_tex[sid] = load(gkp)

	var env_keys := [
		"gg_bg_far", "gg_bg_mid", "gg_bg_near",
		"gg_tile_floor", "gg_tile_floor_top", "gg_tile_plat", "gg_tile_plat_top", "gg_tile_rail",
		"gg_xmas_bg_far", "gg_xmas_bg_mid", "gg_xmas_floor", "gg_xmas_plat", "gg_xmas_tree", "gg_xmas_pillar",
		"gg_exe_bg_far", "gg_exe_bg_mid", "gg_exe_floor", "gg_exe_plat", "gg_exe_flower_head", "gg_exe_flower_closed",
		"gg_br_wall", "gg_br_ceiling", "gg_br_ceiling_off", "gg_br_floor", "gg_br_plat", "gg_br_door",
	]
	for ek in env_keys:
		var ep: String = "res://Assets/Sprites/%s.png" % ek
		if ResourceLoader.exists(ep):
			env_tex[ek] = load(ep)
	for gk in ["brain", "heart", "kidney", "lungs", "liver", "spleen", "intestine", "stomach", "rib", "skull_chip", "gore", "bone"]:
		var gp: String = "res://Assets/Sprites/gg_gib_%s.png" % gk
		if ResourceLoader.exists(gp):
			gib_tex[gk] = load(gp)
	if ResourceLoader.exists("res://Assets/Sprites/giant_orange.png"):
		orange_tex = load("res://Assets/Sprites/giant_orange.png")
	for zk in ["zeike_idle_0", "zeike_idle_1", "zeike_hold", "zeike_drop"]:
		var zp: String = "res://Assets/Sprites/%s.png" % zk
		if ResourceLoader.exists(zp):
			zeike_tex[zk] = load(zp)
	for pk in ["bullet", "shadow", "heavy", "frost", "web", "acid", "parry"]:
		for pf in range(2):
			var pkey: String = "%s_%d" % [pk, pf]
			var pp_res: String = "res://Assets/Sprites/gg_proj_%s.png" % pkey
			if ResourceLoader.exists(pp_res):
				proj_tex[pkey] = load(pp_res)
	# 16-bit Sega barrel sprites & 4-frame explosion animations (fire, ice, shock, toxic)!
	for bk in GunsawRiftExt.BARREL_TYPES:
		for bd in range(2):
			var bkey: String = "%s_%d" % [bk, bd]
			var bp_res: String = "res://Assets/Sprites/gg_barrel_%s.png" % bkey
			if ResourceLoader.exists(bp_res):
				barrel_tex[bkey] = load(bp_res)
		for bf in range(4):
			var bfkey: String = "boom_%s_%d" % [bk, bf]
			var bfp_res: String = "res://Assets/Sprites/gg_barrel_%s.png" % bfkey
			if ResourceLoader.exists(bfp_res):
				barrel_tex[bfkey] = load(bfp_res)
	var face_keys := [
		"idle_0", "idle_1", "hurt", "block", "parry", "kick", "heal",
		"low_0", "low_1", "low_hurt", "low_block", "low_parry", "low_kick", "low_heal",
		"ls_0", "ls_1", "ls_hurt", "ls_block", "ls_parry", "ls_kick", "ls_heal",
		"ls_low", "ls_low_hurt", "ls_low_block", "ls_low_parry", "ls_low_kick",
		"ko",
	]
	for fk in face_keys:
		var fp: String = "res://Assets/Sprites/gg_face_%s.png" % fk
		if ResourceLoader.exists(fp):
			face_tex[fk] = load(fp)
		var cfp: String = "res://Assets/Sprites/gg_crow_face_%s.png" % fk
		if ResourceLoader.exists(cfp):
			crow_face_tex[fk] = load(cfp)
		var nfp: String = "res://Assets/Sprites/gg_nut_face_%s.png" % fk
		if ResourceLoader.exists(nfp):
			nut_face_tex[fk] = load(nfp)
	if ResourceLoader.exists("res://Assets/Sprites/hanging_lamp.png"):
		lamp_tex = load("res://Assets/Sprites/hanging_lamp.png")
	for wk in ["idle_0", "idle_1", "ketchup_0", "ketchup_1", "ketchup_2", "bottle", "rain_0", "rain_1", "void_0", "void_1", "hype_0", "hype_1", "cross_0", "cross_1", "flower_0", "flower_1", "facepalm_0", "facepalm_1", "laugh_0", "laugh_1"]:
		var wp: String = "res://Assets/Sprites/gg_watcher_%s.png" % wk
		if ResourceLoader.exists(wp):
			watcher_tex[wk] = load(wp)
	nut_slash_fx_tex.clear()
	for sfp in [
		"res://Assets/Sprites/gg_nut_slash_fx_0.png",
		"res://Assets/Sprites/gg_nut_slash_fx_1.png",
		"res://Assets/Sprites/gg_nut_slash_fx_2.png",
		"res://Assets/Sprites/gg_nut_slash_fx_3.png",
	]:
		if ResourceLoader.exists(sfp):
			nut_slash_fx_tex.append(load(sfp))


func _init_embers() -> void:
	embers.clear()
	for i in range(68):
		embers.append({
			"x": rng.randf_range(0.0, ARENA_W),
			"y": rng.randf_range(0.0, FLOOR_Y),
			"vy": rng.randf_range(-28.0, -9.0),
			"vx": rng.randf_range(-10.0, 10.0),
			"s": rng.randf_range(1.0, 2.5),
			"col": Color(1.0, rng.randf_range(0.28, 0.72), rng.randf_range(0.45, 0.85), rng.randf_range(0.35, 0.85)),
		})
	snow_flakes.clear()
	for i in range(72):
		snow_flakes.append({
			"x": rng.randf_range(0.0, ARENA_W),
			"y": rng.randf_range(-10.0, FLOOR_Y),
			"vy": rng.randf_range(22.0, 56.0),
			"vx": rng.randf_range(-16.0, 16.0),
			"s": rng.randf_range(1.4, 3.0),
			"ph": rng.randf_range(0.0, TAU),
		})
	exe_flowers.clear()
	var fx_list := [52.0, 128.0, 212.0, 294.0, 378.0, 480.0, 582.0, 668.0, 756.0, 842.0, 912.0]
	for i in range(fx_list.size()):
		exe_flowers.append({
			"x": float(fx_list[i]),
			"h": rng.randf_range(54.0, 104.0) if i % 2 == 0 else rng.randf_range(34.0, 62.0),
			"r": rng.randf_range(9.5, 13.5) if i % 2 == 0 else rng.randf_range(7.0, 10.0),
			"ph": rng.randf_range(0.0, TAU),
			"blink_cd": rng.randf_range(2.2, 6.5),
			"blink_t": 0.0,
		})


func _pick_arena() -> String:
	if arena_mode == "random":
		var choices := ["rift", "xmas", "exe", "backrooms", "sfoth"]
		var arena_rng := GauntletRules.rng_for(run_seed if run_seed != "" else "setup", "arena")
		return String(choices[arena_rng.index(choices.size())])
	return arena_mode


func _cycle_arena() -> void:
	var idx := ARENA_MODES.find(arena_mode)
	arena_mode = ARENA_MODES[(idx + 1) % ARENA_MODES.size()]
	# Random is resolved from the run seed when the fight starts, not by the
	# shared cosmetic RNG while the player is browsing the setup menu.
	cur_arena = "rift" if arena_mode == "random" else arena_mode
	backrooms_dip_t = 0.0
	backrooms_dim = 0.0
	AudioManager.play_sfx("click", 1.15)
	_popup(Vector2(cam_x, 42.0), "АРЕНА: %s" % ARENA_LABELS.get(arena_mode, "РАЗЛОМ"), Color(1.0, 0.88, 0.45))
	queue_redraw()


func _spawn_particles(pos: Vector2, count: int, col: Color, spd_min: float = 40.0, spd_max: float = 160.0, grav: float = 340.0, life_max: float = 0.52, sz: float = 2.4) -> void:
	if particles.size() > 260:
		return
	for i in range(count):
		var ang := rng.randf() * TAU
		var spd := rng.randf_range(spd_min, spd_max)
		particles.append({
			"x": pos.x,
			"y": pos.y,
			"vx": cos(ang) * spd,
			"vy": sin(ang) * spd - 24.0,
			"g": grav,
			"life": rng.randf_range(0.18, life_max),
			"max": life_max,
			"s": rng.randf_range(1.2, sz),
			"col": col,
		})


func _spawn_ring(pos: Vector2, col: Color, max_r: float = 46.0, spd: float = 220.0, lw: float = 3.0) -> void:
	rings.append({"x": pos.x, "y": pos.y, "r": 4.0, "max": max_r, "spd": spd, "lw": lw, "col": col})


func _spawn_muzzle(pos: Vector2, col: Color, rad: float = 14.0) -> void:
	flashes.append({"x": pos.x, "y": pos.y, "r": rad, "life": 0.11, "max": 0.11, "col": col})


func _spawn_afterimage(tint: Color) -> void:
	var tc: Color = _cur_fx()["trail"] if String(ext_store.get("fx_skin", "default")) != "default" else tint
	afterimages.append({
		"x": px,
		"y": py,
		"key": _hero_anim_key(),
		"flip": facing < 0.0,
		"life": 0.22,
		"max": 0.22,
		"col": Color(tc.r, tc.g, tc.b, tint.a),
	})


func _spawn_rift_bolt() -> void:
	var x0 := rng.randf_range(60.0, ARENA_W - 60.0)
	var pts: PackedVector2Array = PackedVector2Array()
	var cx := x0
	var cy := 0.0
	pts.append(Vector2(cx, cy))
	for i in range(7):
		cy += rng.randf_range(26.0, 44.0)
		cx += rng.randf_range(-28.0, 28.0)
		pts.append(Vector2(cx, minf(cy, FLOOR_Y)))
	var cols := [Color(1.0, 0.28, 0.65), Color(0.55, 0.85, 1.0), Color(1.0, 0.72, 0.25)]
	bolts.append({"pts": pts, "life": 0.18, "max": 0.18, "col": cols[rng.randi() % cols.size()]})


func _crow_unlocked() -> bool:
	return (GameManager.secret_exe_defeated and GameManager.exe_hardmode_defeated) or GameManager.return_to_dev


func _active_htex() -> Dictionary:
	if hero_skin == "1x" and not one_x_tex.is_empty():
		return one_x_tex
	if hero_skin == "nut" and not nut_tex.is_empty():
		return nut_tex
	return crow_tex if hero_skin == "crow" and not crow_tex.is_empty() else hero_tex


func _active_ftex() -> Dictionary:
	if hero_skin == "1x" and not one_x_face_tex.is_empty():
		return one_x_face_tex
	if hero_skin == "nut" and not nut_face_tex.is_empty():
		return nut_face_tex
	return crow_face_tex if hero_skin == "crow" and not crow_face_tex.is_empty() else face_tex


func _active_dlg() -> Array:
	if hero_skin == "1x":
		return DIALOGUE_1X
	if hero_skin == "nut":
		return DIALOGUE_NUT
	return DIALOGUE_CROW if hero_skin == "crow" else DIALOGUE


func _active_win_dlg() -> Array:
	if hero_skin == "1x":
		return WIN_DIALOGUE_1X
	if hero_skin == "nut":
		return WIN_DIALOGUE_NUT
	return WIN_DIALOGUE_CROW if hero_skin == "crow" else WIN_DIALOGUE


func _max_hp() -> int:
	if phase == "fight" and bool(mods.get("one_shot", false)):
		return 1
	if hero_skin == "1x":
		return 22
	return 30 if hero_skin == "nut" else MAX_HP


func _max_jumps() -> int:
	if hero_skin == "nut":
		return 1
	return 3 if hero_skin == "crow" else 2


func _draw_hero_spr(k: String, pos: Vector2, flip_h: bool, sc: float, mod: Color) -> void:
	if hero_skin == "crow" and flip_h and crow_l_tex.has(k):
		_draw_spr(crow_l_tex[k], pos, false, sc, mod)
	else:
		var d: Dictionary = _active_htex()
		var base_k: String = k.trim_prefix("ls_low_").trim_prefix("low_").trim_prefix("ls_") if hero_skin == "1x" else k
		var tk: String = k if d.has(k) else (base_k if d.has(base_k) else ("idle_0" if d.has("idle_0") else ""))
		if tk != "":
			_draw_spr(d[tk], pos, flip_h, sc, mod)


func _draw_hero_spr_rot(k: String, pos: Vector2, flip_h: bool, sc: float, rot: float, mod: Color) -> void:
	if hero_skin == "crow" and flip_h and crow_l_tex.has(k):
		_draw_spr_rot(crow_l_tex[k], pos, false, sc, rot, mod)
	else:
		var d: Dictionary = _active_htex()
		var base_k: String = k.trim_prefix("ls_low_").trim_prefix("low_").trim_prefix("ls_") if hero_skin == "1x" else k
		var tk: String = k if d.has(k) else (base_k if d.has(base_k) else ("idle_0" if d.has("idle_0") else ""))
		if tk != "":
			_draw_spr_rot(d[tk], pos, flip_h, sc, rot, mod)


func _start_cutscene_from_setup() -> void:
	_start_from_setup()


func _toggle_hero_skin() -> void:
	var order: Array = ["rift", "crow", "nut", "1x"] if _crow_unlocked() else ["rift", "nut", "1x"]
	var idx := order.find(hero_skin)
	hero_skin = order[(idx + 1) % order.size()]
	if phase == "cutscene":
		dlg_idx = 0
		dlg_chars = 0.0
	elif phase == "win_cutscene":
		win_dlg_idx = 0
		win_dlg_chars = 0.0
	hp = _max_hp()
	hp_disp = float(hp)
	jumps_left = _max_jumps()
	var col := Color(0.24, 1.0, 0.38) if hero_skin == "1x" else (Color(1.0, 0.20, 0.30) if hero_skin in ["crow", "nut"] else Color(0.45, 0.96, 1.0))
	AudioManager.play_sfx("sfx_1x_eye" if hero_skin == "1x" else ("powerup" if hero_skin != "rift" else "click"), 1.0 if hero_skin == "1x" else (0.85 if hero_skin == "nut" else (0.95 if hero_skin == "crow" else 1.05)))
	_spawn_ring(Vector2(px, py), col, 48.0, 260.0, 3.0)
	_spawn_particles(Vector2(px, py), 16, col, 40.0, 150.0, 90.0, 0.36, 2.2)
	var label := "ГЕРОЙ: 1x1x1x1 (22 HP • ГЛИТЧ • ЗОМБИ)" if hero_skin == "1x" else ("ГЕРОЙ: ЩЕЛКУНЧИК (30 HP • ТАРАН)" if hero_skin == "nut" else ("ГЕРОЙ: ВОРОН (3 прыжка • Стая.EXE)" if hero_skin == "crow" else "ГЕРОЙ: РИФТ (классика)"))
	_popup(Vector2(W * 0.5, 42.0), label, col)
	queue_redraw()


func _toggle_endless() -> void:
	endless_mode = not endless_mode
	if endless_mode:
		time_money = false
	AudioManager.play_sfx("click", 1.25 if endless_mode else 0.85)
	_popup(Vector2(W * 0.5, 42.0), "БЕСКОНЕЧНЫЙ РЕЖИМ: %s" % ("ВКЛ" if endless_mode else "ВЫКЛ"), Color(0.45, 0.96, 1.0) if endless_mode else Color(1.0, 0.72, 0.42))
	queue_redraw()


func _toggle_hard_mode() -> void:
	hard_mode = not hard_mode
	AudioManager.play_sfx("powerup" if hard_mode else "click", 0.78 if hard_mode else 0.92)
	_popup(Vector2(W * 0.5, 42.0), "ХАРДМОД: ВКЛ (2× HP + АТАКИ)" if hard_mode else "ХАРДМОД: ВЫКЛ", Color(1.0, 0.24, 0.34) if hard_mode else Color(0.75, 0.82, 0.92))
	queue_redraw()


func _toggle_mod(key: String) -> void:
	mods[key] = not bool(mods.get(key, false))
	AudioManager.play_sfx("click", 1.15 if bool(mods[key]) else 0.86)
	queue_redraw()


func _add_style(act: String, base_pts: float) -> void:
	if phase != "fight":
		return
	var mult: float = 0.45 if act == last_style_act else 1.0
	last_style_act = act
	style_pts = minf(145.0, style_pts + base_pts * mult)
	style_flash = 0.35
	var ri: int = GunsawRiftExt.style_rank_idx(style_pts)
	if ri > int(run_stats["max_rank"]):
		run_stats["max_rank"] = ri


func _record_bestiary(sid: String, field: String) -> void:
	if phase == "sandbox":
		return
	var bm: Dictionary = ext_store.get("bestiary", {})
	if not bm.has(sid):
		bm[sid] = {"kills": 0, "deaths": 0}
	bm[sid][field] = int(bm[sid].get(field, 0)) + 1
	ext_store["bestiary"] = bm
	_save_ext_store()


func _finalize_run_record(won: bool) -> void:
	if phase == "sandbox" or run_finalized:
		return
	run_finalized = true
	_resolve_run_seed()
	if active_run_config.is_empty():
		active_run_config = _make_run_config()
	var config: Dictionary = active_run_config.duplicate(true)
	config["duration_sec"] = int(run_elapsed)
	var result := GauntletRules.apply_run(ext_store, config, run_stats, score, wave_num, won, int(Time.get_unix_time_from_system()))
	ext_store = result["store"]
	last_rec_key = String(result["key"])
	last_rec_prev = result["previous"] if bool(result.get("had_previous", false)) else {}
	last_rec_snap = result["record"]
	last_rec_flags = result["flags"]
	last_run_entry = result["entry"]
	last_rec_is_new = false
	for flag in last_rec_flags.values():
		if bool(flag):
			last_rec_is_new = true
			break
	_save_ext_store()


func _cur_fx() -> Dictionary:
	return GunsawRiftExt.fx_skin_def(String(ext_store.get("fx_skin", "default")))


func _ach_count() -> int:
	var a: Dictionary = ext_store.get("achs", {})
	var c := 0
	for k in a.keys():
		if bool(a[k]):
			c += 1
	return c


func _unlock_ach(aid: String) -> void:
	if phase == "sandbox":
		return
	var a: Dictionary = ext_store.get("achs", {})
	if bool(a.get(aid, false)):
		return
	a[aid] = true
	ext_store["achs"] = a
	_save_ext_store()
	for df in GunsawRiftExt.ACHIEVEMENTS:
		if String(df["id"]) == aid:
			ach_toasts.append({"title": String(df["title"]), "col": df["col"], "life": 3.4})
			AudioManager.play_sfx("one_up", 1.25)
			break


func _cycle_fx_skin() -> void:
	var cnt := _ach_count()
	var avail: Array = []
	for s in GunsawRiftExt.FX_SKINS:
		if cnt >= int(s["req"]):
			avail.append(String(s["id"]))
	if avail.is_empty():
		avail.append("default")
	var cur := String(ext_store.get("fx_skin", "default"))
	var idx := avail.find(cur)
	ext_store["fx_skin"] = String(avail[(idx + 1) % avail.size()])
	_save_ext_store()
	AudioManager.play_sfx("click", 1.15)


func _toggle_boss_rush() -> void:
	boss_rush = not boss_rush
	if boss_rush:
		endless_mode = false
		time_money = false
	AudioManager.play_sfx("click", 1.2 if boss_rush else 0.85)
	_popup(Vector2(W * 0.5, 42), "БОСС-РАШ (15 ЭЛИТ): ВКЛ" if boss_rush else "БОСС-РАШ: ВЫКЛ", Color(1.0, 0.82, 0.28) if boss_rush else Color(0.8, 0.8, 0.9))


func _spawn_barrel_at(bx: float, by: float, bkind: String = "") -> void:
	var k := bkind
	if k == "":
		k = String(GunsawRiftExt.BARREL_TYPES[rng.randi() % GunsawRiftExt.BARREL_TYPES.size()])
	barrels.append({"x": bx, "y": by, "hp": 2, "fuse": 0.0, "flash": 0.0, "dead": false, "kind": k})


func _spawn_barrels(count: int) -> void:
	barrels.clear()
	var spots := [150.0, 320.0, 480.0, 640.0, 810.0]
	if phase == "fight" and not wave_barrel_plan.is_empty():
		for i in range(mini(count, wave_barrel_plan.size())):
			var plan_entry: Dictionary = wave_barrel_plan[i]
			var spot_index: int = int(plan_entry["spot"]) % spots.size()
			var bx: float = float(spots[spot_index]) + float(plan_entry["offset"])
			if absf(bx - px) < 70.0:
				bx = clampf(bx + (140.0 if bx >= px else -140.0), 60.0, ARENA_W - 60.0)
			_spawn_barrel_at(bx, FLOOR_Y - 12.0, String(plan_entry["kind"]))
		wave_barrel_plan.clear()
		return
	# Sandbox and explicit sandbox spawns keep their free-form random behavior.
	spots.shuffle()
	var types := GunsawRiftExt.BARREL_TYPES.duplicate()
	types.shuffle()
	for i in range(mini(count, spots.size())):
		var bx: float = float(spots[i]) + rng.randf_range(-26.0, 26.0)
		if absf(bx - px) < 70.0:
			bx = clampf(bx + 140.0, 60.0, ARENA_W - 60.0)
		_spawn_barrel_at(bx, FLOOR_Y - 12.0, String(types[i % types.size()]))


func _damage_barrel(b: Dictionary, dmg: int) -> void:
	if bool(b["dead"]):
		return
	b["hp"] = int(b["hp"]) - dmg
	b["flash"] = 0.16
	if int(b["hp"]) <= 0:
		_explode_barrel(b)


func _trigger_watcher(mode: String, dur: float = 2.6) -> void:
	if watcher_ketchup_t > 0.2 and mode != "ketchup":
		return
	watcher_react_mode = mode
	watcher_react_t = maxf(watcher_react_t, dur)
	if mode == "rain":
		_unlock_ach("watcher_rain")
	elif mode == "void":
		_unlock_ach("watcher_void")
	elif mode == "hype":
		_unlock_ach("watcher_hype")
	elif mode == "flower":
		_unlock_ach("watcher_flower")
	elif mode == "cross":
		_unlock_ach("watcher_cross")
	elif mode == "facepalm":
		_unlock_ach("watcher_palm")
	elif mode == "laugh":
		_unlock_ach("watcher_laugh")


func _explode_barrel(b: Dictionary) -> void:
	if bool(b["dead"]):
		return
	b["dead"] = true
	var bp := Vector2(float(b["x"]), float(b["y"]))
	var bkind := String(b.get("kind", "fire"))
	var was_chain := float(b.get("fuse", 0.0)) > 0.0
	shake = maxf(shake, 11.0)
	cam_zoom_kick = maxf(cam_zoom_kick, 0.052)
	barrel_anims.append({"x": bp.x, "y": bp.y - 4.0, "kind": bkind, "t": 0.0, "dur": 0.42})
	if was_chain:
		_unlock_ach("chain_boom")
	_trigger_watcher("laugh", 2.2)
	if bkind == "ice":
		flash_a = maxf(flash_a, 0.24)
		flash_col = Color(0.55, 0.94, 1.0)
		_spawn_ring(bp, Color(0.52, 0.94, 1.0), 94.0, 340.0, 4.5)
		_spawn_particles(bp, 22, Color(0.75, 0.98, 1.0), 60.0, 240.0, 140.0, 0.58, 2.8)
		ice_patches.append({"x": clampf(bp.x, 36.0, ARENA_W - 36.0), "w": 110.0, "life": 6.5})
		if ice_patches.size() > 7:
			ice_patches.pop_front()
		AudioManager.play_sfx("shockwave", 1.25)
		var frozen_cnt := 0
		for e in enemies:
			if not e["dead"] and Vector2(float(e["x"]) - bp.x, float(e["y"]) - bp.y).length() <= 96.0:
				var esid := String(e["id"])
				if esid == "baron":
					_unlock_ach("freeze_baron")
				e["freeze_t"] = 3.2
				e["vx"] = 0.0
				var was_a_i := not bool(e["dead"])
				_hurt_enemy(e, 2, true)
				if was_a_i and bool(e["dead"]):
					if esid == "roza":
						_unlock_ach("ice_roza")
					if esid == "dune":
						_unlock_ach("ice_dune")
					if bool(e.get("elite", false)):
						_unlock_ach("elite_boom")
					run_stats["barrel_kills"] = int(run_stats["barrel_kills"]) + 1
					if int(run_stats["barrel_kills"]) >= 5:
						_unlock_ach("barrel_king")
					if int(run_stats["barrel_kills"]) >= 10:
						_unlock_ach("barrel_10")
				frozen_cnt += 1
		if frozen_cnt >= 3:
			_unlock_ach("ice_breaker")
	elif bkind == "shock":
		flash_a = maxf(flash_a, 0.28)
		flash_col = Color(0.85, 0.98, 1.0)
		_spawn_ring(bp, Color(1.0, 0.94, 0.34), 90.0, 380.0, 4.2)
		_spawn_particles(bp, 20, Color(0.52, 0.96, 1.0), 75.0, 280.0, 90.0, 0.44, 2.4)
		AudioManager.play_sfx("lightning", 1.28)
		var cands: Array = []
		for e in enemies:
			if not e["dead"]:
				var d := Vector2(float(e["x"]) - bp.x, float(e["y"]) - bp.y).length()
				if d <= 190.0:
					cands.append([d, e])
		cands.sort_custom(func(a, c): return float(a[0]) < float(c[0]))
		var prev_p := bp
		var chain_cnt := 0
		for ci in range(mini(4, cands.size())):
			var ce: Dictionary = cands[ci][1]
			var csid := String(ce["id"])
			if csid == "baron":
				_unlock_ach("shock_baron")
			var cp := Vector2(float(ce["x"]), float(ce["y"]))
			shock_arcs.append({"a": prev_p, "b": cp, "life": 0.36})
			prev_p = cp
			ce["hurt_t"] = maxf(float(ce.get("hurt_t", 0.0)), 0.58)
			ce["shield_t"] = 0.0
			var was_a := not bool(ce["dead"])
			_hurt_enemy(ce, 4, true)
			if was_a and bool(ce["dead"]):
				if csid == "orange":
					_unlock_ach("shock_orange")
				if bool(ce.get("elite", false)):
					_unlock_ach("elite_boom")
				run_stats["barrel_kills"] = int(run_stats["barrel_kills"]) + 1
				if int(run_stats["barrel_kills"]) >= 5:
					_unlock_ach("barrel_king")
				if int(run_stats["barrel_kills"]) >= 10:
					_unlock_ach("barrel_10")
			chain_cnt += 1
		if chain_cnt >= 3:
			_unlock_ach("shock_chain")
	elif bkind == "toxic":
		flash_a = maxf(flash_a, 0.20)
		flash_col = Color(0.56, 1.0, 0.28)
		_spawn_ring(bp, Color(0.58, 1.0, 0.26), 78.0, 260.0, 4.0)
		_spawn_particles(bp, 22, Color(0.68, 1.0, 0.32), 45.0, 175.0, -40.0, 0.65, 2.8)
		toxic_clouds.append({"x": bp.x, "y": bp.y - 4.0, "r": 68.0, "life": 5.5, "tick": 0.15})
		AudioManager.play_sfx("shockwave", 0.72)
		for e in enemies:
			if not e["dead"] and Vector2(float(e["x"]) - bp.x, float(e["y"]) - bp.y).length() <= 68.0:
				var tsid := String(e["id"])
				if tsid == "baron":
					_unlock_ach("toxic_baron")
				var was_a := not bool(e["dead"])
				_hurt_enemy(e, 2, true)
				if was_a and bool(e["dead"]):
					_unlock_ach("toxic_melt")
					if tsid == "shelly":
						_unlock_ach("toxic_shelly")
					if bool(e.get("elite", false)):
						_unlock_ach("elite_boom")
					run_stats["barrel_kills"] = int(run_stats["barrel_kills"]) + 1
					if int(run_stats["barrel_kills"]) >= 5:
						_unlock_ach("barrel_king")
					if int(run_stats["barrel_kills"]) >= 10:
						_unlock_ach("barrel_10")
	else:
		# Classic Fire barrel explosion!
		flash_a = maxf(flash_a, 0.30)
		flash_col = Color(1.0, 0.56, 0.16)
		_spawn_ring(bp, Color(1.0, 0.45, 0.12), 86.0, 360.0, 5.5)
		_spawn_ring(bp, Color(1.0, 0.92, 0.38), 54.0, 280.0, 3.0)
		_spawn_particles(bp, 28, Color(1.0, 0.54, 0.14), 70.0, 270.0, 260.0, 0.62, 3.2)
		_spawn_particles(bp, 14, Color(1.0, 0.94, 0.46), 40.0, 200.0, 120.0, 0.42, 2.4)
		AudioManager.play_sfx("shockwave", 0.88)
		var killed_any := false
		for e in enemies:
			if e["dead"]:
				continue
			if Vector2(float(e["x"]) - bp.x, float(e["y"]) - bp.y).length() <= 84.0:
				var fsid := String(e["id"])
				var was_alive := not bool(e["dead"])
				if bool(e.get("elite", false)):
					e["shield_t"] = 0.0
				_hurt_enemy(e, 6, true)
				if was_alive and bool(e["dead"]):
					killed_any = true
					if fsid == "milky":
						_unlock_ach("fire_milky")
					if bool(e.get("elite", false)):
						_unlock_ach("elite_boom")
					run_stats["barrel_kills"] = int(run_stats["barrel_kills"]) + 1
					if int(run_stats["barrel_kills"]) >= 5:
						_unlock_ach("barrel_king")
					if int(run_stats["barrel_kills"]) >= 10:
						_unlock_ach("barrel_10")
		if killed_any:
			_add_style("barrel_kill", 22.0)
	for ob in barrels:
		if ob != b and not bool(ob["dead"]) and Vector2(float(ob["x"]) - bp.x, float(ob["y"]) - bp.y).length() <= 92.0:
			ob["fuse"] = maxf(float(ob["fuse"]), 0.01)
	if bkind == "fire" and phase == "fight" and Vector2(px - bp.x, py - bp.y).length() <= 54.0:
		_unlock_ach("self_boom")
		_trigger_watcher("facepalm", 2.8)
		_damage_hero("baron", 1, bp.x)


func _save_photo_shot() -> void:
	var img := get_viewport().get_texture().get_image()
	if img != null:
		var fname := "user://rift_photo_%d.png" % int(Time.get_unix_time_from_system())
		img.save_png(fname)
		photo_msg = "ФОТО СОХРАНЕНО: " + fname
		photo_msg_t = 2.8
		_unlock_ach("paparazzi")
		AudioManager.play_sfx("click", 1.35)


func _update_barrels(dt: float) -> void:
	var alive_b: Array = []
	for b in barrels:
		if bool(b["dead"]):
			continue
		b["flash"] = maxf(0.0, float(b["flash"]) - dt)
		if float(b["fuse"]) > 0.0:
			b["fuse"] = float(b["fuse"]) + dt
			if float(b["fuse"]) >= 0.14:
				_explode_barrel(b)
				continue
		alive_b.append(b)
	barrels = alive_b


func _enter_sandbox() -> void:
	time_money = false
	_start_fight()
	phase = "sandbox"
	_unlock_ach("lab_rat")
	wave_num = 1
	wave_delay_t = 0.0
	pending_spawns.clear()
	ambush_queue.clear()
	wave_event = ""
	wave_banner_t = 0.0
	enemies.clear()
	projs.clear()
	barrels.clear()
	ice_patches.clear()
	web_traps.clear()
	capsules.clear()
	nut_gifts.clear()
	_spawn_barrels(2)
	_sandbox_spawn(GunsawData.ORDER[sb_sel], false)
	AudioManager.play_sfx("click", 1.1)


func _make_enemy_dict(sid: String, sp: Dictionary, sx: float, sy: float, bhp: int, sm: float, is_elite: bool, wave_multi: bool) -> Dictionary:
	return {
		"id": sid,
		"sp": sp,
		"x": sx,
		"y": sy,
		"vx": 0.0,
		"vy": 0.0,
		"dir": -1.0,
		"hp": bhp,
		"max_hp": bhp,
		"spd_mult": sm,
		"state": "alert",
		"st_t": 0.55,
		"atk_cd": (float(sp["atk_cd"]) * rng.randf_range(0.55, 1.15)) / sm,
		"burst": 0,
		"burst_t": 0.0,
		"flash": 0.0,
		"dead": false,
		"dead_t": 0.0,
		"tongue_t": 0.0,
		"tongue_len": 0.0,
		"tongue_ang": 0.0,
		"kick_cd": rng.randf_range(0.4, 1.2),
		"hm_volley_cd": rng.randf_range(3.2, 5.2),
		"rage": false,
		"jump_cd": rng.randf_range(0.6, 1.8),
		"dodge_cd": rng.randf_range(0.8, 2.2),
		"drop_t": 0.0,
		"say_cd": rng.randf_range(1.2, 3.0),
		"alive_t": 0.0,
		"long_alive_said": false,
		"last_one_said": false,
		"wave_multi": wave_multi,
		"panic_t": 0.0,
		"hurt_t": 0.0,
		"grounded": false,
		"elite": is_elite,
		"elite_cd": rng.randf_range(2.2, 3.4),
		"laser_t": 0.0,
		"laser_ang": 0.0,
		"shield_t": 0.0,
		"bandaged": false,
		"bandage_t": 0.0,
		"is_panicking": false,
		"wall_bounce_t": 0.0,
		"wall_bounce_dir": 1.0,
		"wall_bounce_retreat_dir": 1.0,
		"wall_bounce_target_x": 0.0,
		"wall_bounce_edge": false,
		"wall_bounce_speed": GauntletRules.TIME_MONEY_WALL_BOUNCE_SPEED,
		"wall_bounce_crossed": false,
		"wall_bounce_cd": 0.0,
	}


func _sandbox_spawn(sid: String, as_elite: bool) -> void:
	var sp: Dictionary = GunsawData.get_spec(sid)
	var sx: float = clampf(px + facing * 135.0, 56.0, ARENA_W - 56.0)
	if absf(sx - px) < 75.0:
		sx = clampf(px - facing * 135.0, 56.0, ARENA_W - 56.0)
	var sy: float = FLOOR_Y - 14.0
	var bhp: int = int(sp["hp"]) + (2 if sid == "baron" else 0)
	if as_elite:
		bhp = maxi(10, bhp * 3)
	if hard_mode:
		bhp *= 2
	var en := _make_enemy_dict(sid, sp, sx, sy, bhp, 1.0, as_elite, false)
	enemies.append(en)
	_enemy_say(en, "spawn", true)
	_spawn_ring(Vector2(sx, sy), sp["color"], 36.0, 175.0, 2.5)
	AudioManager.play_sfx("lightning" if as_elite else "click", 1.1)


func _click_sandbox_ui(mp: Vector2) -> bool:
	if mp.y < 24.0:
		if mp.x >= 496.0 and mp.x <= 574.0:
			sb_panel_open = not sb_panel_open
			return true
		return false
	if not sb_panel_open or mp.y > 72.0:
		return false
	if mp.y <= 48.0:
		if Rect2(10, 26, 20, 20).has_point(mp):
			sb_sel = (sb_sel - 1 + GunsawData.ORDER.size()) % GunsawData.ORDER.size()
			return true
		if Rect2(162, 26, 20, 20).has_point(mp):
			sb_sel = (sb_sel + 1) % GunsawData.ORDER.size()
			return true
		if Rect2(188, 26, 62, 20).has_point(mp):
			_sandbox_spawn(GunsawData.ORDER[sb_sel], false)
			return true
		if Rect2(254, 26, 56, 20).has_point(mp):
			_sandbox_spawn(GunsawData.ORDER[sb_sel], true)
			return true
		if Rect2(314, 26, 56, 20).has_point(mp):
			var bk := String(GunsawRiftExt.BARREL_TYPES[sb_barrel_idx % GunsawRiftExt.BARREL_TYPES.size()])
			_spawn_barrel_at(clampf(px + facing * 76.0, 56.0, ARENA_W - 56.0), FLOOR_Y - 12.0, bk)
			AudioManager.play_sfx("click", 0.9)
			return true
		if Rect2(374, 26, 62, 20).has_point(mp):
			sb_ai = not sb_ai
			AudioManager.play_sfx("click", 1.1 if sb_ai else 0.8)
			return true
		if Rect2(440, 26, 58, 20).has_point(mp):
			enemies.clear()
			projs.clear()
			web_traps.clear()
			ice_patches.clear()
			return true
		if Rect2(502, 26, 68, 20).has_point(mp):
			for en in enemies:
				if not en["dead"]:
					_enemy_say(en, "attack" if sb_ai else "death", true)
			return true
	elif mp.y <= 70.0:
		if Rect2(10, 50, 92, 18).has_point(mp):
			_toggle_hero_skin()
			hp = _max_hp()
			hp_disp = float(hp)
			energy = 100.0
			return true
		if Rect2(108, 50, 86, 18).has_point(mp):
			hp = _max_hp()
			energy = 100.0
			return true
		if Rect2(200, 50, 92, 18).has_point(mp):
			_cycle_arena()
			return true
		if Rect2(298, 50, 108, 18).has_point(mp):
			var eidx := GunsawRiftExt.EVENT_ORDER.find(wave_event)
			wave_event = String(GunsawRiftExt.EVENT_ORDER[(eidx + 1) % GunsawRiftExt.EVENT_ORDER.size()])
			return true
		if Rect2(412, 50, 74, 18).has_point(mp):
			sb_barrel_idx = (sb_barrel_idx + 1) % GunsawRiftExt.BARREL_TYPES.size()
			_spawn_barrels(3)
			return true
		if Rect2(492, 50, 78, 18).has_point(mp):
			phase = "setup"
			setup_sub = ""
			return true
	return true


func _exit_gauntlet() -> void:
	AudioManager.reset_bgm_fx()
	AudioManager.play_sfx("click", 0.9)
	if GameManager.return_to_dev:
		GameManager.go_to_dev_room()
	else:
		GameManager.go_to_level_select()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if seed_editing:
			_commit_seed_edit()
			return
		var mp: Vector2 = _screen_to_game(event.position)
		if phase == "time_money_result":
			if Rect2(134, 218, 152, 30).has_point(mp):
				_restart_time_money()
			elif Rect2(298, 218, 144, 30).has_point(mp):
				phase = "setup"
				setup_sub = ""
				AudioManager.reset_bgm_fx()
			return
		if phase == "setup":
			if setup_sub == "history":
				for i in range(6):
					if Rect2(42, 48 + i * 24, 492, 21).has_point(mp):
						var selected := history_page * 6 + i
						if selected < ext_store.get("history", []).size():
							history_idx = selected
						return
				if Rect2(42, 266, 110, 22).has_point(mp):
					setup_sub = ""
					return
				return
			if setup_sub == "mods":
				for i in range(GunsawRiftExt.MOD_ORDER.size()):
					if Rect2(126, 86 + i * 38, 324, 32).has_point(mp):
						_toggle_mod(GunsawRiftExt.MOD_ORDER[i])
						return
				if Rect2(220, 246, 136, 26).has_point(mp):
					setup_sub = ""
					return
				return
			if setup_sub == "bestiary":
				for i in range(GunsawData.ORDER.size()):
					var col_i: int = i % 3
					var row_i: int = int(i / 3.0)
					if Rect2(92 + col_i * 58, 70 + row_i * 38, 52, 34).has_point(mp):
						best_idx = i
						AudioManager.play_sfx("click", 1.1)
						return
				if Rect2(220, 266, 136, 24).has_point(mp):
					setup_sub = ""
					return
				return
			if setup_sub == "achs":
				var total_p := int(ceil(float(GunsawRiftExt.ACHIEVEMENTS.size()) / float(GunsawRiftExt.ACH_PER_PAGE)))
				if Rect2(68, 258, 34, 24).has_point(mp):
					ach_page = (ach_page - 1 + total_p) % total_p
					AudioManager.play_sfx("click", 1.05)
					return
				if Rect2(474, 258, 34, 24).has_point(mp):
					ach_page = (ach_page + 1) % total_p
					AudioManager.play_sfx("click", 1.05)
					return
				if Rect2(110, 258, 174, 24).has_point(mp):
					_cycle_fx_skin()
					return
				if Rect2(292, 258, 174, 24).has_point(mp):
					setup_sub = ""
					return
				return
			if SETUP_SKIN_RECT.has_point(mp):
				_toggle_hero_skin()
				return
			if SETUP_ARENA_RECT.has_point(mp):
				_cycle_arena()
				return
			if SETUP_ENDLESS_RECT.has_point(mp):
				_toggle_endless()
				return
			if SETUP_HARD_RECT.has_point(mp):
				_toggle_hard_mode()
				return
			if SETUP_BOSSRUSH_RECT.has_point(mp):
				_toggle_boss_rush()
				return
			if SETUP_TIME_MONEY_RECT.has_point(mp):
				_toggle_time_money()
				return
			if SETUP_GLORY_RECT.has_point(mp):
				_toggle_glory_kills()
				return
			if SETUP_MODS_RECT.has_point(mp):
				setup_sub = "mods"
				AudioManager.play_sfx("click", 1.05)
				return
			if SETUP_BEST_RECT.has_point(mp):
				setup_sub = "bestiary"
				AudioManager.play_sfx("click", 1.05)
				return
			if SETUP_ACH_RECT.has_point(mp):
				setup_sub = "achs"
				AudioManager.play_sfx("click", 1.05)
				return
			if SETUP_SAND_RECT.has_point(mp):
				_enter_sandbox()
				return
			if SETUP_START_RECT.has_point(mp):
				_start_cutscene_from_setup()
				return
			return
		if phase == "sandbox":
			if _click_sandbox_ui(mp):
				return
		if phase == "cutscene":
			_advance_dialogue()
		elif phase == "win_cutscene":
			_advance_win_dialogue()
		elif phase == "glory_kill" and gk_t >= 0.45:
			_finish_glory_kill()
		elif phase == "gk_menu":
			_click_gk_menu(mp)
		return

	if event is InputEventKey and not event.pressed:
		var kr: int = event.keycode if event.keycode != 0 else event.physical_keycode
		if kick_charging and kr == kick_charge_key and (phase == "fight" or phase == "sandbox"):
			_trigger_dropkick()
		return

	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.keycode if event.keycode != 0 else event.physical_keycode
	var is_esc: bool = (k == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE or event.is_action_pressed("ui_cancel"))

	if seed_editing:
		if phase != "setup":
			seed_editing = false
		elif is_esc:
			seed_editing = false
			queue_redraw()
		elif k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE:
			_commit_seed_edit()
		elif k == KEY_BACKSPACE:
			if not seed_buffer.is_empty():
				seed_buffer = seed_buffer.substr(0, seed_buffer.length() - 1)
		elif event.unicode >= 32 and event.unicode != 127 and seed_buffer.length() < 32:
			seed_buffer += String.chr(event.unicode)
		return

	if phase == "time_money_result":
		if k == KEY_R or k == KEY_SPACE or k == KEY_ENTER or k == KEY_KP_ENTER:
			_restart_time_money()
		elif is_esc:
			phase = "setup"
			setup_sub = ""
			AudioManager.reset_bgm_fx()
		return

	if phase == "setup":
		if setup_sub == "history":
			var hc: int = ext_store.get("history", []).size()
			if is_esc or k == KEY_L:
				setup_sub = ""
			elif hc > 0 and (k == KEY_UP or k == KEY_W):
				history_idx = (history_idx - 1 + hc) % hc
				history_page = int(history_idx / 6.0)
			elif hc > 0 and (k == KEY_DOWN or k == KEY_S):
				history_idx = (history_idx + 1) % hc
				history_page = int(history_idx / 6.0)
			elif k == KEY_LEFT or k == KEY_A:
				history_page = maxi(0, history_page - 1)
				history_idx = mini(history_page * 6, maxi(0, hc - 1))
			elif k == KEY_RIGHT or k == KEY_D:
				history_page = mini(int(ceil(float(hc) / 6.0)) - 1, history_page + 1) if hc > 0 else 0
				history_idx = mini(history_page * 6, maxi(0, hc - 1))
			return
		if setup_sub == "mods":
			if is_esc or k == KEY_C:
				setup_sub = ""
			elif k >= KEY_1 and k <= KEY_4:
				_toggle_mod(GunsawRiftExt.MOD_ORDER[k - KEY_1])
			return
		if setup_sub == "bestiary":
			var nb: int = GunsawData.ORDER.size()
			if is_esc or k == KEY_X:
				setup_sub = ""
			elif k == KEY_LEFT or k == KEY_A:
				best_idx = (best_idx - 1 + nb) % nb
			elif k == KEY_RIGHT or k == KEY_D:
				best_idx = (best_idx + 1) % nb
			elif k == KEY_UP or k == KEY_W:
				best_idx = (best_idx - 3 + nb) % nb
			elif k == KEY_DOWN or k == KEY_S:
				best_idx = (best_idx + 3) % nb
			return
		if setup_sub == "achs":
			var total_p := int(ceil(float(GunsawRiftExt.ACHIEVEMENTS.size()) / float(GunsawRiftExt.ACH_PER_PAGE)))
			if is_esc or k == KEY_J:
				setup_sub = ""
			elif k == KEY_LEFT or k == KEY_A:
				ach_page = (ach_page - 1 + total_p) % total_p
				AudioManager.play_sfx("click", 1.05)
			elif k == KEY_RIGHT or k == KEY_D:
				ach_page = (ach_page + 1) % total_p
				AudioManager.play_sfx("click", 1.05)
			elif k == KEY_F or k == KEY_SPACE:
				_cycle_fx_skin()
			return
		if is_esc:
			_exit_gauntlet()
		elif k == KEY_K:
			_begin_seed_edit("seed")
		elif k == KEY_I:
			_begin_seed_edit("code")
		elif k == KEY_D:
			_toggle_daily_challenge()
		elif k == KEY_Y:
			_share_daily_code()
		elif k == KEY_L:
			_open_history()
		elif k == KEY_H:
			_toggle_hero_skin()
		elif k == KEY_N:
			_cycle_arena()
		elif k == KEY_B or k == KEY_TAB:
			_toggle_endless()
		elif k == KEY_M:
			_toggle_hard_mode()
		elif k == KEY_C:
			setup_sub = "mods"
			AudioManager.play_sfx("click", 1.05)
		elif k == KEY_X:
			setup_sub = "bestiary"
			AudioManager.play_sfx("click", 1.05)
		elif k == KEY_J:
			setup_sub = "achs"
			AudioManager.play_sfx("click", 1.05)
		elif k == KEY_U:
			_toggle_boss_rush()
		elif k == KEY_Q:
			_toggle_time_money()
		elif k == KEY_G:
			_toggle_glory_kills()
		elif k == KEY_T:
			_enter_sandbox()
		elif k == KEY_SPACE or k == KEY_ENTER or k == KEY_KP_ENTER:
			_start_cutscene_from_setup()
		return

	if k == KEY_P and (phase == "fight" or phase == "sandbox"):
		paused = not paused
		photo_hide_hud = false
		photo_zoom = 1.0
		photo_pan = Vector2.ZERO
		if paused and hb_player != null:
			hb_player.stop()
		AudioManager.play_sfx("click", 1.0 if paused else 1.2)
		return
	if paused and (phase == "fight" or phase == "sandbox"):
		if k == KEY_SPACE or k == KEY_ENTER:
			paused = false
			photo_hide_hud = false
			photo_zoom = 1.0
			photo_pan = Vector2.ZERO
		elif k == KEY_H:
			photo_hide_hud = not photo_hide_hud
			if photo_hide_hud:
				_unlock_ach("photo_fan")
			AudioManager.play_sfx("click", 1.1)
		elif k == KEY_S:
			_save_photo_shot()
		elif k == KEY_EQUAL or k == KEY_PLUS or k == KEY_KP_ADD:
			photo_zoom = clampf(photo_zoom + 0.18, 0.8, 2.4)
		elif k == KEY_MINUS or k == KEY_KP_SUBTRACT:
			photo_zoom = clampf(photo_zoom - 0.18, 0.8, 2.4)
		elif is_esc:
			paused = false
			photo_hide_hud = false
			phase = "setup"
			setup_sub = ""
		return

	if phase == "sandbox":
		if is_esc:
			phase = "setup"
			setup_sub = ""
			AudioManager.play_sfx("click", 0.9)
			return
		elif k == KEY_TAB:
			sb_panel_open = not sb_panel_open
			return
		elif k == KEY_R:
			hp = _max_hp()
			energy = 100.0
			return
		elif k == KEY_1:
			_sandbox_spawn(GunsawData.ORDER[sb_sel], false)
			return
		elif k == KEY_2:
			_sandbox_spawn(GunsawData.ORDER[sb_sel], true)
			return
		elif k == KEY_3:
			_spawn_barrel_at(clampf(px + facing * 76.0, 56.0, ARENA_W - 56.0), FLOOR_Y - 12.0, GunsawRiftExt.BARREL_TYPES[sb_barrel_idx % GunsawRiftExt.BARREL_TYPES.size()])
			return

	if phase == "glory_kill":
		if is_esc or k == KEY_SPACE or k == KEY_ENTER:
			_finish_glory_kill()
		return

	if phase == "win_cutscene":
		if is_esc:
			_exit_gauntlet()
		elif k == KEY_SPACE or k == KEY_ENTER or k == KEY_Z or k == KEY_E:
			_advance_win_dialogue()
		return

	if phase == "last_stand":
		if is_esc:
			_exit_gauntlet()
		elif k == KEY_SPACE or k == KEY_ENTER:
			_finish_last_stand()
		return

	if phase == "cutscene":
		if is_esc:
			_exit_gauntlet()
		elif k == KEY_SPACE or k == KEY_ENTER or k == KEY_Z or k == KEY_E:
			_advance_dialogue()
		return

	if phase == "gk_menu":
		var n: int = GunsawData.ORDER.size()
		if k == KEY_LEFT or k == KEY_A:
			gk_sel = (gk_sel - 1 + n) % n
		elif k == KEY_RIGHT or k == KEY_D:
			gk_sel = (gk_sel + 1) % n
		elif k == KEY_UP or k == KEY_W:
			gk_sel = (gk_sel - 5 + n) % n
		elif k == KEY_DOWN or k == KEY_S:
			gk_sel = (gk_sel + 5) % n
		elif k == KEY_ENTER or k == KEY_SPACE:
			_trigger_glory_kill(GunsawData.ORDER[gk_sel], true)
		elif is_esc or k == KEY_G:
			phase = gk_prev_phase
		return

	if is_esc:
		_exit_gauntlet()
		return

	if k == KEY_R and (phase == "fight" or phase == "gameover" or phase == "win" or phase == "roza_ending"):
		AudioManager.play_sfx("click", 1.1)
		_start_fight()
		return

	if k == KEY_G and (phase == "fight" or phase == "gameover" or phase == "win" or phase == "roza_ending") and _glory_kills_enabled():
		gk_prev_phase = phase
		phase = "gk_menu"
		return

	if phase == "fight" or phase == "sandbox":
		if phase == "fight" and wave_delay_t > 0.0:
			if k == KEY_V:
				_toggle_intermission_mode()
				return
			if _intermission_mode() == "manual" and (k == KEY_SPACE or k == KEY_ENTER or k == KEY_KP_ENTER):
				wave_delay_t = 0.0
				_materialize_wave()
				return
		# Web struggle mechanic: alternate Left/Right (A/D) rapidly to rip free!
		if web_t > 0.0:
			var wdir: int = -1 if (k == KEY_LEFT or k == KEY_A) else (1 if (k == KEY_RIGHT or k == KEY_D) else 0)
			if wdir != 0:
				if wdir != web_last_dir:
					web_last_dir = wdir
					web_break = minf(1.0, web_break + 0.18)
					web_wiggle = float(wdir) * 4.5
					_spawn_particles(Vector2(px + float(wdir) * 6.0, py), 4, Color(0.95, 0.96, 1.0), 30.0, 95.0, 80.0, 0.24, 1.8)
					AudioManager.play_sfx("tick", 0.95 + web_break * 0.55)
					if web_break >= 1.0:
						web_t = 0.0
						web_break = 0.0
						web_last_dir = 0
						web_wiggle = 0.0
						invuln = maxf(invuln, 0.32)
						_spawn_ring(Vector2(px, py), Color(0.95, 0.97, 1.0), 36.0, 210.0, 2.6)
						_spawn_particles(Vector2(px, py), 16, Color(0.94, 0.96, 1.0), 50.0, 170.0, 120.0, 0.38, 2.2)
						_popup(Vector2(px, py - 26.0), "ВЫРВАЛСЯ!", Color(0.55, 0.98, 1.0))
						AudioManager.play_sfx("double_jump", 1.25)
				else:
					web_wiggle = float(wdir) * 2.0
				return
		var down_held := Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)
		var is_jump_key := (k == KEY_SPACE or k == KEY_W or k == KEY_UP)
		if web_t > 0.0 and (k == KEY_SHIFT or k == KEY_Z or k == KEY_E or k == KEY_C or k == KEY_X or is_jump_key):
			web_wiggle = (-1.0 if facing >= 0.0 else 1.0) * 3.0
			AudioManager.play_sfx("tick", 0.62)
			return
		if k == KEY_SHIFT or k == KEY_Z or k == KEY_E:
			if hero_skin == "1x":
				if one_x_mass_cd <= 0.0:
					one_x_mass_cd = 2.4
					one_x_slash_t = 0.30
					one_x_waves.append({"x": px + facing * 18.0, "y": py, "vx": facing * 340.0, "dir": facing, "life": 1.15, "hits": []})
					shake = maxf(shake, 3.6)
					_spawn_ring(Vector2(px + facing * 16.0, py), Color(0.24, 1.0, 0.38, 0.90), 42.0, 260.0, 3.0)
					_spawn_particles(Vector2(px + facing * 20.0, py), 14, Color(0.26, 1.0, 0.42), 55.0, 185.0, 60.0, 0.32, 2.2)
					_popup(Vector2(px, py - 28.0), "MASS INFECTION!", Color(0.32, 1.0, 0.46))
					AudioManager.play_sfx("sfx_1x_mass", 1.0)
			elif hero_skin == "nut":
				if nut_slash_cd <= 0.0 and nut_ram_t <= 0.0:
					nut_slash_t = 0.26
					nut_slash_cd = 0.38
					nut_slash_dir = facing
					nut_slash_hits.clear()
					_spawn_ring(Vector2(px + facing * 22.0, py), Color(1.0, 0.24, 0.34, 0.90), 40.0, 260.0, 3.0)
					_spawn_particles(Vector2(px + facing * 28.0, py), 14, Color(1.0, 0.90, 0.38), 55.0, 195.0, 70.0, 0.28, 2.2)
					_spawn_particles(Vector2(px + facing * 34.0, py - 4.0), 6, Color(1.0, 1.0, 1.0), 75.0, 220.0, 40.0, 0.20, 1.8)
					shake = maxf(shake, 2.4)
					AudioManager.play_sfx("double_jump", 0.72)
			elif dash_cd <= 0.0:
				var is_crow := hero_skin == "crow"
				dash_t = 0.23 if is_crow else 0.19
				dash_cd = 0.48 if is_crow else 0.52
				dash_dir = facing
				dash_cnt += 1
				if dash_cnt >= 20:
					_unlock_ach("dash_spam")
				var dcol := Color(0.96, 0.20, 0.30, 0.90) if is_crow else Color(0.45, 0.96, 1.0, 0.85)
				_spawn_ring(Vector2(px, py), dcol, 36.0 if is_crow else 32.0, 210.0 if is_crow else 190.0, 2.8 if is_crow else 2.5)
				_spawn_particles(Vector2(px, py), 12 if is_crow else 10, dcol, 40.0, 150.0, 80.0, 0.30, 2.2)
				AudioManager.play_sfx("double_jump", 0.95 if is_crow else 1.35)
		elif (k == KEY_C or k == KEY_X or (is_jump_key and down_held)) and hero_skin == "1x":
			if one_x_entangle_cd <= 0.0:
				one_x_entangle_cd = 3.0
				one_x_throw_t = 0.28
				one_x_swords.append({"x": px + facing * 14.0, "y": py - 2.0, "vx": facing * 430.0, "dir": facing, "life": 0.95})
				_spawn_particles(Vector2(px + facing * 16.0, py), 9, Color(0.45, 1.0, 0.55), 40.0, 140.0, 40.0, 0.26, 2.0)
				_popup(Vector2(px, py - 28.0), "ENTANGLEMENT!", Color(0.55, 1.0, 0.62))
				AudioManager.play_sfx("sfx_1x_entangle", 1.0)
		elif (k == KEY_C or k == KEY_X or (is_jump_key and down_held)) and kick_t <= 0.0 and not kick_charging and nut_ram_t <= 0.0:
			blocking = false
			block_t = 0.0
			kick_charging = true
			kick_charge = 0.0
			kick_charge_key = k
			AudioManager.play_sfx("tick", 0.78)
		elif k == KEY_F:
			if hero_skin == "1x":
				if one_x_eye_cd <= 0.0:
					one_x_eye_cd = 7.0
					one_x_eye_t = 3.2
					one_x_eye_anim_t = 0.34
					energy = minf(100.0, energy + 14.0)
					shake = maxf(shake, 3.2)
					_spawn_ring(Vector2(px, py - 8.0), Color(1.0, 0.16, 0.28), 64.0, 310.0, 3.5)
					_spawn_particles(Vector2(px, py - 8.0), 14, Color(1.0, 0.22, 0.32), 45.0, 165.0, 20.0, 0.35, 2.2)
					_popup(Vector2(px, py - 28.0), "UNSTABLE EYE! SPEED II", Color(1.0, 0.26, 0.38))
					AudioManager.play_sfx("sfx_1x_eye", 1.0)
			elif hero_skin == "nut":
				if nut_taunt_cd <= 0.0 and nut_ram_t <= 0.0:
					nut_taunt_cd = 7.0
					hp = mini(_max_hp(), hp + 3)
					energy = minf(100.0, energy + 18.0)
					heal_t = maxf(heal_t, 0.75)
					_unlock_ach("heal_taunt")
					_trigger_watcher("flower", 2.2)
					_spawn_ring(Vector2(px, py), Color(1.0, 0.84, 0.22), 42.0, 200.0, 3.0)
					_spawn_particles(Vector2(px, py), 14, Color(1.0, 0.26, 0.36), 35.0, 130.0, 60.0, 0.35, 2.2)
					var tlines := ["ЗАВОД! +3 HP", "ШАГОМ МАРШ! +3 HP", "ОТ САНТЫ! +3 HP"]
					_popup(Vector2(px, py - 28.0), tlines[rng.randi() % tlines.size()], Color(1.0, 0.88, 0.28))
					AudioManager.play_sfx("one_up", 1.12)
			elif dash_t <= 0.0 and kick_t <= 0.0 and hero_hurt_t <= 0.22:
				kick_charging = false
				kick_charge = 0.0
				blocking = true
				block_t = maxf(block_t, 0.20)
				AudioManager.play_sfx("tick", 0.90)
		elif k == KEY_Q:
			if energy >= 100.0:
				blocking = false
				block_t = 0.0
				if hero_skin == "1x":
					energy = 0.0
					one_x_summon_t = 0.45
					for zi in range(3):
						if one_x_minions.size() < 5:
							one_x_minions.append({"x": clampf(px + (float(zi) - 1.0) * 28.0, 36.0, ARENA_W - 36.0), "y": FLOOR_Y - 14.0, "vy": -90.0, "hp": 5, "max_hp": 5, "hurt_cd": 0.0, "life": 14.0, "hit_cd": 0.3, "facing": facing})
					if one_x_minions.size() >= 3:
						_unlock_ach("one_x_army")
					shake = maxf(shake, 7.0)
					flash_a = 0.38
					flash_col = Color(0.18, 1.0, 0.34)
					_spawn_ring(Vector2(px, py), Color(0.24, 1.0, 0.42), 92.0, 320.0, 4.0)
					_spawn_particles(Vector2(px, py), 24, Color(0.28, 1.0, 0.45), 60.0, 210.0, 120.0, 0.48, 2.4)
					_popup(Vector2(px, py - 30.0), "REJUVENATE THE ROTTEN!", Color(0.32, 1.0, 0.46))
					AudioManager.play_sfx("sfx_1x_summon", 1.0)
				else:
					_trigger_overdrive()
		elif is_jump_key and jumps_left > 0 and nut_ram_t <= 0.0:
			var is_crow_j := hero_skin == "crow"
			var is_nut_j := hero_skin == "nut"
			vy = -305.0 if web_t > 0.0 else (-455.0 if is_nut_j else (-380.0 if is_crow_j else -365.0))
			jumps_left -= 1
			on_ground = false
			var jcol := Color(1.0, 0.24, 0.34) if is_nut_j else (Color(0.28, 0.62, 0.72) if (is_crow_j and not last_stand_active) else (Color(0.95, 0.16, 0.26) if is_crow_j else Color(0.75, 0.88, 1.0)))
			_spawn_particles(Vector2(px, py + 12.0), 10 if is_nut_j else (9 if is_crow_j else 7), jcol, 30.0, 105.0, 180.0, 0.30, 2.1)
			if jumps_left < _max_jumps() - 1:
				_spawn_ring(Vector2(px, py + 12.0), Color(0.95, 0.24, 0.32, 0.78) if is_crow_j else Color(0.45, 0.92, 1.0, 0.72), 26.0, 150.0, 2.2)
			AudioManager.play_sfx("jump" if jumps_left >= _max_jumps() - 1 else "double_jump", 0.78 if is_nut_j else (0.92 if is_crow_j else 1.0))


func _trigger_dropkick() -> void:
	var dir_in := 0.0
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		dir_in += 1.0
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		dir_in -= 1.0
	if dir_in != 0.0:
		facing = dir_in
	var ch: float = clampf(kick_charge, 0.0, 1.0)
	var is_crow_k := hero_skin == "crow"
	kick_charging = false
	kick_charge = 0.0
	kick_charge_key = 0
	kick_dmg = (5 if is_crow_k else 4) if ch >= 0.62 else (3 if ch >= 0.30 else 2)
	kick_t = (0.30 if is_crow_k else 0.28) + ch * 0.14
	kick_dir = facing
	vy = 0.0
	vx = kick_dir * ((495.0 if is_crow_k else 420.0) + ch * (150.0 if is_crow_k else 130.0))
	shake = maxf(shake, 3.0 + ch * 5.0)
	var rcol := (Color(1.0, 0.18, 0.28, 0.94) if is_crow_k else Color(1.0, 0.92, 0.28, 0.92)) if kick_dmg >= 4 else (Color(1.0, 0.56, 0.24, 0.88) if kick_dmg == 3 else Color(1.0, 0.36, 0.42, 0.85))
	_spawn_ring(Vector2(px, py), rcol, 34.0 + ch * 18.0, 230.0, 2.5 + ch * 1.8)
	_spawn_particles(Vector2(px, py), 12 + int(ch * 14.0), rcol, 60.0, 195.0, 60.0, 0.34, 2.6)
	if kick_dmg >= 4:
		_popup(Vector2(px, py - 24.0), "ТЕНЕВОЙ КЛЕВОК!" if is_crow_k else "MAX ДРОПКИК!", Color(1.0, 0.28, 0.36) if is_crow_k else Color(1.0, 0.94, 0.34))
	AudioManager.play_sfx("dropkick", (0.82 if is_crow_k else 0.92) + ch * 0.28)


func _trigger_overdrive() -> void:
	if phase == "fight" and hero_skin != "nut" and bool(mods.get("melee_only", false)):
		AudioManager.play_sfx("tick", 0.65)
		return
	energy = 0.0
	if hero_skin == "nut":
		nut_ram_t = 3.0
		nut_ram_dir = facing
		invuln = maxf(invuln, 3.05)
		shake = 13.0
		hit_stop = 0.055
		flash_a = 0.58
		flash_col = Color(1.0, 0.16, 0.26)
		_spawn_ring(Vector2(px, py), Color(1.0, 0.20, 0.30), 120.0, 420.0, 5.0)
		_spawn_particles(Vector2(px, py), 28, Color(1.0, 0.88, 0.32), 65.0, 260.0, 90.0, 0.45, 2.8)
		var rlines := ["НА ТАРАН!!", "ШАГОМ МАРШ!!", "ХРУСТ ВРЕМЕНИ!!"]
		_popup(Vector2(px, py - 30.0), rlines[rng.randi() % rlines.size()], Color(1.0, 0.24, 0.32))
		AudioManager.play_sfx("powerup", 0.88)
		return
	wave_r = 8.0
	wave_pos = Vector2(px, py)
	var is_crow_o := hero_skin == "crow"
	shake = 15.0 if is_crow_o else 12.0
	hit_stop = 0.075 if is_crow_o else 0.06
	flash_a = 0.72 if is_crow_o else 0.65
	flash_col = Color(0.95, 0.12, 0.24) if is_crow_o else Color(1.0, 0.86, 0.25)
	projs.clear()
	if is_crow_o:
		_spawn_ring(wave_pos, Color(0.96, 0.14, 0.26), 260.0, 620.0, 6.5)
		_spawn_ring(wave_pos, Color(0.24, 0.62, 0.72), 190.0, 460.0, 4.0)
		_spawn_particles(wave_pos, 42, Color(0.95, 0.16, 0.26), 95.0, 320.0, 100.0, 0.60, 3.2)
		_popup(Vector2(px, py - 28.0), "СТАЯ.EXE!", Color(1.0, 0.22, 0.32))
		hp = mini(_max_hp(), hp + 2)
		_popup(Vector2(px, py - 42.0), "+2 HP", Color(0.42, 1.0, 0.65))
	else:
		_spawn_ring(wave_pos, Color(1.0, 0.88, 0.28), 240.0, 560.0, 6.0)
		_spawn_ring(wave_pos, Color(0.45, 0.96, 1.0), 170.0, 420.0, 3.5)
		_spawn_particles(wave_pos, 32, Color(1.0, 0.90, 0.35), 90.0, 290.0, 120.0, 0.55, 3.2)
	_spawn_rift_bolt()
	AudioManager.play_sfx("lightning" if is_crow_o else "shockwave", 0.92 if is_crow_o else 1.0)
	var od_dmg := (5 if last_stand_active else 3) if is_crow_o else 2
	for e in enemies:
		if not e["dead"]:
			_hurt_enemy(e, od_dmg, true)
			if is_crow_o and not e["dead"]:
				e["panic_t"] = maxf(float(e.get("panic_t", 0.0)), 2.5)


func _advance_dialogue() -> void:
	var dlgs := _active_dlg()
	var txt: String = dlgs[dlg_idx]["txt"]
	if dlg_chars < txt.length():
		dlg_chars = txt.length()
	else:
		dlg_idx += 1
		dlg_chars = 0.0
		AudioManager.play_sfx("click", 1.05)
		if dlg_idx >= dlgs.size():
			_start_fight()


func _start_win_cutscene() -> void:
	if hb_player != null:
		hb_player.stop()
	trauma_a = 0.0
	phase = "win_cutscene"
	win_dlg_idx = 0
	win_dlg_chars = 0.0
	win_walking = false
	win_walk_t = 0.0
	projs.clear()
	enemies.clear()
	cam_zoom = 1.0
	cam_focus = Vector2(W * 0.5, H * 0.5)
	px = 148.0
	py = FLOOR_Y - 16.0
	facing = 1.0
	flash_a = 0.65
	flash_col = Color(1.0, 0.84, 0.42)
	AudioManager.reset_bgm_fx()
	AudioManager.play_bgm("gg_finale")


func _enter_win() -> void:
	phase = "win"
	_finalize_run_record(true)
	flash_a = 0.75
	flash_col = Color(1.0, 0.90, 0.35)
	_spawn_particles(Vector2(W * 0.5, H * 0.45), 45, Color(1.0, 0.92, 0.35), 60.0, 260.0, 140.0, 0.85, 3.0)
	AudioManager.reset_bgm_fx()
	AudioManager.play_bgm("gg_good_ending")


func _enter_gameover() -> void:
	if hb_player != null:
		hb_player.stop()
	trauma_a = 0.0
	phase = "gameover"
	_finalize_run_record(false)
	go_t = 0.0
	go_timer = 15.0
	go_zero_t = 0.0
	go_thud = false
	go_dust.clear()
	roza_t = 0.0
	roza_step = 0
	roza_petals.clear()
	cam_zoom = 1.0
	cam_focus = Vector2(W * 0.5, H * 0.5)
	AudioManager.reset_bgm_fx()
	AudioManager.play_bgm("gg_bad_ending")


func _enter_roza_ending() -> void:
	phase = "roza_ending"
	roza_t = 0.0
	roza_step = 0
	roza_petals.clear()
	for i in range(18):
		roza_petals.append({
			"x": rng.randf_range(24.0, W - 24.0),
			"y": rng.randf_range(108.0, H - 10.0),
			"vy": rng.randf_range(10.0, 26.0),
			"ph": rng.randf_range(0.0, 6.28),
			"sz": rng.randf_range(1.6, 2.8),
			"heart": (i % 2 == 0),
		})
	shake = 3.5
	flash_a = 0.35
	flash_col = Color(1.0, 0.36, 0.68)
	AudioManager.play_sfx("lightning", 0.72)
	cam_zoom = 1.0
	cam_focus = Vector2(W * 0.5, H * 0.5)


func _advance_win_dialogue() -> void:
	if win_walking:
		_enter_win()
		return
	var wdlgs := _active_win_dlg()
	var txt: String = String(wdlgs[win_dlg_idx]["txt"])
	if win_dlg_chars < txt.length():
		win_dlg_chars = txt.length()
	else:
		win_dlg_idx += 1
		win_dlg_chars = 0.0
		AudioManager.play_sfx("click", 1.05)
		if win_dlg_idx >= wdlgs.size():
			win_walking = true
			win_walk_t = 0.0


func _click_gk_menu(mp: Vector2) -> void:
	for i in range(GunsawData.ORDER.size()):
		var ci := i % 5
		var ri := int(i / 5.0)
		var r := Rect2(54 + ci * 94, 86 + ri * 58, 86, 48)
		if r.has_point(mp):
			gk_sel = i
			_trigger_glory_kill(GunsawData.ORDER[i], true)
			return


func _start_fight() -> void:
	_resolve_run_seed()
	run_finalized = false
	run_started_unix = int(Time.get_unix_time_from_system())
	run_elapsed = 0.0
	time_money_timer = GauntletRules.TIME_MONEY_DURATION
	time_money_music_stage = 3
	time_money_music_position = 0.0
	time_money_outcome = ""
	gk_time_money_run = false
	last_rec_prev = {}
	last_rec_flags = {}
	last_run_entry = {}
	phase = "fight"
	paused = false
	photo_hide_hud = false
	photo_zoom = 1.0
	photo_pan = Vector2.ZERO
	barrel_anims.clear()
	toxic_clouds.clear()
	shock_arcs.clear()
	gold_coins.clear()
	coin_cd = 0.0
	wind_t = 0.0
	wind_dir = 1.0
	px = 110.0
	py = FLOOR_Y - 16.0
	vx = 0.0
	vy = 0.0
	facing = 1.0
	on_ground = true
	prev_on_ground = true
	jumps_left = _max_jumps()
	hp = _max_hp()
	hp_disp = float(_max_hp())
	energy = 50.0
	nut_ram_t = 0.0
	nut_slash_t = 0.0
	nut_slash_cd = 0.0
	nut_slash_hits.clear()
	one_x_waves.clear()
	one_x_swords.clear()
	one_x_minions.clear()
	one_x_slash_t = 0.0
	one_x_throw_t = 0.0
	one_x_eye_anim_t = 0.0
	one_x_summon_t = 0.0
	one_x_mass_cd = 0.0
	one_x_entangle_cd = 0.0
	one_x_eye_cd = 0.0
	one_x_eye_t = 0.0
	nut_taunt_cd = 0.0
	nut_music_low = false
	nut_gifts.clear()
	invuln = 0.0
	dash_t = 0.0
	dash_cd = 0.0
	kick_t = 0.0
	kick_charging = false
	kick_charge = 0.0
	kick_charge_key = 0
	kick_dmg = 2
	frost_t = 0.0
	web_t = 0.0
	web_break = 0.0
	web_last_dir = 0
	web_wiggle = 0.0
	block_t = 0.0
	block_hit_t = 0.0
	blocking = false
	parry_t = 0.0
	heal_t = 0.0
	hero_hurt_t = 0.0
	hero_blood.clear()
	go_t = 0.0
	go_timer = 15.0
	go_zero_t = 0.0
	go_thud = false
	go_dust.clear()
	roza_t = 0.0
	roza_step = 0
	roza_petals.clear()
	watcher_check_t = 0.0
	watcher_ketchup_t = 0.0
	watcher_tossed = false
	watcher_gulped = false
	watcher_bottles.clear()
	watcher_react_mode = ""
	watcher_react_t = 0.0
	wave_dmg_taken = 0
	no_hit_streak = 0
	dash_cnt = 0
	air_kills = 0
	nut_slash_kills = 0
	gold_coins_got = 0
	wave_r = -1.0
	combo = 0
	combo_t = 0.0
	score = 0
	style_pts = 0.0
	last_style_act = ""
	style_flash = 0.0
	run_stats = {"kills": 0, "overkills": 0, "parries": 0, "barrel_kills": 0, "elite_kills": 0, "saber_slices": 0, "max_combo": 0, "max_rank": 0, "dmg_taken": 0}
	last_rec_is_new = false
	barrels.clear()
	ice_patches.clear()
	web_traps.clear()
	wave_event = ""
	ambush_queue.clear()
	ambush_t = 0.0
	cam_zoom_kick = 0.0
	fin_slow_t = 0.0
	fin_slow_used = false
	trauma_a = 0.0
	if hb_player != null:
		hb_player.stop()
	wave_num = 1
	wave_delay_t = 0.0
	pending_wave = 0
	pending_spawns.clear()
	wave_barrel_plan.clear()
	last_stand_used = false
	last_stand_active = false
	last_stand_t = 0.0
	last_stand_stage = 0
	tough_music_started = false
	make_it_count_started = false
	cur_arena = _pick_arena()
	active_run_config = _make_run_config()
	backrooms_dip_cd = rng.randf_range(4.5, 8.0)
	backrooms_dip_t = 0.0
	backrooms_dim = 0.0
	cam_zoom = 1.0
	cam_x = clampf(px, W * 0.5, ARENA_W - W * 0.5)
	cam_focus = Vector2(cam_x, H * 0.5)
	low_hp_warned = false
	low_hp_say_cd = 0.0
	enemies.clear()
	projs.clear()
	capsules.clear()
	popups.clear()
	particles.clear()
	afterimages.clear()
	rings.clear()
	flashes.clear()
	bolts.clear()
	speech_bubbles.clear()
	delayed_says.clear()
	gibs.clear()
	yellow_stains.clear()
	AudioManager.reset_bgm_fx()
	if time_money:
		AudioManager.play_time_money_bgm(0.0, float(TIME_MONEY_MUSIC[3]["volume"]), time_money_music_stage)
	else:
		AudioManager.play_bgm("gg_1x_main" if hero_skin == "1x" else ("gg_nut_main" if hero_skin == "nut" else "gunsaw_boss"))
	flash_a = 0.85
	flash_col = Color(1.0, 0.25, 0.35)
	_spawn_rift_bolt()
	_queue_wave(1, 1.4)
	if time_money:
		_apply_time_money_music()


func _build_wave_list(wnum: int) -> Array:
	# Public interface retained; the actual plan also contains spawn/barrel data.
	_resolve_run_seed()
	var plan := GauntletRules.build_wave(run_seed, wnum, _current_mode(), cur_arena)
	return plan["ids"]


func _queue_wave(wnum: int, delay_sec: float = 2.5) -> void:
	wave_num = wnum
	pending_wave = wnum
	wave_delay_t = delay_sec
	pending_spawns.clear()
	if wnum > best_wave:
		best_wave = wnum

	# Heal +5 HP every 5 cleared waves (entering wave 6, 11, 16, 21...)!
	if wnum > 1 and (wnum - 1) % 5 == 0:
		hp = mini(_max_hp(), hp + 5)
		heal_t = maxf(heal_t, 0.90)
		_spawn_ring(Vector2(px, py), Color(1.0, 0.92, 0.32), 48.0, 200.0, 3.0)
		_spawn_particles(Vector2(px, py), 18, Color(0.45, 1.0, 0.72), 40.0, 150.0, 80.0, 0.55, 2.5)
		_popup(Vector2(px, py - 26.0), "+5 HP (ВОЛНА %d)" % (wnum - 1), Color(0.45, 1.0, 0.76))
		AudioManager.play_sfx("one_up", 1.15)

	_resolve_run_seed()
	var plan := GauntletRules.build_wave(run_seed, wnum, _current_mode(), cur_arena)
	var row: Array = plan["ids"]
	var is_boss: bool = (not time_money and (wnum == 20 or (wnum % 5 == 0)))
	var hp_bonus: int = GauntletRules.TIME_MONEY_HP_BONUS if time_money else int(wnum / 6.0)
	var speed_mult: float = 1.0 + minf(0.85, float(wnum - 1) * 0.032)
	var n: int = row.size()
	wave_barrel_plan = plan["barrels"].duplicate(true)
	for spawn_raw in plan["spawns"]:
		var spawn_plan: Dictionary = spawn_raw
		var sid: String = String(spawn_plan["id"])
		var sp: Dictionary = GunsawData.get_spec(sid)
		var base_hp: int = int(sp["hp"]) + (2 if sid == "baron" else 0) + hp_bonus
		var point_index: int = int(spawn_plan["point"]) % SPAWN_PTS.size()
		var sp_pt: Vector2 = SPAWN_PTS[point_index]
		var sx: float = clampf(sp_pt.x + float(spawn_plan["offset"]), 42.0, ARENA_W - 42.0)
		var sy: float = sp_pt.y
		pending_spawns.append({
			"id": sid,
			"sp": sp,
			"x": sx,
			"y": sy,
			"hp": base_hp,
			"spd_mult": speed_mult,
		})
	# Composition, spawn layout, events and barrels all come from the same
	# seed-derived plan; cosmetic/combat RNG no longer changes them.
	wave_event = String(plan["event"])
	ambush_queue.clear()
	ambush_t = 0.0
	ice_patches.clear()
	web_traps.clear()
	toxic_clouds.clear()
	gold_coins.clear()
	coin_cd = 0.8
	fin_slow_used = false
	wave_banner_t = delay_sec + 1.4
	if time_money:
		wave_banner_txt = "ВРЕМЯ ДЕНЬГИ • 3 ВРАГА • 1:37"
		wave_banner_col = Color(1.0, 0.82, 0.28)
	elif boss_rush:
		wave_banner_txt = "БОСС-РАШ %d / %d" % [wnum, GunsawRiftExt.BOSS_RUSH_ORDER.size()]
		wave_banner_col = Color(1.0, 0.80, 0.24)
	elif wnum == 20:
		wave_banner_txt = "ФИНАЛЬНАЯ ВОЛНА 20 / 20"
		wave_banner_col = Color(1.0, 0.78, 0.24)
	elif wnum > TOTAL_WAVES:
		wave_banner_txt = "БЕСКОНЕЧНО • ВОЛНА %d" % wnum
		wave_banner_col = Color(0.55, 0.94, 1.0)
	elif is_boss:
		wave_banner_txt = "ЭЛИТНАЯ ВОЛНА %d / %d" % [wnum, TOTAL_WAVES]
		wave_banner_col = Color(1.0, 0.42, 0.26)
	else:
		wave_banner_txt = "ВОЛНА %d / %d" % [wnum, TOTAL_WAVES]
		wave_banner_col = Color(1.0, 0.38, 0.56)
	if wave_event != "":
		wave_banner_txt += " • " + String(GunsawRiftExt.EVENT_LABELS.get(wave_event, wave_event.to_upper()))
		if wave_event == "blackout":
			wave_banner_col = Color(0.75, 0.58, 1.0)
		elif wave_event == "blood_rain":
			wave_banner_col = Color(1.0, 0.24, 0.32)
		elif wave_event == "low_grav":
			wave_banner_col = Color(0.45, 0.94, 1.0)
		elif wave_event == "storm":
			wave_banner_col = Color(0.70, 0.86, 1.0)
		elif wave_event == "phantoms":
			wave_banner_col = Color(0.84, 0.48, 1.0)
		elif wave_event == "gold_rush":
			wave_banner_col = Color(1.0, 0.88, 0.24)
		else:
			wave_banner_col = Color(1.0, 0.66, 0.24)


func _materialize_wave() -> void:
	var wnum: int = pending_wave
	var is_boss: bool = (not time_money and (boss_rush or (wnum == 20 or (wnum % 5 == 0))))
	var n: int = pending_spawns.size()
	# Spawn 2-3 varied Sega barrels per wave!
	_spawn_barrels(3 if is_boss else 2)
	var elite_idx: int = (n - 1) if is_boss and n > 0 else -1
	var built: Array = []
	for i in range(n):
		var ps: Dictionary = pending_spawns[i]
		var sid: String = String(ps["id"])
		var sp: Dictionary = ps["sp"]
		var sx: float = float(ps["x"])
		var sy: float = float(ps["y"])
		var is_el: bool = (i == elite_idx)
		var base_hp: int = int(ps["hp"]) * (2 if hard_mode else 1)
		if is_el:
			base_hp = maxi(10, int(round(float(base_hp) * (2.2 if boss_rush else 2.6))))
		if bool(mods.get("one_shot", false)):
			base_hp = 1
		var speed_mult: float = float(ps["spd_mult"])
		var en := _make_enemy_dict(sid, sp, sx, sy, base_hp, speed_mult, is_el, n >= 2)
		if time_money:
			en["atk_cd"] = float(en["atk_cd"]) * 0.80
			en["jump_cd"] = float(en.get("jump_cd", 0.6)) * 0.65
			en["dodge_cd"] = float(en.get("dodge_cd", 0.8)) * 0.70
		built.append(en)
	# Phantoms event: spawn 2 flickering 1-HP clone decoys!
	if wave_event == "phantoms" and built.size() > 0:
		for pi in range(2):
			var src_e: Dictionary = built[pi % built.size()]
			var psx: float = clampf(float(src_e["x"]) + (-72.0 if pi == 0 else 72.0), 46.0, ARENA_W - 46.0)
			var ph := _make_enemy_dict(String(src_e["id"]), src_e["sp"], psx, float(src_e["y"]), 1, 1.05, false, false)
			ph["phantom"] = true
			built.append(ph)
	if wave_event == "ambush" and built.size() > 2:
		for i in range(built.size()):
			if i < 2:
				enemies.append(built[i])
				_enemy_say(built[i], "spawn", true)
				_spawn_ring(Vector2(built[i]["x"], built[i]["y"]), built[i]["sp"]["color"], 36.0, 175.0, 2.5)
			else:
				ambush_queue.append(built[i])
		ambush_t = 1.4
	else:
		for i in range(built.size()):
			enemies.append(built[i])
			if i == 0 or (n >= 4 and i == n - 1):
				_enemy_say(built[i], "spawn", true)
			_spawn_ring(Vector2(built[i]["x"], built[i]["y"]), Color(1.0, 0.82, 0.24) if bool(built[i]["elite"]) else built[i]["sp"]["color"], 48.0 if bool(built[i]["elite"]) else 36.0, 175.0, 3.2 if bool(built[i]["elite"]) else 2.5)
			_spawn_particles(Vector2(built[i]["x"], built[i]["y"]), 14 if bool(built[i]["elite"]) else 10, built[i]["sp"]["color"], 35.0, 130.0, 110.0, 0.42, 2.4)
	if time_money and wave_event != "" and not built.is_empty():
		# Each Time Money event gets its own survival reaction, never a battle line.
		_enemy_say(built[0], wave_event, true)
	pending_spawns.clear()
	wave_banner_t = maxf(wave_banner_t, 1.8)
	if wnum > 1 and (is_boss or wnum > TOTAL_WAVES) and not bool(mods.get("no_heal", false)) and rng.randf() < 0.20:
		capsules.append({"x": ARENA_W * 0.5 + rng.randf_range(-200.0, 200.0), "y": 90.0, "vy": 0.0, "life": 12.0})
	_spawn_rift_bolt()
	AudioManager.play_sfx("lightning", 1.15 if is_boss else 1.0)
	shake = 7.0 if is_boss else 4.5


func _trigger_last_stand() -> void:
	_save_time_money_music_position()
	last_stand_used = true
	last_stand_active = true
	last_stand_stage = 0
	last_stand_t = 0.0
	phase = "last_stand"
	hp = 1
	vx = 0.0
	vy = 0.0
	kick_t = 0.0
	kick_charging = false
	kick_charge = 0.0
	dash_t = 0.0
	web_t = 0.0
	web_break = 0.0
	web_last_dir = 0
	web_wiggle = 0.0
	block_t = 0.0
	block_hit_t = 0.0
	blocking = false
	parry_t = 0.0
	hero_hurt_t = 0.0
	cam_focus = Vector2(px, py - 10.0)
	projs.clear()
	shake = 0.0
	flash_a = 0.45
	flash_col = Color(1.0, 0.90, 0.45)
	AudioManager.play_sfx("tick", 0.72)


func _finish_last_stand() -> void:
	last_stand_stage = 1
	hp = _max_hp()
	energy = 100.0
	frost_t = 0.0
	web_t = 0.0
	web_break = 0.0
	web_last_dir = 0
	web_wiggle = 0.0
	invuln = 3.0
	cam_zoom = 1.0
	cam_x = clampf(px, W * 0.5, ARENA_W - W * 0.5)
	cam_focus = Vector2(cam_x, H * 0.5)
	phase = "fight"
	if time_money:
		# Keep Survival playing; only the current 2v3/2v2/2v1 layer is restored.
		_apply_time_money_music()
	else:
		AudioManager.reset_bgm_fx()
		AudioManager.play_bgm("gg_last_stand")
	_popup(Vector2(px, py - 28.0), "ПОСЛЕДНИЙ СТЕНД!  HP МАКС.", Color(1.0, 0.92, 0.34))


func _process(delta: float) -> void:
	# Guard before every early return, including photo/pause and overlays.
	_guard_time_money_music()
	var raw_dt := minf(delta, 0.05)
	var time_m := 1.0
	if phase == "fight" and bool(mods.get("turbo", false)):
		time_m = 1.25
	var time_money_animation_stop := fin_slow_t > 0.0
	if time_money_animation_stop:
		fin_slow_t = maxf(0.0, fin_slow_t - raw_dt)
		time_m *= 0.24
	var dt := raw_dt * time_m
	t += dt
	flash_a = maxf(0.0, flash_a - raw_dt * 2.4)
	shake = maxf(0.0, shake - raw_dt * 24.0)
	cam_zoom_kick = maxf(0.0, cam_zoom_kick - raw_dt * 0.28)
	style_flash = maxf(0.0, style_flash - raw_dt * 1.4)
	if phase == "fight" and style_pts > 0.0:
		var sr_i: int = GunsawRiftExt.style_rank_idx(style_pts)
		style_pts = maxf(0.0, style_pts - raw_dt * (2.6 + float(sr_i) * 1.45))
	hp_disp = lerpf(hp_disp, float(hp), minf(1.0, raw_dt * 9.0))
	if wave_banner_t > 0.0:
		wave_banner_t -= raw_dt

	_update_music_fx(raw_dt)
	_update_vfx(dt)

	if phase == "fight" and not paused:
		run_elapsed += raw_dt
	if phase == "setup":
		queue_redraw()
		return

	if phase == "cutscene":
		var dlgs := _active_dlg()
		var txt: String = dlgs[dlg_idx]["txt"]
		var prev := int(dlg_chars)
		dlg_chars = minf(txt.length(), dlg_chars + dt * 36.0)
		if int(dlg_chars) > prev and int(dlg_chars) % 3 == 0:
			var w: String = dlgs[dlg_idx]["who"]
			AudioManager.play_sfx("text_blip", 1.05 if w == "hero" else 0.85)
		queue_redraw()
		return

	if phase == "win_cutscene":
		if win_walking:
			win_walk_t += dt
			if win_walk_t >= 4.4:
				_enter_win()
		else:
			var wdlgs := _active_win_dlg()
			var wtxt: String = String(wdlgs[win_dlg_idx]["txt"])
			var wprev: int = int(win_dlg_chars)
			win_dlg_chars = minf(wtxt.length(), win_dlg_chars + dt * 32.0)
			if int(win_dlg_chars) > wprev and int(win_dlg_chars) % 3 == 0:
				var ww: String = String(_active_win_dlg()[win_dlg_idx]["who"])
				AudioManager.play_sfx("text_blip", 1.05 if ww == "hero" else 0.80)
		queue_redraw()
		return

	if phase == "glory_kill":
		gk_t += dt
		if gk_sfx_stage == 0 and gk_t >= 0.72:
			gk_sfx_stage = 1
			shake = 8.0
			AudioManager.play_sfx("dropkick" if gk_species in ["icke", "dune", "crystal"] else "tick", 1.25 if gk_species == "albino" else 0.72)
		elif gk_sfx_stage == 1 and gk_t >= 1.25:
			gk_sfx_stage = 2
			shake = 10.0
			AudioManager.play_sfx("hurt", 0.92)
		elif gk_sfx_stage == 2 and gk_t >= 1.85:
			gk_sfx_stage = 3
			shake = 12.0
			flash_a = 0.75
			flash_col = GLORY_KILLS[gk_species]["col"]
			AudioManager.play_sfx("shockwave" if gk_species in ["baron", "orange", "roza"] else "stomp", 0.85)
		elif gk_sfx_stage == 3 and gk_t >= 2.26:
			gk_sfx_stage = 4
			AudioManager.play_sfx("text_blip", 1.25 if gk_species in ["leapy", "crystal", "chompy", "velvet"] else 0.82)
		if gk_t >= 3.85:
			_finish_glory_kill()
		queue_redraw()
		return

	if phase == "last_stand":
		last_stand_t += dt
		var z_target: float = 1.0
		if last_stand_t < 0.46:
			var k_in: float = clampf(last_stand_t / 0.46, 0.0, 1.0)
			z_target = lerpf(1.0, 1.55, 1.0 - pow(1.0 - k_in, 3.0))
		elif last_stand_t < 1.85:
			z_target = 1.55
		else:
			var k_out: float = clampf((last_stand_t - 1.85) / 0.80, 0.0, 1.0)
			z_target = lerpf(1.55, 1.0, k_out * k_out * (3.0 - 2.0 * k_out))
		cam_zoom = z_target
		# Lock camera STRICTLY onto the hero throughout the Last Stand zoom animation!
		cam_focus = Vector2(px, py - 10.0)
		if last_stand_stage == 0 and last_stand_t >= 0.82:
			last_stand_stage = 1
			flash_a = 0.95
			flash_col = Color(0.96, 0.10, 0.22) if hero_skin == "crow" else Color(1.0, 0.96, 0.72)
			shake = 6.0
			hp = _max_hp()
			energy = 100.0
			frost_t = 0.0
			web_t = 0.0
			web_break = 0.0
			projs.clear()
			AudioManager.play_sfx("powerup", 1.15)
			AudioManager.play_sfx("lightning", 1.35)
			if not time_money:
				AudioManager.reset_bgm_fx()
				AudioManager.play_bgm("gg_last_stand")
			else:
				_guard_time_money_music()
			_spawn_ring(Vector2(px, py), Color(0.96, 0.10, 0.22) if hero_skin == "crow" else Color(1.0, 0.90, 0.28), 115.0, 320.0, 5.0)
			_spawn_ring(Vector2(px, py), Color(1.0, 0.65, 0.72) if hero_skin == "crow" else Color(1.0, 1.0, 0.88), 78.0, 240.0, 3.5)
			_spawn_particles(Vector2(px, py), 44, Color(0.95, 0.12, 0.24) if hero_skin == "crow" else Color(1.0, 0.86, 0.26), 60.0, 280.0, 110.0, 0.95, 3.0)
			_spawn_particles(Vector2(px, py), 24, Color(0.18, 0.02, 0.05) if hero_skin == "crow" else Color(1.0, 1.0, 0.90), 40.0, 220.0, 60.0, 0.80, 2.4)
			if hero_skin == "crow":
				_popup(Vector2(px, py - 34.0), "ДЕМОН.EXE ПРОБУЖДЁН!", Color(1.0, 0.20, 0.30))
			var ls_speakers: Array = []
			for ae in enemies:
				if not ae["dead"]:
					var away_d: float = 1.0 if float(ae["x"]) >= px else -1.0
					ae["vx"] = away_d * 240.0
					ae["vy"] = -140.0
					ae["panic_t"] = maxf(float(ae.get("panic_t", 0.0)), 4.2)
					ls_speakers.append(ae)
			# Up to 2 living enemies react to Last Stand resurrection!
			if not ls_speakers.is_empty():
				ls_speakers.shuffle()
				for k in range(mini(2, ls_speakers.size())):
					_enemy_say(ls_speakers[k], "last_stand", true)
		if last_stand_t >= 2.65:
			_finish_last_stand()
		queue_redraw()
		return

	if phase == "gameover":
		go_t += dt
		if go_t >= 0.42 and not go_thud:
			go_thud = true
			shake = maxf(shake, 4.5)
			AudioManager.play_sfx("stomp", 0.55)
			for i in range(14):
				go_dust.append({
					"x": W * 0.5 + rng.randf_range(-18.0, 18.0),
					"y": 236.0,
					"vx": rng.randf_range(-72.0, 72.0),
					"vy": rng.randf_range(-52.0, -14.0),
					"s": rng.randf_range(1.6, 3.0),
					"col": Color(0.82, 0.14, 0.22) if i < 5 else Color(0.76, 0.72, 0.64),
					"life": rng.randf_range(0.32, 0.62),
					"max": 0.62,
				})
		if go_t >= 0.95:
			if go_timer > 0.0:
				go_timer = maxf(0.0, go_timer - dt)
			else:
				go_zero_t += dt
				if go_zero_t >= 0.45:
					_enter_roza_ending()
					queue_redraw()
					return
		var alive_gd: Array = []
		for gd_p in go_dust:
			gd_p["life"] = float(gd_p["life"]) - dt
			gd_p["vy"] = float(gd_p["vy"]) + 210.0 * dt
			gd_p["x"] = float(gd_p["x"]) + float(gd_p["vx"]) * dt
			gd_p["y"] = float(gd_p["y"]) + float(gd_p["vy"]) * dt
			if float(gd_p["life"]) > 0.0 and float(gd_p["y"]) <= 240.0:
				alive_gd.append(gd_p)
		go_dust = alive_gd
		cam_zoom = 1.0
		cam_focus = Vector2(W * 0.5, H * 0.5)
		queue_redraw()
		return

	if phase == "roza_ending":
		roza_t += dt
		if roza_step == 0 and roza_t >= 0.15:
			roza_step = 1
			AudioManager.play_sfx("text_blip", 1.18)
		elif roza_step == 1 and roza_t >= 1.35:
			roza_step = 2
			shake = 3.0
			AudioManager.play_sfx("jump", 0.95)
		elif roza_step == 2 and roza_t >= 1.92:
			roza_step = 3
			shake = 3.8
			AudioManager.play_sfx("text_blip", 1.42)
		elif roza_step == 3 and roza_t >= 2.85:
			roza_step = 4
			AudioManager.play_sfx("double_jump", 1.10)
		elif roza_step == 4 and roza_t >= 5.75:
			roza_step = 5
			AudioManager.play_sfx("powerup", 0.95)
		for rp in roza_petals:
			rp["y"] = float(rp["y"]) + float(rp["vy"]) * dt
			rp["x"] = float(rp["x"]) + sin(roza_t * 1.9 + float(rp["ph"])) * 14.0 * dt
			if float(rp["y"]) > H + 6.0:
				rp["y"] = 104.0
				rp["x"] = rng.randf_range(24.0, W - 24.0)
		cam_zoom = 1.0
		cam_focus = Vector2(W * 0.5, H * 0.5)
		queue_redraw()
		return

	if phase != "fight" and phase != "sandbox":
		cam_zoom = 1.0
		cam_focus = Vector2(W * 0.5, H * 0.5)
		queue_redraw()
		return

	if paused:
		if photo_msg_t > 0.0:
			photo_msg_t = maxf(0.0, photo_msg_t - delta)
		var pan_spd := 180.0 / maxf(0.8, photo_zoom)
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			photo_pan.x -= pan_spd * delta
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			photo_pan.x += pan_spd * delta
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			photo_pan.y -= pan_spd * delta
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			pass # KEY_S reserved for screenshot in photo mode!
		photo_pan.x = clampf(photo_pan.x, -260.0, 260.0)
		photo_pan.y = clampf(photo_pan.y, -110.0, 110.0)
		cam_zoom = photo_zoom
		cam_focus = Vector2(clampf(cam_x + photo_pan.x, W * 0.5, ARENA_W - W * 0.5), clampf(H * 0.5 + photo_pan.y, 60.0, H - 60.0))
		queue_redraw()
		return

	if hit_stop > 0.0:
		hit_stop -= dt
		queue_redraw()
		return

	if phase == "fight" and time_money:
		# Real time, not turbo dt. Pause, hit-stop, overlays and slow-motion
		# animation frames return here without changing the remaining value.
		var time_expired := _update_time_money_timer(raw_dt, not time_money_animation_stop and wave_delay_t <= 0.0)
		_apply_time_money_music()
		if time_expired:
			_end_time_money(false, "timeout")
			queue_redraw()
			return

	invuln = maxf(0.0, invuln - dt)
	dash_cd = maxf(0.0, dash_cd - dt)
	frost_t = maxf(0.0, frost_t - dt)
	block_t = maxf(0.0, block_t - dt)
	block_hit_t = maxf(0.0, block_hit_t - dt)
	parry_t = maxf(0.0, parry_t - dt)
	heal_t = maxf(0.0, heal_t - dt)
	hero_hurt_t = maxf(0.0, hero_hurt_t - dt)
	# Easter-egg skeleton watcher: 5% chance every 5s to drink ketchup and toss empty bottle!
	if watcher_ketchup_t > 0.0:
		watcher_ketchup_t = maxf(0.0, watcher_ketchup_t - dt)
		var w_el: float = 2.6 - watcher_ketchup_t
		if w_el >= 0.85 and not watcher_gulped:
			watcher_gulped = true
			AudioManager.play_sfx("tick", 0.78)
		if w_el >= 1.65 and not watcher_tossed:
			watcher_tossed = true
			var toss_dir: float = -1.0 if px >= WATCHER_POS.x else 1.0
			watcher_bottles.append({
				"x": WATCHER_POS.x + toss_dir * 12.0,
				"y": WATCHER_POS.y - 26.0,
				"vx": toss_dir * rng.randf_range(76.0, 104.0),
				"vy": rng.randf_range(-148.0, -112.0),
				"rot": 0.0,
				"rv": toss_dir * rng.randf_range(380.0, 540.0),
				"bounced": false,
				"life": 3.4,
			})
	else:
		watcher_check_t += dt
		if watcher_check_t >= 5.0:
			watcher_check_t -= 5.0
			if rng.randf() < 0.05:
				watcher_ketchup_t = 2.6
				watcher_tossed = false
				watcher_gulped = false
				_unlock_ach("ketchup_witness")
	watcher_react_t = maxf(0.0, watcher_react_t - dt)
	if wave_event == "blood_rain" or wave_event == "storm":
		_unlock_ach("watcher_rain")
	elif wave_event == "blackout" or wave_event == "phantoms":
		_unlock_ach("watcher_void")
	var alive_wb: Array = []
	for wb in watcher_bottles:
		wb["life"] = float(wb["life"]) - dt
		wb["vy"] = float(wb["vy"]) + 620.0 * dt
		wb["x"] = float(wb["x"]) + float(wb["vx"]) * dt
		wb["y"] = float(wb["y"]) + float(wb["vy"]) * dt
		wb["rot"] = float(wb["rot"]) + float(wb["rv"]) * dt
		if float(wb["y"]) >= FLOOR_Y - 5.0:
			wb["y"] = FLOOR_Y - 5.0
			if not bool(wb["bounced"]):
				wb["bounced"] = true
				wb["vy"] = -absf(float(wb["vy"])) * 0.36
				wb["vx"] = float(wb["vx"]) * 0.56
				wb["rv"] = float(wb["rv"]) * 0.45
				wb["life"] = minf(float(wb["life"]), 1.35)
				AudioManager.play_sfx("tick", 1.35)
			else:
				wb["vy"] = 0.0
				wb["vx"] = float(wb["vx"]) * 0.85
		if float(wb["life"]) > 0.0 and float(wb["x"]) > -20.0 and float(wb["x"]) < ARENA_W + 20.0:
			alive_wb.append(wb)
	watcher_bottles = alive_wb
	if web_t > 0.0:
		web_t = maxf(0.0, web_t - dt)
		web_wiggle = lerpf(web_wiggle, 0.0, minf(1.0, dt * 16.0))
		if web_t <= 0.0:
			web_break = 0.0
			web_last_dir = 0
			web_wiggle = 0.0
			_popup(Vector2(px, py - 24.0), "СВОБОДЕН!", Color(0.75, 0.96, 1.0))
	if combo_t > 0.0:
		combo_t -= dt
		if combo_t <= 0.0:
			combo = 0
	if wave_r >= 0.0:
		wave_r += dt * 560.0
		if wave_r > 640.0:
			wave_r = -1.0

	# Smooth dynamic camera: look-ahead + crowd pullout + micro-zoom kicks!
	var nearest_dx := 0.0
	var nearest_d := 9999.0
	var live_cnt := 0
	for ce in enemies:
		if not ce["dead"]:
			live_cnt += 1
			var cd: float = absf(float(ce["x"]) - px)
			if cd < nearest_d:
				nearest_d = cd
				nearest_dx = clampf(float(ce["x"]) - px, -110.0, 110.0)
	var look_off: float = facing * 24.0 + nearest_dx * 0.22
	var target_cx: float = clampf(px + look_off, W * 0.5, ARENA_W - W * 0.5)
	cam_x = lerpf(cam_x, target_cx, minf(1.0, dt * 7.5))
	var crowd_z: float = 0.92 if live_cnt >= 6 else (0.96 if live_cnt >= 4 else 1.0)
	var target_z: float = clampf(crowd_z + cam_zoom_kick + (0.12 if fin_slow_t > 0.0 else 0.0), 0.90, 1.18)
	cam_zoom = lerpf(cam_zoom, target_z, minf(1.0, delta * 9.5))
	cam_focus = Vector2(cam_x, lerpf(H * 0.5, clampf(py - 6.0, H * 0.42, H * 0.56), 0.25 if target_z > 1.01 else 0.0))

	# Sweeping spotlight beam on Rift / Lab / Backrooms arenas
	spot_x += spot_dir * (72.0 if wave_event == "blackout" else 42.0) * dt
	if spot_x > ARENA_W - 60.0:
		spot_dir = -1.0
	elif spot_x < 60.0:
		spot_dir = 1.0

	# Blood rain drops update
	if wave_event == "blood_rain":
		for rd in rain_drops:
			rd["y"] = float(rd["y"]) + float(rd["spd"]) * dt
			rd["x"] = float(rd["x"]) - 48.0 * dt
			if float(rd["y"]) >= FLOOR_Y:
				rd["y"] = rng.randf_range(-30.0, -4.0)
				rd["x"] = rng.randf_range(0.0, ARENA_W + 40.0)
			if float(rd["x"]) < -20.0:
				rd["x"] = ARENA_W + 20.0

	# Update ice patches & Velvet web traps
	var alive_ice: Array = []
	for ip in ice_patches:
		ip["life"] = float(ip["life"]) - dt
		if float(ip["life"]) > 0.0:
			alive_ice.append(ip)
	ice_patches = alive_ice
	var alive_wt: Array = []
	for wt in web_traps:
		wt["life"] = float(wt["life"]) - dt
		if phase == "fight" and web_t <= 0.0 and absf(px - float(wt["x"])) <= float(wt["r"]) and absf(py - float(wt["y"])) <= 18.0:
			web_t = 0.85
			web_break = 0.0
			_spawn_ring(Vector2(px, py), Color(0.95, 0.90, 1.0), 30.0, 175.0, 2.4)
			AudioManager.play_sfx("tick", 0.72)
			continue
		if float(wt["life"]) > 0.0:
			alive_wt.append(wt)
	web_traps = alive_wt
	_update_barrels(dt)

	# 4-frame Sega barrel explosion animations, shock arcs, toxic clouds, storm wind, gold rush coins & ach toasts!
	var next_ba: Array = []
	for ba in barrel_anims:
		ba["t"] = float(ba["t"]) + dt
		if float(ba["t"]) < float(ba["dur"]):
			next_ba.append(ba)
	barrel_anims = next_ba
	var next_sa: Array = []
	for sa in shock_arcs:
		sa["life"] = float(sa["life"]) - dt
		if float(sa["life"]) > 0.0:
			next_sa.append(sa)
	shock_arcs = next_sa
	var next_tc: Array = []
	for tc in toxic_clouds:
		tc["life"] = float(tc["life"]) - dt
		tc["tick"] = float(tc["tick"]) - dt
		if float(tc["tick"]) <= 0.0:
			tc["tick"] = 0.72
			var tpos := Vector2(float(tc["x"]), float(tc["y"]))
			for e in enemies:
				if not e["dead"] and Vector2(float(e["x"]) - tpos.x, float(e["y"]) - tpos.y).length() <= float(tc["r"]):
					var wa := not bool(e["dead"])
					_hurt_enemy(e, 1, true)
					if wa and bool(e["dead"]):
						_unlock_ach("toxic_melt")
						run_stats["barrel_kills"] = int(run_stats["barrel_kills"]) + 1
						if int(run_stats["barrel_kills"]) >= 5:
							_unlock_ach("barrel_king")
		if float(tc["life"]) > 0.0:
			next_tc.append(tc)
	toxic_clouds = next_tc
	if wave_event == "storm":
		wind_t += dt
		if wind_t >= 2.6:
			wind_t = 0.0
			wind_dir = -wind_dir
		if phase == "fight" or phase == "sandbox":
			px = clampf(px + wind_dir * 42.0 * dt, 18.0, ARENA_W - 18.0)
			for p in projs:
				p["vx"] = float(p["vx"]) + wind_dir * 135.0 * dt
	if wave_event == "gold_rush":
		coin_cd -= dt
		if coin_cd <= 0.0 and gold_coins.size() < 6:
			coin_cd = 1.05
			gold_coins.append({"x": rng.randf_range(60.0, ARENA_W - 60.0), "y": 24.0, "vy": 0.0, "life": 8.5})
	var next_gc: Array = []
	for gc in gold_coins:
		gc["life"] = float(gc["life"]) - dt
		gc["vy"] = minf(240.0, float(gc["vy"]) + 420.0 * dt)
		gc["y"] = minf(FLOOR_Y - 8.0, float(gc["y"]) + float(gc["vy"]) * dt)
		if Vector2(px - float(gc["x"]), py - float(gc["y"])).length() < 22.0:
			score += 250
			energy = minf(100.0, energy + 8.0)
			gold_coins_got += 1
			if gold_coins_got >= 10:
				_unlock_ach("coin_10")
			_spawn_ring(Vector2(float(gc["x"]), float(gc["y"])), Color(1.0, 0.88, 0.24), 22.0, 140.0, 2.0)
			AudioManager.play_sfx("one_up", 1.4)
			continue
		var stolen := false
		for e in enemies:
			if not e["dead"] and Vector2(float(e["x"]) - float(gc["x"]), float(e["y"]) - float(gc["y"])).length() < 18.0:
				stolen = true
				break
		if not stolen and float(gc["life"]) > 0.0:
			next_gc.append(gc)
	gold_coins = next_gc
	var next_at: Array = []
	for at in ach_toasts:
		at["life"] = float(at["life"]) - delta
		if float(at["life"]) > 0.0:
			next_at.append(at)
	ach_toasts = next_at

	# Low-HP trauma vignette + BGM low-pass + looping heartbeatloop.mp3!
	var hp_rat: float = float(hp) / maxf(1.0, float(_max_hp()))
	var want_tr: float = 0.0
	if phase == "fight" and hp > 0 and hp_rat <= 0.34:
		want_tr = clampf((0.36 - hp_rat) / 0.30, 0.18, 1.0)
	trauma_a = lerpf(trauma_a, want_tr, minf(1.0, delta * 5.0))
	if bgm_lpf != null and not last_stand_active and phase == "fight" and not time_money:
		bgm_lpf.cutoff_hz = lerpf(20500.0, 880.0, trauma_a)
	if hb_player != null and hb_player.stream != null:
		if trauma_a > 0.08 and phase == "fight" and hp > 0 and not paused:
			# Constant comfortable volume; ONLY heartbeat speed rises as HP falls!
			hb_player.volume_db = -10.5
			hb_player.pitch_scale = lerpf(0.95, 1.48, clampf(trauma_a, 0.0, 1.0))
			if not hb_player.playing:
				hb_player.play()
		elif hb_player.playing:
			hb_player.stop()

	# Thematic arena ambient animations (snow, EXE blinking eyeball flowers, Backrooms light dips)
	if cur_arena == "xmas":
		for sf in snow_flakes:
			sf["y"] = float(sf["y"]) + float(sf["vy"]) * dt
			sf["x"] = float(sf["x"]) + (float(sf["vx"]) + sin(t * 1.8 + float(sf["ph"])) * 14.0) * dt
			if float(sf["y"]) > FLOOR_Y + 4.0:
				sf["y"] = -6.0
				sf["x"] = rng.randf_range(0.0, ARENA_W)
			if float(sf["x"]) < 0.0:
				sf["x"] = ARENA_W
			elif float(sf["x"]) > ARENA_W:
				sf["x"] = 0.0
	elif cur_arena == "exe":
		for ef in exe_flowers:
			if float(ef["blink_t"]) > 0.0:
				ef["blink_t"] = maxf(0.0, float(ef["blink_t"]) - dt)
			else:
				ef["blink_cd"] = float(ef["blink_cd"]) - dt
				if float(ef["blink_cd"]) <= 0.0:
					ef["blink_t"] = 0.14
					ef["blink_cd"] = rng.randf_range(2.4, 7.2)
	elif cur_arena == "backrooms":
		if backrooms_dip_t > 0.0:
			backrooms_dip_t -= dt
			var flk: float = sin(t * 58.0) * 0.5 + 0.5
			backrooms_dim = 0.28 + flk * 0.38 if backrooms_dip_t > 0.12 else backrooms_dip_t * 3.0
		else:
			backrooms_dim = maxf(0.0, backrooms_dim - dt * 4.5)
			backrooms_dip_cd -= dt
			if backrooms_dip_cd <= 0.0:
				backrooms_dip_t = rng.randf_range(0.42, 0.95)
				backrooms_dip_cd = rng.randf_range(4.2, 8.8)
				AudioManager.play_sfx("lamp_off", rng.randf_range(0.88, 1.12))

	# Track critical HP threshold (<= 25%) & periodic enemy taunts!
	if hp > 0 and hp <= int(_max_hp() * 0.25):
		low_hp_say_cd -= dt
		if not low_hp_warned or low_hp_say_cd <= 0.0:
			low_hp_warned = true
			low_hp_say_cd = rng.randf_range(6.5, 9.5)
			var living: Array = []
			for ae in enemies:
				if not ae["dead"]:
					living.append(ae)
			if not living.is_empty():
				_enemy_say(living[rng.randi() % living.size()], "hero_low", true)
	elif hp > int(_max_hp() * 0.25):
		low_hp_warned = false

	_update_hero(dt)
	_update_enemies(dt)
	_update_projectiles(dt)
	_update_capsules(dt)
	_update_gibs(dt)
	_update_popups(dt)

	if phase == "time_money_result":
		queue_redraw()
		return
	if phase == "sandbox":
		queue_redraw()
		return

	# Gradual ambush reinforcement spawns. Keep the browser cadence: one enemy
	# every 1.65 seconds, rather than releasing a batch in a single frame.
	if not ambush_queue.is_empty():
		ambush_t -= dt
		if ambush_t <= 0.0:
			ambush_t = 1.65
			var ae: Dictionary = ambush_queue.pop_front()
			enemies.append(ae)
			_spawn_ring(Vector2(ae["x"], ae["y"]), ae["sp"]["color"], 36.0, 175.0, 2.5)
			AudioManager.play_sfx("lightning", 1.1)

	var alive := 0
	for e in enemies:
		if not e["dead"]:
			alive += 1
	if wave_delay_t > 0.0:
		if _intermission_mode() == "auto":
			wave_delay_t -= dt
		if wave_delay_t <= 0.0:
			wave_delay_t = 0.0
			_materialize_wave()
	elif alive == 0 and ambush_queue.is_empty() and phase == "fight":
		if time_money:
			if wave_event == "blackout":
				_unlock_ach("blind_win")
			elif wave_event == "storm":
				_unlock_ach("storm_win")
			elif wave_event == "low_grav":
				_unlock_ach("low_grav_win")
			if hp == 1:
				_unlock_ach("one_hp_clutch")
			_end_time_money(true, "clear")
			queue_redraw()
			return
		if wave_event == "blackout":
			_unlock_ach("blind_win")
		elif wave_event == "storm":
			_unlock_ach("storm_win")
		elif wave_event == "low_grav":
			_unlock_ach("low_grav_win")
		elif wave_event == "phantoms":
			_unlock_ach("phantom_win")
		if hp == 1:
			_unlock_ach("one_hp_clutch")
		if wave_dmg_taken == 0:
			_unlock_ach("no_hit_wave")
			no_hit_streak += 1
			if no_hit_streak >= 3:
				_unlock_ach("no_hit_3")
		else:
			no_hit_streak = 0
		wave_dmg_taken = 0
		if wave_num >= 5:
			_unlock_ach("wave_5")
		if wave_num >= 10:
			_unlock_ach("wave_10")
		if wave_num >= 15:
			_unlock_ach("wave_15")
		if wave_num >= 20 and not boss_rush:
			_unlock_ach("wave_20")
		var max_w := GunsawRiftExt.BOSS_RUSH_ORDER.size() if boss_rush else TOTAL_WAVES
		if boss_rush and wave_num % 3 == 0 and wave_num < max_w and not bool(mods.get("no_heal", false)):
			hp = mini(_max_hp(), hp + 4)
			heal_t = 0.75
		if wave_num < max_w or (endless_mode and not boss_rush):
			enemies.clear()
			if wave_num + 1 >= 25 and endless_mode and not boss_rush:
				_unlock_ach("endless_25")
			if wave_num + 1 >= 30 and endless_mode and not boss_rush:
				_unlock_ach("endless_30")
			_queue_wave(wave_num + 1, 2.5)
		else:
			if boss_rush:
				_unlock_ach("boss_rush_win")
			if hard_mode and not boss_rush:
				_unlock_ach("hard_win")
			if hero_skin == "nut" and not boss_rush:
				_unlock_ach("nut_win")
			if hero_skin == "crow" and not boss_rush:
				_unlock_ach("crow_win")
			if hero_skin == "1x" and not boss_rush:
				_unlock_ach("one_x_win")
			_start_win_cutscene()
	queue_redraw()


func _update_music_fx(dt: float) -> void:
	var raw_bass := 0.0
	var raw_mid := 0.0
	var raw_high := 0.0
	var got_real := false
	if spec_inst != null:
		var freqs := [30.0, 52.0, 82.0, 125.0, 185.0, 265.0, 380.0, 540.0, 760.0, 1080.0, 1520.0, 2100.0, 2900.0, 4000.0, 5500.0, 7800.0]
		var total := 0.0
		for i in range(16):
			var f0: float = freqs[i]
			var f1: float = f0 * 1.42
			var mag: Vector2 = spec_inst.get_magnitude_for_frequency_range(f0, f1)
			# High-sensitivity logarithmic dB scaling tuned for BGM-only bus!
			var db := linear_to_db(maxf(mag.length(), 0.00001))
			var boost := 1.0 + (float(i) / 15.0) * 0.35
			var energy_v := clampf(((db + 58.0) / 34.0) * boost, 0.0, 1.0)
			energy_v = pow(energy_v, 0.85)
			total += energy_v
			if i < 4:
				raw_bass += energy_v
			elif i < 10:
				raw_mid += energy_v
			else:
				raw_high += energy_v
			var rate := 26.0 if energy_v > spec_bands[i] else 9.5
			spec_bands[i] = lerpf(spec_bands[i], energy_v, minf(1.0, dt * rate))
		got_real = total > 0.04
	if got_real:
		raw_bass /= 4.0
		raw_mid /= 6.0
		raw_high /= 6.0
	else:
		# Graceful 138 BPM rhythmic pulse fallback when muted/silent
		var bpm_phase := t * (138.0 / 60.0) * TAU
		raw_bass = 0.25 + 0.62 * pow(maxf(0.0, sin(bpm_phase * 0.5)), 3.0)
		raw_mid = 0.22 + 0.42 * (0.5 + 0.5 * sin(bpm_phase * 0.75 + 0.6))
		raw_high = 0.16 + 0.36 * (0.5 + 0.5 * sin(bpm_phase * 1.5 + 1.2))
		for i in range(16):
			var wave_v := clampf(0.16 + raw_bass * (1.0 - float(i) / 16.0) * 0.78 + absf(sin(t * 8.2 + float(i) * 0.65)) * 0.34, 0.0, 1.0)
			spec_bands[i] = lerpf(spec_bands[i], wave_v, minf(1.0, dt * 16.0))

	prev_bass = music_bass
	music_bass = lerpf(music_bass, raw_bass, minf(1.0, dt * 20.0))
	music_mid = lerpf(music_mid, raw_mid, minf(1.0, dt * 16.0))
	music_high = lerpf(music_high, raw_high, minf(1.0, dt * 18.0))
	if music_bass - prev_bass > 0.055 and music_bass > 0.24:
		beat_pulse = 1.0
		if phase == "fight" and rng.randf() < 0.32:
			_spawn_rift_bolt()
	else:
		beat_pulse = maxf(0.0, beat_pulse - dt * 3.6)

	# Time Money owns the Survival track; HP-based soundtrack switches must not
	# override its kill-driven 3→2→1 stages.
	if time_money:
		return

	# Music soundtrack switching:
	# - Nutcracker: HP < 50% (23) -> Undead Bells, else One more time
	# - Others: before Last Stand HP < 10 -> Tough It Out, after LS HP <= 10 -> Make It Count!
	if phase == "fight":
		if hero_skin == "nut":
			var want_low: bool = hp > 0 and hp < int(ceil(float(_max_hp()) * 0.5))
			if want_low and not nut_music_low:
				nut_music_low = true
				AudioManager.reset_bgm_fx()
				AudioManager.play_bgm("gg_nut_low")
				_popup(Vector2(px, py - 30.0), "UNDEAD BELLS!", Color(1.0, 0.24, 0.34))
			elif not want_low and hp > 0 and nut_music_low:
				nut_music_low = false
				AudioManager.reset_bgm_fx()
				AudioManager.play_bgm("gg_nut_main")
		elif hero_skin == "1x":
			# 1x1x1x1 keeps Hatred Incarnate even below 50% HP (no Tough It Out switch!)
			pass
		elif hp > 0 and last_stand_used and hp <= 10 and not make_it_count_started:
			make_it_count_started = true
			AudioManager.reset_bgm_fx()
			AudioManager.play_bgm("gg_make_it_count")
			_popup(Vector2(px, py - 30.0), "MAKE IT COUNT!", Color(1.0, 0.72, 0.22))
		elif hp > 0 and hp < 10 and not last_stand_used and not last_stand_active and not tough_music_started:
			tough_music_started = true
			AudioManager.play_bgm("gg_tough")
		var d_mus: float = clampf((float(_max_hp()) * 0.5 - hp_disp) / maxf(1.0, float(_max_hp()) * 0.5 - 1.0), 0.0, 1.0) if hp_disp < float(_max_hp()) * 0.5 else 0.0
		if d_mus > 0.0:
			var is_crit: bool = hp <= int(_max_hp() * 0.25)
			var hb: float = pow(maxf(0.0, sin(t * 5.2)), 8.0) + 0.55 * pow(maxf(0.0, sin(t * 5.2 - 0.58)), 10.0)
			if bgm_dist != null:
				bgm_dist.drive = clampf(d_mus * 0.22 + (hb * 0.04 if is_crit else 0.0), 0.0, 0.26)
				bgm_dist.pre_gain = d_mus * 1.4
				bgm_dist.post_gain = -d_mus * 0.9
			if bgm_lpf != null:
				var target_cut: float = lerpf(20500.0, 4600.0, d_mus) - (hb * 260.0 if is_crit else 0.0)
				if trauma_a > 0.02:
					target_cut = minf(target_cut, lerpf(20500.0, 880.0, trauma_a))
				bgm_lpf.cutoff_hz = maxf(760.0, target_cut)
			if AudioManager.bgm_player != null and not time_money:
				var wobble: float = sin(t * (2.4 + d_mus * 3.0)) * d_mus * 0.009
				AudioManager.bgm_player.pitch_scale = clampf(1.0 - d_mus * 0.055 + wobble, 0.92, 1.02)
		else:
			if bgm_dist != null:
				bgm_dist.drive = 0.0
				bgm_dist.pre_gain = 0.0
				bgm_dist.post_gain = 0.0
			if bgm_lpf != null:
				bgm_lpf.cutoff_hz = lerpf(20500.0, 880.0, trauma_a) if trauma_a > 0.02 else 20500.0
			if AudioManager.bgm_player != null:
				AudioManager.bgm_player.pitch_scale = 1.0
	else:
		if bgm_dist != null:
			bgm_dist.drive = 0.0
			bgm_dist.pre_gain = 0.0
			bgm_dist.post_gain = 0.0
		if bgm_lpf != null:
			bgm_lpf.cutoff_hz = 20500.0
		if AudioManager.bgm_player != null:
			AudioManager.bgm_player.pitch_scale = 1.0


func _update_vfx(dt: float) -> void:
	bolt_cd -= dt
	if bolt_cd <= 0.0:
		bolt_cd = rng.randf_range(0.85, 2.4)
		_spawn_rift_bolt()

	for em in embers:
		em["x"] += em["vx"] * dt + sin(t * 2.1 + em["y"] * 0.05) * 8.0 * dt
		em["y"] += em["vy"] * dt
		if em["y"] < -4.0:
			em["y"] = FLOOR_Y + 4.0
			em["x"] = rng.randf_range(0.0, ARENA_W)

	var alive_p: Array = []
	for p in particles:
		p["life"] -= dt
		p["vy"] += p["g"] * dt
		p["x"] += p["vx"] * dt
		p["y"] += p["vy"] * dt
		if p["life"] > 0.0:
			alive_p.append(p)
	particles = alive_p

	# Small flying red hero blood droplets (strictly NEVER stain floors/walls/platforms!)
	var alive_hb: Array = []
	for bd in hero_blood:
		bd["life"] = float(bd["life"]) - dt
		bd["vy"] = float(bd["vy"]) + 520.0 * dt
		var bx_n: float = float(bd["x"]) + float(bd["vx"]) * dt
		var by_n: float = float(bd["y"]) + float(bd["vy"]) * dt
		var hit_s: bool = (by_n >= FLOOR_Y) or (bx_n <= 4.0) or (bx_n >= ARENA_W - 4.0)
		if not hit_s and float(bd["vy"]) > 0.0:
			for pl in PLATS:
				if bx_n >= pl.position.x and bx_n <= pl.end.x and float(bd["y"]) <= pl.position.y and by_n >= pl.position.y:
					hit_s = true
					break
		bd["x"] = bx_n
		bd["y"] = by_n
		if float(bd["life"]) > 0.0 and not hit_s:
			alive_hb.append(bd)
	hero_blood = alive_hb

	var alive_af: Array = []
	for af in afterimages:
		af["life"] -= dt
		if af["life"] > 0.0:
			alive_af.append(af)
	afterimages = alive_af

	var alive_r: Array = []
	for r in rings:
		r["r"] += r["spd"] * dt
		if r["r"] < r["max"]:
			alive_r.append(r)
	rings = alive_r

	var alive_f: Array = []
	for fl in flashes:
		fl["life"] -= dt
		if fl["life"] > 0.0:
			alive_f.append(fl)
	flashes = alive_f

	var alive_b: Array = []
	for bl in bolts:
		bl["life"] -= dt
		if bl["life"] > 0.0:
			alive_b.append(bl)
	bolts = alive_b

	var alive_sb: Array = []
	for sb in speech_bubbles:
		sb["life"] -= dt
		sb["y"] = float(sb["y"]) - 8.0 * dt
		if sb["life"] > 0.0:
			alive_sb.append(sb)
	speech_bubbles = alive_sb

	var pending_ds: Array = []
	for ds in delayed_says:
		ds["delay"] = float(ds["delay"]) - dt
		if float(ds["delay"]) <= 0.0:
			var te = ds.get("enemy", null)
			if te != null and not bool(te.get("dead", true)):
				_enemy_say(te, String(ds["kind"]), true)
			else:
				_spawn_bubble_at(ds["x"], ds["y"], String(ds["sid"]), ds["col"], String(ds["kind"]))
		else:
			pending_ds.append(ds)
	delayed_says = pending_ds


func _update_hero(dt: float) -> void:
	var is_crow := hero_skin == "crow"
	var is_nut := hero_skin == "nut"
	var is_1x := hero_skin == "1x"
	one_x_slash_t = maxf(0.0, one_x_slash_t - dt)
	one_x_throw_t = maxf(0.0, one_x_throw_t - dt)
	one_x_eye_anim_t = maxf(0.0, one_x_eye_anim_t - dt)
	one_x_summon_t = maxf(0.0, one_x_summon_t - dt)
	one_x_mass_cd = maxf(0.0, one_x_mass_cd - dt)
	one_x_entangle_cd = maxf(0.0, one_x_entangle_cd - dt)
	one_x_eye_cd = maxf(0.0, one_x_eye_cd - dt)
	one_x_eye_t = maxf(0.0, one_x_eye_t - dt)
	# Update 1x1x1x1 Mass Infection waves, Entanglement Venomshank swords & Rotten Zombies!
	for wi in range(one_x_waves.size() - 1, -1, -1):
		var w: Dictionary = one_x_waves[wi]
		w["x"] = float(w["x"]) + float(w["vx"]) * dt
		w["life"] = float(w["life"]) - dt
		if int(t * 30.0) % 2 == 0:
			_spawn_particles(Vector2(float(w["x"]), float(w["y"]) + rng.randf_range(-10.0, 10.0)), 1, Color(0.24, 1.0, 0.38), 10.0, 40.0, -20.0, 0.22, 1.8)
		for bi in range(barrels.size() - 1, -1, -1):
			var br: Dictionary = barrels[bi]
			if not bool(br.get("dead", false)) and absf(float(br["x"]) - float(w["x"])) < 26.0 and absf(float(br["y"]) - float(w["y"])) < 28.0:
				_explode_barrel(br)
		for e in enemies:
			if e["dead"] or (w["hits"] as Array).has(e):
				continue
			if absf(float(e["x"]) - float(w["x"])) < 28.0 and absf(float(e["y"]) - float(w["y"])) < 30.0:
				(w["hits"] as Array).append(e)
				var near_b: int = 3 if absf(float(e["x"]) - px) < 95.0 else 2
				e["glitch_t"] = maxf(float(e.get("glitch_t", 0.0)), 4.2)
				e["poison_t"] = maxf(float(e.get("poison_t", 0.0)), 4.0)
				e["poison_tick"] = minf(float(e.get("poison_tick", 0.95)), 0.75)
				energy = minf(100.0, energy + 6.0)
				_hurt_enemy(e, near_b, true)
				if (w["hits"] as Array).size() >= 3:
					_unlock_ach("one_x_mass")
		if float(w["life"]) <= 0.0 or float(w["x"]) < -40.0 or float(w["x"]) > ARENA_W + 40.0:
			one_x_waves.remove_at(wi)
	for si in range(one_x_swords.size() - 1, -1, -1):
		var sw: Dictionary = one_x_swords[si]
		sw["x"] = float(sw["x"]) + float(sw["vx"]) * dt
		sw["life"] = float(sw["life"]) - dt
		var hit_s := false
		for br in barrels:
			if not bool(br.get("dead", false)) and absf(float(br["x"]) - float(sw["x"])) < 22.0 and absf(float(br["y"]) - float(sw["y"])) < 22.0:
				_explode_barrel(br)
				hit_s = true
				break
		if not hit_s:
			for e in enemies:
				if e["dead"]:
					continue
				if absf(float(e["x"]) - float(sw["x"])) < 24.0 and absf(float(e["y"]) - float(sw["y"])) < 26.0:
					e["glitch_t"] = maxf(float(e.get("glitch_t", 0.0)), 5.0)
					e["shield_t"] = 0.0
					e["hurt_t"] = 0.65
					var dx_pull: float = px - float(e["x"])
					var pull: float = signf(dx_pull) * minf(maxf(0.0, absf(dx_pull) - 28.0), 125.0)
					e["x"] = clampf(float(e["x"]) + pull, 36.0, ARENA_W - 36.0)
					_spawn_ring(Vector2(float(e["x"]), float(e["y"])), Color(0.45, 1.0, 0.55), 36.0, 220.0, 2.8)
					_popup(Vector2(float(e["x"]), float(e["y"]) - 22.0), "ENTANGLED!", Color(0.45, 1.0, 0.58))
					_hurt_enemy(e, 2, true)
					_unlock_ach("one_x_entangle")
					hit_s = true
					break
		if hit_s or float(sw["life"]) <= 0.0 or float(sw["x"]) < -30.0 or float(sw["x"]) > ARENA_W + 30.0:
			one_x_swords.remove_at(si)
	for zi in range(one_x_minions.size() - 1, -1, -1):
		var z: Dictionary = one_x_minions[zi]
		z["life"] = float(z["life"]) - dt
		z["hit_cd"] = maxf(0.0, float(z["hit_cd"]) - dt)
		z["hurt_cd"] = maxf(0.0, float(z.get("hurt_cd", 0.0)) - dt)
		z["vy"] = float(z["vy"]) + GRAVITY * dt
		z["y"] = float(z["y"]) + float(z["vy"]) * dt
		if float(z["y"]) >= FLOOR_Y - 14.0:
			z["y"] = FLOOR_Y - 14.0
			z["vy"] = 0.0
		var tgt = null
		var best_d := 9999.0
		for e in enemies:
			if e["dead"]:
				continue
			var dd := absf(float(e["x"]) - float(z["x"]))
			if dd < best_d:
				best_d = dd
				tgt = e
		if tgt != null:
			var dxz: float = float(tgt["x"]) - float(z["x"])
			z["facing"] = 1.0 if dxz >= 0.0 else -1.0
			z["x"] = clampf(float(z["x"]) + float(z["facing"]) * 124.0 * dt, 30.0, ARENA_W - 30.0)
			if absf(dxz) < 26.0 and absf(float(tgt["y"]) - float(z["y"])) < 36.0:
				if float(z["hit_cd"]) <= 0.0:
					z["hit_cd"] = 0.85
					tgt["glitch_t"] = maxf(float(tgt.get("glitch_t", 0.0)), 3.0)
					tgt["poison_t"] = maxf(float(tgt.get("poison_t", 0.0)), 3.0)
					_spawn_particles(Vector2(float(tgt["x"]), float(tgt["y"])), 6, Color(0.28, 1.0, 0.42), 25.0, 95.0, 60.0, 0.25, 1.9)
					_hurt_enemy(tgt, 1, false, true)
				if float(tgt.get("glitch_t", 0.0)) <= 0.0 and float(z["hurt_cd"]) <= 0.0:
					z["hurt_cd"] = 0.72
					z["hp"] = int(z["hp"]) - 1
					_spawn_particles(Vector2(float(z["x"]), float(z["y"])), 5, Color(0.22, 0.90, 0.34), 20.0, 75.0, 90.0, 0.22, 1.8)
		if float(z["life"]) <= 0.0 or int(z["hp"]) <= 0:
			_spawn_particles(Vector2(float(z["x"]), float(z["y"])), 8, Color(0.24, 0.90, 0.36), 25.0, 90.0, 80.0, 0.3, 2.0)
			one_x_minions.remove_at(zi)
	nut_slash_t = maxf(0.0, nut_slash_t - dt)
	nut_slash_cd = maxf(0.0, nut_slash_cd - dt)
	nut_taunt_cd = maxf(0.0, nut_taunt_cd - dt)
	var spd := (192.0 * (1.45 if one_x_eye_t > 0.0 else 1.0) if is_1x else (168.0 if is_nut else 228.0)) * (1.20 if (is_crow and last_stand_active) else 1.0)
	if frost_t > 0.0 and nut_ram_t <= 0.0:
		spd *= 0.68
	if web_t > 0.0 and nut_ram_t <= 0.0:
		spd *= 0.60
	if is_crow and last_stand_active and int(t * 20.0) % 2 == 0:
		_spawn_particles(Vector2(px + rng.randf_range(-8.0, 8.0), py + rng.randf_range(-10.0, 10.0)), 1, Color(0.95, 0.14, 0.24), 10.0, 35.0, -25.0, 0.28, 1.8)
	var inp := 0.0
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		inp += 1.0
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		inp -= 1.0
	if inp != 0.0 and dash_t <= 0.0 and kick_t <= 0.0 and nut_ram_t <= 0.0:
		facing = inp

	after_cd -= dt
	var f_held: bool = Input.is_physical_key_pressed(KEY_F)
	blocking = (not is_nut) and (not is_1x) and (f_held or block_t > 0.0) and web_t <= 0.0 and dash_t <= 0.0 and kick_t <= 0.0 and not kick_charging and hero_hurt_t <= 0.22 and hp > 0
	if nut_ram_t > 0.0:
		blocking = false
		web_t = 0.0
		frost_t = 0.0
		kick_charging = false
		kick_t = 0.0
		dash_t = 0.0
		nut_ram_t -= dt
		invuln = maxf(invuln, 0.15)
		facing = nut_ram_dir
		vx = nut_ram_dir * 365.0
		vy = minf(vy + GRAVITY * (0.48 if wave_event == "low_grav" else 1.0) * dt, 520.0)
		if after_cd <= 0.0:
			after_cd = 0.032
			_spawn_afterimage(Color(1.0, 0.16, 0.26, 0.80))
		if int(t * 28.0) % 2 == 0:
			_spawn_particles(Vector2(px + nut_ram_dir * 16.0, py), 1, Color(1.0, 0.88, 0.26), 20.0, 90.0, 60.0, 0.22, 1.9)
		if nut_ram_t <= 0.0:
			nut_ram_t = 0.0
			vx = nut_ram_dir * 90.0
	elif web_t > 0.0:
		blocking = false
		block_t = 0.0
		vx = lerpf(vx, 0.0, minf(1.0, dt * 22.0))
		vy += GRAVITY * (0.48 if wave_event == "low_grav" else 1.0) * dt
		dash_t = 0.0
		kick_t = 0.0
		kick_charging = false
	elif dash_t > 0.0:
		blocking = false
		dash_t -= dt
		vx = dash_dir * (485.0 if is_crow else 455.0)
		vy = 0.0
		if after_cd <= 0.0:
			after_cd = 0.030 if is_crow else 0.032
			_spawn_afterimage(Color(0.95, 0.16, 0.26, 0.72) if is_crow else Color(0.38, 0.96, 1.0, 0.68))
	elif kick_t > 0.0:
		blocking = false
		kick_t -= dt
		vx = kick_dir * ((495.0 if is_crow else 420.0) + float(kick_dmg - 2) * (75.0 if is_crow else 65.0))
		vy = 0.0
		if after_cd <= 0.0:
			after_cd = 0.026 if is_crow else 0.028
			_spawn_afterimage(Color(1.0, 0.16, 0.26, 0.80) if (is_crow and kick_dmg >= 4) else (Color(1.0, 0.92, 0.25, 0.78) if kick_dmg == 4 else Color(1.0, 0.34, 0.44, 0.65)))
	elif kick_charging:
		blocking = false
		kick_charge = minf(1.0, kick_charge + dt * (1.55 if is_crow else 1.15))
		if inp != 0.0:
			facing = inp
		vx = lerpf(vx, inp * spd * (0.45 if is_crow else 0.38), minf(1.0, dt * 12.0))
		vy += GRAVITY * (0.48 if wave_event == "low_grav" else 1.0) * dt
		if int(t * 24.0) % 3 == 0:
			var sc_c := Color(1.0, 0.20, 0.32) if (is_crow and kick_charge >= 0.62) else (Color(1.0, 0.94, 0.28) if kick_charge >= 0.62 else (Color(1.0, 0.62, 0.24) if kick_charge >= 0.30 else Color(1.0, 0.42, 0.50)))
			_spawn_particles(Vector2(px + rng.randf_range(-10.0, 10.0), py + rng.randf_range(-8.0, 10.0)), 1, sc_c, 25.0, 75.0, -40.0, 0.22, 1.8)
	elif blocking:
		if inp != 0.0:
			facing = inp
		vx = lerpf(vx, inp * spd * (0.52 if is_crow else 0.42), minf(1.0, dt * 14.0))
		vy += GRAVITY * (0.48 if wave_event == "low_grav" else 1.0) * dt
	elif hero_hurt_t > 0.14:
		vx = lerpf(vx, 0.0, minf(1.0, dt * 3.5))
		vy += GRAVITY * (0.48 if wave_event == "low_grav" else 1.0) * dt
	else:
		var on_ice := false
		if on_ground:
			for ip in ice_patches:
				if absf(px - float(ip["x"])) <= float(ip["w"]) * 0.5:
					on_ice = true
					break
		vx = lerpf(vx, inp * (spd * (1.26 if on_ice else 1.0)), minf(1.0, dt * (2.4 if on_ice else 15.0)))
		vy += GRAVITY * (0.48 if wave_event == "low_grav" else 1.0) * dt

	var prev_y := py
	var next_px := px + vx * dt
	if nut_ram_t > 0.0 and (next_px <= 22.0 or next_px >= ARENA_W - 22.0):
		px = clampf(next_px, 22.0, ARENA_W - 22.0)
		nut_ram_t = 0.0
		vx = -nut_ram_dir * 115.0
		vy = -125.0
		shake = 12.0
		hit_stop = 0.06
		_spawn_ring(Vector2(px, py), Color(1.0, 0.28, 0.34), 68.0, 320.0, 4.5)
		_spawn_particles(Vector2(px, py), 24, Color(1.0, 0.86, 0.32), 60.0, 260.0, 120.0, 0.45, 2.6)
		_popup(Vector2(px, py - 26.0), "БАБАХ!", Color(1.0, 0.44, 0.26))
		AudioManager.play_sfx("explosion", 1.05)
	else:
		px = clampf(next_px, 18.0, ARENA_W - 18.0)
	py += vy * dt

	prev_on_ground = on_ground
	on_ground = false
	var drop_held := Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)
	if vy >= 0.0 and not drop_held:
		for pl in PLATS:
			if px >= pl.position.x - 6.0 and px <= pl.end.x + 6.0 and prev_y + 15.0 <= pl.position.y + 8.0 and py + 15.0 >= pl.position.y:
				py = pl.position.y - 15.0
				vy = 0.0
				on_ground = true
				jumps_left = _max_jumps()
				break

	if py + 15.0 >= FLOOR_Y:
		py = FLOOR_Y - 15.0
		vy = 0.0
		on_ground = true
		jumps_left = _max_jumps()

	if on_ground and not prev_on_ground:
		_spawn_particles(Vector2(px, py + 14.0), 6, Color(0.88, 0.62, 0.85), 25.0, 85.0, 180.0, 0.25, 2.0)

	# Generous active saber slash sweep hitbox (tracks hit enemies per swing + barrels!)
	if hero_skin == "nut" and nut_slash_t > 0.0:
		for sb_b in barrels:
			if not bool(sb_b["dead"]):
				var bdx: float = float(sb_b["x"]) - px
				var bdy: float = absf(float(sb_b["y"]) - py)
				if bdx * nut_slash_dir >= -16.0 and bdx * nut_slash_dir <= 66.0 and bdy <= 44.0 and float(sb_b["flash"]) <= 0.0:
					_damage_barrel(sb_b, 2)
		for se in enemies:
			if se["dead"] or nut_slash_hits.has(se):
				continue
			var dx_s: float = float(se["x"]) - px
			var dy_s: float = absf(float(se["y"]) - py)
			if dx_s * nut_slash_dir >= -16.0 and dx_s * nut_slash_dir <= 66.0 and dy_s <= 44.0:
				nut_slash_hits.append(se)
				var was_a_ns := not bool(se["dead"])
				var s_dmg: int = 2 + (1 if (phase == "fight" and bool(mods.get("melee_only", false))) else 0)
				_hurt_enemy(se, s_dmg, false)
				if was_a_ns and bool(se["dead"]):
					nut_slash_kills += 1
					if nut_slash_kills >= 10:
						_unlock_ach("nut_slash_10")
				_add_style("saber_slash", 8.0)
				energy = minf(100.0, energy + 6.0)
				shake = maxf(shake, 3.8)
				hit_stop = maxf(hit_stop, 0.028)
				_spawn_ring(Vector2(se["x"], se["y"]), Color(1.0, 0.90, 0.34), 34.0, 230.0, 2.8)
				_spawn_particles(Vector2(se["x"], se["y"]), 10, Color(1.0, 0.94, 0.45), 45.0, 165.0, 80.0, 0.26, 2.1)
				AudioManager.play_sfx("stomp", 1.18)

	# Dropkick / Dash / Nutcracker Ram attack hitbox (enemies never slow down the Ram!)
	var atk_r := 36.0 if nut_ram_t > 0.0 else (32.0 if kick_t > 0.0 else (26.0 if dash_t > 0.0 else 0.0))
	for bb in barrels:
		if not bool(bb["dead"]) and atk_r > 0.0 and Vector2(px - float(bb["x"]), py - float(bb["y"])).length() < atk_r + 6.0:
			_damage_barrel(bb, 2)
	for e in enemies:
		if e["dead"]:
			continue
		var d := Vector2(px - e["x"], py - e["y"]).length()
		if atk_r > 0.0 and d < atk_r and e["flash"] <= 0.0:
			var m_bonus := 1 if (phase == "fight" and bool(mods.get("melee_only", false))) else 0
			var dmg := (5 if nut_ram_t > 0.0 else (kick_dmg if (kick_t > 0.0 and dash_t <= 0.0) else 1)) + m_bonus
			if bool(e.get("elite", false)) and float(e.get("shield_t", 0.0)) > 0.0 and kick_t <= 0.0 and (px - float(e["x"])) * float(e["dir"]) > 0.0:
				e["flash"] = 0.14
				_spawn_ring(Vector2(e["x"], e["y"]), Color(0.45, 0.92, 1.0), 30.0, 200.0, 2.6)
				AudioManager.play_sfx("parry", 1.45)
				continue
			_hurt_enemy(e, dmg, false)
			_add_style("dropkick" if kick_t > 0.0 else ("ram" if nut_ram_t > 0.0 else "dash"), 14.0 if kick_t > 0.0 else 9.0)
			_spawn_ring(Vector2(e["x"], e["y"]), Color(1.0, 0.22, 0.32) if nut_ram_t > 0.0 else (Color(1.0, 0.92, 0.25) if dmg >= 4 else Color(1.0, 0.84, 0.35)), 46.0 if nut_ram_t > 0.0 else (36.0 + float(dmg - 2) * 10.0), 240.0 if nut_ram_t > 0.0 else 220.0, 4.0 if nut_ram_t > 0.0 else (3.0 + float(dmg - 2) * 0.8))
			if nut_ram_t > 0.0:
				e["flash"] = 0.25
				shake = maxf(shake, 4.5)
				AudioManager.play_sfx("stomp", 0.92)
			elif kick_t > 0.0:
				invuln = maxf(invuln, 0.22)
				vy = -195.0
				vx = -kick_dir * 135.0
				kick_t = 0.0
		elif vy > 40.0 and absf(px - e["x"]) < 20.0 and py + 12.0 > e["y"] - 18.0 and py < e["y"] + 4.0 and e["flash"] <= 0.0:
			_hurt_enemy(e, 1, false)
			vy = -295.0
			jumps_left = 1


func _enemy_line_array(sid: String, kind: String) -> Array:
	var line_kind := kind
	if line_kind.begins_with("event_"):
		line_kind = line_kind.substr(6)
	var pack: Dictionary = GunsawTimeMoneyLines.LINES.get(sid, {}) if time_money else GunsawRiftLines.LINES.get(sid, {})
	var arr: Array = pack.get(line_kind, [])
	if arr.is_empty() and time_money:
		# Future categories still cannot leak ordinary combat dialogue into TM.
		arr = GunsawTimeMoneyLines.LINES.get(sid, {}).get("event", [])
	return arr


func _enemy_say(e: Dictionary, kind: String, force: bool = false) -> void:
	var is_hurt := (kind == "hurt")
	if is_hurt:
		if not force and float(e.get("hurt_say_cd", 0.0)) > 0.0:
			return
	elif not force and (float(e.get("say_cd", 0.0)) > 0.0 or speech_bubbles.size() >= 4):
		return
	var sid: String = e["id"]
	var arr: Array = _enemy_line_array(sid, kind)
	if arr.is_empty():
		return
	var prev_txt: String = String(e.get("last_txt", ""))
	var txt: String = String(arr[rng.randi() % arr.size()])
	if arr.size() > 1 and txt == prev_txt:
		txt = String(arr[(rng.randi() % (arr.size() - 1) + arr.find(prev_txt) + 1) % arr.size()])
	e["last_txt"] = txt
	if is_hurt:
		e["hurt_say_cd"] = rng.randf_range(0.95, 1.55)
	else:
		e["say_cd"] = rng.randf_range(3.2, 5.8)
	if speech_bubbles.size() >= 4:
		speech_bubbles.pop_front()
	var dur: float = 2.15 if kind in ["death", "overkill", "last_one", "last_stand"] else 1.80
	speech_bubbles.append({
		"x": float(e["x"]),
		"y": float(e["y"]) - 30.0,
		"txt": txt,
		"col": e["sp"]["color"],
		"life": dur,
		"max": dur,
		"id": sid,
	})


func _spawn_bubble_at(x: float, y: float, sid: String, col: Color, kind: String) -> void:
	var arr: Array = _enemy_line_array(sid, kind)
	if arr.is_empty():
		return
	var txt: String = String(arr[rng.randi() % arr.size()])
	if speech_bubbles.size() >= 3:
		speech_bubbles.pop_front()
	var dur: float = 2.15 if kind in ["death", "overkill", "last_one", "last_stand"] else 1.80
	speech_bubbles.append({
		"x": x,
		"y": y,
		"txt": txt,
		"col": col,
		"life": dur,
		"max": dur,
		"id": sid,
	})


func _queue_delayed_say(delay: float, x: float, y: float, sid: String, col: Color, kind: String, target_e = null) -> void:
	delayed_says.append({
		"delay": delay,
		"x": x,
		"y": y,
		"sid": sid,
		"col": col,
		"kind": kind,
		"enemy": target_e,
	})


func _lead_target(e: Dictionary, proj_spd: float) -> Vector2:
	var sid: String = e["id"]
	var epos := Vector2(float(e["x"]), float(e["y"]))
	var hpos := Vector2(px, py)
	var dist := epos.distance_to(hpos)
	var lead_k := 0.48
	if sid == "albino":
		lead_k = 0.88
	elif sid in ["milky", "baron", "roza"]:
		lead_k = 0.68
	elif sid in ["experiment", "leapy", "chik", "velvet"]:
		lead_k = 0.54
	var lt := clampf(dist / maxf(80.0, proj_spd), 0.0, 0.58) * lead_k
	var pred := Vector2(clampf(px + vx * lt, 24.0, ARENA_W - 24.0), clampf(py + vy * lt * 0.52, 42.0, FLOOR_Y - 12.0))
	var d := (pred - epos).normalized()
	if d.length() < 0.1:
		return Vector2(float(e["dir"]), 0.0)
	return d


func _trigger_time_money_wall_bounce(e: Dictionary) -> void:
	if not time_money or phase != "fight" or bool(e.get("dead", false)):
		return
	var plan := GauntletRules.time_money_wall_bounce_plan(float(e["x"]), px, GauntletRules.TIME_MONEY_WALL_MIN, GauntletRules.TIME_MONEY_WALL_MAX)
	e["wall_bounce_dir"] = float(plan["dir"])
	e["wall_bounce_target_x"] = float(plan["target_x"])
	e["wall_bounce_retreat_dir"] = float(plan.get("retreat_dir", plan["dir"]))
	e["wall_bounce_edge"] = bool(plan.get("edge_crossing", false))
	e["wall_bounce_speed"] = float(plan["speed"])
	e["wall_bounce_crossed"] = false
	e["wall_bounce_t"] = float(plan["flight_time"]) + GauntletRules.TIME_MONEY_WALL_BOUNCE_RETREAT
	e["wall_bounce_cd"] = GauntletRules.TIME_MONEY_WALL_BOUNCE_COOLDOWN
	e["vx"] = float(plan["dir"]) * float(plan["speed"])
	e["vy"] = float(plan["vy"])
	e["drop_t"] = 0.0
	e["grounded"] = false
	e["state"] = "move"
	e["st_t"] = 0.0
	_spawn_particles(Vector2(float(e["x"]), float(e["y"]) + 12.0), 8, e["sp"]["color"], 30.0, 120.0, 170.0, 0.28, 2.2)
	_spawn_ring(Vector2(float(e["x"]), float(e["y"])), e["sp"]["color"], 38.0, 210.0, 2.8)
	_enemy_say(e, "wall_bounce", true)


func _update_enemies(dt: float) -> void:
	var living_count := 0
	for le in enemies:
		if not le["dead"]:
			living_count += 1
	var alive_list: Array = []
	for e in enemies:
		e["flash"] = maxf(0.0, float(e["flash"]) - dt)
		e["jump_cd"] = maxf(0.0, float(e.get("jump_cd", 0.0)) - dt)
		e["dodge_cd"] = maxf(0.0, float(e.get("dodge_cd", 0.0)) - dt)
		e["drop_t"] = maxf(0.0, float(e.get("drop_t", 0.0)) - dt)
		# Keep the approach alive until the hero is crossed; only the short
		# retreat phase is allowed to expire normally.
		if float(e.get("wall_bounce_t", 0.0)) > 0.0 and not bool(e.get("wall_bounce_crossed", false)) and e.has("wall_bounce_target_x"):
			e["wall_bounce_t"] = maxf(0.001, float(e["wall_bounce_t"]) - dt)
		else:
			e["wall_bounce_t"] = maxf(0.0, float(e.get("wall_bounce_t", 0.0)) - dt)
		e["wall_bounce_cd"] = maxf(0.0, float(e.get("wall_bounce_cd", 0.0)) - dt)
		e["say_cd"] = maxf(0.0, float(e.get("say_cd", 0.0)) - dt)
		e["hurt_say_cd"] = maxf(0.0, float(e.get("hurt_say_cd", 0.0)) - dt)
		e["glitch_t"] = maxf(0.0, float(e.get("glitch_t", 0.0)) - dt)
		if float(e.get("poison_t", 0.0)) > 0.0:
			e["poison_t"] = maxf(0.0, float(e.get("poison_t", 0.0)) - dt)
			e["poison_tick"] = float(e.get("poison_tick", 0.9)) - dt
			if float(e["poison_tick"]) <= 0.0:
				e["poison_tick"] = 0.95
				_spawn_particles(Vector2(float(e["x"]), float(e["y"]) - 6.0), 4, Color(0.26, 1.0, 0.38), 18.0, 62.0, -40.0, 0.28, 1.9)
				_hurt_enemy(e, 1, false)
				if e["dead"]:
					alive_list.append(e)
					continue
		e["panic_t"] = maxf(0.0, float(e.get("panic_t", 0.0)) - dt)
		e["hurt_t"] = maxf(0.0, float(e.get("hurt_t", 0.0)) - dt)
		if e["dead"]:
			e["dead_t"] += dt
			e["vy"] += GRAVITY * dt
			e["y"] += e["vy"] * dt
			if e["dead_t"] < 0.72:
				alive_list.append(e)
			continue
		e["alive_t"] = float(e.get("alive_t", 0.0)) + dt
		e["shield_t"] = maxf(0.0, float(e.get("shield_t", 0.0)) - dt)
		e["elite_cd"] = maxf(0.0, float(e.get("elite_cd", 2.8)) - dt)
		e["is_panicking"] = false
		if float(e.get("freeze_t", 0.0)) > 0.0:
			e["freeze_t"] = maxf(0.0, float(e["freeze_t"]) - dt)
			e["vx"] = 0.0
			e["vy"] = float(e["vy"]) + GRAVITY * dt
			e["y"] = minf(FLOOR_Y - 14.0, float(e["y"]) + float(e["vy"]) * dt)
			alive_list.append(e)
			continue
		var sid: String = e["id"]
		var sp: Dictionary = e["sp"]
		if phase == "sandbox" and not sb_ai:
			e["vy"] = float(e["vy"]) + GRAVITY * dt
			e["y"] = minf(FLOOR_Y - 14.0, float(e["y"]) + float(e["vy"]) * dt)
			if float(e["y"]) >= FLOOR_Y - 14.0:
				e["vy"] = 0.0
				e["grounded"] = true
			alive_list.append(e)
			continue
		if living_count == 1 and pending_spawns.is_empty() and ambush_queue.is_empty() and bool(e.get("wave_multi", false)):
			if sid in GunsawRiftExt.COWARD_SPECIES:
				e["is_panicking"] = true
				e["panic_t"] = maxf(float(e["panic_t"]), 1.2)
			elif sid in GunsawRiftExt.RAGE_SPECIES:
				e["rage"] = true
			if not bool(e.get("last_one_said", false)):
				e["last_one_said"] = true
				_enemy_say(e, "last_one", true)
		elif float(e["alive_t"]) >= 15.0 and not bool(e.get("long_alive_said", false)):
			e["long_alive_said"] = true
			_enemy_say(e, "long_alive", true)
		# Milky tactical retreat & bandage healing!
		if sid == "milky" and not bool(e.get("bandaged", false)) and float(e["hp"]) <= float(e["max_hp"]) * 0.5 and float(e["hp"]) > 0:
			if float(e.get("bandage_t", 0.0)) > 0.0:
				e["bandage_t"] = float(e["bandage_t"]) - dt
				e["vx"] = lerpf(float(e["vx"]), 0.0, minf(1.0, dt * 10.0))
				if float(e["bandage_t"]) <= 0.0:
					e["bandaged"] = true
					e["hp"] = mini(int(e["max_hp"]), int(e["hp"]) + 3)
					_spawn_ring(Vector2(e["x"], e["y"]), Color(0.55, 1.0, 0.72), 34.0, 175.0, 2.4)
					AudioManager.play_sfx("one_up", 1.15)
				e["vy"] = float(e["vy"]) + GRAVITY * dt
				e["y"] = minf(FLOOR_Y - 14.0, float(e["y"]) + float(e["vy"]) * dt)
				if float(e["y"]) >= FLOOR_Y - 14.0:
					e["vy"] = 0.0
					e["grounded"] = true
				alive_list.append(e)
				continue
			elif absf(px - float(e["x"])) > 130.0:
				e["bandage_t"] = 2.0
				_spawn_particles(Vector2(e["x"], e["y"]), 6, Color(0.65, 1.0, 0.80), 20.0, 60.0, -30.0, 0.36, 1.8)
		# Elite miniboss special attacks!
		if bool(e.get("elite", false)):
			if float(e.get("laser_t", 0.0)) > 0.0:
				e["laser_t"] = float(e["laser_t"]) - dt
				e["laser_ang"] = atan2(py - float(e["y"]), px - float(e["x"]))
				if float(e["laser_t"]) <= 0.0:
					var la: float = float(e["laser_ang"])
					projs.append({"x": float(e["x"]), "y": float(e["y"]) - 4.0, "vx": cos(la) * 420.0, "vy": sin(la) * 420.0, "col": Color(1.0, 0.22, 0.28), "r": 5.2, "src": sid, "fx": "heavy", "life": 2.4, "parried": false})
					shake = maxf(shake, 5.5)
					AudioManager.play_sfx("tick", 1.55)
			elif float(e["elite_cd"]) <= 0.0:
				e["elite_cd"] = 3.6
				if sid == "baron":
					e["shield_t"] = 2.2
					_spawn_ring(Vector2(e["x"], e["y"]), Color(0.45, 0.90, 1.0), 42.0, 180.0, 3.0)
				elif sid == "albino":
					e["laser_t"] = 0.88
					e["laser_ang"] = atan2(py - float(e["y"]), px - float(e["x"]))
				elif sid == "velvet":
					web_traps.append({"x": clampf(px, 40.0, ARENA_W - 40.0), "y": FLOOR_Y - 6.0, "r": 24.0, "life": 6.5})
					_spawn_ring(Vector2(px, FLOOR_Y - 6.0), Color(0.95, 0.90, 1.0), 28.0, 140.0, 2.2)
				else:
					for ea in [-0.36, -0.18, 0.0, 0.18, 0.36]:
						var ed := _lead_target(e, 200.0)
						projs.append({"x": float(e["x"]), "y": float(e["y"]) - 4.0, "vx": ed.rotated(ea).x * 200.0, "vy": ed.rotated(ea).y * 200.0, "col": Color(1.0, 0.78, 0.28), "r": 5.0, "src": sid, "fx": "heavy", "life": 2.8, "parried": false})
					AudioManager.play_sfx("tick", 0.85)
		if kick_t > 0.0 and absf(px - float(e["x"])) < 105.0 and absf(py - float(e["y"])) < 60.0:
			e["panic_t"] = maxf(float(e["panic_t"]), 1.2)

		var sm: float = e["spd_mult"]
		var ex: float = float(e["x"])
		var ey: float = float(e["y"])
		# Slightly predict where hero is heading for movement positioning!
		var pred_px := clampf(px + vx * 0.24, 24.0, ARENA_W - 24.0)
		var dx: float = pred_px - ex
		var dist := absf(px - ex)
		e["dir"] = 1.0 if (px - ex) >= 0.0 else -1.0
		# Shield-bearers (Orange / Baron) step between hero and wounded allies!
		var protect_x := -1.0
		if sid in GunsawRiftExt.PROTECT_TANKS:
			for al in enemies:
				if al != e and not al["dead"] and String(al["id"]) in GunsawRiftExt.PROTECT_VIP and int(al["hp"]) < int(al["max_hp"]) and absf(float(al["x"]) - ex) < 165.0:
					protect_x = lerpf(float(al["x"]), px, 0.42)
					break

		if e["st_t"] > 0.0:
			e["st_t"] -= dt
			if e["st_t"] <= 0.0:
				e["state"] = "move"

		# Mark the crossing as soon as the enemy reaches the point beyond the
		# hero. The following short phase is a real retreat, not another clamp.
		if time_money and phase == "fight" and float(e.get("wall_bounce_t", 0.0)) > 0.0 and not bool(e.get("wall_bounce_crossed", false)) and e.has("wall_bounce_target_x"):
			var target_x := float(e["wall_bounce_target_x"])
			if (float(e["wall_bounce_dir"]) >= 0.0 and float(e["x"]) >= target_x) or (float(e["wall_bounce_dir"]) < 0.0 and float(e["x"]) <= target_x):
				e["wall_bounce_crossed"] = true
				e["wall_bounce_t"] = minf(float(e["wall_bounce_t"]), GauntletRules.TIME_MONEY_WALL_BOUNCE_RETREAT)
		var wall_bouncing := time_money and phase == "fight" and float(e.get("wall_bounce_t", 0.0)) > 0.0
		# Handle contact before movement/attack selection so an attack animation
		# cannot postpone the wall impact.
		if time_money and phase == "fight" and not wall_bouncing and float(e.get("wall_bounce_cd", 0.0)) <= 0.0 and (ex <= GauntletRules.TIME_MONEY_WALL_MIN + 0.01 or ex >= GauntletRules.TIME_MONEY_WALL_MAX - 0.01):
			e["x"] = GauntletRules.TIME_MONEY_WALL_MIN if ex <= GauntletRules.TIME_MONEY_WALL_MIN + 0.01 else GauntletRules.TIME_MONEY_WALL_MAX
			_trigger_time_money_wall_bounce(e)
			ex = float(e["x"])
			wall_bouncing = true
		var move_s: float = float(sp["speed"]) * sm * (1.35 if e["rage"] else 1.0)
		if time_money and phase == "fight":
			# Match the browser's Time Money movement model exactly. Ordinary
			# modes keep their original speed curve.
			move_s = float(sp["chase"]) * sm * (1.35 if e["rage"] else 0.78) * GauntletRules.TIME_MONEY_SPEED_SCALE
		var pref: float = 175.0 if sid in ["orange", "albino", "baron", "shelly", "velvet", "roza"] else 82.0
		var e_on_ice := false
		if bool(e.get("grounded", false)):
			for ip in ice_patches:
				if absf(ex - float(ip["x"])) <= float(ip["w"]) * 0.5:
					e_on_ice = true
					break
		if e["state"] == "move" or wall_bouncing:
			var target_vx := 0.0
			if wall_bouncing:
				# Approach at the planned speed, then retreat away from the hero at
				# the normal evasive speed after the crossing has been completed.
				var bounce_speed := float(e.get("wall_bounce_speed", GauntletRules.TIME_MONEY_WALL_BOUNCE_SPEED))
				var bounce_dir := float(e.get("wall_bounce_dir", 1.0))
				if bool(e.get("wall_bounce_crossed", false)):
					bounce_speed = maxf(180.0, move_s * 1.05)
					bounce_dir = float(e.get("wall_bounce_retreat_dir", -bounce_dir))
				else:
					bounce_speed = maxf(bounce_speed, GauntletRules.TIME_MONEY_WALL_BOUNCE_SPEED)
				target_vx = bounce_dir * bounce_speed
				e["vx"] = target_vx
			elif time_money and phase == "fight":
				var evasive_dir := GauntletRules.time_money_evasive_direction(ex, px, GauntletRules.TIME_MONEY_WALL_MIN, GauntletRules.TIME_MONEY_WALL_MAX)
				target_vx = evasive_dir * move_s * 1.05
			elif bool(e["is_panicking"]):
				var flee_dir: float = 1.0 if ex >= px else -1.0
				target_vx = flee_dir * move_s * 1.12
			elif protect_x >= 0.0:
				target_vx = clampf((protect_x - ex) * 3.0, -move_s * 1.15, move_s * 1.15)
			elif absf(dx) > pref + 22.0:
				target_vx = (1.0 if dx >= 0.0 else -1.0) * move_s
			elif absf(dx) < pref - 24.0:
				target_vx = (-1.0 if dx >= 0.0 else 1.0) * move_s * 0.72
			else:
				# Gentle flanking strafe so fights feel alive!
				target_vx = sin(t * 2.2 + ex * 0.03) * move_s * 0.45
			if not wall_bouncing:
				e["vx"] = lerpf(float(e["vx"]), target_vx, minf(1.0, dt * (2.0 if e_on_ice else 8.5)))
			var next_x := ex + float(e["vx"]) * dt
			var hit_left := time_money and phase == "fight" and (next_x < GauntletRules.TIME_MONEY_WALL_MIN or ex <= GauntletRules.TIME_MONEY_WALL_MIN + 0.01)
			var hit_right := time_money and phase == "fight" and (next_x > GauntletRules.TIME_MONEY_WALL_MAX or ex >= GauntletRules.TIME_MONEY_WALL_MAX - 0.01)
			if (hit_left or hit_right) and float(e.get("wall_bounce_cd", 0.0)) <= 0.0 and not wall_bouncing:
				e["x"] = GauntletRules.TIME_MONEY_WALL_MIN if hit_left else GauntletRules.TIME_MONEY_WALL_MAX
				_trigger_time_money_wall_bounce(e)
			elif time_money and phase == "fight":
				e["x"] = clampf(next_x, GauntletRules.TIME_MONEY_WALL_MIN, GauntletRules.TIME_MONEY_WALL_MAX)
			else:
				e["x"] = clampf(next_x, 24.0, ARENA_W - 24.0)
			if wall_bouncing and not bool(e.get("wall_bounce_crossed", false)) and e.has("wall_bounce_target_x"):
				var target_x := float(e["wall_bounce_target_x"])
				if (float(e["wall_bounce_dir"]) >= 0.0 and float(e["x"]) >= target_x) or (float(e["wall_bounce_dir"]) < 0.0 and float(e["x"]) <= target_x):
					e["wall_bounce_crossed"] = true
					e["wall_bounce_t"] = minf(float(e["wall_bounce_t"]), GauntletRules.TIME_MONEY_WALL_BOUNCE_RETREAT)

		var gm: float = 0.48 if (sp["trait"] == "glide" and float(e["vy"]) > 0.0) else 1.0
		e["vy"] = float(e["vy"]) + GRAVITY * gm * dt
		var prev_ey: float = ey
		e["y"] = ey + float(e["vy"]) * dt
		var grounded := false
		if float(e["vy"]) >= 0.0 and float(e["drop_t"]) <= 0.0 and not (wall_bouncing and not bool(e.get("wall_bounce_crossed", false))):
			for pl in PLATS:
				if float(e["x"]) >= pl.position.x - 4.0 and float(e["x"]) <= pl.end.x + 4.0 and prev_ey + 14.0 <= pl.position.y + 8.0 and float(e["y"]) + 14.0 >= pl.position.y:
					e["y"] = pl.position.y - 14.0
					e["vy"] = 0.0
					grounded = true
					break
		if float(e["y"]) + 14.0 >= FLOOR_Y:
			e["y"] = FLOOR_Y - 14.0
			e["vy"] = 0.0
			grounded = true
		e["grounded"] = grounded

		# Bonus physical AI: tactical jump onto platforms, drop down, & dodge hero dropkick/parry!
		if grounded and float(e.get("wall_bounce_t", 0.0)) <= 0.0:
			var tm_ai := time_money and phase == "fight"
			# 1. Dodge incoming hero dropkick/dash or nearby parried projectile!
			var threat := false
			if (kick_t > 0.0 or dash_t > 0.0) and dist < 86.0 and absf(py - float(e["y"])) < 46.0:
				var toward := (float(e["x"]) - px) * (kick_dir if kick_t > 0.0 else dash_dir)
				if toward > 0.0:
					threat = true
			if not threat:
				for pr in projs:
					if pr["parried"] and Vector2(float(pr["x"]) - float(e["x"]), float(pr["y"]) - float(e["y"])).length() < 68.0:
						threat = true
						break
			if threat and float(e["dodge_cd"]) <= 0.0 and sp["trait"] != "tank" and sp["trait"] != "armor":
				var away := GauntletRules.time_money_evasive_direction(float(e["x"]), px, 24.0, ARENA_W - 24.0) if tm_ai else (1.0 if float(e["x"]) >= px else -1.0)
				e["vy"] = -275.0 * (GauntletRules.TIME_MONEY_JUMP_SCALE if tm_ai else 1.0)
				e["vx"] = away * (205.0 if tm_ai else 165.0)
				e["dodge_cd"] = rng.randf_range(1.1, 1.9) if tm_ai else rng.randf_range(2.6, 4.2)
				e["jump_cd"] = 0.65 if tm_ai else 1.0
				_spawn_particles(Vector2(e["x"], float(e["y"]) + 12.0), 6, sp["color"], 25.0, 90.0, 180.0, 0.25, 2.0)
				if rng.randf() < 0.55:
					_enemy_say(e, "dodge")
			# 2. Smart platform climbing / dropping!
			elif float(e["jump_cd"]) <= 0.0:
				var is_sniper := sid in ["albino", "roza", "velvet", "shelly", "baron"]
				if py < float(e["y"]) - 42.0 or (is_sniper and float(e["y"]) > FLOOR_Y - 24.0 and rng.randf() < dt * 0.85):
					# Jump toward nearest platform above!
					var best_x := W * 0.5
					var best_d := 9999.0
					for pl in PLATS:
						if pl.position.y < float(e["y"]) - 12.0:
							var cx_p: float = pl.position.x + pl.size.x * 0.5
							var dp_x := absf(cx_p - float(e["x"]))
							if dp_x < best_d:
								best_d = dp_x
								best_x = cx_p
					if best_d < 220.0:
						e["vy"] = rng.randf_range(-345.0, -395.0) * (GauntletRules.TIME_MONEY_JUMP_SCALE if tm_ai else 1.0)
						e["vx"] = clampf((best_x - float(e["x"])) * 2.2, -160.0, 160.0)
						e["jump_cd"] = rng.randf_range(0.9, 1.7) if tm_ai else rng.randf_range(1.6, 3.0)
						_spawn_particles(Vector2(e["x"], float(e["y"]) + 12.0), 5, Color(0.75, 0.82, 1.0), 20.0, 75.0, 160.0, 0.24, 1.8)
				elif py > float(e["y"]) + 42.0 and float(e["y"]) < FLOOR_Y - 24.0:
					e["drop_t"] = 0.26
					e["jump_cd"] = 1.4
				elif rng.randf() < dt * (1.25 if tm_ai else 0.28):
					# Occasional agile combat hop; Time Money makes it much more frequent.
					e["vy"] = rng.randf_range(-240.0, -310.0) * (GauntletRules.TIME_MONEY_JUMP_SCALE if tm_ai else 1.0)
					e["jump_cd"] = rng.randf_range(0.8, 1.5) if tm_ai else rng.randf_range(2.2, 4.0)

		if e["tongue_t"] > 0.0:
			e["tongue_t"] -= dt
			e["tongue_len"] = sin(clampf(float(e["tongue_t"]) / 0.45, 0.0, 1.0) * PI) * 165.0
			var tang: float = float(e.get("tongue_ang", 0.0 if float(e["dir"]) >= 0.0 else PI))
			var tp0 := Vector2(float(e["x"]), float(e["y"]) - 4.0)
			var tp1 := tp0 + Vector2(cos(tang), sin(tang)) * float(e["tongue_len"])
			var seg_v := tp1 - tp0
			var seg_l2: float = maxf(1.0, seg_v.length_squared())
			var proj_t: float = clampf((Vector2(px, py) - tp0).dot(seg_v) / seg_l2, 0.0, 1.0)
			var closest := tp0 + seg_v * proj_t
			if closest.distance_to(Vector2(px, py)) < 16.0:
				_damage_hero(sid, 2, e["x"])
				e["tongue_t"] = 0.0
				e["tongue_len"] = 0.0
		else:
			e["tongue_len"] = 0.0

		# Preserve the wall-bounce arc across attack movement side effects. The
		# attack itself still runs and can fire projectiles or damage the hero.
		var bounce_attack_active := time_money and phase == "fight" and float(e.get("wall_bounce_t", 0.0)) > 0.0
		var bounce_attack_x := float(e["x"])
		var bounce_attack_vx := float(e["vx"])
		var bounce_attack_vy := float(e["vy"])

		# HARD MODE 2 Bonus Attacks (ONLY active when hard_mode == true!)
		if hard_mode and not e["dead"] and phase == "fight":
			e["kick_cd"] = float(e.get("kick_cd", 0.0)) - dt
			e["hm_volley_cd"] = float(e.get("hm_volley_cd", 4.0)) - dt
			var hdist_hm: float = absf(float(e["x"]) - px)
			var vdist_hm: float = absf(float(e["y"]) - py)
			# Bonus Attack #1: Close-range heavy knockback kick (Baron & Icke kick especially hard!)
			if hdist_hm < 38.0 and vdist_hm < 28.0 and float(e["kick_cd"]) <= 0.0 and nut_ram_t <= 0.0:
				var is_heavy_k: bool = sid in ["baron", "icke"]
				e["kick_cd"] = 2.1 if is_heavy_k else 2.8
				var kdir: float = 1.0 if px >= float(e["x"]) else -1.0
				e["dir"] = kdir
				e["state"] = "attack"
				e["st_t"] = 0.36
				_spawn_ring(Vector2(e["x"] + kdir * 14.0, e["y"]), Color(1.0, 0.32, 0.22), 34.0, 220.0, 3.0)
				_spawn_particles(Vector2(e["x"] + kdir * 16.0, e["y"]), 12, Color(1.0, 0.72, 0.24), 50.0, 175.0, 90.0, 0.28, 2.2)
				_popup(Vector2(e["x"], e["y"] - 28.0), "ОТВАЛИ!" if sid == "icke" else ("ПИНОК БАРОНА!" if sid == "baron" else "ПИНОК!"), Color(1.0, 0.42, 0.26))
				AudioManager.play_sfx("stomp", 0.72)
				_damage_hero(sid, 1, float(e["x"]))
				if invuln > 0.0 and hero_hurt_t >= 0.30:
					vx = kdir * (365.0 if is_heavy_k else 305.0)
					vy = -225.0 if is_heavy_k else -195.0
			# Bonus Attack #2: Extra 3-way fan spread (ranged) or ground shockwave (brawlers)
			elif float(e["hm_volley_cd"]) <= 0.0 and hdist_hm < 320.0:
				e["hm_volley_cd"] = rng.randf_range(3.8, 5.6)
				e["state"] = "attack"
				e["st_t"] = 0.34
				var hm_p := Vector2(float(e["x"]) + float(e["dir"]) * 12.0, float(e["y"]) - 4.0)
				if sid in ["albino", "roza", "velvet", "shelly", "orange", "crystal"]:
					var d_hm := _lead_target(e, 195.0)
					for fa in [-0.28, 0.0, 0.28]:
						projs.append({"x": hm_p.x, "y": hm_p.y, "vx": d_hm.rotated(fa).x * 195.0, "vy": d_hm.rotated(fa).y * 195.0, "col": Color(1.0, 0.24, 0.34), "r": 5.0, "src": sid, "fx": "none", "life": 2.6, "parried": false})
					_popup(Vector2(e["x"], e["y"] - 28.0), "ВЕЕР!", Color(1.0, 0.34, 0.40))
				else:
					var wdir_hm: float = 1.0 if px >= float(e["x"]) else -1.0
					projs.append({"x": hm_p.x, "y": minf(FLOOR_Y - 8.0, float(e["y"]) + 6.0), "vx": wdir_hm * 218.0, "vy": 0.0, "col": Color(1.0, 0.42, 0.16), "r": 7.2, "src": sid, "fx": "heavy", "life": 2.4, "parried": false})
					_spawn_ring(Vector2(hm_p.x, hm_p.y + 8.0), Color(1.0, 0.42, 0.18), 32.0, 190.0, 2.8)
					_popup(Vector2(e["x"], e["y"] - 28.0), "ВОЛНА!", Color(1.0, 0.56, 0.20))
				AudioManager.play_sfx("click", 0.65)

		if float(e.get("glitch_t", 0.0)) > 0.0:
			# GLITCH disables enemy attacks while active!
			e["burst"] = 0
		elif e["burst"] > 0:
			e["burst_t"] -= dt
			if e["burst_t"] <= 0.0:
				_fire_enemy(e)
				e["burst"] -= 1
				e["burst_t"] = 0.14
		else:
			e["atk_cd"] -= dt
			if e["atk_cd"] <= 0.0:
				e["state"] = "attack"
				e["st_t"] = 0.34
				e["atk_cd"] = float(sp["atk_cd"]) * rng.randf_range(0.85, 1.2) / (1.35 if e["rage"] else sm)
				var atk_mode := rng.randi() % 3
				var pmult_m: float = 1.0 + minf(0.45, float(wave_num - 1) * 0.02)
				var mpos_m := Vector2(float(e["x"]) + float(e["dir"]) * 12.0, float(e["y"]) - 4.0)
				var d_m := _lead_target(e, 190.0 * pmult_m)
				if atk_mode == 0:
					if sid == "leapy" and grounded:
						e["vy"] = -295.0
						_fire_enemy(e)
					elif sid == "chik" and grounded:
						e["vy"] = -255.0
						e["vx"] = float(e["dir"]) * 185.0
						_fire_enemy(e)
					elif sid == "crystal":
						e["tongue_t"] = 0.48
						var cdx: float = px - float(e["x"])
						var cdy: float = py - (float(e["y"]) - 4.0)
						var cdir: float = float(e["dir"])
						# Strictly clamp tongue angle inside the hemisphere Crystal is facing!
						if cdir >= 0.0:
							cdx = maxf(6.0, cdx)
							e["tongue_ang"] = clampf(atan2(cdy, cdx), -1.32, 1.32)
						else:
							cdx = minf(-6.0, cdx)
							var raw_a: float = atan2(cdy, -cdx)
							e["tongue_ang"] = PI - clampf(raw_a, -1.32, 1.32)
						AudioManager.play_sfx("click", 0.55)
					elif sid == "milky":
						_fire_enemy(e)
						e["burst"] = 2
						e["burst_t"] = 0.14
					elif sid == "dune":
						if grounded:
							e["vy"] = -225.0
						_fire_enemy(e)
						e["burst"] = 1
						e["burst_t"] = 0.16
					elif sid == "voyager":
						var side: float = -1.0 if px > ARENA_W * 0.5 else 1.0
						e["x"] = clampf(px + side * 72.0, 36.0, ARENA_W - 36.0)
						e["dir"] = 1.0 if px >= float(e["x"]) else -1.0
						_fire_enemy(e)
					else:
						_fire_enemy(e)
				else:
					# 2 brand-new randomized attacks per species!
					_spawn_muzzle(mpos_m, sp["color"], 14.0)
					if rng.randf() < 0.28:
						_enemy_say(e, "attack")
					AudioManager.play_sfx("tick", 0.78 if sid in ["orange", "baron", "shelly"] else 1.18)
					if sid == "experiment":
						if atk_mode == 1:
							if grounded:
								e["vy"] = -165.0
								e["vx"] = -float(e["dir"]) * 95.0
							for a in [-0.26, 0.0, 0.26]:
								projs.append({"x": mpos_m.x, "y": mpos_m.y, "vx": d_m.rotated(a).x * 165.0 * pmult_m, "vy": d_m.rotated(a).y * 165.0 * pmult_m, "col": sp["color"], "r": 4.2, "src": sid, "fx": "none", "life": 2.6, "parried": false})
						else:
							e["vx"] = float(e["dir"]) * 145.0
							if grounded:
								e["vy"] = -140.0
							projs.append({"x": mpos_m.x, "y": mpos_m.y + 4.0, "vx": d_m.x * 210.0 * pmult_m, "vy": d_m.y * 210.0 * pmult_m, "col": sp["color"], "r": 4.5, "src": sid, "fx": "none", "life": 2.5, "parried": false})
							e["burst"] = 1
							e["burst_t"] = 0.14
					elif sid == "albino":
						if atk_mode == 1:
							_fire_enemy(e)
							e["burst"] = 1
							e["burst_t"] = 0.12
						else:
							if grounded:
								e["vy"] = -180.0
								e["vx"] = -float(e["dir"]) * 120.0
							projs.append({"x": mpos_m.x, "y": mpos_m.y - 4.0, "vx": d_m.x * 245.0 * pmult_m, "vy": d_m.y * 245.0 * pmult_m - 60.0, "col": Color(1.0, 0.96, 0.85), "r": 4.8, "src": sid, "fx": "heavy", "life": 2.9, "parried": false})
					elif sid == "orange":
						if atk_mode == 1:
							for a in [-0.30, -0.10, 0.10, 0.30]:
								projs.append({"x": mpos_m.x, "y": mpos_m.y, "vx": d_m.rotated(a).x * 135.0 * pmult_m, "vy": d_m.rotated(a).y * 135.0 * pmult_m, "col": Color(1.0, 0.72, 0.36), "r": 5.8, "src": sid, "fx": "heavy", "life": 2.5, "parried": false})
						else:
							e["vx"] = float(e["dir"]) * 140.0
							_spawn_ring(Vector2(e["x"], e["y"] + 12.0), Color(1.0, 0.72, 0.36), 44.0, 220.0, 3.0)
							for sdir in [-1.0, 1.0]:
								projs.append({"x": float(e["x"]), "y": float(e["y"]) + 8.0, "vx": sdir * 168.0 * pmult_m, "vy": 0.0, "col": Color(1.0, 0.65, 0.25), "r": 6.4, "src": sid, "fx": "heavy", "life": 2.4, "parried": false})
					elif sid == "milky":
						if atk_mode == 1:
							for a in [-0.22, 0.0, 0.22]:
								projs.append({"x": mpos_m.x, "y": mpos_m.y, "vx": d_m.rotated(a).x * 205.0 * pmult_m, "vy": d_m.rotated(a).y * 205.0 * pmult_m, "col": Color(0.86, 0.96, 1.0), "r": 4.4, "src": sid, "fx": "none", "life": 2.8, "parried": false})
						else:
							if grounded:
								e["vy"] = -155.0
								e["vx"] = -float(e["dir"]) * 110.0
							projs.append({"x": mpos_m.x, "y": mpos_m.y, "vx": d_m.x * 165.0 * pmult_m, "vy": -115.0, "col": Color(0.75, 0.95, 1.0), "r": 5.0, "src": sid, "fx": "acid", "life": 2.8, "parried": false})
							e["burst"] = 1
							e["burst_t"] = 0.16
					elif sid == "leapy":
						if atk_mode == 1:
							e["vy"] = -345.0
							for a in [0.18, 0.55, 0.92]:
								projs.append({"x": mpos_m.x, "y": mpos_m.y, "vx": float(e["dir"]) * cos(a) * 165.0 * pmult_m, "vy": sin(a) * 175.0 * pmult_m, "col": sp["color"], "r": 4.6, "src": sid, "fx": "none", "life": 2.4, "parried": false})
						else:
							e["vx"] = float(e["dir"]) * 210.0
							if grounded:
								e["vy"] = -205.0
							for vy0 in [-32.0, 32.0]:
								projs.append({"x": mpos_m.x, "y": mpos_m.y, "vx": float(e["dir"]) * 215.0 * pmult_m, "vy": vy0, "col": sp["color"], "r": 4.6, "src": sid, "fx": "none", "life": 2.5, "parried": false})
					elif sid == "chompy":
						if atk_mode == 1:
							for vy0 in [-45.0, -105.0, -165.0]:
								projs.append({"x": mpos_m.x, "y": mpos_m.y, "vx": float(e["dir"]) * 145.0 * pmult_m, "vy": vy0, "col": Color(0.55, 0.80, 1.0), "r": 5.4, "src": sid, "fx": "acid", "life": 3.0, "parried": false})
						else:
							e["vx"] = float(e["dir"]) * 175.0
							for sdir in [-1.0, 1.0]:
								projs.append({"x": float(e["x"]), "y": float(e["y"]) + 8.0, "vx": sdir * 155.0 * pmult_m, "vy": -15.0, "col": Color(0.52, 0.78, 1.0), "r": 5.8, "src": sid, "fx": "none", "life": 2.4, "parried": false})
					elif sid == "roza":
						if atk_mode == 1:
							for a in [-0.20, 0.0, 0.20]:
								projs.append({"x": mpos_m.x, "y": mpos_m.y, "vx": d_m.rotated(a).x * 175.0 * pmult_m, "vy": d_m.rotated(a).y * 175.0 * pmult_m, "col": Color(0.58, 0.96, 1.0), "r": 4.8, "src": sid, "fx": "frost", "life": 2.8, "parried": false})
						else:
							for offx in [-24.0, 24.0]:
								projs.append({"x": clampf(px + offx, 20.0, ARENA_W - 20.0), "y": 42.0, "vx": 0.0, "vy": 135.0 * pmult_m, "col": Color(0.72, 0.98, 1.0), "r": 5.5, "src": sid, "fx": "frost", "life": 2.8, "parried": false})
					elif sid == "voyager":
						if atk_mode == 1:
							e["vx"] = float(e["dir"]) * 220.0
							for oy in [-8.0, 6.0]:
								projs.append({"x": mpos_m.x, "y": mpos_m.y + oy, "vx": float(e["dir"]) * 245.0 * pmult_m, "vy": 0.0, "col": Color(0.92, 0.36, 0.90), "r": 4.4, "src": sid, "fx": "heavy", "life": 2.4, "parried": false})
						else:
							var vside: float = 1.0 if px > float(e["x"]) else -1.0
							e["x"] = clampf(px + vside * 66.0, 36.0, ARENA_W - 36.0)
							e["dir"] = 1.0 if px >= float(e["x"]) else -1.0
							var vd_m := _lead_target(e, 235.0 * pmult_m)
							for a in [-0.14, 0.14]:
								projs.append({"x": float(e["x"]), "y": float(e["y"]) - 4.0, "vx": vd_m.rotated(a).x * 225.0 * pmult_m, "vy": vd_m.rotated(a).y * 225.0 * pmult_m, "col": Color(0.88, 0.34, 0.78), "r": 4.8, "src": sid, "fx": "none", "life": 2.4, "parried": false})
					elif sid == "baron":
						if atk_mode == 1:
							_spawn_ring(Vector2(e["x"], e["y"] + 12.0), Color(0.95, 0.28, 0.24), 56.0, 260.0, 4.0)
							for sdir in [-1.0, 1.0]:
								projs.append({"x": float(e["x"]), "y": float(e["y"]) + 6.0, "vx": sdir * 185.0 * pmult_m, "vy": 0.0, "col": Color(1.0, 0.32, 0.26), "r": 7.0, "src": sid, "fx": "heavy", "life": 2.8, "parried": false})
						else:
							for a in [-0.28, -0.10, 0.10, 0.28]:
								projs.append({"x": mpos_m.x, "y": mpos_m.y - 4.0, "vx": d_m.rotated(a).x * 195.0 * pmult_m, "vy": d_m.rotated(a).y * 195.0 * pmult_m - 20.0, "col": Color(1.0, 0.78, 0.28), "r": 5.2, "src": sid, "fx": "heavy", "life": 3.0, "parried": false})
					elif sid == "chik":
						if atk_mode == 1:
							e["vy"] = -275.0
							e["vx"] = float(e["dir"]) * 145.0
							for a in [-0.18, 0.12, 0.42]:
								projs.append({"x": mpos_m.x, "y": mpos_m.y, "vx": float(e["dir"]) * cos(a) * 195.0 * pmult_m, "vy": sin(a) * 195.0 * pmult_m, "col": sp["color"], "r": 4.2, "src": sid, "fx": "none", "life": 2.6, "parried": false})
						else:
							e["vy"] = -195.0
							e["vx"] = -float(e["dir"]) * 130.0
							_fire_enemy(e)
							e["burst"] = 2
							e["burst_t"] = 0.11
					elif sid == "crystal":
						if atk_mode == 1:
							for a in [-0.22, 0.0, 0.22]:
								projs.append({"x": mpos_m.x, "y": mpos_m.y, "vx": d_m.rotated(a).x * 195.0 * pmult_m, "vy": d_m.rotated(a).y * 195.0 * pmult_m, "col": Color(0.45, 1.0, 0.62), "r": 5.0, "src": sid, "fx": "none", "life": 2.8, "parried": false})
						else:
							e["vx"] = -float(e["dir"]) * 115.0
							projs.append({"x": mpos_m.x, "y": mpos_m.y, "vx": d_m.x * 155.0 * pmult_m, "vy": d_m.y * 155.0 * pmult_m, "col": Color(0.55, 1.0, 0.72), "r": 7.6, "src": sid, "fx": "heavy", "life": 3.0, "parried": false})
					elif sid == "velvet":
						if atk_mode == 1:
							for a in [-0.28, 0.0, 0.28]:
								projs.append({"x": mpos_m.x, "y": mpos_m.y, "vx": d_m.rotated(a).x * 152.0 * pmult_m, "vy": d_m.rotated(a).y * 152.0 * pmult_m, "col": Color(0.95, 0.97, 1.0), "r": 5.2, "src": sid, "fx": "web", "life": 2.9, "parried": false})
						else:
							e["vy"] = -235.0
							e["vx"] = float(e["dir"]) * 165.0
							projs.append({"x": float(e["x"]), "y": float(e["y"]), "vx": 0.0, "vy": 65.0, "col": Color(0.96, 0.92, 1.0), "r": 7.2, "src": sid, "fx": "web", "life": 2.8, "parried": false})
					elif sid == "icke":
						if atk_mode == 1:
							e["vy"] = -215.0
							e["vx"] = float(e["dir"]) * (255.0 if e["rage"] else 205.0)
							projs.append({"x": mpos_m.x, "y": mpos_m.y, "vx": float(e["dir"]) * 240.0 * pmult_m, "vy": 0.0, "col": Color(1.0, 0.45, 0.34), "r": 6.0, "src": sid, "fx": "heavy", "life": 2.0, "parried": false})
						else:
							if grounded:
								e["vy"] = -255.0
							for oy in [-8.0, 6.0]:
								projs.append({"x": mpos_m.x, "y": mpos_m.y + oy, "vx": d_m.x * 215.0 * pmult_m, "vy": d_m.y * 215.0 * pmult_m, "col": Color(1.0, 0.56, 0.42), "r": 5.0, "src": sid, "fx": "none", "life": 2.3, "parried": false})
					elif sid == "shelly":
						if atk_mode == 1:
							_spawn_ring(Vector2(e["x"], e["y"]), Color(0.74, 1.0, 0.0), 50.0, 220.0, 3.5)
							for vec in [Vector2(-1, 0), Vector2(1, 0), Vector2(-0.7, -0.7), Vector2(0.7, -0.7)]:
								projs.append({"x": float(e["x"]), "y": float(e["y"]), "vx": vec.x * 165.0 * pmult_m, "vy": vec.y * 165.0 * pmult_m, "col": Color(0.74, 1.0, 0.0), "r": 5.6, "src": sid, "fx": "heavy", "life": 2.6, "parried": false})
						else:
							for spd_off in [0.75, 1.0, 1.25]:
								projs.append({"x": mpos_m.x, "y": mpos_m.y, "vx": float(e["dir"]) * 125.0 * spd_off * pmult_m, "vy": -145.0, "col": Color(0.74, 1.0, 0.0), "r": 5.4, "src": sid, "fx": "acid", "life": 3.0, "parried": false})
					elif sid == "dune":
						if atk_mode == 1:
							e["vx"] = float(e["dir"]) * 235.0
							for oy in [-4.0, 5.0]:
								projs.append({"x": mpos_m.x, "y": mpos_m.y + oy, "vx": float(e["dir"]) * 205.0 * pmult_m, "vy": oy * 4.0, "col": sp["color"], "r": 4.8, "src": sid, "fx": "none", "life": 2.4, "parried": false})
						else:
							if grounded:
								e["vy"] = -235.0
							e["vx"] = float(e["dir"]) * 145.0
							for a in [-0.25, 0.0, 0.25]:
								projs.append({"x": mpos_m.x, "y": mpos_m.y, "vx": d_m.rotated(a).x * 175.0 * pmult_m, "vy": d_m.rotated(a).y * 175.0 * pmult_m, "col": sp["color"], "r": 4.6, "src": sid, "fx": "none", "life": 2.3, "parried": false})

		if bounce_attack_active and phase == "fight" and float(e.get("wall_bounce_t", 0.0)) > 0.0:
			e["x"] = bounce_attack_x
			e["vx"] = bounce_attack_vx
			e["vy"] = bounce_attack_vy

		if Vector2(px - float(e["x"]), py - float(e["y"])).length() < 20.0 and dash_t <= 0.0 and kick_t <= 0.0 and vy <= 40.0:
			if blocking:
				var away_b: float = 1.0 if px >= float(e["x"]) else -1.0
				vx = away_b * 225.0
				vy = -125.0
				e["vx"] = -away_b * 245.0
				e["vy"] = -135.0
				e["hurt_t"] = 0.22
				e["flash"] = 0.12
				block_hit_t = 0.28
				invuln = maxf(invuln, 0.24)
				energy = minf(100.0, energy + 6.0)
				hit_stop = maxf(hit_stop, 0.032)
				shake = maxf(shake, 3.5)
				var mid_b := Vector2((px + float(e["x"])) * 0.5, (py + float(e["y"])) * 0.5)
				_spawn_ring(mid_b, Color(0.55, 0.96, 1.0, 0.92), 34.0, 210.0, 2.8)
				_spawn_particles(mid_b, 12, Color(0.72, 0.98, 1.0), 55.0, 175.0, 90.0, 0.28, 2.2)
				_popup(Vector2(px, py - 24.0), "ОТТОЛКНУЛ!", Color(0.55, 0.98, 1.0))
				AudioManager.play_sfx("parry", 1.22)
			elif float(e.get("glitch_t", 0.0)) <= 0.0 and not (time_money and phase == "fight" and float(e.get("wall_bounce_t", 0.0)) > 0.0 and not bool(e.get("wall_bounce_crossed", false))):
				_damage_hero(sid, 2 if sp["trait"] == "rage" else 1, e["x"])

		alive_list.append(e)
	enemies = alive_list


func _fire_enemy(e: Dictionary) -> void:
	var sid: String = e["id"]
	var sp: Dictionary = e["sp"]
	var pmult: float = 1.0 + minf(0.45, float(wave_num - 1) * 0.02)
	var base_spd: float = 265.0 if sid == "albino" else (148.0 if sid == "orange" else (155.0 if sid == "velvet" else (142.0 if sid == "shelly" else 195.0)))
	var d := _lead_target(e, base_spd * pmult)
	if wave_event == "blood_rain":
		d = d.rotated(rng.randf_range(-0.14, 0.14))
	if bool(e.get("is_panicking", false)):
		d = d.rotated(rng.randf_range(-0.30, 0.30))
	var mpos := Vector2(float(e["x"]) + float(e["dir"]) * 12.0, float(e["y"]) - 4.0)
	_spawn_muzzle(mpos, sp["color"], 16.0 if sid in ["orange", "baron"] else 11.0)
	_spawn_particles(mpos, 4, Color(1.0, 0.90, 0.55), 30.0, 95.0, 260.0, 0.28, 1.8)
	if rng.randf() < 0.26:
		_enemy_say(e, "attack")

	if sid == "baron":
		for a in [-0.30, -0.15, 0.0, 0.15, 0.30]:
			var spd_b := 185.0 * pmult
			projs.append({"x": mpos.x, "y": mpos.y, "vx": d.rotated(a).x * spd_b, "vy": d.rotated(a).y * spd_b, "col": sp["color"], "r": 5.2, "src": sid, "fx": "fire", "life": 3.2, "parried": false})
	elif sid == "orange":
		var spd_o := 148.0 * pmult
		for a in [-0.14, 0.14]:
			projs.append({"x": mpos.x, "y": mpos.y, "vx": d.rotated(a).x * spd_o, "vy": d.rotated(a).y * spd_o, "col": Color(1.0, 0.72, 0.36), "r": 7.0, "src": sid, "fx": "heavy", "life": 3.2, "parried": false})
	elif sid == "albino":
		var spd_a := 265.0 * pmult
		projs.append({"x": mpos.x, "y": mpos.y, "vx": d.x * spd_a, "vy": d.y * spd_a, "col": Color(1.0, 0.96, 0.85), "r": 4.4, "src": sid, "fx": "heavy", "life": 3.0, "parried": false})
	elif sid == "roza":
		var spd_r := 185.0 * pmult
		projs.append({"x": mpos.x, "y": mpos.y, "vx": d.x * spd_r, "vy": d.y * spd_r, "col": Color(0.58, 0.96, 1.0), "r": 5.8, "src": sid, "fx": "frost", "life": 3.2, "parried": false})
	elif sid == "velvet":
		var spd_v := 155.0 * pmult
		projs.append({"x": mpos.x, "y": mpos.y, "vx": d.x * spd_v, "vy": d.y * spd_v, "col": Color(0.95, 0.97, 1.0), "r": 6.4, "src": sid, "fx": "web", "life": 3.2, "parried": false})
	elif sid == "shelly":
		var spd_s := 142.0 * pmult
		projs.append({"x": mpos.x, "y": mpos.y, "vx": d.x * spd_s, "vy": d.y * spd_s - 95.0, "col": Color(0.74, 1.0, 0.0), "r": 6.2, "src": sid, "fx": "acid", "life": 3.4, "parried": false})
	elif sid == "icke":
		var spd_i := 225.0 * pmult
		projs.append({"x": mpos.x, "y": mpos.y, "vx": d.x * spd_i, "vy": d.y * spd_i, "col": Color(1.0, 0.45, 0.34), "r": 5.6, "src": sid, "fx": "heavy", "life": 2.6, "parried": false})
	else:
		var spd_d := 195.0 * pmult
		projs.append({"x": mpos.x, "y": mpos.y, "vx": d.x * spd_d, "vy": d.y * spd_d, "col": sp["color"], "r": 4.8, "src": sid, "fx": "none", "life": 3.0, "parried": false})
	AudioManager.play_sfx("tick", 0.72 if sid in ["orange", "baron"] else (1.35 if sid == "albino" else 1.05))


func _update_projectiles(dt: float) -> void:
	var alive: Array = []
	for p in projs:
		p["life"] -= dt
		if p["fx"] == "acid":
			p["vy"] += 260.0 * dt
		p["x"] += p["vx"] * dt
		p["y"] += p["vy"] * dt
		if p["life"] <= 0.0 or p["x"] < -20.0 or p["x"] > ARENA_W + 20.0 or p["y"] > FLOOR_Y + 6.0:
			if p["y"] >= FLOOR_Y and p["fx"] == "frost":
				ice_patches.append({"x": clampf(float(p["x"]), 34.0, ARENA_W - 34.0), "w": 66.0, "life": 9.0})
				if ice_patches.size() > 7:
					ice_patches.pop_front()
			elif p["y"] >= FLOOR_Y and p["fx"] == "acid":
				_spawn_particles(Vector2(p["x"], FLOOR_Y), 8, Color(0.74, 1.0, 0.0), 30.0, 100.0, 200.0, 0.35, 2.2)
			continue
		var hit_brl := false
		for bb in barrels:
			if not bool(bb["dead"]) and Vector2(float(p["x"]) - float(bb["x"]), float(p["y"]) - float(bb["y"])).length() < float(p["r"]) + 13.0:
				_damage_barrel(bb, 2 if bool(p["parried"]) else 1)
				hit_brl = true
				break
		if hit_brl:
			continue
		# Enemy projectiles can hit & be blocked by 1x1x1x1 Rotten Zombies!
		if not bool(p["parried"]) and not one_x_minions.is_empty():
			var hit_z := false
			for z_i in range(one_x_minions.size() - 1, -1, -1):
				var zm: Dictionary = one_x_minions[z_i]
				if absf(float(p["x"]) - float(zm["x"])) < float(p["r"]) + 13.0 and absf(float(p["y"]) - float(zm["y"])) < float(p["r"]) + 16.0:
					zm["hp"] = int(zm["hp"]) - 1
					zm["hurt_cd"] = 0.25
					_spawn_particles(Vector2(float(zm["x"]), float(zm["y"])), 6, Color(0.28, 1.0, 0.42), 25.0, 90.0, 80.0, 0.24, 1.9)
					AudioManager.play_sfx("stomp", 0.92)
					if int(zm["hp"]) <= 0:
						one_x_minions.remove_at(z_i)
					hit_z = true
					break
			if hit_z:
				continue

		if p["parried"]:
			var hit_e := false
			for e in enemies:
				if not e["dead"] and Vector2(p["x"] - e["x"], p["y"] - e["y"]).length() < 18.0:
					_hurt_enemy(e, 3, false)
					_spawn_ring(Vector2(e["x"], e["y"]), Color(0.45, 0.96, 1.0), 42.0, 240.0, 3.5)
					hit_e = true
					break
			if hit_e:
				continue
		else:
			var dp := Vector2(p["x"] - px, p["y"] - py).length()
			if hero_skin == "nut" and (nut_slash_t > 0.0 or nut_ram_t > 0.0):
				var pdx: float = float(p["x"]) - px
				var pdy: float = absf(float(p["y"]) - py)
				var s_hit: bool = (nut_slash_t > 0.0 and pdx * nut_slash_dir >= -16.0 and pdx * nut_slash_dir <= 70.0 and pdy <= 46.0)
				var r_hit: bool = (nut_ram_t > 0.0 and dp < float(p["r"]) + 40.0)
				if s_hit or r_hit:
					energy = minf(100.0, energy + 4.0)
					if s_hit:
						run_stats["saber_slices"] = int(run_stats["saber_slices"]) + 1
						_add_style("saber_slice", 11.0)
					_spawn_ring(Vector2(p["x"], p["y"]), Color(1.0, 0.90, 0.34), 24.0, 210.0, 2.4)
					_spawn_particles(Vector2(p["x"], p["y"]), 10, Color(1.0, 0.94, 0.45), 55.0, 175.0, 70.0, 0.24, 2.0)
					_spawn_particles(Vector2(p["x"], p["y"]), 5, Color(1.0, 0.24, 0.36), 40.0, 130.0, 60.0, 0.22, 1.8)
					_popup(Vector2(p["x"], p["y"] - 10.0), "РАЗРЕЗАЛ!", Color(1.0, 0.92, 0.42))
					AudioManager.play_sfx("tick", 1.55)
					continue
			if dp < p["r"] + 18.0 and kick_t > 0.0:
				energy = minf(100.0, energy + 6.0)
				_spawn_ring(Vector2(p["x"], p["y"]), Color(1.0, 0.88, 0.28), 22.0, 190.0, 2.2)
				_spawn_particles(Vector2(p["x"], p["y"]), 8, Color(1.0, 0.65, 0.25), 50.0, 155.0, 90.0, 0.24, 2.2)
				_popup(Vector2(p["x"], p["y"] - 10.0), "BREAK!", Color(1.0, 0.86, 0.34))
				AudioManager.play_sfx("tick", 1.48)
				continue
			if dp < p["r"] + 16.0 and dash_t > 0.0 and hero_skin != "nut":
				p["parried"] = true
				parry_t = 0.28
				p["vx"] = -p["vx"] * 1.65
				p["vy"] = -p["vy"] * 1.65
				p["col"] = Color(0.45, 0.96, 1.0)
				energy = minf(100.0, energy + 24.0)
				hit_stop = 0.05
				shake = 5.5
				flash_a = 0.22
				flash_col = Color(0.45, 0.96, 1.0)
				_spawn_ring(Vector2(p["x"], p["y"]), Color(1.0, 0.22, 0.32) if hero_skin == "crow" else Color(0.45, 0.96, 1.0), 44.0, 250.0, 3.5)
				_spawn_particles(Vector2(p["x"], p["y"]), 14, Color(1.0, 0.28, 0.38) if hero_skin == "crow" else Color(0.55, 0.98, 1.0), 60.0, 190.0, 90.0, 0.35, 2.4)
				_popup(Vector2(px, py - 24.0), "КРОВОПЕРО!" if hero_skin == "crow" else "PARRY!", Color(1.0, 0.26, 0.36) if hero_skin == "crow" else Color(0.45, 0.98, 1.0))
				if hero_skin == "crow":
					var near_e = null
					var near_d := 99999.0
					for ce in enemies:
						if not ce["dead"]:
							var cd := absf(float(ce["x"]) - px) + absf(float(ce["y"]) - py)
							if cd < near_d:
								near_d = cd
								near_e = ce
					if near_e != null:
						_hurt_enemy(near_e, 1, false)
						_spawn_ring(Vector2(near_e["x"], near_e["y"]), Color(1.0, 0.22, 0.32), 28.0, 180.0, 2.6)
				AudioManager.play_sfx("parry", 0.95 if hero_skin == "crow" else 1.1)
			elif dp < p["r"] + 12.0 and blocking and ((float(p["x"]) - px) * facing >= -5.0 and float(p["vx"]) * facing <= 10.0):
				_handle_hero_block(float(p["x"]), Vector2(p["x"], p["y"]))
				continue
			elif dp < p["r"] + 10.0:
				if hero_skin == "nut" and invuln <= 0.0 and nut_ram_t <= 0.0 and rng.randf() < 0.15:
					p["parried"] = true
					p["vx"] = -p["vx"] * 1.65
					p["vy"] = -p["vy"] * 1.65
					p["col"] = Color(1.0, 0.84, 0.26)
					_spawn_ring(Vector2(p["x"], p["y"]), Color(1.0, 0.84, 0.26), 36.0, 230.0, 3.2)
					_spawn_particles(Vector2(p["x"], p["y"]), 10, Color(1.0, 0.30, 0.36), 45.0, 155.0, 80.0, 0.28, 2.1)
					_popup(Vector2(px, py - 26.0), "ОТРАЖЕНИЕ!", Color(1.0, 0.88, 0.28))
					AudioManager.play_sfx("parry", 1.25)
					invuln = maxf(invuln, 0.25)
					alive.append(p)
					continue
				var was_back: bool = blocking
				var dmg := 2 if p["fx"] == "heavy" else 1
				if was_back:
					_popup(Vector2(px, py - 34.0), "В СПИНУ!", Color(1.0, 0.42, 0.46))
				if p["fx"] == "frost":
					frost_t = 2.6
					_popup(Vector2(px, py - 26.0), "ЗАМОРОЗКА!", Color(0.65, 0.96, 1.0))
				elif p["fx"] == "web":
					web_t = 4.6
					web_break = 0.0
					web_last_dir = 0
					web_wiggle = 0.0
					dash_t = 0.0
					kick_t = 0.0
					kick_charging = false
					kick_charge = 0.0
					vx = 0.0
					_popup(Vector2(px, py - 28.0), "ЗАПУТАН! ← →", Color(0.95, 0.97, 1.0))
				_spawn_particles(Vector2(p["x"], p["y"]), 10, p["col"], 40.0, 145.0, 160.0, 0.32, 2.4)
				_damage_hero(p["src"], dmg, p["x"])
				continue
		alive.append(p)
	projs = alive


func _update_capsules(dt: float) -> void:
	var alive: Array = []
	for c in capsules:
		c["life"] -= dt
		c["vy"] += GRAVITY * 0.65 * dt
		c["y"] = minf(FLOOR_Y - 8.0, c["y"] + c["vy"] * dt)
		if Vector2(c["x"] - px, c["y"] - py).length() < 22.0:
			hp = mini(_max_hp(), hp + 3)
			heal_t = maxf(heal_t, 0.85)
			energy = minf(100.0, energy + 28.0)
			_spawn_ring(Vector2(c["x"], c["y"]), Color(0.35, 0.92, 1.0), 34.0, 180.0, 2.5)
			_spawn_particles(Vector2(c["x"], c["y"]), 14, Color(0.45, 0.96, 1.0), 40.0, 140.0, 60.0, 0.42, 2.2)
			_popup(Vector2(c["x"], c["y"] - 18.0), "+3 HP  +EN", Color(0.4, 0.95, 1.0))
			AudioManager.play_sfx("one_up", 1.25)
			var heal_live: Array = []
			for he in enemies:
				if not he["dead"]:
					heal_live.append(he)
			if not heal_live.is_empty():
				_enemy_say(heal_live[rng.randi() % heal_live.size()], "hero_heal", true)
			continue
		if c["life"] > 0.0:
			var e_stole := false
			if hard_mode:
				for he in enemies:
					if not he["dead"] and int(he["hp"]) < int(he["max_hp"]) and Vector2(c["x"] - he["x"], c["y"] - he["y"]).length() < 22.0:
						he["hp"] = mini(int(he["max_hp"]), int(he["hp"]) + 2)
						_spawn_ring(Vector2(c["x"], c["y"]), Color(1.0, 0.34, 0.42), 30.0, 170.0, 2.5)
						_popup(Vector2(he["x"], he["y"] - 26.0), "ВРАГ +2 HP!", Color(1.0, 0.42, 0.48))
						AudioManager.play_sfx("one_up", 0.78)
						e_stole = true
						break
			if not e_stole:
				alive.append(c)
	capsules = alive
	var alive_gifts: Array = []
	for g in nut_gifts:
		g["life"] -= dt
		g["vy"] += GRAVITY * 0.65 * dt
		g["y"] = minf(FLOOR_Y - 8.0, g["y"] + g["vy"] * dt)
		if Vector2(g["x"] - px, g["y"] - py).length() < 24.0:
			hp = mini(_max_hp(), hp + 1)
			heal_t = maxf(heal_t, 0.90)
			energy = minf(100.0, energy + 15.0)
			_spawn_ring(Vector2(g["x"], g["y"]), Color(1.0, 0.86, 0.22), 38.0, 195.0, 2.8)
			_spawn_particles(Vector2(g["x"], g["y"]), 14, Color(1.0, 0.24, 0.34), 45.0, 150.0, 65.0, 0.45, 2.2)
			_popup(Vector2(g["x"], g["y"] - 20.0), "ПОДАРОК! +1 HP", Color(1.0, 0.88, 0.28))
			AudioManager.play_sfx("one_up", 1.32)
		elif g["life"] > 0.0:
			var g_stole := false
			if hard_mode:
				for he in enemies:
					if not he["dead"] and int(he["hp"]) < int(he["max_hp"]) and Vector2(g["x"] - he["x"], g["y"] - he["y"]).length() < 22.0:
						he["hp"] = mini(int(he["max_hp"]), int(he["hp"]) + 2)
						_spawn_ring(Vector2(g["x"], g["y"]), Color(1.0, 0.38, 0.28), 32.0, 180.0, 2.5)
						_popup(Vector2(he["x"], he["y"] - 26.0), "УКРАЛ ПОДАРОК!", Color(1.0, 0.56, 0.26))
						AudioManager.play_sfx("one_up", 0.72)
						g_stole = true
						break
			if not g_stole:
				alive_gifts.append(g)
	nut_gifts = alive_gifts


func _update_popups(dt: float) -> void:
	var alive: Array = []
	for pp in popups:
		pp["life"] -= dt
		pp["y"] -= 28.0 * dt
		if pp["life"] > 0.0:
			alive.append(pp)
	popups = alive


func _add_yellow_stain(x: float, y: float, w: float, min_x: float = 0.0, max_x: float = ARENA_W) -> void:
	if yellow_stains.size() >= 200:
		yellow_stains.remove_at(0)
	var sw := clampf(w, 4.0, 24.0)
	var sx := clampf(x - sw * 0.5, min_x, maxf(min_x, max_x - sw))
	var pal := [Color(1.0, 0.88, 0.16), Color(0.95, 0.72, 0.0), Color(1.0, 0.95, 0.42), Color(0.82, 0.56, 0.0)]
	yellow_stains.append({
		"x": sx,
		"y": y,
		"w": sw,
		"h": rng.randf_range(2.2, 4.5),
		"col": pal[rng.randi() % pal.size()],
		"life": rng.randf_range(26.0, 38.0),
	})


func _spawn_yellow_gibs(pos: Vector2) -> void:
	var pal := [
		Color(1.0, 0.95, 0.46),
		Color(1.0, 0.86, 0.18),
		Color(0.96, 0.72, 0.0),
		Color(0.86, 0.58, 0.0),
		Color(0.60, 0.38, 0.0),
	]
	# Stylized organ burst inspired by Gunsaw Character Organs (kidney renders BEHIND!)
	var organ_plan: Array = [
		"kidney", "kidney", "brain", "heart", "lungs",
		"liver", "spleen", "intestine", "stomach", "rib", "skull_chip",
		"gore", "gore", "gore", "bone", "bone",
	]
	for i in range(organ_plan.size()):
		if gibs.size() >= 160:
			gibs.remove_at(0)
		var gkind: String = String(organ_plan[i])
		var ang := rng.randf_range(-PI * 0.96, -0.04) if i < 11 else rng.randf_range(0.0, TAU)
		var spd := rng.randf_range(95.0, 275.0)
		var gw: float = 7.0 if gkind in ["brain", "lungs", "intestine", "heart"] else (4.5 if gkind in ["gore", "bone"] else 5.8)
		var gh: float = 5.8 if gkind not in ["gore", "bone", "rib"] else (3.8 if gkind == "rib" else 4.0)
		gibs.append({
			"x": pos.x + rng.randf_range(-6.0, 6.0),
			"y": pos.y + rng.randf_range(-8.0, 4.0),
			"vx": cos(ang) * spd,
			"vy": sin(ang) * spd - rng.randf_range(50.0, 130.0),
			"rot": rng.randf_range(0.0, TAU),
			"vrot": rng.randf_range(-16.0, 16.0),
			"w": gw,
			"h": gh,
			"kind": gkind,
			"behind": gkind == "kidney",
			"col": pal[rng.randi() % pal.size()],
			"grounded": false,
			"life": rng.randf_range(22.0, 32.0),
		})
	_spawn_particles(pos, 26, Color(1.0, 0.88, 0.18), 65.0, 270.0, 390.0, 0.72, 2.8)
	_spawn_particles(pos, 14, Color(1.0, 0.97, 0.56), 40.0, 180.0, 320.0, 0.55, 2.0)
	if pos.y >= FLOOR_Y - 38.0:
		_add_yellow_stain(pos.x, FLOOR_Y, rng.randf_range(16.0, 26.0))
	for pl in PLATS:
		if pos.x >= pl.position.x - 10.0 and pos.x <= pl.end.x + 10.0 and absf(pos.y - pl.position.y) < 34.0:
			_add_yellow_stain(pos.x, pl.position.y, rng.randf_range(12.0, 22.0), pl.position.x, pl.end.x)


func _update_gibs(dt: float) -> void:
	var alive_g: Array = []
	for g in gibs:
		g["life"] -= dt
		if g["life"] <= 0.0:
			continue
		if not g["grounded"]:
			var prev_y: float = g["y"]
			g["vy"] += GRAVITY * 0.92 * dt
			g["x"] += g["vx"] * dt
			g["y"] += g["vy"] * dt
			g["rot"] += g["vrot"] * dt
			if g["x"] < 5.0:
				g["x"] = 5.0
				g["vx"] = absf(g["vx"]) * 0.55
				g["vrot"] *= -0.6
			elif g["x"] > ARENA_W - 5.0:
				g["x"] = ARENA_W - 5.0
				g["vx"] = -absf(g["vx"]) * 0.55
				g["vrot"] *= -0.6
			var half_h := float(g["h"]) * 0.5
			var hit_surface := false
			if g["vy"] > 0.0:
				for pl in PLATS:
					if g["x"] >= pl.position.x and g["x"] <= pl.end.x and prev_y + half_h <= pl.position.y + 4.0 and g["y"] + half_h >= pl.position.y:
						g["y"] = pl.position.y - half_h
						_add_yellow_stain(g["x"], pl.position.y, float(g["w"]) * 1.45, pl.position.x, pl.end.x)
						hit_surface = true
						break
				if not hit_surface and g["y"] + half_h >= FLOOR_Y:
					g["y"] = FLOOR_Y - half_h
					_add_yellow_stain(g["x"], FLOOR_Y, float(g["w"]) * 1.6)
					hit_surface = true
			if hit_surface:
				if absf(g["vy"]) > 55.0:
					g["vy"] = -g["vy"] * rng.randf_range(0.32, 0.48)
					g["vx"] *= 0.66
					g["vrot"] *= 0.55
				else:
					g["vy"] = 0.0
					g["vx"] = 0.0
					g["vrot"] = 0.0
					g["grounded"] = true
		alive_g.append(g)
	gibs = alive_g

	var alive_s: Array = []
	for s in yellow_stains:
		s["life"] -= dt
		if s["life"] > 0.0:
			alive_s.append(s)
	yellow_stains = alive_s


func _hurt_enemy(e: Dictionary, dmg: int, is_wave: bool, raw_dmg: bool = false) -> void:
	if e["dead"]:
		return
	e["bandage_t"] = 0.0
	var hp_before: int = int(e["hp"])
	var eff_d: int = hp_before + 1 if (phase == "fight" and bool(mods.get("one_shot", false))) else (dmg + (1 if (not raw_dmg and float(e.get("glitch_t", 0.0)) > 0.0 and hero_skin == "1x") else 0))
	e["hp"] -= eff_d
	# 2-Phase Final Boss (Wave 20 / Boss Rush #15 Alpha-Baron!)
	if bool(e.get("elite", false)) and String(e["id"]) == "baron" and (wave_num == 20 or boss_rush) and not bool(e.get("phase2", false)) and int(e["hp"]) > 0 and int(e["hp"]) <= int(float(e["max_hp"]) * 0.5):
		e["phase2"] = true
		e["rage"] = true
		e["spd_mult"] = float(e.get("spd_mult", 1.0)) * 1.32
		e["shield_t"] = 1.6
		shake = maxf(shake, 11.0)
		flash_a = 0.52
		flash_col = Color(1.0, 0.24, 0.16)
		wave_banner_t = 2.2
		wave_banner_txt = "ФАЗА 2: ГНЕВ АЛЬФА-БАРОНА!"
		wave_banner_col = Color(1.0, 0.26, 0.22)
		_spawn_ring(Vector2(float(e["x"]), float(e["y"])), Color(1.0, 0.24, 0.16), 96.0, 320.0, 5.0)
		AudioManager.play_sfx("shockwave", 0.72)
		_spawn_barrel_at(clampf(float(e["x"]) - 90.0, 60.0, ARENA_W - 60.0), FLOOR_Y - 12.0, "fire")
		_spawn_barrel_at(clampf(float(e["x"]) + 90.0, 60.0, ARENA_W - 60.0), FLOOR_Y - 12.0, "shock")
		for sid_a in ["experiment", "albino"]:
			var ax: float = clampf(float(e["x"]) + (-110.0 if sid_a == "experiment" else 110.0), 48.0, ARENA_W - 48.0)
			enemies.append(_make_enemy_dict(sid_a, GunsawData.get_spec(sid_a), ax, FLOOR_Y - 14.0, 3, 1.1, false, true))
		_unlock_ach("phase2_baron")
	e["flash"] = 0.22
	if int(e["hp"]) > 0:
		e["hurt_t"] = 0.28
	if e["sp"]["trait"] == "rage" and e["hp"] > 0:
		e["rage"] = true
	if not is_wave:
		energy = minf(100.0, energy + 15.0)
	elif int(e["hp"]) > 0:
		e["panic_t"] = maxf(float(e.get("panic_t", 0.0)), 1.6)
	hit_stop = 0.032
	shake = maxf(shake, 4.0)
	var epos := Vector2(e["x"], e["y"])
	_spawn_particles(epos, 12 if e["hp"] <= 0 else 7, e["sp"]["color"], 45.0, 180.0, 190.0, 0.42, 2.6)
	if e["hp"] <= 0:
		var is_overkill := eff_d > hp_before
		var is_el := bool(e.get("elite", false))
		e["dead"] = true
		e["gibs_burst"] = is_overkill
		e["state"] = "death"
		e["vy"] = -175.0
		e["tongue_t"] = 0.0
		e["bandage_t"] = 0.0
		combo += 1
		combo_t = 4.2
		if combo > int(run_stats["max_combo"]):
			run_stats["max_combo"] = combo
		run_stats["kills"] = int(run_stats["kills"]) + 1
		if int(run_stats["kills"]) >= 50:
			_unlock_ach("kill_50")
		if int(run_stats["kills"]) >= 100:
			_unlock_ach("kill_100")
		var d_sid := String(e["id"])
		if d_sid == "roza":
			_trigger_watcher("flower", 3.2)
		elif d_sid == "velvet":
			_unlock_ach("kill_velvet")
		elif d_sid == "crystal":
			_unlock_ach("kill_crystal")
		elif d_sid == "baron":
			_unlock_ach("kill_baron")
		elif d_sid == "chik":
			_unlock_ach("kill_chik")
		elif d_sid == "chompy":
			_unlock_ach("kill_chompy")
		if is_overkill:
			run_stats["overkills"] = int(run_stats["overkills"]) + 1
			if int(run_stats["overkills"]) >= 10:
				_unlock_ach("overkill_10")
			if int(run_stats["overkills"]) >= 25:
				_unlock_ach("overkill_25")
			_add_style("overkill", 18.0)
			_trigger_watcher("hype", 2.8)
		else:
			_trigger_watcher("cross", 2.0)
		_unlock_ach("first_kill")
		if combo >= 8:
			_trigger_watcher("hype", 3.0)
		if combo >= 10:
			_unlock_ach("combo_10")
		if combo >= 20:
			_unlock_ach("combo_20")
		if combo >= 30:
			_unlock_ach("combo_30")
		if GunsawRiftExt.style_rank_idx(style_pts) >= 4:
			_unlock_ach("rank_s")
			_trigger_watcher("hype", 3.0)
		if GunsawRiftExt.style_rank_idx(style_pts) >= 5:
			_unlock_ach("rank_ss")
		if is_el:
			run_stats["elite_kills"] = int(run_stats["elite_kills"]) + 1
			_add_style("elite_kill", 26.0)
			_trigger_watcher("laugh", 2.6)
		if not on_ground:
			air_kills += 1
			if air_kills >= 5:
				_unlock_ach("air_kill_5")
			_add_style("air_kill", 14.0)
		elif not is_overkill and not is_el:
			_add_style("kill", 9.0)
		_record_bestiary(String(e["id"]), "kills")
		var pts := (200 + int(e["max_hp"]) * 60 + (600 if is_el else 0)) * mini(12, combo)
		score += pts
		# Cinematic slow-mo on final kill of the wave!
		if phase == "fight" and not fin_slow_used and ambush_queue.is_empty():
			var rem_alive := 0
			for re_c in enemies:
				if not re_c["dead"]:
					rem_alive += 1
			if rem_alive == 0:
				fin_slow_used = true
				fin_slow_t = 0.34
				cam_zoom_kick = maxf(cam_zoom_kick, 0.14)
				flash_a = maxf(flash_a, 0.28)
				flash_col = Color(1.0, 0.94, 0.65)
				AudioManager.play_sfx("shockwave", 1.18)
		_spawn_ring(epos, Color(1.0, 0.88, 0.18) if is_overkill else e["sp"]["color"], 58.0 if is_overkill else 52.0, 260.0, 4.5 if is_overkill else 4.0)
		if is_overkill:
			_spawn_yellow_gibs(epos)
			shake = maxf(shake, 6.5)
			cam_zoom_kick = maxf(cam_zoom_kick, 0.036)
			# Defeated enemy says their DEATH line — surviving allies react to the overkill!
			_enemy_say(e, "death", true)
			var ok_allies: Array = []
			for we in enemies:
				if we != e and not we["dead"]:
					we["panic_t"] = maxf(float(we.get("panic_t", 0.0)), 2.8)
					ok_allies.append(we)
			if not ok_allies.is_empty():
				ok_allies.shuffle()
				for oi in range(mini(2, ok_allies.size())):
					var ally_o: Dictionary = ok_allies[oi]
					_queue_delayed_say(0.38 + float(oi) * 0.24, float(ally_o["x"]), float(ally_o["y"]) - 30.0, String(ally_o["id"]), ally_o["sp"]["color"], "overkill", ally_o)
		else:
			_spawn_particles(epos, 24, e["sp"]["color"], 70.0, 240.0, 210.0, 0.56, 3.0)
			_enemy_say(e, "death", true)
			# Ally reaction when a comrade falls!
			if rng.randf() < 0.78:
				for ally in enemies:
					if ally != e and not ally["dead"]:
						_enemy_say(ally, "ally_death", true)
						break
		_popup(epos + Vector2(0, -24), "+%d ×%d" % [pts, combo], e["sp"]["color"])
		AudioManager.play_sfx("stomp", minf(1.55, 0.95 + combo * 0.07))
		if not bool(mods.get("no_heal", false)):
			if rng.randf() < 0.20:
				capsules.append({"x": e["x"], "y": e["y"] - 10.0, "vy": -160.0, "life": 9.5})
			elif hero_skin == "nut" and rng.randf() < 0.30:
				nut_gifts.append({"x": e["x"], "y": e["y"] - 12.0, "vy": -185.0, "life": 11.0})
		# Apply the new enemy count before the hit-stop early return, so the
		# audible layer changes in the same frame as the kill.
		if time_money and phase == "fight" and not paused:
			_apply_time_money_music()
	else:
		if rng.randf() < 0.88:
			_enemy_say(e, "hurt")
		AudioManager.play_sfx("stomp", 1.25)
		_popup(epos + Vector2(0, -24), "-%d" % dmg, Color(1.0, 0.95, 0.55))


func _spawn_hero_blood(pos: Vector2, src_x: float) -> void:
	var dir_away: float = 1.0 if pos.x >= src_x else -1.0
	var bcols: Array[Color] = [
		Color(0.95, 0.12, 0.20),
		Color(0.80, 0.06, 0.14),
		Color(1.0, 0.28, 0.34),
		Color(0.62, 0.04, 0.10),
	]
	for i in range(11):
		if hero_blood.size() >= 64:
			hero_blood.remove_at(0)
		var spd_x: float = dir_away * rng.randf_range(55.0, 185.0) + rng.randf_range(-42.0, 42.0)
		var spd_y: float = rng.randf_range(-195.0, -55.0)
		hero_blood.append({
			"x": pos.x + rng.randf_range(-4.0, 4.0),
			"y": pos.y + rng.randf_range(-6.0, 3.0),
			"vx": spd_x,
			"vy": spd_y,
			"s": rng.randf_range(1.6, 2.7),
			"col": bcols[rng.randi() % bcols.size()],
			"life": rng.randf_range(0.32, 0.58),
			"max": 0.58,
		})


func _handle_hero_block(src_x: float, hit_pos: Vector2) -> void:
	var is_crow_p := hero_skin == "crow"
	block_hit_t = 0.28
	run_stats["parries"] = int(run_stats["parries"]) + 1
	if int(run_stats["parries"]) >= 10:
		_unlock_ach("parry_10")
	_add_style("parry", 15.0)
	cam_zoom_kick = maxf(cam_zoom_kick, 0.042)
	energy = minf(100.0, energy + (7.0 if is_crow_p else 5.0))
	vx = (1.0 if px >= src_x else -1.0) * 110.0
	hit_stop = maxf(hit_stop, 0.026)
	shake = maxf(shake, 2.8)
	var sp_pos := hit_pos.lerp(Vector2(px + facing * 8.0, py - 2.0), 0.5)
	_spawn_ring(sp_pos, Color(0.96, 0.24, 0.34, 0.9) if is_crow_p else Color(0.55, 0.96, 1.0, 0.9), 26.0, 195.0, 2.4)
	_spawn_particles(sp_pos, 9, Color(1.0, 0.38, 0.44) if is_crow_p else Color(0.75, 0.98, 1.0), 45.0, 155.0, 90.0, 0.24, 2.0)
	_spawn_particles(sp_pos, 4, Color(1.0, 0.90, 0.36), 35.0, 130.0, 60.0, 0.22, 1.8)
	_popup(Vector2(px, py - 24.0), "КРЫЛО-ЭГИДА!" if is_crow_p else "БЛОК!", Color(1.0, 0.36, 0.44) if is_crow_p else Color(0.55, 0.98, 1.0))
	AudioManager.play_sfx("parry", 1.18 if is_crow_p else 1.38)


func _damage_hero(src_id: String, dmg: int, src_x: float) -> void:
	if phase == "sandbox":
		hp = maxi(1, hp - dmg)
		hero_hurt_t = 0.25
		shake = 3.0
		_spawn_hero_blood(Vector2(px, py), src_x)
		AudioManager.play_sfx("hurt", 0.9)
		return
	if invuln > 0.0 or dash_t > 0.0 or kick_t > 0.0 or nut_ram_t > 0.0 or phase != "fight":
		return
	if hero_skin == "nut" and rng.randf() < 0.15:
		invuln = 0.38
		shake = 4.2
		_spawn_ring(Vector2(px, py), Color(1.0, 0.86, 0.24), 40.0, 240.0, 3.2)
		_spawn_particles(Vector2(px, py), 12, Color(1.0, 0.30, 0.36), 45.0, 155.0, 80.0, 0.30, 2.2)
		_popup(Vector2(px, py - 26.0), "ОТРАЖЕНИЕ!", Color(1.0, 0.88, 0.28))
		AudioManager.play_sfx("parry", 1.25)
		for re in enemies:
			if not re["dead"] and (String(re["id"]) == src_id or absf(float(re["x"]) - src_x) < 28.0):
				_hurt_enemy(re, maxi(dmg, 2), false)
				_spawn_ring(Vector2(re["x"], re["y"]), Color(1.0, 0.84, 0.24), 34.0, 210.0, 2.8)
				break
		return
	if hero_skin != "nut" and blocking and (src_x - px) * facing >= -6.0:
		_handle_hero_block(src_x, Vector2(px + facing * 8.0, py))
		return
	kick_charging = false
	kick_charge = 0.0
	blocking = false
	block_t = 0.0
	hero_hurt_t = 0.36
	var eff_dmg: int = hp if (phase == "fight" and bool(mods.get("one_shot", false))) else (dmg * 2 if hero_skin == "nut" else dmg)
	hp = maxi(0, hp - eff_dmg)
	run_stats["dmg_taken"] = int(run_stats["dmg_taken"]) + eff_dmg
	wave_dmg_taken += eff_dmg
	no_hit_streak = 0
	_trigger_watcher("facepalm", 2.4)
	style_pts = maxf(0.0, style_pts - 24.0)
	if hero_skin == "nut":
		_popup(Vector2(px, py - 24.0), "-%d (×2!)" % eff_dmg, Color(1.0, 0.24, 0.32))
	invuln = 1.35 if hero_skin == "nut" else 0.72
	shake = 6.2
	flash_a = 0.15
	flash_col = Color(0.95, 0.16, 0.22)
	vx = (1.0 if px >= src_x else -1.0) * (120.0 if hero_skin == "nut" else 168.0)
	vy = -140.0 if hero_skin == "nut" else -178.0
	_spawn_hero_blood(Vector2(px, py), src_x)
	_spawn_particles(Vector2(px, py), 8, Color(1.0, 0.28, 0.36), 45.0, 160.0, 180.0, 0.34, 2.2)
	AudioManager.play_sfx("hurt", 1.0)
	if hp <= 0:
		if hero_skin != "nut" and hero_skin != "1x" and not last_stand_used and not bool(mods.get("one_shot", false)):
			_trigger_last_stand()
		else:
			_record_bestiary(src_id, "deaths")
			if not _glory_kills_enabled():
				if time_money:
					_end_time_money(false, "death")
				else:
					_enter_gameover()
			else:
				_trigger_glory_kill(src_id)
	else:
		# Enemy reaction to wounding the hero!
		var reacted := false
		for ae in enemies:
			if not ae["dead"] and String(ae["id"]) == src_id:
				_enemy_say(ae, "hero_hurt", true)
				reacted = true
				break
		if not reacted and rng.randf() < 0.7:
			for ae in enemies:
				if not ae["dead"]:
					_enemy_say(ae, "hero_hurt", true)
					break


func _trigger_glory_kill(sid: String, from_menu: bool = false) -> void:
	if not _glory_kills_enabled():
		return
	_save_time_money_music_position()
	gk_time_money_run = time_money and not from_menu
	if hb_player != null:
		hb_player.stop()
	trauma_a = 0.0
	gk_species = sid if GLORY_KILLS.has(sid) else "baron"
	gk_from_menu = from_menu
	gk_sfx_stage = 0
	phase = "glory_kill"
	gk_t = 0.0
	kick_charging = false
	kick_charge = 0.0
	kick_t = 0.0
	cam_zoom = 1.0
	cam_focus = Vector2(W * 0.5, H * 0.5)
	shake = 10.0
	flash_a = 0.72
	flash_col = GLORY_KILLS[gk_species]["col"]
	projs.clear()
	_spawn_particles(Vector2(W * 0.5, H * 0.5), 32, flash_col, 70.0, 260.0, 120.0, 0.65, 3.0)
	AudioManager.play_sfx("glory_kill", 1.0)


func _popup(pos: Vector2, txt: String, col: Color) -> void:
	# Keep Rift combat screen clean: show floating toasts only inside the pre-Rift setup screen!
	if phase != "setup":
		return
	popups.append({"x": pos.x, "y": pos.y, "txt": txt, "col": col, "life": 0.92})


func _hero_state_prefix() -> String:
	if hero_skin == "nut":
		return "low_" if hp < int(ceil(float(_max_hp()) * 0.5)) else ""
	if last_stand_active and hp < 10:
		return "ls_low_"
	if last_stand_active:
		return "ls_"
	if hp < 10:
		return "low_"
	return ""


func _hero_anim_key() -> String:
	var pfx: String = _hero_state_prefix()
	var base_k: String = ""
	if hp <= 0:
		base_k = "ko"
	elif hero_skin == "1x" and one_x_summon_t > 0.0:
		base_k = "summon_1" if int(t * 14.0) % 2 == 0 else "summon_0"
	elif hero_skin == "1x" and one_x_eye_anim_t > 0.0:
		base_k = "eye_1" if int(t * 16.0) % 2 == 0 else "eye_0"
	elif hero_skin == "1x" and one_x_slash_t > 0.0:
		base_k = "slash_0" if one_x_slash_t > 0.16 else "slash_1"
	elif hero_skin == "1x" and one_x_throw_t > 0.0:
		base_k = "throw_0" if one_x_throw_t > 0.14 else "throw_1"
	elif hero_skin == "nut" and nut_ram_t > 0.0:
		base_k = "ram_%d" % (int(t * 14.0) % 4)
	elif hero_skin == "nut" and nut_slash_t > 0.0:
		base_k = "slash_0" if nut_slash_t > 0.12 else "slash_1"
	elif hero_hurt_t > 0.0:
		base_k = "hurt_%d" % (int(hero_hurt_t * 16.0) % 2)
	elif parry_t > 0.0:
		base_k = "parry_0" if parry_t > 0.13 else "parry_1"
	elif blocking:
		if block_hit_t > 0.0:
			base_k = "block_hit_0" if block_hit_t > 0.19 else ("block_hit_1" if block_hit_t > 0.09 else "block_hit_2")
		elif absf(vx) > 8.0 and on_ground:
			base_k = "block_walk_%d" % (int(t * 7.5) % 4)
		else:
			base_k = "block"
	elif kick_t > 0.0:
		base_k = "dropkick_0"
	elif kick_charging:
		if not on_ground:
			base_k = "kick_charge_air_0" if vy < 0.0 else "kick_charge_air_1"
		elif absf(vx) > 8.0:
			base_k = "kick_charge_walk_%d" % (int(t * 9.0) % 4)
		else:
			base_k = "crouch"
	elif not on_ground:
		if jumps_left < _max_jumps() - 1:
			base_k = "double_jump_%d" % (int(t * (12.0 if hero_skin == "crow" else 16.0)) % 4)
		else:
			base_k = "jump_0" if vy < 0.0 else "fall_0"
	elif absf(vx) > 8.0:
		base_k = "run_%d" % (int(t * 11.0) % 4)
	elif Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S):
		base_k = "crouch"
	else:
		base_k = "idle_%d" % (int(t * 5.2) % 4)
	var sk: String = pfx + base_k
	if pfx != "" and _active_htex().has(sk):
		return sk
	return base_k


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var vp := _update_view_metrics()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2.ZERO, vp), Color.BLACK)

	var sh_m: float = 0.08 if (phase == "last_stand" and flash_a > 0.25) else (0.0 if phase == "last_stand" else 1.0)
	var sx := rng.randf_range(-shake, shake) * sh_m
	var sy := rng.randf_range(-shake, shake) * sh_m
	var zs: float = _view_scale * cam_zoom
	_cur_scale = zs
	_cur_off = _view_off + (Vector2(W * 0.5, H * 0.5) - cam_focus * cam_zoom + Vector2(sx, sy)) * _view_scale
	draw_set_transform(_cur_off, 0.0, Vector2(zs, zs))

	_draw_rift_arena()
	_draw_world_extras(font)

	if phase == "glory_kill":
		_cur_off = _view_off
		_cur_scale = _view_scale
		draw_set_transform(_cur_off, 0.0, Vector2(_view_scale, _view_scale))
		_draw_glory_kill(font)
		if flash_a > 0.01:
			draw_rect(Rect2(0, 0, W, H), Color(flash_col.r, flash_col.g, flash_col.b, flash_a))
		return

	if phase == "win_cutscene":
		_cur_off = _view_off
		_cur_scale = _view_scale
		draw_set_transform(_cur_off, 0.0, Vector2(_view_scale, _view_scale))
		_draw_win_cutscene(font)
		if flash_a > 0.01:
			draw_rect(Rect2(0, 0, W, H), Color(flash_col.r, flash_col.g, flash_col.b, flash_a))
		return

	_draw_watcher()

	# Afterimages
	for af in afterimages:
		var k: String = af["key"]
		if _active_htex().has(k):
			var al: float = (af["life"] / af["max"]) * 0.55
			var c: Color = af["col"]
			_draw_hero_spr(k, Vector2(af["x"], af["y"]), af["flip"], 1.0, Color(c.r, c.g, c.b, al))

	# Capsules
	for c in capsules:
		draw_circle(Vector2(c["x"], c["y"]), 8.5 + sin(t * 8.0) * 1.5, Color(0.32, 0.88, 1.0, 0.34))
		draw_rect(Rect2(c["x"] - 5, c["y"] - 6, 10, 12), Color(0.22, 0.65, 1.0))
		draw_rect(Rect2(c["x"] - 4, c["y"] - 5, 8, 10), Color(0.10, 0.28, 0.55))
		draw_string(font, Vector2(c["x"] - 3, c["y"] + 4), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
	for g in nut_gifts:
		draw_circle(Vector2(g["x"], g["y"]), 10.0 + sin(t * 9.0) * 1.8, Color(1.0, 0.86, 0.22, 0.35))
		if nut_gift_tex != null:
			draw_texture_rect(nut_gift_tex, Rect2(g["x"] - 8.0, g["y"] - 8.0, 16.0, 16.0), false, Color.WHITE)
		else:
			draw_rect(Rect2(g["x"] - 6, g["y"] - 6, 12, 12), Color(1.0, 0.84, 0.18))

	# Shockwave rings
	for r in rings:
		var ra: float = 1.0 - (float(r["r"]) / float(r["max"]))
		var rc: Color = r["col"]
		draw_arc(Vector2(r["x"], r["y"]), r["r"], 0.0, TAU, 36, Color(rc.r, rc.g, rc.b, ra * 0.85), r["lw"])

	if wave_r >= 0.0:
		draw_arc(wave_pos, wave_r, 0.0, TAU, 48, Color(1.0, 0.90, 0.28, 0.88), 6.0)
		draw_arc(wave_pos, maxf(2.0, wave_r - 12.0), 0.0, TAU, 40, Color(0.45, 0.96, 1.0, 0.65), 3.0)

	# Enemies
	for e in enemies:
		if e.get("gibs_burst", false):
			continue
		var sid: String = e["id"]
		var is_panicking: bool = (not e["dead"]) and (bool(e.get("is_panicking", false)) or float(e.get("panic_t", 0.0)) > 0.0 or (int(e["hp"]) == 1 and int(e["max_hp"]) >= 2 and sid not in ["baron", "shelly"]))
		var is_el: bool = bool(e.get("elite", false))
		var e_sc: float = 1.28 if is_el else 1.0
		if bool(e.get("phantom", false)):
			var ph_a := 0.34 + 0.24 * sin(t * 14.0 + float(e["x"]))
			draw_circle(Vector2(float(e["x"]), float(e["y"])), 16.0, Color(0.76, 0.32, 1.0, ph_a * 0.6))
		elif bool(e.get("phase2", false)):
			var p2_a := 0.45 + 0.30 * sin(t * 10.0)
			draw_circle(Vector2(float(e["x"]), float(e["y"])), 28.0, Color(1.0, 0.22, 0.14, p2_a * 0.55))
		if float(e.get("freeze_t", 0.0)) > 0.0 and not e["dead"]:
			draw_rect(Rect2(float(e["x"]) - 14.0, float(e["y"]) - 18.0, 28.0, 34.0), Color(0.45, 0.90, 1.0, 0.34))
			draw_rect(Rect2(float(e["x"]) - 14.0, float(e["y"]) - 18.0, 28.0, 34.0), Color(0.84, 0.98, 1.0, 0.85), false, 1.4)
		# 1x1x1x1 Unstable Eye HP aura reveal + Glitch/Poison status FX on enemies!
		if not e["dead"] and one_x_eye_t > 0.0:
			var hpr := float(e["hp"]) / maxf(1.0, float(e["max_hp"]))
			var acol := Color(0.25, 1.0, 0.42, 0.65) if hpr > 0.6 else (Color(1.0, 0.86, 0.22, 0.72) if hpr > 0.3 else Color(1.0, 0.20, 0.28, 0.82))
			draw_rect(Rect2(float(e["x"]) - 15.0 * e_sc, float(e["y"]) - 18.0 * e_sc, 30.0 * e_sc, 35.0 * e_sc), acol, false, 2.0)
		if not e["dead"] and float(e.get("glitch_t", 0.0)) > 0.0:
			var g_ox := sin(t * 48.0 + float(e["x"])) * 4.0
			draw_rect(Rect2(float(e["x"]) - 12.0 + g_ox, float(e["y"]) - 14.0 + sin(t * 33.0) * 6.0, 24.0, 3.0), Color(0.24, 1.0, 0.36, 0.65))
			draw_rect(Rect2(float(e["x"]) - 10.0 - g_ox, float(e["y"]) + 4.0, 18.0, 2.0), Color(0.10, 0.14, 0.12, 0.75))
			if int(t * 10.0) % 2 == 0:
				draw_string(font, Vector2(float(e["x"]) - 20.0, float(e["y"]) - 24.0 * e_sc), "GLITCH!", HORIZONTAL_ALIGNMENT_CENTER, 40, 6, Color(0.32, 1.0, 0.45))
		if not e["dead"] and float(e.get("poison_t", 0.0)) > 0.0:
			draw_circle(Vector2(float(e["x"]) + sin(t * 9.0 + float(e["y"])) * 8.0, float(e["y"]) - 20.0 - fmod(t * 14.0, 8.0)), 2.2, Color(0.32, 1.0, 0.42, 0.82))
		var e_hurt: float = float(e.get("hurt_t", 0.0))
		var e_grounded: bool = bool(e.get("grounded", true))
		var st: String = "idle"
		if e["dead"]:
			st = "death"
		elif e_hurt > 0.0:
			st = "hurt_%d" % (int(e_hurt * 16.0) % 2)
		elif is_panicking:
			if not e_grounded:
				st = "jump_0" if float(e["vy"]) < 0.0 else "jump_1"
			elif absf(float(e["vx"])) > 10.0:
				st = "panic_move_%d" % (int(t * 12.0 + float(e["x"]) * 0.05) % 4)
			else:
				st = "panic_idle_%d" % (int(t * 7.5 + float(e["x"]) * 0.07) % 4)
		elif not e_grounded:
			st = "jump_0" if float(e["vy"]) < 0.0 else "jump_1"
		elif String(e["state"]) == "attack":
			st = "attack"
		elif String(e["state"]) == "alert":
			st = "alert"
		elif absf(float(e["vx"])) > 10.0:
			var m_idx: int = int(t * 10.0 + float(e["x"]) * 0.05) % 4
			st = "move" if m_idx == 0 else ("move_%d" % m_idx)
		else:
			var i_idx: int = int(t * 4.2 + float(e["x"]) * 0.07) % 4
			st = "idle" if i_idx == 0 else ("idle_%d" % i_idx)
		var tex_dict: Dictionary = gs_tex.get(sid, {})
		var tex: Texture2D = tex_dict.get(st, tex_dict.get("idle", null))
		if tex != null:
			var col := Color.WHITE
			if e["flash"] > 0.0 and int(t * 30.0) % 2 == 0:
				col = Color(2.0, 2.0, 2.0, 1.0)
			elif e["sp"]["trait"] == "cloak":
				col.a = 0.52 + 0.36 * sin(t * 4.5)
			if e["rage"]:
				col = Color(1.45, 0.65, 0.65, 1.0)
			var jx: float = (sin(t * 72.0 + float(e["x"])) * 2.2) if e_hurt > 0.0 else ((sin(t * 58.0 + float(e["x"]) * 0.13) * (1.8 if bool(e.get("is_panicking", false)) else 1.15)) if (is_panicking and sid not in ["baron", "shelly"]) else 0.0)
			if is_el and not e["dead"]:
				draw_circle(Vector2(float(e["x"]), float(e["y"])), 20.0 + sin(t * 7.0) * 2.5, Color(1.0, 0.72, 0.18, 0.24))
				draw_arc(Vector2(float(e["x"]), float(e["y"])), 18.0 + sin(t * 6.0) * 1.8, 0.0, TAU, 24, Color(1.0, 0.80, 0.22, 0.72), 1.6)
			_draw_spr(tex, Vector2(float(e["x"]) + jx, float(e["y"]) - (3.5 if is_el else 0.0)), e["dir"] < 0.0, e_sc, col)
			if is_el and not e["dead"]:
				var crx: float = float(e["x"])
				var cry: float = float(e["y"]) - 28.0
				draw_colored_polygon(PackedVector2Array([Vector2(crx - 6, cry + 3), Vector2(crx - 7, cry - 3), Vector2(crx - 2, cry), Vector2(crx, cry - 5), Vector2(crx + 2, cry), Vector2(crx + 7, cry - 3), Vector2(crx + 6, cry + 3)]), Color(1.0, 0.84, 0.22))
			if float(e.get("shield_t", 0.0)) > 0.0 and not e["dead"]:
				var sd: float = 1.0 if float(e["dir"]) >= 0.0 else -1.0
				var sh_ang0: float = -1.15 if sd > 0.0 else PI - 1.15
				draw_arc(Vector2(float(e["x"]), float(e["y"]) - 2.0), 22.0, sh_ang0, sh_ang0 + 2.3, 16, Color(0.45, 0.92, 1.0, 0.88), 3.2)
			if float(e.get("laser_t", 0.0)) > 0.0 and not e["dead"]:
				var lp0 := Vector2(float(e["x"]), float(e["y"]) - 4.0)
				var la_d: float = float(e.get("laser_ang", 0.0))
				var lp1 := lp0 + Vector2(cos(la_d), sin(la_d)) * 340.0
				var lk: float = 1.0 - float(e["laser_t"]) / 0.88
				draw_line(lp0, lp1, Color(1.0, 0.16, 0.22, 0.35 + 0.65 * lk), 1.0 + lk * 2.2)
			if float(e.get("bandage_t", 0.0)) > 0.0 and not e["dead"]:
				var bx: float = float(e["x"])
				var by: float = float(e["y"]) - 30.0
				draw_rect(Rect2(bx - 5, by - 2, 10, 4), Color(0.45, 1.0, 0.68))
				draw_rect(Rect2(bx - 2, by - 5, 4, 10), Color(0.45, 1.0, 0.68))
			if is_panicking:
				var sw_y: float = float(e["y"]) - 12.0 + fmod(t * 24.0 + float(e["x"]) * 0.17, 10.0)
				draw_rect(Rect2(float(e["x"]) + (10.0 if e["dir"] >= 0.0 else -12.0), sw_y, 2.0, 3.0), Color(0.55, 0.92, 1.0, 0.85))
		if e["tongue_len"] > 2.0:
			var p0 := Vector2(e["x"], e["y"] - 4.0)
			var tang_d: float = float(e.get("tongue_ang", 0.0 if float(e["dir"]) >= 0.0 else PI))
			var p1 := p0 + Vector2(cos(tang_d), sin(tang_d)) * float(e["tongue_len"])
			draw_line(p0, p1, Color(1.0, 0.42, 0.72), 4.5)
			draw_circle(p1, 4.5, Color(1.0, 0.68, 0.88))
		if not e["dead"]:
			var br := Rect2(e["x"] - 12, e["y"] - 24, 24, 3.5)
			draw_rect(br, Color(0, 0, 0, 0.82))
			var pct := clampf(float(e["hp"]) / maxf(1.0, float(e["max_hp"])), 0.0, 1.0)
			draw_rect(Rect2(br.position.x + 1, br.position.y + 1, 22.0 * pct, 1.8), e["sp"]["color"])

	# Projectiles (16-bit Sega Genesis animated sprites!) & Muzzle flashes
	var p_frame: int = int(t * 14.0) % 2
	for p in projs:
		var pc: Color = p["col"]
		var pp := Vector2(p["x"], p["y"])
		var pfx: String = String(p.get("fx", "none"))
		var psrc: String = String(p.get("src", ""))
		var ptype: String = "parry" if bool(p.get("parried", false)) else ("frost" if pfx == "frost" else ("web" if pfx == "web" else ("acid" if pfx == "acid" else ("heavy" if (pfx == "heavy" or pfx == "fire") else ("shadow" if (psrc == "voyager" or psrc == "chompy") else "bullet")))))
		var pkey: String = "%s_%d" % [ptype, p_frame]
		draw_circle(pp, float(p["r"]) + 2.2, Color(pc.r, pc.g, pc.b, 0.24))
		if proj_tex.has(pkey):
			var ptex: Texture2D = proj_tex[pkey]
			var ang_deg: float = t * 540.0 if ptype == "parry" else rad_to_deg(atan2(float(p["vy"]), float(p["vx"])))
			var psc: float = clampf(float(p["r"]) / 4.2, 0.78, 1.48)
			_draw_spr_rot(ptex, pp, false, psc, ang_deg, Color.WHITE)
		else:
			draw_circle(pp, p["r"], pc)
			draw_circle(pp, p["r"] * 0.45, Color(1.0, 1.0, 1.0, 0.85))
	for fl in flashes:
		var fa: float = fl["life"] / fl["max"]
		var fc: Color = fl["col"]
		draw_circle(Vector2(fl["x"], fl["y"]), fl["r"] * (1.3 - fa * 0.4), Color(fc.r, fc.g, fc.b, fa * 0.6))
		draw_circle(Vector2(fl["x"], fl["y"]), fl["r"] * 0.45, Color(1.0, 1.0, 0.9, fa))

	# Rift-Slayer Hero + spawn-site telegraphs + Last Stand Holy Orange!
	if wave_delay_t > 0.0 and pending_spawns.size() > 0:
		var blink: float = 0.55 + 0.45 * sin(t * 14.0)
		for ps_raw in pending_spawns:
			var ps: Dictionary = ps_raw
			var psp: Dictionary = ps["sp"]
			var psx: float = float(ps["x"])
			var psy: float = float(ps["y"])
			var pc_sp: Color = psp["color"]
			draw_rect(Rect2(psx - 7.0, 0.0, 14.0, psy + 14.0), Color(pc_sp.r, pc_sp.g, pc_sp.b, 0.09 + 0.08 * blink))
			draw_line(Vector2(psx, 0.0), Vector2(psx, psy + 12.0), Color(pc_sp.r, pc_sp.g, pc_sp.b, 0.35 * blink), 1.5)
			draw_arc(Vector2(psx, psy), 10.0 + sin(t * 12.0) * 3.0, 0.0, TAU, 20, Color(pc_sp.r, pc_sp.g, pc_sp.b, 0.72 * blink), 1.8)
			draw_rect(Rect2(psx - 10.0, psy + 11.0, 20.0, 2.5), Color(pc_sp.r, pc_sp.g, pc_sp.b, 0.85 * blink))
			draw_string(font, Vector2(psx - 6.0, psy - 13.0), "!", HORIZONTAL_ALIGNMENT_CENTER, 12, 9, Color(1.0, 0.96, 0.62, 0.75 + 0.25 * blink))

	var h_key := _hero_anim_key()
	if phase == "last_stand":
		if last_stand_t < 0.82:
			h_key = "ls_aura_0" if _active_htex().has("ls_aura_0") else "ko"
		else:
			h_key = ("ls_aura_1" if int(last_stand_t * 8.0) % 2 == 0 else "ls_idle_1") if _active_htex().has("ls_aura_1") else "victory_0"
		# Golden sky light column & radial halo around hero
		var lp: float = clampf(last_stand_t / 0.82, 0.0, 1.0)
		var out_a: float = clampf((2.65 - last_stand_t) / 0.70, 0.0, 1.0)
		var is_crow_ls := hero_skin == "crow"
		draw_rect(Rect2(-320, -200, ARENA_W + 640, H + 400), Color(0.10, 0.0, 0.02, 0.56 * out_a) if is_crow_ls else Color(0.06, 0.03, 0.0, 0.42 * out_a))
		var beam_w: float = (18.0 + lp * 44.0) * (0.85 + 0.15 * sin(last_stand_t * 16.0))
		draw_rect(Rect2(px - beam_w * 0.5, 0.0, beam_w, py + 24.0), Color(0.95, 0.08, 0.20, 0.36 * out_a) if is_crow_ls else Color(1.0, 0.88, 0.34, 0.30 * out_a))
		draw_rect(Rect2(px - beam_w * 0.24, 0.0, beam_w * 0.48, py + 24.0), Color(1.0, 0.72, 0.78, 0.44 * out_a) if is_crow_ls else Color(1.0, 0.98, 0.82, 0.44 * out_a))
		draw_circle(Vector2(px, py - 4.0), 26.0 + lp * 20.0, Color(0.95, 0.08, 0.20, 0.30 * out_a) if is_crow_ls else Color(1.0, 0.86, 0.24, 0.26 * out_a))

		# Zeike appears beside the hero & throws the spinning glowing Orange!
		var z_side: float = -1.0 if px > ARENA_W * 0.5 else 1.0
		var zx: float = px + z_side * 66.0
		var zy: float = py - 24.0 + sin(last_stand_t * 3.8) * 3.5
		var z_in: float = clampf(last_stand_t / 0.28, 0.0, 1.0)
		var z_a: float = z_in * out_a
		draw_circle(Vector2(zx, zy), 28.0 + sin(last_stand_t * 6.0) * 3.0, Color(0.45, 0.92, 1.0, 0.18 * z_a))
		draw_circle(Vector2(zx, zy), 18.0, Color(1.0, 0.82, 0.30, 0.24 * z_a))
		var zk_key: String = "zeike_hold" if last_stand_t < 0.48 else ("zeike_drop" if last_stand_t < 0.88 else ("zeike_idle_0" if int(last_stand_t * 4.0) % 2 == 0 else "zeike_idle_1"))
		if zeike_tex.has(zk_key):
			var ztex: Texture2D = zeike_tex[zk_key]
			_draw_spr(ztex, Vector2(zx, zy), z_side > 0.0, 0.92, Color(1.0, 1.0, 1.0, z_a))
		# Zeike's speech bubble: "Это не конец пути, вставай."
		if last_stand_t >= 0.10 and last_stand_t < 2.25:
			var zb_a: float = clampf((last_stand_t - 0.10) / 0.18, 0.0, 1.0) * clampf((2.25 - last_stand_t) / 0.35, 0.0, 1.0)
			var ztxt: String = "Держи тьму в узде, Ворон!" if hero_skin == "crow" else "Это не конец пути, вставай."
			var zbw: float = 132.0
			var zbh: float = 18.0
			var zbx: float = zx - zbw * 0.5
			var zby: float = zy - 48.0
			draw_rect(Rect2(zbx, zby, zbw, zbh), Color(0.06, 0.03, 0.10, 0.92 * zb_a))
			draw_rect(Rect2(zbx, zby, zbw, zbh), Color(1.0, 0.86, 0.32, 0.96 * zb_a), false, 1.3)
			draw_string(font, Vector2(zbx + 2.0, zby + 12.0), ztxt, HORIZONTAL_ALIGNMENT_CENTER, int(zbw) - 4, 7, Color(1.0, 0.97, 0.86, zb_a))
		# Orange: held in Zeike's hand -> thrown in spinning parabolic arc into the hero!
		if last_stand_t < 0.84:
			var ox: float = zx - z_side * 14.0
			var oy: float = zy - 18.0
			var orot: float = 0.0
			if last_stand_t >= 0.48:
				var th_u: float = clampf((last_stand_t - 0.48) / 0.34, 0.0, 1.0)
				ox = lerpf(zx - z_side * 14.0, px, th_u)
				oy = lerpf(zy - 18.0, py - 4.0, th_u) - sin(th_u * PI) * 44.0
				orot = th_u * 720.0
			draw_circle(Vector2(ox, oy), 16.0 + sin(last_stand_t * 14.0) * 2.5, Color(1.0, 0.78, 0.16, 0.52 * z_a))
			draw_circle(Vector2(ox, oy), 10.0, Color(1.0, 0.96, 0.72, 0.65 * z_a))
			if orange_tex != null:
				_draw_spr_rot(orange_tex, Vector2(ox, oy), false, 0.44, orot, Color(1.15, 1.05, 0.92, z_a))
			else:
				draw_circle(Vector2(ox, oy), 9.0, Color(1.0, 0.58, 0.08, z_a))
			draw_arc(Vector2(ox, oy), 13.0 + sin(last_stand_t * 10.0) * 2.0, 0.0, TAU, 20, Color(1.0, 0.96, 0.52, 0.85 * z_a), 1.6)

	if _active_htex().has(h_key):
		var blink_a := 0.42 if (invuln > 0.0 and phase == "fight" and int(t * 20.0) % 2 == 0) else 1.0
		if last_stand_active and invuln > 0.0:
			draw_circle(Vector2(px, py), 20.0 + sin(t * 14.0) * 2.5, Color(1.0, 0.88, 0.25, 0.34))
			draw_arc(Vector2(px, py), 18.0, 0.0, TAU, 20, Color(1.0, 0.96, 0.62, 0.78), 1.8)
		if dash_t > 0.0:
			draw_circle(Vector2(px, py), 18.0, Color(0.45, 0.96, 1.0, 0.38))
		if kick_t > 0.0:
			var kcol := Color(1.0, 0.92, 0.24, 0.48) if kick_dmg == 4 else Color(1.0, 0.38, 0.46, 0.34)
			draw_circle(Vector2(px, py), 16.0 + float(kick_dmg - 2) * 3.0, kcol)
			draw_arc(Vector2(px, py), 17.0 + float(kick_dmg - 2) * 2.5, 0.0, TAU, 20, Color(1.0, 0.96, 0.58, 0.72), 1.6)
		if kick_charging:
			var cc_col := Color(1.0, 0.94, 0.28) if kick_charge >= 0.62 else (Color(1.0, 0.62, 0.24) if kick_charge >= 0.30 else Color(1.0, 0.42, 0.50))
			draw_circle(Vector2(px, py), 12.0 + kick_charge * 10.0, Color(cc_col.r, cc_col.g, cc_col.b, 0.22 + kick_charge * 0.16))
			draw_rect(Rect2(px - 16.0, py - 27.0, 32.0, 4.5), Color(0, 0, 0, 0.85))
			draw_rect(Rect2(px - 15.0, py - 26.0, 30.0 * kick_charge, 2.5), cc_col)
			draw_rect(Rect2(px - 6.0, py - 27.0, 1.0, 4.5), Color(1, 1, 1, 0.65))
			draw_rect(Rect2(px + 3.6, py - 27.0, 1.0, 4.5), Color(1, 1, 1, 0.85))
			if kick_charge >= 0.62:
				draw_string(font, Vector2(px - 18.0, py - 30.0), "MAX 4!", HORIZONTAL_ALIGNMENT_CENTER, 36, 7, Color(1.0, 0.96, 0.38))
		if blocking:
			var b_rad: float = (16.5 if block_hit_t > 0.14 else 14.0) if block_hit_t > 0.0 else 12.0
			var bc_col := Color(0.78, 0.98, 1.0, 0.65 if block_hit_t > 0.14 else (0.45 if block_hit_t > 0.0 else 0.30))
			draw_arc(Vector2(px + facing * 6.0, py - 2.0), b_rad, -PI * 0.45 if facing >= 0.0 else PI * 0.55, PI * 0.45 if facing >= 0.0 else PI * 1.45, 12, bc_col, 2.8 if block_hit_t > 0.0 else 1.8)
		var hurt_jx: float = (sin(t * 70.0) * 1.4) if hero_hurt_t > 0.0 else 0.0
		var hero_mod := Color(1.16, 0.86, 0.88, blink_a) if (hero_hurt_t > 0.0 and int(t * 24.0) % 2 == 0) else Color(1.0, 1.0, 1.0, blink_a)
		_draw_hero_spr(h_key, Vector2(px + web_wiggle + hurt_jx, py), facing < 0.0, 1.0, hero_mod)
		# Dynamic Sega Genesis 16-bit SPRITE saber slash animation (and rapid spin during "НА ТАРАН!")
		if hero_skin == "nut" and (nut_slash_t > 0.0 or nut_ram_t > 0.0):
			var is_s: bool = nut_slash_t > 0.0
			var sd: float = nut_slash_dir if is_s else nut_ram_dir
			var prog: float = clampf(1.0 - nut_slash_t / 0.26, 0.0, 1.0) if is_s else fmod(t * 11.0, 1.0)
			if nut_slash_fx_tex.size() >= 4:
				var fidx := clampi(int(prog * 4.0), 0, 3)
				var stex: Texture2D = nut_slash_fx_tex[fidx]
				var fx_sc := 1.06 if is_s else 0.88
				var fx_tint := Color.WHITE
				if String(ext_store.get("fx_skin", "default")) != "default":
					var sfxc: Color = _cur_fx()["saber"]
					fx_tint = Color(sfxc.r, sfxc.g, sfxc.b, 0.96)
				_draw_spr(stex, Vector2(px + sd * (24.0 if is_s else 16.0), py - 2.0), sd < 0.0, fx_sc, fx_tint)
			else:
				var fade: float = clampf(nut_slash_t / 0.14, 0.0, 1.0) if is_s else 0.72
				draw_arc(Vector2(px + sd * 14.0, py - 2.0), 42.0, -1.1 if sd >= 0.0 else PI - 1.1, 1.1 if sd >= 0.0 else PI + 1.1, 14, Color(1.0, 0.88, 0.30, 0.86 * fade), 4.0)
		# Wrapped spider-silk cocoon + Left/Right mash struggle meter when webbed!
		if web_t > 0.0 and phase == "fight":
			var wx: float = px + web_wiggle
			draw_line(Vector2(wx - 13.0, py - 10.0), Vector2(wx + 13.0, py + 9.0), Color(0.95, 0.96, 1.0, 0.92), 1.8)
			draw_line(Vector2(wx + 13.0, py - 10.0), Vector2(wx - 13.0, py + 9.0), Color(0.95, 0.96, 1.0, 0.92), 1.8)
			draw_line(Vector2(wx - 15.0, py), Vector2(wx + 15.0, py + 1.0), Color(0.86, 0.84, 1.0, 0.88), 2.0)
			draw_line(Vector2(wx - 11.0, py + 5.0), Vector2(wx + 11.0, py + 4.0), Color(0.98, 0.98, 1.0, 0.82), 1.5)
			draw_line(Vector2(wx - 10.0, py + 14.0), Vector2(wx - 22.0, py + 16.0), Color(0.90, 0.88, 1.0, 0.65), 1.2)
			draw_line(Vector2(wx + 10.0, py + 14.0), Vector2(wx + 22.0, py + 16.0), Color(0.90, 0.88, 1.0, 0.65), 1.2)
			# Struggle bar + alternating A/D prompt above hero
			draw_rect(Rect2(wx - 18.0, py - 30.0, 36.0, 5.0), Color(0, 0, 0, 0.88))
			draw_rect(Rect2(wx - 17.0, py - 29.0, 34.0 * clampf(web_break, 0.0, 1.0), 3.0), Color(0.75, 0.96, 1.0))
			var flash_l: bool = (web_last_dir != -1)
			draw_string(font, Vector2(wx - 28.0, py - 33.0), "←A", HORIZONTAL_ALIGNMENT_CENTER, 20, 7, Color(1.0, 0.96, 0.42) if flash_l else Color(0.65, 0.65, 0.72))
			draw_string(font, Vector2(wx + 8.0, py - 33.0), "D→", HORIZONTAL_ALIGNMENT_CENTER, 20, 7, Color(1.0, 0.96, 0.42) if not flash_l else Color(0.65, 0.65, 0.72))

	# Particles & small flying red hero blood droplets (never stain surfaces!)
	for pt in particles:
		var pa: float = clampf(pt["life"] / pt["max"], 0.0, 1.0)
		var pc2: Color = pt["col"]
		var s: float = pt["s"]
		draw_rect(Rect2(pt["x"] - s * 0.5, pt["y"] - s * 0.5, s, s), Color(pc2.r, pc2.g, pc2.b, pa))
	for bd in hero_blood:
		var bda: float = clampf(float(bd["life"]) / float(bd["max"]), 0.0, 1.0)
		var bdc: Color = bd["col"]
		var bds: float = float(bd["s"])
		draw_rect(Rect2(float(bd["x"]) - bds * 0.5, float(bd["y"]) - bds * 0.5, bds, bds), Color(bdc.r, bdc.g, bdc.b, bda))
	# 1x1x1x1 Rotten Zombies, Mass Infection crescent waves & Entanglement Venomshank swords!
	for z in one_x_minions:
		if not one_x_minion_tex.is_empty():
			var ztex: Texture2D = one_x_minion_tex[int(t * 7.0) % one_x_minion_tex.size()]
			_draw_spr(ztex, Vector2(float(z["x"]), float(z["y"])), float(z["facing"]) < 0.0, 1.0, Color(1, 1, 1, 0.95))
		var zmhp: int = maxi(1, int(z.get("max_hp", 5)))
		var zhp: int = clampi(int(z["hp"]), 0, zmhp)
		draw_rect(Rect2(float(z["x"]) - 11.0, float(z["y"]) - 21.0, 22.0, 3.0), Color(0.05, 0.10, 0.06, 0.88))
		draw_rect(Rect2(float(z["x"]) - 10.0, float(z["y"]) - 20.0, 20.0 * float(zhp) / float(zmhp), 1.5), Color(0.28, 1.0, 0.42))
	for w in one_x_waves:
		if not one_x_wave_tex.is_empty():
			var wtex: Texture2D = one_x_wave_tex[int(t * 14.0) % one_x_wave_tex.size()]
			_draw_spr(wtex, Vector2(float(w["x"]), float(w["y"])), float(w["dir"]) < 0.0, 1.08, Color(1, 1, 1, 0.96))
	for sw in one_x_swords:
		if one_x_sword_tex != null:
			_draw_spr(one_x_sword_tex, Vector2(float(sw["x"]), float(sw["y"])), float(sw["dir"]) < 0.0, 1.0, Color(1, 1, 1, 0.98))

	# Status overlays (in world coordinates for Backrooms brownout; frost/web after transform pop!)
	if cur_arena == "backrooms" and backrooms_dim > 0.01:
		draw_rect(Rect2(-320, -200, ARENA_W + 640, H + 400), Color(0.08, 0.06, 0.02, clampf(backrooms_dim, 0.0, 0.62)))

	# Popups
	for pp in popups:
		var pc3: Color = pp["col"]
		draw_string(font, Vector2(pp["x"] - 22, pp["y"]), pp["txt"], HORIZONTAL_ALIGNMENT_CENTER, 48, 8, Color(pc3.r, pc3.g, pc3.b, clampf(pp["life"], 0.0, 1.0)))

	# Enemy combat speech bubbles!
	for sb in speech_bubbles:
		var sba := clampf(float(sb["life"]) / maxf(0.3, float(sb["max"])), 0.0, 1.0)
		var txt_s: String = sb["txt"]
		var bw := clampf(float(txt_s.length()) * 4.7 + 12.0, 48.0, 156.0)
		var bh := 15.0
		var bx := clampf(float(sb["x"]) - bw * 0.5, 6.0, ARENA_W - bw - 6.0)
		var by := clampf(float(sb["y"]) - bh, 26.0, FLOOR_Y - 38.0)
		var sbc: Color = sb["col"]
		draw_rect(Rect2(bx, by, bw, bh), Color(0.06, 0.04, 0.12, 0.90 * sba))
		draw_rect(Rect2(bx, by, bw, bh), Color(sbc.r, sbc.g, sbc.b, 0.95 * sba), false, 1.2)
		draw_string(font, Vector2(bx + 2.0, by + 10.5), txt_s, HORIZONTAL_ALIGNMENT_CENTER, int(bw) - 4, 7, Color(1.0, 1.0, 1.0, sba))

	_cur_off = _view_off
	_cur_scale = _view_scale
	draw_set_transform(_cur_off, 0.0, Vector2(_view_scale, _view_scale))

	if phase == "fight" or phase == "sandbox":
		if wave_event == "blackout":
			# Pitch-black darkness: ONLY the hero emits light; zero sweeping beams!
			var h_scr := (Vector2(px, py) - cam_focus) * cam_zoom + Vector2(W * 0.5, H * 0.5)
			var l_rad: float = 104.0 * cam_zoom
			var l_rect := Rect2(h_scr.x - l_rad, h_scr.y - l_rad, l_rad * 2.0, l_rad * 2.0)
			if blackout_tex != null:
				draw_texture_rect(blackout_tex, l_rect, false)
			else:
				draw_rect(Rect2(0, 0, W, H), Color(0.0, 0.0, 0.0, 1.0))
			var bx0: float = maxf(0.0, l_rect.position.x)
			var bx1: float = minf(W, l_rect.position.x + l_rect.size.x)
			var by0: float = maxf(0.0, l_rect.position.y)
			var by1: float = minf(H, l_rect.position.y + l_rect.size.y)
			if by0 > 0.0:
				draw_rect(Rect2(0, 0, W, by0), Color(0.0, 0.0, 0.0, 1.0))
			if by1 < H:
				draw_rect(Rect2(0, by1, W, H - by1), Color(0.0, 0.0, 0.0, 1.0))
			if bx0 > 0.0:
				draw_rect(Rect2(0, by0, bx0, by1 - by0), Color(0.0, 0.0, 0.0, 1.0))
			if bx1 < W:
				draw_rect(Rect2(bx1, by0, W - bx1, by1 - by0), Color(0.0, 0.0, 0.0, 1.0))
			# Subtle warm light halo strictly around the hero
			draw_circle(h_scr, 34.0 * cam_zoom, Color(1.0, 0.94, 0.80, 0.08))
			# Draw EXACT lore-colored enemy eyes anchored to every living enemy's true sprite eye position!
			for be in enemies:
				if bool(be.get("dead", false)):
					continue
				var eid := String(be["id"])
				var e_info: Dictionary = GunsawRiftExt.ENEMY_EYES.get(eid, {"dx": 2.0, "dy": -3.2, "col": Color(1.0, 0.86, 0.25), "mode": "one"})
				var e_dir: float = -1.0 if float(be.get("dir", 1.0)) < 0.0 else 1.0
				var e_sc: float = 1.28 if bool(be.get("elite", false)) else 1.0
				var e_yoff: float = -4.0 if bool(be.get("elite", false)) else 0.0
				var e_dx: float = float(e_info["dx"]) * e_dir * e_sc
				var e_dy: float = float(e_info["dy"]) * e_sc + e_yoff
				var e_base := (Vector2(float(be["x"]), float(be["y"])) - cam_focus) * cam_zoom + Vector2(W * 0.5, H * 0.5)
				var e_pos := e_base + Vector2(e_dx, e_dy) * cam_zoom
				var e_col: Color = e_info["col"]
				var e_mode := String(e_info["mode"])
				var e_flick: float = 0.88 + 0.12 * sin(t * 9.0 + float(be["x"]) * 0.11)
				var e_glow := Color(e_col.r, e_col.g, e_col.b, 0.28 * e_flick)
				var e_core := Color(e_col.r, e_col.g, e_col.b, 0.98)
				if e_mode == "four":
					var cx4: float = (float(e_info["dx"]) - 0.6) * e_dir * e_sc
					var c4 := e_base + Vector2(cx4, e_dy) * cam_zoom
					for eo in [Vector2(-1.0, -1.2), Vector2(1.0, -1.2), Vector2(-1.0, 0.8), Vector2(1.0, 0.8)]:
						var p4 := c4 + Vector2(eo.x * e_dir, eo.y) * e_sc * cam_zoom
						draw_circle(p4, 2.3 * e_sc * cam_zoom, e_glow)
						draw_rect(Rect2(p4.x - 0.7 * e_sc * cam_zoom, p4.y - 0.7 * e_sc * cam_zoom, 1.4 * e_sc * cam_zoom, 1.4 * e_sc * cam_zoom), e_core)
				elif e_mode == "six":
					draw_circle(e_pos, 3.8 * e_sc * cam_zoom, e_glow)
					draw_circle(e_pos, 1.45 * e_sc * cam_zoom, e_core)
					draw_rect(Rect2(e_pos.x + 0.2 * e_dir * cam_zoom, e_pos.y - 0.9 * cam_zoom, 0.9 * cam_zoom, 0.9 * cam_zoom), Color(1.0, 1.0, 1.0, 0.92))
					var c6 := e_base + Vector2((float(e_info["dx"]) - 0.6) * e_dir * e_sc, e_dy) * cam_zoom
					for eo in [Vector2(-2.4, -2.0), Vector2(-2.0, 1.0), Vector2(1.0, -2.8), Vector2(2.8, -1.8)]:
						var p6 := c6 + Vector2(eo.x * e_dir, eo.y) * e_sc * cam_zoom
						draw_circle(p6, 1.9 * e_sc * cam_zoom, e_glow)
						draw_rect(Rect2(p6.x - 0.6 * e_sc * cam_zoom, p6.y - 0.6 * e_sc * cam_zoom, 1.2 * e_sc * cam_zoom, 1.2 * e_sc * cam_zoom), e_core)
				elif e_mode == "slit":
					draw_circle(e_pos, 3.6 * e_sc * cam_zoom, e_glow)
					draw_rect(Rect2(e_pos.x - 0.7 * e_sc * cam_zoom, e_pos.y - 1.7 * e_sc * cam_zoom, 1.4 * e_sc * cam_zoom, 3.4 * e_sc * cam_zoom), e_core)
				else:
					draw_circle(e_pos, 4.0 * e_sc * cam_zoom, e_glow)
					draw_circle(e_pos, 1.45 * e_sc * cam_zoom, e_core)
					draw_rect(Rect2(e_pos.x - 0.4 * cam_zoom, e_pos.y - 0.9 * cam_zoom, 0.9 * cam_zoom, 0.9 * cam_zoom), Color(1.0, 1.0, 1.0, 0.85))
		elif wave_event == "blood_rain":
			draw_rect(Rect2(0, 0, W, H), Color(0.28, 0.02, 0.05, 0.16))
		if frost_t > 0.0:
			draw_rect(Rect2(0, 0, W, H), Color(0.55, 0.94, 1.0, 0.25), false, 8.0)
		if web_t > 0.0:
			for i in range(6):
				draw_line(Vector2(0, i * 54.0), Vector2(W, H - i * 40.0), Color(0.95, 0.97, 1.0, 0.22), 1.5)
		if trauma_a > 0.04:
			var pulse_t: float = 0.55 + 0.45 * pow(maxf(0.0, sin(t * (5.0 + trauma_a * 4.0))), 4.0)
			var va: float = trauma_a * pulse_t * 0.48
			draw_rect(Rect2(0, 0, W, 26), Color(0.65, 0.02, 0.08, va))
			draw_rect(Rect2(0, H - 26, W, 26), Color(0.65, 0.02, 0.08, va))
			draw_rect(Rect2(0, 0, 26, H), Color(0.65, 0.02, 0.08, va))
			draw_rect(Rect2(W - 26, 0, 26, H), Color(0.65, 0.02, 0.08, va))
		var s_ri: int = GunsawRiftExt.style_rank_idx(style_pts)
		if s_ri >= 4 and phase == "fight":
			var s_col: Color = GunsawRiftExt.STYLE_RANKS[s_ri]["col"]
			draw_rect(Rect2(0, 0, W, H), Color(s_col.r, s_col.g, s_col.b, 0.10 + 0.08 * sin(t * 9.0)), false, 5.0)
		_draw_low_hp_fx(font)
		if not (paused and photo_hide_hud):
			_draw_hud(font)
			if phase == "sandbox":
				_draw_sandbox_ui(font)
			elif wave_delay_t > 0.0:
				_draw_intermission_preview(font)
		# Achievement unlock toast banner (bottom right)
		if not ach_toasts.is_empty():
			var at_d: Dictionary = ach_toasts[0]
			var at_a := clampf(float(at_d["life"]), 0.0, 1.0)
			draw_rect(Rect2(W - 190, H - 56, 182, 26), Color(0.06, 0.05, 0.12, 0.92 * at_a))
			draw_rect(Rect2(W - 190, H - 56, 182, 26), Color(at_d["col"].r, at_d["col"].g, at_d["col"].b, at_a), false, 1.5)
			draw_string(font, Vector2(W - 184, H - 45), "★ АЧИВКА ОТКРЫТА!", HORIZONTAL_ALIGNMENT_LEFT, 172, 6, Color(1.0, 0.92, 0.42, at_a))
			draw_string(font, Vector2(W - 184, H - 35), String(at_d["title"]), HORIZONTAL_ALIGNMENT_LEFT, 172, 8, Color(1.0, 1.0, 1.0, at_a))
		# Pause / Photo-Mode control strip!
		if paused:
			if photo_msg_t > 0.0:
				draw_string(font, Vector2(0, 26), photo_msg, HORIZONTAL_ALIGNMENT_CENTER, W, 7, Color(0.65, 1.0, 0.72))
			if not photo_hide_hud:
				draw_rect(Rect2(96, H - 34, W - 192, 24), Color(0.04, 0.04, 0.10, 0.88))
				draw_rect(Rect2(96, H - 34, W - 192, 24), Color(0.55, 0.92, 1.0), false, 1.2)
				draw_string(font, Vector2(96, H - 19), "ПАУЗА / ФОТО  •  [P/SPACE] Продолжить  •  [H] Скрыть HUD  •  [+/-] Зум %.1f×  •  [A/D/W] Камера  •  [S] Снимок" % photo_zoom, HORIZONTAL_ALIGNMENT_CENTER, W - 192, 6, Color(0.92, 0.97, 1.0))
	elif phase == "time_money_result":
		_draw_time_money_result(font)
	elif phase == "setup":
		_draw_setup_overlay(font)
	elif phase == "last_stand":
		var txt_ls: String = "ПОСЛЕДНИЙ СТЕНД!" if last_stand_t >= 0.72 else "СВЯТОЙ АПЕЛЬСИН..."
		draw_string(font, Vector2(0, 52), txt_ls, HORIZONTAL_ALIGNMENT_CENTER, W, 16, Color(1.0, 0.90, 0.32))
		if last_stand_t >= 0.72:
			draw_string(font, Vector2(0, 72), "HP ВОССТАНОВЛЕНО  •  НЕУЯЗВИМОСТЬ 3с", HORIZONTAL_ALIGNMENT_CENTER, W, 9, Color(1.0, 0.98, 0.80))
	elif phase == "cutscene":
		_draw_cutscene(font)
	elif phase == "win":
		_draw_win(font)
	elif phase == "gameover":
		_draw_gameover(font)
	elif phase == "roza_ending":
		_draw_roza_ending(font)
	elif phase == "gk_menu":
		_draw_gk_menu(font)

	if flash_a > 0.01:
		draw_rect(Rect2(0, 0, W, H), Color(flash_col.r, flash_col.g, flash_col.b, flash_a))


func _draw_parallax_layer(tex_key: String, scroll_px: float, bottom_y: float, scale_y: float, mod: Color) -> void:
	if not env_tex.has(tex_key):
		return
	var tex: Texture2D = env_tex[tex_key]
	var tw := float(tex.get_width()) * scale_y
	var th := float(tex.get_height()) * scale_y
	if tw <= 1.0:
		return
	var ox := fposmod(scroll_px, tw) - tw - 180.0
	while ox < ARENA_W + 220.0:
		draw_texture_rect(tex, Rect2(ox, bottom_y - th, tw + 1.0, th), false, mod)
		ox += tw


func _draw_rift_arena() -> void:
	if cur_arena == "xmas":
		_draw_xmas_arena()
		_draw_gibs_and_stains()
		return
	elif cur_arena == "exe":
		_draw_exe_arena()
		_draw_gibs_and_stains()
		return
	elif cur_arena == "backrooms":
		_draw_backrooms_arena()
		_draw_gibs_and_stains()
		return
	elif cur_arena == "sfoth":
		_draw_sfoth_arena()
		_draw_gibs_and_stains()
		return

	# Deep multi-layer dimensional sky (generous overdraw for edge Last Stand zoom!)
	draw_rect(Rect2(-320, -200, ARENA_W + 640, H + 400), Color(0.05, 0.02, 0.10))
	draw_rect(Rect2(-320, -200, ARENA_W + 640, 395), Color(0.09, 0.03, 0.16, 0.65))
	draw_rect(Rect2(-320, 195, ARENA_W + 640, 80), Color(0.14, 0.04, 0.18, 0.55))

	# Pulsing dimensional tear eye in sky — synced to LIVE BGM bass & beat kicks!
	var cx_rift := ARENA_W * 0.5
	var pulse := 0.5 + 0.5 * sin(t * 2.6)
	var b_boost := music_bass * 42.0 + beat_pulse * 22.0
	draw_circle(Vector2(cx_rift, 118.0), 165.0 + pulse * 14.0 + b_boost, Color(0.48, 0.08, 0.34, 0.14 + music_bass * 0.14))
	draw_circle(Vector2(cx_rift, 118.0), 106.0 + pulse * 10.0 + b_boost * 0.72, Color(0.88, 0.16, 0.36, 0.18 + beat_pulse * 0.16))
	draw_circle(Vector2(cx_rift, 118.0), 60.0 + pulse * 6.0 + b_boost * 0.45, Color(1.0, 0.42, 0.28, 0.16 + music_mid * 0.20))
	draw_line(Vector2(cx_rift, 18.0), Vector2(cx_rift + sin(t * 4.0) * 6.0, 118.0), Color(1.0, 0.55, 0.85, 0.48 + music_high * 0.42), 3.0 + beat_pulse * 2.5)
	draw_line(Vector2(cx_rift + sin(t * 4.0) * 6.0, 118.0), Vector2(cx_rift - sin(t * 3.2) * 5.0, 214.0), Color(1.0, 0.55, 0.85, 0.35 + music_mid * 0.38), 2.0 + beat_pulse * 1.5)

	var cam_shift := cam_x - ARENA_W * 0.5
	_draw_parallax_layer("gg_bg_far", -cam_shift * 0.12 - t * 2.2, FLOOR_Y - 52.0, 1.0, Color(0.84, 0.72, 1.0, 0.82))

	# 16 Music-Reactive Neon Spectrum Equalizer Bars spanning wider center!
	var eq_count := spec_bands.size()
	if eq_count == 16:
		var bw_eq := 30.0
		var gap_eq := 10.0
		var start_x := (ARENA_W - (float(eq_count) * (bw_eq + gap_eq) - gap_eq)) * 0.5
		for i in range(eq_count):
			var v: float = spec_bands[i]
			var bh_eq: float = 6.0 + v * 116.0
			var bx_eq: float = start_x + float(i) * (bw_eq + gap_eq)
			var bar_col := Color(0.28, 0.88, 1.0, 0.22 + v * 0.30).lerp(Color(1.0, 0.22, 0.54, 0.36 + v * 0.34), v)
			draw_rect(Rect2(bx_eq, FLOOR_Y - bh_eq, bw_eq, bh_eq), bar_col)
			draw_rect(Rect2(bx_eq, FLOOR_Y - bh_eq, bw_eq, 3.0), Color(1.0, 0.86, 0.98, 0.42 + v * 0.55))

	_draw_parallax_layer("gg_bg_mid", -cam_shift * 0.24 - t * 4.2, FLOOR_Y + 2.0, 1.0, Color(0.92, 0.84, 1.0, 0.92))
	_draw_parallax_layer("gg_bg_near", -cam_shift * 0.38 - t * 6.5, FLOOR_Y + 2.0, 0.88, Color(0.95, 0.90, 1.0, 0.90))

	# Broken obsidian pillars spread across 960px
	var pillars := [Rect2(24, 52, 26, 222), Rect2(190, 92, 22, 182), Rect2(362, 74, 24, 200), Rect2(574, 74, 24, 200), Rect2(748, 86, 22, 188), Rect2(908, 48, 28, 226)]
	for pr in pillars:
		draw_rect(pr, Color(0.08, 0.06, 0.14, 0.72))
		draw_rect(Rect2(pr.position.x + 2, pr.position.y, 3, pr.size.y), Color(0.32, 0.18, 0.44, 0.55 + music_mid * 0.30))
		draw_rect(Rect2(pr.end.x - 4, pr.position.y, 2, pr.size.y), Color(0.95, 0.25, 0.48, 0.32 + beat_pulse * 0.48))
		var r_idx := 0
		for ry in range(int(pr.position.y) + 22, int(FLOOR_Y) - 18, 28):
			var band_v: float = spec_bands[r_idx % 16] if spec_bands.size() == 16 else 0.3
			draw_rect(Rect2(pr.position.x + 8, ry, 10, 2.5), Color(1.0, 0.32 + band_v * 0.42, 0.58, 0.28 + band_v * 0.70))
			r_idx += 1

	for bl in bolts:
		var ba: float = bl["life"] / bl["max"]
		var bc: Color = bl["col"]
		draw_polyline(bl["pts"], Color(bc.r, bc.g, bc.b, ba * 0.95), 2.2)

	for em in embers:
		var em_c: Color = em["col"]
		var em_s: float = float(em["s"]) * (1.0 + beat_pulse * 0.48)
		draw_rect(Rect2(em["x"], em["y"], em_s, em_s), Color(em_c.r, em_c.g, em_c.b, minf(1.0, em_c.a + beat_pulse * 0.32)))

	if env_tex.has("gg_tile_floor_top"):
		var ftop: Texture2D = env_tex["gg_tile_floor_top"]
		var fx := -256.0
		while fx < ARENA_W + 256.0:
			draw_texture_rect(ftop, Rect2(fx, FLOOR_Y, 64.0, 64.0), false, Color.WHITE)
			fx += 64.0
	else:
		draw_rect(Rect2(-320, FLOOR_Y, ARENA_W + 640, H - FLOOR_Y + 200), Color(0.09, 0.06, 0.15))
	draw_rect(Rect2(-320, FLOOR_Y + 64, ARENA_W + 640, 200), Color(0.06, 0.04, 0.10))
	for gx in range(-160, int(ARENA_W) + 200, 48):
		draw_line(Vector2(ARENA_W * 0.5 + (gx - ARENA_W * 0.5) * 0.65, FLOOR_Y), Vector2(gx, H), Color(0.95, 0.22, 0.52, 0.14 + music_bass * 0.28), 1.0 + beat_pulse * 0.6)
	draw_rect(Rect2(-320, FLOOR_Y, ARENA_W + 640, 2.5), Color(1.0, 0.28 + beat_pulse * 0.35, 0.54 + beat_pulse * 0.2, 0.82))
	draw_rect(Rect2(-320, FLOOR_Y + 2.5, ARENA_W + 640, 1.5), Color(0.45, 0.92, 1.0, 0.42 + music_bass * 0.38))

	for pl in PLATS:
		draw_rect(Rect2(pl.position.x, pl.position.y + 4, pl.size.x, pl.size.y), Color(0.04, 0.03, 0.09, 0.68))
		if env_tex.has("gg_tile_plat_top"):
			var ptex: Texture2D = env_tex["gg_tile_plat_top"]
			var ppx: float = pl.position.x
			while ppx < pl.end.x:
				var pw: float = minf(32.0, pl.end.x - ppx)
				draw_texture_rect_region(ptex, Rect2(ppx, pl.position.y, pw, pl.size.y), Rect2(0, 0, pw, 16), Color.WHITE)
				ppx += pw
		else:
			draw_rect(pl, Color(0.18, 0.19, 0.34))
		if env_tex.has("gg_tile_rail"):
			var rtex: Texture2D = env_tex["gg_tile_rail"]
			var rrx: float = pl.position.x
			while rrx < pl.end.x:
				var rw: float = minf(32.0, pl.end.x - rrx)
				draw_texture_rect_region(rtex, Rect2(rrx, pl.position.y, rw, 3.0), Rect2(0, 0, rw, 4), Color.WHITE)
				rrx += rw
		draw_rect(Rect2(pl.position.x + 2, pl.end.y - 1.5, pl.size.x - 4, 1.5), Color(1.0, 0.30, 0.58, 0.68))

	_draw_gibs_and_stains()


func _draw_xmas_arena() -> void:
	# Sega Genesis Ice-Cap Festive Twilight Sky + parallax pixel layers!
	draw_rect(Rect2(-320, -200, ARENA_W + 640, H + 400), Color(0.03, 0.05, 0.18))
	var cam_shift: float = cam_x - ARENA_W * 0.5
	_draw_parallax_layer("gg_xmas_bg_far", -cam_shift * 0.12 - t * 2.0, FLOOR_Y - 12.0, 1.75, Color.WHITE)
	_draw_parallax_layer("gg_xmas_bg_mid", -cam_shift * 0.28 - t * 3.8, FLOOR_Y + 2.0, 1.15, Color.WHITE)
	# Subtle music-reactive aurora pulse shimmer across top sky
	draw_rect(Rect2(-320, 0, ARENA_W + 640, 86), Color(0.24, 0.96, 0.72, 0.04 + beat_pulse * 0.08))

	# GIANT 16-bit Pixel-Art Centerpiece Christmas Tree + Star Pulse!
	var gtx: float = ARENA_W * 0.5
	if env_tex.has("gg_xmas_tree"):
		var ttex: Texture2D = env_tex["gg_xmas_tree"]
		var tw_t: float = float(ttex.get_width()) * 1.38
		var th_t: float = float(ttex.get_height()) * 1.38
		draw_texture_rect(ttex, Rect2(gtx - tw_t * 0.5, FLOOR_Y - th_t, tw_t, th_t), false, Color.WHITE)
		draw_circle(Vector2(gtx, FLOOR_Y - th_t + 19.0), 14.0 + beat_pulse * 7.0, Color(1.0, 0.90, 0.28, 0.28 + beat_pulse * 0.20))

	# Candy-cane 16-bit pixel side pillars
	if env_tex.has("gg_xmas_pillar"):
		var cctex: Texture2D = env_tex["gg_xmas_pillar"]
		for ccx in [18.0, 918.0]:
			var cy0: float = 42.0
			while cy0 < FLOOR_Y:
				var ch0: float = minf(64.0, FLOOR_Y - cy0)
				draw_texture_rect_region(cctex, Rect2(ccx, cy0, 24.0, ch0), Rect2(0, 0, 24, ch0), Color.WHITE)
				cy0 += 64.0

	# Draped warm garland string lights across the arena!
	for gi in range(0, int(ARENA_W), 160):
		var p_prev := Vector2(float(gi), 46.0)
		for step in range(1, 9):
			var u := float(step) / 8.0
			var cur := Vector2(float(gi) + u * 160.0, 46.0 + sin(u * PI) * 26.0)
			draw_line(p_prev, cur, Color(0.10, 0.18, 0.14), 1.8)
			var lc: Color = [Color(1.0, 0.30, 0.28), Color(1.0, 0.88, 0.30), Color(0.32, 0.96, 0.65), Color(0.38, 0.82, 1.0)][(step + gi / 160 + int(t * 2.0)) % 4]
			draw_circle(cur, 3.5, Color(lc.r, lc.g, lc.b, 0.28 + beat_pulse * 0.16))
			draw_circle(cur, 1.9, lc)
			p_prev = cur

	# Sonic Ice-Cap checkered frosted brick floor!
	if env_tex.has("gg_xmas_floor"):
		var xftex: Texture2D = env_tex["gg_xmas_floor"]
		var xfx: float = -256.0
		while xfx < ARENA_W + 256.0:
			draw_texture_rect(xftex, Rect2(xfx, FLOOR_Y, 64.0, 64.0), false, Color.WHITE)
			xfx += 64.0
	else:
		draw_rect(Rect2(-320, FLOOR_Y, ARENA_W + 640, H - FLOOR_Y + 200), Color(0.16, 0.22, 0.36))
	draw_rect(Rect2(-320, FLOOR_Y + 64, ARENA_W + 640, 200), Color(0.06, 0.12, 0.24))

	# Beveled cedar snow-capped platforms with icicles!
	for pl in PLATS:
		draw_rect(Rect2(pl.position.x, pl.position.y + 4, pl.size.x, pl.size.y), Color(0.04, 0.08, 0.18, 0.62))
		if env_tex.has("gg_xmas_plat"):
			var xptex: Texture2D = env_tex["gg_xmas_plat"]
			var xpx: float = pl.position.x
			while xpx < pl.end.x:
				var pw: float = minf(32.0, pl.end.x - xpx)
				draw_texture_rect_region(xptex, Rect2(xpx, pl.position.y - 2, pw, 14.0), Rect2(0, 0, pw, 14), Color.WHITE)
				xpx += pw
		else:
			draw_rect(pl, Color(0.42, 0.26, 0.14))

	# Falling snowflakes
	for sf in snow_flakes:
		draw_rect(Rect2(sf["x"], sf["y"], sf["s"], sf["s"]), Color(0.96, 0.99, 1.0, 0.85))


func _draw_exe_arena() -> void:
	# Sega Genesis corrupted Sonic.exe bleeding crimson sky + parallax ruins!
	draw_rect(Rect2(-320, -200, ARENA_W + 640, H + 400), Color(0.03, 0.0, 0.02))
	var cam_shift: float = cam_x - ARENA_W * 0.5
	_draw_parallax_layer("gg_exe_bg_far", -cam_shift * 0.12 - t * 2.0, FLOOR_Y - 12.0, 1.75, Color.WHITE)
	# Ominous pulsing blood eclipse sun
	var ex_c := Vector2(ARENA_W * 0.5, 92.0)
	draw_circle(ex_c, 84.0 + music_bass * 24.0 + beat_pulse * 12.0, Color(0.75, 0.02, 0.06, 0.22 + beat_pulse * 0.14))
	draw_circle(ex_c, 52.0 + sin(t * 2.2) * 3.0, Color(0.96, 0.08, 0.12, 0.52))
	draw_circle(ex_c, 38.0, Color(0.05, 0.0, 0.02))
	_draw_parallax_layer("gg_exe_bg_mid", -cam_shift * 0.28 - t * 3.4, FLOOR_Y + 2.0, 1.25, Color.WHITE)
	# Faint creeping red scan static lines
	for si in range(6):
		var sy0 := fmod(float(si) * 51.0 + t * (48.0 + float(si) * 14.0), FLOOR_Y)
		draw_rect(Rect2(-120, sy0, ARENA_W + 240, 1.2), Color(1.0, 0.08, 0.14, 0.08 + beat_pulse * 0.10))

	# 11 SEGA GENESIS EXE EYEBALL FLOWERS — PUPILS TRACK HERO (px, py) LIVE!!
	var fh_open: Texture2D = env_tex.get("gg_exe_flower_head", null)
	var fh_shut: Texture2D = env_tex.get("gg_exe_flower_closed", null)
	for ef in exe_flowers:
		var bx: float = float(ef["x"])
		var fh: float = float(ef["h"])
		var fr: float = float(ef["r"])
		var sway: float = sin(t * 1.9 + float(ef["ph"])) * 4.5
		var head := Vector2(bx + sway, FLOOR_Y - fh)
		draw_line(Vector2(bx, FLOOR_Y), head, Color(0.10, 0.18, 0.08), 3.8)
		draw_line(Vector2(bx, FLOOR_Y), head, Color(0.55, 0.06, 0.10, 0.65), 1.4)
		draw_colored_polygon(PackedVector2Array([Vector2(bx, FLOOR_Y - fh * 0.42), Vector2(bx - 11.0, FLOOR_Y - fh * 0.50), Vector2(bx - 4.0, FLOOR_Y - fh * 0.34)]), Color(0.14, 0.06, 0.08))
		draw_colored_polygon(PackedVector2Array([Vector2(bx, FLOOR_Y - fh * 0.62), Vector2(bx + 11.0, FLOOR_Y - fh * 0.70), Vector2(bx + 4.0, FLOOR_Y - fh * 0.54)]), Color(0.14, 0.06, 0.08))
		var is_blink: bool = float(ef["blink_t"]) > 0.0
		var ftex: Texture2D = fh_shut if is_blink else fh_open
		var fsc: float = maxf(0.85, fr / 6.2)
		if ftex != null:
			_draw_spr(ftex, head, false, fsc, Color.WHITE)
		else:
			draw_circle(head, fr, Color(0.18, 0.02, 0.04) if is_blink else Color(0.92, 0.86, 0.84))
		if not is_blink:
			var look: Vector2 = (Vector2(px, py) - head)
			var dist_l: float = look.length()
			var off: Vector2 = (look / maxf(1.0, dist_l)) * minf(fr * 0.40, dist_l * 0.06)
			draw_circle(head + off, fr * 0.42, Color(0.05, 0.0, 0.02))
			draw_circle(head + off, fr * 0.22, Color(1.0, 0.08, 0.12))
			draw_circle(head + off + Vector2(-1.4, -1.4), maxf(1.0, fr * 0.10), Color(1.0, 0.88, 0.88))

	# Blood-Hill corrupted checkered earth floor!
	if env_tex.has("gg_exe_floor"):
		var eftex: Texture2D = env_tex["gg_exe_floor"]
		var efx: float = -256.0
		while efx < ARENA_W + 256.0:
			draw_texture_rect(eftex, Rect2(efx, FLOOR_Y - 2.0, 64.0, 64.0), false, Color.WHITE)
			efx += 64.0
	else:
		draw_rect(Rect2(-320, FLOOR_Y, ARENA_W + 640, H - FLOOR_Y + 200), Color(0.08, 0.02, 0.03))
	draw_rect(Rect2(-320, FLOOR_Y + 62, ARENA_W + 640, 200), Color(0.06, 0.01, 0.02))

	# Cracked obsidian blood-rimmed platforms!
	for pl in PLATS:
		draw_rect(Rect2(pl.position.x, pl.position.y + 4, pl.size.x, pl.size.y), Color(0.03, 0.0, 0.01, 0.72))
		if env_tex.has("gg_exe_plat"):
			var eptex: Texture2D = env_tex["gg_exe_plat"]
			var epx: float = pl.position.x
			while epx < pl.end.x:
				var pw: float = minf(32.0, pl.end.x - epx)
				draw_texture_rect_region(eptex, Rect2(epx, pl.position.y, pw, 14.0), Rect2(0, 0, pw, 14), Color.WHITE)
				epx += pw
		else:
			draw_rect(pl, Color(0.16, 0.04, 0.06))
		for dx in range(int(pl.position.x) + 10, int(pl.end.x) - 8, 22):
			draw_rect(Rect2(dx, pl.end.y + 1, 2.0, 3.0 + fmod(t * 14.0 + float(dx), 6.0)), Color(0.86, 0.04, 0.10, 0.78))


func _draw_backrooms_arena() -> void:
	# Sega Genesis 16-bit Liminal Level 0: tiled mono-yellow wallpaper, acoustic ceiling & carpet!
	draw_rect(Rect2(-320, -200, ARENA_W + 640, H + 400), Color(0.76, 0.69, 0.36))
	if env_tex.has("gg_br_wall"):
		var bwt: Texture2D = env_tex["gg_br_wall"]
		var wy0: float = 34.0
		while wy0 < FLOOR_Y:
			var wh0: float = minf(64.0, FLOOR_Y - wy0)
			var wx0: float = -256.0
			while wx0 < ARENA_W + 256.0:
				draw_texture_rect_region(bwt, Rect2(wx0, wy0, 64.0, wh0), Rect2(0, 0, 64, wh0), Color.WHITE)
				wx0 += 64.0
			wy0 += 64.0

	# Drop ceiling acoustic tiles with live flickering fluorescent panels!
	var c_on: Texture2D = env_tex.get("gg_br_ceiling", null)
	var c_off: Texture2D = env_tex.get("gg_br_ceiling_off", null)
	draw_rect(Rect2(-320, -200, ARENA_W + 640, 200), Color(0.56, 0.50, 0.28))
	if c_on != null:
		var cx0: float = -256.0
		while cx0 < ARENA_W + 256.0:
			var f_on: bool = backrooms_dim < 0.35 or sin(t * 62.0 + cx0) > 0.2
			draw_texture_rect(c_on if f_on else (c_off if c_off != null else c_on), Rect2(cx0, 0.0, 64.0, 36.0), false, Color.WHITE)
			cx0 += 64.0

	# Receding liminal corridor doorways!
	if env_tex.has("gg_br_door"):
		var bdr: Texture2D = env_tex["gg_br_door"]
		for dx in [112.0, 310.0, 560.0, 770.0]:
			draw_texture_rect(bdr, Rect2(dx, FLOOR_Y - 134.0, 68.0, 134.0), false, Color.WHITE)
	draw_rect(Rect2(-320, FLOOR_Y - 8, ARENA_W + 640, 8), Color(0.32, 0.26, 0.14))

	# Hanging gently swinging lightbulbs on thin black cords!
	var bulbs := [96.0, 224.0, 362.0, 480.0, 608.0, 742.0, 868.0]
	for bi in range(bulbs.size()):
		var bx0: float = float(bulbs[bi])
		var blen: float = 52.0 + float(bi % 3) * 16.0
		var ang: float = sin(t * 1.45 + float(bi) * 1.3) * 0.11
		var bpos := Vector2(bx0 + sin(ang) * blen, 34.0 + cos(ang) * blen)
		draw_line(Vector2(bx0, 34.0), bpos, Color(0.08, 0.07, 0.05), 1.8)
		var b_lit: bool = backrooms_dim < 0.25 or sin(t * 48.0 + float(bi) * 2.1) > -0.15
		if b_lit:
			draw_circle(bpos, 46.0, Color(1.0, 0.94, 0.58, 0.14))
			draw_circle(bpos, 22.0, Color(1.0, 0.96, 0.68, 0.28))
			draw_colored_polygon(PackedVector2Array([bpos + Vector2(-8, 4), bpos + Vector2(8, 4), Vector2(bpos.x + 56, FLOOR_Y), Vector2(bpos.x - 56, FLOOR_Y)]), Color(1.0, 0.95, 0.62, 0.07))
		draw_rect(Rect2(bpos.x - 4, bpos.y - 4, 8, 5), Color(0.24, 0.22, 0.14))
		draw_circle(bpos + Vector2(0, 3), 4.2, Color(1.0, 0.98, 0.72) if b_lit else Color(0.32, 0.28, 0.18))

	# Damp looped beige carpet floor tile!
	if env_tex.has("gg_br_floor"):
		var bftex: Texture2D = env_tex["gg_br_floor"]
		var bfx: float = -256.0
		while bfx < ARENA_W + 256.0:
			draw_texture_rect(bftex, Rect2(bfx, FLOOR_Y, 64.0, 64.0), false, Color.WHITE)
			bfx += 64.0
	else:
		draw_rect(Rect2(-320, FLOOR_Y, ARENA_W + 640, H - FLOOR_Y + 200), Color(0.46, 0.40, 0.21))
	draw_rect(Rect2(-320, FLOOR_Y + 64, ARENA_W + 640, 200), Color(0.28, 0.24, 0.12))

	# Vintage beveled brass-and-oak platforms!
	for pl in PLATS:
		draw_rect(Rect2(pl.position.x, pl.position.y + 4, pl.size.x, pl.size.y), Color(0.18, 0.15, 0.07, 0.55))
		if env_tex.has("gg_br_plat"):
			var bptex: Texture2D = env_tex["gg_br_plat"]
			var bpx: float = pl.position.x
			while bpx < pl.end.x:
				var pw: float = minf(32.0, pl.end.x - bpx)
				draw_texture_rect_region(bptex, Rect2(bpx, pl.position.y, pw, 14.0), Rect2(0, 0, pw, 14), Color.WHITE)
				bpx += pw
		else:
			draw_rect(pl, Color(0.58, 0.52, 0.28))


func _draw_sfoth_spawn(sx: float, sy: float) -> void:
	# Iconic bright yellow Roblox SpawnLocation pad with black starburst emblem!
	draw_rect(Rect2(sx - 24.0, sy - 6.0, 48.0, 7.0), Color(0.78, 0.68, 0.12))
	draw_rect(Rect2(sx - 24.0, sy - 9.0, 48.0, 4.0), Color(0.98, 0.90, 0.24))
	draw_rect(Rect2(sx - 24.0, sy - 9.0, 48.0, 7.0), Color(0.55, 0.45, 0.08), false, 1.0)
	for rx in [-16, -6, 4, 14]:
		draw_rect(Rect2(sx + rx, sy - 10.0, 6.0, 1.5), Color(1.0, 0.96, 0.48))
	# Black starburst rays in center
	for a_i in range(8):
		var ang := float(a_i) * PI * 0.25 + 0.15
		draw_line(Vector2(sx, sy - 6.0), Vector2(sx + cos(ang) * 9.0, sy - 6.0 + sin(ang) * 2.2), Color(0.08, 0.08, 0.08), 1.4)
	draw_circle(Vector2(sx, sy - 6.0), 2.0, Color(0.98, 0.90, 0.24))


func _draw_sfoth_arena() -> void:
	# 1. Fiery crimson storm sky -> rose horizon -> pale golden mist (matching image-4.png!)
	draw_rect(Rect2(-320, -200, ARENA_W + 640, H + 400), Color(0.94, 0.88, 0.56))
	draw_rect(Rect2(-320, -200, ARENA_W + 640, 290), Color(0.46, 0.05, 0.04))
	draw_rect(Rect2(-320, 90, ARENA_W + 640, 38), Color(0.76, 0.16, 0.14))
	draw_rect(Rect2(-320, 128, ARENA_W + 640, 28), Color(0.75, 0.34, 0.39))
	draw_rect(Rect2(-320, 156, ARENA_W + 640, 26), Color(0.90, 0.58, 0.38))
	draw_rect(Rect2(-320, 182, ARENA_W + 640, 32), Color(0.95, 0.84, 0.52))
	# Swirling dark/crimson storm clouds across upper sky
	for ci in range(18):
		var drift := fmod(float(ci) * 86.0 + t * (5.0 + float(ci % 3) * 2.0), ARENA_W + 460.0) - 230.0
		var cy := -60.0 + float((ci * 37) % 145)
		var cw := 72.0 + float((ci * 19) % 74)
		var ch := 16.0 + float((ci * 11) % 18)
		draw_rect(Rect2(drift, cy, cw, ch), Color(0.28, 0.03, 0.03, 0.58) if ci % 2 == 0 else Color(0.86, 0.22, 0.09, 0.45))
		draw_rect(Rect2(drift + 10.0, cy + 4.0, cw * 0.65, ch * 0.5), Color(0.96, 0.38, 0.16, 0.38))

	# 2. Distant horizon structures from image-4.png!
	# Left stepped tan staircase tower disappearing into golden mist
	for si in range(6):
		var sw := 150.0 - float(si) * 20.0
		draw_rect(Rect2(-80.0, FLOOR_Y - 26.0 - float(si) * 10.0, sw, 12.0), Color(0.58, 0.42, 0.25))
		draw_rect(Rect2(-80.0, FLOOR_Y - 26.0 - float(si) * 10.0, sw, 2.5), Color(0.76, 0.58, 0.36))
	# Center elevated golden-tan sword altar bridge!
	var ax := ARENA_W * 0.5
	draw_rect(Rect2(ax - 74.0, FLOOR_Y - 56.0, 148.0, 56.0), Color(0.56, 0.42, 0.24))
	draw_rect(Rect2(ax - 62.0, FLOOR_Y - 68.0, 124.0, 14.0), Color(0.84, 0.68, 0.42))
	draw_rect(Rect2(ax - 54.0, FLOOR_Y - 74.0, 108.0, 8.0), Color(0.94, 0.80, 0.52))
	# Right floating orange SFOTH bridge slab
	draw_rect(Rect2(ARENA_W - 190.0, FLOOR_Y - 46.0, 150.0, 10.0), Color(0.88, 0.34, 0.14))
	draw_rect(Rect2(ARENA_W - 190.0, FLOOR_Y - 46.0, 150.0, 3.0), Color(1.0, 0.52, 0.28))

	# 3. Classic Roblox orange-post & dark-grey studded guardrails along platform rim!
	for seg_v in [Rect2(12.0, FLOOR_Y - 24.0, 376.0, 5.0), Rect2(ARENA_W - 388.0, FLOOR_Y - 24.0, 376.0, 5.0)]:
		var seg: Rect2 = seg_v
		var rx: float = seg.position.x + 6.0
		while rx < seg.end.x - 4.0:
			draw_rect(Rect2(rx, FLOOR_Y - 20.0, 6.0, 20.0), Color(0.86, 0.24, 0.08))
			draw_rect(Rect2(rx + 4.0, FLOOR_Y - 20.0, 2.0, 20.0), Color(0.55, 0.12, 0.04))
			rx += 22.0
		draw_rect(seg, Color(0.24, 0.26, 0.29))
		draw_rect(Rect2(seg.position.x, seg.position.y, seg.size.x, 1.8), Color(0.46, 0.49, 0.54))

	# 4. Easter-egg classic Roblox Noob standing on right yellow SpawnLocation!
	var nx := ARENA_W - 160.0
	var ny := FLOOR_Y - 9.0
	var nb := sin(t * 2.4) * 1.0
	draw_rect(Rect2(nx - 5.0, ny - 10.0, 4.5, 10.0), Color(0.22, 0.60, 0.22))
	draw_rect(Rect2(nx + 0.5, ny - 10.0, 4.5, 10.0), Color(0.22, 0.60, 0.22))
	draw_rect(Rect2(nx - 6.0, ny - 22.0 + nb, 12.0, 12.0), Color(0.16, 0.42, 0.86))
	draw_rect(Rect2(nx - 10.0, ny - 22.0 + nb, 4.0, 11.0), Color(0.98, 0.84, 0.18))
	draw_rect(Rect2(nx + 6.0, ny - 22.0 + nb, 4.0, 11.0), Color(0.98, 0.84, 0.18))
	draw_rect(Rect2(nx - 4.5, ny - 31.0 + nb, 9.0, 9.0), Color(0.98, 0.84, 0.18))

	# 5. Main tan Roblox studded floor + dark brown stepped central bridge + yellow spawns!
	draw_rect(Rect2(-320, FLOOR_Y, ARENA_W + 640, H - FLOOR_Y + 200), Color(0.46, 0.34, 0.22))
	draw_rect(Rect2(-320, FLOOR_Y, ARENA_W + 640, 22), Color(0.62, 0.48, 0.32))
	draw_rect(Rect2(-320, FLOOR_Y, ARENA_W + 640, 3), Color(0.76, 0.60, 0.42))
	var stx := -160.0
	while stx < ARENA_W + 160.0:
		draw_rect(Rect2(stx, FLOOR_Y - 1.5, 8.0, 2.0), Color(0.84, 0.68, 0.48))
		draw_rect(Rect2(stx, FLOOR_Y + 6.0, 8.0, 3.0), Color(0.52, 0.39, 0.26))
		stx += 16.0
	# Central dark brown studded bridge walkway
	draw_rect(Rect2(ax - 74.0, FLOOR_Y, 148.0, 28.0), Color(0.42, 0.24, 0.16))
	draw_rect(Rect2(ax - 74.0, FLOOR_Y, 148.0, 3.0), Color(0.58, 0.36, 0.24))
	var bx := ax - 66.0
	while bx < ax + 64.0:
		draw_rect(Rect2(bx, FLOOR_Y - 1.5, 9.0, 2.0), Color(0.66, 0.44, 0.29))
		draw_rect(Rect2(bx, FLOOR_Y + 7.0, 9.0, 3.0), Color(0.30, 0.16, 0.10))
		bx += 18.0
	_draw_sfoth_spawn(142.0, FLOOR_Y)
	_draw_sfoth_spawn(ARENA_W - 160.0, FLOOR_Y)

	# 6. Combat platforms styled as classic studded tan & orange SFOTH ledges!
	for pi in range(PLATS.size()):
		var pl: Rect2 = PLATS[pi]
		var is_or := (pi % 2 == 1)
		var base_c := Color(0.84, 0.34, 0.14) if is_or else Color(0.64, 0.48, 0.30)
		var hi_c := Color(1.0, 0.56, 0.32) if is_or else Color(0.82, 0.66, 0.46)
		var sh_c := Color(0.48, 0.16, 0.06) if is_or else Color(0.38, 0.28, 0.16)
		draw_rect(Rect2(pl.position.x, pl.position.y + 4, pl.size.x, pl.size.y), sh_c)
		draw_rect(pl, base_c)
		draw_rect(Rect2(pl.position.x, pl.position.y, pl.size.x, 3.0), hi_c)
		var px0 := pl.position.x + 4.0
		while px0 < pl.end.x - 6.0:
			draw_rect(Rect2(px0, pl.position.y - 1.5, 8.0, 2.0), hi_c)
			px0 += 16.0
	# Floating fiery embers
	for ei in range(18):
		var ex := fmod(float(ei) * 71.0 + t * (14.0 + float(ei % 4) * 5.0), ARENA_W)
		var ey := fmod(260.0 - t * (18.0 + float(ei % 3) * 7.0) + float(ei * 37), 230.0)
		draw_circle(Vector2(ex, ey), 1.4, Color(1.0, 0.72, 0.28, 0.72))


func _draw_gibs_and_stains() -> void:
	# Persistent yellow overkill surface stains on floor & platforms
	for st in yellow_stains:
		var sa := clampf(float(st["life"]) / 4.0, 0.0, 1.0)
		var sc: Color = st["col"]
		draw_rect(Rect2(st["x"], st["y"], st["w"], st["h"]), Color(sc.r, sc.g, sc.b, 0.88 * sa))
		draw_rect(Rect2(st["x"] + 1.0, st["y"] - 0.8, maxf(2.0, float(st["w"]) - 2.0), 1.4), Color(1.0, 0.96, 0.52, 0.72 * sa))

	# Stylized Gunsaw-inspired organ & bone sprites — kidneys render behind everything else!
	for pass_i in range(2):
		var want_behind: bool = (pass_i == 0)
		for g in gibs:
			if bool(g.get("behind", false)) != want_behind:
				continue
			var ga: float = clampf(float(g["life"]) / 3.0, 0.0, 1.0)
			var gkind: String = String(g.get("kind", "gore"))
			if gib_tex.has(gkind):
				var gtex: Texture2D = gib_tex[gkind]
				_draw_spr_rot(gtex, Vector2(float(g["x"]), float(g["y"])), false, 0.54, rad_to_deg(float(g["rot"])), Color(1.0, 1.0, 1.0, ga))
			else:
				var gc: Color = g["col"]
				var gw: float = float(g["w"])
				var gh: float = float(g["h"])
				draw_set_transform(_cur_off + Vector2(float(g["x"]), float(g["y"])) * _cur_scale, float(g["rot"]), Vector2(_cur_scale, _cur_scale))
				draw_rect(Rect2(-gw * 0.5, -gh * 0.5, gw, gh), Color(gc.r, gc.g, gc.b, ga))
				draw_set_transform(_cur_off, 0.0, Vector2(_cur_scale, _cur_scale))


func _draw_low_hp_fx(font: Font) -> void:
	var hp_ratio := clampf(hp_disp / float(_max_hp()), 0.0, 1.0)
	if hp_ratio >= 0.92:
		return
	# Progressive desaturation grey wash as HP drops!
	var danger := clampf((0.92 - hp_ratio) / 0.92, 0.0, 1.0)
	var is_crit := hp <= int(_max_hp() * 0.25)
	var hb := pow(maxf(0.0, sin(t * 5.2)), 8.0) + 0.55 * pow(maxf(0.0, sin(t * 5.2 - 0.58)), 10.0)
	var desat_a := danger * danger * 0.44 + (hb * 0.08 if is_crit else 0.0)
	draw_rect(Rect2(0, 0, W, H), Color(0.28, 0.28, 0.32, minf(0.56, desat_a)))

	# Smooth 4-corner crimson vignette intensifying as HP drops (strong double-beat pulse <= 25% HP!)
	var vig_a := clampf(danger * 0.56 + (0.18 + hb * 0.26 if is_crit else hb * danger * 0.12), 0.0, 0.86)
	var c_edge := Color(0.76, 0.04, 0.08, vig_a)
	var c_mid := Color(0.65, 0.02, 0.05, 0.0)
	var bw := 58.0 + danger * 96.0 + (hb * 24.0 if is_crit else 0.0)
	# Top gradient band
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, bw * 0.65), Vector2(0, bw * 0.65)]), PackedColorArray([c_edge, c_edge, c_mid, c_mid]))
	# Bottom gradient band
	draw_polygon(PackedVector2Array([Vector2(0, H - bw * 0.65), Vector2(W, H - bw * 0.65), Vector2(W, H), Vector2(0, H)]), PackedColorArray([c_mid, c_mid, c_edge, c_edge]))
	# Left gradient band
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(bw, 0), Vector2(bw, H), Vector2(0, H)]), PackedColorArray([c_edge, c_mid, c_mid, c_edge]))
	# Right gradient band
	draw_polygon(PackedVector2Array([Vector2(W - bw, 0), Vector2(W, 0), Vector2(W, H), Vector2(W - bw, H)]), PackedColorArray([c_mid, c_edge, c_edge, c_mid]))
	# Extra deep red corner triangles!
	var cs := 72.0 + danger * 88.0
	var c_corner := Color(0.88, 0.02, 0.06, minf(0.92, vig_a * 1.12))
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(cs, 0), Vector2(0, cs)]), PackedColorArray([c_corner, c_mid, c_mid]))
	draw_polygon(PackedVector2Array([Vector2(W, 0), Vector2(W - cs, 0), Vector2(W, cs)]), PackedColorArray([c_corner, c_mid, c_mid]))
	draw_polygon(PackedVector2Array([Vector2(0, H), Vector2(cs, H), Vector2(0, H - cs)]), PackedColorArray([c_corner, c_mid, c_mid]))
	draw_polygon(PackedVector2Array([Vector2(W, H), Vector2(W - cs, H), Vector2(W, H - cs)]), PackedColorArray([c_corner, c_mid, c_mid]))
	if is_crit:
		draw_string(font, Vector2(8, 254), "КРИТ. HP!", HORIZONTAL_ALIGNMENT_LEFT, 68, 7, Color(1.0, 0.28, 0.34, 0.55 + hb * 0.45))


func _draw_world_extras(font: Font) -> void:
	# Sweeping spotlight beam (suppressed during blackout so ONLY the hero emits light!)
	if wave_event != "blackout" and cur_arena in ["rift", "backrooms"]:
		draw_colored_polygon(PackedVector2Array([
			Vector2(spot_x - 18.0, 0.0), Vector2(spot_x + 18.0, 0.0),
			Vector2(spot_x + 68.0, FLOOR_Y), Vector2(spot_x - 68.0, FLOOR_Y)
		]), Color(1.0, 0.94, 0.68, 0.07))
	# Slippery ice patches left by Roza frost shots
	for ip in ice_patches:
		var ia: float = clampf(float(ip["life"]) / 2.0, 0.0, 1.0)
		var iw: float = float(ip["w"])
		var ix: float = float(ip["x"]) - iw * 0.5
		draw_rect(Rect2(ix, FLOOR_Y - 3.5, iw, 5.0), Color(0.56, 0.94, 1.0, 0.72 * ia))
		draw_rect(Rect2(ix + 6.0, FLOOR_Y - 2.5, iw * 0.45, 1.8), Color(1.0, 1.0, 1.0, 0.70 * ia))
	# Velvet elite floor web traps
	for wt in web_traps:
		var wx: float = float(wt["x"])
		var wy: float = float(wt["y"])
		var wr: float = float(wt["r"])
		var wa: float = clampf(float(wt["life"]) / 1.5, 0.0, 1.0)
		draw_arc(Vector2(wx, wy), wr, 0.0, TAU, 18, Color(0.95, 0.92, 1.0, 0.72 * wa), 1.4)
		for wi in range(6):
			var ang: float = wi * TAU / 6.0
			draw_line(Vector2(wx, wy), Vector2(wx + cos(ang) * wr, wy + sin(ang) * wr * 0.35), Color(0.95, 0.92, 1.0, 0.65 * wa), 1.1)
	# Explosive Sega barrels (fire / ice / shock / toxic) + 4-frame explosion animations!
	for b in barrels:
		if bool(b["dead"]):
			continue
		var bx: float = float(b["x"])
		var by: float = float(b["y"])
		var bk: String = String(b.get("kind", "fire"))
		var dmg_f: int = 1 if (int(b["hp"]) <= 1 or float(b["fuse"]) > 0.0) else 0
		var b_fl: bool = float(b["flash"]) > 0.0 or (float(b["fuse"]) > 0.0 and int(t * 36.0) % 2 == 0)
		var bkey: String = "%s_%d" % [bk, dmg_f]
		if barrel_tex.has(bkey):
			_draw_spr(barrel_tex[bkey], Vector2(bx, by - 2.0), false, 1.05, Color(2.0, 2.0, 2.0) if b_fl else Color.WHITE)
		else:
			draw_rect(Rect2(bx - 10.0, by - 12.0, 20.0, 24.0), Color(1.0, 0.92, 0.55) if b_fl else Color(0.68, 0.14, 0.14))
	for ba in barrel_anims:
		var fr: int = clampi(int((float(ba["t"]) / maxf(0.01, float(ba["dur"]))) * 4.0), 0, 3)
		var akey: String = "boom_%s_%d" % [String(ba["kind"]), fr]
		if barrel_tex.has(akey):
			_draw_spr(barrel_tex[akey], Vector2(float(ba["x"]), float(ba["y"])), false, 1.65, Color.WHITE)
	# Shock barrel chain lightning arcs!
	for sa in shock_arcs:
		var s_al: float = clampf(float(sa["life"]) / 0.36, 0.0, 1.0)
		var pa: Vector2 = sa["a"]
		var pb: Vector2 = sa["b"]
		var pm := (pa + pb) * 0.5 + Vector2(sin(t * 90.0 + pa.x) * 8.0, cos(t * 80.0 + pb.y) * 10.0)
		draw_line(pa, pm, Color(0.55, 0.96, 1.0, s_al), 3.0)
		draw_line(pm, pb, Color(1.0, 0.96, 0.42, s_al), 2.5)
	# Toxic barrel lingering clouds!
	for tc in toxic_clouds:
		var ta: float = clampf(float(tc["life"]) / 1.5, 0.0, 1.0)
		var tpos := Vector2(float(tc["x"]), float(tc["y"]))
		var tr: float = float(tc["r"])
		draw_circle(tpos, tr, Color(0.38, 0.95, 0.20, 0.18 * ta))
		for bi in range(4):
			var ba_a := t * 2.2 + float(bi) * 1.57
			draw_circle(tpos + Vector2(cos(ba_a) * tr * 0.55, sin(ba_a * 1.3) * 12.0), 5.0 + sin(t * 6.0 + bi) * 2.0, Color(0.72, 1.0, 0.32, 0.36 * ta))
	# Gold Rush falling coins!
	for gc in gold_coins:
		var gp := Vector2(float(gc["x"]), float(gc["y"]))
		var gw := 4.0 + 3.0 * absf(sin(t * 7.0 + gp.x))
		draw_rect(Rect2(gp.x - gw * 0.5, gp.y - 5.0, gw, 10.0), Color(1.0, 0.88, 0.22))
		draw_rect(Rect2(gp.x - gw * 0.25, gp.y - 3.0, gw * 0.5, 6.0), Color(1.0, 0.98, 0.72))
	# Storm wind streaks!
	if wave_event == "storm":
		for wi in range(18):
			var wx := fmod(float(wi * 97) + t * wind_dir * 420.0 + ARENA_W * 10.0, ARENA_W)
			var wy := float((wi * 43) % int(FLOOR_Y - 10))
			draw_line(Vector2(wx, wy), Vector2(wx - wind_dir * 26.0, wy + 3.0), Color(0.84, 0.94, 1.0, 0.38), 1.2)
	# Blood rain drops
	if wave_event == "blood_rain":
		for rd in rain_drops:
			var rx: float = float(rd["x"])
			var ry: float = float(rd["y"])
			var rln: float = float(rd["len"])
			draw_line(Vector2(rx, ry), Vector2(rx - 2.0, ry + rln), Color(0.95, 0.12, 0.22, 0.72), 1.3)


func _draw_achs_overlay(font: Font) -> void:
	var panel := Rect2(56, 18, 464, 282)
	draw_rect(panel, Color(0.05, 0.04, 0.10, 0.97))
	draw_rect(panel, Color(1.0, 0.82, 0.28), false, 2.0)
	var total := GunsawRiftExt.ACHIEVEMENTS.size()
	var per_p := GunsawRiftExt.ACH_PER_PAGE
	var total_p := int(ceil(float(total) / float(per_p)))
	ach_page = clampi(ach_page, 0, maxi(0, total_p - 1))
	var cnt := _ach_count()
	draw_string(font, Vector2(panel.position.x, panel.position.y + 20), "ДОСТИЖЕНИЯ (%d / %d)  •  СТР. %d / %d" % [cnt, total, ach_page + 1, total_p], HORIZONTAL_ALIGNMENT_CENTER, int(panel.size.x), 10, Color(1.0, 0.88, 0.36))
	var am: Dictionary = ext_store.get("achs", {})
	var start_i := ach_page * per_p
	var end_i := mini(total, start_i + per_p)
	for idx in range(start_i, end_i):
		var local_i := idx - start_i
		var ad: Dictionary = GunsawRiftExt.ACHIEVEMENTS[idx]
		var ok: bool = bool(am.get(String(ad["id"]), false))
		var ci := local_i % 2
		var ri := int(local_i / 2.0)
		var ar := Rect2(68 + ci * 222, 46 + ri * 25, 214, 22)
		draw_rect(ar, Color(0.18, 0.14, 0.24, 0.95) if ok else Color(0.09, 0.08, 0.13, 0.86))
		draw_rect(ar, ad["col"] if ok else Color(0.32, 0.30, 0.40), false, 1.3 if ok else 0.8)
		draw_string(font, ar.position + Vector2(6, 10), ("★ " if ok else "○ ") + String(ad["title"]), HORIZONTAL_ALIGNMENT_LEFT, 204, 7, ad["col"] if ok else Color(0.55, 0.56, 0.64))
		draw_string(font, ar.position + Vector2(6, 19), String(ad["desc"]), HORIZONTAL_ALIGNMENT_LEFT, 204, 5, Color(0.82, 0.86, 0.94) if ok else Color(0.45, 0.46, 0.54))
	# Pagination buttons ◀ / ▶
	draw_rect(Rect2(68, 258, 34, 24), Color(0.16, 0.14, 0.26, 0.96))
	draw_rect(Rect2(68, 258, 34, 24), Color(0.75, 0.72, 1.0), false, 1.4)
	draw_string(font, Vector2(68, 274), "◀", HORIZONTAL_ALIGNMENT_CENTER, 34, 10, Color.WHITE)
	draw_rect(Rect2(474, 258, 34, 24), Color(0.16, 0.14, 0.26, 0.96))
	draw_rect(Rect2(474, 258, 34, 24), Color(0.75, 0.72, 1.0), false, 1.4)
	draw_string(font, Vector2(474, 274), "▶", HORIZONTAL_ALIGNMENT_CENTER, 34, 10, Color.WHITE)
	var fx := _cur_fx()
	draw_rect(Rect2(110, 258, 174, 24), Color(0.18, 0.16, 0.28, 0.96))
	draw_rect(Rect2(110, 258, 174, 24), fx["frame"], false, 1.6)
	draw_string(font, Vector2(110, 274), "СКИН: %s [F]" % String(fx["name"]), HORIZONTAL_ALIGNMENT_CENTER, 174, 8, fx["frame"])
	draw_rect(Rect2(292, 258, 174, 24), Color(0.16, 0.24, 0.32, 0.96))
	draw_rect(Rect2(292, 258, 174, 24), Color(0.55, 0.92, 1.0), false, 1.6)
	draw_string(font, Vector2(292, 274), "НАЗАД [ESC / J]", HORIZONTAL_ALIGNMENT_CENTER, 174, 8, Color.WHITE)


func _draw_history_overlay(font: Font) -> void:
	var panel := Rect2(30, 14, 516, 292)
	draw_rect(panel, Color(0.05, 0.04, 0.10, 0.98))
	draw_rect(panel, Color(0.55, 0.88, 1.0), false, 2.0)
	var history: Array = ext_store.get("history", [])
	draw_string(font, Vector2(30, 34), "ПОСЛЕДНИЕ ЗАБЕГИ • ЛОКАЛЬНАЯ ИСТОРИЯ %d/25" % history.size(), HORIZONTAL_ALIGNMENT_CENTER, 516, 10, Color(0.72, 0.94, 1.0))
	if history.is_empty():
		draw_string(font, Vector2(30, 130), "Забеги появятся здесь после первого завершённого разлома.", HORIZONTAL_ALIGNMENT_CENTER, 516, 9, Color(0.82, 0.86, 0.94))
	else:
		history_idx = clampi(history_idx, 0, history.size() - 1)
		history_page = clampi(history_page, 0, int(ceil(float(history.size()) / 6.0)) - 1)
		for i in range(6):
			var idx := history_page * 6 + i
			if idx >= history.size():
				break
			var entry: Dictionary = history[idx]
			var rr := Rect2(42, 48 + i * 24, 492, 21)
			draw_rect(rr, Color(0.18, 0.24, 0.34, 0.96) if idx == history_idx else Color(0.10, 0.09, 0.16, 0.92))
			draw_rect(rr, Color(1.0, 0.84, 0.32) if idx == history_idx else Color(0.32, 0.38, 0.50), false, 1.2)
			var result := "ПОБЕДА" if bool(entry.get("won", false)) else "ПОРАЖЕНИЕ"
			draw_string(font, rr.position + Vector2(5, 9), "%02d %s  %s  %s/%s  %s" % [idx + 1, _history_time_label(int(entry.get("timestamp", 0))), String(entry.get("hero_skin", "?")), String(entry.get("mode", "?")), String(entry.get("cur_arena", "?")), result], HORIZONTAL_ALIGNMENT_LEFT, 480, 6, Color(0.90, 0.96, 1.0))
			draw_string(font, rr.position + Vector2(5, 18), "Счёт %d • Волна %d • ×%d • %s • %s" % [int(entry.get("score", 0)), int(entry.get("wave", 0)), int(entry.get("combo", 0)), String(entry.get("rank", 0)), String(entry.get("seed", "")).substr(0, 18)], HORIZONTAL_ALIGNMENT_LEFT, 480, 5, Color(0.72, 0.82, 0.94))
		var selected: Dictionary = history[history_idx]
		var stats: Dictionary = selected.get("stats", {})
		draw_rect(Rect2(42, 198, 492, 60), Color(0.08, 0.10, 0.17, 0.96))
		draw_string(font, Vector2(48, 211), "ВЫБРАН: %s • %s • %s • %s" % [String(selected.get("hero_skin", "")), String(selected.get("mode", "")), String(selected.get("cur_arena", "")), "HARD" if bool(selected.get("hard_mode", false)) else "NORM"], HORIZONTAL_ALIGNMENT_LEFT, 480, 6, Color(1.0, 0.86, 0.42))
		draw_string(font, Vector2(48, 224), "Убито %d • ОК %d • Парри %d • Бочки %d • Элиты %d • Сабли %d • Урон %d" % [int(stats.get("kills", 0)), int(stats.get("overkills", stats.get("overKills", 0))), int(stats.get("parries", 0)), int(stats.get("barrel_kills", stats.get("barrelKills", 0))), int(stats.get("elite_kills", stats.get("eliteKills", 0))), int(stats.get("saber_slices", stats.get("saberSlices", 0))), int(stats.get("dmg_taken", stats.get("dmgTaken", 0)))], HORIZONTAL_ALIGNMENT_LEFT, 480, 5, Color(0.82, 0.90, 1.0))
		draw_string(font, Vector2(48, 237), "Сид: %s • Новое: %s • Длительность: %ds" % [String(selected.get("seed", "")), _new_record_label(selected.get("new_records", {})), int(selected.get("duration_sec", 0))], HORIZONTAL_ALIGNMENT_LEFT, 480, 5, Color(0.72, 0.86, 1.0))
		draw_string(font, Vector2(48, 250), "Ключ категории: %s" % String(selected.get("record_key", "")).substr(0, 78), HORIZONTAL_ALIGNMENT_LEFT, 480, 4, Color(0.62, 0.72, 0.86))
	var back := Rect2(42, 266, 110, 22)
	draw_rect(back, Color(0.16, 0.24, 0.32, 0.96))
	draw_rect(back, Color(0.55, 0.92, 1.0), false, 1.4)
	draw_string(font, Vector2(42, 281), "НАЗАД [L/ESC]", HORIZONTAL_ALIGNMENT_CENTER, 110, 7, Color.WHITE)
	draw_string(font, Vector2(160, 281), "↑/↓ забег • ←/→ страница", HORIZONTAL_ALIGNMENT_LEFT, 360, 6, Color(0.76, 0.82, 0.92))


func _draw_time_money_result(font: Font) -> void:
	var won := time_money_outcome == "clear"
	var reason := "ВРЕМЯ ВЫШЛО" if time_money_outcome == "timeout" else ("ГЕРОЙ ПОГИБ" if time_money_outcome == "death" else "ТРИ ВРАГА ПОБЕЖДЕНЫ")
	draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.01, 0.05, 0.82))
	draw_rect(Rect2(104, 64, 368, 216), Color(0.07, 0.05, 0.12, 0.98))
	draw_rect(Rect2(104, 64, 368, 216), Color(0.46, 1.0, 0.65) if won else Color(1.0, 0.40, 0.50), false, 2.2)
	draw_string(font, Vector2(104, 96), "ВРЕМЯ ДЕНЬГИ: ПОБЕДА" if won else "ВРЕМЯ ДЕНЬГИ: ПОРАЖЕНИЕ", HORIZONTAL_ALIGNMENT_CENTER, 368, 18, Color(0.55, 1.0, 0.72) if won else Color(1.0, 0.50, 0.60))
	draw_string(font, Vector2(104, 120), reason, HORIZONTAL_ALIGNMENT_CENTER, 368, 11, Color(1.0, 0.94, 0.65))
	var remain := maxi(0, int(ceil(time_money_timer)))
	draw_string(font, Vector2(104, 145), "Остаток: %d:%02d  •  Счёт: %d" % [int(remain / 60), remain % 60, score], HORIZONTAL_ALIGNMENT_CENTER, 368, 9, Color(0.85, 0.90, 1.0))
	draw_string(font, Vector2(104, 165), "Убито: %d  •  Комбо: ×%d  •  Волна: 1" % [int(run_stats.get("kills", 0)), int(run_stats.get("max_combo", 0))], HORIZONTAL_ALIGNMENT_CENTER, 368, 9, Color(0.85, 0.90, 1.0))
	draw_string(font, Vector2(104, 190), "Один раунд • таймер не перезапускается при убийствах", HORIZONTAL_ALIGNMENT_CENTER, 368, 7, Color(0.72, 0.79, 0.91))
	draw_rect(Rect2(134, 218, 152, 30), Color(0.12, 0.14, 0.20, 0.98))
	draw_rect(Rect2(134, 218, 152, 30), Color(0.46, 1.0, 0.65), false, 1.6)
	draw_string(font, Vector2(134, 238), "R / SPACE — НОВЫЙ РАУНД", HORIZONTAL_ALIGNMENT_CENTER, 152, 8, Color.WHITE)
	draw_rect(Rect2(298, 218, 144, 30), Color(0.12, 0.14, 0.20, 0.98))
	draw_rect(Rect2(298, 218, 144, 30), Color(0.55, 0.92, 1.0), false, 1.6)
	draw_string(font, Vector2(298, 238), "ESC — НАСТРОЙКИ", HORIZONTAL_ALIGNMENT_CENTER, 144, 8, Color.WHITE)


func _draw_setup_overlay(font: Font) -> void:
	# Clean translucent pre-launch setup window before entering the Rift!
	draw_rect(Rect2(0, 0, W, H), Color(0.03, 0.02, 0.06, 0.56))
	if seed_editing:
		draw_rect(Rect2(76, 82, 424, 154), Color(0.05, 0.04, 0.10, 0.98))
		draw_rect(Rect2(76, 82, 424, 154), Color(0.55, 0.92, 1.0), false, 2.0)
		var edit_title := "СОБСТВЕННЫЙ СИД" if seed_edit_mode == "seed" else "ИМПОРТ КОДА ЧЕЛЛЕНДЖА"
		draw_string(font, Vector2(76, 108), edit_title, HORIZONTAL_ALIGNMENT_CENTER, 424, 12, Color(1.0, 0.88, 0.42))
		draw_rect(Rect2(94, 124, 388, 30), Color(0.10, 0.12, 0.20, 0.98))
		draw_string(font, Vector2(100, 145), seed_buffer + "_", HORIZONTAL_ALIGNMENT_LEFT, 376, 10, Color(0.82, 1.0, 1.0))
		draw_string(font, Vector2(76, 184), "Enter — применить  •  Esc — отменить  •  Backspace — стереть", HORIZONTAL_ALIGNMENT_CENTER, 424, 7, Color(0.82, 0.86, 0.94))
		draw_string(font, Vector2(76, 204), "До 32 символов; seed сохраняется для повторного запуска.", HORIZONTAL_ALIGNMENT_CENTER, 424, 7, Color(0.72, 0.78, 0.90))
		return
	if setup_sub == "history":
		_draw_history_overlay(font)
		return
	if setup_sub == "mods":
		_draw_mods_overlay(font)
		return
	if setup_sub == "bestiary":
		_draw_bestiary_overlay(font)
		return
	if setup_sub == "achs":
		_draw_achs_overlay(font)
		return
	var panel := Rect2(106, 30, 364, 266)
	var is_crow := hero_skin == "crow"
	var is_nut := hero_skin == "nut"
	var is_1x := hero_skin == "1x"
	var c_un := _crow_unlocked()
	var fx_c := _cur_fx()
	var frame_col: Color = fx_c["frame"] if String(ext_store.get("fx_skin", "default")) != "default" else (Color(0.24, 1.0, 0.38) if is_1x else (Color(1.0, 0.18, 0.26) if is_nut else (Color(1.0, 0.24, 0.36) if is_crow else Color(0.45, 0.88, 1.0))))
	draw_rect(Rect2(panel.position + Vector2(3, 3), panel.size), Color(0, 0, 0, 0.62))
	draw_rect(panel, Color(0.06, 0.05, 0.11, 0.95))
	draw_rect(panel, frame_col, false, 2.2)
	draw_rect(Rect2(panel.position.x + 6, panel.position.y + 6, panel.size.x - 12, 28), Color(0.14, 0.09, 0.20, 0.92))
	draw_string(font, Vector2(panel.position.x, panel.position.y + 24), "ПОДГОТОВКА К РАЗЛОМУ", HORIZONTAL_ALIGNMENT_CENTER, int(panel.size.x), 13, Color(1.0, 0.90, 0.48))
	# Decorative Molotov Cockatiel perched exclusively on the Rift setup panel!
	if not cockatiel_tex.is_empty():
		var ct_tex: Texture2D = cockatiel_tex[int(t * 5.0) % cockatiel_tex.size()]
		var ct_pos := Vector2(panel.end.x - 42.0, panel.position.y - 36.0)
		draw_circle(ct_pos + Vector2(16.0, 9.0), 10.0 + sin(t * 11.0) * 2.0, Color(1.0, 0.42, 0.12, 0.22))
		draw_texture_rect(ct_tex, Rect2(ct_pos, Vector2(32.0, 40.0)), false, Color.WHITE)

	# Portrait preview card (left side)
	var pbox := Rect2(126, 94, 66, 66)
	draw_rect(pbox, Color(0.04, 0.03, 0.08, 0.95))
	var fk_prev := "eye" if (is_1x and fmod(t, 3.0) > 2.45) else ("idle_1" if fmod(t, 3.6) > 3.38 else "idle_0")
	if _active_ftex().has(fk_prev):
		draw_texture_rect(_active_ftex()[fk_prev], Rect2(pbox.position + Vector2(3, 3), Vector2(60, 60)), false, Color.WHITE)
	draw_rect(pbox, frame_col, false, 2.0)
	draw_string(font, Vector2(114, 174), "1x1x1x1" if is_1x else ("ЩЕЛКУНЧИК" if is_nut else ("ВОРОН" if is_crow else "РИФТ")), HORIZONTAL_ALIGNMENT_CENTER, 90, 8 if is_nut else 9, frame_col)
	draw_string(font, Vector2(112, 186), "22 HP • ГЛИТЧ/ЗОМБИ" if is_1x else ("30 HP • ТАРАН" if is_nut else ("3 прыжка • Стая" if is_crow else "2 прыжка • Волна")), HORIZONTAL_ALIGNMENT_CENTER, 94, 6, Color(0.84, 0.88, 0.96))

	# 1. Character button
	var sbg := Color(0.06, 0.24, 0.10, 0.96) if is_1x else (Color(0.32, 0.06, 0.10, 0.96) if is_nut else (Color(0.28, 0.08, 0.12, 0.96) if is_crow else Color(0.10, 0.24, 0.30, 0.92)))
	var sbd := Color(0.24, 1.0, 0.38) if is_1x else (Color(1.0, 0.22, 0.28) if is_nut else (Color(1.0, 0.28, 0.40) if is_crow else Color(0.42, 0.88, 1.0)))
	var stxt := "ГЕРОЙ: 1x1x1x1  [H]" if is_1x else ("ГЕРОЙ: ЩЕЛКУНЧИК  [H]" if is_nut else ("ГЕРОЙ: ВОРОН  [H]" if is_crow else ("ГЕРОЙ: РИФТ  [H]" if c_un else "ГЕРОЙ: РИФТ  [H→ЩЕЛК.]")))
	draw_rect(SETUP_SKIN_RECT, sbg)
	draw_rect(SETUP_SKIN_RECT, sbd, false, 1.8)
	draw_string(font, SETUP_SKIN_RECT.position + Vector2(0, 16), stxt, HORIZONTAL_ALIGNMENT_CENTER, int(SETUP_SKIN_RECT.size.x), 8, Color(0.82, 1.0, 0.86) if is_1x else (Color(1.0, 0.90, 0.82) if is_nut else (Color(1.0, 0.86, 0.90) if is_crow else Color(0.86, 0.98, 1.0))))

	# 2. Arena button
	var abg := Color(0.42, 0.14, 0.08, 0.96) if cur_arena == "sfoth" else (Color(0.18, 0.26, 0.14, 0.94) if cur_arena == "xmas" else (Color(0.32, 0.08, 0.12, 0.94) if cur_arena == "exe" else (Color(0.34, 0.30, 0.14, 0.94) if cur_arena == "backrooms" else Color(0.18, 0.12, 0.28, 0.94))))
	var abd := Color(1.0, 0.42, 0.18) if cur_arena == "sfoth" else (Color(0.55, 0.96, 0.72) if cur_arena == "xmas" else (Color(1.0, 0.28, 0.34) if cur_arena == "exe" else (Color(0.95, 0.86, 0.42) if cur_arena == "backrooms" else Color(0.72, 0.46, 0.92))))
	draw_rect(SETUP_ARENA_RECT, abg)
	draw_rect(SETUP_ARENA_RECT, abd, false, 1.8)
	draw_string(font, SETUP_ARENA_RECT.position + Vector2(0, 16), "АРЕНА: %s  [N]" % ARENA_LABELS.get(arena_mode, "РАЗЛОМ"), HORIZONTAL_ALIGNMENT_CENTER, int(SETUP_ARENA_RECT.size.x), 8, Color(1.0, 0.96, 0.88))

	# 3. Endless button
	var ebg := Color(0.10, 0.38, 0.48, 0.94) if endless_mode else Color(0.18, 0.12, 0.24, 0.92)
	var ebd := Color(0.42, 0.96, 1.0) if endless_mode else Color(0.62, 0.42, 0.68)
	draw_rect(SETUP_ENDLESS_RECT, ebg)
	draw_rect(SETUP_ENDLESS_RECT, ebd, false, 1.8)
	draw_string(font, SETUP_ENDLESS_RECT.position + Vector2(0, 16), "БЕСКОНЕЧНО: ВКЛ  [B]" if endless_mode else "БЕСКОНЕЧНО: ВЫКЛ (20 волн)  [B]", HORIZONTAL_ALIGNMENT_CENTER, int(SETUP_ENDLESS_RECT.size.x), 8, Color(0.78, 1.0, 1.0) if endless_mode else Color(0.88, 0.80, 0.96))

	# 4. Hard Mode & Boss Rush side-by-side!
	var hbg := Color(0.46, 0.08, 0.14, 0.96) if hard_mode else Color(0.18, 0.12, 0.20, 0.92)
	var hbd := Color(1.0, 0.28, 0.36) if hard_mode else Color(0.56, 0.42, 0.56)
	draw_rect(SETUP_HARD_RECT, hbg)
	draw_rect(SETUP_HARD_RECT, hbd, false, 1.6)
	draw_string(font, SETUP_HARD_RECT.position + Vector2(0, 15), "ХАРДМОД: ВКЛ [M]" if hard_mode else "ХАРДМОД [M]", HORIZONTAL_ALIGNMENT_CENTER, int(SETUP_HARD_RECT.size.x), 7, Color(1.0, 0.86, 0.88) if hard_mode else Color(0.84, 0.78, 0.88))
	draw_rect(SETUP_BOSSRUSH_RECT, Color(0.44, 0.28, 0.06, 0.96) if boss_rush else Color(0.18, 0.14, 0.22, 0.92))
	draw_rect(SETUP_BOSSRUSH_RECT, Color(1.0, 0.82, 0.28) if boss_rush else Color(0.58, 0.50, 0.62), false, 1.6)
	draw_string(font, SETUP_BOSSRUSH_RECT.position + Vector2(0, 15), "БОСС-РАШ: ВКЛ [U]" if boss_rush else "БОСС-РАШ [U]", HORIZONTAL_ALIGNMENT_CENTER, int(SETUP_BOSSRUSH_RECT.size.x), 7, Color(1.0, 0.94, 0.62) if boss_rush else Color(0.86, 0.82, 0.92))

	# 5. Time Money and Glory Kill are independent of the original settings.
	draw_rect(SETUP_TIME_MONEY_RECT, Color(0.44, 0.28, 0.06, 0.96) if time_money else Color(0.14, 0.12, 0.22, 0.94))
	draw_rect(SETUP_TIME_MONEY_RECT, Color(1.0, 0.82, 0.28) if time_money else Color(0.58, 0.52, 0.72), false, 1.4)
	draw_string(font, SETUP_TIME_MONEY_RECT.position + Vector2(0, 14), "ВРЕМЯ ДЕНЬГИ: ВКЛ [Q]" if time_money else "ВРЕМЯ ДЕНЬГИ [Q]", HORIZONTAL_ALIGNMENT_CENTER, int(SETUP_TIME_MONEY_RECT.size.x), 7, Color(1.0, 0.94, 0.62) if time_money else Color(0.86, 0.82, 0.92))
	var gk_on := _glory_kills_enabled()
	draw_rect(SETUP_GLORY_RECT, Color(0.28, 0.10, 0.24, 0.94) if gk_on else Color(0.14, 0.12, 0.18, 0.94))
	draw_rect(SETUP_GLORY_RECT, Color(1.0, 0.56, 0.72) if gk_on else Color(0.45, 0.47, 0.55), false, 1.4)
	draw_string(font, SETUP_GLORY_RECT.position + Vector2(0, 14), "ГЛОРИКИЛЛЫ: ВКЛ [G]" if gk_on else "ГЛОРИКИЛЛЫ [G]", HORIZONTAL_ALIGNMENT_CENTER, int(SETUP_GLORY_RECT.size.x), 6, Color(1.0, 0.86, 0.92) if gk_on else Color(0.72, 0.74, 0.82))

	# 6. Extra tabs row: Challenges / Bestiary / Achievements / Sandbox
	var act_mods := 0
	for mk in GunsawRiftExt.MOD_ORDER:
		if bool(mods.get(mk, false)):
			act_mods += 1
	draw_rect(SETUP_MODS_RECT, Color(0.32, 0.22, 0.06, 0.94) if act_mods > 0 else Color(0.14, 0.12, 0.22, 0.94))
	draw_rect(SETUP_MODS_RECT, Color(1.0, 0.78, 0.28) if act_mods > 0 else Color(0.58, 0.52, 0.72), false, 1.4)
	draw_string(font, SETUP_MODS_RECT.position + Vector2(0, 14), ("МОДЫ(%d)[C]" % act_mods) if act_mods > 0 else "МОДЫ [C]", HORIZONTAL_ALIGNMENT_CENTER, int(SETUP_MODS_RECT.size.x), 6, Color(1.0, 0.92, 0.65))
	draw_rect(SETUP_BEST_RECT, Color(0.12, 0.20, 0.28, 0.94))
	draw_rect(SETUP_BEST_RECT, Color(0.45, 0.88, 1.0), false, 1.4)
	draw_string(font, SETUP_BEST_RECT.position + Vector2(0, 14), "БЕСТИАР.[X]", HORIZONTAL_ALIGNMENT_CENTER, int(SETUP_BEST_RECT.size.x), 6, Color(0.82, 0.96, 1.0))
	draw_rect(SETUP_ACH_RECT, Color(0.26, 0.20, 0.08, 0.94))
	draw_rect(SETUP_ACH_RECT, Color(1.0, 0.82, 0.30), false, 1.4)
	draw_string(font, SETUP_ACH_RECT.position + Vector2(0, 14), "АЧИВ.%d[J]" % _ach_count(), HORIZONTAL_ALIGNMENT_CENTER, int(SETUP_ACH_RECT.size.x), 6, Color(1.0, 0.92, 0.62))
	draw_rect(SETUP_SAND_RECT, Color(0.14, 0.26, 0.18, 0.94))
	draw_rect(SETUP_SAND_RECT, Color(0.48, 0.96, 0.62), false, 1.4)
	draw_string(font, SETUP_SAND_RECT.position + Vector2(0, 14), "ПОЛИГ.[T]", HORIZONTAL_ALIGNMENT_CENTER, int(SETUP_SAND_RECT.size.x), 6, Color(0.82, 1.0, 0.86))

	var seed_label := "СИД: " + run_seed + ("  •  ДНЕВНОЙ " + daily_date if daily_challenge else "  [K]") + "  •  I: КОД  •  D: ДЕНЬ  •  L: ИСТОРИЯ"
	draw_string(font, Vector2(panel.position.x, 242), seed_label, HORIZONTAL_ALIGNMENT_CENTER, int(panel.size.x), 5, Color(0.68, 0.90, 1.0))

	# Big Start CTA button
	var pulse := 0.5 + 0.5 * sin(t * 5.0)
	draw_rect(SETUP_START_RECT, Color(0.16 + pulse * 0.08, 0.46 + pulse * 0.10, 0.26, 0.98))
	draw_rect(SETUP_START_RECT, Color(0.62, 1.0, 0.72), false, 2.2)
	draw_string(font, SETUP_START_RECT.position + Vector2(0, 21), "▶ НАЧАТЬ ВРЕМЯ ДЕНЬГИ  [SPACE]" if time_money else "▶ НАЧАТЬ РАЗЛОМ  [SPACE]", HORIZONTAL_ALIGNMENT_CENTER, int(SETUP_START_RECT.size.x), 11, Color(0.95, 1.0, 0.96))

	if not popups.is_empty():
		var lp_p: Dictionary = popups[popups.size() - 1]
		draw_string(font, Vector2(panel.position.x, panel.position.y - 8), String(lp_p["txt"]), HORIZONTAL_ALIGNMENT_CENTER, int(panel.size.x), 8, lp_p["col"])
	var footer := save_notice if save_notice != "" else "Q: Время Деньги  •  G: Глорикиллы  •  H/N/B/M/U  •  C/X/J/T"
	draw_string(font, Vector2(panel.position.x, panel.end.y - 10), footer.substr(0, 100), HORIZONTAL_ALIGNMENT_CENTER, int(panel.size.x), 5, Color(0.74, 0.88, 0.98))


func _draw_mods_overlay(font: Font) -> void:
	var panel := Rect2(106, 36, 364, 248)
	draw_rect(panel, Color(0.06, 0.05, 0.11, 0.97))
	draw_rect(panel, Color(1.0, 0.78, 0.28), false, 2.0)
	draw_string(font, Vector2(panel.position.x, panel.position.y + 24), "МОДИФИКАТОРЫ ЧЕЛЛЕНДЖА", HORIZONTAL_ALIGNMENT_CENTER, int(panel.size.x), 12, Color(1.0, 0.88, 0.42))
	for i in range(GunsawRiftExt.MOD_ORDER.size()):
		var mk: String = GunsawRiftExt.MOD_ORDER[i]
		var info: Dictionary = GunsawRiftExt.MOD_INFO[mk]
		var on: bool = bool(mods.get(mk, false))
		var rr := Rect2(126, 86 + i * 38, 324, 32)
		draw_rect(rr, Color(0.32, 0.20, 0.06, 0.95) if on else Color(0.12, 0.10, 0.18, 0.94))
		draw_rect(rr, Color(1.0, 0.82, 0.30) if on else Color(0.45, 0.42, 0.56), false, 1.5)
		draw_string(font, rr.position + Vector2(8, 13), "[%d] %s  •  %s" % [i + 1, "ВКЛ" if on else "ВЫКЛ", info["label"]], HORIZONTAL_ALIGNMENT_LEFT, 310, 8, Color(1.0, 0.94, 0.62) if on else Color(0.86, 0.88, 0.94))
		draw_string(font, rr.position + Vector2(8, 25), String(info["desc"]), HORIZONTAL_ALIGNMENT_LEFT, 310, 6, Color(0.76, 0.80, 0.90))
	var back_r := Rect2(220, 246, 136, 26)
	draw_rect(back_r, Color(0.16, 0.24, 0.32, 0.96))
	draw_rect(back_r, Color(0.55, 0.92, 1.0), false, 1.6)
	draw_string(font, back_r.position + Vector2(0, 17), "НАЗАД [ESC / C]", HORIZONTAL_ALIGNMENT_CENTER, int(back_r.size.x), 8, Color.WHITE)


func _draw_bestiary_overlay(font: Font) -> void:
	var panel := Rect2(76, 28, 424, 268)
	draw_rect(panel, Color(0.05, 0.04, 0.10, 0.97))
	draw_rect(panel, Color(0.45, 0.88, 1.0), false, 2.0)
	draw_string(font, Vector2(panel.position.x, panel.position.y + 22), "БЕСТИАРИЙ РАЗЛОМА (15 ВИДОВ)", HORIZONTAL_ALIGNMENT_CENTER, int(panel.size.x), 11, Color(0.72, 0.96, 1.0))
	var bm: Dictionary = ext_store.get("bestiary", {})
	for i in range(GunsawData.ORDER.size()):
		var sid: String = GunsawData.ORDER[i]
		var col_i: int = i % 3
		var row_i: int = int(i / 3.0)
		var rr := Rect2(92 + col_i * 58, 70 + row_i * 38, 52, 34)
		var sel: bool = (i == best_idx)
		var sp_b: Dictionary = GunsawData.get_spec(sid)
		draw_rect(rr, Color(0.18, 0.26, 0.36, 0.96) if sel else Color(0.10, 0.09, 0.16, 0.92))
		draw_rect(rr, Color(1.0, 0.88, 0.34) if sel else sp_b["color"], false, 2.0 if sel else 1.0)
		var td: Dictionary = gs_tex.get(sid, {})
		if td.has("idle"):
			_draw_spr(td["idle"], rr.position + Vector2(26, 18), false, 0.72, Color.WHITE)
		draw_string(font, rr.position + Vector2(0, 31), sid.substr(0, 6).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 52, 5, Color(0.92, 0.94, 1.0))
	# Right card details
	var csid: String = GunsawData.ORDER[best_idx]
	var info: Dictionary = GunsawRiftExt.BESTIARY.get(csid, {})
	var rec: Dictionary = bm.get(csid, {"kills": 0, "deaths": 0})
	var card := Rect2(276, 70, 210, 186)
	draw_rect(card, Color(0.08, 0.07, 0.14, 0.95))
	draw_rect(card, Color(0.55, 0.82, 0.96), false, 1.4)
	var td_c: Dictionary = gs_tex.get(csid, {})
	if td_c.has("idle"):
		_draw_spr(td_c["idle"], card.position + Vector2(28, 30), false, 1.25, Color.WHITE)
	draw_string(font, card.position + Vector2(56, 22), String(info.get("name", csid.to_upper())), HORIZONTAL_ALIGNMENT_LEFT, 150, 10, GunsawData.get_spec(csid)["color"])
	draw_string(font, card.position + Vector2(56, 36), String(info.get("role", "")), HORIZONTAL_ALIGNMENT_LEFT, 150, 7, Color(0.84, 0.88, 0.96))
	draw_string(font, card.position + Vector2(10, 66), "ЭЛИТА: %s" % String(GunsawRiftExt.ELITE_TITLES.get(csid, "")), HORIZONTAL_ALIGNMENT_LEFT, 192, 7, Color(1.0, 0.82, 0.28))
	draw_string(font, card.position + Vector2(10, 86), "СЛАБОСТЬ: %s" % String(info.get("weak", "")), HORIZONTAL_ALIGNMENT_LEFT, 192, 7, Color(0.65, 1.0, 0.72))
	draw_string(font, card.position + Vector2(10, 104), "АТАКА: %s" % String(info.get("atk", "")), HORIZONTAL_ALIGNMENT_LEFT, 192, 7, Color(1.0, 0.66, 0.62))
	draw_string(font, card.position + Vector2(10, 122), "ТАКТИКА: %s" % String(info.get("tac", "")), HORIZONTAL_ALIGNMENT_LEFT, 192, 7, Color(0.76, 0.88, 1.0))
	draw_line(card.position + Vector2(10, 138), card.position + Vector2(200, 138), Color(0.32, 0.36, 0.48), 1.0)
	draw_string(font, card.position + Vector2(10, 156), "ПОБЕЖДЁН: %d" % int(rec.get("kills", 0)), HORIZONTAL_ALIGNMENT_LEFT, 192, 8, Color(0.55, 1.0, 0.72))
	draw_string(font, card.position + Vector2(10, 172), "СМЕРТЕЙ ОТ НЕГО: %d" % int(rec.get("deaths", 0)), HORIZONTAL_ALIGNMENT_LEFT, 192, 8, Color(1.0, 0.42, 0.48))
	var back_b := Rect2(220, 266, 136, 24)
	draw_rect(back_b, Color(0.16, 0.24, 0.32, 0.96))
	draw_rect(back_b, Color(0.55, 0.92, 1.0), false, 1.6)
	draw_string(font, back_b.position + Vector2(0, 16), "НАЗАД [ESC / X]", HORIZONTAL_ALIGNMENT_CENTER, int(back_b.size.x), 8, Color.WHITE)


func _draw_sandbox_ui(font: Font) -> void:
	draw_rect(Rect2(496, 2, 78, 18), Color(0.12, 0.22, 0.16, 0.92))
	draw_rect(Rect2(496, 2, 78, 18), Color(0.48, 0.96, 0.62), false, 1.2)
	draw_string(font, Vector2(496, 14), "СВЕРН. [TAB]" if sb_panel_open else "ПАНЕЛЬ [TAB]", HORIZONTAL_ALIGNMENT_CENTER, 78, 6, Color(0.84, 1.0, 0.88))
	if not sb_panel_open:
		return
	draw_rect(Rect2(6, 24, 566, 48), Color(0.05, 0.06, 0.10, 0.90))
	draw_rect(Rect2(6, 24, 566, 48), Color(0.42, 0.88, 0.62), false, 1.2)
	var sid: String = GunsawData.ORDER[sb_sel]
	var btns1 := [
		[Rect2(10, 26, 20, 20), "◀", Color(0.18, 0.20, 0.30)],
		[Rect2(162, 26, 20, 20), "▶", Color(0.18, 0.20, 0.30)],
		[Rect2(188, 26, 62, 20), "+СПАВН[1]", Color(0.16, 0.38, 0.24)],
		[Rect2(254, 26, 56, 20), "+ЭЛИТА[2]", Color(0.42, 0.28, 0.08)],
		[Rect2(314, 26, 56, 20), "+БОЧКА[3]", Color(0.46, 0.16, 0.14)],
		[Rect2(374, 26, 62, 20), "ИИ: БОЙ" if sb_ai else "ИИ: МАН.", Color(0.18, 0.28, 0.42)],
		[Rect2(440, 26, 58, 20), "ОЧИСТИТЬ", Color(0.28, 0.16, 0.20)],
		[Rect2(502, 26, 68, 20), "РЕПЛИКА", Color(0.28, 0.20, 0.38)],
	]
	draw_string(font, Vector2(32, 39), sid.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 128, 8, GunsawData.get_spec(sid)["color"])
	for b in btns1:
		draw_rect(b[0], b[2])
		draw_rect(b[0], Color(0.76, 0.86, 0.96), false, 1.0)
		draw_string(font, b[0].position + Vector2(0, 13), b[1], HORIZONTAL_ALIGNMENT_CENTER, int(b[0].size.x), 6, Color.WHITE)
	var btns2 := [
		[Rect2(10, 50, 92, 18), "ГЕРОЙ: " + hero_skin.to_upper(), Color(0.22, 0.18, 0.32)],
		[Rect2(108, 50, 86, 18), "HP/EN МАКС [R]", Color(0.14, 0.34, 0.28)],
		[Rect2(200, 50, 92, 18), "АРЕНА: " + ARENA_LABELS.get(arena_mode, "РАЗЛОМ"), Color(0.26, 0.20, 0.16)],
		[Rect2(298, 50, 108, 18), "СОБ.: " + String(GunsawRiftExt.EVENT_LABELS.get(wave_event, "НЕТ")), Color(0.28, 0.14, 0.24)],
		[Rect2(412, 50, 74, 18), "БОЧ.: " + String(GunsawRiftExt.BARREL_TYPES[sb_barrel_idx % GunsawRiftExt.BARREL_TYPES.size()]).to_upper(), Color(0.36, 0.18, 0.12)],
		[Rect2(492, 50, 78, 18), "В МЕНЮ [ESC]", Color(0.32, 0.14, 0.16)],
	]
	for b2 in btns2:
		draw_rect(b2[0], b2[2])
		draw_rect(b2[0], Color(0.68, 0.78, 0.90), false, 1.0)
		draw_string(font, b2[0].position + Vector2(0, 12), b2[1], HORIZONTAL_ALIGNMENT_CENTER, int(b2[0].size.x), 6, Color.WHITE)


func _draw_hero_portrait() -> void:
	var fk: String = "idle_0"
	var border_c := Color(0.42, 0.82, 1.0, 0.92)
	var jx := 0.0
	var jy := 0.0
	var is_low_hp: bool = hp < int(ceil(float(_max_hp()) * 0.5)) if hero_skin == "nut" else (hp < 10)
	var pfx_f: String = "ls_low_" if (last_stand_active and is_low_hp) else ("ls_" if last_stand_active else ("low_" if is_low_hp else ""))
	if hp <= 0:
		fk = "ko"
		border_c = Color(0.58, 0.20, 0.26, 0.92)
	elif hero_hurt_t > 0.0:
		fk = (pfx_f + "hurt") if (pfx_f != "" and _active_ftex().has(pfx_f + "hurt")) else "hurt"
		border_c = Color(1.0, 0.26, 0.32, 0.96)
		jx = sin(t * 72.0) * 1.8
		jy = cos(t * 58.0) * 1.0
	elif hero_skin == "1x" and one_x_summon_t > 0.0:
		fk = "summon"
		border_c = Color(0.28, 1.0, 0.42, 1.0)
	elif hero_skin == "1x" and (one_x_eye_t > 0.0 or one_x_eye_anim_t > 0.0):
		fk = "eye"
		border_c = Color(1.0, 0.18, 0.28, 1.0)
	elif hero_skin == "nut" and nut_ram_t > 0.0:
		fk = (pfx_f + "parry") if (pfx_f != "" and _active_ftex().has(pfx_f + "parry")) else "parry"
		border_c = Color(1.0, 0.20, 0.28, 1.0)
		jx = sin(t * 68.0) * 1.4
	elif hero_skin == "nut" and nut_slash_t > 0.0:
		fk = (pfx_f + "kick") if (pfx_f != "" and _active_ftex().has(pfx_f + "kick")) else "kick"
		border_c = Color(1.0, 0.84, 0.28, 1.0)
	elif parry_t > 0.0:
		fk = (pfx_f + "parry") if (pfx_f != "" and _active_ftex().has(pfx_f + "parry")) else "parry"
		border_c = Color(1.0, 0.88, 0.32, 1.0) if last_stand_active and not is_low_hp else (Color(1.0, 0.32, 0.36, 1.0) if (last_stand_active and is_low_hp) else Color(0.45, 1.0, 1.0, 1.0))
	elif blocking:
		fk = (pfx_f + "block") if (pfx_f != "" and _active_ftex().has(pfx_f + "block")) else "block"
		border_c = Color(0.65, 0.98, 1.0, 0.98) if block_hit_t > 0.0 else Color(0.38, 0.88, 1.0, 0.92)
	elif kick_t > 0.0 or kick_charging:
		fk = (pfx_f + "kick") if (pfx_f != "" and _active_ftex().has(pfx_f + "kick")) else "kick"
		border_c = Color(1.0, 0.36, 0.28, 0.96) if (last_stand_active and is_low_hp) else Color(1.0, 0.82, 0.28, 0.96)
	elif heal_t > 0.0:
		fk = "ls_heal" if last_stand_active else ("low_heal" if is_low_hp else "heal")
		border_c = Color(0.38, 1.0, 0.72, 0.98)
	elif last_stand_active and is_low_hp:
		fk = "ls_low"
		border_c = Color(1.0, 0.36, 0.22, 0.96)
	elif last_stand_active:
		fk = "ls_0" if int(t * 4.5) % 2 == 0 else "ls_1"
		border_c = Color(1.0, 0.88, 0.30, 0.98)
	elif is_low_hp:
		fk = "low_1" if fmod(t, 3.2) > 2.95 else "low_0"
		var lp: float = 0.5 + 0.5 * sin(t * 7.5)
		border_c = Color(0.95, 0.20 + lp * 0.22, 0.28, 0.92)
	else:
		fk = "idle_1" if fmod(t, 3.8) > 3.58 else "idle_0"
	var fr := Rect2(10.0, 206.0, 36.0, 36.0)
	draw_rect(Rect2(fr.position.x - 1.5, fr.position.y - 1.5, fr.size.x + 3.0, fr.size.y + 3.0), Color(0, 0, 0, 0.90))
	draw_rect(fr, Color(0.06, 0.05, 0.12, 0.94))
	var fk_base: String = fk.trim_prefix("ls_low_").trim_prefix("low_").trim_prefix("ls_") if hero_skin == "1x" else fk
	var fk_safe: String = fk if _active_ftex().has(fk) else (fk_base if _active_ftex().has(fk_base) else "idle_0")
	if _active_ftex().has(fk_safe):
		draw_texture_rect(_active_ftex()[fk_safe], Rect2(fr.position.x + 2.0 + jx, fr.position.y + 2.0 + jy, 32.0, 32.0), false, Color.WHITE)
	draw_rect(fr, border_c, false, 1.8)
	draw_rect(Rect2(fr.position.x + 2.0, fr.position.y + 2.0, fr.size.x - 4.0, 1.5), Color(1, 1, 1, 0.22))


func _draw_intermission_preview(font: Font) -> void:
	var panel := Rect2(174, 38, 372, 58)
	draw_rect(panel, Color(0.04, 0.05, 0.11, 0.94))
	draw_rect(panel, Color(0.55, 0.88, 1.0, 0.90), false, 1.2)
	var ids: Array = []
	for spawn_raw in pending_spawns:
		var spawn_plan: Dictionary = spawn_raw
		ids.append(String(spawn_plan.get("id", "?")))
	var enemy_text := ", ".join(ids) if not ids.is_empty() else "—"
	var event_text := String(GunsawRiftExt.EVENT_LABELS.get(wave_event, wave_event)) if wave_event != "" else "без события"
	var mode_text := "АВТО" if _intermission_mode() == "auto" else "РУЧНО"
	draw_string(font, Vector2(panel.position.x + 8, panel.position.y + 16), "ПРЕВЬЮ ВОЛНЫ %d  •  %s  •  %s" % [pending_wave, enemy_text, event_text], HORIZONTAL_ALIGNMENT_LEFT, int(panel.size.x) - 16, 7, Color(0.90, 0.97, 1.0))
	draw_string(font, Vector2(panel.position.x + 8, panel.position.y + 32), "ИНТЕРМИССИЯ: %s  •  [V] сменить режим" % mode_text, HORIZONTAL_ALIGNMENT_LEFT, int(panel.size.x) - 16, 6, Color(1.0, 0.88, 0.46))
	var timer_text := "SPACE — начать сейчас" if mode_text == "РУЧНО" else "следующая волна через %.1f с" % wave_delay_t
	draw_string(font, Vector2(panel.position.x + 8, panel.position.y + 48), timer_text + "  •  [P] пауза/фото", HORIZONTAL_ALIGNMENT_LEFT, int(panel.size.x) - 16, 6, Color(0.72, 0.84, 1.0))


func _draw_hud(font: Font) -> void:
	if hero_skin == "nut":
		_draw_nut_bar(Vector2(14, 72), hp_disp, float(_max_hp()), true, font)
		_draw_nut_bar(Vector2(40, 72), energy, 100.0, false, font)
	else:
		_draw_mm_bar(Vector2(14, 72), hp_disp, float(_max_hp()), Color(1.0, 0.94, 0.32), Color(1.0, 0.42, 0.14), "HP", font)
		_draw_mm_bar(Vector2(32, 72), energy, 100.0, Color(0.40, 0.96, 1.0), Color(0.20, 0.48, 1.0), "EN", font)
	_draw_hero_portrait()
	if hero_skin == "1x":
		if one_x_eye_t > 0.0:
			draw_rect(Rect2(0, 0, W, H), Color(0.75, 0.06, 0.14, 0.12 + 0.06 * sin(t * 14.0)))
			draw_rect(Rect2(0, 0, W, H), Color(1.0, 0.12, 0.22, 0.42), false, 8.0)
		var chips: Array = [
			["[Z]МАСС", one_x_mass_cd, Color(0.26, 1.0, 0.42)],
			["[X]ЦЕПЬ", one_x_entangle_cd, Color(0.55, 1.0, 0.62)],
			["[F]ГЛАЗ", one_x_eye_cd, Color(1.0, 0.26, 0.36)],
			["[Q]ЗОМБИ", 0.0 if energy >= 100.0 else 1.0, Color(0.32, 1.0, 0.48)],
		]
		for ci in range(chips.size()):
			var ch: Array = chips[ci]
			var cx: float = 166.0 + float(ci) * 62.0
			var ready: bool = float(ch[1]) <= 0.0
			var cc: Color = ch[2] if ready else Color(0.45, 0.48, 0.52)
			draw_rect(Rect2(cx, 286.0, 58.0, 15.0), Color(0.04, 0.08, 0.06, 0.88))
			draw_rect(Rect2(cx, 286.0, 58.0, 15.0), cc, false, 1.2)
			var clbl: String = String(ch[0]) if (ready or ci == 3) else ("%s %.1f" % [String(ch[0]).substr(0, 3), float(ch[1])])
			draw_string(font, Vector2(cx, 297.0), clbl, HORIZONTAL_ALIGNMENT_CENTER, 58, 6, cc)
	var w_lbl := "ВРЕМЯ ДЕНЬГИ • ОДИН РАУНД" if time_money and phase == "fight" else ("ПЕСОЧНИЦА" if phase == "sandbox" else (("БЕСКОНЕЧНО • ВОЛНА %d" % wave_num) if endless_mode and wave_num > TOTAL_WAVES else ("ВОЛНА %d / %d" % [wave_num, TOTAL_WAVES])))
	if hard_mode and phase != "sandbox":
		w_lbl += " • HARD"
	draw_string(font, Vector2(10, 18), "РАЗЛОМ • %s • %d" % [w_lbl, score], HORIZONTAL_ALIGNMENT_LEFT, 360, 10, Color(1.0, 0.34, 0.42) if hard_mode else Color(1.0, 0.88, 0.45))
	if time_money and phase == "fight":
		var remain := maxi(0, int(ceil(time_money_timer)))
		var timer_text := "%d:%02d" % [int(remain / 60), remain % 60]
		var urgent := remain <= 15
		draw_rect(Rect2(402, 5, 98, 23), Color(0.08, 0.04, 0.10, 0.92))
		draw_rect(Rect2(402, 5, 98, 23), Color(1.0, 0.22, 0.36) if urgent else Color(1.0, 0.82, 0.28), false, 1.5)
		draw_string(font, Vector2(402, 22), timer_text, HORIZONTAL_ALIGNMENT_CENTER, 98, 14, Color(1.0, 0.40, 0.50) if urgent else Color(1.0, 0.94, 0.65))
		draw_string(font, Vector2(402, 39), "МУЗЫКА %d/3" % time_money_music_stage, HORIZONTAL_ALIGNMENT_CENTER, 98, 6, Color(0.85, 0.78, 1.0))
	# Active challenge modifier tags
	var mtags: Array = []
	for mk in GunsawRiftExt.MOD_ORDER:
		if bool(mods.get(mk, false)):
			mtags.append(String(GunsawRiftExt.MOD_INFO[mk]["short"]))
	if not mtags.is_empty() and phase == "fight":
		draw_string(font, Vector2(10, 30), "МОДЫ: " + " • ".join(mtags), HORIZONTAL_ALIGNMENT_LEFT, 260, 6, Color(1.0, 0.80, 0.34))
	# Elite miniboss top HP bar
	for eb in enemies:
		if not eb["dead"] and bool(eb.get("elite", false)):
			var e_title: String = String(GunsawRiftExt.ELITE_TITLES.get(String(eb["id"]), "ЭЛИТА"))
			var bpct: float = clampf(float(eb["hp"]) / maxf(1.0, float(eb["max_hp"])), 0.0, 1.0)
			var bx_r := Rect2(W * 0.5 - 108.0, 26.0, 216.0, 10.0)
			draw_rect(Rect2(bx_r.position - Vector2(2, 2), bx_r.size + Vector2(4, 4)), Color(0, 0, 0, 0.86))
			draw_rect(bx_r, Color(0.18, 0.06, 0.08, 0.92))
			draw_rect(Rect2(bx_r.position.x, bx_r.position.y, bx_r.size.x * bpct, bx_r.size.y), Color(1.0, 0.72, 0.16) if float(eb.get("shield_t", 0.0)) <= 0.0 else Color(0.45, 0.92, 1.0))
			draw_rect(bx_r, Color(1.0, 0.84, 0.28), false, 1.2)
			draw_string(font, Vector2(W * 0.5 - 110.0, 22.0), "★ " + e_title, HORIZONTAL_ALIGNMENT_CENTER, 220, 7, Color(1.0, 0.88, 0.32))
			break
	# Style rank badge (D -> C -> B -> A -> S -> SS)
	if phase == "fight" and (style_pts > 1.0 or combo >= 2):
		var sr_idx: int = GunsawRiftExt.style_rank_idx(style_pts)
		var sr_d: Dictionary = GunsawRiftExt.STYLE_RANKS[sr_idx]
		var sr_col: Color = sr_d["col"]
		var sc_b: float = 1.0 + style_flash * 0.28
		draw_rect(Rect2(W - 64, 10, 52, 28), Color(0.05, 0.04, 0.08, 0.84))
		draw_rect(Rect2(W - 64, 10, 52, 28), sr_col, false, 1.8)
		draw_string(font, Vector2(W - 64, 30), String(sr_d["id"]), HORIZONTAL_ALIGNMENT_CENTER, 52, int(16.0 * sc_b), sr_col)
		var s_next: float = float(GunsawRiftExt.STYLE_RANKS[mini(sr_idx + 1, GunsawRiftExt.STYLE_RANKS.size() - 1)]["min"])
		var s_cur: float = float(sr_d["min"])
		var spct: float = 1.0 if sr_idx >= GunsawRiftExt.STYLE_RANKS.size() - 1 else clampf((style_pts - s_cur) / maxf(1.0, s_next - s_cur), 0.0, 1.0)
		draw_rect(Rect2(W - 62, 34, 48.0 * spct, 2.5), sr_col)
	if combo >= 2:
		draw_string(font, Vector2(W - 140, 52), "КОМБО ×%d" % combo, HORIZONTAL_ALIGNMENT_CENTER, 128, 11, Color(1.0, 0.42, 0.72))
	var ctrl_txt := "A/D: Марш • SPACE: Прыжок • F: ЗАВОД • SHIFT: САБЛЯ • C/X: Выпад • Q: НА ТАРАН! • ESC: Выход" if hero_skin == "nut" else "A/D: Бег • SPACE: Прыжок • F: БЛОК • C/X/↓+SPACE: Дропкик • SHIFT: PARRY • Q: OVERDRIVE • ESC: Выход"
	draw_string(font, Vector2(0, 315), ctrl_txt, HORIZONTAL_ALIGNMENT_CENTER, W, 6, Color(0.84, 0.90, 1.0, 0.88))
	if wave_banner_t > 0.0:
		var a := minf(1.0, wave_banner_t)
		draw_rect(Rect2(0, 126, W, 40), Color(0, 0, 0, 0.76 * a))
		draw_line(Vector2(0, 126), Vector2(W, 126), Color(wave_banner_col.r, wave_banner_col.g, wave_banner_col.b, a), 2.0)
		draw_line(Vector2(0, 166), Vector2(W, 166), Color(wave_banner_col.r, wave_banner_col.g, wave_banner_col.b, a), 2.0)
		draw_string(font, Vector2(0, 152), wave_banner_txt, HORIZONTAL_ALIGNMENT_CENTER, W, 19, Color(wave_banner_col.r, wave_banner_col.g, wave_banner_col.b, a))


func _draw_mm_bar(pos: Vector2, val: float, max_v: float, c_top: Color, c_bot: Color, lbl: String, font: Font) -> void:
	var segs := 20
	var bw := 12.0
	var bh := 124.0
	var sh := bh / float(segs) - 1.2
	draw_rect(Rect2(pos.x - 1, pos.y - 2, bw + 2, bh + 4), Color(0, 0, 0, 0.88))
	var filled := int(round(clampf(val / max_v, 0.0, 1.0) * float(segs)))
	for i in range(segs):
		var sy := pos.y + bh - (i + 1) * (bh / float(segs))
		if i < filled:
			var col := c_bot.lerp(c_top, float(i) / float(segs))
			draw_rect(Rect2(pos.x + 1, sy, bw - 2, sh), col)
			draw_rect(Rect2(pos.x + 2, sy + 1, 2, sh - 2), Color(1, 1, 1, 0.52))
		else:
			draw_rect(Rect2(pos.x + 1, sy, bw - 2, sh), Color(0.12, 0.14, 0.22, 0.82))
	draw_string(font, Vector2(pos.x - 2, pos.y - 6), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, c_top)


func _draw_nut_bar(pos: Vector2, val: float, max_v: float, is_hp: bool, font: Font) -> void:
	# Vertical 16-bit Sega Genesis bar inspired by image-3.png + Christmas / New Year motif!
	var bw := 11.0
	var bh := 108.0
	var cx: float = pos.x + bw * 0.5
	var ratio: float = clampf(val / maxf(1.0, max_v), 0.0, 1.0)
	var is_low: bool = is_hp and hp < int(ceil(float(_max_hp()) * 0.5))
	var en_full: bool = (not is_hp) and energy >= 100.0
	var pulse: float = 0.5 + 0.5 * sin(t * (12.0 if (is_low or en_full) else 5.5))

	# Flickering golden-orange starburst flame crown (top of image-3.png!)
	var fy: float = pos.y - 4.0
	var ray_a: float = 0.72 + pulse * 0.28
	var fcol := Color(1.0, 0.22 + pulse * 0.25, 0.28, ray_a) if is_low else Color(1.0, 0.64 + pulse * 0.24, 0.14, ray_a)
	for ra in [-2.6, -2.0, -1.57, -1.1, -0.5, -0.15, 3.0]:
		var rlen: float = (9.5 if absf(ra + 1.57) < 0.2 else 7.5) + sin(t * 18.0 + ra * 5.0) * 1.4
		draw_line(Vector2(cx, fy + 1.0), Vector2(cx + cos(ra) * rlen, fy + 1.0 + sin(ra) * rlen), fcol, 1.5)
	draw_circle(Vector2(cx, fy + 1.0), 2.5, Color(1.0, 0.94, 0.55, 0.92))
	# Dark conical turret finial cap + icy steel flange collar
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 4.0, pos.y + 1.0), Vector2(cx - 2.0, pos.y - 5.0), Vector2(cx + 2.0, pos.y - 5.0), Vector2(cx + 4.0, pos.y + 1.0)]), Color(0.08, 0.08, 0.14))
	draw_rect(Rect2(pos.x - 2.5, pos.y + 0.5, bw + 5.0, 2.5), Color(0.56, 0.78, 0.96))
	draw_rect(Rect2(pos.x - 1.5, pos.y + 0.5, bw + 3.0, 1.2), Color(0.88, 0.96, 1.0))

	# Outer steel-ice glass tube casing (beveled 16-bit metallic blue-silver!)
	draw_rect(Rect2(pos.x - 1.0, pos.y + 2.0, bw + 2.0, bh + 2.0), Color(0.08, 0.12, 0.24, 0.96))
	draw_rect(Rect2(pos.x, pos.y + 3.0, bw, bh), Color(0.42, 0.62, 0.84))
	draw_rect(Rect2(pos.x, pos.y + 3.0, 2.0, bh), Color(0.86, 0.95, 1.0))
	draw_rect(Rect2(pos.x + bw - 1.5, pos.y + 3.0, 1.5, bh), Color(0.24, 0.36, 0.54))
	# Dark inner frosted glass recess
	var ix: float = pos.x + 2.0
	var iw: float = bw - 4.0
	draw_rect(Rect2(ix, pos.y + 4.0, iw, bh - 2.0), Color(0.10, 0.16, 0.26, 0.96))

	# Festive Sega Genesis liquid fill!
	var fill_h: float = floorf((bh - 2.0) * ratio)
	var fy_top: float = pos.y + bh + 2.0 - fill_h
	if fill_h > 0.0:
		var seg_h := 4.0
		var n_seg: int = int(ceil(fill_h / seg_h))
		for si in range(n_seg):
			var y0: float = maxf(fy_top, pos.y + bh + 2.0 - float(si + 1) * seg_h)
			var y1: float = pos.y + bh + 2.0 - float(si) * seg_h
			var sh: float = maxf(1.0, y1 - y0)
			var col: Color
			if is_hp:
				if is_low:
					# Undead Bells cursed spectral ice-crimson candy pulse!
					col = Color(1.0, 0.18 + pulse * 0.16, 0.30) if (si + int(t * 7.0)) % 2 == 0 else Color(0.42, 0.72, 0.98)
				else:
					# Classic Christmas ruby candy-cane diagonal stripes!
					col = Color(0.95, 0.14, 0.26) if (si + int(t * 3.0)) % 3 != 0 else Color(1.0, 0.90, 0.92)
			else:
				if en_full:
					col = Color(1.0, 0.88, 0.26) if (si + int(t * 10.0)) % 2 == 0 else Color(1.0, 0.98, 0.78)
				else:
					# Frosted pine-emerald / glowing cyan garland!
					col = Color(0.16, 0.78, 0.56) if (si + int(t * 3.0)) % 3 != 0 else Color(0.98, 0.86, 0.30)
			draw_rect(Rect2(ix, y0, iw, sh), col)
		# Crisp specular glass highlight ribbon down left side of liquid
		draw_rect(Rect2(ix + 1.0, fy_top, 1.4, fill_h), Color(1.0, 1.0, 1.0, 0.48))

	# 3 Horizontal steel cross-bar dividers matching image-3.png (50% EXTRA WIDE winged marker!)
	for q in [0.25, 0.50, 0.75]:
		var ty: float = pos.y + 3.0 + bh * (1.0 - q)
		var wing: float = 6.5 if absf(q - 0.5) < 0.02 else 3.5
		draw_rect(Rect2(pos.x - wing, ty - 1.0, bw + wing * 2.0, 2.6), Color(0.08, 0.12, 0.24))
		draw_rect(Rect2(pos.x - wing + 0.5, ty - 0.6, bw + wing * 2.0 - 1.0, 1.6), Color(0.68, 0.86, 1.0) if absf(q - 0.5) < 0.02 else Color(0.46, 0.66, 0.88))
		draw_line(Vector2(pos.x - wing + 1.0, ty - 0.6), Vector2(pos.x + bw + wing - 1.0, ty - 0.6), Color(0.92, 0.98, 1.0), 0.9)
		if absf(q - 0.5) < 0.02:
			# Festive ruby/gold Xmas bulbs marking the exact 15 HP (50%) Undead Bells threshold!
			var bcol := Color(1.0, 0.22 + pulse * 0.22, 0.32) if is_hp else Color(1.0, 0.88, 0.28)
			draw_circle(Vector2(pos.x - wing, ty + 0.2), 1.8, bcol)
			draw_circle(Vector2(pos.x + bw + wing, ty + 0.2), 1.8, bcol)

	# Sculpted frosty blue-silver 16-bit Sega pixel skull pedestal (image-3.png!)
	var sy: float = pos.y + bh + 3.0
	# Cranium
	draw_rect(Rect2(cx - 7.0, sy, 14.0, 11.0), Color(0.08, 0.12, 0.24))
	draw_rect(Rect2(cx - 6.0, sy + 1.0, 12.0, 9.0), Color(0.62, 0.80, 0.98))
	draw_rect(Rect2(cx - 5.0, sy + 1.0, 10.0, 3.0), Color(0.90, 0.96, 1.0))
	draw_rect(Rect2(cx - 4.0, sy + 9.0, 8.0, 5.0), Color(0.08, 0.12, 0.24))
	draw_rect(Rect2(cx - 3.0, sy + 9.0, 6.0, 4.0), Color(0.76, 0.88, 1.0))
	# Deep dark eye sockets (glowing red eyes in Undead Bells < 15 HP state!)
	draw_rect(Rect2(cx - 4.8, sy + 4.2, 3.6, 3.4), Color(0.05, 0.04, 0.10))
	draw_rect(Rect2(cx + 1.2, sy + 4.2, 3.6, 3.4), Color(0.05, 0.04, 0.10))
	if is_low:
		draw_rect(Rect2(cx - 3.6, sy + 5.2, 1.4, 1.4), Color(1.0, 0.22, 0.34))
		draw_rect(Rect2(cx + 2.2, sy + 5.2, 1.4, 1.4), Color(1.0, 0.22, 0.34))
	elif en_full:
		draw_rect(Rect2(cx - 3.6, sy + 5.2, 1.4, 1.4), Color(1.0, 0.90, 0.30))
		draw_rect(Rect2(cx + 2.2, sy + 5.2, 1.4, 1.4), Color(1.0, 0.90, 0.30))
	# Triangular nose cavity + serrated skull teeth
	draw_rect(Rect2(cx - 0.8, sy + 7.4, 1.6, 1.6), Color(0.06, 0.06, 0.12))
	for tx in [-2.0, 0.0, 2.0]:
		draw_line(Vector2(cx + tx, sy + 10.0), Vector2(cx + tx, sy + 12.8), Color(0.14, 0.18, 0.30), 0.9)
	# Tiny Christmas holly leaves & red berry tucked on the skull temple!
	draw_rect(Rect2(cx + 4.0, sy, 3.0, 2.0), Color(0.16, 0.68, 0.36))
	draw_rect(Rect2(cx + 5.0, sy + 1.5, 2.2, 2.0), Color(0.12, 0.56, 0.30))
	draw_circle(Vector2(cx + 4.5, sy + 1.5), 1.3, Color(1.0, 0.18, 0.28))

	# Crisp numeric label above flame
	var lcol := Color(1.0, 0.42, 0.50) if is_low else (Color(1.0, 0.90, 0.38) if is_hp else Color(0.55, 1.0, 0.86))
	draw_string(font, Vector2(pos.x - 4.0, pos.y - 14.0), "%d" % int(round(val)) if is_hp else "EN", HORIZONTAL_ALIGNMENT_CENTER, int(bw + 8.0), 6, lcol)


func _draw_cutscene(font: Font) -> void:
	draw_rect(Rect2(0, 0, W, 42), Color(0, 0, 0, 1.0))
	draw_rect(Rect2(0, H - 102, W, 102), Color(0, 0, 0, 1.0))
	var d: Dictionary = _active_dlg()[dlg_idx]
	var box := Rect2(44, H - 90, W - 88, 76)
	draw_rect(box, Color(0.05, 0.04, 0.09, 0.96))
	draw_rect(box, d["col"], false, 2.0)
	var ptex: Texture2D = _active_htex().get("idle_0", null) if d["who"] == "hero" else gs_tex.get(d["who"], {}).get("alert", null)
	if ptex != null:
		_draw_spr(ptex, Vector2(82, H - 52), false, 1.9, Color.WHITE)
	draw_string(font, Vector2(124, H - 70), d["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, d["col"])
	var shown: String = String(d["txt"]).substr(0, int(dlg_chars))
	draw_multiline_string(font, Vector2(124, H - 50), shown, HORIZONTAL_ALIGNMENT_LEFT, 384, 9, -1, Color.WHITE)
	draw_string(font, Vector2(315, H - 20), "SPACE / клик — далее  •  ESC — выход", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.75, 0.80, 0.92))


func _draw_win_cutscene(font: Font) -> void:
	# Unique hero-specific victory cutscene backdrop & atmosphere!
	var wp: float = clampf(win_walk_t / 4.4, 0.0, 1.0) if win_walking else 0.0
	var bands: Array
	if hero_skin == "1x":
		bands = [Color(0.02, 0.05, 0.03), Color(0.04, 0.14, 0.06), Color(0.08, 0.28, 0.12), Color(0.10, 0.42, 0.16), Color(0.05, 0.18, 0.08), Color(0.02, 0.08, 0.04)]
	elif hero_skin == "crow":
		bands = [Color(0.04, 0.01, 0.03), Color(0.16, 0.02, 0.06), Color(0.32, 0.04, 0.08), Color(0.42, 0.06, 0.10), Color(0.22, 0.03, 0.06), Color(0.08, 0.02, 0.04)]
	elif hero_skin == "nut":
		bands = [Color(0.04, 0.05, 0.16), Color(0.06, 0.10, 0.28), Color(0.10, 0.16, 0.36), Color(0.14, 0.22, 0.44), Color(0.20, 0.28, 0.50), Color(0.32, 0.40, 0.62)]
	else:
		bands = [Color(0.11, 0.04, 0.16), Color(0.28, 0.08, 0.24), Color(0.55, 0.16, 0.22), Color(0.82, 0.34, 0.18), Color(0.96, 0.60, 0.24), Color(1.0, 0.86, 0.48)]
	var bh: float = FLOOR_Y / float(bands.size())
	for bi in range(bands.size()):
		draw_rect(Rect2(0.0, float(bi) * bh, W, bh + 1.0), bands[bi])

	var sun_pos: Vector2 = Vector2(452.0, FLOOR_Y - 38.0 + wp * 26.0)
	if hero_skin == "1x":
		# 4th-dimension shattered crimson eye beam & rising code matrix + zombie honor guard!
		draw_rect(Rect2(284.0 + sin(t * 24.0) * 2.0, 0.0, 26.0, FLOOR_Y), Color(1.0, 0.10, 0.22, 0.16))
		draw_circle(Vector2(297.0, 88.0), 42.0 + sin(t * 5.0) * 4.0, Color(1.0, 0.12, 0.24, 0.30))
		draw_circle(Vector2(297.0, 88.0), 18.0, Color(1.0, 0.24, 0.34, 0.85))
		for gi in range(20):
			var gx := fmod(float(gi) * 31.0 + sin(t * 2.0 + float(gi)) * 8.0, W)
			var gy := fmod(FLOOR_Y - t * (28.0 + float(gi % 4) * 10.0) + float(gi * 23), FLOOR_Y)
			draw_rect(Rect2(gx, gy, 3.0, 7.0), Color(0.28, 1.0, 0.42, 0.65))
		for gx2 in [70.0, 178.0, 392.0]:
			draw_rect(Rect2(gx2, 40.0 + sin(t * 14.0 + gx2) * 30.0, 62.0, 2.0), Color(0.10, 0.98, 0.38, 0.45))
		if not one_x_minion_tex.is_empty():
			var zt: Texture2D = one_x_minion_tex[int(t * 5.0) % one_x_minion_tex.size()]
			_draw_spr(zt, Vector2(96.0, FLOOR_Y - 14.0), false, 1.0, Color(1, 1, 1, 0.92))
			_draw_spr(zt, Vector2(146.0, FLOOR_Y - 14.0), false, 1.0, Color(1, 1, 1, 0.92))
	elif hero_skin == "crow":
		# Blood moon & swirling crimson/obsidian flock feathers!
		draw_circle(Vector2(452.0, 84.0), 58.0, Color(1.0, 0.14, 0.22, 0.24))
		draw_circle(Vector2(452.0, 84.0), 40.0, Color(0.95, 0.16, 0.26, 0.92))
		for fi in range(22):
			var fx0 := fmod(float(fi) * 44.0 + t * (22.0 + float(fi % 4) * 8.0), W + 40.0) - 20.0
			var fy0 := fmod(float(fi * 29) + t * 14.0 + sin(t * 3.0 + float(fi)) * 12.0, FLOOR_Y)
			draw_rect(Rect2(fx0, fy0, 5.0, 2.2), Color(0.96, 0.18, 0.28, 0.80) if fi % 2 == 0 else Color(0.08, 0.06, 0.10, 0.86))
	elif hero_skin == "nut":
		# Winter midnight fireworks & drifting snow!
		for fwi in range(4):
			var fc := Vector2(110.0 + float(fwi) * 120.0, 62.0 + float((fwi * 27) % 44))
			var ph := fmod(t * 0.75 + float(fwi) * 0.31, 1.0)
			var fcol := Color(1.0, 0.86, 0.28, 1.0 - ph) if fwi % 2 == 0 else Color(1.0, 0.28, 0.42, 1.0 - ph)
			for ri in range(8):
				var ang := float(ri) * TAU / 8.0
				draw_circle(fc + Vector2(cos(ang), sin(ang)) * ph * 34.0, 2.0, fcol)
		for sni in range(28):
			var sx0 := fmod(float(sni) * 29.0 + sin(t * 1.4 + float(sni)) * 12.0, W)
			var sy0 := fmod(float(sni * 19) + t * (20.0 + float(sni % 3) * 8.0), FLOOR_Y)
			draw_circle(Vector2(sx0, sy0), 1.6, Color(0.96, 0.98, 1.0, 0.82))
	else:
		# Classic glowing setting sun for Rift hero!
		draw_circle(sun_pos, 118.0 + sin(t * 1.6) * 5.0, Color(1.0, 0.66, 0.24, 0.18))
		draw_circle(sun_pos, 84.0 + sin(t * 2.1) * 4.0, Color(1.0, 0.78, 0.34, 0.30))
		draw_circle(sun_pos, 58.0, Color(1.0, 0.90, 0.56, 0.86))
		draw_circle(sun_pos, 46.0, Color(1.0, 0.98, 0.80, 0.95))

	# Gunsaw parallax ridges silhouetted against the warm sunset
	_draw_parallax_layer("gg_bg_far", -t * 1.4 - wp * 18.0, FLOOR_Y - 38.0, 0.62, Color(0.38, 0.16, 0.22, 0.72))
	_draw_parallax_layer("gg_bg_mid", -t * 2.6 - wp * 34.0, FLOOR_Y + 2.0, 0.68, Color(0.24, 0.10, 0.16, 0.84))
	_draw_parallax_layer("gg_bg_near", -wp * 54.0, FLOOR_Y + 2.0, 0.56, Color(0.14, 0.06, 0.10, 0.92))

	# Warm drifting sunset embers
	for em in embers:
		var ec: Color = Color(1.0, 0.86, 0.42, clampf(0.45 + 0.35 * sin(t * 3.0 + float(em["x"])), 0.0, 1.0))
		draw_rect(Rect2(float(em["x"]), float(em["y"]), 2.2, 2.2), ec)

	# Tiled floor bathed in golden sunset tint
	if env_tex.has("gg_tile_floor_top"):
		var ftop: Texture2D = env_tex["gg_tile_floor_top"]
		var fx: float = 0.0
		while fx < W:
			draw_texture_rect(ftop, Rect2(fx, FLOOR_Y, 50.0, 50.0), false, Color(0.95, 0.62, 0.44))
			fx += 50.0
	else:
		draw_rect(Rect2(0, FLOOR_Y, W, H - FLOOR_Y), Color(0.14, 0.06, 0.08))
	draw_rect(Rect2(0, FLOOR_Y, W, 3.0), Color(1.0, 0.82, 0.40, 0.88))

	# Fallen defeated enemies exchanging their final words
	var fallen: Array = [
		{"id": "baron", "x": 318.0},
		{"id": "roza", "x": 374.0},
		{"id": "experiment", "x": 424.0},
	]
	var cur_who: String = "" if win_walking else String(_active_win_dlg()[win_dlg_idx]["who"])
	for fo_raw in fallen:
		var fo: Dictionary = fo_raw
		var fid: String = String(fo["id"])
		var ftex_d: Dictionary = gs_tex.get(fid, {})
		var ftex: Texture2D = ftex_d.get("death", ftex_d.get("idle", null))
		if ftex != null:
			var f_a: float = 0.96 if cur_who == fid else 0.72
			var f_col: Color = Color(1.12, 0.90, 0.72, f_a) if cur_who == fid else Color(0.68, 0.44, 0.36, f_a)
			_draw_spr(ftex, Vector2(float(fo["x"]), FLOOR_Y - 11.0), true, 1.0, f_col)

	# Hero standing during farewell dialogue -> walking into the glowing sunset!
	var w_pfx: String = _hero_state_prefix()
	var hx: float = 152.0
	var hy: float = FLOOR_Y - 16.0
	var h_sc: float = 1.1
	var h_key: String = w_pfx + ("idle_0" if int(t * 3.0) % 2 == 0 else "idle_1")
	var h_alpha: float = 1.0
	if win_walking:
		hx = lerpf(152.0, 452.0, wp)
		hy = lerpf(FLOOR_Y - 16.0, FLOOR_Y - 12.0, wp)
		h_sc = lerpf(1.1, 0.42, wp)
		h_key = w_pfx + ("run_%d" % (int(t * 7.5) % 4))
		h_alpha = clampf(1.0 - maxf(0.0, (wp - 0.68) / 0.32), 0.0, 1.0)
	if _active_htex().has(h_key):
		var h_tint: Color = Color(1.0, 0.88, 0.68, h_alpha).lerp(Color(1.0, 0.96, 0.78, h_alpha), wp)
		_draw_spr(_active_htex()[h_key], Vector2(hx, hy), false, h_sc, h_tint)

	# Cinema letterbox bars
	draw_rect(Rect2(0, 0, W, 38), Color.BLACK)
	if win_walking:
		draw_rect(Rect2(0, H - 44, W, 44), Color.BLACK)
		draw_string(font, Vector2(0, H - 18), "Конец...  •  SPACE / клик — итоги", HORIZONTAL_ALIGNMENT_CENTER, W, 9, Color(1.0, 0.88, 0.56, 0.82))
		# Soft golden sunset fade-out near end of walk
		if wp > 0.60:
			var fa: float = clampf((wp - 0.60) / 0.40, 0.0, 1.0)
			draw_rect(Rect2(0, 0, W, H), Color(1.0, 0.82, 0.42, fa * 0.90))
	else:
		draw_rect(Rect2(0, H - 102, W, 102), Color.BLACK)
		var d: Dictionary = _active_win_dlg()[win_dlg_idx]
		var box: Rect2 = Rect2(44, H - 90, W - 88, 76)
		draw_rect(box, Color(0.08, 0.04, 0.05, 0.94))
		draw_rect(box, d["col"], false, 2.0)
		var dw: String = String(d["who"])
		var ptex: Texture2D = _active_htex().get("idle_0", null) if dw == "hero" else gs_tex.get(dw, {}).get("death", gs_tex.get(dw, {}).get("alert", null))
		if ptex != null:
			_draw_spr(ptex, Vector2(82, H - 52), dw != "hero", 1.9, Color.WHITE)
		draw_string(font, Vector2(124, H - 70), d["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, d["col"])
		var shown: String = String(d["txt"]).substr(0, int(win_dlg_chars))
		draw_multiline_string(font, Vector2(124, H - 50), shown, HORIZONTAL_ALIGNMENT_LEFT, 384, 9, -1, Color.WHITE)
		draw_string(font, Vector2(315, H - 20), "SPACE / клик — далее  •  ESC — выход", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.96, 0.86, 0.68))


func _draw_glory_kill(font: Font) -> void:
	var gkd: Dictionary = GLORY_KILLS[gk_species]
	var col: Color = gkd["col"]
	var gt := gk_t
	var fy := 228.0
	var sc_a := 2.6
	var sc_h := 2.4

	# Dramatic arena backdrop + letterbox
	draw_rect(Rect2(0, 0, W, H), Color(0.04, 0.01, 0.05))
	draw_circle(Vector2(W * 0.5, 146.0), 145.0 + sin(gt * 9.0) * 14.0, Color(col.r, col.g, col.b, 0.14))
	draw_circle(Vector2(W * 0.5, 146.0), 86.0 + sin(gt * 14.0) * 10.0, Color(col.r, col.g, col.b, 0.16))
	# Radial comic speed lines during active duel
	if gt >= 0.55 and gt < 2.25:
		for i in range(18):
			var ang := float(i) / 18.0 * TAU + gt * 1.4
			var r0 := 72.0 + sin(gt * 30.0 + float(i)) * 14.0
			draw_line(Vector2(W * 0.5 + cos(ang) * r0, 146.0 + sin(ang) * r0), Vector2(W * 0.5 + cos(ang) * 320.0, 146.0 + sin(ang) * 200.0), Color(col.r, col.g, col.b, 0.28), 1.5)
	# Floor stage
	draw_rect(Rect2(0, fy, W, H - fy), Color(0.09, 0.05, 0.12))
	draw_rect(Rect2(0, fy, W, 3), col)
	draw_rect(Rect2(0, 0, W, 38), Color.BLACK)
	draw_rect(Rect2(0, H - 56, W, 56), Color.BLACK)

	# Seamless climax impact pulse directly inside the live duel (NO jarring icon card pop-up!)
	var in_climax := (gt >= 1.75 and gt < 2.24)
	if in_climax:
		var cp := clampf((gt - 1.75) / 0.49, 0.0, 1.0)
		var pulse_r := 32.0 + cp * 185.0
		draw_arc(Vector2(W * 0.5, 152.0), pulse_r, 0.0, TAU, 36, Color(col.r, col.g, col.b, (1.0 - cp) * 0.92), 5.0)
		draw_arc(Vector2(W * 0.5, 152.0), maxf(4.0, pulse_r - 22.0), 0.0, TAU, 32, Color(1.0, 1.0, 1.0, (1.0 - cp) * 0.72), 2.5)
		var climax_zoom := 1.0 + sin(cp * PI) * 0.14
		sc_a = 2.6 * climax_zoom
		sc_h = 2.4 * climax_zoom

	# Base animated choreography state for Attacker & Hero
	var ax := 175.0
	var ay := fy - 42.0
	var a_flip := false
	var a_st := "alert"
	var a_rot := 0.0
	var a_mod := Color.WHITE

	var hx := 380.0
	var hy := fy - 38.0
	var h_flip := true
	var h_key := "idle_0"
	var h_rot := 0.0
	var h_mod := Color.WHITE
	var h_vis := true
	var react_icon := ""

	var p_in := clampf(gt / 0.65, 0.0, 1.0)
	var p_act := clampf((gt - 0.65) / 1.55, 0.0, 1.0)
	var p_post := clampf((gt - 2.22) / 1.55, 0.0, 1.0)
	var is_post := gt >= 2.22

	if gk_species == "experiment":
		if not is_post:
			ax = lerpf(110.0, 272.0, minf(1.0, p_in * 1.4))
			a_st = "move" if gt < 0.65 else "attack"
			h_key = "crouch" if gt < 0.65 else "hurt"
			if gt >= 0.65:
				var shots := int((gt - 0.65) * 3.0)
				hx = 335.0 + float(shots) * 18.0 + sin(gt * 60.0) * 4.0
				if fmod(gt - 0.65, 0.33) < 0.14:
					draw_circle(Vector2(ax + 34.0, ay - 6.0), 18.0, Color(1.0, 0.90, 0.45, 0.9))
					draw_line(Vector2(ax + 30.0, ay - 6.0), Vector2(hx, ay - 6.0), Color(1.0, 0.96, 0.65), 4.0)
				h_rot = minf(24.0, p_act * 28.0)
		else:
			# Shocked nervous recoil reaction!
			ax = 250.0 - minf(1.0, p_post * 2.5) * 58.0
			ay = fy - 42.0 - absf(sin(p_post * PI * 2.0)) * (18.0 if p_post < 0.5 else 0.0)
			a_st = "alert" if p_post < 0.55 else "idle"
			hx = 408.0
			hy = fy - 24.0
			h_key = "ko"
			h_rot = 86.0
			react_icon = "?! (пот)"

	elif gk_species == "albino":
		if not is_post:
			ax = 128.0
			a_st = "alert" if gt < 1.15 else "attack"
			# Laser sight sweeps onto hero chest
			var ly := lerpf(ay - 40.0, hy - 8.0, minf(1.0, gt / 0.95))
			draw_line(Vector2(ax + 26.0, ay - 6.0), Vector2(W, ly), Color(1.0, 0.18, 0.22, 0.78), 1.5)
			if gt >= 1.15:
				draw_line(Vector2(ax + 24.0, ay - 6.0), Vector2(W, hy - 6.0), Color(1.0, 0.98, 0.88), 12.0 * (1.0 - p_act * 0.4))
				draw_circle(Vector2(hx, hy - 6.0), 34.0 * sin(clampf((gt - 1.15) / 0.65, 0.0, 1.0) * PI), Color(1.0, 1.0, 0.9, 0.82))
				hx = 380.0 + (gt - 1.15) * 145.0
				h_key = "hurt"
				h_rot = (gt - 1.15) * 85.0
				h_mod = Color(1.8, 1.7, 1.4)
			else:
				h_key = "idle_0"
		else:
			# Calm stoic sniper stance with golden glint
			ax = 148.0
			a_st = "idle"
			hx = 456.0
			hy = fy - 24.0
			h_key = "ko"
			h_rot = 90.0
			draw_line(Vector2(ax + 12.0, ay - 36.0), Vector2(ax + 12.0, ay - 68.0), Color(1.0, 0.96, 0.80, 0.45 + 0.35 * sin(gt * 8.0)), 2.0)
			react_icon = "TARGET OFF"

	elif gk_species == "orange":
		if not is_post:
			ax = lerpf(130.0, 224.0, minf(1.0, p_in * 1.5))
			a_st = "attack" if gt >= 0.65 else "move"
			if gt >= 0.65:
				var mx := lerpf(ax + 34.0, 396.0, p_act)
				draw_circle(Vector2(mx, hy - 14.0), 10.0, Color(1.0, 0.65, 0.22))
				draw_circle(Vector2(mx - 12.0, hy + 8.0), 10.0, Color(1.0, 0.45, 0.12))
				if p_act > 0.52:
					draw_circle(Vector2(396.0, hy - 6.0), 42.0 * (p_act - 0.5) * 2.0, Color(1.0, 0.55, 0.14, 0.72))
					h_key = "ko"
					hy = fy - 38.0 - sin((p_act - 0.52) / 0.48 * PI) * 62.0
					h_rot = (p_act - 0.52) * 180.0
				else:
					h_key = "hurt"
					hx = 380.0 + sin(gt * 45.0) * 5.0
		else:
			# Celebratory heavy bounce!
			ax = 216.0
			ay = fy - 42.0 - absf(sin(p_post * PI * 4.0)) * 28.0
			a_st = "alert" if int(p_post * 6.0) % 2 == 0 else "idle"
			hx = 432.0
			hy = fy - 24.0
			h_key = "ko"
			h_rot = 88.0
			react_icon = "ОЙ! БАБАХ!"

	elif gk_species == "milky":
		if not is_post:
			ax = 152.0
			a_st = "attack" if gt >= 0.7 else "alert"
			var rr := maxf(24.0, 88.0 - p_in * 64.0)
			draw_arc(Vector2(hx, hy), rr, 0.0, TAU, 24, Color(1.0, 0.24, 0.28, 0.88), 2.0)
			draw_line(Vector2(hx - rr - 6.0, hy), Vector2(hx + rr + 6.0, hy), Color(1.0, 0.24, 0.28, 0.75), 1.5)
			draw_line(Vector2(hx, hy - rr - 6.0), Vector2(hx, hy + rr + 6.0), Color(1.0, 0.24, 0.28, 0.75), 1.5)
			if gt >= 0.7:
				var bidx := int((gt - 0.7) / 0.32)
				hx = 365.0 + float(mini(3, bidx)) * 18.0
				h_key = "hurt" if bidx < 3 else "ko"
				if fmod(gt - 0.7, 0.32) < 0.14:
					draw_line(Vector2(ax + 26.0, ay - 6.0), Vector2(hx, hy - 6.0), Color(0.55, 0.96, 1.0), 4.0)
		else:
			# Crisp robotic scan + green checkmark
			ax = 186.0
			a_st = "idle"
			hx = 420.0
			hy = fy - 24.0
			h_key = "ko"
			h_rot = 90.0
			var scan_x := lerpf(380.0, 460.0, 0.5 + 0.5 * sin(gt * 6.0))
			draw_line(Vector2(scan_x, fy - 72.0), Vector2(scan_x, fy), Color(0.45, 1.0, 0.65, 0.55), 2.0)
			react_icon = "[OK] 03"

	elif gk_species == "leapy":
		if not is_post:
			# High arc dive-shot spotlight!
			ax = lerpf(118.0, 290.0, p_in if gt < 0.65 else 1.0)
			if gt < 0.65:
				ay = fy - 42.0 - sin(p_in * PI) * 112.0
				a_st = "move"
			else:
				ay = fy - 42.0 - (1.0 - p_act) * 112.0
				a_st = "attack"
				draw_line(Vector2(ax, ay), Vector2(hx, hy), Color(0.95, 0.98, 0.38, 0.85), 5.0)
				draw_circle(Vector2(hx, hy), 26.0 * p_act, Color(1.0, 0.94, 0.35, 0.45))
				h_key = "hurt" if p_act < 0.7 else "ko"
				hy = fy - 38.0 + p_act * 14.0
				h_rot = p_act * 82.0
			# Spotlight cone from ceiling
			draw_line(Vector2(ax - 24.0, 38.0), Vector2(ax - 50.0, fy), Color(1.0, 0.98, 0.5, 0.22), 18.0)
		else:
			# Ecstatic star jump pose + camera flashes!
			ax = 230.0
			ay = fy - 42.0 - absf(sin(p_post * PI * 5.0)) * 34.0
			a_st = "alert"
			hx = 398.0
			hy = fy - 24.0
			h_key = "ko"
			h_rot = 90.0
			if int(gt * 9.0) % 2 == 0:
				draw_circle(Vector2(138.0, 96.0), 16.0, Color(1.0, 1.0, 0.9, 0.85))
				draw_circle(Vector2(342.0, 84.0), 12.0, Color(1.0, 1.0, 0.9, 0.75))
			react_icon = "*FLASH!*"

	elif gk_species == "chompy":
		# Crashing abyssal wave!
		var wh := sin(minf(1.0, gt / 1.9) * PI) * 84.0
		draw_rect(Rect2(0, fy - wh, W, wh), Color(0.24, 0.44, 0.92, 0.42))
		if not is_post:
			ax = lerpf(110.0, 345.0, minf(1.0, p_act * 1.4)) if gt >= 0.65 else 135.0
			a_st = "attack" if gt >= 0.65 else "move"
			if gt >= 0.85:
				hx = ax + 24.0 + sin(gt * 52.0) * 8.0
				hy = ay - 8.0 + cos(gt * 48.0) * 6.0
				h_key = "hurt"
				h_rot = sin(gt * 35.0) * 38.0
				for bi in range(6):
					draw_circle(Vector2(hx + sin(gt * 10.0 + float(bi)) * 30.0, hy - 18.0 + cos(gt * 8.0 + float(bi)) * 20.0), 5.0, Color(0.68, 0.90, 1.0, 0.75))
		else:
			ax = 210.0
			ay = fy - 42.0 - absf(sin(p_post * PI * 6.0)) * 18.0
			a_rot = sin(p_post * PI * 6.0) * 14.0
			a_st = "idle"
			hx = 420.0
			hy = fy - 24.0
			h_key = "ko"
			h_rot = 90.0
			react_icon = "<3 :D"

	elif gk_species == "roza":
		if not is_post:
			ax = 165.0
			ay = fy - 46.0 - sin(gt * 4.0) * 8.0
			a_st = "attack" if gt >= 0.6 else "alert"
			if gt >= 0.6:
				var ice_h := minf(84.0, p_act * 120.0)
				draw_rect(Rect2(hx - 34.0, fy - ice_h, 68.0, ice_h), Color(0.55, 0.92, 1.0, 0.52))
				draw_rect(Rect2(hx - 34.0, fy - ice_h, 68.0, ice_h), Color(0.88, 1.0, 1.0, 0.92), false, 2.5)
				draw_line(Vector2(ax + 24.0, ay), Vector2(hx - 34.0, fy - ice_h * 0.5), Color(0.75, 0.98, 1.0, 0.72), 4.0)
				h_key = "ko" if p_act > 0.35 else "hurt"
				h_mod = Color(0.65, 0.94, 1.25)
		else:
			# Coldly turns her back + drifting snow
			ax = 152.0
			a_flip = true
			a_st = "idle"
			hx = 398.0
			hy = fy - 24.0
			h_key = "ko"
			h_rot = 90.0
			h_mod = Color(0.62, 0.92, 1.2)
			for si in range(14):
				var sx_f := fmod(float(si) * 43.0 + gt * 18.0, W)
				var sy_f := fmod(float(si) * 29.0 + gt * 34.0, fy)
				draw_rect(Rect2(sx_f, sy_f, 3, 3), Color(0.85, 0.98, 1.0, 0.8))
			react_icon = "*Брр...*"

	elif gk_species == "voyager":
		if not is_post:
			var tele := int(maxf(0.0, gt - 0.6) / 0.36)
			if gt < 0.6:
				ax = 160.0
				a_mod = Color(1.0, 1.0, 1.0, 1.0 - p_in * 0.6)
				a_st = "alert"
			else:
				if tele % 3 == 0:
					ax = hx - 66.0
					ay = fy - 42.0
					a_flip = false
				elif tele % 3 == 1:
					ax = hx + 66.0
					ay = fy - 42.0
					a_flip = true
				else:
					ax = hx
					ay = fy - 118.0
					a_flip = false
				a_st = "attack"
				# 3 rapid magenta claw slashes across Hero!
				for sl in range(mini(3, tele + 1)):
					var y0 := fy - 76.0 + float(sl) * 22.0
					draw_line(Vector2(hx - 62.0, y0), Vector2(hx + 62.0, y0 + 18.0), Color(0.88, 0.34, 0.78, 0.92), 4.0)
					draw_line(Vector2(hx - 56.0, y0), Vector2(hx + 56.0, y0 + 18.0), Color.WHITE, 1.5)
				h_key = "hurt" if tele < 2 else "ko"
				hx = 380.0 + sin(gt * 58.0) * 7.0
		else:
			# Translucent hovering shadow watching prey
			ax = 340.0
			ay = fy - 96.0 - sin(gt * 3.5) * 8.0
			a_mod = Color(1.0, 0.75, 1.0, 0.56 + 0.25 * sin(gt * 5.0))
			a_st = "idle"
			hx = 388.0
			hy = fy - 24.0
			h_key = "ko"
			h_rot = 90.0
			react_icon = "..."

	elif gk_species == "baron":
		if not is_post:
			ax = 128.0
			a_st = "attack" if gt >= 0.7 else "alert"
			if gt >= 0.7:
				for deg in [-28, -14, 0, 14, 28]:
					var rad := deg_to_rad(float(deg))
					var len_b := minf(420.0, p_act * 640.0)
					draw_line(Vector2(ax + 30.0, ay - 8.0), Vector2(ax + 30.0 + cos(rad) * len_b, ay - 8.0 + sin(rad) * len_b), Color(1.0, 0.78, 0.24, 0.85), 5.0)
					draw_line(Vector2(ax + 30.0, ay - 8.0), Vector2(ax + 30.0 + cos(rad) * len_b, ay - 8.0 + sin(rad) * len_b), Color(1.0, 0.26, 0.22), 2.0)
				hx = minf(528.0, 340.0 + p_act * 280.0)
				h_key = "hurt"
				h_rot = p_act * 65.0
				if hx >= 522.0:
					draw_circle(Vector2(538.0, hy), 26.0, Color(1.0, 0.65, 0.35, 0.62))
		else:
			# Solemn dignified honor bow + rising golden embers!
			ax = 178.0
			a_st = "idle"
			a_rot = 12.0 * sin(minf(1.0, p_post * 2.0) * PI * 0.5)
			hx = 502.0
			hy = fy - 24.0
			h_key = "ko"
			h_rot = 90.0
			for ei in range(8):
				var ex := 140.0 + float(ei) * 42.0
				var ey := fmod(fy - gt * 38.0 - float(ei) * 19.0, fy)
				if ey < 38.0:
					ey += fy - 38.0
				draw_rect(Rect2(ex, ey, 3, 3), Color(1.0, 0.84, 0.28, 0.78))
			react_icon = "ЧЕСТЬ."

	elif gk_species == "chik":
		if not is_post:
			if gt < 0.65:
				ax = lerpf(110.0, 200.0, p_in)
				ay = lerpf(fy - 42.0, 72.0, p_in)
				a_st = "move"
			else:
				ax = lerpf(200.0, 468.0, p_act)
				ay = lerpf(72.0, fy - 42.0, p_act)
				a_st = "attack"
				draw_line(Vector2(180.0, 62.0), Vector2(ax, ay), Color(0.95, 0.38, 0.74, 0.9), 7.0)
				if p_act > 0.42:
					h_key = "hurt" if p_act < 0.75 else "ko"
					hy = fy - 38.0 - sin((p_act - 0.42) / 0.58 * PI) * 48.0
					h_rot = (p_act - 0.42) * 145.0
		else:
			# Casual shrug / incident at work!
			ax = 456.0
			a_flip = true
			a_st = "idle"
			hx = 350.0
			hy = fy - 24.0
			h_key = "ko"
			h_rot = 90.0
			react_icon = "! УПС"

	elif gk_species == "crystal":
		if not is_post:
			ax = 165.0
			a_st = "attack" if gt >= 0.6 else "alert"
			if gt >= 0.6:
				var q := p_act
				if q < 0.35:
					# Tongue extends and grabs hero!
					var tx := lerpf(ax + 24.0, 380.0, q / 0.35)
					draw_line(Vector2(ax + 22.0, ay - 6.0), Vector2(tx, hy - 6.0), Color(1.0, 0.44, 0.76), 7.0)
					h_key = "hurt"
				elif q < 0.72:
					# Physically yank & swing hero overhead in suplex arc!
					var arc := (q - 0.35) / 0.37
					hx = lerpf(380.0, 315.0, arc)
					hy = fy - 38.0 - sin(arc * PI) * 116.0
					h_rot = arc * -175.0
					h_key = "hurt"
					draw_line(Vector2(ax + 22.0, ay - 6.0), Vector2(hx, hy), Color(1.0, 0.44, 0.76), 6.0)
				else:
					# SLAM into floor with green shock ring!
					hx = 320.0
					hy = fy - 24.0
					h_key = "ko"
					h_rot = 90.0
					draw_arc(Vector2(320.0, fy - 4.0), (q - 0.72) * 260.0, 0.0, TAU, 28, Color(0.40, 1.0, 0.55, 0.9), 4.0)
		else:
			# Goofy happy bounce!
			ax = 180.0
			ay = fy - 42.0 - absf(sin(p_post * PI * 6.0)) * 22.0
			a_st = "alert" if int(p_post * 8.0) % 2 == 0 else "idle"
			hx = 335.0
			hy = fy - 24.0
			h_key = "ko"
			h_rot = 90.0
			react_icon = ":33"

	elif gk_species == "velvet":
		if not is_post:
			ax = 160.0
			a_st = "attack" if gt >= 0.6 else "alert"
			if gt >= 0.6:
				for wi in range(6):
					var wy := 54.0 + float(wi) * 32.0
					draw_line(Vector2(ax + 22.0, ay - 6.0), Vector2(hx, wy), Color(0.95, 0.97, 1.0, 0.65), 1.5)
				# Cocoon wraps hero & hoists him up to ceiling!
				hy = lerpf(fy - 38.0, 116.0, maxf(0.0, p_act - 0.25) / 0.75)
				draw_line(Vector2(hx, 38.0), Vector2(hx, hy - 22.0), Color(0.96, 0.98, 1.0, 0.85), 2.0)
				if p_act > 0.25:
					draw_circle(Vector2(hx, hy), 32.0 * minf(1.0, (p_act - 0.25) * 2.5), Color(0.94, 0.96, 1.0, 0.84))
					h_key = "ko"
				else:
					h_key = "hurt"
		else:
			# Smug dangle + heart sparks
			ax = 205.0
			ay = fy - 46.0 - sin(gt * 3.8) * 10.0
			a_st = "idle"
			hy = 116.0 + sin(gt * 4.5) * 5.0
			draw_line(Vector2(hx, 38.0), Vector2(hx, hy - 28.0), Color(0.96, 0.98, 1.0, 0.88), 2.0)
			draw_circle(Vector2(hx, hy), 30.0, Color(0.94, 0.96, 1.0, 0.88))
			h_key = "ko"
			react_icon = "~♡~"

	elif gk_species == "icke":
		if not is_post:
			var combo_step := int(p_act * 3.0)
			ax = lerpf(135.0, 326.0, minf(1.0, p_in * 1.6)) + sin(gt * 44.0) * 6.0
			a_st = "attack" if gt >= 0.6 else "move"
			if gt >= 0.6:
				hy = fy - 38.0 - (48.0 if combo_step == 1 else (16.0 if combo_step == 0 else 0.0))
				h_key = "hurt" if combo_step < 2 else "ko"
				h_rot = sin(gt * 50.0) * 28.0 + (75.0 if combo_step >= 2 else 0.0)
				draw_circle(Vector2(ax + 34.0, hy), 22.0, Color(1.0, 0.34, 0.28, 0.68))
		else:
			# Aggressive rage flexing!
			ax = 290.0
			ay = fy - 42.0 - absf(sin(p_post * PI * 7.0)) * 14.0
			a_st = "attack" if int(gt * 6.0) % 2 == 0 else "alert"
			a_mod = Color(1.35, 0.72, 0.72)
			draw_circle(Vector2(ax, ay), 46.0 + sin(gt * 18.0) * 8.0, Color(1.0, 0.25, 0.22, 0.24))
			hx = 434.0
			hy = fy - 24.0
			h_key = "ko"
			h_rot = 90.0
			react_icon = "ХА! СЛАБАК!"

	elif gk_species == "shelly":
		if not is_post:
			ax = 148.0
			a_st = "attack" if gt >= 0.6 else "alert"
			if gt >= 0.6:
				var puddle_r := minf(68.0, p_act * 110.0)
				draw_rect(Rect2(hx - puddle_r, fy - 12.0, puddle_r * 2.0, 14.0), Color(0.74, 1.0, 0.0, 0.78))
				for ai in range(7):
					var bx := hx + sin(gt * 9.0 + float(ai)) * 36.0
					var by := fy - fmod(gt * 62.0 + float(ai) * 16.0, 74.0)
					draw_circle(Vector2(bx, by), 4.5, Color(0.74, 1.0, 0.0, 0.76))
				# Hero visibly shakes & melts down into acid pool!
				hx = 380.0 + sin(gt * 54.0) * 4.0
				hy = fy - 38.0 + p_act * 34.0
				h_mod = Color(0.68, 1.25, 0.35, maxf(0.18, 1.0 - p_act * 0.78))
				h_key = "hurt" if p_act < 0.6 else "ko"
		else:
			# Eerie insect jitter clicks!
			ax = 166.0 + sin(gt * 32.0) * 5.0
			a_st = "alert" if int(gt * 10.0) % 2 == 0 else "idle"
			draw_rect(Rect2(hx - 68.0, fy - 10.0, 136.0, 12.0), Color(0.74, 1.0, 0.0, 0.65))
			h_vis = false
			react_icon = "*ЖЕСТ: ОК*"

	else: # dune
		if not is_post:
			if gt < 0.65:
				ax = 112.0
				ay = fy - 36.0
				a_st = "alert"
				draw_circle(Vector2(ax + 12.0, ay - 14.0), 4.0, Color(1.0, 0.16, 0.2))
			else:
				ax = lerpf(112.0, 342.0, minf(1.0, p_act * 1.4))
				ay = fy - 42.0 - sin(minf(1.0, p_act * 1.4) * PI) * 86.0
				a_st = "attack"
				if p_act > 0.45:
					for cl in range(3):
						draw_line(Vector2(hx - 36.0, fy - 76.0 + float(cl) * 18.0), Vector2(hx + 44.0, fy - 52.0 + float(cl) * 18.0), Color(0.95, 0.25, 0.32, 0.9), 3.5)
					h_key = "ko"
					h_rot = 84.0
					hy = fy - 24.0
				else:
					h_key = "hurt"
		else:
			# Predatory prowling crouch bobbing slowly
			ax = 310.0 + sin(gt * 2.8) * 18.0
			ay = fy - 38.0 + absf(sin(gt * 5.6)) * 4.0
			a_st = "move"
			hx = 412.0
			hy = fy - 24.0
			h_key = "ko"
			h_rot = 90.0
			react_icon = "ДЮН.. Е-СТ"

	# Draw Hero & Attacker sprites cleanly rotated + flipped preserving 2x viewport scale!
	var gk_pfx: String = "ls_low_" if last_stand_active else "low_"
	var gk_hk: String = (gk_pfx + h_key) if _active_htex().has(gk_pfx + h_key) else h_key
	if h_vis and _active_htex().has(gk_hk):
		_draw_hero_spr_rot(gk_hk, Vector2(hx, hy), h_flip, sc_h, h_rot, h_mod)
	var a_dict: Dictionary = gs_tex.get(gk_species, {})
	var a_tex: Texture2D = a_dict.get(a_st, a_dict.get("idle", null))
	if a_tex != null:
		_draw_spr_rot(a_tex, Vector2(ax, ay), a_flip, sc_a, a_rot, a_mod)

	# Post-kill enemy reaction badge bubble!
	if is_post and react_icon != "":
		var bx := clampf(ax - 36.0, 12.0, W - 94.0)
		var by := maxf(46.0, ay - 76.0)
		draw_rect(Rect2(bx, by, 84.0, 20.0), Color(0.06, 0.04, 0.12, 0.92))
		draw_rect(Rect2(bx, by, 84.0, 20.0), col, false, 1.5)
		draw_string(font, Vector2(bx, by + 13.0), react_icon, HORIZONTAL_ALIGNMENT_CENTER, 84, 8, col)

	draw_string(font, Vector2(0, 26), "GLORY KILL  —  %s" % gkd["name"], HORIZONTAL_ALIGNMENT_CENTER, W, 13, col)
	draw_string(font, Vector2(0, H - 30), "%s: \"%s\"" % [gk_species.to_upper(), gkd["line"]], HORIZONTAL_ALIGNMENT_CENTER, W, 10, Color.WHITE)
	draw_string(font, Vector2(0, H - 12), "ESC / SPACE / клик — пропустить", HORIZONTAL_ALIGNMENT_CENTER, W, 7, Color(0.75, 0.80, 0.92))


func _draw_win(font: Font) -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.05, 0.04, 0.02, 0.82))
	var w_pfx: String = _hero_state_prefix()
	var vk: String = w_pfx + ("victory_%d" % (int(t * 4.5) % 2))
	if not _active_htex().has(vk):
		vk = "victory_0"
	if _active_htex().has(vk):
		_draw_spr(_active_htex()[vk], Vector2(W * 0.5, 92), false, 2.0, Color.WHITE)
	draw_string(font, Vector2(0, 142), "РАЗЛОМ ГАНСО ЗАКРЫТ!", HORIZONTAL_ALIGNMENT_CENTER, W, 20, Color(1.0, 0.92, 0.35))
	_draw_run_summary_card(font, Vector2(W * 0.5 - 178, 158))
	draw_string(font, Vector2(0, 294), "R — заново  •  B — Бесконечный режим  •  G — глорикиллы  •  ESC — выход", HORIZONTAL_ALIGNMENT_CENTER, W, 8, Color(0.85, 0.90, 1.0))


func _draw_run_summary_card(font: Font, pos: Vector2) -> void:
	var rr := Rect2(pos, Vector2(356, 114))
	draw_rect(rr, Color(0.06, 0.05, 0.12, 0.92))
	draw_rect(rr, Color(1.0, 0.82, 0.30) if last_rec_is_new else Color(0.45, 0.82, 1.0), false, 1.8)
	var hdr := "ЗАБЕГ • %s%s" % [hero_skin.to_upper(), " • HARD" if hard_mode else ""]
	if last_rec_is_new:
		hdr = "★ ЗАБЕГ: НОВЫЕ РЕКОРДЫ ★"
	draw_string(font, pos + Vector2(10, 14), hdr, HORIZONTAL_ALIGNMENT_LEFT, 336, 8, Color(1.0, 0.90, 0.34) if last_rec_is_new else Color(0.75, 0.94, 1.0))
	var max_r_id: String = String(GunsawRiftExt.STYLE_RANKS[clampi(int(run_stats["max_rank"]), 0, 5)]["id"])
	draw_string(font, pos + Vector2(12, 28), "Волна %d • Счёт %d • ×%d • Ранг %s" % [wave_num, score, int(run_stats["max_combo"]), max_r_id], HORIZONTAL_ALIGNMENT_LEFT, 334, 7, Color.WHITE)
	draw_string(font, pos + Vector2(12, 41), "Убито %d • ОК %d • Парри %d • Бочки %d • Элиты %d" % [int(run_stats["kills"]), int(run_stats["overkills"]), int(run_stats["parries"]), int(run_stats["barrel_kills"]), int(run_stats["elite_kills"])], HORIZONTAL_ALIGNMENT_LEFT, 334, 6, Color(0.88, 0.92, 0.98))
	draw_string(font, pos + Vector2(12, 53), "Сабли %d • Урон %d • %s" % [int(run_stats["saber_slices"]), int(run_stats["dmg_taken"]), "ПОБЕДА" if phase == "win" else "ПОРАЖЕНИЕ"], HORIZONTAL_ALIGNMENT_LEFT, 334, 6, Color(0.82, 0.88, 0.96))
	draw_string(font, pos + Vector2(12, 66), "НОВОЕ: " + _new_record_label(last_rec_flags), HORIZONTAL_ALIGNMENT_LEFT, 334, 6, Color(1.0, 0.88, 0.42))
	var br_r: int = int(last_rec_snap.get("best_rank", 0))
	var b_rid: String = String(GunsawRiftExt.STYLE_RANKS[clampi(br_r, 0, 5)]["id"])
	draw_line(pos + Vector2(12, 74), pos + Vector2(344, 74), Color(0.32, 0.36, 0.48), 1.0)
	draw_string(font, pos + Vector2(12, 87), "ЛИЧНЫЙ РЕКОРД: В.%d • %d • ×%d • %s • %d/%d" % [int(last_rec_snap.get("best_wave", wave_num)), int(last_rec_snap.get("best_score", score)), int(last_rec_snap.get("best_combo", 0)), b_rid, int(last_rec_snap.get("wins", 0)), int(last_rec_snap.get("runs", 1))], HORIZONTAL_ALIGNMENT_LEFT, 334, 6, Color(1.0, 0.86, 0.42))
	var previous_text := "ПРЕЖНИХ РЕКОРДОВ НЕ БЫЛО"
	if not last_rec_prev.is_empty():
		previous_text = "ПРЕЖНИЙ ЛУЧШИЙ: В.%d • %d • ×%d" % [int(last_rec_prev.get("best_wave", 0)), int(last_rec_prev.get("best_score", 0)), int(last_rec_prev.get("best_combo", 0))]
	draw_string(font, pos + Vector2(12, 103), previous_text, HORIZONTAL_ALIGNMENT_LEFT, 334, 5, Color(0.76, 0.84, 0.96))


func _draw_gameover(font: Font) -> void:
	var gkd: Dictionary = GLORY_KILLS[gk_species]
	var cx: float = W * 0.5
	var floor_top: float = 192.0
	var floor_hero_y: float = 236.0
	var ceil_y: float = 102.0
	var swing: float = sin(go_t * 1.15) * 0.075
	var flk: float = 0.90 + 0.10 * sin(go_t * 13.0) * sin(go_t * 3.7)

	# 1. Pitch-dark room wall & ceiling beam
	draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.02, 0.04))
	draw_rect(Rect2(0, ceil_y, W, floor_top - ceil_y), Color(0.04, 0.03, 0.06))
	for wx in range(36, int(W), 72):
		draw_line(Vector2(float(wx), ceil_y), Vector2(float(wx), floor_top), Color(0.07, 0.06, 0.10, 0.65), 1.0)
	draw_line(Vector2(0, ceil_y), Vector2(W, ceil_y), Color(0.14, 0.12, 0.20, 0.90), 2.0)
	draw_line(Vector2(0, floor_top), Vector2(W, floor_top), Color(0.16, 0.14, 0.22, 0.85), 1.5)

	# 2. Perspective checkered floor (edge-to-edge) illuminated inside warm lamp spotlight!
	var lamp_fx: float = cx + sin(swing) * 185.0
	var rows := 9
	var cols := 18
	for r in range(rows):
		var t0: float = float(r) / float(rows)
		var t1: float = float(r + 1) / float(rows)
		var y0: float = floor_top + (H - floor_top) * pow(t0, 1.48)
		var y1: float = floor_top + (H - floor_top) * pow(t1, 1.48)
		var hw0: float = 310.0 + t0 * 260.0
		var hw1: float = 310.0 + t1 * 260.0
		for c in range(cols):
			var u0: float = (float(c) / float(cols)) * 2.0 - 1.0
			var u1: float = (float(c + 1) / float(cols)) * 2.0 - 1.0
			var x00: float = cx + u0 * hw0
			var x01: float = cx + u1 * hw0
			var x10: float = cx + u0 * hw1
			var x11: float = cx + u1 * hw1
			var mid_x: float = (x00 + x01 + x10 + x11) * 0.25
			var mid_y: float = (y0 + y1) * 0.5
			var d_lit: float = clampf(1.0 - Vector2((mid_x - lamp_fx) / 145.0, (mid_y - 232.0) / 86.0).length(), 0.0, 1.0)
			var is_light: bool = ((r + c) % 2 == 0)
			var base_v: float = 0.13 if is_light else 0.06
			var lit_r: float = (base_v + d_lit * (0.28 if is_light else 0.12)) * flk
			var lit_g: float = (base_v * 0.94 + d_lit * (0.22 if is_light else 0.09)) * flk
			var lit_b: float = (base_v * 1.15 + d_lit * (0.11 if is_light else 0.05)) * flk
			draw_polygon(PackedVector2Array([Vector2(x00, y0), Vector2(x01, y0), Vector2(x11, y1), Vector2(x10, y1)]), PackedColorArray([Color(lit_r, lit_g, lit_b), Color(lit_r, lit_g, lit_b), Color(lit_r, lit_g, lit_b), Color(lit_r, lit_g, lit_b)]))

	# 3. Falling -> lying Hero on checkered floor under lamp!
	var fall_u: float = clampf(go_t / 0.42, 0.0, 1.0)
	var hero_y: float = lerpf(-28.0, floor_hero_y, fall_u * fall_u)
	var hero_rot: float = lerpf(-18.0, -88.0, minf(1.0, fall_u * 1.15)) if fall_u < 1.0 else -88.0
	var shadow_sc: float = clampf(fall_u, 0.18, 1.0)
	draw_set_transform(_cur_off + Vector2(cx, floor_hero_y + 10.0) * _cur_scale, 0.0, Vector2(_cur_scale, _cur_scale * 0.36))
	draw_circle(Vector2.ZERO, 24.0 * shadow_sc, Color(0, 0, 0, 0.62 * shadow_sc))
	draw_set_transform(_cur_off, 0.0, Vector2(_cur_scale, _cur_scale))
	var hp_pfx: String = _hero_state_prefix()
	var ko_key: String = (hp_pfx + "ko") if _active_htex().has(hp_pfx + "ko") else "ko"
	if _active_htex().has(ko_key):
		var ko_mod := Color(1.02 * flk, 0.94 * flk, 0.80 * flk, 1.0)
		_draw_spr_rot(_active_htex()[ko_key], Vector2(cx, hero_y), false, 1.32, hero_rot, ko_mod)
	# Thud dust & tiny vanishing red droplets (zero floor stain!)
	for gd_p in go_dust:
		var ga: float = clampf(float(gd_p["life"]) / float(gd_p["max"]), 0.0, 1.0)
		var gc: Color = gd_p["col"]
		var gs: float = float(gd_p["s"])
		draw_rect(Rect2(float(gd_p["x"]) - gs * 0.5, float(gd_p["y"]) - gs * 0.5, gs, gs), Color(gc.r, gc.g, gc.b, ga))

	# 4. Swinging Hanging Lamp (drops cleanly from ceiling beam) + Volumetric Warm Spotlight Cone + Dust Motes!
	var lamp_piv := Vector2(cx, ceil_y)
	var lamp_x: float = cx + sin(swing) * 44.0
	var lamp_end := Vector2(cx + sin(swing) * 52.0, 150.0)
	draw_rect(Rect2(cx - 5.0, ceil_y - 2.0, 10.0, 4.0), Color(0.24, 0.24, 0.30))
	draw_line(lamp_piv, Vector2(lamp_x, 134.0), Color(0.32, 0.32, 0.38), 2.0)
	var cone_pts := PackedVector2Array([
		Vector2(lamp_end.x - 18.0, lamp_end.y - 4.0),
		Vector2(lamp_end.x + 18.0, lamp_end.y - 4.0),
		Vector2(lamp_fx + 148.0, 294.0),
		Vector2(lamp_fx - 148.0, 294.0),
	])
	var c_top := Color(1.0, 0.90, 0.62, 0.24 * flk)
	var c_bot := Color(1.0, 0.78, 0.42, 0.02 * flk)
	draw_polygon(cone_pts, PackedColorArray([c_top, c_top, c_bot, c_bot]))
	if lamp_tex != null:
		_draw_spr_rot(lamp_tex, Vector2(lamp_x, 142.0), false, 1.5, rad_to_deg(swing), Color.WHITE)
	draw_circle(lamp_end, 8.0, Color(1.0, 0.94, 0.68, 0.48 * flk))
	for m in range(10):
		var mph: float = float(m) * 1.37
		var my: float = 160.0 + fmod(go_t * (6.0 + float(m % 3) * 3.0) + float(m) * 16.0, 108.0)
		var mx: float = cx + sin(swing) * my + sin(go_t * 0.9 + mph) * (24.0 + float(m % 4) * 14.0)
		var ma: float = (0.18 + 0.22 * sin(go_t * 2.4 + mph)) * flk
		draw_rect(Rect2(mx, my, 1.8, 1.8), Color(1.0, 0.92, 0.66, maxf(0.0, ma)))

	# 5. Subtle outer room vignette darkness
	var v_edge := Color(0.0, 0.0, 0.0, 0.72)
	var v_mid := Color(0.0, 0.0, 0.0, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(126, 0), Vector2(126, H), Vector2(0, H)]), PackedColorArray([v_edge, v_mid, v_mid, v_edge]))
	draw_polygon(PackedVector2Array([Vector2(W - 126, 0), Vector2(W, 0), Vector2(W, H), Vector2(W - 126, H)]), PackedColorArray([v_mid, v_edge, v_edge, v_mid]))

	# 6. Dead Portrait (gg_face_ko.png) slides ONLY in this room from HUD spot (10,206) over the timer!
	var sl_p: float = clampf(go_t / 0.92, 0.0, 1.0)
	var sl_e: float = 1.0 - pow(1.0 - sl_p, 3.0)
	var fp_sz: float = lerpf(36.0, 44.0, sl_e)
	var fp_pos := Vector2(lerpf(10.0, cx - 22.0, sl_e), lerpf(206.0, 14.0, sl_e))
	draw_rect(Rect2(fp_pos.x - 2.0, fp_pos.y - 2.0, fp_sz + 4.0, fp_sz + 4.0), Color(0, 0, 0, 0.92))
	draw_rect(Rect2(fp_pos.x, fp_pos.y, fp_sz, fp_sz), Color(0.08, 0.03, 0.05, 0.96))
	if _active_ftex().has("ko"):
		draw_texture_rect(_active_ftex()["ko"], Rect2(fp_pos.x + 2.0, fp_pos.y + 2.0, fp_sz - 4.0, fp_sz - 4.0), false, Color(1.0, 0.94, 0.94))
	var f_bcol := Color(0.76, 0.18, 0.24, 0.80 + 0.20 * sin(go_t * 5.0))
	draw_rect(Rect2(fp_pos.x, fp_pos.y, fp_sz, fp_sz), f_bcol, false, 1.8)

	# 7. Countdown timer directly beneath the dead portrait + sleek dark-room captions!
	var ui_a: float = clampf((go_t - 0.35) / 0.45, 0.0, 1.0)
	var t_int: int = int(ceil(go_timer))
	var t_col := Color(1.0, 0.32, 0.36, ui_a) if go_timer <= 5.0 else Color(1.0, 0.88, 0.48, ui_a)
	draw_string(font, Vector2(0, 77), "%02d" % t_int if go_timer > 0.0 else "00", HORIZONTAL_ALIGNMENT_CENTER, W, 19, t_col)
	draw_string(font, Vector2(0, 93), "ПОРАЖЕНИЕ  •  ПРОДОЛЖИТЬ?" if go_timer > 0.0 else "GAME OVER", HORIZONTAL_ALIGNMENT_CENTER, W, 9, Color(1.0, 0.46, 0.50, ui_a))
	var go_rk_id: String = String(GunsawRiftExt.STYLE_RANKS[clampi(int(run_stats["max_rank"]), 0, 5)]["id"])
	var go_br_id: String = String(GunsawRiftExt.STYLE_RANKS[clampi(int(last_rec_snap.get("best_rank", 0)), 0, 5)]["id"])
	var go_new_lbl: String = "  ★ РЕКОРД!" if last_rec_is_new else ""
	draw_string(font, Vector2(0, 263), "Волна %d  •  Счёт %d  •  ×%d  •  Ранг %s  •  Убито %d  •  ОК %d  •  Парри %d%s" % [wave_num, score, int(run_stats["max_combo"]), go_rk_id, int(run_stats["kills"]), int(run_stats["overkills"]), int(run_stats["parries"]), go_new_lbl], HORIZONTAL_ALIGNMENT_CENTER, W, 7, Color(1.0, 0.90, 0.36, ui_a) if last_rec_is_new else Color(1.0, 0.88, 0.56, ui_a))
	draw_string(font, Vector2(0, 276), "РЕКОРД: В.%d • %d • ×%d • %s  |  %s: %s" % [int(last_rec_snap.get("best_wave", best_wave)), int(last_rec_snap.get("best_score", score)), int(last_rec_snap.get("best_combo", 0)), go_br_id, gk_species.to_upper(), gkd["name"]], HORIZONTAL_ALIGNMENT_CENTER, W, 7, Color(0.75, 0.92, 1.0, 0.92 * ui_a))
	draw_string(font, Vector2(0, 291), "\"%s\"" % gkd["line"], HORIZONTAL_ALIGNMENT_CENTER, W, 8, Color(0.95, 0.95, 1.0, 0.90 * ui_a))
	draw_string(font, Vector2(0, 310), "R — заново  •  G — глорикиллы  •  B — Бескон.  •  ESC — выход", HORIZONTAL_ALIGNMENT_CENTER, W, 8, Color(0.84, 0.88, 0.98, 0.88 * ui_a))


func _draw_watcher() -> void:
	# Decorative UNREACHABLE floating ledge (NOT in PLATS — player can never stand on it!)
	var wx: float = WATCHER_POS.x
	var wy: float = WATCHER_POS.y
	draw_rect(Rect2(wx - 24.0, wy, 48.0, 9.0), Color(0.14, 0.12, 0.22, 0.96))
	draw_rect(Rect2(wx - 22.0, wy + 9.0, 44.0, 4.0), Color(0.08, 0.07, 0.14, 0.92))
	draw_rect(Rect2(wx - 24.0, wy, 48.0, 2.0), Color(0.48, 0.30, 0.86, 0.85))
	draw_line(Vector2(wx - 16.0, wy + 9.0), Vector2(wx - 10.0, wy + 16.0), Color(0.28, 0.18, 0.48, 0.65), 1.5)
	draw_line(Vector2(wx + 16.0, wy + 9.0), Vector2(wx + 10.0, wy + 16.0), Color(0.28, 0.18, 0.48, 0.65), 1.5)
	var wk: String = "idle_0" if (int(t * 2.1) % 2 == 0) else "idle_1"
	var fr := 0 if (int(t * 3.8) % 2 == 0) else 1
	if watcher_ketchup_t > 0.0:
		var w_el: float = 2.6 - watcher_ketchup_t
		if w_el < 0.55:
			wk = "ketchup_0"
		elif w_el < 1.65:
			wk = "ketchup_1"
		elif w_el < 2.05:
			wk = "ketchup_2"
		else:
			wk = "idle_0"
	elif watcher_react_t > 0.0 and watcher_react_mode != "":
		wk = "%s_%d" % [watcher_react_mode, fr]
	elif phase == "gameover":
		wk = "flower_%d" % fr
	elif wave_event == "blood_rain" or wave_event == "storm":
		wk = "rain_%d" % fr
	elif wave_event == "blackout" or wave_event == "phantoms":
		wk = "void_%d" % fr
	elif phase == "fight" and hp <= 4:
		wk = "flower_%d" % fr
	if watcher_tex.has(wk):
		var wtx: Texture2D = watcher_tex[wk]
		var flip_w: bool = px < wx
		# Anchor feet solidly onto the ledge regardless of 36x42 vs 44x52 sprite size!
		_draw_spr(wtx, Vector2(wx, wy - wtx.get_height() * 0.5 + 2.0), flip_w, 1.0, Color.WHITE)
	if watcher_tex.has("bottle"):
		for wb in watcher_bottles:
			var ba: float = clampf(float(wb["life"]) / 0.8, 0.0, 1.0)
			_draw_spr_rot(watcher_tex["bottle"], Vector2(float(wb["x"]), float(wb["y"])), false, 1.0, float(wb["rot"]), Color(1.0, 1.0, 1.0, ba))


func _draw_px_heart(pos: Vector2, s: float, col: Color) -> void:
	draw_rect(Rect2(pos.x - s * 2.0, pos.y - s * 1.5, s * 1.6, s * 1.6), col)
	draw_rect(Rect2(pos.x + s * 0.4, pos.y - s * 1.5, s * 1.6, s * 1.6), col)
	draw_rect(Rect2(pos.x - s * 2.2, pos.y - s * 0.4, s * 4.4, s * 1.4), col)
	draw_rect(Rect2(pos.x - s * 1.5, pos.y + s * 0.8, s * 3.0, s * 1.1), col)
	draw_rect(Rect2(pos.x - s * 0.7, pos.y + s * 1.7, s * 1.4, s * 0.9), col)


func _draw_roza_ending_bubble(font: Font, pos: Vector2, txt: String, col: Color, alpha: float) -> void:
	if alpha <= 0.02:
		return
	var bw: float = clampf(float(txt.length()) * 5.6 + 16.0, 56.0, 210.0)
	var bh: float = 18.0
	var bx: float = clampf(pos.x - bw * 0.5, 8.0, W - bw - 8.0)
	var by: float = clampf(pos.y - bh, 12.0, H - 30.0)
	draw_rect(Rect2(bx, by, bw, bh), Color(0.08, 0.04, 0.12, 0.92 * alpha))
	draw_rect(Rect2(bx, by, bw, bh), Color(col.r, col.g, col.b, alpha), false, 1.5)
	draw_string(font, Vector2(bx, by + 12.0), txt, HORIZONTAL_ALIGNMENT_CENTER, bw, 8, Color(1.0, 0.96, 0.98, alpha))


func _draw_roza_ending(font: Font) -> void:
	var cx: float = W * 0.5
	var floor_top: float = 192.0
	var floor_hero_y: float = 236.0
	var ceil_y: float = 102.0
	var swing: float = sin(roza_t * 1.45) * 0.085
	var pink_flick: float = 0.25 if (roza_t < 1.35 and int(roza_t * 14.0) % 3 == 0) else 0.0
	var flk: float = (0.86 + 0.14 * sin(roza_t * 15.0)) if roza_t < 1.35 else (0.92 + 0.08 * sin(roza_t * 7.0))

	# 1. Same dark room + edge-to-edge checkered floor tinted slightly warm pink as the Rozas arrive!
	draw_rect(Rect2(0, 0, W, H), Color(0.03, 0.02, 0.05))
	draw_rect(Rect2(0, ceil_y, W, floor_top - ceil_y), Color(0.05 + pink_flick * 0.08, 0.03, 0.07 + pink_flick * 0.04))
	for wx in range(36, int(W), 72):
		draw_line(Vector2(float(wx), ceil_y), Vector2(float(wx), floor_top), Color(0.09, 0.06, 0.12, 0.65), 1.0)
	draw_line(Vector2(0, ceil_y), Vector2(W, ceil_y), Color(0.18, 0.12, 0.24, 0.90), 2.0)
	draw_line(Vector2(0, floor_top), Vector2(W, floor_top), Color(0.20, 0.14, 0.26, 0.85), 1.5)
	var lamp_fx: float = cx + sin(swing) * 185.0
	var rose_tint: float = clampf((roza_t - 0.5) / 2.2, 0.0, 0.28)
	var rows := 9
	var cols := 18
	for r in range(rows):
		var t0: float = float(r) / float(rows)
		var t1: float = float(r + 1) / float(rows)
		var y0: float = floor_top + (H - floor_top) * pow(t0, 1.48)
		var y1: float = floor_top + (H - floor_top) * pow(t1, 1.48)
		var hw0: float = 310.0 + t0 * 260.0
		var hw1: float = 310.0 + t1 * 260.0
		for c in range(cols):
			var u0: float = (float(c) / float(cols)) * 2.0 - 1.0
			var u1: float = (float(c + 1) / float(cols)) * 2.0 - 1.0
			var x00: float = cx + u0 * hw0
			var x01: float = cx + u1 * hw0
			var x10: float = cx + u0 * hw1
			var x11: float = cx + u1 * hw1
			var mid_x: float = (x00 + x01 + x10 + x11) * 0.25
			var mid_y: float = (y0 + y1) * 0.5
			var d_lit: float = clampf(1.0 - Vector2((mid_x - lamp_fx) / 155.0, (mid_y - 232.0) / 88.0).length(), 0.0, 1.0)
			var is_light: bool = ((r + c) % 2 == 0)
			var base_v: float = 0.13 if is_light else 0.06
			var lit_r: float = (base_v + d_lit * ((0.30 if is_light else 0.13) + rose_tint * 0.35)) * flk
			var lit_g: float = (base_v * 0.90 + d_lit * (0.19 if is_light else 0.08)) * flk
			var lit_b: float = (base_v * 1.15 + d_lit * ((0.14 if is_light else 0.06) + rose_tint * 0.22)) * flk
			draw_polygon(PackedVector2Array([Vector2(x00, y0), Vector2(x01, y0), Vector2(x11, y1), Vector2(x10, y1)]), PackedColorArray([Color(lit_r, lit_g, lit_b), Color(lit_r, lit_g, lit_b), Color(lit_r, lit_g, lit_b), Color(lit_r, lit_g, lit_b)]))

	# Cheeky wooden sign pointing right during abduction ("К РОЗЕ ->")
	var sign_a: float = clampf((roza_t - 0.8) / 0.4, 0.0, 1.0) * (1.0 - clampf((roza_t - 5.9) / 0.6, 0.0, 1.0))
	if sign_a > 0.02:
		draw_rect(Rect2(520.0, 198.0, 4.0, 38.0), Color(0.42, 0.26, 0.16, sign_a))
		draw_rect(Rect2(492.0, 186.0, 62.0, 16.0), Color(0.68, 0.44, 0.26, sign_a))
		draw_rect(Rect2(492.0, 186.0, 62.0, 16.0), Color(1.0, 0.62, 0.80, sign_a), false, 1.2)
		draw_string(font, Vector2(492.0, 198.0), "К РОЗЕ ->", HORIZONTAL_ALIGNMENT_CENTER, 62.0, 7, Color(1.0, 0.94, 0.96, sign_a))

	# 2. Compute 10 Rozas & Hero positions across 3 slapstick acts!
	var hero_pos := Vector2(cx, floor_hero_y)
	var hero_rot: float = -88.0
	var hero_visible: bool = roza_t < 5.75
	var march_off: float = 0.0
	if roza_t >= 2.8:
		march_off = (roza_t - 2.8) * 135.0
	var lift_u: float = clampf((roza_t - 1.85) / 0.35, 0.0, 1.0)
	if roza_t >= 1.85:
		hero_pos = Vector2(cx + march_off + sin(roza_t * 16.0) * 1.4, lerpf(floor_hero_y, 198.0, lift_u) + sin(roza_t * 15.0) * 2.2 * lift_u)
		hero_rot = -88.0 + sin(roza_t * 13.0) * 5.0 * lift_u

	var roza_dict: Dictionary = gs_tex["roza"] if gs_tex.has("roza") else {}
	var r_keys := ["move", "move_1", "move_2", "move_3"]
	# Draw back row (5 Rozas), then Hero if lifted, then front row (5 Rozas)!
	for layer in range(2):
		if layer == 1 and hero_visible:
			# Shadow underneath hero or under crowd
			draw_set_transform(_cur_off + Vector2(hero_pos.x, floor_hero_y + 10.0) * _cur_scale, 0.0, Vector2(_cur_scale, _cur_scale * 0.36))
			draw_circle(Vector2.ZERO, 24.0 if roza_t < 2.8 else 36.0, Color(0, 0, 0, 0.56))
			draw_set_transform(_cur_off, 0.0, Vector2(_cur_scale, _cur_scale))
			var hp_pfx: String = _hero_state_prefix()
			var ko_key: String = (hp_pfx + "ko") if _active_htex().has(hp_pfx + "ko") else "ko"
			if _active_htex().has(ko_key):
				_draw_spr_rot(_active_htex()[ko_key], hero_pos, false, 1.32, hero_rot, Color(1.0 * flk, 0.94 * flk, 0.88 * flk))
			if roza_t >= 1.85 and roza_t < 5.6:
				# Comic blue panic sweat drops flying off lifted hero!
				for sd in range(3):
					var sdy: float = fmod(roza_t * 48.0 + float(sd) * 11.0, 20.0)
					draw_rect(Rect2(hero_pos.x - 16.0 - float(sd) * 5.0, hero_pos.y - 12.0 - sdy * 0.4 + sdy * 0.7, 2.2, 3.0), Color(0.45, 0.88, 1.0, 0.92))
		for ri in range(10):
			var row_i: int = ri % 2
			if row_i != layer:
				continue
			var side_i: int = int(float(ri) / 5.0)
			var slot_i: int = ri % 5 # 0..4
			var rx: float = cx
			var ry: float = (224.0 if layer == 0 else 246.0)
			var flip_r: bool = false
			var rk: String = r_keys[int(roza_t * 11.0 + float(ri) * 0.7) % 4]
			if roza_t < 1.3:
				var ap: float = clampf(roza_t / 1.15, 0.0, 1.0)
				var ae: float = 1.0 - pow(1.0 - ap, 2.4)
				var start_x: float = (-24.0 - float(slot_i) * 26.0) if side_i == 0 else (W + 24.0 + float(slot_i) * 26.0)
				var target_x: float = (cx - 46.0 - float(slot_i) * 22.0) if side_i == 0 else (cx + 46.0 + float(slot_i) * 22.0)
				rx = lerpf(start_x, target_x, ae)
				flip_r = (side_i == 1)
				if ap >= 0.95:
					rk = "alert"
			elif roza_t < 2.8:
				var gather_p: float = clampf((roza_t - 1.3) / 0.55, 0.0, 1.0)
				var old_x: float = (cx - 46.0 - float(slot_i) * 22.0) if side_i == 0 else (cx + 46.0 + float(slot_i) * 22.0)
				var pack_x: float = cx - 44.0 + float(slot_i) * 22.0 + (8.0 if layer == 1 else -4.0)
				rx = lerpf(old_x, pack_x, gather_p)
				ry -= absf(sin(roza_t * 13.0 + float(ri))) * 6.0
				flip_r = (rx > cx + 6.0) if roza_t < 2.35 else false
				if roza_t < 1.85 and ri < 2:
					rk = "alert"
			else:
				rx = cx - 44.0 + float(slot_i) * 22.0 + (8.0 if layer == 1 else -4.0) + march_off
				ry -= absf(sin(roza_t * 12.0 + float(ri) * 0.8)) * 4.5
				flip_r = false
			if rx < -60.0 or rx > W + 60.0:
				continue
			# Little ground shadow under each Roza
			draw_set_transform(_cur_off + Vector2(rx, ry + 13.0) * _cur_scale, 0.0, Vector2(_cur_scale, _cur_scale * 0.35))
			draw_circle(Vector2.ZERO, 10.0, Color(0, 0, 0, 0.45))
			draw_set_transform(_cur_off, 0.0, Vector2(_cur_scale, _cur_scale))
			if roza_dict.has(rk):
				_draw_spr(roza_dict[rk], Vector2(rx, ry), flip_r, 1.15, Color(1.04 * flk, 0.96 * flk, 1.0 * flk))
			# Floating pink pixel heart above alternating Rozas!
			if ri % 2 == 0 or roza_t >= 1.3:
				var hy_off: float = 20.0 + fmod(roza_t * 22.0 + float(ri) * 7.0, 14.0)
				_draw_px_heart(Vector2(rx + sin(roza_t * 5.0 + float(ri)) * 3.0, ry - hy_off), 1.35, Color(1.0, 0.36, 0.68, 0.92))

	# 3. Lonely forgotten red scarf puff left on checkered floor after they leave!
	if roza_t >= 5.2:
		var lf_a: float = clampf((roza_t - 5.2) / 0.5, 0.0, 1.0)
		draw_rect(Rect2(cx - 8.0, floor_hero_y + 2.0, 12.0, 4.0), Color(0.90, 0.18, 0.28, lf_a))
		draw_rect(Rect2(cx - 12.0, floor_hero_y + 5.0, 9.0, 3.0), Color(0.84, 0.72, 0.52, lf_a))
		_draw_px_heart(Vector2(cx + 8.0, floor_hero_y - 2.0), 1.5, Color(1.0, 0.42, 0.72, lf_a))

	# 4. Swinging Hanging Lamp + Warm Rose-Gold Volumetric Spotlight Cone!
	var lamp_piv := Vector2(cx, ceil_y)
	var lamp_x: float = cx + sin(swing) * 44.0
	var lamp_end := Vector2(cx + sin(swing) * 52.0, 150.0)
	draw_rect(Rect2(cx - 5.0, ceil_y - 2.0, 10.0, 4.0), Color(0.24, 0.24, 0.30))
	draw_line(lamp_piv, Vector2(lamp_x, 134.0), Color(0.32, 0.32, 0.38), 2.0)
	var cone_pts := PackedVector2Array([
		Vector2(lamp_end.x - 18.0, lamp_end.y - 4.0),
		Vector2(lamp_end.x + 18.0, lamp_end.y - 4.0),
		Vector2(lamp_fx + 154.0, 294.0),
		Vector2(lamp_fx - 154.0, 294.0),
	])
	var c_top := Color(1.0, 0.78 + (1.0 - rose_tint) * 0.12, 0.72, 0.24 * flk)
	var c_bot := Color(1.0, 0.58, 0.74, 0.03 * flk)
	draw_polygon(cone_pts, PackedColorArray([c_top, c_top, c_bot, c_bot]))
	if lamp_tex != null:
		_draw_spr_rot(lamp_tex, Vector2(lamp_x, 142.0), false, 1.5, rad_to_deg(swing), Color.WHITE)
	draw_circle(lamp_end, 8.0, Color(1.0, 0.88, 0.78, 0.48 * flk))

	# 5. Subtle outer room vignette
	var v_edge := Color(0.0, 0.0, 0.0, 0.68)
	var v_mid := Color(0.0, 0.0, 0.0, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(118, 0), Vector2(118, H), Vector2(0, H)]), PackedColorArray([v_edge, v_mid, v_mid, v_edge]))
	draw_polygon(PackedVector2Array([Vector2(W - 118, 0), Vector2(W, 0), Vector2(W, H), Vector2(W - 118, H)]), PackedColorArray([v_mid, v_edge, v_edge, v_mid]))

	# 6. Fade out Game Over dead portrait/timer gently at start (keeps portrait slide exclusive to Game Over!)
	if roza_t < 0.45:
		var fa: float = 1.0 - (roza_t / 0.45)
		draw_rect(Rect2(cx - 24.0, 12.0, 48.0, 48.0), Color(0, 0, 0, 0.90 * fa))
		if _active_ftex().has("ko"):
			draw_texture_rect(_active_ftex()["ko"], Rect2(cx - 20.0, 16.0, 40.0, 40.0), false, Color(1.0, 0.94, 0.94, fa))
		draw_string(font, Vector2(0, 77), "00", HORIZONTAL_ALIGNMENT_CENTER, W, 19, Color(1.0, 0.32, 0.36, fa))

	# 7. Slapstick comic speech bubbles during acts 1–3!
	if roza_t >= 0.45 and roza_t < 1.35:
		_draw_roza_ending_bubble(font, Vector2(cx - 90.0, 186.0), "Ой, кто тут уснул...", Color(1.0, 0.48, 0.78), 1.0)
	elif roza_t >= 1.35 and roza_t < 2.05:
		_draw_roza_ending_bubble(font, Vector2(cx, 178.0), "Афтерлайф — не отмазка! Берём!", Color(1.0, 0.42, 0.72), 1.0)
	elif roza_t >= 2.05 and roza_t < 3.15:
		_draw_roza_ending_bubble(font, Vector2(clampf(hero_pos.x, 96.0, W - 96.0), 152.0), "СТОЙТЕ! Я ЖЕ УМЕР!!", Color(0.45, 0.92, 1.0), 1.0)
		if roza_t >= 2.45:
			_draw_roza_ending_bubble(font, Vector2(clampf(hero_pos.x - 24.0, 96.0, W - 96.0), 206.0), "Тем более — навсегда!", Color(1.0, 0.48, 0.78), 1.0)
	elif roza_t >= 3.15 and roza_t < 5.35:
		_draw_roza_ending_bubble(font, Vector2(clampf(hero_pos.x, 96.0, W - 96.0), 152.0), "А-А-А! НЕ ВЕЧНЫЙ СНУ-СНУ!", Color(0.45, 0.92, 1.0), 1.0)
		if roza_t >= 3.9:
			_draw_roza_ending_bubble(font, Vector2(clampf(hero_pos.x - 10.0, 86.0, W - 86.0), 210.0), "Сну-сну! Сну-сну! Сну-сну!", Color(1.0, 0.48, 0.78), 1.0)

	# 8. Drifting pink hearts & rose petals in Act 4 + Hilarious Secret Ending Card!
	if roza_t >= 5.55:
		var card_a: float = clampf((roza_t - 5.55) / 0.65, 0.0, 1.0)
		for rp in roza_petals:
			var rcol := Color(1.0, 0.40, 0.72, 0.75 * card_a) if bool(rp["heart"]) else Color(0.95, 0.24, 0.44, 0.70 * card_a)
			if bool(rp["heart"]):
				_draw_px_heart(Vector2(float(rp["x"]), float(rp["y"])), float(rp["sz"]) * 0.65, rcol)
			else:
				draw_rect(Rect2(float(rp["x"]), float(rp["y"]), float(rp["sz"]) * 1.4, float(rp["sz"])), rcol)
		draw_rect(Rect2(88.0, 20.0, W - 176.0, 74.0), Color(0.10, 0.03, 0.10, 0.88 * card_a))
		draw_rect(Rect2(88.0, 20.0, W - 176.0, 74.0), Color(1.0, 0.44, 0.76, 0.95 * card_a), false, 2.0)
		_draw_px_heart(Vector2(106.0, 56.0), 2.4, Color(1.0, 0.40, 0.72, card_a))
		_draw_px_heart(Vector2(W - 106.0, 56.0), 2.4, Color(1.0, 0.40, 0.72, card_a))
		draw_string(font, Vector2(0, 38), "СЕКРЕТНАЯ КОНЦОВКА ROZA", HORIZONTAL_ALIGNMENT_CENTER, W, 9, Color(1.0, 0.74, 0.88, card_a))
		draw_string(font, Vector2(0, 62), "«ВЕЧНЫЙ СНУ СНУ»", HORIZONTAL_ALIGNMENT_CENTER, W, 20, Color(1.0, 0.44, 0.78, card_a))
		draw_string(font, Vector2(0, 82), "Таймер истёк — 10 Roza унесли героя в «рабство» навсегда!", HORIZONTAL_ALIGNMENT_CENTER, W, 9, Color(1.0, 0.92, 0.70, card_a))
		draw_string(font, Vector2(0, 272), "Даже афтерлайф не спас от Roza. (Шуточная концовка 1/1)", HORIZONTAL_ALIGNMENT_CENTER, W, 9, Color(1.0, 0.76, 0.88, card_a))
		draw_string(font, Vector2(0, 289), "Волна: %d  •  Рекорд: %d  •  Счёт: %d" % [wave_num, best_wave, score], HORIZONTAL_ALIGNMENT_CENTER, W, 9, Color(1.0, 0.88, 0.56, card_a))
		draw_string(font, Vector2(0, 310), "R — заново  •  G — глорикиллы  •  B — Бескон.  •  ESC — выход", HORIZONTAL_ALIGNMENT_CENTER, W, 8, Color(0.84, 0.88, 0.98, 0.90 * card_a))


func _draw_gk_menu(font: Font) -> void:
	draw_rect(Rect2(36, 42, W - 72, H - 84), Color(0.04, 0.03, 0.08, 0.96))
	draw_rect(Rect2(36, 42, W - 72, H - 84), Color(1.0, 0.32, 0.56), false, 2.0)
	draw_string(font, Vector2(0, 68), "ГАЛЕРЕЯ ГЛОРИКИЛЛОВ (ВЫБЕРИ СЦЕНУ)", HORIZONTAL_ALIGNMENT_CENTER, W, 13, Color(1.0, 0.84, 0.38))
	for i in range(GunsawData.ORDER.size()):
		var sid: String = GunsawData.ORDER[i]
		var ci := i % 5
		var ri := int(i / 5.0)
		var r := Rect2(54 + ci * 94, 86 + ri * 58, 86, 48)
		var sel := (i == gk_sel)
		draw_rect(r, Color(0.25, 0.10, 0.18) if sel else Color(0.10, 0.10, 0.18))
		draw_rect(r, Color(1.0, 0.92, 0.35) if sel else Color(0.35, 0.38, 0.55), false, 1.8 if sel else 1.2)
		var sc: Texture2D = gk_scene_tex.get(sid, null)
		if sc != null:
			draw_texture_rect(sc, Rect2(r.position.x + 3, r.position.y + 3, 80, 34), false)
		draw_string(font, r.position + Vector2(3, 45), sid.to_upper().substr(0, 10), HORIZONTAL_ALIGNMENT_CENTER, 80, 7, GLORY_KILLS[sid]["col"])
	draw_string(font, Vector2(0, H - 54), "Стрелки/клик — выбор  •  ENTER — смотреть сцену глорикилла  •  ESC — назад", HORIZONTAL_ALIGNMENT_CENTER, W, 9, Color(0.85, 0.90, 1.0))


func _draw_spr_rot(tex: Texture2D, pos: Vector2, flip_x: bool, sc: float, rot_deg: float, mod: Color) -> void:
	var sz := tex.get_size() * sc
	var sx_s := -_cur_scale if flip_x else _cur_scale
	draw_set_transform(_cur_off + pos * _cur_scale, deg_to_rad(rot_deg), Vector2(sx_s, _cur_scale))
	draw_texture_rect(tex, Rect2(-sz.x * 0.5, -sz.y * 0.5, sz.x, sz.y), false, mod)
	draw_set_transform(_cur_off, 0.0, Vector2(_cur_scale, _cur_scale))


func _draw_spr(tex: Texture2D, pos: Vector2, flip_x: bool, sc: float, mod: Color) -> void:
	var sz := tex.get_size() * sc
	if flip_x:
		draw_set_transform(_cur_off + pos * _cur_scale, 0.0, Vector2(-_cur_scale, _cur_scale))
		draw_texture_rect(tex, Rect2(-sz.x * 0.5, -sz.y * 0.5, sz.x, sz.y), false, mod)
		draw_set_transform(_cur_off, 0.0, Vector2(_cur_scale, _cur_scale))
	else:
		draw_texture_rect(tex, Rect2(pos.x - sz.x * 0.5, pos.y - sz.y * 0.5, sz.x, sz.y), false, mod)
