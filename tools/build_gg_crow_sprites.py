#!/usr/bin/env python3
"""Generate ALL 158 Sega Genesis 16-bit sprites for the unlockable CROW ("ВОРОН / CROW.EXE") Rift hero skin
faithful to reference 0cf22551-6593-419a-911f-ccbfc7466615.jpg, PLUS all 27 24x24 HUD face mugshots!

Outputs (Projekt/Assets/Sprites/):
- gg_crow_{pfx}{pose}.png  (32x34 RGBA): 39 poses x 4 states (normal, low_, ls_, ls_low_) = 156 PNGs
  * normal  : iconic slate-teal bird warrior, cyan eye + black/red eye, gold beak, crimson scarf,
              brown leather gauntlets & belt w/ gold buckle, olive trousers, rust boots w/ cream fur cuffs
  * low_    : BOTH eyes become black sockets with glowing red pupils! Bruised darker tone + blood specks
  * ls_     : Demonic EXE version! Obsidian-black plumage, weeping crimson tears, glowing red eye dots,
              blood-crimson tattered scarf & jagged scarlet aura rim
  * ls_low_ : Ultra-corrupted EXE glitch state with crackling scarlet static & blazing red eyes
- gg_crow_ls_aura_0.png, gg_crow_ls_aura_1.png (32x34 RGBA): obsidian-scarlet EXE aura overlays
- gg_crow_face_{key}.png (24x24 RGBA): all 27 animated HUD portraits!
"""
import math
import struct
import zlib
from pathlib import Path

SPR = Path("Projekt/Assets/Sprites")
W, H = 32, 34

OUTLINE = (16, 12, 24, 255)
EXE_OUT = (38, 6, 14, 255)
EXE_RIM = (255, 32, 60, 255)

# Reference palettes (sampled from 0cf22551-6593-419a-911f-ccbfc7466615.jpg)
PAL = {
    "normal": dict(
        out=OUTLINE,
        fe_hi=(76, 124, 146, 255), fe_md=(42, 74, 94, 255), fe_sh=(22, 42, 58, 255),
        tunic_hi=(64, 108, 128, 255), tunic_md=(38, 68, 88, 255), tunic_sh=(22, 38, 56, 255),
        scarf_hi=(212, 52, 46, 255), scarf_md=(152, 28, 28, 255), scarf_sh=(92, 16, 22, 255),
        beak_hi=(255, 226, 72, 255), beak_md=(236, 178, 26, 255), beak_sh=(156, 98, 18, 255),
        glove_hi=(116, 96, 82, 255), glove_md=(78, 62, 54, 255), glove_sh=(46, 36, 34, 255),
        pants_hi=(128, 92, 48, 255), pants_md=(96, 66, 34, 255), pants_sh=(60, 36, 26, 255),
        fur_hi=(222, 206, 172, 255), fur_sh=(154, 138, 106, 255),
        boot_hi=(148, 68, 42, 255), boot_md=(96, 36, 32, 255), boot_sh=(56, 20, 26, 255),
        buckle=(255, 212, 66, 255),
        eye_mode="asym", tear=None, spark=(98, 236, 255, 255), spark2=(255, 214, 72, 255),
        bg_tint=(18, 24, 38, 255), rim=None,
    ),
    "low_": dict(
        out=(24, 10, 18, 255),
        fe_hi=(64, 96, 118, 255), fe_md=(34, 54, 74, 255), fe_sh=(18, 28, 44, 255),
        tunic_hi=(54, 82, 102, 255), tunic_md=(30, 50, 68, 255), tunic_sh=(18, 28, 44, 255),
        scarf_hi=(204, 42, 46, 255), scarf_md=(138, 22, 26, 255), scarf_sh=(76, 12, 20, 255),
        beak_hi=(242, 204, 62, 255), beak_md=(208, 152, 24, 255), beak_sh=(132, 78, 18, 255),
        glove_hi=(104, 80, 72, 255), glove_md=(68, 50, 46, 255), glove_sh=(40, 28, 28, 255),
        pants_hi=(112, 76, 42, 255), pants_md=(82, 54, 30, 255), pants_sh=(50, 28, 22, 255),
        fur_hi=(196, 178, 152, 255), fur_sh=(132, 116, 94, 255),
        boot_hi=(136, 56, 38, 255), boot_md=(84, 28, 28, 255), boot_sh=(48, 14, 22, 255),
        buckle=(228, 182, 54, 255),
        eye_mode="both_red", tear=None, spark=(255, 68, 86, 255), spark2=(255, 198, 72, 255),
        bg_tint=(38, 14, 22, 255), rim=None,
    ),
    "ls_": dict(
        out=EXE_OUT,
        fe_hi=(68, 28, 46, 255), fe_md=(26, 12, 24, 255), fe_sh=(10, 4, 14, 255),
        tunic_hi=(76, 22, 34, 255), tunic_md=(36, 12, 24, 255), tunic_sh=(14, 4, 14, 255),
        scarf_hi=(255, 42, 68, 255), scarf_md=(188, 12, 34, 255), scarf_sh=(98, 4, 18, 255),
        beak_hi=(222, 186, 124, 255), beak_md=(166, 114, 72, 255), beak_sh=(86, 44, 36, 255),
        glove_hi=(96, 24, 38, 255), glove_md=(52, 12, 24, 255), glove_sh=(22, 4, 14, 255),
        pants_hi=(68, 24, 36, 255), pants_md=(38, 12, 24, 255), pants_sh=(18, 6, 16, 255),
        fur_hi=(184, 52, 74, 255), fur_sh=(98, 18, 34, 255),
        boot_hi=(196, 24, 48, 255), boot_md=(112, 10, 26, 255), boot_sh=(44, 4, 14, 255),
        buckle=(255, 58, 72, 255),
        eye_mode="exe", tear=(212, 14, 36, 255), spark=(255, 42, 68, 255), spark2=(255, 220, 120, 255),
        bg_tint=(42, 6, 14, 255), rim=(212, 18, 44, 255),
    ),
    "ls_low_": dict(
        out=(62, 4, 14, 255),
        fe_hi=(92, 18, 36, 255), fe_md=(20, 6, 16, 255), fe_sh=(8, 2, 10, 255),
        tunic_hi=(112, 14, 32, 255), tunic_md=(34, 6, 18, 255), tunic_sh=(12, 2, 10, 255),
        scarf_hi=(255, 76, 76, 255), scarf_md=(214, 10, 32, 255), scarf_sh=(112, 2, 16, 255),
        beak_hi=(255, 198, 142, 255), beak_md=(184, 88, 64, 255), beak_sh=(96, 26, 26, 255),
        glove_hi=(132, 20, 40, 255), glove_md=(62, 8, 22, 255), glove_sh=(24, 2, 12, 255),
        pants_hi=(86, 16, 32, 255), pants_md=(42, 8, 20, 255), pants_sh=(18, 2, 12, 255),
        fur_hi=(224, 48, 72, 255), fur_sh=(112, 10, 28, 255),
        boot_hi=(236, 26, 52, 255), boot_md=(128, 8, 26, 255), boot_sh=(50, 2, 14, 255),
        buckle=(255, 220, 96, 255),
        eye_mode="exe_rage", tear=(255, 28, 52, 255), spark=(255, 36, 56, 255), spark2=(255, 255, 210, 255),
        bg_tint=(58, 4, 12, 255), rim=(255, 32, 60, 255),
    ),
}

