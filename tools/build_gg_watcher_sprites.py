#!/usr/bin/env python3
"""Generate Sega Genesis 16-bit easter-egg WATCHER sprites:
Original 6 sprites (36x42 / 10x14):
- gg_watcher_idle_0..1.png, ketchup_0..2.png, bottle.png
PLUS 14 bonus sticker-inspired reaction animations (44x46 RGBA, bottom-anchored):
- gg_watcher_rain_0..1.png     (open burgundy umbrella in blood rain / storm!)
- gg_watcher_void_0..1.png     (empty black hood + raised gloved hands in blackout / phantoms!)
- gg_watcher_hype_0..1.png     (red emote storm [=)], !, knife, bomb, heart, X, G!)
- gg_watcher_cross_0..1.png    (shadowed grinning skull + crossed bloody blades!)
- gg_watcher_flower_0..1.png   (holding out wilted sad flower!)
- gg_watcher_facepalm_0..1.png (void face covered by chained cuffed hands!)
- gg_watcher_laugh_0..1.png    (chained cuffed hands gripping head, wicked grin!)
"""
import math
import struct
import zlib
from pathlib import Path

SPR = Path("Projekt/Assets/Sprites")
W, H = 36, 42
BW, BH = 44, 52

OUTLINE = (16, 12, 26, 255)
VIOLET = (126, 48, 255, 255)
VIOLET_DIM = (84, 28, 196, 255)

HOOD_HI = (142, 156, 196, 255)
HOOD_MD = (108, 122, 162, 255)
HOOD_SH = (68, 78, 112, 255)
HOOD_VOID = (10, 8, 24, 255)

SKULL_HI = (232, 234, 238, 255)
SKULL_MD = (176, 178, 188, 255)
SKULL_SH = (120, 122, 138, 255)
SKULL_DARK = (12, 10, 22, 255)

COAT_HI = (168, 146, 124, 255)
COAT_MD = (138, 118, 98, 255)
COAT_SH = (96, 80, 68, 255)
LAPEL_HI = (204, 194, 162, 255)
LAPEL_MD = (168, 158, 128, 255)
BUTTON = (224, 214, 184, 255)

STRAP_HI = (78, 82, 92, 255)
STRAP_MD = (48, 52, 60, 255)
STRAP_SH = (28, 30, 38, 255)

CUFF_HI = (124, 128, 178, 255)
CUFF_MD = (78, 82, 128, 255)
CHAIN_HI = (168, 176, 206, 255)

ROPE_HI = (74, 70, 126, 255)
ROPE_SH = (38, 34, 76, 255)

UMB_HI = (176, 82, 62, 255)
UMB_MD = (134, 52, 46, 255)
UMB_SH = (84, 30, 28, 255)
UMB_HANDLE = (118, 52, 32, 255)

BLADE_HI = (220, 230, 240, 255)
BLADE_BLOOD = (176, 36, 46, 255)
BLADE_SH = (112, 30, 32, 255)

FLOWER_STEM = (78, 134, 62, 255)
FLOWER_CTR = (122, 110, 96, 255)
FLOWER_PETAL = (242, 210, 74, 255)
FLOWER_PETAL_SH = (190, 154, 42, 255)

EMOTE_RED = (246, 38, 54, 255)
EMOTE_HI = (255, 110, 120, 255)
EMOTE_DK = (154, 12, 24, 255)

