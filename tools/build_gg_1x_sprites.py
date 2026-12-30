#!/usr/bin/env python3
"""Generate Sega Genesis 16-bit playable hero sprites for 1x1x1x1 (Forsaken Wiki design):
- Black silhouette w/ high-contrast toxic-green translucent torso & black visible ribcage!
- Green Domino Crown w/ bright green 'X' mark on front
- Wide crimson cape flowing behind
- Green domino shoulder pad + green chain wristbands
- Single blazing red eye (glows brighter during Unstable Eye!)
- Dual Venomshank/Daemonshank swords w/ green-black flames
Also generates:
- gg_1x_wave_0..1.png (44x32 Mass Infection glitch crescent projectile)
- gg_1x_sword.png (30x12 flying Venomshank for Entanglement)
- gg_1x_minion_0..1.png (28x32 Rejuvenate the Rotten zombie minion w/ sword impaled in chest!)
- gg_1x_face_*.png (32x32 HUD portraits)
"""
import math
import struct
import zlib
from pathlib import Path

SPR = Path("Projekt/Assets/Sprites")
W, H = 36, 42

OUT = (8, 12, 8, 255)
AURA = (34, 240, 74, 255)
AURA_DK = (16, 128, 38, 255)
BLK = (14, 16, 18, 255)
BLK_HI = (36, 40, 44, 255)
GREEN_CORE = (56, 232, 86, 255)
GREEN_MD = (28, 176, 56, 255)
GREEN_SH = (14, 96, 32, 255)
GREEN_HI = (158, 255, 134, 255)
CROWN_HI = (120, 255, 118, 255)
CROWN_MD = (42, 198, 66, 255)
CROWN_SH = (18, 108, 34, 255)
CAPE_HI = (224, 48, 62, 255)
CAPE_MD = (168, 22, 36, 255)
CAPE_SH = (96, 12, 22, 255)
EYE_HI = (255, 220, 220, 255)
EYE_RED = (255, 28, 48, 255)
EYE_GLOW = (200, 12, 28, 255)
STEEL = (176, 248, 184, 255)
WHITE = (242, 255, 244, 255)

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

class Canvas:
    def __init__(self, w=W, h=H):
        self.w, self.h = w, h
        self.g = [[None] * w for _ in range(h)]

    def px(self, x, y, col):
        ix, iy = int(round(x)), int(round(y))
        if 0 <= ix < self.w and 0 <= iy < self.h:
            self.g[iy][ix] = col

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.g[y][x]
        return None

    def rect(self, x0, y0, x1, y1, col):
        for y in range(int(round(y0)), int(round(y1)) + 1):
            for x in range(int(round(x0)), int(round(x1)) + 1):
                self.px(x, y, col)

    def ellipse(self, cx, cy, rx, ry, col, hi=None, sh=None):
        for y in range(int(math.floor(cy - ry - 1)), int(math.ceil(cy + ry + 1)) + 1):
            for x in range(int(math.floor(cx - rx - 1)), int(math.ceil(cx + rx + 1)) + 1):
                dx, dy = x - cx, y - cy
                if (dx * dx) / max(0.2, rx * rx) + (dy * dy) / max(0.2, ry * ry) <= 1.0:
                    c = col
                    if hi is not None and sh is not None:
                        l = (-dx / max(1.0, rx)) * 0.45 + (-dy / max(1.0, ry)) * 0.65
                        c = hi if l > 0.38 else (sh if l < -0.35 else col)
                    self.px(x, y, c)

    def line(self, x0, y0, x1, y1, col):
        steps = int(max(abs(x1 - x0), abs(y1 - y0), 1) * 2) + 1
        for i in range(steps):
            u = i / max(1, steps - 1)
            self.px(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, col)

    def capsule(self, x0, y0, x1, y1, r, col, hi=None, sh=None):
        steps = int(max(abs(x1 - x0), abs(y1 - y0), 1) * 2) + 1
        for i in range(steps):
            u = i / max(1, steps - 1)
            self.ellipse(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, r, r, col, hi, sh)

    def tri(self, x0, y0, x1, y1, x2, y2, col):
        def e(ax, ay, bx, by, px, py): return (px - ax) * (by - ay) - (py - ay) * (bx - ax)
        area = e(x0, y0, x1, y1, x2, y2)
        if abs(area) < 0.01: return
        sgn = 1.0 if area > 0 else -1.0
        for y in range(int(math.floor(min(y0, y1, y2))), int(math.ceil(max(y0, y1, y2))) + 1):
            for x in range(int(math.floor(min(x0, x1, x2))), int(math.ceil(max(x0, x1, x2))) + 1):
                if (e(x0, y0, x1, y1, x, y) * sgn >= -0.05 and
                    e(x1, y1, x2, y2, x, y) * sgn >= -0.05 and
                    e(x2, y2, x0, y0, x, y) * sgn >= -0.05):
                    self.px(x, y, col)

    def outline_green(self, rim=True):
        add = []
        for y in range(self.h):
            for x in range(self.w):
                if self.g[y][x] is not None: continue
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nc = self.get(x + dx, y + dy)
                    if nc is not None and nc[3] > 200:
                        add.append((x, y)); break
        for x, y in add: self.g[y][x] = OUT
        if rim:
            radd = []
            for y in range(self.h):
                for x in range(self.w):
                    if self.g[y][x] is not None: continue
                    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                        if self.get(x + dx, y + dy) == OUT:
                            if (x + y) % 2 == 0 or dy == 0:
                                radd.append((x, y, AURA if (x + y) % 3 != 0 else AURA_DK))
                            break
            for x, y, col in radd: self.g[y][x] = col

    def to_grid(self):
        return [[self.g[y][x] if self.g[y][x] is not None else (0, 0, 0, 0) for x in range(self.w)] for y in range(self.h)]