SOCK = (12, 8, 18, 255)
RED_GLOW = (255, 28, 46, 255)
RED_CORE = (255, 180, 170, 255)
EYE_WHT = (248, 252, 255, 255)
CYAN_IRIS = (62, 202, 255, 255)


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
                        l = (-dx / max(1.0, rx)) * 0.5 + (-dy / max(1.0, ry)) * 0.6
                        c = hi if l > 0.4 else (sh if l < -0.35 else col)
                    self.px(x, y, c)

    def capsule(self, x0, y0, x1, y1, r, col, hi=None, sh=None):
        steps = int(max(abs(x1 - x0), abs(y1 - y0), 1) * 2) + 1
        for i in range(steps):
            u = i / max(1, steps - 1)
            self.ellipse(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, r, r, col, hi, sh)

    def line(self, x0, y0, x1, y1, col):
        steps = int(max(abs(x1 - x0), abs(y1 - y0), 1) * 2) + 1
        for i in range(steps):
            u = i / max(1, steps - 1)
            self.px(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, col)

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
                    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                        if self.get(x + dx, y + dy) == col and ((x + y) % 2 == 0 or dy == 1):
                            radd.append((x, y))
                            break
            for x, y in radd:
                self.g[y][x] = rim

    def to_grid(self):
        return [[self.g[y][x] if self.g[y][x] is not None else (0, 0, 0, 0) for x in range(self.w)] for y in range(self.h)]


def draw_boot(c: C, p, fx, fy, tilt=0.0):
    c.ellipse(fx, fy - 1.5, 2.2, 1.1, p["fur_hi"], p["fur_hi"], p["fur_sh"])
    c.capsule(fx - 1.8, fy + 0.3, fx + 3.0, fy + 0.3 + tilt, 1.55, p["boot_md"], p["boot_hi"], p["boot_sh"])
    c.px(fx + 2.8, fy + tilt, p["boot_hi"])


def draw_scarf(c: C, p, nx, ny, dy_tail=0.0, whip=0.0):
    # Crimson tattered bird-warrior scarf trailing back!
    c.capsule(nx - 1.0, ny + 0.2, max(1.0, nx - 10.5 - whip), ny + 1.0 + dy_tail, 1.4, p["scarf_md"], p["scarf_hi"], p["scarf_sh"])
    c.capsule(nx - 1.5, ny + 1.8, max(2.0, nx - 8.5 - whip), ny + 2.8 + dy_tail, 1.0, p["scarf_sh"])
    c.line(nx - 2.2, ny, nx + 3.2, ny, p["scarf_hi"])
    c.line(nx - 1.5, ny + 1.2, nx + 2.8, ny + 1.2, p["scarf_md"])


def draw_head(c: C, p, hx, hy, expr="idle", tilt=0.0, facing_left=False):
    # Bold swept-back feathered crest plumes + cheek tufts (exact bird silhouette!)
    c.tri(hx - 0.5, hy - 2.0, hx - 7.5, hy - 6.8 + tilt, hx - 3.6, hy + 0.5, p["fe_md"])
    c.tri(hx - 0.5, hy - 2.2, hx - 7.2, hy - 6.5 + tilt, hx - 2.2, hy - 1.2, p["fe_hi"])
    c.tri(hx + 2.2, hy - 2.2, hx - 2.8, hy - 8.2 + tilt, hx - 0.8, hy - 1.8, p["fe_hi"])
    c.tri(hx - 2.5, hy - 0.2, hx - 7.4, hy + 1.8 + tilt, hx - 1.6, hy + 3.8, p["fe_sh"])
    if p["eye_mode"] in ("exe", "exe_rage"):
        c.px(hx - 7.5, hy - 6.8 + tilt, EXE_RIM)
        c.px(hx - 2.8, hy - 8.2 + tilt, EXE_RIM)
    # Main slate-teal bird head
    c.ellipse(hx, hy, 4.9, 4.6, p["fe_md"], p["fe_hi"], p["fe_sh"])
    # Curved sharp golden beak pointing forward!
    c.tri(hx + 2.8, hy + 0.2, hx + 8.6, hy + 1.6 + tilt * 0.4, hx + 2.6, hy + 3.0, p["beak_md"])
    c.line(hx + 3.2, hy + 0.4, hx + 8.0, hy + 1.4 + tilt * 0.4, p["beak_hi"])
    c.px(hx + 8.2, hy + 2.2 + tilt * 0.4, p["beak_sh"])
    c.line(hx + 3.4, hy + 1.8, hx + 6.4, hy + 1.9 + tilt * 0.4, p["out"])
    # Anatomically exact asymmetric eyes (matches reference 0cf22551!):
    #   Character RIGHT eye (seen when facing RIGHT) = WHITE sclera + bright CYAN iris!
    #   Character LEFT eye  (seen when facing LEFT)  = BLACK socket + glowing RED pupil!
    ex, ey = hx + 2.3, hy - 1.2
    em = p["eye_mode"]
    if expr == "blink":
        c.line(ex - 1.5, ey, ex + 2.0, ey, p["out"])
    elif expr == "ko":
        c.line(ex - 1.5, ey - 1.2, ex + 1.5, ey + 1.2, SOCK)
        c.line(ex + 1.5, ey - 1.2, ex - 1.5, ey + 1.2, SOCK)
        c.px(ex, ey, RED_GLOW)
    elif expr == "wince":
        c.ellipse(ex, ey, 2.1, 1.8, SOCK)
        c.line(ex - 1.2, ey - 0.8, ex + 1.0, ey, RED_GLOW if facing_left or em != "asym" else CYAN_IRIS)
        c.line(ex - 1.2, ey + 0.8, ex + 1.0, ey, RED_GLOW if facing_left or em != "asym" else CYAN_IRIS)
    elif em == "asym":
        if not facing_left:
            # Facing RIGHT -> RIGHT eye in foreground: WHITE sclera + bright CYAN iris!
            c.ellipse(ex, ey, 2.2, 2.2, EYE_WHT)
            c.px(round(ex) + 1, round(ey), CYAN_IRIS)
            c.px(round(ex) + 1, round(ey) + 1, CYAN_IRIS)
            c.px(round(ex), round(ey), (255, 255, 255, 255))
            # Subtle brow & peek of far black/red socket!
            c.line(ex - 1.5, ey - 2.0, ex + 1.8, ey - 1.4, p["out"])
            c.px(round(ex) - 3, round(ey), SOCK)
            c.px(round(ex) - 3, round(ey) + 1, RED_GLOW)
        else:
            # Facing LEFT -> LEFT eye in foreground: PITCH-BLACK socket + glowing RED pupil!
            c.ellipse(ex, ey, 2.2, 2.2, SOCK)
            c.px(round(ex) + 1, round(ey), RED_GLOW)
            c.px(round(ex) + 1, round(ey) + 1, RED_GLOW)
            c.px(round(ex), round(ey) - 1, RED_CORE)
            # Tiny far brow glint of white/cyan right eye!
            c.px(round(ex) - 3, round(ey), EYE_WHT)
            c.px(round(ex) - 3, round(ey) + 1, CYAN_IRIS)
    elif em == "both_red":
        # Low HP (< 10): BOTH eyes black sockets + glowing red pupils!
        c.ellipse(ex - 2.2, ey, 1.5, 1.8, SOCK)
        c.ellipse(ex + 1.0, ey, 1.6, 1.9, SOCK)
        c.px(ex - 2.0, ey, RED_GLOW)
        c.px(ex + 1.2, ey, RED_GLOW)
    else:
        # Demonic EXE eyes + weeping blood-crimson tears!
        c.ellipse(ex - 2.2, ey, 1.6, 2.0, SOCK)
        c.ellipse(ex + 1.1, ey, 1.7, 2.1, SOCK)
        c.px(ex - 2.0, ey, RED_GLOW); c.px(ex + 1.3, ey, RED_GLOW)
        if em == "exe_rage":
            c.px(ex - 2.0, ey - 0.8, RED_CORE); c.px(ex + 1.3, ey - 0.8, RED_CORE)
        if p["tear"] is not None:
            c.line(ex - 2.2, ey + 1.6, ex - 2.2, ey + 4.4, p["tear"])
            c.line(ex + 1.1, ey + 1.6, ex + 1.1, ey + 4.8, p["tear"])


