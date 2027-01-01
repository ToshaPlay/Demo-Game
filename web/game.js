/* Апельсиновый Прыжок — HTML5 Canvas mirror sharing Projekt/ assets & levels.json (v2) */
(() => {
  "use strict";

  const VIEW_W = 1152;
  const VIEW_H = 648;
  const ZOOM = 2;
  const CAM_W = VIEW_W / ZOOM; // 576
  const CAM_H = VIEW_H / ZOOM; // 324
  const TILE = 16;

  // Physics constants (exact match with Projekt/Player/Hero.gd)
  const BASE_SPEED = 152;
  const GROUND_ACCEL = 1450;
  const GROUND_DECEL = 1650;
  const AIR_ACCEL = 980;
  const AIR_DECEL = 420;
  const JUMP_VEL = -288;
  const DOUBLE_JUMP_VEL = -268;
  const SPRING_VEL = -435;
  const STOMP_BOUNCE = -250;
  const STOMP_BOUNCE_HIGH = -315;
  const GRAVITY = 820;
  const MAX_FALL = 520;
  const COYOTE_TIME = 0.11;
  const JUMP_BUFFER = 0.12;

  const MAX_HEALTH = 3;
  const START_LIVES = 3;
  const MAX_LIVES = 9;
  const TOTAL_GAME_ORANGES = 210;

  const LEVEL_STORY = {
    1: { story: "Следы взломанной Печати Гансо ведут\nчерез заросшие руины Цитруса...", foe: "knight_red_idle", bg: "#173422" },
    2: { story: "Под землёй гудит маяк Разлома.\nНайди ключ и прорвись сквозь стражу!", foe: "knight_axe_idle", bg: "#132438" },
    3: { story: "В древних свитках хранится истина:\nКапитан выпустил виды Гансо не один...", foe: "bat_0", bg: "#291a38" },
    4: { story: "Капитан ждёт на вершине, чтобы скрыть\nсвою ошибку. Верни Великий Апельсин!", foe: "boss_idle", bg: "#38121a" },
    5: { story: "За стенами Цитадели — лагерь Разлома.\nExperiment, Albino, Orange, Milky и Leapy!", foe: "gunsaw_experiment", bg: "#3a2614" },
    6: { story: "Крио-пули Roza, невидимка Voyager и\nхваталка Crystal стерегут второй ключ!", foe: "gunsaw_roza", bg: "#122a3a" },
    7: { story: "Baron, Velvet, Icke, Shelly и Dune!\nПозади них — дверь в Последний Рубеж.", foe: "gunsaw_baron", bg: "#381218" },
  };

  const OPENING_LINES = [
    "ХРОНИКИ ЦИТРУСА...\nРыцарь-Капитан похитил Великий Апельсин,\nчтобы взломать древнюю Печать Гансо.",
    "Печать рухнула. Вспыхнул РАЗЛОМ.\nПятнадцать опасных видов хлынули в наш мир!",
    "210 золотых плодов разорвало по семи секторам —\nот заросших руин до Цитадели Барона.",
    "Собери осколки света, закрой Разлом\nи выстои в ПОСЛЕДНЕМ РУБЕЖЕ!",
  ];

  const BOSS_DEFEAT_LINES = [
    "РЫЦАРЬ-КАПИТАН:\n«Глупец! Я не украл Апельсин — я пытался УДЕРЖАТЬ Печать!»",
    "РЫЦАРЬ-КАПИТАН:\n«Теперь Разлом Гансо открыт... и Барон идёт за тобой!»",
  ];

  const EXE_INTRO_LINES = [
    "???:\n«Привет... Ты не должен был идти налево.»",
    "SONIC.EXE:\n«Хочешь поиграть? Здесь правила диктую Я!»",
    "ПОДСКАЗКА:\n«Атаковать можно ТОЛЬКО когда он смеётся!»",
  ];
  const EXE_MAX_HP = 6;
  let exeIntro = { t: 0, lineIdx: 0, charPos: 0, hold: 0, flash: 0, reveal: false };
  let exeOutroT = 0;
  let exeSecretT = 0;
  let exeFailT = 0;
  let exeArena = null;

  const canvas = document.getElementById("game");
  const ctx = canvas.getContext("2d");
  ctx.imageSmoothingEnabled = false;

  // UI elements
  const $ = (id) => document.getElementById(id);
  const hudEl = $("hud");
  const hudHearts = $("hudHearts");
  const hudLives = $("hudLives");
  const hudOranges = $("hudOranges");
  const hudKeyWrap = $("hudKeyWrap");
  const hudKeys = $("hudKeys");
  const hudBuffs = $("hudBuffs");
  const hudScore = $("hudScore");
  const hudTime = $("hudTime");
  const btnHudMute = $("btnHudMute");
  const bannerEl = $("banner");
  const bannerTitle = $("bannerTitle");
  const bannerSub = $("bannerSub");
  const bossBar = $("bossBar");
  const bossName = $("bossName");
  const bossFill = $("bossFill");
  const touchControls = $("touchControls");
  const continueTimerEl = $("continueTimer");
  const wellDoneVideo = $("wellDoneVideo");

  const overlays = {
    opening: $("openingOverlay"),
    menu: $("menuOverlay"),
    levels: $("levelOverlay"),
    levelIntro: $("levelIntroOverlay"),
    pause: $("pauseOverlay"),
    win: $("winOverlay"),
    bossDefeat: $("bossDefeatOverlay"),
    continue: $("continueOverlay"),
    gameover: $("gameOverOverlay"),
    welldone: $("wellDoneOverlay"),
    ending: $("endingOverlay"),
    victory: $("victoryOverlay"),
    devRoom: $("devRoomOverlay"),
    devConfirm: $("devConfirmOverlay"),
    devDebug: $("devDebugOverlay"),
    spriteTest: $("spriteTestOverlay"),
    exeIntro: $("exeIntroOverlay"),
    exeArena: $("exeArenaOverlay"),
    exeOutro: $("exeOutroOverlay"),
    exeSecret: $("exeSecretOverlay"),
    exeGameOver: $("exeGameOverOverlay"),
  };

  function showOverlay(name) {
    Object.entries(overlays).forEach(([k, el]) => {
      el.classList.toggle("show", k === name);
    });
  }

  // Persistence
  const SAVE_KEY = "orange_quest_save_v3";
  let save = {
    unlocked: 1,
    stars: { 1: 0, 2: 0, 3: 0, 4: 0 },
    bestScores: { 1: 0, 2: 0, 3: 0, 4: 0 },
    bestOranges: { 1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0 },
    endings: { normal: false, good: false, true: false },
    secretExe: false,
  };
  try {
    const raw = localStorage.getItem(SAVE_KEY) || localStorage.getItem("orange_quest_save_v2") || localStorage.getItem("orange_quest_save_v1");
    if (raw) {
      const parsed = JSON.parse(raw);
      save.unlocked = Math.max(1, parsed.unlocked || 1);
      save.stars = { 1: 0, 2: 0, 3: 0, 4: 0, ...(parsed.stars || {}) };
      save.bestScores = { 1: 0, 2: 0, 3: 0, 4: 0, ...(parsed.bestScores || {}) };
      save.bestOranges = { 1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0, ...(parsed.bestOranges || {}) };
      save.endings = { normal: false, good: false, true: false, ...(parsed.endings || {}) };
      save.secretExe = Boolean(parsed.secretExe);
      save.secretExeHard = Boolean(parsed.secretExeHard);
    }
  } catch (_) {}

  function persistSave() {
    try { localStorage.setItem(SAVE_KEY, JSON.stringify(save)); } catch (_) {}
  }

  function totalStars() {
    return Object.values(save.stars).reduce((a, b) => a + (b || 0), 0);
  }

  function totalBestOranges() {
    return Object.values(save.bestOranges || {}).reduce((a, v) => a + (Number(v) || 0), 0);
  }

  function totalEndingsUnlocked() {
    return Object.values(save.endings).filter(Boolean).length;
  }

  // Audio loader using exact synthesized Projekt/Assets/Audio/*.wav files
  const SFX_NAMES = [
    "jump", "double_jump", "coin", "stomp", "hurt", "spring",
    "checkpoint", "key", "unlock", "crumble", "click",
    "boss_hit", "boss_defeat", "level_clear", "game_over", "victory",
    "powerup", "shield_break", "one_up",
    "death_fall", "death_spikes", "death_enemy", "life_lost",
    "tick", "continue_yes", "lamp_off",
    "text_blip", "lightning", "boss_laugh", "intro_sting",
    "exe_teleport", "exe_deflect", "exe_hit", "exe_static", "dropkick", "orange_drop", "taunt",
    "parry", "shockwave", "glory_kill", "neck_snap", "tx_screech",
    "bee_buzz", "bee_sting", "bee_honk",
    "sfx_1x_mass", "sfx_1x_entangle", "sfx_1x_eye", "sfx_1x_summon",
  ];
  const sfxBuffers = {};
  let audioCtx = null;
  let muted = false;
  let bgmEl = null;
  let currentBgm = "";
  // Time Money uses three sample-aligned Survival parts. They all play from
  // the same round position; only one element is audible at a time. Keeping
  // the elements alive (rather than calling play() on a stage change) is what
  // prevents a restart or a gap when an enemy dies.
  const TIME_MONEY_LAYER_URLS = {
    3: "./projekt/Assets/Audio/bgm_survival_3.wav",
    2: "./projekt/Assets/Audio/bgm_survival_2.wav",
    1: "./projekt/Assets/Audio/bgm_survival_1.wav",
  };
  let timeMoneyLayerEls = [];
  let timeMoneyLayerActive = false;
  let timeMoneyLayerStage = 3;
  let timeMoneyLayerToken = 0;

  function unlockAudio() {
    if (!audioCtx && (window.AudioContext || window.webkitAudioContext)) {
      audioCtx = new (window.AudioContext || window.webkitAudioContext)();
      SFX_NAMES.forEach(async (n) => {
        try {
          const res = await fetch(`./projekt/Assets/Audio/${n}.wav`);
          const arr = await res.arrayBuffer();
          sfxBuffers[n] = await audioCtx.decodeAudioData(arr);
        } catch (_) {}
      });
      // User-supplied quieter MP3 laugh for Sonic.exe Remake!
      (async () => {
        try {
          const res = await fetch("./projekt/Assets/Audio/exe_laugh.mp3");
          const arr = await res.arrayBuffer();
          sfxBuffers.exe_laugh = await audioCtx.decodeAudioData(arr);
        } catch (_) {}
      })();
    }
    if (audioCtx && audioCtx.state === "suspended") {
      audioCtx.resume().catch(() => {});
    }
    if (currentBgm && !muted) {
      if (currentBgm === "survival" && timeMoneyLayersPlaying()) resumeTimeMoneyLayers();
      else if (!bgmEl || bgmEl.paused) playBgm(currentBgm);
    }
    preloadExeBgms();
  }

  function playSfx(name, rate = 1.0, vol = null) {
    if (muted) return;
    const finalVol = vol !== null ? vol : (name === "exe_laugh" ? 0.24 : 0.68);
    if (!audioCtx || !sfxBuffers[name]) {
      if (name === "exe_laugh") {
        try {
          const la = new Audio("./projekt/Assets/Audio/exe_laugh.mp3");
          la.volume = finalVol;
          la.play().catch(() => {});
        } catch (_) {}
      }
      return;
    }
    try {
      const src = audioCtx.createBufferSource();
      src.buffer = sfxBuffers[name];
      src.playbackRate.value = rate;
      const gain = audioCtx.createGain();
      gain.gain.value = finalVol;
      src.connect(gain);
      gain.connect(audioCtx.destination);
      src.start();
    } catch (_) {}
  }

  const MP3_BGMS = new Set(["exe_chase", "exe_choke", "exe_last_life", "gunsaw_boss", "gg_tough", "gg_last_stand", "gg_make_it_count", "gg_finale", "gg_good_ending", "gg_bad_ending", "gg_nut_main", "gg_nut_low", "gg_1x_main", "survival"]);
  const NON_LOOP_BGMS = new Set(["gg_good_ending", "gg_bad_ending"]);
  const BGM_OFFSETS = { exe_last_life: 25 };
  const BGM_LOOP_POINTS = { gg_1x_main: 36 };
  const BGM_VOLUMES = {
    continue: 0.24,       // ~70% of prior 0.34
    exe_chase: 0.11,      // MP3s are mastered ~10 dB louder than WAVs -> leveled so no sudden jump
    exe_choke: 0.11,
    exe_last_life: 0.10,
    gunsaw_boss: 0.11,
    survival: 0.13,
    gg_tough: 0.11,
    gg_last_stand: 0.12,
    gg_make_it_count: 0.12,
    gg_finale: 0.11,
    gg_good_ending: 0.13,
    gg_bad_ending: 0.13,
    gg_nut_main: 0.12,
    gg_nut_low: 0.12,
    gg_1x_main: 0.12,
  };
  let bgmFadeTimer = null;

  function clearBgmFade() {
    if (bgmFadeTimer !== null) {
      clearInterval(bgmFadeTimer);
      bgmFadeTimer = null;
    }
  }

  function startBgmFade(a, targetVol, durMs = 850) {
    clearBgmFade();
    const steps = 20;
    const stepMs = Math.max(16, Math.round(durMs / steps));
    let n = 0;
    a.volume = 0;
    bgmFadeTimer = setInterval(() => {
      if (bgmEl !== a || muted) {
        clearBgmFade();
        return;
      }
      n += 1;
      const t = Math.min(1, n / steps);
      // Smooth ease-out curve to avoid abrupt jump in loudness
      a.volume = Math.max(0, Math.min(1, targetVol * (1 - (1 - t) * (1 - t))));
      if (t >= 1) clearBgmFade();
    }, stepMs);
  }

  // Preload & pre-seek Sonic.exe MP3s so Last Life (0:25) starts with ZERO network/metadata lag!
  const bgmCache = {};
  function preloadExeBgms() {
    for (const kind of ["exe_chase", "exe_choke", "exe_last_life"]) {
      if (bgmCache[kind]) continue;
      const startOff = BGM_OFFSETS[kind] || 0;
      const a = new Audio(`./projekt/Assets/Audio/bgm_${kind}.mp3`);
      a.preload = "auto";
      a.volume = 0;
      a.loop = startOff <= 0;
      if (startOff > 0) {
        const prime = () => {
          try { if (a.currentTime < startOff - 0.5) a.currentTime = startOff; } catch (_) {}
        };
        if (a.readyState >= 1) prime();
        else a.addEventListener("loadedmetadata", prime, { once: true });
        a.addEventListener("ended", () => {
          if (bgmEl !== a || currentBgm !== kind || muted) return;
          try { a.currentTime = startOff; } catch (_) {}
          a.play().then(() => {
            if (bgmEl === a && !muted) startBgmFade(a, BGM_VOLUMES[kind] || 0.10, 220);
          }).catch(() => {});
        });
      }
      a.load();
      bgmCache[kind] = a;
    }
  }

  function timeMoneyLayersPlaying() {
    return timeMoneyLayerActive && timeMoneyLayerEls.length === 3;
  }

  function setTimeMoneyLayerVolumes(stage, volume) {
    timeMoneyLayerStage = stage;
    const audibleIndex = 3 - stage; // stage 3/2/1 -> elements 0/1/2
    timeMoneyLayerEls.forEach((a, index) => {
      try {
        a.volume = index === audibleIndex ? Math.max(0, Math.min(1, volume)) : 0;
        a.playbackRate = 1.0;
        if ("preservesPitch" in a) a.preservesPitch = true;
      } catch (_) {}
    });
  }

  function syncTimeMoneyLayerClocks(elements) {
    if (!elements || elements.length !== 3 || elements !== timeMoneyLayerEls) return;
    // Media elements can start a few frames apart while their WAVs load. Align
    // once after playback begins; stage changes must never seek these clocks.
    // Keep the audible element's clock untouched and move only the other parts.
    const reference = elements[3 - timeMoneyLayerStage] || elements[0];
    const position = Number(reference.currentTime) || 0;
    for (const a of elements) {
      if (a === reference || a.paused || Math.abs((Number(a.currentTime) || 0) - position) <= 0.005) continue;
      try { a.currentTime = position; } catch (_) {}
    }
  }

  function resumeTimeMoneyLayers() {
    if (!timeMoneyLayersPlaying() || muted) return;
    const elements = timeMoneyLayerEls;
    const stage = timeMoneyLayerStage;
    const pending = [];
    for (const a of elements) {
      if (!a.paused) continue;
      try {
        const promise = a.play();
        if (promise && promise.then) pending.push(Promise.resolve(promise).catch(() => {}));
      } catch (_) {}
    }
    if (pending.length) {
      Promise.all(pending).then(() => {
        if (!muted && elements === timeMoneyLayerEls && stage === timeMoneyLayerStage) syncTimeMoneyLayerClocks(elements);
      });
    }
  }

  function stopTimeMoneyLayers() {
    timeMoneyLayerToken += 1;
    const old = timeMoneyLayerEls.slice();
    timeMoneyLayerEls = [];
    timeMoneyLayerActive = false;
    for (const a of old) {
      try {
        a.pause();
        a.playbackRate = 1.0;
        a.volume = 0;
      } catch (_) {}
      try {
        a.removeAttribute("src");
        a.load();
      } catch (_) {}
    }
    if (bgmEl && old.includes(bgmEl)) bgmEl = null;
  }

  function playTimeMoneyBgm(position = 0, stage = 3) {
    ggForceTimeMoneyMusicRate();
    currentBgm = "survival";
    destroyBgmEl();
    if (muted) return;
    const token = ++timeMoneyLayerToken;
    const startPosition = Math.max(0, Number(position) || 0);
    const els = [3, 2, 1].map((stage) => {
      const a = new Audio(TIME_MONEY_LAYER_URLS[stage]);
      a.preload = "auto";
      a.loop = true;
      a.volume = 0;
      a.playbackRate = 1.0;
      if ("preservesPitch" in a) a.preservesPitch = true;
      return a;
    });
    timeMoneyLayerEls = els;
    timeMoneyLayerActive = true;
    timeMoneyLayerStage = stage;
    bgmEl = els[0];
    const begin = () => {
      if (token !== timeMoneyLayerToken || !timeMoneyLayersPlaying() || muted) return;
      setTimeMoneyLayerVolumes(timeMoneyLayerStage, ggTimeMoneyMusicVolume(timeMoneyLayerStage));
      const stage = timeMoneyLayerStage;
      // All three play() calls are made together. The WAV parts have identical
      // frame counts and loop points; align any loader-induced offset once.
      const pending = [];
      for (const a of els) {
        try {
          const promise = a.play();
          if (promise && promise.then) pending.push(Promise.resolve(promise).catch(() => {}));
        } catch (_) {}
      }
      if (pending.length) {
        Promise.all(pending).then(() => {
          if (token === timeMoneyLayerToken && els === timeMoneyLayerEls && !muted && stage === timeMoneyLayerStage) {
            syncTimeMoneyLayerClocks(els);
          }
        });
      }
    };
    if (startPosition <= 0) {
      begin();
    } else {
      // This path is only for restoring a round after another BGM was active.
      // Wait for metadata before starting, then seek every part to the same
      // position; ordinary stage changes never enter this path.
      let remaining = els.length;
      const ready = () => {
        remaining -= 1;
        if (remaining === 0) begin();
      };
      for (const a of els) {
        const onReady = () => {
          if (token !== timeMoneyLayerToken) return;
          try { a.currentTime = startPosition; } catch (_) {}
          ready();
        };
        if (a.readyState >= 1) onReady();
        else {
          a.addEventListener("loadedmetadata", onReady, { once: true });
          a.addEventListener("error", ready, { once: true });
        }
      }
    }
  }

  function destroyBgmEl() {
    clearBgmFade();
    stopTimeMoneyLayers();
    if (bgmEl) {
      const old = bgmEl;
      const cached = Object.values(bgmCache).includes(old);
      bgmEl = null;
      try {
        old.pause();
        old.playbackRate = 1.0;
        if (!cached) {
          old.onended = null;
          old.removeAttribute("src");
          old.load();
        } else {
          old.volume = 0;
        }
      } catch (_) {}
    }
  }

  function playBgm(kind, fade = true, volumeOverride = null) {
    // Guard before the early return as well as before every asynchronous play.
    ggForceTimeMoneyMusicRate();
    const layersActive = kind === "survival" && timeMoneyLayersPlaying();
    if (currentBgm === kind && bgmEl && !bgmEl.paused && !muted && !layersActive) return;
    currentBgm = kind;
    destroyBgmEl();
    if (muted || !kind) return;
    const ext = MP3_BGMS.has(kind) ? "mp3" : "wav";
    const startOff = BGM_OFFSETS[kind] || 0;
    const loopPt = BGM_LOOP_POINTS[kind] || 0;
    // A function override is resolved when playback actually starts. This keeps
    // a delayed play() promise from restoring an old Time Money music stage.
    const targetVol = volumeOverride !== null ? volumeOverride : (BGM_VOLUMES[kind] !== undefined ? BGM_VOLUMES[kind] : 0.20);
    const isLastLife = kind === "exe_last_life";
    const fadeMs = isLastLife ? 160 : 720;
    const applyBgmVolume = (a, target, duration) => {
      ggForceTimeMoneyMusicRate();
      const resolvedTarget = typeof target === "function" ? target() : target;
      if (!fade) { clearBgmFade(); a.volume = resolvedTarget; return; }
      startBgmFade(a, resolvedTarget, duration);
    };

    if (bgmCache[kind]) {
      const a = bgmCache[kind];
      a.volume = 0;
      bgmEl = a;
      ggForceTimeMoneyMusicRate();
      if (startOff > 0) {
        if (a.readyState >= 1) {
          try { if (Math.abs(a.currentTime - startOff) > 1.5) a.currentTime = startOff; } catch (_) {}
          a.play().then(() => {
            if (bgmEl === a && !muted) applyBgmVolume(a, targetVol, fadeMs);
          }).catch(() => {});
        } else {
          a.addEventListener("loadedmetadata", () => {
            if (bgmEl !== a || currentBgm !== kind || muted) return;
            try { a.currentTime = startOff; } catch (_) {}
            a.play().then(() => {
              if (bgmEl === a && !muted) applyBgmVolume(a, targetVol, fadeMs);
            }).catch(() => {});
          }, { once: true });
        }
      } else {
        try { a.currentTime = 0; } catch (_) {}
        a.play().then(() => {
          if (bgmEl === a && !muted) applyBgmVolume(a, targetVol, fadeMs);
        }).catch(() => {});
      }
      return;
    }

    const a = new Audio(`./projekt/Assets/Audio/bgm_${kind}.${ext}`);
    a.volume = 0;
    bgmEl = a;
    ggForceTimeMoneyMusicRate();
    if (startOff > 0) {
      a.loop = false;
      const seekAndPlay = () => {
        if (bgmEl !== a || currentBgm !== kind || muted) return;
        try { a.currentTime = startOff; } catch (_) {}
        a.play().then(() => {
          if (bgmEl === a && !muted) applyBgmVolume(a, targetVol, fadeMs);
        }).catch(() => {});
      };
      if (a.readyState >= 1) seekAndPlay();
      else a.addEventListener("loadedmetadata", seekAndPlay, { once: true });
      a.addEventListener("ended", () => {
        if (bgmEl !== a || currentBgm !== kind || muted) return;
        try { a.currentTime = startOff; } catch (_) {}
        a.play().then(() => {
          if (bgmEl === a && !muted) applyBgmVolume(a, targetVol, 220);
        }).catch(() => {});
      });
      a.load();
    } else if (loopPt > 0) {
      a.loop = false;
      a.addEventListener("ended", () => {
        if (bgmEl !== a || currentBgm !== kind || muted) return;
        try { a.currentTime = loopPt; } catch (_) {}
        a.play().catch(() => {});
      });
      a.play().then(() => {
        if (bgmEl === a && !muted) applyBgmVolume(a, targetVol, fadeMs);
      }).catch(() => {});
    } else {
      a.loop = !NON_LOOP_BGMS.has(kind);
      a.play().then(() => {
        if (bgmEl === a && !muted) applyBgmVolume(a, targetVol, fadeMs);
      }).catch(() => {});
    }
  }

  function updateExeMusic() {
    if (!exeArena || exeArena.dead || exeArena.bstate === "dying" || exeArena.bstate.startsWith("grab_") || exeArena.bstate === "spike_impact") return;
    // Priority: Last Life or God Mode (OVERTIME) > Phase 2 / Hardmode start (STRUGGLE) > Phase 1 (TIME OVER)
    if (exeArena.lives === 1 || exeArena.godMode) playBgm("exe_last_life");
    else if (exeArena.hardmode || exeArena.hp <= 3) playBgm("exe_choke");
    else playBgm("exe_chase");
  }

  function stopBgm() {
    currentBgm = "";
    destroyBgmEl();
  }

  function toggleMute() {
    muted = !muted;
    btnHudMute.textContent = muted ? "🔇" : "🔊";
    $("btnMenuSound").textContent = muted ? "Звук: ВЫКЛ" : "Звук: ВКЛ";
    if (muted) {
      if (timeMoneyLayersPlaying()) {
        for (const a of timeMoneyLayerEls) { try { a.pause(); } catch (_) {} }
      } else if (bgmEl) bgmEl.pause();
    } else if (currentBgm === "survival" && timeMoneyLayersPlaying()) {
      resumeTimeMoneyLayers();
    } else if (currentBgm === "survival" && gg && gg.timeMoney) {
      // Starting a round while muted must still restore the three-part group,
      // rather than briefly falling back to the old single Survival track.
      playTimeMoneyBgm(gg.timeMoneyMusicPosition || 0, gg.timeMoneyMusicStage || 3);
    } else if (!muted && currentBgm) playBgm(currentBgm);
    if (wellDoneVideo) wellDoneVideo.muted = muted;
  }

  // Image loader
  const SPRITE_LIST = [
    "hero_idle_0", "hero_idle_1", "hero_idle_2", "hero_idle_3",
    "hero_run_0", "hero_run_1", "hero_run_2", "hero_run_3", "hero_run_4", "hero_run_5",
    "hero_jump", "hero_jump_0", "hero_jump_1",
    "hero_double_jump_0", "hero_double_jump_1", "hero_double_jump_2", "hero_double_jump_3",
    "hero_fall", "hero_fall_0", "hero_fall_1",
    "hero_dropkick_0", "hero_dropkick_1", "hero_dropkick_back",
    "hero_taunt_0", "hero_taunt_1", "hero_taunt_2", "hero_taunt_panic",
    "zeike_idle_0", "zeike_idle_1", "zeike_hold", "zeike_drop", "giant_orange",
    "gunsaw_experiment", "gunsaw_albino", "gunsaw_orange", "gunsaw_milky", "gunsaw_leapy",
    "gunsaw_chompy", "gunsaw_roza", "gunsaw_voyager", "gunsaw_baron", "gunsaw_chik",
    "gunsaw_crystal", "gunsaw_velvet", "gunsaw_icke", "gunsaw_shelly", "gunsaw_dune",
    ...["experiment","albino","orange","milky","leapy","chompy","roza","voyager","baron","chik","crystal","velvet","icke","shelly","dune"]
      .flatMap((id) => ["idle","idle_1","idle_2","idle_3","alert","move","move_1","move_2","move_3","jump_0","jump_1","attack","hurt_0","hurt_1","death","panic_0","panic_1","panic_idle_0","panic_idle_1","panic_idle_2","panic_idle_3","panic_move_0","panic_move_1","panic_move_2","panic_move_3"].map((st) => `gunsaw_${id}_${st}`)),
    ...["idle_0","idle_1","idle_2","idle_3","run_0","run_1","run_2","run_3","jump_0","fall_0","crouch","double_jump_0","double_jump_1","double_jump_2","double_jump_3","dropkick_0","kick_charge_walk_0","kick_charge_walk_1","kick_charge_walk_2","kick_charge_walk_3","kick_charge_air_0","kick_charge_air_1","hurt","hurt_0","hurt_1","block","block_hit","block_hit_0","block_hit_1","block_hit_2","block_walk_0","block_walk_1","block_walk_2","block_walk_3","parry_0","parry_1","ko","victory_0","victory_1"]
      .flatMap((k) => [`gg_hero_${k}`, `gg_hero_low_${k}`, `gg_hero_ls_${k}`, `gg_hero_ls_low_${k}`, `gg_crow_${k}`, `gg_crow_low_${k}`, `gg_crow_ls_${k}`, `gg_crow_ls_low_${k}`, `gg_crow_l_${k}`, `gg_crow_l_low_${k}`, `gg_crow_l_ls_${k}`, `gg_crow_l_ls_low_${k}`]),
    "gg_hero_ls_aura_0", "gg_hero_ls_aura_1",
    "gg_crow_ls_aura_0", "gg_crow_ls_aura_1",
    "gg_crow_l_ls_aura_0", "gg_crow_l_ls_aura_1",
    ...["idle_0","idle_1","ketchup_0","ketchup_1","ketchup_2","bottle","rain_0","rain_1","void_0","void_1","hype_0","hype_1","cross_0","cross_1","flower_0","flower_1","facepalm_0","facepalm_1","laugh_0","laugh_1"].map((k) => `gg_watcher_${k}`),
    ...["0","1","2","3"].map((k) => `gg_nut_slash_fx_${k}`),
    ...["idle_0","idle_1","idle_2","idle_3","run_0","run_1","run_2","run_3","jump_0","fall_0","crouch","double_jump_0","double_jump_1","double_jump_2","double_jump_3","dropkick_0","kick_charge_walk_0","kick_charge_walk_1","kick_charge_walk_2","kick_charge_walk_3","kick_charge_air_0","kick_charge_air_1","hurt","hurt_0","hurt_1","block","block_hit","block_hit_0","block_hit_1","block_hit_2","block_walk_0","block_walk_1","block_walk_2","block_walk_3","parry_0","parry_1","ko","victory_0","victory_1","ram_0","ram_1","ram_2","ram_3","slash_0","slash_1"]
      .flatMap((k) => [`gg_nut_${k}`, `gg_nut_low_${k}`]),
    "gg_nut_gift",
    ...["idle_0","idle_1","idle_2","idle_3","run_0","run_1","run_2","run_3","jump_0","fall_0","double_jump_0","double_jump_1","double_jump_2","double_jump_3","crouch","hurt","hurt_0","hurt_1","slash_0","slash_1","throw_0","throw_1","eye_0","eye_1","summon_0","summon_1","ko","victory_0","victory_1"].map((k) => `gg_1x_${k}`),
    "gg_cockatiel_0", "gg_cockatiel_1",
    "gg_bonus_rift", "gg_bonus_crow", "gg_bonus_nut", "gg_bonus_1x",
    ...["idle_0","idle_1","hurt","low_0","low_1","eye","summon","ko"].map((k) => `gg_1x_face_${k}`),
    "gg_1x_wave_0", "gg_1x_wave_1", "gg_1x_minion_0", "gg_1x_minion_1", "gg_1x_sword",
    ...["idle_0","idle_1","hurt","block","parry","kick","heal","low_0","low_1","low_hurt","low_block","low_parry","low_kick","low_heal","ls_0","ls_1","ls_hurt","ls_block","ls_parry","ls_kick","ls_heal","ls_low","ls_low_hurt","ls_low_block","ls_low_parry","ls_low_kick","ko"].flatMap((k) => [`gg_face_${k}`, `gg_crow_face_${k}`]),
    ...["idle_0","idle_1","hurt","block","parry","kick","heal","low_0","low_1","low_hurt","low_block","low_parry","low_kick","low_heal","ko"].map((k) => `gg_nut_face_${k}`),
    ...["experiment","albino","orange","milky","leapy","chompy","roza","voyager","baron","chik","crystal","velvet","icke","shelly","dune"].map((id) => `gk_scene_${id}`),
    "gg_bg_far", "gg_bg_mid", "gg_bg_near",
    "gg_tile_floor", "gg_tile_floor_top", "gg_tile_plat", "gg_tile_plat_top", "gg_tile_rail",
    "gg_xmas_bg_far", "gg_xmas_bg_mid", "gg_xmas_floor", "gg_xmas_plat", "gg_xmas_tree", "gg_xmas_pillar",
    "gg_exe_bg_far", "gg_exe_bg_mid", "gg_exe_floor", "gg_exe_plat", "gg_exe_flower_head", "gg_exe_flower_closed",
    "gg_br_wall", "gg_br_ceiling", "gg_br_ceiling_off", "gg_br_floor", "gg_br_plat", "gg_br_door",
    ...["brain","heart","kidney","lungs","liver","spleen","intestine","stomach","rib","skull_chip","gore","bone"].map((k) => `gg_gib_${k}`),
    ...["bullet","shadow","heavy","frost","web","acid","parry"].flatMap((k) => [`gg_proj_${k}_0`, `gg_proj_${k}_1`]),
    ...["fire","ice","shock","toxic"].flatMap((k) => [`gg_barrel_${k}_0`, `gg_barrel_${k}_1`, `gg_barrel_boom_${k}_0`, `gg_barrel_boom_${k}_1`, `gg_barrel_boom_${k}_2`, `gg_barrel_boom_${k}_3`]),
    "hero_land", "hero_skid", "hero_crouch", "hero_dash_0", "hero_dash_1",
    "hero_hurt", "hero_grabbed", "hero_victory_0", "hero_victory_1", "hero_ko", "hero_icon",
    "hero_panic_idle_0", "hero_panic_idle_1", "hero_panic_idle_2", "hero_panic_idle_3",
    "hero_panic_run_0", "hero_panic_run_1", "hero_panic_run_2", "hero_panic_run_3",
    "hp_ring_0", "hp_ring_1", "hp_ring_2", "hp_ring_3", "hp_ring_exe",
    "hero_sad_sit_0", "hero_sad_sit_1", "hanging_lamp", "hero_crown", "orange_tree",
    "exe_idle_0", "exe_idle_1", "exe_appear_0", "exe_appear_1", "exe_appear_2",
    "exe_chase_0", "exe_chase_1", "exe_lunge_0", "exe_lunge_1",
    "exe_laugh_0", "exe_laugh_1", "exe_grin_0", "exe_grin_1", "exe_taunt_0", "exe_taunt_1", "exe_taunt_2",
    "exe_title", "exe_cloud", "exe_twitch_0", "exe_twitch_1", "exe_twitch_2",
    "exe_bg_sky", "exe_bg_cave1", "exe_bg_cave2", "exe_bg_cave3",
    "exe_ground_tile", "exe_plat_tile", "exe_pillar_tile",
    "exe_curtain_top", "exe_curtain_side",
    "exe_body_0", "exe_body_1", "exe_body_2", "exe_body_3",
    "exe_body_4", "exe_body_5", "exe_body_6", "exe_body_7",
    "exe_body_8", "exe_body_9", "exe_body_10", "exe_body_11",
    "exe_blood_0", "exe_blood_1", "exe_blood_2", "exe_blood_3",
    "exe_spikes", "exe_orb_0", "exe_orb_1", "exe_orb_2",
    "exe_wave_0", "exe_wave_1", "exe_bolt_warn", "exe_bolt_0", "exe_bolt_1",
    "exe_grab_hold_0", "exe_grab_hold_1", "exe_throw",
    "exe_fx_blast_red_0", "exe_fx_blast_red_1", "exe_fx_blast_red_2",
    "exe_fx_blast_gold_0", "exe_fx_blast_gold_1", "exe_fx_blast_gold_2",
    "exe_fx_spark_red_0", "exe_fx_spark_red_1",
    "exe_fx_spark_gold_0", "exe_fx_spark_gold_1",
    "exe_fx_ember_0", "exe_fx_ember_1",
    "exe_fx_slash_0", "exe_fx_slash_1",
    "exe_fx_arc_red_0", "exe_fx_arc_red_1",
    "exe_fx_arc_gold_0", "exe_fx_arc_gold_1",
    "exe_fx_halo_gold_0", "exe_fx_halo_gold_1",
    "exe_fx_sigil_0", "exe_fx_sigil_1",
    "exe_fx_reticle_0", "exe_fx_reticle_1",
    "exe_fx_beam_gold_0", "exe_fx_beam_gold_1",
    "exe_fx_aura_laugh_0", "exe_fx_aura_laugh_1",
		"exe_fx_crater", "exe_fx_heal_aura", "exe_fx_dawn_ring", "exe_fx_crack_overlay",
		"exe_fx_mist_0", "exe_fx_mist_1", "exe_fx_mist_2",
    "tx_bg_blood", "tx_spikes", "tx_palm_0", "tx_palm_1",
    "tx_flower_0", "tx_flower_1", "tx_flower_2", "tx_flower_3",
    "tx_tail_proj", "tx_phantom_grey", "tx_phantom_fade",
    ...[0,1,2].map((i) => `tx_idle_${i}`),
    ...[0,1,2].map((i) => `tx_appear_${i}`),
    ...[0,1].map((i) => `tx_jump_${i}`),
    ...[0,1].map((i) => `tx_chase_${i}`),
    ...[0,1,2,3].map((i) => `tx_fly_${i}`),
    ...[0,1,2,3].map((i) => `tx_lunge_${i}`),
    ...[0,1,2,3,4].map((i) => `tx_loop_${i}`),
    ...[0,1,2,3,4].map((i) => `tx_taunt_a_${i}`),
    ...[0,1,2,3,4,5,6,7].map((i) => `tx_taunt_b_${i}`),
    ...[0,1,2,3,4,5,6,7].map((i) => `tx_taunt_c_${i}`),
    ...[0,1,2,3,4,5].map((i) => `tx_death_${i}`),
    "hero_dec_head", "hero_dec_body", "tx_fx_blood_puddle",
    ...[0,1,2].map((i) => `tx_fx_orb_${i}`),
    ...[0,1].map((i) => `tx_fx_blood_drop_${i}`),
    ...[0,1,2].map((i) => `tx_fx_seed_${i}`),
    ...[0,1,2].map((i) => `tx_fx_shockwave_${i}`),
    ...[0,1,2].map((i) => `tx_fx_geyser_col_${i}`),
    ...[0,1].map((i) => `tx_fx_geyser_base_${i}`),
    ...[0,1].map((i) => `tx_fx_beam_red_${i}`),
    ...[0,1,2].map((i) => `tx_fx_slash_${i}`),
    ...[0,1].map((i) => `tx_fx_vortex_${i}`),
    ...[0,1].map((i) => `tx_fx_warn_col_${i}`),
    ...[0,1,2].map((i) => `tx_fx_blood_burst_${i}`),
    ...[0,1].map((i) => `tx_fx_bone_crack_${i}`),
    ...[0,1].map((i) => `tx_fx_eye_flash_${i}`),
    ...[0,1,2].map((i) => `tx_fx_ring_blast_${i}`),
    "bee_worker_0", "bee_worker_1", "bee_guard_0", "bee_guard_1",
    "bee_queen_0", "bee_queen_1", "bee_stinger", "bee_honey_glob",
    "bee_jar", "bee_hex_plat", "bee_bg_cell",
    "power_shield", "power_speed", "power_magnet", "power_feather", "power_1up",
    "knight_red_idle", "knight_red_run_0", "knight_red_run_1", "knight_red_run_2", "knight_red_run_3",
    "knight_red_dead_0", "knight_red_dead_1",
    "knight_axe_idle", "knight_axe_run_0", "knight_axe_run_1", "knight_axe_run_2", "knight_axe_run_3",
    "knight_axe_dead",
    "boss_idle", "boss_run_0", "boss_run_1", "boss_run_2", "boss_run_3", "boss_windup", "boss_charge", "boss_dead",
    "bat_0", "bat_1",
    "orange_coin_0", "orange_coin_1", "goal_orange", "portal_glow",
    "spikes", "spring_idle", "spring_bounce",
    "checkpoint_off", "checkpoint_on_0", "checkpoint_on_1",
    "key_gold", "locked_gate", "moving_platform", "crumble_block", "crumble_cracked",
    "heart_full", "heart_empty", "star_full", "star_empty",
  ];
  const imgs = {};

  function loadImage(src) {
    return new Promise((resolve) => {
      const im = new Image();
      im.onload = () => resolve(im);
      im.onerror = () => resolve(null);
      im.src = src;
    });
  }

  async function loadAllAssets() {
    const tasks = [
      loadImage("./projekt/Levels/Sewers.png").then((i) => { imgs.sewers = i; }),
      loadImage("./projekt/Bacground/jyngli.png").then((i) => { imgs.bg = i; }),
      ...SPRITE_LIST.map((name) =>
        loadImage(`./projekt/Assets/Sprites/${name}.png`).then((i) => { imgs[name] = i; })
      ),
    ];
    const [data] = await Promise.all([
      fetch("./levels.json").then((r) => r.json()),
      ...tasks,
    ]);
    levels = data.levels;
  }

  // Input state
  const keys = { left: false, right: false, jump: false, down: false };
  const EXE_TAUNT_SEQ = ["exe_grin_0", "exe_grin_1", "exe_laugh_0", "exe_laugh_1"];
  const EXE_SPIKE_X0 = 498;
  const EXE_SPIKE_X1 = 566;
  const EXE_SPIKE_TARGET = { x: 534, y: 244 };

  const HERO_SKINS = ["default", "mono_red", "orange"];
  const HERO_SKIN_LABELS = { default: "Классика", mono_red: "Монохром", orange: "Апельсин" };
  const skinImgCache = new Map();

  function getHeroSkin() {
    return HERO_SKINS.includes(save && save.heroSkin) ? save.heroSkin : "default";
  }

  function skinImg(img) {
    if (!img || !img.complete || !img.width || !img.height) return img;
    const sk = getHeroSkin();
    if (sk === "default") return img;
    const cacheKey = `${sk}::${img.src}`;
    if (skinImgCache.has(cacheKey)) return skinImgCache.get(cacheKey);
    const cv = document.createElement("canvas");
    cv.width = img.width;
    cv.height = img.height;
    const c = cv.getContext("2d");
    c.drawImage(img, 0, 0);
    const id = c.getImageData(0, 0, cv.width, cv.height);
    const d = id.data;
    const w = cv.width, h = cv.height;
    const isScleraAt = (xx, yy) => {
      if (xx < 0 || yy < 0 || xx >= w || yy >= h) return false;
      const o = (yy * w + xx) * 4;
      if (d[o + 3] < 128) return false;
      const lum = 0.299 * d[o] + 0.587 * d[o + 1] + 0.114 * d[o + 2];
      return lum > 199 && Math.abs(d[o] - d[o + 2]) < 46;
    };
    for (let y = 0; y < h; y++) {
      for (let x = 0; x < w; x++) {
        const i = (y * w + x) * 4;
        const a = d[i + 3];
        if (a < 12) continue;
        const r = d[i], g = d[i + 1], b = d[i + 2];
        if (sk === "mono_red") {
          const isPupilCol = r >= 10 && r <= 27 && g >= 12 && g <= 31 && b >= 22 && b <= 45;
          let isRedEye = false;
          if (isPupilCol) {
            const isExactPupil = r === 16 && g === 20 && b === 32;
            const sL = isScleraAt(x - 1, y), sR = isScleraAt(x + 1, y);
            const sU = isScleraAt(x, y - 1), sD = isScleraAt(x, y + 1);
            isRedEye = (sL && sR) || (sU && sD) || (isExactPupil && (sL || sR || sU || sD));
          }
          if (isRedEye) {
            d[i] = 255; d[i + 1] = 28; d[i + 2] = 46;
          } else {
            let lum = 0.299 * r + 0.587 * g + 0.114 * b;
            lum = Math.max(0, Math.min(255, (lum - 127.5) * 1.16 + 127.5));
            d[i] = Math.round(lum * 0.96);
            d[i + 1] = Math.round(lum * 0.96);
            d[i + 2] = Math.round(lum);
          }
        } else if (sk === "orange") {
          if (b > r + 20 && b >= g - 10) {
            const lum = 0.2 * (r / 255) + 0.45 * (g / 255) + 0.35 * (b / 255);
            const t = Math.max(0, Math.min(1, (lum - 0.25) / 0.55));
            const mix = (p, q, k) => Math.round((p + (q - p) * k) * 255);
            if (t < 0.5) {
              const k = t * 2;
              d[i] = mix(0.72, 1.0, k); d[i + 1] = mix(0.24, 0.50, k); d[i + 2] = mix(0.03, 0.08, k);
            } else {
              const k = (t - 0.5) * 2;
              d[i] = mix(1.0, 1.0, k); d[i + 1] = mix(0.50, 0.84, k); d[i + 2] = mix(0.08, 0.28, k);
            }
          } else if (r > g + 50 && r > b + 50) {
            const k = Math.max(0, Math.min(1, (r / 255 - 0.55) / 0.40));
            const mix = (p, q) => Math.round((p + (q - p) * k) * 255);
            d[i] = mix(0.11, 0.30); d[i + 1] = mix(0.54, 0.86); d[i + 2] = mix(0.23, 0.40);
          }
        }
      }
    }
    c.putImageData(id, 0, 0);
    skinImgCache.set(cacheKey, cv);
    return cv;
  }

  function refreshSkinUi() {
    const sk = getHeroSkin();
    const label = HERO_SKIN_LABELS[sk] || "Классика";
    const mb = $("btnMenuSkin");
    if (mb) mb.textContent = `Скин: ${label}`;
    const dv = $("devDebugSkinVal");
    if (dv) dv.textContent = `Скин: ${label}`;
    const mh = $("menuHero");
    if (mh && imgs.hero_idle_0 && imgs.hero_idle_0.complete) {
      mh.src = sk === "default" ? "./projekt/Assets/Sprites/hero_idle_0.png" : skinImg(imgs.hero_idle_0).toDataURL();
    }
  }

  function setHeroSkin(sk) {
    save.heroSkin = HERO_SKINS.includes(sk) ? sk : "default";
    persistSave();
    refreshSkinUi();
  }

  function cycleHeroSkin() {
    const next = HERO_SKINS[(HERO_SKINS.indexOf(getHeroSkin()) + 1) % HERO_SKINS.length];
    setHeroSkin(next);
  }

  function pickHeroSprite(o) {
    let sp;
    if (o.victory) sp = imgs[`hero_victory_${Math.floor(animTime * 6) % 2}`] || imgs.hero_idle_0;
    else if (o.hurtT > 0) sp = imgs.hero_hurt;
    else if (o.dropkickT > 0) sp = o.dropkickT > 0.21 ? (imgs.hero_dropkick_0 || imgs.hero_dropkick_1) : (imgs.hero_dropkick_1 || imgs.hero_dropkick_0);
    else if (o.recoilT > 0 && !o.onGround) sp = imgs.hero_dropkick_back || imgs.hero_fall_0;
    else if (o.tauntT > 0) sp = imgs[o.tauntKey || "hero_taunt_0"] || imgs.hero_idle_0;
    else if (!o.onGround) {
      if (o.doubleJumping && o.vy < 110) sp = imgs[`hero_double_jump_${Math.floor(animTime * 18) % 4}`] || imgs.hero_jump_0;
      else if (o.vy < 0) sp = o.vy < -160 ? (imgs.hero_jump_0 || imgs.hero_jump) : (imgs.hero_jump_1 || imgs.hero_jump);
      else sp = imgs[`hero_fall_${Math.floor(animTime * 8) % 2}`] || imgs.hero_fall;
    } else if (o.landTimer > 0 && Math.abs(o.vx) < 40) sp = imgs.hero_land || imgs.hero_idle_0;
    else if (o.skidTimer > 0) sp = imgs.hero_skid || imgs.hero_run_0;
    else if (keys.down && Math.abs(o.vx) < 25 && !o.noCrouch) sp = imgs.hero_crouch || imgs.hero_idle_0;
    else if (Math.abs(o.vx) > 12) {
      if (o.panic) sp = imgs[`hero_panic_run_${Math.floor(animTime * 15) % 4}`] || imgs.hero_run_0;
      else if (o.dash) sp = imgs[`hero_dash_${Math.floor(animTime * 14) % 2}`] || imgs.hero_run_0;
      else sp = imgs[`hero_run_${Math.floor(animTime * 12) % 6}`] || imgs.hero_run_0;
    } else if (o.panic) sp = imgs[`hero_panic_idle_${Math.floor(animTime * 10) % 4}`] || imgs.hero_idle_0;
    else sp = imgs[`hero_idle_${Math.floor(animTime * 5) % 4}`] || imgs.hero_idle_0;
    return skinImg(sp);
  }
  let jumpPressedThisFrame = false;
  let jumpReleasedThisFrame = false;
  let tauntPressedThisFrame = false;
  let gDownHeld = false;
  let tauntCycleIdx = 0;

  function drawTauntBurst(x, y, flash, isPanic) {
    if (!(flash > 0)) return;
    const k = Math.max(0, Math.min(1, flash / 0.34));
    const r = 14 + (1 - k) * 24;
    ctx.save();
    ctx.fillStyle = isPanic ? `rgba(255, 214, 224, ${0.35 * k})` : `rgba(255, 255, 255, ${0.35 * k})`;
    ctx.beginPath(); ctx.arc(x, y, 10 + (1 - k) * 14, 0, Math.PI * 2); ctx.fill();
    ctx.strokeStyle = isPanic ? `rgba(255, 62, 86, ${0.95 * k})` : `rgba(255, 236, 108, ${0.95 * k})`;
    ctx.lineWidth = 2.5 * k + 0.8;
    ctx.beginPath(); ctx.arc(x, y, r, 0, Math.PI * 2); ctx.stroke();
    ctx.strokeStyle = isPanic ? `rgba(255, 218, 224, ${0.75 * k})` : `rgba(255, 255, 255, ${0.88 * k})`;
    ctx.lineWidth = 2.0 * k + 0.6;
    for (let i = 0; i < 8; i++) {
      const ang = i * (Math.PI * 2 / 8) + (isPanic ? 0.25 : 0);
      ctx.beginPath();
      ctx.moveTo(x + Math.cos(ang) * (r * 0.65), y + Math.sin(ang) * (r * 0.65));
      ctx.lineTo(x + Math.cos(ang) * (r + 9 * k), y + Math.sin(ang) * (r + 9 * k));
      ctx.stroke();
    }
    ctx.restore();
  }

  function setKey(action, down) {
    if (action === "jump") {
      if (down && !keys.jump) jumpPressedThisFrame = true;
      if (!down && keys.jump) jumpReleasedThisFrame = true;
    }
    keys[action] = down;
  }

  window.addEventListener("keydown", (e) => {
    unlockAudio();
    const code = e.code;
    if (["ArrowLeft", "ArrowRight", "ArrowUp", "ArrowDown", "Space"].includes(code)) {
      e.preventDefault();
    }
    if (mode === "exe_ut") {
      if (exeGoVideoActive) {
        if (code === "Escape" || code === "Space" || code === "Enter") finishExeGoVideo();
        return;
      }
      utKeys.add(code);
      if (!e.repeat) handleExeUTKey(code);
      return;
    }
    if (mode === "gunsaw_gauntlet") {
      ggKeys.add(code);
      if (!e.repeat) handleGunsawGauntletKey(code);
      return;
    }
    if (mode === "survival") {
      svKeys.add(code);
      if (code === "ArrowLeft" || code === "KeyA") setKey("left", true);
      if (code === "ArrowRight" || code === "KeyD") setKey("right", true);
      if (code === "ArrowDown" || code === "KeyS") setKey("down", true);
      if (code === "Space" || code === "KeyW" || code === "ArrowUp") setKey("jump", true);
      if (!e.repeat) handleSurvivalKey(code);
      return;
    }
    if (mode === "bee_hive") {
      bhKeys.add(code);
      if (!e.repeat) handleBeeHiveKey(code);
      return;
    }
    if (mode === "levels") {
      if (code === "ArrowRight" || code === "KeyD" || code === "PageDown") {
        scrollLevelsBy(1);
      } else if (code === "ArrowLeft" || code === "KeyA" || code === "PageUp") {
        scrollLevelsBy(-1);
      } else if (code === "Escape") {
        playSfx("click");
        openMenu();
      }
      return;
    }
    if (mode === "tails_exe") {
      if (exeGoVideoActive) {
        if (code === "Escape" || code === "Space" || code === "Enter") finishExeGoVideo();
        return;
      }
      if (code === "Escape") { stopBgm(); playSfx("click"); returnToDev ? enterDevRoom() : openMenu(); return; }
      if (tx && tx.endScreen && (code === "KeyR" || code === "Enter" || code === "Space")) {
        playSfx("click"); enterTailsExe(returnToDev); return;
      }
    }
    if (exeGoVideoActive) {
      if (code === "Escape" || code === "Space" || code === "Enter") finishExeGoVideo();
      return;
    }
    if (mode === "gunsaw_test") {
      if (code === "KeyR") { spawnGunsawTestRoster(); playSfx("click", 1.1); return; }
      if (code === "Escape") { playSfx("click"); enterDevRoom(); return; }
      if (["Digit0","Digit1","Digit2","Digit3","Digit4"].includes(code)) {
        const stMap = { Digit0: "", Digit1: "idle", Digit2: "alert", Digit3: "move", Digit4: "attack" };
        setGunsawTestForcedState(stMap[code]);
        playSfx("click", 1.05);
        return;
      }
      if ((code === "KeyC" || code === "KeyX" || code === "ShiftLeft") && gsTest) gsTest.kickQueued = true;
    }
    if (code === "ArrowLeft" || code === "KeyA") setKey("left", true);
    if (code === "ArrowRight" || code === "KeyD") setKey("right", true);
    if (code === "ArrowDown" || code === "KeyS") setKey("down", true);
    if (code === "KeyG") {
      if (!gDownHeld) tauntPressedThisFrame = true;
      gDownHeld = true;
    }
    if (code === "Space" || code === "KeyW" || code === "ArrowUp") {
      if (mode === "opening") { openMenu(); return; }
      if (mode === "level_intro") { finishLevelIntro(); return; }
      if (mode === "exe_intro") { enterExeArena(); return; }
      if (mode === "boss_defeat") { returnToDev ? enterDevRoom() : enterContinueScreen(); return; }
      if (mode === "continue" && !contState.shuttingDown) {
        acceptContinue();
        return;
      }
      setKey("jump", true);
    }
    if (code === "Enter") {
      if (mode === "opening") { openMenu(); return; }
      if (mode === "level_intro") { finishLevelIntro(); return; }
      if (mode === "exe_intro") { enterExeArena(); return; }
      if (mode === "boss_defeat") { returnToDev ? enterDevRoom() : enterContinueScreen(); return; }
      if (mode === "dev_room" && devState.nearest && !overlays.devConfirm.classList.contains("show") && !overlays.devDebug.classList.contains("show")) { triggerDevAction(devState.nearest); return; }
      if (mode === "continue" && !contState.shuttingDown) { acceptContinue(); return; }
    }
    if ((code === "KeyE" || code === "KeyF") && mode === "dev_room" && devState.nearest && !overlays.devConfirm.classList.contains("show") && !overlays.devDebug.classList.contains("show")) {
      triggerDevAction(devState.nearest);
      return;
    }
    if (code === "Escape" || code === "KeyP") {
      if (mode === "opening") openMenu();
      else if (mode === "level_intro") finishLevelIntro();
      else if (mode === "exe_intro") enterExeArena();
      else if (mode === "boss_defeat") { returnToDev ? enterDevRoom() : enterContinueScreen(); }
      else if (mode === "dev_room") {
        if (overlays.devDebug.classList.contains("show")) overlays.devDebug.classList.remove("show");
        else if (overlays.devConfirm.classList.contains("show")) overlays.devConfirm.classList.remove("show");
        else openMenu();
      }
      else if (mode === "welldone") finishWellDone();
      else if (mode === "playing" || mode === "paused") togglePause();
    }
    if (code === "KeyR" && (mode === "playing" || mode === "gameover")) {
      startLevel(curLevelIdx, true, false);
    }
  });

  window.addEventListener("keyup", (e) => {
    utKeys.delete(e.code);
    ggKeys.delete(e.code);
    svKeys.delete(e.code);
    const code = e.code;
    if (mode === "gunsaw_gauntlet" && gg && gg.kickCharging && code === gg.kickChargeKey && (gg.phase === "fight" || gg.phase === "sandbox")) {
      launchGGDropkick();
    }
    if (code === "ArrowLeft" || code === "KeyA") setKey("left", false);
    if (code === "ArrowRight" || code === "KeyD") setKey("right", false);
    if (code === "ArrowDown" || code === "KeyS") setKey("down", false);
    if (code === "KeyG") gDownHeld = false;
    if (code === "Space" || code === "KeyW" || code === "ArrowUp") setKey("jump", false);
  });

  // Touch buttons
  function bindTouch(id, action) {
    const el = $(id);
    const on = (e) => { e.preventDefault(); unlockAudio(); setKey(action, true); };
    const off = (e) => { e.preventDefault(); setKey(action, false); };
    el.addEventListener("touchstart", on, { passive: false });
    el.addEventListener("touchend", off, { passive: false });
    el.addEventListener("touchcancel", off, { passive: false });
    el.addEventListener("mousedown", on);
    el.addEventListener("mouseup", off);
    el.addEventListener("mouseleave", off);
  }
  bindTouch("tLeft", "left");
  bindTouch("tRight", "right");
  bindTouch("tJump", "jump");

  // Global game state
  let levels = [];
  let mode = "opening"; // opening | menu | levels | level_intro | playing | paused | win | boss_defeat | continue | gameover | welldone | ending | victory
  let curLevelIdx = 1;
  let lv = null;
  let solidMap = new Map();
  let state = null;
  let animTime = 0;
  let bannerTimer = 0;
  let totalRunScore = 0;
  let runOranges = 0;
  let currentEnding = "normal";
  let returnToDev = false;
  let persistentLives = START_LIVES;
  let debugLivesOverride = 0; // 0 = off (auto 3), 1..99 = forced starting lives
  let debugBeeGodmode = false; // Dev Room toggle: invincibility in Hive bonus level

  function getStartingLives() {
    return debugLivesOverride > 0 ? debugLivesOverride : START_LIVES;
  }

  function setDebugLives(val) {
    debugLivesOverride = val <= 0 ? 0 : Math.max(1, Math.min(99, val));
    persistentLives = getStartingLives();
    refreshDevStatus();
  }
  let winAutoTimer = 0;
  let levelIntroTimer = 0;

  const DEV_PEDESTALS = [
    { id: "normal", x: 72, label: "Обычная", color: "#ffb840", sprite: "goal_orange" },
    { id: "good", x: 160, label: "Хорошая", color: "#5cf08f", sprite: "orange_tree" },
    { id: "true", x: 248, label: "Истинная 100%", color: "#ffe648", sprite: "hero_crown" },
    { id: "well_done", x: 336, label: "WELL DONE", color: "#6bd9ff", sprite: "portal_glow" },
    { id: "boss_fail", x: 424, label: "Катсцена Босса", color: "#ff5c6b", sprite: "boss_charge" },
    { id: "reset", x: 506, label: "СБРОС", color: "#ff404c", sprite: "spikes" },
  ];
  let devState = {
    x: 36, y: 244, vx: 0, vy: 0, facing: 1, onGround: true,
    nearest: "", noticeTimer: 0, t: 0,
  };

  // Opening cutscene (Mega Man 2 style!)
  const openingStars = Array.from({ length: 65 }, () => ({
    x: Math.random() * VIEW_W,
    y: Math.random() * 480,
    phase: Math.random() * Math.PI * 2,
  }));
  let opState = { t: 0, lineIdx: 0, charPos: 0, hold: 0, flash: 0, lightningDone: false, titleShown: false };

  // Boss Defeat cutscene
  const bossEmbers = Array.from({ length: 28 }, () => ({
    x: Math.random() * VIEW_W,
    y: Math.random() * VIEW_H,
    vy: -18 - Math.random() * 34,
    s: 2 + Math.random() * 3,
  }));
  let bdState = { t: 0, lineIdx: 0, charPos: 0, hold: 0, flash: 0.85, laughDone: false };

  // Ending cutscene fireworks
  const endFireworks = Array.from({ length: 14 }, (_, i) => ({
    x: 120 + Math.random() * 910,
    y: 80 + Math.random() * 210,
    phase: Math.random(),
    colIdx: i % 4,
  }));
  let endTime = 0;

  // Continue spotlight state
  const dustMotes = Array.from({ length: 34 }, () => ({
    x: (Math.random() - 0.5) * 420,
    y: 160 + Math.random() * 280,
    s: 1 + Math.random() * 2.2,
    vy: -6 - Math.random() * 14,
    phase: Math.random() * Math.PI * 2,
  }));
  let contState = {
    timeLeft: 10.0,
    lastSec: 10,
    shuttingDown: false,
    shutdownT: 0,
    t: 0,
  };

  // Offscreen tinted background helper
  function buildBgCanvas(level) {
    if (!imgs.bg) return null;
    const c = document.createElement("canvas");
    c.width = 576;
    c.height = 324;
    const bctx = c.getContext("2d");
    bctx.drawImage(imgs.bg, 0, 0, c.width, c.height);
    const [r, g, b] = level.bgTint;
    if (r < 0.99 || g < 0.99 || b < 0.99) {
      bctx.globalCompositeOperation = "multiply";
      bctx.fillStyle = `rgb(${Math.round(r * 255)}, ${Math.round(g * 255)}, ${Math.round(b * 255)})`;
      bctx.fillRect(0, 0, c.width, c.height);
      bctx.globalCompositeOperation = "source-over";
    }
    const [or, og, ob, oa] = level.overlayColor;
    if (oa > 0) {
      bctx.fillStyle = `rgba(${Math.round(or * 255)}, ${Math.round(og * 255)}, ${Math.round(ob * 255)}, ${oa})`;
      bctx.fillRect(0, 0, c.width, c.height);
    }
    return c;
  }

  function resetPowerups(st) {
    st.power = { shield: false, speed: 0, magnet: 0, feather: 0 };
  }

  function startLevel(idx, resetTotal = false, keepCheckpoint = false) {
    unlockAudio();
    curLevelIdx = Math.max(1, Math.min(levels.length, idx));
    if (resetTotal) {
      totalRunScore = 0;
      runOranges = 0;
      persistentLives = getStartingLives();
    }
    if (debugLivesOverride > 0 && !keepCheckpoint) persistentLives = debugLivesOverride;
    else if (persistentLives <= 0) persistentLives = getStartingLives();
    const prevSpawn = (keepCheckpoint && state && state.spawn) ? { ...state.spawn } : null;
    lv = levels[curLevelIdx - 1];
    solidMap = new Map();
    for (const [x, y, ax, ay] of lv.solid) {
      solidMap.set(`${x},${y}`, [ax, ay]);
    }

    const spawnPos = prevSpawn || { x: lv.spawn.x, y: lv.spawn.y - 12 };
    const bgCanvas = buildBgCanvas(lv);
    state = {
      bgCanvas,
      health: MAX_HEALTH,
      lives: persistentLives,
      score: 0,
      oranges: 0,
      totalOranges: lv.oranges.length,
      keysHeld: 0,
      time: 0,
      combo: 0,
      spawn: spawnPos,
      goal: { x: lv.goal.x, y: lv.goal.y - 4, triggered: false },
      power: { shield: false, speed: 0, magnet: 0, feather: 0 },
      dying: null, // null | { cause, timer, vx, vy, rot, offX }
      player: {
        x: spawnPos.x,
        y: spawnPos.y,
        w: 13,
        h: 24,
        vx: 0,
        vy: 0,
        onGround: false,
        facing: 1,
        coyote: 0,
        jumpBuf: 0,
        jumpsLeft: 2,
        invuln: keepCheckpoint ? 1.5 : 0,
        hurtTimer: 0,
        dustCd: 0,
        riding: null,
      },
      cam: { x: Math.max(0, spawnPos.x - CAM_W / 2), y: Math.max(0, spawnPos.y - CAM_H * 0.56), shake: 0 },
      orangesList: lv.oranges.map((o) => ({ x: o.x, y: o.y, taken: false, phase: Math.random() * Math.PI * 2 })),
      powerupsList: (lv.powerups || []).map((pu) => ({ kind: pu.kind, x: pu.x, y: pu.y, taken: false, phase: Math.random() * Math.PI * 2 })),
      heartsList: lv.hearts.map((h) => ({ x: h.x, y: h.y, taken: false })),
      keysList: lv.keys.map((k) => ({ x: k.x, y: k.y, taken: false })),
      checkpoints: lv.checkpoints.map((c) => ({ x: c.x, y: c.y - 12, on: prevSpawn ? c.x <= prevSpawn.x + 8 : false })),
      springs: lv.springs.map((s) => ({ x: s.x, y: s.y, bounceTimer: 0 })),
      spikes: lv.spikes.map((s) => ({ x: s.x, y: s.y })),
      gates: lv.gates.map((g) => ({
        x: g.x,
        y: g.y - g.heightTiles * 8,
        h: g.heightTiles * 16,
        trigger: g.trigger,
        open: false,
        openProg: 0,
      })),
      platforms: lv.platforms.map((p) => ({
        x: p.x, y: p.y,
        sx: p.x, sy: p.y,
        ex: p.end_x, ey: p.end_y,
        speed: p.speed,
        toEnd: true,
        dx: 0, dy: 0,
        w: 48, h: 8,
      })),
      crumbles: lv.crumbles.map((c) => ({
        x: c.x, y: c.y,
        state: "solid",
        timer: 0,
      })),
      enemies: lv.enemies.map((e) => {
        const isGs = e.type === "gunsaw";
        const spec = isGs ? getGunsawSpec(e.species) : null;
        return {
          type: e.type,
          species: e.species || "experiment",
          trait: spec ? spec.trait : "",
          color: spec ? spec.color : "#fff",
          x: e.x,
          y: e.type === "boss" ? e.y - 19 : (isGs ? e.y - 14 : (e.type === "bat" ? e.y : e.y - 16)),
          baseY: e.y,
          minX: e.min_x,
          maxX: e.max_x,
          w: e.type === "boss" ? 26 : (isGs ? 16 : (e.type === "bat" ? 18 : 16)),
          h: e.type === "boss" ? 38 : (isGs ? 26 : (e.type === "bat" ? 14 : 28)),
          vx: 0,
          vy: 0,
          dir: e.type === "boss" ? -1 : 1,
          hp: e.hp,
          maxHp: e.hp,
          speed: e.speed,
          chaseSpeed: e.chase_speed,
          score: e.score,
          dead: false,
          deadTimer: 0,
          flash: 0,
          invuln: 0,
          active: false,
          bstate: "idle",
          btimer: 1.5,
          hopCd: 1.1,
          regenT: 0,
          rageActive: false,
          quoteText: "",
          quoteTimer: 0,
          quoteCd: 0,
          quoteStage: 0,
          animState: "idle",
          forcedState: "",
          alertTimer: 0,
          alertSeen: false,
          attackTimer: 0,
          attackCd: spec ? spec.atkCd * (0.45 + Math.random() * 0.45) : 1.5,
          burstLeft: 0,
          burstT: 0,
          cloakDashT: 0,
          tongueT: 0,
          tongueLen: 0,
          projectiles: [],
        };
      }),
      particles: [],
      popups: [],
      bossTriggered: false,
      bossActive: false,
    };

    winAutoTimer = 0;
    bossBar.classList.remove("show");
    if (!keepCheckpoint) {
      enterLevelIntro();
    } else {
      mode = "playing";
      showOverlay(null);
      hudEl.classList.add("show");
      touchControls.classList.add("playing");
      updateHud();
      showBanner(`Уровень ${lv.index}: ${lv.name}`, lv.subtitle, false);
      playBgm(lv.bgm || `level${lv.index}`);
    }
  }

  function enterOpeningCutscene() {
    mode = "opening";
    opState = { t: 0, lineIdx: 0, charPos: 0, hold: 0, flash: 0, lightningDone: false, titleShown: false };
    $("openingStory").textContent = "";
    $("openingTitle").classList.remove("show");
    $("openingHint").textContent = "Нажмите Пробел / Esc / Клик — пропустить интро (и включить звук)";
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    bannerEl.classList.remove("show");
    touchControls.classList.remove("playing");
    showOverlay("opening");
    playBgm("intro");
  }

  function enterLevelIntro() {
    mode = "level_intro";
    levelIntroTimer = 2.65;
    const meta = LEVEL_STORY[lv.index] || LEVEL_STORY[1];
    $("levelIntroOverlay").style.background = meta.bg;
    $("liKicker").textContent = `УРОВЕНЬ ${lv.index}`;
    $("liTitle").textContent = lv.name.toUpperCase();
    $("liFoe").src = `./projekt/Assets/Sprites/${meta.foe}.png`;
    $("liStory").textContent = meta.story;
    $("liMeta").textContent = `Апельсинов: ${lv.oranges.length}  •  Собери все ${TOTAL_GAME_ORANGES} для Истинной концовки!`;
    hudEl.classList.remove("show");
    bannerEl.classList.remove("show");
    touchControls.classList.remove("playing");
    stopBgm();
    playSfx("intro_sting");
    showOverlay("levelIntro");
  }

  function finishLevelIntro() {
    if (mode !== "level_intro") return;
    mode = "playing";
    showOverlay(null);
    hudEl.classList.add("show");
    touchControls.classList.add("playing");
    updateHud();
    showBanner(`Уровень ${lv.index}: ${lv.name}`, lv.subtitle, false);
    playBgm(lv.bgm || `level${lv.index}`);
  }

  function enterBossDefeatCutscene() {
    mode = "boss_defeat";
    bdState = { t: 0, lineIdx: 0, charPos: 0, hold: 0, flash: 0.85, laughDone: false };
    $("bdDialog").textContent = "";
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    bannerEl.classList.remove("show");
    touchControls.classList.remove("playing");
    showOverlay("bossDefeat");
    playBgm("boss_fail");
    playSfx("lightning");
  }

  function showBanner(title, sub, danger = false) {
    bannerTitle.textContent = title;
    bannerSub.textContent = sub;
    bannerEl.classList.toggle("danger", danger);
    bannerEl.classList.add("show");
    bannerTimer = 2.6;
  }

  function togglePause() {
    if (state && state.dying) return;
    if (mode === "playing") {
      mode = "paused";
      showOverlay("pause");
      playSfx("click");
    } else if (mode === "paused") {
      mode = "playing";
      showOverlay(null);
      playSfx("click");
    }
  }

  function refreshMenuProgress() {
    $("menuProgress").textContent =
      `Уровни: ${save.unlocked}/${levels.length}  •  Звёзды: ${totalStars()}/${levels.length * 3}  •  ` +
      `Апельсины: ${totalBestOranges()}/${TOTAL_GAME_ORANGES}  •  Концовки: ${totalEndingsUnlocked()}/3`;
    refreshSkinUi();
  }

  // ---- БОНУСЫ: досье на каждого персонажа Разлома (отдельная страница на героя) ----
  const GG_BONUS_HEROES = [
    {
      id: "rift", name: "РИФТ", tag: "КЛАССИЧЕСКИЙ РЫЦАРЬ ЦИТРУСА",
      art: "gg_bonus_rift", col: "#73f5ff", glow: "rgba(115,245,255,0.30)",
      features: "20 HP • 2 прыжка • Блок / Пара / Удар / Шторм — сбалансированный классик без особых шмоток. На нём и начинается путь в Разлом.",
      abilities: [
        "БЛОК — держит щит перед собой, отражает летящие снаряды и снижает урон в полном объёме.",
        "ПАРА — идеальный пар заставляет врага отступить, вернуть снаряд и нанести урон.",
        "УДАР — мощная сабля в ближнем бою: сбивает с ног и открывает брешь в защите.",
        "ШТОРМ — бросает волну-шторм вперёд, зачищая линию и отражая снаряды.",
      ],
      lore: "Рыцарь-Капитан, сломавший Печать Цитруса. Когда разорвалась равновесная печать, Рифт снова взял копьё в руки — чтобы вернуть свет и закрывать чужие разломы. Без лишней магии, только честная сталь, крыло и решимость.",
      quotes: [
        "«Я вернул свет в Цитрус — закрою и ваш Разлом. Держитесь крепче!»",
        "«Разлом закрывается. Мне пора возвращаться домой.»",
        "«Покойтесь с миром... совианцы Разлома.»",
      ],
    },
    {
      id: "crow", name: "ВОРОН", tag: "КРОВАВАЯ ПЕЧАТЬ И СТАЯ.EXE",
      art: "gg_bonus_crow", col: "#eb4d5c", glow: "rgba(235,77,92,0.30)",
      features: "20 HP • 3 прыжка • Стая.EXE — трёх прыжковый ас с пернатым парением. Парирует и мчится по ветру, как ворона из чёрного мира EXE.",
      abilities: [
        "ТРИ ПЫЖКА — парение по ветру: три прыжка подряд с пернатым подъёмом, как у чёрного мира EXE.",
        "ПАРИРОВКА — когти парируют снаряды, срывают атаку и перенаправляют их врагам.",
        "СТАЯ.EXE — взмах крыльев посылает кровавые перья, которые пробивают врагов на дистанции.",
        "КРОВАВЫЙ ГЛАЗ — вспышка алого глаза ошеломляет врагов, открывая окно для атаки.",
      ],
      lore: "Убежавший из чёрного мира EXE ворон с одним горящим глазом, как Кровавая Печать. Тьма внутри него — не проклятие, а инструмент: перья летят в цель, а оба глаза вспыхивают алым, когда Стая.EXE требует крови.",
      quotes: [
        "«Не путай меня с теми демонами. Я прошёл их всех — и ваш Разлом закрою тоже.»",
        "«Тьма внутри — лишь инструмент. Печать цела, а мне пора обратно в тень.»",
        "«Покойтесь с миром... совианцы Разлома.»",
      ],
    },
    {
      id: "nut", name: "ЩЕЛКУНЧИК", tag: "ЗАВОДНАЯ ДУША И ТАРАН",
      art: "gg_bonus_nut", col: "#ff384d", glow: "rgba(255,56,77,0.30)",
      features: "30 HP • 1 прыжок • ТАРАН и Сабля-Пара — неудержимая игрушка: несётся клином, режет вспышкой, лечит подарочками. Блоком не пользуется — ему это и не нужно.",
      abilities: [
        "ТАРАН — неудержимый рывок вперёд: прошибает стены, сбивает врагов и не останавливается.",
        "САБЛЯ-ПАРА — разрез вспышки поражает врагов в ближнем бою и парирует снаряды в рубке.",
        "ПОДАРОЧЕК — жёлтый подарочек возвращает здоровье союзникам и герою, срывая давление.",
        "ЗАВОДНАЯ ДУША — 30 HP и ключ на спине: пока ключ крутится, Щелкунчик не останавливается.",
      ],
      lore: "Заводная кукла от Санты с ключом на спине и гигантской деревянной саблей. В его груди — не металл, а заводная душа: пока ключ крутится, он идёт вперёд, не глядя на стены. Подарочки в бою возвращают здоровье тем, кто стоит на его пути.",
      quotes: [
        "«ХИ-ХИ-ХИ! ОТ САНТЫ! Подарочек уже идёт... ШАГОМ МАРШ!»",
        "«САМАЯ КРУТАЯ ИГРУШКА К РОЖДЕСТВУ!! ЕЩЁ РАЗОК — НА ТАРАН!»",
        "«Хи-хи-хи... С Новым Годом, совианцы!»",
      ],
    },
    {
      id: "1x", name: "1x1x1x1", tag: "ЧЕТВЁРТОЕ ИЗМЕРЕНИЕ И ЗОМБИ",
      art: "gg_bonus_1x", col: "#3dff5c", glow: "rgba(61,255,92,0.30)",
      features: "22 HP • ГЛИТЧ • Зомби-призывы и Глаз — разум из 4-го измерения. ГЛИТЧ обезвреживает врагов, мёртвые встают за него, а рёбра просвечивают сквозь зелёный торс.",
      abilities: [
        "ГЛИТЧ — хаос 4-го измерения: обезвреживает вражеские атаки и снаряды на время глитча.",
        "ГЛАЗ — луч зелёного глаза пробивает врагов и ошеломляет тех, кто в его линии огня.",
        "ЗОМБИ-ПРИЗЫВ — мёртвые совианцы встают его мёртвыми пешками и идут в атаку за него.",
        "MASS INFECTION — Масса Заражения: волна гниющего кода несётся по арене, разрывая врагов.",
      ],
      lore: "Злоба, вырванная из Shedletsky, затаившаяся в клетке 4-го измерения. Его код гниёт вместе с миром: Масса Заражения несётся по арене, ВеномошаНК вплетается в врагов, а мёртвые совианцы встают его мёртвыми пешками. Даемоншенк уже ждет зова.",
      quotes: [
        "«Я — злоба, вырванная из Shedletsky. Мой код гниёт... как и ваш.»",
        "«Daemonshank ждёт. Падите — и вы встанете моими мёртвыми пешками.»",
        "«Эта клетка не удержит четвёртое измерение. Заражение только началось.»",
      ],
    },
  ];
  let bonusIdx = 0;
  let bonusRaf = 0;

  function openBonusOverlay() {
    mode = "bonus";
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    bannerEl.classList.remove("show");
    touchControls.classList.remove("playing");
    bonusIdx = 0;
    renderBonusPage();
    showOverlay("bonus");
    playBgm("menu");
  }

  function renderBonusPage() {
    const hero = GG_BONUS_HEROES[bonusIdx];
    const pager = $("bonusPager");
    if (pager) {
      pager.innerHTML = GG_BONUS_HEROES.map((h, i) =>
        `<button class="bonus-chip ${i === bonusIdx ? "active" : ""}" data-i="${i}">${h.name}</button>`).join("");
      Array.from(pager.querySelectorAll(".bonus-chip")).forEach((chip) => {
        chip.onclick = () => { playSfx("click"); bonusIdx = int(chip.getAttribute("data-i")); renderBonusPage(); };
      });
    }
    const info = $("bonusInfo");
    if (info) {
      info.innerHTML = `
        <h3 style="color:${hero.col};">${hero.name}</h3>
        <div class="bonus-tag">${hero.tag}</div>
        <div class="bonus-block"><div class="bonus-label">ОТЛИЧИТЕЛЬНЫЕ ЧЕРТЫ</div><div class="bonus-body">${hero.features}</div></div>
        <div class="bonus-block"><div class="bonus-label">СПОСОБНОСТИ</div>${hero.abilities.map((a) => `<div class="bonus-quote">${a}</div>`).join("")}</div>
        <div class="bonus-block"><div class="bonus-label">ЛОР</div><div class="bonus-body">${hero.lore}</div></div>
        <div class="bonus-block"><div class="bonus-label">ЦИТАТЫ</div>${hero.quotes.map((q) => `<div class="bonus-quote">${q}</div>`).join("")}</div>`;
    }
    startBonusArt(hero);
  }

  function startBonusArt(hero) {
    if (bonusRaf) cancelAnimationFrame(bonusRaf);
    const cv = $("bonusArt");
    if (!cv || !cv.getContext) return;
    const ctx = cv.getContext("2d");
    const t0 = performance.now();
    const draw = () => {
      const t = (performance.now() - t0) / 1000;
      const W = cv.width, H = cv.height;
      // Pure black background blends seamlessly with the hand-drawn sprite's black bg
      ctx.fillStyle = "#000";
      ctx.fillRect(0, 0, W, H);
      // Pulsing colored glow behind the sprite
      const bx = W / 2, by = H * 0.52;
      const pulse = 0.5 + 0.5 * Math.sin(t * 2.2);
      const grd = ctx.createRadialGradient(bx, by, 4, bx, by, 108 + pulse * 12);
      grd.addColorStop(0, hero.glow);
      grd.addColorStop(1, "rgba(0,0,0,0)");
      ctx.fillStyle = grd;
      ctx.fillRect(0, 0, W, H);
      // Hand-drawn sprite with gentle bob + micro scale pulse + sway
      const img = imgs[hero.art];
      if (img && img.naturalWidth) {
        const bob = Math.sin(t * 3.0) * 6;
        const sway = Math.sin(t * 1.3) * 1.5;
        const sc = 1.0 + 0.015 * Math.sin(t * 2.4);
        const sw = img.naturalWidth * sc * 0.52;
        const sh = img.naturalHeight * sc * 0.52;
        ctx.imageSmoothingEnabled = false;
        ctx.drawImage(img, bx - sw / 2 + sway, by - sh / 2 + bob - 18, sw, sh);
      }
      bonusRaf = requestAnimationFrame(draw);
    };
    draw();
  }

  function openMenu() {
    stopWellDoneVideo();
    mode = "menu";
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    bannerEl.classList.remove("show");
    touchControls.classList.remove("playing");
    refreshMenuProgress();
    showOverlay("menu");
    playBgm("menu");
  }

  function openLevelSelect() {
    stopWellDoneVideo();
    mode = "levels";
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    touchControls.classList.remove("playing");
    const grid = $("levelsGrid");
    grid.innerHTML = "";
    levels.forEach((l) => {
      const unlocked = l.index <= save.unlocked;
      const earned = save.stars[l.index] || 0;
      const card = document.createElement("div");
      card.className = "lv-card" + (unlocked ? " unlocked" : "");
      card.innerHTML = `
        <div class="lv-title">Уровень ${l.index}: ${l.name}</div>
        <div class="lv-sub">${unlocked ? `${l.subtitle} • 🍊 ${save.bestOranges[l.index] || 0}/${l.oranges.length}` : "Пройдите предыдущий уровень"}</div>
        <div class="stars-row">
          ${[0, 1, 2].map((i) => `<img src="./projekt/Assets/Sprites/${i < earned ? "star_full" : "star_empty"}.png" alt="*" />`).join("")}
        </div>
      `;
      const btn = document.createElement("button");
      btn.className = "btn" + (unlocked ? " btn-primary" : "");
      btn.style.cssText = "padding:8px 18px;font-size:14px;width:100%;margin-top:4px;";
      btn.disabled = !unlocked;
      btn.textContent = unlocked ? "ИГРАТЬ" : "ЗАКРЫТО";
      btn.onclick = () => { playSfx("click"); startLevel(l.index, false, false); };
      card.appendChild(btn);
      grid.appendChild(card);
    });
    const exCard = document.createElement("div");
    exCard.className = "lv-card unlocked";
    exCard.style.cssText = "border-color:#ff4588;background:linear-gradient(160deg,rgba(56,10,32,0.94),rgba(18,10,28,0.96));";
    exCard.innerHTML = `
      <div class="lv-title" style="color:#ff78b8;">ЭКСТРА: РАЗЛОМ ГАНСО</div>
      <div class="lv-sub" style="color:#ffd899;">15 видов • 5 волн • 164 BPM<br/>MegaMan HP • 15 Glory Kills</div>
      <div style="margin:2px 0;"><img src="./projekt/Assets/Sprites/gunsaw_baron.png" style="width:28px;height:30px;image-rendering:pixelated;" alt="Baron"/></div>
    `;
    const exBtn = document.createElement("button");
    exBtn.className = "btn";
    exBtn.style.cssText = "padding:8px 18px;font-size:14px;width:100%;margin-top:4px;color:#ffe666;border-color:#ff4588;background:rgba(92,12,48,0.92);";
    exBtn.textContent = "В РАЗЛОМ!";
    exBtn.onclick = () => { playSfx("glory_kill"); unlockAudio(); enterGunsawGauntlet(false); };
    exCard.appendChild(exBtn);
    grid.appendChild(exCard);
    showOverlay("levels");
    const sc = $("levelsScroll");
    if (sc) sc.scrollLeft = 0;
    requestAnimationFrame(updateLevelsPager);
    playBgm("menu");
  }

  function updateLevelsPager() {
    const sc = $("levelsScroll");
    const dotsEl = $("levelsDots");
    const txtEl = $("levelsPageText");
    const prevBtn = $("btnLevelsPrev");
    const nextBtn = $("btnLevelsNext");
    if (!sc || !dotsEl || !txtEl || !prevBtn || !nextBtn) return;
    const maxScroll = Math.max(0, sc.scrollWidth - sc.clientWidth);
    const pageW = Math.max(1, sc.clientWidth);
    const pages = maxScroll <= 4 ? 1 : Math.ceil(sc.scrollWidth / pageW);
    const curPage = maxScroll <= 4 ? 0 : Math.min(pages - 1, Math.round(sc.scrollLeft / pageW));
    prevBtn.disabled = sc.scrollLeft <= 4;
    nextBtn.disabled = sc.scrollLeft >= maxScroll - 4;
    txtEl.textContent = `${curPage + 1} / ${pages}`;
    dotsEl.innerHTML = "";
    for (let i = 0; i < pages; i++) {
      const dot = document.createElement("button");
      dot.className = "levels-dot" + (i === curPage ? " active" : "");
      dot.setAttribute("aria-label", `Страница ${i + 1}`);
      dot.onclick = () => {
        playSfx("click", 0.95 + i * 0.08);
        sc.scrollTo({ left: Math.min(maxScroll, i * pageW), behavior: "smooth" });
      };
      dotsEl.appendChild(dot);
    }
  }

  function scrollLevelsBy(dir) {
    const sc = $("levelsScroll");
    if (!sc) return;
    const maxScroll = Math.max(0, sc.scrollWidth - sc.clientWidth);
    if (maxScroll <= 4) return;
    const step = Math.max(160, sc.clientWidth);
    playSfx("click", dir > 0 ? 1.05 : 0.95);
    sc.scrollTo({ left: Math.max(0, Math.min(maxScroll, sc.scrollLeft + dir * step)), behavior: "smooth" });
  }

  function enterContinueScreen() {
    if (window.GG_EXT && window.GG_EXT.setHeartbeat) window.GG_EXT.setHeartbeat(0, true);
    mode = "continue";
    contState = {
      timeLeft: 10.0,
      lastSec: 10,
      shuttingDown: false,
      shutdownT: 0,
      t: 0,
    };
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    bannerEl.classList.remove("show");
    touchControls.classList.remove("playing");
    continueTimerEl.textContent = "10";
    continueTimerEl.classList.remove("pulse");
    $("btnContinueYes").disabled = false;
    $("btnContinueNo").disabled = false;
    showOverlay("continue");
    playBgm("continue");
  }

  function acceptContinue() {
    if (contState.shuttingDown) return;
    playSfx("continue_yes");
    persistentLives = getStartingLives();
    startLevel(curLevelIdx, false, true);
  }

  function startContinueShutdown() {
    if (contState.shuttingDown) return;
    contState.shuttingDown = true;
    contState.shutdownT = 0;
    stopBgm();
    playSfx("lamp_off");
    $("btnContinueYes").disabled = true;
    $("btnContinueNo").disabled = true;
  }

  function enterGameOver() {
    mode = "gameover";
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    bannerEl.classList.remove("show");
    touchControls.classList.remove("playing");
    $("gameOverStats").innerHTML =
      `Уровень <b>${curLevelIdx}: ${lv ? lv.name : ""}</b><br/>` +
      `Апельсины: <b>${state ? state.oranges : 0} / ${state ? state.totalOranges : 0}</b> &nbsp;•&nbsp; ` +
      `Счёт: <b>${state ? state.score : 0}</b><br/>` +
      `Всего звёзд: <b>${totalStars()} / ${levels.length * 3}</b>`;
    showOverlay("gameover");
    playBgm("gameover");
  }

  function playWellDoneAnimation() {
    stopBgm();
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    bannerEl.classList.remove("show");
    touchControls.classList.remove("playing");
    mode = "welldone";
    showOverlay("welldone");
    wellDoneVideo.currentTime = 0;
    wellDoneVideo.muted = muted;
    wellDoneVideo.onended = () => {
      if (mode === "welldone") finishWellDone();
    };
    const p = wellDoneVideo.play();
    if (p && p.catch) {
      p.catch(() => {
        // Fallback if browser blocks unmuted autoplay
        wellDoneVideo.muted = true;
        wellDoneVideo.play().catch(() => {});
      });
    }
  }

  function stopWellDoneVideo() {
    if (!wellDoneVideo) return;
    try {
      wellDoneVideo.pause();
      wellDoneVideo.onended = null;
    } catch (_) {}
  }

  function enterEndingCutscene() {
    mode = "ending";
    endTime = 0;
    const totalGot = totalBestOranges();
    const missing = Math.max(0, TOTAL_GAME_ORANGES - totalGot);
    if (currentEnding === "true") {
      $("endBadge").textContent = "ИСТИННАЯ КОНЦОВКА (100% — ВСЕ 210 АПЕЛЬСИНОВ!)";
      $("endBadge").style.color = "#ffe854";
      $("endTitle").textContent = "ПЕЧАТЬ ГАНСО ЗАКРЫТА!";
      $("endStory").textContent =
        "Все 210 золотых плодов слились в новое Ядро Цитруса!\n" +
        "Рыцарь-Капитан покаялся, а отряды Гансо отступили в Разлом.\n" +
        "Королевство короновало легенду, спасшую оба мира!";
      playBgm("ending_true");
    } else if (currentEnding === "good") {
      $("endBadge").textContent = `ХОРОШАЯ КОНЦОВКА (${totalGot} / ${TOTAL_GAME_ORANGES})`;
      $("endBadge").style.color = "#7cffaa";
      $("endTitle").textContent = "ХРАНИТЕЛЬ ЗОЛОТОЙ РОЩИ";
      $("endStory").textContent =
        `Золотая Роща вновь цветёт! Почти все плоды спасены.\n` +
        `Осталось найти всего ${missing} апельс., чтобы открыть\n` +
        `Истинную секретную концовку!`;
      playBgm("ending_good");
    } else {
      $("endBadge").textContent = `ОБЫЧНАЯ КОНЦОВКА (${totalGot} / ${TOTAL_GAME_ORANGES})`;
      $("endBadge").style.color = "#ffc86b";
      $("endTitle").textContent = "СПАСИТЕЛЬ ЦИТРУСА";
      $("endStory").textContent =
        `Рыцарь-Капитан повержен, но Разлом Гансо всё ещё дышит!\n` +
        `${missing} апельс. печати спрятаны в семи секторах.\n` +
        `Собери все 210, чтобы навсегда закрыть Разлом!`;
      playBgm("ending_good");
    }
    $("btnEndNext").textContent = returnToDev ? "НАЗАД В DEV ROOM" : "К ИТОГАМ";
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    touchControls.classList.remove("playing");
    showOverlay("ending");
  }

  function refreshDevStatus() {
    let dbgStr = debugLivesOverride > 0 ? `  •  ДЕБАГ ЖИЗНИ: ${debugLivesOverride}` : "";
    if (debugBeeGodmode) dbgStr += "  •  ПЧЁЛКИ: GOD";
    $("devStatus").textContent =
      `DEV ROOM  •  Уровни: ${save.unlocked}/${levels.length}  •  Звёзды: ${totalStars()}/${levels.length * 3}  •  ` +
      `Апельсины: ${totalBestOranges()}/${TOTAL_GAME_ORANGES}  •  Концовки: ${totalEndingsUnlocked()}/3${dbgStr}`;
    const btn = $("btnDevDebug");
    if (btn) btn.textContent = debugLivesOverride > 0 ? `ДЕБАГ (${debugLivesOverride})` : "ДЕБАГ";
    const bgBtn = $("btnDbgBeeGod");
    if (bgBtn) {
      bgBtn.textContent = debugBeeGodmode ? "Неуязвимость (Пчёлки): ВКЛ" : "Неуязвимость (Пчёлки): ВЫКЛ";
      bgBtn.style.color = debugBeeGodmode ? "#6bff8e" : "#ffd85a";
      bgBtn.style.borderColor = debugBeeGodmode ? "#3ad96a" : "#f5a623";
    }
    const lvEl = $("devDebugLivesVal");
    if (lvEl) {
      if (debugLivesOverride > 0) {
        lvEl.textContent = `Жизни: ${debugLivesOverride} (ДЕБАГ)`;
        lvEl.style.color = "#ffdc52";
      } else {
        lvEl.textContent = `Жизни: АВТО (${START_LIVES})`;
        lvEl.style.color = "#c2f0ff";
      }
    }
    refreshSkinUi();
  }

  function showDevNotice(msg) {
    $("devNotice").textContent = msg;
    devState.noticeTimer = 2.5;
  }

  let exeHardmodeSelected = false;
  let exeOutroHmWin = false;
  let exeGodDeath = false;

  function refreshExeHardmodeBtn() {
    const b = $("btnExeHardmode");
    if (!b) return;
    if (exeHardmodeSelected) {
      b.textContent = "ХАРДМОД: ВКЛ (10 HP • ФАЗА 3)";
      b.style.color = "#ffdf6e";
      b.style.borderColor = "#ffaa2b";
      b.style.background = "rgba(108,34,4,0.92)";
    } else {
      b.textContent = "ХАРДМОД: ВЫКЛ (6 HP)";
      b.style.color = "#ffccd2";
      b.style.borderColor = "#ff5566";
      b.style.background = "rgba(60,8,16,0.9)";
    }
  }

  // ---------- SECRET SONIC.EXE BATTLE ----------
  function enterExeIntro(fromDev, hardmodeOpt = false) {
    stopWellDoneVideo();
    returnToDev = Boolean(fromDev);
    exeHardmodeSelected = Boolean(hardmodeOpt);
    refreshExeHardmodeBtn();
    mode = "exe_intro";
    exeIntro = { t: 0, lineIdx: 0, charPos: 0, hold: 0, flash: 0, reveal: false };
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    bannerEl.classList.remove("show");
    touchControls.classList.remove("playing");
    $("exeIntroDlg").textContent = "";
    showOverlay("exeIntro");
    playBgm("exe_fail");
  }

  function enterExeArena(hardmodeOpt = null) {
    const hm = hardmodeOpt === null ? exeHardmodeSelected : Boolean(hardmodeOpt);
    exeHardmodeSelected = hm;
    const maxHp = hm ? 10 : EXE_MAX_HP;
    mode = "exe_arena";
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    bannerEl.classList.remove("show");
    touchControls.classList.add("playing");
    showOverlay("exeArena");
    const titleEl = $("exeBarTitle");
    if (titleEl) {
      titleEl.textContent = hm ? "SONIC.EXE 2" : "SONIC.EXE";
      titleEl.style.color = hm ? "#ffc84a" : "#ff4050";
    }
    exeArena = {
      hardmode: hm,
      maxHp,
      hp: maxHp,
      phase: hm ? 2 : 1,
      godMode: false,
      realm: "main",
      realmTimer: 0,
      godBeams: [],
      godFireT: 0,
      godWaveI: 0,
      healRing: { active: false, x: 288, y: 126, bob: 0 },
      lives: getStartingLives(),
      hearts: MAX_HEALTH,
      inv: 0.7,
      hurtT: 0,
      dead: false,
      px: 130,
      py: 244,
      vx: 0,
      vy: 0,
      facing: 1,
      onGround: true,
      coyote: 0,
      jumpBuf: 0,
      jumpsLeft: 2,
      staticT: 0,
      // Boss AI
      bx: 470,
      by: 210,
      bvx: 0,
      bdir: -1,
      bstate: "appear",
      bt: 1.0,
      bflash: 0,
      attackCount: 0,
      targetY: 224,
      lungeHit: false,
      waves: [],
      bolts: [],
      shake: 0,
      flash: 0,
      sparks: [],
      orbs: [],
      afterimages: [],
      dashLeft: 0,
      lightsOut: false,
      lightsAlpha: 0,
      lightsAnnounced: false,
      phantoms: [],
      phantomCd: 0.14,
      fakeLives: [],
      fakeLifeCd: 2.6,
      blastRings: [],
      cinemaBar: 0,
      cinemaFade: 0,
      cinemaZoom: 1,
      cinemaSub: "",
      secretHeroX: 288,
      secretHeroY: 240,
      secretZeikeX: 288,
      secretZeikeY: 152,
      secretOrangeY: 84,
      secretOrangeVy: 0,
      secretOrangeHit: false,
      secretStaticA: 0,
      orangeSparks: [],
      embers: Array.from({ length: 30 }, () => ({
        x: Math.random() * CAM_W,
        y: Math.random() * 260,
        vx: (Math.random() - 0.5) * 24,
        vy: -(14 + Math.random() * 28),
        sz: 1.5 + Math.random() * 1.8,
        ph: Math.random() * Math.PI * 2,
      })),
      hitStopT: 0,
      glitchT: 0,
      barShattered: false,
      barShards: [],
      godExecHeroX: 288,
      godExecHeroY: 224,
      hmWinRingY: 42,
      hmWinDawnA: 0,
      hmWinExeA: 1,
      hmWinHeroX: 156,
      hmWinHeroY: 240,
      hmWinShards: [],
      grabHeroX: 0,
      grabHeroY: 0,
      throwStartX: 0,
      throwStartY: 0,
      throwP: 0,
      doubleJumping: false,
      dropkickT: 0,
      recoilT: 0,
      dropkickCd: 0,
      dropkickDir: 1,
      dropkickUsedAir: false,
      tauntT: 0,
      tauntCd: 0,
      tauntFlash: 0,
      tauntKey: "hero_taunt_0",
      tauntPanic: false,
      tauntScale: 0,
      wasOnGround: true,
      landTimer: 0,
      skidTimer: 0,
      popup: "",
      popupCol: "#ffe264",
      popupT: 0,
    };
    updateExeHud();
    if ($("exeHpBox")) $("exeHpBox").style.display = "";
    if ($("exeTopBar")) { $("exeTopBar").style.opacity = "1"; $("exeTopBar").style.display = ""; }
    preloadExeBgms();
    playSfx("exe_teleport");
    updateExeMusic();
  }

  function enterExeOutro(hmWin = false) {
    mode = "exe_outro";
    exeOutroT = 0;
    exeOutroHmWin = Boolean(hmWin);
    save.secretExe = true;
    if (exeOutroHmWin) save.secretExeHard = true;
    persistSave();
    const tEl = $("exeOutroTitle");
    const dEl = $("exeOutroDlg");
    if (tEl && dEl) {
      if (exeOutroHmWin) {
        tEl.textContent = "БОГ ПУСТОТЫ ПОВЕРЖЕН!";
        tEl.style.color = "#ffe855";
        dEl.textContent = "SONIC.EXE (РЕЖИМ БОГА) — ПОБЕЖДЁН!\n«Невозможно... мой золотой сигил рассыпался...\nВы покорили главное испытание игры!»";
      } else {
        tEl.textContent = "СЕКРЕТНЫЙ БОСС ПОВЕРЖЕН!";
        tEl.style.color = "#ffe264";
        dEl.textContent = "SONIC.EXE:\n«...Хех. Неплохо, смертный. Ты победил меня!\nНо помни: я всегда буду ждать за левой стеной...»";
      }
    }
    touchControls.classList.remove("playing");
    $("btnExeOutroDone").textContent = returnToDev ? "НАЗАД В DEV ROOM" : "В ГЛАВНОЕ МЕНЮ";
    showOverlay("exeOutro");
    playBgm("ending_good");
  }

  function enterExeSecretEnding() {
    mode = "exe_secret";
    exeSecretT = 0;
    save.secretExe = true;
    save.secretOrange = true;
    persistSave();
    touchControls.classList.remove("playing");
    $("btnExeSecretDone").textContent = returnToDev ? "НАЗАД В DEV ROOM" : "В ГЛАВНОЕ МЕНЮ";
    showOverlay("exeSecret");
    stopBgm();
    playSfx("exe_static");
  }

  let exeGoVideoActive = false;
  let exeGoVideoCb = null;

  function finishExeGoVideo() {
    if (!exeGoVideoActive) return;
    exeGoVideoActive = false;
    const ov = $("exeGoVideoOverlay");
    const vid = $("exeGoVideo");
    if (vid) {
      try { vid.pause(); vid.currentTime = 0; } catch (_) {}
    }
    if (ov) ov.classList.remove("show");
    const cb = exeGoVideoCb;
    exeGoVideoCb = null;
    if (cb) cb();
  }

  function playExeGoVideo(onDone) {
    const ov = $("exeGoVideoOverlay");
    const vid = $("exeGoVideo");
    if (!ov || !vid) { if (onDone) onDone(); return; }
    stopBgm();
    exeGoVideoActive = true;
    exeGoVideoCb = onDone || null;
    ov.classList.add("show");
    vid.onended = finishExeGoVideo;
    vid.onerror = finishExeGoVideo;
    try {
      vid.currentTime = 0;
      const pr = vid.play();
      if (pr && pr.catch) pr.catch(() => finishExeGoVideo());
    } catch (_) {
      finishExeGoVideo();
    }
  }

  const _btnSkipExeVid = $("btnSkipExeGoVideo");
  if (_btnSkipExeVid) _btnSkipExeVid.onclick = finishExeGoVideo;

  function enterExeGameOver(godDeath = false) {
    mode = "exe_gameover";
    exeFailT = 0;
    exeGodDeath = Boolean(godDeath);
    const tEl = $("exeGameOverTitle");
    const sEl = $("exeGameOverSub");
    if (tEl && sEl) {
      if (exeGodDeath) {
        tEl.textContent = "СУД БОГА";
        tEl.style.color = "#ffd85a";
        sEl.textContent = "«ПУСТОТА ПОГЛОТИЛА ТЕБЯ, СМЕРТНЫЙ...»";
        sEl.style.color = "#ffd26c";
      } else {
        tEl.textContent = "ТЫ ПРОИГРАЛ...";
        tEl.style.color = "";
        sEl.textContent = "«ХОЧЕШЬ СЫГРАТЬ ЕЩЁ, СМЕРТНЫЙ?»";
        sEl.style.color = "#ffbdc0";
      }
    }
    touchControls.classList.remove("playing");
    showOverlay(null);
    playExeGoVideo(() => {
      if (mode !== "exe_gameover") return;
      showOverlay("exeGameOver");
      playBgm("exe_fail");
      playSfx("exe_laugh", exeGodDeath ? 0.72 : 1.0);
    });
  }

  function setExePopup() {
    // Playable build: zero battle callout popups or hints!
    if (exeArena) {
      exeArena.popup = "";
      exeArena.popupT = 0;
    }
    const el = $("exePopup");
    if (el) {
      el.textContent = "";
      el.style.display = "none";
    }
  }

  function updateExeHud() {
    if (!exeArena) return;
    const hp = Math.max(0, Math.min(3, exeArena.hearts));
    const ring = $("exeHpRing");
    if (ring) {
      if (exeArena.bstate.startsWith("grab_") || exeArena.bstate === "spike_impact") {
        ring.src = "./projekt/Assets/Sprites/hp_ring_exe.png";
        ring.className = "hp-ring-exe";
      } else {
        ring.src = `./projekt/Assets/Sprites/hp_ring_${hp}.png`;
        ring.className = `hp-ring-${hp}`;
      }
    }
    $("exeLives").textContent = `×${Math.max(0, exeArena.lives)}`;
    $("exeHpFill").style.width = `${Math.max(0, (exeArena.hp / (exeArena.maxHp || EXE_MAX_HP)) * 100)}%`;
    const st = $("exeStatus");
    if (st) {
      st.textContent = "";
      st.style.display = "none";
    }
  }

  function spawnExeRingBarrage(a) {
    a.bx = a.px < 290 ? 430 : 150;
    a.by = 104;
    const baseAng = Math.atan2(a.py - a.by, a.px - a.bx);
    for (let i = -2; i <= 2; i++) {
      const ang = baseAng + i * 0.21;
      a.orbs.push({ x: a.bx, y: a.by, vx: Math.cos(ang) * 245, vy: Math.sin(ang) * 245, life: 3.0 });
    }
    playSfx("exe_teleport", 1.28);
    setExePopup("КРОВАВЫЙ ЗАЛП!", "#ff4455", 1.0);
  }

  function enterVoidRingRealm(a) {
    a.realm = "void_ring";
    a.bstate = "god_realm_shift";
    a.realmTimer = 6.5;
    a.godFireT = 0.85;
    a.staticT = 0.45;
    a.flash = Math.max(a.flash, 0.92);
    a.orbs = [];
    a.waves = [];
    a.bolts = [];
    a.godBeams = [];
    a.healRing = { active: true, x: 288, y: 126, bob: 0 };
    a.px = 120;
    a.py = 166;
    a.vx = 0;
    a.vy = 0;
    playSfx("exe_static");
    playSfx("exe_teleport", 0.72);
  }

  function exitVoidRingRealm(a) {
    a.realm = "main";
    a.orbs = [];
    a.healRing.active = false;
    a.staticT = 0.35;
    a.flash = Math.max(a.flash, 0.65);
    playSfx("exe_teleport", 1.1);
  }

  function exeNextState() {
    const a = exeArena;
    const slots = [120, 290, 460];
    if (a.attackCount >= (a.godMode ? 3 : (a.phase === 2 ? 3 : 2)) && a.bstate !== "laugh") {
      a.bstate = "laugh";
      a.bt = a.godMode ? 1.35 : (a.phase === 1 ? 2.65 : 1.75);
      a.attackCount = 0;
      a.bvx = 0;
      a.bx = a.px < 290 ? 442 : 130;
      a.by = 236;
      a.bdir = a.px < a.bx ? -1 : 1;
      playSfx("exe_laugh");
      return;
    }
    if (a.godMode) {
      a.godCycle = a.godCycle || 0;
      const gp = a.godCycle % 4;
      a.godCycle += 1;
      a.attackCount += 1;
      if (gp === 0) {
        a.bstate = "god_x_slash";
        a.bx = 288;
        a.by = 92;
        a.bt = 1.25;
        a.godBeams = [48, 90, 132].map((deg) => ({ x: 288, y: 92, ang: (deg * Math.PI) / 180, warn: 0.65, life: 0.42 }));
        playSfx("exe_teleport", 1.35);
      } else if (gp === 1) {
        a.bstate = "god_meteor_rain";
        a.bx = 288;
        a.by = 68;
        a.bt = 2.05;
        a.godFireT = 0.05;
        a.bolts = [
          { x: Math.max(48, Math.min(480, a.px - 110)), t: 1.25, fired: false },
          { x: Math.max(48, Math.min(480, a.px + 110)), t: 1.50, fired: false },
        ];
        playSfx("lightning", 1.15);
      } else if (gp === 2) {
        enterVoidRingRealm(a);
      } else {
        a.bstate = "god_spiral_nova";
        a.bx = 288;
        a.by = 165;
        a.bt = 1.35;
        a.godFireT = 0.12;
        a.godWaveI = 0;
        playSfx("exe_teleport", 1.45);
      }
      return;
    }
    const r = Math.random();
    if (a.phase === 2) {
      if (r < 0.28) {
        a.dashLeft = 2;
        a.bstate = "double_lunge_warn";
        a.bt = 0.36;
        a.bx = a.px > 290 ? 72 : 464;
        a.by = 232;
        a.bdir = a.px > a.bx ? 1 : -1;
        a.attackCount += 1;
        playSfx("exe_teleport", 1.3);
        setExePopup("ДВОЙНОЙ РЫВОК!", "#ff4455", 1.0);
      } else if (r < 0.56) {
        a.bstate = "ring_barrage";
        a.bt = 1.08;
        a.attackCount += 1;
        spawnExeRingBarrage(a);
      } else if (r < 0.80) {
        a.bstate = "storm";
        a.bt = 1.48;
        a.bvx = 0;
        a.by = 120;
        a.attackCount += 1;
        for (const offset of [-110, 0, 110, 210]) {
          a.bolts.push({ x: Math.max(40, Math.min(480, a.px + offset)), t: 0.65 + (offset + 110) * 0.001, fired: false });
        }
        playSfx("lightning");
        setExePopup("ШКВАЛ МОЛНИЙ!", "#ff3848", 1.0);
      } else {
        a.bstate = "chase";
        a.bt = 1.18;
        a.bx = slots[Math.floor(Math.random() * slots.length)];
        a.by = 158;
        a.targetY = 230;
        a.attackCount += 1;
        playSfx("exe_teleport", 1.25);
      }
      return;
    }
    if (r < 0.55) {
      a.bstate = "lunge_warn";
      a.bt = 0.68;
      a.bvx = 0;
      a.bx = a.px < 290 ? 464 : 80;
      a.by = 236;
      a.bdir = a.px > a.bx ? 1 : -1;
      a.lungeHit = false;
      playSfx("exe_teleport");
    } else {
      a.bstate = "chase";
      a.bt = 1.8;
      a.bx = slots[Math.floor(Math.random() * slots.length)];
      a.by = 162;
      a.targetY = 230;
      a.attackCount += 1;
      playSfx("exe_teleport");
    }
  }

  function damageExeHero(msg) {
    const a = exeArena;
    if (!a || a.inv > 0 || a.dead || a.bstate === "dying" || a.bstate.startsWith("grab_") || a.bstate === "spike_impact") return;
    a.tauntT = 0;
    a.hearts -= 1;
    a.inv = 1.35;
    a.hurtT = 0.28;
    a.shake = 0.25;
    a.vy = -210;
    a.vx = -a.facing * 110;
    playSfx("hurt");
    setExePopup(msg || "УДАР!", "#ff5868", 0.9);
    if (a.hearts <= 0) {
      a.lives -= 1;
      if (a.lives <= 0) {
        a.dead = true;
        a.waves = [];
        a.bolts = [];
        a.orbs = [];
        a.godBeams = [];
        a.afterimages = [];
        a.fakeLives = [];
        a.phantoms = [];
        a.cinemaBar = 0;
        a.cinemaFade = 0;
        a.cinemaZoom = 1;
        if (a.realm === "void_ring") exitVoidRingRealm(a);
        if ($("exeHpBox")) $("exeHpBox").style.display = "none";
        stopBgm();
        a.throwSfxPlayed = false;
        a.grabHeroX = Math.max(42, Math.min(466, a.px));
        a.grabHeroY = Math.max(92, Math.min(240, a.py));
        a.grabExeStartX = a.bx;
        a.grabExeStartY = a.by;
        a.grabFlyP = 0;
        const sideOff = a.bx < a.grabHeroX ? -24 : 24;
        const dist = Math.hypot(a.grabHeroX + sideOff - a.bx, a.grabHeroY - 4 - a.by);
        a.grabFlyDur = Math.max(0.28, Math.min(0.56, dist / 540));
        a.bdir = a.grabHeroX >= a.bx ? 1 : -1;
        a.bstate = "grab_fly_in";
        a.bt = a.grabFlyDur;
        a.cinemaSub = a.godMode ? "ТЫ ОСМЕЛИЛСЯ БРОСИТЬ ВЫЗОВ БОГУ..." : "СТОЙ НА МЕСТЕ...";
        a.staticT = a.godMode ? 0.34 : 0.18;
        a.flash = Math.max(a.flash, a.godMode ? 0.65 : 0.42);
        playSfx(a.godMode ? "exe_static" : "exe_teleport", a.godMode ? 0.72 : 1.18);
        updateExeHud();
        return;
      }
      a.hearts = MAX_HEALTH;
      a.px = 130;
      a.py = 244;
      a.vx = 0;
      a.vy = 0;
      a.inv = 1.8;
      playSfx("life_lost");
      setExePopup(`ПОТЕРЯНА ЖИЗНЬ! Осталось: ${a.lives}`, "#ff8866", 1.4);
      updateExeMusic();
    }
    updateExeHud();
  }

  function isExeHeroGrabbed(a) {
    return !a || a.dead || a.bstate === "dying" || a.bstate.startsWith("grab_") || a.bstate === "spike_impact" || a.bstate.startsWith("secret_") || a.bstate.startsWith("god_exec_") || a.bstate.startsWith("hm_win_");
  }

  function shatterExeBossBar() {
    const a = exeArena;
    if (!a || a.barShattered) return;
    a.barShattered = true;
    const box = $("exeHpBox");
    if (box) box.style.display = "none";
    const palette = ["#ff2e47", "#38293d", "#ffe09e", "#f2f2fa"];
    for (let i = 0; i < 44; i++) {
      const maxLf = 0.75 + Math.random() * 0.70;
      a.barShards.push({
        x: 336 + Math.random() * 480,
        y: 590 + Math.random() * 42,
        vx: (Math.random() - 0.5) * 260,
        vy: -420 + Math.random() * 350,
        w: 8 + Math.random() * 16,
        h: 6 + Math.random() * 10,
        rot: Math.random() * Math.PI * 2,
        rv: (Math.random() - 0.5) * 22,
        col: palette[Math.floor(Math.random() * palette.length)],
        life: maxLf,
        maxLife: maxLf,
      });
    }
  }

  function updateExeArena(dt) {
    const a = exeArena;
    if (!a) return;
    if (a.inv > 0) a.inv = Math.max(0, a.inv - dt);
    if (a.hurtT > 0) a.hurtT = Math.max(0, a.hurtT - dt);
    if (a.bflash > 0) a.bflash = Math.max(0, a.bflash - dt);
    if (a.shake > 0) a.shake = Math.max(0, a.shake - dt);
    if (a.staticT > 0) a.staticT = Math.max(0, a.staticT - dt);
    if (a.glitchT > 0) a.glitchT = Math.max(0, a.glitchT - dt);
    if (a.flash > 0) a.flash = Math.max(0, a.flash - dt * 2.2);
    if (a.hitStopT > 0) {
      a.hitStopT = Math.max(0, a.hitStopT - dt);
      return;
    }
    // Update crumbling Boss HP Bar shards
    for (let i = a.barShards.length - 1; i >= 0; i--) {
      const sh = a.barShards[i];
      sh.x += sh.vx * dt;
      sh.y += sh.vy * dt;
      sh.vy += 920 * dt;
      sh.rot += sh.rv * dt;
      sh.life -= dt;
      if (sh.life <= 0) a.barShards.splice(i, 1);
    }
    // Keep top/bottom HUD clear during cinematic letterbox cutscenes
    const topEl = $("exeTopBar");
    if (topEl) {
      const hideTop = a.bstate.startsWith("secret_") || a.bstate.startsWith("grab_") || a.bstate === "spike_impact" || a.bstate.startsWith("god_exec_") || a.bstate.startsWith("hm_win_");
      const curOp = parseFloat(topEl.style.opacity || "1");
      const nextOp = hideTop ? Math.max(0, curOp - dt * 3.8) : Math.min(1, curOp + dt * 4.0);
      topEl.style.opacity = String(nextOp);
      topEl.style.pointerEvents = nextOp > 0.1 ? "" : "none";
    }
    // Rising ambient hellfire embers / ash
    const eSpd = a.phase === 2 ? 1.65 : 1.0;
    for (const em of a.embers) {
      em.y += em.vy * eSpd * dt;
      em.x += (em.vx + Math.sin(animTime * 2.4 + em.ph) * 10) * dt;
      if (em.y < -6) { em.x = Math.random() * CAM_W; em.y = 264; }
      if (em.x < -6) em.x = CAM_W + 6;
      else if (em.x > CAM_W + 6) em.x = -6;
    }

    // Fade afterimages & update Last Life blackout!
    for (let i = a.afterimages.length - 1; i >= 0; i--) {
      a.afterimages[i].a -= dt * 2.6;
      if (a.afterimages[i].a <= 0) a.afterimages.splice(i, 1);
    }
    a.lightsOut = (a.lives === 1) && !a.bstate.startsWith("secret_") && !a.bstate.startsWith("hm_win_") && !a.bstate.startsWith("god_exec_");
    if (a.bstate.startsWith("secret_") || a.bstate.startsWith("hm_win_")) {
      a.lightsAlpha += (0.30 - a.lightsAlpha) * Math.min(1, dt * 3.0);
      a.phantoms = [];
      a.fakeLives = [];
    } else if (a.lightsOut) {
      a.lightsAlpha = Math.min(0.955, a.lightsAlpha + dt * 2.1);
      if (!a.lightsAnnounced) {
        a.lightsAnnounced = true;
        playSfx("lamp_off");
        setExePopup("ПОСЛЕДНЯЯ ЖИЗНЬ! СВЕТ ПОГАС...", "#ff3848", 1.8);
      }
      a.phantomCd -= dt;
      if (a.phantomCd <= 0) {
        a.phantomCd = 0.11 + Math.random() * 0.18;
        const poses = ["exe_grin_0", "exe_grin_1", "exe_laugh_0", "exe_laugh_1", "exe_taunt_0", "exe_taunt_1", "exe_taunt_2", "exe_idle_0", "exe_chase_0"];
        const cnt = 2 + Math.floor(Math.random() * 3); // 2..4 harmless fakes at once!
        for (let k = 0; k < cnt; k++) {
          const lf = 0.10 + Math.random() * 0.14;
          a.phantoms.push({
            x: 34 + Math.random() * 508,
            y: 58 + Math.random() * 182,
            dir: Math.random() < 0.5 ? -1 : 1,
            s: poses[Math.floor(Math.random() * poses.length)],
            sc: 0.95 + Math.random() * 0.70,
            a: 0.08 + Math.random() * 0.14,
            life: lf,
            maxLife: lf,
          });
        }
      }
      // Fake 1UP life traps during Last Life (explode & knock back hard — ZERO damage!)
      a.fakeLifeCd -= dt;
      if (a.fakeLifeCd <= 0 && a.fakeLives.length < 2 && !isExeHeroGrabbed(a)) {
        a.fakeLifeCd = 3.8 + Math.random() * 2.2;
        const spots = [[149, 164], [431, 164], [190, 232], [310, 232], [390, 232]];
        const [sx, sy] = spots[Math.floor(Math.random() * spots.length)];
        a.fakeLives.push({ x: sx, y: sy, life: 5.5, bob: Math.random() * Math.PI * 2 });
      }
    } else {
      a.lightsAlpha = Math.max(0, a.lightsAlpha - dt * 2.5);
      a.phantoms = [];
      a.fakeLives = [];
    }
    for (let i = a.phantoms.length - 1; i >= 0; i--) {
      a.phantoms[i].life -= dt;
      if (a.phantoms[i].life <= 0) a.phantoms.splice(i, 1);
    }
    for (let i = a.blastRings.length - 1; i >= 0; i--) {
      const br = a.blastRings[i];
      br.life -= dt;
      const p = 1 - Math.max(0, Math.min(1, br.life / Math.max(0.01, br.maxLife)));
      br.r = 6 + (br.maxR - 6) * p;
      if (br.life <= 0) a.blastRings.splice(i, 1);
    }
    for (let i = a.fakeLives.length - 1; i >= 0; i--) {
      const fl = a.fakeLives[i];
      fl.life -= dt;
      fl.bob += dt * 5.2;
      if (fl.life <= 0) {
        a.fakeLives.splice(i, 1);
      } else if (!isExeHeroGrabbed(a) && Math.hypot(fl.x - a.px, fl.y - a.py) < 24) {
        const pushDir = a.px < fl.x ? -1 : 1;
        a.vx = pushDir * 340;
        a.vy = -310;
        a.onGround = false;
        a.shake = Math.max(a.shake, 0.42);
        a.flash = Math.max(a.flash, 0.55);
        playSfx("exe_static");
        playSfx("exe_laugh", 1.08);
        a.blastRings.push({ x: fl.x, y: fl.y, r: 6, maxR: 76, life: 0.42, maxLife: 0.42, col: "#ff3850" });
        for (let k = 0; k < 22; k++) {
          a.sparks.push({
            x: fl.x, y: fl.y,
            vx: (Math.random() - 0.5) * 420,
            vy: -260 + Math.random() * 300,
            life: 0.35 + Math.random() * 0.3,
          });
        }
        setExePopup("ОБМАНКА! ХА-ХА!", "#7aff94", 1.25);
        a.fakeLives.splice(i, 1);
      }
    }

    // Update crimson barrage orbs
    for (let i = a.orbs.length - 1; i >= 0; i--) {
      const ob = a.orbs[i];
      ob.x += ob.vx * dt;
      ob.y += ob.vy * dt;
      ob.life -= dt;
      if (Math.hypot(ob.x - a.px, ob.y - a.py) < 15) {
        damageExeHero("КРОВАВЫЙ ЗАЛП!");
        a.orbs.splice(i, 1);
        if (isExeHeroGrabbed(a)) { updateExeHud(); return; }
      } else if (ob.life <= 0 || ob.x < -16 || ob.x > 592 || ob.y > 300) {
        a.orbs.splice(i, 1);
      }
    }

    // Update spike impact sparks
    for (let i = a.sparks.length - 1; i >= 0; i--) {
      const sp = a.sparks[i];
      sp.x += sp.vx * dt;
      sp.y += sp.vy * dt;
      sp.vy += 420 * dt;
      sp.life -= dt;
      if (sp.life <= 0) a.sparks.splice(i, 1);
    }

    // Special Phase 3 ("Режим Бога") Execution Death Cutscene!
    if (a.bstate.startsWith("god_exec_")) {
      a.bt -= dt;
      a.cinemaBar = Math.min(36, a.cinemaBar + dt * 110);
      if (!a.godMist) a.godMist = [];
      for (let i = a.godMist.length - 1; i >= 0; i--) {
        const mp = a.godMist[i];
        mp.x += mp.vx * dt + Math.sin(animTime * 4.2 + mp.ph) * 16 * dt;
        mp.y += mp.vy * dt;
        mp.vx *= 1 - Math.min(1, dt * 1.15);
        mp.vy -= 18 * dt;
        mp.rot += mp.rv * dt;
        mp.sz += dt * 24;
        mp.life -= dt;
        if (mp.life <= 0) a.godMist.splice(i, 1);
      }
      if (a.bstate === "god_exec_rise") {
        a.cinemaZoom = Math.min(1.24, a.cinemaZoom + dt * 0.22);
        a.godExecHeroX += (288 - a.godExecHeroX) * Math.min(1, dt * 3.2);
        a.godExecHeroY += (188 - a.godExecHeroY) * Math.min(1, dt * 3.2);
        if (a.bt <= 0) {
          a.bstate = "god_exec_sigil";
          a.bt = 1.55;
          a.cinemaSub = "ТВОЯ ДУША ПРИНАДЛЕЖИТ ПУСТОТЕ.";
          a.shake = Math.max(a.shake, 0.30);
          playSfx("exe_laugh", 0.76);
          playSfx("lightning", 0.80);
        }
      } else if (a.bstate === "god_exec_sigil") {
        a.cinemaZoom = Math.min(1.34, a.cinemaZoom + dt * 0.08);
        a.shake = Math.max(a.shake, 0.18 + (1.55 - Math.max(0, a.bt)) * 0.14);
        if (a.bt <= 0) {
          a.bstate = "god_exec_smite";
          a.bt = 1.65;
          a.flash = 1.75;
          a.shake = 0.88;
          a.cinemaSub = "ИСПЕПЕЛЁН. НИ ПРАХА, НИ СЛЕДА.";
          const vx0 = a.godExecHeroX, vy0 = a.godExecHeroY;
          a.godExecHeroY = 210;
          a.godMist = [];
          a.godMistCd = 0.05;
          a.blastRings.push({ x: vx0, y: vy0, r: 12, maxR: 200, life: 0.65, maxLife: 0.65, col: "#ffffff" });
          a.blastRings.push({ x: vx0, y: vy0, r: 8, maxR: 170, life: 0.58, maxLife: 0.58, col: "#ff294c" });
          a.blastRings.push({ x: vx0, y: vy0, r: 6, maxR: 140, life: 0.52, maxLife: 0.52, col: "#ffd13d" });
          for (let mk = 0; mk < 38; mk++) {
            const angM = Math.random() * Math.PI * 2;
            const spdM = 18 + Math.random() * 155;
            const mLife = 1.15 + Math.random() * 1.2;
            a.godMist.push({
              x: vx0 + (Math.random() - 0.5) * 32,
              y: vy0 + (Math.random() - 0.5) * 36,
              vx: Math.cos(angM) * spdM,
              vy: Math.sin(angM) * spdM * 0.85 - (18 + Math.random() * 50),
              sz: 18 + Math.random() * 20,
              rot: Math.random() * Math.PI * 2,
              rv: (Math.random() - 0.5) * 3.6,
              ph: Math.random() * Math.PI * 2,
              life: mLife,
              maxLife: mLife,
              f: Math.floor(Math.random() * 3),
            });
          }
          for (let gk = 0; gk < 56; gk++) {
            a.sparks.push({
              x: vx0 + (Math.random() - 0.5) * 32,
              y: vy0 + (Math.random() - 0.5) * 32,
              vx: (Math.random() - 0.5) * 580,
              vy: -320 + Math.random() * 460,
              life: 0.55 + Math.random() * 0.75,
            });
          }
          playSfx("death_spikes");
          playSfx("boss_defeat");
          playSfx("exe_static");
        }
      } else if (a.bstate === "god_exec_smite") {
        a.cinemaZoom = Math.max(1.14, a.cinemaZoom - dt * 0.20);
        a.godMistCd = (a.godMistCd || 0) - dt;
        if (a.godMistCd <= 0) {
          a.godMistCd = 0.08;
          const wl = 0.95 + Math.random() * 0.7;
          a.godMist.push({
            x: 288 + (Math.random() - 0.5) * 56,
            y: 232 + (Math.random() - 0.5) * 20,
            vx: (Math.random() - 0.5) * 60,
            vy: -(24 + Math.random() * 34),
            sz: 18 + Math.random() * 14,
            rot: Math.random() * Math.PI * 2,
            rv: (Math.random() - 0.5) * 2.8,
            ph: Math.random() * Math.PI * 2,
            life: wl,
            maxLife: wl,
            f: Math.floor(Math.random() * 3),
          });
        }
        if (a.bt <= 0) {
          a.bstate = "god_exec_fade";
          a.bt = 0.95;
        }
      } else if (a.bstate === "god_exec_fade") {
        a.cinemaFade = Math.min(1, a.cinemaFade + dt * 1.18);
        if (a.bt <= 0) enterExeGameOver(true);
      }
      updateExeHud();
      return;
    }

    // New Hardmode Godfall Victory Cutscene!
    if (a.bstate.startsWith("hm_win_")) {
      a.bt -= dt;
      a.cinemaBar = Math.min(34, a.cinemaBar + dt * 105);
      for (let i = a.hmWinShards.length - 1; i >= 0; i--) {
        const sh = a.hmWinShards[i];
        sh.x += sh.vx * dt;
        sh.y += sh.vy * dt;
        sh.vy += (a.bstate === "hm_win_ascend" || a.bstate === "hm_win_dawn" ? 120 : 280) * dt;
        sh.rot += sh.rv * dt;
        sh.life -= dt;
        if (sh.life <= 0) a.hmWinShards.splice(i, 1);
      }
      if (a.bstate === "hm_win_crack") {
        a.cinemaZoom = Math.min(1.18, a.cinemaZoom + dt * 0.14);
        a.bx = 372 + Math.sin(animTime * 48) * 5;
        a.by = 162 + Math.cos(animTime * 38) * 3;
        a.shake = Math.max(a.shake, 0.18);
        if (a.bt <= 0) {
          a.bstate = "hm_win_shatter";
          a.bt = 1.85;
          a.flash = 1.45;
          a.shake = 0.78;
          a.cinemaSub = "Я ВЕРНУСЬ... ИЗ САМОЙ... ПУСТОТЫ...";
          a.blastRings.push({ x: a.bx, y: a.by, r: 12, maxR: 240, life: 0.85, maxLife: 0.85, col: "#ffe66b" });
          a.blastRings.push({ x: a.bx, y: a.by, r: 8, maxR: 195, life: 0.72, maxLife: 0.72, col: "#ffffff" });
          a.blastRings.push({ x: a.bx, y: a.by, r: 6, maxR: 150, life: 0.58, maxLife: 0.58, col: "#ff3860" });
          for (let wk = 0; wk < 64; wk++) {
            const wcol = wk % 3 !== 0 ? "#ffdb47" : (wk % 2 === 0 ? "#ff3860" : "#ffffff");
            a.hmWinShards.push({
              x: a.bx + (Math.random() - 0.5) * 32,
              y: a.by + (Math.random() - 0.5) * 40,
              vx: (Math.random() - 0.5) * 520,
              vy: -290 + Math.random() * 350,
              w: 3 + Math.random() * 5,
              h: 3 + Math.random() * 5,
              rot: Math.random() * Math.PI * 2,
              rv: (Math.random() - 0.5) * 20,
              col: wcol,
              life: 0.85 + Math.random() * 0.90,
              maxLife: 1.75,
            });
          }
          playSfx("boss_defeat");
          playSfx("lightning", 1.35);
          playSfx("exe_teleport", 0.60);
        }
      } else if (a.bstate === "hm_win_shatter") {
        a.hmWinExeA = Math.max(0, a.hmWinExeA - dt * 0.62);
        a.by -= dt * 34;
        a.cinemaZoom = Math.max(1.04, a.cinemaZoom - dt * 0.10);
        if (a.bt <= 0) {
          a.bstate = "hm_win_ascend";
          a.bt = 2.10;
          a.hmWinRingY = 42;
          a.cinemaSub = "РЕЖИМ БОГА СВЕРГНУТ.";
          playSfx("powerup");
          playBgm("ending_good");
        }
      } else if (a.bstate === "hm_win_ascend") {
        a.hmWinRingY += (198 - a.hmWinRingY) * Math.min(1, dt * 2.2);
        a.hmWinHeroX += (258 - a.hmWinHeroX) * Math.min(1, dt * 2.4);
        if (a.bt <= 0) {
          a.bstate = "hm_win_dawn";
          a.bt = 2.55;
          a.blastRings.push({ x: 288, y: 198, r: 10, maxR: 210, life: 0.90, maxLife: 0.90, col: "#6bffb8" });
          for (let pk = 0; pk < 44; pk++) {
            a.hmWinShards.push({
              x: 288 + (Math.random() - 0.5) * 40,
              y: 198 + (Math.random() - 0.5) * 32,
              vx: (Math.random() - 0.5) * 360,
              vy: -220 + Math.random() * 190,
              w: 3 + Math.random() * 3,
              h: 3 + Math.random() * 3,
              rot: Math.random() * Math.PI * 2,
              rv: (Math.random() - 0.5) * 12,
              col: pk % 2 === 0 ? "#ffeb7a" : "#7affbd",
              life: 1.1 + Math.random() * 1.1,
              maxLife: 2.2,
            });
          }
        }
      } else if (a.bstate === "hm_win_dawn") {
        if (a.bt < 1.0) a.hmWinDawnA = Math.min(0.88, a.hmWinDawnA + dt * 0.92);
        if (a.bt <= 0) enterExeOutro(true);
      }
      updateExeHud();
      return;
    }

    // Secret Last-Life Victory Cutscene (Zeike drops a giant orange -> TV static -> "Как мы сюда попали?")
    if (a.bstate.startsWith("secret_")) {
      a.bt -= dt;
      a.cinemaBar = Math.min(32, a.cinemaBar + dt * 105);
      for (let i = a.orangeSparks.length - 1; i >= 0; i--) {
        const sp = a.orangeSparks[i];
        sp.x += sp.vx * dt;
        sp.y += sp.vy * dt;
        sp.vy += 420 * dt;
        sp.life -= dt;
        if (sp.life <= 0) a.orangeSparks.splice(i, 1);
      }
      if (a.bstate === "secret_breath") {
        a.cinemaZoom = Math.min(1.06, a.cinemaZoom + dt * 0.14);
        a.secretHeroX += (288 - a.secretHeroX) * Math.min(1, dt * 3.8);
        a.secretHeroY += (240 - a.secretHeroY) * Math.min(1, dt * 3.8);
        if (a.bt <= 0) {
          a.bstate = "secret_zeike_appear";
          a.bt = 1.65;
          a.secretOrangeY = 84;
          a.secretOrangeVy = 0;
          a.secretOrangeHit = false;
          a.cinemaSub = "...Что? Кто это там наверху?!";
          playSfx("exe_teleport", 0.72);
          setExePopup("КТО ЭТО?!", "#ffc74d", 1.5);
        }
      } else if (a.bstate === "secret_zeike_appear") {
        a.cinemaZoom = Math.min(1.06, a.cinemaZoom + dt * 0.06);
        if (a.bt <= 0) {
          a.bstate = "secret_orange_drop";
          a.bt = 1.30;
          a.cinemaSub = "ОЙ.";
          setExePopup("БЕРЕГИСЬ!", "#ff992e", 1.2);
        }
      } else if (a.bstate === "secret_orange_drop") {
        if (!a.secretOrangeHit) {
          a.secretOrangeVy += 980 * dt;
          a.secretOrangeY += a.secretOrangeVy * dt;
          if (a.secretOrangeY >= 224) {
            a.secretOrangeY = 224;
            a.secretOrangeHit = true;
            a.flash = 1.15;
            a.shake = 0.62;
            a.cinemaSub = "*ХРЯСЬ!*";
            a.cinemaZoom = 1.04;
            playSfx("orange_drop");
            a.blastRings.push({ x: 288, y: 236, r: 10, maxR: 135, life: 0.58, maxLife: 0.58, col: "rgba(255, 158, 30, 0.98)" });
            for (let k = 0; k < 38; k++) {
              a.orangeSparks.push({
                x: 288 + (Math.random() - 0.5) * 36,
                y: 232 + (Math.random() - 0.5) * 18,
                vx: (Math.random() - 0.5) * 480,
                vy: -45 - Math.random() * 245,
                life: 0.45 + Math.random() * 0.6,
              });
            }
          }
        } else {
          a.cinemaZoom = Math.max(1.02, a.cinemaZoom - dt * 0.14);
        }
        if (a.bt <= 0) {
          a.bstate = "secret_static";
          a.bt = 1.30;
          a.secretStaticA = 0;
          a.cinemaSub = "";
          playSfx("exe_static");
        }
      } else if (a.bstate === "secret_static") {
        a.secretStaticA = Math.min(1.0, a.secretStaticA + dt * 1.45);
        if (a.bt <= 0) {
          enterExeSecretEnding();
          return;
        }
      }
      updateExeHud();
      return;
    }

    // Cinematic Defeat Sequence: Approach -> Zoom & Laugh (exe_grab_hold_0/1) -> Throw (exe_throw) -> Impact -> Fade!
    if (a.bstate.startsWith("grab_") || a.bstate === "spike_impact") {
      a.bt -= dt;
      a.cinemaBar = Math.min(38, a.cinemaBar + dt * 115);
      if (a.bstate === "grab_fly_in") {
        a.grabFlyP = Math.min(1, a.grabFlyP + dt / Math.max(0.12, a.grabFlyDur));
        const easeP = 1 - Math.pow(1 - a.grabFlyP, 2.4);
        const sideOff = a.grabExeStartX < a.grabHeroX ? -24 : 24;
        const cx = a.grabHeroX + sideOff;
        const cy = a.grabHeroY - 4;
        a.bx = a.grabExeStartX + (cx - a.grabExeStartX) * easeP;
        a.by = a.grabExeStartY + (cy - a.grabExeStartY) * easeP - 18 * Math.sin(a.grabFlyP * Math.PI);
        a.bdir = a.grabHeroX >= a.bx ? 1 : -1;
        a.cinemaZoom = Math.min(1.26, a.cinemaZoom + dt * 0.52);
        if (Math.floor(animTime * 28) % 2 === 0) a.afterimages.push({ x: a.bx, y: a.by, dir: a.bdir, s: "exe_lunge_1", a: 0.62 });
        if (a.grabFlyP >= 1) {
          a.bx = cx;
          a.by = cy;
          a.flash = 0.72;
          a.shake = 0.36;
          a.blastRings.push({ x: a.grabHeroX, y: a.grabHeroY, r: 6, maxR: 68, life: 0.34, maxLife: 0.34, col: "#ff384c" });
          playSfx("exe_hit", 0.92);
          if (a.godMode) {
            a.bstate = "god_exec_rise";
            a.bt = 1.45;
            a.godExecHeroX = a.grabHeroX;
            a.godExecHeroY = a.grabHeroY;
            a.bx = 288;
            a.by = 92;
            a.bdir = 1;
            a.staticT = 0.45;
            a.flash = Math.max(a.flash, 0.90);
            playSfx("exe_static");
            playSfx("exe_teleport", 0.65);
          } else {
            a.bstate = "grab_approach";
            a.bt = 0.30;
            a.cinemaSub = "ПОПАЛСЯ!";
          }
        }
      } else if (a.bstate === "grab_approach") {
        a.cinemaZoom = Math.min(1.38, a.cinemaZoom + dt * 1.1);
        a.grabHeroX = a.bx + 24 * a.bdir;
        a.grabHeroY = a.by - 3;
        if (a.bt <= 0) {
          a.bstate = "grab_taunt";
          a.bt = 1.65;
          a.bdir = 1;
          a.grabTauntBaseX = Math.max(76, Math.min(392, a.bx));
          a.grabTauntBaseY = Math.min(224, a.by);
          a.cinemaSub = "ХА-ХА-ХА... ПРЯМО НА ШИПЫ!";
          playSfx("exe_laugh");
          setExePopup("ХА-ХА-ХА! НА ШИПЫ!", "#ff3846", 1.5);
        }
      } else if (a.bstate === "grab_taunt") {
        a.bdir = 1;
        a.bx += (a.grabTauntBaseX - a.bx) * Math.min(1, dt * 3.8);
        a.by += (a.grabTauntBaseY - a.by) * Math.min(1, dt * 3.8);
        a.cinemaZoom = Math.min(1.48, a.cinemaZoom + dt * 0.16);
        a.grabHeroX = a.bx + 24;
        a.grabHeroY = a.by - 3 + Math.sin(animTime * 28) * 3;
        if (a.bt <= 0) {
          a.bstate = "grab_throw";
          a.bt = 0.62;
          a.throwP = 0;
          a.throwStartX = a.grabHeroX;
          a.throwStartY = a.grabHeroY;
          a.cinemaSub = "ПРОЩАЙ.";
          if (!a.throwSfxPlayed) {
            a.throwSfxPlayed = true;
            playSfx("death_fall", 1.15);
          }
        }
      } else if (a.bstate === "grab_throw") {
        a.throwP = Math.min(1, a.throwP + dt / 0.62);
        a.cinemaZoom = Math.max(1.12, a.cinemaZoom - dt * 0.65);
        a.grabHeroX = a.throwStartX + (EXE_SPIKE_TARGET.x - a.throwStartX) * a.throwP;
        a.grabHeroY = a.throwStartY + (EXE_SPIKE_TARGET.y - a.throwStartY) * a.throwP - 104 * Math.sin(a.throwP * Math.PI);
        if (a.throwP >= 1) {
          a.bstate = "spike_impact";
          a.bt = 1.55;
          a.grabHeroX = EXE_SPIKE_TARGET.x;
          a.grabHeroY = EXE_SPIKE_TARGET.y;
          a.flash = 1.25;
          a.shake = 0.72;
          a.cinemaSub = "КОНЕЦ ИГРЫ.";
          a.blastRings.push({ x: EXE_SPIKE_TARGET.x, y: EXE_SPIKE_TARGET.y, r: 8, maxR: 120, life: 0.55, maxLife: 0.55, col: "#ff2e44" });
          playSfx("death_spikes");
          setExePopup("ПРОИГРЫШ...", "#ff2638", 1.5);
          for (let k = 0; k < 34; k++) {
            a.sparks.push({
              x: EXE_SPIKE_TARGET.x + (Math.random() - 0.5) * 24,
              y: EXE_SPIKE_TARGET.y + (Math.random() - 0.5) * 12,
              vx: -210 + Math.random() * 350,
              vy: -280 + Math.random() * 240,
              life: 0.45 + Math.random() * 0.6,
            });
          }
        }
      } else if (a.bstate === "spike_impact") {
        if (a.bt < 0.75) a.cinemaFade = Math.min(1, a.cinemaFade + dt * 1.45);
        if (a.bt <= 0) enterExeGameOver();
      }
      updateExeHud();
      return;
    }

    // Player physics (Arena floor y=260, hero bottom=y+16 -> y=244; two platforms y=184)
    if (a.dropkickCd > 0) a.dropkickCd = Math.max(0, a.dropkickCd - dt);
    if (a.recoilT > 0) a.recoilT = Math.max(0, a.recoilT - dt);
    if (a.tauntCd > 0) a.tauntCd = Math.max(0, a.tauntCd - dt);
    if (a.tauntFlash > 0) a.tauntFlash = Math.max(0, a.tauntFlash - dt);
    if (a.tauntT > 0) a.tauntT = Math.max(0, a.tauntT - dt);
    a.tauntScale = Math.max(0, a.tauntScale - dt * 5.0);
    if (tauntPressedThisFrame && a.tauntCd <= 0 && a.dropkickT <= 0 && a.hurtT <= 0) {
      if (a.lives === 1) {
        a.tauntKey = "hero_taunt_panic";
        a.tauntPanic = true;
        playSfx("taunt", 0.82);
      } else {
        a.tauntKey = `hero_taunt_${tauntCycleIdx}`;
        tauntCycleIdx = (tauntCycleIdx + 1) % 3;
        a.tauntPanic = false;
        playSfx("taunt", 0.96 + Math.random() * 0.12);
      }
      a.tauntT = 0.38;
      a.tauntCd = 0.48;
      a.tauntFlash = 0.34;
      a.tauntScale = 1.0;
    }
    const dir = (keys.right ? 1 : 0) - (keys.left ? 1 : 0);
    if (a.dropkickT > 0) {
      a.dropkickT -= dt;
      a.vx = a.dropkickDir * 345;
      a.vy = Math.min(120, a.vy + GRAVITY * 0.25 * dt);
      const hitEdge = (a.px <= 26 && a.dropkickDir < 0) || (a.px >= 554 && a.dropkickDir > 0);
      if (hitEdge) {
        a.dropkickT = 0;
        a.vx = 0;
      } else if (a.dropkickT <= 0) {
        a.dropkickT = 0;
        a.vx *= 0.45;
      }
    } else if (a.hurtT <= 0 && a.recoilT <= 0) {
      if (a.onGround && dir !== 0 && Math.abs(a.vx) > 85 && Math.sign(dir) !== Math.sign(a.vx)) {
        a.skidTimer = 0.14;
      }
      const target = dir * BASE_SPEED * 1.05;
      a.vx = a.vx < target ? Math.min(target, a.vx + 1500 * dt) : Math.max(target, a.vx - 1500 * dt);
      if (dir !== 0) a.facing = dir;
    }
    if (a.onGround) {
      if (!a.wasOnGround) { a.landTimer = 0.11; a.doubleJumping = false; }
      a.coyote = 0.1;
      a.jumpsLeft = 2;
      a.dropkickUsedAir = false;
    } else {
      a.coyote = Math.max(0, a.coyote - dt);
    }
    a.wasOnGround = a.onGround;
    if (a.landTimer > 0) a.landTimer = Math.max(0, a.landTimer - dt);
    if (a.skidTimer > 0) a.skidTimer = Math.max(0, a.skidTimer - dt);
    if (jumpPressedThisFrame) {
      if (keys.down && a.dropkickCd <= 0 && a.dropkickT <= 0 && !a.dropkickUsedAir && a.hurtT <= 0) {
        a.dropkickT = 0.28;
        a.dropkickCd = 0.48;
        a.dropkickUsedAir = true;
        a.recoilT = 0;
        a.dropkickDir = a.facing;
        a.vx = a.dropkickDir * 345;
        a.vy = -95;
        a.onGround = false;
        a.coyote = 0;
        a.jumpBuf = 0;
        a.doubleJumping = false;
        playSfx("dropkick");
      } else {
        a.jumpBuf = 0.12;
      }
    } else a.jumpBuf = Math.max(0, a.jumpBuf - dt);
    if (a.jumpBuf > 0 && a.dropkickT <= 0) {
      if (a.coyote > 0) {
        a.vy = JUMP_VEL * 1.04;
        a.onGround = false;
        a.coyote = 0;
        a.jumpBuf = 0;
        a.jumpsLeft = 1;
        a.doubleJumping = false;
        playSfx("jump");
      } else if (a.jumpsLeft > 0) {
        a.vy = JUMP_VEL * 0.96;
        a.onGround = false;
        a.jumpBuf = 0;
        a.jumpsLeft -= 1;
        a.doubleJumping = true;
        playSfx("double_jump", 1.12);
      }
    }
    if (!keys.jump && a.dropkickT <= 0 && a.vy < -120) a.vy *= 0.65;
    if (a.dropkickT <= 0) a.vy = Math.min(MAX_FALL, a.vy + GRAVITY * dt);

    const prevBot = a.py + 16;
    a.px = Math.max(24, Math.min(556, a.px + a.vx * dt));
    a.py += a.vy * dt;
    a.onGround = false;
    // Two dodging platforms: [88..210] and [370..492] top at y=184 (+ Void Ring center platform [244..332] top at y=148)
    if (a.vy >= 0 && prevBot <= 188 && a.py + 16 >= 184) {
      if ((a.px >= 82 && a.px <= 216) || (a.px >= 364 && a.px <= 498)) {
        a.py = 168;
        a.vy = 0;
        a.onGround = true;
      }
    }
    if (a.realm === "void_ring" && a.vy >= 0 && prevBot <= 152 && a.py + 16 >= 148) {
      if (a.px >= 240 && a.px <= 336) {
        a.py = 132;
        a.vy = 0;
        a.onGround = true;
      }
    }
    if (a.py >= 244) {
      a.py = 244;
      a.vy = 0;
      a.onGround = true;
    }

    // Right-corner spikes hurt player directly! (Disabled in Void Ring Healing Arena!)
    if (a.realm !== "void_ring" && a.px > EXE_SPIKE_X0 - 4 && a.py > 234) {
      damageExeHero("ШИПЫ!");
      if (isExeHeroGrabbed(a)) { updateExeHud(); return; }
    }

    // Update God Mode diagonal/vertical laser beams
    for (let i = a.godBeams.length - 1; i >= 0; i--) {
      const bm = a.godBeams[i];
      if (bm.warn > 0) {
        bm.warn -= dt;
        if (bm.warn <= 0) {
          a.shake = Math.max(a.shake, 0.36);
          a.flash = Math.max(a.flash, 0.45);
          playSfx("lightning", 1.32);
        }
      } else {
        bm.life -= dt;
        if (!isExeHeroGrabbed(a)) {
          const dxB = Math.cos(bm.ang);
          const dyB = Math.sin(bm.ang);
          const proj = Math.max(0, Math.min(520, (a.px - bm.x) * dxB + (a.py - bm.y) * dyB));
          if (Math.hypot(a.px - (bm.x + dxB * proj), a.py - (bm.y + dyB * proj)) < 13) {
            damageExeHero("ЛУЧ БОГА!");
            if (isExeHeroGrabbed(a)) { updateExeHud(); return; }
          }
        }
        if (bm.life <= 0) a.godBeams.splice(i, 1);
      }
    }

    // Ground shockwaves
    for (let i = a.waves.length - 1; i >= 0; i--) {
      const w = a.waves[i];
      w.x += w.vx * dt;
      w.t -= dt;
      if (Math.abs(w.x - a.px) < 16 && Math.abs(252 - a.py) < 20) {
        damageExeHero("УДАРНАЯ ВОЛНА!");
        if (isExeHeroGrabbed(a)) { updateExeHud(); return; }
      }
      if (w.t <= 0 || w.x < 10 || w.x > 570) a.waves.splice(i, 1);
    }

    // Phase-2 red lightning bolts
    for (let i = a.bolts.length - 1; i >= 0; i--) {
      const b = a.bolts[i];
      b.t -= dt;
      if (b.t <= 0 && !b.fired) {
        b.fired = true;
        b.t = 0.22;
        a.shake = Math.max(a.shake, 0.16);
        if (Math.abs(b.x - a.px) < 20) {
          damageExeHero("МОЛНИЯ!");
          if (isExeHeroGrabbed(a)) { updateExeHud(); return; }
        }
      } else if (b.fired && b.t <= 0) {
        a.bolts.splice(i, 1);
      }
    }

    // Boss state machine
    a.bt -= dt;
    if (a.bstate === "dying") {
      a.bx += Math.sin(animTime * 42) * 1.8;
      if (a.bt <= 0) {
        if (a.hardmode) {
          a.bstate = "hm_win_crack";
          a.bt = 1.80;
          a.hmWinRingY = 42;
          a.hmWinDawnA = 0;
          a.hmWinExeA = 1;
          a.hmWinHeroX = Math.max(86, Math.min(220, a.px));
          a.hmWinHeroY = 240;
          a.hmWinShards = [];
          a.phantoms = [];
          a.fakeLives = [];
          a.godBeams = [];
          a.cinemaBar = 0;
          a.cinemaZoom = 1;
          a.cinemaSub = "НЕВОЗМОЖНО... МОЯ СИЛА... ТРЕЩИТ?!";
          a.staticT = 0.55;
          stopBgm();
          playSfx("exe_static");
          playSfx("crumble");
        } else if (a.lives === 1) {
          a.bstate = "secret_breath";
          a.bt = 1.65;
          a.secretHeroX = a.px;
          a.secretHeroY = a.py;
          a.secretZeikeX = 288;
          a.secretZeikeY = 152;
          a.secretOrangeY = 84;
          a.secretOrangeVy = 0;
          a.secretOrangeHit = false;
          a.secretStaticA = 0;
          a.orangeSparks = [];
          a.phantoms = [];
          a.fakeLives = [];
          a.cinemaBar = 0;
          a.cinemaZoom = 1;
          a.cinemaSub = "Фух... Наконец-то всё кончено...";
          stopBgm();
          setExePopup("Фух...", "#bfeaff", 1.5);
        } else {
          enterExeOutro();
        }
      }
      return;
    } else if (a.bstate === "appear") {
      a.bdir = a.px < a.bx ? -1 : 1;
      if (a.bt <= 0) { a.bstate = "chase"; a.bt = a.phase === 2 ? 1.15 : 1.6; }
    } else if (a.bstate === "chase") {
      a.bdir = a.px < a.bx ? -1 : 1;
      const spd = a.phase === 1 ? 82 : 196;
      a.bx = Math.max(36, Math.min(476, a.bx + Math.sign(a.px - a.bx) * spd * dt));
      a.by += (a.targetY - a.by) * dt * (a.phase === 2 ? 5.6 : 2.5) + Math.sin(animTime * 4.5) * 0.4;
      if (a.phase === 2 && Math.floor(animTime * 24) % 2 === 0) {
        a.afterimages.push({ x: a.bx, y: a.by, dir: a.bdir, s: `exe_chase_${Math.floor(animTime * 16) % 2}`, a: 0.55 });
      }
      if (a.bt <= 0) exeNextState();
    } else if (a.bstate === "lunge_warn") {
      a.bdir = a.px >= a.bx ? 1 : -1;
      if (a.bt <= 0) {
        a.bstate = "lunge";
        a.bt = a.phase === 2 ? 0.65 : 0.85;
        a.bvx = a.bdir * (a.phase === 1 ? 305 : 465);
        a.attackCount += 1;
        const swSpd = a.phase === 2 ? 235 : 175;
        a.waves.push({ x: a.bx, vx: -swSpd, t: 2.2 }, { x: a.bx, vx: swSpd, t: 2.2 });
        playSfx("boss_charge");
      }
    } else if (a.bstate === "lunge") {
      a.bx = Math.max(40, Math.min(472, a.bx + a.bvx * dt));
      if (a.phase === 2) a.afterimages.push({ x: a.bx, y: a.by, dir: a.bdir, s: "exe_lunge_1", a: 0.58 });
      if (a.bt <= 0) exeNextState();
    } else if (a.bstate === "double_lunge_warn") {
      a.bdir = a.px >= a.bx ? 1 : -1;
      if (a.bt <= 0) {
        a.bstate = "double_lunge";
        a.bt = 0.62;
        a.bvx = a.bdir * 465;
        a.dashLeft -= 1;
        playSfx("dropkick", 0.98);
      }
    } else if (a.bstate === "double_lunge") {
      a.bx = Math.max(40, Math.min(472, a.bx + a.bvx * dt));
      a.afterimages.push({ x: a.bx, y: a.by, dir: a.bdir, s: "exe_lunge_1", a: 0.62 });
      if (a.bt <= 0 || a.bx <= 42 || a.bx >= 470) {
        a.waves.push({ x: a.bx, vx: a.bx > 250 ? -225 : 225, t: 2.0 });
        a.blastRings.push({ x: a.bx, y: a.by, r: 6, maxR: 78, life: 0.30, maxLife: 0.30, col: "#ff4f6e" });
        for (let dk = 0; dk < 12; dk++) {
          a.sparks.push({ x: a.bx, y: a.by, vx: -190 + Math.random() * 380, vy: -210 + Math.random() * 260, life: 0.24 + Math.random() * 0.28 });
        }
        playSfx("crumble", 1.25);
        if (a.dashLeft > 0) {
          a.bstate = "double_lunge_warn";
          a.bx = a.bx < 250 ? 464 : 68;
          a.bt = 0.30;
          playSfx("exe_teleport", 1.35);
        } else {
          exeNextState();
        }
      }
    } else if (a.bstate === "ring_barrage") {
      a.bx += Math.sin(animTime * 9) * 65 * dt;
      if (a.bt <= 0) exeNextState();
    } else if (a.bstate === "storm") {
      a.bx += Math.sin(animTime * 10) * 48 * dt;
      if (a.bt <= 0) exeNextState();
    } else if (a.bstate === "god_x_slash") {
      if (a.bt <= 0) exeNextState();
    } else if (a.bstate === "god_meteor_rain") {
      a.bx = 288 + Math.sin(animTime * 4.2) * 140;
      a.godFireT -= dt;
      if (a.godFireT <= 0) {
        a.godFireT = 0.24;
        const mx = 44 + Math.random() * 476;
        a.orbs.push({ x: mx, y: 28, vx: Math.max(-120, Math.min(120, (a.px - mx) * 0.45)), vy: 210, life: 2.4 });
        playSfx("exe_teleport", 1.55);
      }
      if (a.bt <= 0) exeNextState();
    } else if (a.bstate === "god_spiral_nova") {
      a.godFireT -= dt;
      if (a.godFireT <= 0 && a.godWaveI < 2) {
        const off = a.godWaveI === 1 ? 0.314 : 0;
        for (let k = 0; k < 10; k++) {
          const ang = off + k * ((Math.PI * 2) / 10);
          a.orbs.push({ x: a.bx, y: a.by, vx: Math.cos(ang) * 185, vy: Math.sin(ang) * 185, life: 3.0 });
        }
        a.godWaveI += 1;
        a.godFireT = 0.42;
        a.shake = Math.max(a.shake, 0.26);
        playSfx("exe_teleport", 1.25 + 0.15 * a.godWaveI);
      }
      if (a.bt <= 0) exeNextState();
    } else if (a.bstate === "god_realm_shift") {
      a.realmTimer -= dt;
      a.bx = 288 + Math.sin(animTime * 2.2) * 165;
      a.by = 88 + Math.cos(animTime * 3.1) * 14;
      a.godFireT -= dt;
      if (a.godFireT <= 0) {
        a.godFireT = 0.92;
        const fromL = Math.random() < 0.5;
        const ry = Math.random() < 0.5 ? 238 : 178;
        a.orbs.push({ x: fromL ? 20 : 556, y: ry, vx: fromL ? 185 : -185, vy: 0, life: 3.4 });
        playSfx("exe_teleport", 1.35);
      }
      if (a.healRing.active) {
        a.healRing.bob += dt * 5;
        if (!isExeHeroGrabbed(a) && Math.hypot(a.px - a.healRing.x, a.py - a.healRing.y) < 26) {
          a.healRing.active = false;
          if (a.hearts < MAX_HEALTH) a.hearts += 1;
          else totalRunScore += 250;
          playSfx("powerup");
          a.flash = Math.max(a.flash, 0.45);
          a.blastRings.push({ x: a.healRing.x, y: a.healRing.y, r: 6, maxR: 72, life: 0.45, maxLife: 0.45, col: "rgba(82,255,164,0.98)" });
          for (let hk = 0; hk < 16; hk++) {
            a.sparks.push({ x: a.healRing.x, y: a.healRing.y, vx: (Math.random() - 0.5) * 320, vy: -180 + Math.random() * 220, life: 0.3 + Math.random() * 0.32 });
          }
        }
      }
      if (a.realmTimer <= 0) {
        exitVoidRingRealm(a);
        exeNextState();
      }
    } else if (a.bstate === "laugh") {
      a.bdir = a.px < a.bx ? -1 : 1;
      if (a.bt <= 0) {
        a.bstate = "appear";
        a.bt = a.phase === 2 ? 0.34 : 0.55;
        a.bx = a.px < 290 ? 442 : 130;
        a.by = 190;
        playSfx("exe_teleport", a.phase === 2 ? 1.25 : 1.0);
        setExePopup("ИСЧЕЗ!", "#ff7888", 0.7);
      }
    }

    // Contact / Stomp check (strictly skipped if hero was already grabbed/killed or boss is dying)
    const dx = Math.abs(a.px - a.bx);
    const dy = Math.abs(a.py - a.by);
    if (!isExeHeroGrabbed(a) && dx < 26 && dy < 30) {
      const kicking = a.dropkickT > 0;
      const stomping = (a.vy > 20 && a.py < a.by - 8) || kicking;
      if (stomping) {
        if (a.bstate === "laugh") {
          a.hp -= 1;
          a.bflash = 0.35;
          if (kicking) {
            a.dropkickT = 0;
            a.recoilT = 0.24;
            a.vx = -a.dropkickDir * 215;
            a.vy = -225;
          } else {
            a.vy = -310;
          }
          a.jumpsLeft = 1;
          a.doubleJumping = false;
          a.shake = kicking ? 0.42 : 0.34;
          a.hitStopT = kicking ? 0.075 : 0.055;
          a.glitchT = 0.24;
          a.flash = Math.max(a.flash, 0.85);
          a.blastRings.push({ x: a.bx, y: a.by, r: 8, maxR: 96, life: 0.40, maxLife: 0.40, col: "rgba(255, 228, 86, 0.98)" });
          for (let k = 0; k < 18; k++) {
            a.sparks.push({
              x: a.bx, y: a.by,
              vx: (Math.random() - 0.5) * 480,
              vy: -140 - Math.random() * 200,
              life: 0.24 + Math.random() * 0.32,
            });
          }
          playSfx("exe_hit");
          if (a.hp <= 0) {
            a.bstate = "dying";
            a.bt = 1.6;
            a.waves = [];
            a.bolts = [];
            a.orbs = [];
            a.godBeams = [];
            a.afterimages = [];
            if (a.realm === "void_ring") exitVoidRingRealm(a);
            shatterExeBossBar();
            a.blastRings.push({ x: a.bx, y: a.by, r: 12, maxR: 180, life: 0.72, maxLife: 0.72, col: "rgba(255, 62, 92, 0.98)" });
            stopBgm();
            playSfx("boss_defeat");
          } else {
            if (a.hardmode && a.hp === 5 && !a.godMode) {
              a.godMode = true;
              a.staticT = 0.85;
              a.hitStopT = 0.14;
              a.glitchT = 0.80;
              a.shake = 0.78;
              a.flash = 1.15;
              a.blastRings.push({ x: a.bx, y: a.by, r: 12, maxR: 210, life: 0.65, maxLife: 0.65, col: "rgba(255, 208, 62, 0.98)" });
              const titleEl = $("exeBarTitle");
              if (titleEl) {
                titleEl.textContent = "SONIC.EXE — РЕЖИМ БОГА";
                titleEl.style.color = "#ffe66b";
              }
              playSfx("exe_static");
              playSfx("lightning", 0.85);
              updateExeMusic();
            } else if (!a.hardmode && a.hp <= 3 && a.phase === 1) {
              a.phase = 2;
              a.staticT = 0.65;
              a.hitStopT = 0.095;
              a.glitchT = 0.48;
              a.shake = 0.68;
              playSfx("exe_static");
              updateExeMusic();
            }
            a.bstate = "appear";
            a.bt = 0.65;
            a.bx = a.px < 290 ? 465 : 115;
            a.by = 185;
            playSfx("exe_teleport");
          }
        } else {
          if (kicking) {
            a.dropkickT = 0;
            a.recoilT = 0.24;
            a.vx = -a.dropkickDir * 215;
            a.vy = -225;
          } else {
            a.vy = -260;
            a.vx = (a.px < a.bx ? -1 : 1) * 140;
          }
          a.jumpsLeft = 1;
          a.bflash = 0.14;
          a.glitchT = 0.14;
          a.shake = Math.max(a.shake, 0.18);
          a.blastRings.push({ x: a.bx, y: a.by, r: 6, maxR: 54, life: 0.26, maxLife: 0.26, col: "rgba(255, 64, 88, 0.92)" });
          playSfx("exe_deflect");
        }
      } else {
        damageExeHero("SONIC.EXE!");
      }
    }
    updateExeHud();
  }

  function renderExeIntro() {
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.imageSmoothingEnabled = false;
    ctx.fillStyle = "#080105";
    ctx.fillRect(0, 0, VIEW_W, VIEW_H);
    const t = exeIntro.t;
    if (!exeIntro.reveal && imgs.exe_title) {
      const s = Math.min(VIEW_W / imgs.exe_title.width, VIEW_H / imgs.exe_title.height) * 0.88;
      const dw = imgs.exe_title.width * s;
      const dh = imgs.exe_title.height * s;
      ctx.drawImage(imgs.exe_title, (VIEW_W - dw) / 2, (VIEW_H - dh) / 2 - 20, dw, dh);
    } else {
      if (imgs.exe_cloud) ctx.drawImage(imgs.exe_cloud, 0, 0, VIEW_W, VIEW_H);
      const tw = imgs[`exe_twitch_${Math.floor(t * 10) % 3}`];
      if (tw) {
        const s = 1.65;
        const dw = tw.width * s;
        const dh = tw.height * s;
        ctx.drawImage(tw, (VIEW_W - dw) / 2 + (Math.random() - 0.5) * 6, (VIEW_H - dh) / 2 - 30, dw, dh);
      }
    }
    // Red scanlines
    ctx.fillStyle = "rgba(180, 0, 20, 0.08)";
    for (let y = 0; y < VIEW_H; y += 6) ctx.fillRect(0, y, VIEW_W, 2);
    if (exeIntro.flash > 0) {
      ctx.fillStyle = `rgba(255, 40, 50, ${exeIntro.flash * 0.72})`;
      ctx.fillRect(0, 0, VIEW_W, VIEW_H);
    }
  }

  function renderExeArena() {
    const a = exeArena;
    if (!a) return;
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.imageSmoothingEnabled = false;
    ctx.fillStyle = "#180208";
    ctx.fillRect(0, 0, VIEW_W, VIEW_H);
    const p2 = a.phase === 2;
    ctx.save();
    const sx = a.shake > 0 ? (Math.random() - 0.5) * 16 : 0;
    const sy = a.shake > 0 ? (Math.random() - 0.5) * 12 : 0;
    ctx.scale(2, 2);
    if (a.cinemaZoom > 1.01) {
      const fx = (a.bstate.startsWith("secret_") || a.bstate.startsWith("hm_win_") || a.bstate.startsWith("god_exec_"))
        ? CAM_W / 2
        : (a.bstate === "grab_throw" || a.bstate === "spike_impact" ? a.grabHeroX * 0.72 + a.bx * 0.28 : a.bx + 10);
      const fy = (a.bstate.startsWith("secret_") || a.bstate.startsWith("hm_win_") || a.bstate.startsWith("god_exec_"))
        ? CAM_H / 2
        : (a.bstate === "grab_throw" || a.bstate === "spike_impact" ? a.grabHeroY * 0.65 + a.by * 0.35 : a.by - 8);
      ctx.translate(CAM_W / 2 + sx * 0.5, CAM_H / 2 + sy * 0.5);
      ctx.scale(a.cinemaZoom, a.cinemaZoom);
      ctx.translate(-Math.max(CAM_W / (2 * a.cinemaZoom), Math.min(CAM_W - CAM_W / (2 * a.cinemaZoom), fx)), -Math.max(CAM_H / (2 * a.cinemaZoom), Math.min(CAM_H - CAM_H / (2 * a.cinemaZoom), fy)));
    } else {
      ctx.translate(sx * 0.5, sy * 0.5);
    }

    // Classic Round 1 Fiery Sunset Sky — OR Void Ring Healing Arena during Phase 3 Realm Shift!
    if (a.realm === "void_ring") {
      ctx.fillStyle = "#0d071e";
      ctx.fillRect(0, 0, CAM_W, CAM_H);
      ctx.save();
      ctx.translate(288, 148);
      ctx.fillStyle = "rgba(82, 20, 115, 0.22)";
      ctx.beginPath(); ctx.arc(0, 0, 118, 0, Math.PI * 2); ctx.fill();
      ctx.strokeStyle = "rgba(255, 184, 62, 0.56)";
      ctx.lineWidth = 3;
      ctx.beginPath(); ctx.arc(0, 0, 112, 0, Math.PI * 2); ctx.stroke();
      ctx.strokeStyle = "rgba(255, 62, 108, 0.48)";
      ctx.lineWidth = 2;
      ctx.beginPath(); ctx.arc(0, 0, 90, 0, Math.PI * 2); ctx.stroke();
      ctx.strokeStyle = "rgba(255, 194, 72, 0.44)";
      ctx.lineWidth = 1.8;
      for (let sr = 0; sr < 6; sr++) {
        const sa = animTime * 0.8 + sr * (Math.PI / 3);
        const sb = sa + (Math.PI * 2) / 3;
        ctx.beginPath();
        ctx.moveTo(Math.cos(sa) * 106, Math.sin(sa) * 106);
        ctx.lineTo(Math.cos(sb) * 106, Math.sin(sb) * 106);
        ctx.stroke();
      }
      ctx.restore();
      ctx.fillStyle = "rgba(255, 230, 144, 0.65)";
      for (let st = 0; st < 28; st++) {
        const sxS = (st * 73 + animTime * 14) % CAM_W;
        const syS = (st * 41 + Math.sin(animTime * 2 + st) * 18 + 260) % 260;
        ctx.fillRect(sxS, syS, 2.5, 2.5);
      }
      ctx.fillStyle = "#140d28";
      ctx.fillRect(0, 260, CAM_W, 70);
      ctx.fillStyle = "#ffc247";
      ctx.fillRect(0, 259, CAM_W, 4);
      for (const [px, py, pw] of [[88, 184, 122], [244, 148, 88], [370, 184, 122]]) {
        ctx.fillStyle = "#241442";
        ctx.fillRect(px, py, pw, 12);
        ctx.fillStyle = "#ffc74d";
        ctx.fillRect(px, py, pw, 3);
      }
    } else if (imgs.exe_bg_sky) {
      ctx.drawImage(imgs.exe_bg_sky, 0, 0, CAM_W, 262);
      if (p2) {
        ctx.fillStyle = "rgba(130, 8, 22, 0.34)";
        ctx.fillRect(0, 0, CAM_W, 262);
      }
    } else if (imgs.exe_cloud) {
      ctx.globalAlpha = 0.72;
      ctx.drawImage(imgs.exe_cloud, 0, 0, CAM_W, CAM_H);
      ctx.globalAlpha = 1;
    }

    // Parallax far crags (exe_bg_cave3) + jagged amber cavern framing (skipped in void_ring!)
    if (a.realm !== "void_ring") {
      if (imgs.exe_bg_cave3) {
        const ox = (animTime * (p2 ? 14 : 6)) % CAM_W;
        ctx.globalAlpha = p2 ? 0.85 : 0.62;
        ctx.drawImage(imgs.exe_bg_cave3, -ox, 0, CAM_W, 264);
        ctx.drawImage(imgs.exe_bg_cave3, CAM_W - ox, 0, CAM_W, 264);
        ctx.globalAlpha = 1;
      }
      if (imgs.exe_bg_cave2) {
        ctx.globalAlpha = p2 ? 0.94 : 0.86;
        ctx.drawImage(imgs.exe_bg_cave2, 0, -10, CAM_W, 276);
        ctx.globalAlpha = 1;
      }
      if (p2 && imgs.exe_bg_cave1) {
        ctx.globalAlpha = 0.58;
        ctx.drawImage(imgs.exe_bg_cave1, 0, -12, CAM_W, 280);
        ctx.globalAlpha = 1;
      }

      // Checkered background pillars framing the stage edges
      if (imgs.exe_pillar_tile) {
        ctx.globalAlpha = p2 ? 0.82 : 0.76;
        ctx.drawImage(imgs.exe_pillar_tile, 14, 128, 60, 134);
        ctx.drawImage(imgs.exe_pillar_tile, 502, 128, 60, 134);
        ctx.globalAlpha = 1;
      }

      // Crimson theater curtain top valance
      if (imgs.exe_curtain_top) {
        ctx.globalAlpha = 0.92;
        ctx.drawImage(imgs.exe_curtain_top, 0, 34, CAM_W, 24);
        ctx.globalAlpha = 1;
      }

      // Phase 2 background horror poles (revealed suddenly by CRT static burst!)
      if (p2) {
        for (const [key, x, botY, sc, pad] of [
          ["exe_body_8", 218, 262, 1.0, 1],
          ["exe_body_10", 316, 262, 1.0, 9],
          ["exe_body_11", 372, 262, 1.08, 0],
        ]) {
          const bm = imgs[key];
          if (!bm) continue;
          const bw = bm.width * sc;
          const bh = bm.height * sc;
          ctx.drawImage(bm, x - bw / 2, botY - bh + pad * sc, bw, bh);
        }
      }

      // Arena floor tiled with classic orange-brown checkered earth!
      if (imgs.exe_ground_tile) {
        for (let gx = 0; gx < CAM_W; gx += 128) {
          ctx.drawImage(imgs.exe_ground_tile, gx, 260, 128, 72);
        }
      } else {
        ctx.fillStyle = "#2b0912";
        ctx.fillRect(0, 260, CAM_W, 70);
        ctx.fillStyle = "#d91e36";
        ctx.fillRect(0, 259, CAM_W, 3);
      }

      // Two dodging platforms tiled with classic orange crust + checkered underside
      for (const px of [88, 370]) {
        if (imgs.exe_plat_tile) {
          ctx.drawImage(imgs.exe_plat_tile, px, 184, 122, 24);
        } else {
          ctx.fillStyle = "#3a101c";
          ctx.fillRect(px, 184, 122, 12);
          ctx.fillStyle = "#ff3a4f";
          ctx.fillRect(px, 184, 122, 2);
        }
      }
    }

    // Phase 2 blood pools & bodies across floor & dodging platforms (exact bottom_pad flush!)
    if (p2 && a.realm !== "void_ring") {
      for (const [key, x, y] of [
        ["exe_blood_2", 68, 260],
        ["exe_blood_0", 174, 262],
        ["exe_blood_3", 272, 260],
        ["exe_blood_1", 394, 261],
        ["exe_blood_2", 468, 260],
        ["exe_blood_1", 149, 184],
        ["exe_blood_0", 431, 184],
      ]) {
        const bl = imgs[key];
        if (bl) ctx.drawImage(bl, x - bl.width / 2, y - bl.height / 2);
      }
      for (const [key, x, botY, pad] of [
        ["exe_body_0", 54, 264, 16],
        ["exe_body_1", 162, 264, 16],
        ["exe_body_2", 256, 264, 15],
        ["exe_body_5", 342, 264, 15],
        ["exe_body_6", 424, 264, 12],
        ["exe_body_9", 149, 186, 14],
        ["exe_body_4", 431, 186, 17],
      ]) {
        const bm = imgs[key];
        if (bm) ctx.drawImage(bm, x - bm.width / 2, botY - bm.height + pad);
      }
    }

    // Right-corner deadly Sega Genesis chrome-steel crimson-tipped spike bed!
    if (a.realm === "void_ring") {
      // Spikes disabled in Void Ring Healing Arena!
    } else if (imgs.exe_spikes) {
      ctx.drawImage(imgs.exe_spikes, EXE_SPIKE_X0, 236, 48, 24);
      ctx.drawImage(imgs.exe_spikes, EXE_SPIKE_X0 + 48, 236, 24, 24);
    } else {
      for (let sxSp = EXE_SPIKE_X0; sxSp < EXE_SPIKE_X1; sxSp += 11.3) {
        ctx.fillStyle = "#c4c9dd";
        ctx.beginPath();
        ctx.moveTo(sxSp, 260);
        ctx.lineTo(sxSp + 6, 240);
        ctx.lineTo(sxSp + 12, 260);
        ctx.closePath();
        ctx.fill();
        ctx.fillStyle = "#f02438";
        ctx.beginPath();
        ctx.moveTo(sxSp + 3, 250);
        ctx.lineTo(sxSp + 6, 240);
        ctx.lineTo(sxSp + 9, 250);
        ctx.closePath();
        ctx.fill();
      }
    }

    // Last Life BLACKOUT veil — drawn OVER stage/platforms, BELOW glowing Hero & Sonic.exe!
    if (a.lightsAlpha > 0.01) {
      ctx.fillStyle = `rgba(3, 0, 6, ${a.lightsAlpha})`;
      ctx.fillRect(-20, -20, CAM_W + 40, CAM_H + 40);
    }

    // Harmless strongly-translucent fake Sonic.exe hallucinations with CRT glitch tears!
    for (const ph of a.phantoms) {
      const pim = imgs[ph.s];
      if (!pim) continue;
      const k = Math.max(0, Math.min(1, ph.life / Math.max(0.01, ph.maxLife)));
      const al = ph.a * (0.4 + 0.6 * k);
      const pw = pim.width * ph.sc;
      const phh = pim.height * ph.sc;
      ctx.save();
      ctx.globalAlpha = al * 0.85;
      ctx.fillStyle = "#ece0f0";
      ctx.fillRect(ph.x - pw * 0.68, ph.y - 6 + (Math.random() - 0.5) * 18, pw * 1.36, 3);
      ctx.fillStyle = "#ff2842";
      ctx.fillRect(ph.x - pw * 0.56, ph.y + 8 + (Math.random() - 0.5) * 14, pw * 1.12, 2);
      ctx.globalAlpha = al;
      ctx.translate(Math.round(ph.x), Math.round(ph.y));
      if (ph.dir < 0) ctx.scale(-1, 1);
      ctx.drawImage(pim, -pw / 2, -phh / 2, pw, phh);
      ctx.restore();
    }

    // Sega spinning crimson barrage orbs (pierce the darkness!)
    for (const ob of a.orbs) {
      const oim = imgs[`exe_orb_${Math.floor(animTime * 14) % 3}`];
      if (oim) {
        ctx.drawImage(oim, ob.x - 11, ob.y - 11, 22, 22);
      } else {
        ctx.fillStyle = "rgba(255, 28, 52, 0.36)";
        ctx.beginPath(); ctx.arc(ob.x, ob.y, 10, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = "#ff3848";
        ctx.beginPath(); ctx.arc(ob.x, ob.y, 5.5, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = "#ffe8ec";
        ctx.beginPath(); ctx.arc(ob.x, ob.y, 2.5, 0, Math.PI * 2); ctx.fill();
      }
    }

    // Phase 2 crimson afterimages
    for (const ai of a.afterimages) {
      const aim = imgs[ai.s];
      if (!aim) continue;
      ctx.save();
      ctx.globalAlpha = ai.a;
      ctx.filter = "brightness(1.2) sepia(1) hue-rotate(-45deg) saturate(4)";
      const scale = 1.45;
      const dw = aim.width * scale;
      const dh = aim.height * scale;
      ctx.translate(Math.round(ai.x), Math.round(ai.y));
      if (ai.dir < 0) ctx.scale(-1, 1);
      ctx.drawImage(aim, -dw / 2, -dh / 2 - 4, dw, dh);
      ctx.restore();
    }

    // Sega Genesis lightning bolts (always pierce the dark!)
    for (const b of a.bolts) {
      if (!b.fired) {
        if (imgs.exe_bolt_warn) {
          ctx.save();
          ctx.globalAlpha = 0.38 + 0.38 * Math.sin(animTime * 28);
          ctx.drawImage(imgs.exe_bolt_warn, b.x - 12, 0, 24, 260);
          ctx.restore();
        } else {
          ctx.fillStyle = `rgba(255, 60, 70, ${0.25 + 0.5 * Math.sin(animTime * 28)})`;
          ctx.fillRect(b.x - 10, 0, 20, 260);
        }
      } else {
        const bim = imgs[`exe_bolt_${Math.floor(animTime * 22) % 2}`];
        if (bim) {
          for (let yy = 0; yy < 260; yy += 64) {
            ctx.drawImage(bim, b.x - 15, yy, 30, 64);
          }
        } else {
          ctx.fillStyle = "rgba(255, 220, 220, 0.95)";
          ctx.fillRect(b.x - 8, 0, 16, 260);
          ctx.fillStyle = "rgba(255, 36, 48, 0.75)";
          ctx.fillRect(b.x - 14, 0, 28, 260);
        }
      }
    }

    // Sega crescent ground shockwaves
    for (const w of a.waves) {
      const wim = imgs[`exe_wave_${Math.floor(animTime * 14) % 2}`];
      if (wim) {
        ctx.save();
        ctx.translate(Math.round(w.x), 250);
        if (w.vx < 0) ctx.scale(-1, 1);
        ctx.drawImage(wim, -14, -10, 28, 20);
        ctx.restore();
      } else {
        ctx.fillStyle = "#ff2e44";
        ctx.fillRect(w.x - 11, 246, 22, 14);
        ctx.fillStyle = "#ffe0e4";
        ctx.fillRect(w.x - 7, 248, 14, 6);
      }
    }

    // Ambient glowing Sega Genesis hellfire ember sprites rising across the arena!
    const emIm = imgs[(a.phase === 2 || a.lightsOut) ? "exe_fx_ember_1" : "exe_fx_ember_0"];
    for (const em of a.embers) {
      const ea = 0.55 + 0.40 * Math.sin(animTime * 5 + em.ph);
      if (emIm) {
        const es = em.sz * 3.4;
        ctx.save();
        ctx.globalAlpha = ea;
        ctx.drawImage(emIm, Math.round(em.x - es / 2), Math.round(em.y - es / 2), es, es);
        ctx.restore();
      } else {
        const rgb = a.lightsOut ? "255, 42, 92" : (a.phase === 2 ? "255, 62, 82" : "255, 144, 52");
        ctx.fillStyle = `rgba(${rgb}, ${ea})`;
        ctx.fillRect(em.x - em.sz * 0.5, em.y - em.sz * 0.5, em.sz, em.sz);
      }
    }

    // Diegetic crimson laser telegraph showing rush trajectory before lunge!
    const drawY = a.by + (a.bstate === "laugh" || a.bstate === "grab_taunt" ? -Math.abs(Math.sin(animTime * 14)) * 4 : 0);
    if (a.bstate === "lunge_warn" || a.bstate === "double_lunge_warn") {
      const lp = 0.45 + 0.55 * Math.sin(animTime * 42);
      const lxEnd = a.bdir > 0 ? CAM_W : 0;
      ctx.strokeStyle = `rgba(255, 32, 56, ${0.28 + 0.35 * lp})`;
      ctx.lineWidth = 10;
      ctx.beginPath(); ctx.moveTo(a.bx, drawY); ctx.lineTo(lxEnd, drawY); ctx.stroke();
      ctx.strokeStyle = `rgba(255, 220, 220, ${0.75 * lp})`;
      ctx.lineWidth = 2;
      ctx.beginPath(); ctx.moveTo(a.bx, drawY); ctx.lineTo(lxEnd, drawY); ctx.stroke();
    }

    // God Mode crimson-gold diagonal laser beams
    for (const bm of a.godBeams || []) {
      const x1 = bm.x + Math.cos(bm.ang) * 520;
      const y1 = bm.y + Math.sin(bm.ang) * 520;
      if (bm.warn > 0) {
        const lp = 0.45 + 0.55 * Math.sin(animTime * 42);
        ctx.strokeStyle = `rgba(255, 184, 56, ${0.26 + 0.32 * lp})`;
        ctx.lineWidth = 6;
        ctx.beginPath(); ctx.moveTo(bm.x, bm.y); ctx.lineTo(x1, y1); ctx.stroke();
        ctx.strokeStyle = `rgba(255, 240, 184, ${0.72 * lp})`;
        ctx.lineWidth = 1.5;
        ctx.beginPath(); ctx.moveTo(bm.x, bm.y); ctx.lineTo(x1, y1); ctx.stroke();
      } else {
        ctx.strokeStyle = "rgba(255, 42, 72, 0.48)";
        ctx.lineWidth = 22;
        ctx.beginPath(); ctx.moveTo(bm.x, bm.y); ctx.lineTo(x1, y1); ctx.stroke();
        ctx.strokeStyle = "rgba(255, 198, 66, 0.92)";
        ctx.lineWidth = 10;
        ctx.beginPath(); ctx.moveTo(bm.x, bm.y); ctx.lineTo(x1, y1); ctx.stroke();
        ctx.strokeStyle = "rgba(255, 255, 255, 0.96)";
        ctx.lineWidth = 4;
        ctx.beginPath(); ctx.moveTo(bm.x, bm.y); ctx.lineTo(x1, y1); ctx.stroke();
      }
    }

    // Glowing collectible HEALING GOLDEN RING in Void Ring Arena (Sega emerald halo sprite!)
    if (a.realm === "void_ring" && a.healRing && a.healRing.active) {
      const rx = a.healRing.x;
      const ry = a.healRing.y + Math.sin(a.healRing.bob) * 5;
      if (imgs.exe_fx_heal_aura) {
        ctx.save();
        ctx.translate(rx, ry);
        ctx.rotate(animTime * 1.4);
        const hs = 54 + Math.sin(animTime * 7) * 4;
        ctx.drawImage(imgs.exe_fx_heal_aura, -hs / 2, -hs / 2, hs, hs);
        ctx.restore();
      }
      if (imgs.hp_ring_3) ctx.drawImage(imgs.hp_ring_3, rx - 14, ry - 14, 28, 28);
    }

    // Vulnerable golden halo / God Mode Sega halo sprite!
    if (a.godMode && a.bstate !== "dying" && !a.bstate.startsWith("secret_") && imgs[`exe_fx_halo_gold_${Math.floor(animTime * 10) % 2}`]) {
      const him = imgs[`exe_fx_halo_gold_${Math.floor(animTime * 10) % 2}`];
      const hs = 96 + Math.sin(animTime * 9) * 6;
      ctx.save();
      ctx.translate(a.bx, drawY - 4);
      ctx.rotate(animTime * 0.9);
      ctx.drawImage(him, -hs / 2, -hs / 2, hs, hs);
      ctx.restore();
    } else if (a.godMode && a.bstate !== "dying" && !a.bstate.startsWith("secret_")) {
      ctx.fillStyle = "rgba(255, 144, 42, 0.18)";
      ctx.beginPath(); ctx.arc(a.bx, drawY - 4, 52 + Math.sin(animTime * 9) * 6, 0, Math.PI * 2); ctx.fill();
      ctx.strokeStyle = "rgba(255, 210, 72, 0.76)";
      ctx.lineWidth = 2;
      ctx.beginPath(); ctx.arc(a.bx, drawY - 4, 32 + Math.sin(animTime * 10) * 3, 0, Math.PI * 2); ctx.stroke();
      ctx.strokeStyle = "rgba(255, 224, 92, 0.65)";
      for (let gr = 0; gr < 6; gr++) {
        const ga = animTime * 2.2 + gr * (Math.PI / 3);
        ctx.beginPath();
        ctx.moveTo(a.bx + Math.cos(ga) * 26, drawY - 4 + Math.sin(ga) * 26);
        ctx.lineTo(a.bx + Math.cos(ga) * 46, drawY - 4 + Math.sin(ga) * 46);
        ctx.stroke();
      }
    }
    if (a.lightsAlpha > 0.05) {
      const gExe = ctx.createRadialGradient(a.bx, drawY - 4, 4, a.bx, drawY - 4, 52);
      const colCore = a.bstate === "laugh" ? `rgba(255, 224, 72, ${0.52 * a.lightsAlpha})` : `rgba(255, 34, 58, ${0.58 * a.lightsAlpha})`;
      gExe.addColorStop(0, colCore);
      gExe.addColorStop(1, "rgba(0,0,0,0)");
      ctx.fillStyle = gExe;
      ctx.beginPath(); ctx.arc(a.bx, drawY - 4, 52, 0, Math.PI * 2); ctx.fill();
    }
    if (a.bstate === "laugh") {
      const pulse = 26 + Math.sin(animTime * 14) * 5;
      ctx.fillStyle = "rgba(255, 224, 62, 0.16)";
      ctx.beginPath(); ctx.arc(a.bx, drawY - 4, 48 + Math.sin(animTime * 12) * 6, 0, Math.PI * 2); ctx.fill();
      ctx.strokeStyle = "#ffe85c";
      ctx.lineWidth = 2.8;
      ctx.beginPath(); ctx.arc(a.bx, drawY - 4, pulse, 0, Math.PI * 2); ctx.stroke();
      ctx.strokeStyle = "rgba(255, 250, 195, 0.65)";
      ctx.lineWidth = 1.6;
      ctx.beginPath(); ctx.arc(a.bx, drawY - 4, 34 + Math.cos(animTime * 11) * 4, 0, Math.PI * 2); ctx.stroke();
      ctx.fillStyle = "rgba(255, 245, 160, 0.94)";
      for (let gs = 0; gs < 6; gs++) {
        const ga = animTime * 4.2 + gs * (Math.PI * 2 / 6);
        ctx.fillRect(a.bx + Math.cos(ga) * 30 - 1.5, drawY - 8 + Math.sin(ga) * 24 - 1.5, 3, 3);
      }
    } else if (a.bstate === "grab_taunt") {
      ctx.strokeStyle = "#ff2638";
      ctx.lineWidth = 2.5;
      ctx.beginPath();
      ctx.arc(a.bx, drawY - 4, 28, 0, Math.PI * 2);
      ctx.stroke();
    }

    // Sonic.exe sprite (4-frame animated laughing taunt!)
    let sp = imgs.exe_idle_0;
    if (a.bstate === "appear" || a.bstate === "grab_approach") sp = imgs[`exe_appear_${Math.floor(animTime * 10) % 3}`];
    else if (a.bstate === "grab_fly_in") sp = imgs.exe_lunge_1 || imgs[`exe_chase_${Math.floor(animTime * 16) % 2}`];
    else if (a.bstate === "chase") sp = imgs[`exe_chase_${Math.floor(animTime * 9) % 2}`];
    else if (a.bstate === "lunge_warn" || a.bstate === "double_lunge_warn") sp = imgs.exe_lunge_0;
    else if (a.bstate === "lunge" || a.bstate === "double_lunge") sp = imgs[`exe_lunge_${Math.floor(animTime * 14) % 2}`];
    else if (a.bstate === "storm" || a.bstate === "ring_barrage" || a.bstate === "god_x_slash" || a.bstate === "god_meteor_rain" || a.bstate === "god_spiral_nova") sp = imgs[`exe_taunt_${Math.floor(animTime * 12) % 3}`];
    else if (a.bstate === "god_realm_shift") sp = imgs[`exe_grin_${Math.floor(animTime * 10) % 2}`];
    else if (a.bstate === "laugh") {
      sp = imgs[EXE_TAUNT_SEQ[Math.floor(animTime * 11) % EXE_TAUNT_SEQ.length]];
    }
    else if (a.bstate === "grab_taunt") {
      sp = imgs[`exe_grab_hold_${Math.floor(animTime * 9) % 2}`] || imgs.exe_laugh_0;
    }
    else if (a.bstate === "grab_throw" || a.bstate === "spike_impact") {
      sp = imgs.exe_throw || imgs.exe_taunt_2;
    }
    else if (a.bstate === "dying") sp = imgs.exe_taunt_2;

    if (sp && !a.bstate.startsWith("god_exec_") && !a.bstate.startsWith("hm_win_") && !a.bstate.startsWith("secret_")) {
      ctx.save();
      if (a.bflash > 0) ctx.filter = "brightness(2.2) contrast(1.4)";
      const scale = 1.45;
      const dw = sp.width * scale;
      const dh = sp.height * scale;
      ctx.translate(Math.round(a.bx), Math.round(drawY));
      if (a.bdir < 0) ctx.scale(-1, 1);
      ctx.drawImage(sp, -dw / 2, -dh / 2 - 4, dw, dh);
      ctx.restore();
    }

    // Hero sprite (glowing cyan-white spotlight aura in Last Life blackout!)
    if (a.bstate.startsWith("god_exec_")) {
      ctx.fillStyle = "rgba(12, 3, 22, 0.86)";
      ctx.fillRect(-20, -20, CAM_W + 40, CAM_H + 40);
      const hr = 46 + Math.sin(animTime * 14) * 6;
      ctx.fillStyle = "rgba(255, 142, 40, 0.24)";
      ctx.beginPath(); ctx.arc(a.bx, a.by, hr * 1.35, 0, Math.PI * 2); ctx.fill();
      ctx.strokeStyle = "rgba(255, 214, 72, 0.82)";
      ctx.lineWidth = 2.5;
      ctx.beginPath(); ctx.arc(a.bx, a.by, hr, 0, Math.PI * 2); ctx.stroke();
      ctx.strokeStyle = "rgba(255, 230, 108, 0.74)";
      for (let gr = 0; gr < 6; gr++) {
        const ga = animTime * 2.8 + gr * (Math.PI / 3);
        ctx.beginPath();
        ctx.moveTo(a.bx + Math.cos(ga) * (hr - 8), a.by + Math.sin(ga) * (hr - 8));
        ctx.lineTo(a.bx + Math.cos(ga) * (hr + 18), a.by + Math.sin(ga) * (hr + 18));
        ctx.stroke();
      }
      const sigR = a.bstate === "god_exec_rise" ? 44 : 62;
      ctx.strokeStyle = "rgba(255, 190, 56, 0.82)";
      ctx.lineWidth = 2.4;
      ctx.beginPath(); ctx.arc(a.godExecHeroX, a.godExecHeroY, sigR, 0, Math.PI * 2); ctx.stroke();
      ctx.strokeStyle = "rgba(255, 62, 108, 0.72)";
      ctx.lineWidth = 1.8;
      for (let sr = 0; sr < 6; sr++) {
        const sa = animTime * 2.6 + sr * (Math.PI / 3);
        const sb = sa + (Math.PI * 2) / 3;
        ctx.beginPath();
        ctx.moveTo(a.godExecHeroX + Math.cos(sa) * sigR, a.godExecHeroY + Math.sin(sa) * sigR);
        ctx.lineTo(a.godExecHeroX + Math.cos(sb) * sigR, a.godExecHeroY + Math.sin(sb) * sigR);
        ctx.stroke();
      }
      if (a.bstate === "god_exec_sigil" || a.bstate === "god_exec_smite") {
        for (const [ox, oy] of [[288, 0], [0, 62], [576, 62]]) {
          if (a.bstate === "god_exec_sigil") {
            const lp = 0.45 + 0.55 * Math.sin(animTime * 48);
            ctx.strokeStyle = `rgba(255, 194, 62, ${0.30 + 0.42 * lp})`;
            ctx.lineWidth = 6;
            ctx.beginPath(); ctx.moveTo(ox, oy); ctx.lineTo(a.godExecHeroX, a.godExecHeroY); ctx.stroke();
            ctx.strokeStyle = `rgba(255, 245, 204, ${0.85 * lp})`;
            ctx.lineWidth = 2;
            ctx.beginPath(); ctx.moveTo(ox, oy); ctx.lineTo(a.godExecHeroX, a.godExecHeroY); ctx.stroke();
          } else {
            ctx.strokeStyle = "rgba(255, 42, 76, 0.58)";
            ctx.lineWidth = 28;
            ctx.beginPath(); ctx.moveTo(ox, oy); ctx.lineTo(a.godExecHeroX, a.godExecHeroY); ctx.stroke();
            ctx.strokeStyle = "rgba(255, 210, 72, 0.94)";
            ctx.lineWidth = 12;
            ctx.beginPath(); ctx.moveTo(ox, oy); ctx.lineTo(a.godExecHeroX, a.godExecHeroY); ctx.stroke();
            ctx.strokeStyle = "rgba(255, 255, 255, 0.98)";
            ctx.lineWidth = 5;
            ctx.beginPath(); ctx.moveTo(ox, oy); ctx.lineTo(a.godExecHeroX, a.godExecHeroY); ctx.stroke();
          }
        }
      }
      const ek = a.bstate === "god_exec_smite" ? imgs[`exe_twitch_${Math.floor(animTime * 14) % 3}`] : imgs[`exe_taunt_${Math.floor(animTime * 16) % 3}`];
      if (ek) ctx.drawImage(ek, a.bx - ek.width / 2, a.by - ek.height / 2);
      if (a.bstate === "god_exec_rise" || a.bstate === "god_exec_sigil") {
        if (imgs.hero_grabbed) {
          const jx = Math.sin(animTime * 42) * (a.bstate === "god_exec_sigil" ? 4 : 1.5);
          ctx.drawImage(skinImg(imgs.hero_grabbed), a.godExecHeroX + jx - imgs.hero_grabbed.width / 2, a.godExecHeroY - imgs.hero_grabbed.height / 2);
        }
      } else if (a.bstate === "god_exec_smite" && a.bt > 1.48 && imgs.hero_grabbed) {
        ctx.save();
        ctx.globalAlpha = Math.max(0, Math.min(1, (a.bt - 1.48) / 0.17));
        ctx.filter = "brightness(3) sepia(1) hue-rotate(-50deg) saturate(5)";
        ctx.drawImage(skinImg(imgs.hero_grabbed), a.godExecHeroX - imgs.hero_grabbed.width / 2, a.godExecHeroY - imgs.hero_grabbed.height / 2);
        ctx.restore();
      }
      if (a.bstate === "god_exec_smite" || a.bstate === "god_exec_fade") {
        ctx.fillStyle = "rgba(184, 14, 34, 0.24)";
        ctx.beginPath(); ctx.arc(288, 214, 64 + Math.sin(animTime * 7) * 8, 0, Math.PI * 2); ctx.fill();
      }
      if (a.godMist) {
        for (const mp of a.godMist) {
          const ma = Math.max(0, Math.min(1, mp.life / Math.max(0.01, mp.maxLife)));
          const mim = imgs[`exe_fx_mist_${mp.f}`];
          if (mim) {
            ctx.save();
            ctx.globalAlpha = ma * 0.92;
            ctx.translate(mp.x, mp.y);
            ctx.rotate(mp.rot);
            ctx.drawImage(mim, -mp.sz / 2, -mp.sz / 2, mp.sz, mp.sz);
            ctx.restore();
          } else {
            ctx.fillStyle = `rgba(216, 22, 46, ${ma * 0.72})`;
            ctx.beginPath(); ctx.arc(mp.x, mp.y, mp.sz * 0.5, 0, Math.PI * 2); ctx.fill();
          }
        }
      }
      for (const br of a.blastRings) {
        const ka = Math.max(0, Math.min(1, br.life / Math.max(0.01, br.maxLife)));
        ctx.save(); ctx.globalAlpha = ka; ctx.strokeStyle = br.col; ctx.lineWidth = 4 * ka + 1;
        ctx.beginPath(); ctx.arc(br.x, br.y, br.r, 0, Math.PI * 2); ctx.stroke(); ctx.restore();
      }
      for (const sp of a.sparks) {
        const spa = Math.max(0, Math.min(1, sp.life / 1.0));
        ctx.fillStyle = `rgba(255, 220, 88, ${spa})`;
        ctx.fillRect(sp.x, sp.y, 4, 4);
      }
    } else if (a.bstate.startsWith("hm_win_")) {
      const dawnK = a.bstate === "hm_win_dawn" ? 1 : (a.bstate === "hm_win_ascend" ? Math.max(0, Math.min(1, 1 - a.bt / 2.1)) : 0);
      if (dawnK > 0) {
        ctx.fillStyle = "rgba(36, 26, 72, 0.92)";
        ctx.fillRect(-20, -20, CAM_W + 40, CAM_H + 40);
        ctx.fillStyle = `rgba(250, 174, 66, ${0.28 * dawnK})`;
        ctx.fillRect(-20, 120, CAM_W + 40, 150);
        ctx.strokeStyle = `rgba(255, 224, 108, ${0.20 * dawnK})`;
        ctx.lineWidth = 18;
        for (let rb = 0; rb < 7; rb++) {
          const ra = -Math.PI * 0.85 + rb * 0.22 + Math.sin(animTime * 0.7) * 0.04;
          ctx.beginPath();
          ctx.moveTo(288, 260);
          ctx.lineTo(288 + Math.cos(ra) * 340, 260 + Math.sin(ra) * 340);
          ctx.stroke();
        }
        ctx.fillStyle = "#291e42";
        ctx.fillRect(-20, 256, CAM_W + 40, 88);
        ctx.fillStyle = "#ffd65c";
        ctx.fillRect(-20, 256, CAM_W + 40, 4);
      } else {
        ctx.fillStyle = "rgba(15, 5, 30, 0.82)";
        ctx.fillRect(-20, -20, CAM_W + 40, CAM_H + 40);
        ctx.fillStyle = "#1a0f2e";
        ctx.fillRect(-20, 256, CAM_W + 40, 88);
        ctx.fillStyle = "#ffbd42";
        ctx.fillRect(-20, 256, CAM_W + 40, 4);
      }
      if ((a.bstate === "hm_win_crack" || a.bstate === "hm_win_shatter") && a.hmWinExeA > 0.02) {
        if (a.bstate === "hm_win_crack") {
          ctx.strokeStyle = "rgba(255, 220, 82, 0.78)";
          ctx.lineWidth = 3;
          for (let cr = 0; cr < 6; cr++) {
            const ca = animTime * 4 + cr * (Math.PI / 3);
            const len = 70 + Math.sin(animTime * 28 + cr) * 26;
            ctx.beginPath();
            ctx.moveTo(a.bx, a.by);
            ctx.lineTo(a.bx + Math.cos(ca) * len, a.by + Math.sin(ca) * len);
            ctx.stroke();
          }
        }
        const wt = imgs[`exe_twitch_${Math.floor(animTime * 16) % 3}`];
        if (wt) {
          ctx.save();
          ctx.globalAlpha = a.hmWinExeA;
          ctx.translate(a.bx, a.by);
          ctx.scale(1, 1 + (1 - a.hmWinExeA) * 0.65);
          ctx.drawImage(wt, -wt.width / 2, -wt.height / 2);
          ctx.restore();
        }
      }
      if (a.bstate === "hm_win_ascend") {
        ctx.fillStyle = "rgba(92, 255, 178, 0.28)";
        ctx.beginPath(); ctx.arc(288, a.hmWinRingY, 36 + Math.sin(animTime * 8) * 5, 0, Math.PI * 2); ctx.fill();
        ctx.strokeStyle = "rgba(255, 230, 86, 0.96)";
        ctx.lineWidth = 3.2;
        ctx.beginPath(); ctx.arc(288, a.hmWinRingY, 22, 0, Math.PI * 2); ctx.stroke();
        if (imgs.hp_ring_3) ctx.drawImage(imgs.hp_ring_3, 272, a.hmWinRingY - 16, 32, 32);
      }
      const whk = (a.bstate === "hm_win_ascend" || a.bstate === "hm_win_dawn")
        ? ((a.bstate === "hm_win_dawn" && a.bt < 1.8 && a.bt > 0.7 && imgs.hero_taunt_0) ? imgs.hero_taunt_0 : (imgs[`hero_victory_${Math.floor(animTime * 6) % 2}`] || imgs.hero_idle_0))
        : imgs.hero_idle_0;
      if (whk) ctx.drawImage(skinImg(whk), Math.round(a.hmWinHeroX - whk.width / 2), Math.round(a.hmWinHeroY - whk.height / 2));
      for (const br of a.blastRings) {
        const ka = Math.max(0, Math.min(1, br.life / Math.max(0.01, br.maxLife)));
        ctx.save(); ctx.globalAlpha = ka; ctx.strokeStyle = br.col; ctx.lineWidth = 4 * ka + 1;
        ctx.beginPath(); ctx.arc(br.x, br.y, br.r, 0, Math.PI * 2); ctx.stroke(); ctx.restore();
      }
      for (const sh of a.hmWinShards) {
        const sA = Math.max(0, Math.min(1, sh.life / Math.max(0.01, sh.maxLife)));
        ctx.save();
        ctx.globalAlpha = sA;
        ctx.translate(sh.x, sh.y);
        ctx.rotate(sh.rot);
        ctx.fillStyle = sh.col;
        ctx.fillRect(-sh.w / 2, -sh.h / 2, sh.w, sh.h);
        ctx.restore();
      }
    } else if (a.bstate.startsWith("secret_")) {
      const hk = a.secretOrangeHit
        ? imgs.hero_ko
        : (imgs[`hero_panic_idle_${Math.floor(animTime * (a.bstate === "secret_zeike_appear" ? 10 : 5)) % 4}`] || imgs.hero_idle_0);
      if (hk) {
        ctx.save();
        const syH = a.secretOrangeHit ? 0.55 : (1 + Math.sin(animTime * 7.5) * 0.04);
        const sxH = a.secretOrangeHit ? 1.25 : 1.0;
        ctx.translate(Math.round(a.secretHeroX), Math.round(a.secretHeroY + (a.secretOrangeHit ? 12 : 0)));
        ctx.scale(sxH, syH);
        ctx.drawImage(skinImg(hk), -hk.width / 2, -hk.height / 2);
        ctx.restore();
      }
      if (a.bstate === "secret_zeike_appear" || a.bstate === "secret_orange_drop" || a.bstate === "secret_static") {
        const zk = (a.bstate === "secret_orange_drop" || a.bstate === "secret_static")
          ? imgs.zeike_drop
          : (a.bt < 1.05 ? imgs.zeike_hold : imgs[`zeike_idle_${Math.floor(animTime * 4) % 2}`]);
        const zAl = a.bstate === "secret_zeike_appear" ? Math.max(0, Math.min(1, 1 - Math.max(0, (a.bt - 1.35) / 0.3))) : 1;
        if (zk) {
          ctx.save();
          const zg = ctx.createRadialGradient(a.secretZeikeX, a.secretZeikeY, 4, a.secretZeikeX, a.secretZeikeY, 42);
          zg.addColorStop(0, `rgba(255, 166, 40, ${0.32 * zAl})`);
          zg.addColorStop(1, "rgba(0,0,0,0)");
          ctx.fillStyle = zg;
          ctx.beginPath(); ctx.arc(a.secretZeikeX, a.secretZeikeY, 42, 0, Math.PI * 2); ctx.fill();
          ctx.globalAlpha = zAl;
          const zw = zk.width * 1.12, zh = zk.height * 1.12;
          ctx.drawImage(zk, Math.round(a.secretZeikeX - zw / 2), Math.round(a.secretZeikeY - zh / 2), zw, zh);
          ctx.restore();
        }
        if (imgs.giant_orange && (a.bstate === "secret_orange_drop" || a.bstate === "secret_static" || (a.bstate === "secret_zeike_appear" && a.bt < 1.05))) {
          const scX = a.secretOrangeHit ? 1.24 : 1.06;
          const scY = a.secretOrangeHit ? 0.90 : 1.06;
          const gw = imgs.giant_orange.width * scX;
          const gh = imgs.giant_orange.height * scY;
          ctx.drawImage(imgs.giant_orange, Math.round(288 - gw / 2), Math.round(a.secretOrangeY - gh / 2), gw, gh);
        }
      }
      for (const osp of a.orangeSparks) {
        const oa = Math.max(0, Math.min(1, osp.life / 0.85));
        ctx.fillStyle = `rgba(255, 164, 36, ${oa})`;
        ctx.fillRect(Math.round(osp.x), Math.round(osp.y), 4, 4);
      }
    } else if (a.bstate.startsWith("grab_") || a.bstate === "spike_impact") {
      if (a.lightsAlpha > 0.05) {
        const gh = ctx.createRadialGradient(a.grabHeroX, a.grabHeroY, 3, a.grabHeroX, a.grabHeroY, 38);
        gh.addColorStop(0, `rgba(110, 220, 255, ${0.55 * a.lightsAlpha})`);
        gh.addColorStop(1, "rgba(0,0,0,0)");
        ctx.fillStyle = gh;
        ctx.beginPath(); ctx.arc(a.grabHeroX, a.grabHeroY, 38, 0, Math.PI * 2); ctx.fill();
      }
      if (a.bstate === "grab_fly_in") {
        const lockR = 42 + (20 - 42) * a.grabFlyP;
        ctx.strokeStyle = "rgba(255, 56, 76, 0.85)";
        ctx.lineWidth = 2;
        ctx.beginPath(); ctx.arc(a.grabHeroX, a.grabHeroY, lockR, 0, Math.PI * 2); ctx.stroke();
      }
      const hm = a.bstate === "spike_impact" ? imgs.hero_ko : (a.bstate === "grab_fly_in" ? (imgs.hero_hurt || imgs.hero_idle_0) : imgs.hero_grabbed);
      if (hm) {
        ctx.save();
        ctx.translate(Math.round(a.grabHeroX), Math.round(a.grabHeroY));
        const rot = a.bstate === "grab_throw" ? a.throwP * Math.PI * 5 : (a.bstate === "grab_taunt" ? Math.sin(animTime * 32) * 0.14 : 0);
        ctx.rotate(rot);
        ctx.drawImage(skinImg(hm), -hm.width / 2, -hm.height / 2);
        ctx.restore();
      }
    } else {
      if (a.lightsAlpha > 0.05) {
        const gh = ctx.createRadialGradient(a.px, a.py - 4, 4, a.px, a.py - 4, 42);
        gh.addColorStop(0, `rgba(120, 228, 255, ${0.56 * a.lightsAlpha})`);
        gh.addColorStop(1, "rgba(0,0,0,0)");
        ctx.fillStyle = gh;
        ctx.beginPath(); ctx.arc(a.px, a.py - 4, 42, 0, Math.PI * 2); ctx.fill();
      }
      const blink = a.inv > 0 && Math.floor(animTime * 16) % 2 === 0;
      const panicking = a.lives === 1;
      const idleShake = (panicking && a.onGround && Math.abs(a.vx) <= 12) || (a.tauntT > 0 && a.tauntPanic) ? (Math.random() - 0.5) * 2.8 : 0;
      const hi = pickHeroSprite({
        hurtT: a.hurtT, onGround: a.onGround, vy: a.vy, vx: a.vx,
        doubleJumping: a.doubleJumping, landTimer: a.landTimer, skidTimer: a.skidTimer,
        dropkickT: a.dropkickT, recoilT: a.recoilT,
        tauntT: a.tauntT, tauntKey: a.tauntKey,
        panic: panicking,
      });
      const tsx = 1 + 0.24 * a.tauntScale;
      const tsy = 1 - 0.18 * a.tauntScale;
      drawTauntBurst(a.px, a.py - 4, a.tauntFlash, a.tauntPanic);
      drawSprite(hi, a.px + idleShake, a.py - 4, a.facing < 0, tsx, tsy, blink ? 0.35 : 1);
    }

    // Fake 1UP life traps glowing brightly in Last Life darkness (subtle red glitch blink reveals the trap!)
    for (const fl of a.fakeLives) {
      const fy = fl.y + Math.sin(fl.bob) * 4.5;
      const glitch = ((animTime + fl.bob) % 0.95) < 0.09;
      const glow = ctx.createRadialGradient(fl.x, fy, 3, fl.x, fy, 26);
      glow.addColorStop(0, glitch ? "rgba(255, 40, 62, 0.55)" : "rgba(72, 255, 138, 0.45)");
      glow.addColorStop(1, "rgba(0,0,0,0)");
      ctx.fillStyle = glow;
      ctx.beginPath(); ctx.arc(fl.x, fy, 26, 0, Math.PI * 2); ctx.fill();
      if (imgs.power_1up) {
        ctx.save();
        if (glitch) ctx.filter = "hue-rotate(-110deg) saturate(4) brightness(1.3)";
        ctx.drawImage(imgs.power_1up, fl.x - imgs.power_1up.width / 2, fy - imgs.power_1up.height / 2);
        ctx.restore();
      }
    }

    // Expanding Sega blast shockwave sprites (fake-life traps, lunge slams, spike impact!)
    for (const br of a.blastRings) {
      const ka = Math.max(0, Math.min(1, br.life / Math.max(0.01, br.maxLife)));
      const fi = Math.min(2, Math.floor((1 - ka) * 3));
      const isGold = /#ffe|#ffd|#fff|#32|#52/i.test(br.col || "");
      const bim = imgs[`exe_fx_blast_${isGold ? "gold" : "red"}_${fi}`];
      if (bim) {
        const diam = Math.max(24, br.r * 2.2);
        ctx.save();
        ctx.globalAlpha = Math.min(1, ka * 1.25);
        ctx.drawImage(bim, Math.round(br.x - diam / 2), Math.round(br.y - diam / 2), diam, diam);
        ctx.restore();
      } else {
        ctx.save();
        ctx.globalAlpha = ka;
        ctx.strokeStyle = br.col;
        ctx.lineWidth = 3.5 * ka + 1;
        ctx.beginPath(); ctx.arc(br.x, br.y, br.r, 0, Math.PI * 2); ctx.stroke();
        ctx.restore();
      }
    }

    // Sega pixel-art spark flares
    const spkIm = imgs[`exe_fx_spark_${a.godMode ? "gold" : "red"}_${Math.floor(animTime * 20) % 2}`];
    for (const spk of a.sparks) {
      const sa = Math.max(0, spk.life / 0.8);
      if (spkIm) {
        const ss = 9 + 5 * sa;
        ctx.save();
        ctx.globalAlpha = sa;
        ctx.drawImage(spkIm, Math.round(spk.x - ss / 2), Math.round(spk.y - ss / 2), ss, ss);
        ctx.restore();
      } else {
        ctx.globalAlpha = sa;
        ctx.fillStyle = "#ff2438";
        ctx.fillRect(Math.round(spk.x), Math.round(spk.y), 3, 3);
      }
    }
    ctx.globalAlpha = 1;

    if (a.flash > 0) {
      ctx.fillStyle = `rgba(255, 28, 42, ${a.flash * 0.55})`;
      ctx.fillRect(0, 0, CAM_W, CAM_H);
    }

    ctx.restore();

    // Epic retro CRT / VHS post-processing filters & combat action lines!
    const p2f = a.phase === 2;
    const pulseF = a.lightsOut ? 8.5 : (p2f ? 5.4 : 2.6);
    const hb = 0.5 + 0.5 * Math.sin(animTime * pulseF);
    const hideCineWash = a.bstate.startsWith("secret_") || a.bstate.startsWith("hm_win_") || a.bstate.startsWith("god_exec_");
    if (p2f && !hideCineWash) {
      ctx.fillStyle = `rgba(140, 6, 22, ${0.11 + 0.05 * hb})`;
      ctx.fillRect(0, 0, VIEW_W, VIEW_H);
    }
    // Pulsing dark-crimson heartbeat vignette
    const vigA = (a.lightsOut ? 0.30 : (p2f ? 0.24 : 0.16)) + 0.10 * hb;
    const vig = ctx.createRadialGradient(VIEW_W / 2, VIEW_H / 2, VIEW_H * 0.26, VIEW_W / 2, VIEW_H / 2, VIEW_W * 0.62);
    vig.addColorStop(0, "rgba(0,0,0,0)");
    vig.addColorStop(1, (p2f || a.lightsOut) ? `rgba(82, 0, 14, ${vigA + 0.18})` : `rgba(12, 0, 10, ${vigA + 0.12})`);
    ctx.fillStyle = vig;
    ctx.fillRect(0, 0, VIEW_W, VIEW_H);
    // Radial Sega/Anime speed lines during intense attacks, Phase 2 chase & hit flashes!
    const actionHot = a.bstate === "lunge" || a.bstate === "double_lunge" || a.bstate === "storm" || a.bstate === "ring_barrage" || a.bstate === "grab_fly_in" || a.bstate === "god_x_slash" || a.bstate === "god_spiral_nova" || a.bstate === "god_meteor_rain" || a.bstate === "god_exec_sigil" || a.bstate === "god_exec_smite" || (p2f && a.bstate === "chase") || a.flash > 0.25;
    if (actionHot && (!hideCineWash || a.bstate === "god_exec_sigil" || a.bstate === "god_exec_smite")) {
      const slA = 0.28 + ((a.bstate === "lunge" || a.bstate === "double_lunge" || a.flash > 0.25) ? 0.24 : 0);
      ctx.strokeStyle = a.flash > 0.25 ? `rgba(255, 224, 184, ${slA * 0.72})` : `rgba(255, 42, 68, ${slA})`;
      for (let sl = 0; sl < 18; sl++) {
        const ang = Math.random() * Math.PI * 2;
        const r0 = 330 + Math.random() * 140;
        const r1 = 690;
        ctx.lineWidth = 2 + Math.random() * 3.2;
        ctx.beginPath();
        ctx.moveTo(VIEW_W / 2 + Math.cos(ang) * r0, VIEW_H / 2 + Math.sin(ang) * r0);
        ctx.lineTo(VIEW_W / 2 + Math.cos(ang) * r1, VIEW_H / 2 + Math.sin(ang) * r1);
        ctx.stroke();
      }
    }
    // Authentic CRT horizontal scanlines
    ctx.fillStyle = `rgba(0, 0, 0, ${a.lightsOut ? 0.16 : (p2f ? 0.12 : 0.08)})`;
    for (let syF = 0; syF < VIEW_H; syF += 4) ctx.fillRect(0, syF, VIEW_W, 1.5);
    // Occasional Chromatic Aberration / RGB horizontal glitch tears
    const tearCh = (a.glitchT > 0 || a.lightsOut) ? 0.45 : (p2f ? 0.18 : 0.06);
    if (Math.random() < tearCh && !a.bstate.startsWith("secret_")) {
      const nt = a.glitchT > 0 ? 4 : ((p2f || a.lightsOut) ? 2 : 1);
      for (let tr = 0; tr < nt; tr++) {
        const ty = Math.random() * (VIEW_H - 8);
        const th = 3 + Math.random() * (a.glitchT > 0 ? 8 : 4);
        const ox = (Math.random() - 0.5) * 32;
        ctx.fillStyle = "rgba(255, 22, 56, 0.22)";
        ctx.fillRect(ox, ty, VIEW_W, th);
        ctx.fillStyle = "rgba(26, 232, 255, 0.16)";
        ctx.fillRect(-ox, ty + 2, VIEW_W, th);
      }
    }
    // Subtle VHS film grain specks
    const gn = (p2f || a.lightsOut) ? 30 : 14;
    for (let gr = 0; gr < gn; gr++) {
      const gv = Math.floor(150 + Math.random() * 105);
      ctx.fillStyle = `rgba(${gv}, ${gv}, ${gv}, ${p2f ? 0.14 : 0.09})`;
      ctx.fillRect(Math.random() * VIEW_W, Math.random() * VIEW_H, 4 + Math.random() * 10, 2);
    }

    // Cinematic black letterbox bars, crimson vignette, subtitle & fade-to-black during defeat sequence!
    if (a.cinemaBar > 0.5) {
      const bh = a.cinemaBar * 2;
      ctx.fillStyle = "#000";
      ctx.fillRect(0, 0, VIEW_W, bh);
      ctx.fillRect(0, VIEW_H - bh, VIEW_W, bh);
      ctx.fillStyle = "rgba(140, 0, 22, 0.28)";
      ctx.fillRect(0, 0, 36, VIEW_H);
      ctx.fillRect(VIEW_W - 36, 0, 36, VIEW_H);
      if (a.cinemaSub) {
        ctx.fillStyle = (a.bstate.startsWith("secret_") || a.bstate.startsWith("hm_win_") || a.bstate.startsWith("god_exec_")) ? "#ffe06b" : "#ff4d5c";
        ctx.font = "bold 24px monospace";
        ctx.textAlign = "center";
        ctx.fillText(a.cinemaSub, VIEW_W / 2, VIEW_H - bh / 2 + 8);
      }
    }
    if (a.hmWinDawnA > 0.01) {
      ctx.fillStyle = `rgba(255, 235, 163, ${a.hmWinDawnA})`;
      ctx.fillRect(0, 0, VIEW_W, VIEW_H);
    }
    // Crumbling Boss HP Bar shards drawn above cinema bars!
    for (const sh of a.barShards) {
      const saSh = Math.max(0, Math.min(1, sh.life / Math.max(0.01, sh.maxLife)));
      ctx.save();
      ctx.globalAlpha = saSh;
      ctx.translate(sh.x, sh.y);
      ctx.rotate(sh.rot);
      ctx.fillStyle = sh.col;
      ctx.fillRect(-sh.w / 2, -sh.h / 2, sh.w, sh.h);
      ctx.restore();
    }
    if (a.cinemaFade > 0.01) {
      ctx.fillStyle = `rgba(6, 0, 6, ${a.cinemaFade})`;
      ctx.fillRect(0, 0, VIEW_W, VIEW_H);
    }

    // Fullscreen grayscale TV snow / static noise for the secret orange ending!
    if (a.secretStaticA > 0.01) {
      const sa = a.secretStaticA;
      ctx.fillStyle = `rgba(20, 20, 24, ${sa})`;
      ctx.fillRect(0, 0, VIEW_W, VIEW_H);
      const bands = Math.floor(70 + 180 * sa);
      for (let i = 0; i < bands; i++) {
        const ny = Math.random() * VIEW_H;
        const nh = 4 + Math.random() * 14;
        const gv = Math.floor(Math.random() * 255);
        ctx.fillStyle = `rgba(${gv}, ${gv}, ${gv}, ${0.45 * sa})`;
        ctx.fillRect(0, ny, VIEW_W, nh);
      }
      const specks = Math.floor(180 + 360 * sa);
      for (let j = 0; j < specks; j++) {
        const sxN = Math.random() * VIEW_W;
        const syN = Math.random() * VIEW_H;
        const swN = 8 + Math.random() * 44;
        const shN = 4 + Math.random() * 12;
        const sv = Math.floor(Math.random() * 255);
        ctx.fillStyle = `rgba(${sv}, ${sv}, ${sv}, ${0.90 * sa})`;
        ctx.fillRect(sxN, syN, swN, shN);
      }
    }

    // Sudden CRT static noise burst on Phase 2 transition!
    if (a.staticT > 0) {
      const k = Math.max(0, Math.min(1, a.staticT / 0.65));
      ctx.fillStyle = `rgba(14, 2, 6, ${0.58 + 0.34 * k})`;
      ctx.fillRect(0, 0, VIEW_W, VIEW_H);
      for (let i = 0; i < 48; i++) {
        const y = Math.random() * VIEW_H;
        const h = 4 + Math.random() * 18;
        const br = Math.floor(60 + Math.random() * 195);
        ctx.fillStyle = Math.random() > 0.28
          ? `rgba(${br}, ${Math.floor(br * 0.88)}, ${Math.floor(br * 0.9)}, ${0.65 * k})`
          : `rgba(${br}, 20, 36, ${0.72 * k})`;
        ctx.fillRect(0, y, VIEW_W, h);
      }
      for (let j = 0; j < 150; j++) {
        const bx = Math.random() * VIEW_W;
        const by = Math.random() * VIEW_H;
        const bw = 12 + Math.random() * 72;
        const bh = 4 + Math.random() * 14;
        const v = Math.floor(Math.random() * 255);
        ctx.fillStyle = Math.random() > 0.22
          ? `rgba(${v}, ${v}, ${v}, ${0.85 * k})`
          : `rgba(255, 28, 48, ${0.75 * k})`;
        ctx.fillRect(bx, by, bw, bh);
      }
      for (let bar = 0; bar < 3; bar++) {
        const gy = (animTime * 1800 + bar * 215) % VIEW_H;
        ctx.fillStyle = `rgba(255, 238, 242, ${0.58 * k})`;
        ctx.fillRect(0, gy, VIEW_W, 12);
      }
    }
  }

  function renderExeOutro() {
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.imageSmoothingEnabled = false;
    ctx.fillStyle = exeOutroHmWin ? "#241938" : "#080e1c";
    ctx.fillRect(0, 0, VIEW_W, VIEW_H);
    const ta = imgs[EXE_TAUNT_SEQ[Math.floor(exeOutroT * (exeOutroHmWin ? 14 : 10)) % EXE_TAUNT_SEQ.length]];
    if (ta) {
      ctx.save();
      ctx.globalAlpha = exeOutroHmWin ? Math.max(0, 1 - exeOutroT * 0.42) : Math.max(0.25, 1 - exeOutroT * 0.16);
      const dw = ta.width * 3.1;
      const dh = ta.height * 3.1;
      ctx.drawImage(ta, (VIEW_W - dw) / 2, 118 - (exeOutroHmWin ? exeOutroT * 24 : 0), dw, dh);
      ctx.restore();
    }
    if (imgs.hero_victory_0 || imgs.hero_idle_0) {
      const hv = skinImg(imgs[`hero_victory_${Math.floor(exeOutroT * 6) % 2}`] || imgs.hero_idle_0);
      ctx.drawImage(hv, 165, 310, hv.width * 3.2, hv.height * 3.2);
    }
  }

  function renderExeSecretEnding() {
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.imageSmoothingEnabled = false;
    ctx.fillStyle = "#0c0c10";
    ctx.fillRect(0, 0, VIEW_W, VIEW_H);
    // Animated CRT TV noise background
    for (let i = 0; i < 65; i++) {
      const by = Math.random() * VIEW_H;
      const bh = 3 + Math.random() * 16;
      const v = Math.floor(38 + Math.random() * 210);
      ctx.fillStyle = `rgba(${v}, ${v}, ${v}, ${0.04 + Math.random() * 0.10})`;
      ctx.fillRect(0, by, VIEW_W, bh);
    }
    for (let j = 0; j < 160; j++) {
      const sxN = Math.random() * VIEW_W;
      const syN = Math.random() * VIEW_H;
      const v = Math.floor(Math.random() * 255);
      ctx.fillStyle = `rgba(${v}, ${v}, ${v}, 0.22)`;
      ctx.fillRect(sxN, syN, 8 + Math.random() * 44, 4 + Math.random() * 12);
    }
    if (imgs.hero_ko) {
      ctx.drawImage(imgs.hero_ko, 340, 356, 128, 84);
    }
    if (imgs.giant_orange) {
      ctx.drawImage(imgs.giant_orange, 304, 186, 200, 200);
    }
    const zk = imgs[`zeike_idle_${Math.floor(exeSecretT * 4) % 2}`] || imgs.zeike_idle_0;
    if (zk) {
      ctx.drawImage(zk, 610, 178, 192, 224);
    }
  }

  function renderExeGameOver() {
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.imageSmoothingEnabled = false;
    ctx.fillStyle = exeGodDeath ? "#0f0518" : "#060003";
    ctx.fillRect(0, 0, VIEW_W, VIEW_H);
    if (exeGodDeath) {
      ctx.strokeStyle = "rgba(255, 206, 72, 0.35)";
      ctx.lineWidth = 4;
      ctx.beginPath(); ctx.arc(VIEW_W / 2, VIEW_H / 2 - 20, 210 + Math.sin(exeFailT * 5) * 10, 0, Math.PI * 2); ctx.stroke();
    }
    const tw = imgs[`exe_twitch_${Math.floor(exeFailT * (exeGodDeath ? 12 : 9)) % 3}`];
    if (tw) {
      const s = 1.75;
      const dw = tw.width * s;
      const dh = tw.height * s;
      const j = exeGodDeath ? 9 : 4;
      ctx.drawImage(tw, (VIEW_W - dw) / 2 + (Math.random() - 0.5) * j, (VIEW_H - dh) / 2 - 20, dw, dh);
    }
    ctx.fillStyle = "rgba(255, 12, 24, 0.10)";
    for (let y = 0; y < VIEW_H; y += 5) ctx.fillRect(0, y, VIEW_W, 2);
  }

  function enterDevRoom() {
    stopWellDoneVideo();
    returnToDev = false;
    mode = "dev_room";
    devState.x = 36;
    devState.y = 244;
    devState.vx = 0;
    devState.vy = 0;
    devState.onGround = true;
    devState.nearest = "";
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    bannerEl.classList.remove("show");
    touchControls.classList.remove("playing");
    refreshDevStatus();
    $("devPrompt").textContent = "";
    $("devNotice").textContent = "";
    showOverlay("devRoom");
    playBgm("gg_finale");
  }

  function triggerDevAction(id) {
    playSfx("click");
    if (id === "normal" || id === "good" || id === "true") {
      currentEnding = id;
      returnToDev = true;
      enterEndingCutscene();
    } else if (id === "well_done") {
      returnToDev = true;
      playWellDoneAnimation();
    } else if (id === "boss_fail") {
      returnToDev = true;
      enterBossDefeatCutscene();
    } else if (id === "exe_secret") {
      returnToDev = true;
      playSfx("exe_teleport");
      enterExeIntro(true);
    } else if (id === "reset") {
      overlays.devConfirm.classList.add("show");
    }
  }

  function unlockAllProgress() {
    save.unlocked = levels.length;
    levels.forEach((l) => {
      save.stars[l.index] = 3;
      save.bestOranges[l.index] = l.oranges.length;
    });
    save.endings = { normal: true, good: true, true: true };
    persistSave();
    playSfx("one_up");
    refreshDevStatus();
    showDevNotice("Открыто всё: 7 уровней, 210/210 апельсинов, все 3 концовки!");
  }

  function resetAllProgress() {
    save = {
      unlocked: 1,
      stars: { 1: 0, 2: 0, 3: 0, 4: 0 },
      bestScores: { 1: 0, 2: 0, 3: 0, 4: 0 },
      bestOranges: { 1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0 },
      endings: { normal: false, good: false, true: false },
      secretExe: false,
    };
    totalRunScore = 0;
    runOranges = 0;
    currentEnding = "normal";
    persistentLives = START_LIVES;
    try {
      localStorage.removeItem(SAVE_KEY);
      localStorage.removeItem("orange_quest_save_v2");
      localStorage.removeItem("orange_quest_save_v1");
    } catch (_) {}
    overlays.devConfirm.classList.remove("show");
    playSfx("lamp_off");
    refreshDevStatus();
    refreshMenuProgress();
    showDevNotice("Весь прогресс сброшен!");
  }

  function finishWellDone() {
    stopWellDoneVideo();
    if (returnToDev) enterDevRoom();
    else enterEndingCutscene();
  }

  function showVictorySummary() {
    mode = "victory";
    const enRu = currentEnding === "true" ? "Истинная (100%)" : (currentEnding === "good" ? "Хорошая" : "Обычная");
    $("victoryStats").innerHTML =
      `Концовка: <b>${enRu}</b><br/><br/>` +
      `Апельсины (лучший сбор): <b>${totalBestOranges()} / ${TOTAL_GAME_ORANGES}</b><br/>` +
      `Открыто концовок: <b>${totalEndingsUnlocked()} / 3</b><br/>` +
      `Всего звёзд: <b>${totalStars()} / ${levels.length * 3}</b><br/>` +
      `Итоговый счёт: <b>${totalRunScore}</b>`;
    showOverlay("victory");
    playSfx("victory");
  }

  function updateHud() {
    if (!state) return;
    const hp = Math.max(0, Math.min(3, state.health));
    const ring = $("hudHpRing");
    if (ring) {
      ring.src = `./projekt/Assets/Sprites/hp_ring_${hp}.png`;
      ring.className = `hp-ring-${hp}`;
    }
    hudLives.textContent = `×${state.lives}`;
    hudOranges.textContent = `${state.oranges}/${state.totalOranges}`;
    hudKeyWrap.classList.toggle("show", state.keysHeld > 0);
    hudKeys.textContent = String(state.keysHeld);

    const pills = [];
    if (state.power.shield) {
      pills.push(`<span class="buff-pill shield"><img src="./projekt/Assets/Sprites/power_shield.png" alt="shield"/>ЩИТ</span>`);
    }
    if (state.power.speed > 0) {
      pills.push(`<span class="buff-pill speed"><img src="./projekt/Assets/Sprites/power_speed.png" alt="speed"/>${Math.ceil(state.power.speed)}с</span>`);
    }
    if (state.power.magnet > 0) {
      pills.push(`<span class="buff-pill magnet"><img src="./projekt/Assets/Sprites/power_magnet.png" alt="magnet"/>${Math.ceil(state.power.magnet)}с</span>`);
    }
    if (state.power.feather > 0) {
      pills.push(`<span class="buff-pill feather"><img src="./projekt/Assets/Sprites/power_feather.png" alt="feather"/>${Math.ceil(state.power.feather)}с</span>`);
    }
    hudBuffs.innerHTML = pills.join("");

    hudScore.textContent = `Очки: ${state.score}`;
    const s = Math.floor(state.time);
    hudTime.textContent = `${String(Math.floor(s / 60)).padStart(2, "0")}:${String(s % 60).padStart(2, "0")}`;
  }

  function spawnDust(x, y, color, count = 5) {
    for (let i = 0; i < count; i++) {
      state.particles.push({
        x, y,
        vx: (Math.random() - 0.5) * 95,
        vy: -15 - Math.random() * 68,
        life: 0.25 + Math.random() * 0.22,
        maxLife: 0.47,
        color,
        size: 2 + Math.random() * 2,
      });
    }
  }

  function spawnPopup(x, y, text, color = "#ffe17a") {
    state.popups.push({ x, y, text, color, life: 0.9, maxLife: 0.9 });
  }

  // Collision helpers
  function isSolidCell(tx, ty) {
    if (tx < 0 || tx >= lv.width || ty < 0) return false;
    if (solidMap.has(`${tx},${ty}`)) return true;
    for (const g of state.gates) {
      if (g.open) continue;
      const gx = Math.floor(g.x / TILE);
      const topY = Math.floor((g.y - g.h / 2) / TILE);
      const botY = Math.floor((g.y + g.h / 2 - 1) / TILE);
      if (tx === gx && ty >= topY && ty <= botY) return true;
    }
    for (const c of state.crumbles) {
      if (c.state === "gone") continue;
      if (tx === Math.floor(c.x / TILE) && ty === Math.floor(c.y / TILE)) return true;
    }
    return false;
  }

  function overlapsRect(ax, ay, aw, ah, bx, by, bw, bh) {
    return (
      Math.abs(ax - bx) * 2 < aw + bw &&
      Math.abs(ay - by) * 2 < ah + bh
    );
  }

  function applyPowerup(pu) {
    const k = pu.kind;
    if (k === "shield") {
      state.power.shield = true;
      state.score += 150;
      playSfx("powerup", 1.0);
      spawnDust(pu.x, pu.y, "#5ae3ff", 12);
      spawnPopup(pu.x, pu.y - 14, "ЩИТ!", "#7eeeff");
    } else if (k === "speed") {
      state.power.speed = 8.0;
      state.score += 150;
      playSfx("powerup", 1.15);
      spawnDust(pu.x, pu.y, "#ffd84d", 12);
      spawnPopup(pu.x, pu.y - 14, "СКОРОСТЬ!", "#ffe375");
    } else if (k === "magnet") {
      state.power.magnet = 10.0;
      state.score += 150;
      playSfx("powerup", 0.92);
      spawnDust(pu.x, pu.y, "#ff7890", 12);
      spawnPopup(pu.x, pu.y - 14, "МАГНИТ!", "#ff9eb0");
    } else if (k === "feather") {
      state.power.feather = 10.0;
      state.score += 150;
      playSfx("powerup", 1.25);
      spawnDust(pu.x, pu.y, "#c6f8ff", 12);
      spawnPopup(pu.x, pu.y - 14, "ТРОЙНОЙ ПРЫЖОК!", "#d4fbff");
    } else if (k === "oneup") {
      state.lives = Math.min(Math.max(MAX_LIVES, debugLivesOverride), state.lives + 1);
      persistentLives = state.lives;
      state.score += 300;
      playSfx("one_up");
      spawnDust(pu.x, pu.y, "#68ff8a", 16);
      spawnPopup(pu.x, pu.y - 16, "1-UP! +1 ЖИЗНЬ", "#7cff9c");
    }
    updateHud();
  }

  function startDefeatAnimation(cause, sourceX) {
    const p = state.player;
    p.riding = null;
    p.vx = 0;
    p.vy = 0;
    const kd = p.x < sourceX ? -1 : 1;
    state.dying = {
      cause,
      timer: 0,
      vx: cause === "enemy" ? kd * 145 : 0,
      vy: cause === "fall" ? 260 : (cause === "spikes" ? -175 : -290),
      rot: 0,
      offX: 0,
    };
    if (cause === "fall") {
      playSfx("death_fall");
      spawnDust(p.x, p.y, "#d8ebff", 10);
    } else if (cause === "spikes") {
      playSfx("death_spikes");
      spawnDust(p.x, p.y, "#ff3838", 16);
    } else {
      playSfx("death_enemy");
      spawnDust(p.x, p.y, "#ffd654", 16);
    }
  }

  function finishDefeatAnimation() {
    const cause = state.dying.cause;
    state.dying = null;
    state.lives = Math.max(0, state.lives - 1);
    persistentLives = state.lives;
    resetPowerups(state);
    updateHud();

    if (state.lives > 0) {
      state.health = MAX_HEALTH;
      const p = state.player;
      p.x = state.spawn.x;
      p.y = state.spawn.y;
      p.vx = 0;
      p.vy = 0;
      p.invuln = 1.6;
      p.hurtTimer = 0;
      playSfx("life_lost");
      const causeRu = cause === "fall" ? "Падение!" : (cause === "spikes" ? "Шипы!" : "Нокаут!");
      showBanner(`ЖИЗНЬ −1 (${causeRu})`, `Осталось жизней: ${state.lives}`, true);
      updateHud();
    } else {
      // If all lives are lost during the Boss Fight -> dramatic Boss Defeat Cutscene first!
      if (state && state.bossActive) {
        enterBossDefeatCutscene();
      } else {
        enterContinueScreen();
      }
    }
  }

  function damagePlayer(sourceX, knockUp = -220, cause = "enemy") {
    const p = state.player;
    if (state.dying || p.invuln > 0 || mode !== "playing") return;
    if (state.power.shield) {
      state.power.shield = false;
      p.invuln = 1.25;
      p.hurtTimer = 0.16;
      p.vx = (p.x < sourceX ? -1 : 1) * 140;
      p.vy = -180;
      state.cam.shake = 3.5;
      playSfx("shield_break");
      spawnDust(p.x, p.y, "#5ae3ff", 14);
      spawnPopup(p.x, p.y - 16, "ЩИТ СЛОМАН!", "#7eeeff");
      updateHud();
      return;
    }

    state.health = Math.max(0, state.health - 1);
    state.combo = 0;
    state.cam.shake = 5.5;
    updateHud();

    if (state.health <= 0) {
      startDefeatAnimation(cause, sourceX);
    } else {
      playSfx("hurt");
      p.invuln = 1.35;
      p.hurtTimer = 0.24;
      p.vx = (p.x < sourceX ? -1 : 1) * 160;
      p.vy = knockUp;
      spawnDust(p.x, p.y, "#ff5c5c", 10);
    }
  }

  function completeLevel() {
    if (state.goal.triggered) return;
    state.goal.triggered = true;
    const isLast = curLevelIdx >= levels.length;
    const timeBonus = Math.max(0, Math.floor((150 - state.time) * 5));
    const lifeBonus = state.lives * 150 + state.health * 100;
    state.score += 500 + timeBonus + lifeBonus;
    state.bossActive = false;
    totalRunScore += state.score;
    runOranges += state.oranges;
    const ratio = state.totalOranges > 0 ? state.oranges / state.totalOranges : 1;
    const stars = ratio >= 0.85 && state.lives >= 2 ? 3 : ratio >= 0.5 ? 2 : 1;
    if (stars > (save.stars[curLevelIdx] || 0)) save.stars[curLevelIdx] = stars;
    if (state.score > (save.bestScores[curLevelIdx] || 0)) save.bestScores[curLevelIdx] = state.score;
    if (state.oranges > (save.bestOranges[curLevelIdx] || 0)) save.bestOranges[curLevelIdx] = state.oranges;
    if (curLevelIdx >= save.unlocked && curLevelIdx < levels.length) save.unlocked = curLevelIdx + 1;
    if (isLast) {
      const bo = totalBestOranges();
      currentEnding = (bo >= TOTAL_GAME_ORANGES || runOranges >= TOTAL_GAME_ORANGES)
        ? "true"
        : ((bo >= 90 || runOranges >= 90) ? "good" : "normal");
      save.endings[currentEnding] = true;
    }
    persistSave();
    stopBgm();
    playSfx(isLast ? "victory" : "level_clear");
    touchControls.classList.remove("playing");
    bossBar.classList.remove("show");
    updateHud();

    mode = "win";
    winAutoTimer = isLast ? 1.85 : 0;
    $("winTitle").textContent = isLast ? "Цитадель пройдена!" : "Уровень пройден!";
    $("winStars").innerHTML = [0, 1, 2]
      .map((i) => `<img src="./projekt/Assets/Sprites/${i < stars ? "star_full" : "star_empty"}.png" alt="*" />`)
      .join("");
    const sec = Math.floor(state.time);
    $("winStats").innerHTML =
      `Апельсины: <b>${state.oranges} / ${state.totalOranges}</b> &nbsp;•&nbsp; ` +
      `Время: <b>${String(Math.floor(sec / 60)).padStart(2, "0")}:${String(sec % 60).padStart(2, "0")}</b><br/>` +
      `Бонус жизней: +${lifeBonus} &nbsp;•&nbsp; Очки уровня: <b>${state.score}</b>`;
    $("btnNext").textContent = isLast ? "WELL DONE! (Автозапуск…)" : "СЛЕДУЮЩИЙ УРОВЕНЬ";
    showOverlay("win");
  }

  function openGate(g) {
    if (g.open) return;
    g.open = true;
    playSfx("unlock");
    spawnDust(g.x, g.y, "#ffe17a", 12);
    spawnPopup(g.x, g.y - 24, "ОТКРЫТО!", "#ffe866");
  }

  // Fixed-timestep update
  function step(dt) {
    animTime += dt;

    // Opening Cutscene (Mega Man 2 tower scroll!)
    if (mode === "opening") {
      opState.t += dt;
      if (opState.flash > 0) opState.flash = Math.max(0, opState.flash - dt * 2.8);
      const pan = Math.min(1, opState.t / 11.5);
      if (pan >= 0.86 && !opState.lightningDone) {
        opState.lightningDone = true;
        opState.flash = 0.92;
        playSfx("lightning");
      }
      if (opState.lineIdx < OPENING_LINES.length) {
        const txt = OPENING_LINES[opState.lineIdx];
        if (opState.charPos < txt.length) {
          const prev = Math.floor(opState.charPos);
          opState.charPos += dt * 28;
          const cur = Math.min(txt.length, Math.floor(opState.charPos));
          $("openingStory").textContent = txt.slice(0, cur);
          if (cur > prev && cur % 3 === 0) playSfx("text_blip", 0.95 + Math.random() * 0.14, 0.25);
        } else {
          opState.hold += dt;
          if (opState.hold >= 1.55) {
            opState.hold = 0;
            opState.charPos = 0;
            opState.lineIdx += 1;
            if (opState.lineIdx >= OPENING_LINES.length) $("openingStory").textContent = "";
          }
        }
      } else if (!opState.titleShown && pan >= 0.98) {
        opState.titleShown = true;
        $("openingTitle").classList.add("show");
        $("openingHint").textContent = "Нажмите Пробел / Enter / Клик — В ГЛАВНОЕ МЕНЮ";
        playSfx("intro_sting");
      }
      if (opState.t >= 18.0) openMenu();
      return;
    }

    // Level Mini-Intro timer
    if (mode === "level_intro") {
      levelIntroTimer -= dt;
      if (levelIntroTimer <= 0) finishLevelIntro();
      return;
    }

    if (mode === "exe_intro") {
      exeIntro.t += dt;
      if (exeIntro.flash > 0) exeIntro.flash = Math.max(0, exeIntro.flash - dt * 2.5);
      if (!exeIntro.reveal && exeIntro.t >= 2.2) {
        exeIntro.reveal = true;
        exeIntro.flash = 0.95;
        playSfx("lightning");
        playSfx("boss_laugh");
      }
      if (exeIntro.lineIdx < EXE_INTRO_LINES.length) {
        const txt = EXE_INTRO_LINES[exeIntro.lineIdx];
        if (exeIntro.charPos < txt.length) {
          const prev = Math.floor(exeIntro.charPos);
          exeIntro.charPos += dt * 32;
          const cur = Math.min(txt.length, Math.floor(exeIntro.charPos));
          $("exeIntroDlg").textContent = txt.slice(0, cur);
          if (cur > prev && cur % 3 === 0) playSfx("text_blip", 0.55, 0.28);
        } else {
          exeIntro.hold += dt;
          if (exeIntro.hold >= 1.2) {
            exeIntro.hold = 0;
            exeIntro.charPos = 0;
            exeIntro.lineIdx += 1;
          }
        }
      } else {
        enterExeArena();
      }
      return;
    }

    if (mode === "exe_arena") {
      updateExeArena(dt);
      return;
    }

    if (mode === "exe_outro") {
      exeOutroT += dt;
      return;
    }

    if (mode === "exe_secret") {
      exeSecretT += dt;
      return;
    }

    if (mode === "exe_gameover") {
      exeFailT += dt;
      return;
    }
    if (mode === "exe_ut") {
      updateExeUT(dt);
      return;
    }
    if (mode === "gunsaw_gauntlet") {
      updateGunsawGauntlet(dt);
      return;
    }
    if (mode === "survival") {
      updateSurvival(dt);
      return;
    }
    if (mode === "bee_hive") {
      updateBeeHive(dt);
      return;
    }
    if (mode === "tails_exe") {
      updateTailsExe(dt);
      return;
    }
    if (mode === "gunsaw_test") {
      updateGunsawTest(dt);
      return;
    }

    // Boss Defeat Cutscene
    if (mode === "boss_defeat") {
      bdState.t += dt;
      if (bdState.flash > 0) bdState.flash = Math.max(0, bdState.flash - dt * 2.4);
      if (!bdState.laughDone && bdState.t >= 0.45) {
        bdState.laughDone = true;
        playSfx("boss_laugh");
      }
      for (const em of bossEmbers) {
        em.y += em.vy * dt;
        if (em.y < -10) { em.y = VIEW_H + 10; em.x = Math.random() * VIEW_W; }
      }
      if (bdState.lineIdx < BOSS_DEFEAT_LINES.length) {
        const txt = BOSS_DEFEAT_LINES[bdState.lineIdx];
        if (bdState.charPos < txt.length) {
          const prev = Math.floor(bdState.charPos);
          bdState.charPos += dt * 30;
          const cur = Math.min(txt.length, Math.floor(bdState.charPos));
          $("bdDialog").textContent = txt.slice(0, cur);
          if (cur > prev && cur % 3 === 0) playSfx("text_blip", 0.65, 0.30);
        } else {
          bdState.hold += dt;
          if (bdState.hold >= 1.65) {
            bdState.hold = 0;
            bdState.charPos = 0;
            bdState.lineIdx += 1;
            if (bdState.lineIdx === 1) {
              bdState.flash = 0.65;
              playSfx("lightning");
            }
          }
        }
      } else {
        returnToDev ? enterDevRoom() : enterContinueScreen();
      }
      return;
    }

    if (mode === "dev_room") {
      devState.t += dt;
      if (devState.noticeTimer > 0) {
        devState.noticeTimer -= dt;
        if (devState.noticeTimer <= 0) $("devNotice").textContent = "";
      }
      const confirmOpen = overlays.devConfirm.classList.contains("show");
      const dir = confirmOpen ? 0 : ((keys.right ? 1 : 0) - (keys.left ? 1 : 0));
      const target = dir * BASE_SPEED;
      devState.vx = devState.vx < target ? Math.min(target, devState.vx + 1400 * dt) : Math.max(target, devState.vx - 1400 * dt);
      if (dir !== 0) devState.facing = dir;
      if (!confirmOpen && jumpPressedThisFrame && devState.onGround) {
        devState.vy = JUMP_VEL;
        devState.onGround = false;
        playSfx("jump");
      }
      if (!devState.onGround) devState.vy = Math.min(MAX_FALL, devState.vy + GRAVITY * dt);
      devState.x = Math.max(20, Math.min(CAM_W - 20, devState.x + devState.vx * dt));
      devState.y += devState.vy * dt;
      if (devState.y >= 244) {
        devState.y = 244;
        devState.vy = 0;
        devState.onGround = true;
      }
      let bestId = "";
      let bestD = 34;
      if (!confirmOpen) {
        for (const pd of DEV_PEDESTALS) {
          const d = Math.abs(devState.x - pd.x);
          if (d < bestD) { bestD = d; bestId = pd.id; }
        }
      }
      devState.nearest = bestId;
      $("devPrompt").textContent = bestId
        ? `[E / Enter] — Активировать: ${DEV_PEDESTALS.find((p) => p.id === bestId).label}`
        : "";
      return;
    }

    if (mode === "ending") {
      endTime += dt;
      return;
    }

    // Auto-launch Well Done animation after clearing final level!
    if (mode === "win" && winAutoTimer > 0) {
      winAutoTimer -= dt;
      if (winAutoTimer <= 0) playWellDoneAnimation();
      return;
    }

    // Update Continue Spotlight countdown
    if (mode === "continue") {
      contState.t += dt;
      for (const m of dustMotes) {
        m.y += m.vy * dt;
        if (m.y < 155) {
          m.y = 435;
          m.x = (Math.random() - 0.5) * 420;
        }
      }
      if (contState.shuttingDown) {
        contState.shutdownT += dt;
        if (contState.shutdownT >= 0.72) enterGameOver();
        return;
      }
      contState.timeLeft = Math.max(0, contState.timeLeft - dt);
      const sec = Math.ceil(contState.timeLeft);
      continueTimerEl.textContent = String(sec);
      if (sec < contState.lastSec && sec > 0) {
        contState.lastSec = sec;
        playSfx("tick");
        continueTimerEl.classList.add("pulse");
        setTimeout(() => continueTimerEl.classList.remove("pulse"), 160);
      }
      if (contState.timeLeft <= 0) {
        startContinueShutdown();
      }
      return;
    }

    if (mode !== "playing" || !state) return;

    // Particles & popups always tick
    for (let i = state.particles.length - 1; i >= 0; i--) {
      const pt = state.particles[i];
      pt.life -= dt;
      if (pt.life <= 0) { state.particles.splice(i, 1); continue; }
      pt.x += pt.vx * dt;
      pt.y += pt.vy * dt;
      pt.vy += 180 * dt;
    }
    for (let i = state.popups.length - 1; i >= 0; i--) {
      const pp = state.popups[i];
      pp.life -= dt;
      if (pp.life <= 0) { state.popups.splice(i, 1); continue; }
      pp.y -= 26 * dt;
    }

    if (state.cam.shake > 0) state.cam.shake = Math.max(0, state.cam.shake - dt * 28);

    // Process defeat animation sequence before consuming a life
    if (state.dying) {
      const d = state.dying;
      const p = state.player;
      d.timer += dt;
      if (d.cause === "fall") {
        p.y += d.vy * dt;
        d.vy = Math.min(560, d.vy + 420 * dt);
        d.rot += 10.0 * dt;
        if (d.timer >= 0.85) finishDefeatAnimation();
      } else if (d.cause === "spikes") {
        if (d.timer < 0.22) {
          p.y += d.vy * dt;
          d.vy += 780 * dt;
          d.offX = (Math.random() - 0.5) * 6;
        } else {
          d.offX = 0;
          p.y += 180 * dt;
          d.rot = Math.min(Math.PI / 2, d.rot + 5.0 * dt);
        }
        if (d.timer >= 1.05) finishDefeatAnimation();
      } else {
        p.x += d.vx * dt;
        p.y += d.vy * dt;
        d.vy += 760 * dt;
        d.rot += 12.5 * dt;
        if (d.timer >= 1.15) finishDefeatAnimation();
      }
      return;
    }

    state.time += dt;
    if (state.power.speed > 0) state.power.speed = Math.max(0, state.power.speed - dt);
    if (state.power.magnet > 0) state.power.magnet = Math.max(0, state.power.magnet - dt);
    if (state.power.feather > 0) state.power.feather = Math.max(0, state.power.feather - dt);

    if (bannerTimer > 0) {
      bannerTimer -= dt;
      if (bannerTimer <= 0) bannerEl.classList.remove("show");
    }

    const p = state.player;
    if (p.invuln > 0) p.invuln = Math.max(0, p.invuln - dt);
    if (p.hurtTimer > 0) p.hurtTimer = Math.max(0, p.hurtTimer - dt);

    // Move platforms
    for (const pl of state.platforms) {
      const tx = pl.toEnd ? pl.ex : pl.sx;
      const ty = pl.toEnd ? pl.ey : pl.sy;
      const vx = tx - pl.x;
      const vy = ty - pl.y;
      const dist = Math.hypot(vx, vy);
      if (dist < 1) {
        pl.dx = 0; pl.dy = 0;
        pl.toEnd = !pl.toEnd;
      } else {
        const mv = Math.min(dist, pl.speed * dt);
        pl.dx = (vx / dist) * mv;
        pl.dy = (vy / dist) * mv;
        pl.x += pl.dx;
        pl.y += pl.dy;
      }
    }

    if (p.riding) {
      p.x += p.riding.dx;
      p.y += p.riding.dy;
    }

    // Crumble blocks update
    for (const c of state.crumbles) {
      if (c.state === "shake") {
        c.timer -= dt;
        if (c.timer <= 0) {
          c.state = "gone";
          c.timer = 3.2;
          playSfx("crumble");
          spawnDust(c.x, c.y, "#c9b39c", 8);
        }
      } else if (c.state === "gone") {
        c.timer -= dt;
        if (c.timer <= 0) c.state = "solid";
      }
    }

    // Springs animation timer
    for (const s of state.springs) {
      if (s.bounceTimer > 0) s.bounceTimer = Math.max(0, s.bounceTimer - dt);
    }

    // Active power-up stats
    const curSpeed = BASE_SPEED * (state.power.speed > 0 ? 1.42 : 1.0);
    const maxJumps = state.power.feather > 0 ? 3 : 2;
    const jumpMult = state.power.feather > 0 ? 1.12 : 1.0;

    // Player ground / coyote
    if (p.onGround) {
      if (p.wasOnGround === false) {
        p.landTimer = 0.11;
        p.doubleJumping = false;
        spawnDust(p.x, p.y + p.h / 2, "#e8e2cc", 4);
      }
      p.coyote = COYOTE_TIME;
      p.jumpsLeft = maxJumps;
      p.dropkickUsedAir = false;
      if (state.combo > 0 && p.vy >= 0) state.combo = 0;
    } else {
      p.coyote = Math.max(0, p.coyote - dt);
      p.vy = Math.min(MAX_FALL, p.vy + GRAVITY * dt);
    }
    p.wasOnGround = p.onGround;
    if (p.landTimer > 0) p.landTimer = Math.max(0, p.landTimer - dt);
    if (p.skidTimer > 0) p.skidTimer = Math.max(0, p.skidTimer - dt);
    if (p.dropkickCd > 0) p.dropkickCd = Math.max(0, p.dropkickCd - dt);
    if (p.recoilT > 0) p.recoilT = Math.max(0, p.recoilT - dt);
    if (p.tauntCd > 0) p.tauntCd = Math.max(0, p.tauntCd - dt);
    if (p.tauntFlash > 0) p.tauntFlash = Math.max(0, p.tauntFlash - dt);
    if (p.tauntT > 0) p.tauntT = Math.max(0, p.tauntT - dt);
    p.tauntScale = Math.max(0, (p.tauntScale || 0) - dt * 5.0);
    if (tauntPressedThisFrame && !(p.tauntCd > 0) && !(p.dropkickT > 0) && p.hurtTimer <= 0) {
      if (state.lives === 1) {
        p.tauntKey = "hero_taunt_panic";
        p.tauntPanic = true;
        playSfx("taunt", 0.82);
        spawnDust(p.x, p.y - 4, "#ff4d66", 7);
      } else {
        p.tauntKey = `hero_taunt_${tauntCycleIdx}`;
        tauntCycleIdx = (tauntCycleIdx + 1) % 3;
        p.tauntPanic = false;
        playSfx("taunt", 0.96 + Math.random() * 0.12);
        spawnDust(p.x, p.y - 4, "#ffe86c", 7);
      }
      p.tauntT = 0.38;
      p.tauntCd = 0.48;
      p.tauntFlash = 0.34;
      p.tauntScale = 1.0;
    }

    // Jump buffer (+ Crouch + Jump => DROPKICK, max 1 per airtime until touching ground!)
    if (jumpPressedThisFrame) {
      if (keys.down && !(p.dropkickCd > 0) && !(p.dropkickT > 0) && !p.dropkickUsedAir && p.hurtTimer <= 0) {
        p.dropkickT = 0.28;
        p.dropkickCd = 0.48;
        p.dropkickUsedAir = true;
        p.recoilT = 0;
        p.dropkickDir = p.facing;
        p.vx = p.dropkickDir * 345;
        p.vy = -95;
        p.onGround = false;
        p.riding = null;
        p.coyote = 0;
        p.jumpBuf = 0;
        p.doubleJumping = false;
        playSfx("dropkick");
        state.cam.shake = Math.max(state.cam.shake, 2.2);
        spawnDust(p.x - p.dropkickDir * 6, p.y + 8, "#7ce8ff", 6);
      } else {
        p.jumpBuf = JUMP_BUFFER;
      }
    } else p.jumpBuf = Math.max(0, p.jumpBuf - dt);

    if (p.dropkickT > 0) {
      p.dropkickT -= dt;
      p.vx = p.dropkickDir * 345;
      p.vy = Math.min(120, p.vy + GRAVITY * 0.25 * dt);
      if (Math.random() < 0.55) spawnDust(p.x - p.dropkickDir * 8, p.y + 2, "#ffe164", 1);
      if (p.dropkickT <= 0) {
        p.dropkickT = 0;
        p.vx *= 0.45;
      }
    } else if (p.jumpBuf > 0 && p.hurtTimer <= 0) {
      if (p.coyote > 0) {
        p.vy = JUMP_VEL * jumpMult;
        p.onGround = false;
        p.riding = null;
        p.coyote = 0;
        p.jumpBuf = 0;
        p.jumpsLeft = maxJumps - 1;
        p.doubleJumping = false;
        playSfx("jump");
        spawnDust(p.x, p.y + p.h / 2, "#ece6d0", 5);
      } else if (p.jumpsLeft > 0) {
        p.vy = DOUBLE_JUMP_VEL * jumpMult;
        p.jumpBuf = 0;
        p.jumpsLeft -= 1;
        p.doubleJumping = true;
        playSfx("double_jump", state.power.feather > 0 ? 1.15 : 1.0);
        spawnDust(p.x, p.y + p.h / 2, state.power.feather > 0 ? "#b8f7ff" : "#73c7ff", 7);
      }
    }

    if (jumpReleasedThisFrame && !(p.dropkickT > 0) && p.vy < -95) {
      p.vy *= 0.52;
    }

    // Horizontal movement (paused during dropkick flight / aerial recoil hop)
    const dir = (p.hurtTimer <= 0 && !(p.dropkickT > 0) && !(p.recoilT > 0)) ? (keys.right ? 1 : 0) - (keys.left ? 1 : 0) : 0;
    if (p.onGround && dir !== 0 && Math.abs(p.vx) > 85 && Math.sign(dir) !== Math.sign(p.vx)) {
      p.skidTimer = 0.14;
    }
    const accel = p.onGround ? GROUND_ACCEL : AIR_ACCEL;
    const decel = p.onGround ? GROUND_DECEL : AIR_DECEL;
    if (p.dropkickT > 0 || p.recoilT > 0) {
      // Keep dropkick/recoil momentum clean
    } else if (dir !== 0) {
      const target = dir * curSpeed;
      p.vx = p.vx < target ? Math.min(target, p.vx + accel * dt) : Math.max(target, p.vx - accel * dt);
      p.facing = dir;
    } else {
      if (Math.abs(p.vx) <= decel * dt) p.vx = 0;
      else p.vx -= Math.sign(p.vx) * decel * dt;
    }

    // Move X + resolve solid walls (stop dropkick cleanly without recoil!)
    const prevX = p.x;
    p.x += p.vx * dt;
    resolveHorizontal(p);
    if (p.dropkickT > 0 && Math.abs(p.x - prevX) < Math.abs(p.vx * dt) * 0.25) {
      p.dropkickT = 0;
      p.vx = 0;
      state.cam.shake = 2.0;
      spawnDust(p.x + p.dropkickDir * 8, p.y, "#ffe164", 4);
    }
    p.x = Math.max(TILE + p.w / 2, Math.min(lv.width * TILE - TILE - p.w / 2, p.x));
    // Secret Level 1 trigger: walk LEFT into the crimson glitch anomaly!
    if (curLevelIdx === 1 && p.x <= 28 && !state.dead && !state.won) {
      playSfx("exe_teleport");
      enterExeIntro(false);
      return;
    }

    // Move Y + resolve floors/ceilings + one-way moving platforms
    const prevBottom = p.y + p.h / 2;
    p.y += p.vy * dt;
    p.onGround = false;
    p.riding = null;
    resolveVertical(p, prevBottom);

    // Check crumble blocks underfoot
    for (const c of state.crumbles) {
      if (c.state === "solid" && p.onGround) {
        if (Math.abs(p.x - c.x) < p.w / 2 + 8 && Math.abs((p.y + p.h / 2) - (c.y - 8)) < 3) {
          c.state = "shake";
          c.timer = 0.55;
        }
      }
    }

    // Running / speed boots dust
    if (Math.abs(p.vx) > 85 && (p.onGround || state.power.speed > 0)) {
      p.dustCd -= dt;
      if (p.dustCd <= 0) {
        p.dustCd = state.power.speed > 0 ? 0.08 : 0.22;
        spawnDust(p.x, p.y + p.h / 2, state.power.speed > 0 ? "rgba(255,216,80,0.85)" : "rgba(235,228,200,0.7)", 2);
      }
    }

    // Pit fall immediately drains ALL health hearts and triggers fall defeat animation!
    if (p.y > lv.height * TILE + 48) {
      state.health = 0;
      state.combo = 0;
      updateHud();
      startDefeatAnimation("fall", p.x);
      return;
    }

    // Magnet pulls nearby oranges smoothly toward the hero!
    if (state.power.magnet > 0) {
      for (const o of state.orangesList) {
        if (o.taken) continue;
        const dx = p.x - o.x;
        const dy = p.y - o.y;
        const dist = Math.hypot(dx, dy);
        if (dist < 108 && dist > 2) {
          const mv = Math.min(dist, 260 * dt);
          o.x += (dx / dist) * mv;
          o.y += (dy / dist) * mv;
        }
      }
    }

    // Collectibles
    for (const o of state.orangesList) {
      if (!o.taken && Math.hypot(p.x - o.x, p.y - o.y) < 16) {
        o.taken = true;
        state.oranges += 1;
        state.score += 50;
        playSfx("coin", 0.96 + Math.random() * 0.14);
        spawnDust(o.x, o.y, "#ffb834", 5);
        spawnPopup(o.x, o.y - 10, "+50", "#ffca52");
      }
    }
    for (const pu of state.powerupsList) {
      if (!pu.taken && Math.hypot(p.x - pu.x, p.y - pu.y) < 19) {
        pu.taken = true;
        applyPowerup(pu);
      }
    }
    for (const h of state.heartsList) {
      if (!h.taken && Math.hypot(p.x - h.x, p.y - h.y) < 16) {
        h.taken = true;
        if (state.health < MAX_HEALTH) {
          state.health += 1;
          spawnPopup(h.x, h.y - 10, "+1 ♥", "#ff6d80");
        } else {
          state.score += 200;
          spawnPopup(h.x, h.y - 10, "+200", "#ff6d80");
        }
        playSfx("checkpoint", 1.2);
      }
    }
    for (const k of state.keysList) {
      if (!k.taken && Math.hypot(p.x - k.x, p.y - k.y) < 18) {
        k.taken = true;
        state.keysHeld += 1;
        state.score += 200;
        playSfx("key");
        spawnDust(k.x, k.y, "#ffe866", 10);
        spawnPopup(k.x, k.y - 14, "КЛЮЧ!", "#ffe866");
      }
    }

    // Checkpoints
    for (const cp of state.checkpoints) {
      if (!cp.on && overlapsRect(p.x, p.y, p.w, p.h, cp.x, cp.y, 20, 28)) {
        cp.on = true;
        state.spawn = { x: cp.x, y: cp.y - 4 };
        playSfx("checkpoint");
        spawnDust(cp.x, cp.y - 8, "#ffba3b", 9);
        spawnPopup(cp.x, cp.y - 22, "ЧЕКПОИНТ!", "#ffcf5c");
      }
    }

    // Springs
    for (const s of state.springs) {
      if (overlapsRect(p.x, p.y, p.w, p.h, s.x, s.y + 2, 16, 12)) {
        p.vy = SPRING_VEL;
        p.onGround = false;
        p.riding = null;
        p.jumpsLeft = state.power.feather > 0 ? 2 : 1;
        p.coyote = 0;
        s.bounceTimer = 0.35;
        state.cam.shake = 3;
        playSfx("spring");
        spawnDust(s.x, s.y, "#ffbe4f", 8);
      }
    }

    // Spikes -> cause "spikes"
    for (const sp of state.spikes) {
      if (overlapsRect(p.x, p.y, p.w, p.h, sp.x + 8, sp.y + 11.5, 13, 8)) {
        damagePlayer(sp.x + 8, -255, "spikes");
      }
    }

    // Locked gates
    for (const g of state.gates) {
      if (g.open) {
        g.openProg = Math.min(1, g.openProg + dt * 2.0);
        continue;
      }
      if (g.trigger === "key" && state.keysHeld > 0) {
        if (overlapsRect(p.x, p.y, p.w, p.h, g.x, g.y, 40, g.h)) {
          state.keysHeld -= 1;
          openGate(g);
        }
      }
    }

    // Boss arena wake-up
    if (lv.isBoss && lv.bossArena && !state.bossTriggered && p.x >= lv.bossArena.x0 + 24) {
      state.bossTriggered = true;
      const boss = state.enemies.find((e) => e.type === "boss" && !e.dead);
      if (boss) {
        state.bossActive = true;
        boss.active = true;
        boss.bstate = "patrol";
        boss.btimer = 1.6;
        playBgm("boss");
        bossBar.classList.add("show");
        bossName.textContent = "Рыцарь-Капитан";
        bossFill.style.width = `${(boss.hp / boss.maxHp) * 100}%`;
      }
    }

    // Enemies update
    for (const e of state.enemies) {
      if (e.dead) {
        if (e.quoteTimer > 0) e.quoteTimer = Math.max(0, e.quoteTimer - dt);
        if (e.type === "gunsaw") {
          e.animState = "death";
          e.projectiles = [];
          e.tongueT = 0;
        }
        e.deadTimer += dt;
        e.vy += GRAVITY * dt;
        e.x += e.vx * dt;
        e.y += e.vy * dt;
        continue;
      }
      if (e.flash > 0) e.flash = Math.max(0, e.flash - dt);
      if (e.invuln > 0) e.invuln = Math.max(0, e.invuln - dt);

      if (e.type === "bat") {
        e.x += e.dir * e.speed * dt;
        if (e.x <= e.minX) e.dir = 1;
        if (e.x >= e.maxX) e.dir = -1;
        e.y = e.baseY + Math.sin(animTime * 3.8) * 14;
      } else if (e.type === "boss") {
        const enraged = e.hp <= 2;
        if (!isSolidCell(Math.floor(e.x / TILE), Math.floor((e.y + e.h / 2 + 1) / TILE))) {
          e.vy = Math.min(MAX_FALL, e.vy + GRAVITY * dt);
        }
        e.btimer -= dt;
        if (e.bstate === "patrol") {
          e.vx = e.dir * (enraged ? 86 : 62);
          if (e.x <= e.minX) e.dir = 1;
          if (e.x >= e.maxX) e.dir = -1;
          if (e.btimer <= 0) {
            e.dir = p.x >= e.x ? 1 : -1;
            e.bstate = "windup";
            e.btimer = enraged ? 0.55 : 0.78;
            e.vx = 0;
          }
        } else if (e.bstate === "windup") {
          e.vx = 0;
          if (e.btimer <= 0) {
            e.bstate = "charge";
            e.btimer = 0.95;
            e.vy = enraged ? -215 : -120;
          }
        } else if (e.bstate === "charge") {
          e.vx = e.dir * (enraged ? 205 : 155);
          if (e.x <= e.minX) { e.dir = 1; e.bstate = "stun"; e.btimer = 0.75; }
          else if (e.x >= e.maxX) { e.dir = -1; e.bstate = "stun"; e.btimer = 0.75; }
          else if (e.btimer <= 0) { e.bstate = "stun"; e.btimer = 0.7; }
        } else if (e.bstate === "stun") {
          e.vx = Math.abs(e.vx) < 8 ? 0 : e.vx - Math.sign(e.vx) * 480 * dt;
          if (e.btimer <= 0) { e.bstate = "patrol"; e.btimer = enraged ? 1.3 : 1.9; }
        } else {
          e.vx = 0;
        }
        e.x += e.vx * dt;
        e.x = Math.max(e.minX, Math.min(e.maxX, e.x));
        e.y += e.vy * dt;
        const botTy = Math.floor((e.y + e.h / 2) / TILE);
        if (e.vy >= 0 && isSolidCell(Math.floor(e.x / TILE), botTy)) {
          e.y = botTy * TILE - e.h / 2;
          e.vy = 0;
        }
      } else if (e.type === "gunsaw") {
        const dx = p.x - e.x;
        const dy = Math.abs(p.y - e.y);
        const dist = Math.abs(dx);
        const spec = getGunsawSpec(e.species);
        updateGunsawEntityLogic(e, dt, p, false);
        let sp = e.speed;
        if (e.alertTimer > 0 || (e.attackTimer > 0.28 && e.species !== "icke" && e.species !== "chompy")) {
          sp = 0;
        } else if (dist < spec.notice && dy < 72 && p.x >= e.minX - 24 && p.x <= e.maxX + 24) {
          e.dir = dx >= 0 ? 1 : -1;
          sp = e.chaseSpeed * (e.rageActive ? 1.35 : 1.0);
        }
        if (e.x <= e.minX) e.dir = 1;
        if (e.x >= e.maxX) e.dir = -1;
        e.x += e.dir * sp * dt;
        e.hopCd -= dt;
        if ((e.trait === "leap" || e.trait === "glide" || (e.trait === "rage" && e.rageActive)) && e.y >= e.baseY - 14 && e.hopCd <= 0) {
          e.vy = e.trait === "leap" ? -245 : -205;
          e.hopCd = e.trait === "leap" ? 1.45 : 1.9;
        }
        const gMult = (e.trait === "glide" && e.vy > 0) ? 0.48 : 1.0;
        e.vy += GRAVITY * gMult * dt;
        e.y += e.vy * dt;
        if (e.y > e.baseY - 14) { e.y = e.baseY - 14; e.vy = 0; }
      } else {
        const dx = p.x - e.x;
        const dy = Math.abs(p.y - e.y);
        const range = e.type === "axe" ? 148 : 128;
        let sp = e.speed;
        if (Math.abs(dx) < range && dy < 42 && p.x >= e.minX - 16 && p.x <= e.maxX + 16) {
          e.dir = dx >= 0 ? 1 : -1;
          sp = e.chaseSpeed;
        }
        if (e.x <= e.minX) e.dir = 1;
        if (e.x >= e.maxX) e.dir = -1;
        e.x += e.dir * sp * dt;
      }

      // Player vs Enemy interaction (stomp vs damage cause "enemy")
      if (overlapsRect(p.x, p.y, p.w, p.h, e.x, e.y, e.w, e.h)) {
        const isKick = p.dropkickT > 0;
        const isStomp = (p.vy >= -10 && (p.y + p.h * 0.22) < e.y) || isKick;
        if (isStomp) {
          if (e.invuln > 0) {
            if (isKick) {
              p.dropkickT = 0;
              p.recoilT = 0.24;
              p.vx = -p.dropkickDir * 215;
              p.vy = -225;
              p.jumpsLeft = 1;
            }
            continue;
          }
          if (isKick) {
            p.dropkickT = 0;
            p.recoilT = 0.24;
            p.vx = -p.dropkickDir * 215;
            p.vy = -225;
            state.cam.shake = 3.8;
          } else {
            p.vy = keys.jump ? STOMP_BOUNCE_HIGH : STOMP_BOUNCE;
            state.cam.shake = 2.8;
          }
          p.onGround = false;
          p.jumpsLeft = state.power.feather > 0 ? 2 : 1;
          e.hp -= (e.type === "gunsaw" && isKick && e.trait !== "armor") ? 2 : 1;
          e.flash = 0.25;
          if (e.type === "gunsaw" && e.trait === "rage" && e.hp > 0) e.rageActive = true;
          spawnDust(e.x, e.y - e.h / 2, "#ffe17a", 8);
          if (e.type === "boss") {
            e.invuln = 0.65;
            bossFill.style.width = `${Math.max(0, (e.hp / e.maxHp) * 100)}%`;
            if (e.hp > 0) {
              playSfx("boss_hit");
              e.bstate = "stun";
              e.btimer = 0.55;
              spawnPopup(e.x, e.y - 24, `ХП: ${e.hp}`, "#ff8e8e");
            } else {
              e.dead = true;
              e.vy = -240;
              e.vx = -e.dir * 85;
              state.bossActive = false;
              state.score += e.score;
              playSfx("boss_defeat");
              bossBar.classList.remove("show");
              spawnPopup(e.x, e.y - 28, "БОСС ПОВЕРЖЕН! +1000", "#ffe866");
              for (const g of state.gates) {
                if (g.trigger === "boss") openGate(g);
              }
            }
          } else if (e.hp <= 0) {
            e.dead = true;
            e.vy = -180;
            e.vx = e.dir * 55;
            if (e.type === "gunsaw") gunsawSay(e, "death", 2.8);
            state.combo += 1;
            const pts = e.score * state.combo;
            state.score += pts;
            playSfx("stomp", Math.min(1.6, 0.95 + state.combo * 0.12));
            spawnPopup(
              e.x, e.y - 16,
              state.combo > 1 ? `+${pts} ×${state.combo}!` : `+${pts}`,
              state.combo > 1 ? "#ffcf5c" : "#fff"
            );
          } else {
            playSfx("stomp", 1.25);
            if (e.type === "gunsaw") { gunsawSay(e, "reload", 2.0); e.quoteCd = 2.4; }
            spawnPopup(e.x, e.y - 18, "ТРЕСК!", "#9ecbff");
          }
        } else {
          damagePlayer(e.x, e.type === "boss" ? -250 : -220, "enemy");
        }
      }
    }

    // Goal Orange
    if (!state.goal.triggered && Math.hypot(p.x - state.goal.x, p.y - state.goal.y) < 28) {
      completeLevel();
      return;
    }

    // Camera smooth follow clamped to level bounds
    const maxCamX = Math.max(0, lv.width * TILE - CAM_W);
    const maxCamY = Math.max(0, lv.height * TILE - CAM_H);
    const targetX = Math.max(0, Math.min(maxCamX, p.x - CAM_W / 2));
    const targetY = Math.max(0, Math.min(maxCamY, p.y - CAM_H * 0.56));
    state.cam.x += (targetX - state.cam.x) * Math.min(1, dt * 7.5);
    state.cam.y += (targetY - state.cam.y) * Math.min(1, dt * 7.5);

    updateHud();
  }

  function resolveHorizontal(p) {
    const hw = p.w / 2;
    const hh = p.h / 2;
    const topTy = Math.floor((p.y - hh + 2) / TILE);
    const botTy = Math.floor((p.y + hh - 2) / TILE);
    if (p.vx > 0) {
      const tx = Math.floor((p.x + hw) / TILE);
      for (let ty = topTy; ty <= botTy; ty++) {
        if (isSolidCell(tx, ty)) {
          p.x = tx * TILE - hw;
          p.vx = 0;
          break;
        }
      }
    } else if (p.vx < 0) {
      const tx = Math.floor((p.x - hw) / TILE);
      for (let ty = topTy; ty <= botTy; ty++) {
        if (isSolidCell(tx, ty)) {
          p.x = (tx + 1) * TILE + hw;
          p.vx = 0;
          break;
        }
      }
    }
  }

  function resolveVertical(p, prevBottom) {
    const hw = p.w / 2;
    const hh = p.h / 2;
    const leftTx = Math.floor((p.x - hw + 1) / TILE);
    const rightTx = Math.floor((p.x + hw - 1) / TILE);
    if (p.vy >= 0) {
      const ty = Math.floor((p.y + hh) / TILE);
      for (let tx = leftTx; tx <= rightTx; tx++) {
        if (isSolidCell(tx, ty)) {
          p.y = ty * TILE - hh;
          p.vy = 0;
          p.onGround = true;
          return;
        }
      }
      for (const pl of state.platforms) {
        const plTop = pl.y - pl.h / 2 - 1;
        const prevPlTop = plTop - pl.dy;
        if (
          Math.abs(p.x - pl.x) < pl.w / 2 + hw - 1 &&
          prevBottom <= prevPlTop + 6 &&
          p.y + hh >= plTop
        ) {
          p.y = plTop - hh;
          p.vy = 0;
          p.onGround = true;
          p.riding = pl;
          return;
        }
      }
    } else {
      const ty = Math.floor((p.y - hh) / TILE);
      for (let tx = leftTx; tx <= rightTx; tx++) {
        if (isSolidCell(tx, ty)) {
          p.y = (ty + 1) * TILE + hh;
          p.vy = 0;
          return;
        }
      }
    }
  }

  // Rendering helpers
  function drawSprite(img, x, y, flipH = false, scaleX = 1, scaleY = 1, alpha = 1, flipV = false, rot = 0) {
    if (!img || typeof img === "string") return;
    ctx.save();
    ctx.globalAlpha = alpha;
    ctx.translate(Math.round(x), Math.round(y));
    if (rot) ctx.rotate(rot);
    ctx.scale(flipH ? -scaleX : scaleX, flipV ? -scaleY : scaleY);
    ctx.drawImage(img, -img.width / 2, -img.height / 2);
    ctx.restore();
  }

  function renderContinueScreen() {
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.fillStyle = "#050508";
    ctx.fillRect(0, 0, VIEW_W, VIEW_H);

    const cx = VIEW_W / 2;
    const t = contState.t;
    const swing = Math.sin(t * 1.15) * 0.085;
    const flicker = 0.88 + Math.sin(t * 19.0) * 0.05 + Math.sin(t * 7.3) * 0.04;
    const fade = contState.shuttingDown ? Math.max(0, 1 - contState.shutdownT * 2.1) : 1;

    // Floor surface & soft spotlight pool
    ctx.fillStyle = "#18171e";
    ctx.fillRect(0, 418, VIEW_W, 6);

    const floorGrad = ctx.createRadialGradient(cx, 424, 18, cx, 424, 210);
    floorGrad.addColorStop(0, `rgba(255, 224, 140, ${0.34 * flicker * fade})`);
    floorGrad.addColorStop(0.55, `rgba(255, 198, 92, ${0.14 * flicker * fade})`);
    floorGrad.addColorStop(1, "rgba(0, 0, 0, 0)");
    ctx.fillStyle = floorGrad;
    ctx.beginPath();
    ctx.ellipse(cx, 424, 220, 32, 0, 0, Math.PI * 2);
    ctx.fill();

    // Swinging lamp + cone
    ctx.save();
    ctx.translate(cx, -10);
    ctx.rotate(swing);

    // Light cone behind hero
    const coneGrad = ctx.createLinearGradient(0, 160, 0, 456);
    coneGrad.addColorStop(0, `rgba(255, 232, 160, ${0.36 * flicker * fade})`);
    coneGrad.addColorStop(0.7, `rgba(255, 210, 115, ${0.16 * flicker * fade})`);
    coneGrad.addColorStop(1, `rgba(255, 200, 100, ${0.04 * flicker * fade})`);
    ctx.fillStyle = coneGrad;
    ctx.beginPath();
    ctx.moveTo(-36, 166);
    ctx.lineTo(36, 166);
    ctx.lineTo(222, 466);
    ctx.lineTo(-222, 466);
    ctx.closePath();
    ctx.fill();

    // Cord & hanging lamp sprite
    ctx.fillStyle = "#3a3a46";
    ctx.fillRect(-2, 0, 4, 150);
    if (imgs.hanging_lamp) {
      ctx.imageSmoothingEnabled = false;
      ctx.drawImage(imgs.hanging_lamp, -imgs.hanging_lamp.width * 1.6, 126, imgs.hanging_lamp.width * 3.2, imgs.hanging_lamp.height * 3.2);
    }
    ctx.restore();

    // Floating dust motes inside beam
    ctx.save();
    for (const m of dustMotes) {
      const mx = cx + m.x + Math.sin(t * 0.9 + m.phase) * 14 + Math.sin(swing) * m.y;
      const alpha = (0.25 + 0.35 * Math.sin(t * 2.1 + m.phase)) * fade;
      if (Math.abs(mx - cx) < 190 * (m.y / 420)) {
        ctx.fillStyle = `rgba(255, 236, 175, ${Math.max(0, alpha)})`;
        ctx.beginPath();
        ctx.arc(mx, m.y, m.s, 0, Math.PI * 2);
        ctx.fill();
      }
    }
    ctx.restore();

    // Hero sitting sadly beneath the lamp!
    const sitImg = (Math.floor(t * 0.7) % 5 === 0) ? imgs.hero_sad_sit_1 : imgs.hero_sad_sit_0;
    if (sitImg) {
      ctx.save();
      ctx.imageSmoothingEnabled = false;
      ctx.globalAlpha = fade;
      const sc = 3.8;
      ctx.drawImage(sitImg, cx - (sitImg.width * sc) / 2, 418 - sitImg.height * sc + 8, sitImg.width * sc, sitImg.height * sc);
      ctx.restore();
    }

    // Subtle vignette darkness around edges
    const vig = ctx.createRadialGradient(cx, 310, 120, cx, 324, 620);
    vig.addColorStop(0, "rgba(0,0,0,0)");
    vig.addColorStop(1, "rgba(0,0,0,0.88)");
    ctx.fillStyle = vig;
    ctx.fillRect(0, 0, VIEW_W, VIEW_H);
  }

  function renderOpeningScreen() {
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    const t = opState.t;
    const pan = Math.min(1, t / 11.5);
    ctx.fillStyle = "#080b1c";
    ctx.fillRect(0, 0, VIEW_W, VIEW_H);
    ctx.fillStyle = "#050612";
    ctx.fillRect(0, 0, VIEW_W, 260);

    // Twinkling stars parallax
    for (const st of openingStars) {
      const sy = (st.y + pan * 110) % 520;
      const tw = 0.45 + 0.55 * Math.abs(Math.sin(t * 2.4 + st.phase));
      ctx.fillStyle = `rgba(242, 247, 255, ${tw})`;
      ctx.fillRect(Math.round(st.x), Math.round(sy), 3, 3);
    }

    // Crescent moon
    const mx = 930;
    const my = 120 + pan * 65;
    ctx.fillStyle = "rgba(255, 240, 184, 0.94)";
    ctx.beginPath();
    ctx.arc(mx, my, 46, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = "#050817";
    ctx.beginPath();
    ctx.arc(mx + 18, my - 10, 42, 0, Math.PI * 2);
    ctx.fill();

    // Tall pixel-art brick castle tower scrolling DOWN (camera pans UP!)
    const towerW = 340;
    const towerX = 406;
    const summitY = -240 + pan * 640;
    const bodyTop = summitY + 24;

    ctx.fillStyle = "#1c2235";
    ctx.fillRect(towerX, bodyTop, towerW, 1200);
    ctx.fillStyle = "#2b334d";
    ctx.fillRect(towerX, bodyTop, 14, 1200);
    ctx.fillStyle = "#101320";
    ctx.fillRect(towerX + towerW - 14, bodyTop, 14, 1200);

    let row = 0;
    for (let by = bodyTop + 18; by < 700; by += 36, row++) {
      ctx.fillStyle = "#101524";
      ctx.fillRect(towerX, by, towerW, 2);
      if (row % 3 === 1 && by > bodyTop + 48) {
        const flick = 0.72 + 0.22 * Math.sin(t * 5 + row);
        for (const wx of [towerX + 76, towerX + towerW - 104]) {
          ctx.fillStyle = "#0c0c18";
          ctx.fillRect(wx, by - 36, 28, 42);
          ctx.fillStyle = `rgba(255, 174, 56, ${flick * 0.78})`;
          ctx.fillRect(wx + 4, by - 30, 20, 32);
        }
      }
    }

    // Battlements
    ctx.fillStyle = "#2d3550";
    for (let i = 0; i < 6; i++) {
      ctx.fillRect(towerX + i * 60 - 4, summitY, 38, 28);
    }
    ctx.fillStyle = "#3c4566";
    ctx.fillRect(towerX - 10, summitY + 24, towerW + 20, 16);

    // Hero standing boldly on the summit (animated breathing, scarf & victory pose!)
    const opHero = opState.titleShown
      ? (imgs[`hero_victory_${Math.floor(t * 5) % 2}`] || imgs.hero_idle_0)
      : (imgs[`hero_idle_${Math.floor(t * 5) % 4}`] || imgs.hero_idle_0);
    if (opHero && summitY > -100) {
      const sc = 4.4;
      const hw = opHero.width * sc;
      const hh = opHero.height * sc;
      const hy = summitY - hh + 8 + Math.sin(t * 3.5) * 2;
      if (opState.titleShown) {
        ctx.fillStyle = "rgba(72, 174, 255, 0.22)";
        ctx.beginPath();
        ctx.arc(VIEW_W / 2, hy + hh / 2, 62 + Math.sin(t * 4) * 6, 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.imageSmoothingEnabled = false;
      ctx.drawImage(opHero, VIEW_W / 2 - hw / 2, hy, hw, hh);
    }

    // Distant glowing Great Orange when logo hits
    if (imgs.goal_orange && opState.titleShown) {
      ctx.imageSmoothingEnabled = false;
      ctx.drawImage(imgs.goal_orange, 860, 322 + Math.sin(t * 2.8) * 6, 74, 74);
    }

    if (opState.flash > 0) {
      ctx.fillStyle = `rgba(242, 248, 255, ${opState.flash})`;
      ctx.fillRect(0, 0, VIEW_W, VIEW_H);
    }
  }

  function renderBossDefeatScreen() {
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    const t = bdState.t;
    ctx.fillStyle = "#1c080d";
    ctx.fillRect(0, 0, VIEW_W, VIEW_H);

    // Dark throne-room pillars
    ctx.fillStyle = "#120408";
    for (const px of [60, 310, 810, 1040]) {
      ctx.fillRect(px, 0, 56, 444);
    }
    // Pulsing crimson backdrop glow
    const grad = ctx.createRadialGradient(780, 250, 30, 780, 250, 380);
    grad.addColorStop(0, "rgba(255, 64, 72, 0.34)");
    grad.addColorStop(1, "rgba(0,0,0,0)");
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, VIEW_W, 444);

    // Embers
    for (const em of bossEmbers) {
      ctx.fillStyle = "rgba(255, 118, 48, 0.72)";
      ctx.fillRect(Math.round(em.x), Math.round(em.y), em.s, em.s);
    }

    // Floor
    ctx.fillStyle = "#0e0408";
    ctx.fillRect(0, 442, VIEW_W, 206);

    // Great Golden Orange hovering behind the boss
    ctx.imageSmoothingEnabled = false;
    if (imgs.goal_orange) {
      ctx.drawImage(imgs.goal_orange, 836, 168 + Math.sin(t * 2.6) * 8, 116, 116);
    }
    // Giant laughing Knight-Captain
    if (imgs.boss_charge) {
      ctx.save();
      ctx.translate(770, 306 + Math.sin(t * 4.5) * 6);
      ctx.scale(-4.8, 4.8);
      ctx.drawImage(imgs.boss_charge, -imgs.boss_charge.width / 2, -imgs.boss_charge.height / 2);
      ctx.restore();
    }
    // Defeated hero kneeling left (updated sad-sit sprite with gentle sighing loop!)
    const bdHero = imgs[`hero_sad_sit_${Math.floor(t * 1.4) % 2}`] || imgs.hero_sad_sit_1;
    if (bdHero) {
      ctx.save();
      ctx.globalAlpha = 0.90;
      const sc = 3.8;
      ctx.drawImage(bdHero, 205, 442 - bdHero.height * sc + 8, bdHero.width * sc, bdHero.height * sc);
      ctx.restore();
    }

    if (bdState.flash > 0) {
      ctx.fillStyle = `rgba(255, 64, 64, ${bdState.flash * 0.55})`;
      ctx.fillRect(0, 0, VIEW_W, VIEW_H);
    }
  }

  function renderEndingScreen() {
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    const t = endTime;
    ctx.fillStyle = currentEnding === "true" ? "#102442" : (currentEnding === "good" ? "#24425c" : "#3d2433");
    ctx.fillRect(0, 0, VIEW_W, VIEW_H);

    // Meadow floor
    ctx.fillStyle = "#1f4824";
    ctx.fillRect(0, 412, VIEW_W, 236);

    // True Ending fireworks!
    if (currentEnding === "true") {
      const cols = ["#ffda40", "#58eaff", "#ff72a6", "#7cff90"];
      for (const fw of endFireworks) {
        const ph = (t * 0.95 + fw.phase) % 1;
        const rad = ph * 76;
        ctx.save();
        ctx.globalAlpha = (1 - ph) * 0.92;
        ctx.fillStyle = cols[fw.colIdx];
        for (let k = 0; k < 8; k++) {
          const ang = k * (Math.PI / 4) + fw.phase * 6.28;
          ctx.beginPath();
          ctx.arc(fw.x + Math.cos(ang) * rad, fw.y + Math.sin(ang) * rad, 4 * (1 - ph * 0.5), 0, Math.PI * 2);
          ctx.fill();
        }
        ctx.restore();
      }
    }

    ctx.imageSmoothingEnabled = false;
    if ((currentEnding === "good" || currentEnding === "true") && imgs.orange_tree) {
      ctx.drawImage(imgs.orange_tree, 180, 160, 250, 280);
    }
    if (imgs.goal_orange) {
      ctx.drawImage(imgs.goal_orange, 524, 140 + Math.sin(t * 2.5) * 7, 104, 104);
    }
    const hy = 326 + Math.sin(t * 3.0) * 3;
    const endHero = currentEnding !== "normal"
      ? (imgs[`hero_victory_${Math.floor(t * 5.5) % 2}`] || imgs.hero_idle_0)
      : (imgs[`hero_idle_${Math.floor(t * 4.5) % 4}`] || imgs.hero_idle_0);
    if (endHero) {
      ctx.drawImage(endHero, 528, hy, 96, 102);
    }
    if (currentEnding === "true") {
      if (imgs.hero_crown) {
        ctx.drawImage(imgs.hero_crown, 550, hy - 22, 52, 36);
      }
      if (imgs.boss_dead) {
        ctx.save();
        ctx.translate(810, 386);
        ctx.scale(-3.4, 3.4);
        ctx.drawImage(imgs.boss_dead, -imgs.boss_dead.width / 2, -imgs.boss_dead.height / 2);
        ctx.restore();
      }
    }
  }

  function renderDevRoom() {
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.save();
    ctx.scale(ZOOM, ZOOM);
    ctx.imageSmoothingEnabled = false;
    const t = devState.t;

    // Blueprint dark twilight grid room
    ctx.fillStyle = "#0f1728";
    ctx.fillRect(0, 0, CAM_W, CAM_H);
    ctx.strokeStyle = "rgba(56, 92, 148, 0.28)";
    ctx.lineWidth = 1;
    for (let gx = 0; gx < CAM_W; gx += 24) {
      ctx.beginPath(); ctx.moveTo(gx, 0); ctx.lineTo(gx, 256); ctx.stroke();
    }
    for (let gy = 0; gy < 256; gy += 24) {
      ctx.beginPath(); ctx.moveTo(0, gy); ctx.lineTo(CAM_W, gy); ctx.stroke();
    }

    // Floor & walls
    ctx.fillStyle = "#232b40";
    ctx.fillRect(0, 256, CAM_W, 68);
    ctx.fillStyle = "#6c8fc7";
    ctx.fillRect(0, 256, CAM_W, 4);
    ctx.fillStyle = "#1d2436";
    ctx.fillRect(0, 0, 12, CAM_H);
    ctx.fillRect(CAM_W - 12, 0, 12, CAM_H);

    // 6 interactive pedestals
    ctx.font = "bold 7px sans-serif";
    ctx.textAlign = "center";
    for (const pd of DEV_PEDESTALS) {
      const active = pd.id === devState.nearest;
      const pulse = 0.55 + 0.35 * Math.sin(t * 4.2 + pd.x * 0.05);
      if (active) {
        ctx.fillStyle = "rgba(255, 255, 255, 0.12)";
        ctx.fillRect(pd.x - 26, 178, 52, 78);
      }
      ctx.fillStyle = "#384260";
      ctx.fillRect(pd.x - 20, 242, 40, 14);
      ctx.fillStyle = pd.color;
      ctx.fillRect(pd.x - 22, 240, 44, 3);

      const bob = Math.sin(t * 3.4 + pd.x * 0.1) * 3;
      ctx.fillStyle = pd.color;
      ctx.globalAlpha = 0.24 * pulse;
      ctx.beginPath();
      ctx.arc(pd.x, 214 + bob, active ? 18 : 14, 0, Math.PI * 2);
      ctx.fill();
      ctx.globalAlpha = 1;

      const im = imgs[pd.sprite];
      if (im) {
        const sc = Math.min(24 / im.width, 24 / im.height);
        ctx.drawImage(im, Math.round(pd.x - (im.width * sc) / 2), Math.round(214 + bob - (im.height * sc) / 2), im.width * sc, im.height * sc);
      }

      ctx.fillStyle = "#eef4ff";
      ctx.fillText(pd.label, pd.x, 190);
    }

    // Playable hero inside Dev Room!
    const hImg = pickHeroSprite({
      onGround: devState.onGround, vy: devState.vy, vx: devState.vx,
      hurtT: 0, doubleJumping: false, landTimer: 0, skidTimer: 0,
    });
    drawSprite(hImg, devState.x, devState.y - 5, devState.facing < 0);

    ctx.restore();
  }

  function render() {
    if (mode === "dev_room") {
      renderDevRoom();
      return;
    }
    if (mode === "exe_intro") {
      renderExeIntro();
      return;
    }
    if (mode === "exe_arena") {
      renderExeArena();
      return;
    }
    if (mode === "exe_outro") {
      renderExeOutro();
      return;
    }
    if (mode === "exe_secret") {
      renderExeSecretEnding();
      return;
    }
    if (mode === "exe_gameover") {
      renderExeGameOver();
      return;
    }
    if (mode === "exe_ut") {
      renderExeUT();
      return;
    }
    if (mode === "gunsaw_gauntlet") {
      renderGunsawGauntlet();
      return;
    }
    if (mode === "survival") {
      renderSurvival();
      return;
    }
    if (mode === "bee_hive") {
      renderBeeHive();
      return;
    }
    if (mode === "tails_exe") {
      renderTailsExe();
      return;
    }
    if (mode === "gunsaw_test") {
      renderGunsawTest();
      return;
    }
    if (mode === "opening") {
      renderOpeningScreen();
      return;
    }
    if (mode === "boss_defeat") {
      renderBossDefeatScreen();
      return;
    }
    if (mode === "ending") {
      renderEndingScreen();
      return;
    }
    if (mode === "continue") {
      renderContinueScreen();
      return;
    }
    if (mode === "level_intro") {
      return;
    }

    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.clearRect(0, 0, VIEW_W, VIEW_H);

    if (mode === "welldone") {
      ctx.fillStyle = "#000";
      ctx.fillRect(0, 0, VIEW_W, VIEW_H);
      return;
    }

    if (!state || mode === "menu" || mode === "levels" || mode === "gameover") {
      if (mode === "gameover") {
        ctx.fillStyle = "#0c060c";
        ctx.fillRect(0, 0, VIEW_W, VIEW_H);
      } else if (imgs.bg) {
        ctx.drawImage(imgs.bg, 0, 0, VIEW_W, VIEW_H);
      }
      return;
    }

    ctx.save();
    ctx.scale(ZOOM, ZOOM);
    ctx.imageSmoothingEnabled = false;

    const sx = state.cam.shake > 0 ? (Math.random() - 0.5) * state.cam.shake * 2 : 0;
    const sy = state.cam.shake > 0 ? (Math.random() - 0.5) * state.cam.shake * 2 : 0;
    const cx = Math.round(state.cam.x + sx);
    const cy = Math.round(state.cam.y + sy);

    if (state.bgCanvas) {
      const bx = -Math.round(state.cam.x * 0.18) % state.bgCanvas.width;
      const by = -Math.round(state.cam.y * 0.08);
      ctx.drawImage(state.bgCanvas, bx, by);
      ctx.drawImage(state.bgCanvas, bx + state.bgCanvas.width, by);
      ctx.drawImage(state.bgCanvas, bx - state.bgCanvas.width, by);
    }

    ctx.translate(-cx, -cy);

    const vx0 = Math.floor(cx / TILE) - 1;
    const vx1 = Math.ceil((cx + CAM_W) / TILE) + 1;

    if (imgs.sewers) {
      for (const [x, y, ax, ay] of lv.decor) {
        if (x < vx0 || x > vx1) continue;
        ctx.drawImage(imgs.sewers, ax * 16, ay * 16, 16, 16, x * TILE, y * TILE, 16, 16);
      }
      for (const [x, y, ax, ay] of lv.solid) {
        if (x < vx0 || x > vx1) continue;
        ctx.drawImage(imgs.sewers, ax * 16, ay * 16, 16, 16, x * TILE, y * TILE, 16, 16);
      }
    }

    for (const sp of state.spikes) {
      if (imgs.spikes) ctx.drawImage(imgs.spikes, sp.x, sp.y);
    }

    for (const c of state.crumbles) {
      if (c.state === "gone") continue;
      const ox = c.state === "shake" ? (Math.random() - 0.5) * 3 : 0;
      const oy = c.state === "shake" ? (Math.random() - 0.5) * 2 : 0;
      drawSprite(c.state === "shake" ? imgs.crumble_cracked : imgs.crumble_block, c.x + ox, c.y + oy);
    }

    for (const pl of state.platforms) {
      drawSprite(imgs.moving_platform, pl.x, pl.y + 2);
    }

    for (const cp of state.checkpoints) {
      const im = cp.on
        ? (Math.floor(animTime * 8) % 2 === 0 ? imgs.checkpoint_on_0 : imgs.checkpoint_on_1)
        : imgs.checkpoint_off;
      drawSprite(im, cp.x, cp.y);
    }

    for (const s of state.springs) {
      drawSprite(s.bounceTimer > 0 ? imgs.spring_bounce : imgs.spring_idle, s.x, s.y);
    }

    for (const g of state.gates) {
      if (g.openProg >= 1) continue;
      drawSprite(imgs.locked_gate, g.x, g.y - g.openProg * g.h, false, 1, g.h / 32, 1 - g.openProg);
    }

    // Oranges
    const coinFrame = Math.floor(animTime * 4) % 2 === 0 ? imgs.orange_coin_0 : imgs.orange_coin_1;
    for (const o of state.orangesList) {
      if (o.taken) continue;
      drawSprite(coinFrame, o.x, o.y + Math.sin(animTime * 3.6 + o.phase) * 2.5);
    }

    // Power-ups with pulsing aura!
    const POWER_SPRITES = {
      shield: ["power_shield", "rgba(88, 224, 255, 0.45)"],
      speed: ["power_speed", "rgba(255, 212, 82, 0.45)"],
      magnet: ["power_magnet", "rgba(255, 110, 138, 0.45)"],
      feather: ["power_feather", "rgba(182, 245, 255, 0.50)"],
      oneup: ["power_1up", "rgba(105, 255, 138, 0.48)"],
    };
    for (const pu of state.powerupsList) {
      if (pu.taken) continue;
      const meta = POWER_SPRITES[pu.kind] || POWER_SPRITES.shield;
      const py = pu.y + Math.sin(animTime * 4.2 + pu.phase) * 3.0;
      ctx.save();
      ctx.strokeStyle = meta[1];
      ctx.lineWidth = 1.4;
      ctx.beginPath();
      ctx.arc(Math.round(pu.x), Math.round(py), 9.5 + Math.sin(animTime * 5 + pu.phase) * 2.0, 0, Math.PI * 2);
      ctx.stroke();
      ctx.restore();
      drawSprite(imgs[meta[0]], pu.x, py);
    }

    for (const h of state.heartsList) {
      if (h.taken) continue;
      drawSprite(imgs.heart_full, h.x, h.y + Math.sin(animTime * 3.2) * 2.5);
    }

    for (const k of state.keysList) {
      if (k.taken) continue;
      drawSprite(imgs.portal_glow, k.x, k.y, false, 0.55, 0.55, 0.7);
      drawSprite(imgs.key_gold, k.x, k.y + Math.sin(animTime * 4.0) * 3);
    }

    // Goal Orange
    const g = state.goal;
    const gs = 1.45 + Math.sin(animTime * 3.4) * 0.16;
    ctx.save();
    ctx.translate(Math.round(g.x), Math.round(g.y));
    ctx.rotate(animTime * 0.8);
    ctx.scale(gs, gs);
    if (imgs.portal_glow) ctx.drawImage(imgs.portal_glow, -32, -32);
    ctx.restore();
    drawSprite(imgs.goal_orange, g.x, g.y + Math.sin(animTime * 2.6) * 4);

    // Subtle crimson glitch anomaly at the left wall of Level 1
    if (curLevelIdx === 1) {
      const pulse = 0.45 + 0.55 * Math.sin(animTime * 6.5);
      ctx.save();
      ctx.fillStyle = `rgba(255, 28, 44, ${0.18 + 0.24 * pulse})`;
      ctx.fillRect(15, 224, 14, 66);
      ctx.fillStyle = `rgba(255, 92, 96, ${0.65 + 0.35 * pulse})`;
      ctx.fillRect(17, 232 + Math.sin(animTime * 11) * 6, 3, 24);
      ctx.font = "bold 9px sans-serif";
      ctx.textAlign = "center";
      ctx.fillStyle = `rgba(255, 92, 98, ${0.65 + 0.35 * pulse})`;
      ctx.fillText("← ?", 27, 250 + Math.sin(animTime * 4) * 3);
      ctx.restore();
    }

    // Enemies
    for (const e of state.enemies) {
      if (e.dead && e.deadTimer > 0.9) continue;
      const alpha = e.dead ? Math.max(0, 1 - Math.max(0, e.deadTimer - 0.5) / 0.4) : 1;
      const flipH = e.dir < 0;
      if (e.type === "bat") {
        const bi = Math.floor(animTime * 9) % 2 === 0 ? imgs.bat_0 : imgs.bat_1;
        drawSprite(bi, e.x, e.y, flipH, 1, 1, alpha, e.dead);
      } else if (e.type === "boss") {
        let im = imgs.boss_idle;
        if (e.dead) im = imgs.boss_dead;
        else if (e.bstate === "windup") im = imgs.boss_windup;
        else if (e.bstate === "charge") im = imgs.boss_charge;
        else if (e.bstate === "patrol") im = imgs[`boss_run_${Math.floor(animTime * 9) % 4}`];
        ctx.save();
        if (e.flash > 0 || (e.bstate === "windup" && Math.floor(animTime * 16) % 2 === 0)) {
          ctx.filter = "brightness(1.55) sepia(0.8) hue-rotate(-30deg)";
        }
        drawSprite(im, e.x, e.y - 3, flipH, 1.25, 1.25, alpha);
        ctx.restore();
      } else if (e.type === "gunsaw") {
        const st = e.dead ? "death" : (e.animState || "idle");
        const im = imgs[`gunsaw_${e.species}_${st}`] || imgs[`gunsaw_${e.species}`] || imgs.gunsaw_experiment;
        const bob = e.dead ? 0 : (st === "move" ? Math.sin(animTime * 11) * 1.4 : (st === "alert" ? -2 : Math.sin(animTime * 4) * 0.6));
        const ga = e.trait === "cloak"
          ? alpha * (e.cloakDashT > 0 ? 0.22 : (0.48 + 0.42 * (0.5 + 0.5 * Math.sin(animTime * 3.1))))
          : alpha;
        ctx.save();
        if (e.flash > 0) ctx.filter = "brightness(1.7) sepia(0.8) hue-rotate(-40deg)";
        else if (e.trait === "rage" && e.rageActive) ctx.filter = "saturate(1.5) brightness(1.15)";
        drawSprite(im, e.x, e.y - 1 + bob, flipH, 1, 1, ga, false);
        ctx.restore();
        drawGunsawFX(e);
        if (!e.dead && e.maxHp > 1) {
          ctx.fillStyle = "rgba(8,6,14,0.85)";
          ctx.fillRect(Math.round(e.x - 13), Math.round(e.y - 25), 26, 4);
          ctx.fillStyle = e.color;
          ctx.fillRect(Math.round(e.x - 12), Math.round(e.y - 24), Math.round(24 * Math.max(0, e.hp / e.maxHp)), 2);
        }
        if (e.quoteTimer > 0 && e.quoteText) {
          drawGunsawBubble(e.x, e.y - 34, e.quoteText, e.color, Math.min(1, e.quoteTimer / 0.45));
        }
      } else {
        const pref = e.type === "axe" ? "knight_axe" : "knight_red";
        let im = imgs[`${pref}_run_${Math.floor(animTime * 8) % 4}`];
        if (e.dead) im = e.type === "axe" ? imgs.knight_axe_dead : imgs.knight_red_dead_0;
        ctx.save();
        if (e.flash > 0) ctx.filter = "brightness(1.7) sepia(0.8) hue-rotate(-40deg)";
        drawSprite(im, e.x, e.y - 1, flipH, 1, 1, alpha);
        ctx.restore();
      }
    }

    // Hero (with power-up auras and 3 distinct defeat animations!)
    const p = state.player;
    if (state.dying) {
      const d = state.dying;
      let a = 1;
      let scX = 1;
      let scY = 1;
      ctx.save();
      if (d.cause === "fall") {
        scX = 0.9;
        scY = 1.15;
      } else if (d.cause === "spikes") {
        ctx.filter = "sepia(1) saturate(5) hue-rotate(-45deg)";
        if (d.timer >= 0.22) a = Math.max(0, 1 - (d.timer - 0.22) * 1.1);
      } else if (Math.floor(d.timer * 18) % 2 === 1) {
        ctx.filter = "brightness(1.5) sepia(1) hue-rotate(-40deg)";
      }
      drawSprite(imgs.hero_hurt, p.x + d.offX, p.y - 3, p.facing < 0, scX, scY, a, false, d.rot);
      ctx.restore();
    } else {
      if (state.power.magnet > 0) {
        const pulse = (animTime * 2.2) % 1;
        ctx.save();
        ctx.strokeStyle = `rgba(255, 115, 140, ${(1 - pulse) * 0.45})`;
        ctx.lineWidth = 1.5;
        ctx.beginPath();
        ctx.arc(Math.round(p.x), Math.round(p.y - 1), 14 + pulse * 30, 0, Math.PI * 2);
        ctx.stroke();
        ctx.restore();
      }
      if (state.power.shield) {
        ctx.save();
        ctx.strokeStyle = "rgba(88, 224, 255, 0.78)";
        ctx.fillStyle = "rgba(88, 224, 255, 0.14)";
        ctx.lineWidth = 1.8;
        ctx.beginPath();
        ctx.arc(Math.round(p.x), Math.round(p.y - 1), 17.5, 0, Math.PI * 2);
        ctx.fill();
        ctx.stroke();
        ctx.restore();
      }

      const panicking = state.lives === 1;
      const idleShake = panicking && p.onGround && Math.abs(p.vx) <= 12 ? (Math.random() - 0.5) * 2.4 : 0;
      const hImg = pickHeroSprite({
        victory: state.won,
        hurtT: p.hurtTimer,
        onGround: p.onGround,
        doubleJumping: p.doubleJumping,
        vy: p.vy,
        vx: p.vx,
        landTimer: p.landTimer,
        skidTimer: p.skidTimer,
        dropkickT: p.dropkickT || 0,
        recoilT: p.recoilT || 0,
        tauntT: p.tauntT || 0,
        tauntKey: p.tauntKey || "hero_taunt_0",
        dash: state.power.speed > 0,
        panic: panicking,
      });

      const pAlpha = p.invuln > 0 && Math.floor(p.invuln * 18) % 2 === 0 ? 0.45 : 1;
      const tScale = p.tauntScale || 0;
      const tShake = p.tauntT > 0 && p.tauntPanic ? (Math.random() - 0.5) * 2.8 : 0;
      drawTauntBurst(p.x, p.y - 5, p.tauntFlash || 0, !!p.tauntPanic);
      drawSprite(hImg, p.x + idleShake + tShake, p.y - 5, p.facing < 0, 1 + 0.24 * tScale, 1 - 0.18 * tScale, pAlpha);
    }

    // Particles
    for (const pt of state.particles) {
      ctx.globalAlpha = Math.max(0, pt.life / pt.maxLife);
      ctx.fillStyle = pt.color;
      ctx.fillRect(Math.round(pt.x), Math.round(pt.y), pt.size, pt.size);
    }
    ctx.globalAlpha = 1;

    // Score / feedback popups
    ctx.font = "bold 9px sans-serif";
    ctx.textAlign = "center";
    for (const pp of state.popups) {
      ctx.globalAlpha = Math.max(0, pp.life / pp.maxLife);
      ctx.fillStyle = "#111";
      ctx.fillText(pp.text, Math.round(pp.x) + 1, Math.round(pp.y) + 1);
      ctx.fillStyle = pp.color;
      ctx.fillText(pp.text, Math.round(pp.x), Math.round(pp.y));
    }
    ctx.globalAlpha = 1;

    ctx.restore();
  }

  // Main loop
  let lastTs = 0;
  let accum = 0;
  const FIXED_DT = 1 / 60;

  function loop(ts) {
    if (!lastTs) lastTs = ts;
    const rawDt = Math.min(0.05, (ts - lastTs) / 1000);
    lastTs = ts;
    accum += rawDt;
    while (accum >= FIXED_DT) {
      step(FIXED_DT);
      jumpPressedThisFrame = false;
      jumpReleasedThisFrame = false;
      tauntPressedThisFrame = false;
      accum -= FIXED_DT;
    }
    render();
    requestAnimationFrame(loop);
  }

  // Wire UI buttons
  $("openingOverlay").onclick = () => { unlockAudio(); openMenu(); };
  $("levelIntroOverlay").onclick = () => { unlockAudio(); finishLevelIntro(); };
  $("bossDefeatOverlay").onclick = () => { unlockAudio(); returnToDev ? enterDevRoom() : enterContinueScreen(); };
  $("btnMenuIntro").onclick = () => { unlockAudio(); playSfx("click"); enterOpeningCutscene(); };
  $("btnMenuDev").onclick = () => { unlockAudio(); playSfx("click"); enterDevRoom(); };
  $("btnMenuSkin").onclick = () => { unlockAudio(); playSfx("click"); cycleHeroSkin(); };
  $("btnDevMenu").onclick = () => { playSfx("click"); openMenu(); };
  $("btnSkinDefault").onclick = () => { playSfx("click"); setHeroSkin("default"); };
  $("btnSkinMono").onclick = () => { playSfx("click"); setHeroSkin("mono_red"); };
  $("btnSkinOrange").onclick = () => { playSfx("click"); setHeroSkin("orange"); };
  $("btnDevDebug").onclick = () => { playSfx("click"); overlays.devConfirm.classList.remove("show"); overlays.devDebug.classList.toggle("show"); refreshDevStatus(); };
  $("btnDbgClose").onclick = () => { playSfx("click"); overlays.devDebug.classList.remove("show"); };
  $("btnDbgMinus").onclick = () => { playSfx("click"); setDebugLives(Math.max(1, (debugLivesOverride || START_LIVES) - 1)); };
  $("btnDbgPlus").onclick = () => { playSfx("click"); setDebugLives(Math.min(99, (debugLivesOverride || START_LIVES) + 1)); };
  $("btnDbg1").onclick = () => { playSfx("click"); setDebugLives(1); };
  $("btnDbg3").onclick = () => { playSfx("click"); setDebugLives(3); };
  $("btnDbg5").onclick = () => { playSfx("click"); setDebugLives(5); };
  $("btnDbg9").onclick = () => { playSfx("click"); setDebugLives(9); };
  $("btnDbg99").onclick = () => { playSfx("click"); setDebugLives(99); };
  $("btnDbgAuto").onclick = () => { playSfx("click"); setDebugLives(0); };
  if ($("btnDbgBeeGod")) {
    $("btnDbgBeeGod").onclick = () => {
      debugBeeGodmode = !debugBeeGodmode;
      playSfx(debugBeeGodmode ? "powerup" : "click");
      refreshDevStatus();
    };
  }
  $("btnDevUnlockAll").onclick = () => unlockAllProgress();
  $("btnDevNormal").onclick = () => triggerDevAction("normal");
  $("btnDevGood").onclick = () => triggerDevAction("good");
  $("btnDevTrue").onclick = () => triggerDevAction("true");
  $("btnDevWellDone").onclick = () => triggerDevAction("well_done");
  $("btnDevBoss").onclick = () => triggerDevAction("boss_fail");
  // Dev Room Sprite Test Gallery
  const SPRITE_TEST_GROUPS = [
    { name: "Герой", clips: [
      { label: "idle (4)", fps: 6, frames: ["hero_idle_0", "hero_idle_1", "hero_idle_2", "hero_idle_3"] },
      { label: "run (6)", fps: 12, frames: ["hero_run_0", "hero_run_1", "hero_run_2", "hero_run_3", "hero_run_4", "hero_run_5"] },
      { label: "dash (2)", fps: 14, frames: ["hero_dash_0", "hero_dash_1"] },
      { label: "jump (2)", fps: 8, frames: ["hero_jump_0", "hero_jump_1"] },
      { label: "double_jump (4)", fps: 16, frames: ["hero_double_jump_0", "hero_double_jump_1", "hero_double_jump_2", "hero_double_jump_3"] },
      { label: "fall (2)", fps: 8, frames: ["hero_fall_0", "hero_fall_1"] },
      { label: "dropkick (3)", fps: 10, frames: ["hero_dropkick_0", "hero_dropkick_1", "hero_dropkick_back"] },
      { label: "taunts (4)", fps: 2, frames: ["hero_taunt_0", "hero_taunt_1", "hero_taunt_2", "hero_taunt_panic"] },
      { label: "victory (2)", fps: 6, frames: ["hero_victory_0", "hero_victory_1"] },
      { label: "sad_sit (2)", fps: 3, frames: ["hero_sad_sit_0", "hero_sad_sit_1"] },
      { label: "poses", fps: 2, frames: ["hero_land", "hero_skid", "hero_crouch", "hero_hurt", "hero_grabbed", "hero_ko"] },
    ]},
    { name: "Паника (1 жизнь)", clips: [
      { label: "panic_idle (4)", fps: 10, frames: ["hero_panic_idle_0", "hero_panic_idle_1", "hero_panic_idle_2", "hero_panic_idle_3"] },
      { label: "panic_run (4)", fps: 15, frames: ["hero_panic_run_0", "hero_panic_run_1", "hero_panic_run_2", "hero_panic_run_3"] },
    ]},
    { name: "Sonic.exe", clips: [
      { label: "idle (2)", fps: 6, frames: ["exe_idle_0", "exe_idle_1"] },
      { label: "appear (3)", fps: 10, frames: ["exe_appear_0", "exe_appear_1", "exe_appear_2"] },
      { label: "chase (2)", fps: 12, frames: ["exe_chase_0", "exe_chase_1"] },
      { label: "lunge (2)", fps: 12, frames: ["exe_lunge_0", "exe_lunge_1"] },
      { label: "laugh taunt (4)", fps: 11, frames: ["exe_grin_0", "exe_grin_1", "exe_laugh_0", "exe_laugh_1"] },
      { label: "grab & throw (3)", fps: 4, frames: ["exe_grab_hold_0", "exe_grab_hold_1", "exe_throw"] },
      { label: "taunt (3)", fps: 10, frames: ["exe_taunt_0", "exe_taunt_1", "exe_taunt_2"] },
      { label: "twitch (3)", fps: 10, frames: ["exe_twitch_0", "exe_twitch_1", "exe_twitch_2"] },
    ]},
    { name: "Атаки и шипы (Sega)", clips: [
      { label: "exe_spikes", fps: 1, frames: ["exe_spikes"] },
      { label: "exe_orb (3)", fps: 10, frames: ["exe_orb_0", "exe_orb_1", "exe_orb_2"] },
      { label: "exe_wave (2)", fps: 10, frames: ["exe_wave_0", "exe_wave_1"] },
      { label: "exe_bolt_warn", fps: 1, frames: ["exe_bolt_warn"] },
      { label: "exe_bolt (2)", fps: 12, frames: ["exe_bolt_0", "exe_bolt_1"] },
    ]},
    { name: "Фон / тела / кровь", clips: [
      { label: "backgrounds", fps: 1, frames: ["exe_bg_sky", "exe_bg_cave1", "exe_bg_cave2", "exe_bg_cave3"] },
      { label: "tiles / curtains", fps: 1, frames: ["exe_ground_tile", "exe_plat_tile", "exe_pillar_tile", "exe_curtain_top", "exe_curtain_side"] },
      { label: "bodies (12)", fps: 2, frames: ["exe_body_0", "exe_body_1", "exe_body_2", "exe_body_3", "exe_body_4", "exe_body_5", "exe_body_6", "exe_body_7", "exe_body_8", "exe_body_9", "exe_body_10", "exe_body_11"] },
      { label: "blood (4)", fps: 2, frames: ["exe_blood_0", "exe_blood_1", "exe_blood_2", "exe_blood_3"] },
    ]},
    { name: "Кольца HP / иконки", clips: [
      { label: "hp_ring (5)", fps: 2, frames: ["hp_ring_3", "hp_ring_2", "hp_ring_1", "hp_ring_0", "hp_ring_exe"] },
      { label: "powerups (5)", fps: 2, frames: ["power_shield", "power_speed", "power_magnet", "power_feather", "power_1up"] },
    ]},
    { name: "Секрет (Zeike)", clips: [
      { label: "zeike_idle (2)", fps: 4, frames: ["zeike_idle_0", "zeike_idle_1"] },
      { label: "zeike_drop (2)", fps: 2, frames: ["zeike_hold", "zeike_drop"] },
      { label: "giant_orange", fps: 1, frames: ["giant_orange"] },
    ]},
    { name: "Gunsaw (15 × 7)", clips: [
      { label: "01 Experiment", fps: 1.8, frames: ["gunsaw_experiment_idle","gunsaw_experiment_alert","gunsaw_experiment_move","gunsaw_experiment_attack","gunsaw_experiment_death","gunsaw_experiment_panic_0","gunsaw_experiment_panic_1"] },
      { label: "02 Albino", fps: 1.8, frames: ["gunsaw_albino_idle","gunsaw_albino_alert","gunsaw_albino_move","gunsaw_albino_attack","gunsaw_albino_death","gunsaw_albino_panic_0","gunsaw_albino_panic_1"] },
      { label: "03 Orange", fps: 1.8, frames: ["gunsaw_orange_idle","gunsaw_orange_alert","gunsaw_orange_move","gunsaw_orange_attack","gunsaw_orange_death","gunsaw_orange_panic_0","gunsaw_orange_panic_1"] },
      { label: "04 Milky", fps: 1.8, frames: ["gunsaw_milky_idle","gunsaw_milky_alert","gunsaw_milky_move","gunsaw_milky_attack","gunsaw_milky_death","gunsaw_milky_panic_0","gunsaw_milky_panic_1"] },
      { label: "05 Leapy", fps: 1.8, frames: ["gunsaw_leapy_idle","gunsaw_leapy_alert","gunsaw_leapy_move","gunsaw_leapy_attack","gunsaw_leapy_death","gunsaw_leapy_panic_0","gunsaw_leapy_panic_1"] },
      { label: "06 Chompy", fps: 1.8, frames: ["gunsaw_chompy_idle","gunsaw_chompy_alert","gunsaw_chompy_move","gunsaw_chompy_attack","gunsaw_chompy_death","gunsaw_chompy_panic_0","gunsaw_chompy_panic_1"] },
      { label: "07 Roza", fps: 1.8, frames: ["gunsaw_roza_idle","gunsaw_roza_alert","gunsaw_roza_move","gunsaw_roza_attack","gunsaw_roza_death","gunsaw_roza_panic_0","gunsaw_roza_panic_1"] },
      { label: "08 Voyager", fps: 1.8, frames: ["gunsaw_voyager_idle","gunsaw_voyager_alert","gunsaw_voyager_move","gunsaw_voyager_attack","gunsaw_voyager_death","gunsaw_voyager_panic_0","gunsaw_voyager_panic_1"] },
      { label: "09 Baron", fps: 1.8, frames: ["gunsaw_baron_idle","gunsaw_baron_alert","gunsaw_baron_move","gunsaw_baron_attack","gunsaw_baron_death","gunsaw_baron_panic_0","gunsaw_baron_panic_1"] },
      { label: "10 Chik", fps: 1.8, frames: ["gunsaw_chik_idle","gunsaw_chik_alert","gunsaw_chik_move","gunsaw_chik_attack","gunsaw_chik_death","gunsaw_chik_panic_0","gunsaw_chik_panic_1"] },
      { label: "11 Crystal", fps: 1.8, frames: ["gunsaw_crystal_idle","gunsaw_crystal_alert","gunsaw_crystal_move","gunsaw_crystal_attack","gunsaw_crystal_death","gunsaw_crystal_panic_0","gunsaw_crystal_panic_1"] },
      { label: "12 Velvet", fps: 1.8, frames: ["gunsaw_velvet_idle","gunsaw_velvet_alert","gunsaw_velvet_move","gunsaw_velvet_attack","gunsaw_velvet_death","gunsaw_velvet_panic_0","gunsaw_velvet_panic_1"] },
      { label: "13 Icke", fps: 1.8, frames: ["gunsaw_icke_idle","gunsaw_icke_alert","gunsaw_icke_move","gunsaw_icke_attack","gunsaw_icke_death","gunsaw_icke_panic_0","gunsaw_icke_panic_1"] },
      { label: "14 Shelly", fps: 1.8, frames: ["gunsaw_shelly_idle","gunsaw_shelly_alert","gunsaw_shelly_move","gunsaw_shelly_attack","gunsaw_shelly_death","gunsaw_shelly_panic_0","gunsaw_shelly_panic_1"] },
      { label: "15 Dune", fps: 1.8, frames: ["gunsaw_dune_idle","gunsaw_dune_alert","gunsaw_dune_move","gunsaw_dune_attack","gunsaw_dune_death","gunsaw_dune_panic_0","gunsaw_dune_panic_1"] },
    ]},
    { name: "Герой (Разлом Гансо)", clips: [
      { label: "gg_idle (2)", fps: 5, frames: ["gg_hero_idle_0","gg_hero_idle_1"] },
      { label: "gg_run (4)", fps: 12, frames: ["gg_hero_run_0","gg_hero_run_1","gg_hero_run_2","gg_hero_run_3"] },
      { label: "gg_jump / fall", fps: 4, frames: ["gg_hero_jump_0","gg_hero_fall_0"] },
      { label: "gg_double_jump (4)", fps: 16, frames: ["gg_hero_double_jump_0","gg_hero_double_jump_1","gg_hero_double_jump_2","gg_hero_double_jump_3"] },
      { label: "gg_poses", fps: 2, frames: ["gg_hero_crouch","gg_hero_dropkick_0","gg_hero_hurt","gg_hero_ko"] },
      { label: "gg_victory (2)", fps: 5, frames: ["gg_hero_victory_0","gg_hero_victory_1"] },
      { label: "gg_low_hp (18)", fps: 8, frames: ["gg_hero_low_idle_0","gg_hero_low_idle_1","gg_hero_low_run_0","gg_hero_low_run_1","gg_hero_low_run_2","gg_hero_low_run_3","gg_hero_low_jump_0","gg_hero_low_fall_0","gg_hero_low_crouch","gg_hero_low_double_jump_0","gg_hero_low_double_jump_1","gg_hero_low_double_jump_2","gg_hero_low_double_jump_3","gg_hero_low_dropkick_0","gg_hero_low_hurt","gg_hero_low_ko","gg_hero_low_victory_0","gg_hero_low_victory_1"] },
      { label: "gg_last_stand (20)", fps: 8, frames: ["gg_hero_ls_idle_0","gg_hero_ls_idle_1","gg_hero_ls_run_0","gg_hero_ls_run_1","gg_hero_ls_run_2","gg_hero_ls_run_3","gg_hero_ls_jump_0","gg_hero_ls_fall_0","gg_hero_ls_crouch","gg_hero_ls_double_jump_0","gg_hero_ls_double_jump_1","gg_hero_ls_double_jump_2","gg_hero_ls_double_jump_3","gg_hero_ls_dropkick_0","gg_hero_ls_hurt","gg_hero_ls_ko","gg_hero_ls_victory_0","gg_hero_ls_victory_1","gg_hero_ls_aura_0","gg_hero_ls_aura_1"] },
      { label: "gg_ls_low_hp (18)", fps: 8, frames: ["gg_hero_ls_low_idle_0","gg_hero_ls_low_idle_1","gg_hero_ls_low_run_0","gg_hero_ls_low_run_1","gg_hero_ls_low_run_2","gg_hero_ls_low_run_3","gg_hero_ls_low_jump_0","gg_hero_ls_low_fall_0","gg_hero_ls_low_crouch","gg_hero_ls_low_double_jump_0","gg_hero_ls_low_double_jump_1","gg_hero_ls_low_double_jump_2","gg_hero_ls_low_double_jump_3","gg_hero_ls_low_dropkick_0","gg_hero_ls_low_hurt","gg_hero_ls_low_ko","gg_hero_ls_low_victory_0","gg_hero_ls_low_victory_1"] },
    ]},
    { name: "Глорикиллы (сцены 15)", clips: [
      { label: "all 15 scenes", fps: 1, frames: ["gk_scene_experiment","gk_scene_albino","gk_scene_orange","gk_scene_milky","gk_scene_leapy","gk_scene_chompy","gk_scene_roza","gk_scene_voyager","gk_scene_baron","gk_scene_chik","gk_scene_crystal","gk_scene_velvet","gk_scene_icke","gk_scene_shelly","gk_scene_dune"] },
    ]},
    { name: "Пчелки: Улей", clips: [
      { label: "bee_worker (2)", fps: 10, frames: ["bee_worker_0","bee_worker_1"] },
      { label: "bee_guard (2)", fps: 10, frames: ["bee_guard_0","bee_guard_1"] },
      { label: "bee_queen (2)", fps: 8, frames: ["bee_queen_0","bee_queen_1"] },
      { label: "bee_props (5)", fps: 2, frames: ["bee_stinger","bee_honey_glob","bee_jar","bee_hex_plat","bee_bg_cell"] },
    ]},
    { name: "Tails.exe (анимации)", clips: [
      { label: "idle (3)", fps: 6, frames: ["tx_idle_0","tx_idle_1","tx_idle_2"] },
      { label: "appear (3)", fps: 8, frames: ["tx_appear_0","tx_appear_1","tx_appear_2"] },
      { label: "chase / jump", fps: 10, frames: ["tx_chase_0","tx_chase_1","tx_jump_0","tx_jump_1"] },
      { label: "fly (4)", fps: 12, frames: ["tx_fly_0","tx_fly_1","tx_fly_2","tx_fly_3"] },
      { label: "lunge (4)", fps: 12, frames: ["tx_lunge_0","tx_lunge_1","tx_lunge_2","tx_lunge_3"] },
      { label: "loop (5)", fps: 12, frames: ["tx_loop_0","tx_loop_1","tx_loop_2","tx_loop_3","tx_loop_4"] },
      { label: "palm (2)", fps: 6, frames: ["tx_palm_0","tx_palm_1"] },
      { label: "taunt_a (5)", fps: 8, frames: ["tx_taunt_a_0","tx_taunt_a_1","tx_taunt_a_2","tx_taunt_a_3","tx_taunt_a_4"] },
      { label: "taunt_b (8)", fps: 10, frames: ["tx_taunt_b_0","tx_taunt_b_1","tx_taunt_b_2","tx_taunt_b_3","tx_taunt_b_4","tx_taunt_b_5","tx_taunt_b_6","tx_taunt_b_7"] },
      { label: "taunt_c (8)", fps: 10, frames: ["tx_taunt_c_0","tx_taunt_c_1","tx_taunt_c_2","tx_taunt_c_3","tx_taunt_c_4","tx_taunt_c_5","tx_taunt_c_6","tx_taunt_c_7"] },
      { label: "death (6)", fps: 6, frames: ["tx_death_0","tx_death_1","tx_death_2","tx_death_3","tx_death_4","tx_death_5"] },
      { label: "phantoms", fps: 2, frames: ["tx_phantom_fade","tx_phantom_grey"] },
    ]},
    { name: "Tails.exe (FX и фон)", clips: [
      { label: "bg / flowers / props", fps: 2, frames: ["tx_bg_blood","tx_flower_0","tx_flower_1","tx_flower_2","tx_flower_3","tx_spikes","tx_tail_proj"] },
      { label: "beam / slash / orb", fps: 10, frames: ["tx_fx_beam_red_0","tx_fx_beam_red_1","tx_fx_slash_0","tx_fx_slash_1","tx_fx_slash_2","tx_fx_orb_0","tx_fx_orb_1","tx_fx_orb_2"] },
      { label: "blood & geysers", fps: 8, frames: ["tx_fx_blood_burst_0","tx_fx_blood_burst_1","tx_fx_blood_burst_2","tx_fx_blood_drop_0","tx_fx_blood_drop_1","tx_fx_blood_puddle","tx_fx_geyser_base_0","tx_fx_geyser_base_1","tx_fx_geyser_col_0","tx_fx_geyser_col_1","tx_fx_geyser_col_2"] },
      { label: "shock / ring / seed", fps: 8, frames: ["tx_fx_shockwave_0","tx_fx_shockwave_1","tx_fx_shockwave_2","tx_fx_ring_blast_0","tx_fx_ring_blast_1","tx_fx_ring_blast_2","tx_fx_seed_0","tx_fx_seed_1","tx_fx_seed_2"] },
      { label: "vortex / warn / bone / eye", fps: 6, frames: ["tx_fx_vortex_0","tx_fx_vortex_1","tx_fx_warn_col_0","tx_fx_warn_col_1","tx_fx_bone_crack_0","tx_fx_bone_crack_1","tx_fx_eye_flash_0","tx_fx_eye_flash_1"] },
    ]},
    { name: "Sonic.exe (доп. и FX)", clips: [
      { label: "extra frames", fps: 4, frames: ["exe_idle_2","exe_jump_0","exe_jump_1","exe_lunge_2","exe_cloud","exe_title"] },
      { label: "gold FX", fps: 8, frames: ["exe_fx_arc_gold_0","exe_fx_arc_gold_1","exe_fx_beam_gold_0","exe_fx_beam_gold_1","exe_fx_blast_gold_0","exe_fx_blast_gold_1","exe_fx_blast_gold_2","exe_fx_halo_gold_0","exe_fx_halo_gold_1","exe_fx_spark_gold_0","exe_fx_spark_gold_1"] },
      { label: "red FX", fps: 8, frames: ["exe_fx_arc_red_0","exe_fx_arc_red_1","exe_fx_blast_red_0","exe_fx_blast_red_1","exe_fx_blast_red_2","exe_fx_slash_0","exe_fx_slash_1","exe_fx_spark_red_0","exe_fx_spark_red_1"] },
      { label: "aura / sigil / mist", fps: 6, frames: ["exe_fx_aura_laugh_0","exe_fx_aura_laugh_1","exe_fx_sigil_0","exe_fx_sigil_1","exe_fx_reticle_0","exe_fx_reticle_1","exe_fx_mist_0","exe_fx_mist_1","exe_fx_mist_2","exe_fx_ember_0","exe_fx_ember_1","exe_fx_heal_aura","exe_fx_dawn_ring","exe_fx_crater","exe_fx_crack_overlay"] },
    ]},
    { name: "Враги и Босс (основные)", clips: [
      { label: "knight_red", fps: 8, frames: ["knight_red_idle","knight_red_run_0","knight_red_run_1","knight_red_run_2","knight_red_run_3","knight_red_attack","knight_red_dead_0","knight_red_dead_1"] },
      { label: "knight_axe", fps: 8, frames: ["knight_axe_idle","knight_axe_run_0","knight_axe_run_1","knight_axe_run_2","knight_axe_run_3","knight_axe_dead"] },
      { label: "boss", fps: 8, frames: ["boss_idle","boss_run_0","boss_run_1","boss_run_2","boss_run_3","boss_windup","boss_charge","boss_dead"] },
      { label: "bat (2)", fps: 10, frames: ["bat_0","bat_1"] },
    ]},
    { name: "Мир / пропы / HUD", clips: [
      { label: "hud & collectibles", fps: 2, frames: ["orange_coin_0","orange_coin_1","heart_full","heart_empty","star_full","star_empty","key_gold","locked_gate"] },
      { label: "platforms & traps", fps: 2, frames: ["spring_idle","spring_bounce","checkpoint_off","checkpoint_on_0","checkpoint_on_1","moving_platform","crumble_block","crumble_cracked"] },
      { label: "hero extras & props", fps: 2, frames: ["hero_icon","hero_crown","hero_dec_head","hero_dec_body","hanging_lamp","orange_tree","goal_orange","portal_glow"] },
    ]},
  ];
  let stG = 0, stC = 0, stF = 0, stPlaying = true, stZoom = 3, stTimer = null;

  function renderSpriteTest() {
    const grp = SPRITE_TEST_GROUPS[stG];
    const clip = grp.clips[stC];
    stF = stF % clip.frames.length;
    const fname = clip.frames[stF];
    const imgEl = $("stImg");
    imgEl.src = `./projekt/Assets/Sprites/${fname}.png`;
    const base = imgs[fname];
    const w = base ? base.width * stZoom : 96;
    const h = base ? base.height * stZoom : 96;
    imgEl.style.width = `${Math.min(580, w)}px`;
    imgEl.style.height = "auto";
    $("stTitle").textContent = `${grp.name} — ${clip.label}`;
    $("stInfo").textContent = `${fname}.png • Кадр ${stF + 1}/${clip.frames.length} • ${clip.fps} FPS • ${stZoom}×`;
    $("stPlay").textContent = stPlaying ? "ПАУЗА" : "ИГРАТЬ";
    $("stZoom").textContent = `${stZoom}×`;
  }
  function restartSpriteTestTimer() {
    if (stTimer) { clearInterval(stTimer); stTimer = null; }
    if (!overlays.spriteTest.classList.contains("show") || !stPlaying) return;
    const clip = SPRITE_TEST_GROUPS[stG].clips[stC];
    if (clip.frames.length <= 1) return;
    stTimer = setInterval(() => {
      stF = (stF + 1) % clip.frames.length;
      renderSpriteTest();
    }, Math.max(40, Math.round(1000 / clip.fps)));
  }
  function openSpriteTest() {
    stG = 0; stC = 0; stF = 0; stPlaying = true;
    overlays.spriteTest.classList.add("show");
    renderSpriteTest();
    restartSpriteTestTimer();
  }
  function closeSpriteTest() {
    if (stTimer) { clearInterval(stTimer); stTimer = null; }
    overlays.spriteTest.classList.remove("show");
  }

  // ---------- UNDERTALE-STYLE SONIC.EXE BATTLE ----------
  const UT_BOSS_MAX_HP = 180;
  const UT_PLAYER_MAX_HP = 92;
  const UT_MENU_BOX = { x: 56, y: 132, w: 464, h: 112 };
  const UT_BTN_LABELS = ["БОЙ", "ДЕЙСТВ.", "ВЕЩИ", "ПОЩАДА"];
  const UT_BTN_XS = [56, 176, 296, 416];
  const UT_BTN_Y = 280, UT_BTN_W = 104, UT_BTN_H = 32;
  const UT_TAUNTS = ["Я БОГ.", "НЕ УБЕЖИШЬ!", "ХА-ХА-ХА!", "СЛИШКОМ МЕДЛЕННО.", "ДУША МОЯ.", "ЭТО НЕ ИГРА."];
  const utKeys = new Set();
  let exeUT = null;

  function utSoulColor() {
    const sk = getHeroSkin();
    if (sk === "orange") return "#ff8f24";
    if (sk === "mono_red") return "#ff243d";
    return "#ff1424";
  }

  function enterExeUT(fromDev = true) {
    stopWellDoneVideo();
    returnToDev = Boolean(fromDev);
    mode = "exe_ut";
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    bannerEl.classList.remove("show");
    touchControls.classList.remove("playing");
    showOverlay(null);
    exeUT = {
      t: 0, phase: "menu", menuIdx: 0, subIdx: 0,
      bossHp: UT_BOSS_MAX_HP, playerHp: UT_PLAYER_MAX_HP,
      invT: 0, hitFlash: 0, shakeT: 0, bossBarT: 0,
      dmgText: "", dmgT: 0, dmgCrit: false,
      msgText: "* SONIC.EXE преграждает путь!", msgNext: "enemy_talk",
      speech: "", stateT: 0, turnI: 0, tauntCount: 0,
      atkDebuff: false, ringBoost: 0,
      orangeLeft: 3, juiceLeft: 1, ringLeft: 1, zeikeCd: 0, mercyReady: false,
      box: { ...UT_MENU_BOX }, tgt: { ...UT_MENU_BOX },
      barX: 18, barDir: 1, slashT: 0,
      soulX: 288, soulY: 190, pat: "spikes_wave", patT: 0, spawnT: 0,
      bullets: [], beams: [], shards: [], bossA: 1,
    };
    playBgm("exe_chase");
  }

  function utResolveFight(pressed) {
    const u = exeUT;
    if (!pressed) {
      u.dmgText = "МИМО"; u.dmgCrit = false;
      playSfx("click");
    } else {
      const dist = Math.abs(u.barX - 232) / 214;
      const mult = Math.max(0.25, 1 - dist * 0.85);
      u.dmgCrit = dist < 0.09;
      const dmg = Math.round(24 * mult + (u.dmgCrit ? 12 : 0) + u.ringBoost);
      u.ringBoost = 0;
      u.bossHp = Math.max(0, u.bossHp - dmg);
      u.dmgText = `${dmg}${u.dmgCrit ? "!" : ""}`;
      u.hitFlash = 0.25; u.shakeT = u.dmgCrit ? 0.32 : 0.18; u.bossBarT = 1.05;
      playSfx("exe_hit", u.dmgCrit ? 1.15 : 0.95);
      if (u.bossHp <= 90) playBgm("exe_choke");
    }
    u.dmgT = 0.95; u.slashT = 0.58; u.phase = "slash";
  }

  function utStartEnemyTalk() {
    const u = exeUT;
    const p2 = u.bossHp <= 90;
    if (u.zeikeCd > 0) u.zeikeCd -= 1;
    u.speech = UT_TAUNTS[(u.turnI + (p2 ? 1 : 0)) % UT_TAUNTS.length];
    u.phase = "enemy_talk"; u.stateT = 0.95;
    playSfx("exe_laugh", p2 ? 1.12 : 0.95);
    const pats = ["spikes_wave", "ring_rain", "x_beams", "spiral_box", "dash_slash"];
    u.pat = pats[u.turnI % pats.length];
    u.tgt = u.pat === "spikes_wave" ? { x: 146, y: 132, w: 284, h: 114 } : { x: 174, y: 132, w: 228, h: 114 };
  }

  function utEnterWin(mercy) {
    const u = exeUT;
    stopBgm();
    playSfx(mercy ? "powerup" : "boss_defeat");
    u.phase = "win";
    u.tgt = { ...UT_MENU_BOX };
    u.msgText = `* ТЫ ПОБЕДИЛ! (${mercy ? "ПОЩАДА" : "БОЙ"})\n* Получено 0 ОП и 9999 апельсинов!`;
    for (let i = 0; i < 42; i++) {
      u.shards.push({
        x: 288 + (Math.random() - 0.5) * 48, y: 66 + (Math.random() - 0.5) * 52,
        vx: (Math.random() - 0.5) * 260, vy: -160 + Math.random() * 200,
        col: i % 3 !== 0 ? "#f2f2fa" : "#ff3d57", life: 0.7 + Math.random() * 0.9,
      });
    }
  }

  function utActivateMenu(idx) {
    const u = exeUT;
    playSfx("click"); u.subIdx = 0;
    if (idx === 0) { u.phase = "fight_bar"; u.barX = 18; u.barDir = 1; u.tgt = { ...UT_MENU_BOX }; }
    else if (idx === 1) u.phase = "sub_act";
    else if (idx === 2) u.phase = "sub_item";
    else u.phase = "sub_mercy";
  }

  function utActivateSub() {
    const u = exeUT;
    if (u.phase === "sub_act") {
      if (u.subIdx === 0) {
        u.msgText = "* SONIC.EXE — АТК 99 ЗАЩ 10.\n* Ухмыляется и ждёт твоей ошибки.";
        playSfx("click");
      } else if (u.subIdx === 1) {
        u.tauntCount += 1; u.atkDebuff = true;
        if (u.tauntCount >= 3) u.mercyReady = true;
        playSfx("taunt");
        u.msgText = u.tauntCount < 3
          ? "* Ты поддразниваешь SONIC.EXE!\n* Его атака на этот ход ослабла."
          : "* Ты довёл SONIC.EXE до ярости!\n* Кажется, открылась ПОЩАДА...";
      } else {
        if (u.zeikeCd <= 0) {
          u.zeikeCd = 2;
          const g = Math.min(18, UT_PLAYER_MAX_HP - u.playerHp);
          u.playerHp += g; playSfx("powerup");
          u.msgText = `* Где-то вдалеке пахнет апельсином...\n* Восстановлено ${g} ОЗ!`;
        } else {
          playSfx("click");
          u.msgText = "* Зейк пока ещё занят апельсинами.";
        }
      }
      u.msgNext = "enemy_talk"; u.phase = "msg";
    } else if (u.phase === "sub_item") {
      if (u.subIdx === 0 && u.orangeLeft > 0) {
        u.orangeLeft -= 1; const g = Math.min(36, UT_PLAYER_MAX_HP - u.playerHp); u.playerHp += g;
        playSfx("powerup"); u.msgText = `* Ты съел сочный Апельсин!\n* Восстановлено ${g} ОЗ.`;
      } else if (u.subIdx === 1 && u.juiceLeft > 0) {
        u.juiceLeft -= 1; const g = Math.min(70, UT_PLAYER_MAX_HP - u.playerHp); u.playerHp += g;
        playSfx("powerup", 1.15); u.msgText = `* Ты выпил Золотой сок!\n* Восстановлено ${g} ОЗ!`;
      } else if (u.subIdx === 2 && u.ringLeft > 0) {
        u.ringLeft -= 1; u.ringBoost += 14;
        playSfx("one_up"); u.msgText = "* Ты сжал Сломанное кольцо.\n* Следующий удар нанесёт +14 урона!";
      } else {
        playSfx("click"); u.msgText = "* Предмет закончился!";
      }
      u.msgNext = "enemy_talk"; u.phase = "msg";
    } else if (u.phase === "sub_mercy") {
      if (u.subIdx === 0) {
        if (u.mercyReady) {
          playSfx("powerup");
          u.msgText = "* SONIC.EXE устал и отступает...\n* ...Ты победил через НАСМЕШКИ.";
          u.msgNext = "win_mercy";
        } else {
          playSfx("exe_laugh");
          u.msgText = "* SONIC.EXE смеётся.\n* «ПОЩАДА? В МОЁМ МИРЕ?!»";
          u.msgNext = "enemy_talk";
        }
      } else {
        playSfx("click"); u.msgText = "* Ты пытаешься сбежать...\n* ...Но дверь заперта.";
        u.msgNext = "enemy_talk";
      }
      u.phase = "msg";
    }
  }

  function handleExeUTKey(code) {
    const u = exeUT; if (!u) return;
    const isOk = code === "KeyZ" || code === "Enter" || code === "Space";
    const isBack = code === "KeyX" || code === "Escape";
    if (code === "Escape" && !["sub_act", "sub_item", "sub_mercy"].includes(u.phase)) {
      playSfx("click"); returnToDev ? enterDevRoom() : openMenu(); return;
    }
    if (u.phase === "win" || u.phase === "gameover") {
      if (isOk) { playSfx("click"); enterExeUT(returnToDev); }
      else if (code === "KeyX") { playSfx("click"); returnToDev ? enterDevRoom() : openMenu(); }
      return;
    }
    if (u.phase === "menu") {
      if (code === "ArrowLeft" || code === "KeyA") { u.menuIdx = (u.menuIdx + 3) % 4; playSfx("click"); }
      else if (code === "ArrowRight" || code === "KeyD") { u.menuIdx = (u.menuIdx + 1) % 4; playSfx("click"); }
      else if (isOk) utActivateMenu(u.menuIdx);
    } else if (["sub_act", "sub_item", "sub_mercy"].includes(u.phase)) {
      const n = u.phase === "sub_mercy" ? 2 : 3;
      if (code === "ArrowUp" || code === "KeyW") { u.subIdx = (u.subIdx + n - 1) % n; playSfx("click"); }
      else if (code === "ArrowDown" || code === "KeyS") { u.subIdx = (u.subIdx + 1) % n; playSfx("click"); }
      else if (isBack) { playSfx("click"); u.phase = "menu"; }
      else if (isOk) utActivateSub();
    } else if (u.phase === "msg" && isOk) {
      playSfx("click");
      if (u.msgNext === "win_mercy") utEnterWin(true);
      else utStartEnemyTalk();
    } else if (u.phase === "fight_bar" && isOk) {
      utResolveFight(true);
    }
  }

  canvas.addEventListener("pointerdown", (e) => {
    if (mode === "bee_hive" && bh) {
      unlockAudio();
      if (bh.phase === "intro") handleBeeHiveKey("Space");
      else if (bh.phase === "play") triggerBeeKick();
      else handleBeeHiveKey("Enter");
      return;
    }
    if (mode === "gunsaw_gauntlet" && gg) {
      unlockAudio();
      const rc = canvas.getBoundingClientRect();
      const mx = ((e.clientX - rc.left) / rc.width) * CAM_W;
      const my = ((e.clientY - rc.top) / rc.height) * CAM_H;
      if (gg.phase === "setup") {
        const sub = gg.setupSub || "";
        if (sub === "history") {
          const history = (gg.extStore && gg.extStore.history) || [];
          for (let i = 0; i < 6; i++) {
            const ry = 48 + i * 24;
            if (mx >= 42 && mx <= 534 && my >= ry && my <= ry + 21) {
              const selected = gg.historyPage * 6 + i;
              if (selected < history.length) gg.historyIdx = selected;
              return;
            }
          }
          if (mx >= 42 && mx <= 152 && my >= 266 && my <= 288) gg.setupSub = "";
          return;
        }
        if (sub === "mods") {
          const mOrd = (window.GG_EXT && window.GG_EXT.MOD_ORDER) || [];
          for (let i = 0; i < mOrd.length; i++) {
            const ry = 86 + i * 38;
            if (mx >= 126 && mx <= 450 && my >= ry && my <= ry + 32) { toggleGGMod(mOrd[i]); return; }
          }
          if (mx >= 220 && mx <= 356 && my >= 246 && my <= 272) { gg.setupSub = ""; return; }
          return;
        }
        if (sub === "bestiary") {
          for (let i = 0; i < GUNSAW_ORDER.length; i++) {
            const ci = i % 3, ri = Math.floor(i / 3);
            const bx = 92 + ci * 58, by = 70 + ri * 38;
            if (mx >= bx && mx <= bx + 52 && my >= by && my <= by + 34) { gg.bestIdx = i; playSfx("click", 1.1); return; }
          }
          if (mx >= 220 && mx <= 356 && my >= 266 && my <= 290) { gg.setupSub = ""; return; }
          return;
        }
        if (sub === "achs") {
          const totalP = Math.ceil(((window.GG_EXT && window.GG_EXT.ACHIEVEMENTS.length) || 66) / ((window.GG_EXT && window.GG_EXT.ACH_PER_PAGE) || 16));
          if (mx >= 68 && mx <= 102 && my >= 258 && my <= 282) { gg.achPage = ((gg.achPage || 0) - 1 + totalP) % totalP; playSfx("click", 1.05); return; }
          if (mx >= 474 && mx <= 508 && my >= 258 && my <= 282) { gg.achPage = ((gg.achPage || 0) + 1) % totalP; playSfx("click", 1.05); return; }
          if (mx >= 110 && mx <= 284 && my >= 258 && my <= 282) { cycleGGFxSkin(); return; }
          if (mx >= 292 && mx <= 466 && my >= 258 && my <= 282) { gg.setupSub = ""; return; }
          return;
        }
        if (mx >= 202 && mx <= 442 && my >= 82 && my <= 104) { toggleGGHeroSkin(); return; }
        if (mx >= 202 && mx <= 442 && my >= 108 && my <= 130) { cycleGGArena(); return; }
        if (mx >= 202 && mx <= 442 && my >= 134 && my <= 156) { toggleGGEndless(); return; }
        if (mx >= 202 && mx <= 320 && my >= 160 && my <= 182) { toggleGGHardMode(); return; }
        if (mx >= 324 && mx <= 442 && my >= 160 && my <= 182) { toggleGGBossRush(); return; }
        if (mx >= 126 && mx <= 306 && my >= 188 && my <= 210) { toggleGGTimeMoney(); return; }
        if (mx >= 314 && mx <= 442 && my >= 188 && my <= 210) { toggleGGGloryKills(); return; }
        if (mx >= 126 && mx <= 202 && my >= 214 && my <= 236) { gg.setupSub = "mods"; playSfx("click", 1.05); return; }
        if (mx >= 206 && mx <= 282 && my >= 214 && my <= 236) { gg.setupSub = "bestiary"; playSfx("click", 1.05); return; }
        if (mx >= 286 && mx <= 362 && my >= 214 && my <= 236) { gg.setupSub = "achs"; playSfx("click", 1.05); return; }
        if (mx >= 366 && mx <= 442 && my >= 214 && my <= 236) { enterGGSandbox(); return; }
        if (mx >= 126 && mx <= 442 && my >= 237 && my <= 245) { ggBeginSeedEdit("seed"); return; }
        if (mx >= 134 && mx <= 442 && my >= 248 && my <= 280) { startGGFromSetup(); return; }
        return;
      }
      if (gg.phase === "time_money_result") {
        if (mx >= 134 && mx <= 286 && my >= 218 && my <= 248) { restartGGTimeMoney(); return; }
        if (mx >= 298 && mx <= 442 && my >= 218 && my <= 248) { gg.phase = "setup"; gg.setupSub = ""; resetGGMusicFx(); return; }
        return;
      }
      if (gg.phase === "sandbox") {
        if (clickGGSandboxUI(mx, my)) return;
      }
      if (gg.phase === "cutscene" || gg.phase === "win_cutscene") {
        handleGunsawGauntletKey("Space");
      } else if (gg.phase === "glory_kill" && gg.gkT >= 0.45) {
        finishGGGloryKill();
      } else if (gg.phase === "gk_menu") {
        for (let i = 0; i < GUNSAW_ORDER.length; i++) {
          const ci = i % 5, ri = Math.floor(i / 5);
          const bx = 54 + ci * 94, by = 86 + ri * 58;
          if (mx >= bx && mx <= bx + 86 && my >= by && my <= by + 48) {
            gg.gkSel = i;
            triggerGGGloryKill(GUNSAW_ORDER[i], true);
            return;
          }
        }
      }
      return;
    }
    if (mode === "gunsaw_test" && gsTest) {
      unlockAudio();
      const rc = canvas.getBoundingClientRect();
      const mx = ((e.clientX - rc.left) / rc.width) * CAM_W;
      const my = ((e.clientY - rc.top) / rc.height) * CAM_H;
      if (my >= 18 && my <= 37) {
        const btns = [
          { x0: 12, x1: 68, fn: () => setGunsawTestForcedState("idle") },
          { x0: 74, x1: 136, fn: () => setGunsawTestForcedState("alert") },
          { x0: 142, x1: 202, fn: () => setGunsawTestForcedState("move") },
          { x0: 208, x1: 278, fn: () => setGunsawTestForcedState("attack") },
          { x0: 284, x1: 344, fn: () => setGunsawTestForcedState("") },
          { x0: 350, x1: 422, fn: () => spawnGunsawTestRoster() },
          { x0: 428, x1: 492, fn: () => enterDevRoom() },
        ];
        for (const b of btns) {
          if (mx >= b.x0 && mx <= b.x1) { playSfx("click", 1.05); b.fn(); return; }
        }
      }
      return;
    }
    if (mode !== "exe_ut" || !exeUT) return;
    unlockAudio();
    const rc = canvas.getBoundingClientRect();
    const mx = ((e.clientX - rc.left) / rc.width) * CAM_W;
    const my = ((e.clientY - rc.top) / rc.height) * CAM_H;
    const u = exeUT;
    if (u.phase === "win" || u.phase === "gameover") {
      if (mx >= 160 && mx <= 280 && my >= 198 && my <= 228) { playSfx("click"); enterExeUT(returnToDev); }
      else if (mx >= 296 && mx <= 416 && my >= 198 && my <= 228) { playSfx("click"); returnToDev ? enterDevRoom() : openMenu(); }
      return;
    }
    if (u.phase === "fight_bar") { utResolveFight(true); return; }
    if (u.phase === "msg") { playSfx("click"); if (u.msgNext === "win_mercy") utEnterWin(true); else utStartEnemyTalk(); return; }
    if (my >= UT_BTN_Y && my <= UT_BTN_Y + UT_BTN_H) {
      for (let i = 0; i < 4; i++) {
        if (mx >= UT_BTN_XS[i] && mx <= UT_BTN_XS[i] + UT_BTN_W) {
          u.menuIdx = i;
          if (["menu", "sub_act", "sub_item", "sub_mercy"].includes(u.phase)) utActivateMenu(i);
          return;
        }
      }
    }
    if (["sub_act", "sub_item", "sub_mercy"].includes(u.phase)) {
      const n = u.phase === "sub_mercy" ? 2 : 3;
      for (let i = 0; i < n; i++) {
        if (mx >= 74 && mx <= 494 && my >= 146 + i * 30 && my <= 172 + i * 30) {
          u.subIdx = i; utActivateSub(); return;
        }
      }
    }
  });

  function utHurtSoul(baseDmg) {
    const u = exeUT;
    if (u.invT > 0 || u.phase !== "dodge") return;
    const d = Math.max(4, Math.round(baseDmg * (u.atkDebuff ? 0.65 : 1)));
    u.playerHp = Math.max(0, u.playerHp - d);
    u.invT = 0.85; u.shakeT = 0.24;
    playSfx("hurt");
    if (u.playerHp <= 0) {
      stopBgm(); playSfx("death_spikes");
      u.phase = "shatter"; u.stateT = 1.15;
      u.bullets = []; u.beams = []; u.shards = [];
      const sc = utSoulColor();
      for (let i = 0; i < 10; i++) {
        u.shards.push({ x: u.soulX, y: u.soulY, vx: (Math.random() - 0.5) * 280, vy: -170 + Math.random() * 130, col: sc, life: 1.1 });
      }
    }
  }

  function updateExeUT(dt) {
    const u = exeUT; if (!u) return;
    u.t += dt;
    if (u.invT > 0) u.invT = Math.max(0, u.invT - dt);
    if (u.hitFlash > 0) u.hitFlash = Math.max(0, u.hitFlash - dt);
    if (u.shakeT > 0) u.shakeT = Math.max(0, u.shakeT - dt);
    if (u.bossBarT > 0) u.bossBarT = Math.max(0, u.bossBarT - dt);
    if (u.dmgT > 0) u.dmgT = Math.max(0, u.dmgT - dt);
    const k = Math.min(1, dt * 11);
    u.box.x += (u.tgt.x - u.box.x) * k; u.box.y += (u.tgt.y - u.box.y) * k;
    u.box.w += (u.tgt.w - u.box.w) * k; u.box.h += (u.tgt.h - u.box.h) * k;
    for (let i = u.shards.length - 1; i >= 0; i--) {
      const sh = u.shards[i]; sh.x += sh.vx * dt; sh.y += sh.vy * dt; sh.vy += 220 * dt; sh.life -= dt;
      if (sh.life <= 0) u.shards.splice(i, 1);
    }
    if (u.phase === "fight_bar") {
      u.barX += u.barDir * 420 * dt;
      if (u.barX > 446) { u.barX = 446; utResolveFight(false); }
    } else if (u.phase === "slash") {
      u.slashT -= dt;
      if (u.slashT <= 0) { if (u.bossHp <= 0) utEnterWin(false); else utStartEnemyTalk(); }
    } else if (u.phase === "enemy_talk") {
      u.stateT -= dt;
      if (u.stateT <= 0) {
        u.speech = ""; u.phase = "dodge";
        u.patT = u.bossHp <= 90 ? 4.6 : 4.0; u.spawnT = 0.12;
        u.bullets = []; u.beams = [];
        u.soulX = u.tgt.x + u.tgt.w / 2; u.soulY = u.tgt.y + u.tgt.h / 2;
      }
    } else if (u.phase === "win") {
      u.bossA = Math.max(0, u.bossA - dt * 0.55);
    } else if (u.phase === "shatter") {
      u.stateT -= dt;
      if (u.stateT <= 0) {
        u.phase = "go_video";
        playExeGoVideo(() => { if (mode === "exe_ut" && exeUT) exeUT.phase = "gameover"; });
      }
    } else if (u.phase === "go_video") {
      return;
    } else if (u.phase === "dodge") {
      u.patT -= dt; u.spawnT -= dt;
      let dx = (utKeys.has("ArrowRight") || utKeys.has("KeyD") ? 1 : 0) - (utKeys.has("ArrowLeft") || utKeys.has("KeyA") ? 1 : 0);
      let dy = (utKeys.has("ArrowDown") || utKeys.has("KeyS") ? 1 : 0) - (utKeys.has("ArrowUp") || utKeys.has("KeyW") ? 1 : 0);
      const ln = Math.hypot(dx, dy);
      if (ln > 1) { dx /= ln; dy /= ln; }
      u.soulX = Math.max(u.tgt.x + 10, Math.min(u.tgt.x + u.tgt.w - 10, u.soulX + dx * 138 * dt));
      u.soulY = Math.max(u.tgt.y + 10, Math.min(u.tgt.y + u.tgt.h - 10, u.soulY + dy * 138 * dt));
      const p2 = u.bossHp <= 90;
      if (u.spawnT <= 0) {
        if (u.pat === "spikes_wave") {
          u.spawnT = p2 ? 0.58 : 0.72;
          const fromL = Math.random() < 0.5;
          const sx = fromL ? u.tgt.x - 6 : u.tgt.x + u.tgt.w + 6;
          const vx = (p2 ? 148 : 118) * (fromL ? 1 : -1);
          const gapY = u.tgt.y + 24 + Math.random() * (u.tgt.h - 48);
          for (let q = 0; q < 5; q++) {
            const by = u.tgt.y + 14 + q * 21;
            if (Math.abs(by - gapY) > 20) u.bullets.push({ x: sx, y: by, vx, vy: 0, r: 5.5, kind: "bone" });
          }
        } else if (u.pat === "ring_rain") {
          u.spawnT = p2 ? 0.24 : 0.34;
          const rx = u.tgt.x + 14 + Math.random() * (u.tgt.w - 28);
          u.bullets.push({ x: rx, y: u.tgt.y - 8, vx: (u.soulX - rx) * 0.45, vy: p2 ? 138 : 110, r: 5.5, kind: "orb" });
        } else if (u.pat === "x_beams") {
          u.spawnT = p2 ? 0.85 : 1.05;
          const hz = Math.random() < 0.5;
          const pos = hz
            ? Math.max(u.tgt.y + 16, Math.min(u.tgt.y + u.tgt.h - 16, u.soulY))
            : Math.max(u.tgt.x + 16, Math.min(u.tgt.x + u.tgt.w - 16, u.soulX));
          u.beams.push({ horiz: hz, pos, warn: 0.56, life: 0.26 });
          playSfx("exe_teleport", 1.35);
        } else if (u.pat === "spiral_box") {
          u.spawnT = p2 ? 0.62 : 0.80;
          const cx = u.tgt.x + u.tgt.w / 2, cy = u.tgt.y + u.tgt.h / 2;
          const cnt = p2 ? 8 : 6;
          for (let q = 0; q < cnt; q++) {
            const ang = u.t * 1.9 + q * ((Math.PI * 2) / cnt);
            const sx = cx + Math.cos(ang) * 112, sy = cy + Math.sin(ang) * 76;
            const dl = Math.hypot(cx - sx, cy - sy) || 1;
            const spd = p2 ? 102 : 84;
            u.bullets.push({ x: sx, y: sy, vx: ((cx - sx) / dl) * spd, vy: ((cy - sy) / dl) * spd, r: 5.5, kind: "orb" });
          }
        } else {
          u.spawnT = p2 ? 0.68 : 0.85;
          const ang = (Math.random() - 0.5) * 1.2;
          for (const side of [-1, 1]) {
            const sx = side > 0 ? u.tgt.x - 12 : u.tgt.x + u.tgt.w + 12;
            const sy = Math.max(u.tgt.y + 12, Math.min(u.tgt.y + u.tgt.h - 12, u.soulY + Math.sin(ang) * side * 36));
            u.bullets.push({ x: sx, y: sy, vx: side * (p2 ? 175 : 142), vy: 0, r: 6, kind: "slash" });
          }
          playSfx("exe_teleport", 1.15);
        }
      }
      for (let i = u.bullets.length - 1; i >= 0; i--) {
        const b = u.bullets[i]; b.x += b.vx * dt; b.y += b.vy * dt;
        if (b.x < u.tgt.x - 140 || b.x > u.tgt.x + u.tgt.w + 140 || b.y < u.tgt.y - 140 || b.y > u.tgt.y + u.tgt.h + 140) u.bullets.splice(i, 1);
        else if (Math.hypot(b.x - u.soulX, b.y - u.soulY) < b.r + 4.5) { utHurtSoul(p2 ? 12 : 10); u.bullets.splice(i, 1); }
      }
      for (let i = u.beams.length - 1; i >= 0; i--) {
        const bm = u.beams[i];
        if (bm.warn > 0) {
          bm.warn -= dt;
          if (bm.warn <= 0) { playSfx("lightning", 1.25); u.shakeT = Math.max(u.shakeT, 0.16); }
        } else {
          bm.life -= dt;
          const hit = bm.horiz ? Math.abs(u.soulY - bm.pos) < 10 : Math.abs(u.soulX - bm.pos) < 10;
          if (hit) utHurtSoul(p2 ? 15 : 12);
          if (bm.life <= 0) u.beams.splice(i, 1);
        }
      }
      if (u.patT <= 0 && u.phase === "dodge") {
        u.bullets = []; u.beams = []; u.atkDebuff = false; u.turnI += 1;
        u.tgt = { ...UT_MENU_BOX }; u.phase = "menu";
        u.msgText = p2 ? "* SONIC.EXE ухмыляется в темноте." : "* Твой ход! Что будешь делать?";
      }
    }
  }

  function drawUTHeart(x, y, sz, col) {
    ctx.fillStyle = col;
    ctx.beginPath();
    ctx.moveTo(x, y + sz * 0.95);
    ctx.lineTo(x - sz * 0.95, y);
    ctx.lineTo(x - sz * 0.95, y - sz * 0.55);
    ctx.lineTo(x - sz * 0.45, y - sz * 0.95);
    ctx.lineTo(x, y - sz * 0.45);
    ctx.lineTo(x + sz * 0.45, y - sz * 0.95);
    ctx.lineTo(x + sz * 0.95, y - sz * 0.55);
    ctx.lineTo(x + sz * 0.95, y);
    ctx.closePath();
    ctx.fill();
  }

  function renderExeUT() {
    const u = exeUT; if (!u) return;
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.imageSmoothingEnabled = false;
    ctx.fillStyle = "#000000";
    ctx.fillRect(0, 0, VIEW_W, VIEW_H);
    ctx.save();
    const sx = u.shakeT > 0 ? (Math.random() - 0.5) * 14 : 0;
    const sy = u.shakeT > 0 ? (Math.random() - 0.5) * 10 : 0;
    ctx.translate(sx, sy);
    ctx.scale(2, 2);
    const p2 = u.bossHp <= 90;
    if (p2 && u.phase !== "win") {
      ctx.fillStyle = "rgba(140, 6, 26, 0.24)";
      ctx.beginPath(); ctx.arc(288, 68, 82 + Math.sin(u.t * 6) * 6, 0, Math.PI * 2); ctx.fill();
    }
    if (u.bossA > 0.02 && u.phase !== "shatter" && u.phase !== "gameover") {
      let sname = `exe_idle_${Math.floor(u.t * 5) % 2}`;
      if (u.hitFlash > 0 || u.phase === "win") sname = `exe_twitch_${Math.floor(u.t * 18) % 3}`;
      else if (u.phase === "enemy_talk" || u.phase === "dodge") sname = p2 ? `exe_grin_${Math.floor(u.t * 9) % 2}` : `exe_laugh_${Math.floor(u.t * 8) % 2}`;
      else if (u.atkDebuff) sname = "exe_taunt_0";
      const im = imgs[sname];
      if (im) {
        const sc = 1.55, dw = im.width * sc, dh = im.height * sc;
        const bob = Math.sin(u.t * (p2 ? 7 : 3.2)) * 3;
        const jx = u.hitFlash > 0 ? Math.sin(u.t * 55) * 4 : 0;
        ctx.save(); ctx.globalAlpha = u.bossA;
        if (u.hitFlash > 0) ctx.filter = "brightness(2.2) sepia(1) hue-rotate(-40deg) saturate(4)";
        ctx.drawImage(im, 288 - dw / 2 + jx, 70 - dh / 2 + bob, dw, dh);
        ctx.restore();
      }
    }
    if (u.bossBarT > 0) {
      ctx.fillStyle = "#38383d"; ctx.fillRect(218, 12, 140, 10);
      ctx.fillStyle = "#2ef53d"; ctx.fillRect(218, 12, 140 * Math.max(0, u.bossHp / UT_BOSS_MAX_HP), 10);
      ctx.strokeStyle = "#ffffff"; ctx.lineWidth = 1.5; ctx.strokeRect(218, 12, 140, 10);
    }
    if (u.phase === "slash") {
      const p = 1 - Math.max(0, Math.min(1, u.slashT / 0.58));
      ctx.strokeStyle = `rgba(255, 242, 242, ${1 - p * 0.5})`; ctx.lineWidth = 4;
      ctx.beginPath(); ctx.moveTo(246, 36); ctx.lineTo(246 + 84 * p, 36 + 68 * p); ctx.stroke();
    }
    if (u.dmgT > 0 && u.dmgText) {
      const dy = 44 - (0.95 - u.dmgT) * 28;
      ctx.font = "bold 20px monospace"; ctx.textAlign = "center";
      ctx.fillStyle = u.dmgCrit ? "#ffe63d" : (u.dmgText === "МИМО" ? "#bfc7d9" : "#ff3342");
      ctx.fillText(u.dmgText, 288, dy);
    }
    if (u.speech && u.phase === "enemy_talk") {
      ctx.fillStyle = "#ffffff"; ctx.fillRect(354, 34, 148, 36);
      ctx.beginPath(); ctx.moveTo(354, 48); ctx.lineTo(342, 54); ctx.lineTo(354, 60); ctx.closePath(); ctx.fill();
      ctx.fillStyle = "#000000"; ctx.font = "bold 12px monospace"; ctx.textAlign = "center";
      ctx.fillText(u.speech, 428, 56);
    }
    if (u.phase !== "shatter" && u.phase !== "gameover") {
      ctx.fillStyle = "#000000"; ctx.fillRect(u.box.x, u.box.y, u.box.w, u.box.h);
      ctx.strokeStyle = "#ffffff"; ctx.lineWidth = 3; ctx.strokeRect(u.box.x, u.box.y, u.box.w, u.box.h);
    }
    const sc = utSoulColor();
    ctx.textAlign = "left";
    if (["menu", "msg", "enemy_talk", "win"].includes(u.phase)) {
      ctx.fillStyle = "#ffffff"; ctx.font = "bold 14px monospace";
      u.msgText.split("\n").forEach((ln, idx) => ctx.fillText(ln, u.box.x + 16, u.box.y + 34 + idx * 24));
    } else if (["sub_act", "sub_item", "sub_mercy"].includes(u.phase)) {
      const items = u.phase === "sub_act"
        ? ["* ОСМОТР", `* НАСМЕШКА (${u.tauntCount}/3)`, "* ПОЗВАТЬ ЗЕЙКА"]
        : (u.phase === "sub_item"
          ? [`* Апельсин (+36 ОЗ) ×${u.orangeLeft}`, `* Золотой сок (+70 ОЗ) ×${u.juiceLeft}`, `* Сломанное кольцо (+14 АТК) ×${u.ringLeft}`]
          : ["* ПОЩАДИТЬ", "* ПОБЕГ"]);
      ctx.font = "bold 14px monospace";
      items.forEach((lbl, i) => {
        const yy = 162 + i * 30;
        if (u.subIdx === i) drawUTHeart(82, yy - 5, 5.5, sc);
        ctx.fillStyle = (u.phase === "sub_mercy" && i === 0 && u.mercyReady) ? "#ffeb40" : (u.subIdx === i ? "#ffff59" : "#ffffff");
        ctx.fillText(lbl, 96, yy);
      });
    } else if (u.phase === "fight_bar") {
      const gx = u.box.x, gy = u.box.y;
      ctx.fillStyle = "#14141a"; ctx.fillRect(gx + 16, gy + 16, 432, 80);
      ctx.fillStyle = "rgba(242, 89, 76, 0.35)"; ctx.fillRect(gx + 16, gy + 16, 432, 80);
      ctx.fillStyle = "rgba(255, 217, 64, 0.42)"; ctx.fillRect(gx + 132, gy + 16, 200, 80);
      ctx.fillStyle = "rgba(62, 255, 92, 0.72)"; ctx.fillRect(gx + 210, gy + 16, 44, 80);
      ctx.fillStyle = "#ffffff"; ctx.fillRect(gx + u.barX - 3, gy + 12, 6, 88);
      ctx.font = "bold 11px monospace"; ctx.textAlign = "center"; ctx.fillStyle = "rgba(255, 230, 128, 0.85)";
      ctx.fillText("НАЖМИ Z / ENTER / ПРОБЕЛ!", gx + 232, gy + 106);
    } else if (u.phase === "dodge") {
      for (const bm of u.beams) {
        if (bm.horiz) {
          if (bm.warn > 0) { ctx.strokeStyle = "rgba(255,217,64,0.75)"; ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(u.box.x, bm.pos); ctx.lineTo(u.box.x + u.box.w, bm.pos); ctx.stroke(); }
          else { ctx.fillStyle = "rgba(255,36,61,0.72)"; ctx.fillRect(u.box.x, bm.pos - 8, u.box.w, 16); ctx.fillStyle = "#fff"; ctx.fillRect(u.box.x, bm.pos - 4, u.box.w, 8); }
        } else {
          if (bm.warn > 0) { ctx.strokeStyle = "rgba(255,217,64,0.75)"; ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(bm.pos, u.box.y); ctx.lineTo(bm.pos, u.box.y + u.box.h); ctx.stroke(); }
          else { ctx.fillStyle = "rgba(255,36,61,0.72)"; ctx.fillRect(bm.pos - 8, u.box.y, 16, u.box.h); ctx.fillStyle = "#fff"; ctx.fillRect(bm.pos - 4, u.box.y, 8, u.box.h); }
        }
      }
      ctx.save(); ctx.beginPath(); ctx.rect(u.box.x, u.box.y, u.box.w, u.box.h); ctx.clip();
      for (const b of u.bullets) {
        if (b.kind === "bone") { ctx.fillStyle = "#ffffff"; ctx.fillRect(b.x - 4, b.y - 7, 8, 14); }
        else if (b.kind === "slash") {
          ctx.strokeStyle = "#ff2e47"; ctx.lineWidth = 3; ctx.beginPath(); ctx.moveTo(b.x - 8, b.y - 8); ctx.lineTo(b.x + 8, b.y + 8); ctx.stroke();
          ctx.strokeStyle = "#ffe6e6"; ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(b.x + 8, b.y - 8); ctx.lineTo(b.x - 8, b.y + 8); ctx.stroke();
        } else {
          ctx.fillStyle = "#ff2e47"; ctx.beginPath(); ctx.arc(b.x, b.y, b.r, 0, Math.PI * 2); ctx.fill();
          ctx.fillStyle = "#ffffff"; ctx.beginPath(); ctx.arc(b.x, b.y, b.r * 0.45, 0, Math.PI * 2); ctx.fill();
        }
      }
      ctx.restore();
      if (u.invT <= 0 || Math.floor(u.t * 20) % 2 === 0) drawUTHeart(u.soulX, u.soulY, 6, sc);
    }
    for (const sh of u.shards) {
      ctx.save(); ctx.globalAlpha = Math.max(0, Math.min(1, sh.life));
      ctx.fillStyle = sh.col; ctx.fillRect(sh.x - 2, sh.y - 2, 4, 4); ctx.restore();
    }
    if (u.phase === "win" || u.phase === "gameover") {
      ctx.textAlign = "center";
      if (u.phase === "gameover") {
        ctx.fillStyle = "#ffffff"; ctx.font = "bold 22px monospace"; ctx.fillText("НЕ СДАВАЙСЯ, СМЕРТНЫЙ!", 288, 134);
        ctx.fillStyle = "#ffd959"; ctx.font = "bold 14px monospace"; ctx.fillText("Сохрани решимость...", 288, 162);
      }
      for (const [bx, lbl] of [[160, "ЗАНОВО"], [296, "В DEV ROOM"]]) {
        ctx.fillStyle = "#000000"; ctx.fillRect(bx, 198, 120, 30);
        ctx.strokeStyle = "#ffdb47"; ctx.lineWidth = 2; ctx.strokeRect(bx, 198, 120, 30);
        ctx.fillStyle = "#ffe659"; ctx.font = "bold 13px monospace"; ctx.fillText(lbl, bx + 60, 218);
      }
    }
    // Bottom RPG HUD
    ctx.textAlign = "left"; ctx.fillStyle = "#ffffff"; ctx.font = "bold 13px monospace";
    ctx.fillText("ГЕРОЙ  УР 19", 56, 270);
    ctx.fillText("ОЗ", 218, 270);
    ctx.fillStyle = "#bf1424"; ctx.fillRect(246, 258, 92, 13);
    ctx.fillStyle = "#ffeb24"; ctx.fillRect(246, 258, 92 * Math.max(0, u.playerHp / UT_PLAYER_MAX_HP), 13);
    ctx.fillStyle = "#ffffff"; ctx.fillText(`${u.playerHp} / ${UT_PLAYER_MAX_HP}`, 346, 270);
    if (p2) { ctx.textAlign = "right"; ctx.fillStyle = "#ff3d4c"; ctx.font = "bold 12px monospace"; ctx.fillText("ФАЗА 2", 520, 270); }
    for (let i = 0; i < 4; i++) {
      const sel = u.menuIdx === i && ["menu", "sub_act", "sub_item", "sub_mercy"].includes(u.phase);
      const col = sel ? "#ffeb3d" : "#ff8f1f";
      const bx = UT_BTN_XS[i];
      ctx.fillStyle = "#000000"; ctx.fillRect(bx, UT_BTN_Y, UT_BTN_W, UT_BTN_H);
      ctx.strokeStyle = col; ctx.lineWidth = 2.5; ctx.strokeRect(bx, UT_BTN_Y, UT_BTN_W, UT_BTN_H);
      if (sel) drawUTHeart(bx + 14, UT_BTN_Y + 16, 5, sc);
      ctx.fillStyle = col; ctx.font = "bold 12px monospace"; ctx.textAlign = "center";
      ctx.fillText(UT_BTN_LABELS[i], bx + (sel ? 6 : 0) + UT_BTN_W / 2, UT_BTN_Y + 21);
    }
    ctx.restore();
  }

  // ================= GUNSAW ROSTER (14 species + Albino) & TEST LEVEL =================
  const GUNSAW_ORDER = [
    "experiment", "albino", "orange", "milky", "leapy",
    "chompy", "roza", "voyager", "baron", "chik",
    "crystal", "velvet", "icke", "shelly", "dune",
  ];
  const GUNSAW_SPECIES = {
    experiment: { name: "Experiment", role: "Basic", ability: "Burst Pistol", notice: 150, atkRange: 175, atkCd: 1.9, color: "#ffcd91", hp: 2, speed: 46, chase: 70, trait: "normal",
      alert: ["Чёрт... опять меня вперёд.", "Руки трясутся... тихо, дыши.", "Кто здесь? Отзовитесь!"],
      spot: ["Не подходи! Я выстрелю!", "Стой там! Отвали от меня!", "Чёрт, держи дистанцию!"],
      reload: ["Заклинило! Чёрт, давай же!", "Патроны... где обойма?!"],
      death: ["Не... не надо... я не хочу...", "Мам... холодно..."] },
    albino: { name: "Albino", role: "Rare · Notice+", ability: "Aimed Shot", notice: 210, atkRange: 210, atkCd: 2.3, color: "#f7f0e0", hp: 2, speed: 34, chase: 54, trait: "slow",
      alert: ["Держусь в тени. Так проще.", "Свет слишком яркий... глаза слезятся."],
      spot: ["Не приближайся.", "Выдох... плавный спуск."],
      reload: ["Затвор заклинил... тихо.", "Пальцы ледяные, обойма не лезет."],
      death: ["Хватит... я больше не могу...", "Дышать... нечем..."] },
    orange: { name: "Orange", role: "Durable", ability: "Heavy Double", notice: 170, atkRange: 165, atkCd: 2.3, color: "#e8cea3", hp: 4, speed: 38, chase: 58, trait: "tank",
      alert: ["Тихо, ребята... я впереди.", "Дробовик готов. Прикрою всех."],
      spot: ["Назад! Не тронь их!", "Берегись — стреляю!", "Прости, но я не дам пройти!"],
      reload: ["Ой... пальцы не слушаются с патроном.", "Неуклюжие лапы... давай, заходи!"],
      death: ["Бегите... я не... удержу...", "Грудь... горит... дышать трудно..."] },
    milky: { name: "Milky", role: "Tactical · Regen", ability: "3-Round Burst", notice: 180, atkRange: 195, atkCd: 2.4, color: "#dbdbdb", hp: 2, speed: 54, chase: 80, trait: "regen",
      alert: ["Контакт подтверждён. Оценка угроз.", "Пульс стабильный. Начинаю."],
      spot: ["Открываю огонь.", "Два в корпус. Контрольный.", "Не двигайся — быстрее кончится."],
      reload: ["Перезарядка. Две секунды.", "Ствол перегревается."],
      death: ["Пульс... падает... не сходится...", "Я не... рассчитал... этот удар..."] },
    leapy: { name: "Leapy", role: "Sprinter · Leap", ability: "Jump-Shot", notice: 165, atkRange: 175, atkCd: 1.8, color: "#dee269", hp: 2, speed: 64, chase: 92, trait: "leap",
      alert: ["Опа! Наконец-то движуха!", "Посмотрим, успеешь ли за мной!"],
      spot: ["Эй, не зевай!", "Слишком медленный!", "Лови на бегу!"],
      reload: ["Задыхаюсь... дай секунду!", "Фух... патронов почти ноль."],
      death: ["Эй... погоди... не заживает!", "Чёрт... ноги... не слушаются!"] },
    chompy: { name: "Chompy", role: "Aquatic", ability: "Bubble + Lunge", notice: 160, atkRange: 165, atkCd: 2.1, color: "#828fdb", hp: 3, speed: 42, chase: 68, trait: "aquatic",
      alert: ["Зачем снова драться... нельзя договориться?", "Сухо тут. Дышать тяжело."],
      spot: ["Не подходи! Прошу!", "Я не хочу, но ты вынуждаешь!", "Остановись — я выстрелю!"],
      reload: ["Воздух сухой... горло горит.", "Тяжело дышать... перезаряжаю."],
      death: ["Воды... просто... не могу дышать...", "Зачем... я же не хотел..."] },
    roza: { name: "Roza", role: "Frost", ability: "Cryo Bullet", notice: 175, atkRange: 190, atkCd: 2.0, color: "#b3f8ff", hp: 2, speed: 50, chase: 74, trait: "frost",
      alert: ["Холодно... и тихо бы...", "П-пожалуйста, не шумите..."],
      spot: ["НЕ ПОДХОДИ! Я стреляю!", "Отвали! Мне страшно!", "Назад! Убирайся!"],
      reload: ["Пальцы замёрзли... обойма не лезет!", "Задыхаюсь... дай передышку!"],
      death: ["Н-нет... я прошу... хватит...", "Мне страшно... темно..."] },
    voyager: { name: "Voyager", role: "Cloak · Agile", ability: "Cloak Ambush", notice: 190, atkRange: 185, atkCd: 2.4, color: "#b85994", hp: 2, speed: 58, chase: 88, trait: "cloak",
      alert: ["...", "Тишина. Выхожу на след."],
      spot: ["Не двигайся.", "Твой след слишком громкий."],
      reload: ["Плащ сбоит при движении.", "Перезарядка в тени."],
      death: ["Хороший... удар. Признаю.", "Камуфляж... не спас..."] },
    baron: { name: "Baron", role: "Heavy Tank", ability: "Royal Fan + Kick", notice: 225, atkRange: 200, atkCd: 2.5, color: "#db4038", hp: 5, speed: 32, chase: 50, trait: "tank",
      alert: ["Тихо всем. Встаньте за меня.", "Держать строй. Не поддаваться панике."],
      spot: ["Прикрою. Отходите!", "Остановись. Так будет лучше.", "Не дам тебе пройти к ним."],
      reload: ["Перезаряжаю. Прикройте фланг.", "Ствол раскалён до предела."],
      death: ["Отходите... я... держу...", "Это... конец пути. Берегите себя."] },
    chik: { name: "Chik", role: "Glide · Air", ability: "Hover Twin-Burst", notice: 175, atkRange: 185, atkCd: 2.1, color: "#ce5899", hp: 2, speed: 58, chase: 82, trait: "glide",
      alert: ["Тц... опять грязь и кровь.", "Только бы не зацепили крылья!"],
      spot: ["Держись от крыльев подальше!", "На, жри!", "Убирайся с моей линии!"],
      reload: ["Крылья гудят... устала!", "Перезарядка — не смотри сюда!"],
      death: ["Крыло... сломано... я падаю!", "Нет! Не трогай... больно!"] },
    crystal: { name: "Crystal", role: "Grappler", ability: "Sticky Tongue", notice: 170, atkRange: 145, atkCd: 2.4, color: "#66ff89", hp: 3, speed: 46, chase: 70, trait: "grappler",
      alert: ["Не подходи — я не отступлю.", "Кристаллы гремят... пусть слышит."],
      spot: ["Не убежишь!", "Поймаю — пожалеешь!", "Иди сюда, трус!"],
      reload: ["Язык аж ноет... перезарядка!", "Когти мешают сменить обойму!"],
      death: ["Упрямая... до конца... чёрт...", "Ребята... уходите... отсюда!"] },
    velvet: { name: "Velvet", role: "Arthropod · Web", ability: "Cobweb Trap", notice: 195, atkRange: 190, atkCd: 2.6, color: "#ff3838", hp: 3, speed: 48, chase: 76, trait: "regen",
      alert: ["Тише... я уже слышу твой пульс.", "Свежая кровь. Давно не было."],
      spot: ["Попался.", "Не дёргайся — так больнее.", "Шшш... иди ко мне."],
      reload: ["Нить высохла... пауза.", "Дольше, чем обычно."],
      death: ["Т-ты... пробил... невозможно...", "Даже... не успела... увернуться..."] },
    icke: { name: "Icke", role: "Rage · Jumper", ability: "Rage Kick", notice: 180, atkRange: 160, atkCd: 1.65, color: "#d18587", hp: 3, speed: 58, chase: 94, trait: "rage",
      alert: ["Чё встал? Погнали!", "Разминай кулаки — ща будет жарко!"],
      spot: ["На, сука!", "Жри с правой!", "Ноги переломаю!"],
      reload: ["Дыхалка садится... перезарядка!", "Фух, аж в глазах рябит!"],
      death: ["Ах... чёрт... ноги подкосились...", "Блин... не думал, что так больно..."] },
    shelly: { name: "Shelly", role: "Armored · Tank", ability: "Gamma Pulse", notice: 175, atkRange: 180, atkCd: 2.6, color: "#bcff00", hp: 5, speed: 26, chase: 42, trait: "armor",
      alert: ["*тяжёлый шаг, панцирь сомкнут*", "*тусклое свечение в темноте*"],
      spot: ["*короткий резкий взмах клешнёй*", "*жёсткий удар панцирем вперёд*"],
      reload: ["*тяжёлое дыхание сквозь пластины*", "*панцирь горячий и весь в трещинах*"],
      death: ["*медленно опускает клешни*", "*панцирь треснул — свечение гаснет*"] },
    dune: { name: "Dune", role: "Hunter · Regen", ability: "Hunter Pounce", notice: 210, atkRange: 180, atkCd: 1.95, color: "#c78f8f", hp: 3, speed: 56, chase: 86, trait: "regen",
      alert: ["Дюн... слы-шит... за-пах...", "Кровь... све-жа-я..."],
      spot: ["ДЮН... ДО-СТАНЕТ!", "Ку-сать... рвать!", "Не... убе-гай!"],
      reload: ["Тя-же-ло... ды-шу...", "Ла-пы... ус-та-ли..."],
      death: ["Гор-ло... го-рит...", "Дюн... не мо-жет... встать..."] },
  };
  function getGunsawSpec(id) {
    return GUNSAW_SPECIES[id] || GUNSAW_SPECIES.experiment;
  }
  function gunsawSay(e, cat, dur = 2.6) {
    const spec = getGunsawSpec(e.species);
    const arr = spec[cat];
    if (!arr || !arr.length) return;
    e.quoteText = arr[Math.floor(Math.random() * arr.length)];
    e.quoteTimer = dur;
  }
  function drawGunsawBubble(x, y, text, color, alpha = 1) {
    ctx.save();
    ctx.globalAlpha = Math.max(0, Math.min(1, alpha));
    ctx.font = "bold 8px monospace";
    const line = `"${text}"`;
    const tw = Math.min(148, ctx.measureText(line).width + 10);
    const bx = Math.round(x - tw / 2);
    const by = Math.round(y - 14);
    ctx.fillStyle = "rgba(8,8,16,0.88)";
    ctx.fillRect(bx, by, tw, 13);
    ctx.strokeStyle = color;
    ctx.lineWidth = 1;
    ctx.strokeRect(bx + 0.5, by + 0.5, tw - 1, 12);
    ctx.fillStyle = color;
    ctx.textAlign = "center";
    ctx.fillText(line, Math.round(x), by + 9.5, tw - 6);
    ctx.restore();
  }

  function gunsawSpawnProj(e, vx, vy, kind, col, r = 3.2, grav = 0, demo = false) {
    if (!e.projectiles) e.projectiles = [];
    e.projectiles.push({
      x: e.x + e.dir * 16,
      y: e.y - 6,
      vx, vy,
      life: demo ? 1.35 : 2.3,
      kind, col, r, grav,
    });
  }
  function gunsawTriggerAttack(e, isDemo = false) {
    const sp = getGunsawSpec(e.species);
    e.animState = "attack";
    e.attackTimer = 0.42;
    e.attackCd = sp.atkCd * (e.rageActive ? 0.68 : 1.0);
    const d = e.dir || 1;
    switch (e.species) {
      case "experiment": gunsawSpawnProj(e, d * 185, 0, "bullet", sp.color, 3, 0, isDemo); break;
      case "albino": gunsawSpawnProj(e, d * 245, 0, "bullet", "#fff5d8", 3, 0, isDemo); break;
      case "orange":
        gunsawSpawnProj(e, d * 135, -24, "heavy", "#ffb85c", 5, 0, isDemo);
        gunsawSpawnProj(e, d * 135, 22, "heavy", "#ffb85c", 5, 0, isDemo);
        break;
      case "milky": e.burstLeft = 3; e.burstT = 0; break;
      case "leapy":
        if (isDemo || e.y >= (e.baseY || 272) - 20) e.vy = -255;
        gunsawSpawnProj(e, d * 175, 58, "bullet", sp.color, 3.2, 0, isDemo);
        break;
      case "chompy":
        gunsawSpawnProj(e, d * 130, -145, "bubble", "#8cc7ff", 4.6, 360, isDemo);
        if (!isDemo) e.x += d * 12;
        break;
      case "roza": gunsawSpawnProj(e, d * 175, 0, "frost", "#94f5ff", 4.2, 0, isDemo); break;
      case "voyager":
        e.cloakDashT = 0.5;
        gunsawSpawnProj(e, d * 215, 0, "shadow", "#e65ce0", 4.2, 0, isDemo);
        if (!isDemo && e.minX !== undefined) e.x = Math.max(e.minX + 8, Math.min(e.maxX - 8, e.x + d * 38));
        break;
      case "baron":
        gunsawSpawnProj(e, d * 155, -48, "heavy", "#ffd147", 4, 0, isDemo);
        gunsawSpawnProj(e, d * 175, 0, "heavy", "#ff5242", 4.5, 0, isDemo);
        gunsawSpawnProj(e, d * 155, 48, "heavy", "#ffd147", 4, 0, isDemo);
        break;
      case "chik":
        e.vy = -215;
        gunsawSpawnProj(e, d * 175, 20, "bullet", sp.color, 3, 0, isDemo);
        gunsawSpawnProj(e, d * 155, 62, "bullet", sp.color, 3, 0, isDemo);
        break;
      case "crystal": e.tongueT = 0.48; e.tongueLen = 0; break;
      case "velvet": gunsawSpawnProj(e, d * 150, -65, "web", "#f2f7ff", 5.5, 220, isDemo); break;
      case "icke":
        e.vy = -245;
        gunsawSpawnProj(e, d * (e.rageActive ? 225 : 190), 0, "kick", "#ff755c", 4.8, 0, isDemo);
        break;
      case "shelly": gunsawSpawnProj(e, d * 120, -170, "acid", "#bcff00", 5.2, 420, isDemo); break;
      case "dune":
        e.vy = -205;
        e.burstLeft = 2; e.burstT = 0;
        break;
      default: gunsawSpawnProj(e, d * 185, 0, "bullet", sp.color, 3, 0, isDemo);
    }
    if (!isDemo && Math.random() < 0.55 && e.quoteCd <= 0) {
      gunsawSay(e, "spot", 2.0);
      e.quoteCd = 3.2;
    }
  }
  function updateGunsawEntityLogic(e, dt, hero, isDemo) {
    const sp = getGunsawSpec(e.species);
    if (e.quoteTimer > 0) e.quoteTimer = Math.max(0, e.quoteTimer - dt);
    if (e.quoteCd > 0) e.quoteCd = Math.max(0, e.quoteCd - dt);
    if (e.cloakDashT > 0) e.cloakDashT = Math.max(0, e.cloakDashT - dt);
    if (e.trait === "regen" && e.hp < e.maxHp) {
      e.regenT = (e.regenT || 0) + dt;
      if (e.regenT > 5) { e.regenT = 0; e.hp = Math.min(e.maxHp, e.hp + 1); }
    }
    // Burst queue (Milky 3-round / Dune 2-round)
    if (e.burstLeft > 0) {
      e.burstT -= dt;
      if (e.burstT <= 0) {
        e.burstLeft -= 1;
        e.burstT = 0.14;
        gunsawSpawnProj(e, (e.dir || 1) * 205, 0, "bullet", sp.color, 3, 0, isDemo);
      }
    }
    // Crystal extendable sticky tongue
    if (e.tongueT > 0) {
      e.tongueT -= dt;
      const prog = 1 - Math.abs(e.tongueT / 0.24 - 1);
      e.tongueLen = Math.max(0, Math.min(1, prog)) * 116;
      if (!isDemo && hero && e.tongueLen > 28) {
        const tx = e.x + e.dir * e.tongueLen;
        if (Math.hypot(tx - hero.x, (e.y - 6) - hero.y) < 18) {
          hero.vx = -e.dir * 240;
          hero.vy = -135;
          e.tongueT = 0;
        }
      }
    } else {
      e.tongueLen = 0;
    }
    // Update projectiles
    if (!e.projectiles) e.projectiles = [];
    for (let i = e.projectiles.length - 1; i >= 0; i--) {
      const pr = e.projectiles[i];
      pr.life -= dt;
      pr.vy += pr.grav * dt;
      pr.x += pr.vx * dt;
      pr.y += pr.vy * dt;
      if (pr.life <= 0) {
        if (pr.kind === "acid") {
          for (const sx of [-58, 58]) {
            e.projectiles.push({ x: pr.x, y: pr.y, vx: sx, vy: -110, life: 0.65, kind: "acid_mini", col: pr.col, r: 2.6, grav: 360 });
          }
        }
        e.projectiles.splice(i, 1);
        continue;
      }
      if (!isDemo && hero && !state.dying && Math.hypot(pr.x - hero.x, pr.y - hero.y) < pr.r + 10) {
        if (pr.kind === "frost" || pr.kind === "web") hero.vx *= 0.35;
        damagePlayer(pr.x, -185, "enemy");
        e.projectiles.splice(i, 1);
      }
    }
    // Animation state transitions
    if (e.forcedState) {
      e.animState = e.forcedState;
      if (e.forcedState === "attack") {
        e.attackCd -= dt;
        if (e.attackCd <= 0) { gunsawTriggerAttack(e, true); e.attackCd = 1.35; }
      }
      return;
    }
    if (e.attackTimer > 0) { e.attackTimer -= dt; e.animState = "attack"; return; }
    if (e.alertTimer > 0) { e.alertTimer -= dt; e.animState = "alert"; return; }
    if (!hero) { e.animState = "idle"; return; }
    const dx = hero.x - e.x;
    const dy = Math.abs(hero.y - e.y);
    const dist = Math.abs(dx);
    if (isDemo) {
      e.dir = dx >= 0 ? 1 : -1;
      e.attackCd -= dt;
      if (dist < 96 && e.attackCd <= 0) {
        gunsawTriggerAttack(e, true);
      } else if (dist < 130 && !e.alertSeen) {
        e.alertSeen = true; e.alertTimer = 0.65; e.animState = "alert"; gunsawSay(e, "alert", 2.2);
      } else if (dist >= 165) {
        e.alertSeen = false; e.animState = "idle";
      } else {
        e.animState = (animTime % 4) > 1.8 ? "move" : "idle";
      }
    } else {
      if (dist < sp.notice && dy < 72) {
        e.dir = dx >= 0 ? 1 : -1;
        if (!e.alertSeen) {
          e.alertSeen = true; e.alertTimer = 0.42; e.animState = "alert"; gunsawSay(e, "alert", 2.0); return;
        }
        e.attackCd -= dt;
        if (dist < sp.atkRange && dy < 68 && e.attackCd <= 0) {
          gunsawTriggerAttack(e, false);
        } else {
          e.animState = "move";
        }
      } else {
        if (dist > sp.notice + 50) e.alertSeen = false;
        e.animState = "move";
      }
    }
  }
  function drawGunsawFX(e) {
    if (e.tongueLen > 2) {
      const ex = e.x + (e.dir || 1) * e.tongueLen;
      ctx.save();
      ctx.strokeStyle = "#ff6bb8"; ctx.lineWidth = 4;
      ctx.beginPath(); ctx.moveTo(e.x + (e.dir || 1) * 8, e.y - 6); ctx.lineTo(ex, e.y - 6); ctx.stroke();
      ctx.fillStyle = "#ffb8dc";
      ctx.beginPath(); ctx.arc(ex, e.y - 6, 4.5, 0, Math.PI * 2); ctx.fill();
      ctx.restore();
    }
    if (!e.projectiles) return;
    for (const pr of e.projectiles) {
      ctx.save();
      if (pr.kind === "web") {
        ctx.fillStyle = "rgba(242,247,255,0.35)";
        ctx.beginPath(); ctx.arc(pr.x, pr.y, pr.r, 0, Math.PI * 2); ctx.fill();
        ctx.strokeStyle = pr.col; ctx.lineWidth = 1.2;
        ctx.beginPath();
        ctx.moveTo(pr.x - pr.r, pr.y - pr.r); ctx.lineTo(pr.x + pr.r, pr.y + pr.r);
        ctx.moveTo(pr.x + pr.r, pr.y - pr.r); ctx.lineTo(pr.x - pr.r, pr.y + pr.r);
        ctx.stroke();
      } else if (pr.kind === "frost") {
        ctx.fillStyle = "rgba(115,230,255,0.35)";
        ctx.beginPath(); ctx.arc(pr.x, pr.y, pr.r + 1.5, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = pr.col; ctx.fillRect(pr.x - pr.r, pr.y - pr.r, pr.r * 2, pr.r * 2);
      } else if (pr.kind === "bubble") {
        ctx.fillStyle = "rgba(140,199,255,0.38)";
        ctx.beginPath(); ctx.arc(pr.x, pr.y, pr.r, 0, Math.PI * 2); ctx.fill();
        ctx.strokeStyle = "#fff"; ctx.lineWidth = 1.2; ctx.stroke();
      } else {
        ctx.fillStyle = pr.col; ctx.globalAlpha = 0.3;
        ctx.beginPath(); ctx.arc(pr.x, pr.y, pr.r + 1.6, 0, Math.PI * 2); ctx.fill();
        ctx.globalAlpha = 1;
        ctx.beginPath(); ctx.arc(pr.x, pr.y, pr.r, 0, Math.PI * 2); ctx.fill();
      }
      ctx.restore();
    }
  }
  function setGunsawTestForcedState(st) {
    if (!gsTest) return;
    gsTest.forcedState = st;
    for (const e of gsTest.enemies) {
      if (e.dead) continue;
      e.forcedState = st;
      if (st === "attack") gunsawTriggerAttack(e, true);
      else if (st === "alert") { e.animState = "alert"; e.alertTimer = 0.7; gunsawSay(e, "alert", 2.4); }
      else if (st === "move") e.animState = "move";
      else if (st === "idle") { e.animState = "idle"; e.projectiles = []; e.tongueT = 0; }
    }
  }

  let gsTest = null;
  function spawnGunsawTestRoster() {
    if (!gsTest) return;
    gsTest.forcedState = "";
    gsTest.enemies = GUNSAW_ORDER.map((id, i) => {
      const sp = getGunsawSpec(id);
      const e = {
        species: id, name: sp.name, role: sp.role, ability: sp.ability,
        color: sp.color, trait: sp.trait,
        x: 112 + i * 108, y: 258, baseY: 272, vy: 0, dir: -1,
        hp: sp.hp, maxHp: sp.hp, dead: false, deadTimer: 0, flash: 0,
        quoteText: "", quoteTimer: 0, quoteCd: 0.4 + (i % 4) * 0.25, quoteStage: 0,
        animState: "idle", forcedState: "", alertTimer: 0, alertSeen: false,
        attackTimer: 0, attackCd: sp.atkCd * (0.4 + Math.random() * 0.5),
        burstLeft: 0, burstT: 0, cloakDashT: 0, tongueT: 0, tongueLen: 0,
        projectiles: [], regenT: 0, rageActive: false,
      };
      gunsawSay(e, "alert", 2.8);
      return e;
    });
  }
  function enterGunsawTest() {
    stopWellDoneVideo();
    mode = "gunsaw_test";
    showOverlay(null);
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    bannerEl.classList.remove("show");
    touchControls.classList.add("playing");
    keys.left = false; keys.right = false; keys.jump = false;
    gsTest = {
      px: 46, py: 256, vx: 0, vy: 0, facing: 1, onGround: true,
      dropkickT: 0, dropkickDir: 1, recoilT: 0, jumpHeld: false, kickQueued: false,
      camX: 0, enemies: [],
      arenaW: 1780, floorY: 272,
    };
    spawnGunsawTestRoster();
    playBgm("level3");
  }
  function updateGunsawTest(dt) {
    const t = gsTest;
    if (!t) return;
    const moveDir = (keys.right ? 1 : 0) - (keys.left ? 1 : 0);
    if (t.recoilT > 0) {
      t.recoilT = Math.max(0, t.recoilT - dt);
    } else if (t.dropkickT > 0) {
      t.recoilT = 0;
      t.dropkickT = Math.max(0, t.dropkickT - dt);
      t.vx = t.dropkickDir * 290;
      t.kickQueued = false;
    } else {
      t.vx = moveDir * 155;
      if (moveDir !== 0) t.facing = moveDir;
      if (t.kickQueued && !t.onGround) {
        t.dropkickT = 0.26;
        t.dropkickDir = t.facing;
        t.vy = -60;
        playSfx("dropkick");
      }
      t.kickQueued = false;
    }
    const wantJump = keys.jump && !t.jumpHeld;
    t.jumpHeld = keys.jump;
    if (wantJump && t.onGround) {
      t.vy = -318;
      t.onGround = false;
      playSfx("jump");
    }
    t.vy += GRAVITY * dt;
    t.px += t.vx * dt;
    t.py += t.vy * dt;
    if (t.px < 20) t.px = 20;
    if (t.px > t.arenaW - 20) t.px = t.arenaW - 20;
    if (t.py >= t.floorY - 17) {
      t.py = t.floorY - 17;
      t.vy = 0;
      t.onGround = true;
    }
    const targetCam = Math.max(0, Math.min(t.arenaW - CAM_W, t.px - CAM_W * 0.42));
    t.camX += (targetCam - t.camX) * Math.min(1, dt * 8);

    for (const e of t.enemies) {
      if (e.quoteTimer > 0) e.quoteTimer = Math.max(0, e.quoteTimer - dt);
      if (e.quoteCd > 0) e.quoteCd = Math.max(0, e.quoteCd - dt);
      if (e.flash > 0) e.flash = Math.max(0, e.flash - dt);
      if (e.dead) {
        e.deadTimer += dt;
        e.vy += GRAVITY * dt;
        e.y += e.vy * dt;
        continue;
      }
      const demoHero = { x: t.px, y: t.py };
      updateGunsawEntityLogic(e, dt, demoHero, true);
      if (e.y < 258 || e.vy < 0) {
        e.vy += GRAVITY * (e.trait === "glide" && e.vy > 0 ? 0.48 : 1.0) * dt;
        e.y += e.vy * dt;
        if (e.y > 258) { e.y = 258; e.vy = 0; }
      }
      // Safe showcase combat (stomp or dropkick!)
      if (Math.abs(t.px - e.x) < 22 && Math.abs(t.py - e.y) < 26) {
        const isKick = t.dropkickT > 0;
        const isStomp = isKick || (t.vy > 10 && t.py < e.y - 4);
        if (isStomp) {
          if (isKick) {
            t.dropkickT = 0;
            t.recoilT = 0.22;
            t.vx = -t.dropkickDir * 190;
            t.vy = -215;
          } else {
            t.vy = -275;
          }
          e.hp -= (isKick && e.trait !== "armor") ? 2 : 1;
          e.flash = 0.25;
          if (e.hp <= 0) {
            e.dead = true;
            e.animState = "death";
            e.projectiles = [];
            e.tongueT = 0;
            e.vy = -175;
            gunsawSay(e, "death", 2.8);
            playSfx("stomp", 1.1);
          } else {
            gunsawSay(e, "reload", 2.0);
            e.quoteCd = 2.4;
            playSfx("stomp", 1.25);
          }
        }
      }
    }
  }
  function renderGunsawTest() {
    const t = gsTest;
    if (!t) return;
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.imageSmoothingEnabled = false;
    ctx.save();
    ctx.scale(VIEW_W / CAM_W, VIEW_H / CAM_H);
    ctx.fillStyle = "#0f121c";
    ctx.fillRect(0, 0, CAM_W, CAM_H);
    ctx.save();
    ctx.translate(-Math.round(t.camX), 0);

    // Subtle test bay grid
    ctx.strokeStyle = "rgba(40,48,74,0.35)";
    ctx.lineWidth = 1;
    for (let x = 0; x < t.arenaW; x += 32) {
      ctx.beginPath(); ctx.moveTo(x + 0.5, 0); ctx.lineTo(x + 0.5, t.floorY); ctx.stroke();
    }
    for (let y = 0; y < t.floorY; y += 32) {
      ctx.beginPath(); ctx.moveTo(0, y + 0.5); ctx.lineTo(t.arenaW, y + 0.5); ctx.stroke();
    }

    // Species stalls
    for (let i = 0; i < t.enemies.length; i++) {
      const e = t.enemies[i];
      ctx.fillStyle = "rgba(255,255,255,0.03)";
      ctx.fillRect(e.x - 46, 86, 92, t.floorY - 86);
      ctx.fillStyle = e.color;
      ctx.fillRect(e.x - 46, 86, 92, 2);
      ctx.font = "bold 9px monospace";
      ctx.textAlign = "center";
      ctx.fillStyle = e.color;
      ctx.fillText(`#${String(i + 1).padStart(2, "0")} ${e.name}`, e.x, 102);
      ctx.font = "7px monospace";
      ctx.fillStyle = "#c4cee8";
      ctx.fillText(`${e.role} · HP ${e.maxHp}`, e.x, 113);
      ctx.font = "6px monospace";
      ctx.fillStyle = "#ffe58a";
      ctx.fillText(`ATK: ${e.ability}`, e.x, 123);
      const stLbl = e.dead ? "DEATH" : (e.animState === "alert" ? "ALERT!" : e.animState.toUpperCase());
      ctx.fillStyle = e.dead ? "#ff6870" : (e.animState === "attack" ? "#ffbe55" : (e.animState === "alert" ? "#8dffab" : "#b8c7ea"));
      ctx.fillText(`[${stLbl}]`, e.x, 134);

      if (e.dead && e.deadTimer > 1.45) continue;
      const alpha = e.dead ? Math.max(0, 1 - Math.max(0, e.deadTimer - 1.0) / 0.45) : 1;
      const st = e.dead ? "death" : (e.animState || "idle");
      const ga = e.trait === "cloak"
        ? alpha * (e.cloakDashT > 0 ? 0.22 : (0.62 + 0.30 * (0.5 + 0.5 * Math.sin(animTime * 2.6))))
        : alpha;
      const im = imgs[`gunsaw_${e.species}_${st}`] || imgs[`gunsaw_${e.species}`];
      const bob = e.dead ? 0 : (st === "move" ? Math.sin(animTime * 11 + i) * 1.4 : (st === "alert" ? -2 : Math.sin(animTime * 4 + i) * 0.6));
      ctx.save();
      if (e.flash > 0) ctx.filter = "brightness(1.7) sepia(0.8) hue-rotate(-40deg)";
      drawSprite(im, e.x, e.y - 1 + bob, e.dir < 0, 1, 1, ga, false);
      ctx.restore();
      drawGunsawFX(e);
      if (!e.dead && e.maxHp > 1) {
        ctx.fillStyle = "rgba(8,6,14,0.85)";
        ctx.fillRect(Math.round(e.x - 13), Math.round(e.y - 25), 26, 4);
        ctx.fillStyle = e.color;
        ctx.fillRect(Math.round(e.x - 12), Math.round(e.y - 24), Math.round(24 * Math.max(0, e.hp / e.maxHp)), 2);
      }
      if (e.quoteTimer > 0 && e.quoteText) {
        drawGunsawBubble(e.x, e.y - 36, e.quoteText, e.color, Math.min(1, e.quoteTimer / 0.45));
      }
    }

    // Floor slab + walls
    ctx.fillStyle = "#242938";
    ctx.fillRect(0, t.floorY, t.arenaW, 56);
    ctx.fillStyle = "#73ea94";
    ctx.fillRect(0, t.floorY, t.arenaW, 4);
    ctx.fillStyle = "#34394d";
    ctx.fillRect(0, 0, 12, CAM_H);
    ctx.fillRect(t.arenaW - 12, 0, 12, CAM_H);

    // Hero
    let hKey = "hero_idle_0";
    if (t.dropkickT > 0) hKey = "hero_dropkick_0";
    else if (!t.onGround) hKey = t.vy < 0 ? "hero_jump_0" : "hero_fall_0";
    else if (Math.abs(t.vx) > 5) hKey = `hero_run_${Math.floor(animTime * 11) % 6}`;
    else hKey = `hero_idle_${Math.floor(animTime * 5) % 4}`;
    const hImg = imgs[hKey] || imgs.hero_idle_0;
    drawSprite(skinImg(hImg), t.px, t.py, t.facing < 0, 1, 1, 1, false);
    ctx.restore();

    // Fixed HUD Header w/ clickable animation controls!
    ctx.fillStyle = "rgba(8,10,16,0.82)";
    ctx.fillRect(0, 0, CAM_W, 42);
    ctx.textAlign = "left";
    ctx.fillStyle = "#8dffab";
    ctx.font = "bold 9px monospace";
    ctx.fillText("GUNSAW TEST — 15 ВИДОВ × 5 АНИМАЦИЙ + ОСОБЫЕ АТАКИ (Прыжок / C — дропкик)", 12, 13);
    const barBtns = [
      { x: 12, w: 56, lbl: "1:IDLE", st: "idle" },
      { x: 74, w: 62, lbl: "2:ALERT", st: "alert" },
      { x: 142, w: 60, lbl: "3:MOVE", st: "move" },
      { x: 208, w: 70, lbl: "4:ATTACK", st: "attack" },
      { x: 284, w: 60, lbl: "0:AUTO", st: "" },
      { x: 350, w: 72, lbl: "R:СБРОС", st: "__r" },
      { x: 428, w: 64, lbl: "ESC:ВЫХ", st: "__e" },
    ];
    for (const b of barBtns) {
      const act = b.st !== "__r" && b.st !== "__e" && (t.forcedState || "") === b.st;
      ctx.fillStyle = act ? "rgba(115,234,148,0.28)" : "rgba(255,255,255,0.08)";
      ctx.fillRect(b.x, 19, b.w, 17);
      ctx.strokeStyle = act ? "#8dffab" : "rgba(190,205,240,0.45)";
      ctx.lineWidth = 1;
      ctx.strokeRect(b.x + 0.5, 19.5, b.w - 1, 16);
      ctx.fillStyle = act ? "#ffffff" : "#d9e3fa";
      ctx.font = "bold 8px monospace";
      ctx.textAlign = "center";
      ctx.fillText(b.lbl, b.x + b.w / 2, 30.5);
    }
    ctx.restore();
  }

  // =========================================================================
  // EXTRA LEVEL: GUNSAW BREACH GAUNTLET (MegaMan HP, Cutscene, 15 Glory Kills)
  // =========================================================================
  const ggKeys = new Set();
  const GG_ARENA_W = 960;
  const GG_FLOOR_Y = 274;
  const GG_WATCHER_POS = { x: 332, y: 68 };
  const GG_MAX_HP = 20;
  const GG_GRAV = 860;
  const GG_TOTAL_WAVES = 20;
  const GG_TIME_MONEY_DURATION = 97; // 1:37 — one continuous round timer.
  const GG_TIME_MONEY_SPEED = 1.35;
  const GG_TIME_MONEY_JUMP = 1.25;
  const GG_TIME_MONEY_WALL_MIN = window.GG_RULES ? window.GG_RULES.TIME_MONEY_WALL_MIN : 24;
  const GG_TIME_MONEY_WALL_MAX = window.GG_RULES ? window.GG_RULES.TIME_MONEY_WALL_MAX : GG_ARENA_W - 24;
  const GG_TIME_MONEY_WALL_BOUNCE_VY = window.GG_RULES ? window.GG_RULES.TIME_MONEY_WALL_BOUNCE_VY : -390;
  const GG_TIME_MONEY_WALL_BOUNCE_SPEED = window.GG_RULES ? window.GG_RULES.TIME_MONEY_WALL_BOUNCE_SPEED : 300;
  const GG_TIME_MONEY_WALL_BOUNCE_MAX_SPEED = window.GG_RULES ? window.GG_RULES.TIME_MONEY_WALL_BOUNCE_MAX_SPEED : 720;
  const GG_TIME_MONEY_WALL_BOUNCE_CLEARANCE = window.GG_RULES ? window.GG_RULES.TIME_MONEY_WALL_BOUNCE_CLEARANCE : 42;
  const GG_TIME_MONEY_WALL_BOUNCE_DURATION = window.GG_RULES ? window.GG_RULES.TIME_MONEY_WALL_BOUNCE_DURATION : 0.85;
  const GG_TIME_MONEY_WALL_BOUNCE_RETREAT = window.GG_RULES ? window.GG_RULES.TIME_MONEY_WALL_BOUNCE_RETREAT : 0.35;
  const GG_TIME_MONEY_WALL_BOUNCE_COOLDOWN = window.GG_RULES ? window.GG_RULES.TIME_MONEY_WALL_BOUNCE_COOLDOWN : 1.2;
  const GG_TIME_MONEY_WALL_BOUNCE_GRAVITY = window.GG_RULES ? window.GG_RULES.TIME_MONEY_WALL_BOUNCE_GRAVITY : GG_GRAV;
  const GG_TIME_MONEY_MUSIC = {
    3: { rate: 1.0, volume: 0.20 },
    2: { rate: 1.0, volume: 0.20 },
    1: { rate: 1.0, volume: 0.20 },
  };
  const GG_PLATS = [
    { x: 48, y: 218, w: 96, h: 10 },
    { x: 204, y: 174, w: 112, h: 10 },
    { x: 140, y: 122, w: 84, h: 10 },
    { x: 408, y: 186, w: 144, h: 10 },
    { x: 436, y: 118, w: 88, h: 10 },
    { x: 644, y: 174, w: 112, h: 10 },
    { x: 736, y: 122, w: 84, h: 10 },
    { x: 816, y: 218, w: 96, h: 10 },
  ];
  const GG_SPAWN_PTS = [
    { x: 76, y: GG_FLOOR_Y - 14 }, { x: 180, y: GG_FLOOR_Y - 14 }, { x: 310, y: GG_FLOOR_Y - 14 },
    { x: 480, y: GG_FLOOR_Y - 14 }, { x: 650, y: GG_FLOOR_Y - 14 }, { x: 780, y: GG_FLOOR_Y - 14 },
    { x: 884, y: GG_FLOOR_Y - 14 }, { x: 260, y: 160 }, { x: 480, y: 172 }, { x: 700, y: 160 },
  ];
  const GG_ARENA_MODES = ["rift", "xmas", "exe", "backrooms", "sfoth", "random"];
  const GG_ARENA_LABELS = { rift: "РАЗЛОМ", xmas: "НОВЫЙ ГОД", exe: "EXE ЦВЕТЫ", backrooms: "БЭКРУМС", sfoth: "SFOTH", random: "СЛУЧ." };
  const GG_POOL_EARLY = ["experiment", "albino", "leapy", "orange", "milky"];
  const GG_POOL_MID = ["experiment", "albino", "leapy", "orange", "milky", "roza", "chompy", "voyager", "chik", "crystal", "icke"];
  const GG_POOL_ALL = ["experiment", "albino", "leapy", "orange", "milky", "roza", "chompy", "voyager", "chik", "crystal", "icke", "velvet", "shelly", "dune", "baron"];
  const GG_POOL_ELITES = ["baron", "velvet", "shelly", "dune"];
  const GG_DIALOGUE = [
    { who: "baron", name: "BARON", col: "#f24c42", txt: "Тихо всем. Рыцарь-Капитан сломал нашу Печать — нам не нужен лишний кровопролит, но Разлом затянул тебя сюда." },
    { who: "velvet", name: "VELVET", col: "#ff3d42", txt: "Не слушай старого козла, сладенький~ Шесть моих глаз уже оценили, какой ты... свеженький." },
    { who: "roza", name: "ROZA", col: "#b2f7ff", txt: "Ч-чёрт, руки опять мёрзнут... Пожалуйста, не подходи близко — я правда не хочу никого замораживать!" },
    { who: "icke", name: "ICKE", col: "#d68a8c", txt: "Да заткнитесь вы! Я первым ему ноги переломаю — гляди, бинты даже новые надел!" },
    { who: "hero", name: "ГЕРОЙ", col: "#73d9ff", txt: "Я вернул свет в Цитрус — закрою и ваш Разлом. Держитесь крепче!" },
    { who: "baron", name: "BARON", col: "#ffc747", txt: "Стой ровно, путник. Пятнадцать совианцев. Двадцать волн. Да победит справедливость." },
  ];
  const GG_GLORY_KILLS = {
    experiment: { name: "МЯСОРУБКА КОМПАНИИ", line: "Э-э... я реально победил?! Хрень какая-то, ща меня стошнит!", col: "#ffcc91" },
    albino: { name: "РЕЦЕССИВНАЯ ВСПЫШКА", line: "И-и это я ещё слабее обычного Экспи! Не путай меня с Милки!", col: "#f7f0e0" },
    orange: { name: "ДОБРЫЙ БАБАХ", line: "ОЙ, ПРОСТИ, ПРИЯТЕЛЬ! Я не хотел так сильно дробовиком...", col: "#f2bf73" },
    milky: { name: "ПРОТОКОЛ 03", line: "Протокол 03 завершён. Зафиксируй: я НЕ милый.", col: "#dcdcdc" },
    leapy: { name: "ШОУ НА БИС", line: "ВИДЕЛ МОИ ЛИСТОВЫЕ ХВОСТИКИ?! Аплодисменты! ...Эй, ты чё, не встаёшь?", col: "#e0e66b" },
    chompy: { name: "МОКРЫЙ КУСЬ", line: "Ой, прости, я опять хвостом всё сбил! Обнимашки?", col: "#8294eb" },
    roza: { name: "ЛЕДЯНОЙ СВИНЕЦ", line: "П-прости! Я запаниковала и пули замёрзли... и я НЕ Чомпи!", col: "#a6f5ff" },
    voyager: { name: "ТЕНЕВОЙ ШКВАЛ", line: "Достойно для не-совианца. Только... никогда больше не трогай мой нос.", col: "#d15cb8" },
    baron: { name: "СУД БЕЗ ГОРДЫНИ", line: "Прости, путник. Я приму эту ношу. Покойся с миром.", col: "#f55242" },
    chik: { name: "НЕРВНОЕ ПИКЕ", line: "ФУ, ЖЁЛТЫЙ, КРАСНЫЙ — ВСЁ В КРОВИ! Кто это теперь убирать будет?!", col: "#d95ca3" },
    crystal: { name: "БРОСОК ЯЗЫКОМ", line: "Ай, язык свело! Зато двадцать метров — прямо в цель :33", col: "#66ff8c" },
    velvet: { name: "ШЁЛКОВОЕ МЕНЮ", line: "Не бойся, сладенький~ Сначала поболтаем... потом поужинаю~", col: "#ff333d" },
    icke: { name: "ПИНОК НА АДРЕНАЛИНЕ", line: "ХА! Сильнее, быстрее и круче! Бинты даже не испачкал!", col: "#e68085" },
    shelly: { name: "НЕОНО-ЖАЛО", line: "*спокойный жест руками* ... *тихое неоновое сияние*", col: "#bdff00" },
    dune: { name: "ГОЛОДНЫЙ КУСЬ", line: "Дюн... на-шёл... е-ду! Дру-же-ский... ку-сь?", col: "#d18f8f" },
  };
  // ===== SURVIVAL MODE («Выживание") =====
  const SV_HEROES = ["rift", "crow", "nut", "1x"];
  const SV_HERO_NAMES = { rift: "RIFТ", crow: "CROW", nut: "NUT", "1x": "1X" };
  const SV_HERO_COLORS = { rift: "#73d9ff", crow: "#ff334d", nut: "#ff8a3d", "1x": "#3dff61" };
  const SV_PHASE_TIME = 97; // 1:37 in seconds — each phase segment
  const SV_PHASES = [
    { tag: "2v3", enemies: 3, label: "2v3" },
    { tag: "2v2", enemies: 2, label: "2v2" },
    { tag: "2v1", enemies: 1, label: "2v1" },
  ];
  const SV_ENEMY_POOL = ["experiment", "albino", "orange", "milky", "leapy", "chompy", "roza", "voyager", "baron", "chik", "crystal", "velvet", "icke", "shelly", "dune"];
  let gg = null;
  let sv = null;
  const svKeys = new Set();

  const GG_BATTLE_LINES = window.GG_BATTLE_LINES || {};
  const GG_TIME_MONEY_LINES = window.GG_TIME_MONEY_LINES || {};
  // Web Audio analyser (BGM ONLY, high sensitivity) + HP distortion / low-pass / pitch warp!
  const ggMediaSrcs = new WeakMap();
  let ggAnalyser = null, ggFreqBuf = null, ggDistNode = null, ggLpfNode = null, ggLastDrive = -1;
  function makeGGDistCurve(drive) {
    if (drive <= 0.01) return null;
    const k = drive * 58;
    const n = 512, curve = new Float32Array(n);
    for (let i = 0; i < n; i++) {
      const x = (i * 2) / n - 1;
      curve[i] = ((1 + k) * x) / (1 + k * Math.abs(x));
    }
    return curve;
  }
  function ggForceTimeMoneyMusicRate() {
    if (!gg || !gg.timeMoney) return;
    // This guard is deliberately independent of phase/pause: a stale low-HP
    // warp must never survive a pause, overlay, or asynchronous play().
    for (const a of [bgmEl, ...Object.values(bgmCache), ...timeMoneyLayerEls]) {
      if (!a) continue;
      try {
        if ("preservesPitch" in a) a.preservesPitch = true;
        a.playbackRate = 1.0;
      } catch (_) {}
    }
  }
  function resetGGMusicFx() {
    ggLastDrive = 0;
    if (window.GG_EXT && window.GG_EXT.setHeartbeat) window.GG_EXT.setHeartbeat(0, true);
    if (ggDistNode) { try { ggDistNode.curve = null; } catch (_) {} }
    if (ggLpfNode && audioCtx) { try { ggLpfNode.frequency.setTargetAtTime(20500, audioCtx.currentTime, 0.04); } catch (_) { ggLpfNode.frequency.value = 20500; } }
    for (const a of [bgmEl, ...Object.values(bgmCache), ...timeMoneyLayerEls]) {
      if (!a) continue;
      try {
        if (gg && gg.timeMoney && "preservesPitch" in a) a.preservesPitch = true;
        a.playbackRate = 1.0;
      } catch (_) {}
    }
  }
  function ensureGGAnalyser() {
    const elements = timeMoneyLayersPlaying() ? timeMoneyLayerEls : (bgmEl ? [bgmEl] : []);
    if (!audioCtx || audioCtx.state !== "running" || !elements.length || muted || elements.every((a) => a.paused)) return null;
    try {
      if (!ggAnalyser) {
        ggAnalyser = audioCtx.createAnalyser();
        ggAnalyser.fftSize = 128;
        ggAnalyser.smoothingTimeConstant = 0.52;
        ggFreqBuf = new Uint8Array(ggAnalyser.frequencyBinCount);
        ggDistNode = audioCtx.createWaveShaper();
        ggDistNode.oversample = "2x";
        ggDistNode.curve = null;
        ggLpfNode = audioCtx.createBiquadFilter();
        ggLpfNode.type = "lowpass";
        ggLpfNode.frequency.value = 20500;
        ggLpfNode.Q.value = 1.2;
        // Read analyser BEFORE distortion/filter so EQ always tracks clean BGM ONLY (never SFX)!
        ggAnalyser.connect(ggDistNode);
        ggDistNode.connect(ggLpfNode);
        ggLpfNode.connect(audioCtx.destination);
      }
      // Connect every Survival part to the same analyser. Their element volumes
      // determine what is heard, while the visualizer still follows BGM only.
      for (const a of elements) {
        if (!ggMediaSrcs.has(a)) {
          const src = audioCtx.createMediaElementSource(a);
          src.connect(ggAnalyser);
          ggMediaSrcs.set(a, src);
        }
      }
      return ggAnalyser;
    } catch (_) { return null; }
  }
  function updateGGMusicFx(dt) {
    if (!gg) return;
    ggForceTimeMoneyMusicRate();
    let rawB = 0, rawM = 0, rawH = 0, gotReal = false;
    const an = ensureGGAnalyser();
    if (an && ggFreqBuf) {
      an.getByteFrequencyData(ggFreqBuf);
      // Map 64 FFT bins across 16 log-like equalizer bands with high sensitivity!
      const ranges = [[0,1],[1,2],[2,3],[3,4],[4,6],[6,8],[8,10],[10,13],[13,17],[17,22],[22,28],[28,35],[35,43],[43,51],[51,58],[58,64]];
      let tot = 0;
      for (let i = 0; i < 16; i++) {
        const [a0, a1] = ranges[i];
        let mx = 0;
        for (let b = a0; b < a1; b++) mx = Math.max(mx, ggFreqBuf[b] || 0);
        const boost = 1.0 + (i / 15) * 0.42;
        const v = Math.min(1, Math.pow(mx / 255.0, 0.72) * 1.48 * boost);
        tot += v;
        if (i < 4) rawB += v; else if (i < 10) rawM += v; else rawH += v;
        const rate = v > gg.specBands[i] ? 26 : 9.5;
        gg.specBands[i] += (v - gg.specBands[i]) * Math.min(1, dt * rate);
      }
      gotReal = tot > 0.04;
    }
    if (gotReal) { rawB /= 4; rawM /= 6; rawH /= 6; }
    else {
      const bp = gg.t * (138 / 60) * Math.PI * 2;
      rawB = 0.25 + 0.62 * Math.pow(Math.max(0, Math.sin(bp * 0.5)), 3);
      rawM = 0.22 + 0.42 * (0.5 + 0.5 * Math.sin(bp * 0.75 + 0.6));
      rawH = 0.16 + 0.36 * (0.5 + 0.5 * Math.sin(bp * 1.5 + 1.2));
      for (let i = 0; i < 16; i++) {
        const wv = Math.min(1, 0.16 + rawB * (1 - i / 16) * 0.78 + Math.abs(Math.sin(gg.t * 8.2 + i * 0.65)) * 0.34);
        gg.specBands[i] += (wv - gg.specBands[i]) * Math.min(1, dt * 16);
      }
    }
    gg.prevBass = gg.musicBass;
    gg.musicBass += (rawB - gg.musicBass) * Math.min(1, dt * 20);
    gg.musicMid += (rawM - gg.musicMid) * Math.min(1, dt * 16);
    gg.musicHigh += (rawH - gg.musicHigh) * Math.min(1, dt * 18);
    if (gg.musicBass - gg.prevBass > 0.055 && gg.musicBass > 0.24) {
      gg.beatPulse = 1.0;
      if (gg.phase === "fight" && Math.random() < 0.32) ggSpawnBolt();
    } else {
      gg.beatPulse = Math.max(0, gg.beatPulse - dt * 3.6);
    }

    // Time Money owns the Survival track: kill-driven stages must not be
    // overridden by the hero's HP-based soundtrack logic.
    if (gg.timeMoney) return;
    // Soundtrack switch: Nutcracker <50% HP -> Undead Bells (else One more time); others Tough It Out / Make It Count!
    if (gg.phase === "fight") {
      if (gg.heroSkin === "nut") {
        const wantLow = gg.hp > 0 && gg.hp < Math.ceil(ggMaxHp() * 0.5);
        if (wantLow && !gg.nutMusicLow) {
          gg.nutMusicLow = true;
          resetGGMusicFx();
          playBgm("gg_nut_low");
          ggPopup(gg.px, gg.py - 30, "UNDEAD BELLS!", "#ff3d57");
        } else if (!wantLow && gg.hp > 0 && gg.nutMusicLow) {
          gg.nutMusicLow = false;
          resetGGMusicFx();
          playBgm("gg_nut_main");
        }
      } else if (gg.heroSkin === "1x") {
        // 1x1x1x1 keeps Hatred Incarnate even below 50% HP (no Tough It Out switch!)
      } else if (gg.hp > 0 && gg.lastStandUsed && gg.hp <= 10 && !gg.makeItCountStarted) {
        gg.makeItCountStarted = true;
        resetGGMusicFx();
        playBgm("gg_make_it_count");
        ggPopup(gg.px, gg.py - 30, "MAKE IT COUNT!", "#ffb838");
      } else if (gg.hp > 0 && gg.hp < 10 && !gg.lastStandUsed && !gg.lastStandActive && !gg.toughMusicStarted) {
        gg.toughMusicStarted = true;
        playBgm("gg_tough");
      }
      const mh = ggMaxHp(), halfH = mh * 0.5;
      const dMus = gg.hpDisp < halfH ? Math.max(0, Math.min(1, (halfH - gg.hpDisp) / Math.max(1, halfH - 1))) : 0;
      if (dMus > 0) {
        const isCrit = gg.hp <= Math.floor(mh * 0.25);
        const hb = Math.pow(Math.max(0, Math.sin(gg.t * 5.2)), 8) + 0.55 * Math.pow(Math.max(0, Math.sin(gg.t * 5.2 - 0.58)), 10);
        const drive = Math.min(0.26, dMus * 0.22 + (isCrit ? hb * 0.04 : 0));
        if (ggDistNode && Math.abs(drive - ggLastDrive) > 0.02) {
          ggLastDrive = drive;
          try { ggDistNode.curve = makeGGDistCurve(drive); } catch (_) {}
        }
        if (ggLpfNode && audioCtx) {
          const tCut = 20500 + (880 - 20500) * Math.max(0, Math.min(1, gg.traumaA || 0));
          const cut = Math.max(760, Math.min(tCut, 20500 - dMus * 15900 - (isCrit ? hb * 260 : 0)));
          try { ggLpfNode.frequency.setTargetAtTime(cut, audioCtx.currentTime, 0.05); } catch (_) { ggLpfNode.frequency.value = cut; }
        }
        if (bgmEl && !gg.timeMoney) {
          const wob = Math.sin(gg.t * (2.4 + dMus * 3.0)) * dMus * 0.009;
          const rate = Math.max(0.92, Math.min(1.02, 1.0 - dMus * 0.055 + wob));
          try {
            if ("preservesPitch" in bgmEl) bgmEl.preservesPitch = false;
            bgmEl.playbackRate = rate;
          } catch (_) {}
        }
      } else if (ggLastDrive !== 0 || (bgmEl && bgmEl.playbackRate !== 1.0)) {
        resetGGMusicFx();
      }
    } else if (ggLastDrive !== 0 || (bgmEl && bgmEl.playbackRate !== 1.0)) {
      resetGGMusicFx();
    }
  }
  function ggTimeMoneyWallBouncePlan(x, playerX) {
    if (window.GG_RULES) return window.GG_RULES.timeMoneyWallBouncePlan(x, playerX, GG_TIME_MONEY_WALL_MIN, GG_TIME_MONEY_WALL_MAX);
    const dir = x <= GG_TIME_MONEY_WALL_MIN + 48 ? 1 : x >= GG_TIME_MONEY_WALL_MAX - 48 ? -1 : (playerX >= x ? 1 : -1);
    const heroX = Math.min(GG_TIME_MONEY_WALL_MAX, Math.max(GG_TIME_MONEY_WALL_MIN, playerX));
    const desiredTarget = heroX + dir * GG_TIME_MONEY_WALL_BOUNCE_CLEARANCE;
    const targetX = Math.min(GG_TIME_MONEY_WALL_MAX, Math.max(GG_TIME_MONEY_WALL_MIN, desiredTarget));
    const edgeCrossing = Math.abs(desiredTarget - targetX) > 0.001;
    const distance = Math.abs(targetX - x);
    const speed = Math.min(GG_TIME_MONEY_WALL_BOUNCE_MAX_SPEED, Math.max(GG_TIME_MONEY_WALL_BOUNCE_SPEED, distance / 0.72));
    const flightTime = Math.max(GG_TIME_MONEY_WALL_BOUNCE_DURATION, distance / speed + 0.20);
    const retreatDir = edgeCrossing ? (targetX >= (GG_TIME_MONEY_WALL_MIN + GG_TIME_MONEY_WALL_MAX) * 0.5 ? -1 : 1) : dir;
    return { dir, targetX, retreatDir, edgeCrossing, speed, flightTime, vy: -Math.max(-GG_TIME_MONEY_WALL_BOUNCE_VY, GG_TIME_MONEY_WALL_BOUNCE_GRAVITY * flightTime * 0.5) };
  }
  function ggTriggerTimeMoneyWallBounce(e) {
    if (!gg || !gg.timeMoney || gg.phase !== "fight" || e.dead) return;
    const plan = ggTimeMoneyWallBouncePlan(e.x, gg.px);
    e.wallBounceDir = plan.dir;
    e.wallBounceTargetX = plan.targetX;
    e.wallBounceRetreatDir = plan.retreatDir || plan.dir;
    e.wallBounceEdge = !!plan.edgeCrossing;
    e.wallBounceSpeed = plan.speed;
    e.wallBounceCrossed = false;
    e.wallBounceT = plan.flightTime + GG_TIME_MONEY_WALL_BOUNCE_RETREAT;
    e.wallBounceCd = GG_TIME_MONEY_WALL_BOUNCE_COOLDOWN;
    e.vx = plan.dir * plan.speed;
    e.vy = plan.vy;
    e.dropT = 0;
    e.grounded = false;
    e.state = "move"; e.stT = 0;
    ggSpawnParticles(e.x, e.y + 12, 8, e.sp.color, 30, 120, 170, 0.28, 2.2);
    ggSpawnRing(e.x, e.y, e.sp.color, 38, 210, 2.8);
    ggEnemySay(e, "wall_bounce", true);
  }
  function ggEnemyLineArray(sid, kind) {
    const lineKind = String(kind || "").startsWith("event_") ? String(kind).slice(6) : String(kind || "");
    const pack = gg && gg.timeMoney ? GG_TIME_MONEY_LINES[sid] : GG_BATTLE_LINES[sid];
    const arr = pack?.[lineKind];
    if (arr && arr.length) return arr;
    // Never fall back to an ordinary combat line in Time Money. The event
    // pool is a mode-only fallback for future dialogue categories as well.
    // Keep any fallback inside the same species' Time Money pack. Never use
    // another species' pool or the ordinary battle dialogue as a substitute.
    if (gg && gg.timeMoney) return GG_TIME_MONEY_LINES[sid]?.event || null;
    return null;
  }
  function ggEnemySay(e, kind, force = false) {
    if (!gg) return;
    const isHurt = kind === "hurt";
    if (isHurt) {
      if (!force && (e.hurtSayCd || 0) > 0) return;
    } else if (!force && ((e.sayCd || 0) > 0 || gg.speechBubbles.length >= 4)) return;
    const arr = ggEnemyLineArray(e.id, kind);
    if (!arr || !arr.length) return;
    let txt = arr[Math.floor(Math.random() * arr.length)];
    if (arr.length > 1 && txt === e.lastTxt) {
      const pi = arr.indexOf(e.lastTxt);
      txt = arr[(pi + 1 + Math.floor(Math.random() * (arr.length - 1))) % arr.length];
    }
    e.lastTxt = txt;
    if (isHurt) e.hurtSayCd = 0.95 + Math.random() * 0.6;
    else e.sayCd = 3.2 + Math.random() * 2.6;
    if (gg.speechBubbles.length >= 4) gg.speechBubbles.shift();
    const maxL = ["death", "overkill", "last_one", "last_stand"].includes(kind) ? 2.15 : 1.80;
    gg.speechBubbles.push({ x: e.x, y: e.y - 30, txt, col: e.sp.color, life: maxL, max: maxL });
  }
  function ggSpawnBubbleAt(x, y, sid, col, kind) {
    if (!gg) return;
    const arr = ggEnemyLineArray(sid, kind);
    if (!arr || !arr.length) return;
    const txt = arr[Math.floor(Math.random() * arr.length)];
    if (gg.speechBubbles.length >= 3) gg.speechBubbles.shift();
    const maxL = ["death", "overkill", "last_one", "last_stand"].includes(kind) ? 2.15 : 1.80;
    gg.speechBubbles.push({ x, y, txt, col, life: maxL, max: maxL });
  }
  function ggQueueDelayedSay(delay, x, y, sid, col, kind, targetE = null) {
    if (!gg) return;
    gg.delayedSays.push({ delay, x, y, sid, col, kind, enemy: targetE });
  }
  function ggLeadDir(e, projSpd) {
    const dist = Math.hypot(gg.px - e.x, gg.py - e.y);
    let lk = 0.48;
    if (e.id === "albino") lk = 0.88;
    else if (["milky", "baron", "roza"].includes(e.id)) lk = 0.68;
    else if (["experiment", "leapy", "chik", "velvet"].includes(e.id)) lk = 0.54;
    const lt = Math.min(0.58, dist / Math.max(80, projSpd)) * lk;
    const tx = Math.min(GG_ARENA_W - 24, Math.max(24, gg.px + gg.vx * lt));
    const ty = Math.min(GG_FLOOR_Y - 12, Math.max(42, gg.py + gg.vy * lt * 0.52));
    const dx = tx - e.x, dy = ty - e.y, ln = Math.hypot(dx, dy) || 1;
    return { x: dx / ln, y: dy / ln };
  }

  const GG_DIALOGUE_CROW = [
    { who: "baron", name: "BARON", col: "#f24c42", txt: "Погодите... Стоять всем. Почему у этого путника один глаз горит как Кровавая Печать?" },
    { who: "velvet", name: "VELVET", col: "#ff3d42", txt: "М-м-м, пёрышки и красный глаз~ Неужели ты сам сбежал из чёрного мира EXE, воробушек?" },
    { who: "roza", name: "ROZA", col: "#b2f7ff", txt: "У-ух, от него веет чем-то жутким... Даже мой лёд рядом с ним дрожит!" },
    { who: "icke", name: "ICKE", col: "#d68a8c", txt: "Хмф! Птиц в плаще ещё не хватало! Ну давай, покажи свои когти!" },
    { who: "hero", name: "ВОРОН", col: "#eb4d5c", txt: "Не путай меня с теми демонами. Я прошёл их всех — и ваш Разлом закрою тоже." },
    { who: "baron", name: "BARON", col: "#ffc747", txt: "Стой ровно, Ворон. Двадцать волн... и постарайся не будить то, что спит в твоём глазу." },
  ];
  const GG_WIN_DIALOGUE_CROW = [
    { who: "baron", name: "BARON", col: "#ffb840", txt: "Невероятно... Когда оба глаза вспыхнули алым, я думал, мир рухнет. Ты сдержал зверя, Ворон." },
    { who: "roza", name: "ROZA", col: "#ff73bf", txt: "М-мне было так страшно в Последнем Стенде... но ты даже не тронул нас со зла." },
    { who: "experiment", name: "ЭКСПЕРИМЕНТ", col: "#f2e659", txt: "Перья, красные искры и нуль страха. Крутой из тебя охотник, птичий брат..." },
    { who: "hero", name: "ВОРОН", col: "#eb4d5c", txt: "Тьма внутри — лишь инструмент. Печать цела, а мне пора обратно в тень." },
    { who: "baron", name: "BARON", col: "#ffb840", txt: "Иди с миром. Если снова услышишь шёпот EXE... не отвечай ему." },
    { who: "hero", name: "ВОРОН", col: "#eb4d5c", txt: "Покойтесь с миром... совианцы Разлома." },
  ];
  function isGGCrowUnlocked() {
    return Boolean((save && save.secretExe && save.secretExeHard) || returnToDev);
  }
  const GG_DIALOGUE_NUT = [
    { who: "baron", name: "BARON", col: "#f24d42", txt: "Погодите... Что это за красная игрушка? Почему у него на спине крутится заводной ключ?!" },
    { who: "velvet", name: "VELVET", col: "#ff3d42", txt: "Ой, какой жуткий солдатик~ А эта гигантская сабля... она точно из дерева, милашка?" },
    { who: "roza", name: "ROZA", col: "#b3f7ff", txt: "К-когда он улыбается, мне кажется, он сейчас всех нас пополам перегрызёт!" },
    { who: "icke", name: "ICKE", col: "#d68a8c", txt: "И что за «CK» у тебя на поясе?! Чё ты стоишь и хихикаешь?!" },
    { who: "hero", name: "ЩЕЛКУНЧИК", col: "#ff384d", txt: "ХИ-ХИ-ХИ! ОТ САНТЫ! Подарочек уже идёт... ШАГОМ МАРШ!" },
    { who: "baron", name: "BARON", col: "#ffc747", txt: "Держите дистанцию, совианцы! Эта кукла не остановится, пока не дойдёт до стены!" },
  ];
  const GG_WIN_DIALOGUE_NUT = [
    { who: "baron", name: "BARON", col: "#ffb840", txt: "Мой щит... даже колокол пробил. Стой, заводная душа — бой закончен." },
    { who: "roza", name: "ROZA", col: "#ff73bf", txt: "Ой, а жёлтый подарочек правда лечил... странный ты, Щелкунчик..." },
    { who: "experiment", name: "ЭКСПЕРИМЕНТ", col: "#f2e659", txt: "Пять урона за взмах и ноль тормозов... Ты вообще не человек, да, приятель?" },
    { who: "hero", name: "ЩЕЛКУНЧИК", col: "#ff384d", txt: "САМАЯ КРУТАЯ ИГРУШКА К РОЖДЕСТВУ!! ЕЩЁ РАЗОК — НА ТАРАН!" },
    { who: "baron", name: "BARON", col: "#ffb840", txt: "Уходи с миром под звон колоколов... и не заводи свой ключ слишком громко." },
    { who: "hero", name: "ЩЕЛКУНЧИК", col: "#ff384d", txt: "Хи-хи-хи... С Новым Годом, совианцы!" },
  ];
  const GG_DIALOGUE_1X = [
    { who: "baron", name: "BARON", col: "#ffb840", txt: "Четвёртое измерение трещит... кто ты, тварь с короной Домино?!" },
    { who: "hero", name: "1x1x1x1", col: "#47ff6b", txt: "Я — злоба, вырванная из Shedletsky. Мой код гниёт... как и ваш." },
    { who: "experiment", name: "ЭКСПЕРИМЕНТ", col: "#f2e659", txt: "Эй! У него рёбра сквозь зелёный торс просвечивают! И глаз горит!" },
    { who: "hero", name: "1x1x1x1", col: "#47ff6b", txt: "Daemonshank ждёт. Падите — и вы встанете моими мёртвыми пешками." },
  ];
  const GG_WIN_DIALOGUE_1X = [
    { who: "roza", name: "ROZA", col: "#ff73bf", txt: "Д-даже зомби... ты правда всех нас поднял против нас самих..." },
    { who: "baron", name: "BARON", col: "#ffb840", txt: "Чудовище из Necrobloxicon... забирай свой Разлом и уходи." },
    { who: "hero", name: "1x1x1x1", col: "#47ff6b", txt: "Эта клетка не удержит четвёртое измерение. Заражение только началось." },
  ];
  function ggMaxHp() {
    if (gg && gg.phase === "fight" && gg.mods && gg.mods.one_shot) return 1;
    if (gg && gg.heroSkin === "1x") return 22;
    return gg && gg.heroSkin === "nut" ? 30 : GG_MAX_HP;
  }
  function ggActiveDlg() { return gg && gg.heroSkin === "1x" ? GG_DIALOGUE_1X : (gg && gg.heroSkin === "nut" ? GG_DIALOGUE_NUT : (gg && gg.heroSkin === "crow" ? GG_DIALOGUE_CROW : GG_DIALOGUE)); }
  function ggActiveWinDlg() { return gg && gg.heroSkin === "1x" ? GG_WIN_DIALOGUE_1X : (gg && gg.heroSkin === "nut" ? GG_WIN_DIALOGUE_NUT : (gg && gg.heroSkin === "crow" ? GG_WIN_DIALOGUE_CROW : GG_WIN_DIALOGUE)); }
  function ggMaxJumps() { return gg && gg.heroSkin === "nut" ? 1 : (gg && gg.heroSkin === "crow" ? 3 : 2); }
  function ggHeroImg(hk) {
    if (gg && gg.heroSkin === "1x") {
      const base = String(hk || "").replace(/^ls_low_|^low_|^ls_/, "");
      return imgs[`gg_1x_${hk}`] || imgs[`gg_1x_${base}`] || imgs["gg_1x_idle_0"];
    }
    if (gg && gg.heroSkin === "nut" && imgs[`gg_nut_${hk}`]) return imgs[`gg_nut_${hk}`];
    if (gg && gg.heroSkin === "crow" && imgs[`gg_crow_${hk}`]) return imgs[`gg_crow_${hk}`];
    return imgs[`gg_hero_${hk}`] || skinImg(imgs[`hero_${hk}`]);
  }
  function drawGGHeroSpr(hk, x, y, flip, sc = 1.0, alpha = 1.0) {
    if (gg && gg.heroSkin === "crow" && flip && imgs[`gg_crow_l_${hk}`]) {
      drawGGSpr(imgs[`gg_crow_l_${hk}`], x, y, false, sc, alpha);
    } else {
      drawGGSpr(ggHeroImg(hk), x, y, flip, sc, alpha);
    }
  }
  function drawGGHeroSprRot(hk, x, y, flip, sc, rot, alpha = 1.0) {
    if (gg && gg.heroSkin === "crow" && flip && imgs[`gg_crow_l_${hk}`]) {
      drawGGSprRot(imgs[`gg_crow_l_${hk}`], x, y, false, sc, rot, alpha);
    } else {
      drawGGSprRot(ggHeroImg(hk), x, y, flip, sc, rot, alpha);
    }
  }
  function ggFaceImg(fk) {
    if (gg && gg.heroSkin === "1x") {
      const base = String(fk || "").replace(/^ls_low_|^low_|^ls_/, "");
      return imgs[`gg_1x_face_${fk}`] || imgs[`gg_1x_face_${base}`] || imgs["gg_1x_face_idle_0"];
    }
    if (gg && gg.heroSkin === "nut" && imgs[`gg_nut_face_${fk}`]) return imgs[`gg_nut_face_${fk}`];
    if (gg && gg.heroSkin === "crow" && imgs[`gg_crow_face_${fk}`]) return imgs[`gg_crow_face_${fk}`];
    return imgs[`gg_face_${fk}`];
  }
  function toggleGGHeroSkin() {
    if (!gg) return;
    const order = isGGCrowUnlocked() ? ["rift", "crow", "nut", "1x"] : ["rift", "nut", "1x"];
    gg.heroSkin = order[(order.indexOf(gg.heroSkin || "rift") + 1) % order.length];
    if (gg.phase === "cutscene") { gg.dlgIdx = 0; gg.dlgChars = 0; }
    else if (gg.phase === "win_cutscene") { gg.winDlgIdx = 0; gg.winDlgChars = 0; }
    gg.hp = ggMaxHp(); gg.hpDisp = gg.hp;
    gg.jumpsLeft = ggMaxJumps();
    const col = gg.heroSkin === "1x" ? "#3dff61" : (gg.heroSkin === "crow" || gg.heroSkin === "nut") ? "#ff334d" : "#73f5ff";
    playSfx(gg.heroSkin === "1x" ? "sfx_1x_eye" : gg.heroSkin !== "rift" ? "powerup" : "click", gg.heroSkin === "1x" ? 1.0 : gg.heroSkin === "nut" ? 0.85 : gg.heroSkin === "crow" ? 0.95 : 1.05);
    ggSpawnRing(gg.px, gg.py, col, 48, 260, 3);
    ggSpawnParticles(gg.px, gg.py, 16, col, 40, 150, 90, 0.36, 2.2);
    const lbl = gg.heroSkin === "1x" ? "ГЕРОЙ: 1x1x1x1 (22 HP • ГЛИТЧ • ЗОМБИ)" : gg.heroSkin === "nut" ? "ГЕРОЙ: ЩЕЛКУНЧИК (30 HP • ТАРАН)" : gg.heroSkin === "crow" ? "ГЕРОЙ: ВОРОН (3 прыжка • Стая.EXE)" : "ГЕРОЙ: РИФТ (классика)";
    ggPopup(gg.camX || CAM_W / 2, 42, lbl, col);
  }
  function ggSpawnParticles(x, y, count, col, spdMin = 40, spdMax = 160, grav = 320, lifeMax = 0.52, sz = 2.4) {
    if (!gg || gg.particles.length > 260) return;
    for (let i = 0; i < count; i++) {
      const ang = Math.random() * Math.PI * 2;
      const spd = spdMin + Math.random() * (spdMax - spdMin);
      gg.particles.push({ x, y, vx: Math.cos(ang) * spd, vy: Math.sin(ang) * spd - 24, g: grav, life: 0.18 + Math.random() * (lifeMax - 0.18), max: lifeMax, s: 1.2 + Math.random() * (sz - 1.2), col });
    }
  }
  function ggSpawnRing(x, y, col, maxR = 46, spd = 220, lw = 3) {
    if (!gg) return;
    gg.rings.push({ x, y, r: 4, max: maxR, spd, lw, col });
  }
  function ggSpawnMuzzle(x, y, col, rad = 14) {
    if (!gg) return;
    gg.flashes.push({ x, y, r: rad, life: 0.11, max: 0.11, col });
  }
  function ggSpawnAfter(hk, col) {
    if (!gg) return;
    const tc = (gg.extStore && gg.extStore.fx_skin && gg.extStore.fx_skin !== "default") ? ggCurFx().trail : col;
    const pfx = (gg.lastStandActive && gg.hp < 10) ? "ls_low_" : gg.lastStandActive ? "ls_" : gg.hp < 10 ? "low_" : "";
    const shk = (pfx && imgs[`gg_hero_${pfx}${hk}`]) ? `${pfx}${hk}` : hk;
    gg.afterimages.push({ x: gg.px, y: gg.py, hk: shk, flip: gg.facing < 0, life: 0.22, max: 0.22, col: tc });
  }
  function ggSpawnBolt() {
    if (!gg) return;
    const pts = [];
    let cx = 60 + Math.random() * (GG_ARENA_W - 120), cy = 0;
    pts.push([cx, cy]);
    for (let i = 0; i < 7; i++) { cy = Math.min(GG_FLOOR_Y, cy + 26 + Math.random() * 18); cx += (Math.random() * 2 - 1) * 28; pts.push([cx, cy]); }
    const cols = ["#ff47a6", "#8cd9ff", "#ffb840"];
    gg.bolts.push({ pts, life: 0.18, max: 0.18, col: cols[Math.floor(Math.random() * cols.length)] });
  }
  function pickGGArena(modeStr) {
    if (modeStr === "random") {
      const list = ["rift", "xmas", "exe", "backrooms", "sfoth"];
      if (window.GG_RULES) return list[window.GG_RULES.rngFor(gg.runSeed || "setup", "arena").index(list.length)];
      return list[Math.floor(Math.random() * list.length)];
    }
    return modeStr || "rift";
  }
  function cycleGGArena() {
    if (!gg) return;
    const idx = GG_ARENA_MODES.indexOf(gg.arenaMode || "rift");
    gg.arenaMode = GG_ARENA_MODES[(idx + 1) % GG_ARENA_MODES.length];
    gg.curArena = gg.arenaMode === "random" ? "rift" : gg.arenaMode;
    gg.backroomsDipT = 0; gg.backroomsDim = 0;
    playSfx("click", 1.15);
    ggPopup(gg.camX || CAM_W / 2, 42, `АРЕНА: ${GG_ARENA_LABELS[gg.arenaMode] || "РАЗЛОМ"}`, "#ffe073");
  }
  function launchGGDropkick() {
    if (!gg) return;
    const dirIn = (ggKeys.has("ArrowRight") || ggKeys.has("KeyD") ? 1 : 0) - (ggKeys.has("ArrowLeft") || ggKeys.has("KeyA") ? 1 : 0);
    if (dirIn !== 0) gg.facing = dirIn;
    const ch = Math.max(0, Math.min(1, gg.kickCharge || 0));
    const isCrowK = gg.heroSkin === "crow";
    gg.kickCharging = false; gg.kickCharge = 0; gg.kickChargeKey = "";
    gg.kickDmg = ch >= 0.62 ? (isCrowK ? 5 : 4) : ch >= 0.30 ? 3 : 2;
    gg.kickT = (isCrowK ? 0.30 : 0.28) + ch * 0.14;
    gg.kickDir = gg.facing;
    gg.vy = 0;
    gg.vx = gg.kickDir * ((isCrowK ? 495 : 420) + ch * (isCrowK ? 150 : 130));
    gg.shake = Math.max(gg.shake, 3 + ch * 5.0);
    const rcol = gg.kickDmg >= 4 ? (isCrowK ? "#ff2e47" : "#ffeb47") : gg.kickDmg === 3 ? "#ff8f3d" : "#ff5c6b";
    ggSpawnRing(gg.px, gg.py, rcol, 34 + ch * 18, 230, 2.5 + ch * 1.8);
    ggSpawnParticles(gg.px, gg.py, 12 + Math.floor(ch * 14), rcol, 60, 195, 60, 0.34, 2.6);
    if (gg.kickDmg >= 4) ggPopup(gg.px, gg.py - 24, isCrowK ? "ТЕНЕВОЙ КЛЕВОК!" : "MAX ДРОПКИК!", isCrowK ? "#ff475c" : "#fff057");
    playSfx("dropkick", (isCrowK ? 0.82 : 0.92) + ch * 0.28);
  }
  function makeGGSnowFlakes() {
    return Array.from({ length: 72 }, () => ({
      x: Math.random() * GG_ARENA_W, y: -10 + Math.random() * (GG_FLOOR_Y + 10),
      vy: 22 + Math.random() * 34, vx: (Math.random() * 2 - 1) * 16,
      s: 1.4 + Math.random() * 1.6, ph: Math.random() * Math.PI * 2,
    }));
  }
  function makeGGExeFlowers() {
    return [52, 128, 212, 294, 378, 480, 582, 668, 756, 842, 912].map((fx, i) => ({
      x: fx, h: i % 2 === 0 ? 54 + Math.random() * 50 : 34 + Math.random() * 28,
      r: i % 2 === 0 ? 9.5 + Math.random() * 4 : 7 + Math.random() * 3,
      ph: Math.random() * Math.PI * 2, blinkCd: 2.2 + Math.random() * 4.3, blinkT: 0,
    }));
  }
  function toggleGGTimeMoney() {
    if (!gg) return;
    gg.timeMoney = !gg.timeMoney;
    if (gg.timeMoney) {
      gg.endless = false; gg.bossRush = false; gg.dailyChallenge = false;
      gg.runSeed = ggMakeAutoSeed(); gg.seedSource = "auto";
      gg.timeMoneyTimer = GG_TIME_MONEY_DURATION;
      gg.timeMoneyMusicStage = 3; gg.timeMoneyMusicPosition = 0;
    }
    playSfx("click", gg.timeMoney ? 1.25 : 0.85);
    ggPopup(CAM_W / 2, 42, gg.timeMoney ? "ВРЕМЯ ДЕНЬГИ: 3 ВРАГА • 1:37 • ОДИН РАУНД" : "ВРЕМЯ ДЕНЬГИ: ВЫКЛ", gg.timeMoney ? "#ffd147" : "#bfd1eb");
  }
  function toggleGGEndless() {
    if (!gg) return;
    gg.endless = !gg.endless;
    if (gg.endless) gg.timeMoney = false;
    playSfx("click", gg.endless ? 1.25 : 0.85);
    ggPopup(CAM_W / 2, 42, `БЕСКОНЕЧНЫЙ РЕЖИМ: ${gg.endless ? "ВКЛ" : "ВЫКЛ"}`, gg.endless ? "#73f5ff" : "#ffb86b");
  }
  function ggTimeMoneyRemaining() {
    if (!gg) return 0;
    let count = (gg.enemies || []).reduce((sum, enemy) => sum + (enemy.dead ? 0 : 1), 0);
    count += (gg.pendingSpawns || []).length;
    count += (gg.ambushQueue || []).length;
    return count;
  }
  function ggTimeMoneyMusicElements() {
    if (timeMoneyLayersPlaying()) return timeMoneyLayerEls;
    return bgmEl ? [bgmEl] : [];
  }
  function ggSaveTimeMoneyMusicPosition() {
    if (!gg || !gg.timeMoney || currentBgm !== "survival") return;
    const elements = ggTimeMoneyMusicElements();
    if (!elements.length) return;
    try { gg.timeMoneyMusicPosition = Math.max(0, elements[0].currentTime || 0); } catch (_) {}
  }
  function ggSeekTimeMoneyMusic(position) {
    const elements = ggTimeMoneyMusicElements();
    if (!elements.length || currentBgm !== "survival") return;
    for (const a of elements) {
      const seek = () => {
        if (currentBgm !== "survival" || !elements.includes(a)) return;
        try { a.currentTime = Math.max(0, position || 0); } catch (_) {}
      };
      if (a.readyState >= 1) seek();
      else a.addEventListener("loadedmetadata", seek, { once: true });
    }
  }
  function ggTimeMoneyMusicVolume(stage = (gg && gg.timeMoneyMusicStage) || 1) {
    const def = GG_TIME_MONEY_MUSIC[stage] || GG_TIME_MONEY_MUSIC[1];
    return def.volume;
  }
  function ggApplyTimeMoneyMusic(force = false) {
    if (!gg || !gg.timeMoney) return;
    ggForceTimeMoneyMusicRate();
    if (currentBgm === "survival") ggSaveTimeMoneyMusicPosition();
    const count = ggTimeMoneyRemaining();
    const stage = window.GG_RULES ? window.GG_RULES.timeMoneyMusicStage(count) : (count >= 3 ? 3 : count === 2 ? 2 : 1);
    gg.timeMoneyMusicStage = stage;
    if (gg.phase !== "fight" || gg.paused) return;
    const trackChanged = currentBgm !== "survival" || !timeMoneyLayersPlaying();
    if (trackChanged) playTimeMoneyBgm(gg.timeMoneyMusicPosition || 0, stage);
    else clearBgmFade();
    // Never restart or seek on a kill. Only the audible part's gain changes;
    // all three clocks continue running at playbackRate 1.0.
    setTimeMoneyLayerVolumes(stage, ggTimeMoneyMusicVolume(stage));
    for (const a of timeMoneyLayerEls) {
      try {
        a.playbackRate = 1.0;
        if ("preservesPitch" in a) a.preservesPitch = true;
      } catch (_) {}
    }
    if (ggDistNode) { try { ggDistNode.curve = null; } catch (_) {} }
    if (ggLpfNode && audioCtx) {
      try { ggLpfNode.frequency.setTargetAtTime(20500, audioCtx.currentTime, 0.04); } catch (_) { ggLpfNode.frequency.value = 20500; }
    }
  }
  function ggUpdateTimeMoneyTimer(delta, active) {
    if (!gg || !gg.timeMoney) return false;
    const before = Number.isFinite(gg.timeMoneyTimer) ? gg.timeMoneyTimer : GG_TIME_MONEY_DURATION;
    gg.timeMoneyTimer = window.GG_RULES
      ? window.GG_RULES.timeMoneyTimerTick(before, delta, active)
      : (active ? Math.max(0, before - Math.max(0, delta)) : before);
    return active && gg.timeMoneyTimer <= 0;
  }
  function ggGloryKillsEnabled() {
    return !(gg && gg.extStore && gg.extStore.settings && gg.extStore.settings.glory_kills === false);
  }
  function toggleGGGloryKills() {
    ggExtEnsure();
    if (!gg.extStore.settings || typeof gg.extStore.settings !== "object") gg.extStore.settings = {};
    gg.extStore.settings.glory_kills = gg.extStore.settings.glory_kills === false;
    ggPersistStore();
    gg.saveNotice = `ГЛОРИ-КИЛЫ: ${gg.extStore.settings.glory_kills ? "ВКЛ" : "ВЫКЛ"}`;
    playSfx("click", gg.extStore.settings.glory_kills ? 1.15 : 0.85);
  }
  function startGGFromSetup() {
    if (!gg) return;
    if (gg.timeMoney) {
      // Time Money is a single round, not the 20-wave story campaign.
      startGGFight();
    } else {
      gg.phase = "cutscene"; gg.dlgIdx = 0; gg.dlgChars = 0;
      playSfx("click", 1.15);
    }
  }
  function restartGGTimeMoney() {
    if (!gg || !gg.timeMoney) return;
    gg.runSeed = ggMakeAutoSeed(); gg.seedSource = "auto";
    startGGFight();
  }
  function endGGTimeMoney(won, reason = "") {
    if (!gg || !gg.timeMoney || gg.phase === "time_money_result") return;
    gg.timeMoneyOutcome = won ? "clear" : (reason || "timeout");
    finalizeGGRunRecord(!!won);
    gg.phase = "time_money_result";
    gg.projs = []; gg.pendingSpawns = []; gg.ambushQueue = [];
    gg.paused = false;
    resetGGMusicFx();
    playBgm(won ? "gg_finale" : "gg_bad_ending");
    playSfx(won ? "powerup" : "hurt", won ? 1.15 : 0.8);
  }
  function toggleGGHardMode() {
    if (!gg) return;
    gg.hardMode = !gg.hardMode;
    playSfx(gg.hardMode ? "powerup" : "click", gg.hardMode ? 0.78 : 0.92);
    ggPopup(CAM_W / 2, 42, gg.hardMode ? "ХАРДМОД: ВКЛ (2× HP + АТАКИ)" : "ХАРДМОД: ВЫКЛ", gg.hardMode ? "#ff3d57" : "#bfd1eb");
  }

  function ggMakeAutoSeed() {
    const alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";
    const r = window.GG_RULES ? window.GG_RULES.rngFor(`${Date.now()}-${Math.floor(Math.random() * 0xffffffff)}`, "auto-seed") : null;
    let result = "";
    for (let i = 0; i < 8; i++) result += alphabet[r ? r.index(alphabet.length) : Math.floor(Math.random() * alphabet.length)];
    return result;
  }
  function ggCurrentMode() {
    return window.GG_RULES ? window.GG_RULES.modeFor(!!gg.endless, !!gg.bossRush, gg.dailyChallenge ? gg.dailyDate : "", !!gg.timeMoney) : (gg.timeMoney ? "time_money" : gg.bossRush ? "boss_rush" : gg.endless ? "endless" : "standard");
  }
  function ggMakeRunConfig(durationSec = 0) {
    return {
      hero_skin: gg.heroSkin, arena_mode: gg.arenaMode || "rift", cur_arena: gg.curArena || "rift",
      mode: ggCurrentMode(), hard_mode: !!gg.hardMode, mods: Object.assign({}, gg.mods || {}),
      seed: gg.runSeed || "", daily_date: gg.dailyChallenge ? (gg.dailyDate || "") : "", duration_sec: durationSec || 0,
    };
  }
  function ggResolveRunSeed() {
    if (!window.GG_RULES) return;
    if (gg.dailyChallenge) {
      if (!gg.dailyDate) gg.dailyDate = window.GG_RULES.localDate();
      gg.runSeed = window.GG_RULES.dailySeed(gg.dailyDate);
      gg.seedSource = "daily";
    } else if (!String(gg.runSeed || "").trim()) {
      gg.runSeed = ggMakeAutoSeed(); gg.seedSource = "auto";
    } else {
      gg.runSeed = window.GG_RULES.normalizeSeed(gg.runSeed);
    }
  }
  function ggPersistStore() {
    if (!gg || !window.GG_EXT) return false;
    const ok = window.GG_EXT.saveStore(gg.extStore);
    if (!ok) gg.saveNotice = "ОШИБКА СОХРАНЕНИЯ: данные не записаны";
    return ok;
  }

  function ggIntermissionMode() {
    const settings = gg && gg.extStore && gg.extStore.settings;
    return settings && settings.intermission_mode === "manual" ? "manual" : "auto";
  }
  function ggToggleIntermissionMode() {
    ggExtEnsure();
    if (!gg.extStore.settings || typeof gg.extStore.settings !== "object") gg.extStore.settings = {};
    const next = ggIntermissionMode() === "manual" ? "auto" : "manual";
    gg.extStore.settings.intermission_mode = next;
    gg.extStore.settings.auto_continue = next === "auto";
    gg.extStore.settings.intermission = true;
    ggPersistStore();
    gg.saveNotice = `ИНТЕРМИССИЯ: ${next === "auto" ? "АВТО" : "РУЧНО [SPACE]"}`;
    playSfx("click", 1.1);
  }
  function ggContinueIntermission() {
    if (gg.phase !== "fight" || !(gg.waveDelayT > 0) || ggIntermissionMode() !== "manual") return false;
    gg.waveDelayT = 0;
    materializeGGWave();
    playSfx("click", 1.2);
    return true;
  }
  function ggApplyDailyConfig(parsed) {
    gg.heroSkin = parsed.hero_skin; gg.arenaMode = parsed.arena_mode; gg.curArena = parsed.cur_arena;
    gg.hardMode = !!parsed.hard_mode; gg.mods = Object.assign({ melee_only: false, one_shot: false, turbo: false, no_heal: false }, parsed.mods || {});
    gg.dailyChallenge = true; gg.dailyDate = parsed.daily_date; gg.runSeed = parsed.seed; gg.seedSource = "share";
    gg.endless = false; gg.bossRush = false; gg.timeMoney = false; gg.saveNotice = `ЧЕЛЛЕНДЖ ИМПОРТИРОВАН: ${gg.dailyDate}`;
  }
  function ggBeginSeedEdit(mode = "seed") {
    if (!window.GG_RULES) return;
    if (mode === "code") {
      const code = window.prompt("Вставьте код ежедневного челленджа GG1:", "");
      if (code == null) return;
      const parsed = window.GG_RULES.parseShareCode(code);
      if (!Object.keys(parsed).length) { gg.saveNotice = "НЕВЕРНЫЙ КОД GG1"; return; }
      ggApplyDailyConfig(parsed); playSfx("click", 1.2); return;
    }
    const value = window.prompt("Собственный seed (до 32 символов; пусто — автоматический):", gg.runSeed || "");
    if (value == null) return;
    gg.runSeed = window.GG_RULES.normalizeSeed(value);
    gg.dailyChallenge = false;
    if (!gg.runSeed) { gg.runSeed = ggMakeAutoSeed(); gg.seedSource = "auto"; }
    else gg.seedSource = "custom";
    gg.dailyDate = window.GG_RULES.localDate();
    ggPopup(CAM_W / 2, 42, `СИД: ${gg.runSeed}`, "#8cefff");
  }
  function ggToggleDaily() {
    if (!window.GG_RULES) return;
    gg.dailyChallenge = !gg.dailyChallenge;
    if (gg.dailyChallenge) {
      gg.dailyDate = window.GG_RULES.localDate(); gg.runSeed = window.GG_RULES.dailySeed(gg.dailyDate); gg.seedSource = "daily";
      gg.endless = false; gg.bossRush = false; gg.timeMoney = false;
    } else { gg.runSeed = ggMakeAutoSeed(); gg.seedSource = "auto"; gg.dailyDate = window.GG_RULES.localDate(); }
    playSfx("click", gg.dailyChallenge ? 1.2 : 0.85);
    ggPopup(CAM_W / 2, 42, `ЕЖЕДНЕВНЫЙ ЧЕЛЛЕНДЖ: ${gg.dailyChallenge ? "ВКЛ" : "ВЫКЛ"}`, gg.dailyChallenge ? "#ffd147" : "#bfd1eb");
  }
  function ggNewAutoSeed() {
    gg.dailyChallenge = false; gg.runSeed = ggMakeAutoSeed(); gg.seedSource = "auto";
    ggPopup(CAM_W / 2, 42, `НОВЫЙ СИД: ${gg.runSeed}`, "#8cefff");
  }
  function ggShareDailyCode() {
    if (!gg.dailyChallenge || !window.GG_RULES) { gg.saveNotice = "ВКЛЮЧИТЕ ЕЖЕДНЕВНЫЙ ЧЕЛЛЕНДЖ [D]"; return; }
    const code = window.GG_RULES.shareCode(ggMakeRunConfig());
    if (!code) { gg.saveNotice = "НЕ ВОЗМОЖНО СОЗДАТЬ КОД"; return; }
    gg.saveNotice = `КОД: ${code}`;
    if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(code).catch(() => window.prompt("Скопируйте код челленджа:", code));
    else window.prompt("Скопируйте код челленджа:", code);
  }
  function ggOpenHistory() { ggExtEnsure(); gg.setupSub = "history"; gg.historyIdx = gg.historyIdx || 0; gg.historyPage = Math.floor(gg.historyIdx / 6); }

  function enterGunsawGauntlet(fromDev = true) {
    stopWellDoneVideo();
    mode = "gunsaw_gauntlet";
    returnToDev = !!fromDev;
    showOverlay(null);
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    touchControls.classList.remove("playing");
    const embers = Array.from({ length: 68 }, () => ({
      x: Math.random() * GG_ARENA_W, y: Math.random() * GG_FLOOR_Y,
      vy: -(9 + Math.random() * 19), vx: (Math.random() * 2 - 1) * 10,
      s: 1 + Math.random() * 1.5, a: 0.35 + Math.random() * 0.5,
      col: Math.random() < 0.5 ? "#ff528c" : "#ff9b42",
    }));
    gg = {
      phase: "setup", t: 0, dlgIdx: 0, dlgChars: 0, heroSkin: "rift",
      hitStop: 0, shake: 0, flashA: 0, flashCol: "#ffffff",
      px: 110, py: GG_FLOOR_Y - 16, vx: 0, vy: 0, facing: 1,
      onGround: true, prevOnGround: true, jumpsLeft: ggMaxJumps(),
      hp: GG_MAX_HP, hpDisp: GG_MAX_HP, energy: 50,
      invuln: 0, dashT: 0, dashCd: 0, dashDir: 1, kickT: 0, kickDir: 1,
      kickCharging: false, kickCharge: 0, kickChargeKey: "", kickDmg: 2,
      frostT: 0, webT: 0, webBreak: 0, webLastDir: 0, webWiggle: 0,
      blockT: 0, blockHitT: 0, blocking: false, parryT: 0, healT: 0, heroHurtT: 0, heroBlood: [],
      goT: 0, goTimer: 15.0, goZeroT: 0, goThud: false, goDust: [],
      rozaT: 0, rozaStep: 0, rozaPetals: [],
      watcherCheckT: 0, watcherKetchupT: 0, watcherTossed: false, watcherGulped: false, watcherBottles: [],
      waveR: -1, waveX: 0, waveY: 0,
      combo: 0, comboT: 0, score: 0,
      waveNum: 1, waveBannerT: 0, waveBannerTxt: "", waveBannerCol: "#ff618f",
      waveDelayT: 0, pendingWave: 0, pendingSpawns: [],
      lastStandUsed: false, lastStandActive: false, lastStandT: 0, lastStandStage: 0,
      toughMusicStarted: false, makeItCountStarted: false, camZoom: 1.0, camX: CAM_W / 2, camFocusX: CAM_W / 2, camFocusY: CAM_H / 2,
      arenaMode: "rift", curArena: "rift", snowFlakes: makeGGSnowFlakes(), exeFlowers: makeGGExeFlowers(),
      backroomsDipCd: 5.2, backroomsDipT: 0, backroomsDim: 0,
      winDlgIdx: 0, winDlgChars: 0, winWalking: false, winWalkT: 0,
      endless: false, bestWave: 1, timeMoney: false,
      timeMoneyTimer: GG_TIME_MONEY_DURATION, timeMoneyMusicStage: 3, timeMoneyMusicPosition: 0,
      runSeed: ggMakeAutoSeed(), seedSource: "auto", dailyChallenge: false, dailyDate: window.GG_RULES ? window.GG_RULES.localDate() : "",
      runFinalized: false, runStartedUnix: 0, runElapsed: 0, activeRunConfig: {},
      lastRecPrev: {}, lastRecFlags: {}, lastRunEntry: {}, saveNotice: "", historyIdx: 0, historyPage: 0,
      enemies: [], projs: [], capsules: [], popups: [],
      particles: [], afterimages: [], rings: [], flashes: [], bolts: [], embers, speechBubbles: [], delayedSays: [],
      gibs: [], yellowStains: [],
      specBands: new Array(16).fill(0), musicBass: 0, musicMid: 0, musicHigh: 0, beatPulse: 0, prevBass: 0,
      lowHpWarned: false, lowHpSayCd: 0,
      boltCd: 1.2, afterCd: 0,
      gkSpecies: "baron", gkT: 0, gkSel: 0, gkFromMenu: false, gkPrevPhase: "fight", gkSfxStage: 0,
    };
    playBgm("gunsaw_boss");
  }

  function ggExtEnsure() {
    if (!gg.mods) gg.mods = { melee_only: false, one_shot: false, turbo: false, no_heal: false };
    if (!gg.extStore && window.GG_EXT) {
      const info = window.GG_EXT.loadStoreWithStatus();
      gg.extStore = info.store;
      if (info.migrated && info.backup) ggPersistStore();
      else if (info.migrated) gg.saveNotice = "МИГРАЦИЯ: резервная копия не создана; исходник не удалён";
      else if (info.status === "corrupt") gg.saveNotice = "ПОВРЕЖДЁННЫЙ СЕЙВ: оригинал сохранён";
    } else if (!gg.extStore) {
      gg.extStore = window.GG_RULES ? window.GG_RULES.emptyStore() : { records: {}, legacy_records: {}, history: [], bestiary: {}, achs: {}, fx_skin: "default", settings: { glory_kills: true } };
    }
    if (!gg.extStore.settings || typeof gg.extStore.settings !== "object") gg.extStore.settings = {};
    if (gg.extStore.settings.glory_kills === undefined) gg.extStore.settings.glory_kills = true;
    if (!gg.rainDrops) {
      gg.rainDrops = Array.from({ length: 44 }, () => ({
        x: Math.random() * GG_ARENA_W, y: Math.random() * GG_FLOOR_Y,
        spd: 240 + Math.random() * 150, len: 7 + Math.random() * 7,
      }));
    }
  }
  function toggleGGMod(key) {
    ggExtEnsure();
    gg.mods[key] = !gg.mods[key];
    playSfx("click", gg.mods[key] ? 1.15 : 0.86);
  }
  function addGGStyle(act, basePts) {
    if (gg.phase !== "fight" || !window.GG_EXT) return;
    const mult = act === gg.lastStyleAct ? 0.45 : 1.0;
    gg.lastStyleAct = act;
    gg.stylePts = Math.min(145, (gg.stylePts || 0) + basePts * mult);
    gg.styleFlash = 0.35;
    const ri = window.GG_EXT.styleRankIdx(gg.stylePts);
    if (gg.runStats && ri > gg.runStats.maxRank) gg.runStats.maxRank = ri;
  }
  function recordGGBestiary(sid, field) {
    if (gg.phase === "sandbox") return;
    ggExtEnsure();
    gg.extStore.bestiary = gg.extStore.bestiary || {};
    if (!gg.extStore.bestiary[sid]) gg.extStore.bestiary[sid] = { kills: 0, deaths: 0 };
    gg.extStore.bestiary[sid][field] = (gg.extStore.bestiary[sid][field] || 0) + 1;
    ggPersistStore();
  }
  function finalizeGGRunRecord(won) {
    if (gg.phase === "sandbox" || gg.runFinalized || !window.GG_EXT || !window.GG_RULES) return;
    ggExtEnsure();
    gg.runFinalized = true;
    ggResolveRunSeed();
    if (!gg.activeRunConfig || !Object.keys(gg.activeRunConfig).length) gg.activeRunConfig = ggMakeRunConfig();
    const config = Object.assign({}, gg.activeRunConfig, { duration_sec: Math.floor(gg.runElapsed || 0) });
    const result = window.GG_RULES.applyRun(gg.extStore, config, gg.runStats || {}, gg.score || 0, gg.waveNum || 1, !!won, Math.floor(Date.now() / 1000));
    gg.extStore = result.store;
    gg.lastRecKey = result.key;
    gg.lastRecPrev = result.hadPrevious ? result.previous : {};
    gg.lastRecSnap = result.record;
    gg.lastRecFlags = result.flags;
    gg.lastRunEntry = result.entry;
    gg.lastRecIsNew = Object.values(result.flags).some(Boolean);
    ggPersistStore();
  }
  function ggCurFx() {
    ggExtEnsure();
    return (window.GG_EXT && window.GG_EXT.fxSkinDef(gg.extStore.fx_skin || "default")) || { id: "default", name: "КЛАССИКА", trail: "#73f0ff", saber: "#ffe04d", frame: "#73e0ff" };
  }
  function ggAchCount() {
    ggExtEnsure();
    return Object.values(gg.extStore.achs || {}).filter(Boolean).length;
  }
  function unlockGGAch(aid) {
    if (gg.phase === "sandbox" || !window.GG_EXT) return;
    ggExtEnsure();
    gg.extStore.achs = gg.extStore.achs || {};
    if (gg.extStore.achs[aid]) return;
    gg.extStore.achs[aid] = true;
    ggPersistStore();
    const df = window.GG_EXT.ACHIEVEMENTS.find((a) => a.id === aid);
    if (df) {
      gg.achToasts = gg.achToasts || [];
      gg.achToasts.push({ title: df.title, col: df.col, life: 3.4 });
      playSfx("one_up", 1.25);
    }
  }
  function cycleGGFxSkin() {
    if (!window.GG_EXT) return;
    ggExtEnsure();
    const cnt = ggAchCount();
    const avail = window.GG_EXT.FX_SKINS.filter((s) => cnt >= s.req).map((s) => s.id);
    if (!avail.length) avail.push("default");
    const idx = avail.indexOf(gg.extStore.fx_skin || "default");
    gg.extStore.fx_skin = avail[(idx + 1) % avail.length];
    ggPersistStore();
    playSfx("click", 1.15);
  }
  function toggleGGBossRush() {
    gg.bossRush = !gg.bossRush;
    if (gg.bossRush) { gg.endless = false; gg.timeMoney = false; }
    playSfx("click", gg.bossRush ? 1.2 : 0.85);
    ggPopup(CAM_W / 2, 42, gg.bossRush ? "БОСС-РАШ (15 ЭЛИТ): ВКЛ" : "БОСС-РАШ: ВЫКЛ", gg.bossRush ? "#ffd147" : "#ccc");
  }
  function spawnGGBarrelAt(bx, by, bkind) {
    const types = (window.GG_EXT && window.GG_EXT.BARREL_TYPES) || ["fire", "ice", "shock", "toxic"];
    const k = bkind || types[Math.floor(Math.random() * types.length)];
    gg.barrels = gg.barrels || [];
    gg.barrels.push({ x: bx, y: by, hp: 2, fuse: 0, flash: 0, dead: false, kind: k });
  }
  function spawnGGBarrels(count) {
    gg.barrels = [];
    const spots = [150, 320, 480, 640, 810];
    if (gg.phase === "fight" && gg.waveBarrelPlan && gg.waveBarrelPlan.length) {
      for (let i = 0; i < Math.min(count, gg.waveBarrelPlan.length); i++) {
        const entry = gg.waveBarrelPlan[i];
        let bx = spots[entry.spot % spots.length] + entry.offset;
        if (Math.abs(bx - gg.px) < 70) bx = Math.min(GG_ARENA_W - 60, Math.max(60, bx + (bx >= gg.px ? 140 : -140)));
        spawnGGBarrelAt(bx, GG_FLOOR_Y - 12, entry.kind);
      }
      gg.waveBarrelPlan = [];
      return;
    }
    for (let k = spots.length - 1; k > 0; k--) {
      const j = Math.floor(Math.random() * (k + 1));
      [spots[k], spots[j]] = [spots[j], spots[k]];
    }
    const types = ((window.GG_EXT && window.GG_EXT.BARREL_TYPES) || ["fire", "ice", "shock", "toxic"]).slice();
    for (let k = types.length - 1; k > 0; k--) {
      const j = Math.floor(Math.random() * (k + 1));
      [types[k], types[j]] = [types[j], types[k]];
    }
    for (let i = 0; i < Math.min(count, spots.length); i++) {
      let bx = spots[i] + (Math.random() * 52 - 26);
      if (Math.abs(bx - gg.px) < 70) bx = Math.min(GG_ARENA_W - 60, Math.max(60, bx + 140));
      spawnGGBarrelAt(bx, GG_FLOOR_Y - 12, types[i % types.length]);
    }
  }
  function damageGGBarrel(b, dmg) {
    if (b.dead) return;
    b.hp -= dmg; b.flash = 0.16;
    if (b.hp <= 0) explodeGGBarrel(b);
  }
  function triggerGGWatcher(mode, dur = 2.6) {
    if ((gg.watcherKetchupT || 0) > 0.2 && mode !== "ketchup") return;
    gg.watcherReactMode = mode;
    gg.watcherReactT = Math.max(gg.watcherReactT || 0, dur);
    const map = { rain: "watcher_rain", void: "watcher_void", hype: "watcher_hype", flower: "watcher_flower", cross: "watcher_cross", facepalm: "watcher_palm", laugh: "watcher_laugh" };
    if (map[mode]) unlockGGAch(map[mode]);
  }
  function explodeGGBarrel(b) {
    if (b.dead) return;
    b.dead = true;
    const bkind = b.kind || "fire";
    const wasChain = (b.fuse || 0) > 0;
    gg.shake = Math.max(gg.shake, 11);
    gg.camZoomKick = Math.max(gg.camZoomKick || 0, 0.052);
    gg.barrelAnims = gg.barrelAnims || [];
    gg.barrelAnims.push({ x: b.x, y: b.y - 4, kind: bkind, t: 0, dur: 0.42 });
    if (wasChain) unlockGGAch("chain_boom");
    triggerGGWatcher("laugh", 2.2);
    if (bkind === "ice") {
      gg.flashA = Math.max(gg.flashA, 0.24); gg.flashCol = "#8cf0ff";
      ggSpawnRing(b.x, b.y, "#85f0ff", 94, 340, 4.5);
      ggSpawnParticles(b.x, b.y, 22, "#c0faff", 60, 240, 140, 0.58, 2.8);
      gg.icePatches = gg.icePatches || [];
      gg.icePatches.push({ x: Math.max(36, Math.min(GG_ARENA_W - 36, b.x)), w: 110, life: 6.5 });
      if (gg.icePatches.length > 7) gg.icePatches.shift();
      playSfx("shockwave", 1.25);
      let frCnt = 0;
      for (const e of gg.enemies) {
        if (!e.dead && Math.hypot(e.x - b.x, e.y - b.y) <= 96) {
          if (e.id === "baron") unlockGGAch("freeze_baron");
          e.freezeT = 3.2; e.vx = 0;
          const wasA = !e.dead; hurtGGEnemy(e, 2, true);
          if (wasA && e.dead) {
            if (e.id === "roza") unlockGGAch("ice_roza");
            if (e.id === "dune") unlockGGAch("ice_dune");
            if (e.elite) unlockGGAch("elite_boom");
            if (gg.runStats) { gg.runStats.barrelKills++; if (gg.runStats.barrelKills >= 5) unlockGGAch("barrel_king"); if (gg.runStats.barrelKills >= 10) unlockGGAch("barrel_10"); }
          }
          frCnt++;
        }
      }
      if (frCnt >= 3) unlockGGAch("ice_breaker");
    } else if (bkind === "shock") {
      gg.flashA = Math.max(gg.flashA, 0.28); gg.flashCol = "#d9faff";
      ggSpawnRing(b.x, b.y, "#fff057", 90, 380, 4.2);
      ggSpawnParticles(b.x, b.y, 20, "#85f5ff", 75, 280, 90, 0.44, 2.4);
      playSfx("lightning", 1.28);
      const cands = gg.enemies.filter((e) => !e.dead && Math.hypot(e.x - b.x, e.y - b.y) <= 190).sort((a, c) => Math.hypot(a.x - b.x, a.y - b.y) - Math.hypot(c.x - b.x, c.y - b.y)).slice(0, 4);
      gg.shockArcs = gg.shockArcs || [];
      let prevX = b.x, prevY = b.y;
      cands.forEach((ce) => {
        if (ce.id === "baron") unlockGGAch("shock_baron");
        gg.shockArcs.push({ ax: prevX, ay: prevY, bx: ce.x, by: ce.y, life: 0.36 });
        prevX = ce.x; prevY = ce.y;
        ce.hurtT = Math.max(ce.hurtT || 0, 0.58); ce.shieldT = 0;
        const wasA = !ce.dead;
        hurtGGEnemy(ce, 4, true);
        if (wasA && ce.dead) {
          if (ce.id === "orange") unlockGGAch("shock_orange");
          if (ce.elite) unlockGGAch("elite_boom");
          if (gg.runStats) { gg.runStats.barrelKills++; if (gg.runStats.barrelKills >= 5) unlockGGAch("barrel_king"); if (gg.runStats.barrelKills >= 10) unlockGGAch("barrel_10"); }
        }
      });
      if (cands.length >= 3) unlockGGAch("shock_chain");
    } else if (bkind === "toxic") {
      gg.flashA = Math.max(gg.flashA, 0.20); gg.flashCol = "#8fff47";
      ggSpawnRing(b.x, b.y, "#94ff42", 78, 260, 4.0);
      ggSpawnParticles(b.x, b.y, 22, "#adff52", 45, 175, -40, 0.65, 2.8);
      gg.toxicClouds = gg.toxicClouds || [];
      gg.toxicClouds.push({ x: b.x, y: b.y - 4, r: 68, life: 5.5, tick: 0.15 });
      playSfx("shockwave", 0.72);
      for (const e of gg.enemies) {
        if (!e.dead && Math.hypot(e.x - b.x, e.y - b.y) <= 68) {
          if (e.id === "baron") unlockGGAch("toxic_baron");
          const wasA = !e.dead; hurtGGEnemy(e, 2, true);
          if (wasA && e.dead) {
            unlockGGAch("toxic_melt");
            if (e.id === "shelly") unlockGGAch("toxic_shelly");
            if (e.elite) unlockGGAch("elite_boom");
            if (gg.runStats) { gg.runStats.barrelKills++; if (gg.runStats.barrelKills >= 5) unlockGGAch("barrel_king"); if (gg.runStats.barrelKills >= 10) unlockGGAch("barrel_10"); }
          }
        }
      }
    } else {
      gg.flashA = Math.max(gg.flashA, 0.30); gg.flashCol = "#ff8f29";
      ggSpawnRing(b.x, b.y, "#ff731f", 86, 360, 5.5);
      ggSpawnRing(b.x, b.y, "#ffeb61", 54, 280, 3.0);
      ggSpawnParticles(b.x, b.y, 28, "#ff8a24", 70, 270, 260, 0.62, 3.2);
      ggSpawnParticles(b.x, b.y, 14, "#fff075", 40, 200, 120, 0.42, 2.4);
      playSfx("shockwave", 0.88);
      let killedAny = false;
      for (const e of gg.enemies) {
        if (!e.dead && Math.hypot(e.x - b.x, e.y - b.y) <= 84) {
          if (e.elite) e.shieldT = 0;
          const wasAlive = !e.dead;
          hurtGGEnemy(e, 6, true);
          if (wasAlive && e.dead) {
            killedAny = true;
            if (e.id === "milky") unlockGGAch("fire_milky");
            if (e.elite) unlockGGAch("elite_boom");
            if (gg.runStats) { gg.runStats.barrelKills++; if (gg.runStats.barrelKills >= 5) unlockGGAch("barrel_king"); if (gg.runStats.barrelKills >= 10) unlockGGAch("barrel_10"); }
          }
        }
      }
      if (killedAny) addGGStyle("barrel_kill", 22);
    }
    for (const ob of gg.barrels || []) {
      if (ob !== b && !ob.dead && Math.hypot(ob.x - b.x, ob.y - b.y) <= 92) ob.fuse = Math.max(ob.fuse || 0, 0.01);
    }
    if (bkind === "fire" && gg.phase === "fight" && Math.hypot(gg.px - b.x, gg.py - b.y) <= 54) {
      unlockGGAch("self_boom");
      triggerGGWatcher("facepalm", 2.8);
      damageGGHero("baron", 1, b.x);
    }
  }
  function saveGGPhotoShot() {
    try {
      const a = document.createElement("a");
      a.download = `rift_photo_${Date.now()}.png`;
      a.href = canvas.toDataURL("image/png");
      a.click();
      gg.photoMsg = "ФОТО СОХРАНЕНО: rift_photo.png";
      gg.photoMsgT = 2.6;
      unlockGGAch("paparazzi");
      playSfx("click", 1.35);
    } catch (_e) {}
  }
  function makeGGEnemy(sid, sp, sx, sy, mhp, sm, isElite, waveMulti) {
    return {
      id: sid, sp, x: sx, y: sy, vx: 0, vy: 0, dir: -1,
      hp: mhp, maxHp: mhp, spdMult: sm,
      state: "alert", stT: 0.55, atkCd: (sp.atkCd * (0.55 + Math.random() * 0.6)) / sm,
      burst: 0, burstT: 0, flash: 0, dead: false, deadT: 0,
      tongueT: 0, tongueLen: 0, tongueAng: 0, kickCd: 0.4 + Math.random() * 0.8, hmVolleyCd: 3.2 + Math.random() * 2.0, rage: false,
      jumpCd: 0.6 + Math.random() * 1.2, dodgeCd: 0.8 + Math.random() * 1.4, dropT: 0, sayCd: 1.2 + Math.random() * 1.8,
      aliveT: 0, longAliveSaid: false, lastOneSaid: false, waveMulti, panicT: 0, hurtT: 0, grounded: false,
      elite: !!isElite, eliteCd: 2.2 + Math.random() * 1.2, laserT: 0, laserAng: 0, shieldT: 0, bandaged: false, bandageT: 0, isPanicking: false,
      wallBounceT: 0, wallBounceDir: 1, wallBounceRetreatDir: 1, wallBounceTargetX: 0, wallBounceEdge: false, wallBounceSpeed: GG_TIME_MONEY_WALL_BOUNCE_SPEED, wallBounceCrossed: false, wallBounceCd: 0,
    };
  }
  function enterGGSandbox() {
    ggExtEnsure();
    gg.timeMoney = false;
    gg.sbSel = gg.sbSel || 0;
    gg.sbAi = gg.sbAi !== undefined ? gg.sbAi : true;
    gg.sbPanelOpen = true;
    startGGFight();
    gg.phase = "sandbox";
    unlockGGAch("lab_rat");
    gg.waveNum = 1; gg.waveDelayT = 0; gg.pendingSpawns = []; gg.ambushQueue = [];
    gg.waveEvent = ""; gg.waveBannerT = 0;
    gg.enemies = []; gg.projs = []; gg.icePatches = []; gg.webTraps = []; gg.capsules = []; gg.nutGifts = [];
    spawnGGBarrels(2);
    spawnGGSandboxEnemy(GUNSAW_ORDER[gg.sbSel], false);
    playSfx("click", 1.1);
  }
  function spawnGGSandboxEnemy(sid, asElite) {
    const sp = GUNSAW_SPECIES[sid];
    let sx = Math.min(GG_ARENA_W - 56, Math.max(56, gg.px + gg.facing * 135));
    if (Math.abs(sx - gg.px) < 75) sx = Math.min(GG_ARENA_W - 56, Math.max(56, gg.px - gg.facing * 135));
    let bhp = sp.hp + (sid === "baron" ? 2 : 0);
    if (asElite) bhp = Math.max(10, bhp * 3);
    if (gg.hardMode) bhp *= 2;
    const en = makeGGEnemy(sid, sp, sx, GG_FLOOR_Y - 14, bhp, 1.0, asElite, false);
    gg.enemies.push(en);
    ggEnemySay(en, "spawn", true);
    ggSpawnRing(sx, GG_FLOOR_Y - 14, sp.color, 36, 175, 2.5);
    playSfx(asElite ? "lightning" : "click", 1.1);
  }
  function clickGGSandboxUI(mx, my) {
    if (my < 24) {
      if (mx >= 496 && mx <= 574) { gg.sbPanelOpen = !gg.sbPanelOpen; return true; }
      return false;
    }
    if (!gg.sbPanelOpen || my > 72) return false;
    if (my <= 48) {
      if (mx >= 10 && mx <= 30) { gg.sbSel = (gg.sbSel - 1 + GUNSAW_ORDER.length) % GUNSAW_ORDER.length; return true; }
      if (mx >= 162 && mx <= 182) { gg.sbSel = (gg.sbSel + 1) % GUNSAW_ORDER.length; return true; }
      if (mx >= 188 && mx <= 250) { spawnGGSandboxEnemy(GUNSAW_ORDER[gg.sbSel], false); return true; }
      if (mx >= 254 && mx <= 310) { spawnGGSandboxEnemy(GUNSAW_ORDER[gg.sbSel], true); return true; }
      if (mx >= 314 && mx <= 370) {
        const types = (window.GG_EXT && window.GG_EXT.BARREL_TYPES) || ["fire", "ice", "shock", "toxic"];
        spawnGGBarrelAt(Math.min(GG_ARENA_W - 56, Math.max(56, gg.px + gg.facing * 76)), GG_FLOOR_Y - 12, types[(gg.sbBarrelIdx || 0) % types.length]);
        return true;
      }
      if (mx >= 374 && mx <= 436) { gg.sbAi = !gg.sbAi; playSfx("click", gg.sbAi ? 1.1 : 0.8); return true; }
      if (mx >= 440 && mx <= 498) { gg.enemies = []; gg.projs = []; gg.webTraps = []; gg.icePatches = []; return true; }
      if (mx >= 502 && mx <= 570) { gg.enemies.forEach((en) => { if (!en.dead) ggEnemySay(en, gg.sbAi ? "attack" : "death", true); }); return true; }
    } else if (my <= 70) {
      if (mx >= 10 && mx <= 102) { toggleGGHeroSkin(); gg.hp = ggMaxHp(); gg.hpDisp = gg.hp; gg.energy = 100; return true; }
      if (mx >= 108 && mx <= 194) { gg.hp = ggMaxHp(); gg.energy = 100; return true; }
      if (mx >= 200 && mx <= 292) { cycleGGArena(); return true; }
      if (mx >= 298 && mx <= 406) {
        const ord = (window.GG_EXT && window.GG_EXT.EVENT_ORDER) || ["", "blackout", "blood_rain"];
        gg.waveEvent = ord[(ord.indexOf(gg.waveEvent || "") + 1) % ord.length];
        return true;
      }
      if (mx >= 412 && mx <= 486) {
        const types = (window.GG_EXT && window.GG_EXT.BARREL_TYPES) || ["fire", "ice", "shock", "toxic"];
        gg.sbBarrelIdx = ((gg.sbBarrelIdx || 0) + 1) % types.length;
        spawnGGBarrels(3);
        return true;
      }
      if (mx >= 492 && mx <= 570) { gg.phase = "setup"; gg.setupSub = ""; return true; }
    }
    return true;
  }

  function startGGFight() {
    ggExtEnsure();
    ggResolveRunSeed();
    gg.runFinalized = false;
    gg.runStartedUnix = Math.floor(Date.now() / 1000);
    gg.runElapsed = 0;
    gg.timeMoneyTimer = GG_TIME_MONEY_DURATION;
    gg.timeMoneyMusicStage = 3; gg.timeMoneyMusicPosition = 0;
    gg.timeMoneyOutcome = ""; gg.gkTimeMoneyRun = false;
    gg.lastRecPrev = {}; gg.lastRecFlags = {}; gg.lastRunEntry = {};
    gg.phase = "fight";
    gg.stylePts = 0; gg.lastStyleAct = ""; gg.styleFlash = 0;
    gg.runStats = { kills: 0, overkills: 0, parries: 0, barrelKills: 0, eliteKills: 0, saberSlices: 0, maxCombo: 0, maxRank: 0, dmgTaken: 0 };
    gg.lastRecIsNew = false;
    gg.barrels = []; gg.barrelAnims = []; gg.icePatches = []; gg.webTraps = []; gg.toxicClouds = []; gg.shockArcs = []; gg.goldCoins = []; gg.waveEvent = ""; gg.ambushQueue = []; gg.ambushT = 0;
    gg.paused = false; gg.photoHideHud = false; gg.photoZoom = 1.0; gg.photoPanX = 0; gg.photoPanY = 0; gg.photoMsg = ""; gg.photoMsgT = 0; gg.achToasts = [];
    gg.spotX = 280; gg.spotDir = 1; gg.camZoomKick = 0; gg.finSlowT = 0; gg.finSlowUsed = false; gg.traumaA = 0; gg.hbCd = 0;
    gg.px = 110; gg.py = GG_FLOOR_Y - 16; gg.vx = 0; gg.vy = 0; gg.facing = 1;
    gg.onGround = true; gg.prevOnGround = true; gg.jumpsLeft = ggMaxJumps();
    gg.hp = ggMaxHp(); gg.hpDisp = gg.hp; gg.energy = 50;
    gg.nutRamT = 0; gg.nutRamDir = 1; gg.nutSlashT = 0; gg.nutSlashCd = 0; gg.nutSlashDir = 1; gg.nutSlashHits = []; gg.nutTauntCd = 0; gg.nutMusicLow = false; gg.nutGifts = [];
    gg.oneXWaves = []; gg.oneXSwords = []; gg.oneXMinions = []; gg.oneXSlashT = 0; gg.oneXThrowT = 0; gg.oneXEyeAnimT = 0; gg.oneXSummonT = 0; gg.oneXMassCd = 0; gg.oneXEntangleCd = 0; gg.oneXEyeCd = 0; gg.oneXEyeT = 0;
    gg.invuln = 0; gg.dashT = 0; gg.dashCd = 0; gg.kickT = 0;
    gg.kickCharging = false; gg.kickCharge = 0; gg.kickChargeKey = ""; gg.kickDmg = 2;
    gg.frostT = 0; gg.webT = 0; gg.webBreak = 0; gg.webLastDir = 0; gg.webWiggle = 0;
    gg.blockT = 0; gg.blockHitT = 0; gg.blocking = false; gg.parryT = 0; gg.healT = 0; gg.heroHurtT = 0; gg.heroBlood = [];
    gg.goT = 0; gg.goTimer = 15.0; gg.goZeroT = 0; gg.goThud = false; gg.goDust = [];
    gg.rozaT = 0; gg.rozaStep = 0; gg.rozaPetals = [];
    gg.watcherCheckT = 0; gg.watcherKetchupT = 0; gg.watcherTossed = false; gg.watcherGulped = false; gg.watcherBottles = [];
    gg.watcherReactMode = ""; gg.watcherReactT = 0;
    gg.waveDmgTaken = 0; gg.noHitStreak = 0; gg.dashCnt = 0; gg.airKills = 0; gg.nutSlashKills = 0; gg.goldCoinsGot = 0;
    gg.waveR = -1;
    gg.combo = 0; gg.comboT = 0; gg.score = 0; gg.waveNum = 1;
    gg.waveDelayT = 0; gg.pendingWave = 0; gg.pendingSpawns = []; gg.waveBarrelPlan = [];
    gg.lastStandUsed = false; gg.lastStandActive = false; gg.lastStandT = 0; gg.lastStandStage = 0;
    gg.toughMusicStarted = false; gg.makeItCountStarted = false;
    gg.curArena = pickGGArena(gg.arenaMode || "rift");
    gg.activeRunConfig = ggMakeRunConfig();
    gg.backroomsDipCd = 4.5 + Math.random() * 3.5; gg.backroomsDipT = 0; gg.backroomsDim = 0;
    gg.camZoom = 1.0; gg.camX = Math.max(CAM_W / 2, Math.min(GG_ARENA_W - CAM_W / 2, gg.px));
    gg.camFocusX = gg.camX; gg.camFocusY = CAM_H / 2;
    gg.lowHpWarned = false; gg.lowHpSayCd = 0;
    gg.enemies = []; gg.projs = []; gg.capsules = []; gg.popups = [];
    gg.particles = []; gg.afterimages = []; gg.rings = []; gg.flashes = []; gg.bolts = []; gg.speechBubbles = []; gg.delayedSays = [];
    gg.gibs = []; gg.yellowStains = [];
    resetGGMusicFx();
    if (gg.timeMoney) playTimeMoneyBgm(0, 3);
    else playBgm(gg.heroSkin === "1x" ? "gg_1x_main" : gg.heroSkin === "nut" ? "gg_nut_main" : "gunsaw_boss");
    gg.flashA = 0.85; gg.flashCol = "#ff4059";
    ggSpawnBolt();
    queueGGWave(1, 1.4);
    if (gg.timeMoney) ggApplyTimeMoneyMusic(true);
  }

  function buildGGWaveList(wnum) {
    ggResolveRunSeed();
    return window.GG_RULES.buildWave(gg.runSeed, wnum, ggCurrentMode(), gg.curArena || "rift").ids;
  }

  function queueGGWave(wnum, delaySec = 2.5) {
    gg.waveNum = wnum;
    gg.pendingWave = wnum;
    gg.waveDelayT = delaySec;
    gg.pendingSpawns = [];
    if (wnum > gg.bestWave) gg.bestWave = wnum;

    // Heal +5 HP every 5 cleared waves (entering wave 6, 11, 16, 21...)!
    if (wnum > 1 && (wnum - 1) % 5 === 0) {
      gg.hp = Math.min(ggMaxHp(), gg.hp + 5);
      gg.healT = Math.max(gg.healT || 0, 0.90);
      ggSpawnRing(gg.px, gg.py, "#ffeb52", 48, 200, 3);
      ggSpawnParticles(gg.px, gg.py, 18, "#73ffb8", 40, 150, 80, 0.55, 2.5);
      ggPopup(gg.px, gg.py - 26, `+5 HP (ВОЛНА ${wnum - 1})`, "#73ffc2");
      playSfx("one_up", 1.15);
    }

    ggResolveRunSeed();
    const plan = window.GG_RULES.buildWave(gg.runSeed, wnum, ggCurrentMode(), gg.curArena || "rift");
    const row = plan.ids;
    const isBoss = !gg.timeMoney && (gg.bossRush || wnum === 20 || wnum % 5 === 0);
    const hpBonus = gg.timeMoney ? (window.GG_RULES ? window.GG_RULES.TIME_MONEY_HP_BONUS : 30) : Math.floor(wnum / 6);
    const sm = 1 + Math.min(0.85, (wnum - 1) * 0.032);
    gg.waveBarrelPlan = plan.barrels.map((entry) => Object.assign({}, entry));
    plan.spawns.forEach((spawnPlan) => {
      const sid = spawnPlan.id;
      const sp = GUNSAW_SPECIES[sid];
      const mhp = sp.hp + (sid === "baron" ? 2 : 0) + hpBonus;
      const spPt = GG_SPAWN_PTS[spawnPlan.point % GG_SPAWN_PTS.length];
      const sx = Math.min(GG_ARENA_W - 42, Math.max(42, spPt.x + spawnPlan.offset));
      const sy = spPt.y;
      gg.pendingSpawns.push({ id: sid, sp, x: sx, y: sy, hp: mhp, spdMult: sm });
    });
    gg.waveEvent = plan.event; gg.ambushQueue = []; gg.ambushT = 0; gg.icePatches = []; gg.webTraps = []; gg.toxicClouds = []; gg.goldCoins = []; gg.finSlowUsed = false;
    gg.waveBannerT = delaySec + 1.4;
    if (gg.timeMoney) { gg.waveBannerTxt = "ВРЕМЯ ДЕНЬГИ • 3 ВРАГА • 1:37"; gg.waveBannerCol = "#ffd147"; }
    else if (gg.bossRush) { gg.waveBannerTxt = `БОСС-РАШ • ДУЭЛЬ ${wnum} / 15`; gg.waveBannerCol = "#ffd147"; }
    else if (wnum === 20) { gg.waveBannerTxt = "ФИНАЛЬНАЯ ВОЛНА 20 / 20"; gg.waveBannerCol = "#ffc73d"; }
    else if (wnum > GG_TOTAL_WAVES) { gg.waveBannerTxt = `БЕСКОНЕЧНО • ВОЛНА ${wnum}`; gg.waveBannerCol = "#8cefff"; }
    else if (isBoss) { gg.waveBannerTxt = `ЭЛИТНАЯ ВОЛНА ${wnum} / ${GG_TOTAL_WAVES}`; gg.waveBannerCol = "#ff6b42"; }
    else { gg.waveBannerTxt = `ВОЛНА ${wnum} / ${GG_TOTAL_WAVES}`; gg.waveBannerCol = "#ff618f"; }
    const evLbl = (window.GG_EXT && window.GG_EXT.EVENT_LABELS && window.GG_EXT.EVENT_LABELS[gg.waveEvent]) || "";
    if (evLbl) {
      gg.waveBannerTxt += ` • ${evLbl}`;
      gg.waveBannerCol = ({ blackout: "#bf94ff", blood_rain: "#ff3d52", ambush: "#ffa83d", low_grav: "#73f5ff", storm: "#a6d1ff", phantoms: "#c28cff", gold_rush: "#ffe64d" })[gg.waveEvent] || gg.waveBannerCol;
    }
  }

  function materializeGGWave() {
    const wnum = gg.pendingWave;
    const isBoss = !gg.timeMoney && (gg.bossRush || wnum === 20 || wnum % 5 === 0);
    const n = gg.pendingSpawns.length;
    spawnGGBarrels(isBoss ? 3 : 2);
    const eliteIdx = (isBoss && n > 0) ? n - 1 : -1;
    const built = gg.pendingSpawns.map((ps, i) => {
      const { id: sid, sp, x: sx, y: sy, hp: mhpRaw, spdMult: sm } = ps;
      const isEl = gg.bossRush || (i === eliteIdx);
      let mhp = mhpRaw * (gg.hardMode ? 2 : 1);
      if (isEl) mhp = Math.max(10, Math.round(mhp * (gg.bossRush ? 2.2 : 2.6)));
      if (gg.mods && gg.mods.one_shot) mhp = 1;
      const en = makeGGEnemy(sid, sp, sx, sy, mhp, sm, isEl, n >= 2);
      if (gg.timeMoney) {
        // The mode is faster and more evasive, but never adds a fourth enemy.
        en.atkCd *= 0.80;
        en.jumpCd *= 0.65;
        en.dodgeCd *= 0.70;
      }
      if (gg.bossRush && sid === "baron") en.finalBoss = true;
      return en;
    });
    if (gg.waveEvent === "phantoms" && built.length > 0) {
      for (let pi = 0; pi < 2; pi++) {
        const orig = built[pi % built.length];
        const psx = Math.min(GG_ARENA_W - 46, Math.max(46, orig.x + (pi === 0 ? -72 : 72)));
        const ph = makeGGEnemy(orig.id, orig.sp, psx, orig.y, 1, 1.05, false, false);
        ph.phantom = true;
        built.push(ph);
      }
    }
    if (gg.waveEvent === "ambush" && built.length > 2) {
      built.forEach((en, i) => {
        if (i < 2) { gg.enemies.push(en); ggEnemySay(en, "spawn", true); ggSpawnRing(en.x, en.y, en.sp.color, 36, 175, 2.5); }
        else gg.ambushQueue.push(en);
      });
      gg.ambushT = 1.4;
    } else {
      built.forEach((en, i) => {
        gg.enemies.push(en);
        if (i === 0 || (n >= 4 && i === n - 1)) ggEnemySay(en, "spawn", true);
        ggSpawnRing(en.x, en.y, en.elite ? "#ffd13d" : en.sp.color, en.elite ? 48 : 36, 175, en.elite ? 3.2 : 2.5);
        ggSpawnParticles(en.x, en.y, en.elite ? 14 : 10, en.sp.color, 35, 130, 110, 0.42, 2.4);
      });
    }
    if (gg.timeMoney && gg.waveEvent && built.length) {
      // Each Time Money event gets its own survival reaction, never a battle line.
      ggEnemySay(built[0], gg.waveEvent, true);
    }
    gg.pendingSpawns = [];
    gg.waveBannerT = Math.max(gg.waveBannerT, 1.8);
    if (wnum > 1 && (isBoss || wnum > GG_TOTAL_WAVES) && !(gg.mods && gg.mods.no_heal) && Math.random() < 0.20) {
      gg.capsules.push({ x: GG_ARENA_W / 2 + (Math.random() * 400 - 200), y: 90, vy: 0, life: 12 });
    }
    ggSpawnBolt();
    playSfx("lightning", isBoss ? 1.15 : 1.0);
    gg.shake = isBoss ? 7 : 4.5;
  }

  function triggerGGLastStand() {
    ggSaveTimeMoneyMusicPosition();
    gg.lastStandUsed = true;
    gg.lastStandActive = true;
    gg.lastStandStage = 0;
    gg.lastStandT = 0;
    gg.phase = "last_stand";
    gg.hp = 1;
    gg.vx = 0; gg.vy = 0; gg.kickT = 0; gg.kickCharging = false; gg.kickCharge = 0; gg.dashT = 0;
    gg.webT = 0; gg.webBreak = 0; gg.webLastDir = 0; gg.webWiggle = 0;
    gg.blockT = 0; gg.blockHitT = 0; gg.blocking = false; gg.parryT = 0; gg.healT = 0; gg.heroHurtT = 0;
    gg.camFocusX = gg.px; gg.camFocusY = gg.py - 10;
    gg.projs = [];
    gg.shake = 0; gg.flashA = 0.45; gg.flashCol = "#ffe673";
    playSfx("tick", 0.72);
  }

  const GG_WIN_DIALOGUE = [
    { who: "baron", name: "БАРОН", col: "#ffb840", txt: "Фух... этот шрам и за шесть дней не сойдёт... Ты заслужил тишину, путник." },
    { who: "roza", name: "РОЗА", col: "#ff73bf", txt: "Б-больше никто не стреляет... даже холод отступает. Спасибо... что не добил нас со зла." },
    { who: "experiment", name: "ЭКСПЕРИМЕНТ", col: "#f2e659", txt: "Впервые... не мясорубка Компании. Нам пора. И не забывай — шоколад нам нельзя!" },
    { who: "hero", name: "ГЕРОЙ", col: "#73f5ff", txt: "Разлом закрывается. Мне пора возвращаться домой." },
    { who: "baron", name: "БАРОН", col: "#ffb840", txt: "Иди с миром. Там, за краем неба... ждёт твой закат." },
    { who: "hero", name: "ГЕРОЙ", col: "#73f5ff", txt: "Покойтесь с миром... совианцы Разлома." },
  ];

  function startGGWinCutscene() {
    gg.traumaA = 0;
    if (window.GG_EXT && window.GG_EXT.setHeartbeat) window.GG_EXT.setHeartbeat(0, true);
    gg.phase = "win_cutscene";
    gg.winDlgIdx = 0; gg.winDlgChars = 0; gg.winWalking = false; gg.winWalkT = 0;
    gg.projs = []; gg.enemies = [];
    gg.camZoom = 1.0; gg.camFocusX = CAM_W / 2; gg.camFocusY = CAM_H / 2;
    gg.px = 148; gg.py = GG_FLOOR_Y - 16; gg.facing = 1;
    gg.flashA = 0.65; gg.flashCol = "#ffd66b";
    resetGGMusicFx();
    playBgm("gg_finale");
  }

  function enterGGWin() {
    gg.phase = "win";
    finalizeGGRunRecord(true);
    gg.flashA = 0.75; gg.flashCol = "#ffe659";
    ggSpawnParticles(CAM_W / 2, CAM_H * 0.45, 45, "#ffeb59", 60, 260, 140, 0.85, 3);
    resetGGMusicFx();
    playBgm("gg_good_ending");
  }

  function enterGGGameover() {
    gg.phase = "gameover";
    finalizeGGRunRecord(false);
    gg.goT = 0;
    gg.goTimer = 15.0;
    gg.goZeroT = 0;
    gg.goThud = false;
    gg.goDust = [];
    gg.rozaT = 0;
    gg.rozaStep = 0;
    gg.rozaPetals = [];
    gg.camZoom = 1.0;
    gg.camFocusX = CAM_W / 2;
    gg.camFocusY = CAM_H / 2;
    resetGGMusicFx();
    playBgm("gg_bad_ending");
  }

  function enterGGRozaEnding() {
    gg.phase = "roza_ending";
    gg.rozaT = 0;
    gg.rozaStep = 0;
    gg.rozaPetals = [];
    for (let i = 0; i < 18; i++) {
      gg.rozaPetals.push({
        x: 24 + Math.random() * (CAM_W - 48),
        y: 108 + Math.random() * (CAM_H - 118),
        vy: 10 + Math.random() * 16,
        ph: Math.random() * Math.PI * 2,
        sz: 1.6 + Math.random() * 1.2,
        heart: i % 2 === 0,
      });
    }
    gg.shake = 3.5;
    gg.flashA = 0.35;
    gg.flashCol = "#ff5cad";
    playSfx("lightning", 0.72);
    gg.camZoom = 1.0;
    gg.camFocusX = CAM_W / 2;
    gg.camFocusY = CAM_H / 2;
  }

  function finishGGLastStand() {
    gg.lastStandStage = 1;
    gg.hp = ggMaxHp();
    gg.energy = 100;
    gg.frostT = 0; gg.webT = 0; gg.webBreak = 0; gg.webLastDir = 0; gg.webWiggle = 0;
    gg.invuln = 3.0;
    gg.camZoom = 1.0; gg.camX = Math.max(CAM_W / 2, Math.min(GG_ARENA_W - CAM_W / 2, gg.px));
    gg.camFocusX = gg.camX; gg.camFocusY = CAM_H / 2;
    gg.phase = "fight";
    if (gg.timeMoney) {
      // Do not restart or replace Survival; restore only the current layer.
      ggApplyTimeMoneyMusic();
    } else {
      resetGGMusicFx();
      playBgm("gg_last_stand");
    }
    ggPopup(gg.px, gg.py - 28, "ПОСЛЕДНИЙ СТЕНД!  HP МАКС.", "#ffeb57");
  }

  function triggerGGGloryKill(sid, fromMenu = false) {
    if (!gg || !ggGloryKillsEnabled()) return;
    ggSaveTimeMoneyMusicPosition();
    gg.gkTimeMoneyRun = !!(gg.timeMoney && !fromMenu);
    gg.traumaA = 0;
    if (window.GG_EXT && window.GG_EXT.setHeartbeat) window.GG_EXT.setHeartbeat(0, true);
    gg.gkSpecies = GG_GLORY_KILLS[sid] ? sid : "baron";
    gg.gkFromMenu = !!fromMenu;
    gg.gkSfxStage = 0;
    gg.phase = "glory_kill";
    gg.gkT = 0;
    gg.kickCharging = false; gg.kickCharge = 0; gg.kickT = 0;
    gg.camZoom = 1.0; gg.camFocusX = CAM_W / 2; gg.camFocusY = CAM_H / 2;
    gg.shake = 10;
    gg.flashA = 0.72;
    gg.flashCol = GG_GLORY_KILLS[gg.gkSpecies].col;
    gg.projs = [];
    playSfx("glory_kill", 1.0);
  }

  function finishGGGloryKill() {
    if (!gg) return;
    if (gg.gkTimeMoneyRun) {
      gg.gkTimeMoneyRun = false;
      endGGTimeMoney(false, "death");
    } else if (gg.gkFromMenu) gg.phase = "gk_menu";
    else enterGGGameover();
  }

  function ggPopup(x, y, txt, col) {
    // Keep Rift combat screen clean: show floating toasts only inside the pre-Rift setup screen!
    if (!gg || gg.phase !== "setup") return;
    gg.popups.push({ x, y, txt, col, life: 0.85 });
  }

  function addGGYellowStain(x, y, w, minX = 0, maxX = GG_ARENA_W) {
    if (gg.yellowStains.length >= 200) gg.yellowStains.shift();
    const sw = Math.max(4, Math.min(24, w));
    const sx = Math.max(minX, Math.min(Math.max(minX, maxX - sw), x - sw * 0.5));
    const pal = ["#ffe029", "#f2b800", "#fff26b", "#d18f00"];
    gg.yellowStains.push({
      x: sx, y, w: sw, h: 2.2 + Math.random() * 2.3,
      col: pal[Math.floor(Math.random() * pal.length)],
      life: 26 + Math.random() * 12,
    });
  }
  function spawnGGYellowGibs(x, y) {
    const pal = ["#fff275", "#ffdc2e", "#f5b800", "#db9400", "#996100"];
    // Stylized organ burst inspired by Gunsaw Character Organs (kidney renders BEHIND!)
    const organPlan = [
      "kidney", "kidney", "brain", "heart", "lungs",
      "liver", "spleen", "intestine", "stomach", "rib", "skull_chip",
      "gore", "gore", "gore", "bone", "bone",
    ];
    for (let i = 0; i < organPlan.length; i++) {
      if (gg.gibs.length >= 160) gg.gibs.shift();
      const gkind = organPlan[i];
      const ang = i < 11 ? (-Math.PI * 0.96 + Math.random() * (Math.PI * 0.92)) : Math.random() * Math.PI * 2;
      const spd = 95 + Math.random() * 180;
      const gw = ["brain", "lungs", "intestine", "heart"].includes(gkind) ? 7.0 : ["gore", "bone"].includes(gkind) ? 4.5 : 5.8;
      const gh = ["gore", "bone"].includes(gkind) ? 4.0 : gkind === "rib" ? 3.8 : 5.8;
      gg.gibs.push({
        x: x + (Math.random() * 12 - 6), y: y + (Math.random() * 12 - 8),
        vx: Math.cos(ang) * spd, vy: Math.sin(ang) * spd - (50 + Math.random() * 80),
        rot: Math.random() * Math.PI * 2, vrot: (Math.random() * 2 - 1) * 16,
        w: gw, h: gh, kind: gkind, behind: gkind === "kidney",
        col: pal[Math.floor(Math.random() * pal.length)],
        grounded: false, life: 22 + Math.random() * 10,
      });
    }
    ggSpawnParticles(x, y, 26, "#ffde2e", 65, 270, 390, 0.72, 2.8);
    ggSpawnParticles(x, y, 14, "#fff78f", 40, 180, 320, 0.55, 2.0);
    if (y >= GG_FLOOR_Y - 38) addGGYellowStain(x, GG_FLOOR_Y, 16 + Math.random() * 10);
    for (const pl of GG_PLATS) {
      if (x >= pl.x - 10 && x <= pl.x + pl.w + 10 && Math.abs(y - pl.y) < 34) {
        addGGYellowStain(x, pl.y, 12 + Math.random() * 10, pl.x, pl.x + pl.w);
      }
    }
  }
  function updateGGGibs(dt) {
    for (let i = gg.gibs.length - 1; i >= 0; i--) {
      const g = gg.gibs[i];
      g.life -= dt;
      if (g.life <= 0) { gg.gibs.splice(i, 1); continue; }
      if (!g.grounded) {
        const prevY = g.y;
        g.vy += GG_GRAV * 0.92 * dt;
        g.x += g.vx * dt; g.y += g.vy * dt; g.rot += g.vrot * dt;
        if (g.x < 5) { g.x = 5; g.vx = Math.abs(g.vx) * 0.55; g.vrot *= -0.6; }
        else if (g.x > GG_ARENA_W - 5) { g.x = GG_ARENA_W - 5; g.vx = -Math.abs(g.vx) * 0.55; g.vrot *= -0.6; }
        const hh = g.h * 0.5;
        let hitSurf = false;
        if (g.vy > 0) {
          for (const pl of GG_PLATS) {
            if (g.x >= pl.x && g.x <= pl.x + pl.w && prevY + hh <= pl.y + 4 && g.y + hh >= pl.y) {
              g.y = pl.y - hh;
              addGGYellowStain(g.x, pl.y, g.w * 1.45, pl.x, pl.x + pl.w);
              hitSurf = true; break;
            }
          }
          if (!hitSurf && g.y + hh >= GG_FLOOR_Y) {
            g.y = GG_FLOOR_Y - hh;
            addGGYellowStain(g.x, GG_FLOOR_Y, g.w * 1.6);
            hitSurf = true;
          }
        }
        if (hitSurf) {
          if (Math.abs(g.vy) > 55) {
            g.vy = -g.vy * (0.32 + Math.random() * 0.16);
            g.vx *= 0.66; g.vrot *= 0.55;
          } else {
            g.vy = 0; g.vx = 0; g.vrot = 0; g.grounded = true;
          }
        }
      }
    }
    for (let i = gg.yellowStains.length - 1; i >= 0; i--) {
      gg.yellowStains[i].life -= dt;
      if (gg.yellowStains[i].life <= 0) gg.yellowStains.splice(i, 1);
    }
  }

  function hurtGGEnemy(e, dmg, isWave = false, rawDmg = false) {
    if (e.dead) return;
    e.bandageT = 0;
    const hpBefore = e.hp;
    const effD = (gg.phase === "fight" && gg.mods && gg.mods.one_shot) ? hpBefore + 1 : (dmg + ((!rawDmg && (e.glitchT || 0) > 0 && gg.heroSkin === "1x") ? 1 : 0));
    e.hp -= effD;
    // True 2-phase final battle (Alpha-Baron on wave 20 or Boss Rush finale!)
    if (!e.phase2 && !e.phantom && e.id === "baron" && (gg.waveNum === 20 || gg.bossRush || e.finalBoss) && e.hp > 0 && e.hp <= Math.ceil(e.maxHp * 0.5)) {
      e.phase2 = true; e.spdMult *= 1.38; e.shieldT = 0; e.hurtT = 0.65;
      gg.shake = Math.max(gg.shake, 14); gg.camZoomKick = Math.max(gg.camZoomKick || 0, 0.14);
      gg.flashA = Math.max(gg.flashA, 0.55); gg.flashCol = "#ff2947";
      ggSpawnRing(e.x, e.y, "#ff2e47", 110, 360, 6);
      ggSpawnParticles(e.x, e.y, 32, "#ff4d5e", 80, 260, 140, 0.72, 3.2);
      ggPopup(e.x, e.y - 34, "ФАЗА II: ПРОБУЖДЕНИЕ БАРОНА!", "#ff5966");
      playSfx("shockwave", 0.68);
      unlockGGAch("phase2_baron");
      spawnGGBarrelAt(Math.max(60, e.x - 105), GG_FLOOR_Y - 12, "fire");
      spawnGGBarrelAt(Math.min(GG_ARENA_W - 60, e.x + 105), GG_FLOOR_Y - 12, "shock");
      ["experiment", "albino"].forEach((msid, mi) => {
        const msp = GUNSAW_SPECIES[msid];
        const mn = makeGGEnemy(msid, msp, Math.min(GG_ARENA_W - 44, Math.max(44, e.x + (mi === 0 ? -130 : 130))), GG_FLOOR_Y - 17, gg.mods && gg.mods.one_shot ? 1 : 3, 1.15, false, true);
        mn.phantom = true; gg.enemies.push(mn);
      });
    }
    e.flash = 0.22;
    if (e.sp.trait === "rage" && e.hp > 0) e.rage = true;
    if (e.hp > 0) e.hurtT = 0.28;
    if (!isWave) gg.energy = Math.min(100, gg.energy + 14);
    else if (e.hp > 0) e.panicT = Math.max(e.panicT || 0, 1.6);
    gg.hitStop = 0.032;
    gg.shake = Math.max(gg.shake, 3.5);
    if (e.hp <= 0) {
      const isOverkill = effD > hpBefore;
      const isEl = !!e.elite;
      e.dead = true; e.gibsBurst = isOverkill; e.state = "death"; e.vy = -175; e.tongueT = 0; e.bandageT = 0;
      gg.combo += 1; gg.comboT = 4.2;
      if (gg.runStats) {
        gg.runStats.kills++;
        if (gg.runStats.kills >= 50) unlockGGAch("kill_50");
        if (gg.runStats.kills >= 100) unlockGGAch("kill_100");
        if (gg.combo > gg.runStats.maxCombo) gg.runStats.maxCombo = gg.combo;
        if (isOverkill) { gg.runStats.overkills++; if (gg.runStats.overkills >= 25) unlockGGAch("overkill_25"); }
        if (isEl) gg.runStats.eliteKills++;
      }
      if (e.id === "roza") triggerGGWatcher("flower", 3.2);
      else if (e.id === "velvet") unlockGGAch("kill_velvet");
      else if (e.id === "crystal") unlockGGAch("kill_crystal");
      else if (e.id === "baron") unlockGGAch("kill_baron");
      else if (e.id === "chik") unlockGGAch("kill_chik");
      else if (e.id === "chompy") unlockGGAch("kill_chompy");
      unlockGGAch("first_kill");
      if (gg.combo >= 8) triggerGGWatcher("hype", 3.0);
      if (gg.combo >= 10) unlockGGAch("combo_10");
      if (gg.combo >= 20) unlockGGAch("combo_20");
      if (gg.combo >= 30) unlockGGAch("combo_30");
      if (gg.runStats && gg.runStats.overkills >= 10) unlockGGAch("overkill_10");
      if (isOverkill) { addGGStyle("overkill", 18); triggerGGWatcher("hype", 2.8); }
      else triggerGGWatcher("cross", 2.0);
      if (isEl) { addGGStyle("elite_kill", 26); triggerGGWatcher("laugh", 2.6); }
      if (!gg.onGround) {
        gg.airKills = (gg.airKills || 0) + 1;
        if (gg.airKills >= 5) unlockGGAch("air_kill_5");
        addGGStyle("air_kill", 14);
      }
      else if (!isOverkill && !isEl) addGGStyle("kill", 9);
      const curRk = window.GG_EXT ? window.GG_EXT.styleRankIdx(gg.stylePts || 0) : 0;
      if (curRk >= 4) { unlockGGAch("rank_s"); triggerGGWatcher("hype", 3.0); }
      if (curRk >= 5) unlockGGAch("rank_ss");
      recordGGBestiary(e.id, "kills");
      const pts = (200 + e.maxHp * 60 + (isEl ? 600 : 0)) * Math.min(12, gg.combo);
      gg.score += pts;
      if (gg.phase === "fight" && !gg.finSlowUsed && (!gg.ambushQueue || gg.ambushQueue.length === 0)) {
        if (!gg.enemies.some((re) => !re.dead)) {
          gg.finSlowUsed = true; gg.finSlowT = 0.34;
          gg.camZoomKick = Math.max(gg.camZoomKick || 0, 0.14);
          gg.flashA = Math.max(gg.flashA, 0.28); gg.flashCol = "#fff0a6";
          playSfx("shockwave", 1.18);
        }
      }
      ggSpawnRing(e.x, e.y, isOverkill ? "#ffde2e" : e.sp.color, isOverkill ? 58 : 52, 260, isOverkill ? 4.5 : 4);
      if (isOverkill) {
        spawnGGYellowGibs(e.x, e.y);
        gg.shake = Math.max(gg.shake, 6.5);
        gg.camZoomKick = Math.max(gg.camZoomKick || 0, 0.036);
        // Defeated enemy says their DEATH line — surviving allies react to the overkill!
        ggEnemySay(e, "death", true);
        const okAllies = [];
        gg.enemies.forEach((we) => {
          if (we !== e && !we.dead) { we.panicT = Math.max(we.panicT || 0, 2.8); okAllies.push(we); }
        });
        for (let k = okAllies.length - 1; k > 0; k--) {
          const j = Math.floor(Math.random() * (k + 1));
          [okAllies[k], okAllies[j]] = [okAllies[j], okAllies[k]];
        }
        okAllies.slice(0, 2).forEach((ally, oi) => {
          ggQueueDelayedSay(0.38 + oi * 0.24, ally.x, ally.y - 30, ally.id, ally.sp.color, "overkill", ally);
        });
      } else {
        ggSpawnParticles(e.x, e.y, 24, e.sp.color, 70, 240, 210, 0.56, 3);
        ggEnemySay(e, "death", true);
        if (Math.random() < 0.78) {
          const ally = gg.enemies.find((a) => a !== e && !a.dead);
          if (ally) ggEnemySay(ally, "ally_death", true);
        }
      }
      ggPopup(e.x, e.y - 24, `+${pts} ×${gg.combo}`, e.sp.color);
      playSfx("stomp", Math.min(1.55, 0.95 + gg.combo * 0.07));
      if (!(gg.mods && gg.mods.no_heal)) {
        if (Math.random() < 0.20) {
          gg.capsules.push({ x: e.x, y: e.y - 10, vy: -160, life: 9.5 });
        } else if (gg.heroSkin === "nut" && Math.random() < 0.30) {
          gg.nutGifts = gg.nutGifts || [];
          gg.nutGifts.push({ x: e.x, y: e.y - 12, vy: -185, life: 11.0 });
        }
      }
      // The enemy count has changed now. Switch the audible layer immediately,
      // without waiting for the hit-stop early return in update().
      if (gg.timeMoney && gg.phase === "fight" && !gg.paused) ggApplyTimeMoneyMusic();
    } else {
      if (Math.random() < 0.88) ggEnemySay(e, "hurt");
      ggSpawnParticles(e.x, e.y, 7, e.sp.color, 45, 160, 190, 0.36, 2.4);
      playSfx("stomp", 1.25);
      ggPopup(e.x, e.y - 24, `-${dmg}`, "#fff28c");
    }
  }

  function spawnGGHeroBlood(x, y, srcX) {
    if (!gg.heroBlood) gg.heroBlood = [];
    const dirAway = x >= srcX ? 1 : -1;
    const pal = ["#f21f33", "#cc0f24", "#ff4757", "#9e0a1a"];
    for (let i = 0; i < 11; i++) {
      if (gg.heroBlood.length >= 64) gg.heroBlood.shift();
      gg.heroBlood.push({
        x: x + (Math.random() * 8 - 4), y: y + (Math.random() * 9 - 6),
        vx: dirAway * (55 + Math.random() * 130) + (Math.random() * 84 - 42),
        vy: -(55 + Math.random() * 140),
        s: 1.6 + Math.random() * 1.1,
        col: pal[Math.floor(Math.random() * pal.length)],
        life: 0.32 + Math.random() * 0.26, max: 0.58,
      });
    }
  }

  function handleGGHeroBlock(srcX, hx, hy) {
    const isCrowB = gg.heroSkin === "crow";
    gg.blockHitT = 0.28;
    if (gg.runStats) gg.runStats.parries++;
    addGGStyle("parry", 15);
    if (gg.runStats && gg.runStats.parries >= 10) unlockGGAch("parry_10");
    gg.camZoomKick = Math.max(gg.camZoomKick || 0, 0.042);
    gg.energy = Math.min(100, gg.energy + (isCrowB ? 7 : 5));
    gg.vx = (gg.px >= srcX ? 1 : -1) * 110;
    gg.hitStop = Math.max(gg.hitStop, 0.026);
    gg.shake = Math.max(gg.shake, 2.8);
    const sx = (hx + (gg.px + gg.facing * 8)) * 0.5;
    const sy = (hy + (gg.py - 2)) * 0.5;
    ggSpawnRing(sx, sy, isCrowB ? "#f53d57" : "#8cf5ff", 26, 195, 2.4);
    ggSpawnParticles(sx, sy, 9, isCrowB ? "#ff6170" : "#bffaff", 45, 155, 90, 0.24, 2.0);
    ggSpawnParticles(sx, sy, 4, "#ffe65c", 35, 130, 60, 0.22, 1.8);
    ggPopup(gg.px, gg.py - 24, isCrowB ? "КРЫЛО-ЭГИДА!" : "БЛОК!", isCrowB ? "#ff5c70" : "#8cfaff");
    playSfx("parry", isCrowB ? 1.18 : 1.38);
  }

  function damageGGHero(srcId, dmg, srcX) {
    if (gg.phase === "sandbox") {
      gg.hp = Math.max(1, gg.hp - dmg);
      gg.heroHurtT = 0.25; gg.shake = 3.0;
      spawnGGHeroBlood(gg.px, gg.py, srcX);
      playSfx("hurt", 0.9);
      return;
    }
    if (gg.invuln > 0 || gg.dashT > 0 || gg.kickT > 0 || (gg.nutRamT || 0) > 0 || gg.phase !== "fight") return;
    if (gg.heroSkin === "nut" && Math.random() < 0.15) {
      gg.invuln = 0.38; gg.shake = 4.2;
      ggSpawnRing(gg.px, gg.py, "#ffdb3d", 40, 240, 3.2);
      ggSpawnParticles(gg.px, gg.py, 12, "#ff4d5c", 45, 155, 80, 0.30, 2.2);
      ggPopup(gg.px, gg.py - 26, "ОТРАЖЕНИЕ!", "#ffe047");
      playSfx("parry", 1.25);
      const re = gg.enemies.find((a) => !a.dead && (a.id === srcId || Math.abs(a.x - srcX) < 28));
      if (re) { hurtGGEnemy(re, Math.max(dmg, 2), false); ggSpawnRing(re.x, re.y, "#ffd63d", 34, 210, 2.8); }
      return;
    }
    if (gg.heroSkin !== "nut" && gg.blocking && (srcX - gg.px) * gg.facing >= -6) {
      handleGGHeroBlock(srcX, gg.px + gg.facing * 8, gg.py);
      return;
    }
    gg.kickCharging = false; gg.kickCharge = 0;
    gg.blocking = false; gg.blockT = 0;
    gg.heroHurtT = 0.36;
    const effDmg = (gg.phase === "fight" && gg.mods && gg.mods.one_shot) ? gg.hp : (gg.heroSkin === "nut" ? dmg * 2 : dmg);
    gg.hp = Math.max(0, gg.hp - effDmg);
    if (gg.runStats) gg.runStats.dmgTaken += effDmg;
    gg.waveDmgTaken = (gg.waveDmgTaken || 0) + effDmg;
    gg.noHitStreak = 0;
    triggerGGWatcher("facepalm", 2.4);
    gg.stylePts = Math.max(0, (gg.stylePts || 0) - 24);
    if (gg.heroSkin === "nut") ggPopup(gg.px, gg.py - 24, `-${effDmg} (×2!)`, "#ff3d52");
    gg.invuln = gg.heroSkin === "nut" ? 1.35 : 0.72;
    gg.shake = 5.4;
    gg.flashA = 0.13;
    gg.flashCol = "#e62436";
    gg.vx = (gg.px >= srcX ? 1 : -1) * (gg.heroSkin === "nut" ? 120 : 165);
    gg.vy = gg.heroSkin === "nut" ? -140 : -175;
    spawnGGHeroBlood(gg.px, gg.py, srcX);
    ggSpawnParticles(gg.px, gg.py, 8, "#ff475c", 45, 160, 180, 0.34, 2.2);
    playSfx("hurt", 1.0);
    if (gg.hp <= 0) {
      if (gg.heroSkin !== "nut" && gg.heroSkin !== "1x" && !gg.lastStandUsed && !(gg.mods && gg.mods.one_shot)) {
        triggerGGLastStand();
      } else {
        recordGGBestiary(srcId, "deaths");
        if (!ggGloryKillsEnabled()) {
          if (gg.timeMoney) endGGTimeMoney(false, "death");
          else enterGGGameover();
        } else triggerGGGloryKill(srcId);
      }
    } else {
      const spk = gg.enemies.find((a) => !a.dead && a.id === srcId) || (Math.random() < 0.7 ? gg.enemies.find((a) => !a.dead) : null);
      if (spk) ggEnemySay(spk, "hero_hurt", true);
    }
  }

  function ggEnemyAttack(e) {
    const sid = e.id, sp = e.sp, d = e.dir;
    const sm = e.spdMult || 1.0;
    e.state = "attack"; e.stT = 0.42; e.atkCd = (sp.atkCd * (0.85 + Math.random() * 0.35)) / (e.rage ? 1.35 : sm);
    const px = e.x + d * 14, py = e.y - 4;
    ggSpawnMuzzle(px, py, sp.color, ["orange", "baron"].includes(sid) ? 16 : 11);
    ggSpawnParticles(px, py, 4, "#ffe68c", 30, 95, 260, 0.28, 1.8);
    if (Math.random() < 0.26) ggEnemySay(e, "attack");
    const ps = 1 + Math.min(0.45, (gg.waveNum - 1) * 0.02);
    const ld = ggLeadDir(e, (sid === "albino" ? 255 : sid === "orange" ? 138 : sid === "velvet" ? 150 : 185) * ps);
    const addP = (vx, vy, r, col, kind, grav, dmg, life = 2.6) => {
      let bx = vx * ps, by = vy * ps;
      const spread = (gg.waveEvent === "blood_rain" ? 0.14 : 0) + (e.isPanicking ? 0.28 : 0);
      if (spread > 0) {
        const ang = (Math.random() * 2 - 1) * spread;
        const ca = Math.cos(ang), sa = Math.sin(ang);
        const rx = bx * ca - by * sa, ry = bx * sa + by * ca;
        bx = rx; by = ry;
      }
      gg.projs.push({ x: px, y: py, vx: bx, vy: by, r, col, kind, grav, src: sid, dmg, ref: false, life });
    };
    const rotVec = (v, a) => ({ x: v.x * Math.cos(a) - v.y * Math.sin(a), y: v.x * Math.sin(a) + v.y * Math.cos(a) });
    const atkMode = Math.floor(Math.random() * 3);
    if (atkMode === 0) {
      if (sid === "experiment") addP(ld.x * 185, ld.y * 185, 3.5, sp.color, "bullet", 0, 2);
      else if (sid === "albino") addP(ld.x * 265, ld.y * 265, 3.5, "#fff5d9", "bullet", 0, 3);
      else if (sid === "orange") { addP(d * 138, -30, 5, "#ffb85c", "heavy", 0, 3); addP(d * 138, 22, 5, "#ffb85c", "heavy", 0, 3); }
      else if (sid === "milky") { e.burst = 3; e.burstT = 0; }
      else if (sid === "leapy") { e.vy = -265; addP(d * 185, 48, 3.5, sp.color, "bullet", 0, 2); }
      else if (sid === "chompy") { addP(d * 132, -155, 5, "#8cc7ff", "bubble", 360, 3); e.vx = d * 125; }
      else if (sid === "roza") addP(d * 175, 0, 4.4, "#94f5ff", "frost", 0, 2);
      else if (sid === "voyager") {
        e.x = Math.min(GG_ARENA_W - 36, Math.max(36, gg.px + (gg.px > GG_ARENA_W / 2 ? -1 : 1) * 68));
        const vd = gg.px >= e.x ? 1 : -1;
        gg.projs.push({ x: e.x, y: e.y - 4, vx: vd * 215, vy: 0, r: 4.4, col: "#eb5ce6", kind: "shadow", grav: 0, src: sid, dmg: 3, ref: false, life: 2.0 });
      } else if (sid === "baron") {
        [-52, 0, 52].forEach((vy0) => addP(d * 165, vy0, 4.6, vy0 ? "#ffcc47" : "#ff4d3d", "heavy", 0, 3));
      } else if (sid === "chik") {
        e.vy = -235;
        addP(d * 175, 14, 3.5, sp.color, "bullet", 0, 2);
        addP(d * 175, 58, 3.5, sp.color, "bullet", 0, 2);
      } else if (sid === "crystal") {
        e.tongueT = 0.48;
        let cdx = gg.px - e.x, cdy = gg.py - (e.y - 4);
        if (e.dir >= 0) {
          cdx = Math.max(6, cdx);
          e.tongueAng = Math.max(-1.32, Math.min(1.32, Math.atan2(cdy, cdx)));
        } else {
          cdx = Math.min(-6, cdx);
          e.tongueAng = Math.PI - Math.max(-1.32, Math.min(1.32, Math.atan2(cdy, -cdx)));
        }
      }
      else if (sid === "velvet") addP(d * 150, -70, 6, "#f2f7ff", "web", 220, 2, 2.8);
      else if (sid === "icke") { e.vy = -260; e.vx = d * (e.rage ? 185 : 135); addP(d * 215, 0, 5, "#ff7357", "heavy", 0, 3, 1.9); }
      else if (sid === "shelly") addP(d * 125, -180, 5.6, "#bdff00", "acid", 420, 3, 1.35);
      else if (sid === "dune") { e.vy = -225; e.burst = 2; e.burstT = 0; }
    } else {
      playSfx("tick", ["orange", "baron", "shelly"].includes(sid) ? 0.78 : 1.18);
      if (sid === "experiment") {
        if (atkMode === 1) {
          e.vy = -165; e.vx = -d * 95;
          [-0.26, 0, 0.26].forEach((a) => { const v = rotVec(ld, a); addP(v.x * 165, v.y * 165, 3.6, sp.color, "bullet", 0, 2, 2.4); });
        } else {
          e.vx = d * 145; e.vy = -140;
          addP(ld.x * 210, ld.y * 210, 3.8, sp.color, "bullet", 0, 2, 2.4);
          e.burst = 1; e.burstT = 0.14;
        }
      } else if (sid === "albino") {
        if (atkMode === 1) { addP(ld.x * 255, ld.y * 255, 3.5, "#fff5d9", "bullet", 0, 3); e.burst = 1; e.burstT = 0.12; }
        else { e.vy = -180; e.vx = -d * 120; addP(ld.x * 245, ld.y * 245 - 60, 4.2, "#fff5d9", "heavy", 140, 3, 2.8); }
      } else if (sid === "orange") {
        if (atkMode === 1) [-0.30, -0.10, 0.10, 0.30].forEach((a) => { const v = rotVec(ld, a); addP(v.x * 135, v.y * 135, 4.8, "#ffb85c", "heavy", 0, 3, 2.4); });
        else {
          e.vx = d * 140; ggSpawnRing(e.x, e.y + 12, "#ffb85c", 44, 220, 3);
          [-1, 1].forEach((s) => gg.projs.push({ x: e.x, y: e.y + 8, vx: s * 168 * ps, vy: 0, r: 5.8, col: "#ffa640", kind: "heavy", grav: 0, src: sid, dmg: 3, ref: false, life: 2.3 }));
        }
      } else if (sid === "milky") {
        if (atkMode === 1) [-0.22, 0, 0.22].forEach((a) => { const v = rotVec(ld, a); addP(v.x * 205, v.y * 205, 3.6, "#dcf5ff", "bullet", 0, 2, 2.5); });
        else { e.vy = -155; e.vx = -d * 110; addP(ld.x * 165, -115, 4.5, "#bff2ff", "bubble", 260, 2, 2.6); e.burst = 1; e.burstT = 0.16; }
      } else if (sid === "leapy") {
        if (atkMode === 1) { e.vy = -345; [0.18, 0.55, 0.92].forEach((a) => addP(d * Math.cos(a) * 165, Math.sin(a) * 175, 3.8, sp.color, "bullet", 0, 2, 2.4)); }
        else { e.vx = d * 210; e.vy = -205; [-32, 32].forEach((vy0) => addP(d * 215, vy0, 3.8, sp.color, "bullet", 0, 2, 2.4)); }
      } else if (sid === "chompy") {
        if (atkMode === 1) [-45, -105, -165].forEach((vy0) => addP(d * 145, vy0, 4.8, "#8cc7ff", "bubble", 310, 2, 2.8));
        else { e.vx = d * 175; [-1, 1].forEach((s) => gg.projs.push({ x: e.x, y: e.y + 8, vx: s * 155 * ps, vy: -15, r: 5.2, col: "#85c7ff", kind: "heavy", grav: 0, src: sid, dmg: 2, ref: false, life: 2.3 })); }
      } else if (sid === "roza") {
        if (atkMode === 1) [-0.20, 0, 0.20].forEach((a) => { const v = rotVec(ld, a); addP(v.x * 175, v.y * 175, 4.2, "#94f5ff", "frost", 0, 2, 2.6); });
        else [-24, 24].forEach((ox) => gg.projs.push({ x: Math.min(GG_ARENA_W - 20, Math.max(20, gg.px + ox)), y: 42, vx: 0, vy: 135 * ps, r: 5.0, col: "#b8faff", kind: "frost", grav: 0, src: sid, dmg: 2, ref: false, life: 2.6 }));
      } else if (sid === "voyager") {
        if (atkMode === 1) { e.vx = d * 220; [-8, 6].forEach((oy) => gg.projs.push({ x: px, y: py + oy, vx: d * 245 * ps, vy: 0, r: 4.0, col: "#eb5ce6", kind: "shadow", grav: 0, src: sid, dmg: 2, ref: false, life: 2.2 })); }
        else {
          e.x = Math.min(GG_ARENA_W - 36, Math.max(36, gg.px + (gg.px > e.x ? 1 : -1) * 66));
          e.dir = gg.px >= e.x ? 1 : -1;
          const vd = ggLeadDir(e, 235 * ps);
          [-0.14, 0.14].forEach((a) => { const v = rotVec(vd, a); gg.projs.push({ x: e.x, y: e.y - 4, vx: v.x * 225 * ps, vy: v.y * 225 * ps, r: 4.2, col: "#e057c7", kind: "shadow", grav: 0, src: sid, dmg: 2, ref: false, life: 2.2 }); });
        }
      } else if (sid === "baron") {
        if (atkMode === 1) {
          ggSpawnRing(e.x, e.y + 12, "#f2473d", 56, 260, 4);
          [-1, 1].forEach((s) => gg.projs.push({ x: e.x, y: e.y + 6, vx: s * 185 * ps, vy: 0, r: 6.2, col: "#ff5242", kind: "heavy", grav: 0, src: sid, dmg: 3, ref: false, life: 2.6 }));
        } else [-0.28, -0.10, 0.10, 0.28].forEach((a) => { const v = rotVec(ld, a); addP(v.x * 195, v.y * 195 - 20, 4.6, "#ffc747", "heavy", 0, 3, 2.8); });
      } else if (sid === "chik") {
        if (atkMode === 1) { e.vy = -275; e.vx = d * 145; [-0.18, 0.12, 0.42].forEach((a) => addP(d * Math.cos(a) * 195, Math.sin(a) * 195, 3.6, sp.color, "bullet", 0, 2, 2.4)); }
        else { e.vy = -195; e.vx = -d * 130; addP(ld.x * 185, ld.y * 185, 3.4, sp.color, "bullet", 0, 2); e.burst = 2; e.burstT = 0.11; }
      } else if (sid === "crystal") {
        if (atkMode === 1) [-0.22, 0, 0.22].forEach((a) => { const v = rotVec(ld, a); addP(v.x * 195, v.y * 195, 4.4, "#73ff9e", "bullet", 0, 2, 2.6); });
        else { e.vx = -d * 115; addP(ld.x * 155, ld.y * 155, 6.8, "#8cffb8", "heavy", 0, 3, 2.8); }
      } else if (sid === "velvet") {
        if (atkMode === 1) [-0.28, 0, 0.28].forEach((a) => { const v = rotVec(ld, a); addP(v.x * 152, v.y * 152, 4.8, "#f2f7ff", "web", 140, 2, 2.8); });
        else { e.vy = -235; e.vx = d * 165; gg.projs.push({ x: e.x, y: e.y, vx: 0, vy: 65, r: 6.4, col: "#f5ebff", kind: "web", grav: 180, src: sid, dmg: 2, ref: false, life: 2.6 }); }
      } else if (sid === "icke") {
        if (atkMode === 1) { e.vy = -215; e.vx = d * (e.rage ? 255 : 205); addP(d * 240, 0, 5.4, "#ff7357", "heavy", 0, 3, 1.9); }
        else { e.vy = -255; [-8, 6].forEach((oy) => gg.projs.push({ x: px, y: py + oy, vx: ld.x * 215 * ps, vy: ld.y * 215 * ps, r: 4.2, col: "#ff8f6b", kind: "bullet", grav: 0, src: sid, dmg: 2, ref: false, life: 2.2 })); }
      } else if (sid === "shelly") {
        if (atkMode === 1) {
          ggSpawnRing(e.x, e.y, "#bdff00", 50, 220, 3.5);
          [[-1,0],[1,0],[-0.7,-0.7],[0.7,-0.7]].forEach(([vx,vy]) => gg.projs.push({ x: e.x, y: e.y, vx: vx * 165 * ps, vy: vy * 165 * ps, r: 5.0, col: "#bdff00", kind: "heavy", grav: 0, src: sid, dmg: 3, ref: false, life: 2.4 }));
        } else [0.75, 1.0, 1.25].forEach((sm0) => addP(d * 125 * sm0, -145, 5.0, "#bdff00", "acid", 360, 2, 2.8));
      } else if (sid === "dune") {
        if (atkMode === 1) { e.vx = d * 235; [-4, 5].forEach((oy) => gg.projs.push({ x: px, y: py + oy, vx: d * 205 * ps, vy: oy * 4, r: 4.2, col: sp.color, kind: "bullet", grav: 0, src: sid, dmg: 2, ref: false, life: 2.3 })); }
        else { e.vy = -235; e.vx = d * 145; [-0.25, 0, 0.25].forEach((a) => { const v = rotVec(ld, a); addP(v.x * 175, v.y * 175, 4.0, sp.color, "bullet", 0, 2, 2.2); }); }
      }
    }
  }

  function handleGunsawGauntletKey(code) {
    if (!gg) return;
    if (gg.phase === "time_money_result") {
      if (code === "KeyR" || code === "Space" || code === "Enter") { restartGGTimeMoney(); return; }
      if (code === "Escape") { gg.phase = "setup"; gg.setupSub = ""; resetGGMusicFx(); playSfx("click", 0.9); return; }
      return;
    }
    if (gg.phase === "glory_kill") {
      if (["Escape", "Space", "Enter"].includes(code)) {
        finishGGGloryKill();
      }
      return;
    }
    if (gg.phase === "win_cutscene") {
      if (code === "Escape") { resetGGMusicFx(); playSfx("click", 0.9); returnToDev ? enterDevRoom() : openLevelSelect(); return; }
      if (["Space", "Enter", "KeyZ", "KeyE"].includes(code)) {
        if (gg.winWalking) { enterGGWin(); return; }
        const txt = ggActiveWinDlg()[gg.winDlgIdx].txt;
        if (gg.winDlgChars < txt.length) gg.winDlgChars = txt.length;
        else {
          gg.winDlgIdx += 1; gg.winDlgChars = 0; playSfx("click", 1.05);
          if (gg.winDlgIdx >= ggActiveWinDlg().length) { gg.winWalking = true; gg.winWalkT = 0; }
        }
      }
      return;
    }
    if (gg.phase === "last_stand") {
      if (code === "Escape") { resetGGMusicFx(); playSfx("click", 0.9); returnToDev ? enterDevRoom() : openLevelSelect(); }
      else if (code === "Space" || code === "Enter") finishGGLastStand();
      return;
    }
    if (gg.phase === "cutscene") {
      if (code === "Escape") { resetGGMusicFx(); playSfx("click", 0.9); returnToDev ? enterDevRoom() : openLevelSelect(); return; }
      if (["Space", "Enter", "KeyZ", "KeyE"].includes(code)) {
        const txt = ggActiveDlg()[gg.dlgIdx].txt;
        if (gg.dlgChars < txt.length) gg.dlgChars = txt.length;
        else {
          gg.dlgIdx += 1; gg.dlgChars = 0; playSfx("click", 1.05);
          if (gg.dlgIdx >= ggActiveDlg().length) startGGFight();
        }
      }
      return;
    }
    if (gg.phase === "fight" || gg.phase === "sandbox") {
      if (code === "KeyP") {
        gg.paused = !gg.paused;
        if (!gg.paused) { gg.photoHideHud = false; gg.photoZoom = 1.0; gg.photoPanX = 0; gg.photoPanY = 0; }
        playSfx("click", gg.paused ? 0.9 : 1.15);
        return;
      }
      if (gg.paused) {
        if (code === "Escape") { gg.paused = false; gg.photoHideHud = false; gg.photoZoom = 1.0; gg.photoPanX = 0; gg.photoPanY = 0; }
        else if (code === "KeyH") { gg.photoHideHud = !gg.photoHideHud; if (gg.photoHideHud) unlockGGAch("photo_fan"); playSfx("click", 1.1); }
        else if (code === "Equal" || code === "NumpadAdd" || code === "KeyZ") gg.photoZoom = Math.min(2.4, (gg.photoZoom || 1.0) + 0.15);
        else if (code === "Minus" || code === "NumpadSubtract" || code === "KeyX") gg.photoZoom = Math.max(0.75, (gg.photoZoom || 1.0) - 0.15);
        else if (code === "KeyS" || code === "KeyF") saveGGPhotoShot();
        return;
      }
    }
    if (gg.phase === "gk_menu") {
      const n = GUNSAW_ORDER.length;
      if (code === "ArrowLeft" || code === "KeyA") gg.gkSel = (gg.gkSel - 1 + n) % n;
      else if (code === "ArrowRight" || code === "KeyD") gg.gkSel = (gg.gkSel + 1) % n;
      else if (code === "ArrowUp" || code === "KeyW") gg.gkSel = (gg.gkSel - 5 + n) % n;
      else if (code === "ArrowDown" || code === "KeyS") gg.gkSel = (gg.gkSel + 5) % n;
      else if (code === "Enter" || code === "Space") triggerGGGloryKill(GUNSAW_ORDER[gg.gkSel], true);
      else if (code === "Escape" || code === "KeyG") gg.phase = gg.gkPrevPhase || "fight";
      return;
    }
    if (gg.phase === "setup") {
      const sub = gg.setupSub || "";
      if (sub === "history") {
        const history = (gg.extStore && gg.extStore.history) || [];
        const count = history.length;
        if (code === "Escape" || code === "KeyL") gg.setupSub = "";
        else if (count && (code === "ArrowUp" || code === "KeyW")) { gg.historyIdx = (gg.historyIdx - 1 + count) % count; gg.historyPage = Math.floor(gg.historyIdx / 6); }
        else if (count && (code === "ArrowDown" || code === "KeyS")) { gg.historyIdx = (gg.historyIdx + 1) % count; gg.historyPage = Math.floor(gg.historyIdx / 6); }
        else if (code === "ArrowLeft" || code === "KeyA") { gg.historyPage = Math.max(0, gg.historyPage - 1); gg.historyIdx = Math.min(gg.historyPage * 6, Math.max(0, count - 1)); }
        else if (code === "ArrowRight" || code === "KeyD") { gg.historyPage = count ? Math.min(Math.ceil(count / 6) - 1, gg.historyPage + 1) : 0; gg.historyIdx = Math.min(gg.historyPage * 6, Math.max(0, count - 1)); }
        return;
      }
      if (sub === "mods") {
        if (code === "Escape" || code === "KeyC") gg.setupSub = "";
        else if (["Digit1", "Digit2", "Digit3", "Digit4"].includes(code) && window.GG_EXT) toggleGGMod(window.GG_EXT.MOD_ORDER[Number(code[5]) - 1]);
        return;
      }
      if (sub === "bestiary") {
        const nb = GUNSAW_ORDER.length;
        gg.bestIdx = gg.bestIdx || 0;
        if (code === "Escape" || code === "KeyX") gg.setupSub = "";
        else if (code === "ArrowLeft" || code === "KeyA") gg.bestIdx = (gg.bestIdx - 1 + nb) % nb;
        else if (code === "ArrowRight" || code === "KeyD") gg.bestIdx = (gg.bestIdx + 1) % nb;
        else if (code === "ArrowUp" || code === "KeyW") gg.bestIdx = (gg.bestIdx - 3 + nb) % nb;
        else if (code === "ArrowDown" || code === "KeyS") gg.bestIdx = (gg.bestIdx + 3) % nb;
        return;
      }
      if (sub === "achs") {
        const totalP = Math.ceil(((window.GG_EXT && window.GG_EXT.ACHIEVEMENTS.length) || 66) / ((window.GG_EXT && window.GG_EXT.ACH_PER_PAGE) || 16));
        if (code === "Escape" || code === "KeyJ") gg.setupSub = "";
        else if (code === "ArrowLeft" || code === "KeyA") { gg.achPage = ((gg.achPage || 0) - 1 + totalP) % totalP; playSfx("click", 1.05); }
        else if (code === "ArrowRight" || code === "KeyD") { gg.achPage = ((gg.achPage || 0) + 1) % totalP; playSfx("click", 1.05); }
        else if (code === "KeyF") cycleGGFxSkin();
        return;
      }
      if (code === "Escape") { resetGGMusicFx(); playSfx("click", 0.9); returnToDev ? enterDevRoom() : openLevelSelect(); return; }
      if (code === "KeyK") { ggBeginSeedEdit("seed"); return; }
      if (code === "KeyI") { ggBeginSeedEdit("code"); return; }
      if (code === "KeyD") { ggToggleDaily(); return; }
      if (code === "KeyY") { ggShareDailyCode(); return; }
      if (code === "KeyL") { ggOpenHistory(); return; }
      if (code === "KeyH") { toggleGGHeroSkin(); return; }
      if (code === "KeyN") { cycleGGArena(); return; }
      if (code === "KeyB" || code === "Tab") { toggleGGEndless(); return; }
      if (code === "KeyM") { toggleGGHardMode(); return; }
      if (code === "KeyU") { toggleGGBossRush(); return; }
      if (code === "KeyQ") { toggleGGTimeMoney(); return; }
      if (code === "KeyG") { toggleGGGloryKills(); return; }
      if (code === "KeyC") { gg.setupSub = "mods"; playSfx("click", 1.05); return; }
      if (code === "KeyX") { gg.setupSub = "bestiary"; playSfx("click", 1.05); return; }
      if (code === "KeyJ") { gg.setupSub = "achs"; playSfx("click", 1.05); return; }
      if (code === "KeyT") { enterGGSandbox(); return; }
      if (code === "Space" || code === "Enter") { startGGFromSetup(); return; }
      return;
    }
    if (gg.phase === "sandbox") {
      if (code === "Escape") { gg.phase = "setup"; gg.setupSub = ""; playSfx("click", 0.9); return; }
      if (code === "Tab") { gg.sbPanelOpen = !gg.sbPanelOpen; return; }
      if (code === "KeyR") { gg.hp = ggMaxHp(); gg.energy = 100; return; }
      if (code === "Digit1") { spawnGGSandboxEnemy(GUNSAW_ORDER[gg.sbSel || 0], false); return; }
      if (code === "Digit2") { spawnGGSandboxEnemy(GUNSAW_ORDER[gg.sbSel || 0], true); return; }
      if (code === "Digit3") { gg.barrels = gg.barrels || []; gg.barrels.push({ x: Math.min(GG_ARENA_W - 56, Math.max(56, gg.px + gg.facing * 76)), y: GG_FLOOR_Y - 12, hp: 2, fuse: 0, flash: 0, dead: false }); return; }
    }
    if (code === "Escape") { resetGGMusicFx(); playSfx("click", 0.9); returnToDev ? enterDevRoom() : openLevelSelect(); return; }
    if (code === "KeyR" && ["fight", "gameover", "win", "roza_ending"].includes(gg.phase)) { playSfx("click", 1.1); startGGFight(); return; }
    if (code === "KeyG" && ["fight", "gameover", "win", "roza_ending"].includes(gg.phase) && ggGloryKillsEnabled()) { gg.gkPrevPhase = gg.phase; gg.phase = "gk_menu"; return; }
    if (gg.phase === "fight" || gg.phase === "sandbox") {
      if (gg.phase === "fight" && gg.waveDelayT > 0) {
        if (code === "KeyV") { ggToggleIntermissionMode(); return; }
        if ((code === "Space" || code === "Enter" || code === "NumpadEnter") && ggContinueIntermission()) return;
      }
      // Web struggle mechanic: alternate Left/Right (A/D) rapidly to rip free!
      if (gg.webT > 0) {
        const wdir = (code === "ArrowLeft" || code === "KeyA") ? -1 : (code === "ArrowRight" || code === "KeyD") ? 1 : 0;
        if (wdir !== 0) {
          if (wdir !== gg.webLastDir) {
            gg.webLastDir = wdir;
            gg.webBreak = Math.min(1, (gg.webBreak || 0) + 0.18);
            gg.webWiggle = wdir * 4.5;
            ggSpawnParticles(gg.px + wdir * 6, gg.py, 4, "#f2f5ff", 30, 95, 80, 0.24, 1.8);
            playSfx("tick", 0.95 + gg.webBreak * 0.55);
            if (gg.webBreak >= 1) {
              gg.webT = 0; gg.webBreak = 0; gg.webLastDir = 0; gg.webWiggle = 0;
              gg.invuln = Math.max(gg.invuln, 0.32);
              ggSpawnRing(gg.px, gg.py, "#f2f7ff", 36, 210, 2.6);
              ggSpawnParticles(gg.px, gg.py, 16, "#f0f5ff", 50, 170, 120, 0.38, 2.2);
              ggPopup(gg.px, gg.py - 26, "ВЫРВАЛСЯ!", "#8cfaff");
              playSfx("double_jump", 1.25);
            }
          } else {
            gg.webWiggle = wdir * 2.0;
          }
          return;
        }
        if (["ShiftLeft", "ShiftRight", "KeyZ", "KeyE", "KeyC", "KeyX", "Space", "KeyW", "ArrowUp"].includes(code)) {
          gg.webWiggle = (gg.facing >= 0 ? -1 : 1) * 3.0;
          playSfx("tick", 0.62);
          return;
        }
      }
      const downHeld = ggKeys.has("ArrowDown") || ggKeys.has("KeyS");
      const isJump = ["Space", "KeyW", "ArrowUp"].includes(code);
      if (["ShiftLeft", "ShiftRight", "KeyZ", "KeyE"].includes(code)) {
        if (gg.heroSkin === "1x") {
          if ((gg.oneXMassCd || 0) <= 0) {
            gg.oneXMassCd = 2.4; gg.oneXSlashT = 0.30;
            gg.oneXWaves.push({ x: gg.px + gg.facing * 18, y: gg.py, vx: gg.facing * 340, dir: gg.facing, life: 1.15, hits: [] });
            gg.shake = Math.max(gg.shake, 3.6);
            ggSpawnRing(gg.px + gg.facing * 16, gg.py, "#3dff61", 42, 260, 3.0);
            ggSpawnParticles(gg.px + gg.facing * 20, gg.py, 14, "#42ff6b", 55, 185, 60, 0.32, 2.2);
            ggPopup(gg.px, gg.py - 28, "MASS INFECTION!", "#52ff75");
            playSfx("sfx_1x_mass", 1.0);
          }
        } else if (gg.heroSkin === "nut") {
          if ((gg.nutSlashCd || 0) <= 0 && (gg.nutRamT || 0) <= 0) {
            gg.nutSlashT = 0.26; gg.nutSlashCd = 0.38;
            gg.nutSlashDir = gg.facing; gg.nutSlashHits = [];
            ggSpawnRing(gg.px + gg.facing * 22, gg.py, "#ff3d57", 40, 260, 3.0);
            ggSpawnParticles(gg.px + gg.facing * 28, gg.py, 14, "#ffe661", 55, 195, 70, 0.28, 2.2);
            ggSpawnParticles(gg.px + gg.facing * 34, gg.py - 4, 6, "#ffffff", 75, 220, 40, 0.20, 1.8);
            gg.shake = Math.max(gg.shake, 2.4);
            playSfx("double_jump", 0.72);
          }
        } else if (gg.dashCd <= 0) {
          const isCrowD = gg.heroSkin === "crow";
          gg.dashT = isCrowD ? 0.23 : 0.19; gg.dashCd = isCrowD ? 0.48 : 0.52; gg.dashDir = gg.facing;
          gg.dashCnt = (gg.dashCnt || 0) + 1; if (gg.dashCnt >= 20) unlockGGAch("dash_spam");
          const dCol = isCrowD ? "#f5334d" : "#73f5ff";
          ggSpawnRing(gg.px, gg.py, dCol, isCrowD ? 36 : 32, isCrowD ? 210 : 190, isCrowD ? 2.8 : 2.5);
          ggSpawnParticles(gg.px, gg.py, isCrowD ? 12 : 10, dCol, 40, 150, 80, 0.30, 2.2);
          playSfx("double_jump", isCrowD ? 0.95 : 1.35);
        }
      } else if ((["KeyC", "KeyX"].includes(code) || (isJump && downHeld)) && gg.heroSkin === "1x") {
        if ((gg.oneXEntangleCd || 0) <= 0) {
          gg.oneXEntangleCd = 3.0; gg.oneXThrowT = 0.28;
          gg.oneXSwords.push({ x: gg.px + gg.facing * 14, y: gg.py - 2, vx: gg.facing * 430, dir: gg.facing, life: 0.95 });
          ggSpawnParticles(gg.px + gg.facing * 16, gg.py, 9, "#73ff8c", 40, 140, 40, 0.26, 2.0);
          ggPopup(gg.px, gg.py - 28, "ENTANGLEMENT!", "#8cff9e");
          playSfx("sfx_1x_entangle", 1.0);
        }
      } else if ((["KeyC", "KeyX"].includes(code) || (isJump && downHeld)) && gg.kickT <= 0 && !gg.kickCharging && (gg.nutRamT || 0) <= 0) {
        gg.blocking = false; gg.blockT = 0;
        gg.kickCharging = true; gg.kickCharge = 0; gg.kickChargeKey = code;
        playSfx("tick", 0.78);
      } else if (code === "KeyF") {
        if (gg.heroSkin === "1x") {
          if ((gg.oneXEyeCd || 0) <= 0) {
            gg.oneXEyeCd = 7.0; gg.oneXEyeT = 3.2; gg.oneXEyeAnimT = 0.34;
            gg.energy = Math.min(100, gg.energy + 14);
            gg.shake = Math.max(gg.shake, 3.2);
            ggSpawnRing(gg.px, gg.py - 8, "#ff2947", 64, 310, 3.5);
            ggSpawnParticles(gg.px, gg.py - 8, 14, "#ff3852", 45, 165, 20, 0.35, 2.2);
            ggPopup(gg.px, gg.py - 28, "UNSTABLE EYE! SPEED II", "#ff4261");
            playSfx("sfx_1x_eye", 1.0);
          }
        } else if (gg.heroSkin === "nut") {
          if ((gg.nutTauntCd || 0) <= 0 && (gg.nutRamT || 0) <= 0) {
            gg.nutTauntCd = 7.0;
            unlockGGAch("heal_taunt");
            triggerGGWatcher("flower", 2.2);
            gg.hp = Math.min(ggMaxHp(), gg.hp + 3);
            gg.energy = Math.min(100, gg.energy + 18);
            gg.healT = Math.max(gg.healT || 0, 0.75);
            ggSpawnRing(gg.px, gg.py, "#ffd638", 42, 200, 3.0);
            ggSpawnParticles(gg.px, gg.py, 14, "#ff425c", 35, 130, 60, 0.35, 2.2);
            const tlines = ["ЗАВОД! +3 HP", "ШАГОМ МАРШ! +3 HP", "ОТ САНТЫ! +3 HP"];
            ggPopup(gg.px, gg.py - 28, tlines[Math.floor(Math.random() * tlines.length)], "#ffe047");
            playSfx("one_up", 1.12);
          }
        } else if (gg.dashT <= 0 && gg.kickT <= 0 && (gg.heroHurtT || 0) <= 0.22) {
          gg.kickCharging = false; gg.kickCharge = 0;
          gg.blocking = true; gg.blockT = Math.max(gg.blockT || 0, 0.20);
          playSfx("tick", 0.90);
        }
      } else if (code === "KeyQ" && gg.energy >= 100) {
        if (gg.phase === "fight" && gg.heroSkin !== "nut" && gg.heroSkin !== "1x" && gg.mods && gg.mods.melee_only) { playSfx("tick", 0.65); return; }
        if (gg.heroSkin === "1x") {
          gg.blocking = false; gg.blockT = 0; gg.energy = 0; gg.oneXSummonT = 0.45;
          for (let zi = 0; zi < 3; zi++) {
            if (gg.oneXMinions.length < 5) gg.oneXMinions.push({ x: Math.max(36, Math.min(GG_ARENA_W - 36, gg.px + (zi - 1) * 28)), y: GG_FLOOR_Y - 14, vy: -90, hp: 5, maxHp: 5, hurtCd: 0, life: 14.0, hitCd: 0.3, facing: gg.facing });
          }
          if (gg.oneXMinions.length >= 3) unlockGGAch("one_x_army");
          gg.shake = Math.max(gg.shake, 7); gg.flashA = 0.38; gg.flashCol = "#2eff57";
          ggSpawnRing(gg.px, gg.py, "#3dff6b", 92, 320, 4.0);
          ggSpawnParticles(gg.px, gg.py, 24, "#47ff73", 60, 210, 120, 0.48, 2.4);
          ggPopup(gg.px, gg.py - 30, "REJUVENATE THE ROTTEN!", "#52ff75");
          playSfx("sfx_1x_summon", 1.0);
        } else if (gg.heroSkin === "nut") {
          gg.blocking = false; gg.blockT = 0; gg.energy = 0;
          gg.nutRamT = 3.0; gg.nutRamDir = gg.facing;
          gg.invuln = Math.max(gg.invuln, 3.05);
          gg.shake = 13; gg.hitStop = 0.055; gg.flashA = 0.58; gg.flashCol = "#ff2942";
          ggSpawnRing(gg.px, gg.py, "#ff334d", 120, 420, 5.0);
          ggSpawnParticles(gg.px, gg.py, 28, "#ffe052", 65, 260, 90, 0.45, 2.8);
          const rlines = ["НА ТАРАН!!", "ШАГОМ МАРШ!!", "ХРУСТ ВРЕМЕНИ!!"];
          ggPopup(gg.px, gg.py - 30, rlines[Math.floor(Math.random() * rlines.length)], "#ff3d52");
          playSfx("powerup", 0.88);
          return;
        }
        const isCrowO = gg.heroSkin === "crow";
        gg.blocking = false; gg.blockT = 0;
        gg.energy = 0; gg.waveR = 8; gg.waveX = gg.px; gg.waveY = gg.py;
        gg.shake = isCrowO ? 15 : 12; gg.hitStop = isCrowO ? 0.075 : 0.06; gg.flashA = isCrowO ? 0.72 : 0.65; gg.flashCol = isCrowO ? "#f21f3d" : "#ffdb40"; gg.projs = [];
        if (isCrowO) {
          ggSpawnRing(gg.px, gg.py, "#f52442", 260, 620, 6.5);
          ggSpawnRing(gg.px, gg.py, "#3d9eb8", 190, 460, 4.0);
          ggSpawnParticles(gg.px, gg.py, 42, "#f22942", 95, 320, 100, 0.60, 3.2);
          ggPopup(gg.px, gg.py - 28, "СТАЯ.EXE!", "#ff3852");
          gg.hp = Math.min(ggMaxHp(), gg.hp + 2);
          ggPopup(gg.px, gg.py - 42, "+2 HP", "#6bffa6");
        } else {
          ggSpawnRing(gg.px, gg.py, "#ffe047", 240, 560, 6);
          ggSpawnRing(gg.px, gg.py, "#73f5ff", 170, 420, 3.5);
          ggSpawnParticles(gg.px, gg.py, 32, "#ffe659", 90, 290, 120, 0.55, 3.2);
        }
        ggSpawnBolt();
        playSfx(isCrowO ? "lightning" : "shockwave", isCrowO ? 0.92 : 1.0);
        const odDmg = isCrowO ? (gg.lastStandActive ? 5 : 3) : 2;
        gg.enemies.forEach((e) => {
          if (!e.dead) {
            hurtGGEnemy(e, odDmg, true);
            if (isCrowO && !e.dead) e.panicT = Math.max(e.panicT || 0, 2.5);
          }
        });
      } else if (isJump && gg.jumpsLeft > 0 && (gg.nutRamT || 0) <= 0) {
        const isCrowJ = gg.heroSkin === "crow";
        const isNutJ = gg.heroSkin === "nut";
        gg.vy = gg.webT > 0 ? -305 : (isNutJ ? -455 : (isCrowJ ? -380 : -365));
        gg.jumpsLeft -= 1; gg.onGround = false;
        const jCol = isNutJ ? "#ff3d57" : isCrowJ ? (gg.lastStandActive ? "#f22942" : "#479eb8") : "#bfe0ff";
        ggSpawnParticles(gg.px, gg.py + 12, isNutJ ? 10 : isCrowJ ? 9 : 7, jCol, 30, 105, 180, 0.30, 2.1);
        if (gg.jumpsLeft < ggMaxJumps() - 1) ggSpawnRing(gg.px, gg.py + 12, isCrowJ ? "#f23d52" : "#73ebff", 26, 150, 2.2);
        playSfx(gg.jumpsLeft >= ggMaxJumps() - 1 ? "jump" : "double_jump", isNutJ ? 0.78 : isCrowJ ? 0.92 : 1.0);
      }
    }
  }

  function updateGunsawGauntlet(rawDt) {
    if (!gg) return;
    // Run before the pause/overlay early returns so no stale warp can survive.
    ggForceTimeMoneyMusicRate();
    ggExtEnsure();
    if (gg.photoMsgT > 0) gg.photoMsgT = Math.max(0, gg.photoMsgT - rawDt);
    if (gg.paused && (gg.phase === "fight" || gg.phase === "sandbox")) {
      const pspd = 260 / Math.max(0.75, gg.photoZoom || 1.0);
      let pdx = 0, pdy = 0;
      if (ggKeys.has("ArrowLeft") || ggKeys.has("KeyA")) pdx -= 1;
      if (ggKeys.has("ArrowRight") || ggKeys.has("KeyD")) pdx += 1;
      if (ggKeys.has("ArrowUp") || ggKeys.has("KeyW")) pdy -= 1;
      if (ggKeys.has("ArrowDown") || ggKeys.has("KeyS")) pdy += 1;
      gg.photoPanX = Math.max(-320, Math.min(320, (gg.photoPanX || 0) + pdx * pspd * rawDt));
      gg.photoPanY = Math.max(-140, Math.min(140, (gg.photoPanY || 0) + pdy * pspd * rawDt));
      if (window.GG_EXT && window.GG_EXT.setHeartbeat) window.GG_EXT.setHeartbeat(0, muted);
      return;
    }
    let timeM = 1.0;
    if (gg.phase === "fight" && gg.mods && gg.mods.turbo) timeM = 1.25;
    const timeMoneyAnimationStop = (gg.finSlowT || 0) > 0;
    if (timeMoneyAnimationStop) { gg.finSlowT = Math.max(0, gg.finSlowT - rawDt); timeM *= 0.24; }
    const dt = rawDt * timeM;
    if (gg.phase === "fight") gg.runElapsed = (gg.runElapsed || 0) + rawDt;
    gg.t += dt;
    gg.flashA = Math.max(0, gg.flashA - rawDt * 2.2);
    gg.shake = Math.max(0, gg.shake - rawDt * 22);
    gg.camZoomKick = Math.max(0, (gg.camZoomKick || 0) - rawDt * 0.28);
    gg.styleFlash = Math.max(0, (gg.styleFlash || 0) - rawDt * 1.4);
    if (gg.phase === "fight" && (gg.stylePts || 0) > 0 && window.GG_EXT) {
      const sri = window.GG_EXT.styleRankIdx(gg.stylePts);
      gg.stylePts = Math.max(0, gg.stylePts - rawDt * (2.6 + sri * 1.45));
    }
    gg.hpDisp += (gg.hp - gg.hpDisp) * Math.min(1, rawDt * 9);
    if (gg.waveBannerT > 0) gg.waveBannerT -= rawDt;
    updateGGMusicFx(rawDt);
    // Always tick ambient Rift VFX
    gg.boltCd -= dt;
    if (gg.boltCd <= 0) { gg.boltCd = 0.85 + Math.random() * 1.55; ggSpawnBolt(); }
    for (const em of gg.embers) {
      em.x += em.vx * dt + Math.sin(gg.t * 2.1 + em.y * 0.05) * 8 * dt;
      em.y += em.vy * dt;
      if (em.y < -4) { em.y = GG_FLOOR_Y + 4; em.x = Math.random() * GG_ARENA_W; }
    }
    for (let i = gg.particles.length - 1; i >= 0; i--) {
      const pt = gg.particles[i];
      pt.life -= dt; pt.vy += pt.g * dt; pt.x += pt.vx * dt; pt.y += pt.vy * dt;
      if (pt.life <= 0) gg.particles.splice(i, 1);
    }
    // Small flying red hero blood droplets (strictly NEVER stain floors/walls/platforms!)
    if (gg.heroBlood && gg.heroBlood.length) {
      for (let i = gg.heroBlood.length - 1; i >= 0; i--) {
        const bd = gg.heroBlood[i];
        bd.life -= dt;
        const prevBy = bd.y;
        bd.vy += 520 * dt;
        bd.x += bd.vx * dt; bd.y += bd.vy * dt;
        let hitS = bd.y >= GG_FLOOR_Y || bd.x <= 4 || bd.x >= GG_ARENA_W - 4;
        if (!hitS && bd.vy > 0) {
          for (const pl of GG_PLATS) {
            if (bd.x >= pl.x && bd.x <= pl.x + pl.w && prevBy <= pl.y && bd.y >= pl.y) { hitS = true; break; }
          }
        }
        if (bd.life <= 0 || hitS) gg.heroBlood.splice(i, 1);
      }
    }
    for (let i = gg.afterimages.length - 1; i >= 0; i--) {
      gg.afterimages[i].life -= dt;
      if (gg.afterimages[i].life <= 0) gg.afterimages.splice(i, 1);
    }
    for (let i = gg.rings.length - 1; i >= 0; i--) {
      gg.rings[i].r += gg.rings[i].spd * dt;
      if (gg.rings[i].r >= gg.rings[i].max) gg.rings.splice(i, 1);
    }
    for (let i = gg.flashes.length - 1; i >= 0; i--) {
      gg.flashes[i].life -= dt;
      if (gg.flashes[i].life <= 0) gg.flashes.splice(i, 1);
    }
    for (let i = gg.bolts.length - 1; i >= 0; i--) {
      gg.bolts[i].life -= dt;
      if (gg.bolts[i].life <= 0) gg.bolts.splice(i, 1);
    }
    for (let i = gg.speechBubbles.length - 1; i >= 0; i--) {
      gg.speechBubbles[i].life -= dt; gg.speechBubbles[i].y -= 8 * dt;
      if (gg.speechBubbles[i].life <= 0) gg.speechBubbles.splice(i, 1);
    }
    if (gg.delayedSays && gg.delayedSays.length) {
      for (let i = gg.delayedSays.length - 1; i >= 0; i--) {
        const ds = gg.delayedSays[i];
        ds.delay -= dt;
        if (ds.delay <= 0) {
          gg.delayedSays.splice(i, 1);
          if (ds.enemy && !ds.enemy.dead) ggEnemySay(ds.enemy, ds.kind, true);
          else ggSpawnBubbleAt(ds.x, ds.y, ds.sid, ds.col, ds.kind);
        }
      }
    }

    if (gg.phase === "setup") return;

    if (gg.phase === "cutscene") {
      const txt = ggActiveDlg()[gg.dlgIdx].txt;
      const prev = Math.floor(gg.dlgChars);
      gg.dlgChars = Math.min(txt.length, gg.dlgChars + dt * 36);
      if (Math.floor(gg.dlgChars) > prev && Math.floor(gg.dlgChars) % 3 === 0) {
        playSfx("text_blip", ggActiveDlg()[gg.dlgIdx].who === "hero" ? 1.05 : 0.85);
      }
      return;
    }
    if (gg.phase === "win_cutscene") {
      if (gg.winWalking) {
        gg.winWalkT += dt;
        if (gg.winWalkT >= 4.4) enterGGWin();
      } else {
        const wtxt = ggActiveWinDlg()[gg.winDlgIdx].txt;
        const wprev = Math.floor(gg.winDlgChars);
        gg.winDlgChars = Math.min(wtxt.length, gg.winDlgChars + dt * 32);
        if (Math.floor(gg.winDlgChars) > wprev && Math.floor(gg.winDlgChars) % 3 === 0) {
          playSfx("text_blip", ggActiveWinDlg()[gg.winDlgIdx].who === "hero" ? 1.05 : 0.80);
        }
      }
      return;
    }
    if (gg.phase === "glory_kill") {
      gg.gkT += dt;
      if (gg.gkSfxStage === 0 && gg.gkT >= 0.72) {
        gg.gkSfxStage = 1; gg.shake = 8;
        playSfx(["icke", "dune", "crystal"].includes(gg.gkSpecies) ? "dropkick" : "click", gg.gkSpecies === "albino" ? 1.25 : 0.72);
      } else if (gg.gkSfxStage === 1 && gg.gkT >= 1.25) {
        gg.gkSfxStage = 2; gg.shake = 10; playSfx("hurt", 0.92);
      } else if (gg.gkSfxStage === 2 && gg.gkT >= 1.85) {
        gg.gkSfxStage = 3; gg.shake = 12; gg.flashA = 0.75; gg.flashCol = GG_GLORY_KILLS[gg.gkSpecies].col;
        playSfx(["baron", "orange", "roza"].includes(gg.gkSpecies) ? "shockwave" : "stomp", 0.85);
      } else if (gg.gkSfxStage === 3 && gg.gkT >= 2.26) {
        gg.gkSfxStage = 4;
        playSfx("text_blip", ["leapy", "crystal", "chompy", "velvet"].includes(gg.gkSpecies) ? 1.25 : 0.82);
      }
      if (gg.gkT >= 3.85) {
        finishGGGloryKill();
      }
      return;
    }
    if (gg.phase === "last_stand") {
      gg.lastStandT += dt;
      let zTarget = 1.0;
      if (gg.lastStandT < 0.46) {
        const kIn = Math.min(1, gg.lastStandT / 0.46);
        zTarget = 1.0 + (1.55 - 1.0) * (1 - Math.pow(1 - kIn, 3));
      } else if (gg.lastStandT < 1.85) {
        zTarget = 1.55;
      } else {
        const kOut = Math.min(1, (gg.lastStandT - 1.85) / 0.80);
        zTarget = 1.55 + (1.0 - 1.55) * (kOut * kOut * (3 - 2 * kOut));
      }
      gg.camZoom = zTarget;
      // Lock camera STRICTLY onto the hero during Last Stand zoom transition!
      gg.camFocusX = gg.px;
      gg.camFocusY = gg.py - 10;
      if (gg.lastStandStage === 0 && gg.lastStandT >= 0.82) {
        const isCrowLS = gg.heroSkin === "crow";
        gg.lastStandStage = 1;
        gg.flashA = 0.95; gg.flashCol = isCrowLS ? "#f51a38" : "#fff5b8"; gg.shake = 6;
        gg.hp = ggMaxHp(); gg.energy = 100; gg.frostT = 0; gg.webT = 0; gg.webBreak = 0; gg.projs = [];
        playSfx("powerup", 1.15); playSfx("lightning", 1.35);
        // Time Money keeps the Survival track and only changes its 2v3/2v2/2v1
        // mix. Other modes retain the original Last Stand soundtrack switch.
        if (!gg.timeMoney) { resetGGMusicFx(); playBgm("gg_last_stand"); }
        else ggForceTimeMoneyMusicRate();
        ggSpawnRing(gg.px, gg.py, isCrowLS ? "#f51a38" : "#ffe647", 115, 320, 5);
        ggSpawnRing(gg.px, gg.py, isCrowLS ? "#ffa6b5" : "#ffffe0", 78, 240, 3.5);
        ggSpawnParticles(gg.px, gg.py, 44, isCrowLS ? "#f21f3d" : "#ffdb42", 60, 280, 110, 0.95, 3.0);
        ggSpawnParticles(gg.px, gg.py, 24, isCrowLS ? "#2e050d" : "#ffffe6", 40, 220, 60, 0.80, 2.4);
        if (isCrowLS) ggPopup(gg.px, gg.py - 34, "ДЕМОН.EXE ПРОБУЖДЁН!", "#ff334d");
        const lsSpeakers = [];
        gg.enemies.forEach((ae) => {
          if (!ae.dead) { ae.vx = (ae.x >= gg.px ? 1 : -1) * 240; ae.vy = -140; ae.panicT = Math.max(ae.panicT || 0, 4.2); lsSpeakers.push(ae); }
        });
        for (let k = lsSpeakers.length - 1; k > 0; k--) {
          const j = Math.floor(Math.random() * (k + 1));
          [lsSpeakers[k], lsSpeakers[j]] = [lsSpeakers[j], lsSpeakers[k]];
        }
        for (let k = 0; k < Math.min(2, lsSpeakers.length); k++) {
          ggEnemySay(lsSpeakers[k], "last_stand", true);
        }
      }
      if (gg.lastStandT >= 2.65) finishGGLastStand();
      return;
    }
    if (gg.phase === "gameover") {
      gg.goT = (gg.goT || 0) + dt;
      if (gg.goT >= 0.42 && !gg.goThud) {
        gg.goThud = true;
        gg.shake = Math.max(gg.shake || 0, 4.5);
        playSfx("stomp", 0.55);
        for (let i = 0; i < 14; i++) {
          gg.goDust.push({
            x: CAM_W / 2 + (Math.random() - 0.5) * 36,
            y: 236,
            vx: (Math.random() - 0.5) * 144,
            vy: -14 - Math.random() * 38,
            s: 1.6 + Math.random() * 1.4,
            col: i < 5 ? "#d12438" : "#c2b8a3",
            life: 0.32 + Math.random() * 0.30,
            max: 0.62,
          });
        }
      }
      if (gg.goT >= 0.95) {
        if (gg.goTimer > 0) gg.goTimer = Math.max(0, gg.goTimer - dt);
        else {
          gg.goZeroT = (gg.goZeroT || 0) + dt;
          if (gg.goZeroT >= 0.45) { enterGGRozaEnding(); return; }
        }
      }
      gg.goDust = (gg.goDust || []).filter((p) => {
        p.life -= dt; p.vy += 210 * dt; p.x += p.vx * dt; p.y += p.vy * dt;
        return p.life > 0 && p.y <= 240;
      });
      gg.camZoom = 1.0; gg.camFocusX = CAM_W / 2; gg.camFocusY = CAM_H / 2;
      return;
    }
    if (gg.phase === "roza_ending") {
      gg.rozaT = (gg.rozaT || 0) + dt;
      if (gg.rozaStep === 0 && gg.rozaT >= 0.15) { gg.rozaStep = 1; playSfx("text_blip", 1.18); }
      else if (gg.rozaStep === 1 && gg.rozaT >= 1.35) { gg.rozaStep = 2; gg.shake = 3.0; playSfx("jump", 0.95); }
      else if (gg.rozaStep === 2 && gg.rozaT >= 1.92) { gg.rozaStep = 3; gg.shake = 3.8; playSfx("text_blip", 1.42); }
      else if (gg.rozaStep === 3 && gg.rozaT >= 2.85) { gg.rozaStep = 4; playSfx("double_jump", 1.10); }
      else if (gg.rozaStep === 4 && gg.rozaT >= 5.75) { gg.rozaStep = 5; playSfx("powerup", 0.95); }
      for (const rp of (gg.rozaPetals || [])) {
        rp.y += rp.vy * dt;
        rp.x += Math.sin(gg.rozaT * 1.9 + rp.ph) * 14 * dt;
        if (rp.y > CAM_H + 6) { rp.y = 104; rp.x = 24 + Math.random() * (CAM_W - 48); }
      }
      gg.camZoom = 1.0; gg.camFocusX = CAM_W / 2; gg.camFocusY = CAM_H / 2;
      return;
    }
    if (gg.phase !== "fight" && gg.phase !== "sandbox") { gg.camZoom = 1.0; gg.camFocusX = CAM_W / 2; gg.camFocusY = CAM_H / 2; return; }
    if (gg.hitStop > 0) { gg.hitStop -= dt; return; }
    if (gg.phase === "fight" && gg.timeMoney) {
      // Use real time, not the turbo gameplay delta. Pause, hit-stop, overlays
      // and slow-motion animation frames preserve the exact remaining value.
      const expired = ggUpdateTimeMoneyTimer(rawDt, !timeMoneyAnimationStop && (gg.waveDelayT || 0) <= 0);
      ggApplyTimeMoneyMusic();
      if (expired) { endGGTimeMoney(false, "timeout"); return; }
    }

    gg.invuln = Math.max(0, gg.invuln - dt);
    gg.dashCd = Math.max(0, gg.dashCd - dt);
    gg.frostT = Math.max(0, gg.frostT - dt);
    gg.blockT = Math.max(0, (gg.blockT || 0) - dt);
    gg.blockHitT = Math.max(0, (gg.blockHitT || 0) - dt);
    gg.parryT = Math.max(0, (gg.parryT || 0) - dt);
    gg.healT = Math.max(0, (gg.healT || 0) - dt);
    gg.heroHurtT = Math.max(0, (gg.heroHurtT || 0) - dt);
    // Easter-egg skeleton watcher: 5% chance every 5s to drink ketchup and toss empty bottle!
    if ((gg.watcherKetchupT || 0) > 0) {
      gg.watcherKetchupT = Math.max(0, gg.watcherKetchupT - dt);
      const wEl = 2.6 - gg.watcherKetchupT;
      if (wEl >= 0.85 && !gg.watcherGulped) { gg.watcherGulped = true; playSfx("tick", 0.78); }
      if (wEl >= 1.65 && !gg.watcherTossed) {
        gg.watcherTossed = true;
        const tDir = gg.px >= GG_WATCHER_POS.x ? -1 : 1;
        gg.watcherBottles.push({
          x: GG_WATCHER_POS.x + tDir * 12,
          y: GG_WATCHER_POS.y - 26,
          vx: tDir * (76 + Math.random() * 28),
          vy: -(112 + Math.random() * 36),
          rot: 0,
          rv: tDir * (380 + Math.random() * 160),
          bounced: false,
          life: 3.4,
        });
      }
    } else {
      gg.watcherCheckT = (gg.watcherCheckT || 0) + dt;
      if (gg.watcherCheckT >= 5.0) {
        gg.watcherCheckT -= 5.0;
        if (Math.random() < 0.05) {
          gg.watcherKetchupT = 2.6;
          gg.watcherTossed = false;
          gg.watcherGulped = false;
          unlockGGAch("ketchup_witness");
        }
      }
    }
    gg.watcherBottles = (gg.watcherBottles || []).filter((wb) => {
      wb.life -= dt; wb.vy += 620 * dt; wb.x += wb.vx * dt; wb.y += wb.vy * dt; wb.rot += wb.rv * dt;
      if (wb.y >= GG_FLOOR_Y - 5) {
        wb.y = GG_FLOOR_Y - 5;
        if (!wb.bounced) {
          wb.bounced = true;
          wb.vy = -Math.abs(wb.vy) * 0.36; wb.vx *= 0.56; wb.rv *= 0.45;
          wb.life = Math.min(wb.life, 1.35);
          playSfx("tick", 1.35);
        } else { wb.vy = 0; wb.vx *= 0.85; }
      }
      return wb.life > 0 && wb.x > -20 && wb.x < GG_ARENA_W + 20;
    });
    if (gg.webT > 0) {
      gg.webT = Math.max(0, gg.webT - dt);
      gg.webWiggle = (gg.webWiggle || 0) * Math.max(0, 1 - dt * 16);
      if (gg.webT <= 0) {
        gg.webBreak = 0; gg.webLastDir = 0; gg.webWiggle = 0;
        ggPopup(gg.px, gg.py - 24, "СВОБОДЕН!", "#bff5ff");
      }
    }
    if (gg.comboT > 0) { gg.comboT -= dt; if (gg.comboT <= 0) gg.combo = 0; }
    if (gg.waveR >= 0) { gg.waveR += dt * 560; if (gg.waveR > 640) gg.waveR = -1; }
    // Smooth dynamic camera: look-ahead + crowd pullout + micro-zoom kicks!
    let nearDx = 0, nearD = 9999, liveCnt = 0;
    for (const ce of gg.enemies) {
      if (!ce.dead) {
        liveCnt++;
        const cd = Math.abs(ce.x - gg.px);
        if (cd < nearD) { nearD = cd; nearDx = Math.max(-110, Math.min(110, ce.x - gg.px)); }
      }
    }
    const targetCamX = Math.max(CAM_W / 2, Math.min(GG_ARENA_W - CAM_W / 2, gg.px + gg.facing * 24 + nearDx * 0.22));
    gg.camX = (gg.camX || CAM_W / 2) + (targetCamX - (gg.camX || CAM_W / 2)) * Math.min(1, dt * 7.5);
    const crowdZ = liveCnt >= 6 ? 0.92 : liveCnt >= 4 ? 0.96 : 1.0;
    const targetZ = Math.max(0.90, Math.min(1.18, crowdZ + (gg.camZoomKick || 0) + ((gg.finSlowT || 0) > 0 ? 0.12 : 0)));
    gg.camZoom = (gg.camZoom || 1.0) + (targetZ - (gg.camZoom || 1.0)) * Math.min(1, rawDt * 9.5);
    gg.camFocusX = gg.camX;
    gg.camFocusY = targetZ > 1.01 ? (CAM_H / 2) * 0.75 + Math.max(CAM_H * 0.42, Math.min(CAM_H * 0.56, gg.py - 6)) * 0.25 : CAM_H / 2;

    // Sweeping spotlight beam + blood rain + ice patches + web traps + barrels
    gg.spotX = (gg.spotX !== undefined ? gg.spotX : 280) + (gg.spotDir || 1) * (gg.waveEvent === "blackout" ? 72 : 42) * dt;
    if (gg.spotX > GG_ARENA_W - 60) gg.spotDir = -1; else if (gg.spotX < 60) gg.spotDir = 1;
    if ((gg.waveEvent === "blood_rain" || gg.waveEvent === "storm") && gg.rainDrops) {
      for (const rd of gg.rainDrops) {
        rd.y += rd.spd * dt * (gg.waveEvent === "storm" ? 1.2 : 1.0);
        rd.x -= (gg.waveEvent === "storm" ? 195 : 48) * dt;
        if (rd.y >= GG_FLOOR_Y) { rd.y = -4 - Math.random() * 26; rd.x = Math.random() * (GG_ARENA_W + 40); }
        if (rd.x < -20) rd.x = GG_ARENA_W + 20;
      }
    }
    if (gg.waveEvent === "storm" && gg.phase === "fight" && gg.dashT <= 0 && gg.nutRamT <= 0) {
      gg.px = Math.max(22, Math.min(GG_ARENA_W - 22, gg.px - 56 * dt));
    }
    if ((gg.watcherReactT || 0) > 0) gg.watcherReactT = Math.max(0, gg.watcherReactT - dt);
    if (gg.waveEvent === "blood_rain" || gg.waveEvent === "storm") unlockGGAch("watcher_rain");
    else if (gg.waveEvent === "blackout" || gg.waveEvent === "phantoms") unlockGGAch("watcher_void");
    if (gg.waveEvent === "gold_rush" && gg.phase === "fight") {
      gg.goldCoins = gg.goldCoins || [];
      if (gg.goldCoins.length < 5 && Math.random() < dt * 1.4) {
        gg.goldCoins.push({ x: 60 + Math.random() * (GG_ARENA_W - 120), y: GG_FLOOR_Y - 14 - Math.random() * 88, life: 7.5 });
      }
      gg.goldCoins = gg.goldCoins.filter((gc) => {
        gc.life -= dt;
        if (Math.hypot(gg.px - gc.x, gg.py - gc.y) <= 24) {
          gg.score += 350; gg.energy = Math.min(100, gg.energy + 12);
          gg.goldCoinsGot = (gg.goldCoinsGot || 0) + 1;
          if (gg.goldCoinsGot >= 10) unlockGGAch("coin_10");
          ggPopup(gc.x, gc.y - 12, "+350 GOLD", "#ffe64d");
          ggSpawnParticles(gc.x, gc.y, 8, "#ffe64d", 30, 110, 60, 0.35, 2.0);
          playSfx("click", 1.55); return false;
        }
        return gc.life > 0;
      });
    }
    if (gg.barrelAnims) gg.barrelAnims = gg.barrelAnims.filter((ba) => (ba.t += rawDt) < ba.dur);
    if (gg.shockArcs) gg.shockArcs = gg.shockArcs.filter((sa) => (sa.life -= rawDt) > 0);
    if (gg.toxicClouds) {
      gg.toxicClouds = gg.toxicClouds.filter((tc) => {
        tc.life -= dt; tc.tick -= dt;
        if (tc.tick <= 0) {
          tc.tick = 0.55;
          for (const e of gg.enemies) {
            if (!e.dead && Math.hypot(e.x - tc.x, e.y - tc.y) <= tc.r) {
              const wasA = !e.dead; hurtGGEnemy(e, 1, true);
              if (wasA && e.dead) { unlockGGAch("toxic_melt"); if (gg.runStats) { gg.runStats.barrelKills++; if (gg.runStats.barrelKills >= 5) unlockGGAch("barrel_king"); } }
            }
          }
        }
        return tc.life > 0;
      });
    }
    if (gg.achToasts) gg.achToasts = gg.achToasts.filter((at) => (at.life -= rawDt) > 0);
    if (gg.icePatches) gg.icePatches = gg.icePatches.filter((ip) => (ip.life -= dt) > 0);
    if (gg.webTraps) {
      gg.webTraps = gg.webTraps.filter((wt) => {
        wt.life -= dt;
        if (gg.phase === "fight" && gg.webT <= 0 && Math.abs(gg.px - wt.x) <= wt.r && Math.abs(gg.py - wt.y) <= 18) {
          gg.webT = 0.85; gg.webBreak = 0; ggSpawnRing(gg.px, gg.py, "#f2e6ff", 30, 175, 2.4); playSfx("tick", 0.72);
          return false;
        }
        return wt.life > 0;
      });
    }
    if (gg.barrels) {
      const aliveB = [];
      for (const b of gg.barrels) {
        if (b.dead) continue;
        b.flash = Math.max(0, (b.flash || 0) - dt);
        if (b.fuse > 0) { b.fuse += dt; if (b.fuse >= 0.14) { explodeGGBarrel(b); continue; } }
        aliveB.push(b);
      }
      gg.barrels = aliveB;
    }
    // Low-HP trauma vignette + looping heartbeatloop.mp3!
    const hpRat = gg.hp / Math.max(1, ggMaxHp());
    const wantTr = (gg.phase === "fight" && gg.hp > 0 && hpRat <= 0.34) ? Math.max(0.18, Math.min(1.0, (0.36 - hpRat) / 0.30)) : 0;
    gg.traumaA = (gg.traumaA || 0) + (wantTr - (gg.traumaA || 0)) * Math.min(1, rawDt * 5.0);
    if (window.GG_EXT && window.GG_EXT.setHeartbeat) {
      window.GG_EXT.setHeartbeat((gg.phase === "fight" && gg.hp > 0 && !gg.paused) ? gg.traumaA : 0, muted);
    }

    if (gg.curArena === "xmas" && gg.snowFlakes) {
      for (const sf of gg.snowFlakes) {
        sf.y += sf.vy * dt;
        sf.x += (sf.vx + Math.sin(gg.t * 1.8 + sf.ph) * 14) * dt;
        if (sf.y > GG_FLOOR_Y + 4) { sf.y = -6; sf.x = Math.random() * GG_ARENA_W; }
        if (sf.x < 0) sf.x = GG_ARENA_W; else if (sf.x > GG_ARENA_W) sf.x = 0;
      }
    } else if (gg.curArena === "exe" && gg.exeFlowers) {
      for (const ef of gg.exeFlowers) {
        if (ef.blinkT > 0) ef.blinkT = Math.max(0, ef.blinkT - dt);
        else { ef.blinkCd -= dt; if (ef.blinkCd <= 0) { ef.blinkT = 0.14; ef.blinkCd = 2.4 + Math.random() * 4.8; } }
      }
    } else if (gg.curArena === "backrooms") {
      if (gg.backroomsDipT > 0) {
        gg.backroomsDipT -= dt;
        const flk = Math.sin(gg.t * 58) * 0.5 + 0.5;
        gg.backroomsDim = gg.backroomsDipT > 0.12 ? 0.28 + flk * 0.38 : gg.backroomsDipT * 3.0;
      } else {
        gg.backroomsDim = Math.max(0, (gg.backroomsDim || 0) - dt * 4.5);
        gg.backroomsDipCd -= dt;
        if (gg.backroomsDipCd <= 0) {
          gg.backroomsDipT = 0.42 + Math.random() * 0.53;
          gg.backroomsDipCd = 4.2 + Math.random() * 4.6;
          playSfx("lamp_off", 0.88 + Math.random() * 0.24);
        }
      }
    }
    if (gg.hp > 0 && gg.hp <= Math.floor(ggMaxHp() * 0.25)) {
      gg.lowHpSayCd -= dt;
      if (!gg.lowHpWarned || gg.lowHpSayCd <= 0) {
        gg.lowHpWarned = true; gg.lowHpSayCd = 6.5 + Math.random() * 3.0;
        const living = gg.enemies.filter((a) => !a.dead);
        if (living.length) ggEnemySay(living[Math.floor(Math.random() * living.length)], "hero_low", true);
      }
    } else if (gg.hp > Math.floor(ggMaxHp() * 0.25)) gg.lowHpWarned = false;

    const isCrowU = gg.heroSkin === "crow";
    const isNutU = gg.heroSkin === "nut";
    gg.nutSlashT = Math.max(0, (gg.nutSlashT || 0) - dt);
    gg.nutSlashCd = Math.max(0, (gg.nutSlashCd || 0) - dt);
    gg.nutTauntCd = Math.max(0, (gg.nutTauntCd || 0) - dt);
    const moveIn = (ggKeys.has("ArrowRight") || ggKeys.has("KeyD") ? 1 : 0) - (ggKeys.has("ArrowLeft") || ggKeys.has("KeyA") ? 1 : 0);
    const spMult = (((gg.nutRamT || 0) <= 0 && gg.frostT > 0) ? 0.68 : ((gg.nutRamT || 0) <= 0 && gg.webT > 0) ? 0.60 : 1.0) * (isCrowU && gg.lastStandActive ? 1.20 : 1.0);
    const is1xU = gg.heroSkin === "1x";
    gg.oneXSlashT = Math.max(0, (gg.oneXSlashT || 0) - dt);
    gg.oneXThrowT = Math.max(0, (gg.oneXThrowT || 0) - dt);
    gg.oneXEyeAnimT = Math.max(0, (gg.oneXEyeAnimT || 0) - dt);
    gg.oneXSummonT = Math.max(0, (gg.oneXSummonT || 0) - dt);
    gg.oneXMassCd = Math.max(0, (gg.oneXMassCd || 0) - dt);
    gg.oneXEntangleCd = Math.max(0, (gg.oneXEntangleCd || 0) - dt);
    gg.oneXEyeCd = Math.max(0, (gg.oneXEyeCd || 0) - dt);
    gg.oneXEyeT = Math.max(0, (gg.oneXEyeT || 0) - dt);
    // Update 1x1x1x1 Mass Infection waves, Entanglement swords & Rotten Zombies!
    gg.oneXWaves = gg.oneXWaves || []; gg.oneXSwords = gg.oneXSwords || []; gg.oneXMinions = gg.oneXMinions || [];
    for (let wi = gg.oneXWaves.length - 1; wi >= 0; wi--) {
      const w = gg.oneXWaves[wi]; w.x += w.vx * dt; w.life -= dt;
      if (Math.floor(gg.t * 30) % 2 === 0) ggSpawnParticles(w.x, w.y + (Math.random() - 0.5) * 20, 1, "#3dff61", 10, 40, -20, 0.22, 1.8);
      if (gg.barrels) for (const br of gg.barrels) if (!br.dead && Math.abs(br.x - w.x) < 26 && Math.abs(br.y - w.y) < 28) explodeGGBarrel(br);
      for (const e of gg.enemies) {
        if (e.dead || w.hits.includes(e)) continue;
        if (Math.abs(e.x - w.x) < 28 && Math.abs(e.y - w.y) < 30) {
          w.hits.push(e);
          e.glitchT = Math.max(e.glitchT || 0, 4.2); e.poisonT = Math.max(e.poisonT || 0, 4.0); e.poisonTick = Math.min(e.poisonTick || 0.95, 0.75);
          gg.energy = Math.min(100, gg.energy + 6);
          hurtGGEnemy(e, Math.abs(e.x - gg.px) < 95 ? 3 : 2, true);
          if (w.hits.length >= 3) unlockGGAch("one_x_mass");
        }
      }
      if (w.life <= 0 || w.x < -40 || w.x > GG_ARENA_W + 40) gg.oneXWaves.splice(wi, 1);
    }
    for (let si = gg.oneXSwords.length - 1; si >= 0; si--) {
      const sw = gg.oneXSwords[si]; sw.x += sw.vx * dt; sw.life -= dt;
      let hitS = false;
      if (gg.barrels) for (const br of gg.barrels) if (!br.dead && Math.abs(br.x - sw.x) < 22 && Math.abs(br.y - sw.y) < 22) { explodeGGBarrel(br); hitS = true; break; }
      if (!hitS) for (const e of gg.enemies) {
        if (e.dead) continue;
        if (Math.abs(e.x - sw.x) < 24 && Math.abs(e.y - sw.y) < 26) {
          e.glitchT = Math.max(e.glitchT || 0, 5.0); e.shieldT = 0; e.hurtT = 0.65;
          const dxP = gg.px - e.x;
          e.x = Math.max(36, Math.min(GG_ARENA_W - 36, e.x + Math.sign(dxP) * Math.min(Math.max(0, Math.abs(dxP) - 28), 125)));
          ggSpawnRing(e.x, e.y, "#73ff8c", 36, 220, 2.8);
          ggPopup(e.x, e.y - 22, "ENTANGLED!", "#73ff94");
          hurtGGEnemy(e, 2, true); unlockGGAch("one_x_entangle"); hitS = true; break;
        }
      }
      if (hitS || sw.life <= 0 || sw.x < -30 || sw.x > GG_ARENA_W + 30) gg.oneXSwords.splice(si, 1);
    }
    for (let zi = gg.oneXMinions.length - 1; zi >= 0; zi--) {
      const z = gg.oneXMinions[zi]; z.life -= dt; z.hitCd = Math.max(0, (z.hitCd || 0) - dt); z.hurtCd = Math.max(0, (z.hurtCd || 0) - dt);
      z.vy += GG_GRAVITY * dt; z.y += z.vy * dt; if (z.y >= GG_FLOOR_Y - 14) { z.y = GG_FLOOR_Y - 14; z.vy = 0; }
      let tgt = null, bd = 9999;
      for (const e of gg.enemies) { if (e.dead) continue; const dd = Math.abs(e.x - z.x); if (dd < bd) { bd = dd; tgt = e; } }
      if (tgt) {
        const dxz = tgt.x - z.x; z.facing = dxz >= 0 ? 1 : -1;
        z.x = Math.max(30, Math.min(GG_ARENA_W - 30, z.x + z.facing * 124 * dt));
        if (Math.abs(dxz) < 26 && Math.abs(tgt.y - z.y) < 36) {
          if (z.hitCd <= 0) {
            z.hitCd = 0.85; tgt.glitchT = Math.max(tgt.glitchT || 0, 3.0); tgt.poisonT = Math.max(tgt.poisonT || 0, 3.0);
            ggSpawnParticles(tgt.x, tgt.y, 6, "#47ff6b", 25, 95, 60, 0.25, 1.9);
            hurtGGEnemy(tgt, 1, false, true);
          }
          if ((tgt.glitchT || 0) <= 0 && z.hurtCd <= 0) {
            z.hurtCd = 0.72; z.hp -= 1;
            ggSpawnParticles(z.x, z.y, 5, "#38e657", 20, 75, 90, 0.22, 1.8);
          }
        }
      }
      if (z.life <= 0 || z.hp <= 0) { ggSpawnParticles(z.x, z.y, 8, "#3de65c", 25, 90, 80, 0.3, 2.0); gg.oneXMinions.splice(zi, 1); }
    }
    const hBaseSpd = is1xU ? 192 * ((gg.oneXEyeT || 0) > 0 ? 1.45 : 1.0) : (isNutU ? 168 : 218);
    if (isCrowU && gg.lastStandActive && Math.floor(gg.t * 20) % 2 === 0) {
      ggSpawnParticles(gg.px + (Math.random() * 16 - 8), gg.py + (Math.random() * 20 - 10), 1, "#f2243d", 10, 35, -25, 0.28, 1.8);
    }
    gg.afterCd -= dt;
    const fHeld = ggKeys.has("KeyF");
    gg.blocking = !isNutU && !is1xU && (fHeld || (gg.blockT || 0) > 0) && gg.webT <= 0 && gg.dashT <= 0 && gg.kickT <= 0 && !gg.kickCharging && (gg.heroHurtT || 0) <= 0.22 && gg.hp > 0;
    if ((gg.nutRamT || 0) > 0) {
      gg.blocking = false; gg.webT = 0; gg.frostT = 0; gg.kickCharging = false; gg.kickT = 0; gg.dashT = 0;
      gg.nutRamT = Math.max(0, gg.nutRamT - dt);
      gg.invuln = Math.max(gg.invuln, 0.15);
      const gravF = gg.waveEvent === "low_grav" ? 0.48 : 1.0;
      gg.facing = gg.nutRamDir; gg.vx = gg.nutRamDir * 365; gg.vy = Math.min(gg.vy + GG_GRAV * gravF * dt, 520);
      if (gg.afterCd <= 0) { gg.afterCd = 0.032; ggSpawnAfter("ram_0", "#ff2942"); }
      if (Math.floor(gg.t * 28) % 2 === 0) ggSpawnParticles(gg.px + gg.nutRamDir * 16, gg.py, 1, "#ffe042", 20, 90, 60, 0.22, 1.9);
      if (gg.nutRamT <= 0) gg.vx = gg.nutRamDir * 90;
    } else if (gg.webT > 0) {
      gg.blocking = false; gg.blockT = 0;
      gg.vx += (0 - gg.vx) * Math.min(1, dt * 22);
      gg.vy += GG_GRAV * (gg.waveEvent === "low_grav" ? 0.48 : 1.0) * dt;
      gg.dashT = 0; gg.kickT = 0; gg.kickCharging = false;
    } else if (gg.dashT > 0) {
      gg.blocking = false;
      gg.dashT -= dt; gg.vx = gg.dashDir * (isCrowU ? 485 : 440); gg.vy = 0;
      if (gg.afterCd <= 0) { gg.afterCd = isCrowU ? 0.030 : 0.032; ggSpawnAfter("jump_0", isCrowU ? "#f22942" : "#61f5ff"); }
    } else if (gg.kickT > 0) {
      gg.blocking = false;
      gg.kickT -= dt; gg.vx = gg.kickDir * ((isCrowU ? 495 : 420) + (gg.kickDmg - 2) * (isCrowU ? 75 : 65)); gg.vy = 0;
      if (gg.afterCd <= 0) { gg.afterCd = isCrowU ? 0.026 : 0.028; ggSpawnAfter("dropkick_0", isCrowU && gg.kickDmg >= 4 ? "#ff2942" : gg.kickDmg === 4 ? "#ffeb47" : "#ff5770"); }
    } else if (gg.kickCharging) {
      gg.blocking = false;
      gg.kickCharge = Math.min(1, (gg.kickCharge || 0) + dt * (isCrowU ? 1.55 : 1.15));
      if (moveIn !== 0) gg.facing = moveIn;
      gg.vx = moveIn * 218 * spMult * (isCrowU ? 0.45 : 0.38);
      gg.vy += GG_GRAV * (gg.waveEvent === "low_grav" ? 0.48 : 1.0) * dt;
      if (Math.floor(gg.t * 24) % 3 === 0) {
        const sc = gg.kickCharge >= 0.62 ? (isCrowU ? "#ff3352" : "#fff047") : gg.kickCharge >= 0.30 ? "#ff9e3d" : "#ff6b80";
        ggSpawnParticles(gg.px + (Math.random() * 20 - 10), gg.py + (Math.random() * 18 - 8), 1, sc, 25, 75, -40, 0.22, 1.8);
      }
    } else if (gg.blocking) {
      if (moveIn !== 0) gg.facing = moveIn;
      gg.vx = moveIn * 218 * spMult * (isCrowU ? 0.52 : 0.42);
      gg.vy += GG_GRAV * (gg.waveEvent === "low_grav" ? 0.48 : 1.0) * dt;
    } else if ((gg.heroHurtT || 0) > 0.14) {
      gg.vx += (0 - gg.vx) * Math.min(1, dt * 3.5);
      gg.vy += GG_GRAV * (gg.waveEvent === "low_grav" ? 0.48 : 1.0) * dt;
    } else {
      const onIce = gg.onGround && (gg.icePatches || []).some((ip) => Math.abs(gg.px - ip.x) <= ip.w * 0.5);
      if (onIce) gg.vx += (moveIn * hBaseSpd * spMult * 1.18 - gg.vx) * Math.min(1, dt * 1.9);
      else gg.vx = moveIn * hBaseSpd * spMult;
      if (moveIn !== 0) gg.facing = moveIn;
      gg.vy += GG_GRAV * (gg.waveEvent === "low_grav" ? 0.48 : 1.0) * dt;
    }

    const prevY = gg.py;
    const nextPx = gg.px + gg.vx * dt;
    if ((gg.nutRamT || 0) > 0 && (nextPx <= 22 || nextPx >= GG_ARENA_W - 22)) {
      gg.px = Math.min(GG_ARENA_W - 22, Math.max(22, nextPx));
      gg.nutRamT = 0; gg.vx = -gg.nutRamDir * 115; gg.vy = -125;
      gg.shake = 12; gg.hitStop = 0.06;
      ggSpawnRing(gg.px, gg.py, "#ff4757", 68, 320, 4.5);
      ggSpawnParticles(gg.px, gg.py, 24, "#ffdb52", 60, 260, 120, 0.45, 2.6);
      ggPopup(gg.px, gg.py - 26, "БАБАХ!", "#ff7042");
      playSfx("explosion", 1.05);
    } else {
      gg.px = Math.min(GG_ARENA_W - 18, Math.max(18, nextPx));
    }
    gg.py += gg.vy * dt;
    gg.prevOnGround = gg.onGround;
    gg.onGround = false;
    const dropHeld = ggKeys.has("ArrowDown") || ggKeys.has("KeyS");
    if (gg.vy >= 0 && !dropHeld) {
      for (const pl of GG_PLATS) {
        if (prevY + 15 <= pl.y + 8 && gg.py + 15 >= pl.y && gg.px >= pl.x - 6 && gg.px <= pl.x + pl.w + 6) {
          gg.py = pl.y - 15; gg.vy = 0; gg.onGround = true; gg.jumpsLeft = ggMaxJumps(); break;
        }
      }
    }
    if (gg.py >= GG_FLOOR_Y - 15) { gg.py = GG_FLOOR_Y - 15; gg.vy = 0; gg.onGround = true; gg.jumpsLeft = ggMaxJumps(); }
    if (gg.onGround && !gg.prevOnGround) ggSpawnParticles(gg.px, gg.py + 14, 6, "#e09ed9", 25, 85, 180, 0.25, 2);

    let alive = 0;
    const livingCount = gg.enemies.reduce((s, le) => s + (le.dead ? 0 : 1), 0);
    for (const e of gg.enemies) {
      if (e.flash > 0) e.flash = Math.max(0, e.flash - dt);
      e.hurtT = Math.max(0, (e.hurtT || 0) - dt);
      e.panicT = Math.max(0, (e.panicT || 0) - dt);
      if (e.dead) { e.deadT += dt; e.vy += GG_GRAV * dt; e.y = Math.min(GG_FLOOR_Y - 12, e.y + e.vy * dt); continue; }
      alive++;
      if ((e.freezeT || 0) > 0) {
        e.freezeT = Math.max(0, e.freezeT - dt);
        e.vx = 0; e.vy = Math.min(350, e.vy + GG_GRAV * dt);
        e.y = Math.min(GG_FLOOR_Y - 14, e.y + e.vy * dt);
        e.state = "idle";
        continue;
      }
      e.aliveT = (e.aliveT || 0) + dt;
      if (livingCount === 1 && gg.pendingSpawns.length === 0 && e.waveMulti) {
        e.panicT = Math.max(e.panicT, 0.9);
        if (!e.lastOneSaid) {
          e.lastOneSaid = true;
          ggEnemySay(e, "last_one", true);
        }
      } else if (e.aliveT >= 15.0 && !e.longAliveSaid) {
        e.longAliveSaid = true;
        ggEnemySay(e, "long_alive", true);
      }
      if (gg.kickT > 0 && Math.abs(gg.px - e.x) < 105 && Math.abs(gg.py - e.y) < 60) {
        e.panicT = Math.max(e.panicT, 1.2);
      }
      e.dir = gg.px >= e.x ? 1 : -1;
      if (gg.phase === "sandbox" && !gg.sbAi) {
        e.vx *= Math.pow(0.05, dt); e.vy = Math.min(350, e.vy + GG_GRAV * dt);
        e.y = Math.min(GG_FLOOR_Y - 14, e.y + e.vy * dt);
        e.state = "idle"; e.grounded = e.y >= GG_FLOOR_Y - 14;
        continue;
      }
      e.shieldT = Math.max(0, (e.shieldT || 0) - dt);
      if (e.id === "milky" && !e.bandaged && e.hp <= Math.max(1, Math.floor(e.maxHp / 2)) && e.hurtT <= 0) {
        if ((e.bandageT || 0) > 0) {
          e.bandageT += dt; e.vx *= 0.85; e.state = "hurt";
          if (e.bandageT >= 1.9) {
            e.bandaged = true; e.bandageT = 0; e.hp = Math.min(e.maxHp, e.hp + 2);
            ggSpawnRing(e.x, e.y, "#6effa3", 32, 165, 2.4); playSfx("powerup", 1.1);
          }
          continue;
        } else if (Math.abs(gg.px - e.x) > 105) { e.bandageT = 0.05; }
        else { e.vx = (e.x >= gg.px ? 1 : -1) * 118; }
      }
      if (e.elite) {
        if ((e.laserT || 0) > 0) {
          e.laserT += dt; e.vx *= 0.8;
          if (e.laserT >= 1.15) {
            const angL = e.laserAng || 0;
            const dxl = Math.cos(angL), dyl = Math.sin(angL);
            const relx = gg.px - e.x, rely = gg.py - (e.y - 4);
            const proj = relx * dxl + rely * dyl;
            const perp = Math.abs(relx * dyl - rely * dxl);
            if (proj >= 0 && proj <= 460 && perp <= 16) damageGGHero(e.id, 3, e.x);
            gg.shake = Math.max(gg.shake, 7); ggSpawnRing(e.x, e.y, "#ff5c70", 52, 240, 3.5);
            playSfx("shockwave", 1.1); e.laserT = 0; e.eliteCd = 4.2;
          }
          continue;
        }
        e.eliteCd = (e.eliteCd !== undefined ? e.eliteCd : 2.5) - dt;
        if (e.eliteCd <= 0 && Math.abs(gg.px - e.x) < 380) {
          if (e.id === "baron") {
            e.shieldT = 2.4; e.eliteCd = 5.4; ggSpawnRing(e.x, e.y, "#ffd147", 44, 190, 3.0); playSfx("tick", 0.72);
          } else if (e.id === "albino") {
            e.laserT = 0.01; e.laserAng = Math.atan2(gg.py - (e.y - 4), gg.px - e.x); e.eliteCd = 5.2; playSfx("tick", 1.35);
          } else if (e.id === "velvet") {
            gg.webTraps = gg.webTraps || [];
            gg.webTraps.push({ x: Math.max(36, Math.min(GG_ARENA_W - 36, gg.px)), y: GG_FLOOR_Y - 4, r: 26, life: 7.0 });
            e.eliteCd = 4.8; playSfx("click", 0.85);
          } else {
            const ang0 = Math.atan2(gg.py - e.y, gg.px - e.x);
            for (const fa of [-0.42, -0.21, 0, 0.21, 0.42]) {
              gg.projs.push({ x: e.x, y: e.y - 4, vx: Math.cos(ang0 + fa) * 195, vy: Math.sin(ang0 + fa) * 195, r: 4.5, col: "#ffd147", kind: "bullet", grav: 0, src: e.id, dmg: 1, ref: false, life: 2.8 });
            }
            e.eliteCd = 3.8; playSfx("click", 0.78);
          }
        }
      }
      if (livingCount === 1 && gg.pendingSpawns.length === 0 && (!gg.ambushQueue || gg.ambushQueue.length === 0) && e.waveMulti && window.GG_EXT) {
        if (window.GG_EXT.COWARD_IDS.includes(e.id)) { e.isPanicking = true; e.panicT = Math.max(e.panicT, 0.9); }
        else if (window.GG_EXT.RAGE_IDS.includes(e.id)) { e.rage = true; }
      }
      if (window.GG_EXT && (e.id === "orange" || e.id === "baron") && livingCount > 1) {
        let prot = null;
        for (const ally of gg.enemies) {
          if (ally !== e && !ally.dead && window.GG_EXT.PROTECT_IDS.includes(ally.id) && ally.hp <= Math.max(2, Math.floor(ally.maxHp * 0.6))) { prot = ally; break; }
        }
        if (prot) {
          const txP = prot.x + (gg.px >= prot.x ? 1 : -1) * 38;
          e.vx += ((txP > e.x ? 1 : -1) * 84 - e.vx) * Math.min(1, dt * 7);
        }
      }
      if (e.burst > 0) {
        e.burstT -= dt;
        if (e.burstT <= 0) {
          e.burst -= 1; e.burstT = 0.14;
          gg.projs.push({ x: e.x, y: e.y - 4, vx: e.dir * 210, vy: 0, r: 3.5, col: e.sp.color, kind: "bullet", grav: 0, src: e.id, dmg: 2, ref: false, life: 2.2 });
        }
      }
      if (e.tongueT > 0) {
        e.tongueT -= dt;
        e.tongueLen = (1 - Math.abs(e.tongueT / 0.24 - 1)) * 124;
        const tang = e.tongueAng !== undefined ? e.tongueAng : (e.dir >= 0 ? 0 : Math.PI);
        const tp0x = e.x, tp0y = e.y - 4;
        const svx = Math.cos(tang) * e.tongueLen, svy = Math.sin(tang) * e.tongueLen;
        const sl2 = Math.max(1, svx * svx + svy * svy);
        const pt = Math.max(0, Math.min(1, ((gg.px - tp0x) * svx + (gg.py - tp0y) * svy) / sl2));
        const cx = tp0x + svx * pt, cy = tp0y + svy * pt;
        if (Math.hypot(cx - gg.px, cy - gg.py) < 16) {
          gg.vx = -Math.sign(svx || e.dir) * 230; gg.vy = -150; e.tongueT = 0; e.tongueLen = 0;
          damageGGHero(e.id, 2, e.x);
        }
      } else e.tongueLen = 0;

      // HARD MODE 2 Bonus Attacks (ONLY active when gg.hardMode == true!)
      if (gg.hardMode && !e.dead && gg.phase === "fight") {
        e.kickCd = (e.kickCd || 0) - dt;
        e.hmVolleyCd = (e.hmVolleyCd !== undefined ? e.hmVolleyCd : 4.0) - dt;
        const hDistHm = Math.abs(e.x - gg.px), vDistHm = Math.abs(e.y - gg.py);
        if (hDistHm < 38 && vDistHm < 28 && e.kickCd <= 0 && (gg.nutRamT || 0) <= 0) {
          const isHeavyK = e.id === "baron" || e.id === "icke";
          e.kickCd = isHeavyK ? 2.1 : 2.8;
          const kdir = gg.px >= e.x ? 1 : -1;
          e.dir = kdir; e.state = "attack"; e.stT = 0.36;
          ggSpawnRing(e.x + kdir * 14, e.y, "#ff5238", 34, 220, 3.0);
          ggSpawnParticles(e.x + kdir * 16, e.y, 12, "#ffb83d", 50, 175, 90, 0.28, 2.2);
          ggPopup(e.x, e.y - 28, e.id === "icke" ? "ОТВАЛИ!" : e.id === "baron" ? "ПИНОК БАРОНА!" : "ПИНОК!", "#ff6b42");
          playSfx("stomp", 0.72);
          damageGGHero(e.id, 1, e.x);
          if (gg.invuln > 0 && (gg.heroHurtT || 0) >= 0.30) {
            gg.vx = kdir * (isHeavyK ? 365 : 305);
            gg.vy = isHeavyK ? -225 : -195;
          }
        } else if (e.hmVolleyCd <= 0 && hDistHm < 320) {
          e.hmVolleyCd = 3.8 + Math.random() * 1.8;
          e.state = "attack"; e.stT = 0.34;
          const hmx = e.x + e.dir * 12, hmy = e.y - 4;
          if (["albino", "roza", "velvet", "shelly", "orange", "crystal"].includes(e.id)) {
            const ang0 = Math.atan2(gg.py - hmy, gg.px - hmx);
            for (const fa of [-0.28, 0, 0.28]) {
              gg.projs.push({ x: hmx, y: hmy, vx: Math.cos(ang0 + fa) * 195, vy: Math.sin(ang0 + fa) * 195, r: 5.0, col: "#ff3d57", kind: "bullet", grav: 0, src: e.id, dmg: 1, ref: false, life: 2.6 });
            }
            ggPopup(e.x, e.y - 28, "ВЕЕР!", "#ff5766");
          } else {
            const wdirHm = gg.px >= e.x ? 1 : -1;
            gg.projs.push({ x: hmx, y: Math.min(GG_FLOOR_Y - 8, e.y + 6), vx: wdirHm * 218, vy: 0, r: 7.2, col: "#ff6b29", kind: "heavy", grav: 0, src: e.id, dmg: 2, ref: false, life: 2.4 });
            ggSpawnRing(hmx, hmy + 8, "#ff6b2e", 32, 190, 2.8);
            ggPopup(e.x, e.y - 28, "ВОЛНА!", "#ff8f33");
          }
          playSfx("click", 0.65);
        }
      }

      e.stT -= dt;
      if ((e.glitchT || 0) <= 0) e.atkCd -= dt;
      e.jumpCd = Math.max(0, (e.jumpCd || 0) - dt);
      e.dodgeCd = Math.max(0, (e.dodgeCd || 0) - dt);
      e.dropT = Math.max(0, (e.dropT || 0) - dt);
      // Do not let a long approach expire before the hero is crossed. Once the
      // crossing is complete, the short retreat timer runs normally.
      if ((e.wallBounceT || 0) > 0 && !e.wallBounceCrossed && e.wallBounceTargetX !== undefined) {
        e.wallBounceT = Math.max(0.001, e.wallBounceT - dt);
      } else {
        e.wallBounceT = Math.max(0, (e.wallBounceT || 0) - dt);
      }
      e.wallBounceCd = Math.max(0, (e.wallBounceCd || 0) - dt);
      e.sayCd = Math.max(0, (e.sayCd || 0) - dt);
      e.hurtSayCd = Math.max(0, (e.hurtSayCd || 0) - dt);
      e.glitchT = Math.max(0, (e.glitchT || 0) - dt);
      if ((e.poisonT || 0) > 0) {
        e.poisonT = Math.max(0, e.poisonT - dt);
        e.poisonTick = (e.poisonTick ?? 0.9) - dt;
        if (e.poisonTick <= 0) {
          e.poisonTick = 0.95;
          ggSpawnParticles(e.x, e.y - 6, 4, "#42ff61", 18, 62, -40, 0.28, 1.9);
          hurtGGEnemy(e, 1, false);
          if (e.dead) { alive = Math.max(0, alive - 1); continue; }
        }
      }
      const predPx = Math.min(GG_ARENA_W - 24, Math.max(24, gg.px + gg.vx * 0.24));
      const pdx = predPx - e.x, distH = Math.abs(gg.px - e.x);
      const tmMovement = gg.timeMoney && gg.phase === "fight";
      let wallBouncing = tmMovement && (e.wallBounceT || 0) > 0;
      // Contact is handled before attack selection: an attack cooldown must
      // not postpone the wall impact by an attack animation.
      if (tmMovement && !wallBouncing && (e.wallBounceCd || 0) <= 0 && (e.x <= GG_TIME_MONEY_WALL_MIN + 0.01 || e.x >= GG_TIME_MONEY_WALL_MAX - 0.01)) {
        e.x = e.x <= GG_TIME_MONEY_WALL_MIN + 0.01 ? GG_TIME_MONEY_WALL_MIN : GG_TIME_MONEY_WALL_MAX;
        ggTriggerTimeMoneyWallBounce(e);
        wallBouncing = true;
      }
      // Mark the crossing as soon as the enemy reaches the point beyond the
      // hero. The following short phase is a real retreat, not another clamp.
      if (tmMovement && (e.wallBounceT || 0) > 0 && !e.wallBounceCrossed && e.wallBounceTargetX !== undefined) {
        const targetX = e.wallBounceTargetX;
        if ((e.wallBounceDir >= 0 && e.x >= targetX) || (e.wallBounceDir < 0 && e.x <= targetX)) {
          e.wallBounceCrossed = true;
          e.wallBounceT = Math.min(e.wallBounceT, GG_TIME_MONEY_WALL_BOUNCE_RETREAT);
        }
      }
      const attackReady = (e.glitchT || 0) <= 0 && e.atkCd <= 0;
      const bounceMotion = wallBouncing ? { x: e.x, vx: e.vx, vy: e.vy } : null;
      if (attackReady) {
        ggEnemyAttack(e);
        // Attacks still fire, but their movement side effects cannot cancel the
        // wall jump or teleport the enemy away from its planned arc.
        if (bounceMotion) { e.x = bounceMotion.x; e.vx = bounceMotion.vx; e.vy = bounceMotion.vy; }
      }
      // A bounce may move and attack in the same frame; outside a bounce the
      // original attack-versus-movement behavior is unchanged.
      if (wallBouncing || (!attackReady && e.stT <= 0)) {
        e.state = "move";
        const timeMoneyAI = tmMovement;
        const moveS = e.sp.chase * (e.rage ? 1.35 : 0.78) * (e.spdMult || 1.0) * (timeMoneyAI ? GG_TIME_MONEY_SPEED : 1.0);
        const pref = ["orange", "albino", "baron", "shelly", "velvet", "roza"].includes(e.id) ? 175 : 82;
        let tvx;
        if (wallBouncing) {
          // Approach at the planned speed, then retreat away from the hero at
          // the normal evasive speed after the crossing has been completed.
          const bounceSpeed = e.wallBounceCrossed ? Math.max(180, moveS * 1.05) : Math.max(e.wallBounceSpeed || GG_TIME_MONEY_WALL_BOUNCE_SPEED, GG_TIME_MONEY_WALL_BOUNCE_SPEED);
          const bounceDir = e.wallBounceCrossed ? (e.wallBounceRetreatDir || -e.wallBounceDir || 1) : (e.wallBounceDir || 1);
          tvx = bounceDir * bounceSpeed;
          e.vx = tvx;
        } else if (timeMoneyAI) {
          const flee = window.GG_RULES ? window.GG_RULES.timeMoneyEvasiveDirection(e.x, gg.px, 24, GG_ARENA_W - 24) : (e.x >= gg.px ? 1 : -1);
          tvx = flee * moveS * 1.05;
        } else {
          tvx = Math.abs(pdx) > pref + 22 ? (pdx >= 0 ? 1 : -1) * moveS : Math.abs(pdx) < pref - 24 ? (pdx >= 0 ? -1 : 1) * moveS * 0.72 : Math.sin(gg.t * 2.2 + e.x * 0.03) * moveS * 0.45;
        }
        if (!wallBouncing) e.vx += (tvx - e.vx) * Math.min(1, dt * 8.5);
        const nextX = e.x + e.vx * dt;
        const hitLeft = tmMovement && (nextX < GG_TIME_MONEY_WALL_MIN || e.x <= GG_TIME_MONEY_WALL_MIN + 0.01);
        const hitRight = tmMovement && (nextX > GG_TIME_MONEY_WALL_MAX || e.x >= GG_TIME_MONEY_WALL_MAX - 0.01);
        if ((hitLeft || hitRight) && (e.wallBounceCd || 0) <= 0 && !wallBouncing) {
          e.x = hitLeft ? GG_TIME_MONEY_WALL_MIN : GG_TIME_MONEY_WALL_MAX;
          ggTriggerTimeMoneyWallBounce(e);
        } else {
          e.x = tmMovement
            ? Math.min(GG_TIME_MONEY_WALL_MAX, Math.max(GG_TIME_MONEY_WALL_MIN, nextX))
            : Math.min(GG_ARENA_W - 26, Math.max(24, nextX));
        }
        if (wallBouncing && !e.wallBounceCrossed && e.wallBounceTargetX !== undefined) {
          const targetX = e.wallBounceTargetX;
          if ((e.wallBounceDir >= 0 && e.x >= targetX) || (e.wallBounceDir < 0 && e.x <= targetX)) {
            e.wallBounceCrossed = true;
            e.wallBounceT = Math.min(e.wallBounceT, GG_TIME_MONEY_WALL_BOUNCE_RETREAT);
          }
        }
      }
      const gm = e.sp.trait === "glide" && e.vy > 0 ? 0.48 : 1.0;
      const prevEy = e.y;
      e.vy += GG_GRAV * gm * dt;
      e.y += e.vy * dt;
      let eGround = false;
      if (e.vy >= 0 && e.dropT <= 0 && !(wallBouncing && !e.wallBounceCrossed)) {
        for (const pl of GG_PLATS) {
          if (e.x >= pl.x - 4 && e.x <= pl.x + pl.w + 4 && prevEy + 14 <= pl.y + 8 && e.y + 14 >= pl.y) {
            e.y = pl.y - 14; e.vy = 0; eGround = true; break;
          }
        }
      }
      if (e.y >= GG_FLOOR_Y - 14) { e.y = GG_FLOOR_Y - 14; e.vy = 0; eGround = true; }
      e.grounded = eGround;
      if (eGround && (e.wallBounceT || 0) <= 0) {
        let threat = false;
        if ((gg.kickT > 0 || gg.dashT > 0) && distH < 86 && Math.abs(gg.py - e.y) < 46) {
          if ((e.x - gg.px) * (gg.kickT > 0 ? gg.kickDir : gg.dashDir) > 0) threat = true;
        }
        if (!threat) {
          for (const pr of gg.projs) { if (pr.ref && Math.hypot(pr.x - e.x, pr.y - e.y) < 68) { threat = true; break; } }
        }
        const tmAI = gg.timeMoney && gg.phase === "fight";
        if (threat && e.dodgeCd <= 0 && e.sp.trait !== "tank" && e.sp.trait !== "armor") {
          const fleeDodge = window.GG_RULES ? window.GG_RULES.timeMoneyEvasiveDirection(e.x, gg.px, 24, GG_ARENA_W - 24) : (e.x >= gg.px ? 1 : -1);
          e.vy = -275 * (tmAI ? GG_TIME_MONEY_JUMP : 1.0); e.vx = fleeDodge * (tmAI ? 205 : 165);
          e.dodgeCd = tmAI ? 1.1 + Math.random() * 0.8 : 2.6 + Math.random() * 1.6; e.jumpCd = tmAI ? 0.65 : 1.0;
          ggSpawnParticles(e.x, e.y + 12, 6, e.sp.color, 25, 90, 180, 0.25, 2);
          if (Math.random() < 0.55) ggEnemySay(e, "dodge");
        } else if (e.jumpCd <= 0) {
          const isSnip = ["albino", "roza", "velvet", "shelly", "baron"].includes(e.id);
          if (gg.py < e.y - 42 || (isSnip && e.y > GG_FLOOR_Y - 24 && Math.random() < dt * 0.85)) {
            let bestX = CAM_W / 2, bestD = 9999;
            for (const pl of GG_PLATS) {
              if (pl.y < e.y - 12) { const cx = pl.x + pl.w / 2, dpx = Math.abs(cx - e.x); if (dpx < bestD) { bestD = dpx; bestX = cx; } }
            }
            if (bestD < 220) {
              e.vy = -(345 + Math.random() * 50) * (tmAI ? GG_TIME_MONEY_JUMP : 1.0); e.vx = Math.max(-160, Math.min(160, (bestX - e.x) * 2.2));
              e.jumpCd = tmAI ? 0.9 + Math.random() * 0.8 : 1.6 + Math.random() * 1.4;
              ggSpawnParticles(e.x, e.y + 12, 5, "#bfd1ff", 20, 75, 160, 0.24, 1.8);
            }
          } else if (gg.py > e.y + 42 && e.y < GG_FLOOR_Y - 24) {
            e.dropT = 0.26; e.jumpCd = 1.4;
          } else if (Math.random() < dt * (tmAI ? 1.25 : 0.28)) {
            e.vy = -(240 + Math.random() * 70) * (tmAI ? GG_TIME_MONEY_JUMP : 1.0);
            e.jumpCd = tmAI ? 0.8 + Math.random() * 0.7 : 2.2 + Math.random() * 1.8;
          }
        }
      }

      if (gg.heroSkin === "nut" && (gg.nutSlashT || 0) > 0 && !e.dead) {
        gg.nutSlashHits = gg.nutSlashHits || [];
        const dxS = e.x - gg.px, dyS = Math.abs(e.y - gg.py);
        const sDir = gg.nutSlashDir || gg.facing;
        if (!gg.nutSlashHits.includes(e) && dxS * sDir >= -16 && dxS * sDir <= 66 && dyS <= 44) {
          gg.nutSlashHits.push(e);
          if ((e.shieldT || 0) > 0) {
            ggSpawnRing(e.x, e.y, "#ffd966", 28, 175, 2.4); playSfx("parry", 0.9);
          } else {
            const wasANS = !e.dead;
            hurtGGEnemy(e, 2, false);
            if (wasANS && e.dead) { gg.nutSlashKills = (gg.nutSlashKills || 0) + 1; if (gg.nutSlashKills >= 10) unlockGGAch("nut_slash_10"); }
            addGGStyle("saber", 10);
          }
          gg.energy = Math.min(100, gg.energy + 6);
          gg.shake = Math.max(gg.shake, 3.8); gg.hitStop = Math.max(gg.hitStop, 0.028);
          ggSpawnRing(e.x, e.y, "#ffe657", 34, 230, 2.8);
          ggSpawnParticles(e.x, e.y, 10, "#fff073", 45, 165, 80, 0.26, 2.1);
          playSfx("stomp", 1.18);
        }
      }
      if (Math.abs(gg.px - e.x) < ((gg.nutRamT || 0) > 0 ? 36 : 22) && Math.abs(gg.py - e.y) < ((gg.nutRamT || 0) > 0 ? 34 : 24)) {
        if ((gg.nutRamT || 0) > 0) {
          if (e.flash <= 0) {
            hurtGGEnemy(e, 5, false);
            addGGStyle("ram", 14);
            e.flash = 0.25; gg.shake = Math.max(gg.shake, 4.5);
            ggSpawnRing(e.x, e.y, "#ff3852", 46, 240, 4.0);
            playSfx("stomp", 0.92);
          }
        } else if (gg.kickT > 0) {
          const kd = (gg.kickDmg || 2) + (gg.phase === "fight" && gg.mods && gg.mods.melee_only ? 1 : 0);
          gg.kickT = 0; gg.vx = -gg.kickDir * 135; gg.vy = -195; gg.jumpsLeft = 1;
          gg.invuln = Math.max(gg.invuln, 0.22);
          ggSpawnRing(e.x, e.y, kd >= 4 ? "#ffeb40" : "#ffd659", 36 + (kd - 2) * 10, 220, 3 + (kd - 2) * 0.8);
          if ((e.shieldT || 0) > 0) ggSpawnRing(e.x, e.y, "#ffd966", 26, 170, 2.2);
          else { hurtGGEnemy(e, kd); addGGStyle(gg.onGround ? "kick" : "air_kick", gg.onGround ? 12 : 16); }
        } else if (gg.vy > 8 && gg.py < e.y - 3) {
          gg.vy = -275; gg.jumpsLeft = 1;
          hurtGGEnemy(e, 1);
        } else if (gg.dashT <= 0) {
          if (gg.blocking) {
            const awayB = gg.px >= e.x ? 1 : -1;
            gg.vx = awayB * 225; gg.vy = -125;
            e.vx = -awayB * 245; e.vy = -135; e.hurtT = 0.22; e.flash = 0.12;
            gg.blockHitT = 0.28; gg.invuln = Math.max(gg.invuln, 0.24);
            gg.energy = Math.min(100, gg.energy + 6);
            gg.hitStop = Math.max(gg.hitStop, 0.032); gg.shake = Math.max(gg.shake, 3.5);
            const mx = (gg.px + e.x) * 0.5, my = (gg.py + e.y) * 0.5;
            ggSpawnRing(mx, my, "#8cf5ff", 34, 210, 2.8);
            ggSpawnParticles(mx, my, 12, "#b8faff", 55, 175, 90, 0.28, 2.2);
            ggPopup(gg.px, gg.py - 24, "ОТТОЛКНУЛ!", "#8cfaff");
            playSfx("parry", 1.22);
          } else if ((e.glitchT || 0) <= 0 && !(tmMovement && (e.wallBounceT || 0) > 0 && !e.wallBounceCrossed)) {
            damageGGHero(e.id, 2, e.x);
          }
        }
      }
    }

    for (let i = gg.projs.length - 1; i >= 0; i--) {
      const p = gg.projs[i];
      p.life -= dt; p.vy += p.grav * dt; p.x += p.vx * dt; p.y += p.vy * dt;
      if (p.life <= 0 || p.x < -20 || p.x > GG_ARENA_W + 20) {
        if (p.kind === "frost" && !p.ref) {
          gg.icePatches = gg.icePatches || [];
          gg.icePatches.push({ x: Math.max(36, Math.min(GG_ARENA_W - 36, p.x)), w: 68, life: 5.5 });
          if (gg.icePatches.length > 7) gg.icePatches.shift();
        } else if (p.kind === "acid" && !p.ref) {
          [-64, 64].forEach((sx) => gg.projs.push({ x: p.x, y: p.y, vx: sx, vy: -110, r: 3, col: p.col, kind: "acid_mini", grav: 360, src: p.src, dmg: 2, ref: false, life: 0.7 }));
        }
        gg.projs.splice(i, 1); continue;
      }
      if (gg.barrels && gg.barrels.length) {
        let hitB = false;
        for (const b of gg.barrels) {
          if (!b.dead && Math.hypot(p.x - b.x, p.y - b.y) <= p.r + 14) { damageGGBarrel(b, p.ref ? 2 : 1); hitB = true; break; }
        }
        if (hitB) { gg.projs.splice(i, 1); continue; }
      }
      // Enemy projectiles can hit & be blocked by 1x1x1x1 Rotten Zombies!
      if (!p.ref && gg.oneXMinions && gg.oneXMinions.length) {
        let hitZ = false;
        for (let zi = gg.oneXMinions.length - 1; zi >= 0; zi--) {
          const zm = gg.oneXMinions[zi];
          if (Math.abs(p.x - zm.x) < p.r + 13 && Math.abs(p.y - zm.y) < p.r + 16) {
            zm.hp -= 1; zm.hurtCd = 0.25;
            ggSpawnParticles(zm.x, zm.y, 6, "#47ff6b", 25, 90, 80, 0.24, 1.9);
            playSfx("stomp", 0.92);
            if (zm.hp <= 0) gg.oneXMinions.splice(zi, 1);
            hitZ = true; break;
          }
        }
        if (hitZ) { gg.projs.splice(i, 1); continue; }
      }
      if (p.ref) {
        let hit = false;
        for (const e of gg.enemies) {
          if (!e.dead && Math.hypot(p.x - e.x, p.y - e.y) < 18) { hurtGGEnemy(e, 2); hit = true; break; }
        }
        if (hit) gg.projs.splice(i, 1);
      } else if (gg.heroSkin === "nut" && ((gg.nutSlashT || 0) > 0 || (gg.nutRamT || 0) > 0) && (
        ((gg.nutSlashT || 0) > 0 && (p.x - gg.px) * (gg.nutSlashDir || gg.facing) >= -16 && (p.x - gg.px) * (gg.nutSlashDir || gg.facing) <= 70 && Math.abs(p.y - gg.py) <= 46) ||
        ((gg.nutRamT || 0) > 0 && Math.hypot(p.x - gg.px, p.y - gg.py) < p.r + 40)
      )) {
        if (gg.runStats) gg.runStats.saberSlices++;
        addGGStyle("slice", 11);
        gg.energy = Math.min(100, gg.energy + 4);
        ggSpawnRing(p.x, p.y, "#ffe657", 24, 210, 2.4);
        ggSpawnParticles(p.x, p.y, 10, "#fff073", 55, 175, 70, 0.24, 2.0);
        ggSpawnParticles(p.x, p.y, 5, "#ff3d5c", 40, 130, 60, 0.22, 1.8);
        ggPopup(p.x, p.y - 10, "РАЗРЕЗАЛ!", "#ffeb6b");
        playSfx("tick", 1.55);
        gg.projs.splice(i, 1);
      } else if (Math.hypot(p.x - gg.px, p.y - gg.py) < p.r + 18 && gg.kickT > 0) {
        gg.energy = Math.min(100, gg.energy + 6);
        ggSpawnRing(p.x, p.y, "#ffe047", 22, 190, 2.2);
        ggSpawnParticles(p.x, p.y, 8, "#ffa640", 50, 155, 90, 0.24, 2.2);
        ggPopup(p.x, p.y - 10, "BREAK!", "#ffdb57");
        playSfx("tick", 1.48);
        gg.projs.splice(i, 1);
      } else if (Math.hypot(p.x - gg.px, p.y - gg.py) < p.r + 11) {
        if (gg.heroSkin === "nut" && gg.invuln <= 0 && (gg.nutRamT || 0) <= 0 && Math.random() < 0.15) {
          p.ref = true; p.vx = -p.vx * 1.65; p.vy = -p.vy * 1.25; p.col = "#ffd642";
          gg.invuln = Math.max(gg.invuln, 0.25);
          ggSpawnRing(p.x, p.y, "#ffd642", 36, 230, 3.2);
          ggSpawnParticles(p.x, p.y, 10, "#ff4d5c", 45, 155, 80, 0.28, 2.1);
          ggPopup(gg.px, gg.py - 26, "ОТРАЖЕНИЕ!", "#ffe047");
          playSfx("parry", 1.25);
        } else if (gg.dashT > 0 && gg.heroSkin !== "nut") {
          const isCrowP = gg.heroSkin === "crow";
          p.ref = true; gg.parryT = 0.28; p.vx = -p.vx * 1.65; p.vy = -p.vy * 1.25; p.col = isCrowP ? "#ff3852" : "#73f5ff";
          gg.energy = Math.min(100, gg.energy + 24);
          gg.hitStop = 0.045; gg.shake = 4.5;
          gg.flashA = 0.20; gg.flashCol = isCrowP ? "#ff3852" : "#73f5ff";
          playSfx("parry", isCrowP ? 0.95 : 1.1);
          ggPopup(p.x, p.y - 6, isCrowP ? "КРОВОПЕРО!" : "PARRY!", isCrowP ? "#ff425c" : "#73faff");
          if (isCrowP) {
            let nearE = null, nearD = 99999;
            gg.enemies.forEach((ce) => {
              if (!ce.dead) { const cd = Math.abs(ce.x - gg.px) + Math.abs(ce.y - gg.py); if (cd < nearD) { nearD = cd; nearE = ce; } }
            });
            if (nearE) { hurtGGEnemy(nearE, 1, false); ggSpawnRing(nearE.x, nearE.y, "#ff3852", 28, 180, 2.6); }
          }
        } else if (gg.blocking && ((p.x - gg.px) * gg.facing >= -5 && p.vx * gg.facing <= 10)) {
          handleGGHeroBlock(p.x, p.x, p.y);
          gg.projs.splice(i, 1);
        } else {
          if (gg.blocking) ggPopup(gg.px, gg.py - 34, "В СПИНУ!", "#ff6b75");
          if (p.kind === "frost") gg.frostT = 2.0;
          else if (p.kind === "web") {
            gg.webT = 4.6; gg.webBreak = 0; gg.webLastDir = 0; gg.webWiggle = 0;
            gg.dashT = 0; gg.kickT = 0; gg.kickCharging = false; gg.kickCharge = 0; gg.vx = 0;
            ggPopup(gg.px, gg.py - 28, "ЗАПУТАН! ← →", "#f2f7ff");
          }
          damageGGHero(p.src, p.dmg, p.x);
          gg.projs.splice(i, 1);
        }
      }
    }

    for (let i = gg.capsules.length - 1; i >= 0; i--) {
      const c = gg.capsules[i];
      c.life -= dt; c.vy += GG_GRAV * dt; c.y = Math.min(GG_FLOOR_Y - 7, c.y + c.vy * dt);
      if (Math.hypot(c.x - gg.px, c.y - gg.py) < 20) {
        gg.hp = Math.min(ggMaxHp(), gg.hp + 3);
        gg.healT = Math.max(gg.healT || 0, 0.85);
        playSfx("one_up", 1.25);
        ggPopup(c.x, c.y - 8, "+3 HP", "#73f5ff");
        const healLive = gg.enemies.filter((he) => !he.dead);
        if (healLive.length) ggEnemySay(healLive[Math.floor(Math.random() * healLive.length)], "hero_heal", true);
        gg.capsules.splice(i, 1);
      } else if (c.life <= 0) gg.capsules.splice(i, 1);
      else if (gg.hardMode) {
        const thief = gg.enemies.find((he) => !he.dead && he.hp < he.maxHp && Math.hypot(c.x - he.x, c.y - he.y) < 22);
        if (thief) {
          thief.hp = Math.min(thief.maxHp, thief.hp + 2);
          ggSpawnRing(c.x, c.y, "#ff576b", 30, 170, 2.5);
          ggPopup(thief.x, thief.y - 26, "ВРАГ +2 HP!", "#ff6b7a");
          playSfx("one_up", 0.78);
          gg.capsules.splice(i, 1);
        }
      }
    }
    gg.nutGifts = gg.nutGifts || [];
    for (let i = gg.nutGifts.length - 1; i >= 0; i--) {
      const g = gg.nutGifts[i];
      g.life -= dt; g.vy += GG_GRAV * 0.65 * dt; g.y = Math.min(GG_FLOOR_Y - 8, g.y + g.vy * dt);
      if (Math.hypot(g.x - gg.px, g.y - gg.py) < 24) {
        gg.hp = Math.min(ggMaxHp(), gg.hp + 1);
        gg.healT = Math.max(gg.healT || 0, 0.90);
        gg.energy = Math.min(100, gg.energy + 15);
        ggSpawnRing(g.x, g.y, "#ffdb38", 38, 195, 2.8);
        ggSpawnParticles(g.x, g.y, 14, "#ff3d57", 45, 150, 65, 0.45, 2.2);
        ggPopup(g.x, g.y - 20, "ПОДАРОК! +1 HP", "#ffe047");
        playSfx("one_up", 1.32);
        gg.nutGifts.splice(i, 1);
      } else if (g.life <= 0) gg.nutGifts.splice(i, 1);
      else if (gg.hardMode) {
        const gThief = gg.enemies.find((he) => !he.dead && he.hp < he.maxHp && Math.hypot(g.x - he.x, g.y - he.y) < 22);
        if (gThief) {
          gThief.hp = Math.min(gThief.maxHp, gThief.hp + 2);
          ggSpawnRing(g.x, g.y, "#ff6147", 32, 180, 2.5);
          ggPopup(gThief.x, gThief.y - 26, "УКРАЛ ПОДАРОК!", "#ff8f42");
          playSfx("one_up", 0.72);
          gg.nutGifts.splice(i, 1);
        }
      }
    }

    updateGGGibs(dt);

    for (let i = gg.popups.length - 1; i >= 0; i--) {
      gg.popups[i].life -= dt; gg.popups[i].y -= 28 * dt;
      if (gg.popups[i].life <= 0) gg.popups.splice(i, 1);
    }

    if (gg.barrels && gg.barrels.length && (gg.kickT > 0 || (gg.nutSlashT || 0) > 0 || (gg.nutRamT || 0) > 0)) {
      for (const b of gg.barrels) {
        if (!b.dead && Math.hypot(gg.px - b.x, gg.py - b.y) <= ((gg.nutSlashT || 0) > 0 ? 54 : 36)) damageGGBarrel(b, 2);
      }
    }
    if (gg.phase === "time_money_result") return;
    if (gg.phase === "sandbox") return;
    if (gg.ambushQueue && gg.ambushQueue.length > 0) {
      gg.ambushT = (gg.ambushT || 0) - dt;
      if (gg.ambushT <= 0) {
        const ae = gg.ambushQueue.shift();
        ae.x = Math.min(GG_ARENA_W - 44, Math.max(44, gg.px + (Math.random() < 0.5 ? -1 : 1) * (150 + Math.random() * 80)));
        gg.enemies.push(ae); ggEnemySay(ae, "spawn", true);
        ggSpawnRing(ae.x, ae.y, "#ffa63b", 44, 190, 3.0); playSfx("lightning", 0.9);
        gg.ambushT = 1.65;
      }
    }
    // Ambush enemies are released after the enemy update loop. Recount them
    // before deciding whether this wave is clear, otherwise the last released
    // enemy can be removed by the intermission transition in the same frame.
    alive = gg.enemies.reduce((count, enemy) => count + (enemy.dead ? 0 : 1), 0);
    if (gg.waveDelayT > 0) {
      if (ggIntermissionMode() === "auto") gg.waveDelayT -= dt;
      if (gg.waveDelayT <= 0) { gg.waveDelayT = 0; materializeGGWave(); }
    } else if (alive === 0 && (!gg.ambushQueue || gg.ambushQueue.length === 0) && gg.phase === "fight") {
      if (gg.timeMoney && gg.phase === "fight") {
        if (gg.waveEvent === "blackout") unlockGGAch("blind_win");
        else if (gg.waveEvent === "storm") unlockGGAch("storm_win");
        else if (gg.waveEvent === "low_grav") unlockGGAch("low_grav_win");
        if (gg.hp === 1) unlockGGAch("one_hp_clutch");
        endGGTimeMoney(true, "clear");
        return;
      }
      if (gg.waveEvent === "blackout") unlockGGAch("blind_win");
      else if (gg.waveEvent === "storm") unlockGGAch("storm_win");
      else if (gg.waveEvent === "low_grav") unlockGGAch("low_grav_win");
      else if (gg.waveEvent === "phantoms") unlockGGAch("phantom_win");
      if (gg.hp === 1) unlockGGAch("one_hp_clutch");
      if ((gg.waveDmgTaken || 0) === 0) {
        unlockGGAch("no_hit_wave");
        gg.noHitStreak = (gg.noHitStreak || 0) + 1;
        if (gg.noHitStreak >= 3) unlockGGAch("no_hit_3");
      } else gg.noHitStreak = 0;
      gg.waveDmgTaken = 0;
      if (gg.waveNum >= 5) unlockGGAch("wave_5");
      if (gg.waveNum >= 10) unlockGGAch("wave_10");
      if (gg.waveNum >= 15) unlockGGAch("wave_15");
      if (gg.waveNum >= 20 && !gg.bossRush) unlockGGAch("wave_20");
      gg.enemies = [];
      if (gg.bossRush) {
        if (gg.waveNum % 3 === 0 && gg.waveNum < 15 && !(gg.mods && gg.mods.no_heal)) { gg.hp = Math.min(ggMaxHp(), gg.hp + 4); ggPopup(gg.px, gg.py - 28, "+4 HP (БОСС-РАШ)", "#73ffb8"); }
        if (gg.waveNum < 15) queueGGWave(gg.waveNum + 1, 2.5);
        else { unlockGGAch("boss_rush_win"); startGGWinCutscene(); }
      } else if (gg.waveNum < GG_TOTAL_WAVES || gg.endless) {
        if (gg.waveNum + 1 >= 25) unlockGGAch("endless_25");
        if (gg.waveNum + 1 >= 30) unlockGGAch("endless_30");
        queueGGWave(gg.waveNum + 1, 2.5);
      } else {
        if (gg.hardMode) unlockGGAch("hard_win");
        if (gg.heroSkin === "nut") unlockGGAch("nut_win");
        if (gg.heroSkin === "crow") unlockGGAch("crow_win");
        if (gg.heroSkin === "1x") unlockGGAch("one_x_win");
        startGGWinCutscene();
      }
    }
  }

  function drawGGSpr(im, x, y, flipH = false, sc = 1.0, alpha = 1.0) {
    if (!im || !im.complete || !im.naturalWidth) return;
    ctx.save();
    ctx.globalAlpha = alpha;
    ctx.translate(Math.round(x), Math.round(y));
    if (flipH) ctx.scale(-1, 1);
    const w = im.naturalWidth * sc, h = im.naturalHeight * sc;
    ctx.drawImage(im, Math.round(-w / 2), Math.round(-h / 2), Math.round(w), Math.round(h));
    ctx.restore();
  }

  function drawGGSprRot(im, x, y, flipH = false, sc = 1.0, rotDeg = 0, alpha = 1.0) {
    if (!im || !im.complete || !im.naturalWidth) return;
    ctx.save();
    ctx.globalAlpha = alpha;
    ctx.translate(Math.round(x), Math.round(y));
    if (rotDeg) ctx.rotate((rotDeg * Math.PI) / 180);
    if (flipH) ctx.scale(-1, 1);
    const w = im.naturalWidth * sc, h = im.naturalHeight * sc;
    ctx.drawImage(im, Math.round(-w / 2), Math.round(-h / 2), Math.round(w), Math.round(h));
    ctx.restore();
  }

  function renderGGGloryKill() {
    const sid = gg.gkSpecies;
    const gkd = GG_GLORY_KILLS[sid];
    const col = gkd.col;
    const gt = gg.gkT;
    let fy = 228, scA = 2.6, scH = 2.4;

    ctx.fillStyle = "#0a030d"; ctx.fillRect(0, 0, CAM_W, CAM_H);
    ctx.fillStyle = col + "22"; ctx.beginPath(); ctx.arc(CAM_W / 2, 146, 145 + Math.sin(gt * 9) * 14, 0, Math.PI * 2); ctx.fill();
    ctx.fillStyle = col + "28"; ctx.beginPath(); ctx.arc(CAM_W / 2, 146, 86 + Math.sin(gt * 14) * 10, 0, Math.PI * 2); ctx.fill();
    if (gt >= 0.55 && gt < 2.25) {
      ctx.strokeStyle = col + "47"; ctx.lineWidth = 1.5;
      for (let i = 0; i < 18; i++) {
        const ang = (i / 18) * Math.PI * 2 + gt * 1.4;
        const r0 = 72 + Math.sin(gt * 30 + i) * 14;
        ctx.beginPath(); ctx.moveTo(CAM_W / 2 + Math.cos(ang) * r0, 146 + Math.sin(ang) * r0); ctx.lineTo(CAM_W / 2 + Math.cos(ang) * 320, 146 + Math.sin(ang) * 200); ctx.stroke();
      }
    }
    ctx.fillStyle = "#170d1f"; ctx.fillRect(0, fy, CAM_W, CAM_H - fy);
    ctx.fillStyle = col; ctx.fillRect(0, fy, CAM_W, 3);
    ctx.fillStyle = "#000"; ctx.fillRect(0, 0, CAM_W, 38); ctx.fillRect(0, CAM_H - 56, CAM_W, 56);

    // Seamless climax impact pulse directly inside the live duel (NO jarring icon card pop-up!)
    if (gt >= 1.75 && gt < 2.24) {
      const cp = Math.min(1, Math.max(0, (gt - 1.75) / 0.49));
      const pR = 32 + cp * 185;
      ctx.globalAlpha = (1 - cp) * 0.92; ctx.strokeStyle = col; ctx.lineWidth = 5;
      ctx.beginPath(); ctx.arc(CAM_W / 2, 152, pR, 0, Math.PI * 2); ctx.stroke();
      if (pR > 22) {
        ctx.globalAlpha = (1 - cp) * 0.72; ctx.strokeStyle = "#fff"; ctx.lineWidth = 2.5;
        ctx.beginPath(); ctx.arc(CAM_W / 2, 152, pR - 22, 0, Math.PI * 2); ctx.stroke();
      }
      ctx.globalAlpha = 1;
      const cz = 1 + Math.sin(cp * Math.PI) * 0.14;
      scA = 2.6 * cz; scH = 2.4 * cz;
    }

    let ax = 175, ay = fy - 42, aFlip = false, aSt = "alert", aRot = 0, aAlpha = 1;
    let hx = 380, hy = fy - 38, hFlip = true, hKey = "idle_0", hRot = 0, hAlpha = 1, hVis = true;
    let reactIcon = "";
    const pIn = Math.min(1, Math.max(0, gt / 0.65));
    const pAct = Math.min(1, Math.max(0, (gt - 0.65) / 1.55));
    const pPost = Math.min(1, Math.max(0, (gt - 2.22) / 1.55));
    const isPost = gt >= 2.22;

    if (sid === "experiment") {
      if (!isPost) {
        ax = 110 + (272 - 110) * Math.min(1, pIn * 1.4); aSt = gt < 0.65 ? "move" : "attack";
        hKey = gt < 0.65 ? "crouch" : "hurt";
        if (gt >= 0.65) {
          const shots = Math.floor((gt - 0.65) * 3);
          hx = 335 + shots * 18 + Math.sin(gt * 60) * 4;
          if ((gt - 0.65) % 0.33 < 0.14) {
            ctx.fillStyle = "rgba(255,230,115,0.9)"; ctx.beginPath(); ctx.arc(ax + 34, ay - 6, 18, 0, Math.PI * 2); ctx.fill();
            ctx.strokeStyle = "#fff5a6"; ctx.lineWidth = 4; ctx.beginPath(); ctx.moveTo(ax + 30, ay - 6); ctx.lineTo(hx, ay - 6); ctx.stroke();
          }
          hRot = Math.min(24, pAct * 28);
        }
      } else {
        ax = 250 - Math.min(1, pPost * 2.5) * 58;
        ay = fy - 42 - (pPost < 0.5 ? Math.abs(Math.sin(pPost * Math.PI * 2)) * 18 : 0);
        aSt = pPost < 0.55 ? "alert" : "idle"; hx = 408; hy = fy - 24; hKey = "ko"; hRot = 86; reactIcon = "?! (пот)";
      }
    } else if (sid === "albino") {
      if (!isPost) {
        ax = 128; aSt = gt < 1.15 ? "alert" : "attack";
        const ly = ay - 40 + (hy - 8 - (ay - 40)) * Math.min(1, gt / 0.95);
        ctx.strokeStyle = "rgba(255,46,56,0.78)"; ctx.lineWidth = 1.5; ctx.beginPath(); ctx.moveTo(ax + 26, ay - 6); ctx.lineTo(CAM_W, ly); ctx.stroke();
        if (gt >= 1.15) {
          ctx.strokeStyle = "#fffacc"; ctx.lineWidth = 12 * (1 - pAct * 0.4); ctx.beginPath(); ctx.moveTo(ax + 24, ay - 6); ctx.lineTo(CAM_W, hy - 6); ctx.stroke();
          ctx.fillStyle = "rgba(255,255,230,0.82)"; ctx.beginPath(); ctx.arc(hx, hy - 6, 34 * Math.sin(Math.min(1, (gt - 1.15) / 0.65) * Math.PI), 0, Math.PI * 2); ctx.fill();
          hx = 380 + (gt - 1.15) * 145; hKey = "hurt"; hRot = (gt - 1.15) * 85;
        }
      } else {
        ax = 148; aSt = "idle"; hx = 456; hy = fy - 24; hKey = "ko"; hRot = 90;
        ctx.strokeStyle = `rgba(255,245,204,${0.45 + 0.35 * Math.sin(gt * 8)})`; ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(ax + 12, ay - 36); ctx.lineTo(ax + 12, ay - 68); ctx.stroke();
        reactIcon = "TARGET OFF";
      }
    } else if (sid === "orange") {
      if (!isPost) {
        ax = 130 + (224 - 130) * Math.min(1, pIn * 1.5); aSt = gt >= 0.65 ? "attack" : "move";
        if (gt >= 0.65) {
          const mx = ax + 34 + (396 - (ax + 34)) * pAct;
          ctx.fillStyle = "#ffa638"; ctx.beginPath(); ctx.arc(mx, hy - 14, 10, 0, Math.PI * 2); ctx.fill();
          ctx.fillStyle = "#ff731f"; ctx.beginPath(); ctx.arc(mx - 12, hy + 8, 10, 0, Math.PI * 2); ctx.fill();
          if (pAct > 0.52) {
            ctx.fillStyle = "rgba(255,140,36,0.72)"; ctx.beginPath(); ctx.arc(396, hy - 6, 42 * (pAct - 0.5) * 2, 0, Math.PI * 2); ctx.fill();
            hKey = "ko"; hy = fy - 38 - Math.sin(((pAct - 0.52) / 0.48) * Math.PI) * 62; hRot = (pAct - 0.52) * 180;
          } else { hKey = "hurt"; hx = 380 + Math.sin(gt * 45) * 5; }
        }
      } else {
        ax = 216; ay = fy - 42 - Math.abs(Math.sin(pPost * Math.PI * 4)) * 28; aSt = Math.floor(pPost * 6) % 2 === 0 ? "alert" : "idle";
        hx = 432; hy = fy - 24; hKey = "ko"; hRot = 88; reactIcon = "ОЙ! БАБАХ!";
      }
    } else if (sid === "milky") {
      if (!isPost) {
        ax = 152; aSt = gt >= 0.7 ? "attack" : "alert";
        const rr = Math.max(24, 88 - pIn * 64);
        ctx.strokeStyle = "#ff3d47"; ctx.lineWidth = 2; ctx.beginPath(); ctx.arc(hx, hy, rr, 0, Math.PI * 2); ctx.stroke();
        ctx.beginPath(); ctx.moveTo(hx - rr - 6, hy); ctx.lineTo(hx + rr + 6, hy); ctx.moveTo(hx, hy - rr - 6); ctx.lineTo(hx, hy + rr + 6); ctx.stroke();
        if (gt >= 0.7) {
          const bi = Math.floor((gt - 0.7) / 0.32); hx = 365 + Math.min(3, bi) * 18; hKey = bi < 3 ? "hurt" : "ko";
          if ((gt - 0.7) % 0.32 < 0.14) { ctx.strokeStyle = "#8cf5ff"; ctx.lineWidth = 4; ctx.beginPath(); ctx.moveTo(ax + 26, ay - 6); ctx.lineTo(hx, hy - 6); ctx.stroke(); }
        }
      } else {
        ax = 186; aSt = "idle"; hx = 420; hy = fy - 24; hKey = "ko"; hRot = 90;
        const scX = 380 + (460 - 380) * (0.5 + 0.5 * Math.sin(gt * 6));
        ctx.strokeStyle = "rgba(115,255,166,0.55)"; ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(scX, fy - 72); ctx.lineTo(scX, fy); ctx.stroke();
        reactIcon = "[OK] 03";
      }
    } else if (sid === "leapy") {
      if (!isPost) {
        ax = 118 + (290 - 118) * (gt < 0.65 ? pIn : 1);
        if (gt < 0.65) { ay = fy - 42 - Math.sin(pIn * Math.PI) * 112; aSt = "move"; }
        else {
          ay = fy - 42 - (1 - pAct) * 112; aSt = "attack";
          ctx.strokeStyle = "#f2fa61"; ctx.lineWidth = 5; ctx.beginPath(); ctx.moveTo(ax, ay); ctx.lineTo(hx, hy); ctx.stroke();
          ctx.fillStyle = "rgba(255,240,90,0.45)"; ctx.beginPath(); ctx.arc(hx, hy, 26 * pAct, 0, Math.PI * 2); ctx.fill();
          hKey = pAct < 0.7 ? "hurt" : "ko"; hy = fy - 38 + pAct * 14; hRot = pAct * 82;
        }
        ctx.strokeStyle = "rgba(255,250,128,0.22)"; ctx.lineWidth = 18; ctx.beginPath(); ctx.moveTo(ax - 24, 38); ctx.lineTo(ax - 50, fy); ctx.stroke();
      } else {
        ax = 230; ay = fy - 42 - Math.abs(Math.sin(pPost * Math.PI * 5)) * 34; aSt = "alert";
        hx = 398; hy = fy - 24; hKey = "ko"; hRot = 90;
        if (Math.floor(gt * 9) % 2 === 0) {
          ctx.fillStyle = "rgba(255,255,230,0.85)"; ctx.beginPath(); ctx.arc(138, 96, 16, 0, Math.PI * 2); ctx.fill();
          ctx.beginPath(); ctx.arc(342, 84, 12, 0, Math.PI * 2); ctx.fill();
        }
        reactIcon = "*FLASH!*";
      }
    } else if (sid === "chompy") {
      const wh = Math.sin(Math.min(1, gt / 1.9) * Math.PI) * 84;
      ctx.fillStyle = "rgba(61,112,235,0.42)"; ctx.fillRect(0, fy - wh, CAM_W, wh);
      if (!isPost) {
        ax = gt >= 0.65 ? 110 + (345 - 110) * Math.min(1, pAct * 1.4) : 135; aSt = gt >= 0.65 ? "attack" : "move";
        if (gt >= 0.85) {
          hx = ax + 24 + Math.sin(gt * 52) * 8; hy = ay - 8 + Math.cos(gt * 48) * 6; hKey = "hurt"; hRot = Math.sin(gt * 35) * 38;
          ctx.fillStyle = "rgba(173,230,255,0.75)";
          for (let bi = 0; bi < 6; bi++) { ctx.beginPath(); ctx.arc(hx + Math.sin(gt * 10 + bi) * 30, hy - 18 + Math.cos(gt * 8 + bi) * 20, 5, 0, Math.PI * 2); ctx.fill(); }
        }
      } else {
        ax = 210; ay = fy - 42 - Math.abs(Math.sin(pPost * Math.PI * 6)) * 18; aRot = Math.sin(pPost * Math.PI * 6) * 14; aSt = "idle";
        hx = 420; hy = fy - 24; hKey = "ko"; hRot = 90; reactIcon = "<3 :D";
      }
    } else if (sid === "roza") {
      if (!isPost) {
        ax = 165; ay = fy - 46 - Math.sin(gt * 4) * 8; aSt = gt >= 0.6 ? "attack" : "alert";
        if (gt >= 0.6) {
          const iceH = Math.min(84, pAct * 120);
          ctx.fillStyle = "rgba(140,235,255,0.52)"; ctx.fillRect(hx - 34, fy - iceH, 68, iceH);
          ctx.strokeStyle = "#e0ffff"; ctx.lineWidth = 2.5; ctx.strokeRect(hx - 34, fy - iceH, 68, iceH);
          ctx.strokeStyle = "rgba(191,250,255,0.72)"; ctx.lineWidth = 4; ctx.beginPath(); ctx.moveTo(ax + 24, ay); ctx.lineTo(hx - 34, fy - iceH / 2); ctx.stroke();
          hKey = pAct > 0.35 ? "ko" : "hurt";
        }
      } else {
        ax = 152; aFlip = true; aSt = "idle"; hx = 398; hy = fy - 24; hKey = "ko"; hRot = 90;
        ctx.fillStyle = "rgba(217,250,255,0.8)";
        for (let si = 0; si < 14; si++) ctx.fillRect((si * 43 + gt * 18) % CAM_W, (si * 29 + gt * 34) % fy, 3, 3);
        reactIcon = "*Брр...*";
      }
    } else if (sid === "voyager") {
      if (!isPost) {
        if (gt < 0.6) { ax = 160; aAlpha = 1 - pIn * 0.6; aSt = "alert"; }
        else {
          const tele = Math.floor(Math.max(0, gt - 0.6) / 0.36);
          if (tele % 3 === 0) { ax = hx - 66; ay = fy - 42; aFlip = false; }
          else if (tele % 3 === 1) { ax = hx + 66; ay = fy - 42; aFlip = true; }
          else { ax = hx; ay = fy - 118; aFlip = false; }
          aSt = "attack";
          for (let sl = 0; sl < Math.min(3, tele + 1); sl++) {
            const y0 = fy - 76 + sl * 22;
            ctx.strokeStyle = "#e057c7"; ctx.lineWidth = 4; ctx.beginPath(); ctx.moveTo(hx - 62, y0); ctx.lineTo(hx + 62, y0 + 18); ctx.stroke();
            ctx.strokeStyle = "#fff"; ctx.lineWidth = 1.5; ctx.beginPath(); ctx.moveTo(hx - 56, y0); ctx.lineTo(hx + 56, y0 + 18); ctx.stroke();
          }
          hKey = tele < 2 ? "hurt" : "ko"; hx = 380 + Math.sin(gt * 58) * 7;
        }
      } else {
        ax = 340; ay = fy - 96 - Math.sin(gt * 3.5) * 8; aAlpha = 0.56 + 0.25 * Math.sin(gt * 5); aSt = "idle";
        hx = 388; hy = fy - 24; hKey = "ko"; hRot = 90; reactIcon = "...";
      }
    } else if (sid === "baron") {
      if (!isPost) {
        ax = 128; aSt = gt >= 0.7 ? "attack" : "alert";
        if (gt >= 0.7) {
          for (const deg of [-28, -14, 0, 14, 28]) {
            const rad = (deg * Math.PI) / 180, lenB = Math.min(420, pAct * 640);
            ctx.strokeStyle = "#ffc73d"; ctx.lineWidth = 5; ctx.beginPath(); ctx.moveTo(ax + 30, ay - 8); ctx.lineTo(ax + 30 + Math.cos(rad) * lenB, ay - 8 + Math.sin(rad) * lenB); ctx.stroke();
            ctx.strokeStyle = "#ff4238"; ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(ax + 30, ay - 8); ctx.lineTo(ax + 30 + Math.cos(rad) * lenB, ay - 8 + Math.sin(rad) * lenB); ctx.stroke();
          }
          hx = Math.min(528, 340 + pAct * 280); hKey = "hurt"; hRot = pAct * 65;
          if (hx >= 522) { ctx.fillStyle = "rgba(255,166,89,0.62)"; ctx.beginPath(); ctx.arc(538, hy, 26, 0, Math.PI * 2); ctx.fill(); }
        }
      } else {
        ax = 178; aSt = "idle"; aRot = 12 * Math.sin(Math.min(1, pPost * 2) * Math.PI * 0.5);
        hx = 502; hy = fy - 24; hKey = "ko"; hRot = 90;
        ctx.fillStyle = "rgba(255,214,71,0.78)";
        for (let ei = 0; ei < 8; ei++) {
          let ey = (fy - gt * 38 - ei * 19) % fy; if (ey < 38) ey += fy - 38;
          ctx.fillRect(140 + ei * 42, ey, 3, 3);
        }
        reactIcon = "ЧЕСТЬ.";
      }
    } else if (sid === "chik") {
      if (!isPost) {
        if (gt < 0.65) { ax = 110 + (200 - 110) * pIn; ay = fy - 42 + (72 - (fy - 42)) * pIn; aSt = "move"; }
        else {
          ax = 200 + (468 - 200) * pAct; ay = 72 + (fy - 42 - 72) * pAct; aSt = "attack";
          ctx.strokeStyle = "#f261bd"; ctx.lineWidth = 7; ctx.beginPath(); ctx.moveTo(180, 62); ctx.lineTo(ax, ay); ctx.stroke();
          if (pAct > 0.42) { hKey = pAct < 0.75 ? "hurt" : "ko"; hy = fy - 38 - Math.sin(((pAct - 0.42) / 0.58) * Math.PI) * 48; hRot = (pAct - 0.42) * 145; }
        }
      } else { ax = 456; aFlip = true; aSt = "idle"; hx = 350; hy = fy - 24; hKey = "ko"; hRot = 90; reactIcon = "! УПС"; }
    } else if (sid === "crystal") {
      if (!isPost) {
        ax = 165; aSt = gt >= 0.6 ? "attack" : "alert";
        if (gt >= 0.6) {
          if (pAct < 0.35) {
            const tx = ax + 24 + (380 - (ax + 24)) * (pAct / 0.35);
            ctx.strokeStyle = "#ff70c2"; ctx.lineWidth = 7; ctx.beginPath(); ctx.moveTo(ax + 22, ay - 6); ctx.lineTo(tx, hy - 6); ctx.stroke(); hKey = "hurt";
          } else if (pAct < 0.72) {
            const arc = (pAct - 0.35) / 0.37; hx = 380 + (315 - 380) * arc; hy = fy - 38 - Math.sin(arc * Math.PI) * 116; hRot = arc * -175; hKey = "hurt";
            ctx.strokeStyle = "#ff70c2"; ctx.lineWidth = 6; ctx.beginPath(); ctx.moveTo(ax + 22, ay - 6); ctx.lineTo(hx, hy); ctx.stroke();
          } else {
            hx = 320; hy = fy - 24; hKey = "ko"; hRot = 90;
            ctx.strokeStyle = "#66ff8c"; ctx.lineWidth = 4; ctx.beginPath(); ctx.arc(320, fy - 4, (pAct - 0.72) * 260, 0, Math.PI * 2); ctx.stroke();
          }
        }
      } else {
        ax = 180; ay = fy - 42 - Math.abs(Math.sin(pPost * Math.PI * 6)) * 22; aSt = Math.floor(pPost * 8) % 2 === 0 ? "alert" : "idle";
        hx = 335; hy = fy - 24; hKey = "ko"; hRot = 90; reactIcon = ":33";
      }
    } else if (sid === "velvet") {
      if (!isPost) {
        ax = 160; aSt = gt >= 0.6 ? "attack" : "alert";
        if (gt >= 0.6) {
          ctx.strokeStyle = "rgba(242,247,255,0.65)"; ctx.lineWidth = 1.5;
          for (let wi = 0; wi < 6; wi++) { ctx.beginPath(); ctx.moveTo(ax + 22, ay - 6); ctx.lineTo(hx, 54 + wi * 32); ctx.stroke(); }
          hy = fy - 38 + (116 - (fy - 38)) * (Math.max(0, pAct - 0.25) / 0.75);
          ctx.strokeStyle = "#f5faff"; ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(hx, 38); ctx.lineTo(hx, hy - 22); ctx.stroke();
          if (pAct > 0.25) { ctx.fillStyle = "rgba(240,245,255,0.84)"; ctx.beginPath(); ctx.arc(hx, hy, 32 * Math.min(1, (pAct - 0.25) * 2.5), 0, Math.PI * 2); ctx.fill(); hKey = "ko"; } else hKey = "hurt";
        }
      } else {
        ax = 205; ay = fy - 46 - Math.sin(gt * 3.8) * 10; aSt = "idle"; hy = 116 + Math.sin(gt * 4.5) * 5;
        ctx.strokeStyle = "#f5faff"; ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(hx, 38); ctx.lineTo(hx, hy - 28); ctx.stroke();
        ctx.fillStyle = "rgba(240,245,255,0.88)"; ctx.beginPath(); ctx.arc(hx, hy, 30, 0, Math.PI * 2); ctx.fill(); hKey = "ko"; reactIcon = "~♡~";
      }
    } else if (sid === "icke") {
      if (!isPost) {
        const cs = Math.floor(pAct * 3); ax = 135 + (326 - 135) * Math.min(1, pIn * 1.6) + Math.sin(gt * 44) * 6; aSt = gt >= 0.6 ? "attack" : "move";
        if (gt >= 0.6) {
          hy = fy - 38 - (cs === 1 ? 48 : cs === 0 ? 16 : 0); hKey = cs < 2 ? "hurt" : "ko"; hRot = Math.sin(gt * 50) * 28 + (cs >= 2 ? 75 : 0);
          ctx.fillStyle = "rgba(255,87,71,0.68)"; ctx.beginPath(); ctx.arc(ax + 34, hy, 22, 0, Math.PI * 2); ctx.fill();
        }
      } else {
        ax = 290; ay = fy - 42 - Math.abs(Math.sin(pPost * Math.PI * 7)) * 14; aSt = Math.floor(gt * 6) % 2 === 0 ? "attack" : "alert";
        ctx.fillStyle = "rgba(255,64,56,0.24)"; ctx.beginPath(); ctx.arc(ax, ay, 46 + Math.sin(gt * 18) * 8, 0, Math.PI * 2); ctx.fill();
        hx = 434; hy = fy - 24; hKey = "ko"; hRot = 90; reactIcon = "ХА! СЛАБАК!";
      }
    } else if (sid === "shelly") {
      if (!isPost) {
        ax = 148; aSt = gt >= 0.6 ? "attack" : "alert";
        if (gt >= 0.6) {
          const pr = Math.min(68, pAct * 110); ctx.fillStyle = "rgba(189,255,0,0.78)"; ctx.fillRect(hx - pr, fy - 12, pr * 2, 14);
          for (let ai = 0; ai < 7; ai++) { ctx.beginPath(); ctx.arc(hx + Math.sin(gt * 9 + ai) * 36, fy - ((gt * 62 + ai * 16) % 74), 4.5, 0, Math.PI * 2); ctx.fill(); }
          hx = 380 + Math.sin(gt * 54) * 4; hy = fy - 38 + pAct * 34; hAlpha = Math.max(0.18, 1 - pAct * 0.78); hKey = pAct < 0.6 ? "hurt" : "ko";
        }
      } else {
        ax = 166 + Math.sin(gt * 32) * 5; aSt = Math.floor(gt * 10) % 2 === 0 ? "alert" : "idle";
        ctx.fillStyle = "rgba(189,255,0,0.65)"; ctx.fillRect(hx - 68, fy - 10, 136, 12); hVis = false; reactIcon = "*ЖЕСТ: ОК*";
      }
    } else {
      if (!isPost) {
        if (gt < 0.65) { ax = 112; ay = fy - 36; aSt = "alert"; ctx.fillStyle = "#ff2933"; ctx.beginPath(); ctx.arc(ax + 12, ay - 14, 4, 0, Math.PI * 2); ctx.fill(); }
        else {
          const q = Math.min(1, pAct * 1.4); ax = 112 + (342 - 112) * q; ay = fy - 42 - Math.sin(q * Math.PI) * 86; aSt = "attack";
          if (pAct > 0.45) {
            ctx.strokeStyle = "#f24052"; ctx.lineWidth = 3.5;
            for (let cl = 0; cl < 3; cl++) { ctx.beginPath(); ctx.moveTo(hx - 36, fy - 76 + cl * 18); ctx.lineTo(hx + 44, fy - 52 + cl * 18); ctx.stroke(); }
            hKey = "ko"; hRot = 84; hy = fy - 24;
          } else hKey = "hurt";
        }
      } else { ax = 310 + Math.sin(gt * 2.8) * 18; ay = fy - 38 + Math.abs(Math.sin(gt * 5.6)) * 4; aSt = "move"; hx = 412; hy = fy - 24; hKey = "ko"; hRot = 90; reactIcon = "ДЮН.. Е-СТ"; }
    }

    const gkPfx = gg.lastStandActive ? "ls_low_" : "low_";
    const gkHk = imgs[`gg_hero_${gkPfx}${hKey}`] ? `${gkPfx}${hKey}` : hKey;
    if (hVis) drawGGHeroSprRot(gkHk, hx, hy, hFlip, scH, hRot, hAlpha);
    drawGGSprRot(imgs[`gunsaw_${sid}_${aSt}`] || imgs[`gunsaw_${sid}`], ax, ay, aFlip, scA, aRot, aAlpha);

    if (isPost && reactIcon) {
      const bx = Math.min(CAM_W - 94, Math.max(12, ax - 36)), by = Math.max(46, ay - 76);
      ctx.fillStyle = "rgba(15,10,30,0.92)"; ctx.fillRect(bx, by, 84, 20);
      ctx.strokeStyle = col; ctx.lineWidth = 1.5; ctx.strokeRect(bx, by, 84, 20);
      ctx.textAlign = "center"; ctx.fillStyle = col; ctx.font = "bold 8px monospace"; ctx.fillText(reactIcon, bx + 42, by + 13);
    }

    ctx.textAlign = "center"; ctx.fillStyle = col; ctx.font = "bold 13px monospace";
    ctx.fillText(`GLORY KILL  —  ${gkd.name}`, CAM_W / 2, 26);
    ctx.fillStyle = "#fff"; ctx.font = "bold 10px monospace";
    ctx.fillText(`${sid.toUpperCase()}: "${gkd.line}"`, CAM_W / 2, CAM_H - 30);
    ctx.fillStyle = "#bfcce8"; ctx.font = "7px monospace";
    ctx.fillText("ESC / SPACE / клик — пропустить", CAM_W / 2, CAM_H - 12);
  }

  function drawMegaManBar(x, y, val, maxVal, cTop, cBot, lbl) {
    const segs = 20, bw = 12, sh = 4, gap = 1, th = segs * (sh + gap) + 4;
    ctx.fillStyle = "rgba(12,18,36,0.94)"; ctx.fillRect(x - 2, y - 2, bw + 4, th + 2);
    ctx.strokeStyle = "rgba(190,214,255,0.85)"; ctx.lineWidth = 1; ctx.strokeRect(x - 1.5, y - 1.5, bw + 3, th + 1);
    const fillN = Math.ceil((val / maxVal) * segs);
    for (let i = 0; i < segs; i++) {
      const sy = y + (segs - 1 - i) * (sh + gap) + 1;
      if (i < fillN) {
        ctx.fillStyle = i < fillN * 0.45 ? cBot : cTop;
        ctx.fillRect(x + 1, sy, bw - 2, sh);
        ctx.fillStyle = "rgba(255,255,255,0.65)";
        ctx.fillRect(x + 2, sy + 1, 2, sh - 2);
      } else {
        ctx.fillStyle = "rgba(30,36,56,0.82)";
        ctx.fillRect(x + 1, sy, bw - 2, sh);
      }
    }
    ctx.fillStyle = cTop; ctx.font = "bold 7px monospace"; ctx.textAlign = "center";
    ctx.fillText(lbl, x + bw / 2, y - 5);
  }

  function drawNutBar(x, y, val, maxVal, isHp) {
    // Vertical 16-bit Sega Genesis bar inspired by image-3.png + Christmas / New Year motif!
    const bw = 11, bh = 108, cx = x + bw * 0.5;
    const ratio = Math.max(0, Math.min(1, val / Math.max(1, maxVal)));
    const isLow = isHp && gg.hp < Math.ceil(ggMaxHp() * 0.5);
    const enFull = !isHp && gg.energy >= 100;
    const pulse = 0.5 + 0.5 * Math.sin(gg.t * (isLow || enFull ? 12 : 5.5));

    // Flickering golden-orange starburst flame crown (top of image-3.png!)
    const fy = y - 4, rayA = 0.72 + pulse * 0.28;
    ctx.strokeStyle = isLow ? `rgba(255,${Math.round(56 + pulse * 64)},71,${rayA})` : `rgba(255,${Math.round(163 + pulse * 61)},36,${rayA})`;
    ctx.lineWidth = 1.5;
    for (const ra of [-2.6, -2.0, -1.57, -1.1, -0.5, -0.15, 3.0]) {
      const rlen = (Math.abs(ra + 1.57) < 0.2 ? 9.5 : 7.5) + Math.sin(gg.t * 18 + ra * 5) * 1.4;
      ctx.beginPath(); ctx.moveTo(cx, fy + 1); ctx.lineTo(cx + Math.cos(ra) * rlen, fy + 1 + Math.sin(ra) * rlen); ctx.stroke();
    }
    ctx.fillStyle = "rgba(255,240,140,0.92)";
    ctx.beginPath(); ctx.arc(cx, fy + 1, 2.5, 0, Math.PI * 2); ctx.fill();
    // Dark conical turret finial cap + icy steel flange collar
    ctx.fillStyle = "#141424";
    ctx.beginPath(); ctx.moveTo(cx - 4, y + 1); ctx.lineTo(cx - 2, y - 5); ctx.lineTo(cx + 2, y - 5); ctx.lineTo(cx + 4, y + 1); ctx.closePath(); ctx.fill();
    ctx.fillStyle = "#8fc7f5"; ctx.fillRect(x - 2.5, y + 0.5, bw + 5, 2.5);
    ctx.fillStyle = "#e0f5ff"; ctx.fillRect(x - 1.5, y + 0.5, bw + 3, 1.2);

    // Outer steel-ice glass tube casing
    ctx.fillStyle = "rgba(20,31,61,0.96)"; ctx.fillRect(x - 1, y + 2, bw + 2, bh + 2);
    ctx.fillStyle = "#6b9ed6"; ctx.fillRect(x, y + 3, bw, bh);
    ctx.fillStyle = "#dbf2ff"; ctx.fillRect(x, y + 3, 2, bh);
    ctx.fillStyle = "#3d5c8a"; ctx.fillRect(x + bw - 1.5, y + 3, 1.5, bh);
    // Dark inner frosted glass recess
    const ix = x + 2, iw = bw - 4;
    ctx.fillStyle = "rgba(26,41,66,0.96)"; ctx.fillRect(ix, y + 4, iw, bh - 2);

    // Festive Sega Genesis liquid fill!
    const fillH = Math.floor((bh - 2) * ratio);
    const fyTop = y + bh + 2 - fillH;
    if (fillH > 0) {
      const segH = 4, nSeg = Math.ceil(fillH / segH);
      for (let si = 0; si < nSeg; si++) {
        const y0 = Math.max(fyTop, y + bh + 2 - (si + 1) * segH);
        const y1 = y + bh + 2 - si * segH;
        const sh = Math.max(1, y1 - y0);
        let col;
        if (isHp) {
          col = isLow
            ? (((si + Math.floor(gg.t * 7)) % 2 === 0) ? `rgb(255,${Math.round(46 + pulse * 40)},76)` : "#6bb8fa")
            : (((si + Math.floor(gg.t * 3)) % 3 !== 0) ? "#f22442" : "#ffe6eb");
        } else {
          col = enFull
            ? (((si + Math.floor(gg.t * 10)) % 2 === 0) ? "#ffe042" : "#fffac7")
            : (((si + Math.floor(gg.t * 3)) % 3 !== 0) ? "#29c78f" : "#fadb4d");
        }
        ctx.fillStyle = col;
        ctx.fillRect(ix, y0, iw, sh);
      }
      ctx.fillStyle = "rgba(255,255,255,0.48)";
      ctx.fillRect(ix + 1, fyTop, 1.4, fillH);
    }

    // 3 Horizontal steel cross-bar dividers matching image-3.png (50% EXTRA WIDE winged marker!)
    for (const q of [0.25, 0.50, 0.75]) {
      const isMid = Math.abs(q - 0.5) < 0.02;
      const ty = y + 3 + bh * (1 - q);
      const wing = isMid ? 6.5 : 3.5;
      ctx.fillStyle = "#141f3d"; ctx.fillRect(x - wing, ty - 1, bw + wing * 2, 2.6);
      ctx.fillStyle = isMid ? "#addbff" : "#75a8e0"; ctx.fillRect(x - wing + 0.5, ty - 0.6, bw + wing * 2 - 1, 1.6);
      ctx.fillStyle = "#ebfaFF"; ctx.fillRect(x - wing + 1, ty - 0.6, bw + wing * 2 - 2, 0.8);
      if (isMid) {
        ctx.fillStyle = isHp ? `rgb(255,${Math.round(56 + pulse * 56)},82)` : "#ffe047";
        ctx.beginPath(); ctx.arc(x - wing, ty + 0.2, 1.8, 0, Math.PI * 2); ctx.fill();
        ctx.beginPath(); ctx.arc(x + bw + wing, ty + 0.2, 1.8, 0, Math.PI * 2); ctx.fill();
      }
    }

    // Sculpted frosty blue-silver 16-bit Sega pixel skull pedestal (image-3.png!)
    const sy = y + bh + 3;
    ctx.fillStyle = "#141f3d"; ctx.fillRect(cx - 7, sy, 14, 11);
    ctx.fillStyle = "#9eccfa"; ctx.fillRect(cx - 6, sy + 1, 12, 9);
    ctx.fillStyle = "#e6f5ff"; ctx.fillRect(cx - 5, sy + 1, 10, 3);
    ctx.fillStyle = "#141f3d"; ctx.fillRect(cx - 4, sy + 9, 8, 5);
    ctx.fillStyle = "#c2e0ff"; ctx.fillRect(cx - 3, sy + 9, 6, 4);
    ctx.fillStyle = "#0d0a1a";
    ctx.fillRect(cx - 4.8, sy + 4.2, 3.6, 3.4);
    ctx.fillRect(cx + 1.2, sy + 4.2, 3.6, 3.4);
    if (isLow) {
      ctx.fillStyle = "#ff3857";
      ctx.fillRect(cx - 3.6, sy + 5.2, 1.4, 1.4); ctx.fillRect(cx + 2.2, sy + 5.2, 1.4, 1.4);
    } else if (enFull) {
      ctx.fillStyle = "#ffe64d";
      ctx.fillRect(cx - 3.6, sy + 5.2, 1.4, 1.4); ctx.fillRect(cx + 2.2, sy + 5.2, 1.4, 1.4);
    }
    ctx.fillStyle = "#0f0f1f"; ctx.fillRect(cx - 0.8, sy + 7.4, 1.6, 1.6);
    ctx.fillStyle = "#242e4d";
    for (const tx of [-2, 0, 2]) ctx.fillRect(cx + tx - 0.4, sy + 10, 0.9, 2.8);
    // Tiny Christmas holly leaves & red berry tucked on the skull temple!
    ctx.fillStyle = "#29ad5c"; ctx.fillRect(cx + 4, sy, 3, 2);
    ctx.fillStyle = "#1f8f4d"; ctx.fillRect(cx + 5, sy + 1.5, 2.2, 2);
    ctx.fillStyle = "#ff2e47"; ctx.beginPath(); ctx.arc(cx + 4.5, sy + 1.5, 1.3, 0, Math.PI * 2); ctx.fill();

    ctx.fillStyle = isLow ? "#ff6b80" : (isHp ? "#ffe661" : "#8cffdb");
    ctx.font = "bold 6px monospace"; ctx.textAlign = "center";
    ctx.fillText(isHp ? `${Math.round(val)}` : "EN", cx, y - 14);
  }

  function drawGGIntermissionPreview() {
    const x = 174, y = 38, w = 372, h = 58;
    ctx.fillStyle = "rgba(10,13,28,0.94)"; ctx.fillRect(x, y, w, h);
    ctx.strokeStyle = "rgba(140,224,255,0.9)"; ctx.lineWidth = 1.2; ctx.strokeRect(x, y, w, h);
    const ids = (gg.pendingSpawns || []).map((spawn) => spawn.id || "?");
    const event = (window.GG_EXT && window.GG_EXT.EVENT_LABELS && window.GG_EXT.EVENT_LABELS[gg.waveEvent]) || gg.waveEvent || "без события";
    const mode = ggIntermissionMode() === "manual" ? "РУЧНО" : "АВТО";
    ctx.textAlign = "left"; ctx.fillStyle = "#e6f6ff"; ctx.font = "7px monospace";
    ctx.fillText(`ПРЕВЬЮ ВОЛНЫ ${gg.pendingWave}  •  ${ids.join(", ") || "—"}  •  ${event}`, x + 8, y + 16);
    ctx.fillStyle = "#ffe07a"; ctx.font = "6px monospace";
    ctx.fillText(`ИНТЕРМИССИЯ: ${mode}  •  [V] сменить режим`, x + 8, y + 32);
    const timer = mode === "РУЧНО" ? "SPACE — начать сейчас" : `следующая волна через ${(gg.waveDelayT || 0).toFixed(1)} с`;
    ctx.fillStyle = "#b8d6fa"; ctx.fillText(`${timer}  •  [P] пауза/фото`, x + 8, y + 48);
  }

  function drawGGWorldExtras() {
    ctx.save();
    // Flickering spotlight cone (hidden during blackout so ONLY the hero emits light!)
    if (gg.waveEvent !== "blackout") {
      const spX = gg.spotX !== undefined ? gg.spotX : 280;
      const flick = 0.82 + 0.18 * Math.sin(gg.t * 17) * Math.sin(gg.t * 4.3);
      ctx.fillStyle = `rgba(255,235,173,${0.085 * flick})`;
      ctx.beginPath(); ctx.moveTo(spX - 18, 0); ctx.lineTo(spX + 18, 0); ctx.lineTo(spX + 76, GG_FLOOR_Y); ctx.lineTo(spX - 76, GG_FLOOR_Y); ctx.closePath(); ctx.fill();
    }
    // Roza ice patches
    for (const ip of gg.icePatches || []) {
      const a = Math.min(1, ip.life);
      ctx.fillStyle = `rgba(148,242,255,${0.56 * a})`; ctx.fillRect(Math.round(ip.x - ip.w * 0.5), GG_FLOOR_Y - 3, Math.round(ip.w), 5);
      ctx.fillStyle = `rgba(255,255,255,${0.75 * a})`; ctx.fillRect(Math.round(ip.x - ip.w * 0.4), GG_FLOOR_Y - 2, Math.round(ip.w * 0.4), 1.5);
    }
    // Velvet web traps
    for (const wt of gg.webTraps || []) {
      const a = Math.min(1, wt.life) * (0.72 + 0.25 * Math.sin(gg.t * 9));
      ctx.strokeStyle = `rgba(242,224,255,${0.88 * a})`; ctx.lineWidth = 1.6;
      ctx.beginPath();
      ctx.moveTo(wt.x - wt.r, GG_FLOOR_Y - 2); ctx.lineTo(wt.x + wt.r, GG_FLOOR_Y - 2);
      ctx.moveTo(wt.x - wt.r * 0.7, GG_FLOOR_Y - 9); ctx.lineTo(wt.x + wt.r * 0.7, GG_FLOOR_Y + 2);
      ctx.moveTo(wt.x + wt.r * 0.7, GG_FLOOR_Y - 9); ctx.lineTo(wt.x - wt.r * 0.7, GG_FLOOR_Y + 2);
      ctx.stroke();
    }
    // Explosive barrels (Sega 16-bit sprites for fire / ice / shock / toxic + 4-frame boom animation!)
    for (const b of gg.barrels || []) {
      if (b.dead) continue;
      const bk = b.kind || "fire";
      const spKey = (b.hp === 1 || b.fuse > 0 || b.flash > 0) ? `gg_barrel_${bk}_1` : `gg_barrel_${bk}_0`;
      const bim = imgs[spKey];
      if (bim && bim.naturalWidth) {
        ctx.drawImage(bim, Math.round(b.x - bim.naturalWidth * 0.5), Math.round(b.y - bim.naturalHeight * 0.5 - 1));
      } else {
        ctx.fillStyle = b.flash > 0 ? "#fff" : "#cf2b2e"; ctx.fillRect(Math.round(b.x - 9), Math.round(b.y - 12), 18, 24);
      }
      if (b.hp === 1 || b.fuse > 0) {
        const spA = 0.55 + 0.45 * Math.sin(gg.t * 32);
        ctx.fillStyle = `rgba(255,235,102,${spA})`; ctx.beginPath(); ctx.arc(b.x, b.y - 14, 3.5, 0, Math.PI * 2); ctx.fill();
      }
    }
    // 4-frame barrel explosion sprites
    for (const ba of gg.barrelAnims || []) {
      const fi = Math.min(3, Math.floor((ba.t / ba.dur) * 4));
      const eim = imgs[`gg_barrel_boom_${ba.kind || "fire"}_${fi}`];
      if (eim && eim.naturalWidth) {
        const sc = 1.0 + fi * 0.16;
        const dw = eim.naturalWidth * sc, dh = eim.naturalHeight * sc;
        ctx.drawImage(eim, Math.round(ba.x - dw * 0.5), Math.round(ba.y - dh * 0.5), Math.round(dw), Math.round(dh));
      }
    }
    // Shock chain lightning arcs
    for (const sa of gg.shockArcs || []) {
      const a = Math.max(0, Math.min(1, sa.life / 0.36));
      const mx = (sa.ax + sa.bx) * 0.5 + Math.sin(gg.t * 60 + sa.ax) * 9;
      const my = (sa.ay + sa.by) * 0.5 - 10;
      ctx.strokeStyle = `rgba(115,245,255,${a})`; ctx.lineWidth = 4.2; ctx.beginPath(); ctx.moveTo(sa.ax, sa.ay); ctx.lineTo(mx, my); ctx.lineTo(sa.bx, sa.by); ctx.stroke();
      ctx.strokeStyle = `rgba(255,255,204,${a})`; ctx.lineWidth = 1.8; ctx.stroke();
    }
    // Toxic clouds
    for (const tc of gg.toxicClouds || []) {
      const a = Math.max(0, Math.min(1, tc.life * 0.6));
      ctx.fillStyle = `rgba(133,245,61,${0.26 * a})`; ctx.beginPath(); ctx.arc(tc.x, tc.y - 6, tc.r * (0.85 + 0.12 * Math.sin(gg.t * 5)), 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = `rgba(199,255,115,${0.22 * a})`; ctx.beginPath(); ctx.arc(tc.x + Math.sin(gg.t * 3.1) * 14, tc.y - 16, tc.r * 0.55, 0, Math.PI * 2); ctx.fill();
    }
    // Gold rush coins
    for (const gc of gg.goldCoins || []) {
      const pulse = 0.72 + 0.28 * Math.sin(gg.t * 14 + gc.x);
      ctx.fillStyle = `rgba(255,224,61,${pulse})`; ctx.beginPath(); ctx.arc(gc.x, gc.y, 5.5, 0, Math.PI * 2); ctx.fill();
      ctx.strokeStyle = "#fff8c2"; ctx.lineWidth = 1.2; ctx.stroke();
    }
    // Blood rain droplets / Storm wind streaks
    if (gg.waveEvent === "blood_rain" && gg.rainDrops) {
      ctx.strokeStyle = "rgba(255,46,71,0.56)"; ctx.lineWidth = 1.3;
      ctx.beginPath();
      for (const rd of gg.rainDrops) { ctx.moveTo(rd.x, rd.y); ctx.lineTo(rd.x - 3, rd.y + rd.len); }
      ctx.stroke();
    } else if (gg.waveEvent === "storm" && gg.rainDrops) {
      ctx.strokeStyle = "rgba(173,219,255,0.58)"; ctx.lineWidth = 1.2;
      ctx.beginPath();
      for (const rd of gg.rainDrops) { ctx.moveTo(rd.x, rd.y); ctx.lineTo(rd.x - 14, rd.y + rd.len * 0.65); }
      ctx.stroke();
    }
    ctx.restore();
  }

  function drawGGModsOverlay() {
    const px = 106, py = 30, pw = 364, ph = 266;
    ctx.fillStyle = "rgba(0,0,0,0.68)"; ctx.fillRect(px + 3, py + 3, pw, ph);
    ctx.fillStyle = "rgba(15,13,28,0.97)"; ctx.fillRect(px, py, pw, ph);
    ctx.strokeStyle = "#ffc747"; ctx.lineWidth = 2.2; ctx.strokeRect(px, py, pw, ph);
    ctx.textAlign = "center"; ctx.fillStyle = "#ffe67a"; ctx.font = "bold 12px monospace";
    ctx.fillText("МОДИФИКАТОРЫ ИСПЫТАНИЯ", px + pw / 2, py + 24);
    const ord = (window.GG_EXT && window.GG_EXT.MOD_ORDER) || [];
    const defs = (window.GG_EXT && window.GG_EXT.MOD_DEFS) || {};
    ord.forEach((mk, i) => {
      const md = defs[mk]; const on = gg.mods && gg.mods[mk]; const ry = 86 + i * 38;
      ctx.fillStyle = on ? "rgba(117,26,38,0.95)" : "rgba(33,26,48,0.92)"; ctx.fillRect(126, ry, 324, 32);
      ctx.strokeStyle = on ? md.col : "#6b5c82"; ctx.lineWidth = 1.7; ctx.strokeRect(126, ry, 324, 32);
      ctx.textAlign = "left"; ctx.fillStyle = on ? md.col : "#ebe0ff"; ctx.font = "bold 9px monospace";
      ctx.fillText(`[${i + 1}] ${md.title}`, 136, ry + 13);
      ctx.fillStyle = "#c7bdd9"; ctx.font = "7px monospace"; ctx.fillText(md.desc, 136, ry + 25);
      ctx.textAlign = "right"; ctx.fillStyle = on ? "#9effb8" : "#ad9ec4"; ctx.font = "bold 9px monospace";
      ctx.fillText(on ? "ВКЛ" : "ВЫКЛ", 440, ry + 19);
    });
    ctx.textAlign = "center";
    ctx.fillStyle = "#36456b"; ctx.fillRect(220, 246, 136, 26);
    ctx.strokeStyle = "#8ce0ff"; ctx.lineWidth = 1.8; ctx.strokeRect(220, 246, 136, 26);
    ctx.fillStyle = "#eef9ff"; ctx.font = "bold 9px monospace"; ctx.fillText("← НАЗАД [ESC]", 288, 263);
  }

  function drawGGBestiaryOverlay() {
    ggExtEnsure();
    const px = 76, py = 20, pw = 424, ph = 282;
    ctx.fillStyle = "rgba(0,0,0,0.72)"; ctx.fillRect(px + 3, py + 3, pw, ph);
    ctx.fillStyle = "rgba(13,10,23,0.97)"; ctx.fillRect(px, py, pw, ph);
    ctx.strokeStyle = "#8ce0ff"; ctx.lineWidth = 2.2; ctx.strokeRect(px, py, pw, ph);
    ctx.textAlign = "center"; ctx.fillStyle = "#9effe8"; ctx.font = "bold 12px monospace";
    ctx.fillText("БЕСТИАРИЙ РАЗЛОМА (15 ВИДОВ)", px + pw / 2, py + 22);
    const bi = gg.bestIdx || 0;
    for (let i = 0; i < GUNSAW_ORDER.length; i++) {
      const sid = GUNSAW_ORDER[i], sp = GUNSAW_SPECIES[sid];
      const ci = i % 3, ri = Math.floor(i / 3);
      const bx = 92 + ci * 58, by = 70 + ri * 38;
      ctx.fillStyle = i === bi ? "rgba(56,41,89,0.96)" : "rgba(23,18,36,0.90)"; ctx.fillRect(bx, by, 52, 34);
      ctx.strokeStyle = i === bi ? sp.color : "#5c4f75"; ctx.lineWidth = i === bi ? 2.1 : 1.0; ctx.strokeRect(bx, by, 52, 34);
      const im = imgs[`gunsaw_${sid}_idle`] || imgs[`gunsaw_${sid}`];
      if (im && im.naturalWidth) drawGGSpr(im, bx + 26, by + 17, false, 0.72);
    }
    const sid = GUNSAW_ORDER[bi], sp = GUNSAW_SPECIES[sid];
    const info = (window.GG_EXT && window.GG_EXT.BESTIARY[sid]) || { role: "-", weak: "-", atk: "-" };
    const st = (gg.extStore.bestiary && gg.extStore.bestiary[sid]) || { kills: 0, deaths: 0 };
    ctx.fillStyle = "rgba(20,15,33,0.95)"; ctx.fillRect(274, 70, 212, 184);
    ctx.strokeStyle = sp.color; ctx.lineWidth = 1.6; ctx.strokeRect(274, 70, 212, 184);
    const pim = imgs[`gunsaw_${sid}_alert`] || imgs[`gunsaw_${sid}_idle`];
    if (pim && pim.naturalWidth) drawGGSpr(pim, 380, 108, false, 1.45);
    ctx.fillStyle = sp.color; ctx.font = "bold 11px monospace"; ctx.fillText(sp.name, 380, 146);
    ctx.textAlign = "left"; ctx.font = "8px monospace";
    ctx.fillStyle = "#ffe680"; ctx.fillText(`HP: ${sp.hp}  •  ${info.role}`, 284, 166);
    ctx.fillStyle = "#d9ebff"; ctx.fillText(`Атака: ${info.atk}`, 284, 186);
    ctx.fillStyle = "#9effb8"; ctx.fillText(`Слабость: ${info.weak}`, 284, 206);
    ctx.fillStyle = "#ffb8cc"; ctx.fillText(`Убито: ${st.kills || 0}  •  Смертей: ${st.deaths || 0}`, 284, 228);
    ctx.textAlign = "center";
    ctx.fillStyle = "#36456b"; ctx.fillRect(220, 266, 136, 24);
    ctx.strokeStyle = "#8ce0ff"; ctx.lineWidth = 1.6; ctx.strokeRect(220, 266, 136, 24);
    ctx.fillStyle = "#eef9ff"; ctx.font = "bold 9px monospace"; ctx.fillText("← НАЗАД [ESC]", 288, 282);
  }

  function drawGGAchsOverlay() {
    ggExtEnsure();
    const px = 56, py = 18, pw = 464, ph = 282;
    ctx.fillStyle = "rgba(0,0,0,0.72)"; ctx.fillRect(px + 3, py + 3, pw, ph);
    ctx.fillStyle = "rgba(13,10,23,0.97)"; ctx.fillRect(px, py, pw, ph);
    ctx.strokeStyle = "#ffd147"; ctx.lineWidth = 2.0; ctx.strokeRect(px, py, pw, ph);
    const list = (window.GG_EXT && window.GG_EXT.ACHIEVEMENTS) || [];
    const perP = (window.GG_EXT && window.GG_EXT.ACH_PER_PAGE) || 16;
    const totalP = Math.max(1, Math.ceil(list.length / perP));
    gg.achPage = Math.max(0, Math.min(totalP - 1, gg.achPage || 0));
    const cnt = ggAchCount();
    ctx.textAlign = "center"; ctx.fillStyle = "#ffe67a"; ctx.font = "bold 10px monospace";
    ctx.fillText(`ДОСТИЖЕНИЯ (${cnt} / ${list.length})  •  СТР. ${gg.achPage + 1} / ${totalP}`, px + pw / 2, py + 20);
    const achs = gg.extStore.achs || {};
    const startI = gg.achPage * perP, endI = Math.min(list.length, startI + perP);
    for (let idx = startI; idx < endI; idx++) {
      const df = list[idx];
      const li = idx - startI;
      const ci = li % 2, ri = Math.floor(li / 2);
      const ax = 68 + ci * 222, ay = 46 + ri * 25;
      const done = !!achs[df.id];
      ctx.fillStyle = done ? "rgba(46,36,61,0.95)" : "rgba(23,20,33,0.86)"; ctx.fillRect(ax, ay, 214, 22);
      ctx.strokeStyle = done ? df.col : "#524d66"; ctx.lineWidth = done ? 1.3 : 0.8; ctx.strokeRect(ax, ay, 214, 22);
      ctx.textAlign = "left"; ctx.fillStyle = done ? df.col : "#8c8ea3"; ctx.font = "bold 7px monospace";
      ctx.fillText(`${done ? "★" : "○"} ${df.title}`, ax + 6, ay + 10);
      ctx.fillStyle = done ? "#d1dbf0" : "#73758a"; ctx.font = "5.5px monospace"; ctx.fillText(df.desc, ax + 6, ay + 19);
    }
    ctx.textAlign = "center";
    ctx.fillStyle = "rgba(41,36,66,0.96)"; ctx.fillRect(68, 258, 34, 24);
    ctx.strokeStyle = "#bfb8ff"; ctx.lineWidth = 1.4; ctx.strokeRect(68, 258, 34, 24);
    ctx.fillStyle = "#fff"; ctx.font = "bold 10px monospace"; ctx.fillText("◀", 85, 274);
    ctx.fillStyle = "rgba(41,36,66,0.96)"; ctx.fillRect(474, 258, 34, 24);
    ctx.strokeStyle = "#bfb8ff"; ctx.lineWidth = 1.4; ctx.strokeRect(474, 258, 34, 24);
    ctx.fillStyle = "#fff"; ctx.fillText("▶", 491, 274);
    const fx = ggCurFx();
    ctx.fillStyle = "rgba(46,41,71,0.96)"; ctx.fillRect(110, 258, 174, 24);
    ctx.strokeStyle = fx.frame; ctx.lineWidth = 1.6; ctx.strokeRect(110, 258, 174, 24);
    ctx.fillStyle = fx.frame; ctx.font = "bold 8px monospace"; ctx.fillText(`СКИН: ${fx.name} [F]`, 197, 274);
    ctx.fillStyle = "rgba(41,61,82,0.96)"; ctx.fillRect(292, 258, 174, 24);
    ctx.strokeStyle = "#8ceaff"; ctx.lineWidth = 1.6; ctx.strokeRect(292, 258, 174, 24);
    ctx.fillStyle = "#fff"; ctx.fillText("НАЗАД [ESC / J]", 379, 274);
  }

  function drawGGSandboxUI() {
    ctx.fillStyle = "rgba(13,18,31,0.88)"; ctx.fillRect(496, 4, 78, 18);
    ctx.strokeStyle = "#8ce0ff"; ctx.lineWidth = 1.2; ctx.strokeRect(496, 4, 78, 18);
    ctx.textAlign = "center"; ctx.fillStyle = "#e6faff"; ctx.font = "bold 7px monospace";
    ctx.fillText(gg.sbPanelOpen ? "СКРЫТЬ [TAB]" : "МЕНЮ [TAB]", 535, 16);
    if (!gg.sbPanelOpen) return;
    const sp = GUNSAW_SPECIES[GUNSAW_ORDER[gg.sbSel || 0]];
    const btn = (x, y, w, h, col, txt) => {
      ctx.fillStyle = "rgba(18,15,31,0.92)"; ctx.fillRect(x, y, w, h);
      ctx.strokeStyle = col; ctx.lineWidth = 1.1; ctx.strokeRect(x, y, w, h);
      ctx.fillStyle = "#fff"; ctx.font = "bold 7px monospace"; ctx.fillText(txt, x + w / 2, y + 14);
    };
    btn(10, 26, 20, 20, "#a8c7ff", "◀");
    ctx.fillStyle = "rgba(18,15,31,0.92)"; ctx.fillRect(32, 26, 128, 20);
    ctx.strokeStyle = sp.color; ctx.lineWidth = 1.1; ctx.strokeRect(32, 26, 128, 20);
    ctx.fillStyle = sp.color; ctx.font = "bold 8px monospace"; ctx.fillText(sp.name, 96, 39);
    btn(162, 26, 20, 20, "#a8c7ff", "▶");
    btn(188, 26, 62, 20, "#75f0a6", "+ВРАГ [1]");
    btn(254, 26, 56, 20, "#ffd147", "+ЭЛИТ [2]");
    btn(314, 26, 56, 20, "#ff5c42", "+БОЧКА[3]");
    btn(374, 26, 62, 20, gg.sbAi ? "#ff8c42" : "#8094b8", `ИИ: ${gg.sbAi ? "ВКЛ" : "ВЫКЛ"}`);
    btn(440, 26, 58, 20, "#e06b8f", "ОЧИСТ.");
    btn(502, 26, 68, 20, "#bf9eff", "РЕПЛИКА");
    btn(10, 50, 92, 20, "#ff5c7a", `ГЕРОЙ: ${gg.heroSkin.toUpperCase()}`);
    btn(108, 50, 86, 20, "#75f0a6", "ХИЛ + ЗАР.");
    btn(200, 50, 92, 20, "#c78cff", `АРЕНА: ${(gg.curArena || "rift").toUpperCase()}`);
    const bTypes = (window.GG_EXT && window.GG_EXT.BARREL_TYPES) || ["fire", "ice", "shock", "toxic"];
    const curBk = bTypes[(gg.sbBarrelIdx || 0) % bTypes.length];
    const evLbl = (window.GG_EXT && window.GG_EXT.EVENT_LABELS && window.GG_EXT.EVENT_LABELS[gg.waveEvent || ""]) || "НЕТ";
    btn(298, 50, 108, 20, "#ff6175", `СОБ.: ${evLbl}`);
    btn(412, 50, 74, 20, "#ff8c42", `БОЧКА: ${curBk.toUpperCase()}`);
    btn(492, 50, 78, 20, "#9ec2ff", "МЕНЮ [ESC]");
  }

  function drawGGRunSummaryCard(y, won) {
    ggExtEnsure();
    const rs = gg.runStats || { kills: 0, overkills: 0, parries: 0, barrelKills: 0, eliteKills: 0, saberSlices: 0, maxCombo: 0, maxRank: 0, dmgTaken: 0 };
    const snap = gg.lastRecSnap || { best_wave: gg.waveNum, best_score: gg.score, best_combo: rs.maxCombo, best_rank: rs.maxRank };
    const prev = gg.lastRecPrev || {};
    const rk = (window.GG_EXT && window.GG_EXT.STYLE_RANKS[Math.min(5, rs.maxRank || 0)]) || { id: "D" };
    const brk = (window.GG_EXT && window.GG_EXT.STYLE_RANKS[Math.min(5, snap.best_rank || 0)]) || { id: "D" };
    const cardH = 94;
    ctx.fillStyle = "rgba(15,10,28,0.92)"; ctx.fillRect(72, y, CAM_W - 144, cardH);
    ctx.strokeStyle = gg.lastRecIsNew ? "#ffe047" : (won ? "#75f5b8" : "#ff6b7d"); ctx.lineWidth = 1.6; ctx.strokeRect(72, y, CAM_W - 144, cardH);
    ctx.textAlign = "center";
    ctx.fillStyle = gg.lastRecIsNew ? "#ffe657" : "#d9e8ff"; ctx.font = "bold 8px monospace";
    ctx.fillText(gg.lastRecIsNew ? "★ ЗАБЕГ: НОВЫЕ РЕКОРДЫ ★" : "ЗАБЕГ • ИТОГИ", CAM_W / 2, y + 12);
    ctx.fillStyle = "#fff"; ctx.font = "7px monospace";
    ctx.fillText(`Волна ${gg.waveNum} • Счёт ${gg.score} • ×${rs.maxCombo} • Ранг ${rk.id}`, CAM_W / 2, y + 26);
    ctx.fillStyle = "#ffd6a8"; ctx.font = "6px monospace";
    ctx.fillText(`Убито ${rs.kills} • ОК ${rs.overkills} • Парри ${rs.parries} • Бочки ${rs.barrelKills} • Элиты ${rs.eliteKills}`, CAM_W / 2, y + 39);
    ctx.fillText(`Сабли ${rs.saberSlices || 0} • Урон ${rs.dmgTaken || 0} • ${won ? "ПОБЕДА" : "ПОРАЖЕНИЕ"}`, CAM_W / 2, y + 51);
    ctx.fillStyle = "#ffe88a"; ctx.fillText(`НОВОЕ: ${ggNewRecordLabel(gg.lastRecFlags)}`, CAM_W / 2, y + 63);
    ctx.fillStyle = "#a8e6ff"; ctx.font = "6px monospace";
    ctx.fillText(`ЛИЧНЫЙ РЕКОРД: В.${snap.best_wave} • ${snap.best_score} • ×${snap.best_combo} • ${brk.id} • ${snap.wins || 0}/${snap.runs || 0}`, CAM_W / 2, y + 76);
    ctx.fillStyle = "#c4d2e8"; ctx.font = "5px monospace";
    const previousText = Object.keys(prev).length ? `ПРЕЖНИЙ ЛУЧШИЙ: В.${prev.best_wave || 0} • ${prev.best_score || 0} • ×${prev.best_combo || 0}` : "ПРЕЖНИХ РЕКОРДОВ НЕ БЫЛО";
    ctx.fillText(previousText, CAM_W / 2, y + 88);
  }

  function ggHistoryTime(timestamp) {
    if (!timestamp) return "—";
    const d = new Date(timestamp * 1000), p = (n) => String(n).padStart(2, "0");
    return `${p(d.getDate())}-${p(d.getMonth() + 1)} ${p(d.getHours())}:${p(d.getMinutes())}`;
  }
  function ggNewRecordLabel(flags) {
    const names = ["score", "wave", "combo", "rank", "mode_completion"].filter((key) => flags && flags[key]);
    return names.length ? names.join(", ") : "—";
  }
  function drawGGHistoryOverlay() {
    ggExtEnsure();
    const history = (gg.extStore && gg.extStore.history) || [];
    ctx.fillStyle = "rgba(13,10,25,0.98)"; ctx.fillRect(30, 14, 516, 292);
    ctx.strokeStyle = "#8cefff"; ctx.lineWidth = 2; ctx.strokeRect(30, 14, 516, 292);
    ctx.textAlign = "center"; ctx.fillStyle = "#b8f2ff"; ctx.font = "bold 10px monospace";
    ctx.fillText(`ПОСЛЕДНИЕ ЗАБЕГИ • ЛОКАЛЬНАЯ ИСТОРИЯ ${history.length}/25`, CAM_W / 2, 34);
    if (!history.length) {
      ctx.fillStyle = "#d6e0f5"; ctx.font = "9px monospace"; ctx.fillText("Забеги появятся здесь после первого завершённого разлома.", CAM_W / 2, 130);
      ctx.fillStyle = "rgba(41,61,80,0.96)"; ctx.fillRect(42, 266, 110, 22); ctx.strokeStyle = "#8cefff"; ctx.strokeRect(42, 266, 110, 22);
      ctx.fillStyle = "#fff"; ctx.font = "bold 7px monospace"; ctx.fillText("НАЗАД [L/ESC]", 97, 281);
      return;
    }
    gg.historyIdx = Math.max(0, Math.min(history.length - 1, gg.historyIdx || 0));
    gg.historyPage = Math.max(0, Math.min(Math.ceil(history.length / 6) - 1, gg.historyPage || 0));
    ctx.textAlign = "left";
    for (let i = 0; i < 6; i++) {
      const idx = gg.historyPage * 6 + i; if (idx >= history.length) break;
      const entry = history[idx] || {}, ry = 48 + i * 24;
      ctx.fillStyle = idx === gg.historyIdx ? "rgba(46,61,86,0.96)" : "rgba(26,23,41,0.92)"; ctx.fillRect(42, ry, 492, 21);
      ctx.strokeStyle = idx === gg.historyIdx ? "#ffd147" : "#526078"; ctx.lineWidth = 1.2; ctx.strokeRect(42, ry, 492, 21);
      const result = entry.won ? "ПОБЕДА" : "ПОРАЖЕНИЕ";
      ctx.fillStyle = "#e6f2ff"; ctx.font = "6px monospace";
      ctx.fillText(`${String(idx + 1).padStart(2, "0")} ${ggHistoryTime(entry.timestamp)}  ${entry.hero_skin || "?"}  ${entry.mode || "?"}/${entry.cur_arena || "?"}  ${result}`, 47, ry + 9);
      ctx.fillStyle = "#b8cbe5"; ctx.font = "5px monospace";
      ctx.fillText(`Счёт ${entry.score || 0} • Волна ${entry.wave || 0} • ×${entry.combo || 0} • ${entry.rank || 0} • ${String(entry.seed || "").slice(0, 18)}`, 47, ry + 18);
    }
    const selected = history[gg.historyIdx] || {}, stats = selected.stats || {};
    ctx.fillStyle = "rgba(20,26,43,0.96)"; ctx.fillRect(42, 198, 492, 60);
    ctx.fillStyle = "#ffd147"; ctx.font = "6px monospace";
    ctx.fillText(`ВЫБРАН: ${selected.hero_skin || ""} • ${selected.mode || ""} • ${selected.cur_arena || ""} • ${selected.hard_mode ? "HARD" : "NORM"}`, 48, 211);
    ctx.fillStyle = "#d1e2fa"; ctx.font = "5px monospace";
    ctx.fillText(`Убито ${stats.kills || 0} • ОК ${stats.overkills || stats.overKills || 0} • Парри ${stats.parries || 0} • Бочки ${stats.barrel_kills || stats.barrelKills || 0} • Элиты ${stats.elite_kills || stats.eliteKills || 0} • Сабли ${stats.saber_slices || stats.saberSlices || 0} • Урон ${stats.dmg_taken || stats.dmgTaken || 0}`, 48, 224);
    ctx.fillStyle = "#b8d9f5"; ctx.fillText(`Сид: ${selected.seed || ""} • Новое: ${ggNewRecordLabel(selected.new_records)} • Длительность: ${selected.duration_sec || 0}s`, 48, 237);
    ctx.fillStyle = "#9fb2cc"; ctx.font = "4px monospace"; ctx.fillText(`Ключ категории: ${String(selected.record_key || "").slice(0, 78)}`, 48, 250);
    ctx.fillStyle = "rgba(41,61,80,0.96)"; ctx.fillRect(42, 266, 110, 22); ctx.strokeStyle = "#8cefff"; ctx.strokeRect(42, 266, 110, 22);
    ctx.fillStyle = "#fff"; ctx.font = "bold 7px monospace"; ctx.textAlign = "center"; ctx.fillText("НАЗАД [L/ESC]", 97, 281);
    ctx.textAlign = "left"; ctx.fillStyle = "#c2d0e5"; ctx.font = "6px monospace"; ctx.fillText("↑/↓ забег • ←/→ страница", 160, 281);
  }

  function drawGGTimeMoneyResult() {
    const won = gg.timeMoneyOutcome === "clear";
    const reason = gg.timeMoneyOutcome === "timeout" ? "ВРЕМЯ ВЫШЛО" : gg.timeMoneyOutcome === "death" ? "ГЕРОЙ ПОГИБ" : "ТРИ ВРАГА ПОБЕЖДЕНЫ";
    ctx.fillStyle = "rgba(5,4,12,0.82)"; ctx.fillRect(0, 0, CAM_W, CAM_H);
    ctx.fillStyle = "rgba(18,14,30,0.98)"; ctx.fillRect(104, 64, 368, 216);
    ctx.strokeStyle = won ? "#75f0a6" : "#ff6680"; ctx.lineWidth = 2.2; ctx.strokeRect(104, 64, 368, 216);
    ctx.textAlign = "center"; ctx.fillStyle = won ? "#8cffb8" : "#ff8299"; ctx.font = "bold 18px monospace";
    ctx.fillText(won ? "ВРЕМЯ ДЕНЬГИ: ПОБЕДА" : "ВРЕМЯ ДЕНЬГИ: ПОРАЖЕНИЕ", CAM_W / 2, 96);
    ctx.fillStyle = "#fff0a6"; ctx.font = "bold 11px monospace"; ctx.fillText(reason, CAM_W / 2, 120);
    const remain = Math.max(0, Math.ceil(gg.timeMoneyTimer || 0));
    ctx.fillStyle = "#d9e6ff"; ctx.font = "9px monospace";
    ctx.fillText(`Остаток: ${Math.floor(remain / 60)}:${String(remain % 60).padStart(2, "0")}  •  Счёт: ${gg.score || 0}`, CAM_W / 2, 145);
    const rs = gg.runStats || {};
    ctx.fillText(`Убито: ${rs.kills || 0}  •  Комбо: ×${rs.maxCombo || 0}  •  Волна: 1`, CAM_W / 2, 165);
    ctx.fillStyle = "#b8c9e8"; ctx.font = "7px monospace";
    ctx.fillText("Один раунд • таймер не перезапускается при убийствах", CAM_W / 2, 190);
    const button = (x, label, col) => {
      ctx.fillStyle = "rgba(30,35,52,0.98)"; ctx.fillRect(x, 218, x === 134 ? 152 : 144, 30);
      ctx.strokeStyle = col; ctx.lineWidth = 1.6; ctx.strokeRect(x, 218, x === 134 ? 152 : 144, 30);
      ctx.fillStyle = "#fff"; ctx.font = "bold 8px monospace"; ctx.fillText(label, x + (x === 134 ? 76 : 72), 238);
    };
    button(134, "R / SPACE — НОВЫЙ РАУНД", "#75f0a6");
    button(298, "ESC — НАСТРОЙКИ", "#8cefff");
  }

  function drawGGSetupOverlay() {
    if (gg.setupSub === "history") { drawGGHistoryOverlay(); return; }
    if (gg.setupSub === "mods") { drawGGModsOverlay(); return; }
    if (gg.setupSub === "bestiary") { drawGGBestiaryOverlay(); return; }
    if (gg.setupSub === "achs") { drawGGAchsOverlay(); return; }
    ctx.fillStyle = "rgba(8,5,15,0.56)";
    ctx.fillRect(0, 0, CAM_W, CAM_H);
    const isCrow = gg.heroSkin === "crow";
    const isNut = gg.heroSkin === "nut";
    const is1x = gg.heroSkin === "1x";
    const cUn = isGGCrowUnlocked();
    const fx = ggCurFx();
    const frameCol = (gg.extStore && gg.extStore.fx_skin && gg.extStore.fx_skin !== "default") ? fx.frame : (is1x ? "#3dff61" : isNut ? "#ff2e42" : isCrow ? "#ff3d5c" : "#73e0ff");
    const px = 106, py = 30, pw = 364, ph = 266;
    ctx.fillStyle = "rgba(0,0,0,0.62)"; ctx.fillRect(px + 3, py + 3, pw, ph);
    ctx.fillStyle = "rgba(15,13,28,0.95)"; ctx.fillRect(px, py, pw, ph);
    ctx.strokeStyle = frameCol; ctx.lineWidth = 2.2; ctx.strokeRect(px, py, pw, ph);
    ctx.fillStyle = "rgba(36,23,51,0.92)"; ctx.fillRect(px + 6, py + 6, pw - 12, 28);
    ctx.textAlign = "center"; ctx.fillStyle = "#ffe67a"; ctx.font = "bold 13px monospace";
    ctx.fillText("ПОДГОТОВКА К РАЗЛОМУ", px + pw / 2, py + 24);
    // Decorative Molotov Cockatiel perched exclusively on the Rift setup panel!
    const ctIm = imgs[`gg_cockatiel_${Math.floor(gg.t * 5) % 2}`];
    if (ctIm && ctIm.naturalWidth) {
      const ctx0 = px + pw - 42, cty0 = py - 36;
      ctx.fillStyle = `rgba(255,107,31,${0.18 + 0.06 * Math.sin(gg.t * 11)})`;
      ctx.beginPath(); ctx.arc(ctx0 + 16, cty0 + 9, 10 + Math.sin(gg.t * 11) * 2, 0, Math.PI * 2); ctx.fill();
      ctx.drawImage(ctIm, ctx0, cty0, 32, 40);
    }

    ctx.fillStyle = "rgba(10,8,20,0.95)"; ctx.fillRect(126, 94, 66, 66);
    const fkPrev = (is1x && (gg.t % 3.0) > 2.45) ? "eye" : ((gg.t % 3.6) > 3.38 ? "idle_1" : "idle_0");
    const pFim = ggFaceImg(fkPrev);
    if (pFim && pFim.naturalWidth) ctx.drawImage(pFim, 129, 97, 60, 60);
    ctx.strokeStyle = frameCol; ctx.lineWidth = 2; ctx.strokeRect(126, 94, 66, 66);
    ctx.fillStyle = frameCol; ctx.font = isNut ? "bold 8px monospace" : "bold 9px monospace"; ctx.fillText(is1x ? "1x1x1x1" : isNut ? "ЩЕЛКУНЧИК" : isCrow ? "ВОРОН" : "РИФТ", 159, 174);
    ctx.fillStyle = "#d6e0f5"; ctx.font = "6px monospace"; ctx.fillText(is1x ? "22 HP • ГЛИТЧ/ЗОМБИ" : isNut ? "30 HP • ТАРАН" : isCrow ? "3 прыжка • Стая" : "2 прыжка • Волна", 159, 186);

    ctx.fillStyle = is1x ? "rgba(15,61,26,0.96)" : isNut ? "rgba(82,15,26,0.96)" : isCrow ? "rgba(71,20,31,0.96)" : "rgba(26,61,77,0.92)";
    ctx.fillRect(202, 82, 240, 22); ctx.strokeStyle = is1x ? "#3dff61" : isNut ? "#ff3847" : isCrow ? "#ff4766" : "#6be0ff"; ctx.lineWidth = 1.6; ctx.strokeRect(202, 82, 240, 22);
    ctx.fillStyle = is1x ? "#d1ffdb" : isNut ? "#ffe6d1" : isCrow ? "#ffdbe6" : "#dbfaff"; ctx.font = "bold 9px monospace";
    ctx.fillText(is1x ? "ГЕРОЙ: 1x1x1x1  [H]" : isNut ? "ГЕРОЙ: ЩЕЛКУНЧИК  [H]" : isCrow ? "ГЕРОЙ: ВОРОН  [H]" : cUn ? "ГЕРОЙ: РИФТ  [H]" : "ГЕРОЙ: РИФТ  [H→ЩЕЛК.]", 322, 97);

    const ca = gg.curArena || "rift";
    ctx.fillStyle = ca === "sfoth" ? "rgba(107,36,20,0.96)" : ca === "xmas" ? "rgba(46,66,36,0.94)" : ca === "exe" ? "rgba(82,20,31,0.94)" : ca === "backrooms" ? "rgba(87,77,36,0.94)" : "rgba(46,31,71,0.94)";
    ctx.fillRect(202, 108, 240, 22); ctx.strokeStyle = ca === "sfoth" ? "#ff6b2e" : ca === "xmas" ? "#8cf5b8" : ca === "exe" ? "#ff4757" : ca === "backrooms" ? "#f2db6b" : "#b875eb"; ctx.lineWidth = 1.6; ctx.strokeRect(202, 108, 240, 22);
    ctx.fillStyle = "#fff5e0"; ctx.font = "bold 9px monospace";
    ctx.fillText(`АРЕНА: ${GG_ARENA_LABELS[gg.arenaMode || "rift"] || "РАЗЛОМ"}  [N]`, 322, 123);

    const on = gg.endless;
    ctx.fillStyle = on ? "rgba(26,97,122,0.94)" : "rgba(46,31,61,0.92)";
    ctx.fillRect(202, 134, 240, 22); ctx.strokeStyle = on ? "#6bf5ff" : "#9e6bad"; ctx.lineWidth = 1.6; ctx.strokeRect(202, 134, 240, 22);
    ctx.fillStyle = on ? "#c7ffff" : "#e0ccf5"; ctx.font = "bold 8px monospace";
    ctx.fillText(on ? "БЕСКОНЕЧНО: ВКЛ  [B]" : "БЕСКОНЕЧНО: ВЫКЛ (20 волн)  [B]", 322, 149);

    const hm = !!gg.hardMode;
    ctx.fillStyle = hm ? "rgba(117,20,36,0.96)" : "rgba(46,31,51,0.92)";
    ctx.fillRect(202, 160, 118, 22); ctx.strokeStyle = hm ? "#ff475c" : "#8f6b8f"; ctx.lineWidth = 1.6; ctx.strokeRect(202, 160, 118, 22);
    ctx.fillStyle = hm ? "#ffdbde" : "#d6c7e0"; ctx.font = "bold 7px monospace";
    ctx.fillText(hm ? "ХАРДМОД: ВКЛ [M]" : "ХАРДМОД [M]", 261, 174);
    const br = !!gg.bossRush;
    ctx.fillStyle = br ? "rgba(130,89,20,0.96)" : "rgba(38,31,46,0.92)";
    ctx.fillRect(324, 160, 118, 22); ctx.strokeStyle = br ? "#ffd147" : "#8a7554"; ctx.lineWidth = 1.6; ctx.strokeRect(324, 160, 118, 22);
    ctx.fillStyle = br ? "#fff2bf" : "#d9d1c2"; ctx.fillText(br ? "БОСС-РАШ: ВКЛ [U]" : "БОСС-РАШ [U]", 383, 174);

    const modCnt = gg.mods ? Object.values(gg.mods).filter(Boolean).length : 0;
    const achCnt = ggAchCount();
    const subBtn = (x, y, w, h, bg, bd, tx) => {
      ctx.fillStyle = bg; ctx.fillRect(x, y, w, h); ctx.strokeStyle = bd; ctx.lineWidth = 1.4; ctx.strokeRect(x, y, w, h);
      ctx.fillStyle = "#fff"; ctx.font = "bold 6.5px monospace"; ctx.fillText(tx, x + w / 2, y + 14);
    };
    // Keep the original settings and add the new mode as its own control.
    const tm = !!gg.timeMoney;
    subBtn(126, 188, 180, 22, tm ? "rgba(112,72,18,0.96)" : "rgba(38,31,56,0.94)", tm ? "#ffd147" : "#8073a6", tm ? "ВРЕМЯ ДЕНЬГИ: ВКЛ [Q]" : "ВРЕМЯ ДЕНЬГИ [Q]");
    const gkOn = !(gg.extStore && gg.extStore.settings && gg.extStore.settings.glory_kills === false);
    subBtn(314, 188, 128, 22, gkOn ? "rgba(65,28,55,0.94)" : "rgba(35,31,43,0.94)", gkOn ? "#ff8fb8" : "#73778c", gkOn ? "ГЛОРИКИЛЛЫ: ВКЛ [G]" : "ГЛОРИКИЛЛЫ [G]");
    subBtn(126, 214, 76, 22, modCnt > 0 ? "rgba(102,46,20,0.94)" : "rgba(38,31,56,0.94)", modCnt > 0 ? "#ffb840" : "#8073a6", modCnt > 0 ? `МОДЫ (${modCnt})` : "МОДЫ [C]");
    subBtn(206, 214, 76, 22, "rgba(23,51,71,0.94)", "#73d9ff", "БЕСТИАР. [X]");
    subBtn(286, 214, 76, 22, "rgba(74,56,23,0.94)", "#ffd147", `АЧИВ. ${achCnt}/${(window.GG_EXT && window.GG_EXT.ACHIEVEMENTS.length) || 66}`);
    subBtn(366, 214, 76, 22, "rgba(20,66,46,0.94)", "#75f0a6", "ПОЛИГОН [T]");

    const seedLabel = `СИД: ${gg.runSeed || ""}${gg.dailyChallenge ? ` • ДНЕВНОЙ ${gg.dailyDate}` : "  [K]"}  •  I: КОД  •  D: ДЕНЬ  •  L: ИСТОРИЯ`;
    ctx.fillStyle = "#b8e8ff"; ctx.font = "5px monospace"; ctx.textAlign = "center"; ctx.fillText(seedLabel, px + pw / 2, 242);
    const pulse = 0.5 + 0.5 * Math.sin(gg.t * 5.0);
    ctx.fillStyle = `rgba(${Math.round(41 + pulse * 20)},${Math.round(117 + pulse * 26)},66,0.98)`;
    ctx.fillRect(134, 248, 308, 32); ctx.strokeStyle = "#9effb8"; ctx.lineWidth = 2.2; ctx.strokeRect(134, 248, 308, 32);
    ctx.fillStyle = "#f2fff5"; ctx.font = "bold 11px monospace"; ctx.fillText(tm ? "▶ НАЧАТЬ ВРЕМЯ ДЕНЬГИ  [SPACE]" : "▶ НАЧАТЬ РАЗЛОМ  [SPACE]", 288, 269);

    if (gg.popups && gg.popups.length) {
      const lp = gg.popups[gg.popups.length - 1];
      ctx.fillStyle = lp.col || "#fff"; ctx.font = "bold 8px monospace"; ctx.fillText(lp.txt, px + pw / 2, py - 8);
    }
    ctx.fillStyle = "#bdc7e0"; ctx.font = "5px monospace";
    ctx.fillText(String(gg.saveNotice || "Q: Время Деньги • G: Глорикиллы • H/N/B/M/U • C/X/J/T").slice(0, 100), px + pw / 2, py + ph - 7);
  }

  // ===== SURVIVAL MODE IMPLEMENTATION =====
  function svHeroImg(skin, hk) {
    if (skin === "1x") return imgs[`gg_1x_${hk}`] || imgs["gg_1x_idle_0"];
    if (skin === "nut") return imgs[`gg_nut_${hk}`] || imgs["gg_nut_idle_0"];
    if (skin === "crow") return imgs[`gg_crow_${hk}`] || imgs["gg_crow_idle_0"];
    return imgs[`gg_hero_${hk}`] || imgs["gg_hero_idle_0"];
  }
  function svPickHeroes(prevA, prevB) {
    // Two distinct heroes per phase; repetition across phases allowed.
    const pool = SV_HEROES.slice();
    let a = prevA, b = prevB;
    for (let tries = 0; tries < 30; tries++) {
      a = pool[Math.floor(Math.random() * pool.length)];
      b = pool[Math.floor(Math.random() * pool.length)];
      if (a !== b) break;
    }
    return [a, b];
  }
  function svPickEnemyIds(count, prevIds) {
    const ids = [];
    const used = new Set(prevIds || []);
    while (ids.length < count) {
      const id = SV_ENEMY_POOL[Math.floor(Math.random() * SV_ENEMY_POOL.length)];
      if (!ids.includes(id)) ids.push(id);
    }
    return ids;
  }
  function svSpawnEnemy(sid, sx) {
    const sp = GUNSAW_SPECIES[sid];
    const mhp = Math.max(3, sp.hp + 1); // survival-tuned HP
    const en = makeGGEnemy(sid, sp, sx, GG_FLOOR_Y - 14, mhp, 1.0, false, false);
    en.sayCd = 2.0 + Math.random() * 2.0;
    sv.enemies.push(en);
    svSpawnRing(sx, GG_FLOOR_Y - 14, sp.color, 40, 180, 3);
    svSpawnParticles(sx, GG_FLOOR_Y - 14, 12, sp.color, 40, 150, 120, 0.4, 2.2);
    return en;
  }
  function svSpawnRing(x, y, col, maxR, spd, lw) { sv.rings.push({ x, y, r: 4, maxR, spd, lw, col }); }
  function svSpawnParticles(x, y, count, col, spdMin, spdMax, grav, lifeMax, sz) {
    for (let i = 0; i < count; i++) {
      const a = Math.random() * Math.PI * 2;
      const sp = spdMin + Math.random() * (spdMax - spdMin);
      sv.particles.push({ x, y, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp - 30, g: grav, life: lifeMax * (0.6 + Math.random() * 0.4), max: lifeMax, col, s: sz });
    }
  }
  function svSpawnMuzzle(x, y, col, rad) { sv.muzzles.push({ x, y, r: rad, life: 0.12, max: 0.12, col }); }
  function svPopup(x, y, txt, col) { sv.popups.push({ x, y, txt, col, life: 0.9, max: 0.9 }); }
  function svLeadDir(e, projSpd, hx, hy) {
    const dist = Math.hypot(hx - e.x, hy - (e.y - 4));
    const lt = Math.min(0.5, dist / Math.max(80, projSpd)) * 0.5;
    const tx = Math.min(GG_ARENA_W - 24, Math.max(24, hx));
    const ty = Math.min(GG_FLOOR_Y - 12, Math.max(42, hy));
    const dx = tx - e.x, dy = ty - (e.y - 4), ln = Math.hypot(dx, dy) || 1;
    return { x: dx / ln, y: dy / ln };
  }
  function svNearestHero(x, y, deadOk) {
    let best = null, bd = 99999;
    for (const h of sv.heroes) {
      if (h.hp <= 0 && !deadOk) continue;
      const d = Math.hypot(h.x - x, h.y - y);
      if (d < bd) { bd = d; best = h; }
    }
    return best;
  }
  function svNearestEnemy(x, y) {
    let best = null, bd = 99999;
    for (const e of sv.enemies) {
      if (e.dead) continue;
      const d = Math.hypot(e.x - x, e.y - y);
      if (d < bd) { bd = d; best = e; }
    }
    return best;
  }
  // Enemy attacks the nearest hero (reuses gauntlet projectile patterns)
  function svEnemyAttack(e) {
    const sid = e.id, sp = e.sp, d = e.dir;
    e.state = "attack"; e.stT = 0.42;
    e.atkCd = (sp.atkCd * (0.85 + Math.random() * 0.35));
    const target = svNearestHero(e.x, e.y);
    if (!target) return;
    const px = e.x + d * 14, py = e.y - 4;
    svSpawnMuzzle(px, py, sp.color, ["orange", "baron"].includes(sid) ? 16 : 11);
    svSpawnParticles(px, py, 4, "#ffe68c", 30, 95, 260, 0.28, 1.8);
    const ps = 1;
    const ld = svLeadDir(e, (sid === "albino" ? 255 : sid === "orange" ? 138 : sid === "velvet" ? 150 : 185) * ps, target.x, target.y);
    const addP = (vx, vy, r, col, kind, grav, dmg, life = 2.6) => {
      sv.projs.push({ x: px, y: py, vx: vx * ps, vy: vy * ps, r, col, kind, grav, src: sid, dmg, ref: false, life });
    };
    const rotVec = (v, a) => ({ x: v.x * Math.cos(a) - v.y * Math.sin(a), y: v.x * Math.sin(a) + v.y * Math.cos(a) });
    const atkMode = Math.floor(Math.random() * 3);
    if (atkMode === 0) {
      if (sid === "experiment") addP(ld.x * 185, ld.y * 185, 3.5, sp.color, "bullet", 0, 2);
      else if (sid === "albino") addP(ld.x * 265, ld.y * 265, 3.5, "#fff5d9", "bullet", 0, 3);
      else if (sid === "orange") { addP(d * 138, -30, 5, "#ffb85c", "heavy", 0, 3); addP(d * 138, 22, 5, "#ffb85c", "heavy", 0, 3); }
      else if (sid === "milky") { e.burst = 3; e.burstT = 0; }
      else if (sid === "leapy") { e.vy = -265; addP(d * 185, 48, 3.5, sp.color, "bullet", 0, 2); }
      else if (sid === "chompy") { addP(d * 132, -155, 5, "#8cc7ff", "bubble", 360, 3); e.vx = d * 125; }
      else if (sid === "roza") addP(d * 175, 0, 4.4, "#94f5ff", "frost", 0, 2);
      else if (sid === "voyager") {
        const vd = target.x >= e.x ? 1 : -1;
        sv.projs.push({ x: e.x, y: e.y - 4, vx: vd * 215, vy: 0, r: 4.4, col: "#eb5ce6", kind: "shadow", grav: 0, src: sid, dmg: 3, ref: false, life: 2.0 });
      } else if (sid === "baron") {
        [-52, 0, 52].forEach((vy0) => addP(d * 165, vy0, 4.6, vy0 ? "#ffcc47" : "#ff4d3d", "heavy", 0, 3));
      } else if (sid === "chik") {
        e.vy = -235;
        addP(d * 175, 14, 3.5, sp.color, "bullet", 0, 2);
        addP(d * 175, 58, 3.5, sp.color, "bullet", 0, 2);
      } else if (sid === "crystal") { e.tongueT = 0.48; }
      else if (sid === "velvet") addP(d * 150, -70, 6, "#f2f7ff", "web", 220, 2, 2.8);
      else if (sid === "icke") { e.vy = -260; e.vx = d * (e.rage ? 185 : 135); addP(d * 215, 0, 5, "#ff7357", "heavy", 0, 3, 1.9); }
      else if (sid === "shelly") addP(d * 125, -180, 5.6, "#bdff00", "acid", 420, 3, 1.35);
      else if (sid === "dune") { e.vy = -225; e.burst = 2; e.burstT = 0; }
    } else {
      playSfx("tick", ["orange", "baron", "shelly"].includes(sid) ? 0.78 : 1.18);
      if (sid === "experiment") {
        if (atkMode === 1) { e.vy = -165; e.vx = -d * 95; [-0.26, 0, 0.26].forEach((a) => { const v = rotVec(ld, a); addP(v.x * 165, v.y * 165, 3.6, sp.color, "bullet", 0, 2, 2.4); }); }
        else { e.vx = d * 145; e.vy = -140; addP(ld.x * 210, ld.y * 210, 3.8, sp.color, "bullet", 0, 2, 2.4); e.burst = 1; e.burstT = 0.14; }
      } else if (sid === "albino") {
        if (atkMode === 1) { addP(ld.x * 255, ld.y * 255, 3.5, "#fff5d9", "bullet", 0, 3); e.burst = 1; e.burstT = 0.12; }
        else { e.vy = -180; e.vx = -d * 120; addP(ld.x * 245, ld.y * 245 - 60, 4.2, "#fff5d9", "heavy", 140, 3, 2.8); }
      } else if (sid === "orange") {
        if (atkMode === 1) [-0.30, -0.10, 0.10, 0.30].forEach((a) => { const v = rotVec(ld, a); addP(v.x * 135, v.y * 135, 4.8, "#ffb85c", "heavy", 0, 3, 2.4); });
        else { e.vx = d * 140; svSpawnRing(e.x, e.y + 12, "#ffb85c", 44, 220, 3); [-1, 1].forEach((s) => sv.projs.push({ x: e.x, y: e.y + 8, vx: s * 168, vy: 0, r: 5.8, col: "#ffa640", kind: "heavy", grav: 0, src: sid, dmg: 3, ref: false, life: 2.3 })); }
      } else if (sid === "milky") {
        if (atkMode === 1) [-0.22, 0, 0.22].forEach((a) => { const v = rotVec(ld, a); addP(v.x * 205, v.y * 205, 3.6, "#dcf5ff", "bullet", 0, 2, 2.5); });
        else { e.vy = -155; e.vx = -d * 110; addP(ld.x * 165, -115, 4.5, "#bff2ff", "bubble", 260, 2, 2.6); e.burst = 1; e.burstT = 0.16; }
      } else if (sid === "leapy") {
        if (atkMode === 1) { e.vy = -345; [0.18, 0.55, 0.92].forEach((a) => addP(d * Math.cos(a) * 165, Math.sin(a) * 175, 3.8, sp.color, "bullet", 0, 2, 2.4)); }
        else { e.vx = d * 210; e.vy = -205; [-32, 32].forEach((vy0) => addP(d * 215, vy0, 3.8, sp.color, "bullet", 0, 2, 2.4)); }
      } else if (sid === "chompy") {
        if (atkMode === 1) [-45, -105, -165].forEach((vy0) => addP(d * 145, vy0, 4.8, "#8cc7ff", "bubble", 310, 2, 2.8));
        else { e.vx = d * 175; [-1, 1].forEach((s) => sv.projs.push({ x: e.x, y: e.y + 8, vx: s * 155, vy: -15, r: 5.2, col: "#85c7ff", kind: "heavy", grav: 0, src: sid, dmg: 2, ref: false, life: 2.3 })); }
      } else if (sid === "roza") {
        if (atkMode === 1) [-0.20, 0, 0.20].forEach((a) => { const v = rotVec(ld, a); addP(v.x * 175, v.y * 175, 4.2, "#94f5ff", "frost", 0, 2, 2.6); });
        else [-24, 24].forEach((ox) => sv.projs.push({ x: Math.min(GG_ARENA_W - 20, Math.max(20, target.x + ox)), y: 42, vx: 0, vy: 135, r: 5.0, col: "#b8faff", kind: "frost", grav: 0, src: sid, dmg: 2, ref: false, life: 2.6 }));
      } else if (sid === "baron") {
        if (atkMode === 1) { svSpawnRing(e.x, e.y + 12, "#f2473d", 56, 260, 4); [-1, 1].forEach((s) => sv.projs.push({ x: e.x, y: e.y + 6, vx: s * 185, vy: 0, r: 6.2, col: "#ff5242", kind: "heavy", grav: 0, src: sid, dmg: 3, ref: false, life: 2.6 })); }
        else [-0.28, -0.10, 0.10, 0.28].forEach((a) => { const v = rotVec(ld, a); addP(v.x * 195, v.y * 195 - 20, 4.6, "#ffc747", "heavy", 0, 3, 2.8); });
      } else if (sid === "velvet") {
        if (atkMode === 1) [-0.28, 0, 0.28].forEach((a) => { const v = rotVec(ld, a); addP(v.x * 152, v.y * 152, 4.8, "#f2f7ff", "web", 140, 2, 2.8); });
        else { e.vy = -235; e.vx = d * 165; sv.projs.push({ x: e.x, y: e.y, vx: 0, vy: 65, r: 6.4, col: "#f5ebff", kind: "web", grav: 180, src: sid, dmg: 2, ref: false, life: 2.6 }); }
      } else if (sid === "icke") {
        if (atkMode === 1) { e.vy = -215; e.vx = d * (e.rage ? 255 : 205); addP(d * 240, 0, 5.4, "#ff7357", "heavy", 0, 3, 1.9); }
        else { e.vy = -255; [-8, 6].forEach((oy) => sv.projs.push({ x: px, y: py + oy, vx: ld.x * 215, vy: ld.y * 215, r: 4.2, col: "#ff8f6b", kind: "bullet", grav: 0, src: sid, dmg: 2, ref: false, life: 2.2 })); }
      } else if (sid === "shelly") {
        if (atkMode === 1) { svSpawnRing(e.x, e.y, "#bdff00", 50, 220, 3.5); [[-1,0],[1,0],[-0.7,-0.7],[0.7,-0.7]].forEach(([vx,vy]) => sv.projs.push({ x: e.x, y: e.y, vx: vx * 165, vy: vy * 165, r: 5.0, col: "#bdff00", kind: "heavy", grav: 0, src: sid, dmg: 3, ref: false, life: 2.4 })); }
        else [0.75, 1.0, 1.25].forEach((sm0) => addP(d * 125 * sm0, -145, 5.0, "#bdff00", "acid", 360, 2, 2.8));
      } else if (sid === "dune") {
        if (atkMode === 1) { e.vx = d * 235; [-4, 5].forEach((oy) => sv.projs.push({ x: px, y: py + oy, vx: d * 205, vy: oy * 4, r: 4.2, col: sp.color, kind: "bullet", grav: 0, src: sid, dmg: 2, ref: false, life: 2.3 })); }
        else { e.vy = -235; e.vx = d * 145; [-0.25, 0, 0.25].forEach((a) => { const v = rotVec(ld, a); addP(v.x * 175, v.y * 175, 4.0, sp.color, "bullet", 0, 2, 2.2); }); }
      }
    }
  }
  function svHurtEnemy(e, dmg) {
    if (e.dead) return;
    const hpBefore = e.hp;
    e.hp -= dmg;
    e.flash = 0.22;
    if (e.sp.trait === "rage" && e.hp > 0) e.rage = true;
    if (e.hp > 0) e.hurtT = 0.28;
    sv.hitStop = Math.max(sv.hitStop, 0.032);
    sv.shake = Math.max(sv.shake, 3.5);
    if (e.hp <= 0) {
      e.dead = true; e.state = "death"; e.vy = -175;
      sv.combo += 1; sv.comboT = 4.2;
      sv.kills += 1; sv.score += 100 * (1 + sv.combo * 0.1);
      svSpawnParticles(e.x, e.y, 18, e.sp.color, 60, 220, 140, 0.6, 3.0);
      svSpawnRing(e.x, e.y, e.sp.color, 50, 240, 4);
      svPopup(e.x, e.y - 30, `+${Math.round(100 * (1 + sv.combo * 0.1))}`, "#ffe047");
      playSfx("stomp", 0.8);
      if (sv.combo >= 5) svPopup(e.x, e.y - 50, `КОМБО x${sv.combo}!`, "#ff618f");
    } else {
      svSpawnParticles(e.x, e.y, 6, "#ff475c", 40, 130, 160, 0.3, 2.0);
      playSfx("hurt", 0.7);
    }
  }
  function svHurtHero(h, dmg, srcX, srcId) {
    if (h.hp <= 0 || h.invuln > 0) return;
    h.heroHurtT = 0.36;
    h.hp = Math.max(0, h.hp - dmg);
    h.invuln = 0.72;
    sv.shake = Math.max(sv.shake, 5.4);
    sv.flashA = Math.max(sv.flashA, 0.13); sv.flashCol = "#e62436";
    h.vx = (h.x >= srcX ? 1 : -1) * 165;
    h.vy = -175;
    svSpawnParticles(h.x, h.y, 8, "#ff475c", 45, 160, 180, 0.34, 2.2);
    playSfx("hurt", 1.0);
    if (h.hp <= 0) {
      h.state = "ko";
      svPopup(h.x, h.y - 30, "НОКАУТ!", SV_HERO_COLORS[h.skin] || "#ff334d");
      playSfx("stomp", 0.7);
      svSpawnRing(h.x, h.y, SV_HERO_COLORS[h.skin] || "#ff334d", 60, 260, 4);
    }
  }
  // Hero basic ranged attack: single bullet at nearest enemy
  function svHeroBasicAttack(h) {
    if (h.atkCd > 0 || h.hp <= 0) return;
    const e = svNearestEnemy(h.x, h.y);
    if (!e) return;
    h.atkCd = 0.45;
    h.attackT = 0.2;
    const dx = e.x - h.x, dy = (e.y - 4) - h.y, ln = Math.hypot(dx, dy) || 1;
    const px = h.x + h.facing * 14, py = h.y - 4;
    svSpawnMuzzle(px, py, "#ffe68c", 11);
    svSpawnParticles(px, py, 4, "#ffe68c", 30, 95, 260, 0.24, 1.8);
    sv.projs.push({ x: px, y: py, vx: (dx / ln) * 320, vy: (dy / ln) * 320, r: 3.5, col: "#ffe68c", kind: "bullet", grav: 0, src: "hero", dmg: 2, ref: true, life: 2.0 });
    playSfx("tick", 1.0);
  }
  // Hero uses ENEMY ATTACK (signature survival feature) — barrage toward nearest enemy
  function svHeroEnemyAttack(h) {
    if (h.enemyAtkCd > 0 || h.hp <= 0) return;
    const e = svNearestEnemy(h.x, h.y);
    if (!e) return;
    h.enemyAtkCd = 2.2;
    h.attackT = 0.3;
    const sp = e.sp;
    const sid = e.id;
    const d = h.facing;
    const px = h.x + d * 14, py = h.y - 4;
    svSpawnMuzzle(px, py, sp.color, 16);
    svSpawnParticles(px, py, 8, "#ffe68c", 40, 130, 260, 0.3, 2.0);
    svSpawnRing(px, py, sp.color, 40, 220, 3);
    svPopup(h.x, h.y - 34, `АТАКА: ${sp.name.toUpperCase()}!`, sp.color);
    playSfx("sfx_1x_mass", 0.9);
    sv.shake = Math.max(sv.shake, 4);
    const ld = { x: (e.x - h.x), y: ((e.y - 4) - h.y) };
    const ln = Math.hypot(ld.x, ld.y) || 1;
    ld.x /= ln; ld.y /= ln;
    const addP = (vx, vy, r, col, kind, grav, dmg, life = 2.4) => {
      sv.projs.push({ x: px, y: py, vx, vy, r, col, kind, grav, src: "hero_enemy", dmg, ref: true, life });
    };
    // Fire a spread barrage using the enemy's signature pattern
    if (sid === "baron") {
      [-52, 0, 52].forEach((vy0) => addP(ld.x * 200, ld.y * 200 + vy0, 4.6, vy0 ? "#ffcc47" : "#ff4d3d", "heavy", 0, 3));
    } else if (sid === "orange") {
      [-0.30, -0.10, 0.10, 0.30].forEach((a) => { const cs = Math.cos(a), sn = Math.sin(a); addP((ld.x * cs - ld.y * sn) * 180, (ld.x * sn + ld.y * cs) * 180, 4.8, "#ffb85c", "heavy", 0, 3, 2.4); });
    } else if (sid === "milky") {
      [-0.22, 0, 0.22].forEach((a) => { const cs = Math.cos(a), sn = Math.sin(a); addP((ld.x * cs - ld.y * sn) * 220, (ld.x * sn + ld.y * cs) * 220, 3.6, "#dcf5ff", "bullet", 0, 2, 2.5); });
    } else if (sid === "shelly") {
      [[-1,0],[1,0],[-0.7,-0.7],[0.7,-0.7]].forEach(([vx,vy]) => addP(vx * 180, vy * 180, 5.0, "#bdff00", "heavy", 0, 3, 2.4));
    } else if (sid === "roza") {
      [-0.20, 0, 0.20].forEach((a) => { const cs = Math.cos(a), sn = Math.sin(a); addP((ld.x * cs - ld.y * sn) * 200, (ld.x * sn + ld.y * cs) * 200, 4.2, "#94f5ff", "frost", 0, 2, 2.6); });
    } else if (sid === "velvet") {
      [-0.28, 0, 0.28].forEach((a) => { const cs = Math.cos(a), sn = Math.sin(a); addP((ld.x * cs - ld.y * sn) * 170, (ld.x * sn + ld.y * cs) * 170, 4.8, "#f2f7ff", "web", 140, 2, 2.8); });
    } else if (sid === "dune") {
      [-0.25, 0, 0.25].forEach((a) => { const cs = Math.cos(a), sn = Math.sin(a); addP((ld.x * cs - ld.y * sn) * 200, (ld.x * sn + ld.y * cs) * 200, 4.0, sp.color, "bullet", 0, 2, 2.2); });
    } else if (sid === "albino") {
      addP(ld.x * 280, ld.y * 280, 3.5, "#fff5d9", "bullet", 0, 3);
    } else {
      // default: 3-round burst
      [-0.18, 0, 0.18].forEach((a) => { const cs = Math.cos(a), sn = Math.sin(a); addP((ld.x * cs - ld.y * sn) * 240, (ld.x * sn + ld.y * cs) * 240, 3.8, sp.color, "bullet", 0, 2, 2.4); });
    }
  }
  function svUpdateProjs(dt) {
    for (let i = sv.projs.length - 1; i >= 0; i--) {
      const p = sv.projs[i];
      p.life -= dt; p.vy += p.grav * dt; p.x += p.vx * dt; p.y += p.vy * dt;
      if (p.life <= 0 || p.x < -20 || p.x > GG_ARENA_W + 20 || p.y > GG_FLOOR_Y + 20) {
        if (p.kind === "frost" && !p.ref) { sv.icePatches = sv.icePatches || []; sv.icePatches.push({ x: Math.max(36, Math.min(GG_ARENA_W - 36, p.x)), w: 68, life: 5.5 }); }
        sv.projs.splice(i, 1); continue;
      }
      if (p.ref) {
        // hero projectile hits enemies
        let hit = false;
        for (const e of sv.enemies) {
          if (!e.dead && Math.hypot(p.x - e.x, p.y - e.y) < 18) { svHurtEnemy(e, p.dmg); hit = true; break; }
        }
        if (hit) sv.projs.splice(i, 1);
      } else {
        // enemy projectile hits heroes
        let hit = false;
        for (const h of sv.heroes) {
          if (h.hp <= 0) continue;
          if (Math.hypot(p.x - h.x, p.y - h.y) < p.r + 11) {
            svHurtHero(h, p.dmg, p.x, p.src);
            hit = true; break;
          }
        }
        if (hit) sv.projs.splice(i, 1);
      }
    }
  }
  function svUpdateBot(h, dt) {
    if (h.hp <= 0) { h.vx *= 0.8; return; }
    const e = svNearestEnemy(h.x, h.y);
    if (!e) { h.vx *= 0.7; return; }
    const dx = e.x - h.x;
    const dist = Math.abs(dx);
    h.facing = dx >= 0 ? 1 : -1;
    // Move toward enemy but keep some distance
    if (dist > 140) h.vx = h.facing * 120;
    else if (dist < 80) h.vx = -h.facing * 80;
    else h.vx = h.facing * 40;
    // Jump over projectiles sometimes
    if (h.onGround && Math.random() < dt * 0.8) h.vy = -380;
    // Attack: basic when close, enemy-attack occasionally
    h.atkCd -= dt; h.enemyAtkCd -= dt;
    if (h.enemyAtkCd <= 0 && dist < 320 && Math.random() < dt * 0.25) {
      svHeroEnemyAttack(h);
    } else if (h.atkCd <= 0 && dist < 360 && Math.random() < dt * 1.2) {
      svHeroBasicAttack(h);
    }
  }
  function svStartPhase(idx) {
    const ph = SV_PHASES[idx];
    sv.phaseIdx = idx;
    sv.phase = ph.tag;
    sv.phaseTimer = SV_PHASE_TIME;
    sv.enemies = [];
    sv.projs = [];
    // Pick fresh heroes for this phase (distinct, repetition across phases OK)
    const [a, b] = svPickHeroes(sv.heroes[0] ? sv.heroes[0].skin : null, sv.heroes[1] ? sv.heroes[1].skin : null);
    sv.heroes = [
      { skin: a, x: 220, y: GG_FLOOR_Y - 16, vx: 0, vy: 0, facing: 1, hp: 20, hpDisp: 20, onGround: true, jumpsLeft: 2, atkCd: 0, enemyAtkCd: 0, attackT: 0, heroHurtT: 0, invuln: 0, state: "idle", isPlayer: true, blockT: 0, frostT: 0, webT: 0 },
      { skin: b, x: GG_ARENA_W - 220, y: GG_FLOOR_Y - 16, vx: 0, vy: 0, facing: -1, hp: 20, hpDisp: 20, onGround: true, jumpsLeft: 2, atkCd: 0, enemyAtkCd: 0, attackT: 0, heroHurtT: 0, invuln: 0, state: "idle", isPlayer: false, blockT: 0, frostT: 0, webT: 0 },
    ];
    // Spawn enemies
    const ids = svPickEnemyIds(ph.enemies, sv.prevEnemyIds || []);
    sv.prevEnemyIds = ids;
    ids.forEach((id, i) => {
      const sx = Math.min(GG_ARENA_W - 80, Math.max(80, GG_ARENA_W / 2 + (i - (ph.enemies - 1) / 2) * 130));
      svSpawnEnemy(id, sx);
    });
    // Phase transition banner
    sv.bannerT = 2.0;
    sv.bannerTxt = `ФАЗА: ${ph.label}`;
    sv.bannerCol = "#ff618f";
    sv.shake = Math.max(sv.shake, 8);
    sv.flashA = Math.max(sv.flashA, 0.4); sv.flashCol = "#ff2947";
    playSfx("powerup", 1.0);
  }
  function enterSurvival() {
    stopWellDoneVideo();
    mode = "survival";
    showOverlay(null);
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    touchControls.classList.add("playing");
    sv = {
      phase: "2v3", phaseIdx: 0, phaseTimer: SV_PHASE_TIME,
      t: 0, hitStop: 0, shake: 0, flashA: 0, flashCol: "#ffffff",
      heroes: [], enemies: [], projs: [], particles: [], rings: [], popups: [], muzzles: [], speechBubbles: [],
      icePatches: [], embers: Array.from({ length: 50 }, () => ({ x: Math.random() * GG_ARENA_W, y: Math.random() * GG_FLOOR_Y, vy: -(9 + Math.random() * 19), vx: (Math.random() * 2 - 1) * 10, s: 1 + Math.random() * 1.5, a: 0.35 + Math.random() * 0.5, col: Math.random() < 0.5 ? "#ff528c" : "#ff9b42" })),
      combo: 0, comboT: 0, score: 0, kills: 0,
      bannerT: 0, bannerTxt: "", bannerCol: "#ff618f",
      camX: CAM_W / 2, camZoom: 1.0,
      prevEnemyIds: [],
      musicStarted: false,
      over: false, overT: 0, victory: false,
    };
    svStartPhase(0);
    // Music: single continuous track, does NOT restart between phases
    playBgm("survival");
    sv.musicStarted = true;
  }
  function svEndGame(victory) {
    sv.over = true;
    sv.victory = victory;
    sv.overT = 0;
    sv.bannerT = 3.0;
    sv.bannerTxt = victory ? "ВЫЖИЛИ! SURVIVED!" : "ПРОВАЛ — ПЕРЕБИТЫ";
    sv.bannerCol = victory ? "#3dff61" : "#ff2947";
    sv.shake = Math.max(sv.shake, 10);
    sv.flashA = Math.max(sv.flashA, 0.5); sv.flashCol = victory ? "#3dff61" : "#ff2947";
    playSfx(victory ? "powerup" : "hurt", 1.2);
  }
  function updateSurvival(rawDt) {
    if (!sv) return;
    let timeM = 1.0;
    const dt = rawDt * timeM;
    sv.t += dt;
    sv.flashA = Math.max(0, sv.flashA - rawDt * 2.2);
    sv.shake = Math.max(0, sv.shake - rawDt * 22);
    if (sv.hitStop > 0) { sv.hitStop -= dt; return; }
    if (sv.bannerT > 0) sv.bannerT -= rawDt;
    if (sv.comboT > 0) { sv.comboT -= dt; if (sv.comboT <= 0) sv.combo = 0; }
    // Ambient embers
    for (const em of sv.embers) {
      em.x += em.vx * dt + Math.sin(sv.t * 2.1 + em.y * 0.05) * 8 * dt;
      em.y += em.vy * dt;
      if (em.y < -4) { em.y = GG_FLOOR_Y + 4; em.x = Math.random() * GG_ARENA_W; }
    }
    // FX arrays
    for (let i = sv.particles.length - 1; i >= 0; i--) {
      const pt = sv.particles[i];
      pt.life -= dt; pt.vy += pt.g * dt; pt.x += pt.vx * dt; pt.y += pt.vy * dt;
      if (pt.life <= 0) sv.particles.splice(i, 1);
    }
    for (let i = sv.rings.length - 1; i >= 0; i--) {
      sv.rings[i].r += sv.rings[i].spd * dt;
      if (sv.rings[i].r >= sv.rings[i].max) sv.rings.splice(i, 1);
    }
    for (let i = sv.muzzles.length - 1; i >= 0; i--) {
      sv.muzzles[i].life -= dt;
      if (sv.muzzles[i].life <= 0) sv.muzzles.splice(i, 1);
    }
    for (let i = sv.popups.length - 1; i >= 0; i--) {
      sv.popups[i].life -= dt; sv.popups[i].y -= 12 * dt;
      if (sv.popups[i].life <= 0) sv.popups.splice(i, 1);
    }
    for (let i = sv.speechBubbles.length - 1; i >= 0; i--) {
      sv.speechBubbles[i].life -= dt; sv.speechBubbles[i].y -= 8 * dt;
      if (sv.speechBubbles[i].life <= 0) sv.speechBubbles.splice(i, 1);
    }
    if (sv.icePatches) sv.icePatches = sv.icePatches.filter((ip) => (ip.life -= dt) > 0);
    // Game over / victory flow
    if (sv.over) {
      sv.overT += dt;
      if (sv.overT >= 2.5) {
        if (sv.victory) { mode = "menu"; showOverlay("menu"); playBgm("menu"); }
        else { mode = "menu"; showOverlay("menu"); playBgm("menu"); }
        sv = null;
      }
      return;
    }
    // Phase timer
    sv.phaseTimer -= dt;
    if (sv.phaseTimer <= 0) {
      // Survived the full 1:37 — advance phase (or victory on last)
      if (sv.phaseIdx >= SV_PHASES.length - 1) {
        svEndGame(true);
        return;
      }
      svStartPhase(sv.phaseIdx + 1);
      return;
    }
    // Heroes
    for (let hi = 0; hi < sv.heroes.length; hi++) {
      const h = sv.heroes[hi];
      h.hpDisp += (h.hp - h.hpDisp) * Math.min(1, rawDt * 9);
      h.heroHurtT = Math.max(0, h.heroHurtT - dt);
      h.invuln = Math.max(0, h.invuln - dt);
      h.attackT = Math.max(0, h.attackT - dt);
      h.frostT = Math.max(0, h.frostT - dt);
      if (h.webT > 0) h.webT = Math.max(0, h.webT - dt);
      if (h.hp <= 0) { h.vx *= 0.85; h.vy += GG_GRAV * dt; h.y += h.vy * dt; if (h.y >= GG_FLOOR_Y - 16) { h.y = GG_FLOOR_Y - 16; h.vy = 0; } continue; }
      if (h.isPlayer) {
        // Player input
        const moveIn = ((keys.right ? 1 : 0) - (keys.left ? 1 : 0));
        const spMult = (h.frostT > 0 ? 0.68 : (h.webT > 0 ? 0.60 : 1.0));
        h.vx = moveIn * 150 * spMult;
        if (h.onGround) {
          h.vy += GG_GRAV * dt;
          h.y += h.vy * dt;
          if (jumpPressedThisFrame && h.jumpsLeft > 0) {
            h.vy = -380; h.onGround = false; h.jumpsLeft -= 1; playSfx("jump", 0.9);
          }
          if (h.y >= GG_FLOOR_Y - 16) { h.y = GG_FLOOR_Y - 16; h.vy = 0; h.onGround = true; }
        } else {
          h.vy += GG_GRAV * dt; h.y += h.vy * dt;
          if (h.y >= GG_FLOOR_Y - 16) { h.y = GG_FLOOR_Y - 16; h.vy = 0; h.onGround = true; h.jumpsLeft = 2; }
        }
        h.facing = moveIn !== 0 ? moveIn : h.facing;
        // Attacks
        if (svKeys.has("KeyF") || svKeys.has("KeyJ")) svHeroBasicAttack(h);
        if (svKeys.has("KeyE") || svKeys.has("KeyK")) svHeroEnemyAttack(h);
      } else {
        svUpdateBot(h, dt);
        // Bot physics
        h.vy += GG_GRAV * dt; h.y += h.vy * dt;
        if (h.y >= GG_FLOOR_Y - 16) { h.y = GG_FLOOR_Y - 16; h.vy = 0; h.onGround = true; h.jumpsLeft = 2; }
        else h.onGround = false;
      }
      h.x = Math.max(24, Math.min(GG_ARENA_W - 24, h.x + h.vx * dt));
      // State for sprite
      if (h.hp <= 0) h.state = "ko";
      else if (h.heroHurtT > 0) h.state = "hurt";
      else if (!h.onGround) h.state = "jump";
      else if (h.attackT > 0) h.state = "idle";
      else h.state = Math.floor(sv.t * 4) % 2 === 0 ? "idle" : "idle_1";
    }
    // Enemies AI
    for (const e of sv.enemies) {
      if (e.dead) {
        e.deadT = (e.deadT || 0) + dt;
        e.vy += GG_GRAV * dt; e.y += e.vy * dt;
        if (e.y >= GG_FLOOR_Y - 14) { e.y = GG_FLOOR_Y - 14; e.vy = 0; }
        continue;
      }
      e.aliveT += dt;
      e.hurtT = Math.max(0, e.hurtT - dt);
      e.flash = Math.max(0, e.flash - dt);
      e.sayCd = Math.max(0, e.sayCd - dt);
      e.stT = Math.max(0, e.stT - dt);
      e.atkCd = Math.max(0, e.atkCd - dt);
      e.tongueT = Math.max(0, e.tongueT - dt);
      e.burstT = Math.max(0, e.burstT - dt);
      if (e.burst > 0 && e.burstT <= 0) {
        e.burst -= 1; e.burstT = 0.12;
        const target = svNearestHero(e.x, e.y);
        if (target) {
          const dx = target.x - e.x, dy = (target.y - 4) - e.y, ln = Math.hypot(dx, dy) || 1;
          sv.projs.push({ x: e.x + e.dir * 14, y: e.y - 4, vx: (dx / ln) * 200, vy: (dy / ln) * 200, r: 3.5, col: e.sp.color, kind: "bullet", grav: 0, src: e.id, dmg: 2, ref: false, life: 2.0 });
        }
      }
      const target = svNearestHero(e.x, e.y);
      if (!target) { e.vx *= 0.8; continue; }
      const dx = target.x - e.x;
      e.dir = dx >= 0 ? 1 : -1;
      const dist = Math.abs(dx);
      const spd = e.sp.chase * e.spdMult * (e.rage ? 1.3 : 1.0);
      if (dist > e.sp.atkRange) {
        e.vx = e.dir * spd;
      } else {
        e.vx *= 0.6;
        if (e.atkCd <= 0 && e.stT <= 0) svEnemyAttack(e);
      }
      // regen traits
      if (e.sp.trait === "regen" && e.hp < e.maxHp && Math.random() < dt * 0.3) e.hp = Math.min(e.maxHp, e.hp + 1);
      // rage on low hp
      if (e.sp.trait === "rage" && e.hp < e.maxHp * 0.4 && !e.rage) e.rage = true;
      // physics
      e.vy += GG_GRAV * dt; e.y += e.vy * dt;
      if (e.y >= GG_FLOOR_Y - 14) { e.y = GG_FLOOR_Y - 14; e.vy = 0; e.grounded = true; }
      else e.grounded = false;
      e.x = Math.max(30, Math.min(GG_ARENA_W - 30, e.x + e.vx * dt));
    }
    // Remove fully-dead enemies after fade
    for (let i = sv.enemies.length - 1; i >= 0; i--) {
      if (sv.enemies[i].dead && (sv.enemies[i].deadT || 0) > 1.5) sv.enemies.splice(i, 1);
    }
    // Projectiles
    svUpdateProjs(dt);
    // Phase transition: all enemies dead → advance (abrupt switch)
    const liveEnemies = sv.enemies.filter((e) => !e.dead);
    if (liveEnemies.length === 0 && !sv.over) {
      if (sv.phaseIdx >= SV_PHASES.length - 1) {
        svEndGame(true);
      } else {
        svStartPhase(sv.phaseIdx + 1);
      }
      return;
    }
    // All heroes dead → defeat
    if (sv.heroes.every((h) => h.hp <= 0)) {
      svEndGame(false);
      return;
    }
    // Camera
    const focusX = (sv.heroes[0].x + (sv.heroes[1] ? sv.heroes[1].x : sv.heroes[0].x)) / 2;
    sv.camX = (sv.camX || CAM_W / 2) + (Math.max(CAM_W / 2, Math.min(GG_ARENA_W - CAM_W / 2, focusX)) - (sv.camX || CAM_W / 2)) * Math.min(1, dt * 5);
    const liveCnt = sv.enemies.filter((e) => !e.dead).length;
    sv.camZoom = 1.0 + (liveCnt >= 3 ? -0.04 : 0) + (sv.shake > 0 ? 0.02 : 0);
  }
  function handleSurvivalKey(code) {
    if (!sv) return;
    if (code === "Escape") {
      resetBgmForMenu();
      playSfx("click", 0.9);
      mode = "menu"; showOverlay("menu"); playBgm("menu"); sv = null;
      return;
    }
    if (sv.over) {
      if (code === "Space" || code === "Enter" || code === "Escape") {
        mode = "menu"; showOverlay("menu"); playBgm("menu"); sv = null;
      }
      return;
    }
  }
  function resetBgmForMenu() {
    stopBgm();
  }
  function renderSurvival() {
    if (!sv) return;
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.imageSmoothingEnabled = false;
    ctx.save();
    ctx.scale(ZOOM, ZOOM);
    // Camera transform
    const cx = Math.round(sv.camX || CAM_W / 2);
    const shakeX = sv.shake > 0 ? (Math.random() - 0.5) * sv.shake * 2 : 0;
    const shakeY = sv.shake > 0 ? (Math.random() - 0.5) * sv.shake * 2 : 0;
    ctx.translate(-cx + shakeX, -CAM_H / 2 + shakeY);
    // Background
    ctx.fillStyle = "#0a060c";
    ctx.fillRect(cx - CAM_W / 2, -20, CAM_W, CAM_H + 40);
    // Arena floor
    ctx.fillStyle = "#1a1018";
    ctx.fillRect(cx - CAM_W / 2, GG_FLOOR_Y, CAM_W, CAM_H);
    ctx.fillStyle = "#2a1820";
    ctx.fillRect(cx - CAM_W / 2, GG_FLOOR_Y, CAM_W, 4);
    // Platforms
    for (const pl of GG_PLATS) {
      ctx.fillStyle = "#241420";
      ctx.fillRect(pl.x, pl.y, pl.w, 8);
      ctx.fillStyle = "#3a2030";
      ctx.fillRect(pl.x, pl.y, pl.w, 2);
    }
    // Embers
    for (const em of sv.embers) {
      ctx.globalAlpha = em.a * Math.min(1, (em.y + 4) / GG_FLOOR_Y);
      ctx.fillStyle = em.col;
      ctx.fillRect(em.x - em.s / 2, em.y, em.s, em.s);
    }
    ctx.globalAlpha = 1;
    // Ice patches
    if (sv.icePatches) for (const ip of sv.icePatches) {
      ctx.fillStyle = "rgba(120,220,255,0.15)";
      ctx.fillRect(ip.x - ip.w / 2, GG_FLOOR_Y - 2, ip.w, 4);
    }
    // Speech bubbles (enemies)
    for (const sb of sv.speechBubbles) {
      ctx.fillStyle = "rgba(0,0,0,0.6)";
      ctx.fillRect(sb.x - 44, sb.y - 8, 88, 14);
      ctx.fillStyle = sb.col || "#fff";
      ctx.font = "8px monospace"; ctx.textAlign = "center";
      ctx.fillText(sb.txt, sb.x, sb.y + 2);
      ctx.textAlign = "left";
    }
    // Enemies
    for (const e of sv.enemies) {
      const sp = e.sp;
      let st = "idle";
      if (e.dead) st = "death";
      else if (e.hurtT > 0) st = "hurt_0";
      else if (e.state === "attack") st = "attack";
      else if (!e.grounded) st = "jump_0";
      else st = Math.floor(sv.t * 6 + e.x) % 2 === 0 ? "idle" : "idle_1";
      const im = imgs[`gunsaw_${e.id}_${st}`] || imgs[`gunsaw_${e.id}`] || imgs.gunsaw_experiment;
      if (im) {
        const flip = e.dir < 0;
        const drawX = e.x - (im.width / 2);
        const drawY = e.y - im.height;
        ctx.save();
        if (e.flash > 0) ctx.filter = "brightness(2)";
        if (flip) { ctx.translate(drawX + im.width, drawY); ctx.scale(-1, 1); ctx.drawImage(im, 0, 0); }
        else ctx.drawImage(im, drawX, drawY);
        ctx.filter = "none";
        ctx.restore();
      }
      // HP bar
      if (!e.dead && e.hp < e.maxHp) {
        const bw = 30;
        ctx.fillStyle = "rgba(0,0,0,0.6)";
        ctx.fillRect(e.x - bw / 2, e.y - 38, bw, 4);
        ctx.fillStyle = sp.color;
        ctx.fillRect(e.x - bw / 2, e.y - 38, bw * (e.hp / e.maxHp), 4);
      }
    }
    // Heroes
    for (let hi = 0; hi < sv.heroes.length; hi++) {
      const h = sv.heroes[hi];
      let hk = "idle_0";
      if (h.state === "ko") hk = "ko";
      else if (h.state === "hurt") hk = "hurt";
      else if (h.state === "jump") hk = "jump_0";
      else hk = h.state === "idle_1" ? "idle_1" : "idle_0";
      const im = svHeroImg(h.skin, hk);
      if (im) {
        const drawX = h.x - im.width / 2;
        const drawY = h.y - im.height;
        ctx.save();
        if (h.heroHurtT > 0 && Math.floor(sv.t * 24) % 2 === 0) ctx.filter = "brightness(1.3)";
        if (h.facing < 0) { ctx.translate(drawX + im.width, drawY); ctx.scale(-1, 1); ctx.drawImage(im, 0, 0); }
        else ctx.drawImage(im, drawX, drawY);
        ctx.filter = "none";
        ctx.restore();
      }
      // Hero HP bar + label
      const bw = 50;
      const col = SV_HERO_COLORS[h.skin] || "#73d9ff";
      ctx.fillStyle = "rgba(0,0,0,0.7)";
      ctx.fillRect(h.x - bw / 2, h.y - 46, bw, 6);
      ctx.fillStyle = col;
      ctx.fillRect(h.x - bw / 2, h.y - 46, bw * (h.hp / 20), 6);
      ctx.strokeStyle = "#fff"; ctx.lineWidth = 1;
      ctx.strokeRect(h.x - bw / 2, h.y - 46, bw, 6);
      ctx.fillStyle = col; ctx.font = "bold 7px monospace"; ctx.textAlign = "center";
      ctx.fillText(`${SV_HERO_NAMES[h.skin]} ${h.hp}/20`, h.x, h.y - 50);
      ctx.textAlign = "left";
      // Player marker
      if (h.isPlayer && h.hp > 0) {
        ctx.fillStyle = "#ffe047";
        ctx.font = "bold 8px monospace"; ctx.textAlign = "center";
        ctx.fillText("ТЫ", h.x, h.y - 58);
        ctx.textAlign = "left";
      }
    }
    // Projectiles
    for (const p of sv.projs) {
      ctx.fillStyle = p.col;
      ctx.beginPath();
      ctx.arc(p.x, p.y, p.r, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillStyle = "rgba(255,255,255,0.5)";
      ctx.beginPath();
      ctx.arc(p.x, p.y, p.r * 0.4, 0, Math.PI * 2);
      ctx.fill();
    }
    // Rings
    for (const r of sv.rings) {
      ctx.strokeStyle = r.col; ctx.lineWidth = r.lw;
      ctx.beginPath(); ctx.arc(r.x, r.y, r.r, 0, Math.PI * 2); ctx.stroke();
    }
    // Muzzles
    for (const m of sv.muzzles) {
      const a = m.life / m.max;
      ctx.globalAlpha = a;
      ctx.fillStyle = m.col;
      ctx.beginPath(); ctx.arc(m.x, m.y, m.r * (1 + (1 - a) * 0.8), 0, Math.PI * 2); ctx.fill();
      ctx.globalAlpha = 1;
    }
    // Particles
    for (const pt of sv.particles) {
      ctx.globalAlpha = Math.min(1, pt.life / pt.max);
      ctx.fillStyle = pt.col;
      ctx.fillRect(pt.x - pt.s / 2, pt.y - pt.s / 2, pt.s, pt.s);
    }
    ctx.globalAlpha = 1;
    // Popups
    for (const pp of sv.popups) {
      ctx.globalAlpha = Math.min(1, pp.life / pp.max);
      ctx.fillStyle = pp.col; ctx.font = "bold 10px monospace"; ctx.textAlign = "center";
      ctx.fillText(pp.txt, pp.x, pp.y);
      ctx.textAlign = "left";
    }
    ctx.globalAlpha = 1;
    ctx.restore();
    // HUD overlay (screen space)
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    // Phase timer (top center)
    const tm = Math.max(0, sv.phaseTimer);
    const m = Math.floor(tm / 60), s = Math.floor(tm % 60);
    const timerStr = `${m}:${s.toString().padStart(2, "0")}`;
    ctx.fillStyle = "rgba(0,0,0,0.6)";
    ctx.fillRect(VIEW_W / 2 - 90, 12, 180, 34);
    ctx.strokeStyle = sv.phaseTimer < 15 ? "#ff2947" : "#ff618f"; ctx.lineWidth = 2;
    ctx.strokeRect(VIEW_W / 2 - 90, 12, 180, 34);
    ctx.fillStyle = sv.phaseTimer < 15 ? "#ff4d5e" : "#ffe073";
    ctx.font = "bold 22px monospace"; ctx.textAlign = "center";
    ctx.fillText(`${sv.phase}  ${timerStr}`, VIEW_W / 2, 36);
    ctx.textAlign = "left";
    // Phase segment indicators
    for (let i = 0; i < SV_PHASES.length; i++) {
      const x = VIEW_W / 2 - 36 + i * 36;
      ctx.fillStyle = i === sv.phaseIdx ? "#ff618f" : (i < sv.phaseIdx ? "#3dff61" : "rgba(255,255,255,0.2)");
      ctx.fillRect(x, 52, 24, 4);
    }
    // Score / combo
    ctx.fillStyle = "#ffe073"; ctx.font = "bold 12px monospace";
    ctx.fillText(`ОЧКИ: ${Math.round(sv.score)}`, 16, 28);
    if (sv.combo >= 2) {
      ctx.fillStyle = "#ff618f";
      ctx.fillText(`КОМБО x${sv.combo}`, 16, 44);
    }
    ctx.fillStyle = "#bdc7e0"; ctx.font = "8px monospace";
    ctx.fillText("A/D: передвижение • Space: прыжок • F/J: выстрел • E/K: атака врага • Esc: выход", 16, VIEW_H - 16);
    // Phase banner
    if (sv.bannerT > 0) {
      const a = Math.min(1, sv.bannerT / 0.5);
      ctx.globalAlpha = a;
      ctx.fillStyle = "rgba(0,0,0,0.5)";
      ctx.fillRect(0, VIEW_H / 2 - 40, VIEW_W, 80);
      ctx.fillStyle = sv.bannerCol;
      ctx.font = "bold 32px monospace"; ctx.textAlign = "center";
      ctx.fillText(sv.bannerTxt, VIEW_W / 2, VIEW_H / 2 + 10);
      ctx.textAlign = "left";
      ctx.globalAlpha = 1;
    }
    // Game over / victory screen
    if (sv.over) {
      ctx.fillStyle = "rgba(0,0,0,0.7)";
      ctx.fillRect(0, 0, VIEW_W, VIEW_H);
      ctx.fillStyle = sv.victory ? "#3dff61" : "#ff2947";
      ctx.font = "bold 36px monospace"; ctx.textAlign = "center";
      ctx.fillText(sv.victory ? "ВЫЖИВАНИЕ ЗАВЕРШЕНО" : "ТЫ ПРОИГРАЛ", VIEW_W / 2, VIEW_H / 2 - 10);
      ctx.fillStyle = "#ffe073"; ctx.font = "bold 18px monospace";
      ctx.fillText(`ОЧКИ: ${Math.round(sv.score)}  •  УБИЙСТВА: ${sv.kills}`, VIEW_W / 2, VIEW_H / 2 + 20);
      ctx.fillStyle = "#bdc7e0"; ctx.font = "12px monospace";
      ctx.fillText("Нажмите Space, чтобы вернуться в меню", VIEW_W / 2, VIEW_H / 2 + 50);
      ctx.textAlign = "left";
    }
    // Flash
    if (sv.flashA > 0) {
      ctx.globalAlpha = sv.flashA;
      ctx.fillStyle = sv.flashCol;
      ctx.fillRect(0, 0, VIEW_W, VIEW_H);
      ctx.globalAlpha = 1;
    }
  }

  function renderGunsawGauntlet() {
    if (!gg) return;
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.imageSmoothingEnabled = false;
    ctx.save();
    ctx.scale(ZOOM, ZOOM);
    const shM = gg.phase === "last_stand" ? (gg.flashA > 0.25 ? 0.08 : 0.0) : 1.0;
    const sx = (Math.random() * 2 - 1) * gg.shake * shM, sy = (Math.random() * 2 - 1) * gg.shake * shM;
    // Save unzoomed world frame so HUD/vignette always sit cleanly on screen!
    ctx.save();
    const pz = gg.paused ? (gg.photoZoom || 1.0) : 1.0;
    const ppx = gg.paused ? (gg.photoPanX || 0) : 0;
    const ppy = gg.paused ? (gg.photoPanY || 0) : 0;
    ctx.translate(CAM_W / 2 + sx, CAM_H / 2 + sy);
    ctx.scale((gg.camZoom || 1.0) * pz, (gg.camZoom || 1.0) * pz);
    ctx.translate(-((gg.camFocusX || CAM_W / 2) + ppx), -((gg.camFocusY || CAM_H / 2) + ppy));

    // Overhauled Multi-Layer Thematic Arena (960px wide!) + Live Music-Reactive Visuals!
    const hpRatio = Math.max(0, Math.min(1, gg.hpDisp / ggMaxHp()));
    const danger = gg.phase === "fight" ? Math.max(0, Math.min(1, (0.92 - hpRatio) / 0.92)) : 0;
    if (danger > 0.02) ctx.filter = `saturate(${Math.round((1 - danger * 0.78) * 100)}%)`;
    else ctx.filter = "none";

    const drawGGParallax = (imgKey, scrollPx, bottomY, scaleY, alpha) => {
      const im = imgs[imgKey];
      if (!im || !im.width) return;
      const tw = im.width * scaleY, th = im.height * scaleY;
      if (tw <= 1) return;
      let ox = ((scrollPx % tw) + tw) % tw - tw - 180;
      ctx.save();
      ctx.globalAlpha = alpha;
      while (ox < GG_ARENA_W + 220) {
        ctx.drawImage(im, ox, bottomY - th, tw + 1, th);
        ox += tw;
      }
      ctx.restore();
    };

    const arena = gg.curArena || "rift";
    if (arena === "xmas") {
      // Sega Genesis Ice-Cap Festive Twilight Sky + parallax pixel layers!
      const camShift = (gg.camX || CAM_W / 2) - GG_ARENA_W * 0.5;
      ctx.fillStyle = "#080d2e"; ctx.fillRect(-320, -200, GG_ARENA_W + 640, CAM_H + 400);
      drawGGParallax("gg_xmas_bg_far", -camShift * 0.12 - gg.t * 2.0, GG_FLOOR_Y - 12, 1.75, 1.0);
      drawGGParallax("gg_xmas_bg_mid", -camShift * 0.28 - gg.t * 3.8, GG_FLOOR_Y + 2, 1.15, 1.0);
      ctx.fillStyle = `rgba(61,245,184,${0.04 + gg.beatPulse * 0.08})`; ctx.fillRect(-320, 0, GG_ARENA_W + 640, 86);
      const gtx = GG_ARENA_W / 2;
      const tImg = imgs["gg_xmas_tree"];
      if (tImg && tImg.naturalWidth) {
        const tw = tImg.width * 1.38, th = tImg.height * 1.38;
        ctx.drawImage(tImg, Math.round(gtx - tw * 0.5), Math.round(GG_FLOOR_Y - th), Math.round(tw), Math.round(th));
        ctx.fillStyle = `rgba(255,230,71,${0.28 + gg.beatPulse * 0.20})`;
        ctx.beginPath(); ctx.arc(gtx, GG_FLOOR_Y - th + 19, 14 + gg.beatPulse * 7, 0, Math.PI * 2); ctx.fill();
      }
      const ccImg = imgs["gg_xmas_pillar"];
      if (ccImg && ccImg.naturalWidth) {
        [18, 918].forEach((ccx) => {
          for (let cy0 = 42; cy0 < GG_FLOOR_Y; cy0 += 64) {
            const ch0 = Math.min(64, GG_FLOOR_Y - cy0);
            ctx.drawImage(ccImg, 0, 0, 24, ch0, ccx, cy0, 24, ch0);
          }
        });
      }
      for (let gi = 0; gi < GG_ARENA_W; gi += 160) {
        let pxP = gi, pyP = 46;
        for (let stp = 1; stp <= 8; stp++) {
          const u = stp / 8, cx0 = gi + u * 160, cy0 = 46 + Math.sin(u * Math.PI) * 26;
          ctx.strokeStyle = "#1a2e24"; ctx.lineWidth = 1.8; ctx.beginPath(); ctx.moveTo(pxP, pyP); ctx.lineTo(cx0, cy0); ctx.stroke();
          const lc = ["#ff4d47", "#ffe04d", "#52f5a6", "#61d1ff"][(stp + gi / 160 + Math.floor(gg.t * 2)) % 4];
          ctx.fillStyle = lc + "52"; ctx.beginPath(); ctx.arc(cx0, cy0, 3.5, 0, Math.PI * 2); ctx.fill();
          ctx.fillStyle = lc; ctx.beginPath(); ctx.arc(cx0, cy0, 1.9, 0, Math.PI * 2); ctx.fill();
          pxP = cx0; pyP = cy0;
        }
      }
      const xfImg = imgs["gg_xmas_floor"];
      if (xfImg && xfImg.naturalWidth) { for (let fx = -256; fx < GG_ARENA_W + 256; fx += 64) ctx.drawImage(xfImg, fx, GG_FLOOR_Y, 64, 64); }
      else { ctx.fillStyle = "#29385c"; ctx.fillRect(-320, GG_FLOOR_Y, GG_ARENA_W + 640, CAM_H - GG_FLOOR_Y + 200); }
      ctx.fillStyle = "#0f1f3d"; ctx.fillRect(-320, GG_FLOOR_Y + 64, GG_ARENA_W + 640, 200);
      const xpImg = imgs["gg_xmas_plat"];
      for (const pl of GG_PLATS) {
        ctx.fillStyle = "rgba(10,20,46,0.62)"; ctx.fillRect(pl.x, pl.y + 4, pl.w, pl.h);
        if (xpImg && xpImg.naturalWidth) {
          for (let px0 = pl.x; px0 < pl.x + pl.w; px0 += 32) {
            const pw = Math.min(32, pl.x + pl.w - px0);
            ctx.drawImage(xpImg, 0, 0, pw, 14, px0, pl.y - 2, pw, 14);
          }
        } else { ctx.fillStyle = "#6b4224"; ctx.fillRect(pl.x, pl.y, pl.w, pl.h); }
      }
      if (gg.snowFlakes) {
        ctx.fillStyle = "rgba(245,252,255,0.85)";
        for (const sf of gg.snowFlakes) ctx.fillRect(sf.x, sf.y, sf.s, sf.s);
      }
    } else if (arena === "exe") {
      // Sega Genesis corrupted Sonic.exe bleeding crimson sky + parallax ruins!
      const camShift = (gg.camX || CAM_W / 2) - GG_ARENA_W * 0.5;
      ctx.fillStyle = "#080005"; ctx.fillRect(-320, -200, GG_ARENA_W + 640, CAM_H + 400);
      drawGGParallax("gg_exe_bg_far", -camShift * 0.12 - gg.t * 2.0, GG_FLOOR_Y - 12, 1.75, 1.0);
      ctx.fillStyle = `rgba(191,5,15,${0.22 + gg.beatPulse * 0.14})`; ctx.beginPath(); ctx.arc(GG_ARENA_W / 2, 92, 84 + gg.musicBass * 24 + gg.beatPulse * 12, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = "rgba(245,20,31,0.52)"; ctx.beginPath(); ctx.arc(GG_ARENA_W / 2, 92, 52 + Math.sin(gg.t * 2.2) * 3, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = "#0d0005"; ctx.beginPath(); ctx.arc(GG_ARENA_W / 2, 92, 38, 0, Math.PI * 2); ctx.fill();
      drawGGParallax("gg_exe_bg_mid", -camShift * 0.28 - gg.t * 3.4, GG_FLOOR_Y + 2, 1.25, 1.0);
      ctx.fillStyle = `rgba(255,20,36,${0.08 + gg.beatPulse * 0.10})`;
      for (let si = 0; si < 6; si++) ctx.fillRect(-120, (si * 51 + gg.t * (48 + si * 14)) % GG_FLOOR_Y, GG_ARENA_W + 240, 1.2);
      // 11 Sega Genesis EXE eyeball flowers — pupils track hero (gg.px, gg.py) LIVE!
      const fhOpen = imgs["gg_exe_flower_head"], fhShut = imgs["gg_exe_flower_closed"];
      if (gg.exeFlowers) {
        for (const ef of gg.exeFlowers) {
          const sway = Math.sin(gg.t * 1.9 + ef.ph) * 4.5;
          const hx = ef.x + sway, hy = GG_FLOOR_Y - ef.h;
          ctx.strokeStyle = "#1a2e14"; ctx.lineWidth = 3.8; ctx.beginPath(); ctx.moveTo(ef.x, GG_FLOOR_Y); ctx.lineTo(hx, hy); ctx.stroke();
          ctx.strokeStyle = "rgba(140,15,26,0.65)"; ctx.lineWidth = 1.4; ctx.beginPath(); ctx.moveTo(ef.x, GG_FLOOR_Y); ctx.lineTo(hx, hy); ctx.stroke();
          const isBlink = ef.blinkT > 0;
          const fim = isBlink ? fhShut : fhOpen;
          if (fim && fim.naturalWidth) {
            drawGGSpr(fim, hx, hy, false, Math.max(0.85, ef.r / 6.2), 1.0);
          } else {
            ctx.fillStyle = isBlink ? "#2e050a" : "#ebdbd6"; ctx.beginPath(); ctx.arc(hx, hy, ef.r, 0, Math.PI * 2); ctx.fill();
          }
          if (!isBlink) {
            const lx = gg.px - hx, ly = gg.py - hy, dl = Math.hypot(lx, ly) || 1;
            const off = Math.min(ef.r * 0.40, dl * 0.06);
            const ox = hx + (lx / dl) * off, oy = hy + (ly / dl) * off;
            ctx.fillStyle = "#0d0005"; ctx.beginPath(); ctx.arc(ox, oy, ef.r * 0.42, 0, Math.PI * 2); ctx.fill();
            ctx.fillStyle = "#ff141f"; ctx.beginPath(); ctx.arc(ox, oy, ef.r * 0.22, 0, Math.PI * 2); ctx.fill();
            ctx.fillStyle = "#ffe0e0"; ctx.beginPath(); ctx.arc(ox - 1.4, oy - 1.4, Math.max(1, ef.r * 0.10), 0, Math.PI * 2); ctx.fill();
          }
        }
      }
      const efImg = imgs["gg_exe_floor"];
      if (efImg && efImg.naturalWidth) { for (let fx = -256; fx < GG_ARENA_W + 256; fx += 64) ctx.drawImage(efImg, fx, GG_FLOOR_Y - 2, 64, 64); }
      else { ctx.fillStyle = "#140508"; ctx.fillRect(-320, GG_FLOOR_Y, GG_ARENA_W + 640, CAM_H - GG_FLOOR_Y + 200); }
      ctx.fillStyle = "#0f0305"; ctx.fillRect(-320, GG_FLOOR_Y + 62, GG_ARENA_W + 640, 200);
      const epImg = imgs["gg_exe_plat"];
      for (const pl of GG_PLATS) {
        ctx.fillStyle = "rgba(8,0,3,0.72)"; ctx.fillRect(pl.x, pl.y + 4, pl.w, pl.h);
        if (epImg && epImg.naturalWidth) {
          for (let px0 = pl.x; px0 < pl.x + pl.w; px0 += 32) {
            const pw = Math.min(32, pl.x + pl.w - px0);
            ctx.drawImage(epImg, 0, 0, pw, 14, px0, pl.y, pw, 14);
          }
        } else { ctx.fillStyle = "#290a0f"; ctx.fillRect(pl.x, pl.y, pl.w, pl.h); }
        ctx.fillStyle = "rgba(219,10,26,0.78)";
        for (let dx = pl.x + 10; dx < pl.x + pl.w - 8; dx += 22) ctx.fillRect(dx, pl.y + pl.h + 1, 2, 3 + ((gg.t * 14 + dx) % 6));
      }
    } else if (arena === "backrooms") {
      // Sega Genesis 16-bit Liminal Level 0: tiled mono-yellow wallpaper, acoustic ceiling & carpet!
      ctx.fillStyle = "#c2b05c"; ctx.fillRect(-320, -200, GG_ARENA_W + 640, CAM_H + 400);
      const bwImg = imgs["gg_br_wall"];
      if (bwImg && bwImg.naturalWidth) {
        for (let wy0 = 34; wy0 < GG_FLOOR_Y; wy0 += 64) {
          const wh0 = Math.min(64, GG_FLOOR_Y - wy0);
          for (let wx0 = -256; wx0 < GG_ARENA_W + 256; wx0 += 64) ctx.drawImage(bwImg, 0, 0, 64, wh0, wx0, wy0, 64, wh0);
        }
      }
      ctx.fillStyle = "#8f8047"; ctx.fillRect(-320, -200, GG_ARENA_W + 640, 200);
      const cOn = imgs["gg_br_ceiling"], cOff = imgs["gg_br_ceiling_off"];
      if (cOn && cOn.naturalWidth) {
        for (let cx0 = -256; cx0 < GG_ARENA_W + 256; cx0 += 64) {
          const fOn = (gg.backroomsDim || 0) < 0.35 || Math.sin(gg.t * 62 + cx0) > 0.2;
          ctx.drawImage((!fOn && cOff && cOff.naturalWidth) ? cOff : cOn, cx0, 0, 64, 36);
        }
      }
      const bdr = imgs["gg_br_door"];
      if (bdr && bdr.naturalWidth) {
        [112, 310, 560, 770].forEach((dx) => ctx.drawImage(bdr, dx, GG_FLOOR_Y - 134, 68, 134));
      }
      ctx.fillStyle = "#524224"; ctx.fillRect(-320, GG_FLOOR_Y - 8, GG_ARENA_W + 640, 8);
      // 7 gently swinging hanging lightbulbs
      [96, 224, 362, 480, 608, 742, 868].forEach((bx0, bi) => {
        const blen = 52 + (bi % 3) * 16, ang = Math.sin(gg.t * 1.45 + bi * 1.3) * 0.11;
        const bxp = bx0 + Math.sin(ang) * blen, byp = 34 + Math.cos(ang) * blen;
        ctx.strokeStyle = "#14120d"; ctx.lineWidth = 1.8; ctx.beginPath(); ctx.moveTo(bx0, 34); ctx.lineTo(bxp, byp); ctx.stroke();
        const bLit = (gg.backroomsDim || 0) < 0.25 || Math.sin(gg.t * 48 + bi * 2.1) > -0.15;
        if (bLit) {
          ctx.fillStyle = "rgba(255,240,148,0.14)"; ctx.beginPath(); ctx.arc(bxp, byp, 46, 0, Math.PI * 2); ctx.fill();
          ctx.fillStyle = "rgba(255,245,173,0.28)"; ctx.beginPath(); ctx.arc(bxp, byp, 22, 0, Math.PI * 2); ctx.fill();
          ctx.fillStyle = "rgba(255,242,158,0.07)"; ctx.beginPath(); ctx.moveTo(bxp - 8, byp + 4); ctx.lineTo(bxp + 8, byp + 4); ctx.lineTo(bxp + 56, GG_FLOOR_Y); ctx.lineTo(bxp - 56, GG_FLOOR_Y); ctx.closePath(); ctx.fill();
        }
        ctx.fillStyle = "#3d3824"; ctx.fillRect(bxp - 4, byp - 4, 8, 5);
        ctx.fillStyle = bLit ? "#fffab8" : "#52472e"; ctx.beginPath(); ctx.arc(bxp, byp + 3, 4.2, 0, Math.PI * 2); ctx.fill();
      });
      const bfImg = imgs["gg_br_floor"];
      if (bfImg && bfImg.naturalWidth) { for (let fx = -256; fx < GG_ARENA_W + 256; fx += 64) ctx.drawImage(bfImg, fx, GG_FLOOR_Y, 64, 64); }
      else { ctx.fillStyle = "#756636"; ctx.fillRect(-320, GG_FLOOR_Y, GG_ARENA_W + 640, CAM_H - GG_FLOOR_Y + 200); }
      ctx.fillStyle = "#473d1f"; ctx.fillRect(-320, GG_FLOOR_Y + 64, GG_ARENA_W + 640, 200);
      const bpImg = imgs["gg_br_plat"];
      for (const pl of GG_PLATS) {
        ctx.fillStyle = "rgba(46,38,18,0.55)"; ctx.fillRect(pl.x, pl.y + 4, pl.w, pl.h);
        if (bpImg && bpImg.naturalWidth) {
          for (let px0 = pl.x; px0 < pl.x + pl.w; px0 += 32) {
            const pw = Math.min(32, pl.x + pl.w - px0);
            ctx.drawImage(bpImg, 0, 0, pw, 14, px0, pl.y, pw, 14);
          }
        } else { ctx.fillStyle = "#948547"; ctx.fillRect(pl.x, pl.y, pl.w, pl.h); }
      }
    } else if (arena === "sfoth") {
      // SFOTH — Sword Fights on the Heights (matching image-4.png!)
      ctx.fillStyle = "#f0e08f"; ctx.fillRect(-320, -200, GG_ARENA_W + 640, CAM_H + 400);
      ctx.fillStyle = "#750d0a"; ctx.fillRect(-320, -200, GG_ARENA_W + 640, 290);
      ctx.fillStyle = "#c22924"; ctx.fillRect(-320, 90, GG_ARENA_W + 640, 38);
      ctx.fillStyle = "#bf5763"; ctx.fillRect(-320, 128, GG_ARENA_W + 640, 28);
      ctx.fillStyle = "#e69461"; ctx.fillRect(-320, 156, GG_ARENA_W + 640, 26);
      ctx.fillStyle = "#f2d685"; ctx.fillRect(-320, 182, GG_ARENA_W + 640, 32);
      for (let ci = 0; ci < 18; ci++) {
        const drift = ((ci * 86 + gg.t * (5 + (ci % 3) * 2)) % (GG_ARENA_W + 460)) - 230;
        const cy = -60 + ((ci * 37) % 145), cw = 72 + ((ci * 19) % 74), ch = 16 + ((ci * 11) % 18);
        ctx.fillStyle = ci % 2 === 0 ? "rgba(71,8,8,0.58)" : "rgba(219,56,23,0.45)";
        ctx.fillRect(drift, cy, cw, ch);
        ctx.fillStyle = "rgba(245,97,41,0.38)"; ctx.fillRect(drift + 10, cy + 4, cw * 0.65, ch * 0.5);
      }
      for (let si = 0; si < 6; si++) {
        const sw = 150 - si * 20;
        ctx.fillStyle = "#946b40"; ctx.fillRect(-80, GG_FLOOR_Y - 26 - si * 10, sw, 12);
        ctx.fillStyle = "#c2945c"; ctx.fillRect(-80, GG_FLOOR_Y - 26 - si * 10, sw, 2.5);
      }
      const ax = GG_ARENA_W * 0.5;
      ctx.fillStyle = "#8f6b3d"; ctx.fillRect(ax - 74, GG_FLOOR_Y - 56, 148, 56);
      ctx.fillStyle = "#d6ad6b"; ctx.fillRect(ax - 62, GG_FLOOR_Y - 68, 124, 14);
      ctx.fillStyle = "#f0cc85"; ctx.fillRect(ax - 54, GG_FLOOR_Y - 74, 108, 8);
      ctx.fillStyle = "#e05724"; ctx.fillRect(GG_ARENA_W - 190, GG_FLOOR_Y - 46, 150, 10);
      ctx.fillStyle = "#ff8547"; ctx.fillRect(GG_ARENA_W - 190, GG_FLOOR_Y - 46, 150, 3);
      for (const seg of [[12, 376], [GG_ARENA_W - 388, 376]]) {
        for (let rx = seg[0] + 6; rx < seg[0] + seg[1] - 4; rx += 22) {
          ctx.fillStyle = "#db3d14"; ctx.fillRect(rx, GG_FLOOR_Y - 20, 6, 20);
          ctx.fillStyle = "#8c1f0a"; ctx.fillRect(rx + 4, GG_FLOOR_Y - 20, 2, 20);
        }
        ctx.fillStyle = "#3d424a"; ctx.fillRect(seg[0], GG_FLOOR_Y - 24, seg[1], 5);
        ctx.fillStyle = "#757d8a"; ctx.fillRect(seg[0], GG_FLOOR_Y - 24, seg[1], 1.8);
      }
      // Classic Roblox Noob easter egg on right spawn!
      const nx = GG_ARENA_W - 160, ny = GG_FLOOR_Y - 9, nb = Math.sin(gg.t * 2.4);
      ctx.fillStyle = "#389938"; ctx.fillRect(nx - 5, ny - 10, 4.5, 10); ctx.fillRect(nx + 0.5, ny - 10, 4.5, 10);
      ctx.fillStyle = "#296bdb"; ctx.fillRect(nx - 6, ny - 22 + nb, 12, 12);
      ctx.fillStyle = "#fad62e"; ctx.fillRect(nx - 10, ny - 22 + nb, 4, 11); ctx.fillRect(nx + 6, ny - 22 + nb, 4, 11);
      ctx.fillRect(nx - 4.5, ny - 31 + nb, 9, 9);
      // Studded tan floor + dark brown stepped central walkway
      ctx.fillStyle = "#755738"; ctx.fillRect(-320, GG_FLOOR_Y, GG_ARENA_W + 640, CAM_H - GG_FLOOR_Y + 200);
      ctx.fillStyle = "#9e7a52"; ctx.fillRect(-320, GG_FLOOR_Y, GG_ARENA_W + 640, 22);
      ctx.fillStyle = "#c2996b"; ctx.fillRect(-320, GG_FLOOR_Y, GG_ARENA_W + 640, 3);
      for (let stx = -160; stx < GG_ARENA_W + 160; stx += 16) {
        ctx.fillStyle = "#d6ad7a"; ctx.fillRect(stx, GG_FLOOR_Y - 1.5, 8, 2);
        ctx.fillStyle = "#856342"; ctx.fillRect(stx, GG_FLOOR_Y + 6, 8, 3);
      }
      ctx.fillStyle = "#6b3d29"; ctx.fillRect(ax - 74, GG_FLOOR_Y, 148, 28);
      ctx.fillStyle = "#945c3d"; ctx.fillRect(ax - 74, GG_FLOOR_Y, 148, 3);
      for (let bx = ax - 66; bx < ax + 64; bx += 18) {
        ctx.fillStyle = "#a8704a"; ctx.fillRect(bx, GG_FLOOR_Y - 1.5, 9, 2);
        ctx.fillStyle = "#4d291a"; ctx.fillRect(bx, GG_FLOOR_Y + 7, 9, 3);
      }
      const drawSpawn = (sx) => {
        ctx.fillStyle = "#c7ad1f"; ctx.fillRect(sx - 24, GG_FLOOR_Y - 6, 48, 7);
        ctx.fillStyle = "#fae63d"; ctx.fillRect(sx - 24, GG_FLOOR_Y - 9, 48, 4);
        ctx.strokeStyle = "#8c7314"; ctx.lineWidth = 1; ctx.strokeRect(sx - 24, GG_FLOOR_Y - 9, 48, 7);
        ctx.strokeStyle = "#141414"; ctx.lineWidth = 1.4;
        for (let ai = 0; ai < 8; ai++) {
          const ang = ai * Math.PI * 0.25 + 0.15;
          ctx.beginPath(); ctx.moveTo(sx, GG_FLOOR_Y - 6); ctx.lineTo(sx + Math.cos(ang) * 9, GG_FLOOR_Y - 6 + Math.sin(ang) * 2.2); ctx.stroke();
        }
        ctx.fillStyle = "#fae63d"; ctx.beginPath(); ctx.arc(sx, GG_FLOOR_Y - 6, 2, 0, Math.PI * 2); ctx.fill();
      };
      drawSpawn(142); drawSpawn(GG_ARENA_W - 160);
      GG_PLATS.forEach((pl, pi) => {
        const isOr = pi % 2 === 1;
        ctx.fillStyle = isOr ? "#7a290f" : "#614729"; ctx.fillRect(pl.x, pl.y + 4, pl.w, pl.h);
        ctx.fillStyle = isOr ? "#d65724" : "#a37a4d"; ctx.fillRect(pl.x, pl.y, pl.w, pl.h);
        ctx.fillStyle = isOr ? "#ff8f52" : "#d1a875"; ctx.fillRect(pl.x, pl.y, pl.w, 3);
        for (let px0 = pl.x + 4; px0 < pl.x + pl.w - 6; px0 += 16) ctx.fillRect(px0, pl.y - 1.5, 8, 2);
      });
      ctx.fillStyle = "rgba(255,184,71,0.72)";
      for (let ei = 0; ei < 18; ei++) {
        const ex = (ei * 71 + gg.t * (14 + (ei % 4) * 5)) % GG_ARENA_W;
        const ey = (260 - gg.t * (18 + (ei % 3) * 7) + ei * 37 + 6000) % 230;
        ctx.beginPath(); ctx.arc(ex, ey, 1.4, 0, Math.PI * 2); ctx.fill();
      }
    } else {
      // Classic Gunsaw Rift expanded across 960px (with generous overdraw for edge Last Stand zoom!)
      ctx.fillStyle = "#0d051a"; ctx.fillRect(-320, -200, GG_ARENA_W + 640, CAM_H + 400);
      ctx.fillStyle = "rgba(23,8,41,0.65)"; ctx.fillRect(-320, -200, GG_ARENA_W + 640, 395);
      ctx.fillStyle = "rgba(36,10,46,0.55)"; ctx.fillRect(-320, 195, GG_ARENA_W + 640, 80);
      const pulse = 0.5 + 0.5 * Math.sin(gg.t * 2.6);
      const bBoost = gg.musicBass * 42 + gg.beatPulse * 22;
      const cxR = GG_ARENA_W / 2;
      ctx.fillStyle = `rgba(122,20,87,${0.14 + gg.musicBass * 0.14})`;
      ctx.beginPath(); ctx.arc(cxR, 118, 165 + pulse * 14 + bBoost, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = `rgba(224,41,92,${0.18 + gg.beatPulse * 0.16})`;
      ctx.beginPath(); ctx.arc(cxR, 118, 106 + pulse * 10 + bBoost * 0.72, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = `rgba(255,107,71,${0.16 + gg.musicMid * 0.20})`;
      ctx.beginPath(); ctx.arc(cxR, 118, 60 + pulse * 6 + bBoost * 0.45, 0, Math.PI * 2); ctx.fill();
      ctx.strokeStyle = `rgba(255,140,217,${0.48 + gg.musicHigh * 0.42})`; ctx.lineWidth = 3 + gg.beatPulse * 2.5;
      ctx.beginPath(); ctx.moveTo(cxR, 18); ctx.lineTo(cxR + Math.sin(gg.t * 4) * 6, 118); ctx.stroke();
      ctx.strokeStyle = `rgba(255,140,217,${0.35 + gg.musicMid * 0.38})`; ctx.lineWidth = 2 + gg.beatPulse * 1.5;
      ctx.beginPath(); ctx.moveTo(cxR + Math.sin(gg.t * 4) * 6, 118); ctx.lineTo(cxR - Math.sin(gg.t * 3.2) * 5, 214); ctx.stroke();
      const camShift = (gg.camX || CAM_W / 2) - GG_ARENA_W * 0.5;
      drawGGParallax("gg_bg_far", -camShift * 0.12 - gg.t * 2.2, GG_FLOOR_Y - 52, 1.0, 0.82);
      const eqW = 30, eqGap = 10, eqStart = (GG_ARENA_W - (16 * (eqW + eqGap) - eqGap)) / 2;
      for (let i = 0; i < 16; i++) {
        const v = gg.specBands[i] || 0, bh = 6 + v * 116, bx = eqStart + i * (eqW + eqGap);
        ctx.fillStyle = v > 0.52 ? `rgba(255,56,138,${0.30 + v * 0.36})` : `rgba(71,224,255,${0.22 + v * 0.30})`;
        ctx.fillRect(bx, GG_FLOOR_Y - bh, eqW, bh);
        ctx.fillStyle = `rgba(255,219,250,${0.42 + v * 0.55})`; ctx.fillRect(bx, GG_FLOOR_Y - bh, eqW, 3);
      }
      drawGGParallax("gg_bg_mid", -camShift * 0.24 - gg.t * 4.2, GG_FLOOR_Y + 2, 1.0, 0.92);
      drawGGParallax("gg_bg_near", -camShift * 0.38 - gg.t * 6.5, GG_FLOOR_Y + 2, 0.88, 0.90);
      const pillars = [[24, 52, 26, 222], [190, 92, 22, 182], [362, 74, 24, 200], [574, 74, 24, 200], [748, 86, 22, 188], [908, 48, 28, 226]];
      for (const [px0, py0, pw, ph] of pillars) {
        ctx.fillStyle = "rgba(20,15,36,0.72)"; ctx.fillRect(px0, py0, pw, ph);
        ctx.fillStyle = `rgba(82,46,112,${0.55 + gg.musicMid * 0.30})`; ctx.fillRect(px0 + 2, py0, 3, ph);
        ctx.fillStyle = `rgba(242,64,122,${0.32 + gg.beatPulse * 0.48})`; ctx.fillRect(px0 + pw - 4, py0, 2, ph);
        let ri = 0;
        for (let ry = py0 + 22; ry < GG_FLOOR_Y - 18; ry += 28) {
          const bv = gg.specBands[ri % 16] || 0.3;
          ctx.fillStyle = `rgba(255,${Math.round(82 + bv * 105)},148,${0.28 + bv * 0.70})`;
          ctx.fillRect(px0 + 8, ry, 10, 2.5);
          ri++;
        }
      }
      for (const bl of gg.bolts) {
        ctx.strokeStyle = bl.col; ctx.globalAlpha = bl.life / bl.max; ctx.lineWidth = 2.2;
        ctx.beginPath(); bl.pts.forEach(([bx, by], idx) => idx === 0 ? ctx.moveTo(bx, by) : ctx.lineTo(bx, by)); ctx.stroke();
      }
      ctx.globalAlpha = 1;
      for (const em of gg.embers) {
        const es = em.s * (1 + gg.beatPulse * 0.48);
        ctx.globalAlpha = Math.min(1, em.a + gg.beatPulse * 0.32); ctx.fillStyle = em.col;
        ctx.fillRect(em.x, em.y, es, es);
      }
      ctx.globalAlpha = 1;
      const fTopImg = imgs["gg_tile_floor_top"];
      if (fTopImg && fTopImg.width) { for (let fx = -256; fx < GG_ARENA_W + 256; fx += 64) ctx.drawImage(fTopImg, fx, GG_FLOOR_Y, 64, 64); }
      else { ctx.fillStyle = "#170f26"; ctx.fillRect(-320, GG_FLOOR_Y, GG_ARENA_W + 640, CAM_H - GG_FLOOR_Y + 200); }
      ctx.fillStyle = "#0f0a1a"; ctx.fillRect(-320, GG_FLOOR_Y + 64, GG_ARENA_W + 640, 200);
      ctx.strokeStyle = `rgba(242,56,133,${0.14 + gg.musicBass * 0.28})`; ctx.lineWidth = 1 + gg.beatPulse * 0.6;
      for (let gx = -160; gx < GG_ARENA_W + 200; gx += 48) {
        ctx.beginPath(); ctx.moveTo(cxR + (gx - cxR) * 0.65, GG_FLOOR_Y); ctx.lineTo(gx, CAM_H); ctx.stroke();
      }
      ctx.fillStyle = `rgba(255,${Math.round(71 + gg.beatPulse * 89)},${Math.round(138 + gg.beatPulse * 50)},0.82)`; ctx.fillRect(-320, GG_FLOOR_Y, GG_ARENA_W + 640, 2.5);
      ctx.fillStyle = `rgba(115,235,255,${0.42 + gg.musicBass * 0.38})`; ctx.fillRect(-320, GG_FLOOR_Y + 2.5, GG_ARENA_W + 640, 1.5);
    }

    // 8 Tactical Gunsaw tiled platforms (classic Rift only — xmas/exe/backrooms draw themed ones above!)
    if (arena === "rift") {
    const pTopImg = imgs["gg_tile_plat_top"], railImg = imgs["gg_tile_rail"];
    for (const pl of GG_PLATS) {
      ctx.fillStyle = "rgba(10,7,23,0.68)"; ctx.fillRect(pl.x, pl.y + 4, pl.w, pl.h);
      if (pTopImg && pTopImg.width) {
        for (let px0 = pl.x; px0 < pl.x + pl.w; px0 += 32) {
          const pw = Math.min(32, pl.x + pl.w - px0);
          ctx.drawImage(pTopImg, 0, 0, pw, 16, px0, pl.y, pw, pl.h);
        }
      } else {
        ctx.fillStyle = "#2e3057"; ctx.fillRect(pl.x, pl.y, pl.w, pl.h);
      }
      if (railImg && railImg.width) {
        for (let rx = pl.x; rx < pl.x + pl.w; rx += 32) {
          const rw = Math.min(32, pl.x + pl.w - rx);
          ctx.drawImage(railImg, 0, 0, rw, 4, rx, pl.y, rw, 3);
        }
      }
      ctx.fillStyle = "rgba(255,77,148,0.68)"; ctx.fillRect(pl.x + 2, pl.y + pl.h - 1.5, pl.w - 4, 1.5);
    }
    }

    // Persistent yellow overkill surface stains on floor & platforms
    for (const st of gg.yellowStains) {
      const sa = Math.max(0, Math.min(1, st.life / 4));
      ctx.globalAlpha = 0.88 * sa; ctx.fillStyle = st.col;
      ctx.fillRect(st.x, st.y, st.w, st.h);
      ctx.globalAlpha = 0.72 * sa; ctx.fillStyle = "#fff585";
      ctx.fillRect(st.x + 1, st.y - 0.8, Math.max(2, st.w - 2), 1.4);
    }
    ctx.globalAlpha = 1;

    // Stylized Gunsaw-inspired organ & bone sprites — kidneys render behind everything else!
    for (let passI = 0; passI < 2; passI++) {
      const wantBehind = passI === 0;
      for (const g of gg.gibs) {
        if (Boolean(g.behind) !== wantBehind) continue;
        const ga = Math.max(0, Math.min(1, g.life / 3));
        const gim = imgs[`gg_gib_${g.kind || "gore"}`];
        ctx.save();
        ctx.translate(g.x, g.y);
        ctx.rotate(g.rot);
        ctx.globalAlpha = ga;
        if (gim && gim.naturalWidth) {
          const gw = Math.round(gim.width * 0.54), gh = Math.round(gim.height * 0.54);
          ctx.drawImage(gim, -Math.round(gw * 0.5), -Math.round(gh * 0.5), gw, gh);
        } else {
          ctx.fillStyle = g.col;
          ctx.fillRect(-g.w * 0.5, -g.h * 0.5, g.w, g.h);
        }
        ctx.restore();
      }
    }
    ctx.globalAlpha = 1;

    if (gg.phase === "glory_kill") {
      ctx.restore(); // unzoom to pure screen center (0..CAM_W, 0..CAM_H)!
      ctx.filter = "none";
      renderGGGloryKill();
      if (gg.flashA > 0.01) { ctx.globalAlpha = gg.flashA; ctx.fillStyle = gg.flashCol; ctx.fillRect(0, 0, CAM_W, CAM_H); ctx.globalAlpha = 1; }
      ctx.restore();
      return;
    }

    if (gg.phase === "win_cutscene") {
      ctx.restore(); // unzoom to clean screen coordinates
      ctx.filter = "none";
      const wp = gg.winWalking ? Math.min(1, gg.winWalkT / 4.4) : 0;
      const bands = gg.heroSkin === "1x"
        ? ["#050d08", "#0a2410", "#14471f", "#1a6b29", "#0d2e14", "#05140a"]
        : gg.heroSkin === "crow"
          ? ["#0a0308", "#29050f", "#520a14", "#6b0f1a", "#38080f", "#14050a"]
          : gg.heroSkin === "nut"
            ? ["#0a0d29", "#0f1a47", "#1a295c", "#243870", "#334780", "#52669e"]
            : ["#1c0a29", "#47143d", "#8c2938", "#d1572e", "#f5993d", "#ffdb7a"];
      const bh = GG_FLOOR_Y / bands.length;
      bands.forEach((col, bi) => { ctx.fillStyle = col; ctx.fillRect(0, bi * bh, CAM_W, bh + 1); });
      const sunX = 452, sunY = GG_FLOOR_Y - 38 + wp * 26;
      if (gg.heroSkin === "1x") {
        // 4th-dimension crimson eye beam, rising glitch code & zombie honor guard!
        ctx.fillStyle = "rgba(255,26,56,0.16)"; ctx.fillRect(284 + Math.sin(gg.t * 24) * 2, 0, 26, GG_FLOOR_Y);
        ctx.fillStyle = "rgba(255,31,61,0.30)"; ctx.beginPath(); ctx.arc(297, 88, 42 + Math.sin(gg.t * 5) * 4, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = "rgba(255,61,87,0.85)"; ctx.beginPath(); ctx.arc(297, 88, 18, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = "rgba(72,255,107,0.65)";
        for (let gi = 0; gi < 20; gi++) {
          const gx = (gi * 31 + Math.sin(gg.t * 2 + gi) * 8 + CAM_W) % CAM_W;
          const gy = (GG_FLOOR_Y - gg.t * (28 + (gi % 4) * 10) + gi * 23 + 8000) % GG_FLOOR_Y;
          ctx.fillRect(gx, gy, 3, 7);
        }
        ctx.fillStyle = "rgba(26,250,97,0.45)";
        for (const gx2 of [70, 178, 392]) ctx.fillRect(gx2, 40 + Math.sin(gg.t * 14 + gx2) * 30, 62, 2);
        const zimW = imgs[`gg_1x_minion_${Math.floor(gg.t * 5) % 2}`];
        if (zimW && zimW.naturalWidth) { drawGGSpr(zimW, 96, GG_FLOOR_Y - 14, false, 1.0, 0.92); drawGGSpr(zimW, 146, GG_FLOOR_Y - 14, false, 1.0, 0.92); }
      } else if (gg.heroSkin === "crow") {
        // Blood moon & swirling crimson/obsidian flock feathers!
        ctx.fillStyle = "rgba(255,36,56,0.24)"; ctx.beginPath(); ctx.arc(452, 84, 58, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = "rgba(242,41,66,0.92)"; ctx.beginPath(); ctx.arc(452, 84, 40, 0, Math.PI * 2); ctx.fill();
        for (let fi = 0; fi < 22; fi++) {
          const fx0 = ((fi * 44 + gg.t * (22 + (fi % 4) * 8)) % (CAM_W + 40)) - 20;
          const fy0 = (fi * 29 + gg.t * 14 + Math.sin(gg.t * 3 + fi) * 12 + 4000) % GG_FLOOR_Y;
          ctx.fillStyle = fi % 2 === 0 ? "rgba(245,46,71,0.80)" : "rgba(20,15,26,0.86)";
          ctx.fillRect(fx0, fy0, 5, 2.2);
        }
      } else if (gg.heroSkin === "nut") {
        // Winter midnight fireworks & drifting snow!
        for (let fwi = 0; fwi < 4; fwi++) {
          const fcx = 110 + fwi * 120, fcy = 62 + ((fwi * 27) % 44);
          const ph = (gg.t * 0.75 + fwi * 0.31) % 1;
          ctx.fillStyle = fwi % 2 === 0 ? `rgba(255,219,71,${1 - ph})` : `rgba(255,71,107,${1 - ph})`;
          for (let ri = 0; ri < 8; ri++) {
            const ang = ri * Math.PI * 0.25;
            ctx.beginPath(); ctx.arc(fcx + Math.cos(ang) * ph * 34, fcy + Math.sin(ang) * ph * 34, 2, 0, Math.PI * 2); ctx.fill();
          }
        }
        ctx.fillStyle = "rgba(245,250,255,0.82)";
        for (let sni = 0; sni < 28; sni++) {
          const sx0 = (sni * 29 + Math.sin(gg.t * 1.4 + sni) * 12 + CAM_W) % CAM_W;
          const sy0 = (sni * 19 + gg.t * (20 + (sni % 3) * 8)) % GG_FLOOR_Y;
          ctx.beginPath(); ctx.arc(sx0, sy0, 1.6, 0, Math.PI * 2); ctx.fill();
        }
      } else {
        ctx.fillStyle = "rgba(255,168,61,0.18)"; ctx.beginPath(); ctx.arc(sunX, sunY, 118 + Math.sin(gg.t * 1.6) * 5, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = "rgba(255,199,87,0.30)"; ctx.beginPath(); ctx.arc(sunX, sunY, 84 + Math.sin(gg.t * 2.1) * 4, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = "rgba(255,230,143,0.86)"; ctx.beginPath(); ctx.arc(sunX, sunY, 58, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = "rgba(255,250,204,0.95)"; ctx.beginPath(); ctx.arc(sunX, sunY, 46, 0, Math.PI * 2); ctx.fill();
      }
      drawGGParallax("gg_bg_far", -gg.t * 1.4 - wp * 18, GG_FLOOR_Y - 38, 0.62, 0.65);
      drawGGParallax("gg_bg_mid", -gg.t * 2.6 - wp * 34, GG_FLOOR_Y + 2, 0.68, 0.78);
      drawGGParallax("gg_bg_near", -wp * 54, GG_FLOOR_Y + 2, 0.56, 0.90);
      for (const em of gg.embers) {
        ctx.fillStyle = `rgba(255,219,107,${Math.max(0, Math.min(1, 0.45 + 0.35 * Math.sin(gg.t * 3 + em.x)))})`;
        ctx.fillRect(em.x, em.y, 2.2, 2.2);
      }
      const fTop = imgs["gg_tile_floor_top"];
      if (fTop && fTop.width) { for (let fx = 0; fx < CAM_W; fx += 50) ctx.drawImage(fTop, fx, GG_FLOOR_Y, 50, 50); }
      else { ctx.fillStyle = "#240f14"; ctx.fillRect(0, GG_FLOOR_Y, CAM_W, CAM_H - GG_FLOOR_Y); }
      ctx.fillStyle = "rgba(255,140,66,0.22)"; ctx.fillRect(0, GG_FLOOR_Y, CAM_W, CAM_H - GG_FLOOR_Y);
      ctx.fillStyle = "rgba(255,209,102,0.88)"; ctx.fillRect(0, GG_FLOOR_Y, CAM_W, 3);
      const curWho = gg.winWalking ? "" : ggActiveWinDlg()[gg.winDlgIdx].who;
      for (const [fid, fx] of [["baron", 318], ["roza", 374], ["experiment", 424]]) {
        const fim = imgs[`gunsaw_${fid}_death`] || imgs[`gunsaw_${fid}`];
        drawGGSpr(fim, fx, GG_FLOOR_Y - 11, true, 1.0, curWho === fid ? 0.96 : 0.62);
      }
      const wPfx = (gg.lastStandActive && gg.hp < 10) ? "ls_low_" : gg.lastStandActive ? "ls_" : gg.hp < 10 ? "low_" : "";
      let hx = 152, hy = GG_FLOOR_Y - 16, hSc = 1.1, hKey = `${wPfx}idle_${Math.floor(gg.t * 3) % 2}`, hA = 1.0;
      if (gg.winWalking) {
        hx = 152 + (452 - 152) * wp; hy = (GG_FLOOR_Y - 16) + 4 * wp;
        hSc = 1.1 + (0.42 - 1.1) * wp; hKey = `${wPfx}run_${Math.floor(gg.t * 7.5) % 4}`;
        hA = Math.max(0, Math.min(1, 1 - Math.max(0, (wp - 0.68) / 0.32)));
      }
      drawGGSpr(ggHeroImg(hKey), hx, hy, false, hSc, hA);
      ctx.fillStyle = "#000"; ctx.fillRect(0, 0, CAM_W, 38);
      if (gg.winWalking) {
        ctx.fillRect(0, CAM_H - 44, CAM_W, 44);
        ctx.textAlign = "center"; ctx.fillStyle = "rgba(255,224,143,0.85)"; ctx.font = "9px monospace";
        ctx.fillText("Конец...  •  SPACE / клик — итоги", CAM_W / 2, CAM_H - 18);
        if (wp > 0.60) {
          ctx.fillStyle = `rgba(255,209,107,${((wp - 0.60) / 0.40) * 0.90})`;
          ctx.fillRect(0, 0, CAM_W, CAM_H);
        }
      } else {
        ctx.fillRect(0, CAM_H - 102, CAM_W, 102);
        const d = ggActiveWinDlg()[gg.winDlgIdx];
        ctx.fillStyle = "rgba(20,10,13,0.95)"; ctx.fillRect(44, CAM_H - 90, CAM_W - 88, 76);
        ctx.strokeStyle = d.col; ctx.lineWidth = 2; ctx.strokeRect(44, CAM_H - 90, CAM_W - 88, 76);
        const pImg = d.who === "hero" ? ggHeroImg("idle_0") : (imgs[`gunsaw_${d.who}_death`] || imgs[`gunsaw_${d.who}_alert`]);
        drawGGSpr(pImg, 82, CAM_H - 52, d.who !== "hero", 1.9);
        ctx.textAlign = "left"; ctx.fillStyle = d.col; ctx.font = "bold 12px monospace"; ctx.fillText(d.name, 124, CAM_H - 68);
        ctx.fillStyle = "#fff"; ctx.font = "9px monospace";
        const sub = d.txt.slice(0, Math.floor(gg.winDlgChars));
        let line = "", ly = CAM_H - 50;
        for (const w of sub.split(" ")) {
          if ((line + w).length > 52) { ctx.fillText(line, 124, ly); line = w + " "; ly += 12; }
          else line += w + " ";
        }
        ctx.fillText(line, 124, ly);
        ctx.fillStyle = "#f5dbad"; ctx.font = "7px monospace"; ctx.fillText("SPACE / клик — далее   •   ESC — выход", 340, CAM_H - 20);
      }
      if (gg.flashA > 0.01) { ctx.globalAlpha = gg.flashA; ctx.fillStyle = gg.flashCol; ctx.fillRect(0, 0, CAM_W, CAM_H); ctx.globalAlpha = 1; }
      ctx.restore();
      return;
    }

    // Afterimages
    // Easter-egg skeleton watcher on decorative UNREACHABLE floating ledge (not in GG_PLATS!)
    {
      const wx = GG_WATCHER_POS.x, wy = GG_WATCHER_POS.y;
      ctx.fillStyle = "rgba(36,31,56,0.96)"; ctx.fillRect(wx - 24, wy, 48, 9);
      ctx.fillStyle = "rgba(20,18,36,0.92)"; ctx.fillRect(wx - 22, wy + 9, 44, 4);
      ctx.fillStyle = "rgba(122,77,219,0.85)"; ctx.fillRect(wx - 24, wy, 48, 2);
      ctx.strokeStyle = "rgba(71,46,122,0.65)"; ctx.lineWidth = 1.5;
      ctx.beginPath(); ctx.moveTo(wx - 16, wy + 9); ctx.lineTo(wx - 10, wy + 16);
      ctx.moveTo(wx + 16, wy + 9); ctx.lineTo(wx + 10, wy + 16); ctx.stroke();
      let wk = Math.floor(gg.t * 2.1) % 2 === 0 ? "idle_0" : "idle_1";
      const fr = Math.floor(gg.t * 3.8) % 2 === 0 ? 0 : 1;
      if ((gg.watcherKetchupT || 0) > 0) {
        const wEl = 2.6 - gg.watcherKetchupT;
        wk = wEl < 0.55 ? "ketchup_0" : wEl < 1.65 ? "ketchup_1" : wEl < 2.05 ? "ketchup_2" : "idle_0";
      } else if ((gg.watcherReactT || 0) > 0 && gg.watcherReactMode) {
        wk = `${gg.watcherReactMode}_${fr}`;
      } else if (gg.phase === "gameover") {
        wk = `flower_${fr}`;
      } else if (gg.waveEvent === "blood_rain" || gg.waveEvent === "storm") {
        wk = `rain_${fr}`;
      } else if (gg.waveEvent === "blackout" || gg.waveEvent === "phantoms") {
        wk = `void_${fr}`;
      } else if (gg.phase === "fight" && gg.hp <= 4) {
        wk = `flower_${fr}`;
      }
      const wim = imgs[`gg_watcher_${wk}`];
      if (wim && wim.naturalWidth) drawGGSpr(wim, wx, wy - wim.naturalHeight * 0.5 + 2, gg.px < wx, 1.0);
      const bim = imgs.gg_watcher_bottle;
      if (bim && bim.naturalWidth) {
        for (const wb of (gg.watcherBottles || [])) {
          drawGGSprRot(bim, wb.x, wb.y, false, 1.0, wb.rot, Math.max(0, Math.min(1, wb.life / 0.8)));
        }
      }
    }

    for (const af of gg.afterimages) {
      drawGGHeroSpr(af.hk, af.x, af.y, af.flip, 1.0, (af.life / af.max) * 0.45);
    }

    for (const c of gg.capsules) {
      ctx.fillStyle = "rgba(82,224,255,0.34)"; ctx.beginPath(); ctx.arc(c.x, c.y, 8.5 + Math.sin(gg.t * 8) * 1.5, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = "#38a6ff"; ctx.fillRect(c.x - 5, c.y - 6, 10, 12);
      ctx.fillStyle = "#19478c"; ctx.fillRect(c.x - 4, c.y - 5, 8, 10);
      ctx.fillStyle = "#fff"; ctx.font = "bold 8px monospace"; ctx.textAlign = "center"; ctx.fillText("E", c.x, c.y + 3);
    }
    for (const g of (gg.nutGifts || [])) {
      ctx.fillStyle = "rgba(255,219,56,0.35)"; ctx.beginPath(); ctx.arc(g.x, g.y, 10 + Math.sin(gg.t * 9) * 1.8, 0, Math.PI * 2); ctx.fill();
      const gim = imgs["gg_nut_gift"];
      if (gim && gim.naturalWidth) ctx.drawImage(gim, Math.round(g.x - 8), Math.round(g.y - 8), 16, 16);
      else { ctx.fillStyle = "#ffd62e"; ctx.fillRect(g.x - 6, g.y - 6, 12, 12); }
    }

    for (const r of gg.rings) {
      ctx.globalAlpha = Math.max(0, 1 - r.r / r.max) * 0.85;
      ctx.strokeStyle = r.col; ctx.lineWidth = r.lw;
      ctx.beginPath(); ctx.arc(r.x, r.y, r.r, 0, Math.PI * 2); ctx.stroke();
    }
    ctx.globalAlpha = 1;

    if (gg.waveR >= 0) {
      ctx.strokeStyle = "#ffe047"; ctx.lineWidth = 6;
      ctx.beginPath(); ctx.arc(gg.waveX, gg.waveY, gg.waveR, 0, Math.PI * 2); ctx.stroke();
      if (gg.waveR > 12) {
        ctx.strokeStyle = "rgba(115,245,255,0.65)"; ctx.lineWidth = 3;
        ctx.beginPath(); ctx.arc(gg.waveX, gg.waveY, gg.waveR - 12, 0, Math.PI * 2); ctx.stroke();
      }
    }

    for (const e of gg.enemies) {
      if (e.gibsBurst) continue;
      const isStoic = e.id === "baron" || e.id === "shelly";
      const isPanicking = !e.dead && ((e.panicT || 0) > 0 || (e.hp === 1 && e.maxHp >= 2 && !isStoic));
      const eHurt = e.hurtT || 0;
      const eGrounded = e.grounded !== undefined ? e.grounded : true;
      let st;
      if (e.dead) st = "death";
      else if (eHurt > 0) st = `hurt_${Math.floor(eHurt * 16) % 2}`;
      else if (isPanicking) {
        if (!eGrounded) st = e.vy < 0 ? "jump_0" : "jump_1";
        else if (Math.abs(e.vx) > 10) st = `panic_move_${Math.floor(gg.t * 12 + e.x * 0.05) % 4}`;
        else st = `panic_idle_${Math.floor(gg.t * 7.5 + e.x * 0.07) % 4}`;
      }
      else if (!eGrounded) st = e.vy < 0 ? "jump_0" : "jump_1";
      else if (e.state === "attack") st = "attack";
      else if (e.state === "alert") st = "alert";
      else if (Math.abs(e.vx) > 10) {
        const mi = Math.floor(gg.t * 10 + e.x * 0.05) % 4;
        st = mi === 0 ? "move" : `move_${mi}`;
      } else {
        const ii = Math.floor(gg.t * 4.2 + e.x * 0.07) % 4;
        st = ii === 0 ? "idle" : `idle_${ii}`;
      }
      const im = imgs[`gunsaw_${e.id}_${st}`] || imgs[`gunsaw_${e.id}_idle`] || imgs[`gunsaw_${e.id}`];
      const baseAl = e.sp.trait === "cloak" ? 0.52 + 0.36 * Math.sin(gg.t * 4.5) : 1.0;
      const al = e.phantom ? 0.42 : baseAl;
      const eSc = e.elite ? 1.28 : 1.0;
      const jx = eHurt > 0 ? Math.sin(gg.t * 72 + e.x) * 2.2 : ((isPanicking && !isStoic) ? Math.sin(gg.t * 58 + e.x * 0.13) * (e.isPanicking ? 2.4 : 1.15) : 0);
      if (e.phase2) {
        const p2p = 0.65 + 0.35 * Math.sin(gg.t * 14);
        ctx.fillStyle = `rgba(255,33,56,${0.28 * p2p})`; ctx.beginPath(); ctx.arc(e.x, e.y, 29, 0, Math.PI * 2); ctx.fill();
      }
      if (e.elite) {
        const ep = 0.55 + 0.45 * Math.sin(gg.t * 6);
        ctx.fillStyle = `rgba(255,214,66,${0.18 * ep})`; ctx.beginPath(); ctx.arc(e.x, e.y, 24, 0, Math.PI * 2); ctx.fill();
      }
      if (e.phantom) {
        ctx.fillStyle = "rgba(184,115,255,0.22)"; ctx.beginPath(); ctx.arc(e.x, e.y, 20, 0, Math.PI * 2); ctx.fill();
      }
      ctx.save();
      if (e.flash > 0 && Math.floor(gg.t * 30) % 2 === 0) ctx.filter = "brightness(2.0)";
      else if ((e.freezeT || 0) > 0) ctx.filter = "hue-rotate(155deg) saturate(1.4) brightness(1.25)";
      else if (e.phantom) ctx.filter = "hue-rotate(240deg) saturate(1.3)";
      drawGGSpr(im, e.x + jx, e.y - (e.elite ? 4 : 0), e.dir < 0, eSc, al);
      ctx.restore();
      if ((e.freezeT || 0) > 0) {
        ctx.fillStyle = "rgba(148,242,255,0.34)"; ctx.fillRect(Math.round(e.x - 14), Math.round(e.y - 18), 28, 34);
        ctx.strokeStyle = "rgba(220,255,255,0.88)"; ctx.lineWidth = 1.4; ctx.strokeRect(Math.round(e.x - 14), Math.round(e.y - 18), 28, 34);
      }
      if (!e.dead && (gg.oneXEyeT || 0) > 0) {
        const hpr = e.hp / Math.max(1, e.maxHp || 1);
        ctx.strokeStyle = hpr > 0.6 ? "rgba(64,255,107,0.72)" : hpr > 0.3 ? "rgba(255,220,56,0.78)" : "rgba(255,52,72,0.88)";
        ctx.lineWidth = 2.0; ctx.strokeRect(e.x - 15 * eSc, e.y - 18 * eSc, 30 * eSc, 35 * eSc);
      }
      if (!e.dead && (e.glitchT || 0) > 0) {
        const gox = Math.sin(gg.t * 48 + e.x) * 4;
        ctx.fillStyle = "rgba(61,255,92,0.65)"; ctx.fillRect(e.x - 12 + gox, e.y - 14 + Math.sin(gg.t * 33) * 6, 24, 3);
        ctx.fillStyle = "rgba(24,36,28,0.75)"; ctx.fillRect(e.x - 10 - gox, e.y + 4, 18, 2);
        if (Math.floor(gg.t * 10) % 2 === 0) {
          ctx.fillStyle = "#52ff73"; ctx.font = "bold 6px monospace"; ctx.textAlign = "center";
          ctx.fillText("GLITCH!", e.x, e.y - 24 * eSc);
        }
      }
      if (!e.dead && (e.poisonT || 0) > 0) {
        ctx.fillStyle = "rgba(82,255,107,0.85)";
        ctx.beginPath(); ctx.arc(e.x + Math.sin(gg.t * 9 + e.y) * 8, e.y - 20 - ((gg.t * 14) % 8), 2.2, 0, Math.PI * 2); ctx.fill();
      }
      if (e.elite) {
        ctx.fillStyle = "#ffe047";
        ctx.beginPath();
        ctx.moveTo(e.x - 8, e.y - 25); ctx.lineTo(e.x - 8, e.y - 31); ctx.lineTo(e.x - 3, e.y - 27);
        ctx.lineTo(e.x, e.y - 33); ctx.lineTo(e.x + 3, e.y - 27); ctx.lineTo(e.x + 8, e.y - 31); ctx.lineTo(e.x + 8, e.y - 25);
        ctx.closePath(); ctx.fill();
      }
      if ((e.shieldT || 0) > 0) {
        ctx.strokeStyle = "#ffd95c"; ctx.lineWidth = 2.6;
        ctx.beginPath(); ctx.arc(e.x, e.y - 2, 24, e.dir >= 0 ? -1.1 : Math.PI - 1.1, e.dir >= 0 ? 1.1 : Math.PI + 1.1); ctx.stroke();
      }
      if ((e.laserT || 0) > 0) {
        const la = e.laserAng || 0;
        const lx1 = e.x + Math.cos(la) * 460, ly1 = (e.y - 4) + Math.sin(la) * 460;
        ctx.strokeStyle = (Math.floor(gg.t * 28) % 2 === 0) ? "rgba(255,56,76,0.92)" : "rgba(255,224,230,0.95)";
        ctx.lineWidth = e.laserT > 0.85 ? 5.2 : 1.6;
        ctx.beginPath(); ctx.moveTo(e.x, e.y - 4); ctx.lineTo(lx1, ly1); ctx.stroke();
      }
      if ((e.bandageT || 0) > 0) {
        ctx.fillStyle = "#fff"; ctx.fillRect(Math.round(e.x - 4), Math.round(e.y - 28), 8, 2); ctx.fillRect(Math.round(e.x - 1), Math.round(e.y - 31), 2, 8);
      }
      if (isPanicking) {
        const swY = e.y - 12 + ((gg.t * 24 + e.x * 0.17) % 10);
        ctx.fillStyle = "rgba(140,235,255,0.88)";
        ctx.fillRect(Math.round(e.x + (e.dir >= 0 ? 10 : -12)), Math.round(swY), 2, 3);
      }
      if (e.tongueLen > 2) {
        const tangD = e.tongueAng !== undefined ? e.tongueAng : (e.dir >= 0 ? 0 : Math.PI);
        const tx1 = e.x + Math.cos(tangD) * e.tongueLen, ty1 = (e.y - 4) + Math.sin(tangD) * e.tongueLen;
        ctx.strokeStyle = "#ff6bb8"; ctx.lineWidth = 4.5;
        ctx.beginPath(); ctx.moveTo(e.x, e.y - 4); ctx.lineTo(tx1, ty1); ctx.stroke();
        ctx.fillStyle = "#ffade0"; ctx.beginPath(); ctx.arc(tx1, ty1, 4.5, 0, Math.PI * 2); ctx.fill();
      }
      if (!e.dead) {
        ctx.fillStyle = "rgba(0,0,0,0.82)"; ctx.fillRect(e.x - 12, e.y - (e.elite ? 39 : 24), 24, 3.5);
        ctx.fillStyle = e.flash > 0 ? "#fff" : (e.elite ? "#ffd947" : e.sp.color); ctx.fillRect(e.x - 11, e.y - (e.elite ? 38 : 23), 22 * Math.max(0, e.hp / e.maxHp), 1.8);
      }
    }
    drawGGWorldExtras();

    const pFrame = Math.floor(gg.t * 14) % 2;
    for (const p of gg.projs) {
      const pType = p.ref ? "parry" : p.kind === "frost" ? "frost" : p.kind === "web" ? "web" : (p.kind === "acid" || p.kind === "acid_mini") ? "acid" : p.kind === "heavy" ? "heavy" : p.kind === "shadow" ? "shadow" : "bullet";
      const pim = imgs[`gg_proj_${pType}_${pFrame}`];
      ctx.fillStyle = p.col + "3d"; ctx.beginPath(); ctx.arc(p.x, p.y, p.r + 2.2, 0, Math.PI * 2); ctx.fill();
      if (pim && pim.naturalWidth) {
        const ang = pType === "parry" ? gg.t * 9.4 : Math.atan2(p.vy, p.vx);
        const sc = Math.max(0.68, Math.min(1.48, p.r / 4.2));
        ctx.save();
        ctx.translate(p.x, p.y);
        ctx.rotate(ang);
        ctx.drawImage(pim, Math.round(-pim.width * sc * 0.5), Math.round(-pim.height * sc * 0.5), Math.round(pim.width * sc), Math.round(pim.height * sc));
        ctx.restore();
      } else {
        ctx.fillStyle = p.col; ctx.beginPath(); ctx.arc(p.x, p.y, p.r, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = "rgba(255,255,255,0.85)"; ctx.beginPath(); ctx.arc(p.x, p.y, p.r * 0.45, 0, Math.PI * 2); ctx.fill();
      }
    }
    for (const fl of gg.flashes) {
      const fa = fl.life / fl.max;
      ctx.globalAlpha = fa * 0.65; ctx.fillStyle = fl.col;
      ctx.beginPath(); ctx.arc(fl.x, fl.y, fl.r * (1.3 - fa * 0.4), 0, Math.PI * 2); ctx.fill();
      ctx.globalAlpha = fa; ctx.fillStyle = "#ffffe6";
      ctx.beginPath(); ctx.arc(fl.x, fl.y, fl.r * 0.45, 0, Math.PI * 2); ctx.fill();
    }
    ctx.globalAlpha = 1;

    if (gg.waveDelayT > 0 && gg.pendingSpawns && gg.pendingSpawns.length) {
      const bl = 0.55 + 0.45 * Math.sin(gg.t * 14);
      for (const ps of gg.pendingSpawns) {
        const pc = ps.sp.color;
        ctx.save();
        ctx.globalAlpha = 0.09 + 0.08 * bl; ctx.fillStyle = pc; ctx.fillRect(ps.x - 7, 0, 14, ps.y + 14);
        ctx.globalAlpha = 0.35 * bl; ctx.strokeStyle = pc; ctx.lineWidth = 1.5;
        ctx.beginPath(); ctx.moveTo(ps.x, 0); ctx.lineTo(ps.x, ps.y + 12); ctx.stroke();
        ctx.globalAlpha = 0.72 * bl; ctx.lineWidth = 1.8;
        ctx.beginPath(); ctx.arc(ps.x, ps.y, 10 + Math.sin(gg.t * 12) * 3, 0, Math.PI * 2); ctx.stroke();
        ctx.globalAlpha = 0.85 * bl; ctx.fillRect(ps.x - 10, ps.y + 11, 20, 2.5);
        ctx.globalAlpha = 0.75 + 0.25 * bl; ctx.fillStyle = "#fff59e"; ctx.font = "bold 9px monospace"; ctx.textAlign = "center";
        ctx.fillText("!", ps.x, ps.y - 13);
        ctx.restore();
      }
    }

    const crouchHeld = ggKeys.has("ArrowDown") || ggKeys.has("KeyS");
    const isNutLow = gg.heroSkin === "nut" && gg.hp < Math.ceil(ggMaxHp() * 0.5);
    const hPfx = gg.heroSkin === "nut" ? (isNutLow ? "low_" : "") : ((gg.lastStandActive && gg.hp < 10) ? "ls_low_" : gg.lastStandActive ? "ls_" : gg.hp < 10 ? "low_" : "");
    let hBase;
    if (gg.hp <= 0) hBase = "ko";
    else if (gg.heroSkin === "1x" && (gg.oneXSummonT || 0) > 0) hBase = Math.floor(gg.t * 14) % 2 === 0 ? "summon_1" : "summon_0";
    else if (gg.heroSkin === "1x" && (gg.oneXEyeAnimT || 0) > 0) hBase = Math.floor(gg.t * 16) % 2 === 0 ? "eye_1" : "eye_0";
    else if (gg.heroSkin === "1x" && (gg.oneXSlashT || 0) > 0) hBase = gg.oneXSlashT > 0.16 ? "slash_0" : "slash_1";
    else if (gg.heroSkin === "1x" && (gg.oneXThrowT || 0) > 0) hBase = gg.oneXThrowT > 0.14 ? "throw_0" : "throw_1";
    else if (gg.heroSkin === "nut" && (gg.nutRamT || 0) > 0) hBase = `ram_${Math.floor(gg.t * 14) % 4}`;
    else if (gg.heroSkin === "nut" && (gg.nutSlashT || 0) > 0) hBase = gg.nutSlashT > 0.12 ? "slash_0" : "slash_1";
    else if ((gg.heroHurtT || 0) > 0) hBase = `hurt_${Math.floor(gg.heroHurtT * 16) % 2}`;
    else if ((gg.parryT || 0) > 0) hBase = gg.parryT > 0.13 ? "parry_0" : "parry_1";
    else if (gg.blocking) {
      if ((gg.blockHitT || 0) > 0) {
        hBase = gg.blockHitT > 0.19 ? "block_hit_0" : gg.blockHitT > 0.09 ? "block_hit_1" : "block_hit_2";
      } else if (Math.abs(gg.vx) > 8 && gg.onGround) {
        hBase = `block_walk_${Math.floor(gg.t * 7.5) % 4}`;
      } else {
        hBase = "block";
      }
    }
    else if (gg.kickT > 0) hBase = "dropkick_0";
    else if (gg.kickCharging) {
      if (!gg.onGround) hBase = gg.vy < 0 ? "kick_charge_air_0" : "kick_charge_air_1";
      else if (Math.abs(gg.vx) > 8) hBase = `kick_charge_walk_${Math.floor(gg.t * 9) % 4}`;
      else hBase = "crouch";
    }
    else if (!gg.onGround) {
      if (gg.jumpsLeft < ggMaxJumps() - 1) hBase = `double_jump_${Math.floor(gg.t * (gg.heroSkin === "crow" ? 12 : 16)) % 4}`;
      else hBase = gg.vy < 0 ? "jump_0" : "fall_0";
    } else if (Math.abs(gg.vx) > 8) {
      hBase = `run_${Math.floor(gg.t * 11) % 4}`;
    } else if (crouchHeld) {
      hBase = "crouch";
    } else {
      hBase = `idle_${Math.floor(gg.t * 5.2) % 4}`;
    }
    let hKey = (hPfx && (gg.heroSkin === "nut" ? imgs[`gg_nut_${hPfx}${hBase}`] : imgs[`gg_hero_${hPfx}${hBase}`])) ? `${hPfx}${hBase}` : hBase;
    if (gg.phase === "last_stand") {
      if (gg.lastStandT < 0.82) hKey = imgs["gg_hero_ls_aura_0"] ? "ls_aura_0" : "ko";
      else hKey = imgs["gg_hero_ls_aura_1"] ? (Math.floor(gg.lastStandT * 8) % 2 === 0 ? "ls_aura_1" : "ls_idle_1") : "victory_0";
      const lp = Math.min(1, gg.lastStandT / 0.82);
      const outA = Math.max(0, Math.min(1, (2.65 - gg.lastStandT) / 0.70));
      const isCrowLs = gg.heroSkin === "crow";
      ctx.fillStyle = isCrowLs ? `rgba(26,0,5,${0.56 * outA})` : `rgba(16,8,0,${0.42 * outA})`; ctx.fillRect(-320, -200, GG_ARENA_W + 640, CAM_H + 400);
      const bw = (18 + lp * 44) * (0.85 + 0.15 * Math.sin(gg.lastStandT * 16));
      ctx.fillStyle = isCrowLs ? `rgba(242,20,51,${0.36 * outA})` : `rgba(255,224,87,${0.30 * outA})`; ctx.fillRect(gg.px - bw / 2, 0, bw, gg.py + 24);
      ctx.fillStyle = isCrowLs ? `rgba(255,184,199,${0.44 * outA})` : `rgba(255,250,209,${0.44 * outA})`; ctx.fillRect(gg.px - bw * 0.24, 0, bw * 0.48, gg.py + 24);
      ctx.fillStyle = isCrowLs ? `rgba(242,20,51,${0.30 * outA})` : `rgba(255,219,61,${0.26 * outA})`; ctx.beginPath(); ctx.arc(gg.px, gg.py - 4, 26 + lp * 20, 0, Math.PI * 2); ctx.fill();

      // Zeike appears beside the hero & throws the spinning glowing Orange!
      const zSide = gg.px > GG_ARENA_W * 0.5 ? -1 : 1;
      const zx = gg.px + zSide * 66;
      const zy = gg.py - 24 + Math.sin(gg.lastStandT * 3.8) * 3.5;
      const zA = Math.min(1, gg.lastStandT / 0.28) * outA;
      ctx.fillStyle = `rgba(115,235,255,${0.18 * zA})`; ctx.beginPath(); ctx.arc(zx, zy, 28 + Math.sin(gg.lastStandT * 6) * 3, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = `rgba(255,209,77,${0.24 * zA})`; ctx.beginPath(); ctx.arc(zx, zy, 18, 0, Math.PI * 2); ctx.fill();
      const zkKey = gg.lastStandT < 0.48 ? "zeike_hold" : gg.lastStandT < 0.88 ? "zeike_drop" : (Math.floor(gg.lastStandT * 4) % 2 === 0 ? "zeike_idle_0" : "zeike_idle_1");
      if (imgs[zkKey] && imgs[zkKey].naturalWidth) drawGGSpr(imgs[zkKey], zx, zy, zSide > 0, 0.92, zA);
      // Zeike's speech bubble: "Это не конец пути, вставай."
      if (gg.lastStandT >= 0.10 && gg.lastStandT < 2.25) {
        const zbA = Math.min(1, (gg.lastStandT - 0.10) / 0.18) * Math.min(1, (2.25 - gg.lastStandT) / 0.35);
        const zbw = 132, zbh = 18, zbx = zx - zbw / 2, zby = zy - 48;
        ctx.fillStyle = `rgba(15,8,26,${0.92 * zbA})`; ctx.fillRect(zbx, zby, zbw, zbh);
        ctx.strokeStyle = `rgba(255,219,82,${0.96 * zbA})`; ctx.lineWidth = 1.3; ctx.strokeRect(zbx, zby, zbw, zbh);
        ctx.fillStyle = `rgba(255,247,219,${zbA})`; ctx.font = "bold 7px monospace"; ctx.textAlign = "center";
        ctx.fillText(gg.heroSkin === "crow" ? "Держи тьму в узде, Ворон!" : "Это не конец пути, вставай.", zx, zby + 11.5);
      }
      // Orange held by Zeike -> thrown in a spinning parabolic arc into the hero!
      if (gg.lastStandT < 0.84) {
        let ox = zx - zSide * 14, oy = zy - 18, orot = 0;
        if (gg.lastStandT >= 0.48) {
          const thu = Math.min(1, (gg.lastStandT - 0.48) / 0.34);
          ox = (zx - zSide * 14) + (gg.px - (zx - zSide * 14)) * thu;
          oy = (zy - 18) + (gg.py - 4 - (zy - 18)) * thu - Math.sin(thu * Math.PI) * 44;
          orot = thu * Math.PI * 4;
        }
        ctx.fillStyle = `rgba(255,199,41,${0.52 * zA})`; ctx.beginPath(); ctx.arc(ox, oy, 16 + Math.sin(gg.lastStandT * 14) * 2.5, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = `rgba(255,245,184,${0.65 * zA})`; ctx.beginPath(); ctx.arc(ox, oy, 10, 0, Math.PI * 2); ctx.fill();
        if (imgs["giant_orange"] && imgs["giant_orange"].naturalWidth) {
          ctx.save(); ctx.globalAlpha = zA; ctx.translate(ox, oy); ctx.rotate(orot);
          const ow = imgs["giant_orange"].width * 0.44, oh = imgs["giant_orange"].height * 0.44;
          ctx.drawImage(imgs["giant_orange"], Math.round(-ow / 2), Math.round(-oh / 2), Math.round(ow), Math.round(oh));
          ctx.restore();
        } else { ctx.fillStyle = `rgba(255,148,20,${zA})`; ctx.beginPath(); ctx.arc(ox, oy, 9, 0, Math.PI * 2); ctx.fill(); }
        ctx.strokeStyle = `rgba(255,245,133,${0.85 * zA})`; ctx.lineWidth = 1.6;
        ctx.beginPath(); ctx.arc(ox, oy, 13 + Math.sin(gg.lastStandT * 10) * 2, 0, Math.PI * 2); ctx.stroke();
      }
    }
    if (gg.lastStandActive && gg.invuln > 0) {
      ctx.fillStyle = "rgba(255,224,64,0.34)"; ctx.beginPath(); ctx.arc(gg.px, gg.py, 20 + Math.sin(gg.t * 14) * 2.5, 0, Math.PI * 2); ctx.fill();
      ctx.strokeStyle = "rgba(255,245,158,0.78)"; ctx.lineWidth = 1.8; ctx.beginPath(); ctx.arc(gg.px, gg.py, 18, 0, Math.PI * 2); ctx.stroke();
    }
    if (gg.dashT > 0) { ctx.fillStyle = "rgba(115,245,255,0.38)"; ctx.beginPath(); ctx.arc(gg.px, gg.py, 18, 0, Math.PI * 2); ctx.fill(); }
    if (gg.kickT > 0) {
      const kd = gg.kickDmg || 2;
      ctx.fillStyle = kd === 4 ? "rgba(255,235,61,0.48)" : "rgba(255,97,118,0.34)";
      ctx.beginPath(); ctx.arc(gg.px, gg.py, 16 + (kd - 2) * 3, 0, Math.PI * 2); ctx.fill();
      ctx.strokeStyle = "rgba(255,245,148,0.72)"; ctx.lineWidth = 1.6;
      ctx.beginPath(); ctx.arc(gg.px, gg.py, 17 + (kd - 2) * 2.5, 0, Math.PI * 2); ctx.stroke();
    }
    if (gg.kickCharging) {
      const ch = gg.kickCharge || 0;
      const cc = ch >= 0.62 ? "#fff047" : ch >= 0.30 ? "#ff9e3d" : "#ff6b80";
      ctx.fillStyle = cc + "38"; ctx.beginPath(); ctx.arc(gg.px, gg.py, 12 + ch * 10, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = "rgba(0,0,0,0.85)"; ctx.fillRect(gg.px - 16, gg.py - 27, 32, 4.5);
      ctx.fillStyle = cc; ctx.fillRect(gg.px - 15, gg.py - 26, 30 * ch, 2.5);
      ctx.fillStyle = "rgba(255,255,255,0.7)"; ctx.fillRect(gg.px - 6, gg.py - 27, 1, 4.5); ctx.fillRect(gg.px + 3.6, gg.py - 27, 1, 4.5);
      if (ch >= 0.62) { ctx.fillStyle = "#fff561"; ctx.font = "bold 7px monospace"; ctx.textAlign = "center"; ctx.fillText("MAX 4!", gg.px, gg.py - 30); }
    }
    const wx = gg.px + (gg.webWiggle || 0);
    if (gg.blocking) {
      const bht = gg.blockHitT || 0;
      const bHit = bht > 0;
      ctx.save();
      ctx.strokeStyle = bht > 0.14 ? "rgba(199,250,255,0.72)" : bHit ? "rgba(165,248,255,0.48)" : "rgba(140,245,255,0.34)";
      ctx.lineWidth = bHit ? 2.8 : 1.8;
      ctx.beginPath();
      ctx.arc(gg.px + gg.facing * 6, gg.py - 2, bht > 0.14 ? 16.5 : bHit ? 14 : 12, gg.facing >= 0 ? -Math.PI * 0.45 : Math.PI * 0.55, gg.facing >= 0 ? Math.PI * 0.45 : Math.PI * 1.45);
      ctx.stroke();
      ctx.restore();
    }
    const hurtJx = (gg.heroHurtT || 0) > 0 ? Math.sin(gg.t * 70) * 1.4 : 0;
    const hAlpha = gg.invuln > 0 && gg.phase === "fight" && Math.floor(gg.t * 20) % 2 === 0 ? 0.42 : 1.0;
    ctx.save();
    if ((gg.heroHurtT || 0) > 0 && Math.floor(gg.t * 24) % 2 === 0) ctx.filter = "brightness(1.14) saturate(1.2)";
    drawGGHeroSpr(hKey, wx + hurtJx, gg.py, gg.facing < 0, 1.0, hAlpha);
    // 1x1x1x1 Rotten Zombies, Mass Infection crescent waves & Entanglement Venomshank swords!
    if (gg.oneXMinions) for (const z of gg.oneXMinions) {
      const zim = imgs[`gg_1x_minion_${Math.floor(gg.t * 7) % 2}`];
      if (zim && zim.naturalWidth) drawGGSpr(zim, z.x, z.y, z.facing < 0, 1.0, 0.95);
      const zmhp = Math.max(1, z.maxHp || 5), zhp = Math.max(0, Math.min(zmhp, z.hp));
      ctx.fillStyle = "rgba(13,26,15,0.88)"; ctx.fillRect(z.x - 11, z.y - 21, 22, 3);
      ctx.fillStyle = "#47ff6b"; ctx.fillRect(z.x - 10, z.y - 20, 20 * zhp / zmhp, 1.5);
    }
    if (gg.oneXWaves) for (const w of gg.oneXWaves) {
      const wim = imgs[`gg_1x_wave_${Math.floor(gg.t * 14) % 2}`];
      if (wim && wim.naturalWidth) drawGGSpr(wim, w.x, w.y, w.dir < 0, 1.08, 0.96);
    }
    if (gg.oneXSwords) for (const sw of gg.oneXSwords) {
      const sim = imgs["gg_1x_sword"];
      if (sim && sim.naturalWidth) drawGGSpr(sim, sw.x, sw.y, sw.dir < 0, 1.0, 0.98);
    }
    // Dynamic Sega Genesis 16-bit SPRITE saber slash animation (and rapid spin during "НА ТАРАН!")
    if (gg.heroSkin === "nut" && ((gg.nutSlashT || 0) > 0 || (gg.nutRamT || 0) > 0)) {
      const isS = (gg.nutSlashT || 0) > 0;
      const sd = isS ? (gg.nutSlashDir || gg.facing) : (gg.nutRamDir || gg.facing);
      const prog = isS ? Math.max(0, Math.min(1, 1 - gg.nutSlashT / 0.26)) : ((gg.t * 11.0) % 1);
      const fidx = Math.max(0, Math.min(3, Math.floor(prog * 4)));
      const sfxIm = imgs[`gg_nut_slash_fx_${fidx}`];
      ctx.save();
      if (sfxIm && sfxIm.naturalWidth) {
        if (gg.extStore && gg.extStore.fx_skin && gg.extStore.fx_skin !== "default") {
          const hues = { crimson: "hue-rotate(-10deg) saturate(1.4)", gold: "hue-rotate(30deg) brightness(1.15)", neon: "hue-rotate(155deg) saturate(1.4)", void: "hue-rotate(255deg) saturate(1.3)" };
          if (hues[gg.extStore.fx_skin]) ctx.filter = hues[gg.extStore.fx_skin];
        }
        drawGGSpr(sfxIm, gg.px + sd * (isS ? 24 : 16), gg.py - 2, sd < 0, isS ? 1.06 : 0.88, 1.0);
        ctx.filter = "none";
      } else {
        const fade = isS ? Math.max(0, Math.min(1, gg.nutSlashT / 0.14)) : 0.72;
        ctx.strokeStyle = `rgba(255,224,76,${0.86 * fade})`; ctx.lineWidth = 4;
        ctx.beginPath(); ctx.arc(gg.px + sd * 14, gg.py - 2, 42, sd >= 0 ? -1.1 : Math.PI - 1.1, sd >= 0 ? 1.1 : Math.PI + 1.1); ctx.stroke();
      }
      ctx.restore();
    }
    ctx.restore();
    // Wrapped spider-silk cocoon + Left/Right mash struggle meter when webbed!
    if (gg.webT > 0 && gg.phase === "fight") {
      ctx.strokeStyle = "rgba(242,245,255,0.92)"; ctx.lineWidth = 1.8;
      ctx.beginPath();
      ctx.moveTo(wx - 13, gg.py - 10); ctx.lineTo(wx + 13, gg.py + 9);
      ctx.moveTo(wx + 13, gg.py - 10); ctx.lineTo(wx - 13, gg.py + 9);
      ctx.moveTo(wx - 15, gg.py); ctx.lineTo(wx + 15, gg.py + 1);
      ctx.moveTo(wx - 11, gg.py + 5); ctx.lineTo(wx + 11, gg.py + 4);
      ctx.stroke();
      ctx.strokeStyle = "rgba(230,224,255,0.65)"; ctx.lineWidth = 1.2;
      ctx.beginPath();
      ctx.moveTo(wx - 10, gg.py + 14); ctx.lineTo(wx - 22, gg.py + 16);
      ctx.moveTo(wx + 10, gg.py + 14); ctx.lineTo(wx + 22, gg.py + 16);
      ctx.stroke();
      ctx.fillStyle = "rgba(0,0,0,0.88)"; ctx.fillRect(wx - 18, gg.py - 30, 36, 5);
      ctx.fillStyle = "#bff5ff"; ctx.fillRect(wx - 17, gg.py - 29, 34 * Math.min(1, gg.webBreak || 0), 3);
      const fl = gg.webLastDir !== -1;
      ctx.font = "bold 7px monospace"; ctx.textAlign = "center";
      ctx.fillStyle = fl ? "#fff56b" : "#a6a6b8"; ctx.fillText("←A", wx - 16, gg.py - 33);
      ctx.fillStyle = !fl ? "#fff56b" : "#a6a6b8"; ctx.fillText("D→", wx + 16, gg.py - 33);
    }

    // Particles & small flying red hero blood droplets (never stain surfaces!)
    for (const pt of gg.particles) {
      ctx.globalAlpha = Math.max(0, pt.life / pt.max); ctx.fillStyle = pt.col;
      ctx.fillRect(pt.x - pt.s / 2, pt.y - pt.s / 2, pt.s, pt.s);
    }
    if (gg.heroBlood && gg.heroBlood.length) {
      for (const bd of gg.heroBlood) {
        ctx.globalAlpha = Math.max(0, bd.life / bd.max); ctx.fillStyle = bd.col;
        ctx.fillRect(bd.x - bd.s / 2, bd.y - bd.s / 2, bd.s, bd.s);
      }
    }
    ctx.globalAlpha = 1;

    ctx.font = "bold 8px monospace"; ctx.textAlign = "center";
    for (const pp of gg.popups) { ctx.fillStyle = pp.col; ctx.fillText(pp.txt, pp.x, pp.y); }
    for (const sb of gg.speechBubbles) {
      const sba = Math.max(0, Math.min(1, sb.life / Math.max(0.3, sb.max)));
      const bw = Math.min(156, Math.max(48, sb.txt.length * 4.7 + 12)), bh = 15;
      const bx = Math.min(GG_ARENA_W - bw - 6, Math.max(6, sb.x - bw / 2));
      const by = Math.min(GG_FLOOR_Y - 38, Math.max(26, sb.y - bh));
      ctx.globalAlpha = sba;
      ctx.fillStyle = "rgba(15,10,30,0.92)"; ctx.fillRect(bx, by, bw, bh);
      ctx.strokeStyle = sb.col; ctx.lineWidth = 1.2; ctx.strokeRect(bx, by, bw, bh);
      ctx.fillStyle = "#fff"; ctx.font = "bold 7px monospace"; ctx.textAlign = "center";
      ctx.fillText(sb.txt, bx + bw / 2, by + 10);
    }
    ctx.globalAlpha = 1;

    if (arena === "backrooms" && (gg.backroomsDim || 0) > 0.01) {
      ctx.fillStyle = `rgba(20,15,5,${Math.min(0.62, gg.backroomsDim)})`;
      ctx.fillRect(-320, -200, GG_ARENA_W + 640, CAM_H + 400);
    }

    ctx.restore(); // pop camera zoom before HUD / vignette!

    if (gg.phase === "fight" || gg.phase === "sandbox") {
      ctx.filter = "none";
      if (gg.waveEvent === "blackout") {
        // Pitch-black darkness via offscreen mask: ONLY the hero emits light; zero sweeping beams!
        if (!gg.darkCanvas) {
          gg.darkCanvas = document.createElement("canvas");
          gg.darkCanvas.width = CAM_W;
          gg.darkCanvas.height = CAM_H;
          gg.darkCtx = gg.darkCanvas.getContext("2d");
        }
        const z = (gg.camZoom || 1.0) * pz;
        const cfx = (gg.camFocusX || CAM_W / 2) + ppx, cfy = (gg.camFocusY || CAM_H / 2) + ppy;
        const hxS = CAM_W / 2 + (gg.px - cfx) * z;
        const hyS = CAM_H / 2 + (gg.py - cfy) * z;
        const dctx = gg.darkCtx;
        dctx.globalCompositeOperation = "source-over";
        dctx.fillStyle = "#000000";
        dctx.fillRect(0, 0, CAM_W, CAM_H);
        dctx.globalCompositeOperation = "destination-out";
        const grB = dctx.createRadialGradient(hxS, hyS, 28 * z, hxS, hyS, 104 * z);
        grB.addColorStop(0, "rgba(0,0,0,1)");
        grB.addColorStop(0.45, "rgba(0,0,0,0.88)");
        grB.addColorStop(1, "rgba(0,0,0,0)");
        dctx.fillStyle = grB;
        dctx.beginPath(); dctx.arc(hxS, hyS, 106 * z, 0, Math.PI * 2); dctx.fill();
        dctx.globalCompositeOperation = "source-over";
        ctx.drawImage(gg.darkCanvas, 0, 0);
        // Subtle warm light halo strictly around the hero
        ctx.fillStyle = "rgba(255,240,204,0.08)";
        ctx.beginPath(); ctx.arc(hxS, hyS, 34 * z, 0, Math.PI * 2); ctx.fill();
        // EXACT lore-colored enemy eyes anchored to each living enemy's true sprite eye position!
        const eyeMap = (window.GG_EXT && window.GG_EXT.ENEMY_EYES) || {};
        for (const e of gg.enemies) {
          if (e.dead) continue;
          const info = eyeMap[e.id] || { dx: 2.0, dy: -3.2, col: "#ffd940", mode: "one" };
          const eDir = e.dir < 0 ? -1 : 1;
          const eSc = e.elite ? 1.28 : 1.0;
          const eYOff = e.elite ? -4 : 0;
          const baseX = CAM_W / 2 + (e.x - cfx) * z;
          const baseY = CAM_H / 2 + (e.y - cfy) * z;
          const exS = baseX + info.dx * eDir * eSc * z;
          const eyS = baseY + (info.dy * eSc + eYOff) * z;
          const flick = 0.88 + 0.12 * Math.sin(gg.t * 9 + e.x * 0.11);
          const drawEyeDot = (x0, y0, rCore, rGlow) => {
            ctx.save();
            ctx.globalAlpha = 0.28 * flick; ctx.fillStyle = info.col;
            ctx.beginPath(); ctx.arc(x0, y0, rGlow, 0, Math.PI * 2); ctx.fill();
            ctx.globalAlpha = 0.98;
            ctx.beginPath(); ctx.arc(x0, y0, rCore, 0, Math.PI * 2); ctx.fill();
            ctx.restore();
          };
          if (info.mode === "four") {
            const c4x = baseX + (info.dx - 0.6) * eDir * eSc * z;
            for (const [ox, oy] of [[-1, -1.2], [1, -1.2], [-1, 0.8], [1, 0.8]]) {
              drawEyeDot(c4x + ox * eDir * eSc * z, eyS + oy * eSc * z, 0.95 * eSc * z, 2.3 * eSc * z);
            }
          } else if (info.mode === "six") {
            drawEyeDot(exS, eyS, 1.45 * eSc * z, 3.8 * eSc * z);
            ctx.fillStyle = "rgba(255,255,255,0.92)";
            ctx.fillRect(exS + 0.2 * eDir * z, eyS - 0.9 * z, 0.9 * z, 0.9 * z);
            const c6x = baseX + (info.dx - 0.6) * eDir * eSc * z;
            for (const [ox, oy] of [[-2.4, -2.0], [-2.0, 1.0], [1.0, -2.8], [2.8, -1.8]]) {
              drawEyeDot(c6x + ox * eDir * eSc * z, eyS + oy * eSc * z, 0.72 * eSc * z, 1.9 * eSc * z);
            }
          } else if (info.mode === "slit") {
            ctx.save();
            ctx.globalAlpha = 0.28 * flick; ctx.fillStyle = info.col;
            ctx.beginPath(); ctx.arc(exS, eyS, 3.6 * eSc * z, 0, Math.PI * 2); ctx.fill();
            ctx.globalAlpha = 0.98;
            ctx.fillRect(exS - 0.7 * eSc * z, eyS - 1.7 * eSc * z, 1.4 * eSc * z, 3.4 * eSc * z);
            ctx.restore();
          } else {
            drawEyeDot(exS, eyS, 1.45 * eSc * z, 4.0 * eSc * z);
            ctx.fillStyle = "rgba(255,255,255,0.85)";
            ctx.fillRect(exS - 0.4 * z, eyS - 0.9 * z, 0.9 * z, 0.9 * z);
          }
        }
      } else if (gg.waveEvent === "blood_rain") {
        ctx.fillStyle = "rgba(115,5,18,0.16)"; ctx.fillRect(0, 0, CAM_W, CAM_H);
      }
      if ((gg.traumaA || 0) > 0.05) {
        const bp = 0.72 + 0.28 * Math.pow(Math.abs(Math.sin(gg.t * 4.4)), 3);
        const ta = gg.traumaA * bp * 0.42;
        ctx.fillStyle = `rgba(179,10,20,${ta})`;
        ctx.fillRect(0, 0, CAM_W, 18); ctx.fillRect(0, CAM_H - 18, CAM_W, 18);
        ctx.fillRect(0, 0, 22, CAM_H); ctx.fillRect(CAM_W - 22, 0, 22, CAM_H);
      }
      const sri = window.GG_EXT ? window.GG_EXT.styleRankIdx(gg.stylePts || 0) : 0;
      if (sri >= 4 && gg.phase === "fight") {
        ctx.strokeStyle = sri >= 5 ? `rgba(255,61,102,${0.32 + 0.14 * Math.sin(gg.t * 9)})` : `rgba(255,214,66,${0.22 + 0.10 * Math.sin(gg.t * 7)})`;
        ctx.lineWidth = sri >= 5 ? 4 : 3; ctx.strokeRect(2, 2, CAM_W - 4, CAM_H - 4);
      }
      if (gg.phase === "sandbox" && !(gg.paused && gg.photoHideHud)) drawGGSandboxUI();
      if (gg.frostT > 0) { ctx.strokeStyle = "rgba(140,240,255,0.28)"; ctx.lineWidth = 8; ctx.strokeRect(4, 4, CAM_W - 8, CAM_H - 8); }
      if (gg.webT > 0) {
        ctx.strokeStyle = "rgba(242,247,255,0.24)"; ctx.lineWidth = 1.5;
        for (let i = 0; i < 6; i++) { ctx.beginPath(); ctx.moveTo(0, i * 54); ctx.lineTo(CAM_W, CAM_H - i * 40); ctx.stroke(); }
      }
      if (gg.waveDelayT > 0 && !(gg.paused && gg.photoHideHud)) drawGGIntermissionPreview();
      // Dynamic low-HP grey wash + smooth radial crimson 4-corner vignette pulsing with heartbeat!
      if (danger > 0.02) {
        const isCrit = gg.hp <= Math.floor(ggMaxHp() * 0.25);
        const hb = Math.pow(Math.max(0, Math.sin(gg.t * 5.2)), 8) + 0.55 * Math.pow(Math.max(0, Math.sin(gg.t * 5.2 - 0.58)), 10);
        const desatA = Math.min(0.42, danger * danger * 0.28 + (isCrit ? hb * 0.08 : 0));
        ctx.fillStyle = `rgba(72,72,82,${desatA})`; ctx.fillRect(0, 0, CAM_W, CAM_H);
        const vigA = Math.min(0.88, danger * 0.58 + (isCrit ? 0.18 + hb * 0.26 : hb * danger * 0.12));
        const gr = ctx.createRadialGradient(CAM_W / 2, CAM_H / 2, 120 - danger * 55, CAM_W / 2, CAM_H / 2, 345);
        gr.addColorStop(0, "rgba(180,0,16,0)");
        gr.addColorStop(1, `rgba(210,8,20,${vigA})`);
        ctx.fillStyle = gr; ctx.fillRect(0, 0, CAM_W, CAM_H);
        if (isCrit) {
          ctx.fillStyle = `rgba(255,71,87,${0.55 + hb * 0.45})`; ctx.font = "bold 7px monospace"; ctx.textAlign = "left";
          ctx.fillText("КРИТ. HP!", 8, 254);
        }
      }
      if (gg.heroSkin === "1x") {
        if ((gg.oneXEyeT || 0) > 0) {
          ctx.fillStyle = `rgba(191,15,36,${0.12 + 0.06 * Math.sin(gg.t * 14)})`; ctx.fillRect(0, 0, CAM_W, CAM_H);
          ctx.strokeStyle = "rgba(255,30,56,0.42)"; ctx.lineWidth = 8; ctx.strokeRect(4, 4, CAM_W - 8, CAM_H - 8);
        }
        const chips = [
          ["[Z]МАСС", gg.oneXMassCd || 0, "#42ff6b"],
          ["[X]ЦЕПЬ", gg.oneXEntangleCd || 0, "#8cff9e"],
          ["[F]ГЛАЗ", gg.oneXEyeCd || 0, "#ff425c"],
          ["[Q]ЗОМБИ", gg.energy >= 100 ? 0 : 1, "#52ff7a"],
        ];
        ctx.textAlign = "center"; ctx.font = "bold 6px monospace";
        chips.forEach((ch, ci) => {
          const cx = 166 + ci * 62;
          const rdy = ch[1] <= 0;
          const cc = rdy ? ch[2] : "#737a85";
          ctx.fillStyle = "rgba(10,20,15,0.88)"; ctx.fillRect(cx, 286, 58, 15);
          ctx.strokeStyle = cc; ctx.lineWidth = 1.2; ctx.strokeRect(cx, 286, 58, 15);
          ctx.fillStyle = cc;
          ctx.fillText(rdy || ci === 3 ? ch[0] : `${ch[0].slice(0, 3)} ${ch[1].toFixed(1)}`, cx + 29, 296);
        });
      }
      if (gg.heroSkin === "nut") {
        drawNutBar(14, 72, gg.hpDisp, ggMaxHp(), true);
        drawNutBar(40, 72, gg.energy, 100, false);
      } else {
        drawMegaManBar(14, 72, gg.hpDisp, ggMaxHp(), gg.heroSkin === "1x" ? "#73ff8c" : "#fff052", gg.heroSkin === "1x" ? "#1aa638" : "#ff6b24", "HP");
        drawMegaManBar(32, 72, gg.energy, 100, gg.heroSkin === "1x" ? "#ff425c" : "#66f5ff", gg.heroSkin === "1x" ? "#a61224" : "#337aff", "EN");
      }
      {
        let fk = "idle_0", bCol = "rgba(107,209,255,0.92)", jx = 0, jy = 0;
        const isLowHp = gg.heroSkin === "nut" ? gg.hp < Math.ceil(ggMaxHp() * 0.5) : (gg.hp < 10);
        const pfxF = (gg.lastStandActive && isLowHp) ? "ls_low_" : gg.lastStandActive ? "ls_" : isLowHp ? "low_" : "";
        if (gg.hp <= 0) { fk = "ko"; bCol = "rgba(148,51,66,0.92)"; }
        else if ((gg.heroHurtT || 0) > 0) {
          fk = (pfxF && ggFaceImg(`${pfxF}hurt`)) ? `${pfxF}hurt` : "hurt";
          bCol = "rgba(255,66,82,0.96)";
          jx = Math.sin(gg.t * 72) * 1.8; jy = Math.cos(gg.t * 58) * 1.0;
        } else if (gg.heroSkin === "1x" && (gg.oneXSummonT || 0) > 0) {
          fk = "summon"; bCol = "rgba(72,255,107,1.0)";
        } else if (gg.heroSkin === "1x" && ((gg.oneXEyeT || 0) > 0 || (gg.oneXEyeAnimT || 0) > 0)) {
          fk = "eye"; bCol = "rgba(255,46,72,1.0)";
        } else if (gg.heroSkin === "nut" && (gg.nutRamT || 0) > 0) {
          fk = (pfxF && ggFaceImg(`${pfxF}parry`)) ? `${pfxF}parry` : "parry";
          bCol = "rgba(255,51,71,1)";
          jx = Math.sin(gg.t * 68) * 1.4;
        } else if (gg.heroSkin === "nut" && (gg.nutSlashT || 0) > 0) {
          fk = (pfxF && ggFaceImg(`${pfxF}kick`)) ? `${pfxF}kick` : "kick";
          bCol = "rgba(255,214,71,1)";
        } else if ((gg.parryT || 0) > 0) {
          fk = (pfxF && ggFaceImg(`${pfxF}parry`)) ? `${pfxF}parry` : "parry";
          bCol = (gg.lastStandActive && !isLowHp) ? "rgba(255,224,82,1)" : (gg.lastStandActive && isLowHp) ? "rgba(255,82,92,1)" : "rgba(115,255,255,1)";
        } else if (gg.blocking) {
          fk = (pfxF && ggFaceImg(`${pfxF}block`)) ? `${pfxF}block` : "block";
          bCol = (gg.blockHitT || 0) > 0 ? "rgba(166,250,255,0.98)" : "rgba(97,224,255,0.92)";
        } else if (gg.kickT > 0 || gg.kickCharging) {
          fk = (pfxF && ggFaceImg(`${pfxF}kick`)) ? `${pfxF}kick` : "kick";
          bCol = (gg.lastStandActive && isLowHp) ? "rgba(255,92,71,0.96)" : "rgba(255,209,71,0.96)";
        } else if ((gg.healT || 0) > 0) {
          fk = gg.lastStandActive ? "ls_heal" : isLowHp ? "low_heal" : "heal";
          bCol = "rgba(97,255,184,0.98)";
        } else if (gg.lastStandActive && isLowHp) { fk = "ls_low"; bCol = "rgba(255,92,56,0.96)"; }
        else if (gg.lastStandActive) {
          fk = Math.floor(gg.t * 4.5) % 2 === 0 ? "ls_0" : "ls_1";
          bCol = "rgba(255,224,77,0.98)";
        } else if (isLowHp) {
          fk = (gg.t % 3.2) > 2.95 ? "low_1" : "low_0";
          const lp = 0.5 + 0.5 * Math.sin(gg.t * 7.5);
          bCol = `rgba(242,${Math.round(51 + lp * 56)},71,0.92)`;
        } else {
          fk = (gg.t % 3.8) > 3.58 ? "idle_1" : "idle_0";
        }
        ctx.fillStyle = "rgba(0,0,0,0.90)"; ctx.fillRect(8.5, 204.5, 39, 39);
        ctx.fillStyle = "rgba(15,13,31,0.94)"; ctx.fillRect(10, 206, 36, 36);
        const fim = ggFaceImg(fk);
        if (fim && fim.naturalWidth) ctx.drawImage(fim, Math.round(12 + jx), Math.round(208 + jy), 32, 32);
        ctx.strokeStyle = bCol; ctx.lineWidth = 1.8; ctx.strokeRect(10, 206, 36, 36);
        ctx.fillStyle = "rgba(255,255,255,0.22)"; ctx.fillRect(12, 208, 32, 1.5);
      }
      const wLbl = gg.timeMoney && gg.phase === "fight" ? "ВРЕМЯ ДЕНЬГИ • ОДИН РАУНД" : gg.phase === "sandbox" ? "ПЕСОЧНИЦА (ПОЛИГОН)" : ((gg.endless && gg.waveNum > GG_TOTAL_WAVES ? `БЕСКОНЕЧНО • ВОЛНА ${gg.waveNum}` : `ВОЛНА ${gg.waveNum} / ${GG_TOTAL_WAVES}`) + (gg.hardMode ? " • HARD" : ""));
      const modTags = [];
      if (gg.phase === "fight" && gg.mods && window.GG_EXT) {
        window.GG_EXT.MOD_ORDER.forEach((mk) => { if (gg.mods[mk]) modTags.push(window.GG_EXT.MOD_DEFS[mk].short); });
      }
      ctx.fillStyle = gg.phase === "sandbox" ? "#8cf5c7" : gg.hardMode ? "#ff576b" : "#ffe073"; ctx.font = "bold 10px monospace"; ctx.textAlign = "left";
      ctx.fillText(`РАЗЛОМ • ${wLbl} • ${gg.score}${modTags.length ? "  [" + modTags.join(" ") + "]" : ""}`, 10, 18);
      if (gg.timeMoney && gg.phase === "fight") {
        const remain = Math.max(0, Math.ceil(gg.timeMoneyTimer));
        const timerText = `${Math.floor(remain / 60)}:${String(remain % 60).padStart(2, "0")}`;
        const urgent = remain <= 15;
        ctx.fillStyle = "rgba(20,10,24,0.92)"; ctx.fillRect(402, 5, 98, 23);
        ctx.strokeStyle = urgent ? "#ff385c" : "#ffd147"; ctx.lineWidth = 1.5; ctx.strokeRect(402, 5, 98, 23);
        ctx.fillStyle = urgent ? "#ff6680" : "#fff0a6"; ctx.font = "bold 14px monospace"; ctx.textAlign = "center";
        ctx.fillText(timerText, 451, 22);
        ctx.fillStyle = "#d8c7ff"; ctx.font = "bold 6px monospace";
        ctx.fillText(`МУЗЫКА ${gg.timeMoneyMusicStage || 3}/3`, 451, 39);
      }
      if (gg.phase === "fight") {
        const eliteBoss = gg.enemies.find((ee) => !ee.dead && ee.elite);
        if (eliteBoss) {
          const eName = (window.GG_EXT && window.GG_EXT.ELITE_TITLES[eliteBoss.id]) || eliteBoss.sp.name.toUpperCase();
          ctx.fillStyle = "rgba(0,0,0,0.85)"; ctx.fillRect(156, 22, 264, 10);
          ctx.fillStyle = "#ffc73d"; ctx.fillRect(158, 24, 260 * Math.max(0, eliteBoss.hp / eliteBoss.maxHp), 6);
          ctx.strokeStyle = "#fff09e"; ctx.lineWidth = 1; ctx.strokeRect(156, 22, 264, 10);
          ctx.textAlign = "center"; ctx.fillStyle = "#ffe89e"; ctx.font = "bold 7px monospace";
          ctx.fillText(`★ ЭЛИТА: ${eName} (${eliteBoss.hp}/${eliteBoss.maxHp})`, CAM_W / 2, 40);
        }
        const srIdx = window.GG_EXT ? window.GG_EXT.styleRankIdx(gg.stylePts || 0) : 0;
        const srDef = (window.GG_EXT && window.GG_EXT.STYLE_RANKS[srIdx]) || { id: "D", col: "#99a3b8", title: "РАЗМИНКА" };
        ctx.fillStyle = "rgba(13,10,23,0.85)"; ctx.fillRect(CAM_W - 64, 22, 54, 24);
        ctx.strokeStyle = srDef.col; ctx.lineWidth = 1.6; ctx.strokeRect(CAM_W - 64, 22, 54, 24);
        ctx.textAlign = "center"; ctx.fillStyle = srDef.col; ctx.font = "bold 14px monospace";
        ctx.fillText(srDef.id, CAM_W - 37, 38);
        ctx.fillStyle = "#eef"; ctx.font = "6px monospace"; ctx.fillText(srDef.title, CAM_W - 37, 44);
      }
      ctx.textAlign = "center";
      if (gg.combo >= 2) { ctx.fillStyle = "#ff6bb8"; ctx.font = "bold 12px monospace"; ctx.fillText(`КОМБО ×${gg.combo}`, CAM_W - 96, 56); }
      ctx.fillStyle = "rgba(214,230,255,0.88)"; ctx.font = "bold 6px monospace";
      ctx.fillText(gg.heroSkin === "nut" ? "A/D: Марш • SPACE: Прыжок • F: ЗАВОД • SHIFT: САБЛЯ • C/X: Выпад • Q: НА ТАРАН! • ESC: Выход" : "A/D: Бег • SPACE: Прыжок • F: БЛОК • C/X/↓+SPACE: Дропкик • SHIFT: PARRY • Q: OVERDRIVE • ESC: Выход", CAM_W / 2, 315);
      if (gg.waveBannerT > 0) {
        const a = Math.min(1, gg.waveBannerT);
        ctx.fillStyle = `rgba(0,0,0,${0.76 * a})`; ctx.fillRect(0, 126, CAM_W, 40);
        ctx.strokeStyle = gg.waveBannerCol; ctx.lineWidth = 2; ctx.globalAlpha = a;
        ctx.beginPath(); ctx.moveTo(0, 126); ctx.lineTo(CAM_W, 126); ctx.moveTo(0, 166); ctx.lineTo(CAM_W, 166); ctx.stroke();
        ctx.fillStyle = gg.waveBannerCol; ctx.font = "bold 19px monospace";
        ctx.fillText(gg.waveBannerTxt, CAM_W / 2, 152);
        ctx.globalAlpha = 1;
      }
    }

    if (gg.phase === "setup") {
      drawGGSetupOverlay();
    }
    if (gg.phase === "time_money_result") {
      drawGGTimeMoneyResult();
    }

    if (gg.phase === "cutscene") {
      ctx.fillStyle = "#000"; ctx.fillRect(0, 0, CAM_W, 42); ctx.fillRect(0, CAM_H - 102, CAM_W, 102);
      const d = ggActiveDlg()[gg.dlgIdx];
      ctx.fillStyle = "rgba(13,10,23,0.96)"; ctx.fillRect(44, CAM_H - 90, CAM_W - 88, 76);
      ctx.strokeStyle = d.col; ctx.lineWidth = 2; ctx.strokeRect(44, CAM_H - 90, CAM_W - 88, 76);
      const pImg = d.who === "hero" ? ggHeroImg("idle_0") : imgs[`gunsaw_${d.who}_alert`];
      drawGGSpr(pImg, 82, CAM_H - 52, false, 1.9);
      ctx.textAlign = "left"; ctx.fillStyle = d.col; ctx.font = "bold 12px monospace"; ctx.fillText(d.name, 124, CAM_H - 68);
      ctx.fillStyle = "#fff"; ctx.font = "9px monospace";
      const sub = d.txt.slice(0, Math.floor(gg.dlgChars));
      const words = sub.split(" "); let line = "", ly = CAM_H - 50;
      for (const w of words) {
        if ((line + w).length > 52) { ctx.fillText(line, 124, ly); line = w + " "; ly += 12; }
        else line += w + " ";
      }
      ctx.fillText(line, 124, ly);
      ctx.fillStyle = "#bfcce8"; ctx.font = "7px monospace"; ctx.fillText("SPACE / клик — далее   •   ESC — выход", 340, CAM_H - 20);
    }

    if (gg.phase === "last_stand") {
      ctx.filter = "none";
      ctx.textAlign = "center"; ctx.fillStyle = "#ffe652"; ctx.font = "bold 16px monospace";
      ctx.fillText(gg.lastStandT >= 0.72 ? "ПОСЛЕДНИЙ СТЕНД!" : "СВЯТОЙ АПЕЛЬСИН...", CAM_W / 2, 52);
      if (gg.lastStandT >= 0.72) {
        ctx.fillStyle = "#fffacc"; ctx.font = "bold 9px monospace";
        ctx.fillText("HP ВОССТАНОВЛЕНО  •  НЕУЯЗВИМОСТЬ 3с", CAM_W / 2, 72);
      }
    }

    if (gg.phase === "win") {
      ctx.fillStyle = "rgba(16,12,5,0.78)"; ctx.fillRect(0, 0, CAM_W, CAM_H);
      const wPfx = (gg.lastStandActive && gg.hp < 10) ? "ls_low_" : gg.lastStandActive ? "ls_" : gg.hp < 10 ? "low_" : "";
      const vk = `${wPfx}victory_${Math.floor(gg.t * 4.5) % 2}`;
      drawGGSpr(imgs[`gg_hero_${vk}`] ? ggHeroImg(vk) : ggHeroImg("victory_0"), 288, 108, false, 2.2);
      ctx.textAlign = "center"; ctx.fillStyle = "#ffeb59"; ctx.font = "bold 20px monospace"; ctx.fillText("РАЗЛОМ ГАНСО ЗАКРЫТ!", CAM_W / 2, 168);
      drawGGRunSummaryCard(182, true);
      ctx.fillStyle = "#d9e6ff"; ctx.font = "9px monospace"; ctx.fillText("R — заново  •  B — Бесконечный режим  •  G — глорикиллы  •  ESC — выход", CAM_W / 2, 306);
    }

    if (gg.phase === "gameover") {
      const gkd = GG_GLORY_KILLS[gg.gkSpecies];
      const cx = CAM_W / 2;
      const gt = gg.goT || 0;
      const floorTop = 192;
      const floorHeroY = 236;
      const ceilY = 102;
      const swing = Math.sin(gt * 1.15) * 0.075;
      const flk = 0.90 + 0.10 * Math.sin(gt * 13.0) * Math.sin(gt * 3.7);

      // 1. Pitch-dark room wall & ceiling beam
      ctx.fillStyle = "#05050a"; ctx.fillRect(0, 0, CAM_W, CAM_H);
      ctx.fillStyle = "#0a080f"; ctx.fillRect(0, ceilY, CAM_W, floorTop - ceilY);
      ctx.strokeStyle = "rgba(18,15,26,0.65)"; ctx.lineWidth = 1;
      for (let wx = 36; wx < CAM_W; wx += 72) {
        ctx.beginPath(); ctx.moveTo(wx, ceilY); ctx.lineTo(wx, floorTop); ctx.stroke();
      }
      ctx.strokeStyle = "rgba(36,31,51,0.90)"; ctx.lineWidth = 2;
      ctx.beginPath(); ctx.moveTo(0, ceilY); ctx.lineTo(CAM_W, ceilY); ctx.stroke();
      ctx.strokeStyle = "rgba(41,36,56,0.85)"; ctx.lineWidth = 1.5;
      ctx.beginPath(); ctx.moveTo(0, floorTop); ctx.lineTo(CAM_W, floorTop); ctx.stroke();

      // 2. Perspective checkered floor (edge-to-edge) lit warmly under the hanging lamp cone!
      const lampFx = cx + Math.sin(swing) * 185;
      const rows = 9, cols = 18;
      for (let r = 0; r < rows; r++) {
        const t0 = r / rows, t1 = (r + 1) / rows;
        const y0 = floorTop + (CAM_H - floorTop) * Math.pow(t0, 1.48);
        const y1 = floorTop + (CAM_H - floorTop) * Math.pow(t1, 1.48);
        const hw0 = 310 + t0 * 260, hw1 = 310 + t1 * 260;
        for (let c = 0; c < cols; c++) {
          const u0 = (c / cols) * 2 - 1, u1 = ((c + 1) / cols) * 2 - 1;
          const x00 = cx + u0 * hw0, x01 = cx + u1 * hw0;
          const x10 = cx + u0 * hw1, x11 = cx + u1 * hw1;
          const midX = (x00 + x01 + x10 + x11) * 0.25, midY = (y0 + y1) * 0.5;
          const dLit = Math.max(0, Math.min(1, 1 - Math.hypot((midX - lampFx) / 145, (midY - 232) / 86)));
          const isLight = (r + c) % 2 === 0;
          const bv = isLight ? 0.13 : 0.06;
          const lr = Math.min(255, Math.round((bv + dLit * (isLight ? 0.28 : 0.12)) * flk * 255));
          const lg = Math.min(255, Math.round((bv * 0.94 + dLit * (isLight ? 0.22 : 0.09)) * flk * 255));
          const lb = Math.min(255, Math.round((bv * 1.15 + dLit * (isLight ? 0.11 : 0.05)) * flk * 255));
          ctx.fillStyle = `rgb(${lr},${lg},${lb})`;
          ctx.beginPath(); ctx.moveTo(x00, y0); ctx.lineTo(x01, y0); ctx.lineTo(x11, y1); ctx.lineTo(x10, y1); ctx.closePath(); ctx.fill();
        }
      }

      // 3. Falling -> lying flat Hero on checkered floor under lamp!
      const fallU = Math.min(1, gt / 0.42);
      const heroY = -28 + (floorHeroY + 28) * (fallU * fallU);
      const heroRot = fallU < 1 ? (-18 + (-88 - -18) * Math.min(1, fallU * 1.15)) : -88;
      const shSc = Math.max(0.18, Math.min(1, fallU));
      ctx.save(); ctx.translate(cx, floorHeroY + 10); ctx.scale(1, 0.36);
      ctx.fillStyle = `rgba(0,0,0,${0.62 * shSc})`;
      ctx.beginPath(); ctx.arc(0, 0, 24 * shSc, 0, Math.PI * 2); ctx.fill();
      ctx.restore();
      const koPfx = (gg.lastStandActive && gg.hp < 10) ? "ls_low_" : gg.lastStandActive ? "ls_" : gg.hp < 10 ? "low_" : "";
      const koIm = imgs[`gg_hero_${koPfx}ko`] || imgs.gg_hero_ko;
      ctx.save();
      ctx.filter = `brightness(${(0.95 * flk).toFixed(2)}) sepia(${(0.18 * flk).toFixed(2)})`;
      drawGGSprRot(koIm, cx, heroY, false, 1.32, heroRot, 1.0);
      ctx.restore();
      for (const p of (gg.goDust || [])) {
        ctx.globalAlpha = Math.max(0, Math.min(1, p.life / p.max));
        ctx.fillStyle = p.col;
        ctx.fillRect(p.x - p.s * 0.5, p.y - p.s * 0.5, p.s, p.s);
      }
      ctx.globalAlpha = 1;

      // 4. Swinging Hanging Lamp (drops cleanly from ceiling beam) + Volumetric Warm Spotlight Cone + Dust Motes!
      const lx = cx + Math.sin(swing) * 44;
      const lampEndX = cx + Math.sin(swing) * 52;
      ctx.fillStyle = "#3d3d4d"; ctx.fillRect(cx - 5, ceilY - 2, 10, 4);
      ctx.strokeStyle = "#525261"; ctx.lineWidth = 2;
      ctx.beginPath(); ctx.moveTo(cx, ceilY); ctx.lineTo(lx, 134); ctx.stroke();
      const cg = ctx.createLinearGradient(lampEndX, 146, lampFx, 294);
      cg.addColorStop(0, `rgba(255,230,158,${(0.24 * flk).toFixed(3)})`);
      cg.addColorStop(1, `rgba(255,199,107,${(0.02 * flk).toFixed(3)})`);
      ctx.fillStyle = cg;
      ctx.beginPath();
      ctx.moveTo(lampEndX - 18, 146); ctx.lineTo(lampEndX + 18, 146);
      ctx.lineTo(lampFx + 148, 294); ctx.lineTo(lampFx - 148, 294);
      ctx.closePath(); ctx.fill();
      if (imgs.hanging_lamp && imgs.hanging_lamp.naturalWidth) {
        drawGGSprRot(imgs.hanging_lamp, lx, 142, false, 1.5, swing * 180 / Math.PI, 1.0);
      }
      ctx.fillStyle = `rgba(255,240,173,${(0.48 * flk).toFixed(3)})`;
      ctx.beginPath(); ctx.arc(lampEndX, 150, 8, 0, Math.PI * 2); ctx.fill();
      for (let m = 0; m < 10; m++) {
        const mph = m * 1.37;
        const my = 160 + ((gt * (6 + (m % 3) * 3) + m * 16) % 108);
        const mx = cx + Math.sin(swing) * my + Math.sin(gt * 0.9 + mph) * (24 + (m % 4) * 14);
        const ma = Math.max(0, (0.18 + 0.22 * Math.sin(gt * 2.4 + mph)) * flk);
        ctx.fillStyle = `rgba(255,235,168,${ma.toFixed(3)})`;
        ctx.fillRect(mx, my, 1.8, 1.8);
      }

      // 5. Outer room vignette
      const vl = ctx.createLinearGradient(0, 0, 126, 0);
      vl.addColorStop(0, "rgba(0,0,0,0.72)"); vl.addColorStop(1, "rgba(0,0,0,0)");
      ctx.fillStyle = vl; ctx.fillRect(0, 0, 126, CAM_H);
      const vr = ctx.createLinearGradient(CAM_W - 126, 0, CAM_W, 0);
      vr.addColorStop(0, "rgba(0,0,0,0)"); vr.addColorStop(1, "rgba(0,0,0,0.72)");
      ctx.fillStyle = vr; ctx.fillRect(CAM_W - 126, 0, 126, CAM_H);

      // 6. Dead portrait (gg_face_ko.png) slides ONLY in this room from HUD spot (10,206) over the timer!
      const slP = Math.min(1, gt / 0.92);
      const slE = 1 - Math.pow(1 - slP, 3);
      const fpSz = 36 + (44 - 36) * slE;
      const fpX = 10 + (cx - 22 - 10) * slE;
      const fpY = 206 + (14 - 206) * slE;
      ctx.fillStyle = "rgba(0,0,0,0.92)"; ctx.fillRect(fpX - 2, fpY - 2, fpSz + 4, fpSz + 4);
      ctx.fillStyle = "rgba(20,8,13,0.96)"; ctx.fillRect(fpX, fpY, fpSz, fpSz);
      if (ggFaceImg("ko") && ggFaceImg("ko").naturalWidth) {
        ctx.drawImage(ggFaceImg("ko"), fpX + 2, fpY + 2, fpSz - 4, fpSz - 4);
      }
      ctx.strokeStyle = `rgba(194,46,61,${(0.80 + 0.20 * Math.sin(gt * 5)).toFixed(2)})`;
      ctx.lineWidth = 1.8; ctx.strokeRect(fpX, fpY, fpSz, fpSz);

      // 7. Countdown timer directly beneath the dead portrait + dark-room captions!
      const uiA = Math.max(0, Math.min(1, (gt - 0.35) / 0.45));
      const tInt = Math.ceil(gg.goTimer || 0);
      ctx.globalAlpha = uiA;
      ctx.textAlign = "center";
      ctx.fillStyle = (gg.goTimer || 0) <= 5 ? "#ff525c" : "#ffe07a";
      ctx.font = "bold 19px monospace";
      ctx.fillText((gg.goTimer || 0) > 0 ? String(tInt).padStart(2, "0") : "00", cx, 77);
      ctx.fillStyle = "#ff7580"; ctx.font = "bold 9px monospace";
      ctx.fillText((gg.goTimer || 0) > 0 ? "ПОРАЖЕНИЕ  •  ПРОДОЛЖИТЬ?" : "GAME OVER", cx, 93);
      const goRs = gg.runStats || { maxCombo: 0, maxRank: 0, kills: 0, overkills: 0, parries: 0 };
      const goSnap = gg.lastRecSnap || { best_wave: gg.bestWave, best_score: gg.score, best_combo: goRs.maxCombo, best_rank: goRs.maxRank };
      const goRk = (window.GG_EXT && window.GG_EXT.STYLE_RANKS[Math.min(5, goRs.maxRank || 0)]) || { id: "D" };
      const goBrk = (window.GG_EXT && window.GG_EXT.STYLE_RANKS[Math.min(5, goSnap.best_rank || 0)]) || { id: "D" };
      ctx.fillStyle = gg.lastRecIsNew ? "#ffe65c" : "#ffe08f"; ctx.font = "7px monospace";
      ctx.fillText(`Волна ${gg.waveNum} • Счёт ${gg.score} • ×${goRs.maxCombo} • Ранг ${goRk.id} • Убито ${goRs.kills} • ОК ${goRs.overkills} • Парри ${goRs.parries}${gg.lastRecIsNew ? "  ★ РЕКОРД!" : ""}`, cx, 263);
      ctx.fillStyle = "#bfeaff"; ctx.font = "7px monospace";
      ctx.fillText(`РЕКОРД: В.${goSnap.best_wave} • ${goSnap.best_score} • ×${goSnap.best_combo} • ${goBrk.id}  |  ${gg.gkSpecies.toUpperCase()}: ${gkd.name}`, cx, 276);
      ctx.fillStyle = "rgba(242,242,255,0.90)"; ctx.font = "8px monospace";
      ctx.fillText(`"${gkd.line}"`, cx, 291);
      ctx.fillStyle = "rgba(214,224,250,0.88)"; ctx.font = "8px monospace";
      ctx.fillText("R — заново  •  G — глорикиллы  •  B — Бескон.  •  ESC — выход", cx, 310);
      ctx.globalAlpha = 1;
    }

    if (gg.phase === "roza_ending") {
      const drawPxHeart = (hx, hy, s, col) => {
        ctx.fillStyle = col;
        ctx.fillRect(hx - s * 2.0, hy - s * 1.5, s * 1.6, s * 1.6);
        ctx.fillRect(hx + s * 0.4, hy - s * 1.5, s * 1.6, s * 1.6);
        ctx.fillRect(hx - s * 2.2, hy - s * 0.4, s * 4.4, s * 1.4);
        ctx.fillRect(hx - s * 1.5, hy + s * 0.8, s * 3.0, s * 1.1);
        ctx.fillRect(hx - s * 0.7, hy + s * 1.7, s * 1.4, s * 0.9);
      };
      const drawRBubble = (bx0, by0, txt, bCol, alpha = 1) => {
        if (alpha <= 0.02) return;
        const bw = Math.max(56, Math.min(210, txt.length * 5.6 + 16));
        const bh = 18;
        const bx = Math.max(8, Math.min(CAM_W - bw - 8, bx0 - bw / 2));
        const by = Math.max(12, Math.min(CAM_H - 30, by0 - bh));
        ctx.save(); ctx.globalAlpha = alpha;
        ctx.fillStyle = "rgba(20,10,31,0.92)"; ctx.fillRect(bx, by, bw, bh);
        ctx.strokeStyle = bCol; ctx.lineWidth = 1.5; ctx.strokeRect(bx, by, bw, bh);
        ctx.textAlign = "center"; ctx.fillStyle = "#fff5fa"; ctx.font = "bold 8px monospace";
        ctx.fillText(txt, bx + bw / 2, by + 12);
        ctx.restore();
      };

      const cx = CAM_W / 2;
      const rt = gg.rozaT || 0;
      const floorTop = 192, floorHeroY = 236, ceilY = 102;
      const swing = Math.sin(rt * 1.45) * 0.085;
      const pinkFlick = (rt < 1.35 && Math.floor(rt * 14) % 3 === 0) ? 0.25 : 0;
      const flk = rt < 1.35 ? (0.86 + 0.14 * Math.sin(rt * 15)) : (0.92 + 0.08 * Math.sin(rt * 7));
      const roseTint = Math.max(0, Math.min(0.28, (rt - 0.5) / 2.2));

      // 1. Dark room + edge-to-edge checkered floor shifting warm rose-pink
      ctx.fillStyle = "#08050d"; ctx.fillRect(0, 0, CAM_W, CAM_H);
      ctx.fillStyle = `rgb(${Math.round((0.05 + pinkFlick * 0.08) * 255)},8,${Math.round((0.07 + pinkFlick * 0.04) * 255)})`;
      ctx.fillRect(0, ceilY, CAM_W, floorTop - ceilY);
      ctx.strokeStyle = "rgba(23,15,31,0.65)"; ctx.lineWidth = 1;
      for (let wx = 36; wx < CAM_W; wx += 72) { ctx.beginPath(); ctx.moveTo(wx, ceilY); ctx.lineTo(wx, floorTop); ctx.stroke(); }
      ctx.strokeStyle = "rgba(46,31,61,0.90)"; ctx.lineWidth = 2;
      ctx.beginPath(); ctx.moveTo(0, ceilY); ctx.lineTo(CAM_W, ceilY); ctx.stroke();
      ctx.strokeStyle = "rgba(51,36,66,0.85)"; ctx.lineWidth = 1.5;
      ctx.beginPath(); ctx.moveTo(0, floorTop); ctx.lineTo(CAM_W, floorTop); ctx.stroke();

      const lampFx = cx + Math.sin(swing) * 185;
      const rows = 9, cols = 18;
      for (let r = 0; r < rows; r++) {
        const t0 = r / rows, t1 = (r + 1) / rows;
        const y0 = floorTop + (CAM_H - floorTop) * Math.pow(t0, 1.48);
        const y1 = floorTop + (CAM_H - floorTop) * Math.pow(t1, 1.48);
        const hw0 = 310 + t0 * 260, hw1 = 310 + t1 * 260;
        for (let c = 0; c < cols; c++) {
          const u0 = (c / cols) * 2 - 1, u1 = ((c + 1) / cols) * 2 - 1;
          const x00 = cx + u0 * hw0, x01 = cx + u1 * hw0, x10 = cx + u0 * hw1, x11 = cx + u1 * hw1;
          const midX = (x00 + x01 + x10 + x11) * 0.25, midY = (y0 + y1) * 0.5;
          const dLit = Math.max(0, Math.min(1, 1 - Math.hypot((midX - lampFx) / 155, (midY - 232) / 88)));
          const isLight = (r + c) % 2 === 0;
          const bv = isLight ? 0.13 : 0.06;
          const lr = Math.min(255, Math.round((bv + dLit * ((isLight ? 0.30 : 0.13) + roseTint * 0.35)) * flk * 255));
          const lg = Math.min(255, Math.round((bv * 0.90 + dLit * (isLight ? 0.19 : 0.08)) * flk * 255));
          const lb = Math.min(255, Math.round((bv * 1.15 + dLit * ((isLight ? 0.14 : 0.06) + roseTint * 0.22)) * flk * 255));
          ctx.fillStyle = `rgb(${lr},${lg},${lb})`;
          ctx.beginPath(); ctx.moveTo(x00, y0); ctx.lineTo(x01, y0); ctx.lineTo(x11, y1); ctx.lineTo(x10, y1); ctx.closePath(); ctx.fill();
        }
      }

      // Cheeky wooden sign ("К РОЗЕ ->")
      const signA = Math.max(0, Math.min(1, (rt - 0.8) / 0.4)) * (1 - Math.max(0, Math.min(1, (rt - 5.9) / 0.6)));
      if (signA > 0.02) {
        ctx.save(); ctx.globalAlpha = signA;
        ctx.fillStyle = "#6b4229"; ctx.fillRect(520, 198, 4, 38);
        ctx.fillStyle = "#ad7042"; ctx.fillRect(492, 186, 62, 16);
        ctx.strokeStyle = "#ff9ecc"; ctx.lineWidth = 1.2; ctx.strokeRect(492, 186, 62, 16);
        ctx.textAlign = "center"; ctx.fillStyle = "#fff0f5"; ctx.font = "bold 7px monospace";
        ctx.fillText("К РОЗЕ ->", 523, 197);
        ctx.restore();
      }

      // 2. 10 Rozas emerge, mob, hoist panicked hero overhead & march right off-screen!
      const marchOff = rt >= 2.8 ? (rt - 2.8) * 135 : 0;
      const liftU = Math.max(0, Math.min(1, (rt - 1.85) / 0.35));
      const heroX = rt >= 1.85 ? cx + marchOff + Math.sin(rt * 16) * 1.4 : cx;
      const heroY = rt >= 1.85 ? floorHeroY + (198 - floorHeroY) * liftU + Math.sin(rt * 15) * 2.2 * liftU : floorHeroY;
      const heroRot = rt >= 1.85 ? (-88 + Math.sin(rt * 13) * 5 * liftU) : -88;
      const rKeys = ["move", "move_1", "move_2", "move_3"];

      for (let layer = 0; layer < 2; layer++) {
        if (layer === 1 && rt < 5.75) {
          ctx.save(); ctx.translate(heroX, floorHeroY + 10); ctx.scale(1, 0.36);
          ctx.fillStyle = "rgba(0,0,0,0.56)";
          ctx.beginPath(); ctx.arc(0, 0, rt < 2.8 ? 24 : 36, 0, Math.PI * 2); ctx.fill();
          ctx.restore();
          const koPfx = (gg.lastStandActive && gg.hp < 10) ? "ls_low_" : gg.lastStandActive ? "ls_" : gg.hp < 10 ? "low_" : "";
          const koIm = imgs[`gg_hero_${koPfx}ko`] || imgs.gg_hero_ko;
          drawGGSprRot(koIm, heroX, heroY, false, 1.32, heroRot, 1.0);
          if (rt >= 1.85 && rt < 5.6) {
            ctx.fillStyle = "rgba(115,224,255,0.92)";
            for (let sd = 0; sd < 3; sd++) {
              const sdy = (rt * 48 + sd * 11) % 20;
              ctx.fillRect(heroX - 16 - sd * 5, heroY - 12 - sdy * 0.4 + sdy * 0.7, 2.2, 3.0);
            }
          }
        }
        for (let ri = 0; ri < 10; ri++) {
          if (ri % 2 !== layer) continue;
          const sideI = Math.floor(ri / 5);
          const slotI = ri % 5;
          let rx = cx, ry = layer === 0 ? 224 : 246, flipR = false;
          let rk = rKeys[Math.floor(rt * 11 + ri * 0.7) % 4];
          if (rt < 1.3) {
            const ap = Math.min(1, rt / 1.15);
            const ae = 1 - Math.pow(1 - ap, 2.4);
            const sx = sideI === 0 ? (-24 - slotI * 26) : (CAM_W + 24 + slotI * 26);
            const tx = sideI === 0 ? (cx - 46 - slotI * 22) : (cx + 46 + slotI * 22);
            rx = sx + (tx - sx) * ae;
            flipR = sideI === 1;
            if (ap >= 0.95) rk = "alert";
          } else if (rt < 2.8) {
            const gp = Math.min(1, (rt - 1.3) / 0.55);
            const ox = sideI === 0 ? (cx - 46 - slotI * 22) : (cx + 46 + slotI * 22);
            const px = cx - 44 + slotI * 22 + (layer === 1 ? 8 : -4);
            rx = ox + (px - ox) * gp;
            ry -= Math.abs(Math.sin(rt * 13 + ri)) * 6;
            flipR = rt < 2.35 && rx > cx + 6;
            if (rt < 1.85 && ri < 2) rk = "alert";
          } else {
            rx = cx - 44 + slotI * 22 + (layer === 1 ? 8 : -4) + marchOff;
            ry -= Math.abs(Math.sin(rt * 12 + ri * 0.8)) * 4.5;
            flipR = false;
          }
          if (rx < -60 || rx > CAM_W + 60) continue;
          ctx.save(); ctx.translate(rx, ry + 13); ctx.scale(1, 0.35);
          ctx.fillStyle = "rgba(0,0,0,0.45)";
          ctx.beginPath(); ctx.arc(0, 0, 10, 0, Math.PI * 2); ctx.fill();
          ctx.restore();
          const rim = imgs[`gunsaw_roza_${rk}`] || imgs.gunsaw_roza_move || imgs.gunsaw_roza;
          drawGGSpr(rim, rx, ry, flipR, 1.15);
          if (ri % 2 === 0 || rt >= 1.3) {
            const hyOff = 20 + ((rt * 22 + ri * 7) % 14);
            drawPxHeart(rx + Math.sin(rt * 5 + ri) * 3, ry - hyOff, 1.35, "rgba(255,92,173,0.92)");
          }
        }
      }

      // 3. Lonely forgotten red scarf tuft on floor
      if (rt >= 5.2) {
        const lfa = Math.max(0, Math.min(1, (rt - 5.2) / 0.5));
        ctx.save(); ctx.globalAlpha = lfa;
        ctx.fillStyle = "#e62e47"; ctx.fillRect(cx - 8, floorHeroY + 2, 12, 4);
        ctx.fillStyle = "#d6b885"; ctx.fillRect(cx - 12, floorHeroY + 5, 9, 3);
        drawPxHeart(cx + 8, floorHeroY - 2, 1.5, "#ff6bb8");
        ctx.restore();
      }

      // 4. Swinging lamp & warm rose-gold cone
      const lx = cx + Math.sin(swing) * 44;
      const lampEndX = cx + Math.sin(swing) * 52;
      ctx.fillStyle = "#3d3d4d"; ctx.fillRect(cx - 5, ceilY - 2, 10, 4);
      ctx.strokeStyle = "#525261"; ctx.lineWidth = 2;
      ctx.beginPath(); ctx.moveTo(cx, ceilY); ctx.lineTo(lx, 134); ctx.stroke();
      const cg = ctx.createLinearGradient(lampEndX, 146, lampFx, 294);
      cg.addColorStop(0, `rgba(255,${Math.round((0.78 + (1 - roseTint) * 0.12) * 255)},184,${(0.24 * flk).toFixed(3)})`);
      cg.addColorStop(1, `rgba(255,148,189,${(0.03 * flk).toFixed(3)})`);
      ctx.fillStyle = cg;
      ctx.beginPath(); ctx.moveTo(lampEndX - 18, 146); ctx.lineTo(lampEndX + 18, 146); ctx.lineTo(lampFx + 154, 294); ctx.lineTo(lampFx - 154, 294); ctx.closePath(); ctx.fill();
      if (imgs.hanging_lamp && imgs.hanging_lamp.naturalWidth) drawGGSprRot(imgs.hanging_lamp, lx, 142, false, 1.5, swing * 180 / Math.PI, 1.0);
      ctx.fillStyle = `rgba(255,224,199,${(0.48 * flk).toFixed(3)})`;
      ctx.beginPath(); ctx.arc(lampEndX, 150, 8, 0, Math.PI * 2); ctx.fill();

      // 5. Outer room vignette
      const vl = ctx.createLinearGradient(0, 0, 118, 0);
      vl.addColorStop(0, "rgba(0,0,0,0.68)"); vl.addColorStop(1, "rgba(0,0,0,0)");
      ctx.fillStyle = vl; ctx.fillRect(0, 0, 118, CAM_H);
      const vr = ctx.createLinearGradient(CAM_W - 118, 0, CAM_W, 0);
      vr.addColorStop(0, "rgba(0,0,0,0)"); vr.addColorStop(1, "rgba(0,0,0,0.68)");
      ctx.fillStyle = vr; ctx.fillRect(CAM_W - 118, 0, 118, CAM_H);

      // 6. Soft fade out of dead portrait/timer
      if (rt < 0.45) {
        const fa = 1 - rt / 0.45;
        ctx.save(); ctx.globalAlpha = fa;
        ctx.fillStyle = "rgba(0,0,0,0.90)"; ctx.fillRect(cx - 24, 12, 48, 48);
        if (ggFaceImg("ko") && ggFaceImg("ko").naturalWidth) ctx.drawImage(ggFaceImg("ko"), cx - 20, 16, 40, 40);
        ctx.textAlign = "center"; ctx.fillStyle = "#ff525c"; ctx.font = "bold 19px monospace"; ctx.fillText("00", cx, 77);
        ctx.restore();
      }

      // 7. Comic speech bubbles
      const clampedHx = Math.max(96, Math.min(CAM_W - 96, heroX));
      if (rt >= 0.45 && rt < 1.35) drawRBubble(cx - 90, 186, "Ой, кто тут уснул...", "#ff7ac7");
      else if (rt >= 1.35 && rt < 2.05) drawRBubble(cx, 178, "Афтерлайф — не отмазка! Берём!", "#ff6bb8");
      else if (rt >= 2.05 && rt < 3.15) {
        drawRBubble(clampedHx, 152, "СТОЙТЕ! Я ЖЕ УМЕР!!", "#73ebff");
        if (rt >= 2.45) drawRBubble(Math.max(96, Math.min(CAM_W - 96, heroX - 24)), 206, "Тем более — навсегда!", "#ff7ac7");
      } else if (rt >= 3.15 && rt < 5.35) {
        drawRBubble(clampedHx, 152, "А-А-А! НЕ ВЕЧНЫЙ СНУ-СНУ!", "#73ebff");
        if (rt >= 3.9) drawRBubble(Math.max(86, Math.min(CAM_W - 86, heroX - 10)), 210, "Сну-сну! Сну-сну! Сну-сну!", "#ff7ac7");
      }

      // 8. Secret ending title card & drifting pixel hearts / rose petals
      if (rt >= 5.55) {
        const cardA = Math.max(0, Math.min(1, (rt - 5.55) / 0.65));
        for (const rp of (gg.rozaPetals || [])) {
          if (rp.heart) drawPxHeart(rp.x, rp.y, rp.sz * 0.65, `rgba(255,102,184,${(0.75 * cardA).toFixed(2)})`);
          else { ctx.fillStyle = `rgba(242,61,112,${(0.70 * cardA).toFixed(2)})`; ctx.fillRect(rp.x, rp.y, rp.sz * 1.4, rp.sz); }
        }
        ctx.save(); ctx.globalAlpha = cardA;
        ctx.fillStyle = "rgba(26,8,26,0.88)"; ctx.fillRect(88, 20, CAM_W - 176, 74);
        ctx.strokeStyle = "#ff70c2"; ctx.lineWidth = 2; ctx.strokeRect(88, 20, CAM_W - 176, 74);
        drawPxHeart(106, 56, 2.4, "#ff66b8"); drawPxHeart(CAM_W - 106, 56, 2.4, "#ff66b8");
        ctx.textAlign = "center";
        ctx.fillStyle = "#ffbddf"; ctx.font = "bold 9px monospace"; ctx.fillText("СЕКРЕТНАЯ КОНЦОВКА ROZA", cx, 38);
        ctx.fillStyle = "#ff70c7"; ctx.font = "bold 20px monospace"; ctx.fillText("«ВЕЧНЫЙ СНУ СНУ»", cx, 62);
        ctx.fillStyle = "#ffebb3"; ctx.font = "9px monospace"; ctx.fillText("Таймер истёк — 10 Roza унесли героя в «рабство» навсегда!", cx, 82);
        ctx.fillStyle = "#ffc2e0"; ctx.font = "9px monospace"; ctx.fillText("Даже афтерлайф не спас от Roza. (Шуточная концовка 1/1)", cx, 272);
        ctx.fillStyle = "#ffe08f"; ctx.font = "9px monospace"; ctx.fillText(`Волна: ${gg.waveNum}  •  Рекорд: ${gg.bestWave}  •  Счёт: ${gg.score}`, cx, 289);
        ctx.fillStyle = "#d6e0fa"; ctx.font = "8px monospace"; ctx.fillText("R — заново  •  G — глорикиллы  •  B — Бескон.  •  ESC — выход", cx, 310);
        ctx.restore();
      }
    }

    if (gg.phase === "gk_menu") {
      ctx.fillStyle = "rgba(10,8,20,0.96)"; ctx.fillRect(36, 42, CAM_W - 72, CAM_H - 84);
      ctx.strokeStyle = "#ff528f"; ctx.lineWidth = 2; ctx.strokeRect(36, 42, CAM_W - 72, CAM_H - 84);
      ctx.textAlign = "center"; ctx.fillStyle = "#ffd661"; ctx.font = "bold 13px monospace"; ctx.fillText("ГАЛЕРЕЯ ГЛОРИКИЛЛОВ (ВЫБЕРИ СЦЕНУ)", CAM_W / 2, 68);
      GUNSAW_ORDER.forEach((sid, i) => {
        const ci = i % 5, ri = Math.floor(i / 5);
        const bx = 54 + ci * 94, by = 86 + ri * 58;
        ctx.fillStyle = i === gg.gkSel ? "#401a2e" : "#1a1a2e"; ctx.fillRect(bx, by, 86, 48);
        ctx.strokeStyle = i === gg.gkSel ? "#ffeb59" : "#59618c"; ctx.lineWidth = 1.5; ctx.strokeRect(bx, by, 86, 48);
        const sc = imgs[`gk_scene_${sid}`];
        if (sc && sc.complete && sc.naturalWidth) ctx.drawImage(sc, bx + 3, by + 3, 80, 34);
        else drawGGSpr(imgs[`gunsaw_${sid}_attack`] || imgs[`gunsaw_${sid}`], bx + 43, by + 20, false, 0.8);
        ctx.textAlign = "center"; ctx.fillStyle = GG_GLORY_KILLS[sid].col; ctx.font = "bold 7px monospace";
        ctx.fillText(sid.toUpperCase().slice(0, 10), bx + 43, by + 45);
      });
      ctx.textAlign = "center"; ctx.fillStyle = "#d9e6ff"; ctx.font = "9px monospace"; ctx.fillText("Стрелки/клик — выбор  •  ENTER — смотреть сцену глорикилла  •  ESC — назад", CAM_W / 2, CAM_H - 54);
    }

    if (gg.flashA > 0.01) {
      ctx.globalAlpha = gg.flashA; ctx.fillStyle = gg.flashCol; ctx.fillRect(0, 0, CAM_W, CAM_H); ctx.globalAlpha = 1;
    }
    // Achievement unlock toasts. The Time Money result is a modal summary;
    // don't let transient unlock banners cover its title and statistics.
    if (gg.phase !== "time_money_result") {
      for (let ti = 0; ti < Math.min(2, (gg.achToasts || []).length); ti++) {
        const at = gg.achToasts[ti];
        const ta = Math.max(0, Math.min(1, at.life));
        const ty = 34 + ti * 30;
        ctx.fillStyle = `rgba(18,15,31,${0.92 * ta})`; ctx.fillRect(CAM_W / 2 - 118, ty, 236, 24);
        ctx.strokeStyle = at.col || "#ffd147"; ctx.globalAlpha = ta; ctx.lineWidth = 1.6; ctx.strokeRect(CAM_W / 2 - 118, ty, 236, 24);
        ctx.textAlign = "center"; ctx.fillStyle = "#fff5b8"; ctx.font = "bold 7.5px monospace";
        ctx.fillText(`★ АЧИВКА: ${at.title}`, CAM_W / 2, ty + 15);
        ctx.globalAlpha = 1;
      }
    }
    // Pause / Photo Mode top bar
    if (gg.paused && (gg.phase === "fight" || gg.phase === "sandbox")) {
      if (!gg.photoHideHud) {
        ctx.fillStyle = "rgba(10,8,20,0.88)"; ctx.fillRect(0, 0, CAM_W, 24);
        ctx.strokeStyle = "#8ce0ff"; ctx.lineWidth = 1.2; ctx.beginPath(); ctx.moveTo(0, 24); ctx.lineTo(CAM_W, 24); ctx.stroke();
        ctx.textAlign = "center"; ctx.fillStyle = "#ffe67a"; ctx.font = "bold 7.5px monospace";
        ctx.fillText(`ПАУЗА / ФОТО  •  WASD: камера  •  +/-: зум (${(gg.photoZoom || 1).toFixed(2)}×)  •  H: HUD  •  S: скрин  •  P: играть`, CAM_W / 2, 15);
      }
      if (gg.photoMsgT > 0 && gg.photoMsg) {
        ctx.textAlign = "center"; ctx.fillStyle = "#9effb8"; ctx.font = "bold 8px monospace";
        ctx.fillText(gg.photoMsg, CAM_W / 2, CAM_H - 12);
      }
    }
    ctx.filter = "none";
    ctx.restore();
  }

  // ============================ TAILS.EXE BOSS ARENA ============================
  const TX_MAX_HP = 15;
  const TX_FLOOR_Y = 256;
  const TX_HERO_Y = 238;
  const TX_P1_ATTACKS = ["swoop_dive", "twin_tail_boomerang", "spike_erupt", "helix_orbs", "propeller_drop", "fake_blink"];
  const TX_P2_ATTACKS = ["blood_geyser", "twin_phantoms", "tail_whip_fan", "mirror_swoop", "flower_barrage", "shadow_spike_wave", "crouch_ambush"];
  const TX_P3_ATTACKS = ["triple_phantom_rush", "blood_rain", "void_cross_slash", "eruption_prison", "spiral_eyes", "predator_feint", "eyeball_storm"];
  const TX_FLOWERS = [
    { x: 64, k: "tx_flower_0", y: TX_FLOOR_Y },
    { x: 182, k: "tx_flower_1", y: TX_FLOOR_Y },
    { x: 394, k: "tx_flower_3", y: TX_FLOOR_Y },
    { x: 512, k: "tx_flower_2", y: TX_FLOOR_Y },
  ];
  let tx = null;

  function txUpdateMusic() {
    if (!tx || tx.endScreen || tx.state.startsWith("exec_") || tx.state === "win_seq") return;
    if (tx.lives <= 1) playBgm("exe_last_life");
    else if (tx.phase >= 2) playBgm("exe_choke");
    else playBgm("exe_chase");
  }

  function enterTailsExe(fromDev = true) {
    stopWellDoneVideo();
    mode = "tails_exe";
    returnToDev = !!fromDev;
    showOverlay(null);
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    touchControls.classList.remove("playing");
    const startLives = debugLivesOverride > 0 ? debugLivesOverride : Math.max(START_LIVES, 3);
    tx = {
      t: 0, hp: TX_MAX_HP, phase: 1,
      lives: startLives, heroHp: 3, heroInvuln: 0,
      px: 96, py: TX_HERO_Y, vx: 0, vy: 0, facing: 1, onGround: true, jumpsLeft: 2,
      dropkickT: 0, dropkickCd: 0, dropkickUsedAir: false, hurtT: 0,
      bx: 420, by: 168, bvx: 0, bvy: 0, bdir: -1, balpha: 0,
      state: "appear", stateT: 1.2, subStep: 0, subT: 0, lastAttack: "",
      targetX: 120, targetY: TX_HERO_Y, vulnerable: false, hitInvuln: 0,
      hitStop: 0, shake: 0, flashA: 0, flashCol: "#ffffff", glitchT: 0,
      bgScroll: 0, flowerGlow: 0, lastLifeActive: false,
      popup: "TAILS.EXE  •  ФАЗА 1", popupCol: "#ff8f29", popupT: 1.9,
      projs: [], spikes: [], geysers: [], phantoms: [], beams: [], shockwaves: [],
      afterimages: [], rings: [], sparks: [], mist: [], bursts: [], slashes: [], ash: [],
      cinemaBar: 0, cinemaZoom: 1, cinemaFX: 288, cinemaFY: 162, cinemaFade: 0, cinemaSub: "",
      execHX: 288, execHY: TX_HERO_Y, execHFace: 1, execHRot: 0,
      execTX: 240, execTY: TX_HERO_Y, execTA: 0, execSnapDone: false, execSnapFlash: 0, execLaugh: false,
      execHeadX: 288, execHeadY: TX_HERO_Y - 10, execHeadVX: 0, execHeadVY: 0, execHeadRot: 0, execHeadBounces: 0,
      execBodyX: 288, execBodyY: TX_HERO_Y + 6, execBodyVX: 0, execBodyVY: 0, execBodyRot: 0, execPuddleA: 0,
      endScreen: "",
    };
    for (let i = 0; i < 28; i++) {
      tx.ash.push({ x: Math.random() * CAM_W, y: Math.random() * CAM_H, vx: (Math.random() - 0.5) * 30, vy: 14 + Math.random() * 28, sz: 1.5 + Math.random() * 2, a: 0.18 + Math.random() * 0.35 });
    }
    txUpdateMusic();
  }

  function txShowPopup(msg, col, dur = 1.6) {
    tx.popup = msg; tx.popupCol = col; tx.popupT = dur;
  }

  function txClearHazards() {
    tx.projs = []; tx.spikes = []; tx.geysers = []; tx.phantoms = []; tx.beams = []; tx.shockwaves = [];
  }

  function txSpawnMist(x, y, count, spread = 120) {
    for (let i = 0; i < count; i++) {
      const a = Math.random() * Math.PI * 2, s = 26 + Math.random() * spread;
      tx.mist.push({ x: x + (Math.random() - 0.5) * 16, y: y + (Math.random() - 0.5) * 16, vx: Math.cos(a) * s, vy: Math.sin(a) * s - 32, sz: 16 + Math.random() * 22, rot: Math.random() * 6.28, rv: (Math.random() - 0.5) * 5, life: 0.55 + Math.random() * 0.7, maxLife: 1.25, f: i % 3 });
    }
  }

  function txSpawnBurst(x, y, sc = 1, dur = 0.28) {
    tx.bursts.push({ x, y, sc, life: dur, maxLife: dur });
  }

  function txSpawnSlash(x, y, rot = 0, flip = false, sc = 1.15, dur = 0.22) {
    tx.slashes.push({ x, y, rot, flip, sc, life: dur, maxLife: dur });
  }

  function txPickAttack() {
    const pool = tx.phase === 1 ? TX_P1_ATTACKS : tx.phase === 2 ? TX_P2_ATTACKS : TX_P3_ATTACKS;
    const ch = pool.filter((s) => s !== tx.lastAttack);
    const pick = ch[Math.floor(Math.random() * ch.length)] || pool[0];
    tx.lastAttack = pick;
    return pick;
  }

  function txStartAttack(atk) {
    tx.state = atk; tx.subStep = 0; tx.subT = 0; tx.vulnerable = false; tx.balpha = 1;
    tx.targetX = tx.px; tx.targetY = tx.py;
    tx.bdir = tx.px < tx.bx ? -1 : 1;
    switch (atk) {
      case "swoop_dive":
        tx.stateT = 2.6; tx.bx = Math.max(60, Math.min(516, tx.px + (tx.px < 288 ? 180 : -180))); tx.by = 86;
        playSfx("exe_teleport", 1.1, 0.55); break;
      case "twin_tail_boomerang":
        tx.stateT = 2.2; tx.bx = 288 + (tx.px < 288 ? 160 : -160); tx.by = 186;
        playSfx("dropkick", 1.05, 0.55); break;
      case "spike_erupt":
        tx.stateT = 2.4; tx.bx = 288; tx.by = 112; playSfx("lightning", 0.9, 0.5); break;
      case "helix_orbs":
        tx.stateT = 2.5; tx.bx = tx.px < 288 ? 496 : 80; tx.by = 178; tx.bdir = tx.px < 288 ? -1 : 1;
        playSfx("exe_static", 1.0, 0.5); break;
      case "propeller_drop":
        tx.stateT = 2.6; tx.bx = Math.max(70, Math.min(506, tx.px)); tx.by = 64; playSfx("jump", 1.35, 0.45); break;
      case "fake_blink":
        tx.stateT = 2.4; playSfx("exe_teleport", 0.92, 0.5);
        tx.phantoms.push({ x: tx.bx, y: tx.by, vx: 0, vy: 0, dir: tx.bdir, life: 1.15, maxLife: 1.15, s: "tx_phantom_fade", a: 0.9 });
        tx.bx = Math.max(48, Math.min(528, tx.px + (tx.px < 288 ? 112 : -112))); tx.by = 224; tx.bdir = tx.px < tx.bx ? -1 : 1; tx.balpha = 0; break;
      case "blood_geyser":
        tx.stateT = 2.8; tx.bx = 288; tx.by = 96; playSfx("tx_screech", 1.15, 0.35); break;
      case "twin_phantoms":
        tx.stateT = 2.6; tx.bx = 288; tx.by = 108; playSfx("exe_teleport", 0.85, 0.5);
        tx.phantoms.push({ x: -24, y: 224, vx: 235, vy: 0, dir: 1, life: 2.8, maxLife: 2.8, s: "tx_phantom_grey", a: 0.9 });
        tx.phantoms.push({ x: 600, y: 166, vx: -225, vy: 0, dir: -1, life: 2.8, maxLife: 2.8, s: "tx_phantom_grey", a: 0.9 }); break;
      case "tail_whip_fan":
        tx.stateT = 2.8; tx.bx = 288; tx.by = 118; playSfx("dropkick", 1.2, 0.55); break;
      case "mirror_swoop":
        tx.stateT = 2.9; tx.bx = 54; tx.by = 220; tx.bdir = 1; playSfx("exe_teleport", 1.08, 0.5); break;
      case "flower_barrage":
        tx.stateT = 2.5; tx.flowerGlow = 1; tx.bx = 288; tx.by = 92; playSfx("exe_static", 1.2, 0.45); break;
      case "shadow_spike_wave":
        tx.stateT = 2.6; tx.bx = tx.px < 288 ? 490 : 86; tx.by = 110; playSfx("lightning", 0.82, 0.45); break;
      case "crouch_ambush":
        tx.stateT = 2.6; playSfx("exe_teleport", 0.8, 0.5); tx.balpha = 0; break;
      case "triple_phantom_rush":
        tx.stateT = 3.0; tx.glitchT = 0.45; playSfx("tx_screech", 0.96, 0.4);
        [226, 174, 130].forEach((ly, li) => {
          const fl = li % 2 === 0;
          tx.phantoms.push({ x: fl ? -36 - li * 48 : 612 + li * 48, y: ly, vx: fl ? 285 : -285, vy: 0, dir: fl ? 1 : -1, life: 3.4, maxLife: 3.4, s: "tx_phantom_grey", a: 0.95 });
        });
        tx.bx = tx.px > 288 ? 48 : 528; tx.by = 224; tx.bdir = tx.px > 288 ? 1 : -1; break;
      case "blood_rain":
        tx.stateT = 3.1; tx.bx = 288; tx.by = 76; playSfx("lightning", 0.72, 0.45); break;
      case "void_cross_slash":
        tx.stateT = 2.8; tx.bx = 288; tx.by = 152; playSfx("tx_screech", 0.88, 0.36);
        for (let ai = 0; ai < 4; ai++) tx.beams.push({ x: tx.bx, y: tx.by, ang: ai * Math.PI * 0.25, warn: 0.85, life: 1.45 });
        break;
      case "eruption_prison":
        tx.stateT = 2.9; tx.bx = 288; tx.by = 92; playSfx("lightning", 0.65, 0.45);
        tx.spikes.push({ x: 42, warn: 0.25, life: 2.4, h: 0, maxH: 68 });
        tx.spikes.push({ x: 534, warn: 0.25, life: 2.4, h: 0, maxH: 68 }); break;
      case "spiral_eyes":
        tx.stateT = 2.8; tx.bx = 288; tx.by = 146; playSfx("exe_static", 0.95, 0.45); break;
      case "predator_feint":
        tx.stateT = 2.7; playSfx("exe_teleport", 1.25, 0.5); tx.balpha = 0; break;
      case "eyeball_storm":
        tx.stateT = 3.4; tx.flowerGlow = 1; tx.bx = 288; tx.by = 108; playSfx("tx_screech", 1.05, 0.36); break;
    }
  }

  function txEnterPhase(np) {
    tx.phase = np; txClearHazards();
    tx.hitStop = 0.14; tx.glitchT = 0.75; tx.shake = 12; tx.flashA = 0.85;
    tx.flashCol = np === 2 ? "#ff404c" : "#ff1e2e";
    playSfx("tx_screech", np === 2 ? 1.0 : 0.78, 0.62);
    txShowPopup(np === 2 ? "ФАЗА 2: КУКЛА ПРОСНУЛАСЬ" : "ФАЗА 3: СЛОМАННЫЙ МИР", np === 2 ? "#ff6b42" : "#ff2e42", 2.4);
    tx.flowerGlow = 1;
    txUpdateMusic();
    txSpawnBurst(tx.bx, tx.by, 1.85, 0.40);
    txSpawnSlash(tx.bx, tx.by, 0, false, 1.9, 0.30);
    tx.rings.push({ x: tx.bx, y: tx.by, r: 12, maxR: 190, life: 0.65, maxLife: 0.65, col: "#ff474d" });
    for (let k = 0; k < 24; k++) tx.sparks.push({ x: tx.bx, y: tx.by, vx: (Math.random() - 0.5) * 520, vy: (Math.random() - 0.6) * 420, life: 0.3 + Math.random() * 0.42, col: k % 2 === 0 ? "#ff7340" : "#dcdce8" });
  }

  function txStartExec() {
    txClearHazards(); tx.afterimages = [];
    tx.state = "exec_fade"; tx.stateT = 1.45; tx.vulnerable = false; tx.balpha = 1;
    stopBgm(); playSfx("exe_static", 0.62, 0.55);
    tx.execHX = Math.max(96, Math.min(480, tx.px)); tx.execHY = TX_HERO_Y; tx.execHFace = tx.facing; tx.execHRot = 0;
    tx.execTX = tx.bx; tx.execTY = tx.by; tx.execTA = 1;
    tx.execSnapDone = false; tx.execSnapFlash = 0; tx.execLaugh = false;
    tx.cinemaFX = tx.execHX; tx.cinemaFY = tx.execHY; tx.cinemaSub = "...Он исчез?";
  }

  function txDamageHero(srcX, knockY = -210) {
    if (!tx || tx.heroInvuln > 0 || tx.state.startsWith("exec_") || tx.state === "win_seq" || tx.endScreen) return;
    tx.heroHp -= 1;
    tx.heroInvuln = 1.05; tx.hurtT = 0.25;
    tx.vx = (tx.px >= srcX ? 1 : -1) * 145; tx.vy = knockY; tx.onGround = false;
    tx.shake = Math.max(tx.shake, 6.5); tx.flashA = 0.32; tx.flashCol = "#ff1f2d";
    playSfx("hurt", 1.0, 0.68);
    if (tx.heroHp <= 0) {
      if (tx.lives <= 1) { tx.lives = 0; txStartExec(); }
      else {
        tx.lives -= 1; tx.heroHp = 3; tx.heroInvuln = 1.65;
        if (tx.lives === 1) {
          tx.lastLifeActive = true; txUpdateMusic();
          txShowPopup("ПОСЛЕДНЯЯ ЖИЗНЬ  •  СЕРОЕ ЗАТМЕНИЕ", "#f2404d", 2.4);
          playSfx("tx_screech", 0.72, 0.45);
        }
      }
    }
  }

  function updateTailsExe(dt) {
    if (!tx) return;
    tx.t += dt;
    tx.bgScroll = (tx.bgScroll + dt * (12 + tx.phase * 9)) % 96;
    tx.shake = Math.max(0, tx.shake - dt * 24);
    tx.flashA = Math.max(0, tx.flashA - dt * 2.1);
    tx.glitchT = Math.max(0, tx.glitchT - dt);
    tx.flowerGlow = Math.max(0, tx.flowerGlow - dt * 0.6);
    tx.execSnapFlash = Math.max(0, tx.execSnapFlash - dt * 2.8);
    if (tx.hitInvuln > 0) tx.hitInvuln -= dt;
    if (tx.heroInvuln > 0) tx.heroInvuln -= dt;
    if (tx.hurtT > 0) tx.hurtT -= dt;
    if (tx.dropkickCd > 0) tx.dropkickCd -= dt;
    if (tx.dropkickT > 0) tx.dropkickT -= dt;
    if (tx.popupT > 0) tx.popupT -= dt;

    const nowLast = tx.lives === 1 && !tx.endScreen && !tx.state.startsWith("exec_");
    if (nowLast && !tx.lastLifeActive) { tx.lastLifeActive = true; txUpdateMusic(); }
    else if (!nowLast) tx.lastLifeActive = false;

    for (const a of tx.ash) {
      a.x += a.vx * dt; a.y += a.vy * dt;
      if (a.y > CAM_H + 4) { a.y = -4; a.x = Math.random() * CAM_W; }
      if (a.x < -6) a.x = CAM_W + 6; else if (a.x > CAM_W + 6) a.x = -6;
    }
    for (let i = tx.afterimages.length - 1; i >= 0; i--) { tx.afterimages[i].a -= dt * 2.8; if (tx.afterimages[i].a <= 0) tx.afterimages.splice(i, 1); }
    for (let i = tx.rings.length - 1; i >= 0; i--) {
      const r = tx.rings[i]; r.life -= dt;
      r.r = 8 + (r.maxR - 8) * (1 - Math.max(0, r.life / r.maxLife));
      if (r.life <= 0) tx.rings.splice(i, 1);
    }
    for (let i = tx.sparks.length - 1; i >= 0; i--) {
      const s = tx.sparks[i]; s.life -= dt; s.vy += 420 * dt; s.x += s.vx * dt; s.y += s.vy * dt;
      if (s.life <= 0) tx.sparks.splice(i, 1);
    }
    for (let i = tx.mist.length - 1; i >= 0; i--) {
      const m = tx.mist[i]; m.life -= dt; m.vx *= (1 - dt * 1.4); m.vy -= 18 * dt; m.x += m.vx * dt; m.y += m.vy * dt; m.rot += m.rv * dt;
      if (m.life <= 0) tx.mist.splice(i, 1);
    }
    for (let i = tx.bursts.length - 1; i >= 0; i--) { tx.bursts[i].life -= dt; if (tx.bursts[i].life <= 0) tx.bursts.splice(i, 1); }
    for (let i = tx.slashes.length - 1; i >= 0; i--) { tx.slashes[i].life -= dt; if (tx.slashes[i].life <= 0) tx.slashes.splice(i, 1); }
    if (tx.hitStop > 0) { tx.hitStop -= dt; jumpPressedThisFrame = false; return; }

    // Execution cutscene
    if (tx.state.startsWith("exec_")) {
      tx.cinemaBar = Math.min(1, tx.cinemaBar + dt * 2.6);
      tx.stateT -= dt;
      if (tx.state === "exec_fade") {
        const p = 1 - Math.max(0, Math.min(1, tx.stateT / 1.45));
        tx.execTA = Math.max(0, 1 - p * 1.25);
        if (Math.random() < 0.34 && tx.execTA > 0.05) txSpawnMist(tx.execTX, tx.execTY, 1, 58);
        tx.cinemaZoom = 1 + 0.15 * p; tx.cinemaFX = tx.execHX; tx.cinemaFY = tx.execHY;
        if (tx.stateT <= 0) { tx.state = "exec_sit"; tx.stateT = 1.65; tx.execTA = 0; tx.execPuddleA = 0; tx.cinemaSub = "Тишина... Неужели всё кончилось?"; }
      } else if (tx.state === "exec_sit") {
        const p = 1 - Math.max(0, Math.min(1, tx.stateT / 1.65));
        tx.cinemaZoom = 1.15 + 0.33 * p; tx.cinemaFY = tx.execHY - 8;
        if (tx.stateT <= 0) {
          tx.state = "exec_creep"; tx.stateT = 1.45;
          tx.execTX = tx.execHX - tx.execHFace * 42; tx.execTY = TX_HERO_Y - 2; tx.bdir = tx.execHFace; tx.execTA = 0;
          playSfx("exe_static", 0.45, 0.4); tx.cinemaSub = "...НЕ ОБОРАЧИВАЙСЯ.";
        }
      } else if (tx.state === "exec_creep") {
        const p = 1 - Math.max(0, Math.min(1, tx.stateT / 1.45));
        tx.execTA = Math.min(1, p * 1.35);
        tx.execTX = tx.execHX - tx.execHFace * (42 - 28 * p);
        tx.cinemaZoom = 1.48 + 0.14 * p;
        if (tx.stateT <= 0) { tx.state = "exec_snap"; tx.stateT = 1.15; tx.execSnapDone = false; tx.execTX = tx.execHX - tx.execHFace * 8; tx.execTY = TX_HERO_Y - 4; tx.cinemaSub = ""; }
      } else if (tx.state === "exec_snap") {
        if (!tx.execSnapDone && tx.stateT <= 0.94) {
          tx.execSnapDone = true; tx.execSnapFlash = 1; tx.execPuddleA = 0.65; tx.shake = 18; tx.hitStop = 0.14;
          tx.execHRot = tx.execHFace * 1.18;
          playSfx("neck_snap", 1.0, 0.95);
          tx.cinemaSub = "ХРУСТЬ.";
          txSpawnMist(tx.execHX, tx.execHY - 8, 22, 165);
          txSpawnBurst(tx.execHX, tx.execHY - 9, 1.35, 0.34);
          txSpawnSlash(tx.execHX, tx.execHY - 8, 0.15, tx.execHFace < 0, 1.35, 0.24);
          tx.rings.push({ x: tx.execHX, y: tx.execHY - 10, r: 10, maxR: 130, life: 0.45, maxLife: 0.45, col: "#ff2433" });
          for (let k = 0; k < 28; k++) tx.sparks.push({ x: tx.execHX, y: tx.execHY - 10, vx: (Math.random() - 0.5) * 520, vy: (Math.random() - 0.7) * 360, life: 0.32 + Math.random() * 0.4, col: k % 2 === 0 ? "#ff2e38" : "#ffffff" });
        }
        if (tx.stateT <= 0) {
          tx.state = "exec_rip_toss"; tx.stateT = 1.95; tx.execPuddleA = 1;
          tx.shake = 14; tx.flashA = 0.52; tx.flashCol = "#f21424";
          tx.cinemaSub = "...И ГОЛОВА С ПЛЕЧ.";
          playSfx("exe_hit", 0.78, 0.85); playSfx("dropkick", 1.15, 0.75);
          tx.execHeadX = tx.execHX; tx.execHeadY = tx.execHY - 10;
          tx.execHeadVX = tx.execHFace * 275; tx.execHeadVY = -245; tx.execHeadRot = 0; tx.execHeadBounces = 0;
          tx.execBodyX = tx.execHX; tx.execBodyY = tx.execHY + 6;
          tx.execBodyVX = -tx.execHFace * 42; tx.execBodyVY = -95; tx.execBodyRot = 0;
          txSpawnMist(tx.execHX, tx.execHY - 6, 26, 175);
          txSpawnBurst(tx.execHX, tx.execHY - 8, 1.65, 0.36);
          txSpawnSlash(tx.execHX + tx.execHFace * 8, tx.execHY - 10, -0.35 * tx.execHFace, tx.execHFace < 0, 1.65, 0.28);
        }
      } else if (tx.state === "exec_rip_toss") {
        const pr = 1 - Math.max(0, Math.min(1, tx.stateT / 1.95));
        const bm = Math.min(1, pr * 1.4);
        tx.cinemaZoom = 1.62 + (1.06 - 1.62) * Math.min(1, pr * 1.35);
        tx.cinemaFX = tx.execHX + (288 - tx.execHX) * bm;
        tx.cinemaFY = (tx.execHY - 8) + (162 - (tx.execHY - 8)) * bm;
        tx.execHeadVY += 520 * dt;
        tx.execHeadX += tx.execHeadVX * dt; tx.execHeadY += tx.execHeadVY * dt;
        tx.execHeadRot += tx.execHFace * 14.5 * dt;
        if (tx.execHeadY >= TX_FLOOR_Y - 10 && tx.execHeadVY > 0 && tx.execHeadBounces < 1) {
          tx.execHeadY = TX_FLOOR_Y - 10; tx.execHeadVY = -175; tx.execHeadVX *= 1.12; tx.execHeadBounces += 1;
          txSpawnBurst(tx.execHeadX, tx.execHeadY, 1.05, 0.26); tx.shake = Math.max(tx.shake, 6); playSfx("stomp", 1.25, 0.65);
        }
        if (Math.random() < 0.55) txSpawnMist(tx.execHeadX, tx.execHeadY, 1, 48);
        if (Math.random() < 0.35) tx.sparks.push({ x: tx.execHeadX, y: tx.execHeadY, vx: -tx.execHeadVX * 0.15 + (Math.random() - 0.5) * 70, vy: -50 + Math.random() * 70, life: 0.24 + Math.random() * 0.28, col: "#eb1a29" });
        tx.execBodyVY += 540 * dt;
        tx.execBodyX += tx.execBodyVX * dt; tx.execBodyY += tx.execBodyVY * dt;
        tx.execBodyRot -= tx.execHFace * 4.8 * dt;
        if (tx.execBodyY < TX_FLOOR_Y + 60 && Math.random() < 0.45) txSpawnMist(tx.execBodyX, tx.execBodyY - 8, 1, 40);
        if (tx.stateT <= 0) {
          tx.state = "exec_collapse"; tx.stateT = 1.95;
          tx.execTX = tx.execHX - tx.execHFace * 18; tx.execTY = TX_HERO_Y;
          tx.cinemaSub = "ГОЛОВА В ТЕМНОТЕ. ТЫ — СЛЕДУЮЩИЙ.";
          if (!tx.execLaugh) { tx.execLaugh = true; playSfx("exe_laugh", 1.0, 0.35); }
        }
      } else if (tx.state === "exec_collapse") {
        const p = 1 - Math.max(0, Math.min(1, tx.stateT / 1.95));
        tx.cinemaZoom = 1.06 - 0.06 * p;
        tx.cinemaFade = Math.max(0, Math.min(1, (p - 0.52) / 0.48));
        if (tx.stateT <= 0) {
          tx.state = "exec_video"; tx.cinemaFade = 1; tx.cinemaSub = "";
          playExeGoVideo(() => { if (mode === "tails_exe" && tx) { tx.state = "exec_done"; tx.endScreen = "gameover"; tx.cinemaFade = 0; } });
        }
      } else if (tx.state === "exec_video") {
        tx.cinemaFade = 1;
      }
      jumpPressedThisFrame = false;
      return;
    }

    if (tx.state === "win_seq") {
      tx.stateT -= dt; tx.cinemaBar = Math.min(1, tx.cinemaBar + dt * 1.6); tx.by += Math.sin(tx.t * 24) * 18 * dt;
      if (Math.random() < 0.35) txSpawnMist(tx.bx, tx.by, 2, 120);
      if (tx.stateT <= 0) { tx.endScreen = "win"; playBgm("ending_true"); }
      jumpPressedThisFrame = false;
      return;
    }
    if (tx.endScreen) { jumpPressedThisFrame = false; return; }

    // --- Hero movement ---
    const dir = (keys.right ? 1 : 0) - (keys.left ? 1 : 0);
    if (tx.dropkickT > 0) {
      tx.vx = tx.facing * 265;
    } else if (tx.hurtT <= 0) {
      if (dir !== 0) { tx.vx = dir * 165; tx.facing = dir; }
      else tx.vx *= Math.pow(0.001, dt);
    }
    if (jumpPressedThisFrame && tx.jumpsLeft > 0) {
      tx.vy = tx.onGround ? -305 : -270;
      tx.onGround = false; tx.jumpsLeft -= 1;
      playSfx("jump", tx.jumpsLeft === 0 ? 1.18 : 1.0, 0.45);
    }
    jumpPressedThisFrame = false;
    if (!keys.jump && tx.vy < -120 && tx.dropkickT <= 0) tx.vy *= 0.65;
    if (!tx.onGround && keys.down && tx.dropkickCd <= 0 && tx.dropkickT <= 0 && !tx.dropkickUsedAir && tx.hurtT <= 0) {
      tx.dropkickT = 0.24; tx.dropkickCd = 0.55; tx.dropkickUsedAir = true; tx.vy = Math.min(tx.vy, 30);
      playSfx("dropkick", 1.0, 0.6);
    }
    const prevY = tx.py;
    tx.vy = Math.min(480, tx.vy + 760 * dt);
    tx.px = Math.max(24, Math.min(552, tx.px + tx.vx * dt));
    tx.py += tx.vy * dt;
    tx.onGround = false;
    const plats = [{ x: 68, y: 187, w: 88 }, { x: 420, y: 187, w: 88 }];
    if (tx.phase >= 2) plats.push({ x: 244, y: 143, w: 88 });
    if (tx.vy >= 0 && !keys.down) {
      for (const pl of plats) {
        if (tx.px > pl.x - 8 && tx.px < pl.x + pl.w + 8 && prevY + 18 <= pl.y + 4 && tx.py + 18 >= pl.y) {
          tx.py = pl.y - 18; tx.vy = 0; tx.onGround = true; tx.jumpsLeft = 2; tx.dropkickUsedAir = false;
        }
      }
    }
    if (tx.py >= TX_HERO_Y) { tx.py = TX_HERO_Y; tx.vy = 0; tx.onGround = true; tx.jumpsLeft = 2; tx.dropkickUsedAir = false; }

    // --- Boss AI ---
    tx.stateT -= dt; tx.subT += dt;
    const hx = tx.px, hy = tx.py;
    if (tx.state === "appear") {
      tx.by = 148 + Math.sin(tx.t * 3) * 12; tx.balpha = Math.min(1, 1 - tx.stateT / 1.2);
      if (tx.stateT <= 0) txStartAttack(txPickAttack());
    } else if (tx.state === "taunt_open") {
      tx.vulnerable = true; tx.by += (224 - tx.by) * Math.min(1, dt * 7); tx.bdir = hx < tx.bx ? -1 : 1;
      if (tx.stateT <= 0) { tx.vulnerable = false; txStartAttack(txPickAttack()); }
    } else if (tx.state === "hurt") {
      tx.vulnerable = false; tx.bx = Math.max(48, Math.min(528, tx.bx - tx.bdir * 95 * dt));
      if (tx.stateT <= 0) {
        if (tx.hp === 10 && tx.phase === 1) { txEnterPhase(2); tx.state = "taunt_open"; tx.stateT = 0.35; tx.vulnerable = false; }
        else if (tx.hp === 5 && tx.phase === 2) { txEnterPhase(3); tx.state = "taunt_open"; tx.stateT = 0.35; tx.vulnerable = false; }
        else txStartAttack(txPickAttack());
      }
    } else if (tx.state === "swoop_dive") {
      if (tx.subStep === 0) {
        tx.by = 84 + Math.sin(tx.t * 8) * 5; tx.targetX = hx; tx.targetY = TX_HERO_Y; tx.bdir = hx < tx.bx ? -1 : 1;
        if (tx.subT >= 0.62) {
          tx.subStep = 1; tx.subT = 0; const dx = tx.targetX - tx.bx, dy = tx.targetY - tx.by, ln = Math.hypot(dx, dy) || 1;
          tx.bvx = (dx / ln) * 310; tx.bvy = (dy / ln) * 310; playSfx("dropkick", 1.1, 0.5);
        }
      } else if (tx.subStep === 1) {
        tx.bx += tx.bvx * dt; tx.by += tx.bvy * dt;
        if (Math.random() < 0.6) tx.afterimages.push({ x: tx.bx, y: tx.by, dir: tx.bdir, s: `tx_fly_${Math.floor(tx.t * 16) % 4}`, a: 0.55, g: false });
        if (tx.by >= 224) { tx.by = 224; tx.bvx = tx.bdir * 215; tx.subStep = 2; tx.subT = 0; tx.shake = Math.max(tx.shake, 4.5); playSfx("stomp", 0.85, 0.5); }
      } else {
        tx.bx = Math.max(48, Math.min(528, tx.bx + tx.bvx * dt)); tx.bvx *= (1 - dt * 2.2); tx.vulnerable = tx.subT > 0.25;
      }
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.45; }
    } else if (tx.state === "twin_tail_boomerang") {
      if (tx.subStep === 0 && tx.subT >= 0.35) {
        tx.subStep = 1; const sd = hx < tx.bx ? -1 : 1;
        tx.projs.push({ x: tx.bx, y: tx.by, vx: sd * 240, vy: -35, life: 2.4, kind: "tail", rot: 0, grav: 0, r: 11, col: "#ffa626", ret: true, hx: tx.bx });
        tx.projs.push({ x: tx.bx, y: tx.by - 18, vx: sd * 210, vy: 35, life: 2.4, kind: "tail", rot: 1.6, grav: 0, r: 11, col: "#ffa626", ret: true, hx: tx.bx });
        playSfx("exe_deflect", 1.1, 0.55);
      }
      tx.vulnerable = tx.subT > 0.9;
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.4; }
    } else if (tx.state === "spike_erupt") {
      if (tx.subStep === 0 && tx.subT >= 0.25) {
        tx.subStep = 1;
        [-96, 0, 96].forEach((off) => tx.spikes.push({ x: Math.max(36, Math.min(540, hx + off)), warn: 0.68, life: 1.8, h: 0, maxH: 48 }));
        playSfx("exe_static", 1.15, 0.45);
      }
      tx.vulnerable = tx.subT > 1.25; tx.by += ((tx.vulnerable ? 224 : 112) - tx.by) * Math.min(1, dt * 5);
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.4; }
    } else if (tx.state === "helix_orbs") {
      if (tx.subStep < 5 && tx.subT >= 0.24 * (tx.subStep + 1)) {
        tx.subStep += 1;
        tx.projs.push({ x: tx.bx, y: 190 + Math.sin(tx.subStep * 1.45) * 46, vx: tx.bdir * 185, vy: 0, life: 3.4, kind: "orb", rot: 0, grav: 0, r: 8, col: "#ff4738", ret: false, hx: tx.bx });
        playSfx("tick", 0.9 + tx.subStep * 0.1, 0.45);
      }
      tx.vulnerable = tx.subStep >= 5;
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.35; }
    } else if (tx.state === "propeller_drop") {
      if (tx.subStep === 0) {
        tx.bx += (hx - tx.bx) * Math.min(1, dt * 4.5); tx.by = 66;
        if (tx.subT >= 0.82) { tx.subStep = 1; tx.subT = 0; tx.bvy = 390; playSfx("dropkick", 0.86, 0.5); }
      } else if (tx.subStep === 1) {
        tx.by += tx.bvy * dt;
        if (tx.by >= 224) {
          tx.by = 224; tx.subStep = 2; tx.subT = 0; tx.shake = 8.5; tx.flashA = 0.28; playSfx("stomp", 0.72, 0.65);
          txSpawnBurst(tx.bx, TX_FLOOR_Y - 8, 1.4, 0.30); txSpawnSlash(tx.bx, TX_FLOOR_Y - 14, -Math.PI * 0.5, false, 1.3, 0.22);
          tx.rings.push({ x: tx.bx, y: TX_FLOOR_Y - 6, r: 10, maxR: 120, life: 0.42, maxLife: 0.42, col: "#ff7333" });
          tx.shockwaves.push({ x: tx.bx, vx: 195 }, { x: tx.bx, vx: -195 });
        }
      } else tx.vulnerable = true;
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.55; }
    } else if (tx.state === "fake_blink") {
      if (tx.subStep === 0) {
        tx.balpha = Math.min(1, tx.subT / 0.55);
        if (tx.subT >= 0.65) { tx.subStep = 1; tx.subT = 0; tx.balpha = 1; tx.bvx = (hx >= tx.bx ? 1 : -1) * 285; playSfx("dropkick", 1.18, 0.55); }
      } else {
        tx.bx = Math.max(44, Math.min(532, tx.bx + tx.bvx * dt)); tx.bvx *= (1 - dt * 2.4);
        if (Math.random() < 0.55) tx.afterimages.push({ x: tx.bx, y: tx.by, dir: tx.bdir, s: "tx_lunge_2", a: 0.55, g: true });
        tx.vulnerable = tx.subT > 0.35;
      }
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.4; }
    } else if (tx.state === "blood_geyser") {
      if (tx.subStep < 2 && tx.subT >= tx.subStep * 0.95) {
        tx.subStep += 1;
        const xs = tx.subStep === 1 ? [84, 200, 316, 432, 512] : [140, 256, 372, 476];
        xs.forEach((gx) => tx.geysers.push({ x: gx, warn: 0.68, life: 1.32, w: 30 }));
        playSfx("exe_static", 0.92, 0.45);
      }
      tx.vulnerable = tx.subT > 1.85; tx.by += ((tx.vulnerable ? 224 : 96) - tx.by) * Math.min(1, dt * 5);
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.35; }
    } else if (tx.state === "twin_phantoms") {
      tx.by = 108 + Math.sin(tx.t * 7) * 8;
      if (tx.subStep === 0 && tx.subT >= 1.2) { tx.subStep = 1; tx.vulnerable = true; tx.by = 224; playSfx("exe_teleport", 1.15, 0.55); }
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.4; }
    } else if (tx.state === "tail_whip_fan") {
      if (tx.subStep === 0 && tx.subT >= 0.48) {
        tx.subStep = 1;
        for (let fi = 0; fi < 5; fi++) {
          const ang = Math.PI * (0.16 + (0.68 * fi) / 4);
          tx.projs.push({ x: tx.bx, y: tx.by, vx: Math.cos(ang) * 205, vy: Math.sin(ang) * 195, life: 2.6, kind: "tail", rot: fi, grav: 0, r: 10, col: "#ff8f29", ret: false, hx: tx.bx });
        }
        playSfx("exe_deflect", 0.95, 0.55);
      }
      tx.vulnerable = tx.subT > 1.1; if (tx.vulnerable) tx.by += (224 - tx.by) * Math.min(1, dt * 6);
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.65; }
    } else if (tx.state === "mirror_swoop") {
      if (tx.subStep === 0) {
        tx.bx += 340 * dt;
        if (Math.random() < 0.65) tx.afterimages.push({ x: tx.bx, y: tx.by, dir: tx.bdir, s: `tx_chase_${Math.floor(tx.t * 16) % 2}`, a: 0.5, g: false });
        if (tx.bx > 550) { tx.subStep = 1; tx.bx = 548; tx.by = 168; tx.bdir = -1; playSfx("dropkick", 1.12, 0.55); }
      } else {
        tx.bx -= 355 * dt;
        if (Math.random() < 0.65) tx.afterimages.push({ x: tx.bx, y: tx.by, dir: tx.bdir, s: `tx_chase_${Math.floor(tx.t * 16) % 2}`, a: 0.5, g: false });
        if (tx.bx < 46) { tx.bx = 46; tx.by = 224; tx.vulnerable = true; }
      }
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.35; }
    } else if (tx.state === "flower_barrage") {
      if (tx.subStep === 0 && tx.subT >= 0.45) {
        tx.subStep = 1; tx.flowerGlow = 1;
        TX_FLOWERS.forEach((fl) => {
          const fy = TX_FLOOR_Y - 46, dx = hx - fl.x, dy = hy - fy, ln = Math.hypot(dx, dy) || 1;
          tx.projs.push({ x: fl.x, y: fy, vx: (dx / ln) * 175, vy: (dy / ln) * 175, life: 3.0, kind: "seed", rot: 0, grav: 0, r: 7, col: "#e0e6f5", ret: false, hx: fl.x });
        });
        playSfx("exe_hit", 1.35, 0.45);
      }
      tx.vulnerable = tx.subT > 1.1; tx.by += ((tx.vulnerable ? 224 : 92) - tx.by) * Math.min(1, dt * 5);
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.35; }
    } else if (tx.state === "shadow_spike_wave") {
      if (tx.subStep < 8 && tx.subT >= tx.subStep * 0.16) {
        const sx = 70 + tx.subStep * 62;
        if (Math.abs(sx - 288) > 36) tx.spikes.push({ x: sx, warn: 0.48, life: 1.15, h: 0, maxH: 54 });
        tx.subStep += 1; playSfx("tick", 1 + tx.subStep * 0.06, 0.45);
      }
      tx.vulnerable = tx.subT > 1.4; tx.by += ((tx.vulnerable ? 224 : 110) - tx.by) * Math.min(1, dt * 5);
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.35; }
    } else if (tx.state === "crouch_ambush") {
      if (tx.subStep === 0 && tx.subT >= 0.65) {
        tx.subStep = 1; tx.subT = 0; tx.balpha = 1; const r = hx < 288;
        tx.bx = r ? 464 : 112; tx.by = 174; tx.bdir = r ? -1 : 1; playSfx("exe_teleport", 1.0, 0.5);
      } else if (tx.subStep === 1 && tx.subT >= 0.42) {
        tx.subStep = 2; tx.subT = 0; tx.bvx = tx.bdir * 320; tx.bvy = 120; playSfx("dropkick", 1.02, 0.55);
      } else if (tx.subStep === 2) {
        tx.bx = Math.max(44, Math.min(532, tx.bx + tx.bvx * dt)); tx.by = Math.min(224, tx.by + tx.bvy * dt);
        if (Math.random() < 0.65) tx.afterimages.push({ x: tx.bx, y: tx.by, dir: tx.bdir, s: "tx_taunt_c_0", a: 0.55, g: false });
        tx.vulnerable = tx.subT > 0.35;
      }
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.3; }
    } else if (tx.state === "triple_phantom_rush") {
      if (tx.subStep === 0 && tx.subT >= 0.85) { tx.subStep = 1; tx.subT = 0; tx.bvx = tx.bdir * 375; playSfx("dropkick", 0.92, 0.55); }
      else if (tx.subStep === 1) {
        tx.bx = Math.max(42, Math.min(534, tx.bx + tx.bvx * dt));
        if (Math.random() < 0.7) tx.afterimages.push({ x: tx.bx, y: tx.by, dir: tx.bdir, s: "tx_lunge_3", a: 0.55, g: false });
        tx.vulnerable = tx.subT > 0.6;
      }
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.25; }
    } else if (tx.state === "blood_rain") {
      if (tx.subStep < 10 && tx.subT >= tx.subStep * 0.22) {
        tx.subStep += 1; const rx = 38 + Math.random() * 500;
        const isTail = tx.subStep % 3 === 0;
        tx.projs.push({ x: rx, y: 46, vx: (Math.random() - 0.5) * 110, vy: 215, life: 2.4, kind: isTail ? "tail" : "drop", rot: 0, grav: 45, r: isTail ? 10 : 7, col: "#ff2933", ret: false, hx: rx });
        playSfx("tick", 0.78 + Math.random() * 0.28, 0.38);
      }
      tx.vulnerable = tx.subT > 2.2; tx.by += ((tx.vulnerable ? 224 : 78) - tx.by) * Math.min(1, dt * 4.5);
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.25; }
    } else if (tx.state === "void_cross_slash") {
      tx.beams.forEach((b) => { b.ang += dt * 0.45; });
      tx.vulnerable = tx.subT > 1.75;
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.25; }
    } else if (tx.state === "eruption_prison") {
      if (tx.subStep < 3 && tx.subT >= 0.48 * (tx.subStep + 1)) {
        tx.subStep += 1; tx.geysers.push({ x: Math.max(82, Math.min(494, hx)), warn: 0.62, life: 1.15, w: 36 });
        playSfx("exe_static", 1.1, 0.45);
      }
      tx.vulnerable = tx.subT > 1.85; tx.by += ((tx.vulnerable ? 224 : 94) - tx.by) * Math.min(1, dt * 5);
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.3; }
    } else if (tx.state === "spiral_eyes") {
      if (tx.subStep < 10 && tx.subT >= tx.subStep * 0.14) {
        const aa = tx.subStep * 0.68 + tx.t * 2;
        tx.projs.push({ x: tx.bx, y: tx.by, vx: Math.cos(aa) * 180, vy: Math.sin(aa) * 180, life: 3.2, kind: "orb", rot: 0, grav: 0, r: 7.5, col: "#ff383d", ret: false, hx: tx.bx });
        tx.subStep += 1; playSfx("tick", 1.18, 0.35);
      }
      tx.vulnerable = tx.subStep >= 10; if (tx.vulnerable) tx.by += (224 - tx.by) * Math.min(1, dt * 6);
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.3; }
    } else if (tx.state === "predator_feint") {
      if (tx.subStep === 0 && tx.subT >= 0.42) {
        tx.subStep = 1; tx.subT = 0;
        tx.phantoms.push({ x: Math.max(48, Math.min(528, hx - 90)), y: 224, vx: 0, vy: 0, dir: 1, life: 0.7, maxLife: 0.7, s: "tx_phantom_fade", a: 0.9 });
        playSfx("exe_teleport", 1.28, 0.5);
      } else if (tx.subStep === 1 && tx.subT >= 0.48) {
        tx.subStep = 2; tx.subT = 0; tx.balpha = 1; tx.bx = Math.max(46, Math.min(530, hx + (hx < 288 ? 150 : -150))); tx.by = 224;
        tx.bdir = hx < tx.bx ? -1 : 1; tx.bvx = tx.bdir * 420; playSfx("dropkick", 1.25, 0.55);
      } else if (tx.subStep === 2) {
        tx.bx = Math.max(40, Math.min(536, tx.bx + tx.bvx * dt)); tx.bvx *= (1 - dt * 2.1);
        if (Math.random() < 0.72) tx.afterimages.push({ x: tx.bx, y: tx.by, dir: tx.bdir, s: "tx_lunge_2", a: 0.55, g: true });
        tx.vulnerable = tx.subT > 0.38;
      }
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.35; }
    } else if (tx.state === "eyeball_storm") {
      if (tx.subStep === 0 && tx.subT >= 0.35) {
        tx.subStep = 1; tx.flowerGlow = 1;
        TX_FLOWERS.forEach((fl) => {
          const fy = TX_FLOOR_Y - 46, dx = hx - fl.x, dy = hy - fy, ln = Math.hypot(dx, dy) || 1;
          tx.projs.push({ x: fl.x, y: fy, vx: (dx / ln) * 190, vy: (dy / ln) * 190, life: 3.0, kind: "seed", rot: 0, grav: 0, r: 7, col: "#ff4d5c", ret: false, hx: fl.x });
        });
        tx.projs.push({ x: 560, y: 224, vx: -245, vy: 0, life: 3.0, kind: "tail", rot: 0, grav: 0, r: 11, col: "#ffa626", ret: false, hx: 560 });
        tx.projs.push({ x: 16, y: 174, vx: 235, vy: 0, life: 3.0, kind: "tail", rot: 1.2, grav: 0, r: 11, col: "#ffa626", ret: false, hx: 16 });
        playSfx("exe_deflect", 0.9, 0.55);
      } else if (tx.subStep === 1 && tx.subT >= 1.45) {
        tx.subStep = 2; tx.bx = 288; tx.by = 224; tx.vulnerable = true; tx.shake = 6.5; playSfx("stomp", 0.78, 0.65);
      }
      if (tx.stateT <= 0) { tx.state = "taunt_open"; tx.stateT = 1.65; }
    }

    // --- Update Hazards ---
    for (let i = tx.projs.length - 1; i >= 0; i--) {
      const p = tx.projs[i]; p.life -= dt; p.vy += p.grav * dt;
      if (p.ret && p.life < 1.55) p.vx += Math.sign(p.hx - p.x) * 420 * dt;
      p.x += p.vx * dt; p.y += p.vy * dt; p.rot += dt * 14;
      if (p.life <= 0 || p.x < -30 || p.x > CAM_W + 30 || p.y > CAM_H + 30) tx.projs.splice(i, 1);
      else if (p.kind === "drop" && p.y >= TX_FLOOR_Y - 2) { txSpawnBurst(p.x, TX_FLOOR_Y - 6, 0.72, 0.22); tx.projs.splice(i, 1); }
      else if (Math.hypot(tx.px - p.x, tx.py - p.y) < p.r + 8) { txSpawnBurst(p.x, p.y, 0.9, 0.24); txDamageHero(p.x, -210); tx.projs.splice(i, 1); }
    }
    for (let i = tx.spikes.length - 1; i >= 0; i--) {
      const sp = tx.spikes[i];
      if (sp.warn > 0) {
        sp.warn -= dt;
        if (sp.warn <= 0) { txSpawnBurst(sp.x, TX_FLOOR_Y - 8, 0.95, 0.26); tx.shake = Math.max(tx.shake, 3.2); }
      } else {
        sp.life -= dt; sp.h = Math.min(sp.maxH, sp.h + 380 * dt);
        if (Math.abs(tx.px - sp.x) < 18 && tx.py > TX_FLOOR_Y - sp.h - 8) txDamageHero(sp.x, -235);
        if (sp.life <= 0) tx.spikes.splice(i, 1);
      }
    }
    for (let i = tx.geysers.length - 1; i >= 0; i--) {
      const g = tx.geysers[i];
      if (g.warn > 0) {
        g.warn -= dt;
        if (g.warn <= 0) { txSpawnBurst(g.x, TX_FLOOR_Y - 12, 1.35, 0.30); txSpawnMist(g.x, TX_FLOOR_Y - 10, 4, 95); tx.shake = Math.max(tx.shake, 5.2); }
      } else {
        g.life -= dt;
        if (Math.abs(tx.px - g.x) < g.w * 0.52 && tx.py > 102) txDamageHero(g.x, -240);
        if (g.life <= 0) tx.geysers.splice(i, 1);
      }
    }
    for (let i = tx.phantoms.length - 1; i >= 0; i--) {
      const ph = tx.phantoms[i]; ph.life -= dt; ph.x += ph.vx * dt; ph.y += ph.vy * dt;
      if (Math.hypot(ph.vx, ph.vy) > 10 && Math.hypot(tx.px - ph.x, tx.py - ph.y) < 20) txDamageHero(ph.x, -210);
      if (ph.life <= 0) tx.phantoms.splice(i, 1);
    }
    for (let i = tx.beams.length - 1; i >= 0; i--) {
      const b = tx.beams[i];
      if (b.warn > 0) {
        b.warn -= dt;
        if (b.warn <= 0) { tx.shake = Math.max(tx.shake, 7.5); tx.flashA = Math.max(tx.flashA, 0.35); playSfx("lightning", 1.15, 0.55); }
      } else {
        b.life -= dt;
        const dx = tx.px - b.x, dy = tx.py - b.y;
        const dperp = Math.abs(dx * Math.sin(b.ang) - dy * Math.cos(b.ang));
        if (dperp < 12) txDamageHero(b.x, -220);
        if (b.life <= 0) tx.beams.splice(i, 1);
      }
    }
    for (let i = tx.shockwaves.length - 1; i >= 0; i--) {
      const sw = tx.shockwaves[i]; sw.x += sw.vx * dt;
      if (sw.x < -20 || sw.x > CAM_W + 20) tx.shockwaves.splice(i, 1);
      else if (Math.abs(tx.px - sw.x) < 14 && Math.abs(tx.py - 242) < 18) txDamageHero(sw.x, -210);
    }

    // --- Hero vs Tails.exe collision ---
    if (tx.hitInvuln <= 0 && tx.balpha > 0.45 && Math.hypot(tx.bx - tx.px, tx.by - tx.py) < 28) {
      const isDk = tx.dropkickT > 0;
      const isStomp = (tx.vy >= -10 && tx.py + 4 < tx.by) || isDk;
      if (tx.vulnerable && isStomp) {
        tx.hp -= 1; tx.hitInvuln = 0.55;
        if (isDk) { tx.dropkickT = 0; tx.vx = -tx.facing * 140; tx.vy = -245; tx.dropkickUsedAir = false; tx.jumpsLeft = 1; }
        else { tx.vy = -280; tx.onGround = false; tx.jumpsLeft = 1; }
        tx.flashA = 0.72; tx.flashCol = "#ffe059"; tx.shake = isDk ? 8.5 : 6.8; tx.hitStop = isDk ? 0.07 : 0.05; tx.glitchT = 0.25;
        playSfx("exe_hit", 1.0, 0.75);
        txSpawnBurst(tx.bx, tx.by, isDk ? 1.35 : 1.05, 0.28);
        txSpawnSlash(tx.bx, tx.by, -0.45, false, isDk ? 1.25 : 0.95, 0.20);
        tx.rings.push({ x: tx.bx, y: tx.by, r: 8, maxR: 96, life: 0.38, maxLife: 0.38, col: "#ffc23d" });
        for (let k = 0; k < 16; k++) tx.sparks.push({ x: tx.bx, y: tx.by, vx: (Math.random() - 0.5) * 480, vy: (Math.random() - 0.65) * 350, life: 0.24 + Math.random() * 0.32, col: k % 2 === 0 ? "#ffa638" : "#ffffff" });
        if (tx.hp <= 0) {
          tx.state = "win_seq"; tx.stateT = 2.6; txClearHazards(); tx.vulnerable = false;
          stopBgm(); playSfx("boss_defeat", 1.0, 0.8);
          tx.rings.push({ x: tx.bx, y: tx.by, r: 12, maxR: 210, life: 0.75, maxLife: 0.75, col: "#ffd959" });
        } else { tx.state = "hurt"; tx.stateT = 0.38; }
      } else if (!tx.vulnerable) txDamageHero(tx.bx, -210);
    }
  }

  function txGetSpriteKey() {
    const t = tx.t;
    switch (tx.state) {
      case "appear": return `tx_appear_${Math.min(2, Math.floor(t * 6) % 3)}`;
      case "hurt": return Math.floor(t * 20) % 2 === 0 ? "tx_taunt_a_3" : "tx_death_0";
      case "win_seq": return `tx_death_${Math.min(5, Math.floor((2.6 - tx.stateT) * 2.5))}`;
      case "taunt_open":
        if (tx.phase === 3) return `tx_taunt_c_${Math.floor(t * 10) % 8}`;
        if (tx.phase === 2) return `tx_taunt_b_${Math.floor(t * 8) % 8}`;
        return `tx_idle_${Math.floor(t * 7) % 3}`;
      case "swoop_dive": case "mirror_swoop": return tx.subStep === 1 ? `tx_fly_${Math.floor(t * 14) % 4}` : `tx_chase_${Math.floor(t * 14) % 2}`;
      case "propeller_drop": case "tail_whip_fan": case "spiral_eyes": return `tx_loop_${Math.floor(t * 18) % 5}`;
      case "fake_blink": case "predator_feint": return tx.subStep >= 1 ? `tx_lunge_${Math.floor(t * 12) % 4}` : "tx_taunt_a_1";
      case "crouch_ambush": return tx.subStep >= 1 ? `tx_taunt_c_${Math.floor(t * 12) % 4}` : "tx_taunt_b_0";
      case "void_cross_slash": return "tx_death_5";
      case "twin_phantoms": case "triple_phantom_rush": return tx.subStep === 0 ? `tx_taunt_b_${Math.floor(t * 10) % 4}` : `tx_lunge_${Math.floor(t * 14) % 4}`;
      case "blood_rain": case "blood_geyser": case "eruption_prison": return Math.floor(t * 8) % 2 === 0 ? "tx_taunt_c_3" : "tx_taunt_a_4";
      case "spike_erupt": case "shadow_spike_wave": return `tx_jump_${Math.floor(t * 8) % 2}`;
      case "helix_orbs": case "twin_tail_boomerang": return "tx_taunt_a_4";
      case "flower_barrage": case "eyeball_storm": return Math.floor(t * 10) % 2 === 0 ? "tx_death_4" : "tx_idle_2";
      case "exec_fade": { const p = 1 - Math.max(0, Math.min(1, tx.stateT / 1.45)); return p < 0.35 ? "tx_taunt_a_0" : p < 0.7 ? "tx_taunt_a_1" : "tx_taunt_a_3"; }
      case "exec_creep": { const p = 1 - Math.max(0, Math.min(1, tx.stateT / 1.55)); return p < 0.45 ? "tx_phantom_fade" : "tx_taunt_b_0"; }
      case "exec_snap": return tx.execSnapDone ? "tx_taunt_c_3" : "tx_lunge_2";
      case "exec_rip_toss": return tx.stateT > 1.45 ? "tx_lunge_3" : "tx_taunt_c_0";
      case "exec_collapse": return `tx_taunt_c_${Math.floor(t * 10) % 8}`;
      default: return `tx_idle_${Math.floor(t * 6) % 3}`;
    }
  }

  function txDrawSpr(k, x, y, flipH = false, sc = 1, alpha = 1, rot = 0) {
    const im = imgs[k]; if (!im || !im.complete) return;
    ctx.save(); ctx.translate(x, y); ctx.rotate(rot); ctx.scale(flipH ? -sc : sc, sc);
    ctx.globalAlpha = alpha;
    ctx.drawImage(im, -im.width * 0.5, -im.height * 0.5);
    ctx.restore();
  }

  function renderTailsExe() {
    if (!tx) return;
    const t = tx.t;
    ctx.imageSmoothingEnabled = false;
    const sx = (Math.random() - 0.5) * 2 * tx.shake;
    const sy = (Math.random() - 0.5) * 2 * tx.shake;
    ctx.save();
    if (tx.state.startsWith("exec_") && tx.cinemaZoom > 1.001) {
      ctx.translate(CAM_W * 0.5 + sx, CAM_H * 0.5 + sy);
      ctx.scale(tx.cinemaZoom, tx.cinemaZoom);
      ctx.translate(-tx.cinemaFX, -tx.cinemaFY);
    } else ctx.translate(sx, sy);

    ctx.fillStyle = "#140305"; ctx.fillRect(-32, -32, CAM_W + 64, CAM_H + 64);
    if (imgs.tx_bg_blood && imgs.tx_bg_blood.complete) {
      ctx.drawImage(imgs.tx_bg_blood, 0, 14, CAM_W, 248);
      if (tx.phase >= 2) { ctx.fillStyle = tx.phase === 2 ? "rgba(180,20,30,0.18)" : "rgba(210,12,24,0.34)"; ctx.fillRect(0, 14, CAM_W, 248); }
    }
    const op = 0.16 + 0.08 * Math.sin(t * 3.5);
    ctx.fillStyle = `rgba(242,30,40,${op})`;
    for (let ri = 0; ri < 5; ri++) {
      const ry = 198 + ri * 11;
      for (let rx = ((tx.bgScroll * (1 + ri * 0.25)) % 96) - 96; rx < CAM_W; rx += 96) ctx.fillRect(rx, ry, 42, 2);
    }
    if (imgs.tx_palm_1 && imgs.tx_palm_1.complete) ctx.drawImage(imgs.tx_palm_1, -10, 102, 71, 156);
    if (imgs.tx_palm_0 && imgs.tx_palm_0.complete) ctx.drawImage(imgs.tx_palm_0, 514, 156, 71, 100);
    for (const fl of TX_FLOWERS) {
      const fim = imgs[fl.k]; if (!fim || !fim.complete) continue;
      ctx.drawImage(fim, fl.x - fim.width * 0.5, fl.y - fim.height);
      const ey = fl.y - fim.height + (fim.height < 60 ? 13 : 18);
      const dx = tx.px - fl.x, dy = tx.py - ey, ln = Math.hypot(dx, dy) || 1;
      ctx.fillStyle = (tx.flowerGlow > 0.15 || tx.lastLifeActive || tx.phase >= 3) ? "#ff1424" : "#14050a";
      ctx.beginPath(); ctx.arc(fl.x + (dx / ln) * 2.5, ey + (dy / ln) * 2.5, 2.2, 0, Math.PI * 2); ctx.fill();
    }
    ctx.fillStyle = "#1c141a"; ctx.fillRect(0, TX_FLOOR_Y, CAM_W, 68);
    for (let gx = 0; gx < CAM_W; gx += 24) {
      for (let gy = 0; gy < 3; gy++) {
        ctx.fillStyle = ((gx / 24 + gy) % 2 === 0) ? "#0f0d0f" : "#3d383d";
        ctx.fillRect(gx, TX_FLOOR_Y + gy * 14, 24, 14);
      }
    }
    ctx.fillStyle = "#db1f2e"; ctx.fillRect(0, TX_FLOOR_Y, CAM_W, 3);
    const plats = [{ x: 68, y: 187, w: 88 }, { x: 420, y: 187, w: 88 }];
    if (tx.phase >= 2) plats.push({ x: 244, y: 143, w: 88 });
    for (const pl of plats) {
      ctx.fillStyle = "#2e2933"; ctx.fillRect(pl.x, pl.y, pl.w, 10);
      ctx.fillStyle = "#d13842"; ctx.fillRect(pl.x, pl.y, pl.w, 2.5);
    }
    for (const g of tx.geysers) {
      if (g.warn > 0) {
        const wf = imgs[`tx_fx_warn_col_${Math.floor(t * 14) % 2}`];
        if (wf && wf.complete) {
          ctx.globalAlpha = 0.75;
          for (let wy = 42 + ((t * 95) % 48) - 48; wy < TX_FLOOR_Y; wy += 48) ctx.drawImage(wf, g.x - g.w * 0.5, wy, g.w, 48);
          ctx.globalAlpha = 1;
        }
      } else {
        const gf = imgs[`tx_fx_geyser_col_${Math.floor(t * 18) % 3}`];
        if (gf && gf.complete) {
          for (let cy = TX_FLOOR_Y - 48 + ((t * 210) % 48); cy > 32; cy -= 48) {
            const topY = Math.max(42, cy), botY = Math.min(TX_FLOOR_Y, cy + 48);
            if (botY > topY) ctx.drawImage(gf, 0, 0, 36, 48, g.x - 18, topY, 36, botY - topY);
          }
        }
        const bf = imgs[`tx_fx_geyser_base_${Math.floor(t * 16) % 2}`];
        if (bf && bf.complete) ctx.drawImage(bf, g.x - 22, TX_FLOOR_Y - 18, 44, 20);
      }
    }
    for (const b of tx.beams) {
      const ca = Math.cos(b.ang) * 420, sa = Math.sin(b.ang) * 420;
      if (b.warn > 0) {
        ctx.beginPath(); ctx.moveTo(b.x - ca, b.y - sa); ctx.lineTo(b.x + ca, b.y + sa);
        ctx.strokeStyle = `rgba(255,60,66,${0.48 + 0.42 * Math.sin(t * 30)})`; ctx.lineWidth = 2.5; ctx.stroke();
      } else {
        const bk = `tx_fx_beam_red_${Math.floor(t * 22) % 2}`;
        const ux = Math.cos(b.ang), uy = Math.sin(b.ang);
        for (let seg = -8; seg <= 8; seg++) txDrawSpr(bk, b.x + ux * seg * 46, b.y + uy * seg * 46, false, 1, 1, b.ang);
      }
    }
    for (const sp of tx.spikes) {
      if (sp.warn > 0) {
        const wf = imgs[`tx_fx_warn_col_${Math.floor(t * 14) % 2}`];
        if (wf && wf.complete) { ctx.globalAlpha = 0.82; ctx.drawImage(wf, sp.x - 18, TX_FLOOR_Y - 48, 36, 48); ctx.globalAlpha = 1; }
      } else if (imgs.tx_spikes && imgs.tx_spikes.complete) {
        ctx.drawImage(imgs.tx_spikes, 0, 0, 36, 36, sp.x - 18, TX_FLOOR_Y - sp.h, 36, sp.h);
      }
    }
    for (const sw of tx.shockwaves) txDrawSpr(`tx_fx_shockwave_${Math.floor(t * 18) % 3}`, sw.x, TX_FLOOR_Y - 12, sw.vx < 0, 1.15);
    for (const af of tx.afterimages) txDrawSpr(af.s, af.x, af.y, af.dir > 0, 1, af.a * 0.75);
    for (const ph of tx.phantoms) txDrawSpr(ph.s, ph.x, ph.y, ph.dir > 0, 1, Math.max(0, ph.life / ph.maxLife) * ph.a);
    for (const p of tx.projs) {
      if (p.kind === "tail" && imgs.tx_tail_proj && imgs.tx_tail_proj.complete) txDrawSpr("tx_tail_proj", p.x, p.y, false, 1.25, 1, p.rot);
      else if (p.kind === "drop") txDrawSpr(`tx_fx_blood_drop_${Math.floor(t * 14) % 2}`, p.x, p.y, false, 1.15);
      else if (p.kind === "seed") txDrawSpr(`tx_fx_seed_${Math.floor(t * 16) % 3}`, p.x, p.y, false, 1.1, 1, p.rot * 0.25);
      else txDrawSpr(`tx_fx_orb_${Math.floor(t * 16) % 3}`, p.x, p.y, false, 1.15);
    }

    if (tx.execPuddleA > 0.02 && tx.state.startsWith("exec_")) {
      txDrawSpr("tx_fx_blood_puddle", tx.execHX, TX_FLOOR_Y - 2, false, 1.15, tx.execPuddleA);
    }

    if (tx.state.startsWith("exec_")) {
      if (tx.state === "exec_rip_toss" || tx.state === "exec_collapse") {
        if (tx.execBodyY < CAM_H + 64 && imgs.hero_dec_body && imgs.hero_dec_body.complete) {
          const sb = skinImg(imgs.hero_dec_body);
          ctx.save(); ctx.translate(tx.execBodyX, tx.execBodyY); ctx.rotate(tx.execBodyRot);
          if (tx.execHFace < 0) ctx.scale(-1, 1);
          ctx.drawImage(sb, -sb.width * 0.5, -sb.height * 0.5); ctx.restore();
        }
        if (tx.execHeadX > -48 && tx.execHeadX < CAM_W + 48 && tx.execHeadY < CAM_H + 48 && imgs.hero_dec_head && imgs.hero_dec_head.complete) {
          const sh = skinImg(imgs.hero_dec_head);
          ctx.save(); ctx.translate(tx.execHeadX, tx.execHeadY); ctx.rotate(tx.execHeadRot);
          ctx.scale(tx.execHFace < 0 ? -1.05 : 1.05, 1.05);
          ctx.drawImage(sh, -sh.width * 0.5, -sh.height * 0.5); ctx.restore();
        }
      } else {
        let hk = `hero_sad_sit_${Math.floor(t * 2.5) % 2}`, hyo = 0;
        if (tx.state === "exec_snap" && tx.execSnapDone) { hk = "hero_hurt"; hyo = -3; }
        const him = imgs[hk]; if (him && him.complete) {
          const sh = skinImg(him);
          ctx.save(); ctx.translate(tx.execHX, tx.execHY + hyo); ctx.rotate(tx.state === "exec_snap" ? tx.execHRot : 0);
          if (tx.execHFace < 0) ctx.scale(-1, 1);
          ctx.drawImage(sh, -sh.width * 0.5, -sh.height * 0.5); ctx.restore();
        }
      }
      if (tx.execTA > 0.02) {
        txDrawSpr(txGetSpriteKey(), tx.execTX, tx.execTY, tx.bdir > 0, 1.05, tx.execTA);
        if (tx.state === "exec_creep") txDrawSpr(`tx_fx_eye_flash_${Math.floor(t * 10) % 2}`, tx.execTX + tx.bdir * 4, tx.execTY - 9, false, 1.05, tx.execTA);
      }
      if (tx.state === "exec_snap" && tx.execSnapDone && tx.execSnapFlash > 0.05) {
        txDrawSpr(`tx_fx_bone_crack_${tx.execSnapFlash > 0.5 ? 0 : 1}`, tx.execHX, tx.execHY - 8, false, 1.35, tx.execSnapFlash);
      }
    } else {
      // Draw Hero
      const blink = tx.heroInvuln > 0 && Math.floor(t * 20) % 2 === 0;
      if (!blink) {
        const sp = pickHeroSprite({
          vx: tx.vx, vy: tx.vy, onGround: tx.onGround, hurt: tx.hurtT > 0,
          panic: tx.lastLifeActive, dropkick: tx.dropkickT > 0, doubleJumping: tx.jumpsLeft === 0 && !tx.onGround,
          victory: tx.endScreen === "win", noCrouch: !tx.onGround,
        });
        if (sp && sp.complete) {
          const sh = skinImg(sp);
          ctx.save(); ctx.translate(tx.px, tx.py); if (tx.facing < 0) ctx.scale(-1, 1);
          ctx.drawImage(sh, -sh.width * 0.5, -sh.height * 0.5); ctx.restore();
        }
      }
      if ((tx.state === "swoop_dive" && tx.subStep === 0) || (tx.state === "predator_feint" && tx.subStep === 1)) {
        txDrawSpr(`exe_fx_reticle_${Math.floor(t * 10) % 2}`, tx.px, tx.py, false, 1, 0.85);
      }
      if (tx.state === "propeller_drop" && tx.subStep === 0) {
        const wf = imgs[`tx_fx_warn_col_${Math.floor(t * 14) % 2}`];
        if (wf && wf.complete) {
          ctx.globalAlpha = 0.65;
          for (let wy = tx.by + 12; wy < TX_FLOOR_Y; wy += 48) ctx.drawImage(wf, tx.bx - 16, wy, 32, Math.min(48, TX_FLOOR_Y - wy));
          ctx.globalAlpha = 1;
        }
      }
      if (tx.flowerGlow > 0.15) {
        const fgk = `tx_fx_eye_flash_${Math.floor(t * 12) % 2}`;
        for (const fl of TX_FLOWERS) {
          const fy = fl.y - (fl.k === "tx_flower_0" || fl.k === "tx_flower_2" ? 56 : 38);
          txDrawSpr(fgk, fl.x, fy, false, 0.9, tx.flowerGlow);
        }
      }
      if (tx.balpha > 0.02 && tx.endScreen !== "win") {
        if (["propeller_drop", "tail_whip_fan", "spiral_eyes", "swoop_dive"].includes(tx.state)) {
          txDrawSpr(`tx_fx_vortex_${Math.floor(t * 18) % 2}`, tx.bx, tx.by + 14, false, 1, 0.85 * tx.balpha);
        }
        if (tx.vulnerable) {
          const vp = 0.72 + 0.28 * Math.sin(t * 18);
          txDrawSpr(`tx_fx_ring_blast_${Math.floor(t * 10) % 3}`, tx.bx, tx.by, false, 1.05, 0.55 * vp);
        }
        txDrawSpr(txGetSpriteKey(), tx.bx, tx.by, tx.bdir > 0, 1, tx.balpha);
        if (["swoop_dive", "mirror_swoop", "fake_blink", "crouch_ambush", "predator_feint", "triple_phantom_rush"].includes(tx.state) && tx.subStep >= 1) {
          txDrawSpr(`tx_fx_slash_${Math.floor(t * 16) % 3}`, tx.bx + tx.bdir * 16, tx.by, tx.bdir < 0, 1.05, 0.85);
        }
        if (tx.state === "win_seq") {
          ctx.fillStyle = `rgba(255,240,198,${0.45 + 0.35 * Math.sin(t * 32)})`;
          ctx.fillRect(tx.bx - 10, 0, 20, TX_FLOOR_Y);
        }
      }
    }

    for (const r of tx.rings) {
      const pr = 1 - Math.max(0, r.life / r.maxLife);
      txDrawSpr(`tx_fx_ring_blast_${Math.min(2, Math.floor(pr * 3))}`, r.x, r.y, false, Math.max(0.4, r.r / 18), 1 - pr);
    }
    for (const sl of tx.slashes) {
      const ps = 1 - Math.max(0, sl.life / sl.maxLife);
      txDrawSpr(`tx_fx_slash_${Math.min(2, Math.floor(ps * 3))}`, sl.x, sl.y, sl.flip, sl.sc, 1 - ps * 0.7, sl.rot);
    }
    for (const bt of tx.bursts) {
      const pb = 1 - Math.max(0, bt.life / bt.maxLife);
      txDrawSpr(`tx_fx_blood_burst_${Math.min(2, Math.floor(pb * 3))}`, bt.x, bt.y, false, bt.sc, 1 - pb * 0.35);
    }
    for (const m of tx.mist) txDrawSpr(`exe_fx_mist_${m.f}`, m.x, m.y, false, m.sz / 28, Math.max(0, m.life / m.maxLife) * 0.85, m.rot);
    for (const s of tx.sparks) { ctx.fillStyle = s.col; ctx.fillRect(s.x - 2, s.y - 2, 4, 4); }
    ctx.restore();

    // --- Overlays (Last-Life Monochrome Eclipse, HUD, Subtitles, End screens) ---
    if (tx.lastLifeActive) {
      const hb = 0.5 + 0.5 * Math.sin(t * 6.5);
      ctx.fillStyle = "rgba(36,36,42,0.38)"; ctx.fillRect(0, 0, CAM_W, CAM_H);
      ctx.fillStyle = "rgba(0,0,0,0.24)";
      for (let sy = 0; sy < CAM_H; sy += 3) ctx.fillRect(0, sy, CAM_W, 1);
      if (Math.random() < 0.32) { ctx.fillStyle = "rgba(216,216,230,0.18)"; ctx.fillRect(0, 24 + Math.random() * 270, CAM_W, 2 + Math.random() * 5); }
      const vc = `rgba(192,14,26,${0.32 + hb * 0.22})`;
      ctx.fillStyle = vc; ctx.fillRect(0, 0, CAM_W, 22); ctx.fillRect(0, CAM_H - 22, CAM_W, 22); ctx.fillRect(0, 0, 26, CAM_H); ctx.fillRect(CAM_W - 26, 0, 26, CAM_H);
      for (const a of tx.ash) { ctx.fillStyle = `rgba(220,220,232,${a.a})`; ctx.fillRect(a.x, a.y, a.sz, a.sz); }
      if (Math.sin(t * 2.1) > 0.92) txDrawSpr("tx_phantom_fade", Math.floor(t) % 2 === 0 ? 48 : 528, 202, false, 1, 0.24);
    }
    if (tx.glitchT > 0) {
      ctx.fillStyle = "rgba(242,56,66,0.22)";
      for (let gi = 0; gi < 5; gi++) ctx.fillRect(0, Math.random() * CAM_H, CAM_W, 2 + Math.random() * 8);
    }
    if (tx.flashA > 0.01) { ctx.globalAlpha = tx.flashA; ctx.fillStyle = tx.flashCol; ctx.fillRect(0, 0, CAM_W, CAM_H); ctx.globalAlpha = 1; }
    if (tx.execSnapFlash > 0.02) { ctx.fillStyle = `rgba(255,42,46,${tx.execSnapFlash * 0.72})`; ctx.fillRect(0, 0, CAM_W, CAM_H); }

    // Top bar & Boss HP bar
    if (!tx.state.startsWith("exec_") && !tx.endScreen) {
      ctx.fillStyle = "rgba(14,8,12,0.82)"; ctx.fillRect(0, 0, CAM_W, 28);
      const rk = `hp_ring_${Math.max(0, Math.min(3, tx.heroHp))}`;
      if (imgs[rk] && imgs[rk].complete) ctx.drawImage(imgs[rk], 10, 3, 22, 22);
      ctx.font = "bold 12px monospace"; ctx.fillStyle = "#e0e8ff"; ctx.textAlign = "left";
      ctx.fillText(`×${Math.max(0, tx.lives)}`, 36, 18);
      ctx.fillStyle = "#ff8f29"; ctx.textAlign = "center";
      ctx.fillText("TAILS.EXE", CAM_W * 0.5, 18);
      ctx.fillStyle = "rgba(200,210,235,0.75)"; ctx.font = "10px monospace"; ctx.textAlign = "right";
      ctx.fillText("ESC — выход", CAM_W - 10, 17);

      ctx.fillStyle = "rgba(14,8,12,0.82)"; ctx.fillRect(156, CAM_H - 30, 264, 22);
      ctx.fillStyle = "#3a161c"; ctx.fillRect(162, CAM_H - 21, 252, 9);
      ctx.fillStyle = tx.phase === 3 ? "#ff2636" : tx.phase === 2 ? "#ff6830" : "#ff992e";
      ctx.fillRect(162, CAM_H - 21, 252 * Math.max(0, tx.hp / TX_MAX_HP), 9);
      ctx.font = "bold 9px monospace"; ctx.fillStyle = "#fff0e0"; ctx.textAlign = "center";
      ctx.fillText(`ФАЗА ${tx.phase}/3  •  HP ${Math.max(0, tx.hp)}/${TX_MAX_HP}${tx.vulnerable ? "  •  УДАРЬ!" : ""}`, CAM_W * 0.5, CAM_H - 23);

      if (tx.popupT > 0) {
        ctx.font = "bold 13px monospace"; ctx.fillStyle = tx.popupCol; ctx.textAlign = "center";
        ctx.fillText(tx.popup, CAM_W * 0.5, 48);
      }
    }

    if (tx.cinemaBar > 0.01) {
      const bh = 42 * tx.cinemaBar;
      ctx.fillStyle = "#000000"; ctx.fillRect(0, 0, CAM_W, bh); ctx.fillRect(0, CAM_H - bh, CAM_W, bh);
    }
    if (tx.cinemaSub && !tx.endScreen) {
      ctx.font = "bold 13px monospace"; ctx.fillStyle = "#ffe0e0"; ctx.textAlign = "center";
      ctx.fillText(tx.cinemaSub, CAM_W * 0.5, CAM_H - 16);
    }
    if (tx.cinemaFade > 0.01) { ctx.fillStyle = `rgba(0,0,0,${tx.cinemaFade})`; ctx.fillRect(0, 0, CAM_W, CAM_H); }

    if (tx.endScreen === "win") {
      ctx.fillStyle = "rgba(15,10,5,0.75)"; ctx.fillRect(0, 0, CAM_W, CAM_H);
      ctx.textAlign = "center"; ctx.font = "bold 24px monospace"; ctx.fillStyle = "#ffd147";
      ctx.fillText("TAILS.EXE УНИЧТОЖЕН!", CAM_W * 0.5, 118);
      ctx.font = "12px monospace"; ctx.fillStyle = "#ffffff";
      ctx.fillText("Кровавое море затихло. Все 3 фазы пройдены!", CAM_W * 0.5, 152);
      ctx.font = "11px monospace"; ctx.fillStyle = "#d9e6ff";
      ctx.fillText("R — реванш   •   ESC — в Dev Room", CAM_W * 0.5, 210);
    } else if (tx.endScreen === "gameover") {
      ctx.fillStyle = "rgba(10,0,3,0.88)"; ctx.fillRect(0, 0, CAM_W, CAM_H);
      ctx.textAlign = "center"; ctx.font = "bold 26px monospace"; ctx.fillStyle = "#ff2938";
      ctx.fillText("ШЕЯ СЛОМАНА", CAM_W * 0.5, 112);
      ctx.font = "12px monospace"; ctx.fillStyle = "#ebdcdc";
      ctx.fillText("Голова улетела в темноту, а тело поглотило море...", CAM_W * 0.5, 148);
      ctx.font = "11px monospace"; ctx.fillStyle = "#d9e0f2";
      ctx.fillText("R / ENTER — ещё раз   •   ESC — в Dev Room", CAM_W * 0.5, 210);
    }
  }

  // ============================================================================
  // BONUS LEVEL: «ПЧЕЛКИ: УЛЕЙ» («Пчелок уважаешь?»)
  // ============================================================================
  const bhKeys = new Set();
  let bh = null;
  const BH_FLOOR_Y = 256;
  const BH_MAX_HP = 4;
  const BH_QUEEN_HP = 10;
  const BH_PLATS = [
    { x: 112, y: 192, w: 88 },
    { x: 464, y: 192, w: 88 },
    { x: 288, y: 148, w: 88 },
  ];
  const BH_INTRO = [
    { speaker: "РАБОЧАЯ ПЧЕЛА", text: "Эй! Стой! Мы всё слышали..." },
    { speaker: "СТРАЖНИК УЛЬЯ", text: "Кто-то здесь НЕ уважает пчелок!" },
    { speaker: "МАТКА УЛЬЯ", text: "Пчелок уважаешь?! Отвечай!" },
    { speaker: "ГЕРОЙ", text: "...Ой. Похоже, переговоры сорвались." },
  ];
  const BH_QUOTES = [
    "Пчелок уважаешь?",
    "Жу-жу, неуважение!",
    "А ну уважай!",
    "Не тот улей!",
    "Где уважение?!",
    "За мёд и двор!",
  ];
  const BH_GUARD_QUOTES = [
    "Пчелок уважаешь?!",
    "Сейчас пожалишься!",
    "Ни шагу без поклона!",
    "В атаку, рой!",
  ];
  const BH_QUEEN_QUOTES = [
    "Пчелок уважаешь?!",
    "ПОЛУЧАЙ УВАЖЕНИЕ!",
    "СЛАДКАЯ МЕСТЬ!",
    "КЛОНИСЬ ПЕРЕД УЛЬЕМ!",
  ];

  function beeBox(kind) {
    if (kind === "queen") return { offY: 4, dmgRX: 13, dmgRY: 10, atkRX: 19.5, atkRY: 15 };
    if (kind === "guard") return { offY: 2, dmgRX: 9, dmgRY: 6.5, atkRX: 13.5, atkRY: 10.5 };
    return { offY: 2, dmgRX: 7, dmgRY: 5, atkRX: 11.5, atkRY: 8.5 };
  }

  function makeBee(kind, x, y) {
    const maxHp = kind === "queen" ? BH_QUEEN_HP : (kind === "guard" ? 2 : 1);
    const rad = kind === "queen" ? 24 : (kind === "guard" ? 14 : 12);
    const pool = kind === "queen" ? BH_QUEEN_QUOTES : (kind === "guard" ? BH_GUARD_QUOTES : BH_QUOTES);
    return {
      kind, x, y, bx: x, by: y, vx: 0, vy: 0,
      hp: maxHp, maxHp, rad,
      ph: Math.random() * Math.PI * 2,
      cd: 1.1 + Math.random() * 1.1,
      dashT: 0, teleT: 0, dizzyT: 0, hurtT: 0, spawnGrace: 0.65, dashDir: -1, atkIdx: 0,
      quote: kind === "queen" ? "Пчелок уважаешь?!" : pool[Math.floor(Math.random() * pool.length)],
      quoteT: kind === "queen" ? 2.4 : 1.8,
      quoteCd: 2.6 + Math.random() * 2.6,
      facing: -1,
    };
  }

  function bhBurst(x, y, col, n) {
    if (!bh) return;
    for (let i = 0; i < n; i++) {
      const ang = Math.random() * Math.PI * 2;
      const spd = 38 + Math.random() * 110;
      const life = 0.24 + Math.random() * 0.32;
      bh.sparks.push({ x, y, vx: Math.cos(ang) * spd, vy: Math.sin(ang) * spd - 24, col, life, max: life, sz: 2 + Math.random() * 2 });
    }
  }

  function bhPopup(x, y, txt, col) {
    if (bh) bh.popups.push({ x, y, txt, col, life: 0.9 });
  }

  function bhSpawnWave(w) {
    if (!bh) return;
    bh.wave = w;
    playSfx("bee_buzz", 1.0, 0.55);
    if (w === 1) {
      bh.bannerTxt = "ВОЛНА 1: «Пчелок уважаешь?»";
      bh.bannerT = 2.6;
      bh.bees.push(makeBee("worker", 412, 114));
      bh.bees.push(makeBee("worker", 506, 152));
    } else if (w === 2) {
      bh.bannerTxt = "ВОЛНА 2: СТРАЖА УЛЬЯ!";
      bh.bannerT = 2.6;
      bh.bees.push(makeBee("guard", 436, 126));
      bh.bees.push(makeBee("worker", 292, 96));
      bh.bees.push(makeBee("guard", 514, 178));
      bh.jars.push({ x: 288, y: 122, ph: Math.random() * Math.PI * 2 });
    } else if (w === 3) {
      bh.bannerTxt = "ВОЛНА 3: РОЙ НАСТУПАЕТ!";
      bh.bannerT = 2.6;
      bh.bees.push(makeBee("guard", 132, 122));
      bh.bees.push(makeBee("guard", 488, 122));
      bh.bees.push(makeBee("worker", 296, 88));
      bh.bees.push(makeBee("worker", 422, 168));
    } else {
      bh.bannerTxt = "БОСС: МАТКА УЛЬЯ!";
      bh.bannerT = 3.0;
      playSfx("bee_honk", 1.0, 0.72);
      bh.bees.push(makeBee("queen", 438, 108));
      bh.jars.push({ x: 112, y: 168, ph: Math.random() * Math.PI * 2 });
    }
  }

  function enterBeeHive(fromDev = true) {
    stopWellDoneVideo();
    mode = "bee_hive";
    returnToDev = !!fromDev;
    showOverlay(null);
    hudEl.classList.remove("show");
    bossBar.classList.remove("show");
    touchControls.classList.remove("playing");
    playBgm("level2");
    bh = {
      t: 0, phase: "intro", introIdx: 0, wave: 0,
      bannerTxt: "", bannerT: 0,
      hp: BH_MAX_HP, score: 0, jarsGot: 0, defeated: 0,
      px: 96, py: BH_FLOOR_Y - 16, vx: 0, vy: 0, facing: 1, onGround: true, jumpsLeft: 2,
      invulnT: 0, postHitGrace: 0, hitstopT: 0, kickT: 0, kickCd: 0, kickDir: 1,
      shakeT: 0, shakeMag: 0, queenSummoned: false,
      bees: [makeBee("worker", 412, 128), makeBee("guard", 488, 152), makeBee("queen", 448, 88)],
      projs: [], jars: [], sparks: [], popups: [], pollen: [],
    };
    for (let i = 0; i < 28; i++) {
      bh.pollen.push({
        x: 12 + Math.random() * (CAM_W - 24),
        y: 44 + Math.random() * (BH_FLOOR_Y - 50),
        vx: -8 + Math.random() * 16,
        vy: -10 - Math.random() * 14,
        r: 1 + Math.random() * 1.3,
        ph: Math.random() * Math.PI * 2,
      });
    }
    playSfx("bee_honk", 1.0, 0.65);
  }

  function triggerBeeKick() {
    if (!bh || bh.phase !== "play" || bh.kickCd > 0) return;
    bh.kickT = 0.28;
    bh.kickCd = 0.42;
    const hdir = (bhKeys.has("ArrowRight") || bhKeys.has("KeyD") ? 1 : 0) - (bhKeys.has("ArrowLeft") || bhKeys.has("KeyA") ? 1 : 0);
    if (hdir !== 0) bh.kickDir = hdir;
    else bh.kickDir = bh.facing;
    bh.vx = bh.kickDir * 315;
    bh.vy = Math.min(bh.vy, -95);
    playSfx("dropkick", 1.15, 0.7);
    bhBurst(bh.px + bh.kickDir * 14, bh.py, "#ffe055", 8);
  }

  function bhHurtHero(msg) {
    if (!bh || bh.invulnT > 0 || bh.postHitGrace > 0 || bh.phase !== "play") return;
    if (debugBeeGodmode) {
      bh.invulnT = 0.42;
      playSfx("parry", 1.1, 0.65);
      bhBurst(bh.px, bh.py, "#73ffa6", 8);
      bhPopup(bh.px, bh.py - 18, "НЕУЯЗВИМОСТЬ", "#73ffa6");
      return;
    }
    bh.hp = Math.max(0, bh.hp - 1);
    bh.invulnT = 1.25;
    bh.shakeT = 0.28;
    bh.shakeMag = 5;
    bh.vy = -150;
    playSfx("hurt");
    bhBurst(bh.px, bh.py, "#ff6b38", 12);
    bhPopup(bh.px, bh.py - 18, msg, "#ff905c");
    if (bh.hp <= 0) {
      bh.phase = "defeat";
      playSfx("bee_honk", 0.9, 0.8);
    }
  }

  function handleBeeHiveKey(code) {
    if (!bh) return;
    if (code === "Escape") { playSfx("click"); returnToDev ? enterDevRoom() : openMenu(); return; }
    if (bh.phase === "intro") {
      if (code === "Space" || code === "Enter" || code === "KeyE" || code === "KeyF") {
        playSfx("click");
        bh.introIdx++;
        if (bh.introIdx >= BH_INTRO.length) {
          bh.phase = "play";
          bh.bees = [];
          bhSpawnWave(1);
        }
      }
      return;
    }
    if (bh.phase === "win" || bh.phase === "defeat") {
      if (code === "KeyR" || code === "Enter" || code === "Space") {
        playSfx("click");
        enterBeeHive(returnToDev);
      }
      return;
    }
    if (code === "Space" || code === "KeyW" || code === "ArrowUp") {
      // Native dropkick input: Down/S + Jump!
      if (bhKeys.has("ArrowDown") || bhKeys.has("KeyS")) {
        triggerBeeKick();
        return;
      }
      if (bh.onGround || bh.jumpsLeft > 0) {
        const dbl = !bh.onGround;
        bh.vy = dbl ? -268 : -292;
        bh.onGround = false;
        bh.jumpsLeft = Math.max(0, bh.jumpsLeft - 1);
        playSfx(dbl ? "double_jump" : "jump");
      }
    } else if (code === "KeyX" || code === "KeyC" || code === "ShiftLeft" || code === "ShiftRight") {
      triggerBeeKick();
    }
  }

  function updateBeeHive(dt) {
    if (!bh) return;
    bh.t += dt;
    for (const p of bh.pollen) {
      p.x += (p.vx + Math.sin(bh.t * 1.8 + p.ph) * 8) * dt;
      p.y += p.vy * dt;
      if (p.y < 42) { p.y = BH_FLOOR_Y - 4; p.x = 12 + Math.random() * (CAM_W - 24); }
    }
    if (bh.shakeT > 0) bh.shakeT = Math.max(0, bh.shakeT - dt);
    if (bh.invulnT > 0) bh.invulnT = Math.max(0, bh.invulnT - dt);
    if (bh.postHitGrace > 0) bh.postHitGrace = Math.max(0, bh.postHitGrace - dt);
    if (bh.kickT > 0) bh.kickT = Math.max(0, bh.kickT - dt);
    if (bh.kickCd > 0) bh.kickCd = Math.max(0, bh.kickCd - dt);
    if (bh.hitstopT > 0) { bh.hitstopT = Math.max(0, bh.hitstopT - dt); return; }
    if (bh.bannerT > 0) bh.bannerT = Math.max(0, bh.bannerT - dt);

    if (bh.phase === "intro") {
      for (const b of bh.bees) {
        b.ph += dt * 3;
        b.y = b.by + Math.sin(b.ph) * 7;
        b.quoteT = Math.max(0, b.quoteT - dt);
      }
    } else if (bh.phase === "play") {
      // Hero movement + one-way honeycomb platforms
      const move = (bhKeys.has("ArrowRight") || bhKeys.has("KeyD") ? 1 : 0) - (bhKeys.has("ArrowLeft") || bhKeys.has("KeyA") ? 1 : 0);
      if (bh.kickT <= 0) {
        if (move !== 0) { bh.vx = move * 145; bh.facing = move; }
        else { bh.vx *= Math.pow(0.001, dt); if (Math.abs(bh.vx) < 2) bh.vx = 0; }
      } else {
        bh.facing = bh.kickDir;
      }
      const prevBottom = bh.py + 16;
      bh.vy += 680 * dt;
      bh.px = Math.max(22, Math.min(CAM_W - 22, bh.px + bh.vx * dt));
      bh.py += bh.vy * dt;
      bh.onGround = false;
      if (bh.vy >= 0) {
        for (const pl of BH_PLATS) {
          if (Math.abs(bh.px - pl.x) < pl.w * 0.5 + 8 && prevBottom <= pl.y - 3 && bh.py + 16 >= pl.y - 5) {
            bh.py = pl.y - 21;
            bh.vy = 0;
            bh.onGround = true;
            bh.jumpsLeft = 2;
          }
        }
      }
      if (bh.py + 16 >= BH_FLOOR_Y) {
        bh.py = BH_FLOOR_Y - 16;
        bh.vy = 0;
        bh.onGround = true;
        bh.jumpsLeft = 2;
      }

      // Bees AI & collisions (tight body hurtboxes vs generous attack hitboxes)
      const alive = [];
      const kickOn = bh.kickT > 0;
      const kickCx = bh.px + bh.kickDir * 10;
      for (const b of bh.bees) {
        b.ph += dt * 3.6;
        b.hurtT = Math.max(0, b.hurtT - dt);
        b.spawnGrace = Math.max(0, (b.spawnGrace || 0) - dt);
        b.quoteT = Math.max(0, b.quoteT - dt);
        b.quoteCd -= dt;
        if (b.dashT <= 0 && b.teleT <= 0) b.facing = bh.px < b.x ? -1 : 1;
        if (b.quoteCd <= 0 && b.quoteT <= 0) {
          const pool = b.kind === "queen" ? BH_QUEEN_QUOTES : (b.kind === "guard" ? BH_GUARD_QUOTES : BH_QUOTES);
          b.quote = pool[Math.floor(Math.random() * pool.length)];
          b.quoteT = 2.0;
          b.quoteCd = 3.6 + Math.random() * 2.6;
        }
        if (b.kind === "worker") {
          const tx = Math.max(34, Math.min(CAM_W - 34, bh.px + Math.sin(b.ph * 0.7) * 110));
          const ty = Math.max(62, Math.min(212, b.by + Math.sin(b.ph) * 18));
          b.x += (tx - b.x) * Math.min(1, dt * 1.4);
          b.y += (ty - b.y) * Math.min(1, dt * 2.4);
          if (b.spawnGrace <= 0) {
            b.cd -= dt;
            if (b.cd <= 0) {
              b.cd = 2.2 + Math.random() * 0.8;
              const ang = Math.atan2(bh.py - (b.y + 2), bh.px - b.x);
              bh.projs.push({ kind: "stinger", x: b.x, y: b.y + 2, vx: Math.cos(ang) * 165, vy: Math.sin(ang) * 165, grav: 0, life: 3.4 });
              playSfx("bee_sting", 0.92 + Math.random() * 0.2, 0.55);
            }
          }
        } else if (b.kind === "guard") {
          if (b.teleT > 0) {
            b.teleT -= dt;
            b.y += Math.sin(bh.t * 48) * 1.0;
            if (b.teleT <= 0) {
              b.dashT = 0.65;
              const dd = Math.sign(bh.px - b.x || -1);
              b.dashDir = dd; b.facing = dd;
              b.vx = dd * 230;
              b.vy = Math.max(-88, Math.min(88, (bh.py - b.y) * 1.5));
              playSfx("bee_buzz", 1.25, 0.6);
            }
          } else if (b.dashT > 0) {
            b.dashT -= dt;
            b.x = Math.max(28, Math.min(CAM_W - 28, b.x + b.vx * dt));
            b.y = Math.max(58, Math.min(BH_FLOOR_Y - 16, b.y + b.vy * dt));
          } else {
            const gx = Math.max(42, Math.min(CAM_W - 42, b.bx + Math.sin(b.ph * 0.6) * 90));
            const gy = Math.max(66, Math.min(216, b.by + Math.cos(b.ph) * 16));
            b.x += (gx - b.x) * Math.min(1, dt * 1.8);
            b.y += (gy - b.y) * Math.min(1, dt * 2.6);
            b.cd -= dt;
            if (b.cd <= 0) {
              b.cd = 2.4 + Math.random() * 1.0;
              b.teleT = 0.55;
              b.dashDir = bh.px < b.x ? -1 : 1;
              b.facing = b.dashDir;
              b.quote = "Пчелок уважаешь?!";
              b.quoteT = 1.6;
            }
          }
        } else if (b.kind === "queen") {
          if (b.hp <= 5 && !bh.queenSummoned) {
            bh.queenSummoned = true;
            b.quote = "ВСЕМ УЛЬЕМ В АТАКУ!";
            b.quoteT = 2.6;
            playSfx("bee_honk", 1.0, 0.78);
            alive.push(makeBee("worker", bh.px < CAM_W * 0.5 ? 500 : 76, 92));
            bh.jars.push({ x: bh.px < CAM_W * 0.5 ? 464 : 112, y: 166, ph: Math.random() * Math.PI * 2 });
          }
          if (b.dizzyT > 0) {
            b.dizzyT -= dt;
            b.y += (222 - b.y) * Math.min(1, dt * 3.0);
          } else if (b.teleT > 0) {
            b.teleT -= dt;
            b.y += (220 - b.y) * Math.min(1, dt * 4.2);
            if (b.teleT <= 0) {
              b.dashT = 0.96;
              const qd = b.dashDir || -1;
              b.facing = qd;
              b.vx = qd * 255;
              playSfx("bee_honk", 1.0, 0.72);
            }
          } else if (b.dashT > 0) {
            b.dashT -= dt;
            b.x += b.vx * dt;
            b.y = Math.max(66, Math.min(222, b.y));
            if (b.x < 44 || b.x > CAM_W - 44) {
              b.x = Math.max(44, Math.min(CAM_W - 44, b.x));
              b.dashT = 0; b.dizzyT = 1.85;
              bh.shakeT = 0.25; bh.shakeMag = 5;
              bhPopup(b.x, b.y - 26, "ОЙ!", "#ffeb5c");
            } else if (b.dashT <= 0) {
              b.dizzyT = 1.65;
            }
          } else {
            const qx = 288 + Math.sin(b.ph * 0.6) * 160;
            const qy = 104 + Math.sin(b.ph * 1.3) * 22;
            b.x = Math.max(44, Math.min(CAM_W - 44, b.x + (qx - b.x) * Math.min(1, dt * 1.6)));
            b.y = Math.max(66, Math.min(222, b.y + (qy - b.y) * Math.min(1, dt * 2.0)));
            b.cd -= dt;
            if (b.cd <= 0) {
              const ai = b.atkIdx % 3;
              b.atkIdx++;
              b.cd = 2.65;
              if (ai === 0) {
                b.quote = "ПОЛУЧАЙ УВАЖЕНИЕ!"; b.quoteT = 2.0;
                const ang = Math.atan2(bh.py - (b.y + 4), bh.px - b.x);
                for (const sp of [-0.26, 0, 0.26]) {
                  bh.projs.push({ kind: "stinger", x: b.x, y: b.y + 4, vx: Math.cos(ang + sp) * 178, vy: Math.sin(ang + sp) * 178, grav: 0, life: 3.4 });
                }
                playSfx("bee_sting", 1.0, 0.65);
              } else if (ai === 1) {
                b.quote = "СЛАДКАЯ МЕСТЬ!"; b.quoteT = 2.0;
                for (const off of [-120, -40, 40, 120]) {
                  bh.projs.push({ kind: "glob", x: Math.max(28, Math.min(CAM_W - 28, bh.px + off)), y: 54, vx: -16 + Math.random() * 32, vy: 24 + Math.random() * 34, grav: 210, life: 4.2 });
                }
                playSfx("bee_buzz", 0.85, 0.6);
              } else {
                b.quote = "ПЧЕЛОК УВАЖАЕШЬ?!"; b.quoteT = 2.2; b.teleT = 0.78;
                const qd = b.x < 96 ? 1 : (b.x > CAM_W - 96 ? -1 : (bh.px < b.x ? -1 : 1));
                b.dashDir = qd; b.facing = qd;
                playSfx("bee_buzz", 0.72, 0.68);
              }
            }
          }
        }
        const padX = b.kind === "queen" ? 44 : 28;
        const maxY = b.kind === "queen" ? 222 : BH_FLOOR_Y - 14;
        b.x = Math.max(padX, Math.min(CAM_W - padX, b.x));
        b.y = Math.max(56, Math.min(maxY, b.y));

        const box = beeBox(b.kind);
        const bCy = b.y + box.offY;
        const canHit = b.hurtT <= 0;
        const kickHit = kickOn && Math.abs(kickCx - b.x) < (box.atkRX + 16.5) && Math.abs(bh.py - bCy) < (box.atkRY + 15);
        const stompHit = bh.vy >= -10 && Math.abs(bh.px - b.x) < (box.atkRX + 8.5) && Math.abs(bh.py - bCy) < (box.atkRY + 13) && bh.py < bCy + 2;
        const dmgHit = Math.abs(bh.px - b.x) < (box.dmgRX + 6.5) && Math.abs(bh.py - bCy) < (box.dmgRY + 10.5);

        if (kickHit && canHit) {
          b.hp--; b.hurtT = 0.50;
          if (b.kind === "queen" && b.dizzyT > 0) b.dizzyT = Math.max(0.25, b.dizzyT - 0.20);
          bh.kickT = 0; bh.postHitGrace = 0.24; bh.hitstopT = 0.045;
          bh.vx = -bh.kickDir * 170; bh.vy = -210; bh.jumpsLeft = 1;
          playSfx("stomp", 1.08);
          bhBurst(b.x, bCy, "#ffdc47", 14);
          bhPopup(b.x, bCy - 18, "ШЛЁП!", "#fff57a");
        } else if (stompHit && canHit) {
          b.hp--; b.hurtT = 0.48;
          if (b.kind === "queen" && b.dizzyT > 0) b.dizzyT = Math.max(0.25, b.dizzyT - 0.20);
          bh.postHitGrace = 0.22; bh.hitstopT = 0.035;
          bh.vy = -265; bh.jumpsLeft = 1;
          playSfx("stomp");
          bhBurst(b.x, bCy, "#ffdc47", 12);
          bhPopup(b.x, bCy - 18, "БОНК!", "#fff57a");
        } else if (dmgHit && canHit && b.spawnGrace <= 0 && !(b.kind === "queen" && b.dizzyT > 0)) {
          bhHurtHero("ПЧЕЛОК УВАЖАЙ!");
        }
        if (b.hp > 0) alive.push(b);
        else {
          bh.defeated++;
          const pts = b.kind === "queen" ? 1000 : (b.kind === "guard" ? 250 : 150);
          bh.score += pts;
          bhBurst(b.x, bCy, "#ffc733", b.kind === "queen" ? 24 : 14);
          bhPopup(b.x, bCy - 18, `+${pts}`, "#fff06b");
          playSfx(b.kind === "queen" ? "boss_defeat" : "coin");
          if (b.kind === "queen") bh.projs = [];
          else if (b.kind === "guard" && Math.random() < 0.45) bh.jars.push({ x: b.x, y: Math.min(b.y, BH_FLOOR_Y - 18), ph: Math.random() * Math.PI * 2 });
        }
      }
      bh.bees = alive;

      // Projectiles (tight damage box, generous dropkick parry box)
      bh.projs = bh.projs.filter((p) => {
        p.life -= dt; p.vy += p.grav * dt; p.x += p.vx * dt; p.y += p.vy * dt;
        if (p.life <= 0 || p.x < -20 || p.x > CAM_W + 20 || p.y > BH_FLOOR_Y + 6) return false;
        if (kickOn && Math.abs(p.x - kickCx) < 20 && Math.abs(p.y - bh.py) < 18) {
          bhBurst(p.x, p.y, "#ffe66b", 6);
          bhPopup(p.x, p.y - 10, "ПАРИ!", "#fff58f");
          playSfx("parry");
          bh.score += 25;
          return false;
        }
        if (Math.abs(p.x - bh.px) < 9.5 && Math.abs(p.y - bh.py) < 12) {
          bhHurtHero("ЖАЛО!");
          return false;
        }
        return true;
      });

      // Honey jars
      bh.jars = bh.jars.filter((j) => {
        j.ph += dt * 3.8;
        const jy = j.y + Math.sin(j.ph) * 3.5;
        if (Math.abs(j.x - bh.px) < 18 && Math.abs(jy - bh.py) < 20) {
          bh.jarsGot++; bh.score += 100; bh.hp = Math.min(BH_MAX_HP, bh.hp + 1);
          playSfx("powerup");
          bhBurst(j.x, jy, "#ffe03d", 12);
          bhPopup(j.x, jy - 14, "МЁД! +1 HP", "#fff070");
          return false;
        }
        return true;
      });

      if (bh.bees.length === 0) {
        if (bh.wave < 4) bhSpawnWave(bh.wave + 1);
        else { bh.phase = "win"; playSfx("victory"); }
      }
    }

    bh.sparks = bh.sparks.filter((s) => {
      s.life -= dt; s.x += s.vx * dt; s.y += s.vy * dt; s.vy += 280 * dt;
      return s.life > 0;
    });
    bh.popups = bh.popups.filter((pp) => {
      pp.life -= dt; pp.y -= 28 * dt;
      return pp.life > 0;
    });
  }

  function renderBeeHive() {
    if (!bh) return;
    ctx.save();
    ctx.imageSmoothingEnabled = false;
    if (bh.shakeT > 0) ctx.translate((Math.random() - 0.5) * bh.shakeMag * 2, (Math.random() - 0.5) * bh.shakeMag * 2);

    // Golden honeycomb background
    ctx.fillStyle = "#2e1a08";
    ctx.fillRect(0, 0, CAM_W, CAM_H);
    const bgCell = imgs.bee_bg_cell;
    if (bgCell && bgCell.complete) {
      for (let gx = 0; gx < CAM_W + 64; gx += 64) {
        for (let gy = 0; gy < BH_FLOOR_Y + 56; gy += 56) {
          ctx.drawImage(bgCell, gx, gy);
        }
      }
    }
    ctx.fillStyle = "rgba(255,184,36,0.10)";
    ctx.beginPath(); ctx.arc(288, 96, 160, 0, Math.PI * 2); ctx.fill();
    for (const p of bh.pollen) {
      ctx.fillStyle = "rgba(255,230,107,0.52)";
      ctx.beginPath(); ctx.arc(p.x, p.y, p.r, 0, Math.PI * 2); ctx.fill();
    }

    // Platforms
    const platImg = imgs.bee_hex_plat;
    for (const pl of BH_PLATS) {
      if (platImg && platImg.complete) ctx.drawImage(platImg, pl.x - 44, pl.y - 6);
      else { ctx.fillStyle = "#f2b82e"; ctx.fillRect(pl.x - 44, pl.y - 5, 88, 10); }
    }

    // Floor & walls
    ctx.fillStyle = "#47260a"; ctx.fillRect(0, BH_FLOOR_Y, CAM_W, CAM_H - BH_FLOOR_Y);
    ctx.fillStyle = "#ffd13d"; ctx.fillRect(0, BH_FLOOR_Y, CAM_W, 5);
    ctx.fillStyle = "#d67a14"; ctx.fillRect(0, BH_FLOOR_Y + 5, CAM_W, 4);
    ctx.fillStyle = "rgba(107,61,15,0.85)";
    for (let x = 0; x < CAM_W; x += 24) ctx.fillRect(x + 4, BH_FLOOR_Y + 12, 16, 10);
    ctx.fillStyle = "#381c08"; ctx.fillRect(0, 0, 12, CAM_H); ctx.fillRect(CAM_W - 12, 0, 12, CAM_H);

    // Honey jars
    const jarImg = imgs.bee_jar;
    for (const j of bh.jars) {
      const jy = j.y + Math.sin(j.ph) * 3.5;
      ctx.fillStyle = "rgba(255,209,51,0.22)";
      ctx.beginPath(); ctx.arc(j.x, jy, 13, 0, Math.PI * 2); ctx.fill();
      if (jarImg && jarImg.complete) ctx.drawImage(jarImg, j.x - 10, jy - 11);
    }

    // Hero
    let hk = "hero_idle_0";
    if (bh.kickT > 0) hk = "hero_dropkick_0";
    else if (!bh.onGround) hk = bh.vy < 0 ? "hero_jump" : "hero_fall";
    else if (Math.abs(bh.vx) > 12) hk = `hero_run_${Math.floor(bh.t * 10) % 6}`;
    else hk = `hero_idle_${Math.floor(bh.t * 5) % 4}`;
    const hImg = imgs[hk] || imgs.hero_idle_0;
    if (bh.kickT > 0) {
      ctx.fillStyle = "rgba(255,230,87,0.42)";
      ctx.beginPath(); ctx.arc(bh.px + bh.kickDir * 12, bh.py, 14, 0, Math.PI * 2); ctx.fill();
    }
    if (debugBeeGodmode) {
      ctx.fillStyle = "rgba(105,255,150,0.22)";
      ctx.beginPath(); ctx.arc(bh.px, bh.py, 17, 0, Math.PI * 2); ctx.fill();
    }
    if (hImg && hImg.complete && !(bh.invulnT > 0 && !debugBeeGodmode && Math.floor(bh.t * 16) % 2 === 0)) {
      const sh = skinImg(hImg);
      ctx.save();
      ctx.translate(Math.round(bh.px), Math.round(bh.py));
      ctx.scale(bh.facing, 1);
      ctx.drawImage(sh, -12, -16, 24, 32);
      ctx.restore();
    }

    // Bees
    const flap = Math.floor(bh.t * 14) % 2;
    let queenRef = null;
    for (const b of bh.bees) {
      if (b.kind === "queen") queenRef = b;
      if (b.teleT > 0) {
        const bxD = beeBox(b.kind);
        const cyD = b.y + bxD.offY;
        const qdD = b.dashDir || -1;
        ctx.fillStyle = `rgba(255,72,40,${0.35 + 0.25 * Math.sin(bh.t * 32)})`;
        ctx.beginPath(); ctx.arc(b.x, cyD, bxD.atkRX + 4, 0, Math.PI * 2); ctx.fill();
        const lx = Math.max(20, Math.min(CAM_W - 20, b.x + qdD * (b.kind === "queen" ? 160 : 90)));
        ctx.strokeStyle = "rgba(255,98,46,0.88)"; ctx.lineWidth = 2.5;
        ctx.beginPath(); ctx.moveTo(b.x, cyD); ctx.lineTo(lx, cyD); ctx.stroke();
        ctx.strokeStyle = "rgba(255,224,64,0.95)"; ctx.lineWidth = 2;
        ctx.beginPath(); ctx.moveTo(lx, cyD); ctx.lineTo(lx - qdD * 9, cyD - 6); ctx.moveTo(lx, cyD); ctx.lineTo(lx - qdD * 9, cyD + 6); ctx.stroke();
      }
      if (b.dizzyT > 0) {
        ctx.fillStyle = "#fff56b";
        ctx.beginPath(); ctx.arc(b.x + Math.cos(bh.t * 10) * 14, b.y - b.rad - 4, 3, 0, Math.PI * 2); ctx.fill();
        ctx.beginPath(); ctx.arc(b.x - Math.cos(bh.t * 10) * 14, b.y - b.rad - 4, 3, 0, Math.PI * 2); ctx.fill();
      }
      const bImg = imgs[`bee_${b.kind}_${flap}`];
      if (bImg && bImg.complete) {
        ctx.save();
        ctx.translate(Math.round(b.x), Math.round(b.y));
        ctx.scale(b.facing > 0 ? -1 : 1, 1);
        if (b.hurtT > 0) ctx.globalAlpha = 0.55;
        ctx.drawImage(bImg, -bImg.width * 0.5, -bImg.height * 0.5);
        ctx.restore();
      }
      if (b.quoteT > 0 && b.quote) {
        ctx.font = "bold 9px monospace";
        const tw = ctx.measureText(b.quote).width + 12;
        const bx = Math.max(14, Math.min(CAM_W - tw - 14, b.x - tw * 0.5));
        const by = Math.max(46, b.y - b.rad - 20);
        ctx.fillStyle = "rgba(36,20,5,0.92)";
        ctx.strokeStyle = "#ffcc3d";
        ctx.lineWidth = 1.5;
        ctx.fillRect(bx, by, tw, 15);
        ctx.strokeRect(bx, by, tw, 15);
        ctx.fillStyle = "#fff09e";
        ctx.textAlign = "center";
        ctx.fillText(b.quote, bx + tw * 0.5, by + 11);
      }
    }

    // Projectiles
    for (const p of bh.projs) {
      const pi = imgs[p.kind === "stinger" ? "bee_stinger" : "bee_honey_glob"];
      if (pi && pi.complete) ctx.drawImage(pi, p.x - pi.width * 0.5, p.y - pi.height * 0.5);
    }

    // Sparks & popups
    for (const s of bh.sparks) {
      ctx.globalAlpha = Math.max(0, s.life / s.max);
      ctx.fillStyle = s.col;
      ctx.fillRect(s.x - s.sz * 0.5, s.y - s.sz * 0.5, s.sz, s.sz);
    }
    ctx.globalAlpha = 1;
    ctx.font = "bold 10px monospace";
    ctx.textAlign = "center";
    for (const pp of bh.popups) {
      ctx.globalAlpha = Math.max(0, pp.life / 0.9);
      ctx.fillStyle = pp.col;
      ctx.fillText(pp.txt, pp.x, pp.y);
    }
    ctx.globalAlpha = 1;

    // Top HUD bar
    ctx.fillStyle = "rgba(24,14,4,0.88)";
    ctx.fillRect(0, 0, CAM_W, 34);
    ctx.fillStyle = "#ffcc3d"; ctx.fillRect(0, 33, CAM_W, 2);
    ctx.font = "bold 11px monospace";
    ctx.textAlign = "left";
    ctx.fillStyle = "#ffdc47";
    let hearts = "";
    for (let i = 0; i < BH_MAX_HP; i++) hearts += i < bh.hp ? "♥" : "♡";
    ctx.fillText(`HP: ${hearts}${debugBeeGodmode ? " [GOD]" : ""}  Волна ${bh.wave >= 4 ? "БОСС" : `${Math.max(1, bh.wave)}/3`}`, 12, 21);
    ctx.textAlign = "center";
    ctx.fillStyle = "#ffd138";
    ctx.fillText("ПЧЕЛКИ: УЛЕЙ", CAM_W * 0.5, 21);
    ctx.textAlign = "right";
    ctx.fillStyle = "#ffe68c";
    ctx.fillText(`Очки: ${bh.score}  [↓+Space/X: дропкик]`, CAM_W - 12, 21);

    // Floating wave banner
    if (bh.bannerT > 0) {
      ctx.font = "bold 13px monospace";
      ctx.textAlign = "center";
      ctx.fillStyle = "rgba(36,20,5,0.82)";
      ctx.fillRect(CAM_W * 0.5 - 155, 42, 310, 22);
      ctx.strokeStyle = "#ffcc3d"; ctx.strokeRect(CAM_W * 0.5 - 155, 42, 310, 22);
      ctx.fillStyle = "#ffea6b";
      ctx.fillText(bh.bannerTxt, CAM_W * 0.5, 57);
    }

    // Queen boss bar
    if (queenRef && bh.phase === "play") {
      const bw = 360, bx = (CAM_W - bw) * 0.5, by = CAM_H - 36;
      ctx.fillStyle = "rgba(36,20,5,0.94)"; ctx.fillRect(bx - 6, by - 14, bw + 12, 36);
      ctx.strokeStyle = "#ffcc3d"; ctx.lineWidth = 2; ctx.strokeRect(bx - 6, by - 14, bw + 12, 36);
      ctx.font = "bold 10px monospace"; ctx.textAlign = "center"; ctx.fillStyle = "#ffd63d";
      ctx.fillText("МАТКА УЛЬЯ — «ПЧЕЛОК УВАЖАЕШЬ?!»", CAM_W * 0.5, by - 2);
      ctx.fillStyle = "#2b1605"; ctx.fillRect(bx, by + 3, bw, 12);
      ctx.fillStyle = "#ffc42e"; ctx.fillRect(bx, by + 3, bw * Math.max(0, queenRef.hp / queenRef.maxHp), 12);
    }

    // Intro dialogue overlay
    if (bh.phase === "intro") {
      const line = BH_INTRO[bh.introIdx];
      ctx.fillStyle = "rgba(36,20,5,0.94)"; ctx.fillRect(38, CAM_H - 94, CAM_W - 76, 78);
      ctx.strokeStyle = "#ffcc3d"; ctx.lineWidth = 2; ctx.strokeRect(38, CAM_H - 94, CAM_W - 76, 78);
      ctx.textAlign = "left";
      ctx.font = "bold 12px monospace"; ctx.fillStyle = "#ffd638";
      ctx.fillText(line.speaker, 52, CAM_H - 72);
      ctx.font = "13px monospace"; ctx.fillStyle = "#fff5dc";
      ctx.fillText(line.text, 52, CAM_H - 48);
      ctx.textAlign = "right";
      ctx.font = "10px monospace"; ctx.fillStyle = "#ebd080";
      ctx.fillText("[Space / Enter / E / Клик] — дальше", CAM_W - 50, CAM_H - 26);
    }

    // Win / Defeat overlays
    if (bh.phase === "win" || bh.phase === "defeat") {
      const won = bh.phase === "win";
      ctx.fillStyle = "rgba(24,12,2,0.84)"; ctx.fillRect(0, 0, CAM_W, CAM_H);
      ctx.fillStyle = "rgba(38,20,5,0.96)"; ctx.fillRect(68, 76, CAM_W - 136, 172);
      ctx.strokeStyle = won ? "#ffdc3d" : "#ff6b42"; ctx.lineWidth = 3; ctx.strokeRect(68, 76, CAM_W - 136, 172);
      ctx.textAlign = "center";
      ctx.font = "bold 16px monospace"; ctx.fillStyle = won ? "#ffea6b" : "#ff7852";
      ctx.fillText(won ? "УЛЕЙ ПРИЗНАЛ ТЕБЯ! ПЧЁЛКИ УВАЖЕНЫ!" : "ПЧЕЛОК НАДО БЫЛО УВАЖАТЬ!", CAM_W * 0.5, 118);
      ctx.font = "12px monospace"; ctx.fillStyle = "#fff4dc";
      ctx.fillText(won ? "Ты официально уважаешь пчелок. Держи банку мёда!" : "Улей не простил дерзости. Попробуй ещё раз!", CAM_W * 0.5, 150);
      ctx.font = "11px monospace"; ctx.fillStyle = "#ffe28a";
      ctx.fillText(`Очки: ${bh.score}  •  Побеждено: ${bh.defeated}  •  Банок мёда: ${bh.jarsGot}`, CAM_W * 0.5, 182);
      ctx.fillStyle = "#f0deb0";
      ctx.fillText("R / Enter — ещё раз   •   Esc — в Dev Room", CAM_W * 0.5, 218);
    }
    ctx.restore();
  }

  $("btnDevExe").onclick = () => triggerDevAction("exe_secret");
  $("btnDevTailsExe").onclick = () => { playSfx("tx_screech", 1.0, 0.45); unlockAudio(); enterTailsExe(true); };
  $("btnDevExe2").onclick = () => { playSfx("exe_teleport"); returnToDev = true; unlockAudio(); enterExeArena(true); };
  $("btnDevExeUT").onclick = () => { playSfx("exe_teleport"); unlockAudio(); enterExeUT(true); };
  $("btnDevGunsaw").onclick = () => { playSfx("click"); unlockAudio(); enterGunsawTest(); };
  $("btnDevGauntlet").onclick = () => { playSfx("glory_kill"); unlockAudio(); enterGunsawGauntlet(true); };
  $("btnDevBeeHive").onclick = () => { playSfx("bee_honk", 1.0, 0.7); unlockAudio(); enterBeeHive(true); };
  $("btnExeHardmode").onclick = (e) => {
    e.stopPropagation();
    playSfx("click");
    exeHardmodeSelected = !exeHardmodeSelected;
    refreshExeHardmodeBtn();
  };
  $("btnDevSprites").onclick = () => { playSfx("click"); openSpriteTest(); };
  $("stClose").onclick = () => { playSfx("click"); closeSpriteTest(); };
  $("stPrevCat").onclick = () => { stG = (stG - 1 + SPRITE_TEST_GROUPS.length) % SPRITE_TEST_GROUPS.length; stC = 0; stF = 0; renderSpriteTest(); restartSpriteTestTimer(); };
  $("stNextCat").onclick = () => { stG = (stG + 1) % SPRITE_TEST_GROUPS.length; stC = 0; stF = 0; renderSpriteTest(); restartSpriteTestTimer(); };
  $("stPrevClip").onclick = () => { const cs = SPRITE_TEST_GROUPS[stG].clips; stC = (stC - 1 + cs.length) % cs.length; stF = 0; renderSpriteTest(); restartSpriteTestTimer(); };
  $("stNextClip").onclick = () => { const cs = SPRITE_TEST_GROUPS[stG].clips; stC = (stC + 1) % cs.length; stF = 0; renderSpriteTest(); restartSpriteTestTimer(); };
  $("stPrevFrame").onclick = () => { const fs = SPRITE_TEST_GROUPS[stG].clips[stC].frames; stPlaying = false; stF = (stF - 1 + fs.length) % fs.length; renderSpriteTest(); restartSpriteTestTimer(); };
  $("stNextFrame").onclick = () => { const fs = SPRITE_TEST_GROUPS[stG].clips[stC].frames; stPlaying = false; stF = (stF + 1) % fs.length; renderSpriteTest(); restartSpriteTestTimer(); };
  $("stPlay").onclick = () => { stPlaying = !stPlaying; renderSpriteTest(); restartSpriteTestTimer(); };
  $("stZoom").onclick = () => { stZoom = stZoom === 4 ? 2 : stZoom + 1; renderSpriteTest(); };
  $("btnDevReset").onclick = () => triggerDevAction("reset");
  $("exeIntroOverlay").onclick = () => { unlockAudio(); enterExeArena(); };
  $("btnExeExit").onclick = () => { playSfx("click"); returnToDev ? enterDevRoom() : openMenu(); };
  $("btnExeOutroDone").onclick = () => { playSfx("click"); returnToDev ? enterDevRoom() : openMenu(); };
  $("btnExeSecretDone").onclick = () => { playSfx("click"); returnToDev ? enterDevRoom() : openMenu(); };
  $("btnExeRetry").onclick = () => { playSfx("click"); enterExeArena(); };
  $("btnExeGOMenu").onclick = () => { playSfx("click"); returnToDev ? enterDevRoom() : openMenu(); };
  $("btnDevConfirmYes").onclick = () => resetAllProgress();
  $("btnDevConfirmNo").onclick = () => { playSfx("click"); overlays.devConfirm.classList.remove("show"); };
  $("btnEndNext").onclick = () => {
    playSfx("click");
    if (returnToDev) enterDevRoom();
    else showVictorySummary();
  };
  $("btnVicEnding").onclick = () => { playSfx("click"); enterEndingCutscene(); };
  $("btnPlay").onclick = () => { playSfx("click"); startLevel(1, true, false); };
  $("btnLevelSelect").onclick = () => { playSfx("click"); openLevelSelect(); };
  $("btnMenuSound").onclick = () => { unlockAudio(); toggleMute(); playSfx("click"); };
  $("btnMenuBonus").onclick = () => { unlockAudio(); playSfx("click"); openBonusOverlay(); };
  $("btnMenuSurvival").onclick = () => { unlockAudio(); playSfx("click"); enterSurvival(); };
  $("btnBonusBack").onclick = () => { playSfx("click"); openMenu(); };
  $("btnBonusPrev").onclick = () => { playSfx("click"); bonusIdx = (bonusIdx - 1 + GG_BONUS_HEROES.length) % GG_BONUS_HEROES.length; renderBonusPage(); };
  $("btnBonusNext").onclick = () => { playSfx("click"); bonusIdx = (bonusIdx + 1) % GG_BONUS_HEROES.length; renderBonusPage(); };
  $("btnHudMute").onclick = () => { unlockAudio(); toggleMute(); };
  $("btnHudPause").onclick = () => togglePause();
  $("btnLevelsBack").onclick = () => { playSfx("click"); openMenu(); };
  if ($("btnLevelsPrev")) $("btnLevelsPrev").onclick = () => scrollLevelsBy(-1);
  if ($("btnLevelsNext")) $("btnLevelsNext").onclick = () => scrollLevelsBy(1);
  if ($("levelsScroll")) {
    let lvWheelRaf = 0;
    $("levelsScroll").addEventListener("scroll", () => {
      if (lvWheelRaf) cancelAnimationFrame(lvWheelRaf);
      lvWheelRaf = requestAnimationFrame(updateLevelsPager);
    });
    $("levelsScroll").addEventListener("wheel", (e) => {
      const sc = $("levelsScroll");
      if (!sc || sc.scrollWidth <= sc.clientWidth + 4) return;
      if (Math.abs(e.deltaY) > Math.abs(e.deltaX)) {
        e.preventDefault();
        sc.scrollBy({ left: e.deltaY * 1.4, behavior: "auto" });
      }
    }, { passive: false });
  }
  window.addEventListener("resize", () => { if (mode === "levels") updateLevelsPager(); });
  $("btnResume").onclick = () => togglePause();
  $("btnPauseRestart").onclick = () => { playSfx("click"); startLevel(curLevelIdx, false, false); };
  $("btnPauseMenu").onclick = () => { playSfx("click"); openMenu(); };
  $("btnWinReplay").onclick = () => { playSfx("click"); startLevel(curLevelIdx, false, false); };
  $("btnWinMenu").onclick = () => { playSfx("click"); openMenu(); };
  $("btnNext").onclick = () => {
    playSfx("click");
    winAutoTimer = 0;
    if (curLevelIdx < levels.length) {
      startLevel(curLevelIdx + 1, false, false);
    } else {
      playWellDoneAnimation();
    }
  };
  $("btnContinueYes").onclick = () => acceptContinue();
  $("btnContinueNo").onclick = () => startContinueShutdown();
  $("btnSkipWellDone").onclick = () => finishWellDone();
  $("btnRetry").onclick = () => { playSfx("click"); startLevel(1, true, false); };
  $("btnGOMenu").onclick = () => { playSfx("click"); openMenu(); };
  $("btnVicReplay").onclick = () => { playSfx("click"); startLevel(1, true, false); };
  $("btnVicWellDone").onclick = () => { playSfx("click"); playWellDoneAnimation(); };
  $("btnVicMenu").onclick = () => { playSfx("click"); openMenu(); };

  loadAllAssets().then(() => {
    refreshMenuProgress();
    enterOpeningCutscene();
    requestAnimationFrame(loop);
  });
})();
