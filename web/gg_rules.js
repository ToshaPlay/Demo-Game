/* Pure Gunsaw Gauntlet rules. Mirrored by Projekt/Scripts/gunsaw_gauntlet_rules.gd.
 * Keeping this file free of DOM/game state makes seed and save tests reproducible.
 */
(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  root.GG_RULES = api;
})(typeof globalThis !== "undefined" ? globalThis : this, function () {
  "use strict";
  const SAVE_VERSION = 2;
  const HISTORY_LIMIT = 25;
  const TOTAL_WAVES = 20;
  const MAX_SAFE_INT = Number.MAX_SAFE_INTEGER;
  const ARENA_THEMES = ["rift", "xmas", "exe", "backrooms", "sfoth"];
  const ARENA_MODES = ["rift", "xmas", "exe", "backrooms", "sfoth", "random"];
  const HERO_SKINS = ["rift", "nut", "crow", "1x"];
  const MOD_ORDER = ["melee_only", "one_shot", "turbo", "no_heal"];
  const BOSS_RUSH_ORDER = ["experiment", "albino", "leapy", "chompy", "milky", "roza", "voyager", "chik", "crystal", "velvet", "icke", "orange", "shelly", "dune", "baron"];
  const POOL_EARLY = ["experiment", "albino", "leapy", "orange", "milky"];
  const POOL_MID = ["experiment", "albino", "leapy", "orange", "milky", "roza", "chompy", "voyager", "chik", "crystal", "icke"];
  const POOL_ALL = ["experiment", "albino", "leapy", "orange", "milky", "roza", "chompy", "voyager", "chik", "crystal", "icke", "velvet", "shelly", "dune", "baron"];
  const POOL_ELITES = ["baron", "velvet", "shelly", "dune"];
  const EVENTS = ["blackout", "blood_rain", "ambush", "low_grav", "storm", "phantoms", "gold_rush"];
  // Time Money never adds phantoms or ambush reinforcements: its round always
  // contains exactly the three enemies selected by buildWave().
  const TIME_MONEY_EVENTS = ["blackout", "blood_rain", "low_grav", "storm", "gold_rush"];
  const TIME_MONEY_DURATION = 97; // 1:37, shared by the browser and Godot runtimes.
  const TIME_MONEY_HP_BONUS = 30; // Added to each enemy's base species HP.
  const TIME_MONEY_SPEED_SCALE = 1.35;
  const TIME_MONEY_JUMP_SCALE = 1.25;
  const TIME_MONEY_WALL_MIN = 24;
  const TIME_MONEY_WALL_MAX = 936;
  const TIME_MONEY_WALL_BOUNCE_VY = -390;
  const TIME_MONEY_WALL_BOUNCE_SPEED = 300;
  const TIME_MONEY_WALL_BOUNCE_MAX_SPEED = 720;
  const TIME_MONEY_WALL_BOUNCE_CLEARANCE = 42;
  const TIME_MONEY_WALL_BOUNCE_DURATION = 0.85;
  const TIME_MONEY_WALL_BOUNCE_RETREAT = 0.35;
  const TIME_MONEY_WALL_BOUNCE_COOLDOWN = 1.2;
  const TIME_MONEY_WALL_BOUNCE_GRAVITY = 860;
  const BARREL_TYPES = ["fire", "ice", "shock", "toxic"];
  const SPAWN_POINTS = [[76,260],[180,260],[310,260],[480,260],[650,260],[780,260],[884,260],[260,160],[480,172],[700,160]];
  const BARREL_SPOTS = [150, 320, 480, 640, 810];
  const HISTORY_ENTRY_FIELDS = ["record_key", "hero_skin", "arena_mode", "cur_arena", "mode", "seed", "daily_date", "result", "timestamp", "score", "wave", "combo", "rank", "duration_sec", "won", "hard_mode", "stats", "new_records"];

  function utf8Bytes(text) {
    if (typeof TextEncoder !== "undefined") return Array.from(new TextEncoder().encode(String(text)));
    const out = [];
    for (const ch of String(text)) {
      const cp = ch.codePointAt(0);
      if (cp < 0x80) out.push(cp);
      else if (cp < 0x800) out.push(0xc0 | (cp >> 6), 0x80 | (cp & 63));
      else if (cp < 0x10000) out.push(0xe0 | (cp >> 12), 0x80 | ((cp >> 6) & 63), 0x80 | (cp & 63));
      else out.push(0xf0 | (cp >> 18), 0x80 | ((cp >> 12) & 63), 0x80 | ((cp >> 6) & 63), 0x80 | (cp & 63));
    }
    return out;
  }

  class Rng {
    constructor(seedValue = 1) {
      this.state = seedValue >>> 0;
      if (this.state === 0) this.state = 0x6d2b79f5;
    }
    next() {
      let x = this.state >>> 0;
      x = (x ^ (x << 13)) >>> 0;
      x = (x ^ (x >>> 17)) >>> 0;
      x = (x ^ (x << 5)) >>> 0;
      this.state = x >>> 0;
      return this.state;
    }
    float() { return this.next() / 4294967296; }
    index(count) { return count <= 1 ? 0 : Math.min(count - 1, Math.floor(this.float() * count)); }
    shuffle(values) {
      for (let i = values.length - 1; i > 0; i--) {
        const j = this.index(i + 1);
        [values[i], values[j]] = [values[j], values[i]];
      }
      return values;
    }
  }

  function hash32(text) {
    let h = 2166136261;
    for (const b of utf8Bytes(text)) {
      h = (h ^ b) >>> 0;
      h = Math.imul(h, 16777619) >>> 0;
    }
    return h >>> 0;
  }
  function rngFor(seedText, salt = "") { return new Rng(hash32(String(seedText) + "|" + salt)); }
  function normalizeSeed(value) {
    const cleaned = String(value == null ? "" : value).trim().replace(/[\n\r\t]/g, " ");
    // Godot String.length()/substr() count Unicode code points, not UTF-16 units.
    // Use code points here too so astral characters never split surrogate pairs
    // and browser/Godot record keys remain identical for custom seeds.
    return Array.from(cleaned).slice(0, 32).join("");
  }
  function seedToken(value) {
    return utf8Bytes(normalizeSeed(value)).map((b) => b.toString(16).padStart(2, "0")).join("");
  }
  function modsToken(mods) {
    if (!mods || typeof mods !== "object" || Array.isArray(mods)) mods = {};
    const parts = MOD_ORDER.filter((key) => !!mods[key]);
    const extra = Object.keys(mods).filter((key) => !!mods[key] && !MOD_ORDER.includes(key)).sort();
    parts.push(...extra);
    return parts.length ? parts.join("-") : "none";
  }
  function modeFor(endlessMode, bossRush, dailyDate = "", timeMoney = false) {
    if (dailyDate) return "daily";
    if (timeMoney) return "time_money";
    if (bossRush) return "boss_rush";
    if (endlessMode) return "endless";
    return "standard";
  }
  function identity(config) {
    config = config || {};
    const arena = String(config.arena_mode || config.arenaMode || "rift");
    let theme = String(config.cur_arena || config.curArena || arena);
    if (!theme || theme === "random") theme = arena !== "random" ? arena : "rift";
    let mode = String(config.mode || "standard");
    let daily = String(config.daily_date || config.dailyDate || "");
    if (mode === "daily" && !daily) daily = String(config.date || "");
    return {
      hero_skin: String(config.hero_skin || config.heroSkin || config.hero || "rift"),
      arena_mode: arena,
      cur_arena: theme,
      mode,
      hard_mode: !!(config.hard_mode != null ? config.hard_mode : (config.hard != null ? config.hard : config.hardMode)),
      mods: modsToken(config.mods || {}),
      seed: normalizeSeed(config.seed || ""),
      daily_date: daily,
    };
  }
  function recordKey(config) {
    const id = identity(config);
    return ["v2", id.hero_skin, id.arena_mode, id.cur_arena, id.mode, id.hard_mode ? "1" : "0", String(id.mods).replace(/-/g, "_"), seedToken(id.seed), String(id.daily_date).replace(/-/g, "_")].join("_");
  }
  function blankRecord(config) {
    return Object.assign(identity(config), {
      version: SAVE_VERSION, best_wave: 0, best_score: 0, best_combo: 0, best_rank: 0,
      best_kills: 0, best_overkills: 0, best_parries: 0, best_elite_kills: 0, best_barrel_kills: 0,
      wins: 0, runs: 0, completions: 0, first_completion: 0, completion_wave: 0, completion_score: 0,
      last_result: "", last_played: 0,
    });
  }
  function emptyStore() {
    return {
      version: SAVE_VERSION, records: {}, legacy_records: {}, history: [], bestiary: {}, achs: {}, fx_skin: "default",
      settings: { reduced_effects: false, screen_shake: true, music_volume: 1, sfx_volume: 1, high_contrast: false, auto_continue: true, intermission: true, intermission_mode: "auto", glory_kills: true },
    };
  }
  function nonnegativeInt(value, fallback = 0) {
    if (typeof value === "number") {
      if (!Number.isFinite(value)) return fallback;
      const truncated = Math.trunc(value);
      return Math.abs(truncated) <= MAX_SAFE_INT ? Math.max(0, truncated) : fallback;
    }
    if (typeof value === "string" && /^[+-]?\d+$/.test(value.trim()) && value.trim() !== "") {
      const parsed = Number.parseInt(value, 10);
      return Math.abs(parsed) <= MAX_SAFE_INT ? Math.max(0, parsed) : fallback;
    }
    return fallback;
  }
  function sanitizeRecord(value, config = {}) {
    if (!value || typeof value !== "object" || Array.isArray(value)) return blankRecord(config);
    const rec = blankRecord(config);
    for (const key of ["best_wave","best_score","best_combo","best_rank","best_kills","best_overkills","best_parries","best_elite_kills","best_barrel_kills","wins","runs","completions","first_completion","completion_wave","completion_score","last_played"]) rec[key] = nonnegativeInt(value[key], rec[key]);
    if (value.completions == null && value.wins != null) rec.completions = nonnegativeInt(value.wins);
    for (const key of ["hero_skin","arena_mode","cur_arena","mode","mods","seed","daily_date","last_result"]) if (value[key] != null) rec[key] = String(value[key]);
    rec.hard_mode = !!(value.hard_mode != null ? value.hard_mode : rec.hard_mode);
    return rec;
  }
  function sanitizeHistoryEntry(value) {
    if (!value || typeof value !== "object" || Array.isArray(value)) return null;
    // Do not turn arbitrary objects into blank, plausible-looking history rows.
    // Partial legacy rows remain valid when they contain a known history field.
    if (!HISTORY_ENTRY_FIELDS.some((key) => Object.prototype.hasOwnProperty.call(value, key))) return null;
    const out = Object.assign({}, value);
    for (const key of ["timestamp", "score", "wave", "combo", "rank", "duration_sec"]) out[key] = nonnegativeInt(value[key]);
    for (const key of ["record_key", "hero_skin", "arena_mode", "cur_arena", "mode", "seed", "daily_date", "result"]) out[key] = value[key] == null ? "" : String(value[key]);
    out.won = !!(value.won != null ? value.won : value.result === "win");
    out.hard_mode = !!value.hard_mode;
    out.stats = value.stats && typeof value.stats === "object" && !Array.isArray(value.stats) ? Object.assign({}, value.stats) : {};
    for (const key of ["kills", "overkills", "overKills", "parries", "elite_kills", "eliteKills", "barrel_kills", "barrelKills", "saber_slices", "saberSlices", "dmg_taken", "dmgTaken", "max_combo", "maxCombo", "max_rank", "maxRank"]) if (Object.prototype.hasOwnProperty.call(out.stats, key)) out.stats[key] = nonnegativeInt(out.stats[key]);
    out.new_records = value.new_records && typeof value.new_records === "object" && !Array.isArray(value.new_records) ? Object.assign({}, value.new_records) : {};
    for (const key of ["score", "wave", "combo", "rank", "mode_completion"]) out.new_records[key] = !!out.new_records[key];
    return out;
  }
  function sanitizeStore(value) {
    const out = emptyStore();
    if (!value || typeof value !== "object" || Array.isArray(value)) return out;
    const records = {}, legacy = {};
    if (value.records && typeof value.records === "object" && !Array.isArray(value.records)) {
      for (const [key, rec] of Object.entries(value.records)) if (rec && typeof rec === "object" && !Array.isArray(rec)) records[String(key)] = sanitizeRecord(rec);
    }
    if (value.legacy_records && typeof value.legacy_records === "object" && !Array.isArray(value.legacy_records)) {
      for (const [key, rec] of Object.entries(value.legacy_records)) if (rec && typeof rec === "object" && !Array.isArray(rec)) legacy[String(key)] = sanitizeRecord(rec);
    }
    for (const key of Object.keys(records)) if (!key.startsWith("v2_")) { legacy[key] = records[key]; delete records[key]; }
    out.records = records; out.legacy_records = legacy;
    if (value.bestiary && typeof value.bestiary === "object" && !Array.isArray(value.bestiary)) {
      for (const [sid, b] of Object.entries(value.bestiary)) if (b && typeof b === "object" && !Array.isArray(b)) out.bestiary[String(sid)] = { kills: nonnegativeInt(b.kills), deaths: nonnegativeInt(b.deaths) };
    }
    const achs = value.achs || value.achievements;
    if (achs && typeof achs === "object" && !Array.isArray(achs)) for (const [aid, unlocked] of Object.entries(achs)) if (unlocked) out.achs[String(aid)] = true;
    if (value.fx_skin != null) out.fx_skin = String(value.fx_skin);
    else if (value.fxSkin != null) out.fx_skin = String(value.fxSkin);
    if (value.settings && typeof value.settings === "object" && !Array.isArray(value.settings)) {
      for (const key of Object.keys(out.settings)) {
        if (!Object.prototype.hasOwnProperty.call(value.settings, key)) continue;
        const setting = value.settings[key];
        if (key === "music_volume" || key === "sfx_volume") {
          if (typeof setting === "number" && Number.isFinite(setting)) out.settings[key] = Math.max(0, Math.min(1, setting));
        } else if (key === "intermission_mode") {
          if (setting === "auto" || setting === "manual") out.settings[key] = setting;
        } else if (typeof setting === "boolean") out.settings[key] = setting;
      }
    }
    if (Array.isArray(value.history)) for (const entry of value.history.slice(0, HISTORY_LIMIT)) { const clean = sanitizeHistoryEntry(entry); if (clean) out.history.push(clean); }
    return out;
  }
  function statValue(stats, field) {
    const names = { kills: ["kills"], overkills: ["overkills", "overKills"], parries: ["parries"], elite_kills: ["elite_kills", "eliteKills"], barrel_kills: ["barrel_kills", "barrelKills"], max_combo: ["max_combo", "maxCombo"], max_rank: ["max_rank", "maxRank"] };
    for (const key of names[field] || [field]) if (stats[key] != null) return nonnegativeInt(stats[key]);
    return 0;
  }
  function newRecordFlags(previous, stats, scoreValue, waveValue, won) {
    previous = previous || {}; stats = stats || {};
    return {
      score: scoreValue > nonnegativeInt(previous.best_score),
      wave: waveValue > nonnegativeInt(previous.best_wave),
      combo: statValue(stats, "max_combo") > nonnegativeInt(previous.best_combo),
      rank: statValue(stats, "max_rank") > nonnegativeInt(previous.best_rank),
      mode_completion: !!won && nonnegativeInt(previous.completions != null ? previous.completions : previous.wins) === 0,
    };
  }
  function applyRun(storeValue, config, statsValue, scoreValue, waveValue, won, timestamp = 0) {
    const store = sanitizeStore(storeValue);
    const stats = statsValue && typeof statsValue === "object" ? JSON.parse(JSON.stringify(statsValue)) : {};
    const id = identity(config), key = recordKey(config);
    const hadPrevious = Object.prototype.hasOwnProperty.call(store.records, key);
    const previous = Object.assign({}, store.records[key] || blankRecord(config));
    const flags = newRecordFlags(previous, stats, scoreValue, waveValue, won);
    const next = Object.assign({}, previous);
    for (const [k, v] of Object.entries(id)) next[k] = v;
    next.version = SAVE_VERSION;
    next.best_wave = Math.max(nonnegativeInt(previous.best_wave), waveValue);
    next.best_score = Math.max(nonnegativeInt(previous.best_score), scoreValue);
    next.best_combo = Math.max(nonnegativeInt(previous.best_combo), statValue(stats, "max_combo"));
    next.best_rank = Math.max(nonnegativeInt(previous.best_rank), statValue(stats, "max_rank"));
    for (const field of ["kills", "overkills", "parries", "elite_kills", "barrel_kills"]) next["best_" + field] = Math.max(nonnegativeInt(previous["best_" + field]), statValue(stats, field));
    next.runs = nonnegativeInt(previous.runs) + 1;
    next.wins = nonnegativeInt(previous.wins) + (won ? 1 : 0);
    next.completions = nonnegativeInt(previous.completions != null ? previous.completions : previous.wins) + (won ? 1 : 0);
    next.last_result = won ? "win" : "loss"; next.last_played = timestamp;
    if (won && nonnegativeInt(previous.completions != null ? previous.completions : previous.wins) === 0) {
      next.first_completion = timestamp; next.completion_wave = waveValue; next.completion_score = scoreValue;
    }
    store.records[key] = next;
    const entry = Object.assign({}, id, {
      record_key: key, timestamp, score: scoreValue, wave: waveValue, combo: statValue(stats, "max_combo"), rank: statValue(stats, "max_rank"),
      stats, won: !!won, result: won ? "win" : "loss", new_records: Object.assign({}, flags), duration_sec: nonnegativeInt(config && config.duration_sec),
    });
    store.history.unshift(entry);
    if (store.history.length > HISTORY_LIMIT) store.history.length = HISTORY_LIMIT;
    return { store, record: next, previous, hadPrevious, flags, entry, key };
  }
  function historyForKey(store, key) { return (store.history || []).filter((entry) => entry && entry.record_key === key); }
  function dailySeed(date) { return "DAILY-" + date; }
  function validDate(date) {
    const text = String(date);
    if (!/^\d{4}-\d{2}-\d{2}$/.test(text)) return false;
    const year = Number(text.slice(0, 4)), month = Number(text.slice(5, 7)), day = Number(text.slice(8, 10));
    if (year < 1 || month < 1 || month > 12 || day < 1) return false;
    const leap = year % 4 === 0 && (year % 100 !== 0 || year % 400 === 0);
    const days = [31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    return day <= days[month - 1];
  }
  function shareCode(config) {
    const id = identity(config);
    const date = id.daily_date || String(config && config.date || "");
    if (!validDate(date) || !HERO_SKINS.includes(id.hero_skin) || !ARENA_MODES.includes(id.arena_mode)) return "";
    if (id.mods !== "none" && id.mods.split("-").some((part) => !MOD_ORDER.includes(part))) return "";
    return ["GG1", date, id.hero_skin, id.arena_mode, id.hard_mode ? "1" : "0", id.mods].join(":");
  }
  function parseShareCode(code) {
    const parts = String(code || "").trim().split(":");
    if (parts.length !== 6 || parts[0] !== "GG1" || !validDate(parts[1])) return {};
    const date = parts[1], hero = parts[2], arena = parts[3];
    if (!HERO_SKINS.includes(hero) || !ARENA_MODES.includes(arena) || !["0", "1"].includes(parts[4]) || parts[5] === "") return {};
    const mods = {}; for (const key of MOD_ORDER) mods[key] = false;
    if (parts[5] !== "none") {
      for (const part of parts[5].split("-")) { if (!part || !MOD_ORDER.includes(part)) return {}; mods[part] = true; }
    }
    return { hero_skin: hero, arena_mode: arena, cur_arena: arena, mode: "daily", hard_mode: parts[4] === "1", mods, seed: dailySeed(date), daily_date: date };
  }
  function eventForWave(wnum, mode, seedText = "", theme = "") {
    if (mode === "boss_rush") return "";
    // Events are selected by the run seed, not by a fixed EVENTS cycle.  The
    // optional arguments keep the old two-argument API useful for tools.
    const eventRng = rngFor(seedText || "rift-events", `event|${wnum}|${mode}|${theme || "rift"}`);
    if (mode === "time_money") return TIME_MONEY_EVENTS[eventRng.index(TIME_MONEY_EVENTS.length)];
    if (wnum < 3) return "";
    const hasEvent = wnum <= TOTAL_WAVES ? wnum % 3 === 0 : wnum % 2 === 1;
    if (!hasEvent) return "";
    return EVENTS[eventRng.index(EVENTS.length)];
  }
  function buildWave(seedText, wnum, mode, theme) {
    const r = rngFor(seedText, `wave|${wnum}|${mode}|${theme}`);
    const row = [];
    if (mode === "time_money") {
      // A single round: three distinct random enemies from the complete pool.
      const timeMoneyPool = POOL_ALL.slice();
      r.shuffle(timeMoneyPool);
      row.push(...timeMoneyPool.slice(0, 3));
    } else if (mode === "boss_rush") row.push(BOSS_RUSH_ORDER[Math.max(0, Math.min(BOSS_RUSH_ORDER.length - 1, wnum - 1))]);
    else {
      let count = 3, pool = POOL_EARLY;
      if (wnum <= 2) { count = 2; pool = POOL_EARLY; }
      else if (wnum <= 4) { count = 3; pool = POOL_MID; }
      else if (wnum <= 9) { count = wnum % 2 === 1 ? 3 : 4; pool = POOL_ALL; }
      else if (wnum <= 14) { count = 4; pool = POOL_ALL; }
      else if (wnum <= 19) { count = wnum % 2 === 1 ? 4 : 5; pool = POOL_ALL; }
      else if (wnum === 20) { row.push("baron"); count = 4; pool = POOL_ALL; }
      else { count = Math.min(6, 4 + Math.floor((wnum - 18) / 3)); pool = POOL_ALL; if (wnum % 5 === 0) { row.push("baron"); count -= 1; } }
      let elite = "";
      if (mode !== "time_money" && wnum < TOTAL_WAVES && wnum % 5 === 0) elite = POOL_ELITES[r.index(POOL_ELITES.length)];
      for (let i = 0; i < count; i++) {
        let choices = pool.slice();
        if (wnum === TOTAL_WAVES) choices = choices.filter((id) => id !== "baron");
        if (row.length && choices.length > 1) { const filtered = choices.filter((id) => id !== row[row.length - 1]); if (filtered.length) choices = filtered; }
        if (elite) { const filtered = choices.filter((id) => id !== elite); if (filtered.length) choices = filtered; }
        if (!choices.length) choices = pool.slice();
        row.push(choices[r.index(choices.length)]);
      }
      if (elite) row.push(elite);
    }
    const order = SPAWN_POINTS.map((_, i) => i); r.shuffle(order);
    const spawns = row.map((id, i) => ({ id, point: order[i % order.length], offset: Math.round((r.float() * 48 - 24) * 1e6) / 1e6 }));
    const barrelOrder = BARREL_SPOTS.map((_, i) => i); r.shuffle(barrelOrder);
    const barrelTypes = BARREL_TYPES.slice(); r.shuffle(barrelTypes);
    const barrelCount = mode === "boss_rush" || wnum === TOTAL_WAVES || wnum % 5 === 0 ? 3 : 2;
    const barrels = barrelOrder.slice(0, Math.min(barrelCount, barrelOrder.length)).map((spot, i) => ({ spot, offset: Math.round((r.float() * 52 - 26) * 1e6) / 1e6, kind: barrelTypes[i % barrelTypes.length] }));
    return { wave: wnum, mode, theme, ids: row, event: eventForWave(wnum, mode, seedText, theme), spawns, barrels };
  }
  function timeMoneyTimerTick(remaining, delta, active = true) {
    const current = Number.isFinite(remaining) ? Math.max(0, remaining) : TIME_MONEY_DURATION;
    // Inactive frames (pause, glory-kill and other overlays) preserve the exact
    // remaining value.  Kills never call this function with a reset value.
    if (!active) return current;
    return Math.max(0, current - Math.max(0, Number.isFinite(delta) ? delta : 0));
  }
  function timeMoneyMusicStage(livingCount) {
    if (livingCount >= 3) return 3;
    if (livingCount === 2) return 2;
    return 1;
  }
  function timeMoneyEvasiveDirection(x, playerX, minX = 24, maxX = 936) {
    // Move away from the player, but turn toward the arena center near a wall
    // instead of running into it.  This also creates a dodge lane past the hero.
    if (x <= minX + 48) return 1;
    if (x >= maxX - 48) return -1;
    return x >= playerX ? 1 : -1;
  }
  function timeMoneyWallBounceDirection(x, playerX, minX = TIME_MONEY_WALL_MIN, maxX = TIME_MONEY_WALL_MAX) {
    // Always leave the impacted wall toward the arena interior. The target is
    // beyond the hero, so this is a jump over the hero, not a wall clamp.
    if (x <= minX + 48) return 1;
    if (x >= maxX - 48) return -1;
    return playerX >= x ? 1 : -1;
  }
  function timeMoneyWallBouncePlan(x, playerX, minX = TIME_MONEY_WALL_MIN, maxX = TIME_MONEY_WALL_MAX) {
    const dir = timeMoneyWallBounceDirection(x, playerX, minX, maxX);
    // The hero can stand at the outer edge of the arena while the enemy's
    // center is constrained a little further inside. Use the same playable
    // interval for both when calculating the crossing target.
    const heroX = Math.min(maxX, Math.max(minX, playerX));
    const desiredTarget = heroX + dir * TIME_MONEY_WALL_BOUNCE_CLEARANCE;
    const targetX = Math.min(maxX, Math.max(minX, desiredTarget));
    const edgeCrossing = Math.abs(desiredTarget - targetX) > 0.001;
    const distance = Math.abs(targetX - x);
    // Cross the hero while airborne, even when the hero is near the opposite
    // side of the arena. The extra flight margin also covers discrete frames.
    const speed = Math.min(TIME_MONEY_WALL_BOUNCE_MAX_SPEED, Math.max(TIME_MONEY_WALL_BOUNCE_SPEED, distance / 0.72));
    const flightTime = Math.max(TIME_MONEY_WALL_BOUNCE_DURATION, distance / speed + 0.20);
    const vy = -Math.max(-TIME_MONEY_WALL_BOUNCE_VY, TIME_MONEY_WALL_BOUNCE_GRAVITY * flightTime * 0.5);
    // Usually retreat continues past the hero. At an outer-edge hero there is
    // no room beyond that hero, so retreat toward the arena center instead of
    // getting stuck against the opposite wall.
    const retreatDir = edgeCrossing ? (targetX >= (minX + maxX) * 0.5 ? -1 : 1) : dir;
    return { dir, targetX, retreatDir, edgeCrossing, speed, flightTime, vy };
  }
  function localDate(date = new Date()) {
    const y = date.getFullYear(), m = String(date.getMonth() + 1).padStart(2, "0"), d = String(date.getDate()).padStart(2, "0");
    return `${y}-${m}-${d}`;
  }

  return { SAVE_VERSION, HISTORY_LIMIT, TOTAL_WAVES, ARENA_THEMES, ARENA_MODES, HERO_SKINS, MOD_ORDER, BOSS_RUSH_ORDER, POOL_EARLY, POOL_MID, POOL_ALL, POOL_ELITES, EVENTS, TIME_MONEY_EVENTS, TIME_MONEY_DURATION, TIME_MONEY_HP_BONUS, TIME_MONEY_SPEED_SCALE, TIME_MONEY_JUMP_SCALE, TIME_MONEY_WALL_MIN, TIME_MONEY_WALL_MAX, TIME_MONEY_WALL_BOUNCE_VY, TIME_MONEY_WALL_BOUNCE_SPEED, TIME_MONEY_WALL_BOUNCE_MAX_SPEED, TIME_MONEY_WALL_BOUNCE_CLEARANCE, TIME_MONEY_WALL_BOUNCE_DURATION, TIME_MONEY_WALL_BOUNCE_RETREAT, TIME_MONEY_WALL_BOUNCE_COOLDOWN, TIME_MONEY_WALL_BOUNCE_GRAVITY, BARREL_TYPES, SPAWN_POINTS, BARREL_SPOTS, Rng, hash32, rngFor, normalizeSeed, seedToken, modsToken, modeFor, identity, recordKey, blankRecord, emptyStore, sanitizeRecord, sanitizeHistoryEntry, sanitizeStore, statValue, newRecordFlags, applyRun, historyForKey, dailySeed, validDate, shareCode, parseShareCode, eventForWave, buildWave, timeMoneyTimerTick, timeMoneyMusicStage, timeMoneyEvasiveDirection, timeMoneyWallBounceDirection, timeMoneyWallBouncePlan, localDate };
});