def draw_torso_belt(c: C, p, tx, ty):
    c.ellipse(tx, ty, 4.1, 4.5, p["tunic_md"], p["tunic_hi"], p["tunic_sh"])
    # Brown leather belt with iconic shiny gold buckle!
    c.line(tx - 3.6, ty + 3.2, tx + 3.8, ty + 3.2, p["glove_sh"])
    c.line(tx - 3.6, ty + 4.0, tx + 3.8, ty + 4.0, p["glove_md"])
    c.rect(tx + 0.6, ty + 2.8, tx + 2.6, ty + 4.4, p["buckle"])
    c.px(tx + 1.6, ty + 3.6, p["glove_sh"])


def build_pose(pose: str, state: str, facing_left: bool = False):
    p = PAL[state]
    c = C()
    expr = "idle"
    sp = p["spark"]
    sp2 = p["spark2"]
    def dh(hx, hy, ex="idle", ti=0.0):
        draw_head(c, p, hx, hy, expr=ex, tilt=ti, facing_left=facing_left)

    if pose.startswith("idle_"):
        idx = int(pose[-1])
        bob = (0, 0.8, 1.1, 0)[idx]
        sdy = (0.0, 1.2, 1.8, -0.8)[idx]
        if idx == 3:
            expr = "blink"
        # Legs in relaxed heroic stance
        c.capsule(13.2, 22 + bob * 0.3, 11.2, 28.5, 1.8, p["pants_sh"])
        draw_boot(c, p, 10.2, 29.8)
        c.capsule(16.8, 22 + bob * 0.3, 18.8, 28.5, 1.85, p["pants_md"], p["pants_hi"], p["pants_sh"])
        draw_boot(c, p, 19.6, 29.8)
        tx, ty = 15.0, 18.2 + bob
        c.capsule(tx - 2.5, ty - 1.4, tx - 5.2, ty + 2.6, 1.5, p["glove_sh"])
        draw_torso_belt(c, p, tx, ty)
        draw_scarf(c, p, tx, ty - 3.8, dy_tail=sdy, whip=0.5 if idx == 2 else 0.0)
        dh(tx + 0.4, ty - 7.8, ex=expr)
        c.capsule(tx + 2.2, ty - 1.2, tx + 5.2, ty + 2.2, 1.55, p["glove_md"], p["glove_hi"], p["glove_sh"])

    elif pose.startswith("run_"):
        idx = int(pose[-1])
        poses = [(9.0, 29.5, 22.0, 29.0, 0.0, -1.0), (14.5, 29.5, 17.5, 28.5, 1.2, 0.8),
                 (22.0, 29.0, 9.0, 29.5, 0.0, -0.8), (17.5, 28.5, 14.5, 29.5, 1.2, 0.8)]
        bfx, bfy, ffx, ffy, bob, sdy = poses[idx]
        c.capsule(14.0, 22 + bob, bfx, bfy - 1.5, 1.8, p["pants_sh"])
        draw_boot(c, p, bfx, bfy)
        c.capsule(16.5, 22 + bob, ffx, ffy - 1.5, 1.85, p["pants_md"], p["pants_hi"], p["pants_sh"])
        draw_boot(c, p, ffx, ffy, tilt=-0.6 if idx in (0, 2) else 0)
        tx, ty = 16.0, 17.8 + bob
        c.capsule(tx - 2.0, ty - 1.2, tx - 7.5, ty + 0.6, 1.5, p["glove_sh"])
        draw_torso_belt(c, p, tx, ty)
        draw_scarf(c, p, tx - 0.5, ty - 3.8, dy_tail=sdy - 1.0, whip=2.5)
        dh(tx + 1.4, ty - 7.6, ex=expr, ti=1.0)
        c.capsule(tx + 2.0, ty - 1.0, tx + 6.8, ty + 0.2, 1.55, p["glove_md"], p["glove_hi"], p["glove_sh"])

    elif pose in ("jump_0", "fall_0"):
        falling = pose == "fall_0"
        c.capsule(13.0, 21, 9.2, 26.8 if falling else 27.5, 1.8, p["pants_sh"])
        draw_boot(c, p, 8.2, 28.0 if falling else 28.5, tilt=0.8)
        c.capsule(16.8, 21, 20.5, 24.5 if not falling else 26.2, 1.85, p["pants_md"], p["pants_hi"], p["pants_sh"])
        draw_boot(c, p, 21.6, 25.5 if not falling else 27.2, tilt=-0.8 if not falling else 0.6)
        tx, ty = 15.0, 17.2
        c.capsule(tx - 2.0, ty - 1.5, tx - 7.2, ty - 4.0 if falling else ty + 1.0, 1.5, p["glove_sh"])
        draw_torso_belt(c, p, tx, ty)
        draw_scarf(c, p, tx, ty - 3.8, dy_tail=-2.2 if falling else 2.0, whip=2.0)
        dh(tx + 0.6, ty - 7.8, ex=expr, ti=-1.0 if not falling else 1.0)
        c.capsule(tx + 2.0, ty - 1.2, tx + 6.8, ty - 4.8 if not falling else ty - 1.5, 1.55, p["glove_md"], p["glove_hi"], p["glove_sh"])

    elif pose == "crouch":
        c.capsule(13.0, 24.5, 9.8, 29.0, 1.85, p["pants_sh"])
        draw_boot(c, p, 8.8, 30.0)
        c.capsule(16.8, 24.5, 20.0, 29.0, 1.85, p["pants_md"], p["pants_hi"], p["pants_sh"])
        draw_boot(c, p, 21.0, 30.0)
        tx, ty = 15.2, 21.5
        c.capsule(tx - 2.0, ty - 0.8, tx - 6.0, ty + 1.6, 1.5, p["glove_sh"])
        draw_torso_belt(c, p, tx, ty)
        draw_scarf(c, p, tx, ty - 3.5, dy_tail=1.0, whip=1.2)
        dh(tx + 1.0, ty - 7.0, ex=expr, ti=1.0)
        c.capsule(tx + 2.0, ty - 0.5, tx + 5.8, ty + 2.0, 1.55, p["glove_md"], p["glove_hi"], p["glove_sh"])

    elif pose.startswith("double_jump_"):
        # Special aerial CROW WING-FLAP vault! (Huge sweeping feathered / demonic EXE wings!)
        idx = int(pose[-1])
        is_exe = p["eye_mode"] in ("exe", "exe_rage")
        wing_hi = EXE_RIM if is_exe else p["fe_hi"]
        wing_md = (72, 10, 24, 255) if is_exe else p["fe_md"]
        wing_sh = (24, 4, 12, 255) if is_exe else p["fe_sh"]
        tx, ty = 15.2, (19.0, 17.6, 16.5, 17.2)[idx]
        if idx == 0:
            # Frame 0: Huge lush feathered wings raised high overhead preparing downstroke!
            c.tri(tx - 1.5, ty - 1.0, 1.5, 5.5, 11.2, 16.5, wing_md)
            c.tri(tx - 1.5, ty - 1.0, 2.2, 6.2, 8.2, 13.0, wing_hi)
            c.tri(tx + 1.5, ty - 1.0, 29.8, 5.2, 20.5, 16.8, wing_md)
            c.tri(tx + 1.5, ty - 1.0, 29.0, 5.8, 23.2, 12.8, wing_hi)
            c.capsule(12.5, 22.5, 9.8, 28.5, 1.8, p["pants_sh"]); draw_boot(c, p, 9.0, 29.5, tilt=0.8)
            c.capsule(17.2, 22.5, 20.4, 26.8, 1.85, p["pants_md"], p["pants_hi"], p["pants_sh"]); draw_boot(c, p, 21.4, 27.6, tilt=-0.4)
        elif idx == 1:
            # Frame 1: FULL MASSIVE WINGSPAN snap across frame + wind-gust ring!
            c.tri(tx - 2.0, ty - 1.0, 1.0, 13.5, 6.5, 24.0, wing_md)
            c.tri(tx - 2.0, ty - 1.5, 1.5, 13.5, 5.0, 19.0, wing_hi)
            c.tri(tx - 4.0, ty + 0.5, 4.5, 24.2, 9.8, 21.0, wing_sh)
            c.tri(tx + 2.0, ty - 1.0, 30.5, 13.0, 25.5, 23.8, wing_md)
            c.tri(tx + 2.0, ty - 1.5, 30.0, 13.2, 26.5, 18.8, wing_hi)
            c.tri(tx + 4.0, ty + 0.5, 27.2, 24.0, 22.0, 21.0, wing_sh)
            c.capsule(12.8, 21.0, 9.5, 26.5, 1.8, p["pants_sh"]); draw_boot(c, p, 8.6, 27.6, tilt=1.0)
            c.capsule(17.2, 21.0, 21.0, 24.2, 1.85, p["pants_md"], p["pants_hi"], p["pants_sh"]); draw_boot(c, p, 22.0, 25.0, tilt=-0.8)
            for gx in (5, 9, 16, 23, 27):
                c.px(gx, 29, sp if gx in (9, 23) else sp2)
                c.px(gx, 31, (255, 255, 255, 255) if gx == 16 else sp)
        elif idx == 2:
            # Frame 2: Deep downward wing-flap thrusting Crow upward + falling feathers!
            c.tri(tx - 2.0, ty - 1.5, 4.0, 26.0, 11.2, 22.8, wing_md)
            c.tri(tx - 2.0, ty - 1.5, 4.8, 22.5, 9.8, 19.5, wing_hi)
            c.tri(tx + 2.0, ty - 1.5, 27.8, 25.5, 20.8, 22.5, wing_md)
            c.tri(tx + 2.0, ty - 1.5, 27.0, 22.0, 22.0, 19.2, wing_hi)
            c.capsule(13.0, 20.5, 11.2, 26.2, 1.8, p["pants_sh"]); draw_boot(c, p, 10.6, 27.5, tilt=1.2)
            c.capsule(17.0, 20.5, 19.5, 24.0, 1.85, p["pants_md"], p["pants_hi"], p["pants_sh"]); draw_boot(c, p, 20.5, 25.0, tilt=-0.6)
            for fx, fy in ((3, 28), (28, 27), (14, 30), (19, 31)):
                c.px(fx, fy, wing_hi); c.px(fx + 1, fy + 1, sp)
        else:
            # Frame 3: Sleek swept-back soaring glide vault + feather trail!
            c.tri(tx - 1.8, ty - 1.8, 2.2, 16.5, 9.5, 19.5, wing_md)
            c.tri(tx - 1.8, ty - 2.0, 3.0, 15.8, 8.2, 17.5, wing_hi)
            c.tri(tx - 0.5, ty - 2.5, 22.5, 11.0, 26.5, 14.5, wing_sh)
            c.capsule(12.2, 20.8, 7.8, 25.5, 1.8, p["pants_sh"]); draw_boot(c, p, 6.8, 26.5, tilt=1.0)
            c.capsule(16.8, 20.8, 21.5, 23.8, 1.85, p["pants_md"], p["pants_hi"], p["pants_sh"]); draw_boot(c, p, 22.8, 24.5, tilt=-0.8)
            c.px(3, 23, sp); c.px(6, 29, sp2); c.px(25, 10, sp)
        draw_torso_belt(c, p, tx, ty)
        draw_scarf(c, p, tx, ty - 3.8, dy_tail=(2.5, 1.5, -1.5, -2.5)[idx], whip=2.8)
        dh(tx + 0.6, ty - 7.8, ex=expr, ti=(-1.2, -0.5, 0.8, -0.6)[idx])
        c.capsule(tx + 2.0, ty - 1.2, tx + 6.2, ty - (4.2 if idx in (0, 3) else 1.8), 1.5, p["glove_md"], p["glove_hi"], p["glove_sh"])

    elif pose == "dropkick_0":
        # Sweeping horizontal talon strike ("ТЕНЕВОЙ КЛЕВОК"!)
        tx, ty = 12.2, 18.2
        c.capsule(tx, ty + 2.5, 7.5, 22.8, 1.8, p["pants_sh"])
        draw_boot(c, p, 6.2, 23.6, tilt=-1.0)
        c.capsule(tx + 2.0, ty + 1.5, 24.5, 19.5, 2.1, p["pants_md"], p["pants_hi"], p["pants_sh"])
        draw_boot(c, p, 26.2, 19.8, tilt=-0.5)
        c.capsule(tx - 2.0, ty - 1.5, tx - 6.8, ty - 4.0, 1.5, p["glove_sh"])
        draw_torso_belt(c, p, tx, ty)
        draw_scarf(c, p, tx, ty - 3.6, dy_tail=-1.5, whip=3.0)
        dh(tx - 0.5, ty - 7.4, ex=expr, ti=-1.0)
        c.capsule(tx + 2.5, ty - 1.0, 21.0, 15.0, 1.6, p["glove_md"], p["glove_hi"], p["glove_sh"])
        # Slash streak on extended boot!
        for dx in range(23, 31):
            c.px(dx, 17, sp if dx < 28 else (255, 255, 255, 255))
            c.px(dx, 22, sp2)

    elif pose.startswith("kick_charge_walk_"):
        idx = int(pose[-1])
        poses = [(8.0, 30.0, 21.5, 29.5, 2.2, -0.5), (12.2, 30.0, 17.8, 28.5, 3.1, 0.8),
                 (20.8, 29.5, 8.5, 30.0, 2.2, -0.4), (17.2, 28.5, 12.4, 30.0, 2.9, 0.6)]
        bfx, bfy, ffx, ffy, bob, sdy = poses[idx]
        c.capsule(13.5, 22 + bob, bfx, bfy - 1.4, 1.85, p["pants_sh"])
        draw_boot(c, p, bfx, bfy)
        c.capsule(16.5, 22 + bob, ffx, ffy - 1.4, 1.9, p["pants_md"], p["pants_hi"], p["pants_sh"])
        draw_boot(c, p, ffx, ffy, tilt=-0.5 if idx in (0, 2) else 0)
        tx, ty = 15.8, 18.8 + bob
        c.capsule(tx - 1.8, ty - 1.2, tx - 6.8, ty + 0.2, 1.5, p["glove_sh"])
        draw_torso_belt(c, p, tx, ty)
        draw_scarf(c, p, tx - 0.5, ty - 3.6, dy_tail=sdy - 1.0, whip=2.0)
        dh(tx + 1.0, ty - 6.8, ex=expr, ti=1.0)
        c.capsule(tx + 1.5, ty - 0.5, tx + 5.2, ty + 1.4, 1.55, p["glove_md"], p["glove_hi"], p["glove_sh"])
        c.px(ffx - 1, ffy + 1, sp2); c.px(bfx - 2, bfy - 2, sp)

    elif pose.startswith("kick_charge_air_"):
        falling = pose.endswith("1")
        dy = 0.8 if falling else -0.8
        c.capsule(13.0, 20.5 + dy, 8.8, 25.0 + dy, 1.85, p["pants_sh"])
        draw_boot(c, p, 7.5, 26.2 + dy, tilt=0.8)
        fx, fy = (21.5, 23.2 + dy) if falling else (19.5, 20.8 + dy)
        c.capsule(16.0, 20.0 + dy, fx, fy - 0.8, 1.9, p["pants_md"], p["pants_hi"], p["pants_sh"])
        draw_boot(c, p, fx + 1.2, fy + 0.8, tilt=0.5 if falling else -0.7)
        tx, ty = 14.5, 16.5 + dy
        c.capsule(tx - 2.0, ty - 1.4, tx - 7.0, ty - 2.6, 1.5, p["glove_sh"])
        draw_torso_belt(c, p, tx, ty)
        draw_scarf(c, p, tx - 0.5, ty - 3.6, dy_tail=-1.5 if not falling else -2.8, whip=2.0)
        dh(tx + 0.6, ty - 7.0, ex=expr, ti=-1.0 if falling else 0.0)
        c.capsule(tx + 1.8, ty - 0.8, tx + 5.8, ty - 2.0, 1.55, p["glove_md"], p["glove_hi"], p["glove_sh"])
        c.px(fx + 3, fy - 1, sp2); c.px(fx + 4, fy + 2, sp)

    elif pose in ("block", "block_hit", "block_hit_0", "block_hit_1", "block_hit_2") or pose.startswith("block_walk_"):
        if pose.startswith("block_walk_"):
            idx = int(pose[-1])
            bposes = [(9.0, 30, 21.0, 29.5, -0.2, 0.0), (13.0, 30, 17.5, 28.5, 1.1, 0.8),
                      (20.5, 29.5, 9.5, 30, -0.2, -0.4), (17.0, 28.5, 13.0, 30, 0.8, 0.4)]
            bfx, bfy, ffx, ffy, bob, gdy = bposes[idx]
            sx, stage = 0.0, -1
        else:
            stage = -1 if pose == "block" else (0 if pose in ("block_hit", "block_hit_0") else int(pose[-1]))
            sx = 0.0 if stage == -1 else (-2.3, -1.3, -0.4)[stage]
            bob = 0.0 if stage == -1 else (0.2, 0.7, 0.2)[stage]
            gdy = 0.0
            bfx, bfy, ffx, ffy = 9.0 + sx, 30.0, 21.0 + sx, 30.0
        c.capsule(13.2 + sx, 22 + bob, bfx, bfy - 1.5, 1.85, p["pants_sh"])
        draw_boot(c, p, bfx, bfy)
        c.capsule(16.8 + sx, 22 + bob, ffx, ffy - 1.5, 1.85, p["pants_md"], p["pants_hi"], p["pants_sh"])
        draw_boot(c, p, ffx, ffy)
        tx, ty = 15.0 + sx, 18.4 + bob
        draw_torso_belt(c, p, tx, ty)
        draw_scarf(c, p, tx, ty - 3.8, dy_tail=-1.5 if stage == 0 else 0.5, whip=2.0 if stage == 0 else 0.5)
        dh(tx - 0.3, ty - 7.6, ex=expr, ti=-0.8 if stage == 0 else 0.0)
        # Raised double leather gauntlet shield guard!
        gy = ty + gdy
        c.capsule(tx - 0.8, gy - 1.4, tx + 3.0, gy - 0.4, 1.5, p["glove_sh"])
        c.capsule(tx + 3.0, gy - 0.4, tx + 5.0, gy - 6.0, 1.55, p["glove_md"], p["glove_hi"], p["glove_sh"])
        c.capsule(tx + 1.0, gy - 0.7, tx + 5.0, gy + 0.4, 1.65, p["glove_md"], p["glove_hi"], p["glove_sh"])
        c.capsule(tx + 5.4, gy - 0.2, tx + 5.4, gy - 6.3, 1.6, p["glove_hi"], p["glove_hi"], p["glove_sh"])
        c.line(tx + 6.8, gy - 6.0, tx + 6.8, gy - 0.6, sp if stage >= 0 else p["buckle"])

    elif pose in ("hurt", "hurt_0", "hurt_1"):
        f0 = pose in ("hurt", "hurt_0")
        if f0:
            c.capsule(13, 21, 10, 29, 1.8, p["pants_sh"]); draw_boot(c, p, 9, 30)
            c.capsule(16, 21, 22, 26, 1.85, p["pants_md"], p["pants_hi"], p["pants_sh"]); draw_boot(c, p, 23, 27, tilt=-1)
            tx, ty = 13.5, 17.5
            c.capsule(tx - 2.0, ty - 2.0, tx - 7.5, ty - 4.8, 1.55, p["glove_sh"])
            draw_torso_belt(c, p, tx, ty)
            draw_scarf(c, p, tx, ty - 4.0, dy_tail=-3.0, whip=2.5)
            dh(tx - 1.2, ty - 8.2, ex="wince", ti=-2.0)
            c.capsule(tx + 2.2, ty - 1.5, tx + 8.0, ty - 3.6, 1.55, p["glove_md"], p["glove_hi"], p["glove_sh"])
        else:
            c.capsule(13, 23, 11, 29, 1.85, p["pants_sh"]); draw_boot(c, p, 10, 30)
            c.capsule(17, 23, 19, 29, 1.85, p["pants_md"], p["pants_hi"], p["pants_sh"]); draw_boot(c, p, 20, 30)
            tx, ty = 15.0, 20.0
            c.capsule(tx - 2.5, ty - 1.5, tx - 6.8, ty + 2.2, 1.5, p["glove_sh"])
            draw_torso_belt(c, p, tx, ty)
            draw_scarf(c, p, tx, ty - 3.8, dy_tail=2.0, whip=1.0)
            dh(tx + 0.8, ty - 7.4, ex="wince", ti=1.0)
            c.capsule(tx + 2.5, ty - 1.0, tx + 3.0, ty + 1.5, 1.55, p["glove_md"], p["glove_hi"], p["glove_sh"])

    elif pose in ("parry_0", "parry_1"):
        p0 = pose == "parry_0"
        c.capsule(12, 22, 7 if p0 else 10, 29, 1.85, p["pants_sh"]); draw_boot(c, p, 6 if p0 else 9, 30)
        c.capsule(16, 22, 21 if p0 else 20, 29, 1.85, p["pants_md"], p["pants_hi"], p["pants_sh"]); draw_boot(c, p, 22 if p0 else 21, 30)
        tx, ty = (15.5, 18.0) if p0 else (15.0, 18.5)
        c.capsule(tx - 2.0, ty - 2.0, tx - 6.8, ty + (0.5 if p0 else -5.5), 1.5, p["glove_sh"])
        draw_torso_belt(c, p, tx, ty)
        draw_scarf(c, p, tx, ty - 4.0, dy_tail=-2.0 if p0 else 0.0, whip=2.2)
        dh(tx + (0.5 if p0 else 0.0), ty - 8.0, ex=expr, ti=-1.0 if p0 else 0.0)
        c.capsule(tx + 2.0, ty - 1.8, tx + (9.0 if p0 else 7.2), ty + (-3.5 if p0 else 1.5), 1.65, p["glove_md"], p["glove_hi"], p["glove_sh"])

    elif pose == "ko":
        c.capsule(13, 21, 10, 29, 1.8, p["pants_sh"]); draw_boot(c, p, 9, 30)
        c.capsule(16, 21, 22, 28, 1.85, p["pants_md"], p["pants_hi"], p["pants_sh"]); draw_boot(c, p, 23, 29, tilt=1)
        tx, ty = 13.5, 18.5
        c.capsule(tx - 2.0, ty - 1.0, tx - 7.5, ty + 3.0, 1.5, p["glove_sh"])
        draw_torso_belt(c, p, tx, ty)
        draw_scarf(c, p, tx, ty - 3.6, dy_tail=-3.0, whip=2.0)
        dh(tx - 1.0, ty - 7.8, ex="ko", ti=-2.0)
        c.capsule(tx + 2.0, ty - 1.0, tx + 7.5, ty - 3.8, 1.5, p["glove_md"], p["glove_hi"], p["glove_sh"])

    elif pose in ("victory_0", "victory_1"):
        v1 = pose == "victory_1"
        c.capsule(13, 22, 10, 29, 1.8, p["pants_sh"]); draw_boot(c, p, 9, 30)
        c.capsule(17, 22, 20, 29, 1.85, p["pants_md"], p["pants_hi"], p["pants_sh"]); draw_boot(c, p, 21, 30)
        tx, ty = 15.0, 18.0 + (0.6 if v1 else 0.0)
        c.capsule(tx - 2.0, ty - 1.2, tx - 5.5, ty + 2.4, 1.5, p["glove_sh"])
        draw_torso_belt(c, p, tx, ty)
        draw_scarf(c, p, tx, ty - 3.8, dy_tail=-1.5 if v1 else 0.5, whip=2.2)
        dh(tx + 0.4, ty - 7.8, ex=expr)
        # Fist raised proudly skyward!
        c.capsule(tx + 2.0, ty - 1.2, tx + 6.5, ty - (9.5 if v1 else 7.2), 1.6, p["glove_md"], p["glove_hi"], p["glove_sh"])

    c.outline(p["out"], p["rim"])

    # Over-outline crisp VFX sparks for block_hit & parry & dropkick!
    if pose in ("block_hit", "block_hit_0", "block_hit_1", "block_hit_2"):
        st = 0 if pose in ("block_hit", "block_hit_0") else int(pose[-1])
        bx, by = int(21 + (0 if st == 0 else 1)), 15
        if st == 0:
            for dy in range(-6, 7):
                c.px(bx + (2 if abs(dy) <= 1 else (1 if abs(dy) <= 4 else -1)), by + dy, (255, 255, 240, 255) if abs(dy) <= 3 else sp)
            c.px(bx + 4, by - 5, sp2); c.px(bx + 4, by + 5, sp2)
        elif st == 1:
            for dy in (-7, -4, 0, 4, 7):
                c.px(bx + 3 + (1 if abs(dy) < 2 else -1), by + dy, sp if dy else (255, 255, 240, 255))
        else:
            c.px(bx + 2, by - 4, sp); c.px(bx + 4, by, sp2); c.px(bx + 2, by + 4, sp)
    elif pose == "parry_0":
        for dy in range(-7, 8):
            curve = int(round(2.4 - (dy * dy) * 0.08))
            c.px(26 + curve, 14 + dy, (255, 255, 255, 255) if abs(dy) <= 3 else sp)
        c.px(29, 6, sp2); c.px(29, 22, sp2)
    elif pose == "parry_1":
        for sx, sy, col in ((25, 10, sp), (27, 13, (255, 255, 255, 255)), (26, 17, sp2), (24, 21, sp)):
            c.px(sx, sy, col)
    elif state in ("low_", "ls_low_") and pose in ("hurt_0", "hurt"):
        c.px(22, 13, RED_GLOW); c.px(25, 15, RED_GLOW)
    if state == "ls_low_":
        # Subtle corrupted crimson EXE scanline glitch specks!
        for gx, gy in ((5, 12), (26, 19), (7, 25)):
            if c.get(gx, gy) is None:
                c.px(gx, gy, EXE_RIM)
    grid = c.to_grid()
    if facing_left:
        # Mirror geometry horizontally AFTER painting the true anatomical LEFT eye!
        grid = [row[::-1] for row in grid]
    return grid


