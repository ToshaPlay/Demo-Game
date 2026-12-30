#!/usr/bin/env python3
"""Generate authentic 16-bit Sega Genesis / Mega Drive VFX sprites for both Sonic.exe battles."""

import math
import os
import random
import struct
import zlib

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "Projekt", "Assets", "Sprites")
os.makedirs(OUT, exist_ok=True)


class Canvas:
    """Minimal pure-stdlib RGBA pixel buffer."""
    def __init__(self, w, h):
        self.w = w
        self.h = h
        self.buf = bytearray(w * h * 4)

    def get(self, x, y):
        i = (y * self.w + x) * 4
        return (self.buf[i], self.buf[i + 1], self.buf[i + 2], self.buf[i + 3])

    def set(self, x, y, col):
        if 0 <= x < self.w and 0 <= y < self.h:
            i = (y * self.w + x) * 4
            self.buf[i] = col[0]
            self.buf[i + 1] = col[1]
            self.buf[i + 2] = col[2]
            self.buf[i + 3] = col[3]

    def blend(self, x, y, col):
        if 0 <= x < self.w and 0 <= y < self.h:
            cur = self.get(x, y)
            if col[3] >= 255 or cur[3] == 0:
                self.set(x, y, col)
            else:
                self.set(x, y, tuple(max(cur[k], col[k]) for k in range(4)))


def _chunk(ctype, data):
    return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", zlib.crc32(ctype + data) & 0xFFFFFFFF)


def save(img, name):
    raw = bytearray()
    stride = img.w * 4
    for y in range(img.h):
        raw.append(0)
        raw.extend(img.buf[y * stride:(y + 1) * stride])
    png = b"\x89PNG\r\n\x1a\n"
    png += _chunk(b"IHDR", struct.pack(">IIBBBBB", img.w, img.h, 8, 6, 0, 0, 0))
    png += _chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += _chunk(b"IEND", b"")
    p = os.path.join(OUT, f"{name}.png")
    with open(p, "wb") as f:
        f.write(png)
    return p


def bayer(x, y):
    return ((x ^ y) & 1) == 0


def ramp_red(t):
    # Genesis dark crimson -> hot red -> coral -> pale pink-white
    if t > 0.86:
        return (255, 244, 248, 255)
    elif t > 0.62:
        return (255, 168, 178, 255)
    elif t > 0.36:
        return (248, 52, 74, 255)
    elif t > 0.16:
        return (160, 16, 42, 255)
    return (72, 4, 22, 200)


def ramp_gold(t):
    # Genesis deep amber -> blazing gold -> cream -> pure white
    if t > 0.85:
        return (255, 255, 240, 255)
    elif t > 0.60:
        return (255, 226, 98, 255)
    elif t > 0.35:
        return (250, 152, 26, 255)
    elif t > 0.15:
        return (176, 56, 20, 255)
    return (96, 16, 36, 200)


def ramp_emerald(t):
    if t > 0.82:
        return (240, 255, 242, 255)
    elif t > 0.55:
        return (104, 255, 156, 255)
    elif t > 0.28:
        return (24, 198, 112, 255)
    return (12, 92, 64, 190)


def put_px(img, x, y, col):
    img.blend(int(round(x)), int(round(y)), col)


def draw_seg(img, x0, y0, x1, y1, col, thick=1.0):
    steps = max(1, int(max(abs(x1 - x0), abs(y1 - y0)) * 1.5))
    for i in range(steps + 1):
        t = i / steps
        x = x0 + (x1 - x0) * t
        y = y0 + (y1 - y0) * t
        if thick <= 1.1:
            put_px(img, x, y, col)
        else:
            r = int(thick)
            for dy in range(-r, r + 1):
                for dx in range(-r, r + 1):
                    if dx * dx + dy * dy <= thick * thick:
                        put_px(img, x + dx, y + dy, col)


