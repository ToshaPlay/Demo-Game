#!/usr/bin/env python3
"""Build hp_ring_2.png (yellow border from bird-exportok.png), hero_dec_head/body.png,
and 33 authentic 16-bit Sega Genesis attack & VFX sprites for Tails.exe."""

import math
import os
import random
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "Projekt", "Assets", "Sprites")
BIRD_SRC = "/tmp/arena-coding-uploads/bird-exportok.png"
os.makedirs(OUT, exist_ok=True)

BAYER4 = (
    (0, 8, 2, 10),
    (12, 4, 14, 6),
    (3, 11, 1, 9),
    (15, 7, 13, 5),
)


def png_chunk(typ, data):
    return struct.pack(">I", len(data)) + typ + data + struct.pack(">I", zlib.crc32(typ + data) & 0xFFFFFFFF)


def write_png_rgba(path, w, h, buf):
    raw = bytearray()
    stride = w * 4
    for y in range(h):
        raw.append(0)
        raw.extend(buf[y * stride:(y + 1) * stride])
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    data = b"\x89PNG\r\n\x1a\n" + png_chunk(b"IHDR", ihdr) + png_chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + png_chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(data)


def read_png_rgba(path):
    data = open(path, "rb").read()
    pos = 8
    idat = b""
    w = h = ct = 0
    while pos < len(data):
        ln = struct.unpack(">I", data[pos:pos + 4])[0]
        typ = data[pos + 4:pos + 8]
        chunk = data[pos + 8:pos + 8 + ln]
        pos += 12 + ln
        if typ == b"IHDR":
            w, h, bd, ct, cm, fm, im = struct.unpack(">IIBBBBB", chunk)
        elif typ == b"IDAT":
            idat += chunk
        elif typ == b"IEND":
            break
    raw = zlib.decompress(idat)
    bpp = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[ct]
    stride = w * bpp
    buf = bytearray(w * h * 4)
    prev = bytearray(stride)
    i = 0
    for y in range(h):
        ft = raw[i]
        i += 1
        row = bytearray(raw[i:i + stride])
        i += stride
        if ft == 1:
            for x in range(bpp, stride):
                row[x] = (row[x] + row[x - bpp]) & 255
        elif ft == 2:
            for x in range(stride):
                row[x] = (row[x] + prev[x]) & 255
        elif ft == 3:
            for x in range(stride):
                a = row[x - bpp] if x >= bpp else 0
                row[x] = (row[x] + ((a + prev[x]) >> 1)) & 255
        elif ft == 4:
            for x in range(stride):
                a = row[x - bpp] if x >= bpp else 0
                b = prev[x]
                c = prev[x - bpp] if x >= bpp else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                row[x] = (row[x] + (a if (pa <= pb and pa <= pc) else (b if pb <= pc else c))) & 255
        prev = row
        for x in range(w):
            o = (y * w + x) * 4
            if ct == 6:
                buf[o:o + 4] = row[x * 4:x * 4 + 4]
            elif ct == 2:
                buf[o:o + 3] = row[x * 3:x * 3 + 3]
                buf[o + 3] = 255
    return w, h, buf


class Canvas:
    def __init__(self, w, h):
        self.w = w
        self.h = h
        self.buf = bytearray(w * h * 4)

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            i = (y * self.w + x) * 4
            return (self.buf[i], self.buf[i + 1], self.buf[i + 2], self.buf[i + 3])
        return (0, 0, 0, 0)

    def set(self, x, y, col):
        if 0 <= x < self.w and 0 <= y < self.h:
            i = (y * self.w + x) * 4
            self.buf[i] = col[0]
            self.buf[i + 1] = col[1]
            self.buf[i + 2] = col[2]
            self.buf[i + 3] = col[3]

    def bayer_pick(self, x, y, t, c_lo, c_hi):
        thr = (BAYER4[y & 3][x & 3] + 0.5) / 16.0
        return c_hi if t > thr else c_lo

    def add_outline(self, col=(18, 4, 8, 255)):
        src = bytes(self.buf)
        for y in range(self.h):
            for x in range(self.w):
                if src[(y * self.w + x) * 4 + 3] > 0:
                    continue
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and src[(ny * self.w + nx) * 4 + 3] > 180:
                        self.set(x, y, col)
                        break

    def save(self, name):
        write_png_rgba(os.path.join(OUT, name), self.w, self.h, self.buf)