def build_aura(frame=0):
    c = C()
    cx, cy = 16.0, 18.0
    for i in range(10):
        ang = (i / 10.0) * math.tau + frame * 0.35
        r0 = 11.0 + (i % 2) * 2.0
        r1 = 15.0 + (i % 3) * 1.4
        c.line(cx + math.cos(ang) * r0, cy + math.sin(ang) * r0,
               cx + math.cos(ang + 0.14) * r1, cy + math.sin(ang + 0.14) * r1,
               EXE_RIM if i % 2 == 0 else (18, 6, 20, 255))
    return c.to_grid()


def build_crow_face(key: str):
    """24x24 RGBA HUD mugshot portrait for Crow across ALL 27 states!
    Blink frames (idle_1 / low_1 / ls_1) remain calm/static; ALL action icons
    (hurt, block, parry, kick, heal, ko) feature dynamic head tilts, guards,
    speed-lines, flying feathers, open battle-cry beaks & energy slashes!
    """
    if key == "ko":
        state, expr = "low_", "ko"
    elif key == "ls_low":
        state, expr = "ls_low_", "idle_0"
    elif key.startswith("ls_low_"):
        state, expr = "ls_low_", key[7:]
    elif key.startswith("ls_"):
        state, expr = "ls_", key[3:]
    elif key.startswith("low_"):
        state, expr = "low_", key[4:]
    else:
        state, expr = "normal", key
    p = PAL[state]
    c = C(w=24, h=24)
    # Subtle themed scanline backdrop
    bg = p["bg_tint"]
    bg_d = (max(0, bg[0] - 8), max(0, bg[1] - 8), max(0, bg[2] - 8), 255)
    for y in range(24):
        for x in range(24):
            c.px(x, y, bg_d if y % 2 else bg)
    # Dynamic backdrop speed/impact streaks for action portraits!
    if expr == "parry":
        for yy, x0, x1 in ((3, 0, 14), (7, 2, 18), (15, 0, 12), (20, 4, 17)):
            c.line(x0, yy, x1, yy, p["spark"])
    elif expr == "kick":
        for i in range(-1, 4):
            c.line(0, 18 - i * 4, 10 + i * 2, 6 - i, p["spark2"] if i % 2 else p["spark"])
    elif expr == "heal":
        for rx in (4, 8, 12, 16, 20):
            c.line(rx, 23, rx + (1 if rx % 8 else -1), 11, (38, 108, 92, 255) if state == "normal" else (112, 22, 42, 255))
    elif expr == "hurt":
        # Jagged shock burst lines radiating behind head
        for x0, y0, x1, y1 in ((0, 2, 5, 6), (23, 2, 18, 6), (0, 17, 5, 14), (23, 16, 19, 13)):
            c.line(x0, y0, x1, y1, (255, 198, 72, 255) if state == "normal" else RED_GLOW)
    # Dynamic head offset & shoulder posture per action!
    hx, hy, sy = 12.0, 11.6, 21.8
    if expr == "hurt":
        hx, hy, sy = 10.6, 12.0, 22.4
    elif expr == "block":
        hx, hy, sy = 11.2, 12.8, 21.0
    elif expr == "parry":
        hx, hy, sy = 12.8, 11.2, 21.5
    elif expr == "kick":
        hx, hy, sy = 13.0, 10.8, 22.2
    elif expr == "heal":
        hx, hy, sy = 12.0, 10.8, 22.2
    elif expr == "ko":
        hx, hy, sy = 11.2, 13.8, 23.2
    # Shoulders, dark tunic & billowing crimson scarf
    c.ellipse(12.0, sy, 9.5, 4.0, p["tunic_md"], p["tunic_hi"], p["tunic_sh"])
    if expr == "kick":
        # Scarf whipping dramatically up-left during dive!
        c.capsule(1.5, 13.5, 18.5, 18.8, 2.1, p["scarf_md"], p["scarf_hi"], p["scarf_sh"])
        c.line(1.0, 12.5, 9.0, 16.2, p["scarf_hi"])
    elif expr == "hurt":
        c.capsule(3.5, 19.6, 20.5, 18.2, 2.1, p["scarf_md"], p["scarf_hi"], p["scarf_sh"])
    else:
        c.capsule(5.0, sy - 2.6, 19.0, sy - 2.6, 2.0, p["scarf_md"], p["scarf_hi"], p["scarf_sh"])
    # Bold swept bird crest tufts & head (tilted on recoil / lunge / KO!)
    if expr == "ko":
        c.tri(5.2, 12.2, 1.0, 9.5, 9.6, 10.2, p["fe_sh"])
        c.tri(13.2, 9.8, 20.8, 11.8, 16.8, 13.4, p["fe_sh"])
    elif expr == "hurt":
        c.tri(4.8, 9.4, 0.5, 4.2, 9.2, 8.2, p["fe_hi"])
        c.tri(11.8, 7.6, 19.6, 0.8, 16.2, 9.2, p["fe_hi"])
    elif expr == "kick":
        c.tri(6.0, 7.6, 0.8, 1.2, 10.8, 6.4, p["fe_hi"])
        c.tri(13.6, 6.8, 22.6, 3.2, 18.0, 8.4, p["fe_hi"])
    else:
        c.tri(hx - 5.8, hy - 2.8, hx - 10.2, hy - 9.4, hx - 1.4, hy - 4.0, p["fe_hi"])
        c.tri(hx + 1.4, hy - 4.0, hx + 9.8, hy - 9.4, hx + 5.8, hy - 2.8, p["fe_hi"])
    c.ellipse(hx, hy, 7.2, 6.4 if expr != "ko" else 5.8, p["fe_md"], p["fe_hi"], p["fe_sh"])
    # Sharp golden beak (open screaming/battle-cry on hurt & kick!)
    bx, by = hx, hy + 1.0
    if expr == "hurt":
        c.tri(bx - 2.4, by - 0.4, bx + 2.4, by - 0.4, bx + 0.2, by + 2.2, p["beak_hi"])
        c.ellipse(bx, by + 2.8, 2.0, 1.6, (58, 12, 22, 255))
        c.tri(bx - 2.0, by + 3.2, bx + 2.0, by + 3.2, bx, by + 5.4, p["beak_md"])
    elif expr == "kick":
        c.tri(bx - 1.8, by - 0.6, bx + 3.4, by + 0.2, bx + 0.6, by + 2.4, p["beak_hi"])
        c.ellipse(bx + 0.6, by + 2.4, 1.6, 1.2, (58, 12, 22, 255))
        c.tri(bx - 1.6, by + 3.2, bx + 2.4, by + 2.8, bx + 0.8, by + 5.0, p["beak_md"])
    else:
        c.tri(bx - 2.0, by, bx + 2.5, by, bx + 0.2, by + 3.8, p["beak_md"])
        c.line(bx - 1.5, by + 0.2, bx + 1.8, by + 0.2, p["beak_hi"])
        c.px(bx + 0.2, by + 3.6, p["beak_sh"])
    # Eyes matching state & expression! (BLINK idle_1/low_1/ls_1 kept calm/unchanged!)
    em = p["eye_mode"]
    el, er, ey = hx - 3.2, hx + 3.2, hy - 0.8
    if expr == "ko":
        for ex in (el, er):
            c.line(ex - 1.6, ey - 1.2, ex + 1.6, ey + 1.8, SOCK)
            c.line(ex + 1.6, ey - 1.2, ex - 1.6, ey + 1.8, SOCK)
            c.px(ex, ey + 0.3, RED_GLOW)
            c.px(ex, ey + 3.0, (212, 18, 42, 255))
    elif expr == "hurt":
        # Wide jolted recoil >< eyes + scattered cyan/teal feathers!
        for ex in (el, er):
            c.ellipse(ex, ey, 2.2, 2.1, SOCK)
            c.line(ex - 1.4, ey - 1.1, ex + 1.2, ey, RED_GLOW)
            c.line(ex - 1.4, ey + 1.1, ex + 1.2, ey, RED_GLOW)
        c.px(2, 11, p["fe_hi"]); c.px(3, 12, p["fe_md"])
        c.px(21, 7, p["fe_hi"]); c.px(20, 8, p["fe_md"])
    elif expr == "idle_1" and state == "normal":
        c.line(el - 1.6, ey, el + 1.6, ey, p["out"])
        c.line(er - 1.6, ey, er + 1.6, ey, p["out"])
    elif expr == "heal":
        # Refreshed glowing upward-curved squint + shimmering sparkles!
        c.line(el - 1.6, ey + 0.4, el, ey - 0.8, EYE_WHT if em == "asym" else RED_GLOW)
        c.line(el, ey - 0.8, el + 1.6, ey + 0.4, EYE_WHT if em == "asym" else RED_GLOW)
        c.line(er - 1.6, ey + 0.4, er, ey - 0.8, RED_GLOW)
        c.line(er, ey - 0.8, er + 1.6, ey + 0.4, RED_GLOW)
        if p["tear"] is not None:
            c.line(el, ey + 1.4, el, ey + 4.8, p["tear"]); c.line(er, ey + 1.4, er, ey + 4.8, p["tear"])
    elif em == "asym":
        # Viewer LEFT = character RIGHT eye (white + cyan); viewer RIGHT = character LEFT eye (black + red)!
        c.ellipse(el, ey, 2.1, 2.3, EYE_WHT)
        c.px(el + 0.4, ey, CYAN_IRIS); c.px(el + 0.4, ey + 0.6, CYAN_IRIS)
        c.ellipse(er, ey, 2.1, 2.3, SOCK)
        c.px(er, ey, RED_GLOW); c.px(er - 0.2, ey - 0.6, RED_CORE)
    else:
        for ex in (el, er):
            c.ellipse(ex, ey, 2.1, 2.3, SOCK)
            c.px(ex, ey, RED_GLOW)
            if em == "exe_rage":
                c.px(ex, ey - 0.8, RED_CORE)
            if p["tear"] is not None:
                c.line(ex, ey + 1.8, ex, ey + 5.6, p["tear"])
    # Fierce angled brow glare for kick & parry & block!
    if expr in ("kick", "parry"):
        c.line(el - 2.0, ey - 2.6, el + 1.8, ey - 1.2, p["out"])
        c.line(er + 2.0, ey - 2.6, er - 1.8, ey - 1.2, p["out"])
    elif expr == "block":
        c.line(el - 1.8, ey - 2.0, el + 1.6, ey - 1.4, p["out"])
        c.line(er + 1.8, ey - 2.0, er - 1.6, ey - 1.4, p["out"])
    # Bold foreground action overlays!
    if expr == "heal":
        for px, py in ((20, 4), (20, 6), (19, 5), (21, 5), (4, 8), (4, 10), (3, 9), (5, 9)):
            c.px(px, py, (98, 255, 184, 255) if state == "normal" else p["spark2"])
        c.px(19, 15, (180, 255, 224, 255)); c.px(5, 17, (180, 255, 224, 255))
    elif expr == "parry":
        # Glowing curved crescent parry slash + blazing eye flare!
        for dy in range(-6, 7):
            cx_s = 20 + (1 if abs(dy) <= 3 else 0)
            c.px(cx_s, 10 + dy, (255, 255, 255, 255) if abs(dy) <= 2 else p["spark"])
            if abs(dy) <= 4:
                c.px(cx_s - 1, 10 + dy, p["spark"])
        c.px(22, 3, p["spark2"]); c.px(22, 17, p["spark2"])
        # Horizontal red/cyan glint across active eye!
        c.line(er - 3, ey, er + 3, ey, RED_GLOW)
    elif expr == "block":
        # Bold angled leather-gauntlet forearm raised across chin/beak + shield edge sparks!
        c.capsule(15.5, 22.0, 19.5, 11.5, 2.2, p["glove_md"], p["glove_hi"], p["glove_sh"])
        c.line(2.5, 19.5, 21.5, 19.5, p["buckle"])
        c.line(21.5, 10.0, 21.5, 19.5, p["spark"])
        c.px(22, 13, (255, 255, 255, 255)); c.px(22, 16, p["spark2"])
    elif expr == "kick":
        # Golden dive sparks & sharp red wing-slash!
        c.line(18, 2, 23, 7, p["spark2"])
        c.line(19, 4, 23, 9, p["spark"])
        c.px(22, 2, (255, 255, 255, 255))
    if state in ("ls_", "ls_low_"):
        for gx, gy in ((2, 4), (21, 18)):
            c.px(gx, gy, EXE_RIM)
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
    ]
    count = 0
    for state in ("normal", "low_", "ls_", "ls_low_"):
        pfx = "" if state == "normal" else state
        for pose in poses:
            write_png(SPR / f"gg_crow_{pfx}{pose}.png", W, H, build_pose(pose, state, facing_left=False))
            write_png(SPR / f"gg_crow_l_{pfx}{pose}.png", W, H, build_pose(pose, state, facing_left=True))
            count += 2
    a0, a1 = build_aura(0), build_aura(1)
    write_png(SPR / "gg_crow_ls_aura_0.png", W, H, a0)
    write_png(SPR / "gg_crow_ls_aura_1.png", W, H, a1)
    write_png(SPR / "gg_crow_l_ls_aura_0.png", W, H, [r[::-1] for r in a0])
    write_png(SPR / "gg_crow_l_ls_aura_1.png", W, H, [r[::-1] for r in a1])
    count += 4
    print(f"wrote {count} gg_crow_*.png + gg_crow_l_*.png hero sprites (32x34 RGBA)")

    face_keys = [
        "idle_0", "idle_1", "hurt", "block", "parry", "kick", "heal",
        "low_0", "low_1", "low_hurt", "low_block", "low_parry", "low_kick", "low_heal",
        "ls_0", "ls_1", "ls_hurt", "ls_block", "ls_parry", "ls_kick", "ls_heal",
        "ls_low", "ls_low_hurt", "ls_low_block", "ls_low_parry", "ls_low_kick", "ko",
    ]
    for fk in face_keys:
        write_png(SPR / f"gg_crow_face_{fk}.png", 24, 24, build_crow_face(fk))
    print(f"wrote {len(face_keys)} gg_crow_face_*.png mugshots (24x24 RGBA)")


if __name__ == "__main__":
    main()