KET_HI = (255, 72, 72, 255)
KET_MD = (214, 28, 36, 255)
KET_SH = (146, 14, 22, 255)
KET_LBL = (248, 240, 212, 255)
KET_CAP = (255, 212, 68, 255)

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
        def e(ax, ay, bx, by, px, py):
            return (px - ax) * (by - ay) - (py - ay) * (bx - ax)
        area = e(x0, y0, x1, y1, x2, y2)
        if abs(area) < 0.01:
            return
        sgn = 1.0 if area > 0 else -1.0
        for y in range(int(math.floor(min(y0, y1, y2))), int(math.ceil(max(y0, y1, y2))) + 1):
            for x in range(int(math.floor(min(x0, x1, x2))), int(math.ceil(max(x0, x1, x2))) + 1):
                if (e(x0, y0, x1, y1, x, y) * sgn >= -0.05 and
                        e(x1, y1, x2, y2, x, y) * sgn >= -0.05 and
                        e(x2, y2, x0, y0, x, y) * sgn >= -0.05):
                    self.px(x, y, col)

    def outline_with_violet_rim(self):
        dark_add = []
        for y in range(self.h):
            for x in range(self.w):
                if self.g[y][x] is not None:
                    continue
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nc = self.get(x + dx, y + dy)
                    if nc is not None and nc[3] > 200:
                        dark_add.append((x, y))
                        break
        for x, y in dark_add:
            self.g[y][x] = OUTLINE
        vio_add = []
        for y in range(self.h):
            for x in range(self.w):
                if self.g[y][x] is not None:
                    continue
                for dx, dy in ((-1, 0), (1, 0), (0, 1), (0, -1)):
                    nc = self.get(x + dx, y + dy)
                    if nc == OUTLINE:
                        if dy == -1 and ((x + y) % 2 == 0):
                            continue
                        vio_add.append((x, y, VIOLET if (dx <= 0 or dy <= 0) else VIOLET_DIM))
                        break
        for x, y, col in vio_add:
            self.g[y][x] = col

    def to_grid(self):
        return [[self.g[y][x] if self.g[y][x] is not None else (0, 0, 0, 0) for x in range(self.w)] for y in range(self.h)]


def draw_folded_umbrella(c: Canvas, ux, uy, tilt=0.0):
    c.capsule(ux - 1.5, uy - 3.5, ux - 1.0, uy - 5.2, 0.9, UMB_HANDLE)
    c.capsule(ux - 1.0, uy - 5.2, ux + 0.8, uy - 4.8, 0.9, UMB_HANDLE)
    c.capsule(ux + 0.8, uy - 4.8, ux + 0.8, uy + 0.5, 0.9, UMB_HANDLE)
    c.tri(ux - 2.6 + tilt, uy + 2.5, ux + 4.4 + tilt, uy + 2.5, ux + 1.4 + tilt * 1.4, uy + 20.5, UMB_MD)
    c.tri(ux - 2.4 + tilt, uy + 2.5, ux + 0.8 + tilt, uy + 2.5, ux + 0.6 + tilt * 1.4, uy + 19.5, UMB_SH)
    c.line(ux + 2.2 + tilt, uy + 3.0, ux + 1.6 + tilt * 1.4, uy + 18.0, UMB_HI)
    c.line(ux + 0.5 + tilt, uy + 4.0, ux + 0.8 + tilt * 1.4, uy + 17.5, UMB_SH)
    c.line(ux - 1.3 + tilt, uy + 8.5, ux + 3.2 + tilt, uy + 8.5, UMB_SH)
    c.line(ux + 1.2 + tilt * 1.4, uy + 19.5, ux + 1.4 + tilt * 1.4, uy + 22.0, UMB_HANDLE)

def draw_open_umbrella(c: Canvas, cx, top_y, bob=0):
    # Tall wood shaft running down to hand
    c.rect(cx - 0.6, top_y + 1.0, cx + 0.6, top_y + 23.0, UMB_HANDLE)
    c.px(cx, top_y - 1.0, UMB_HI); c.px(cx, top_y, UMB_HANDLE)
    # Wide scalloped burgundy canopy inspired by sticker 2!
    c.ellipse(cx, top_y + 8.0 + bob * 0.2, 16.5, 7.6, UMB_MD, UMB_HI, UMB_SH)
    # Cut underside into 4 crisp scalloped arches
    for ax in (cx - 12.0, cx - 4.0, cx + 4.0, cx + 12.0):
        c.ellipse(ax, top_y + 15.2 + bob * 0.2, 4.4, 3.2, None)
    # Re-clear underside cleanly with None
    for y in range(int(top_y + 11), int(top_y + 17)):
        for x in range(int(cx - 17), int(cx + 18)):
            if abs(x - cx) < 1.2:
                continue
            dx = (x - cx)
            if y > top_y + 11.2 - 1.2 * abs(math.sin((dx + 16.0) / 8.0 * math.pi)):
                if 0 <= x < c.w and 0 <= y < c.h:
                    c.g[y][x] = None
    # Ribs & specular highlight
    for rx in (-10.0, -3.5, 3.5, 10.0):
        c.line(cx, top_y + 1.5, cx + rx, top_y + 10.2, UMB_SH)
    c.line(cx - 8.0, top_y + 4.2, cx - 2.0, top_y + 2.4, UMB_HI)