def draw_sword(c: Canvas, x0, y0, x1, y1, glow=True):
    # Venomshank: dark hilt + glowing green crossguard + toxic green blade w/ white edge!
    c.line(x0, y0 + 1, x1, y1 + 1, GREEN_SH)
    c.line(x0, y0, x1, y1, GREEN_CORE)
    c.line(x0, y0 - 1, x1, y1 - 1, GREEN_HI if glow else GREEN_MD)
    c.px(x1, y1, WHITE)
    # Crossguard
    dx, dy = x1 - x0, y1 - y0
    ln = max(1.0, math.hypot(dx, dy))
    nx, ny = -dy / ln, dx / ln
    gx, gy = x0 + dx * 0.16, y0 + dy * 0.16
    c.line(gx - nx * 3.0, gy - ny * 3.0, gx + nx * 3.0, gy + ny * 3.0, CROWN_HI)
    c.px(x0, y0, BLK_HI)

def draw_domino_crown(c: Canvas, hx, hy, eye_boost=False):
    # Classic green Domino Crown with tilted spires and iconic glowing green X!
    c.rect(hx - 6.0, hy - 7.0, hx + 6.0, hy - 4.0, CROWN_MD)
    c.line(hx - 6.0, hy - 7.0, hx + 6.0, hy - 7.0, CROWN_HI)
    for tx in (hx - 5.0, hx - 1.5, hx + 2.0, hx + 5.0):
        c.tri(tx - 1.4, hy - 7.0, tx + 1.4, hy - 7.0, tx, hy - 10.5, CROWN_HI if tx > hx - 2 else CROWN_MD)
    # Glowing 'X' domino glyph on crown front (crisp white/bright contrast!)
    c.line(hx - 1.5, hy - 6.5, hx + 1.5, hy - 4.5, WHITE if eye_boost else (228, 255, 224, 255))
    c.line(hx + 1.5, hy - 6.5, hx - 1.5, hy - 4.5, WHITE if eye_boost else (228, 255, 224, 255))

