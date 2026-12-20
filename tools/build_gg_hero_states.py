#!/usr/bin/env python3
"""Generate 26 special Gunsaw Gauntlet hero state sprites (32x34 RGBA) from base gg_hero_*.png:
- low_*     (8): wounded/panting stance, move, jump, fall when HP < 10
- ls_*     (10): Holy Orange empowered golden Super-form + 2 aura frames during Last Stand
- ls_low_*  (8): fierce cracked ember-gold/crimson form when Last Stand AND HP < 10
Does NOT touch any gk_scene_*.png or existing gg_hero_*.png files.
"""

import math
import os
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPR = os.path.join(ROOT, "Projekt", "Assets", "Sprites")

STATE_BASES = [
    "idle_0", "idle_1",
    "run_0", "run_1", "run_2", "run_3",
    "jump_0", "fall_0",
]


def _paeth(a, b, c):
    p = a + b - c
    pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
    return a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)


def read_png_rgba(path):
    with open(path, "rb") as f:
        data = f.read()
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
    h = len(grid)
    w = len(grid[0])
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


def is_blue_fur(r, g, b):
    return b > r + 18 and b >= g - 10


def is_scarf_red(r, g, b, y):
    return r > b + 30 and r > g + 15 and y < 22


def is_shoe_red(r, g, b, y):
    return r > b + 30 and r > g + 15 and y >= 22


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


def make_low(grid, key):
    h, w = len(grid), len(grid[0])
    out = empty(w, h)
    # Heavy breathing / limping slump!
    bob = 1 if key in ("idle_1", "run_1", "run_3") else 0
    slump_head_dx = 1 if key.startswith("idle") else 0
    for y in range(h):
        for x in range(w):
            r, gg, b, a = grid[y][x]
            if a < 10:
                continue
            nx, ny = x, y
            if y < 15:
                # Upper body & head droop forward and slightly down
                ny = min(h - 1, y + 1 + bob)
                nx = min(w - 1, x + slump_head_dx)
            elif y < 22 and bob:
                ny = min(h - 1, y + 1)

            if is_blue_fur(r, gg, b):
                # Tired dusty slate-blue desaturated palette
                lum = 0.299 * r + 0.587 * gg + 0.114 * b
                nr = lum * 0.68 + 18
                ng = lum * 0.72 + 22
                nb = lum * 0.90 + 28
                # Subtle dark scuff/battle bruise
                if (x + y) % 9 == 0 and y < 24:
                    nr *= 0.74; ng *= 0.70; nb *= 0.78
                set_px(out, nx, ny, (nr, ng, nb, a))
            elif is_scarf_red(r, gg, b, y):
                # Worn dark maroon scarf, frayed end drops down
                if x < 6 and (x + y) % 2 == 0:
                    continue
                set_px(out, nx, min(h - 1, ny + (1 if x < 11 else 0)), (r * 0.72 + 18, gg * 0.42, b * 0.42, a))
            elif is_shoe_red(r, gg, b, y):
                set_px(out, nx, ny, (r * 0.78, gg * 0.68, b * 0.72, a))
            elif r > 220 and gg > 220 and b > 220 and y < 14:
                # Slightly dimmer tired eyes
                set_px(out, nx, ny, (225, 210, 210, a))
            else:
                set_px(out, nx, ny, (r * 0.86, gg * 0.84, b * 0.86, a))

    # Add squinting brow / subtle sweat or crimson pain droplet!
    if key in ("idle_0", "idle_1", "run_0", "run_2"):
        # Little cyan sweat / tension drop or red scuff near head/chest
        dy = 1 if key == "idle_1" else 0
        set_px(out, 22, 8 + dy, (255, 70, 92, 235))
        set_px(out, 23, 9 + dy, (255, 130, 145, 200))
    if key in ("jump_0", "fall_0"):
        set_px(out, 8, 12, (255, 86, 102, 220))
        set_px(out, 7, 14, (210, 50, 74, 180))
    return add_outline(out, (120, 20, 38, 115))


