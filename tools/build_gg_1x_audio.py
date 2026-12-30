#!/usr/bin/env python3
"""Synthesize original Sega Genesis YM2612-style FM/chiptune audio for 1x1x1x1:
- Projekt/Assets/Audio/bgm_gg_1x_main.wav (12.8s seamless loop, 150 BPM D-minor glitch-industrial boss theme)
- Projekt/Assets/Audio/sfx_1x_mass.wav (Mass Infection metallic chain + acid wave cleave)
- Projekt/Assets/Audio/sfx_1x_entangle.wav (Entanglement blade throw + digital snare)
- Projekt/Assets/Audio/sfx_1x_eye.wav (Unstable Eye high ring + dark sub thump)
- Projekt/Assets/Audio/sfx_1x_summon.wav (Rejuvenate the Rotten low horn + bone tick)
Pure Python stdlib (wave/math/struct/random).
"""
import math
import random
import struct
import wave
from pathlib import Path

OUT = Path("Projekt/Assets/Audio")
SR = 22050

def write_wav(path: Path, samples):
    buf = bytearray()
    for s in samples:
        v = max(-1.0, min(1.0, s))
        buf.extend(struct.pack("<h", int(v * 30000)))
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(bytes(buf))

def mtof(note: float) -> float:
    return 440.0 * (2.0 ** ((note - 69.0) / 12.0))

def fm_bass(freq: float, t: float, decay: float = 0.20) -> float:
    env = math.exp(-t / max(0.02, decay))
    mod = math.sin(2.0 * math.pi * freq * 2.0 * t) * 2.4 * math.exp(-t / 0.08)
    s = math.sin(2.0 * math.pi * freq * t + mod)
    return math.tanh(s * 2.1) * env

def fm_lead(freq: float, t: float, dur: float) -> float:
    env = min(1.0, t / 0.006) * math.exp(-t / max(0.04, dur * 0.65))
    mod = math.sin(2.0 * math.pi * freq * 3.0 * t) * 1.65 * math.exp(-t / 0.14)
    return (math.sin(2.0 * math.pi * freq * t + mod) * 0.7 + math.sin(2.0 * math.pi * freq * 0.5 * t) * 0.3) * env

def build_bgm():
    # 8 bars at 150 BPM (1 beat = 0.4s, 32 beats = 12.8s seamless loop!)
    bpm = 150.0
    beat = 60.0 / bpm
    step = beat / 4.0  # 16th note = 0.1s
    total_steps = 128
    dur = total_steps * step
    n = int(SR * dur)
    samples = [0.0] * n
    rng = random.Random(1337)

    # D-minor acid/industrial bass riff (16 steps repeated with grim chord shifts!)
    bass_pat = [
        38, 38, 50, 38, 41, 38, 44, 38, 38, 45, 38, 44, 41, 38, 36, 38,
    ]
    roots_shift = [0, 0, 3, -1, 0, 0, 5, 1]
    lead_pat = [
        (0, 62, 2), (2, 65, 2), (4, 68, 2), (6, 69, 2),
        (8, 74, 3), (12, 68, 2), (14, 65, 2),
        (16, 62, 2), (18, 64, 2), (20, 65, 2), (22, 62, 2),
        (24, 68, 2), (26, 69, 2), (28, 72, 4),
    ]
    # Add bass + drums + glitch stabs
    for st in range(total_steps):
        bar = st // 16
        in_bar = st % 16
        t0 = st * step
        i0 = int(t0 * SR)
        # Bass
        note = bass_pat[in_bar] + roots_shift[bar]
        bf = mtof(note)
        blen = int(step * 1.4 * SR)
        for k in range(blen):
            idx = (i0 + k) % n
            samples[idx] += fm_bass(bf, k / SR, 0.11 if in_bar % 2 == 0 else 0.08) * 0.34
        # Kick on 0, 4, 8, 12 (+ occasional double)
        if in_bar in (0, 4, 8, 12) or (bar in (3, 7) and in_bar == 14):
            klen = int(0.16 * SR)
            for k in range(klen):
                tt = k / SR
                f = 135.0 * math.exp(-tt * 28.0) + 42.0
                samples[(i0 + k) % n] += math.sin(2.0 * math.pi * f * tt) * math.exp(-tt * 16.0) * 0.42
        # Industrial snare / metallic chain hit on 4, 12
        if in_bar in (4, 12):
            slen = int(0.12 * SR)
            for k in range(slen):
                tt = k / SR
                nz = rng.uniform(-1.0, 1.0)
                ring = math.sin(2.0 * math.pi * 240.0 * tt) * 0.4 + math.sin(2.0 * math.pi * 1120.0 * tt) * 0.25
                samples[(i0 + k) % n] += (nz * 0.55 + ring * 0.45) * math.exp(-tt * 24.0) * 0.26
        # Crisp metallic hi-hat / glitch tick
        if in_bar % 2 == 1 or (bar % 2 == 1 and in_bar in (10, 14)):
            hlen = int(0.035 * SR)
            for k in range(hlen):
                tt = k / SR
                samples[(i0 + k) % n] += (rng.uniform(-1.0, 1.0) * 0.6 + math.sin(2.0 * math.pi * 4800.0 * tt) * 0.4) * math.exp(-tt * 65.0) * 0.11

    # Menacing arpeggio / FM glitch lead across bars
    for rep in range(4):
        base = rep * 32
        for off, nt, lsteps in lead_pat:
            st = base + off
            if st >= total_steps: continue
            i0 = int(st * step * SR)
            lf = mtof(nt + (12 if rep == 2 else 0))
            ldur = lsteps * step
            ll = int(ldur * SR)
            for k in range(ll):
                tt = k / SR
                samples[(i0 + k) % n] += fm_lead(lf, tt, ldur) * 0.19

    # Subtle bitcrush/tanh master glue for authentic Genesis grit
    out = [math.tanh(s * 1.18) * 0.72 for s in samples]
    write_wav(OUT / "bgm_gg_1x_main.wav", out)