# Palette constants (16-bit Sega Genesis punchy tones)
INK = (18, 4, 8, 255)
BLOOD_DK = (76, 6, 16, 255)
BLOOD_MD = (164, 14, 28, 255)
BLOOD_BR = (232, 34, 46, 255)
BLOOD_PK = (255, 134, 128, 255)
FIRE_OR = (255, 128, 24, 255)
FIRE_YL = (255, 224, 72, 255)
WHITE = (255, 248, 244, 255)
DARK_GR = (42, 36, 48, 255)
MID_GR = (98, 92, 108, 255)
LT_GR = (178, 174, 188, 255)


def build_hp_ring_2():
    w, h, buf = read_png_rgba(BIRD_SRC)
    nw, nh = w // 5, h // 5
    out = bytearray(nw * nh * 4)
    # Remap ONLY the 3 green ring border shades to the exact yellow shades from old hp_ring_2.png
    remap = {
        (94, 227, 82): (255, 232, 128),
        (58, 156, 79): (248, 182, 34),
        (36, 96, 72): (168, 104, 14),
    }
    swapped = 0
    for y in range(nh):
        for x in range(nw):
            si = ((y * 5 + 2) * w + (x * 5 + 2)) * 4
            r, g, b, a = buf[si], buf[si + 1], buf[si + 2], buf[si + 3]
            if a > 0 and (r, g, b) in remap:
                r, g, b = remap[(r, g, b)]
                swapped += 1
            di = (y * nw + x) * 4
            out[di:di + 4] = bytes((r, g, b, a))
    write_png_rgba(os.path.join(OUT, "hp_ring_2.png"), nw, nh, out)
    print(f"hp_ring_2.png: {nw}x{nh}, swapped={swapped} border px")


def build_hero_dec():
    w, h, buf = read_png_rgba(os.path.join(OUT, "hero_idle_0.png"))
    split_y = 14
    # Detached head (rows 3..14 -> padded inside 32x20)
    hd = Canvas(32, 20)
    for y in range(4, split_y):
        for x in range(w):
            si = (y * w + x) * 4
            a = buf[si + 3]
            if a > 0:
                hd.set(x, y - 1, (buf[si], buf[si + 1], buf[si + 2], a))
    # Seal bottom of neck with dark crimson cut & dangling drops
    neck_xs = [x for x in range(w) if hd.get(x, split_y - 2)[3] > 0]
    for x in neck_xs:
        if x % 3 == 0:
            hd.set(x, split_y - 1, BLOOD_DK)
            hd.set(x, split_y, BLOOD_BR)
            if x % 6 == 0:
                hd.set(x, split_y + 1, BLOOD_MD)
        else:
            hd.set(x, split_y - 1, BLOOD_MD)
    # Blood streak under eye/beak
    hd.set(17, 10, BLOOD_BR)
    hd.set(17, 11, BLOOD_MD)
    hd.set(19, 11, BLOOD_BR)
    hd.save("hero_dec_head.png")

    # Headless body (rows 14..32 -> inside 32x24)
    bd = Canvas(32, 24)
    for y in range(split_y, h):
        for x in range(w):
            si = (y * w + x) * 4
            a = buf[si + 3]
            if a > 0:
                bd.set(x, y - split_y + 3, (buf[si], buf[si + 1], buf[si + 2], a))
    # Jagged crimson neck stump with spurting drops above shoulder row
    for x in range(11, 21):
        bd.set(x, 3, BLOOD_DK if x in (11, 20) else BLOOD_BR)
        if x in (13, 15, 17):
            bd.set(x, 2, BLOOD_PK if x == 15 else BLOOD_BR)
        if x in (14, 16):
            bd.set(x, 1, BLOOD_MD)
    bd.set(15, 0, BLOOD_BR)
    bd.save("hero_dec_body.png")
    print("hero_dec_head.png + hero_dec_body.png written")