def draw_bottle_sprite(c: Canvas, cx, cy, angle_deg=0.0):
    rad = math.radians(angle_deg)
    cs, sn = math.cos(rad), math.sin(rad)
    for ly in range(-5, 5):
        for lx in range(-2, 3):
            if ly == -5 and abs(lx) > 0: continue
            if ly == -4 and abs(lx) > 1: continue
            if ly == -3 and abs(lx) > 1: continue
            col = KET_CAP if ly <= -4 else (KET_LBL if 0 <= ly <= 1 else (KET_HI if lx < 0 else (KET_SH if lx > 1 else KET_MD)))
            c.px(cx + lx * cs - ly * sn, cy + lx * sn + ly * cs, col)

def draw_base_body(c: Canvas, ox=0, oy=0, bob=0, rope_sway=0, draw_arms=True):
    # Boots
    c.ellipse(11.5 + ox, 37.2 + oy, 3.6, 2.0, STRAP_MD, STRAP_HI, STRAP_SH)
    c.ellipse(21.5 + ox, 37.2 + oy, 3.6, 2.0, STRAP_MD, STRAP_HI, STRAP_SH)
    c.rect(9.0 + ox, 32.0 + oy + bob, 14.0 + ox, 36.2 + oy, STRAP_SH)
    c.rect(18.0 + ox, 32.0 + oy + bob, 23.8 + ox, 36.2 + oy, STRAP_SH)
    # Coat torso
    c.tri(8.0 + ox, 18.0 + oy + bob, 25.0 + ox, 18.0 + oy + bob, 26.5 + ox, 34.5 + oy + bob, COAT_MD)
    c.tri(8.0 + ox, 18.0 + oy + bob, 15.0 + ox, 18.0 + oy + bob, 6.5 + ox, 34.5 + oy + bob, COAT_MD)
    c.rect(7.2 + ox, 20.0 + oy + bob, 25.6 + ox, 34.0 + oy + bob, COAT_MD)
    c.rect(7.2 + ox, 20.0 + oy + bob, 10.5 + ox, 33.8 + oy + bob, COAT_SH)
    c.rect(22.2 + ox, 20.0 + oy + bob, 25.6 + ox, 33.8 + oy + bob, COAT_HI)
    c.line(16.2 + ox, 22.0 + oy + bob, 16.2 + ox, 33.8 + oy + bob, COAT_SH)
    c.ellipse(14.5 + ox, 25.0 + oy + bob, 0.9, 0.9, BUTTON)
    c.ellipse(14.5 + ox, 29.8 + oy + bob, 0.9, 0.9, BUTTON)
    c.rect(8.5 + ox, 29.2 + oy + bob, 12.2 + ox, 33.0 + oy + bob, LAPEL_HI)
    c.line(8.5 + ox, 29.2 + oy + bob, 12.2 + ox, 29.2 + oy + bob, COAT_SH)
    c.tri(7.0 + ox, 17.5 + oy + bob, 14.5 + ox, 16.0 + oy + bob, 11.5 + ox, 21.8 + oy + bob, LAPEL_HI)
    c.tri(25.5 + ox, 17.5 + oy + bob, 18.5 + ox, 16.0 + oy + bob, 21.5 + ox, 21.8 + oy + bob, LAPEL_MD)
    if draw_arms:
        c.capsule(7.5 + ox, 19.5 + oy + bob, 4.8 + ox, 25.2 + oy + bob, 2.3, COAT_MD, COAT_HI, COAT_SH)
        c.capsule(24.5 + ox, 19.5 + oy + bob, 27.6 + ox, 23.0 + oy + bob, 2.3, COAT_MD, COAT_HI, COAT_SH)
    c.capsule(7.2 + ox, 23.5 + oy + bob, 6.2 + ox + rope_sway, 31.8 + oy + bob, 1.0, ROPE_HI, ROPE_HI, ROPE_SH)
    # Crossbody belt & pouches
    c.capsule(8.8 + ox, 18.8 + oy + bob, 24.8 + ox, 30.8 + oy + bob, 1.35, STRAP_MD, STRAP_HI, STRAP_SH)
    c.rect(12.2 + ox, 24.0 + oy + bob, 17.0 + ox, 28.6 + oy + bob, STRAP_MD)
    c.line(12.2 + ox, 24.0 + oy + bob, 17.0 + ox, 24.0 + oy + bob, STRAP_HI)
    c.rect(19.0 + ox, 27.6 + oy + bob, 23.8 + ox, 32.2 + oy + bob, STRAP_MD)
    c.line(19.0 + ox, 27.6 + oy + bob, 23.8 + ox, 27.6 + oy + bob, STRAP_HI)

