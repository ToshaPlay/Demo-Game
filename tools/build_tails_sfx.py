#!/usr/bin/env python3
"""Generate pure-stdlib WAV SFX for Tails.exe battle: neck_snap.wav and tx_screech.wav."""

import math
import os
import random
import struct
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUDIO_DIR = os.path.join(ROOT, "Projekt", "Assets", "Audio")
SR = 22050


def write_wav(name, samples):
    path = os.path.join(AUDIO_DIR, name)
    peak = max(1e-6, max(abs(s) for s in samples))
    scale = 0.92 / peak
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        frames = bytearray()
        for s in samples:
            v = max(-32767, min(32767, int(s * scale * 32767)))
            frames.extend(struct.pack("<h", v))
        wf.writeframes(bytes(frames))
    print(f"Wrote {path} ({len(samples) / SR:.2f}s, {os.path.getsize(path)} B)")


def make_neck_snap():
    rng = random.Random(2011)
    dur = 0.78
    n = int(SR * dur)
    out = [0.0] * n
    # Phase 1: sharp initial cartilage/bone snap (t=0.0..0.06)
    # Phase 2: secondary double-crack (t=0.065..0.14)
    # Phase 3: heavy muffled thud + brief eerie static tail
    phase = 0.0
    for i in range(n):
        t = i / SR
        s = 0.0
        # Crack 1
        if t < 0.07:
            env = math.exp(-t * 85.0)
            noise = rng.uniform(-1.0, 1.0)
            # Band-emphasize crunchy snap with alternating sign
            crackle = noise * (1.0 if (i % 3 != 0) else -0.6)
            tone = math.sin(2.0 * math.pi * (920.0 * math.exp(-t * 32.0)) * t)
            s += (crackle * 0.95 + tone * 0.45) * env
        # Crack 2 (main crunch)
        if 0.045 <= t < 0.19:
            dt = t - 0.045
            env = math.exp(-dt * 42.0)
            noise = rng.uniform(-1.0, 1.0)
            pop = math.sin(2.0 * math.pi * (1450.0 * math.exp(-dt * 48.0) + 120.0) * dt)
            s += (noise * 1.1 + pop * 0.65) * env * 1.25
        # Low dread thump
        freq = 92.0 * math.exp(-t * 5.2) + 34.0
        phase += 2.0 * math.pi * freq / SR
        s += math.sin(phase) * math.exp(-t * 6.5) * 0.65
        # Soft VHS crackle tail
        if t > 0.12:
            dt = t - 0.12
            if rng.random() < 0.18:
                s += rng.uniform(-0.35, 0.35) * math.exp(-dt * 5.0)
            s += math.sin(2.0 * math.pi * 58.0 * t) * math.exp(-dt * 4.2) * 0.14
        # Soft clip for Genesis crunch
        out[i] = math.tanh(s * 1.8)
    return out


def make_tx_screech():
    rng = random.Random(6661)
    dur = 0.85
    n = int(SR * dur)
    out = [0.0] * n
    ph_c = 0.0
    ph_m = 0.0
    for i in range(n):
        t = i / SR
        env = min(1.0, t / 0.02) * math.exp(-t * 2.4)
        base_f = 290.0 + 180.0 * math.sin(t * 28.0) - 110.0 * (t / dur)
        mod_f = base_f * 2.41 + 45.0 * math.sin(t * 55.0)
        ph_m += 2.0 * math.pi * mod_f / SR
        ph_c += 2.0 * math.pi * (base_f + 210.0 * math.sin(ph_m)) / SR
        fm = math.sin(ph_c)
        nz = rng.uniform(-1.0, 1.0) * 0.32
        # Bit-crushed Genesis grit
        val = (fm * 0.78 + nz) * env
        val = round(val * 12.0) / 12.0
        out[i] = math.tanh(val * 1.6)
    return out


if __name__ == "__main__":
    os.makedirs(AUDIO_DIR, exist_ok=True)
    write_wav("neck_snap.wav", make_neck_snap())
    write_wav("tx_screech.wav", make_tx_screech())