def make_blast(color_name, ramp_fn, frame):
    S = 48
    img = Canvas(S, S)
    cx = cy = S / 2 - 0.5
    radii = [9.5, 15.0, 19.5]
    widths = [5.2, 4.4, 3.0]
    rad = radii[frame]
    w = widths[frame]
    fade = [1.0, 0.90, 0.72][frame]
    for y in range(S):
        for x in range(S):
            d = math.hypot(x - cx, y - cy)
            diff = abs(d - rad)
            if diff <= w:
                t = (1.0 - diff / w) * fade
                if t > 0.25 or bayer(x, y):
                    col = ramp_fn(t)
                    if frame == 2 and not bayer(x, y) and t < 0.65:
                        continue
                    img.set(x, y, col)
    # Cardinal Genesis glint spikes on frame 0/1
    if frame < 2:
        glen = 6 if frame == 0 else 4
        for ang in [0, math.pi / 2, math.pi, 3 * math.pi / 2]:
            x1 = cx + math.cos(ang) * (rad + glen)
            y1 = cy + math.sin(ang) * (rad + glen)
            draw_seg(img, cx + math.cos(ang) * (rad - 1), cy + math.sin(ang) * (rad - 1), x1, y1, ramp_fn(0.95), 0.9)
    save(img, f"exe_fx_blast_{color_name}_{frame}")


def make_spark(color_name, ramp_fn, frame):
    S = 24
    img = Canvas(S, S)
    cx = cy = S / 2 - 0.5
    reach = 9.5 if frame == 0 else 6.5
    for y in range(S):
        for x in range(S):
            dx, dy = abs(x - cx), abs(y - cy)
            # 4-point diamond star
            man = dx + dy
            star = min(dx, dy) * 2.2 + max(dx, dy) * 0.65
            d = min(man * 0.95, star)
            if d <= reach:
                t = 1.0 - d / reach
                if frame == 1:
                    t *= 0.85
                if t > 0.30 or bayer(x, y):
                    img.set(x, y, ramp_fn(t))
    save(img, f"exe_fx_spark_{color_name}_{frame}")


def make_ember(frame):
    S = 12
    img = Canvas(S, S)
    cx = cy = 5.5
    rad = 4.6 if frame == 0 else 3.4
    for y in range(S):
        for x in range(S):
            d = math.hypot(x - cx, (y - cy) * 1.15)
            if d <= rad:
                t = 1.0 - d / rad
                if t > 0.34 or bayer(x, y):
                    img.set(x, y, ramp_gold(t) if frame == 0 else ramp_red(t))
    save(img, f"exe_fx_ember_{frame}")


def make_slash(frame):
    S = 64
    img = Canvas(S, S)
    cx = cy = 31.5
    ang_off = 0.0 if frame == 0 else 0.14
    ln = 27.0 if frame == 0 else 22.0
    for sign in (-1, 1):
        a = sign * 0.72 + ang_off
        x0, y0 = cx - math.cos(a) * ln, cy - math.sin(a) * ln
        x1, y1 = cx + math.cos(a) * ln, cy + math.sin(a) * ln
        draw_seg(img, x0, y0, x1, y1, ramp_red(0.28), 3.6 if frame == 0 else 2.2)
        draw_seg(img, x0, y0, x1, y1, ramp_gold(0.68), 2.1 if frame == 0 else 1.2)
        draw_seg(img, x0, y0, x1, y1, (255, 255, 245, 255), 0.9)
    # Center Genesis flash diamond
    for y in range(S):
        for x in range(S):
            d = abs(x - cx) + abs(y - cy)
            mr = 11.0 if frame == 0 else 7.0
            if d < mr and (d < mr * 0.65 or bayer(x, y)):
                put_px(img, x, y, ramp_gold(1.0 - d / mr))
    save(img, f"exe_fx_slash_{frame}")


