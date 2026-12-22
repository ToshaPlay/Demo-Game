#!/usr/bin/env python3
"""Generate Sega Genesis 16-bit sprites for the Rift hero "ЩЕЛКУНЧИК / NUTCR4CK3R"
faithful to reference image-2.png & Forsaken Wiki Skin:C00lkidd/NUTCR4CK3R!

Upgraded Iteration 68 Sega Genesis edition:
- Rich 5-stop crimson/ruby/maroon coat ramp + gleaming brass-gold trim & epaulets
- 2x2 ordered Bayer dithering on shako felt, wool coat, trousers, leather boots & steel blade
- Selective 16-bit rim lighting (crisp crimson side aura + bright specular edge catchlights)
- Dynamic sweeping crescent blade trails baked into slash_0..1, dropkick_0 & ram_0..3
- Detailed festive yellow 'CK' gift box (gg_nut_gift.png) & upgraded 24x24 HUD mugshots
"""
import math
import struct
import zlib
from pathlib import Path

SPR = Path("Projekt/Assets/Sprites")
W, H = 32, 34

BAYER2 = ((0, 2), (3, 1))

PAL = {
    "normal": dict(
        out=(18, 4, 14, 255),
        rim=(228, 30, 48, 255),
        rim_hi=(255, 118, 92, 255),
        coat_sp=(255, 86, 86, 255),
        coat_hi=(226, 34, 48, 255),
        coat_md=(172, 16, 34, 255),
        coat_sh=(108, 10, 28, 255),
        coat_dp=(62, 6, 20, 255),
        gold_hi=(255, 240, 142, 255),
        gold_md=(226, 174, 46, 255),
        gold_sh=(142, 86, 22, 255),
        blk_hi=(82, 74, 104, 255),
        blk_md=(30, 24, 42, 255),
        blk_sh=(12, 8, 20, 255),
        wht_hi=(254, 252, 255, 255),
        wht_md=(210, 214, 230, 255),
        wht_sh=(132, 138, 164, 255),
        wht_dp=(86, 92, 118, 255),
        blade_hi=(255, 255, 255, 255),
        blade_md=(192, 212, 238, 255),
        blade_sh=(104, 122, 158, 255),
        blush=(255, 42, 58, 255),
        blush_sh=(192, 16, 40, 255),
        spark=(255, 242, 128, 255),
        spark2=(255, 58, 76, 255),
        bg_hi=(48, 16, 32, 255),
        bg_md=(28, 8, 20, 255),
        bg_sh=(14, 4, 12, 255),
        both_eyes=False,
    ),
    "low_": dict(
        out=(24, 2, 12, 255),
        rim=(255, 28, 56, 255),
        rim_hi=(255, 168, 184, 255),
        coat_sp=(255, 72, 92, 255),
        coat_hi=(192, 22, 42, 255),
        coat_md=(126, 10, 28, 255),
        coat_sh=(74, 6, 20, 255),
        coat_dp=(40, 2, 12, 255),
        gold_hi=(232, 246, 255, 255),
        gold_md=(138, 182, 226, 255),
        gold_sh=(66, 92, 134, 255),
        blk_hi=(64, 34, 58, 255),
        blk_md=(22, 10, 24, 255),
        blk_sh=(8, 2, 10, 255),
        wht_hi=(246, 236, 248, 255),
        wht_md=(184, 174, 198, 255),
        wht_sh=(108, 98, 126, 255),
        wht_dp=(68, 58, 84, 255),
        blade_hi=(255, 236, 242, 255),
        blade_md=(186, 146, 168, 255),
        blade_sh=(108, 38, 62, 255),
        blush=(255, 18, 42, 255),
        blush_sh=(152, 8, 28, 255),
        spark=(255, 48, 72, 255),
        spark2=(220, 244, 255, 255),
        bg_hi=(64, 10, 24, 255),
        bg_md=(38, 6, 16, 255),
        bg_sh=(18, 2, 10, 255),
        both_eyes=True,
    ),
}


def bayer_pick(x, y, u, c0, c1):
    t = (BAYER2[int(y) & 1][int(x) & 1] + 0.5) / 4.0
    return c1 if u > t else c0


def write_png(path: Path, w: int, h: int, grid):
    def chunk(t, d):
        return struct.pack(">I4s", len(d), t) + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for x in range(w):
            r, g, b, a = grid[y][x]
            raw.extend((r, g, b, a))
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b""))