def build_hero(pose: str):
    c = Canvas()
    if pose == "ko":
        # Collapsed flat w/ crown & red eye fading
        c.tri(4, 34, 28, 30, 32, 38, CAPE_SH)
        c.rect(10, 31, 25, 37, GREEN_SH)
        c.ellipse(27, 32, 5.0, 4.2, BLK)
        c.px(28, 32, EYE_RED)
        draw_domino_crown(c, 28, 32)
        draw_sword(c, 8, 35, 22, 37, False)
        c.outline_green()
        return c.to_grid()

    is_hurt = pose.startswith("hurt")
    bob = 1 if pose in ("idle_1", "idle_3", "run_1", "run_3", "crouch") else 0
    if pose == "crouch": bob += 3
    lean = 2 if pose.startswith("run") or pose.startswith("slash") or pose.startswith("throw") else (1 if pose.startswith("hurt") else 0)
    cape_wave = 2 if pose in ("idle_1", "run_0", "run_2", "jump_0", "double_jump_0", "slash_1", "summon_1") else 0

    # 1. Wide flowing crimson cape behind 1x1x1x1!
    c.tri(10 + lean, 15 + bob, 22 + lean, 15 + bob, 1 - cape_wave, 37 + bob, CAPE_MD)
    c.tri(10 + lean, 15 + bob, 16 + lean, 15 + bob, 3 - cape_wave, 35 + bob, CAPE_HI)
    c.tri(16 + lean, 15 + bob, 23 + lean, 15 + bob, 10 - cape_wave, 38 + bob, CAPE_SH)

    # 2. Pitch-black legs + subtle run stride
    if pose.startswith("run"):
        ph = int(pose[-1])
        lx = 12 + (-4 if ph == 0 else (4 if ph == 2 else 0))
        rx = 20 + (4 if ph == 0 else (-4 if ph == 2 else 0))
        c.capsule(15, 27 + bob, lx, 37, 2.5, BLK, BLK_HI, OUT)
        c.capsule(19, 27 + bob, rx, 37, 2.5, BLK, BLK_HI, OUT)
    elif pose in ("jump_0", "fall_0", "double_jump_0", "double_jump_1"):
        c.capsule(14, 27, 10, 35, 2.4, BLK, BLK_HI, OUT)
        c.capsule(20, 27, 24, 34, 2.4, BLK, BLK_HI, OUT)
    else:
        c.capsule(14, 27 + bob, 13, 37, 2.5, BLK, BLK_HI, OUT)
        c.capsule(20, 27 + bob, 21, 37, 2.5, BLK, BLK_HI, OUT)

    # 3. Translucent toxic-green torso w/ VISIBLE BLACK RIBCAGE inside!
    tx, ty = 17 + lean, 22 + bob
    c.rect(tx - 6, ty - 6, tx + 6, ty + 5, GREEN_MD)
    c.rect(tx - 5, ty - 5, tx + 5, ty + 4, GREEN_CORE)
    c.line(tx - 5, ty - 5, tx + 4, ty - 5, GREEN_HI)
    # Visible black skeleton ribs + spine!
    c.rect(tx - 1, ty - 4, tx + 1, ty + 4, BLK)
    for ry in (ty - 3, ty - 1, ty + 1, ty + 3):
        c.line(tx - 4, ry, tx + 4, ry, BLK)
    # Crown-like green neck collar marking
    c.line(tx - 5, ty - 6, tx + 5, ty - 6, CROWN_HI)
    # Green domino shoulder pad on left shoulder!
    c.rect(tx - 8, ty - 7, tx - 3, ty - 3, CROWN_MD)
    c.px(tx - 6, ty - 5, WHITE); c.px(tx - 4, ty - 5, WHITE)

    # 4. Pitch-black arms w/ green chain wristbands + dual Venomshank swords!
    eye_mode = pose.startswith("eye")
    if pose == "slash_0":
        c.capsule(tx + 3, ty - 4, tx - 4, ty - 11, 2.1, BLK, BLK_HI, OUT)
        c.rect(tx - 5, ty - 12, tx - 2, ty - 10, CROWN_HI)
        draw_sword(c, tx - 4, ty - 11, tx - 14, ty - 18)
        draw_sword(c, tx + 5, ty - 3, tx + 15, ty - 10)
    elif pose == "slash_1":
        c.capsule(tx + 3, ty - 4, tx + 12, ty + 1, 2.1, BLK, BLK_HI, OUT)
        c.rect(tx + 9, ty - 1, tx + 13, ty + 2, CROWN_HI)
        draw_sword(c, tx + 10, ty + 1, tx + 19, ty - 6)
        draw_sword(c, tx + 8, ty + 2, tx + 18, ty + 8)
    elif pose == "throw_0":
        c.capsule(tx + 4, ty - 4, tx - 3, ty - 5, 2.1, BLK, BLK_HI, OUT)
        draw_sword(c, tx - 2, ty - 5, tx + 14, ty - 7)
    elif pose == "throw_1":
        c.capsule(tx + 4, ty - 4, tx + 14, ty - 4, 2.1, BLK, BLK_HI, OUT)
        c.rect(tx + 10, ty - 6, tx + 13, ty - 2, CROWN_HI)
        draw_sword(c, tx - 6, ty + 1, tx - 14, ty + 8)
    elif pose.startswith("summon"):
        dy = -2 if pose == "summon_1" else 1
        c.capsule(tx - 4, ty - 4, tx + 2, ty + 2 + dy, 2.1, BLK, BLK_HI, OUT)
        c.capsule(tx + 4, ty - 4, tx - 2, ty + 2 + dy, 2.1, BLK, BLK_HI, OUT)
        # Dual Venomshank blades stabbing self torso & summoning green flames!
        draw_sword(c, tx - 12, ty - 6 + dy, tx + 2, ty + 2 + dy)
        draw_sword(c, tx + 12, ty - 6 + dy, tx - 2, ty + 2 + dy)
        c.ellipse(tx, ty + dy, 3.0, 3.0, GREEN_HI, WHITE, GREEN_CORE)
    elif pose.startswith("victory"):
        c.capsule(tx + 5, ty - 4, tx + 11, ty - 11, 2.0, BLK, BLK_HI, OUT)
        draw_sword(c, tx + 11, ty - 11, tx + 15, ty - 20)
        draw_sword(c, tx - 6, ty - 2, tx - 14, ty - 10)
    else:
        c.capsule(tx - 5, ty - 4, tx - 8, ty + 2, 2.1, BLK, BLK_HI, OUT)
        c.capsule(tx + 5, ty - 4, tx + 10, ty + 1, 2.1, BLK, BLK_HI, OUT)
        c.rect(tx - 9, ty, tx - 6, ty + 2, CROWN_HI)
        c.rect(tx + 8, ty - 1, tx + 11, ty + 1, CROWN_HI)
        draw_sword(c, tx - 8, ty + 2, tx - 15, ty + 10)
        draw_sword(c, tx + 10, ty + 1, tx + 18, ty - 8)

    # 5. Pitch-black head + glowing single RED EYE + Domino Crown w/ green X!
    hx, hy = tx + 1, ty - 10
    c.ellipse(hx, hy, 5.4, 5.0, BLK, BLK_HI, OUT)
    if is_hurt:
        # Sharp recoil hurt expression: tilted cracked Domino Crown + glaring X-eye flash + glitch sparks!
        c.line(hx - 1, hy - 2, hx + 4, hy + 2, WHITE if pose == "hurt_0" else EYE_RED)
        c.line(hx + 4, hy - 2, hx - 1, hy + 2, EYE_RED)
        c.line(tx - 10, ty - 2, tx + 11, ty - 4, WHITE if pose == "hurt_0" else GREEN_HI)
        c.px(tx + 12, ty - 8, EYE_RED); c.px(tx - 11, ty + 2, GREEN_HI)
        draw_domino_crown(c, hx - 2, hy, eye_boost=True)
    elif eye_mode:
        # Unstable Eye flaring crimson cross-glare!
        c.ellipse(hx + 2.0, hy - 0.5, 2.6, 2.2, EYE_GLOW)
        c.line(hx - 4, hy - 0.5, hx + 8, hy - 0.5, EYE_RED)
        c.line(hx + 2, hy - 6, hx + 2, hy + 5, EYE_RED)
        c.px(hx + 2, hy - 0.5, EYE_HI)
        draw_domino_crown(c, hx, hy + 1, eye_boost=True)
    else:
        c.ellipse(hx + 2.2, hy - 0.5, 1.5, 1.2, EYE_RED)
        c.px(hx + 2.2, hy - 0.5, EYE_HI)
        c.line(hx + 0.5, hy - 0.5, hx + 4.8, hy - 0.5, EYE_GLOW)
        draw_domino_crown(c, hx, hy + 1, eye_boost=False)

    # Dark green flame wisps floating around shoulders
    if pose in ("idle_0", "idle_2", "run_1", "slash_1", "summon_1", "eye_1"):
        c.px(tx - 9, ty - 9, GREEN_HI); c.px(tx - 10, ty - 11, AURA)
        c.px(tx + 9, ty - 12, GREEN_HI); c.px(tx + 10, ty - 14, AURA)
    c.outline_green(rim=True)
    return c.to_grid()