def draw_hood_and_skull(c: Canvas, hx, hy, face="grin"):
    c.ellipse(hx, hy + 0.4, 8.2, 7.8, HOOD_MD, HOOD_HI, HOOD_SH)
    c.ellipse(hx, hy + 0.8, 6.4, 6.1, HOOD_VOID)
    if face == "void":
        # Pure ominous empty hood (stickers 3 & 7!)
        c.capsule(hx - 5.6, hy + 6.0, hx + 5.6, hy + 6.0, 1.35, HOOD_MD, HOOD_HI, HOOD_SH)
        return
    if face == "shadow_grin":
        # Deep black skull face w/ pale rim + wicked glowing teeth (sticker 5!)
        c.ellipse(hx, hy + 0.2, 5.4, 4.8, SKULL_DARK)
        c.line(hx - 4.4, hy - 2.6, hx - 2.8, hy - 4.0, SKULL_SH)
        c.line(hx + 4.4, hy - 2.6, hx + 2.8, hy - 4.0, SKULL_SH)
        c.ellipse(hx - 2.2, hy - 1.2, 1.4, 1.5, HOOD_VOID, SKULL_SH, HOOD_VOID)
        c.ellipse(hx + 2.2, hy - 1.2, 1.4, 1.5, HOOD_VOID, SKULL_SH, HOOD_VOID)
        c.px(hx - 2.0, hy - 1.3, SKULL_HI); c.px(hx + 2.0, hy - 1.3, SKULL_HI)
        # Wide bright grin
        c.line(hx - 3.6, hy + 1.8, hx + 3.6, hy + 1.8, SKULL_HI)
        c.line(hx - 2.8, hy + 2.9, hx + 2.8, hy + 2.9, SKULL_HI)
        for tx in (hx - 2.0, hx - 0.6, hx + 0.8, hx + 2.0):
            c.px(tx, hy + 2.3, SKULL_DARK)
        c.capsule(hx - 5.6, hy + 6.0, hx + 5.6, hy + 6.0, 1.35, HOOD_MD, HOOD_HI, HOOD_SH)
        return
    c.rect(hx - 1.8, hy + 4.4, hx + 1.8, hy + 6.4, SKULL_MD)
    c.ellipse(hx, hy + 0.2, 5.5, 4.9, SKULL_HI, SKULL_HI, SKULL_MD)
    c.px(hx - 4.5, hy + 1.0, SKULL_SH); c.px(hx + 4.5, hy + 1.0, SKULL_SH)
    if face == "ketchup_1":
        c.ellipse(hx + 0.4, hy + 2.0, 3.0, 1.5, SKULL_DARK)
        c.line(hx - 2.0, hy + 1.5, hx + 2.6, hy + 1.5, SKULL_HI)
    else:
        c.line(hx - 3.6, hy + 1.8, hx - 2.4, hy + 2.7, SKULL_DARK)
        c.line(hx - 2.4, hy + 2.7, hx + 2.4, hy + 2.7, SKULL_DARK)
        c.line(hx + 2.4, hy + 2.7, hx + 3.6, hy + 1.8, SKULL_DARK)
        c.line(hx - 3.0, hy + 3.1, hx + 3.0, hy + 3.1, SKULL_DARK)
        for tx in (hx - 2.0, hx - 0.6, hx + 0.8, hx + 2.1):
            c.px(tx, hy + 2.4, SKULL_DARK)
        c.px(hx - 1.3, hy + 2.6, SKULL_HI); c.px(hx + 0.1, hy + 2.6, SKULL_HI); c.px(hx + 1.5, hy + 2.6, SKULL_HI)
    eye_dy = -0.8 if face == "ketchup_1" else (0.5 if face == "sad" else 0.0)
    c.ellipse(hx - 2.3, hy - 1.3 + eye_dy, 1.15, 1.3, SKULL_DARK)
    c.ellipse(hx + 2.3, hy - 1.3 + eye_dy, 1.15, 1.3, SKULL_DARK)
    c.px(hx, hy + 0.3 + eye_dy * 0.5, SKULL_DARK)
    c.px(hx - 0.4, hy + 0.9 + eye_dy * 0.5, SKULL_DARK)
    c.px(hx + 0.4, hy + 0.9 + eye_dy * 0.5, SKULL_DARK)
    c.capsule(hx - 5.6, hy + 6.0, hx + 5.6, hy + 6.0, 1.35, HOOD_MD, HOOD_HI, HOOD_SH)

