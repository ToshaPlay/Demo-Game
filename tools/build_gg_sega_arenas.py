#!/usr/bin/env python3
"""Generate crisp 16-bit Sega Genesis / Mega Drive pixel-art arena sprites for ALL 4 Gunsaw Rift arenas.

Zero external dependencies (stdlib struct + zlib only).
Uses authentic Genesis 4x4 Bayer ordered dithering, bold dark outlines, beveled stone/steel
edges, Sonic-style checkered floors, and rich limited color ramps.

Writes:
  1. Classic Rift (overwritten in-place with sharper Genesis pixel art):
     gg_bg_far.png (320x110), gg_bg_mid.png (320x140), gg_bg_near.png (320x170),
     gg_tile_floor_top.png (64x64), gg_tile_floor.png (64x64),
     gg_tile_plat_top.png (32x16), gg_tile_plat.png (32x16), gg_tile_rail.png (32x4)
  2. Christmas / New Year Arena (xmas):
     gg_xmas_bg_far.png (320x130), gg_xmas_bg_mid.png (320x130),
     gg_xmas_floor.png (64x64), gg_xmas_plat.png (32x14),
     gg_xmas_tree.png (96x140), gg_xmas_pillar.png (24x64)
  3. EXE Eyeball-Flower Void Arena (exe):
     gg_exe_bg_far.png (320x130), gg_exe_bg_mid.png (320x130),
     gg_exe_floor.png (64x64), gg_exe_plat.png (32x14),
     gg_exe_flower_head.png (28x28), gg_exe_flower_closed.png (28x28)
  4. Backrooms Level 0 Arena (backrooms):
     gg_br_wall.png (64x64), gg_br_ceiling.png (64x36), gg_br_ceiling_off.png (64x36),
     gg_br_floor.png (64x64), gg_br_plat.png (32x14), gg_br_door.png (48x96)
"""
import math
import random
import struct
import zlib
from pathlib import Path

OUT = Path("Projekt/Assets/Sprites")

# Authentic 4x4 Bayer ordered dithering matrix (0..15)
BAYER4 = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]


