#!/usr/bin/env python3
"""Generate crisp pixel-art sprites for the Hive bonus level ('ПЧЕЛКИ: УЛЕЙ')."""

import math
import os
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "Projekt", "Assets", "Sprites")
os.makedirs(OUT_DIR, exist_ok=True)


def write_png(name, w, h, pixels):
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        row = pixels[y]
        for r, g, b, a in row:
            raw.extend((r, g, b, a))

    def chunk(tag, data):
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    sig = b"\x89PNG\r\n\x1a\n"
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), 9)
    path = os.path.join(OUT_DIR, name)
    with open(path, "wb") as f:
        f.write(sig + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b""))
    print(f"Wrote {name} ({w}x{h}, {os.path.getsize(path)} B)")


def blank(w, h):
    return [[(0, 0, 0, 0) for _ in range(w)] for _ in range(h)]


def put(p, x, y, col):
    if 0 <= y < len(p) and 0 <= x < len(p[0]):
        if col[3] == 255 or p[y][x][3] == 0:
            p[y][x] = col
        else:
            sa = col[3] / 255.0
            da = p[y][x][3] / 255.0
            oa = sa + da * (1.0 - sa)
            r = int((col[0] * sa + p[y][x][0] * da * (1.0 - sa)) / oa)
            g = int((col[1] * sa + p[y][x][1] * da * (1.0 - sa)) / oa)
            b = int((col[2] * sa + p[y][x][2] * da * (1.0 - sa)) / oa)
            p[y][x] = (r, g, b, int(oa * 255))


def fill_ellipse(p, cx, cy, rx, ry, col):
    h, w = len(p), len(p[0])
    for y in range(max(0, int(cy - ry - 1)), min(h, int(cy + ry + 2))):
        for x in range(max(0, int(cx - rx - 1)), min(w, int(cx + rx + 2))):
            dx = (x + 0.5 - cx) / rx
            dy = (y + 0.5 - cy) / ry
            if dx * dx + dy * dy <= 1.0:
                put(p, x, y, col)


def auto_outline(p, col=(42, 22, 8, 255)):
    h, w = len(p), len(p[0])
    out = [row[:] for row in p]
    for y in range(h):
        for x in range(w):
            if p[y][x][3] < 128:
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    if 0 <= nx < w and 0 <= ny < h and p[ny][nx][3] >= 200:
                        out[y][x] = col
                        break
    return out


# Palette
OUTLINE = (42, 22, 8, 255)
STRIPE = (56, 30, 10, 255)
STRIPE_HI = (94, 54, 22, 255)
GOLD_HI = (255, 240, 130, 255)
GOLD = (255, 206, 54, 255)
AMBER = (238, 152, 26, 255)
SHADE = (188, 102, 12, 255)
WING_A = (224, 248, 255, 196)
WING_B = (164, 220, 248, 172)
WING_EDGE = (102, 154, 198, 220)
EYE_W = (255, 252, 236, 255)
EYE_P = (32, 16, 8, 255)
RED = (224, 48, 42, 255)
RED_HI = (255, 108, 92, 255)
RED_SH = (148, 22, 24, 255)
BRONZE = (196, 128, 52, 255)
BRONZE_HI = (242, 192, 102, 255)
STEEL = (228, 236, 246, 255)
STEEL_SH = (128, 146, 170, 255)