def build_watcher(mode="idle_0"):
    c = Canvas()
    bob = 1 if mode == "idle_1" else 0
    rope_sway = 1 if mode in ("idle_1", "ketchup_2") else 0
    head_tilt = -2 if mode == "ketchup_1" else 0
    draw_base_body(c, 0, 0, bob, rope_sway, True)
    umb_x, umb_y = 28.5, 16.5 + bob + (1 if mode == "ketchup_1" else 0)
    draw_folded_umbrella(c, umb_x, umb_y, tilt=0.5 if mode == "ketchup_1" else 0.0)
    c.ellipse(28.0, 17.2 + bob + (1 if mode == "ketchup_1" else 0), 2.5, 2.1, STRAP_MD, STRAP_HI, STRAP_SH)
    draw_hood_and_skull(c, 16.5, 10.8 + bob + head_tilt * 0.4, "ketchup_1" if mode == "ketchup_1" else "grin")
    if mode == "ketchup_0":
        draw_bottle_sprite(c, 8.8, 20.5 + bob, -22)
        c.ellipse(8.2, 23.0 + bob, 2.0, 1.7, STRAP_MD, STRAP_HI, STRAP_SH)
    elif mode == "ketchup_1":
        draw_bottle_sprite(c, 10.2, 9.6 + bob, 128)
        c.ellipse(7.2, 12.6 + bob, 2.0, 1.7, STRAP_MD, STRAP_HI, STRAP_SH)
        c.px(14, 12 + bob, KET_HI)
    elif mode == "ketchup_2":
        c.capsule(7.5, 19.5 + bob, 3.0, 16.5 + bob, 2.0, COAT_MD, COAT_HI, COAT_SH)
        c.ellipse(2.6, 15.8 + bob, 1.9, 1.6, STRAP_MD, STRAP_HI, STRAP_SH)
    c.outline_with_violet_rim()
    return c.to_grid()