def build_wave(f: int):
    c = Canvas(44, 32)
    cx, cy = 8.0, 16.0
    for y in range(32):
        for x in range(44):
            dx, dy = x - cx, y - cy
            d = math.hypot(dx * 0.9, dy * 1.1)
            if 18 <= d <= 31 and dx > 0:
                rel = (31 - d) / 13.0
                if (x + y + f) % 5 == 0 and rel > 0.55: continue
                col = WHITE if rel < 0.16 else (GREEN_HI if rel < 0.36 else (GREEN_CORE if rel < 0.62 else (BLK if (y % 2 == f) else GREEN_SH)))
                c.px(x, y, col)
    # Trailing glitch pixels
    for gy, gx in ((6, 14), (11, 8), (21, 10), (26, 16), (16, 4)):
        c.rect(gx + f * 2, gy, gx + 2 + f * 2, gy + 1, GREEN_HI if (gx + gy) % 2 == 0 else BLK)
    c.outline_green(rim=False)
    return c.to_grid()

def build_sword_proj():
    c = Canvas(30, 12)
    draw_sword(c, 3, 6, 27, 6, glow=True)
    c.line(6, 5, 25, 5, WHITE)
    c.line(6, 7, 25, 7, GREEN_MD)
    c.outline_green(rim=True)
    return c.to_grid()