class C:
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

    def drect(self, x0, y0, x1, y1, c_hi, c_md, c_sh, horiz=True):
        """Sega Genesis 2x2-dithered shaded rectangle (top-left lit!)."""
        rx0, rx1 = int(round(x0)), int(round(x1))
        ry0, ry1 = int(round(y0)), int(round(y1))
        span_x = max(1, rx1 - rx0)
        span_y = max(1, ry1 - ry0)
        for y in range(ry0, ry1 + 1):
            for x in range(rx0, rx1 + 1):
                u = ((x - rx0) / span_x) * 0.55 + ((y - ry0) / span_y) * 0.45 if horiz else (y - ry0) / span_y
                if u < 0.42:
                    col = bayer_pick(x, y, u / 0.42, c_hi, c_md)
                else:
                    col = bayer_pick(x, y, (u - 0.42) / 0.58, c_md, c_sh)
                self.px(x, y, col)

    def ellipse(self, cx, cy, rx, ry, col, hi=None, sh=None):
        for y in range(int(math.floor(cy - ry - 1)), int(math.ceil(cy + ry + 1)) + 1):
            for x in range(int(math.floor(cx - rx - 1)), int(math.ceil(cx + rx + 1)) + 1):
                dx, dy = x - cx, y - cy
                if (dx * dx) / max(0.2, rx * rx) + (dy * dy) / max(0.2, ry * ry) <= 1.0:
                    c = col
                    if hi is not None and sh is not None:
                        l = (-dx / max(1.0, rx)) * 0.45 + (-dy / max(1.0, ry)) * 0.55
                        c = bayer_pick(x, y, l - 0.12, col, hi) if l > 0.12 else bayer_pick(x, y, -l - 0.10, col, sh)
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

    def outline(self, col, rim=None, rim_hi=None):
        add = []
        for y in range(self.h):
            for x in range(self.w):
                if self.g[y][x] is not None:
                    continue
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nc = self.get(x + dx, y + dy)
                    if nc is not None and nc[3] > 200:
                        add.append((x, y))
                        break
        for x, y in add:
            self.g[y][x] = col
        if rim is not None:
            radd = []
            for y in range(self.h):
                for x in range(self.w):
                    if self.g[y][x] is not None:
                        continue
                    hit_side = False
                    hit_top = self.get(x, y + 1) == col
                    for dx, dy in ((-1, 0), (1, 0)):
                        if self.get(x + dx, y + dy) == col and y < self.h - 3:
                            hit_side = True
                            break
                    if hit_side:
                        radd.append((x, y, rim_hi if (rim_hi and y < 12 and x > 14) else rim))
                    elif hit_top and rim_hi and 2 <= y <= 6 and x >= 11 and x <= 21:
                        radd.append((x, y, rim_hi))
            for x, y, rc in radd:
                self.g[y][x] = rc

    def to_grid(self):
        return [[self.g[y][x] if self.g[y][x] is not None else (0, 0, 0, 0) for x in range(self.w)] for y in range(self.h)]


def draw_crank(c: C, p, bx, by, spin=0.0):
    # Brass-rimmed wind-up crank key spinning on his back!
    arm = math.sin(spin) * 2.5
    c.line(bx, by, bx - 4.2, by, p["gold_md"])
    c.px(bx - 2.0, by - 0.6, p["gold_hi"])
    c.ellipse(bx - 4.8, by - arm, 1.4, 1.4, p["coat_md"], p["gold_hi"], p["coat_dp"])
    c.ellipse(bx - 4.8, by + arm, 1.4, 1.4, p["coat_sh"], p["coat_hi"], p["blk_sh"])