def build_bonus(mode: str, f: int):
    # Centered horizontally in 44x46 canvas (ox=+4, oy=+4 so feet sit at bottom!)
    c = Canvas(BW, BH)
    ox, oy = 4, 4
    bob = f  # 0 or 1 subtle motion
    if mode == "rain":
        oy = 10
        draw_base_body(c, ox, oy, bob, f, True)
        # Right arm raised holding tall umbrella shaft
        c.capsule(28.5, 29.0 + bob, 27.0, 23.0 + bob, 2.0, COAT_MD, COAT_HI, COAT_SH)
        c.ellipse(26.8, 22.8 + bob, 2.2, 1.9, STRAP_MD, STRAP_HI, STRAP_SH)
        # Draw open umbrella HIGH above head BEFORE skull so face stays 100% visible!
        draw_open_umbrella(c, 22.0, 1.0 + bob, bob)
        # Lower wood shaft straight behind hand
        c.rect(21.4, 12.0 + bob, 22.6, 26.0 + bob, UMB_HANDLE)
        draw_hood_and_skull(c, 16.5 + ox, 12.6 + oy + bob * 0.5, "grin")
        # Falling raindrop glints sliding off umbrella canopy
        if f == 0:
            c.px(6, 15, (150, 220, 255, 255)); c.px(38, 17, (150, 220, 255, 255))
            c.px(4, 21, (150, 220, 255, 255)); c.px(39, 25, (150, 220, 255, 255))
        else:
            c.px(5, 19, (150, 220, 255, 255)); c.px(37, 22, (150, 220, 255, 255))
            c.px(3, 27, (150, 220, 255, 255)); c.px(40, 29, (150, 220, 255, 255))
    elif mode == "void":
        oy = 10
        draw_base_body(c, ox, oy, bob, f, False)
        draw_hood_and_skull(c, 16.5 + ox, 11.2 + oy + bob, "void")
        # Raised shrugging/creeping gloved hands on both sides (sticker 3!)
        dy = -f * 2
        c.capsule(9.5, 26.0 + oy, 7.2, 22.5 + oy + dy, 2.2, COAT_MD, COAT_HI, COAT_SH)
        c.capsule(31.5, 26.0 + oy, 33.8, 22.5 + oy + dy, 2.2, COAT_MD, COAT_HI, COAT_SH)
        c.ellipse(7.0, 20.8 + oy + dy, 2.8, 2.5, STRAP_MD, STRAP_HI, STRAP_SH)
        c.ellipse(34.0, 20.8 + oy + dy, 2.8, 2.5, STRAP_MD, STRAP_HI, STRAP_SH)
        # Claw fingers silhouettes
        for fx in (-2, 0, 2):
            c.px(7 + fx, 18.2 + oy + dy, STRAP_HI)
            c.px(34 + fx, 18.2 + oy + dy, STRAP_HI)
    elif mode == "hype":
        oy = 10
        draw_base_body(c, ox, oy, bob, f, True)
        draw_hood_and_skull(c, 16.5 + ox, 11.2 + oy + bob, "void")
        # Red speech bubble [=)] floating over face + wild red symbols around hood (sticker 4!)
        by = 19 + f * 2
        c.rect(14, by - 3, 27, by + 6, EMOTE_RED)
        c.tri(18, by + 6, 22, by + 6, 17, by + 10, EMOTE_RED)
        c.line(18, by - 1, 18, by + 2, OUTLINE)
        c.line(23, by - 1, 23, by + 2, OUTLINE)
        c.line(18, by + 4, 23, by + 4, OUTLINE)
        # Knife left, ! right, bomb below-left, heart mid-right, X bottom-right, G top-left
        c.tri(6, 10 + f * 2, 11, 19 + f * 2, 8, 20 + f * 2, EMOTE_RED)
        c.rect(31, 8 - f * 2, 36, 14 - f * 2, EMOTE_RED); c.px(33, 10 - f * 2, OUTLINE); c.px(33, 13 - f * 2, OUTLINE)
        c.ellipse(10, 30 - f, 3.0, 3.0, EMOTE_RED, EMOTE_HI, EMOTE_DK)
        c.ellipse(32, 22 + f, 2.2, 2.0, EMOTE_HI)
        c.line(34, 28 - f, 38, 32 - f, EMOTE_RED); c.line(38, 28 - f, 34, 32 - f, EMOTE_RED)
        c.ellipse(13, 9 - f * 2, 2.2, 2.2, EMOTE_HI); c.px(13, 9 - f * 2, OUTLINE)
    elif mode == "cross":
        oy = 10
        draw_base_body(c, ox, oy, bob, f, False)
        draw_hood_and_skull(c, 16.5 + ox, 11.2 + oy + bob, "shadow_grin")
        # Crossed twin crimson-stained blades held tight in front of chest (sticker 5!)
        sh = f * 1.5
        c.line(11, 36, 31 + sh, 18 - sh, BLADE_SH)
        c.line(12, 36, 32 + sh, 18 - sh, BLADE_BLOOD)
        c.line(13, 36, 32 + sh, 19 - sh, BLADE_HI)
        c.line(30, 36, 10 - sh, 18 - sh, BLADE_SH)
        c.line(29, 36, 9 - sh, 18 - sh, BLADE_BLOOD)
        c.line(28, 36, 9 - sh, 19 - sh, BLADE_HI)
        c.ellipse(13.0, 35.0, 3.0, 2.6, STRAP_MD, STRAP_HI, STRAP_SH)
        c.ellipse(28.0, 35.0, 3.0, 2.6, STRAP_MD, STRAP_HI, STRAP_SH)
        c.rect(25.2, 37.2, 30.8, 39.4, CUFF_MD)
        c.rect(10.2, 37.2, 15.8, 39.4, LAPEL_HI)
    elif mode == "flower":
        oy = 10
        draw_base_body(c, ox, oy, bob, f, True)
        draw_hood_and_skull(c, 16.5 + ox, 11.2 + oy + bob, "sad")
        dy = -f * 2
        c.capsule(28.0, 25.0 + oy, 30.0, 22.0 + oy + dy, 2.1, COAT_MD, COAT_HI, COAT_SH)
        c.ellipse(29.8, 21.8 + oy + dy, 2.6, 2.3, STRAP_MD, STRAP_HI, STRAP_SH)
        c.line(26.0, 25.8 + oy + dy, 36.2, 17.6 + oy + dy, FLOWER_STEM)
        c.ellipse(36.2, 16.8 + oy + dy, 3.2, 3.2, FLOWER_CTR)
        c.ellipse(37.4, 21.6 + oy + dy, 2.0, 3.0, FLOWER_PETAL, FLOWER_PETAL, FLOWER_PETAL_SH)
        c.ellipse(39.4, 20.6 + oy + dy, 1.3, 2.2, FLOWER_PETAL_SH)
    elif mode == "facepalm":
        oy = 10
        draw_base_body(c, ox, oy, bob, f, False)
        draw_hood_and_skull(c, 16.5 + ox, 11.2 + oy + bob, "void")
        dy = f * 2
        c.capsule(10.5, 29.0 + oy, 13.5, 20.5 + oy + dy, 2.3, COAT_MD, COAT_HI, COAT_SH)
        c.capsule(30.5, 29.0 + oy, 27.5, 20.5 + oy + dy, 2.3, COAT_MD, COAT_HI, COAT_SH)
        c.rect(10.8, 23.0 + oy + dy, 16.0, 25.2 + oy + dy, CUFF_MD)
        c.line(10.8, 23.0 + oy + dy, 16.0, 23.0 + oy + dy, CUFF_HI)
        for cl in range(3):
            c.ellipse(13.2 + (cl % 2), 26.2 + oy + dy + cl * 2.2, 1.0, 1.1, CHAIN_HI)
        c.rect(25.0, 23.0 + oy + dy, 30.2, 25.2 + oy + dy, LAPEL_HI)
        c.ellipse(14.5, 19.2 + oy + dy, 3.0, 3.0, STRAP_MD, STRAP_HI, STRAP_SH)
        c.ellipse(26.5, 19.2 + oy + dy, 3.0, 3.0, STRAP_MD, STRAP_HI, STRAP_SH)
    elif mode == "laugh":
        oy = 10
        draw_base_body(c, ox, oy, bob, f, False)
        draw_hood_and_skull(c, 16.5 + ox, 12.2 + oy + bob, "grin")
        dy = -f * 2
        c.capsule(9.5, 27.0 + oy, 13.0, 10.5 + oy + dy, 2.2, COAT_MD, COAT_HI, COAT_SH)
        c.capsule(31.5, 27.0 + oy, 28.0, 10.5 + oy + dy, 2.2, COAT_MD, COAT_HI, COAT_SH)
        c.rect(9.0, 16.0 + oy + dy, 14.5, 18.2 + oy + dy, CUFF_MD)
        c.line(9.0, 16.0 + oy + dy, 14.5, 16.0 + oy + dy, CUFF_HI)
        for cl in range(3):
            c.ellipse(10.8 - (cl % 2), 19.4 + oy + dy + cl * 2.2, 1.0, 1.1, CHAIN_HI)
        c.ellipse(16.0, 7.6 + oy + dy, 3.1, 2.6, STRAP_MD, STRAP_HI, STRAP_SH)
        c.ellipse(25.0, 7.6 + oy + dy, 3.1, 2.6, STRAP_MD, STRAP_HI, STRAP_SH)
        c.px(15, 6.2 + oy + dy, CUFF_HI); c.px(26, 6.2 + oy + dy, CUFF_HI)
    c.outline_with_violet_rim()
    return c.to_grid()