def make_last_stand(grid, key, phase_idx=0):
    h, w = len(grid), len(grid[0])
    out = empty(w, h)
    # Heroic floating lift!
    lift = -1 if key in ("idle_1", "jump_0", "run_1", "run_3") else 0
    for y in range(h):
        for x in range(w):
            r, gg, b, a = grid[y][x]
            if a < 10:
                continue
            ny = max(0, y + lift)
            lum = 0.299 * r + 0.587 * gg + 0.114 * b
            if is_blue_fur(r, gg, b):
                # Radiant Holy Orange / Super-Golden transformation!
                if lum > 115:
                    col = (255, 246, 178, a)
                elif lum > 72:
                    col = (255, 204, 48, a)
                elif lum > 42:
                    col = (242, 132, 24, a)
                else:
                    col = (145, 62, 14, a)
                set_px(out, x, ny, col)
            elif is_scarf_red(r, gg, b, y):
                # Blazing white-gold to orange fiery energy scarf, whipping higher!
                wy = max(0, ny - (1 if x < 12 else 0))
                if lum > 105:
                    set_px(out, x, wy, (255, 255, 222, a))
                else:
                    set_px(out, x, wy, (255, 168, 36, a))
            elif is_shoe_red(r, gg, b, y):
                # Golden-amber empowered boots
                set_px(out, x, ny, (min(255, r * 1.08), min(255, gg * 1.45 + 60), min(255, b * 0.55), a))
            elif r > 220 and gg > 220 and b > 220 and y < 14:
                # Glowing pure cyan-white ascended eyes
                set_px(out, x, ny, (215, 255, 255, a))
            else:
                set_px(out, x, ny, (min(255, r * 1.08 + 18), min(255, gg * 1.05 + 14), min(255, b * 0.85), a))

    # Whipping fiery scarf extension trail on run/jump/idle
    trail_y = (13 if key == "idle_0" else 11) + lift
    for tx, ty_off, tc in (
        (3, 0, (255, 248, 170, 235)),
        (2, -1, (255, 184, 42, 220)),
        (1, -1 if phase_idx == 0 else -2, (255, 118, 22, 195)),
    ):
        set_px(out, tx, max(0, trail_y + ty_off), tc)

    # Floating radiant golden halo arc above head!
    hy = max(1, 2 + lift)
    for hx in range(13, 21):
        hc = (255, 252, 200, 245) if 15 <= hx <= 18 else (255, 198, 42, 230)
        set_px(out, hx, hy, hc)
    set_px(out, 12, hy + 1, (255, 168, 30, 170))
    set_px(out, 21, hy + 1, (255, 168, 30, 170))

    # Rising golden sparks
    sparks = [(25, 11 + lift), (7, 19), (26, 22)] if key in ("idle_0", "run_0", "run_2") else [(26, 8), (6, 15), (24, 24)]
    for sx, sy in sparks:
        set_px(out, sx, sy, (255, 252, 188, 240))
    return add_outline(out, (255, 220, 96, 155))


def make_ls_aura(base_idle, base_victory, frame):
    """Dedicated Last Stand resurrection cutscene frames (0: kneeling charge, 1: blazing burst)."""
    src = base_idle if frame == 0 else base_victory
    h, w = len(src), len(src[0])
    out = empty(w, h)
    golden = make_last_stand(src, "idle_1" if frame == 1 else "idle_0", frame)
    # Copy golden hero
    for y in range(h):
        for x in range(w):
            if golden[y][x][3] > 0:
                out[y][x] = golden[y][x]
    # Add dramatic vertical aura flare & diamond rays!
    cx, cy = 16, 17
    if frame == 0:
        for i in range(14):
            ang = (i / 14.0) * math.tau
            rx = int(round(cx + math.cos(ang) * 11))
            ry = int(round(cy + math.sin(ang) * 12))
            set_px(out, rx, ry, (255, 232, 92, 185))
    else:
        for d in range(1, 15):
            if d > 5:
                set_px(out, cx + d, cy, (255, 250, 185, clamp(235 - d * 12)))
                set_px(out, cx - d, cy, (255, 250, 185, clamp(235 - d * 12)))
                set_px(out, cx, max(0, cy - d), (255, 255, 220, clamp(245 - d * 10)))
                set_px(out, cx, min(h - 1, cy + d), (255, 210, 80, clamp(220 - d * 12)))
        for sx, sy in ((4, 6), (27, 5), (5, 25), (27, 26), (16, 0), (10, 4), (22, 4)):
            set_px(out, sx, sy, (255, 255, 220, 245))
    return out