def make_worker(frame):
    w, h = 24, 24
    p = blank(w, h)
    # Body (facing left by default so bees face player coming from left)
    cx, cy = 12.5, 14.0
    fill_ellipse(p, cx, cy, 7.6, 5.6, GOLD)
    # Shading & highlight
    for y in range(h):
        for x in range(w):
            if p[y][x][3] > 0:
                if y < 11:
                    p[y][x] = GOLD_HI
                elif y >= 17:
                    p[y][x] = SHADE
                elif y >= 15:
                    p[y][x] = AMBER
    # Stripes
    for sx in (11, 12, 15, 16):
        for y in range(8, 20):
            if p[y][sx][3] > 0:
                p[y][sx] = STRIPE_HI if y == 10 else STRIPE
    # Stinger on right
    for i in range(4):
        put(p, 20 + i // 2, 14 + (0 if i < 2 else 0), OUTLINE if i >= 2 else STRIPE)
    put(p, 20, 13, STRIPE)
    put(p, 20, 15, STRIPE)
    put(p, 21, 14, STEEL_SH)
    put(p, 22, 14, STEEL)
    # Cute grumpy eye + eyebrow (facing left)
    fill_ellipse(p, 8.2, 13.0, 2.0, 2.3, EYE_W)
    put(p, 7, 13, EYE_P)
    put(p, 7, 14, EYE_P)
    put(p, 7, 12, (255, 255, 255, 255))
    # Angry slanted eyebrow
    put(p, 6, 10, OUTLINE)
    put(p, 7, 10, OUTLINE)
    put(p, 8, 11, OUTLINE)
    put(p, 9, 11, OUTLINE)
    put(p, 10, 12, OUTLINE)
    # Tiny blush cheek
    put(p, 9, 16, (255, 132, 92, 220))
    # Antennae
    put(p, 7, 8, OUTLINE)
    put(p, 6, 7, OUTLINE)
    put(p, 5, 6, OUTLINE)
    put(p, 9, 8, OUTLINE)
    put(p, 8, 6, OUTLINE)
    p = auto_outline(p, OUTLINE)
    # Fluttering translucent wings drawn AFTER outline so they look airy
    wing_layer = blank(w, h)
    if frame == 0:
        fill_ellipse(wing_layer, 14.0, 6.2, 4.4, 3.0, WING_A)
        fill_ellipse(wing_layer, 16.5, 7.6, 3.0, 2.2, WING_B)
    else:
        fill_ellipse(wing_layer, 15.2, 9.6, 4.8, 2.3, WING_A)
        fill_ellipse(wing_layer, 17.2, 11.2, 3.0, 1.8, WING_B)
    wing_layer = auto_outline(wing_layer, WING_EDGE)
    for y in range(h):
        for x in range(w):
            if wing_layer[y][x][3] > 0:
                put(p, x, y, wing_layer[y][x])
    return p


def make_guard(frame):
    w, h = 28, 28
    p = blank(w, h)
    cx, cy = 14.5, 16.0
    fill_ellipse(p, cx, cy, 9.0, 6.8, GOLD)
    for y in range(h):
        for x in range(w):
            if p[y][x][3] > 0:
                if y < 12:
                    p[y][x] = GOLD_HI
                elif y >= 20:
                    p[y][x] = SHADE
                elif y >= 17:
                    p[y][x] = AMBER
    # Thick armored stripes
    for sx in (13, 14, 15, 18, 19, 20):
        for y in range(9, 23):
            if p[y][sx][3] > 0:
                p[y][sx] = STRIPE_HI if y == 11 else STRIPE
    # Crimson headband + knot tail
    for x in range(7, 16):
        for y in (10, 11):
            if p[y][x][3] > 0:
                p[y][x] = RED_HI if y == 10 else RED
    put(p, 16, 10, RED)
    put(p, 17, 9, RED)
    put(p, 18, 8, RED_SH)
    put(p, 17, 11, RED_SH)
    # Bronze helm brow plate
    for x in range(6, 13):
        put(p, x, 9, BRONZE_HI if x < 10 else BRONZE)
    # Mean eye
    fill_ellipse(p, 9.5, 15.0, 2.3, 2.4, EYE_W)
    put(p, 8, 15, RED)
    put(p, 8, 16, EYE_P)
    put(p, 9, 15, EYE_P)
    # Fierce thick brow
    for bx, by in ((7, 12), (8, 12), (9, 13), (10, 13), (11, 14)):
        put(p, bx, by, OUTLINE)
        put(p, bx, by - 1, BRONZE if bx < 10 else OUTLINE)
    # Spear-stinger on LEFT (charging forward) & back spike on RIGHT
    for i in range(6):
        put(p, 5 - i, 18, STEEL if i >= 3 else BRONZE)
        if i < 3:
            put(p, 5 - i, 17, BRONZE_HI)
    put(p, 23, 16, STRIPE)
    put(p, 24, 16, STEEL_SH)
    put(p, 25, 16, STEEL)
    put(p, 26, 16, STEEL)
    p = auto_outline(p, OUTLINE)
    wing_layer = blank(w, h)
    if frame == 0:
        fill_ellipse(wing_layer, 17.0, 7.0, 5.4, 3.6, WING_A)
        fill_ellipse(wing_layer, 20.0, 8.8, 3.6, 2.5, WING_B)
    else:
        fill_ellipse(wing_layer, 18.2, 11.2, 5.8, 2.5, WING_A)
        fill_ellipse(wing_layer, 20.5, 13.0, 3.6, 1.9, WING_B)
    wing_layer = auto_outline(wing_layer, WING_EDGE)
    for y in range(h):
        for x in range(w):
            if wing_layer[y][x][3] > 0:
                put(p, x, y, wing_layer[y][x])
    return p


def make_queen(frame):
    w, h = 48, 48
    p = blank(w, h)
    # Royal wings behind body first
    wing_layer = blank(w, h)
    if frame == 0:
        fill_ellipse(wing_layer, 30.0, 12.0, 11.0, 6.4, WING_A)
        fill_ellipse(wing_layer, 34.0, 16.5, 7.5, 4.6, WING_B)
    else:
        fill_ellipse(wing_layer, 32.0, 20.0, 11.5, 5.2, WING_A)
        fill_ellipse(wing_layer, 35.0, 24.5, 7.8, 3.6, WING_B)
    wing_layer = auto_outline(wing_layer, WING_EDGE)

    # Big regal striped abdomen & chest
    fill_ellipse(p, 24.0, 28.0, 14.5, 11.5, GOLD)
    for y in range(h):
        for x in range(w):
            if p[y][x][3] > 0:
                if y < 22:
                    p[y][x] = GOLD_HI
                elif y >= 34:
                    p[y][x] = SHADE
                elif y >= 30:
                    p[y][x] = AMBER
    for sx in range(21, 25):
        for y in range(17, 40):
            if p[y][sx][3] > 0:
                p[y][sx] = STRIPE_HI if y < 22 else STRIPE
    for sx in range(29, 34):
        for y in range(17, 40):
            if p[y][sx][3] > 0:
                p[y][sx] = STRIPE_HI if y < 22 else STRIPE

    # Royal crimson cape collar
    fill_ellipse(p, 22.0, 22.5, 6.5, 3.6, RED)
    for x in range(17, 28):
        put(p, x, 24, (255, 246, 214, 255))
        if x % 2 == 0:
            put(p, x, 25, RED_SH)

    # Golden Queen Crown with ruby + emerald jewels
    for x in range(11, 23):
        for y in range(14, 19):
            put(p, x, y, GOLD_HI if y == 14 else (GOLD if y < 17 else AMBER))
    for px in (12, 16, 17, 21):
        put(p, px, 11, GOLD_HI)
        put(p, px, 12, GOLD_HI)
        put(p, px, 13, GOLD)
    put(p, 16, 10, GOLD_HI)
    put(p, 17, 10, GOLD_HI)
    # Ruby center jewel & side gems
    put(p, 16, 15, RED_HI)
    put(p, 17, 15, RED)
    put(p, 16, 16, RED)
    put(p, 17, 16, RED_SH)
    put(p, 13, 16, (72, 232, 148, 255))
    put(p, 20, 16, (72, 232, 148, 255))

    # Fierce glowing royal eye
    fill_ellipse(p, 15.2, 25.5, 3.5, 3.6, (255, 246, 198, 255))
    fill_ellipse(p, 14.0, 26.0, 1.7, 2.0, RED)
    put(p, 13, 25, (255, 255, 255, 255))
    put(p, 14, 26, EYE_P)
    # Queen dramatic brow
    for i in range(7):
        put(p, 11 + i, 21 + i // 2, OUTLINE)
        put(p, 11 + i, 22 + i // 2, OUTLINE)

    # Honey drip under abdomen
    for dx, dy in ((20, 39), (20, 40), (20, 41), (26, 39), (26, 40), (31, 38), (31, 39)):
        put(p, dx, dy, GOLD if dy < 41 else GOLD_HI)

    # Big royal stinger on the right
    for i in range(8):
        thick = max(1, 3 - i // 3)
        for dy in range(-thick + 1, thick):
            put(p, 38 + i, 29 + dy, STEEL if i >= 4 else STRIPE)

    p = auto_outline(p, OUTLINE)
    # Composite wings behind body where body is transparent
    out = blank(w, h)
    for y in range(h):
        for x in range(w):
            if wing_layer[y][x][3] > 0:
                out[y][x] = wing_layer[y][x]
    for y in range(h):
        for x in range(w):
            if p[y][x][3] > 0:
                out[y][x] = p[y][x]
    return out


def make_stinger():
    w, h = 14, 8
    p = blank(w, h)
    for x in range(1, 13):
        half = 0 if x < 3 else (1 if x < 8 else (2 if x < 11 else 1))
        for y in range(4 - half, 4 + half):
            col = STEEL if x < 6 else (AMBER if x < 10 else STRIPE)
            if y == 4 - half and x < 8:
                col = (255, 255, 255, 255)
            put(p, x, y, col)
    return auto_outline(p, OUTLINE)


def make_honey_glob():
    w, h = 12, 12
    p = blank(w, h)
    fill_ellipse(p, 6.0, 6.2, 4.4, 4.2, GOLD)
    fill_ellipse(p, 6.0, 7.2, 3.8, 2.8, AMBER)
    put(p, 4, 4, (255, 255, 224, 255))
    put(p, 5, 4, GOLD_HI)
    put(p, 4, 5, GOLD_HI)
    return auto_outline(p, (140, 72, 8, 255))


def make_jar():
    w, h = 20, 22
    p = blank(w, h)
    # Glass jar belly
    fill_ellipse(p, 10.0, 14.0, 6.8, 6.2, GOLD)
    for y in range(9, 20):
        for x in range(3, 17):
            if p[y][x][3] > 0:
                if y < 12:
                    p[y][x] = GOLD_HI
                elif y >= 17:
                    p[y][x] = SHADE
                elif y >= 15:
                    p[y][x] = AMBER
    # Glass specular sheen
    for y in range(11, 17):
        put(p, 5, y, (255, 255, 232, 240))
    put(p, 6, 11, (255, 255, 232, 240))
    # Cute honey label
    for y in range(13, 17):
        for x in range(7, 14):
            put(p, x, y, (255, 248, 224, 255))
    put(p, 9, 14, AMBER)
    put(p, 10, 14, AMBER)
    put(p, 11, 14, AMBER)
    put(p, 10, 15, GOLD)
    # Red-white gingham cloth lid + ribbon
    for y in range(4, 9):
        for x in range(5, 15):
            chk = ((x + y) % 2 == 0)
            put(p, x, y, RED_HI if chk else (255, 248, 236, 255))
    for x in range(4, 16):
        put(p, x, 8, RED_SH if x % 2 == 0 else RED)
    # Gold neck ribbon
    for x in range(6, 14):
        put(p, x, 9, GOLD_HI)
    return auto_outline(p, OUTLINE)


def make_hex_plat():
    w, h = 88, 16
    p = blank(w, h)
    # Top honeycomb plank
    for y in range(2, 11):
        for x in range(1, w - 1):
            if y == 2 or y == 3:
                col = GOLD_HI
            elif y >= 9:
                col = SHADE
            else:
                # Hex cell pattern
                cell = ((x + (y // 3) * 4) % 8 in (0, 7)) or (y == 6)
                col = (196, 114, 14, 255) if cell else GOLD
            put(p, x, y, col)
    # Dripping golden honey icicles underneath
    for dx, ln in ((6, 3), (18, 4), (31, 2), (44, 5), (59, 3), (72, 4), (81, 2)):
        for dy in range(ln):
            put(p, dx, 11 + dy, GOLD_HI if dy == ln - 1 else AMBER)
            if dy < ln - 1:
                put(p, dx + 1, 11 + dy, GOLD)
    # Crisp dark bevel border
    for x in range(0, w):
        put(p, x, 1, OUTLINE)
        put(p, x, 11, OUTLINE)
    for y in range(1, 12):
        put(p, 0, y, OUTLINE)
        put(p, w - 1, y, OUTLINE)
    return p


def make_bg_cell():
    w, h = 64, 56
    p = blank(w, h)
    # Soft warm amber honeycomb wall tile
    base = (48, 28, 10, 255)
    rim = (92, 54, 16, 255)
    glow = (70, 42, 14, 255)
    for y in range(h):
        for x in range(w):
            p[y][x] = base
    centers = [
        (16, 14), (48, 14),
        (0, 42), (32, 42), (64, 42),
    ]
    for y in range(h):
        for x in range(w):
            best = 9999.0
            for cx, cy in centers:
                dx = abs(x - cx)
                dy = abs(y - cy)
                d = max(dy, dx * 0.866 + dy * 0.5)
                if d < best:
                    best = d
            if best >= 14.5:
                p[y][x] = rim
            elif best < 10.0:
                p[y][x] = glow
    return p


def main():
    write_png("bee_worker_0.png", 24, 24, make_worker(0))
    write_png("bee_worker_1.png", 24, 24, make_worker(1))
    write_png("bee_guard_0.png", 28, 28, make_guard(0))
    write_png("bee_guard_1.png", 28, 28, make_guard(1))
    write_png("bee_queen_0.png", 48, 48, make_queen(0))
    write_png("bee_queen_1.png", 48, 48, make_queen(1))
    write_png("bee_stinger.png", 14, 8, make_stinger())
    write_png("bee_honey_glob.png", 12, 12, make_honey_glob())
    write_png("bee_jar.png", 20, 22, make_jar())
    write_png("bee_hex_plat.png", 88, 16, make_hex_plat())
    write_png("bee_bg_cell.png", 64, 56, make_bg_cell())


if __name__ == "__main__":
    main()