def build_bottle_png():
    c = Canvas(w=10, h=14)
    draw_bottle_sprite(c, 5.0, 7.2, 0.0)
    add = []
    for y in range(14):
        for x in range(10):
            if c.g[y][x] is not None: continue
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nc = c.get(x + dx, y + dy)
                if nc is not None and nc[3] > 200:
                    add.append((x, y)); break
    for x, y in add:
        c.g[y][x] = OUTLINE
    return c.to_grid()

def main():
    SPR.mkdir(parents=True, exist_ok=True)
    for m in ["idle_0", "idle_1", "ketchup_0", "ketchup_1", "ketchup_2"]:
        p = SPR / f"gg_watcher_{m}.png"
        write_png(p, W, H, build_watcher(m))
        print(f"wrote {p.name} ({W}x{H} RGBA)")
    bp = SPR / "gg_watcher_bottle.png"
    write_png(bp, 10, 14, build_bottle_png())
    print(f"wrote {bp.name} (10x14 RGBA)")
    for bm in ["rain", "void", "hype", "cross", "flower", "facepalm", "laugh"]:
        for f in (0, 1):
            p = SPR / f"gg_watcher_{bm}_{f}.png"
            write_png(p, BW, BH, build_bonus(bm, f))
            print(f"wrote {p.name} ({BW}x{BH} RGBA)")

if __name__ == "__main__":
    main()
