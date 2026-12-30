#!/usr/bin/env python3
"""Generate 30 panic / sweating animation sprites for all 15 Gunsaw species (32x34 RGBA):
- gunsaw_{species}_panic_0.png (shiver left, sweat droplets forming, Sawian yellow blush, tension mark)
- gunsaw_{species}_panic_1.png (shiver right + slight crouch, flying sweat droplets, stress ticks)
Stoic species (baron, shelly) get calm restrained sweat drops instead of frantic '!!' marks.
Does NOT touch any existing PNGs.
"""

import os
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPR = os.path.join(ROOT, "Projekt", "Assets", "Sprites")

ORDER = [
    "experiment", "albino", "orange", "milky", "leapy",
    "chompy", "roza", "voyager", "baron", "chik",
    "crystal", "velvet", "icke", "shelly", "dune",
]
STOIC = {"baron", "shelly"}


def _paeth(a, b, c):
    p = a + b - c
    pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
    return a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)


def read_png_rgba(path):
    data = open(path, "rb").read()
    assert data[:8] == b"\x89PNG\r\n\x1a\n", path
    pos = 8
    idat = bytearray()
    while pos < len(data):
        ln = struct.unpack(">I", data[pos:pos+4])[0]
        tp = data[pos+4:pos+8]
        cd = data[pos+8:pos+8+ln]
        pos += 12 + ln
        if tp == b"IHDR":
            w, h, bd, ct, comp, flt, intl = struct.unpack(">IIBBBBB", cd)
        elif tp == b"IDAT":
            idat.extend(cd)
    assert bd == 8 and ct == 6, (path, bd, ct)
    raw = zlib.decompress(bytes(idat))
    bpp = 4
    stride = w * bpp
    out = bytearray(h * stride)
    i = 0
    for y in range(h):
        ft = raw[i]
        i += 1
        rs = y * stride
        for x in range(stride):
            v = raw[i]
            i += 1
            a = out[rs + x - bpp] if x >= bpp else 0
            b = out[rs - stride + x] if y > 0 else 0
            c = out[rs - stride + x - bpp] if (y > 0 and x >= bpp) else 0
            if ft == 0:
                out[rs + x] = v
            elif ft == 1:
                out[rs + x] = (v + a) & 255
            elif ft == 2:
                out[rs + x] = (v + b) & 255
            elif ft == 3:
                out[rs + x] = (v + ((a + b) >> 1)) & 255
            elif ft == 4:
                out[rs + x] = (v + _paeth(a, b, c)) & 255
    return w, h, [[tuple(out[(y * w + x) * 4:(y * w + x) * 4 + 4]) for x in range(w)] for y in range(h)]


