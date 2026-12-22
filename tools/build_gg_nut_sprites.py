#!/usr/bin/env python3
"""Generate ALL Sega Genesis 16-bit sprites for the Rift hero "ЩЕЛКУНЧИК / NUTCR4CK3R"
faithful to reference image-2.png & Forsaken Wiki Skin:C00lkidd/NUTCR4CK3R!

Outputs (Projekt/Assets/Sprites/):
- gg_nut_{pfx}{pose}.png  (32x34 RGBA8): 45 poses x 2 states (normal, low_ <50% HP) = 90 sprites
  * normal : scarlet double-breasted overcoat, white chest frogs & buttons, tall crimson shako hat
             w/ jagged peeling trim & silver diamond emblem, shadowed upper face w/ glowing white eye,
             red circular blush cheeks, black mustache lines, creepy tall grid-teeth nutcracker jaw,
             red/black belt w/ white 'CK' charm, white legs w/ grey side gears, tall black jackboots,
             wind-up crank key on back, giant gleaming silver cavalry saber w/ crimson D-guard!
  * low_   : HP < 50% (Undead Bells phase!) — darker cracked paint, BOTH wide glowing blank white eyes,
             crimson glitch rim & faint red-edged saber!
  * Extras : ram_0..3 (frenzied "НА ТАРАН!" saber-swinging sprint!), slash_0..1 (wide melee cleave!)
- gg_nut_gift.png (16x16 RGBA8): festive yellow 'CK' Christmas present drop (+4 HP)!
- gg_nut_face_{key}.png (24x24 RGBA8): 15 animated HUD portrait mugshots!
"""
import math
import struct
import zlib
from pathlib import Path

SPR = Path("Projekt/Assets/Sprites")
W, H = 32, 34

PAL = {
    "normal": dict(
        out=(24, 6, 12, 255),
        rim=(238, 28, 44, 255),
        coat_hi=(238, 36, 48, 255), coat_md=(184, 18, 32, 255), coat_sh=(112, 8, 20, 255),
        blk_hi=(46, 42, 52, 255), blk_md=(18, 14, 22, 255), blk_sh=(8, 6, 12, 255),
        wht_hi=(252, 252, 255, 255), wht_md=(216, 218, 224, 255), wht_sh=(142, 146, 158, 255),
        blade_hi=(250, 252, 255, 255), blade_md=(184, 188, 198, 255), blade_sh=(102, 106, 120, 255),
        blush=(255, 36, 46, 255),
        spark=(255, 240, 120, 255), spark2=(255, 58, 72, 255),
        bg_tint=(30, 8, 14, 255),
        both_eyes=False,
    ),
    "low_": dict(
        out=(38, 4, 10, 255),
        rim=(255, 26, 48, 255),
        coat_hi=(196, 22, 38, 255), coat_md=(128, 10, 24, 255), coat_sh=(68, 4, 14, 255),
        blk_hi=(38, 24, 34, 255), blk_md=(14, 8, 16, 255), blk_sh=(6, 2, 8, 255),
        wht_hi=(242, 232, 238, 255), wht_md=(186, 178, 190, 255), wht_sh=(112, 104, 118, 255),
        blade_hi=(255, 218, 224, 255), blade_md=(172, 152, 162, 255), blade_sh=(98, 36, 52, 255),
        blush=(255, 16, 36, 255),
        spark=(255, 42, 62, 255), spark2=(255, 240, 210, 255),
        bg_tint=(46, 6, 12, 255),
        both_eyes=True,
    ),
}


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

    def ellipse(self, cx, cy, rx, ry, col, hi=None, sh=None):
        for y in range(int(math.floor(cy - ry - 1)), int(math.ceil(cy + ry + 1)) + 1):
            for x in range(int(math.floor(cx - rx - 1)), int(math.ceil(cx + rx + 1)) + 1):
                dx, dy = x - cx, y - cy
                if (dx * dx) / max(0.2, rx * rx) + (dy * dy) / max(0.2, ry * ry) <= 1.0:
                    c = col
                    if hi is not None and sh is not None:
                        l = (-dx / max(1.0, rx)) * 0.4 + (-dy / max(1.0, ry)) * 0.6
                        c = hi if l > 0.35 else (sh if l < -0.35 else col)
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

    def outline(self, col, rim=None):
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
                    for dx, dy in ((-1, 0), (1, 0)):
                        if self.get(x + dx, y + dy) == col and y < self.h - 3:
                            radd.append((x, y))
                            break
            for x, y in radd:
                self.g[y][x] = rim

    def to_grid(self):
        return [[self.g[y][x] if self.g[y][x] is not None else (0, 0, 0, 0) for x in range(self.w)] for y in range(self.h)]