def build_minion(f: int):
    c = Canvas(28, 32)
    bob = f
    # Rotten pitch-black zombie w/ dark-green cracks, domino crown, chains, & impaled black sword!
    c.capsule(10, 22 + bob, 9 + f, 29, 2.0, BLK, BLK_HI, OUT)
    c.capsule(17, 22 + bob, 18 - f, 29, 2.0, BLK, BLK_HI, OUT)
    c.rect(8, 12 + bob, 19, 23 + bob, BLK)
    # Green cracks across torso
    c.line(10, 14 + bob, 14, 18 + bob, GREEN_CORE)
    c.line(17, 15 + bob, 14, 21 + bob, GREEN_MD)
    # Reaching arms w/ green chain cuffs
    c.capsule(19, 14 + bob, 24, 12 + bob - f, 1.8, BLK, BLK_HI, OUT)
    c.px(23, 12 + bob - f, CROWN_HI)
    # Impaled black sword through chest (signature Forsaken zombie detail!)
    c.line(6, 20 + bob, 22, 11 + bob, BLK_HI)
    c.line(7, 20 + bob, 23, 11 + bob, GREEN_SH)
    c.px(6, 20 + bob, GREEN_HI)
    # Faceless head w/ Domino Crown
    c.ellipse(14, 8 + bob, 4.3, 4.0, BLK, BLK_HI, OUT)
    c.rect(10, 2 + bob, 18, 4 + bob, CROWN_MD)
    c.px(12, 1 + bob, CROWN_HI); c.px(16, 1 + bob, CROWN_HI)
    c.outline_green(rim=True)
    return c.to_grid()

def build_face(kind: str):
    c = Canvas(32, 32)
    c.rect(0, 0, 31, 31, (10, 18, 12, 255))
    c.rect(1, 1, 30, 30, (16, 28, 18, 255))
    # Subtle crimson cape corners
    c.tri(0, 22, 10, 24, 0, 31, CAPE_MD)
    c.tri(31, 22, 22, 24, 31, 31, CAPE_MD)
    # Neck + green torso glow
    c.rect(10, 24, 21, 31, GREEN_MD)
    c.line(15, 25, 15, 31, BLK)
    c.line(11, 27, 20, 27, BLK)
    # Head
    dx = 1 if kind == "hurt" else 0
    dy = 1 if kind == "idle_1" else 0
    c.ellipse(16 + dx, 16 + dy, 9.0, 8.5, BLK, BLK_HI, OUT)
    # Domino Crown + glowing green X
    c.rect(8 + dx, 5 + dy, 24 + dx, 9 + dy, CROWN_MD)
    c.line(8 + dx, 5 + dy, 24 + dx, 5 + dy, CROWN_HI)
    c.tri(9 + dx, 5 + dy, 12 + dx, 5 + dy, 10 + dx, 1 + dy, CROWN_HI)
    c.tri(14 + dx, 5 + dy, 18 + dx, 5 + dy, 16 + dx, 1 + dy, CROWN_HI)
    c.tri(20 + dx, 5 + dy, 23 + dx, 5 + dy, 22 + dx, 1 + dy, CROWN_HI)
    c.line(14 + dx, 6 + dy, 18 + dx, 8 + dy, GREEN_HI)
    c.line(18 + dx, 6 + dy, 14 + dx, 8 + dy, GREEN_HI)
    # Iconic single glowing red eye!
    if kind == "ko":
        c.line(17, 15, 22, 19, EYE_RED); c.line(22, 15, 17, 19, EYE_RED)
    elif kind == "hurt":
        # Distinct startled hurt portrait: crimson glitch crack + sharp X-eye + bright flash border!
        c.line(6, 12, 26, 21, GREEN_HI)
        c.line(16, 12, 23, 20, WHITE); c.line(23, 12, 16, 20, EYE_RED)
        c.px(20, 16, WHITE)
        c.line(3, 5, 10, 9, EYE_RED); c.line(24, 22, 29, 27, EYE_RED)
    elif kind == "eye":
        c.ellipse(19, 16, 4.2, 3.8, EYE_GLOW)
        c.line(8, 16, 29, 16, EYE_RED); c.line(19, 7, 19, 25, EYE_RED)
        c.ellipse(19, 16, 1.8, 1.8, EYE_HI)
    elif kind == "summon":
        c.ellipse(19, 16, 3.2, 2.2, GREEN_CORE)
        c.px(19, 16, WHITE)
    else:
        c.ellipse(19 + dx, 16 + dy, 2.6, 2.1, EYE_RED)
        c.px(19 + dx, 16 + dy, EYE_HI)
        if kind.startswith("low"):
            c.line(13, 16 + dy, 25, 16 + dy, EYE_GLOW)
    # Crisp green border
    for i in range(32):
        c.px(i, 0, AURA_DK); c.px(i, 31, AURA_DK)
        c.px(0, i, AURA_DK); c.px(31, i, AURA_DK)
    return c.to_grid()