class Canvas:
    def __init__(self, w: int, h: int, bg=(0, 0, 0, 0)):
        self.w = w
        self.h = h
        self.buf = bytearray(bytes(bg) * (w * h))

    def px(self, x: int, y: int, col) -> None:
        x = int(x)
        y = int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            a = col[3]
            if a == 0:
                return
            i = (y * self.w + x) * 4
            if a == 255:
                self.buf[i:i + 4] = bytes(col)
            else:
                inv = 255 - a
                self.buf[i] = (col[0] * a + self.buf[i] * inv) // 255
                self.buf[i + 1] = (col[1] * a + self.buf[i + 1] * inv) // 255
                self.buf[i + 2] = (col[2] * a + self.buf[i + 2] * inv) // 255
                self.buf[i + 3] = min(255, a + self.buf[i + 3] * inv // 255)

    def rect(self, x0: int, y0: int, w: int, h: int, col) -> None:
        for y in range(int(y0), int(y0 + h)):
            for x in range(int(x0), int(x0 + w)):
                self.px(x, y, col)

    def dither_grad_v(self, y0: int, y1: int, ramp: list[tuple[int, int, int, int]]) -> None:
        span = max(1, y1 - y0)
        n = len(ramp) - 1
        for y in range(max(0, y0), min(self.h, y1)):
            t = (y - y0) / span * n
            i0 = min(n - 1, int(t))
            frac = t - i0
            c0 = ramp[i0]
            c1 = ramp[i0 + 1]
            for x in range(self.w):
                thr = (BAYER4[y & 3][x & 3] + 0.5) / 16.0
                self.px(x, y, c1 if frac > thr else c0)

    def circle(self, cx: int, cy: int, r: float, col) -> None:
        ri = int(math.ceil(r))
        r2 = r * r
        for y in range(cy - ri, cy + ri + 1):
            for x in range(cx - ri, cx + ri + 1):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r2:
                    self.px(x, y, col)

    def tri(self, x0, y0, x1, y1, x2, y2, col) -> None:
        minx, maxx = int(min(x0, x1, x2)), int(max(x0, x1, x2))
        miny, maxy = int(min(y0, y1, y2)), int(max(y0, y1, y2))

        def edge(ax, ay, bx, by, px, py):
            return (px - ax) * (by - ay) - (py - ay) * (bx - ax)

        area = edge(x0, y0, x1, y1, x2, y2)
        if area == 0:
            return
        sgn = 1 if area > 0 else -1
        for y in range(miny, maxy + 1):
            for x in range(minx, maxx + 1):
                e0 = edge(x0, y0, x1, y1, x, y) * sgn
                e1 = edge(x1, y1, x2, y2, x, y) * sgn
                e2 = edge(x2, y2, x0, y0, x, y) * sgn
                if e0 >= 0 and e1 >= 0 and e2 >= 0:
                    self.px(x, y, col)

    def line(self, x0, y0, x1, y1, col, thick=1) -> None:
        dx = abs(x1 - x0)
        dy = abs(y1 - y0)
        steps = int(max(dx, dy, 1))
        for s in range(steps + 1):
            u = s / steps
            x = int(round(x0 + (x1 - x0) * u))
            y = int(round(y0 + (y1 - y0) * u))
            if thick <= 1:
                self.px(x, y, col)
            else:
                self.rect(x - thick // 2, y - thick // 2, thick, thick, col)

    def save(self, name: str) -> None:
        def chunk(ctype: bytes, data: bytes) -> bytes:
            return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", zlib.crc32(ctype + data) & 0xFFFFFFFF)

        raw = bytearray()
        stride = self.w * 4
        for y in range(self.h):
            raw.append(0)
            raw.extend(self.buf[y * stride:(y + 1) * stride])
        ihdr = struct.pack(">IIBBBBB", self.w, self.h, 8, 6, 0, 0, 0)
        png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
        (OUT / f"{name}.png").write_bytes(png)
        print(f"wrote {OUT / name}.png ({self.w}x{self.h})")


# ========================= 1. CLASSIC RIFT (SEGA GENESIS) =========================

def build_rift() -> None:
    rng = random.Random(1994)
    # Far skyline: jagged amethyst crystal mountains + dithered neon horizon glow
    c = Canvas(320, 110)
    c.dither_grad_v(42, 110, [(20, 8, 42, 0), (52, 16, 86, 110), (112, 22, 118, 195), (176, 38, 134, 240)])
    # Twinkling stars
    for _ in range(36):
        sx, sy = rng.randrange(320), rng.randrange(48)
        sc = (255, 228, 255, 255) if rng.random() < 0.3 else (152, 224, 255, 220)
        c.px(sx, sy, sc)
        if rng.random() < 0.2:
            c.px(sx + 1, sy, sc); c.px(sx - 1, sy, sc); c.px(sx, sy + 1, sc); c.px(sx, sy - 1, sc)
    # Distant jagged crystal peaks (seam-wrapped)
    peaks = [(0, 44), (36, 76), (68, 24), (104, 62), (144, 18), (186, 66), (222, 28), (262, 58), (296, 34), (320, 44)]
    for x in range(320):
        for i in range(len(peaks) - 1):
            x0, y0 = peaks[i]
            x1, y1 = peaks[i + 1]
            if x0 <= x <= x1:
                u = (x - x0) / max(1, x1 - x0)
                top = int(y0 + (y1 - y0) * u)
                c.px(x, top, (255, 92, 186, 255))
                c.px(x, top + 1, (168, 48, 162, 255))
                for y in range(top + 2, 110):
                    # Crisp vertical Genesis facet shading
                    if ((x // 2) % 2 == 0) and y < top + 18:
                        c.px(x, y, (68, 24, 98, 255))
                    elif (BAYER4[y & 3][x & 3] < 6):
                        c.px(x, y, (38, 12, 62, 255))
                    else:
                        c.px(x, y, (24, 8, 44, 255))
                break
    c.save("gg_bg_far")

    # Mid layer: beveled Sega obsidian cityscape / rift towers + neon slit windows
    c = Canvas(320, 140)
    blds = [
        (0, 42, 46), (48, 72, 34), (84, 24, 54), (142, 60, 40),
        (186, 36, 48), (238, 66, 36), (278, 30, 42),
    ]
    for bx, by, bw in blds:
        c.rect(bx, by, bw, 140 - by, (20, 12, 38, 255))
        c.rect(bx, by, bw, 2, (118, 62, 182, 255))           # top bevel
        c.rect(bx, by, 2, 140 - by, (78, 38, 134, 255))      # left highlight
        c.rect(bx + bw - 2, by, 2, 140 - by, (10, 4, 22, 255)) # right shadow
        # Beveled horizontal string courses
        for sy in range(by + 18, 136, 22):
            c.rect(bx + 2, sy, bw - 4, 2, (52, 28, 92, 255))
            c.rect(bx + 2, sy + 2, bw - 4, 1, (10, 6, 22, 255))
        # Glowing cyan/magenta windows
        for wy in range(by + 8, 130, 12):
            for wx in range(bx + 6, bx + bw - 8, 9):
                if rng.random() < 0.72:
                    wc = (68, 232, 255, 255) if rng.random() < 0.48 else (255, 74, 158, 255)
                    c.rect(wx, wy, 4, 5, wc)
                    c.rect(wx + 1, wy + 1, 2, 2, (255, 248, 255, 255))
    # Floating crystal diamond shards in mid-air
    for dx, dy in [(64, 42), (162, 26), (256, 38)]:
        c.tri(dx, dy - 10, dx - 6, dy, dx + 6, dy, (255, 102, 188, 255))
        c.tri(dx, dy + 10, dx - 6, dy, dx + 6, dy, (132, 32, 118, 255))
        c.px(dx - 1, dy - 3, (255, 248, 255, 255))
    c.save("gg_bg_mid")

    # Near layer: cyber trusses, steel girders, hazard pipes & silhouette arches
    c = Canvas(320, 170)
    for gx in [16, 118, 224]:
        c.rect(gx, 28, 22, 142, (16, 10, 28, 255))
        c.rect(gx + 2, 28, 3, 142, (82, 52, 128, 255))
        c.rect(gx + 17, 28, 3, 142, (8, 4, 16, 255))
        # Diagonal truss X-bracing
        for ty in range(34, 160, 22):
            c.line(gx + 4, ty, gx + 17, ty + 18, (64, 34, 108, 255), 2)
            c.line(gx + 17, ty, gx + 4, ty + 18, (46, 24, 82, 255), 2)
            c.rect(gx, ty + 18, 22, 2, (124, 52, 152, 255))
        # Glowing Genesis hazard beacon
        c.rect(gx + 6, 42, 10, 4, (255, 62, 126, 255))
        c.rect(gx + 8, 43, 6, 2, (255, 240, 255, 255))
    # Overhead catwalk beam with glowing cyan rim
    c.rect(0, 74, 320, 10, (18, 12, 34, 255))
    c.rect(0, 74, 320, 2, (74, 224, 255, 255))
    c.rect(0, 82, 320, 2, (238, 52, 132, 255))
    for rx in range(0, 320, 16):
        c.rect(rx + 6, 77, 4, 4, (58, 38, 92, 255))
        c.px(rx + 7, 78, (148, 112, 212, 255))
    c.save("gg_bg_near")

    # Floor tile (64x64): Iconic Sonic-style purple/obsidian checkered metallic deck + neon seam!
    f = Canvas(64, 64, (22, 12, 38, 255))
    # Neon top lip (4px high)
    f.rect(0, 0, 64, 2, (255, 92, 178, 255))
    f.rect(0, 2, 64, 2, (82, 232, 255, 255))
    # Checkered diamond/square metallic deck (16x16 checks)
    for ty in range(4, 64, 16):
        for tx in range(0, 64, 16):
            light = ((tx // 16) + (ty // 16)) % 2 == 0
            base = (68, 38, 108, 255) if light else (32, 18, 58, 255)
            hi = (122, 76, 178, 255) if light else (58, 34, 96, 255)
            sh = (28, 14, 52, 255) if light else (14, 8, 28, 255)
            f.rect(tx, ty, 16, 16, base)
            f.rect(tx, ty, 16, 2, hi)
            f.rect(tx, ty, 2, 16, hi)
            f.rect(tx, ty + 14, 16, 2, sh)
            f.rect(tx + 14, ty, 2, 16, sh)
            # Corner rivets
            for rx, ry in [(tx + 3, ty + 3), (tx + 11, ty + 3), (tx + 3, ty + 11), (tx + 11, ty + 11)]:
                f.px(rx, ry, (182, 148, 232, 255))
                f.px(rx + 1, ry + 1, (16, 8, 28, 255))
    f.save("gg_tile_floor_top")
    f.save("gg_tile_floor")

    # Platform tile (32x16): Heavy riveted Genesis girder with neon magenta-cyan edge
    p = Canvas(32, 16, (20, 12, 34, 255))
    p.rect(0, 0, 32, 2, (112, 240, 255, 255))
    p.rect(0, 2, 32, 1, (255, 255, 255, 255))
    p.rect(0, 3, 32, 8, (64, 42, 108, 255))
    for rx in range(0, 32, 8):
        p.rect(rx, 3, 2, 8, (114, 82, 172, 255))
        p.rect(rx + 6, 3, 2, 8, (28, 16, 52, 255))
        p.px(rx + 3, 5, (255, 198, 92, 255))
        p.px(rx + 4, 5, (255, 198, 92, 255))
    p.rect(0, 11, 32, 3, (232, 44, 128, 255))
    p.rect(0, 14, 32, 2, (18, 6, 32, 255))
    p.save("gg_tile_plat_top")
    f2 = Canvas(32, 16)
    f2.buf[:] = p.buf
    f2.save("gg_tile_plat")

    # Rail trim (32x4)
    r = Canvas(32, 4)
    r.rect(0, 0, 32, 1, (255, 255, 255, 255))
    r.rect(0, 1, 32, 2, (74, 232, 255, 255))
    r.rect(0, 3, 32, 1, (28, 92, 168, 255))
    for x in range(0, 32, 8):
        r.rect(x + 2, 1, 2, 2, (255, 106, 196, 255))
    r.save("gg_tile_rail")


# ========================= 2. CHRISTMAS / NEW YEAR (SEGA GENESIS) =========================

def build_xmas() -> None:
    rng = random.Random(2026)
    # Far: Ice Cap twilight blue sky + emerald/cyan/pink aurora + jagged snow peaks
    c = Canvas(320, 130)
    c.dither_grad_v(0, 130, [
        (8, 14, 46, 255),
        (16, 32, 82, 255),
        (28, 56, 124, 255),
        (48, 86, 164, 255),
    ])
    # Pixel aurora ribbons
    for x in range(320):
        ay1 = int(28 + math.sin(x * 0.039) * 10)
        ay2 = int(42 + math.sin(x * 0.039 + 1.4) * 8)
        for dy in range(14):
            if BAYER4[(ay1 + dy) & 3][x & 3] < (14 - dy):
                c.px(x, ay1 + dy, (56, 246, 178, 170))
        for dy in range(12):
            if BAYER4[(ay2 + dy) & 3][x & 3] < (12 - dy):
                c.px(x, ay2 + dy, (108, 206, 255, 145))
    # Crescent moon + crisp stars
    c.circle(256, 28, 14, (255, 246, 198, 255))
    c.circle(262, 25, 12, (12, 22, 62, 255))
    for _ in range(44):
        sx, sy = rng.randrange(320), rng.randrange(64)
        c.px(sx, sy, (240, 250, 255, 255))
    # Snow-capped Sonic mountain range (seamless loop!)
    mpeaks = [(0, 82), (40, 48), (82, 86), (128, 36), (176, 82), (222, 44), (268, 86), (296, 56), (320, 82)]
    for x in range(320):
        for i in range(len(mpeaks) - 1):
            x0, y0 = mpeaks[i]
            x1, y1 = mpeaks[i + 1]
            if x0 <= x <= x1:
                u = (x - x0) / max(1, x1 - x0)
                top = int(y0 + (y1 - y0) * u)
                c.px(x, top, (248, 252, 255, 255))
                for y in range(top + 1, 130):
                    if y < top + 16:
                        c.px(x, y, (226, 242, 255, 255) if x < (x0 + x1) // 2 else (142, 184, 232, 255))
                    else:
                        c.px(x, y, (58, 92, 152, 255) if x < (x0 + x1) // 2 else (30, 52, 102, 255))
                break
    c.save("gg_xmas_bg_far")

    # Mid: Snowy pixel pine forest & cozy timber cabins with glowing golden windows
    c = Canvas(320, 130)
    # Rounded snowy hills
    for x in range(320):
        hy = int(92 + math.sin(x * 0.039) * 14 + math.cos(x * 0.078) * 6)
        c.px(x, hy, (245, 252, 255, 255))
        c.px(x, hy + 1, (194, 224, 252, 255))
        for y in range(hy + 2, 130):
            c.px(x, y, (44, 78, 132, 255) if BAYER4[y & 3][x & 3] < 8 else (32, 58, 104, 255))
    # Layered 16-bit pine trees
    for px0, h0 in [(22, 58), (58, 44), (98, 66), (168, 52), (208, 70), (262, 48), (298, 60)]:
        by = 112
        c.rect(px0 - 3, by - 8, 6, 14, (78, 42, 24, 255))
        for t_i in range(3):
            tw = 16 - t_i * 4
            ty = by - 8 - t_i * (h0 // 3)
            c.tri(px0 - tw, ty, px0 + tw, ty, px0, ty - h0 // 2, (16, 76, 52, 255))
            c.tri(px0 - tw + 2, ty - 2, px0, ty - 2, px0, ty - h0 // 2 + 2, (34, 128, 82, 255))
            # Crisp snow cap pixels
            c.line(px0 - tw + 2, ty - 1, px0 + tw - 2, ty - 1, (238, 248, 255, 255), 2)
            # Pixel ornaments
            c.px(px0 - tw // 2, ty - 4, (255, 62, 74, 255))
            c.px(px0 + tw // 2 - 1, ty - 6, (255, 224, 62, 255))
    # Cozy snow-roofed cottage
    c.rect(128, 92, 28, 22, (82, 44, 28, 255))
    c.rect(128, 92, 28, 2, (132, 74, 46, 255))
    c.tri(123, 92, 161, 92, 142, 76, (186, 36, 48, 255))
    c.line(123, 92, 142, 76, (242, 250, 255, 255), 3)
    c.line(161, 92, 142, 76, (206, 232, 255, 255), 3)
    c.rect(134, 98, 7, 7, (255, 224, 82, 255))
    c.rect(145, 98, 6, 14, (54, 28, 16, 255))
    c.save("gg_xmas_bg_mid")

    # Floor tile (64x64): Sonic Ice-Cap emerald/sapphire/white checkered frosted brick + thick snow lip!
    f = Canvas(64, 64, (28, 52, 98, 255))
    # Fluffy sculpted snow top (12px)
    for x in range(64):
        sh = 9 + int(2.2 * math.sin(x * 0.25))
        f.px(x, 0, (255, 255, 255, 255))
        for y in range(1, sh):
            f.px(x, y, (242, 250, 255, 255) if y < sh - 2 else (164, 214, 252, 255))
        f.px(x, sh, (86, 146, 214, 255))
    # Checkered Genesis frosted ice-brick
    for ty in range(12, 64, 16):
        for tx in range(0, 64, 16):
            lt = ((tx // 16) + (ty // 16)) % 2 == 0
            f.rect(tx, ty, 16, 16, (44, 108, 152, 255) if lt else (24, 62, 114, 255))
            f.rect(tx, ty, 16, 2, (118, 206, 242, 255) if lt else (64, 132, 188, 255))
            f.rect(tx, ty + 14, 16, 2, (16, 36, 72, 255))
            f.rect(tx + 14, ty, 2, 16, (16, 36, 72, 255))
            f.px(tx + 3, ty + 4, (214, 244, 255, 255))
    f.save("gg_xmas_floor")

    # Platform (32x14): Beveled cedar plank + sculpted snow cap + cyan icicles
    p = Canvas(32, 14)
    p.rect(0, 4, 32, 7, (116, 68, 36, 255))
    p.rect(0, 4, 32, 2, (168, 106, 56, 255))
    p.rect(0, 9, 32, 2, (66, 36, 18, 255))
    for x in range(0, 32, 8):
        p.rect(x + 7, 4, 1, 7, (58, 30, 14, 255))
        p.px(x + 2, 6, (255, 214, 106, 255))
    for x in range(32):
        p.rect(x, 0, 1, 4, (248, 253, 255, 255))
        p.px(x, 3, (176, 224, 252, 255))
    # Icicles underneath
    for ix in [3, 11, 19, 27]:
        p.rect(ix, 11, 3, 2, (152, 234, 255, 255))
        p.px(ix + 1, 13, (236, 252, 255, 255))
    p.save("gg_xmas_plat")

    # Giant Centerpiece Christmas Tree (96x140)
    t = Canvas(96, 140)
    cx = 48
    t.rect(cx - 8, 114, 16, 26, (98, 54, 28, 255))
    t.rect(cx - 6, 114, 4, 26, (148, 86, 44, 255))
    t.rect(cx + 4, 114, 4, 26, (56, 28, 14, 255))
    for tier in range(4):
        tw = 42 - tier * 7
        ty = 118 - tier * 24
        t.tri(cx - tw, ty, cx + tw, ty, cx, ty - 38, (14, 72, 42, 255))
        t.tri(cx - tw + 4, ty - 3, cx, ty - 3, cx, ty - 35, (28, 128, 72, 255))
        t.tri(cx - tw + 8, ty - 6, cx - 2, ty - 6, cx, ty - 28, (54, 178, 98, 255))
        # Organic scalloped snow tufts along branch tips
        for sx in range(cx - tw, cx + tw - 2, 4):
            sh_b = 3 + ((sx * 3 + tier) % 3)
            t.rect(sx, ty - 2, 4, sh_b, (238, 250, 255, 255))
            t.px(sx + 1, ty + sh_b - 2, (168, 214, 252, 255))
        # Garland & pixel ornaments
        for bx in range(cx - tw + 8, cx + tw - 8, 10):
            bc = [(255, 58, 72, 255), (255, 224, 52, 255), (72, 232, 255, 255), (255, 118, 214, 255)][(bx + tier) % 4]
            t.circle(bx, ty - 10 + (bx % 5), 3, (24, 14, 22, 255))
            t.circle(bx, ty - 10 + (bx % 5), 2, bc)
            t.px(bx - 1, ty - 11 + (bx % 5), (255, 255, 255, 255))
    # Radiant Golden Pixel Star on top
    sy = 14
    t.circle(cx, sy, 8, (255, 214, 64, 110))
    t.rect(cx - 2, sy - 9, 4, 18, (255, 234, 72, 255))
    t.rect(cx - 9, sy - 2, 18, 4, (255, 234, 72, 255))
    t.rect(cx - 4, sy - 4, 8, 8, (255, 255, 198, 255))
    # Gift boxes at base
    for gx, gw, gh, gc in [
        (14, 16, 16, (226, 42, 56, 255)),
        (32, 14, 12, (48, 146, 236, 255)),
        (52, 18, 18, (236, 182, 36, 255)),
        (72, 14, 14, (194, 58, 216, 255)),
    ]:
        gy = 140 - gh
        t.rect(gx, gy, gw, gh, (22, 10, 22, 255))
        t.rect(gx + 1, gy + 1, gw - 2, gh - 2, gc)
        t.rect(gx + gw // 2 - 1, gy + 1, 3, gh - 2, (255, 242, 134, 255))
        t.rect(gx + 1, gy + gh // 2 - 1, gw - 2, 3, (255, 242, 134, 255))
    t.save("gg_xmas_tree")

    # Candy-cane vertical pillar (24x64)
    cc = Canvas(24, 64)
    for y in range(64):
        for x in range(24):
            stripe = ((x + y) // 8) % 2 == 0
            if x < 2 or x >= 22:
                col = (48, 12, 18, 255)
            elif stripe:
                col = (242, 52, 68, 255) if x < 14 else (168, 22, 38, 255)
            else:
                col = (252, 252, 255, 255) if x < 14 else (196, 204, 224, 255)
            if x == 5:
                col = (255, 255, 255, 255)
            cc.px(x, y, col)
    cc.save("gg_xmas_pillar")


# ========================= 3. EXE EYEBALL-FLOWER VOID (SEGA GENESIS) =========================

def build_exe() -> None:
    rng = random.Random(666)
    # Far: Corrupted pitch-black -> crimson Bayer-dithered Sonic.exe sky
    c = Canvas(320, 130)
    c.dither_grad_v(0, 130, [
        (8, 0, 4, 255),
        (26, 2, 8, 255),
        (68, 4, 14, 255),
        (132, 10, 18, 255),
    ])
    # Distant jagged dark cloud bands
    for bx, by, bw in [(18, 24, 86), (138, 16, 102), (242, 34, 72)]:
        c.rect(bx, by, bw, 8, (18, 0, 6, 255))
        c.rect(bx + 8, by - 4, bw - 16, 5, (38, 2, 10, 255))
        c.rect(bx, by + 7, bw, 2, (168, 14, 24, 255))
    # Jagged blackened horizon spires
    for x in range(320):
        hy = int(96 + math.sin(x * 0.058) * 16 + math.cos(x * 0.14) * 8)
        c.px(x, hy, (214, 20, 34, 255))
        for y in range(hy + 1, 130):
            c.px(x, y, (22, 2, 6, 255) if BAYER4[y & 3][x & 3] < 10 else (46, 4, 10, 255))
    c.save("gg_exe_bg_far")

    # Mid: Twisted dead trees + cracked obsidian monoliths
    c = Canvas(320, 130)
    for tx in [26, 98, 178, 258, 304]:
        c.rect(tx - 5, 44, 10, 86, (18, 2, 6, 255))
        c.rect(tx - 4, 44, 2, 86, (78, 8, 18, 255))
        c.line(tx, 68, tx - 22, 46, (24, 2, 8, 255), 4)
        c.line(tx, 62, tx + 24, 38, (24, 2, 8, 255), 4)
        c.line(tx - 1, 67, tx - 21, 46, (118, 10, 22, 255), 1)
    # Floating corrupted monolith with crimson eye slit
    for mx in [136, 224]:
        c.rect(mx, 66, 18, 64, (24, 4, 8, 255))
        c.rect(mx, 66, 18, 2, (164, 16, 26, 255))
        c.rect(mx + 4, 80, 10, 3, (255, 22, 34, 255))
    c.save("gg_exe_bg_mid")

    # Floor (64x64): Corrupted Green-Hill-turned-Blood-Hill checkered brown/crimson earth!
    f = Canvas(64, 64, (36, 6, 10, 255))
    # Razor charred crimson grass fringe (10px)
    for x in range(64):
        gh = 7 + ((x * 5) % 5)
        for y in range(gh):
            col = (224, 24, 38, 255) if y < 3 else ((128, 10, 18, 255) if y < gh - 1 else (38, 2, 8, 255))
            f.px(x, y, col)
    # Corrupted checkered Genesis soil
    for ty in range(12, 64, 16):
        for tx in range(0, 64, 16):
            lt = ((tx // 16) + (ty // 16)) % 2 == 0
            f.rect(tx, ty, 16, 16, (94, 22, 24, 255) if lt else (46, 10, 14, 255))
            f.rect(tx, ty, 16, 2, (148, 36, 38, 255) if lt else (72, 16, 20, 255))
            f.rect(tx, ty + 14, 16, 2, (20, 4, 6, 255))
            f.rect(tx + 14, ty, 2, 16, (20, 4, 6, 255))
            if lt:
                f.px(tx + 5, ty + 7, (196, 22, 34, 255))
    f.save("gg_exe_floor")

    # Platform (32x14): Cracked obsidian slab with crimson blood rim & hanging drops
    p = Canvas(32, 14)
    p.rect(0, 0, 32, 3, (232, 26, 42, 255))
    p.rect(0, 0, 32, 1, (255, 114, 118, 255))
    p.rect(0, 3, 32, 8, (46, 12, 18, 255))
    p.rect(0, 9, 32, 2, (20, 4, 8, 255))
    for rx in [4, 16, 26]:
        p.line(rx, 4, rx + 2, 9, (18, 2, 6, 255), 1)
    for dx in [5, 15, 25]:
        p.rect(dx, 11, 2, 3, (196, 12, 24, 255))
    p.save("gg_exe_plat")

    # Eyeball Flower Head (28x28) — open sclera socket (live pupil drawn on top!)
    for closed in (False, True):
        fl = Canvas(28, 28)
        cx, cy = 14, 14
        # 6 serrated crimson-obsidian petals
        for i in range(6):
            ang = i * (math.pi / 3.0)
            px0 = int(round(cx + math.cos(ang) * 9.0))
            py0 = int(round(cy + math.sin(ang) * 9.0))
            fl.circle(px0, py0, 4.8, (28, 2, 8, 255))
            fl.circle(px0, py0, 3.8, (164, 14, 28, 255) if i % 2 == 0 else (92, 6, 18, 255))
            fl.circle(px0, py0, 1.8, (242, 38, 52, 255))
        # Eye socket outline
        fl.circle(cx, cy, 7.6, (20, 0, 4, 255))
        if closed:
            fl.circle(cx, cy, 6.2, (58, 8, 16, 255))
            fl.rect(cx - 6, cy - 1, 12, 2, (16, 0, 4, 255))
        else:
            fl.circle(cx, cy, 6.2, (238, 224, 222, 255))
            fl.circle(cx - 1, cy - 1, 4.6, (255, 250, 248, 255))
            # Subtle bloodshot rim pixels
            fl.px(cx - 5, cy, (204, 28, 42, 255))
            fl.px(cx + 5, cy - 1, (204, 28, 42, 255))
            fl.px(cx + 4, cy + 3, (204, 28, 42, 255))
        fl.save("gg_exe_flower_closed" if closed else "gg_exe_flower_head")


# ========================= 4. BACKROOMS LEVEL 0 (SEGA GENESIS) =========================

def build_backrooms() -> None:
    rng = random.Random(1999)
    # Mono-yellow chevron damask wallpaper (64x64 seamless!)
    w = Canvas(64, 64, (194, 174, 90, 255))
    for x in range(0, 64, 16):
        w.rect(x, 0, 6, 64, (172, 152, 72, 255))
        w.rect(x + 6, 0, 1, 64, (214, 196, 114, 255))
    for y in range(0, 64, 16):
        for x in range(0, 64, 16):
            # Subtle 16-bit damask chevron arrow motif
            w.rect(x + 8, y + 4, 4, 2, (154, 134, 60, 255))
            w.rect(x + 7, y + 6, 2, 3, (154, 134, 60, 255))
            w.rect(x + 11, y + 6, 2, 3, (154, 134, 60, 255))
            w.rect(x + 2, y + 12, 3, 2, (162, 142, 66, 255))
    # Subtle vintage dampness pixel speckling
    for _ in range(38):
        dx, dy = rng.randrange(64), rng.randrange(64)
        if BAYER4[dy & 3][dx & 3] < 6:
            w.px(dx, dy, (138, 120, 52, 255))
    w.save("gg_br_wall")

    # Drop ceiling + recessed fluorescent lamp (64x36 seamless, ON and OFF!)
    for off in (False, True):
        ce = Canvas(64, 36, (158, 142, 82, 255))
        ce.dither_grad_v(0, 34, [(142, 126, 68, 255), (170, 154, 88, 255)])
        # Acoustic grid rails
        ce.rect(0, 0, 2, 36, (94, 82, 42, 255))
        ce.rect(62, 0, 2, 36, (94, 82, 42, 255))
        ce.rect(0, 16, 64, 2, (108, 96, 52, 255))
        ce.rect(0, 33, 64, 3, (74, 64, 32, 255))
        # Steel recessed fluorescent housing
        ce.rect(12, 8, 40, 14, (68, 62, 36, 255))
        ce.rect(14, 10, 36, 10, (92, 86, 52, 255) if off else (255, 250, 198, 255))
        if not off:
            ce.rect(16, 12, 32, 6, (255, 255, 240, 255))
        ce.save("gg_br_ceiling_off" if off else "gg_br_ceiling")

    # Damp looped beige-brown office carpet floor (64x64 seamless!)
    f = Canvas(64, 64, (124, 106, 56, 255))
    f.rect(0, 0, 64, 3, (72, 58, 28, 255)) # dark baseboard lip shadow
    for y in range(4, 64, 4):
        for x in range(0, 64, 4):
            d = BAYER4[(y // 4) & 3][(x // 4) & 3]
            if d < 5:
                f.rect(x, y, 4, 2, (104, 88, 44, 255))
            elif d > 11:
                f.rect(x, y, 4, 2, (142, 122, 66, 255))
    for _ in range(36):
        f.px(rng.randrange(64), rng.randrange(4, 64), (86, 72, 34, 255))
    f.save("gg_br_floor")

    # Platform (32x14): Beveled vintage brass-and-oak office duct/shelf
    p = Canvas(32, 14)
    p.rect(0, 0, 32, 2, (226, 208, 124, 255))
    p.rect(0, 2, 32, 9, (148, 130, 66, 255))
    p.rect(0, 11, 32, 3, (68, 56, 26, 255))
    for x in range(0, 32, 8):
        p.rect(x, 2, 1, 9, (92, 80, 38, 255))
        p.px(x + 3, 5, (238, 224, 142, 255))
        p.px(x + 4, 6, (82, 70, 32, 255))
    p.save("gg_br_plat")

    # Liminal receding corridor archway (48x96)
    dr = Canvas(48, 96)
    dr.rect(0, 0, 48, 96, (124, 110, 56, 255))
    dr.rect(0, 0, 48, 3, (176, 158, 86, 255))
    dr.rect(4, 6, 40, 90, (92, 80, 40, 255))
    dr.rect(8, 12, 32, 84, (64, 54, 26, 255))
    dr.rect(14, 20, 20, 76, (38, 32, 16, 255))
    dr.dither_grad_v(26, 96, [(24, 20, 10, 255), (56, 48, 24, 255)])
    # Inner tiny hallway bevel lines
    dr.line(4, 6, 14, 20, (48, 42, 20, 255), 1)
    dr.line(43, 6, 33, 20, (48, 42, 20, 255), 1)
    dr.save("gg_br_door")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    build_rift()
    build_xmas()
    build_exe()
    build_backrooms()


if __name__ == "__main__":
    main()