def draw_crank(c: C, p, bx, by, spin=0.0):
    # Signature wind-up crank key on his back!
    arm = math.sin(spin) * 2.2
    c.line(bx, by, bx - 4.0, by, p["coat_hi"])
    c.ellipse(bx - 4.6, by - arm, 1.3, 1.3, p["blk_md"], p["coat_hi"], p["blk_sh"])
    c.ellipse(bx - 4.6, by + arm, 1.3, 1.3, p["coat_md"], p["coat_hi"], p["blk_sh"])


def draw_saber(c: C, p, hx, hy, ang, length=14.0):
    # Iconic cavalry saber with curved crimson D-guard hilt!
    dx, dy = math.cos(ang), math.sin(ang)
    nx, ny = -dy, dx
    tx, ty = hx + dx * length, hy + dy * length
    # Blade (thick gleaming silver + white edge!)
    c.line(hx + dx * 2, hy + dy * 2, tx, ty, p["blade_sh"])
    c.line(hx + dx * 2 + nx * 0.9, hy + dy * 2 + ny * 0.9, tx + nx * 0.6, ty + ny * 0.6, p["blade_hi"])
    c.line(hx + dx * 2 - nx * 0.4, hy + dy * 2 - ny * 0.4, tx - nx * 0.3, ty - ny * 0.3, p["blade_md"])
    # Crimson D-guard hilt
    c.line(hx - nx * 2.2, hy - ny * 2.2, hx + nx * 2.4, hy + ny * 2.4, p["coat_hi"])
    c.px(hx - dx * 1.4, hy - dy * 1.4, p["blk_hi"])


def draw_boot(c: C, p, fx, fy):
    c.rect(fx - 2.6, fy - 2.4, fx + 2.8, fy + 1.0, p["blk_md"])
    c.line(fx - 1.5, fy - 1.0, fx + 1.5, fy - 1.0, p["wht_md"])
    c.line(fx - 2.6, fy + 1.0, fx + 2.8, fy + 1.0, p["rim"])


def draw_torso_ck(c: C, p, tx, ty):
    # Blocky double-breasted scarlet toy-soldier coat + white chest frogs + 'CK' belt!
    c.rect(tx - 4.4, ty - 3.8, tx + 4.4, ty + 3.2, p["coat_md"])
    c.line(tx - 4.4, ty - 3.8, tx + 4.4, ty - 3.8, p["coat_hi"])
    c.line(tx, ty - 3.5, tx, ty + 2.8, p["blk_md"])
    # White frogs & buttons
    for ry in (-2.0, -0.4, 1.2):
        c.px(tx - 1.8, ty + ry, p["wht_hi"])
        c.px(tx + 1.8, ty + ry, p["wht_hi"])
    # Epaulette shoulder arcs
    c.line(tx - 4.6, ty - 3.2, tx - 2.6, ty - 3.2, p["wht_md"])
    c.line(tx + 2.6, ty - 3.2, tx + 4.6, ty - 3.2, p["wht_md"])
    # Black belt with iconic white 'CK' charm!
    c.rect(tx - 4.6, ty + 2.2, tx + 4.6, ty + 3.8, p["blk_md"])
    c.line(tx - 1.6, ty + 2.4, tx + 1.6, ty + 2.4, p["wht_hi"])
    c.px(tx - 1.2, ty + 3.0, p["wht_hi"])
    c.px(tx + 1.0, ty + 3.0, p["wht_hi"])