def make_arc(color_name, ramp_fn, seed_val, frame):
    rng = random.Random(seed_val)
    S = 48
    img = Canvas(S, S)
    pts = [(6 + i * 6, 24 + rng.randint(-12, 12)) for i in range(7)]
    pts[0] = (5, 24)
    pts[-1] = (43, 24)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        draw_seg(img, x0, y0, x1, y1, ramp_fn(0.25), 2.4)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        draw_seg(img, x0, y0, x1, y1, ramp_fn(0.65), 1.3)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        draw_seg(img, x0, y0, x1, y1, ramp_fn(0.95), 0.8)
    # Little branch spark
    bx, by = pts[3]
    draw_seg(img, bx, by, bx + rng.randint(-7, 7), by + rng.choice([-11, 11]), ramp_fn(0.70), 0.9)
    save(img, f"exe_fx_arc_{color_name}_{frame}")


def make_halo(frame):
    S = 96
    img = Canvas(S, S)
    cx = cy = S / 2 - 0.5
    rot = frame * (math.pi / 12.0)
    # Checkerboard dither outer glow halo
    for y in range(S):
        for x in range(S):
            d = math.hypot(x - cx, y - cy)
            if 28 <= d <= 43 and bayer(x, y):
                t = 1.0 - abs(d - 34.5) / 9.0
                if t > 0.25:
                    img.set(x, y, ramp_gold(t * 0.65))
            if 26 <= d <= 31:
                img.set(x, y, ramp_gold(0.88 - abs(d - 28.5) * 0.14))
            elif 19.5 <= d <= 22.0:
                img.set(x, y, ramp_red(0.62))
    # 12 Genesis sun-rays radiating from ring
    for i in range(12):
        a = rot + i * (math.tau / 12.0)
        ln = 45.0 if i % 2 == 0 else 38.0
        draw_seg(img, cx + math.cos(a) * 29.0, cy + math.sin(a) * 29.0, cx + math.cos(a) * ln, cy + math.sin(a) * ln, ramp_gold(0.45), 1.5)
        draw_seg(img, cx + math.cos(a) * 29.0, cy + math.sin(a) * 29.0, cx + math.cos(a) * ln, cy + math.sin(a) * ln, ramp_gold(0.95), 0.8)
    save(img, f"exe_fx_halo_gold_{frame}")


def make_sigil(frame):
    S = 96
    img = Canvas(S, S)
    cx = cy = S / 2 - 0.5
    rot = frame * (math.pi / 6.0)
    for y in range(S):
        for x in range(S):
            d = math.hypot(x - cx, y - cy)
            if 36.5 <= d <= 40.5:
                img.set(x, y, ramp_gold(0.88 if 37.5 <= d <= 39.5 else 0.48))
            elif 40.5 < d <= 44.5 and bayer(x, y):
                img.set(x, y, ramp_red(0.38))
            elif 26.5 <= d <= 28.5 and bayer(x, y):
                img.set(x, y, ramp_red(0.68))
    # Dual triangles = hexagram seal
    for base_ang in (rot, rot + math.pi / 3.0):
        verts = [(cx + math.cos(base_ang + k * math.tau / 3.0) * 36.0, cy + math.sin(base_ang + k * math.tau / 3.0) * 36.0) for k in range(3)]
        for i in range(3):
            x0, y0 = verts[i]
            x1, y1 = verts[(i + 1) % 3]
            draw_seg(img, x0, y0, x1, y1, ramp_red(0.32), 2.0)
            draw_seg(img, x0, y0, x1, y1, ramp_red(0.76), 1.0)
    # 6 corner rune diamonds
    for i in range(6):
        a = rot + i * (math.tau / 6.0)
        rx, ry = cx + math.cos(a) * 43.0, cy + math.sin(a) * 43.0
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                if abs(dx) + abs(dy) <= 2:
                    put_px(img, rx + dx, ry + dy, ramp_gold(0.95 if abs(dx) + abs(dy) <= 1 else 0.55))
    save(img, f"exe_fx_sigil_{frame}")


