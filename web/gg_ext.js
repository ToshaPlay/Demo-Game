/* Shared Rift extension data: bestiary, challenge modifiers, elite titles, style ranks,
 * persistent stats/records (localStorage), and low-HP heartbeat/lowpass helpers.
 */
(function () {
  "use strict";
  const STATS_KEY = "gunsaw_rift_stats_v1";
  const STATS_KEY_V2 = "gunsaw_rift_stats_v2";
  const RULES = (typeof globalThis !== "undefined" && globalThis.GG_RULES) ? globalThis.GG_RULES : null;
  const SAVE_VERSION = RULES ? RULES.SAVE_VERSION : 2;

  const MOD_ORDER = ["melee_only", "one_shot", "turbo", "no_heal"];
  const MOD_INFO = {
    melee_only: { label: "ТОЛЬКО БЛИЖНИЙ БОЙ", title: "ТОЛЬКО БЛИЖНИЙ БОЙ", col: "#ff9e42", short: "БЛИЖ.", desc: "Без энергии/волн; +1 к урону ударов и сабли." },
    one_shot:   { label: "ОДИН ВЫСТРЕЛ — ТРУП", title: "ОДИН ВЫСТРЕЛ — ТРУП", col: "#ff475c", short: "1-HIT", desc: "И герой, и враги падают с 1 чистого удара." },
    turbo:      { label: "УСКОРЕННЫЙ ТЕМП 1.25×", title: "УСКОРЕННЫЙ ТЕМП 1.25×", col: "#6bf5ff", short: "1.25×", desc: "Весь бой ускорен на 25%." },
    no_heal:    { label: "БЕЗ АПТЕЧЕК", title: "БЕЗ АПТЕЧЕК", col: "#c78cff", short: "БЕЗ ХИЛ.", desc: "Капсулы и подарки CK не выпадают и не лечат." },
  };
  const MOD_DEFS = MOD_INFO;

  const STYLE_RANKS = [
    { id: "D",  min: 0,   col: "#adb8cc", title: "РАЗМИНКА" },
    { id: "C",  min: 18,  col: "#73e0a6", title: "СМЕЛО" },
    { id: "B",  min: 38,  col: "#6bc7ff", title: "ДЕРЗКО" },
    { id: "A",  min: 60,  col: "#ffc747", title: "ЯРОСТЬ" },
    { id: "S",  min: 85,  col: "#ff6b3d", title: "СМЕРЧ" },
    { id: "SS", min: 115, col: "#ff3375", title: "ЛЕГЕНДА" },
  ];

  const COWARD_SPECIES = ["experiment", "albino", "chompy", "roza"];
  const RAGE_SPECIES = ["baron", "crystal", "icke", "dune"];
  const PROTECT_TANKS = ["orange", "baron"];
  const PROTECT_VIP = ["experiment", "albino", "roza"];

  const ELITE_TITLES = {
    experiment: "ОБРАЗЕЦ-01", albino: "ПРИЗРАК-АЛЬБИНОС", orange: "КОЛОСС ОРАНЖ",
    milky: "ТАКТИК МИЛКИ", leapy: "КОМЕТА ЛИПИ", chompy: "ГЛУБИННЫЙ ЧОМПИ",
    roza: "ЛЕДЯНАЯ РОЗА", voyager: "ТЕНЬ ВОЯДЖЕРА", baron: "АЛЬФА-БАРОН",
    chik: "ВАЛЬКИРИЯ ЧИК", crystal: "ЖЕЛЕЗНАЯ КРИСТАЛ", velvet: "ШЁЛКОВАЯ КОРОЛЕВА",
    icke: "БЕРСЕРК ИК", shelly: "СТРАЖ ШЕЛЛИ", dune: "ХИЩНИК ДЮН",
  };

  const BESTIARY = {
    experiment: { name: "ЭКСПЕРИМЕНТ", role: "Базовый боец", weak: "Дропкик / бочки", atk: "Короткая очередь", tac: "Паникует последним." },
    albino:     { name: "АЛЬБИНОС", role: "Снайпер", weak: "Сближение / рывок", atk: "Элита: лазерный прицел", tac: "Держит дистанцию; паникует." },
    orange:     { name: "ОРАНЖ", role: "Тяжёлый защитник", weak: "Спина / парирование", atk: "Дуплет дробовика", tac: "Прикрывает раненых." },
    milky:      { name: "МИЛКИ", role: "Тактик • Реген", weak: "Прервать перевязку", atk: "Тройной залп", tac: "Отступает лечиться." },
    leapy:      { name: "ЛИПИ", role: "Спринтер • Прыгун", weak: "Срез пуль / тайминг", atk: "Прыжковый залп", tac: "Быстро меняет фланги." },
    chompy:     { name: "ЧОМПИ", role: "Водный стрелок", weak: "Ближний бой", atk: "Двойной залп", tac: "Паникует в одиночестве." },
    roza:       { name: "РОЗА", role: "Криомант", weak: "Оверкилл / пинок", atk: "Криозалп (скользкий лёд!)", tac: "Замораживает пол; паникует." },
    voyager:    { name: "ВОЯДЖЕР", role: "Охотник • Стелс", weak: "Вспышки / сабля", atk: "Выстрел из тени", tac: "Точный, держит фланги." },
    baron:      { name: "БАРОН", role: "Тяжёлый танк", weak: "Удар в спину / бочка", atk: "Элита: лобовой щит", tac: "Прикрывает; ярость в конце." },
    chik:       { name: "ЧИК", role: "Воздушный разведчик", weak: "Прыжковый удар", atk: "Пикирование с очередью", tac: "Атакует сверху." },
    crystal:    { name: "КРИСТАЛ", role: "Грэпплер", weak: "Отражение языка", atk: "Захват языком", tac: "Ярость последним." },
    velvet:     { name: "ВЕЛЬВЕТ", role: "Паук • Ловушки", weak: "Вырываться A/D", atk: "Элита: паутина на полу", tac: "Ограничивает подвижность." },
    icke:       { name: "ИК", role: "Штурмовик • Ярость", weak: "Парирование рывка", atk: "Прыжок и пинок", tac: "Ярость на низком HP." },
    shelly:     { name: "ШЕЛЛИ", role: "Броня • Кислота", weak: "Бочки / удар сверху", atk: "Кислотные дуги / кольцо", tac: "Молчаливая стена." },
    dune:       { name: "ДЮН", role: "Дикий охотник", weak: "Контратака / сабля", atk: "Рывок с выстрелами", tac: "Ярость в одиночестве." },
  };

  function styleRankIdx(pts) {
    let idx = 0;
    for (let i = 0; i < STYLE_RANKS.length; i++) if (pts >= STYLE_RANKS[i].min) idx = i;
    return idx;
  }

  function modsKey(mods) {
    if (!mods) return "";
    return MOD_ORDER.filter((k) => !!mods[k]).map((k) => k[0]).join("");
  }

  function recordKey(skin, hard, mods) {
    const mk = modsKey(mods);
    return `${skin}_${hard ? "hard" : "norm"}${mk ? "_m" + mk : ""}`;
  }

  const BARREL_TYPES = ["fire", "ice", "shock", "toxic"];
  const EVENT_ORDER = ["", "blackout", "blood_rain", "ambush", "low_grav", "storm", "phantoms", "gold_rush"];
  const EVENT_LABELS = {
    "": "НЕТ", blackout: "ТЬМА", blood_rain: "ДОЖДЬ", ambush: "ЗАСАДА",
    low_grav: "ГРАВИТ.", storm: "БУРЯ", phantoms: "ФАНТОМЫ", gold_rush: "ЗОЛОТО",
  };
  const BOSS_RUSH_ORDER = [
    "experiment", "albino", "leapy", "chompy", "milky",
    "roza", "voyager", "chik", "crystal", "velvet",
    "icke", "orange", "shelly", "dune", "baron",
  ];
  const ACHIEVEMENTS = [
    { id: "first_kill",    title: "ПЕРВАЯ КРОВЬ",      desc: "Убей первого врага в Разломе.",       col: "#ff8585" },
    { id: "combo_10",      title: "СЕРИЯ ×10",         desc: "Достигни комбо ×10.",                 col: "#ffa6d9" },
    { id: "combo_20",      title: "НЕОСТАНОВИМЫЙ",     desc: "Достигни комбо ×20.",                 col: "#ff6bb8" },
    { id: "overkill_10",   title: "В ЩЕПКИ!",          desc: "Сделай 10 оверкиллов за забег.",      col: "#ffdb40" },
    { id: "parry_10",      title: "СТАЛЬНАЯ СТЕНА",    desc: "Сделай 10 парри/блоков за забег.",    col: "#8cf2ff" },
    { id: "barrel_king",   title: "КОРОЛЬ БОЧЕК",      desc: "Убей 5 врагов бочками за забег.",     col: "#ff8f38" },
    { id: "ice_breaker",   title: "АБСОЛЮТНЫЙ НОЛЬ",   desc: "Заморозь 3+ врагов ледяной бочкой.",  col: "#75e6ff" },
    { id: "shock_chain",   title: "ВЫСОКОЕ НАПР.",     desc: "Порази 3+ врагов цепной молнией.",    col: "#faf057" },
    { id: "toxic_melt",    title: "ХИМИЧЕСКАЯ АТАКА",  desc: "Добей врага токсичным облаком.",      col: "#9eff4d" },
    { id: "blind_win",     title: "В ТЕМНОТЕ НАОЩУПЬ", desc: "Пройди волну с событием ЗАТЕМНЕНИЕ.", col: "#bf94ff" },
    { id: "rank_s",        title: "МАСТЕР СТИЛЯ",      desc: "Достигни ранга стиля S.",             col: "#ff6b3d" },
    { id: "rank_ss",       title: "ЛЕГЕНДА РАЗЛОМА",   desc: "Достигни ранга стиля SS.",            col: "#ff3375" },
    { id: "phase2_baron",  title: "ГНЕВ БАРОНА",       desc: "Доведи Альфа-Барона до 2-й фазы.",    col: "#ff4d40" },
    { id: "boss_rush_win", title: "ПАЛАЧ ЭЛИТ",        desc: "Пройди режим БОСС-РАШ (15 боссов).",  col: "#ffcc42" },
    { id: "hard_win",      title: "ЗАКАЛЁННЫЙ АДОМ",   desc: "Пройди 20 волн в ХАРДМОДЕ.",          col: "#ff385c" },
    { id: "endless_30",    title: "СКВОЗЬ ВЕЧНОСТЬ",   desc: "Дойди до 30-й волны в Бескон.",       col: "#73faff" },
    // --- 50 bonus & joke achievements! ---
    { id: "ice_roza",        title: "ЛЕДЯНОЙ БУКЕТ",      desc: "Убей Розу ледяным взрывом.",          col: "#8cf2ff" },
    { id: "self_boom",       title: "ТБ? НЕ СЛЫШАЛ",      desc: "Подорви самого себя бочкой.",         col: "#ff7340" },
    { id: "ketchup_witness", title: "ПРИЯТНОГО АППЕТИТА", desc: "Увидеть, как Наблюдатель пьёт кетчуп.", col: "#ff4242" },
    { id: "watcher_rain",    title: "ЗОНТ ОТ КРОВИ",      desc: "Наблюдатель открыл зонт под дождём.", col: "#d65c5c" },
    { id: "watcher_void",    title: "ГДЕ ЛИЦО?!",         desc: "Наблюдатель остался без лица во тьме.", col: "#b88fff" },
    { id: "watcher_hype",    title: "СПАМ В ЧАТЕ [=)]",   desc: "Довести Наблюдателя до хайп-спама.",  col: "#ff3d57" },
    { id: "watcher_flower",  title: "НУ, ЗАТО ЦВЕТОЧЕК",  desc: "Наблюдатель протянул вялый цветок.",  col: "#fad957" },
    { id: "watcher_cross",   title: "ОН УЛЫБАЕТСЯ...",    desc: "Наблюдатель скрестил клинки.",        col: "#f24d61" },
    { id: "watcher_palm",    title: "РУКАЛИЦО В ЦЕПЯХ",   desc: "Наблюдатель закрыл лицо от твоей игры.", col: "#adb8f5" },
    { id: "watcher_laugh",   title: "СМЕХ ЗА КАДРОМ",     desc: "Наблюдатель хохочет от хаоса.",       col: "#e6ebff" },
    { id: "paparazzi",       title: "ПАПАРАЦЦИ",          desc: "Сделай скриншот в фото-режиме [P+S].", col: "#9efac7" },
    { id: "photo_fan",       title: "КИНЕМАТОГРАФ",       desc: "Скрой HUD в фото-режиме [P+H].",      col: "#99e0ff" },
    { id: "lab_rat",         title: "КРЫСА ИЗ ЛАБЫ",      desc: "Зайди в Полигон [T].",                col: "#8cffb3" },
    { id: "one_hp_clutch",   title: "НА ВОЛОСКЕ",         desc: "Зачисти волну с ровно 1 HP!",         col: "#ff4761" },
    { id: "no_hit_wave",     title: "НЕПРИКАСАЕМЫЙ",      desc: "Пройди волну без единого удара.",     col: "#a6ffe0" },
    { id: "no_hit_3",        title: "ПРИЗРАК РАЗЛОМА",    desc: "3 волны подряд без получения урона!", col: "#73f2ff" },
    { id: "wave_5",          title: "РАЗМИНКА",           desc: "Пройди 5-ю волну.",                   col: "#fad680" },
    { id: "wave_10",         title: "ЭКВАТОР АДА",        desc: "Пройди 10-ю волну.",                  col: "#ffad59" },
    { id: "wave_15",         title: "ПОЧТИ ДОШЁЛ",        desc: "Пройди 15-ю волну.",                  col: "#ff7a61" },
    { id: "wave_20",         title: "ПОКОРИТЕЛЬ РАЗЛОМА", desc: "Пройди все 20 волн!",                 col: "#ffdb3d" },
    { id: "endless_25",      title: "ЧЕТВЕРТЬ СОТНИ",     desc: "Дойди до 25-й волны в Бескон.",       col: "#94ebff" },
    { id: "kill_50",         title: "МЯСОРУБКА",          desc: "Убей 50 врагов за забег.",            col: "#ff5c5c" },
    { id: "kill_100",        title: "ЛЕГЕНДА АРЕНЫ",      desc: "Убей 100 врагов за забег.",           col: "#ff2e6b" },
    { id: "air_kill_5",      title: "НЕБЕСНЫЙ ПИНОК",     desc: "Добей 5 врагов в прыжке за забег.",   col: "#8cebff" },
    { id: "dash_spam",       title: "ЭЛЕКТРОВЕНИК",       desc: "Сделай 20 рывков за забег.",          col: "#73faeb" },
    { id: "combo_30",        title: "БОГ КОМБО",          desc: "Достигни комбо ×30!",                 col: "#ff52c7" },
    { id: "overkill_25",     title: "ИЗВИНИТЕ, ПЕРЕБОР",  desc: "Сделай 25 оверкиллов за забег.",      col: "#ffe638" },
    { id: "barrel_10",       title: "ПОДРЫВНИК ГОДА",     desc: "10 убийств бочками за забег.",        col: "#ff802e" },
    { id: "chain_boom",      title: "ЭФФЕКТ ДОМИНО",      desc: "Взорви бочку цепной реакцией!",       col: "#ffa842" },
    { id: "elite_boom",      title: "БОМБА ДЛЯ БОССА",    desc: "Прикончи элитного врага бочкой.",     col: "#ffc73d" },
    { id: "freeze_baron",    title: "КОРОЛЬ НА ЛЬДУ",     desc: "Заморозь Альфа-Барона.",              col: "#7aebff" },
    { id: "shock_baron",     title: "БАРОН ПОД ТОКОМ",    desc: "Ударь Альфа-Барона цепной молнией.",  col: "#fff25c" },
    { id: "toxic_baron",     title: "ДИХЛОФОС",           desc: "Потрави Барона токсичным облаком.",   col: "#9eff47" },
    { id: "fire_milky",      title: "КИПЯЧЁНОЕ МОЛОКО",   desc: "Убей Milky огненной бочкой.",         col: "#ff9442" },
    { id: "shock_orange",    title: "ВЫЖАТЫЙ ЦИТРУС",     desc: "Убей Orange шоковой бочкой.",         col: "#ffb833" },
    { id: "toxic_shelly",    title: "КИСЛОТНЫЙ ПАНЦИРЬ",  desc: "Убей Shelly токсичной бочкой.",       col: "#94ff6b" },
    { id: "ice_dune",        title: "СНЕЖНАЯ ПУСТЫНЯ",    desc: "Убей Dune ледяной бочкой.",           col: "#a6f0ff" },
    { id: "kill_velvet",     title: "ТАПКОМ ПО ПАУКУ",    desc: "Убей Velvet.",                        col: "#eb5c94" },
    { id: "kill_crystal",    title: "ХРУСТАЛЬНЫЙ ЗВОН",   desc: "Убей Crystal.",                       col: "#61facc" },
    { id: "kill_baron",      title: "ЦАРЕУБИЙЦА",         desc: "Убей Альфа-Барона.",                  col: "#70fa70" },
    { id: "kill_chik",       title: "ЖАРЕНЫЙ ЦЫПЛЁНОК",   desc: "Убей Chik.",                          col: "#ffbd6b" },
    { id: "kill_chompy",     title: "К СТОМАТОЛОГУ!",     desc: "Убей Chompy.",                        col: "#ff5261" },
    { id: "nut_slash_10",    title: "СКРИПКА ИЗ ЩЕПОК",   desc: "10 убийств саблей Щелкунчика.",       col: "#ff4d70" },
    { id: "nut_win",         title: "РОЖДЕСТВО СПАСЕНО",  desc: "Пройди 20 волн за Щелкунчика.",       col: "#ffd64d" },
    { id: "crow_win",        title: "ЧЁРНОЕ ПЕРО",        desc: "Пройди 20 волн за Кроу.",             col: "#f54d75" },
    { id: "heal_taunt",      title: "ЗАВОДНАЯ МУЗЫКА",    desc: "Подлечись насмешкой Щелкунчика [F].", col: "#ffe052" },
    { id: "coin_10",         title: "КАПИТАЛИСТ",         desc: "Собери 10 монет Золотой лихорадки.",  col: "#ffeb3d" },
    { id: "storm_win",       title: "ПРОТИВ ВЕТРА",       desc: "Пройди волну в событии БУРЯ.",        col: "#a6d6ff" },
    { id: "low_grav_win",    title: "КОСМОНАВТ",          desc: "Пройди волну с НИЗКОЙ ГРАВИТАЦИЕЙ.",  col: "#73f5ff" },
    { id: "phantom_win",     title: "ОХОТНИК НА МИРАЖИ",  desc: "Пройди волну с ФАНТОМАМИ.",           col: "#c28fff" },
    { id: "one_x_win",       title: "ЧЕТВЁРТОЕ ИЗМЕРЕНИЕ", desc: "Пройди Разлом за 1x1x1x1.",           col: "#3dff5c" },
    { id: "one_x_army",      title: "НЕКРОМАНТ",           desc: "Призови 3+ зомби с 1x1x1x1.",         col: "#52eb6b" },
    { id: "one_x_entangle",  title: "СЮДА, КЛОУН",         desc: "Притяни врага мечом Entanglement.",   col: "#f23d5c" },
    { id: "one_x_mass",      title: "ЗАРАЖЕНИЕ КОДА",      desc: "Задень 3+ врагов волной Mass Infect.", col: "#73ff8c" },
  ];
  const ACH_PER_PAGE = 16;
  const FX_SKINS = [
    { id: "default", name: "КЛАССИКА", req: 0,  trail: "#73f0ff", saber: "#ffe04d", frame: "#73e0ff" },
    { id: "crimson", name: "АЛЫЙ",     req: 3,  trail: "#ff3857", saber: "#ff5270", frame: "#ff3d5c" },
    { id: "gold",    name: "ЗОЛОТО",   req: 6,  trail: "#ffd638", saber: "#fff075", frame: "#ffd13d" },
    { id: "neon",    name: "НЕОН",     req: 10, trail: "#42ffd1", saber: "#61ffeb", frame: "#47ffd6" },
    { id: "void",    name: "БЕЗДНА",   req: 14, trail: "#c257ff", saber: "#e07aff", frame: "#c761ff" },
  ];
  function fxSkinDef(sid) {
    return FX_SKINS.find((s) => s.id === sid) || FX_SKINS[0];
  }

  function emptyStore() {
    return RULES ? RULES.emptyStore() : { version: 2, records: {}, legacy_records: {}, history: [], bestiary: {}, achs: {}, fx_skin: "default", settings: {} };
  }
  function cleanStore(store) {
    return RULES ? RULES.sanitizeStore(store) : emptyStore();
  }
  function backupRaw(key, kind) {
    try {
      const raw = localStorage.getItem(key);
      if (raw == null) return "";
      const stamp = Date.now();
      let destination = `${key}.${kind}-${stamp}`;
      let suffix = 0;
      // Date.now() has millisecond resolution; never overwrite an earlier
      // corrupt/legacy backup when two loads happen in the same tick.
      while (localStorage.getItem(destination) != null) {
        suffix += 1;
        destination = `${key}.${kind}-${stamp}-${suffix}`;
      }
      localStorage.setItem(destination, raw);
      return destination;
    } catch (_e) { return ""; }
  }
  function migrateLegacyStore(parsed) {
    if (!RULES || !parsed || typeof parsed !== "object") return emptyStore();
    const source = JSON.parse(JSON.stringify(parsed));
    const oldRecords = source.records && typeof source.records === "object" ? source.records : {};
    const legacy = source.legacy_records && typeof source.legacy_records === "object" ? source.legacy_records : {};
    for (const [key, rec] of Object.entries(oldRecords)) {
      if (!rec || typeof rec !== "object") continue;
      legacy[key] = Object.assign({}, rec, {
        best_wave: rec.best_wave != null ? rec.best_wave : rec.bestWave,
        best_score: rec.best_score != null ? rec.best_score : rec.bestScore,
        best_combo: rec.best_combo != null ? rec.best_combo : rec.bestCombo,
        best_rank: rec.best_rank != null ? rec.best_rank : rec.bestRank,
        wins: rec.wins != null ? rec.wins : rec.wins,
        runs: rec.runs != null ? rec.runs : rec.runs,
      });
    }
    source.records = {};
    source.legacy_records = legacy;
    source.fx_skin = source.fx_skin || source.fxSkin || "default";
    return RULES.sanitizeStore(source);
  }
  function loadStoreWithStatus() {
    const result = { store: emptyStore(), status: "empty", error: "", backup: "", migrated: false };
    let rawV2 = null;
    try { rawV2 = localStorage.getItem(STATS_KEY_V2); } catch (_e) { result.error = "localStorage unavailable"; return result; }
    if (rawV2 != null) {
      try {
        const parsed = JSON.parse(rawV2);
        if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) {
          if (!Number.isInteger(parsed.version) || parsed.version !== SAVE_VERSION) throw new Error("unsupported save version");
          result.store = cleanStore(parsed);
          result.status = "loaded";
          return result;
        }
        throw new Error("not an object");
      } catch (_e) {
        result.status = "corrupt";
        result.error = "Versioned browser save is invalid; original preserved";
        result.backup = backupRaw(STATS_KEY_V2, "corrupt");
        return result;
      }
    }
    let oldRaw = null;
    try { oldRaw = localStorage.getItem(STATS_KEY); } catch (_e) { return result; }
    if (oldRaw != null) {
      try {
        const parsed = JSON.parse(oldRaw);
        if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) throw new Error("not an object");
        result.store = migrateLegacyStore(parsed);
        result.status = "migrated";
        result.migrated = true;
        result.backup = backupRaw(STATS_KEY, "legacy");
        if (!result.backup) result.error = "Legacy browser backup failed; original was not removed";
        return result;
      } catch (_e) {
        result.status = "corrupt";
        result.error = "Legacy browser save is invalid; original preserved";
        result.backup = backupRaw(STATS_KEY, "corrupt");
      }
    }
    return result;
  }
  function loadStore() {
    const result = loadStoreWithStatus();
    if (window.GG_EXT) window.GG_EXT.lastLoadStatus = result;
    return result.store;
  }
  function saveStore(store) {
    try {
      const clean = cleanStore(store);
      const previous = localStorage.getItem(STATS_KEY_V2);
      if (previous) localStorage.setItem(STATS_KEY_V2 + ".backup", previous);
      localStorage.setItem(STATS_KEY_V2, JSON.stringify(clean));
      return true;
    } catch (_e) { return false; }
  }

  const ENEMY_EYES = {
    experiment: { dx: 2.0, dy: -3.2, col: "#ff9422", mode: "one" },
    albino:     { dx: 2.0, dy: -3.2, col: "#ffae44", mode: "one" },
    orange:     { dx: 2.0, dy: -4.7, col: "#fc9ec2", mode: "one" },
    milky:      { dx: 2.0, dy:  0.6, col: "#56deff", mode: "one" },
    leapy:      { dx: 2.0, dy: -4.0, col: "#ffa820", mode: "one" },
    chompy:     { dx: 2.0, dy: -3.1, col: "#f22a38", mode: "one" },
    roza:       { dx: 2.0, dy: -3.0, col: "#3ec4ff", mode: "one" },
    voyager:    { dx: 2.0, dy: -2.8, col: "#ffe83a", mode: "one" },
    baron:      { dx: 2.0, dy: -5.8, col: "#4cec62", mode: "one" },
    chik:       { dx: 2.0, dy: -2.3, col: "#e8a26c", mode: "one" },
    crystal:    { dx: 2.0, dy: -3.7, col: "#52f2c6", mode: "one" },
    velvet:     { dx: 2.0, dy: -4.0, col: "#f21c3e", mode: "six" },
    icke:       { dx: 2.0, dy: -1.5, col: "#ffc23e", mode: "one" },
    shelly:     { dx: 2.0, dy: -4.7, col: "#76ff58", mode: "four" },
    dune:       { dx: 2.0, dy: -4.0, col: "#ffffff", mode: "slit" },
  };

  let hbAudio = null;
  function ensureHbAudio() {
    if (hbAudio) return hbAudio;
    try {
      hbAudio = new Audio("./projekt/Assets/Audio/heartbeatloop.mp3");
      hbAudio.loop = true;
      hbAudio.preload = "auto";
      hbAudio.volume = 0;
    } catch (_e) { hbAudio = null; }
    return hbAudio;
  }
  function setHeartbeat(intensity, isMuted) {
    try {
      const want = !isMuted && intensity > 0.08;
      if (!want) {
        if (hbAudio && !hbAudio.paused) { hbAudio.pause(); hbAudio.currentTime = 0; }
        return;
      }
      const a = ensureHbAudio();
      if (!a) return;
      // Constant comfortable volume; ONLY heartbeat tempo accelerates as HP drops!
      a.volume = 0.28;
      a.playbackRate = Math.max(0.9, Math.min(1.52, 0.95 + Math.max(0, Math.min(1, intensity)) * 0.52));
      if (a.paused) a.play().catch(() => {});
    } catch (_e) {}
  }
  function playHeartbeat(intensity) {
    setHeartbeat(intensity, false);
  }

  window.GG_EXT = {
    MOD_ORDER, MOD_INFO, MOD_DEFS, STYLE_RANKS,
    COWARD_SPECIES, RAGE_SPECIES, PROTECT_TANKS, PROTECT_VIP,
    COWARD_IDS: COWARD_SPECIES, RAGE_IDS: RAGE_SPECIES, PROTECT_IDS: PROTECT_VIP,
    ELITE_TITLES, BESTIARY, ENEMY_EYES,
    BARREL_TYPES, EVENT_ORDER, EVENT_LABELS, BOSS_RUSH_ORDER, ACHIEVEMENTS, ACH_PER_PAGE, FX_SKINS, fxSkinDef,
    STATS_KEY_V2, emptyStore, migrateLegacyStore, loadStoreWithStatus,
    recordKeyV2: (config) => RULES ? RULES.recordKey(config) : "",
    styleRankIdx, modsKey, recordKey, loadStore, saveStore, setHeartbeat, playHeartbeat,
  };
})();