def draw_saber(c: C, p, hx, hy, ang, length=15.0):
    # Gleaming Sega Genesis cavalry saber: fuller groove, razor white edge & ornate brass/crimson D-guard!
    dx, dy = math.cos(ang), math.sin(ang)
    nx, ny = -dy, dx
    tx, ty = hx + dx * length, hy + dy * length
    # Shaded steel core + specular edge + dark spine
    c.line(hx + dx * 2, hy + dy * 2, tx, ty, p["blade_md"])
    c.line(hx + dx * 2 - nx * 0.9, hy + dy * 2 - ny * 0.9, tx - nx * 0.5, ty - ny * 0.5, p["blade_sh"])
    c.line(hx + dx * 2 + nx * 1.0, hy + dy * 2 + ny * 1.0, tx + nx * 0.6, ty + ny * 0.6, p["blade_hi"])
    # Specular glint flash mid-blade
    mx, my = hx + dx * (length * 0.62) + nx * 0.8, hy + dy * (length * 0.62) + ny * 0.8
    c.px(mx, my, (255, 255, 255, 255))
    # Ornate crimson & brass-gold knuckle guard
    c.line(hx - nx * 2.4, hy - ny * 2.4, hx + nx * 2.6, hy + ny * 2.6, p["gold_md"])
    c.px(hx + nx * 2.6, hy + ny * 2.6, p["gold_hi"])
    c.px(hx - nx * 2.4, hy - ny * 2.4, p["coat_hi"])
    c.px(hx - dx * 1.5, hy - dy * 1.5, p["gold_hi"])
    c.px(hx - dx * 2.4, hy - dy * 2.4, p["coat_sh"])


def draw_boot(c: C, p, fx, fy):
    # Glossy Sega Genesis jackboot with dithered leather sheen, white cuff seam & red sole rim!
    c.drect(fx - 2.6, fy - 2.5, fx + 2.8, fy + 1.0, p["blk_hi"], p["blk_md"], p["blk_sh"])
    c.line(fx - 1.8, fy - 1.2, fx + 1.8, fy - 1.2, p["wht_md"])
    c.px(fx - 1.2, fy - 1.4, p["wht_hi"])
    c.line(fx - 2.6, fy + 1.0, fx + 2.8, fy + 1.0, p["rim"])
    c.px(fx + 2.0, fy - 0.1, p["blk_hi"])


def draw_torso_ck(c: C, p, tx, ty):
    # Rich dithered double-breasted scarlet toy-soldier coat + brass buttons + gold epaulets + 'CK' belt!
    c.drect(tx - 4.6, ty - 3.8, tx + 4.6, ty + 3.2, p["coat_hi"], p["coat_md"], p["coat_sh"])
    c.line(tx - 4.2, ty - 3.8, tx + 4.2, ty - 3.8, p["coat_sp"])
    c.line(tx - 4.6, ty - 3.0, tx - 4.6, ty + 2.8, p["coat_dp"])
    c.line(tx, ty - 3.5, tx, ty + 2.8, p["blk_sh"])
    # Brass-trimmed white chest frogs & shining gold buttons
    for ry in (-2.0, -0.4, 1.2):
        c.line(tx - 2.4, ty + ry, tx - 1.2, ty + ry, p["wht_hi"])
        c.line(tx + 1.2, ty + ry, tx + 2.4, ty + ry, p["wht_md"])
        c.px(tx - 1.0, ty + ry, p["gold_hi"])
        c.px(tx + 1.0, ty + ry, p["gold_md"])
    # Gold braided shoulder epaulets!
    c.line(tx - 4.8, ty - 3.3, tx - 2.6, ty - 3.3, p["gold_hi"])
    c.line(tx - 4.6, ty - 2.4, tx - 2.8, ty - 2.4, p["gold_sh"])
    c.line(tx + 2.6, ty - 3.3, tx + 4.8, ty - 3.3, p["gold_hi"])
    c.line(tx + 2.8, ty - 2.4, tx + 4.6, ty - 2.4, p["gold_sh"])
    # Glossy black belt w/ gold-rimmed iconic white 'CK' buckle!
    c.drect(tx - 4.8, ty + 2.2, tx + 4.8, ty + 3.9, p["blk_hi"], p["blk_md"], p["blk_sh"], horiz=False)
    c.rect(tx - 1.8, ty + 2.1, tx + 1.8, ty + 3.9, p["gold_md"])
    c.rect(tx - 1.2, ty + 2.4, tx + 1.2, ty + 3.5, p["wht_hi"])
    c.px(tx, ty + 2.9, p["blk_md"])