def make_ls_low(grid, key):
    """Last Stand active AND HP < 10 — cracked flickering ember-gold & blood-crimson survivor!"""
    h, w = len(grid), len(grid[0])
    out = empty(w, h)
    bob = 1 if key in ("idle_1", "run_1", "run_3") else 0
    slump_dx = 1 if key.startswith("idle") else 0
    for y in range(h):
        for x in range(w):
            r, gg, b, a = grid[y][x]
            if a < 10:
                continue
            nx, ny = x, y
            if y < 15:
                ny = min(h - 1, y + 1 + bob)
                nx = min(w - 1, x + slump_dx)
            elif y < 22 and bob:
                ny = min(h - 1, y + 1)

            lum = 0.299 * r + 0.587 * gg + 0.114 * b
            if is_blue_fur(r, gg, b):
                # Alternating scorched gold & fiery crimson ember tones!
                if (x * 3 + y) % 7 == 0 and y < 22:
                    col = (232, 48, 56, a)  # crimson crack/ember
                elif lum > 110:
                    col = (255, 214, 92, a)
                elif lum > 68:
                    col = (235, 118, 22, a)
                elif lum > 38:
                    col = (148, 42, 18, a)
                else:
                    col = (84, 18, 16, a)
                set_px(out, nx, ny, col)
            elif is_scarf_red(r, gg, b, y):
                # Torn magma-gold/blood-red scarf
                if x < 5 and (x + y) % 2 == 0:
                    continue
                scol = (255, 206, 62, a) if (x + y) % 3 == 0 else (218, 34, 48, a)
                set_px(out, nx, min(h - 1, ny + (1 if x < 10 else 0)), scol)
            elif is_shoe_red(r, gg, b, y):
                set_px(out, nx, ny, (min(255, r * 1.05), gg * 0.65 + 24, 24, a))
            elif r > 220 and gg > 220 and b > 220 and y < 14:
                # One eye blazing gold, flicker crimson!
                ec = (255, 58, 72, a) if y > 9 else (255, 242, 140, a)
                set_px(out, nx, ny, ec)
            else:
                set_px(out, nx, ny, (r * 0.92, gg * 0.80, b * 0.72, a))

    # Cracked / tilted broken halo above head!
    hy = min(h - 1, 3 + bob)
    for hx in (13, 14, 18, 19, 20):
        hc = (255, 220, 88, 235) if hx in (14, 19) else (255, 68, 72, 220)
        set_px(out, hx, hy + (1 if hx >= 18 else 0), hc)
    # Jagged crimson-gold embers shooting off!
    for sx, sy, sc in (
        (6, 12 + bob, (255, 76, 68, 240)),
        (25, 10 + bob, (255, 212, 72, 240)),
        (4, 17, (255, 146, 36, 220)),
        (26, 21, (255, 56, 72, 225)),
    ):
        set_px(out, sx, sy, sc)
    return add_outline(out, (238, 72, 46, 145))


def main():
    bases = {k: read_png_rgba(os.path.join(SPR, f"gg_hero_{k}.png"))[2] for k in STATE_BASES}
    vic0 = read_png_rgba(os.path.join(SPR, "gg_hero_victory_0.png"))[2]
    written = 0
    for idx, k in enumerate(STATE_BASES):
        write_png_rgba(os.path.join(SPR, f"gg_hero_low_{k}.png"), make_low(bases[k], k))
        write_png_rgba(os.path.join(SPR, f"gg_hero_ls_{k}.png"), make_last_stand(bases[k], k, idx))
        write_png_rgba(os.path.join(SPR, f"gg_hero_ls_low_{k}.png"), make_ls_low(bases[k], k))
        written += 3
    write_png_rgba(os.path.join(SPR, "gg_hero_ls_aura_0.png"), make_ls_aura(bases["idle_0"], vic0, 0))
    write_png_rgba(os.path.join(SPR, "gg_hero_ls_aura_1.png"), make_ls_aura(bases["idle_0"], vic0, 1))
    written += 2
    print(f"Generated {written} special GG hero state sprites cleanly!")


if __name__ == "__main__":
    main()
