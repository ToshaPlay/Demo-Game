#!/usr/bin/env python3
"""Generate Sega Genesis 16-bit Nutcracker saber slash sprite animation frames:
- gg_nut_slash_fx_0.png .. gg_nut_slash_fx_3.png (68x52 RGBA)
  Facing right; caller mirrors horizontally when nut_slash_dir < 0.
"""
import math
import struct
import zlib
from pathlib import Path

SPR = Path("Projekt/Assets/Sprites")
W, H = 72, 68

def write_png(path: Path, w: int, h: int, grid):
    def chunk(t, d):
        return struct.pack(">I4s", len(d), t) + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for x in range(w):
            r, g, b, a = grid[y][x]
            raw.extend((r, g, b, a))
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b"")
    path.write_bytes(png)

def blank():
    return [[(0, 0, 0, 0) for _ in range(W)] for _ in range(H)]

def blend(dst, col):
    sr, sg, sb, sa = col
    if sa <= 0:
        return dst
    if sa >= 255 or dst[3] == 0:
        return (sr, sg, sb, sa)
    dr, dg, db, da = dst
    af = sa / 255.0
    inv = 1.0 - af
    oa = int(min(255, sa + da * inv))
    return (
        int(sr * af + dr * inv),
        int(sg * af + dg * inv),
        int(sb * af + db * inv),
        oa,
    )

def set_px(g, x, y, col):
    ix, iy = int(round(x)), int(round(y))
    if 0 <= ix < W and 0 <= iy < H:
        g[iy][ix] = blend(g[iy][ix], col)