def build_orbs():
    for f in range(3):
        c = Canvas(22, 22)
        cx = cy = 10.5
        ang0 = f * (math.tau / 3.0)
        for y in range(22):
            for x in range(22):
                dx, dy = x - cx, y - cy
                d = math.hypot(dx, dy)
                if d > 8.6:
                    continue
                if d > 6.6:
                    ang = math.atan2(dy, dx) + ang0
                    col = c.bayer_pick(x, y, 0.5 + 0.5 * math.sin(ang * 3.0), BLOOD_DK, BLOOD_MD)
                elif d > 4.2:
                    col = c.bayer_pick(x, y, 1.0 - (d - 4.2) / 2.4, BLOOD_MD, FIRE_OR)
                elif d > 2.2:
                    col = c.bayer_pick(x, y, 1.0 - (d - 2.2) / 2.0, FIRE_OR, FIRE_YL)
                else:
                    col = WHITE
                c.set(x, y, col)
        # Orbiting pixel sparks
        for si in range(3):
            a = ang0 + si * (math.tau / 3.0)
            sx = int(round(cx + math.cos(a) * 8.2))
            sy = int(round(cy + math.sin(a) * 8.2))
            c.set(sx, sy, FIRE_YL if si == 0 else BLOOD_PK)
        c.add_outline()
        c.save(f"tx_fx_orb_{f}.png")


def build_blood_drops():
    for f in range(2):
        c = Canvas(14, 22)
        cx = 6.5
        for y in range(2, 20):
            t = (y - 2) / 18.0
            half_w = 0.7 + 4.3 * (t ** 1.15) if t < 0.74 else 4.9 * math.sqrt(max(0.0, 1.0 - ((t - 0.74) / 0.28) ** 2))
            for x in range(14):
                dx = abs(x - cx)
                if dx <= half_w:
                    u = dx / max(0.5, half_w)
                    if u < 0.35 and 0.48 < t < 0.85:
                        col = WHITE if (x < 6 and t > 0.60) else BLOOD_PK
                    elif u < 0.68:
                        col = c.bayer_pick(x, y + f, 1.0 - u, BLOOD_MD, BLOOD_BR)
                    else:
                        col = BLOOD_DK
                    c.set(x, y, col)
        # Trailing side droplet
        c.set(3 if f == 0 else 10, 4 + f * 2, BLOOD_BR)
        c.set(3 if f == 0 else 10, 3 + f * 2, BLOOD_MD)
        c.add_outline()
        c.save(f"tx_fx_blood_drop_{f}.png")


def build_seeds():
    # Eyeball-flower cursed thorn seeds
    for f in range(3):
        c = Canvas(20, 20)
        cx = cy = 9.5
        rot = f * 0.52
        for i in range(4):
            a = rot + i * (math.pi * 0.5)
            for s in range(5, 9):
                tx = int(round(cx + math.cos(a) * s))
                ty = int(round(cy + math.sin(a) * s))
                c.set(tx, ty, LT_GR if s < 8 else DARK_GR)
        for y in range(20):
            for x in range(20):
                d = math.hypot(x - cx, y - cy)
                if d <= 5.8:
                    if d < 1.8:
                        c.set(x, y, INK)
                    elif d < 3.2:
                        c.set(x, y, BLOOD_BR if f != 1 else FIRE_OR)
                    elif d < 4.8:
                        c.set(x, y, WHITE if y < 10 else LT_GR)
                    else:
                        c.set(x, y, BLOOD_DK)
        c.set(8, 8, WHITE)
        c.add_outline()
        c.save(f"tx_fx_seed_{f}.png")


