/* Shared Rift extension data: bestiary, challenge modifiers, elite titles, style ranks,
 * persistent stats/records (localStorage), and low-HP heartbeat/lowpass helpers.
 */
(function () {
  "use strict";
  const STATS_KEY = "gunsaw_rift_stats_v1";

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

  function loadStore() {
    try {
      const raw = localStorage.getItem(STATS_KEY);
      if (raw) {
        const parsed = JSON.parse(raw);
        if (parsed && typeof parsed === "object") {
          return { records: parsed.records || {}, bestiary: parsed.bestiary || {} };
        }
      }
    } catch (_e) {}
    return { records: {}, bestiary: {} };
  }

  function saveStore(store) {
    try { localStorage.setItem(STATS_KEY, JSON.stringify(store)); } catch (_e) {}
  }

  let hbCtx = null;
  function playHeartbeat(intensity) {
    try {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return;
      if (!hbCtx) hbCtx = new AC();
      if (hbCtx.state === "suspended") hbCtx.resume().catch(() => {});
      const now = hbCtx.currentTime;
      const vol = Math.min(0.28, 0.08 + intensity * 0.18);
      [[0, 62, 0.11, vol], [0.16, 48, 0.14, vol * 0.72]].forEach(([dt, hz, dur, v]) => {
        const osc = hbCtx.createOscillator();
        const g = hbCtx.createGain();
        osc.type = "sine";
        osc.frequency.setValueAtTime(hz, now + dt);
        osc.frequency.exponentialRampToValueAtTime(28, now + dt + dur);
        g.gain.setValueAtTime(0.0001, now + dt);
        g.gain.linearRampToValueAtTime(v, now + dt + 0.015);
        g.gain.exponentialRampToValueAtTime(0.0001, now + dt + dur);
        osc.connect(g).connect(hbCtx.destination);
        osc.start(now + dt);
        osc.stop(now + dt + dur + 0.02);
      });
    } catch (_e) {}
  }

  window.GG_EXT = {
    MOD_ORDER, MOD_INFO, MOD_DEFS, STYLE_RANKS,
    COWARD_SPECIES, RAGE_SPECIES, PROTECT_TANKS, PROTECT_VIP,
    COWARD_IDS: COWARD_SPECIES, RAGE_IDS: RAGE_SPECIES, PROTECT_IDS: PROTECT_VIP,
    ELITE_TITLES, BESTIARY,
    styleRankIdx, modsKey, recordKey, loadStore, saveStore, playHeartbeat,
  };
})();