def make_reticle(frame):
    S = 48
    img = Canvas(S, S)
    cx = cy = 23.5
    rad = 18.5 if frame == 0 else 15.0
    for y in range(S):
        for x in range(S):
            d = math.hypot(x - cx, y - cy)
            ang = math.atan2(y - cy, x - cx)
            # 4 segmented crosshair arcs
            if abs(d - rad) <= 1.8 and (abs(math.cos(ang * 2)) < 0.72):
                img.set(x, y, ramp_red(0.90 if abs(d - rad) < 0.9 else 0.45))
    for a in [0, math.pi / 2, math.pi, 3 * math.pi / 2]:
        draw_seg(img, cx + math.cos(a) * (rad - 6), cy + math.sin(a) * (rad - 6), cx + math.cos(a) * (rad + 4), cy + math.sin(a) * (rad + 4), (255, 240, 244, 255), 0.9)
    save(img, f"exe_fx_reticle_{frame}")


def make_beam_tile(frame):
    W, H = 32, 64
    img = Canvas(W, H)
    cx = W / 2 - 0.5
    for y in range(H):
        wob = math.sin(y * 0.28 + frame * 2.2) * 1.4
        for x in range(W):
            d = abs(x - (cx + wob))
            if d <= 14.5:
                t = 1.0 - d / 14.5
                if t > 0.30 or bayer(x, y):
                    if t > 0.78:
                        img.set(x, y, (255, 255, 245, 255))
                    elif t > 0.48:
                        img.set(x, y, ramp_gold(t))
                    else:
                        img.set(x, y, ramp_red(t * 1.15))
    # Crisp diagonal Genesis energy chevrons
    for cy_i in range(0, H, 16):
        yy = (cy_i + frame * 8) % H
        draw_seg(img, 10, yy, 16, (yy + 5) % H, (255, 255, 245, 230), 0.8)
        draw_seg(img, 22, yy, 16, (yy + 5) % H, (255, 255, 245, 230), 0.8)
    save(img, f"exe_fx_beam_gold_{frame}")


def make_laugh_aura(frame):
    S = 64
    img = Canvas(S, S)
    cx = cy = 31.5
    r1 = 22.0 if frame == 0 else 25.0
    r2 = 28.0 if frame == 0 else 29.5
    for y in range(S):
        for x in range(S):
            d = math.hypot(x - cx, y - cy)
            if abs(d - r1) <= 2.2:
                img.set(x, y, ramp_gold(0.95 if abs(d - r1) < 1.1 else 0.50))
            elif abs(d - r2) <= 1.6 and bayer(x, y):
                img.set(x, y, ramp_gold(0.72))
    for i in range(6):
        a = frame * 0.52 + i * (math.tau / 6.0)
        rx, ry = cx + math.cos(a) * r2, cy + math.sin(a) * r2
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                if abs(dx) + abs(dy) <= 2:
                    put_px(img, rx + dx, ry + dy, (255, 255, 236, 255))
    save(img, f"exe_fx_aura_laugh_{frame}")


def make_crater():
    W, H = 96, 32
    img = Canvas(W, H)
    cx, cy = 47.5, 16.0
    for y in range(H):
        for x in range(W):
            d = math.hypot((x - cx) * 0.42, y - cy)
            if d <= 14.5:
                t = 1.0 - d / 14.5
                if t > 0.32 or bayer(x, y):
                    img.set(x, y, ramp_gold(t) if t > 0.5 else ramp_red(t * 1.1))
    # Jagged Genesis floor fracture cracks
    rng = random.Random(77)
    for side in (-1, 1):
        for row in range(3):
            x, y = cx + side * 6, cy + (row - 1) * 3
            for _ in range(5):
                nx = x + side * rng.randint(5, 8)
                ny = y + rng.randint(-3, 3)
                draw_seg(img, x, y, nx, ny, ramp_gold(0.92), 1.0)
                x, y = nx, ny
    save(img, "exe_fx_crater")


def make_heal_aura():
    S = 48
    img = Canvas(S, S)
    cx = cy = 23.5
    for y in range(S):
        for x in range(S):
            d = math.hypot(x - cx, y - cy)
            if 14 <= d <= 22:
                t = 1.0 - abs(d - 18.0) / 4.2
                if t > 0.30 or bayer(x, y):
                    img.set(x, y, ramp_emerald(t))
    for a in [0, math.pi / 4, math.pi / 2, 3 * math.pi / 4, math.pi, 5 * math.pi / 4, 3 * math.pi / 2, 7 * math.pi / 4]:
        draw_seg(img, cx + math.cos(a) * 18.0, cy + math.sin(a) * 18.0, cx + math.cos(a) * 23.0, cy + math.sin(a) * 23.0, (240, 255, 240, 255), 0.9)
    save(img, "exe_fx_heal_aura")