def build_djump(frame: int):
    # Dynamic 360° spinning aerial flip for 1x1x1x1 (matches hero/crow/nut 4-frame double_jump_0..3!)
    base = build_hero("idle_0")
    ang = frame * (math.pi * 0.5) + 0.35
    ca, sa = math.cos(ang), math.sin(ang)
    cx, cy = W * 0.5, H * 0.5
    c = Canvas()
    # Swirling toxic-green + crimson motion-blur ring around the flip!
    for deg in range(0, 270, 5):
        a = ang + math.radians(deg) - 0.8
        rx, ry = cx + math.cos(a) * 14.2, cy + math.sin(a) * 14.2
        col = GREEN_HI if deg > 200 else (AURA if deg > 110 else (CAPE_HI if deg > 55 else AURA_DK))
        c.px(rx, ry, col)
        if deg > 140:
            c.px(cx + math.cos(a) * 12.6, cy + math.sin(a) * 12.6, GREEN_CORE)
    # Rotated crisp pixel-art body from base idle sprite (nearest neighbor for pure Genesis crunch!)
    for y in range(H):
        for x in range(W):
            dx, dy = (x - cx) / 0.88, (y - cy) / 0.88
            sx = int(round(cx + dx * ca + dy * sa))
            sy = int(round(cy - dx * sa + dy * ca))
            if 0 <= sx < W and 0 <= sy < H:
                col = base[sy][sx]
                if col[3] > 180:
                    c.px(x, y, col)
    # Blazing crimson eye trail spark at rotated head offset!
    ex, ey = cx + (-2.0 * ca - (-10.0) * sa) * 0.88, cy + (-2.0 * sa + (-10.0) * ca) * 0.88
    c.ellipse(ex, ey, 2.0, 2.0, EYE_RED)
    c.px(ex, ey, EYE_HI)
    return c.to_grid()


def main():
    SPR.mkdir(parents=True, exist_ok=True)
    poses = [
        "idle_0", "idle_1", "idle_2", "idle_3",
        "run_0", "run_1", "run_2", "run_3",
        "jump_0", "fall_0",
        "crouch", "hurt_0", "hurt_1",
        "slash_0", "slash_1", "throw_0", "throw_1",
        "eye_0", "eye_1", "summon_0", "summon_1",
        "ko", "victory_0", "victory_1",
    ]
    for p in poses:
        write_png(SPR / f"gg_1x_{p}.png", W, H, build_hero(p))
    write_png(SPR / "gg_1x_hurt.png", W, H, build_hero("hurt_0"))
    for df in range(4):
        write_png(SPR / f"gg_1x_double_jump_{df}.png", W, H, build_djump(df))
    for f in (0, 1):
        write_png(SPR / f"gg_1x_wave_{f}.png", 44, 32, build_wave(f))
        write_png(SPR / f"gg_1x_minion_{f}.png", 28, 32, build_minion(f))
    write_png(SPR / "gg_1x_sword.png", 30, 12, build_sword_proj())
    for fk in ["idle_0", "idle_1", "hurt", "low_0", "low_1", "eye", "summon", "ko"]:
        write_png(SPR / f"gg_1x_face_{fk}.png", 32, 32, build_face(fk))
    print(f"wrote {len(poses)} hero + 4 djump + 2 wave + 2 minion + 1 sword + 8 face = {len(poses)+17} PNGs!")

if __name__ == "__main__":
    main()
