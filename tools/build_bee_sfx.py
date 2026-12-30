#!/usr/bin/env python3
"""Generate pure-stdlib WAV SFX for the Hive bonus level ('ПЧЕЛКИ: УЛЕЙ')."""

import math
import os
import random
import struct
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUDIO_DIR = os.path.join(ROOT, "Projekt", "Assets", "Audio")
os.makedirs(AUDIO_DIR, exist_ok=True)
SR = 22050


def write_wav(name, samples):
    path = os.path.join(AUDIO_DIR, name)
    peak = max(1e-6, max(abs(s) for s in samples))
    scale = 0.88 / peak
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        frames = bytearray()
        for s in samples:
            v = max(-32767, min(32767, int(s * scale * 32767)))
            frames.extend(struct.pack("<h", v))
        wf.writeframes(bytes(frames))
    print(f"Wrote {name} ({len(samples) / SR:.2f}s, {os.path.getsize(path)} B)")


def make_buzz():
    rng = random.Random(2026)
    dur = 0.42
    n = int(SR * dur)
    out = [0.0] * n
    ph1 = 0.0
    ph2 = 0.0
    for i in range(n):
        t = i / SR
        env = math.sin(math.pi * min(1.0, t / dur)) ** 0.45
        wob = 1.0 + 0.12 * math.sin(2.0 * math.pi * 26.0 * t)
        ph1 += 2.0 * math.pi * (162.0 * wob) / SR
        ph2 += 2.0 * math.pi * (174.0 * wob) / SR
        saw1 = 2.0 * ((ph1 / (2.0 * math.pi)) % 1.0) - 1.0
        saw2 = 2.0 * ((ph2 / (2.0 * math.pi)) % 1.0) - 1.0
        wing = 0.65 + 0.35 * math.sin(2.0 * math.pi * 38.0 * t)
        s = (saw1 * 0.55 + saw2 * 0.45) * wing + rng.uniform(-0.08, 0.08)
        out[i] = math.tanh(s * 1.4) * env * 0.72
    return out


def make_sting():
    dur = 0.18
    n = int(SR * dur)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SR
        freq = 1280.0 * math.exp(-t * 16.0) + 210.0
        ph += 2.0 * math.pi * freq / SR
        env = math.exp(-t * 19.0)
        sq = 0.6 if math.sin(ph) >= 0.0 else -0.6
        out[i] = (math.sin(ph) * 0.6 + sq * 0.4) * env * 0.85
    return out


def make_honk():
    dur = 0.38
    n = int(SR * dur)
    out = [0.0] * n
    ph1 = 0.0
    ph2 = 0.0
    for i in range(n):
        t = i / SR
        # Two-tone comedic angry hive horn ("БУУУ-ЗЗ!")
        f = 248.0 if t < 0.14 else 196.0
        env = (1.0 - math.exp(-t * 80.0)) * math.exp(-max(0.0, t - 0.05) * 6.5)
        ph1 += 2.0 * math.pi * f / SR
        ph2 += 2.0 * math.pi * (f * 1.498) / SR
        s = (math.sin(ph1) + 0.45 * math.sin(2.0 * ph1) + 0.25 * math.sin(3.0 * ph1) + 0.35 * math.sin(ph2))
        out[i] = math.tanh(s * 1.15) * env * 0.8
    return out


def main():
    write_wav("bee_buzz.wav", make_buzz())
    write_wav("bee_sting.wav", make_sting())
    write_wav("bee_honk.wav", make_honk())


if __name__ == "__main__":
    main()