def draw_head_nut(c: C, p, hx, hy, expr="idle", tilt=0.0):
    # Dithered ivory-white face + deep shadowed upper brow band
    c.drect(hx - 3.6, hy - 3.2, hx + 3.6, hy + 2.9, p["wht_hi"], p["wht_md"], p["wht_sh"])
    c.drect(hx - 3.6, hy - 3.4, hx + 3.6, hy - 0.6, p["blk_hi"], p["blk_md"], p["blk_sh"], horiz=False)
    # Glossy crimson blush circles w/ deep underside
    c.px(hx - 2.9, hy + 0.3, p["blush"])
    c.px(hx - 2.9, hy + 1.0, p["blush_sh"])
    c.px(hx + 2.9, hy + 0.3, p["blush"])
    c.px(hx + 2.9, hy + 1.0, p["blush_sh"])
    # Tall creepy Sega grid-teeth nutcracker grin!
    if expr == "open":
        c.rect(hx - 2.2, hy + 0.6, hx + 2.2, hy + 2.6, p["blk_sh"])
        c.line(hx - 2.0, hy + 0.6, hx + 2.0, hy + 0.6, p["wht_hi"])
        c.line(hx - 2.0, hy + 2.6, hx + 2.0, hy + 2.6, p["wht_md"])
        c.px(hx - 1.0, hy + 1.5, p["coat_sh"])
        c.px(hx + 1.0, hy + 1.5, p["coat_sh"])
    elif expr == "ko":
        c.line(hx - 2.2, hy + 1.4, hx + 2.0, hy + 2.2, p["blk_md"])
    else:
        c.rect(hx - 1.9, hy + 0.8, hx + 2.1, hy + 2.4, p["wht_hi"])
        for gx in (-1, 0, 1):
            c.line(hx + gx, hy + 0.8, hx + gx, hy + 2.4, p["blk_md"])
        c.line(hx - 1.9, hy + 1.6, hx + 2.1, hy + 1.6, p["blk_md"])
    # Blank glowing white eyes peeking out of upper face shadow!
    if expr == "blink":
        c.line(hx - 2.2, hy - 1.8, hx + 2.4, hy - 1.8, p["wht_hi"])
    elif expr == "ko":
        c.line(hx + 0.4, hy - 2.6, hx + 2.4, hy - 1.0, p["wht_md"])
        c.line(hx + 2.4, hy - 2.6, hx + 0.4, hy - 1.0, p["wht_md"])
    else:
        c.rect(hx + 0.8, hy - 2.2, hx + 2.6, hy - 1.2, (255, 255, 255, 255))
        if p["both_eyes"] or expr == "open":
            c.rect(hx - 2.4, hy - 2.2, hx - 0.6, hy - 1.2, (255, 255, 255, 255))
    # Tall crimson shako hat w/ dithered wool felt, gold braid, glossy visor & faceted silver diamond!
    c.drect(hx - 4.5, hy - 9.5 + tilt, hx + 4.5, hy - 3.6, p["coat_hi"], p["coat_md"], p["coat_sh"])
    c.line(hx - 4.5, hy - 9.5 + tilt, hx + 4.5, hy - 9.5 + tilt, p["gold_md"])
    c.line(hx - 4.2, hy - 9.4 + tilt, hx + 0.8, hy - 9.4 + tilt, p["gold_hi"])
    c.line(hx - 4.5, hy - 8.4 + tilt, hx + 4.5, hy - 8.4 + tilt, p["coat_dp"])
    # Patent-leather visor brim pointing forward-right
    c.drect(hx - 2.4, hy - 4.0, hx + 5.8, hy - 3.0, p["blk_hi"], p["blk_md"], p["blk_sh"], horiz=False)
    c.line(hx - 2.0, hy - 3.0, hx + 5.2, hy - 3.0, p["rim"])
    # Faceted silver diamond plume emblem w/ specular top glint!
    c.tri(hx + 0.6, hy - 10.8 + tilt, hx - 1.6, hy - 6.6 + tilt, hx + 2.9, hy - 6.6 + tilt, p["blade_hi"])
    c.tri(hx + 0.6, hy - 4.2 + tilt, hx - 1.6, hy - 6.6 + tilt, hx + 2.9, hy - 6.6 + tilt, p["wht_sh"])
    c.px(hx + 0.4, hy - 9.0 + tilt, (255, 255, 255, 255))
    # Gold side rosette button
    c.px(hx - 3.6, hy - 4.2, p["gold_hi"])