def star(g, cx, cy, r, col_core, col_ray):
    for d in range(-r, r + 1):
        set_px(g, cx + d, cy, col_ray if abs(d) > 1 else col_core)
        set_px(g, cx, cy + d, col_ray if abs(d) > 1 else col_core)
    for d in range(-max(1, r // 2), max(1, r // 2) + 1):
        set_px(g, cx + d, cy + d, col_ray)
        set_px(g, cx + d, cy - d, col_ray)
    set_px(g, cx, cy, col_core)

# Palette — bold Sega crimson/gold/white saber cleave with dark pixel-art edge!
OUTLINE = (24, 6, 14, 235)
DEEP_RED = (164, 16, 40, 255)
CRIMSON = (232, 34, 62, 255)
GOLD_SH = (206, 130, 18, 255)
GOLD = (255, 214, 54, 255)
GOLD_HI = (255, 244, 152, 255)
STEEL = (196, 224, 246, 255)
WHITE = (255, 255, 255, 255)
SPARK_RED = (255, 92, 110, 255)

def build_arc(frame: int):
    g = blank()
    # Center near hero shoulder so the FULL crescent sweeps boldly ahead (+x) with zero clipping!
    cx, cy = 14.0, 34.0
    # Frame configs: (a_start, a_end, rad_outer, thick_peak, alpha_scale, streaks)
    cfgs = [
        (-1.45, -0.05, 36.0, 9.5, 1.0, False),   # 0: rapid upper cleave launch!
        (-1.32,  1.05, 42.0, 16.0, 1.0, True),   # 1: HUGE full sweeping crescent!
        (-0.85,  1.32, 40.0, 12.5, 0.94, True),  # 2: blazing follow-through & tip flare!
        (-0.20,  1.38, 37.0, 7.5, 0.78, False),  # 3: dissolving crimson-gold embers!
    ]
    a0, a1, r_out, th_peak, ascale, has_streaks = cfgs[frame]

    def alpha_c(c, m=1.0):
        return (c[0], c[1], c[2], int(max(0, min(255, c[3] * m * ascale))))

    # Paint crescent pixel-by-pixel with crisp taper at tail and razor gleam at leading edge
    for y in range(H):
        for x in range(W):
            dx, dy = x - cx, y - cy
            d = math.hypot(dx, dy)
            if d < 14 or d > r_out + 5:
                continue
            ang = math.atan2(dy, dx)
            if ang < a0 or ang > a1:
                continue
            u = (ang - a0) / max(0.01, a1 - a0)  # 0 = trailing tail, 1 = leading blade tip
            # Tapered crescent profile: thin tail, wide blazing body, sharp point at tip
            taper = math.sin(min(1.0, u * 0.96) * math.pi * 0.92)
            if frame == 1:
                taper = (u ** 0.55) * (1.0 - max(0.0, u - 0.84) / 0.16 * 0.88)
            elif frame == 2:
                taper = (u ** 0.75) * (1.0 - max(0.0, u - 0.86) / 0.14 * 0.90)
            thick = max(0.0, th_peak * taper)
            r_in = r_out - thick
            if d < r_in - 1.2 or d > r_out + 1.2:
                continue
            # Distance inward from outer leading edge (0 = razor rim, 1 = inner red trail)
            rel = (r_out - d) / max(0.8, thick)
            # Crisp jagged Sega dither on inner edge!
            if frame == 3 and ((x + y) % 2 == 0) and rel > 0.35:
                continue
            if d > r_out or rel > 1.0:
                if frame in (0, 1, 2):
                    set_px(g, x, y, alpha_c(OUTLINE, 0.85))
                continue
            # Leading steel-white blade band, middle bright gold, trailing crimson-red!
            if rel < 0.22 and u > 0.25:
                col = WHITE if (u > 0.48 or frame in (0, 1)) else STEEL
            elif rel < 0.46:
                col = GOLD_HI if (u > 0.55 and frame != 3) else GOLD
            elif rel < 0.70:
                col = GOLD_SH if ((x + y) % 3 == 0) else CRIMSON
            else:
                col = DEEP_RED if (rel > 0.86 or u < 0.30) else CRIMSON
            fade_u = 1.0 if frame == 1 else min(1.0, 0.35 + u * 0.85)
            set_px(g, x, y, alpha_c(col, fade_u))

    # Diagonal inner speed lines for Sega motion impact!
    if has_streaks:
        for s_off, s_rad, s_col in ((0.18, r_out - 9, GOLD_HI), (0.36, r_out - 15, SPARK_RED), (0.52, r_out - 20, WHITE)):
            ang_s = a0 + (a1 - a0) * s_off
            ang_e = min(a1, ang_s + 0.42)
            steps = 22
            for i in range(steps):
                t = i / (steps - 1)
                a = ang_s + (ang_e - ang_s) * t
                rr = s_rad + math.sin(t * math.pi) * 2.0
                if frame == 2 and i % 3 == 0:
                    continue
                set_px(g, cx + math.cos(a) * rr, cy + math.sin(a) * rr, alpha_c(s_col, 0.9 - t * 0.25))

    # Razor glint stars & dynamic saber sparks at the tip!
    tip_a = a1 - 0.08
    tx, ty = cx + math.cos(tip_a) * (r_out - 2.0), cy + math.sin(tip_a) * (r_out - 2.0)
    if frame == 0:
        star(g, tx, ty, 5, WHITE, GOLD)
        for sx, sy, c in ((tx - 6, ty - 4, GOLD), (tx + 2, ty + 6, SPARK_RED)):
            set_px(g, sx, sy, c); set_px(g, sx + 1, sy, GOLD_HI)
    elif frame == 1:
        star(g, tx, ty, 7, WHITE, GOLD_HI)
        star(g, cx + math.cos(a0 + 0.95) * (r_out - 1.5), cy + math.sin(a0 + 0.95) * (r_out - 1.5), 4, WHITE, CRIMSON)
        for dx, dy, c in ((-12, -14, GOLD_HI), (5, -8, WHITE), (7, 4, SPARK_RED), (-5, 10, GOLD), (-16, 2, WHITE)):
            set_px(g, tx + dx, ty + dy, c)
            set_px(g, tx + dx + 1, ty + dy, c)
    elif frame == 2:
        star(g, tx, ty, 5, WHITE, GOLD)
        for dx, dy, c in ((-14, -12, SPARK_RED), (-6, -18, GOLD), (3, -5, GOLD_HI), (-10, 6, WHITE), (4, 5, CRIMSON), (-22, -4, GOLD_SH)):
            set_px(g, tx + dx, ty + dy, c)
    else:
        for sx, sy, c in ((tx - 4, ty - 6, GOLD), (tx - 12, ty - 14, SPARK_RED), (tx - 20, ty - 2, CRIMSON), (tx + 2, ty - 2, GOLD_HI), (tx - 8, ty + 3, DEEP_RED)):
            set_px(g, sx, sy, c)
            set_px(g, sx + 1, sy, c)
    return g

def main():
    SPR.mkdir(parents=True, exist_ok=True)
    for f in range(4):
        p = SPR / f"gg_nut_slash_fx_{f}.png"
        write_png(p, W, H, build_arc(f))
        print(f"wrote {p.name} ({W}x{H} RGBA)")

if __name__ == "__main__":
    main()
