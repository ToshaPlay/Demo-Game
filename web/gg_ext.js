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
      a.volume = Math.max(0.0, Math.min(0.92, 0.14 + intensity * 0.78));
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
    styleRankIdx, modsKey, recordKey, loadStore, saveStore, setHeartbeat, playHeartbeat,
  };
})();
