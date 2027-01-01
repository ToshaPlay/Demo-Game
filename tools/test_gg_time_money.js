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
const centerBounce = rules.timeMoneyWallBouncePlan(24, 480);
assert(centerBounce.targetX > 480 && centerBounce.speed > 300 && centerBounce.vy < -390, "wall plan reaches beyond a center hero with an airborne arc");
const leftEdgeBounce = rules.timeMoneyWallBouncePlan(24, 936);
const rightEdgeBounce = rules.timeMoneyWallBouncePlan(936, 24);
assert(leftEdgeBounce.edgeCrossing && leftEdgeBounce.retreatDir === -1, "left-wall edge crossing retreats toward open arena");
assert(rightEdgeBounce.edgeCrossing && rightEdgeBounce.retreatDir === 1, "right-wall edge crossing retreats toward open arena");
assert.strictEqual(rules.buildWave("TEST-SEED", 1, "time_money", "rift").ids.join(","), "dune,shelly,voyager");
for (const stage of [3, 2, 1]) {
  const wav = fs.readFileSync(path.join(root, `Projekt/Assets/Audio/bgm_survival_${stage}.wav`));
  assert.strictEqual(wav.toString("ascii", 0, 4), "RIFF");
  assert.strictEqual(wav.readUInt16LE(20), 1, "Survival parts are PCM");
  assert.strictEqual(wav.readUInt16LE(22), 1, "Survival parts are mono");
  assert.strictEqual(wav.readUInt32LE(24), 22050);
  assert.strictEqual(wav.readUInt32LE(40), 98 * 22050 * 2, `part ${stage} has identical frame count`);
}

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
    this.playbackRate = 1; this.readyState = 1; this.loop = false; this.playCount = 0;
  }
  addEventListener() {}
  removeAttribute(name) { if (name === "src") this._src = ""; }
  play() {
    this.playCount += 1;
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
for (const file of ["web/gg_time_money_lines.js", "web/gg_lines.js", "web/gg_rules.js", "web/gg_ext.js"]) {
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
    config: ggMakeRunConfig,
    music: () => {
      const active = timeMoneyLayersPlaying() ? timeMoneyLayerEls[3 - ((gg && gg.timeMoneyMusicStage) || 3)] : bgmEl;
      return { kind: currentBgm, rate: active ? active.playbackRate : 0, volume: active ? active.volume : 0, paused: active ? active.paused : true };
    },
    layers: () => timeMoneyLayersPlaying() ? timeMoneyLayerEls.map((a) => ({ src: a.src, volume: a.volume, rate: a.playbackRate, paused: a.paused, loop: a.loop, currentTime: a.currentTime, playCount: a.playCount, element: a })) : [],
    audio: () => bgmEl, playBgm: (...args) => playBgm(...args), applyMusic: (force = false) => ggApplyTimeMoneyMusic(force),
    mute: toggleMute, musicVolume: ggTimeMoneyMusicVolume,
    say: (enemy, kind, force = true) => ggEnemySay(enemy, kind, force),
    sayAt: (x, y, sid, col, kind) => ggSpawnBubbleAt(x, y, sid, col, kind),
    triggerWall: (enemy) => ggTriggerTimeMoneyWallBounce(enemy),
    lastStand: () => triggerGGLastStand(), finishLastStand: () => finishGGLastStand(),
    timeMoneyLines: () => GG_TIME_MONEY_LINES, battleLines: () => GG_BATTLE_LINES,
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

const modeLines = api.timeMoneyLines();
const battleLines = api.battleLines();
const ordinaryTexts = new Set();
for (const pack of Object.values(battleLines)) {
  for (const lines of Object.values(pack)) for (const line of lines) ordinaryTexts.add(line);
}
assert.strictEqual(Object.keys(modeLines).length, 15, "all species have a Time Money-only pool");
for (const [sid, pack] of Object.entries(modeLines)) {
  for (const kind of ["spawn", "attack", "dodge", "hurt", "death", "wall_bounce", "blackout", "blood_rain", "low_grav", "storm", "gold_rush"]) {
    assert(pack[kind] && pack[kind].length > 0, `${sid} has a mode-only ${kind} line`);
    for (const line of pack[kind]) assert(!ordinaryTexts.has(line), `${sid}/${kind} never reuses an ordinary battle line`);
  }
}
const eventSpeaker = g.enemies[0];
const eventLines = modeLines[eventSpeaker.id][g.waveEvent];
assert(g.speechBubbles.some((bubble) => eventLines.includes(bubble.txt)), "spawning reacts to the active Time Money event");
g.speechBubbles.length = 0;
api.say(eventSpeaker, "attack", true);
assert(modeLines[eventSpeaker.id].attack.includes(g.speechBubbles.at(-1).txt), "attack dialogue uses the Time Money pool");
api.sayAt(100, 100, eventSpeaker.id, eventSpeaker.sp.color, "overkill");
assert(modeLines[eventSpeaker.id].overkill.includes(g.speechBubbles.at(-1).txt), "delayed dialogue uses the Time Money pool");

g.waveDelayT = 5;
const intermissionTimer = g.timeMoneyTimer;
api.update(0.1);
assert.strictEqual(g.timeMoneyTimer, intermissionTimer, "spawn/intermission overlay must preserve timer");
g.waveDelayT = 0;

const initialTimer = g.timeMoneyTimer;
api.update(0.25);
assert(g.timeMoneyTimer < initialTimer, "active timer must tick");
const afterTick = g.timeMoneyTimer;
api.hurt(g.enemies[0], 9999, false, true);
assert.strictEqual(g.timeMoneyMusicStage, 2, "kill switches music before hit-stop");
assert.strictEqual(api.layers().map((layer) => layer.volume).join(","), "0,0.2,0");
g.hitStop = 0; g.finSlowT = 0;
api.update(0.1);
assert(g.timeMoneyTimer < afterTick, "kill must not reset timer");
api.hurt(g.enemies[1], 9999, false, true);
assert.strictEqual(g.timeMoneyMusicStage, 1, "second kill switches music before hit-stop");
assert.strictEqual(api.layers().map((layer) => layer.volume).join(","), "0,0,0.2");
g.hitStop = 0; g.finSlowT = 0;
api.update(0.1);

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

g = startTimeMoney("TIME-WALL");
const wallEnemy = g.enemies[0];
g.px = 100; g.py = 258; g.vx = 0; g.vy = 0;
wallEnemy.x = 24; wallEnemy.y = 260; wallEnemy.vx = -200; wallEnemy.vy = 0;
wallEnemy.stT = 0; wallEnemy.atkCd = 999; wallEnemy.state = "move"; wallEnemy.grounded = true;
wallEnemy.wallBounceT = 0; wallEnemy.wallBounceCd = 0;
g.speechBubbles.length = 0;
api.update(0.016);
assert(wallEnemy.wallBounceT > 0, "crossing the left wall starts a wall bounce");
assert(wallEnemy.vy < 0, "wall bounce starts an immediate upward jump");
assert(wallEnemy.vx > 0, "left-wall bounce moves inward over the hero");
assert(g.speechBubbles.some((bubble) => modeLines[wallEnemy.id].wall_bounce.includes(bubble.txt)), "wall bounce uses its exclusive reaction");

function exerciseWallBounce(seed, side, heroX = 480) {
  const round = startTimeMoney(seed);
  round.px = heroX; round.py = 258; round.vx = 0; round.vy = 0;
  round.invuln = 999; round.hp = 20; round.projs = [];
  for (const enemy of round.enemies) {
    enemy.atkCd = 999; enemy.stT = 999; enemy.jumpCd = 999; enemy.dodgeCd = 999;
  }
  for (let i = 1; i < round.enemies.length; i++) {
    const other = round.enemies[i];
    other.freezeT = 999; other.x = side === "left" ? 850 + i * 20 : 100 - i * 20;
    other.vx = 0; other.vy = 0;
  }
  const enemy = round.enemies[0];
  const left = side === "left";
  enemy.x = left ? 23.9 : 936.1; enemy.y = 260;
  enemy.vx = left ? -200 : 200; enemy.vy = 0;
  enemy.state = "move"; enemy.stT = 0; enemy.grounded = true;
  enemy.wallBounceT = 0; enemy.wallBounceCd = 0; enemy.wallBounceCrossed = false;
  let crossed = null;
  let retreated = false;
  for (let frame = 0; frame < 260; frame++) {
    round.hitStop = 0; round.finSlowT = 0; round.paused = false;
    api.update(1 / 60);
    if (enemy.wallBounceCrossed && !crossed) {
      crossed = { x: enemy.x, y: enemy.y, vx: enemy.vx, vy: enemy.vy };
    }
    if (crossed && enemy.wallBounceT > 0 && Math.sign(enemy.vx) === enemy.wallBounceRetreatDir) retreated = true;
    if (crossed && enemy.wallBounceT <= 0) break;
  }
  assert(crossed, `${side} wall bounce crosses the hero`);
  assert(crossed.y < 220, `${side} wall bounce is airborne over the hero`);
  assert(retreated, `${side} wall bounce enters a retreat phase after crossing`);
}

for (const heroX of [18, 24, 100, 480, 900, 936, 942]) {
  exerciseWallBounce(`TIME-WALL-LEFT-${heroX}`, "left", heroX);
  exerciseWallBounce(`TIME-WALL-RIGHT-${heroX}`, "right", heroX);
}

// An attack may fire on the impact frame, but it must not cancel the jump.
g = startTimeMoney("TIME-WALL-ATTACK");
const attackingWallEnemy = g.enemies[0];
g.px = 480; g.py = 258; g.vx = 0; g.vy = 0; g.invuln = 999;
attackingWallEnemy.x = 24; attackingWallEnemy.y = 260;
attackingWallEnemy.vx = -100; attackingWallEnemy.vy = 0;
attackingWallEnemy.state = "move"; attackingWallEnemy.stT = 0;
attackingWallEnemy.atkCd = 0; attackingWallEnemy.glitchT = 0;
attackingWallEnemy.wallBounceT = 0; attackingWallEnemy.wallBounceCd = 0;
api.update(1 / 60);
assert(attackingWallEnemy.atkCd > 0, "wall impact does not disable enemy attacks");
assert(attackingWallEnemy.wallBounceT > 0 && attackingWallEnemy.vy < 0, "attack does not cancel the wall jump");

// Pause and low-HP frames must reset a stale rate even when their early-return
// paths do not call the normal stage mixer.
g = startTimeMoney("TIME-MUSIC-GUARDS");
const guardAudio = api.audio();
guardAudio.playbackRate = 1.5;
g.paused = true;
api.update(0.1);
assert.strictEqual(api.music().rate, 1.0, "pause resets a stale playback rate");
g.paused = false;
guardAudio.playbackRate = 1.5;
g.hp = 1; g.hpDisp = 1; g.traumaA = 1;
api.update(0.1);
assert.strictEqual(api.music().rate, 1.0, "low HP never warps Time Money BGM");
assert.strictEqual(api.music().kind, "survival");

// Last Stand keeps the same Survival track in Time Money; ordinary modes keep
// their original Last Stand track switch.
g = startTimeMoney("TIME-MUSIC-LAST-STAND");
g.heroSkin = "crow"; g.lastStandUsed = false; g.hp = 1; g.invuln = 0;
api.damage("baron", 5, 100);
assert.strictEqual(g.phase, "last_stand");
assert.strictEqual(api.music().kind, "survival", "Last Stand does not replace Time Money music");
g.lastStandT = 0.81;
api.update(0.02);
assert.strictEqual(g.phase, "last_stand");
assert.strictEqual(api.music().kind, "survival", "Last Stand transition keeps Survival");
api.finishLastStand();
assert.strictEqual(g.phase, "fight");
assert.strictEqual(api.music().kind, "survival", "return from Last Stand keeps Survival");
assert.strictEqual(api.music().rate, 1.0);

const flushAudio = async () => {
  await Promise.resolve(); await Promise.resolve(); await Promise.resolve();
};
function deferredPlay() {
  let resolve;
  const promise = new Promise((r) => { resolve = r; });
  return { promise, resolve };
}

async function audioRegression() {
  api.playBgm("gunsaw_boss", false);
  await flushAudio();
  g = startTimeMoney("TIME-AUDIO-LAYERS");
  let layers = api.layers();
  assert.strictEqual(layers.length, 3, "Time Money starts three simultaneous parts");
  assert.strictEqual(layers.map((layer) => layer.volume).join(","), "0.2,0,0");
  assert(layers.every((layer) => String(layer.src).includes("bgm_survival_") && layer.loop && !layer.paused && layer.rate === 1.0));
  const elements = layers.map((layer) => layer.element);
  const playCounts = layers.map((layer) => layer.playCount);
  for (const element of elements) element.currentTime = 12.5;

  g.enemies[0].dead = true;
  api.applyMusic();
  layers = api.layers();
  assert.strictEqual(g.timeMoneyMusicStage, 2);
  assert.strictEqual(layers.map((layer) => layer.volume).join(","), "0,0.2,0");
  assert(layers.every((layer, index) => layer.element === elements[index] && layer.playCount === playCounts[index] && layer.currentTime === 12.5 && layer.rate === 1.0), "3→2 only changes gain, never playback");

  g.enemies[1].dead = true;
  api.applyMusic();
  layers = api.layers();
  assert.strictEqual(g.timeMoneyMusicStage, 1);
  assert.strictEqual(layers.map((layer) => layer.volume).join(","), "0,0,0.2");
  assert(layers.every((layer, index) => layer.element === elements[index] && layer.playCount === playCounts[index] && layer.currentTime === 12.5 && layer.rate === 1.0), "2→1 only changes gain, never playback");

  // A stale play() promise from an old round cannot restore audio after the
  // group has been replaced by another BGM.
  api.playBgm("gunsaw_boss", false);
  await flushAudio();
  const firstGate = deferredPlay();
  survivalPlayGate = firstGate;
  g = startTimeMoney("TIME-AUDIO-ASYNC");
  const staleAudio = api.audio();
  assert(staleAudio && String(staleAudio.src).includes("bgm_survival"));
  staleAudio.volume = 0.07;
  api.playBgm("gunsaw_boss", false);
  firstGate.resolve();
  await flushAudio();
  assert.strictEqual(staleAudio.volume, 0, "stale async play must not restore volume");
  assert.strictEqual(staleAudio.paused, true);

  // Ordinary Survival still uses its original single-track asset. Applying
  // Time Money afterwards acquires the three-part group without a fade.
  api.playBgm("survival", false);
  await flushAudio();
  assert.strictEqual(api.layers().length, 0);
  assert(String(api.audio().src).includes("bgm_survival.mp3"));
  g.enemies[0].dead = true;
  g.timeMoneyMusicStage = 2;
  api.applyMusic();
  await flushAudio();
  assert.strictEqual(api.layers().length, 3);
  assert.strictEqual(api.layers().map((layer) => layer.volume).join(","), "0,0.2,0");

  for (const layer of api.layers()) layer.element.playbackRate = 1.5;
  g.paused = true;
  api.applyMusic();
  assert(api.layers().every((layer) => layer.rate === 1.0), "pause guards every part's playback rate");
  g.paused = false;

  // A round started while muted keeps Time Money selected and acquires the
  // layered group on unmute instead of starting the legacy single track.
  api.playBgm("gunsaw_boss", false);
  await flushAudio();
  api.mute();
  g = startTimeMoney("TIME-AUDIO-MUTED-START");
  assert.strictEqual(api.music().kind, "survival");
  assert.strictEqual(api.layers().length, 0, "muted start does not play audio elements");
  api.mute();
  await flushAudio();
  assert.strictEqual(api.layers().length, 3, "unmute restores all three Time Money parts");
  assert(api.layers().every((layer) => !layer.paused && layer.rate === 1.0));
}

audioRegression().then(() => {
  console.log("JS_TIME_MONEY_TESTS=PASS");
  process.exit(0);
}).catch((error) => {
  console.error(error.stack || error);
  process.exit(1);
});