def build_pose(pose: str, state: str):
    p = PAL[state]
    c = C()
    expr = "idle"
    sp = p["spark"]
    sp2 = p["spark2"]

    def legs(lx, ly, rx, ry, hip_y=22.0):
        c.capsule(13.2, hip_y, lx, ly - 2.2, 2.0, p["wht_sh"], p["wht_md"], p["wht_dp"])
        c.px(lx - 1.0, (hip_y + ly) * 0.5, p["gold_sh"])
        draw_boot(c, p, lx, ly)
        c.capsule(17.0, hip_y, rx, ry - 2.2, 2.1, p["wht_md"], p["wht_hi"], p["wht_sh"])
        c.px(rx + 1.0, (hip_y + ry) * 0.5, p["gold_md"])
        draw_boot(c, p, rx, ry)

    if pose.startswith("idle_"):
        idx = int(pose[-1])
        bob = (0.0, 0.6, 1.0, 0.2)[idx]
        if idx == 3:
            expr = "blink"
        legs(12.2, 30.0, 18.4, 30.0, 22.0 + bob * 0.3)
        tx, ty = 15.2, 18.6 + bob
        draw_crank(c, p, tx - 4.4, ty + 0.2, spin=idx * 0.9)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx, ty - 6.8, expr=expr)
        c.capsule(tx + 3.8, ty - 1.8, tx + 6.4, ty + 1.6, 1.5, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx + 6.8, ty + 0.6, -1.35 + (0.05 if idx == 1 else 0.0), 15.0)

    elif pose.startswith("run_"):
        idx = int(pose[-1])
        rposes = [(9.0, 30.0, 21.0, 29.0, 0.0), (14.2, 30.0, 17.6, 28.5, 1.0),
                  (21.0, 29.0, 9.5, 30.0, 0.0), (17.2, 28.5, 14.0, 30.0, 1.0)]
        lx, ly, rx, ry, bob = rposes[idx]
        legs(lx, ly, rx, ry, 22.0 + bob)
        tx, ty = 15.6, 18.4 + bob
        draw_crank(c, p, tx - 4.6, ty + 0.4, spin=idx * 1.55)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx + 0.6, ty - 6.6, expr=expr, tilt=0.4 if idx in (1, 3) else 0.0)
        c.capsule(tx + 3.8, ty - 1.4, tx + 6.8, ty + 0.8, 1.5, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx + 7.2, ty + 0.2, -0.55 + (0.28 if idx in (0, 2) else -0.28), 15.0)

    elif pose.startswith("ram_"):
        idx = int(pose[-1])
        rposes = [(7.0, 30.0, 23.5, 28.5, 0.0), (13.0, 29.5, 18.5, 28.0, 0.8),
                  (23.5, 28.5, 7.5, 30.0, 0.0), (18.5, 28.0, 13.0, 29.5, 0.8)]
        lx, ly, rx, ry, bob = rposes[idx]
        legs(lx, ly, rx, ry, 22.2 + bob)
        tx, ty = 16.5, 18.2 + bob
        draw_crank(c, p, tx - 4.6, ty + 0.4, spin=idx * 2.2)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx + 1.5, ty - 6.4, expr="open", tilt=0.6)
        sang = (-0.95, 0.10, 0.72, -0.25)[idx]
        c.capsule(tx + 3.8, ty - 1.6, tx + 7.6, ty - 0.6, 1.6, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx + 7.8, ty - 0.6, sang, 16.0)

    elif pose.startswith("slash_") or pose == "dropkick_0":
        s1 = pose == "slash_1"
        legs(10.0, 30.0, 21.5, 29.5, 22.0)
        tx, ty = 16.2, 18.6
        draw_crank(c, p, tx - 4.5, ty + 0.4, spin=1.2 if s1 else 0.0)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx + 1.2, ty - 6.6, expr="open", tilt=0.4)
        c.capsule(tx + 3.6, ty - 1.8, tx + 7.8, ty + (1.6 if s1 else -1.8), 1.6, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx + 8.0, ty + (1.0 if s1 else -1.6), 0.35 if s1 else -0.55, 16.2)

    elif pose in ("jump_0", "fall_0", "double_jump_0", "double_jump_1", "double_jump_2", "double_jump_3"):
        falling = pose == "fall_0"
        legs(10.2, 27.6 if falling else 28.4, 20.4, 27.0 if falling else 25.4, 21.4)
        tx, ty = 15.2, 17.6
        draw_crank(c, p, tx - 4.4, ty + 0.2, spin=1.1 if falling else 2.2)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx + 0.5, ty - 6.6, expr=expr, tilt=-0.5 if not falling else 0.4)
        c.capsule(tx + 3.8, ty - 1.6, tx + 6.8, ty - (3.0 if not falling else 0.2), 1.5, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx + 7.0, ty - (2.8 if not falling else 0.4), -1.1 if not falling else -0.2, 14.5)

    elif pose == "crouch" or pose.startswith("kick_charge_"):
        bob = 2.6 if pose == "crouch" else 2.0
        idx = int(pose[-1]) if pose[-1].isdigit() else 0
        legs(10.5 + (idx % 2) * 1.5, 30.0, 20.2 - (idx % 2) * 1.5, 29.8, 22.8 + bob * 0.4)
        tx, ty = 15.4, 19.2 + bob
        draw_crank(c, p, tx - 4.5, ty + 0.2, spin=idx * 1.8)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx + 0.6, ty - 6.4, expr="open" if "charge" in pose else expr)
        c.capsule(tx + 3.0, ty - 1.4, tx - 1.5, ty - 2.0, 1.5, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx - 1.2, ty - 2.2, -2.55, 13.8)

    elif pose.startswith("block") or pose.startswith("parry"):
        legs(11.0, 30.0, 19.6, 30.0, 22.0)
        tx, ty = 15.2, 18.6
        draw_crank(c, p, tx - 4.4, ty + 0.2, spin=1.6)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx, ty - 6.8, expr="open" if "hit" in pose or "parry" in pose else expr)
        c.capsule(tx + 3.6, ty - 1.4, tx + 6.4, ty - 2.8, 1.5, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx + 6.8, ty - 2.2, -1.52, 15.2)

    elif pose.startswith("hurt"):
        legs(11.0, 30.0, 20.5, 28.0, 22.0)
        tx, ty = 14.0, 18.6
        draw_crank(c, p, tx - 4.4, ty + 0.2, spin=0.4)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx - 1.0, ty - 6.8, expr="open", tilt=-0.8)
        c.capsule(tx + 3.6, ty - 1.4, tx + 7.2, ty - 3.6, 1.5, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx + 7.4, ty - 3.4, -2.2, 13.4)

    elif pose == "ko":
        legs(10.0, 30.0, 22.0, 29.0, 22.0)
        tx, ty = 13.8, 19.2
        draw_crank(c, p, tx - 4.4, ty + 0.4, spin=0.0)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx - 0.8, ty - 6.4, expr="ko", tilt=-1.0)
        c.capsule(tx + 3.6, ty - 1.2, tx + 7.0, ty + 2.4, 1.5, p["blk_md"], p["blk_hi"], p["blk_sh"])

    elif pose.startswith("victory_"):
        v1 = pose.endswith("1")
        legs(11.5, 30.0, 19.2, 30.0, 22.0)
        tx, ty = 15.2, 18.6 + (0.6 if v1 else 0.0)
        draw_crank(c, p, tx - 4.4, ty + 0.2, spin=0.8 if v1 else 0.0)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx, ty - 6.8, expr="open" if v1 else "idle")
        c.capsule(tx + 3.6, ty - 1.6, tx + 6.4, ty - (6.8 if v1 else 4.2), 1.5, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx + 6.4, ty - (6.6 if v1 else 4.0), -1.52, 14.8)

    c.outline(p["out"], p["rim"], p["rim_hi"])

    # Punchy over-outline Sega blade swoosh trails!
    if pose.startswith("ram_"):
        idx = int(pose[-1])
        arc_y = (10, 16, 22, 13)[idx]
        for dx in range(21, 32):
            c.px(dx, arc_y, (255, 255, 255, 255) if dx > 25 else sp)
            c.px(dx, arc_y + 1, sp2)
            if dx > 26:
                c.px(dx, arc_y - 1, p["gold_hi"])
    elif pose.startswith("slash_") or pose == "dropkick_0":
        for dy in range(-8, 9):
            curve_x = 29 - (dy * dy) // 14
            c.px(curve_x, 16 + dy, (255, 255, 255, 255) if abs(dy) <= 4 else sp)
            c.px(curve_x + 1, 16 + dy, sp2)
            if abs(dy) <= 2:
                c.px(curve_x - 1, 16 + dy, p["gold_hi"])
    elif pose in ("block_hit", "block_hit_0", "parry_0"):
        for sx, sy in ((22, 10), (25, 15), (21, 20)):
            c.px(sx, sy, sp)
            c.px(sx + 1, sy - 1, (255, 255, 255, 255))
    return c.to_grid()


