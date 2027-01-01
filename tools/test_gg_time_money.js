#!/usr/bin/env node
/* Dependency-free browser logic regression for Time Money.
 * Run from the repository root: node tools/test_gg_time_money.js
 */
const assert = require("assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const root = path.resolve(__dirname, "..");
const rules = require(path.join(root, "web/gg_rules.js"));
assert.strictEqual(rules.TIME_MONEY_DURATION, 97);
assert.strictEqual(rules.TIME_MONEY_HP_BONUS, 30);
assert.strictEqual(rules.timeMoneyTimerTick(97, 0.25, true), 96.75);
assert.strictEqual(rules.timeMoneyTimerTick(42, 10, false), 42);
assert.deepStrictEqual([3, 2, 1].map((n) => rules.timeMoneyMusicStage(n)), [3, 2, 1]);
assert.strictEqual(rules.buildWave("TEST-SEED", 1, "time_money", "rift").ids.join(","), "dune,shelly,voyager");

const storage = new Map();
const localStorage = {
  getItem(k) { return storage.has(k) ? storage.get(k) : null; },
  setItem(k, v) { storage.set(k, String(v)); },
  removeItem(k) { storage.delete(k); },
};
const gradient = { addColorStop() {} };
const ctx = new Proxy({ canvas: null }, {
  get(target, prop) {
    if (prop in target) return target[prop];
    if (prop === "createLinearGradient" || prop === "createRadialGradient") return () => gradient;
    if (prop === "measureText") return (s) => ({ width: String(s).length * 6 });
    if (prop === "getImageData") return (x, y, w, h) => ({ data: new Uint8ClampedArray(Math.max(4, w * h * 4)) });
    return () => {};
  },
  set(target, prop, value) { target[prop] = value; return true; },
});
class Element {
  constructor(id = "") {
    this.id = id; this.style = {}; this.dataset = {}; this.children = [];
    this.classList = { toggle() {}, add() {}, remove() {} };
    this.width = 1152; this.height = 648;
  }
  addEventListener() {}
  getContext() { return ctx; }
  getBoundingClientRect() { return { left: 0, top: 0, width: 1152, height: 648, right: 1152, bottom: 648 }; }
  appendChild(x) { this.children.push(x); return x; }
  remove() {}
  focus() {}
  click() { if (this.onclick) this.onclick({ stopPropagation() {}, preventDefault() {} }); }
}
const elements = new Map();
const document = {
  getElementById(id) {
    if (!elements.has(id)) {
      const element = new Element(id);
      if (id === "game") element.getContext = () => ctx;
      elements.set(id, element);
    }
    return elements.get(id);
  },
  createElement(tag) { const element = new Element(tag); element.getContext = () => ctx; return element; },
  querySelector() { return null; },
  body: new Element("body"),
};
class ImageFake {
  constructor() { this.width = 16; this.height = 16; this.complete = true; this.naturalWidth = 16; this.naturalHeight = 16; }
  set src(v) { this._src = v; queueMicrotask(() => { if (this.onload) this.onload(); }); }
  get src() { return this._src || ""; }
  addEventListener() {}
}
let survivalPlayGate = null;
class AudioFake {
  constructor(src = "") {
    this.src = src; this.volume = 1; this.paused = true; this.currentTime = 0;
    this.playbackRate = 1; this.readyState = 1; this.loop = false;
  }
  addEventListener() {}
  removeAttribute(name) { if (name === "src") this._src = ""; }
  play() {
    this.paused = false;
    if (survivalPlayGate && String(this.src).includes("bgm_survival")) {
      const gate = survivalPlayGate;
      survivalPlayGate = null;
      return gate.promise;
    }
    return Promise.resolve();
  }
  pause() { this.paused = true; }
  load() {}
}
const windowObject = {
  addEventListener() {}, removeEventListener() {}, prompt() { return null; },
  localStorage, navigator: {}, requestAnimationFrame() { return 0; }, cancelAnimationFrame() {},
};
const sandbox = {
  console, document, localStorage, Image: ImageFake, Audio: AudioFake, window: windowObject,
  navigator: { clipboard: null }, fetch: async () => ({ json: async () => ({ levels: [] }) }),
  requestAnimationFrame() { return 0; }, cancelAnimationFrame() {},
  setTimeout, clearTimeout, setInterval, clearInterval, queueMicrotask,
  Date, Math, JSON, Object, Array, String, Number, Boolean, Map, Set, Promise,
  Uint8Array, Uint8ClampedArray, Float32Array,
  AudioContext: class {}, webkitAudioContext: class {},
};
sandbox.globalThis = sandbox;
windowObject.window = windowObject;
windowObject.document = document;
windowObject.localStorage = localStorage;
windowObject.navigator = sandbox.navigator;
windowObject.requestAnimationFrame = sandbox.requestAnimationFrame;
vm.createContext(sandbox);
for (const file of ["web/gg_rules.js", "web/gg_ext.js"]) {
  vm.runInContext(fs.readFileSync(path.join(root, file), "utf8"), sandbox, { filename: file });
}
windowObject.GG_RULES = sandbox.GG_RULES;
let source = fs.readFileSync(path.join(root, "web/game.js"), "utf8");
const end = source.lastIndexOf("})();");
assert(end > 0);
source = source.slice(0, end) + `
  globalThis.__ggTest = {
    get gg() { return gg; },
    enter: enterGunsawGauntlet, start: startGGFight, update: updateGunsawGauntlet,
    materialize: materializeGGWave, hurt: hurtGGEnemy, damage: damageGGHero,
    key: handleGunsawGauntletKey, toggleGlory: toggleGGGloryKills,
    config: ggMakeRunConfig, music: () => ({ kind: currentBgm, rate: bgmEl ? bgmEl.playbackRate : 0, volume: bgmEl ? bgmEl.volume : 0 }),
    audio: () => bgmEl, playBgm: (...args) => playBgm(...args), applyMusic: (force = false) => ggApplyTimeMoneyMusic(force),
    musicVolume: ggTimeMoneyMusicVolume,
    clearKeys: () => ggKeys.clear(), freshStore: () => { gg.extStore = window.GG_RULES.emptyStore(); },
  };
` + source.slice(end);
// The test drives update() manually; do not start the asset/render loop.
source = source.replace(/  loadAllAssets\(\)\.then\(\(\) => \{[\s\S]*?\n  \}\);\n/, "");
vm.runInContext(source, sandbox, { filename: "web/game.js" });
const api = sandbox.__ggTest;
assert(api, "test API was not installed");

function startTimeMoney(seed) {
  const g = api.gg;
  g.phase = "setup"; g.setupSub = ""; g.timeMoney = true;
  g.endless = false; g.bossRush = false; g.dailyChallenge = false;
  g.runSeed = seed; g.seedSource = "custom"; g.arenaMode = "rift"; g.curArena = "rift";
  g.heroSkin = "1x"; g.hardMode = false;
  g.mods = { melee_only: false, one_shot: false, turbo: false, no_heal: true };
  api.key("Space");
  assert.strictEqual(g.phase, "fight");
  assert.strictEqual(g.timeMoneyTimer, 97);
  assert.strictEqual(api.config().mode, "time_money");
  assert.strictEqual(g.pendingSpawns.length, 3);
  assert.strictEqual(new Set(g.pendingSpawns.map((spawn) => spawn.id)).size, 3);
  g.waveDelayT = 0; api.materialize();
  g.invuln = 999; g.lastStandUsed = true; g.hitStop = 0; g.finSlowT = 0;
  for (const enemy of g.enemies) { enemy.atkCd = 999; enemy.stT = 999; }
  return g;
}

api.enter(false);
let g = api.gg;
api.key("KeyQ");
assert.strictEqual(g.timeMoney, true, "Q enables Time Money in setup");
api.key("KeyG");
assert.strictEqual(g.extStore.settings.glory_kills, false, "G disables glory kills independently");
api.key("KeyQ"); api.key("KeyG");
assert.strictEqual(g.timeMoney, false); assert.strictEqual(g.extStore.settings.glory_kills, true);

g = startTimeMoney("TIME-SEED");
assert.strictEqual(g.enemies.length, 3);
for (const enemy of g.enemies) {
  const expectedHp = 30 + enemy.sp.hp + (enemy.id === "baron" ? 2 : 0);
  assert.strictEqual(enemy.hp, expectedHp, "Time Money HP includes the species base HP");
  assert.strictEqual(enemy.maxHp, expectedHp, "Time Money max HP uses the same formula");
}
g.waveDelayT = 5;
const intermissionTimer = g.timeMoneyTimer;
api.update(0.1);
assert.strictEqual(g.timeMoneyTimer, intermissionTimer, "spawn/intermission overlay must preserve timer");
g.waveDelayT = 0;

const initialTimer = g.timeMoneyTimer;
api.update(0.25);
assert(g.timeMoneyTimer < initialTimer, "active timer must tick");
const afterTick = g.timeMoneyTimer;
api.hurt(g.enemies[0], 9999, false, true); g.hitStop = 0; g.finSlowT = 0;
api.update(0.1);
assert(g.timeMoneyTimer < afterTick, "kill must not reset timer");
assert.strictEqual(g.timeMoneyMusicStage, 2);
api.hurt(g.enemies[1], 9999, false, true); g.hitStop = 0; g.finSlowT = 0;
api.update(0.1);
assert.strictEqual(g.timeMoneyMusicStage, 1);

g.paused = true;
const pausedTimer = g.timeMoneyTimer;
api.update(1.0);
assert.strictEqual(g.timeMoneyTimer, pausedTimer, "pause must preserve timer");
g.paused = false; g.hitStop = 0.5;
const hitTimer = g.timeMoneyTimer;
api.update(0.1);
assert.strictEqual(g.timeMoneyTimer, hitTimer, "hit-stop must preserve timer");
g.hitStop = 0; g.finSlowT = 0.5;
const slowTimer = g.timeMoneyTimer;
api.update(0.1);
assert.strictEqual(g.timeMoneyTimer, slowTimer, "slow-motion must preserve timer");
g.finSlowT = 0;
api.hurt(g.enemies[2], 9999, false, true); g.hitStop = 0; g.finSlowT = 0;
api.update(0.02);
assert.strictEqual(g.phase, "time_money_result");
assert.strictEqual(g.timeMoneyOutcome, "clear");
assert.strictEqual(g.extStore.history.length, 1);

// The real final-kill path starts finSlowT; the next frame must not consume
// the continuous timer while that animation is active.
g = startTimeMoney("TIME-FINAL-SLOW");
g.enemies[0].dead = true;
g.enemies[1].dead = true;
api.hurt(g.enemies[2], 9999, false, true);
g.hitStop = 0;
assert(g.finSlowT > 0, "final kill must start slow-motion");
const finalSlowTimer = g.timeMoneyTimer;
api.update(0.1);
assert.strictEqual(g.timeMoneyTimer, finalSlowTimer, "final-kill slow-motion must preserve timer");
assert(g.finSlowT < 0.34, "slow-motion animation must still advance");
assert.strictEqual(g.phase, "time_money_result");
assert.strictEqual(g.timeMoneyOutcome, "clear");

g = startTimeMoney("TIME-TIMEOUT");
g.timeMoneyTimer = 0.05;
api.update(0.1);
assert.strictEqual(g.phase, "time_money_result");
assert.strictEqual(g.timeMoneyOutcome, "timeout");
assert.strictEqual(g.timeMoneyTimer, 0);

g = startTimeMoney("TIME-DEATH");
g.extStore.settings.glory_kills = false;
g.extStore.settings.music_volume = 0.4;
g.hp = 1; g.invuln = 0;
api.damage("baron", 5, 100);
assert.strictEqual(g.phase, "time_money_result");
assert.strictEqual(g.timeMoneyOutcome, "death");
api.toggleGlory();
assert.strictEqual(g.extStore.settings.glory_kills, true);
assert.strictEqual(g.extStore.settings.music_volume, 0.4, "existing settings must survive");

g = startTimeMoney("TIME-GK");
g.extStore.settings.glory_kills = true;
g.hp = 1; g.invuln = 0;
api.damage("baron", 5, 100);
assert.strictEqual(g.phase, "glory_kill");
const gloryTimer = g.timeMoneyTimer;
api.update(0.2);
assert.strictEqual(g.timeMoneyTimer, gloryTimer, "glory overlay must preserve timer");
g.gkT = 0.5; api.key("Space");
assert.strictEqual(g.phase, "time_money_result");
assert.strictEqual(g.timeMoneyOutcome, "death");
api.key("KeyR");
assert.strictEqual(g.phase, "fight");
assert.strictEqual(g.timeMoneyTimer, 97, "only an explicit restart resets the timer");

const flushAudio = async () => {
  await Promise.resolve(); await Promise.resolve(); await Promise.resolve();
};
function deferredPlay() {
  let resolve;
  const promise = new Promise((r) => { resolve = r; });
  return { promise, resolve };
}

async function audioRegression() {
  // A stale Survival play() promise must not change a track that replaced it.
  api.playBgm("gunsaw_boss", false);
  await flushAudio();
  const firstGate = deferredPlay();
  survivalPlayGate = firstGate;
  g = startTimeMoney("TIME-AUDIO-ASYNC");
  const staleAudio = api.audio();
  assert(staleAudio && String(staleAudio.src).includes("bgm_survival"));
  staleAudio.volume = 0.07;
  api.playBgm("gunsaw_boss", false);
  await flushAudio();
  firstGate.resolve();
  await flushAudio();
  assert.strictEqual(staleAudio.volume, 0.07, "stale async play must not restore volume");

  // Resolve a Survival play after the stage changed: the dynamic override must
  // use the new stage rather than the volume captured by the old request.
  api.playBgm("gunsaw_boss", false);
  await flushAudio();
  g.timeMoneyMusicStage = 3;
  const secondGate = deferredPlay();
  survivalPlayGate = secondGate;
  api.playBgm("survival", false, api.musicVolume);
  const pendingAudio = api.audio();
  assert(pendingAudio && String(pendingAudio.src).includes("bgm_survival"));
  g.timeMoneyMusicStage = 2;
  secondGate.resolve();
  await flushAudio();
  assert.strictEqual(pendingAudio.volume, 0.23, "async play must use current stage volume");

  g.enemies[0].dead = true;
  api.applyMusic();
  assert.strictEqual(api.music().volume, 0.23);
  assert.strictEqual(api.music().rate, 1.06);
  g.enemies[1].dead = true;
  api.applyMusic();
  assert.strictEqual(api.music().volume, 0.26);
  assert.strictEqual(api.music().rate, 1.12);

  // A generic fade is cancelled when Time Money applies its stage volume.
  api.playBgm("gunsaw_boss", false);
  await flushAudio();
  g.timeMoneyMusicStage = 2;
  api.playBgm("survival", true, api.musicVolume);
  await new Promise((resolve) => setTimeout(resolve, 100));
  g.timeMoneyMusicStage = 1;
  api.applyMusic();
  assert.strictEqual(api.music().volume, 0.26, "stage volume must be authoritative");
  await new Promise((resolve) => setTimeout(resolve, 800));
  assert.strictEqual(api.music().volume, 0.26, "old fade must not overwrite stage volume");
}

audioRegression().then(() => {
  console.log("JS_TIME_MONEY_TESTS=PASS");
  process.exit(0);
}).catch((error) => {
  console.error(error.stack || error);
  process.exit(1);
});