def make_dawn_ring():
    S = 64
    img = Canvas(S, S)
    cx = cy = 31.5
    for y in range(S):
        for x in range(S):
            d = math.hypot(x - cx, y - cy)
            if d <= 29 and (d > 14 or bayer(x, y)):
                ang = math.atan2(y - cy, x - cx)
                ray = 0.5 + 0.5 * math.sin(ang * 10.0)
                t = (1.0 - d / 29.0) * (0.55 + 0.45 * ray)
                if t > 0.22 and (t > 0.48 or bayer(x, y)):
                    img.set(x, y, ramp_gold(t))
    save(img, "exe_fx_dawn_ring")


def make_crack_overlay():
    S = 64
    img = Canvas(S, S)
    cx = cy = 31.5
    rng = random.Random(101)
    for i in range(7):
        a = i * (math.tau / 7.0)
        x, y = cx, cy
        for s in range(4):
            nx = x + math.cos(a + rng.uniform(-0.35, 0.35)) * rng.uniform(5.5, 8.0)
            ny = y + math.sin(a + rng.uniform(-0.35, 0.35)) * rng.uniform(5.5, 8.0)
            draw_seg(img, x, y, nx, ny, ramp_gold(0.65), 1.5)
            draw_seg(img, x, y, nx, ny, (255, 255, 248, 255), 0.8)
            x, y = nx, ny
    save(img, "exe_fx_crack_overlay")


def make_mist(frame):
    """Billowing 16-bit Sega crimson vaporization mist cloud."""
    S = 32
    img = Canvas(S, S)
    rng = random.Random(303 + frame * 59)
    puffs = [
        (16, 16, 9.5 - frame * 0.6),
        (10, 18, 6.2 + frame * 0.4),
        (22, 17, 6.0 + frame * 0.5),
        (15, 10, 5.8 + frame * 0.3),
        (18, 22, 5.0),
    ]
    for y in range(S):
        for x in range(S):
            best = 0.0
            for px0, py0, rad in puffs:
                d = math.hypot(x - px0, y - py0)
                if d < rad:
                    best = max(best, 1.0 - d / rad)
            if best > 0.0:
                t = best * (1.0 - frame * 0.14) + rng.uniform(-0.08, 0.06)
                if t > 0.24 or bayer(x, y):
                    if t > 0.72:
                        img.set(x, y, (255, 108, 122, 235))
                    elif t > 0.46:
                        img.set(x, y, (224, 24, 48, 225))
                    elif t > 0.24:
                        img.set(x, y, (138, 10, 30, 195))
                    else:
                        img.set(x, y, (72, 4, 18, 150))
    save(img, f"exe_fx_mist_{frame}")


def main():
    count = 0
    for f in range(3):
        make_blast("red", ramp_red, f); count += 1
        make_blast("gold", ramp_gold, f); count += 1
        make_mist(f); count += 1
    for f in range(2):
        make_spark("red", ramp_red, f); count += 1
        make_spark("gold", ramp_gold, f); count += 1
        make_ember(f); count += 1
        make_slash(f); count += 1
        make_arc("red", ramp_red, 11 + f * 37, f); count += 1
        make_arc("gold", ramp_gold, 53 + f * 29, f); count += 1
        make_halo(f); count += 1
        make_sigil(f); count += 1
        make_reticle(f); count += 1
        make_beam_tile(f); count += 1
        make_laugh_aura(f); count += 1
    make_crater(); count += 1
    make_heal_aura(); count += 1
    make_dawn_ring(); count += 1
    make_crack_overlay(); count += 1
    print(f"Generated {count} Sega Genesis VFX sprites in {OUT}")


if __name__ == "__main__":
    main()