def build_gift():
    # Rich 16-bit Sega festive yellow 'CK' Christmas present (+1 HP / +15 EN)!
    c = C(w=16, h=16)
    c.drect(2, 5, 13, 13, (255, 232, 92, 255), (236, 182, 34, 255), (172, 108, 16, 255))
    c.line(2, 5, 13, 5, (255, 252, 182, 255))
    c.drect(7, 5, 9, 13, (242, 42, 56, 255), (192, 18, 34, 255), (120, 8, 22, 255), horiz=False)
    c.drect(2, 8, 13, 10, (242, 42, 56, 255), (192, 18, 34, 255), (120, 8, 22, 255))
    c.ellipse(5.8, 3.4, 2.3, 1.5, (226, 30, 44, 255), (255, 108, 96, 255), (124, 10, 26, 255))
    c.ellipse(10.2, 3.4, 2.3, 1.5, (226, 30, 44, 255), (255, 108, 96, 255), (124, 10, 26, 255))
    c.px(8, 4, (255, 242, 138, 255))
    c.px(4, 7, (255, 255, 224, 255))
    c.outline((22, 6, 14, 255), (255, 240, 142, 255))
    return c.to_grid()


def build_nut_face(key: str):
    if key == "ko":
        state, expr = "low_", "ko"
    elif key.startswith("low_"):
        state, expr = "low_", key[4:]
    else:
        state, expr = "normal", key
    p = PAL[state]
    c = C(w=24, h=24)
    # 16-bit Sega dithered radial vignette backdrop!
    for y in range(24):
        for x in range(24):
            dist = math.hypot((x - 11.5) / 13.0, (y - 11.5) / 13.0)
            if dist < 0.62:
                c.px(x, y, bayer_pick(x, y, dist / 0.62, p["bg_hi"], p["bg_md"]))
            else:
                c.px(x, y, bayer_pick(x, y, min(1.0, (dist - 0.62) / 0.55), p["bg_md"], p["bg_sh"]))
    if expr in ("parry", "kick"):
        for yy, x0, x1 in ((3, 0, 14), (18, 2, 19)):
            c.line(x0, yy, x1, yy, p["spark"])
    elif expr == "hurt":
        for x0, y0, x1, y1 in ((0, 3, 5, 7), (23, 3, 18, 7), (0, 17, 5, 14)):
            c.line(x0, y0, x1, y1, p["spark2"])
    # Crimson tunic collar w/ dither & gold buttons!
    c.drect(3, 18, 21, 23, p["coat_hi"], p["coat_md"], p["coat_sh"])
    c.line(3, 18, 21, 18, p["coat_sp"])
    c.line(5, 19, 8, 19, p["gold_hi"]); c.line(16, 19, 19, 19, p["gold_md"])
    c.px(8, 21, p["wht_hi"]); c.px(16, 21, p["wht_md"])
    # Face box shifted dynamically on action expressions!
    ox = -1 if expr == "hurt" else (1 if expr in ("kick", "parry") else 0)
    oy = 1 if expr == "ko" else 0
    c.drect(6 + ox, 8 + oy, 18 + ox, 18 + oy, p["wht_hi"], p["wht_md"], p["wht_sh"])
    c.drect(6 + ox, 7 + oy, 18 + ox, 11 + oy, p["blk_hi"], p["blk_md"], p["blk_sh"], horiz=False)
    # Tall shako hat w/ dithered crimson felt, gold braid & silver diamond emblem!
    c.drect(5 + ox, 1 + oy, 19 + ox, 7 + oy, p["coat_hi"], p["coat_md"], p["coat_sh"])
    c.line(5 + ox, 1 + oy, 19 + ox, 1 + oy, p["gold_md"])
    c.line(5 + ox, 1 + oy, 12 + ox, 1 + oy, p["gold_hi"])
    c.line(4 + ox, 7 + oy, 20 + ox, 7 + oy, p["blk_sh"])
    c.tri(12 + ox, 0 + oy, 9 + ox, 4 + oy, 15 + ox, 4 + oy, p["blade_hi"])
    c.tri(12 + ox, 7 + oy, 9 + ox, 4 + oy, 15 + ox, 4 + oy, p["wht_sh"])
    c.px(12 + ox, 2 + oy, (255, 255, 255, 255))
    # Shaded blush cheeks
    c.ellipse(8.2 + ox, 13.0 + oy, 1.4, 1.2, p["blush"], p["coat_sp"], p["blush_sh"])
    c.ellipse(15.8 + ox, 13.0 + oy, 1.4, 1.2, p["blush"], p["coat_sp"], p["blush_sh"])
    # Grid teeth grin / screaming jaw!
    if expr in ("hurt", "kick"):
        c.rect(8 + ox, 13 + oy, 16 + ox, 18 + oy, p["blk_sh"])
        c.line(8 + ox, 13 + oy, 16 + ox, 13 + oy, p["wht_hi"])
        c.line(8 + ox, 17 + oy, 16 + ox, 17 + oy, p["wht_md"])
    elif expr == "ko":
        c.line(8 + ox, 14 + oy, 16 + ox, 16 + oy, p["blk_md"])
    else:
        c.rect(8 + ox, 13 + oy, 16 + ox, 17 + oy, p["wht_hi"])
        for gx in (10, 12, 14):
            c.line(gx + ox, 13 + oy, gx + ox, 17 + oy, p["blk_md"])
        c.line(8 + ox, 15 + oy, 16 + ox, 15 + oy, p["blk_md"])
    # Blank glowing white eyes
    if expr == "idle_1":
        c.line(8 + ox, 9 + oy, 11 + ox, 9 + oy, (255, 255, 255, 255))
        c.line(13 + ox, 9 + oy, 16 + ox, 9 + oy, (255, 255, 255, 255))
    elif expr == "ko":
        c.line(13 + ox, 8 + oy, 16 + ox, 11 + oy, p["wht_md"])
        c.line(16 + ox, 8 + oy, 13 + ox, 11 + oy, p["wht_md"])
    else:
        c.rect(13 + ox, 8 + oy, 16 + ox, 10 + oy, (255, 255, 255, 255))
        if p["both_eyes"] or expr in ("hurt", "kick", "parry"):
            c.rect(8 + ox, 8 + oy, 11 + ox, 10 + oy, (255, 255, 255, 255))
    # Action overlays
    if expr in ("parry", "block"):
        c.line(19, 3, 22, 18, p["blade_hi"])
        c.px(21, 9, p["spark"]); c.px(22, 12, (255, 255, 255, 255))
    elif expr == "heal":
        for px, py in ((20, 4), (20, 6), (19, 5), (21, 5)):
            c.px(px, py, (255, 236, 108, 255))
    if state == "low_":
        c.px(2, 5, p["rim"]); c.px(21, 19, p["rim"])
    return c.to_grid()