def write_png_rgba(path, grid):
    h, w = len(grid), len(grid[0])
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for x in range(w):
            raw.extend(grid[y][x])

    def chunk(ct, cd):
        return struct.pack(">I", len(cd)) + ct + cd + struct.pack(">I", zlib.crc32(ct + cd) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def clamp(v):
    return max(0, min(255, int(round(v))))


def empty(w, h):
    return [[(0, 0, 0, 0) for _ in range(w)] for _ in range(h)]


def set_px(g, x, y, col):
    h, w = len(g), len(g[0])
    if 0 <= x < w and 0 <= y < h:
        r, gg, b, a = col
        if a <= 0:
            return
        if a >= 255 or g[y][x][3] == 0:
            g[y][x] = (clamp(r), clamp(gg), clamp(b), clamp(a))
        else:
            sa = a / 255.0
            da = g[y][x][3] / 255.0
            oa = sa + da * (1.0 - sa)
            g[y][x] = (
                clamp((r * sa + g[y][x][0] * da * (1.0 - sa)) / oa),
                clamp((gg * sa + g[y][x][1] * da * (1.0 - sa)) / oa),
                clamp((b * sa + g[y][x][2] * da * (1.0 - sa)) / oa),
                clamp(oa * 255.0),
            )


def find_head_box(grid):
    h, w = len(grid), len(grid[0])
    top_y = h
    left_x, right_x = w, 0
    for y in range(h):
        for x in range(w):
            if grid[y][x][3] > 90:
                if y < top_y:
                    top_y = y
                if y <= top_y + 10:
                    left_x = min(left_x, x)
                    right_x = max(right_x, x)
    if top_y >= h:
        return 10, 22, 5
    return left_x, right_x, top_y


def add_outline(g, col):
    h, w = len(g), len(g[0])
    out = [row[:] for row in g]
    for y in range(h):
        for x in range(w):
            if g[y][x][3] > 20:
                continue
            near = False
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and g[ny][nx][3] > 110:
                    near = True
                    break
            if near:
                set_px(out, x, y, col)
    return out


def make_panic(grid, species, frame):
    h, w = len(grid), len(grid[0])
    out = empty(w, h)
    stoic = species in STOIC
    # Upper-body shiver + crouch on frame 1 (stoics barely move!)
    dx_head = 0 if stoic else (-1 if frame == 0 else 1)
    dy_head = 0 if stoic else (0 if frame == 0 else 1)
    dy_torso = 0 if (stoic or frame == 0) else 1

    for y in range(h):
        for x in range(w):
            r, gg, b, a = grid[y][x]
            if a < 10:
                continue
            nx, ny = x, y
            if y < 17:
                nx = max(0, min(w - 1, x + dx_head))
                ny = max(0, min(h - 1, y + dy_head))
            elif y < 25:
                ny = max(0, min(h - 1, y + dy_torso))
            # Slightly pale cool-nervous tint (less on stoics)
            if stoic:
                nr, ng, nb = r * 0.96, gg * 0.98, min(255, b * 1.03 + 6)
            else:
                nr, ng, nb = r * 0.94 + 8, gg * 0.96 + 10, min(255, b * 1.06 + 18)
            set_px(out, nx, ny, (nr, ng, nb, a))

    lx, rx, ty = find_head_box(out)
    cx = (lx + rx) // 2

    # Cool blue-cyan outline aura showing panic tension / cold sweat!
    out = add_outline(out, (105, 195, 255, 115 if stoic else 150))

    # Crisp anime sweat droplets flying off temples!
    drop_col = (118, 224, 255, 250)
    drop_hi = (232, 252, 255, 255)
    drop_sh = (42, 138, 214, 220)

    def draw_drop(dx, dy, big=True):
        set_px(out, dx, dy, drop_hi)
        set_px(out, dx, dy + 1, drop_col)
        if big:
            set_px(out, dx + 1, dy + 1, drop_sh)
            set_px(out, dx, dy + 2, drop_col)
            set_px(out, dx + 1, dy + 2, drop_hi)

    if stoic:
        # Just a dignified single temple sweat drop gliding down 1px on frame 1
        d1y = min(h - 4, ty + 4 + frame)
        d1x = max(2, lx - 1)
        draw_drop(d1x, d1y, big=True)
        # Calm "..." dots above head on frame 1
        if frame == 1:
            for ox in (-2, 0, 2):
                set_px(out, cx + ox, max(1, ty - 2), (218, 238, 255, 225))
    else:
        # Two crisp cyan sweat drops flying outward on frame 0 -> 1!
        off = 0 if frame == 0 else 1
        draw_drop(max(1, lx - 2 - off), max(2, ty + 3 + off), big=True)
        draw_drop(min(w - 3, rx + 1 + off), max(2, ty + 5 + off), big=(frame == 1))
        # Yellow Sawian stress blush / cheek dash (lore-accurate yellow blood blush!)
        by = min(h - 6, ty + 9)
        set_px(out, max(1, cx - 3), by, (255, 228, 72, 165))
        set_px(out, min(w - 2, cx + 3), by, (255, 228, 72, 165))
        # Pulsing exclamation / anxiety ticks in upper-right!
        mx = min(w - 3, rx + 2)
        my = max(1, ty - 2)
        mark_col = (255, 238, 86, 250) if frame == 0 else (255, 112, 128, 250)
        # Tiny "!"
        for oy in range(0, 3):
            set_px(out, mx, my + oy, mark_col)
        set_px(out, mx, my + 4, mark_col)
        if frame == 1:
            # Second frantic jitter mark + shiver lines!
            mx2 = min(w - 2, mx + 2)
            for oy in range(0, 3):
                set_px(out, mx2, my + oy, (255, 246, 168, 245))
            set_px(out, mx2, my + 4, (255, 246, 168, 245))
            # Side shiver speed lines
            for sy in (ty + 7, ty + 9):
                set_px(out, max(0, lx - 4), sy, (215, 245, 255, 195))
    return out


def main():
    count = 0
    for sid in ORDER:
        src = read_png_rgba(os.path.join(SPR, f"gunsaw_{sid}_idle.png"))[2]
        for fidx in (0, 1):
            write_png_rgba(os.path.join(SPR, f"gunsaw_{sid}_panic_{fidx}.png"), make_panic(src, sid, fidx))
            count += 1
    print(f"Generated {count} panic/sweat sprites for all {len(ORDER)} Gunsaw species!")


if __name__ == "__main__":
    main()