def build_shockwaves():
    for f in range(3):
        c = Canvas(30, 26)
        for y in range(4, 24):
            t = (y - 4) / 20.0
            for x in range(2, 28):
                # Jagged forward-leaning crest
                wave_top = 4 + int(8.0 * (1.0 - math.sin(max(0.0, min(1.0, (x - 4) / 22.0)) * math.pi)))
                wave_top += int(2.5 * math.sin(x * 0.8 + f * 2.1))
                if y < wave_top:
                    continue
                if abs(x - 15) > 7 + (y - wave_top) * 0.7:
                    continue
                dist = (y - wave_top) / max(1.0, 24.0 - wave_top)
                if dist < 0.25:
                    col = FIRE_YL if (x + f) % 2 == 0 else WHITE
                elif dist < 0.52:
                    col = c.bayer_pick(x, y, 1.0 - dist, BLOOD_BR, FIRE_OR)
                elif dist < 0.8:
                    col = c.bayer_pick(x, y, 1.0 - dist, BLOOD_MD, BLOOD_BR)
                else:
                    col = BLOOD_DK
                c.set(x, y, col)
        c.add_outline()
        c.save(f"tx_fx_shockwave_{f}.png")


def build_geyser():
    for f in range(3):
        c = Canvas(36, 48)
        for y in range(48):
            wob = 2.2 * math.sin(y * 0.26 + f * 2.09)
            cx = 17.5 + wob
            for x in range(36):
                dx = abs(x - cx)
                if dx > 14.5 + 1.5 * math.sin(y * 0.5 + f * 1.4):
                    continue
                u = dx / 15.0
                swirl = 0.5 + 0.5 * math.sin(y * 0.42 - f * 2.1 + x * 0.25)
                if u < 0.22:
                    col = c.bayer_pick(x, y, swirl, BLOOD_PK, WHITE)
                elif u < 0.50:
                    col = c.bayer_pick(x, y, swirl, BLOOD_BR, BLOOD_PK)
                elif u < 0.82:
                    col = c.bayer_pick(x, y, 1.0 - u + swirl * 0.35, BLOOD_MD, BLOOD_BR)
                else:
                    col = BLOOD_DK
                c.set(x, y, col)
        c.save(f"tx_fx_geyser_col_{f}.png")

    rng = random.Random(2011)
    for f in range(2):
        c = Canvas(44, 20)
        for x in range(4, 40):
            dx = abs(x - 21.5) / 18.0
            peak = int(3 + 12 * (dx ** 1.3) + 3.0 * math.sin(x * 0.9 + f * 3.1))
            for y in range(max(1, peak), 19):
                t = (y - peak) / max(1.0, 19.0 - peak)
                if t < 0.28:
                    col = WHITE if (x + f) % 3 == 0 else BLOOD_PK
                elif t < 0.65:
                    col = c.bayer_pick(x, y, 1.0 - t, BLOOD_MD, BLOOD_BR)
                else:
                    col = BLOOD_DK
                c.set(x, y, col)
        for _ in range(7):
            rx = rng.randint(4, 39)
            ry = rng.randint(1, 7)
            c.set(rx, ry, BLOOD_BR)
            c.set(rx, ry + 1, BLOOD_PK)
        c.add_outline()
        c.save(f"tx_fx_geyser_base_{f}.png")


def build_beams():
    for f in range(2):
        c = Canvas(48, 20)
        for x in range(48):
            jag = 1.4 * math.sin(x * 0.55 + f * 3.14)
            for y in range(20):
                dy = abs(y - (9.5 + jag))
                if dy > 7.8:
                    continue
                if dy < 1.9:
                    col = WHITE
                elif dy < 3.6:
                    col = c.bayer_pick(x, y, 1.0 - (dy - 1.9) / 1.7, BLOOD_PK, WHITE)
                elif dy < 5.6:
                    col = c.bayer_pick(x, y, 1.0 - (dy - 3.6) / 2.0, BLOOD_BR, FIRE_OR)
                else:
                    col = c.bayer_pick(x, y, 1.0 - (dy - 5.6) / 2.2, BLOOD_DK, BLOOD_MD)
                c.set(x, y, col)
        c.save(f"tx_fx_beam_red_{f}.png")