def build_sfx():
    rng = random.Random(101)
    # sfx_1x_mass.wav — metallic chain rattle + deep Daemonshank wave cleave
    n = int(SR * 0.55)
    s = []
    for i in range(n):
        t = i / SR
        sw = math.sin(2.0 * math.pi * (420.0 * math.exp(-t * 4.5) + 55.0) * t) * math.exp(-t * 4.0)
        rat = (1.0 if int(t * 52) % 2 == 0 else -0.2) * rng.uniform(-1, 1) * math.exp(-t * 5.2) * 0.45
        s.append(math.tanh((sw * 0.8 + rat) * 1.4) * 0.65)
    write_wav(OUT / "sfx_1x_mass.wav", s)

    # sfx_1x_entangle.wav — sharp sword throw swoosh + digital snap
    n = int(SR * 0.34)
    s = []
    for i in range(n):
        t = i / SR
        f = 920.0 * (1.0 - t * 1.8) + 220.0
        gl = math.sin(2.0 * math.pi * max(80.0, f) * t) * math.exp(-t * 7.5)
        sn = rng.uniform(-1, 1) * math.exp(-t * 16.0) * 0.35
        s.append(math.tanh((gl * 0.75 + sn) * 1.3) * 0.60)
    write_wav(OUT / "sfx_1x_entangle.wav", s)

    # sfx_1x_eye.wav — eerie high-pitched ring + sub bass pulse
    n = int(SR * 0.62)
    s = []
    for i in range(n):
        t = i / SR
        hi = math.sin(2.0 * math.pi * (1760.0 + math.sin(t * 28.0) * 90.0) * t) * math.exp(-t * 3.8)
        lo = math.sin(2.0 * math.pi * (78.0 * math.exp(-t * 2.0) + 38.0) * t) * math.exp(-t * 3.2)
        s.append(math.tanh((hi * 0.38 + lo * 0.72) * 1.2) * 0.62)
    write_wav(OUT / "sfx_1x_eye.wav", s)

    # sfx_1x_summon.wav — dark horn + bone tick
    n = int(SR * 0.68)
    s = []
    for i in range(n):
        t = i / SR
        h = (math.sin(2.0 * math.pi * 110.0 * t) + 0.6 * math.sin(2.0 * math.pi * 164.8 * t) + 0.35 * math.sin(2.0 * math.pi * 220.0 * t)) * math.exp(-t * 2.6)
        tk = (rng.uniform(-1, 1) * math.exp(-(t - 0.14) ** 2 / 0.0005)) * 0.55
        s.append(math.tanh((h * 0.38 + tk) * 1.3) * 0.65)
    write_wav(OUT / "sfx_1x_summon.wav", s)

def main():
    OUT.mkdir(parents=True, exist_ok=True)
    build_bgm()
    build_sfx()
    print("wrote bgm_gg_1x_main.wav + 4 sfx_1x_*.wav!")

if __name__ == "__main__":
    main()