def draw_head_nut(c: C, p, hx, hy, expr="idle", tilt=0.0):
    # Lower white nutcracker blocky face + upper shadowed black band
    c.rect(hx - 3.6, hy - 3.2, hx + 3.6, hy + 2.8, p["wht_md"])
    c.rect(hx - 3.6, hy - 3.4, hx + 3.6, hy - 0.6, p["blk_md"])
    # Iconic red circular blush cheeks!
    c.px(hx - 2.8, hy + 0.3, p["blush"])
    c.px(hx + 2.8, hy + 0.3, p["blush"])
    # Tall creepy grid teeth nutcracker grin!
    if expr == "open":
        c.rect(hx - 2.0, hy + 0.6, hx + 2.2, hy + 2.6, p["blk_sh"])
        c.line(hx - 2.0, hy + 0.6, hx + 2.2, hy + 0.6, p["wht_hi"])
        c.line(hx - 2.0, hy + 2.6, hx + 2.2, hy + 2.6, p["wht_hi"])
    elif expr == "ko":
        c.line(hx - 2.2, hy + 1.4, hx + 2.0, hy + 2.2, p["blk_md"])
    else:
        c.rect(hx - 1.8, hy + 0.8, hx + 2.0, hy + 2.4, p["wht_hi"])
        for gx in (-1, 0, 1):
            c.line(hx + gx, hy + 0.8, hx + gx, hy + 2.4, p["blk_md"])
        c.line(hx - 1.8, hy + 1.6, hx + 2.0, hy + 1.6, p["blk_md"])
    # Blank glowing white eyes peeking out of upper face shadow!
    if expr == "blink":
        c.line(hx - 2.0, hy - 1.8, hx + 2.4, hy - 1.8, p["wht_hi"])
    elif expr == "ko":
        c.line(hx + 0.4, hy - 2.6, hx + 2.4, hy - 1.0, p["wht_md"])
        c.line(hx + 2.4, hy - 2.6, hx + 0.4, hy - 1.0, p["wht_md"])
    else:
        c.rect(hx + 0.8, hy - 2.2, hx + 2.6, hy - 1.2, p["wht_hi"])
        if p["both_eyes"] or expr == "open":
            c.rect(hx - 2.4, hy - 2.2, hx - 0.6, hy - 1.2, p["wht_hi"])
    # Tall crimson shako hat w/ jagged peeling paint, visor & silver diamond emblem!
    c.rect(hx - 4.4, hy - 9.4 + tilt, hx + 4.4, hy - 3.6, p["coat_md"])
    c.line(hx - 4.4, hy - 9.4 + tilt, hx + 4.4, hy - 9.4 + tilt, p["blk_md"])
    # Visor brim pointing forward-right
    c.rect(hx - 2.4, hy - 4.0, hx + 5.6, hy - 3.0, p["blk_md"])
    c.line(hx - 2.0, hy - 3.0, hx + 5.2, hy - 3.0, p["rim"])
    # Iconic silver diamond hat plume emblem!
    c.tri(hx + 0.6, hy - 10.6 + tilt, hx - 1.4, hy - 6.6 + tilt, hx + 2.8, hy - 6.6 + tilt, p["wht_hi"])
    c.tri(hx + 0.6, hy - 4.2 + tilt, hx - 1.4, hy - 6.6 + tilt, hx + 2.8, hy - 6.6 + tilt, p["wht_md"])
    # Side rosette
    c.px(hx - 3.6, hy - 4.2, p["wht_hi"])