def build_slashes():
    for f in range(3):
        c = Canvas(48, 48)
        cx, cy = 18.0 + f * 3.0, 24.0
        span = 1.15 - f * 0.16
        for y in range(48):
            for x in range(48):
                dx, dy = x - cx, y - cy
                d = math.hypot(dx, dy)
                ang = math.atan2(dy, dx)
                if abs(ang) > span:
                    continue
                taper = math.cos((ang / span) * math.pi * 0.5)
                thick = (4.8 - f * 1.1) * taper
                if abs(d - (17.0 + f * 1.5)) <= thick:
                    u = abs(d - (17.0 + f * 1.5)) / max(0.5, thick)
                    if u < 0.35:
                        col = WHITE
                    elif u < 0.65:
                        col = FIRE_YL if f == 0 else BLOOD_PK
                    else:
                        col = c.bayer_pick(x, y, 1.0 - u, BLOOD_BR, FIRE_OR)
                    c.set(x, y, col)
        c.add_outline()
        c.save(f"tx_fx_slash_{f}.png")


def build_vortex():
    for f in range(2):
        c = Canvas(52, 22)
        cx, cy = 25.5, 10.5
        for y in range(22):
            for x in range(52):
                nx = (x - cx) / 23.0
                ny = (y - cy) / 8.0
                r = math.hypot(nx, ny)
                ang = math.atan2(ny, nx) + f * 1.57
                if 0.45 < r < 1.02 and math.sin(ang * 2.0 + r * 5.0) > -0.35:
                    col = WHITE if (r > 0.72 and (x + f) % 2 == 0) else (LT_GR if r > 0.62 else MID_GR)
                    c.set(x, y, col)
        c.save(f"tx_fx_vortex_{f}.png")