def main():
    SPR.mkdir(parents=True, exist_ok=True)
    poses = [
        "idle_0", "idle_1", "idle_2", "idle_3",
        "run_0", "run_1", "run_2", "run_3",
        "jump_0", "fall_0", "crouch",
        "double_jump_0", "double_jump_1", "double_jump_2", "double_jump_3",
        "dropkick_0",
        "kick_charge_walk_0", "kick_charge_walk_1", "kick_charge_walk_2", "kick_charge_walk_3",
        "kick_charge_air_0", "kick_charge_air_1",
        "hurt", "hurt_0", "hurt_1",
        "block", "block_hit", "block_hit_0", "block_hit_1", "block_hit_2",
        "block_walk_0", "block_walk_1", "block_walk_2", "block_walk_3",
        "parry_0", "parry_1", "ko", "victory_0", "victory_1",
        "ram_0", "ram_1", "ram_2", "ram_3",
        "slash_0", "slash_1",
    ]
    cnt = 0
    for state in ("normal", "low_"):
        pfx = "" if state == "normal" else state
        for pose in poses:
            write_png(SPR / f"gg_nut_{pfx}{pose}.png", W, H, build_pose(pose, state))
            cnt += 1
    write_png(SPR / "gg_nut_gift.png", 16, 16, build_gift())
    cnt += 1
    print(f"wrote {cnt} gg_nut_*.png sprites")
    fkeys = [
        "idle_0", "idle_1", "hurt", "block", "parry", "kick", "heal",
        "low_0", "low_1", "low_hurt", "low_block", "low_parry", "low_kick", "low_heal", "ko",
    ]
    for fk in fkeys:
        write_png(SPR / f"gg_nut_face_{fk}.png", 24, 24, build_nut_face(fk))
    print(f"wrote {len(fkeys)} gg_nut_face_*.png mugshots (24x24 RGBA)")


if __name__ == "__main__":
    main()