def build_pose(pose: str, state: str):
    p = PAL[state]
    c = C()
    expr = "idle"
    sp = p["spark"]
    sp2 = p["spark2"]

    def legs(lx, ly, rx, ry, hip_y=22.0):
        # White blocky legs + grey side gear detail + tall black jackboots!
        c.capsule(13.2, hip_y, lx, ly - 2.2, 2.0, p["wht_sh"])
        c.px(lx - 1.0, (hip_y + ly) * 0.5, p["blade_sh"])
        draw_boot(c, p, lx, ly)
        c.capsule(17.0, hip_y, rx, ry - 2.2, 2.1, p["wht_md"], p["wht_hi"], p["wht_sh"])
        c.px(rx + 1.0, (hip_y + ry) * 0.5, p["blade_sh"])
        draw_boot(c, p, rx, ry)

    if pose.startswith("idle_"):
        idx = int(pose[-1])
        bob = (0.0, 0.6, 1.0, 0.2)[idx]
        if idx == 3:
            expr = "blink"
        legs(12.2, 30.0, 18.4, 30.0, 22.0 + bob * 0.3)
        tx, ty = 15.2, 18.6 + bob
        draw_crank(c, p, tx - 4.2, ty + 0.2, spin=idx * 0.9)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx, ty - 6.8, expr=expr)
        # Right arm holding cavalry saber upright at the ready!
        c.capsule(tx + 3.8, ty - 1.8, tx + 6.4, ty + 1.6, 1.5, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx + 6.8, ty + 0.6, -1.35 + (0.05 if idx == 1 else 0.0), 14.5)

    elif pose.startswith("run_"):
        idx = int(pose[-1])
        rposes = [(9.0, 30.0, 21.0, 29.0, 0.0), (14.2, 30.0, 17.6, 28.5, 1.0),
                  (21.0, 29.0, 9.5, 30.0, 0.0), (17.2, 28.5, 14.0, 30.0, 1.0)]
        lx, ly, rx, ry, bob = rposes[idx]
        legs(lx, ly, rx, ry, 22.0 + bob)
        tx, ty = 15.6, 18.4 + bob
        draw_crank(c, p, tx - 4.4, ty + 0.4, spin=idx * 1.55)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx + 0.6, ty - 6.6, expr=expr, tilt=0.4 if idx in (1, 3) else 0.0)
        c.capsule(tx + 3.8, ty - 1.4, tx + 6.8, ty + 0.8, 1.5, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx + 7.2, ty + 0.2, -0.55 + (0.28 if idx in (0, 2) else -0.28), 14.5)

    elif pose.startswith("ram_"):
        # Frenzied "НА ТАРАН!" saber-swinging bull rush!
        idx = int(pose[-1])
        rposes = [(7.0, 30.0, 23.5, 28.5, 0.0), (13.0, 29.5, 18.5, 28.0, 0.8),
                  (23.5, 28.5, 7.5, 30.0, 0.0), (18.5, 28.0, 13.0, 29.5, 0.8)]
        lx, ly, rx, ry, bob = rposes[idx]
        legs(lx, ly, rx, ry, 22.2 + bob)
        tx, ty = 16.5, 18.2 + bob
        draw_crank(c, p, tx - 4.5, ty + 0.4, spin=idx * 2.2)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx + 1.5, ty - 6.4, expr="open", tilt=0.6)
        sang = (-0.95, 0.10, 0.72, -0.25)[idx]
        c.capsule(tx + 3.8, ty - 1.6, tx + 7.6, ty - 0.6, 1.6, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx + 7.8, ty - 0.6, sang, 15.8)

    elif pose.startswith("slash_") or pose == "dropkick_0":
        s1 = pose == "slash_1"
        legs(10.0, 30.0, 21.5, 29.5, 22.0)
        tx, ty = 16.2, 18.6
        draw_crank(c, p, tx - 4.4, ty + 0.4, spin=1.2 if s1 else 0.0)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx + 1.2, ty - 6.6, expr="open", tilt=0.4)
        c.capsule(tx + 3.6, ty - 1.8, tx + 7.8, ty + (1.6 if s1 else -1.8), 1.6, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx + 8.0, ty + (1.0 if s1 else -1.6), 0.35 if s1 else -0.55, 16.0)

    elif pose in ("jump_0", "fall_0", "double_jump_0", "double_jump_1", "double_jump_2", "double_jump_3"):
        falling = pose == "fall_0"
        legs(10.2, 27.6 if falling else 28.4, 20.4, 27.0 if falling else 25.4, 21.4)
        tx, ty = 15.2, 17.6
        draw_crank(c, p, tx - 4.2, ty + 0.2, spin=1.1 if falling else 2.2)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx + 0.5, ty - 6.6, expr=expr, tilt=-0.5 if not falling else 0.4)
        c.capsule(tx + 3.8, ty - 1.6, tx + 6.8, ty - (3.0 if not falling else 0.2), 1.5, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx + 7.0, ty - (2.8 if not falling else 0.4), -1.1 if not falling else -0.2, 14.0)

    elif pose == "crouch" or pose.startswith("kick_charge_"):
        bob = 2.6 if pose == "crouch" else 2.0
        idx = int(pose[-1]) if pose[-1].isdigit() else 0
        legs(10.5 + (idx % 2) * 1.5, 30.0, 20.2 - (idx % 2) * 1.5, 29.8, 22.8 + bob * 0.4)
        tx, ty = 15.4, 19.2 + bob
        draw_crank(c, p, tx - 4.4, ty + 0.2, spin=idx * 1.8)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx + 0.6, ty - 6.4, expr="open" if "charge" in pose else expr)
        # Saber cocked back ready for massive lunge!
        c.capsule(tx + 3.0, ty - 1.4, tx - 1.5, ty - 2.0, 1.5, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx - 1.2, ty - 2.2, -2.55, 13.5)

    elif pose.startswith("block") or pose.startswith("parry"):
        # Used for 15% passive auto-reflect clang / wind-up taunt!
        legs(11.0, 30.0, 19.6, 30.0, 22.0)
        tx, ty = 15.2, 18.6
        draw_crank(c, p, tx - 4.2, ty + 0.2, spin=1.6)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx, ty - 6.8, expr="open" if "hit" in pose or "parry" in pose else expr)
        c.capsule(tx + 3.6, ty - 1.4, tx + 6.4, ty - 2.8, 1.5, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx + 6.8, ty - 2.2, -1.52, 15.0)

    elif pose.startswith("hurt"):
        legs(11.0, 30.0, 20.5, 28.0, 22.0)
        tx, ty = 14.0, 18.6
        draw_crank(c, p, tx - 4.2, ty + 0.2, spin=0.4)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx - 1.0, ty - 6.8, expr="open", tilt=-0.8)
        c.capsule(tx + 3.6, ty - 1.4, tx + 7.2, ty - 3.6, 1.5, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx + 7.4, ty - 3.4, -2.2, 13.0)

    elif pose == "ko":
        legs(10.0, 30.0, 22.0, 29.0, 22.0)
        tx, ty = 13.8, 19.2
        draw_crank(c, p, tx - 4.2, ty + 0.4, spin=0.0)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx - 0.8, ty - 6.4, expr="ko", tilt=-1.0)
        c.capsule(tx + 3.6, ty - 1.2, tx + 7.0, ty + 2.4, 1.5, p["blk_md"], p["blk_hi"], p["blk_sh"])

    elif pose.startswith("victory_"):
        v1 = pose.endswith("1")
        legs(11.5, 30.0, 19.2, 30.0, 22.0)
        tx, ty = 15.2, 18.6 + (0.6 if v1 else 0.0)
        draw_crank(c, p, tx - 4.2, ty + 0.2, spin=0.8 if v1 else 0.0)
        draw_torso_ck(c, p, tx, ty)
        draw_head_nut(c, p, tx, ty - 6.8, expr="open" if v1 else "idle")
        # Triumphantly raised silver saber!
        c.capsule(tx + 3.6, ty - 1.6, tx + 6.4, ty - (6.8 if v1 else 4.2), 1.5, p["blk_md"], p["blk_hi"], p["blk_sh"])
        draw_saber(c, p, tx + 6.4, ty - (6.6 if v1 else 4.0), -1.52, 14.5)

    c.outline(p["out"], p["rim"])

    # Over-outline saber slash arcs & ramming sparks!
    if pose.startswith("ram_"):
        idx = int(pose[-1])
        arc_y = (10, 16, 22, 14)[idx]
        for dx in range(22, 31):
            c.px(dx, arc_y, (255, 255, 255, 255) if dx > 25 else sp)
            c.px(dx, arc_y + 2, sp2)
    elif pose.startswith("slash_") or pose == "dropkick_0":
        for dy in range(-6, 7):
            c.px(28 - abs(dy) // 2, 16 + dy, (255, 255, 255, 255) if abs(dy) <= 3 else sp)
            c.px(29 - abs(dy) // 2, 16 + dy, sp2)
    elif pose in ("block_hit", "block_hit_0", "parry_0"):
        for sx, sy in ((22, 11), (24, 15), (21, 19)):
            c.px(sx, sy, sp)
            c.px(sx + 1, sy - 1, (255, 255, 255, 255))
    return c.to_grid()


def build_gift():
    # Iconic Forsaken Wiki yellow 'CK' Christmas present drop (+4 HP)!
    c = C(w=16, h=16)
    c.rect(2, 5, 13, 13, (242, 198, 42, 255))
    c.rect(2, 5, 13, 6, (255, 232, 92, 255))
    c.rect(2, 12, 13, 13, (186, 128, 18, 255))
    c.rect(7, 5, 9, 13, (218, 24, 38, 255))
    c.rect(2, 8, 13, 10, (218, 24, 38, 255))
    c.ellipse(6.0, 3.5, 2.2, 1.5, (238, 36, 48, 255))
    c.ellipse(10.0, 3.5, 2.2, 1.5, (238, 36, 48, 255))
    c.px(8, 4, (255, 232, 92, 255))
    c.outline((24, 8, 12, 255), (255, 242, 148, 255))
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
    bg = p["bg_tint"]
    bg_d = (max(0, bg[0] - 8), max(0, bg[1] - 8), max(0, bg[2] - 8), 255)
    for y in range(24):
        for x in range(24):
            c.px(x, y, bg_d if y % 2 else bg)
    # Action backdrop streaks
    if expr in ("parry", "kick"):
        for yy, x0, x1 in ((3, 0, 14), (18, 2, 19)):
            c.line(x0, yy, x1, yy, p["spark"])
    elif expr == "hurt":
        for x0, y0, x1, y1 in ((0, 3, 5, 7), (23, 3, 18, 7), (0, 17, 5, 14)):
            c.line(x0, y0, x1, y1, p["spark2"])
    # Crimson tunic collar & white frogs
    c.rect(3, 18, 21, 23, p["coat_md"])
    c.line(3, 18, 21, 18, p["coat_hi"])
    c.px(8, 20, p["wht_hi"]); c.px(16, 20, p["wht_hi"])
    # Face box shifted dynamically on action expressions!
    ox = -1 if expr == "hurt" else (1 if expr in ("kick", "parry") else 0)
    oy = 1 if expr == "ko" else 0
    c.rect(6 + ox, 8 + oy, 18 + ox, 18 + oy, p["wht_md"])
    c.rect(6 + ox, 7 + oy, 18 + ox, 11 + oy, p["blk_md"])
    # Shako hat brim + red crown + silver diamond emblem!
    c.rect(5 + ox, 1 + oy, 19 + ox, 7 + oy, p["coat_md"])
    c.line(4 + ox, 7 + oy, 20 + ox, 7 + oy, p["blk_md"])
    c.tri(12 + ox, 0 + oy, 9 + ox, 4 + oy, 15 + ox, 4 + oy, p["wht_hi"])
    c.tri(12 + ox, 7 + oy, 9 + ox, 4 + oy, 15 + ox, 4 + oy, p["wht_md"])
    # Blush cheeks
    c.ellipse(8.2 + ox, 13.0 + oy, 1.3, 1.2, p["blush"])
    c.ellipse(15.8 + ox, 13.0 + oy, 1.3, 1.2, p["blush"])
    # Iconic grid teeth grin / screaming jaw!
    if expr in ("hurt", "kick"):
        c.rect(8 + ox, 13 + oy, 16 + ox, 18 + oy, p["blk_sh"])
        c.line(8 + ox, 13 + oy, 16 + ox, 13 + oy, p["wht_hi"])
        c.line(8 + ox, 17 + oy, 16 + ox, 17 + oy, p["wht_hi"])
    elif expr == "ko":
        c.line(8 + ox, 14 + oy, 16 + ox, 16 + oy, p["blk_md"])
    else:
        c.rect(8 + ox, 13 + oy, 16 + ox, 17 + oy, p["wht_hi"])
        for gx in (10, 12, 14):
            c.line(gx + ox, 13 + oy, gx + ox, 17 + oy, p["blk_md"])
        c.line(8 + ox, 15 + oy, 16 + ox, 15 + oy, p["blk_md"])
    # Glowing blank white eyes peeking out of upper black shadow!
    if expr == "idle_1":
        c.line(8 + ox, 9 + oy, 11 + ox, 9 + oy, p["wht_hi"])
        c.line(13 + ox, 9 + oy, 16 + ox, 9 + oy, p["wht_hi"])
    elif expr == "ko":
        c.line(13 + ox, 8 + oy, 16 + ox, 11 + oy, p["wht_md"])
        c.line(16 + ox, 8 + oy, 13 + ox, 11 + oy, p["wht_md"])
    else:
        c.rect(13 + ox, 8 + oy, 16 + ox, 10 + oy, p["wht_hi"])
        if p["both_eyes"] or expr in ("hurt", "kick", "parry"):
            c.rect(8 + ox, 8 + oy, 11 + ox, 10 + oy, p["wht_hi"])
    # Action overlays
    if expr == "parry" or expr == "block":
        c.line(19, 3, 22, 18, p["blade_hi"])
        c.px(21, 9, p["spark"]); c.px(22, 12, (255, 255, 255, 255))
    elif expr == "heal":
        for px, py in ((20, 4), (20, 6), (19, 5), (21, 5)):
            c.px(px, py, (255, 232, 92, 255))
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