def build_warn_col():
    for f in range(2):
        c = Canvas(32, 48)
        for y in range(48):
            for x in range(32):
                if x < 2 or x >= 30:
                    c.set(x, y, BLOOD_BR if ((y // 4 + f) % 2 == 0) else FIRE_YL)
                elif ((x + y + f * 8) // 8) % 2 == 0 and (x % 3 == 0):
                    c.set(x, y, (255, 42, 54, 150))
        # Downward danger chevron
        cy = 16 + f * 16
        for d in range(10):
            c.set(16 - d, cy - d // 2, FIRE_YL)
            c.set(16 + d, cy - d // 2, FIRE_YL)
            c.set(16 - d, cy - d // 2 + 1, BLOOD_BR)
            c.set(16 + d, cy - d // 2 + 1, BLOOD_BR)
        c.save(f"tx_fx_warn_col_{f}.png")


def build_blood_burst():
    rng = random.Random(1994)
    for f in range(3):
        c = Canvas(40, 40)
        cx = cy = 19.5
        rad = 6.0 + f * 5.2
        for y in range(40):
            for x in range(40):
                dx, dy = x - cx, y - cy
                d = math.hypot(dx, dy)
                ang = math.atan2(dy, dx)
                spikes = 0.62 + 0.34 * math.sin(ang * (5 + f) + f * 1.9) + 0.24 * math.cos(ang * 9 - f * 2.7)
                rlim = rad * spikes
                if f == 2 and d < rad * 0.42:
                    continue
                if d < rlim:
                    u = d / max(1.0, rlim)
                    if u < 0.3:
                        col = BLOOD_PK if f < 2 else BLOOD_BR
                    elif u < 0.72:
                        col = c.bayer_pick(x, y, 1.0 - u, BLOOD_MD, BLOOD_BR)
                    else:
                        col = BLOOD_DK
                    c.set(x, y, col)
        for _ in range(8 + f * 4):
            a = rng.random() * math.tau
            d = rad + rng.uniform(1.0, 6.0)
            px, py = int(cx + math.cos(a) * d), int(cy + math.sin(a) * d)
            c.set(px, py, BLOOD_BR)
            c.set(px + 1, py, BLOOD_MD)
        c.add_outline()
        c.save(f"tx_fx_blood_burst_{f}.png")


def build_bone_crack():
    for f in range(2):
        c = Canvas(48, 48)
        cx = cy = 23.5
        rays = 8 if f == 0 else 10
        for ri in range(rays):
            a = ri * (math.tau / rays) + f * 0.25
            L = 21 if ri % 2 == 0 else 13
            for s in range(L):
                wob = math.sin(s * 0.9 + ri) * 1.6
                px = int(round(cx + math.cos(a) * s - math.sin(a) * wob))
                py = int(round(cy + math.sin(a) * s + math.cos(a) * wob))
                col = WHITE if s < L * 0.6 else FIRE_YL if ri % 2 == 0 else BLOOD_BR
                for dx, dy in ((0, 0), (1, 0), (0, 1)):
                    c.set(px + dx, py + dy, col)
        # Central starburst flash
        for y in range(48):
            for x in range(48):
                if math.hypot(x - cx, y - cy) < (6.2 if f == 0 else 4.0):
                    c.set(x, y, WHITE)
        c.add_outline(BLOOD_BR)
        c.save(f"tx_fx_bone_crack_{f}.png")


def build_eye_flash():
    for f in range(2):
        c = Canvas(26, 16)
        # Two sharp glowing crimson predator eyes with horizontal glare!
        for ex in (7, 18):
            for dx in range(-4 - f, 5 + f):
                c.set(ex + dx, 7, BLOOD_BR if abs(dx) > 1 else WHITE)
            for dy in range(-2 - f, 3 + f):
                c.set(ex, 7 + dy, BLOOD_BR if abs(dy) > 1 else FIRE_YL)
            c.set(ex - 1, 7, BLOOD_PK)
            c.set(ex + 1, 7, BLOOD_PK)
        c.save(f"tx_fx_eye_flash_{f}.png")


def build_ring_blast():
    for f in range(3):
        c = Canvas(52, 52)
        cx = cy = 25.5
        r_mid = 10.0 + f * 6.5
        thick = 4.6 - f * 1.1
        for y in range(52):
            for x in range(52):
                d = math.hypot(x - cx, y - cy)
                if abs(d - r_mid) <= thick:
                    u = abs(d - r_mid) / max(0.5, thick)
                    if u < 0.35:
                        col = WHITE if f == 0 else FIRE_YL
                    elif u < 0.72:
                        col = c.bayer_pick(x, y, 1.0 - u, BLOOD_BR, FIRE_OR)
                    else:
                        col = BLOOD_DK
                    c.set(x, y, col)
        c.save(f"tx_fx_ring_blast_{f}.png")


def build_blood_puddle():
    c = Canvas(46, 14)
    cx, cy = 22.5, 6.5
    for y in range(14):
        for x in range(46):
            nx = (x - cx) / 21.0
            ny = (y - cy) / 5.2
            wob = 0.14 * math.sin(x * 0.65)
            d = math.hypot(nx, ny)
            if d < 0.96 + wob:
                if ny < -0.25 and abs(nx) < 0.55 and (x % 4 != 0):
                    col = BLOOD_PK
                elif d < 0.62:
                    col = c.bayer_pick(x, y, 1.0 - d, BLOOD_MD, BLOOD_BR)
                else:
                    col = BLOOD_DK
                c.set(x, y, col)
    c.add_outline()
    c.save("tx_fx_blood_puddle.png")


if __name__ == "__main__":
    build_hp_ring_2()
    build_hero_dec()
    build_orbs()
    build_blood_drops()
    build_seeds()
    build_shockwaves()
    build_geyser()
    build_beams()
    build_slashes()
    build_vortex()
    build_warn_col()
    build_blood_burst()
    build_bone_crack()
    build_eye_flash()
    build_ring_blast()
    build_blood_puddle()
    cnt = len([f for f in os.listdir(OUT) if f.startswith("tx_fx_") and f.endswith(".png")])
    print(f"Done! tx_fx_* sprites={cnt}")
