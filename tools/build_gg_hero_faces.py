#!/usr/bin/env python3
"""Generate 12 crisp 24x24 RGBA Sega Genesis mugshot portraits for the Rift-Slayer hero HUD
displayed directly under the HP / EN vertical bars in «Разлом Гансо» (both Godot & Web):
- idle_0, idle_1 (confident normal / subtle blink)
- low_0, low_1   (weary bruised low HP / gritted blink)
- hurt           (shocked grimace wince on damage)
- block          (narrowed determination behind raised fist)
- parry          (fierce triumphant smirk + gleaming cyan eye glint!)
- kick           (intense battle yell / flying grit)
- ls_0, ls_1     (golden Last Stand halo, radiant heroic aura!)
- ls_low         (scorched cracked ember-gold & crimson fierce survivor!)
- ko             (defeated X-eyes)
"""
import math
import struct
import zlib
from pathlib import Path

OUT = Path("Projekt/Assets/Sprites")
S = 24

OUTLINE = (18, 12, 28, 255)
FUR_HI = (84, 174, 244, 255)
FUR_MD = (34, 92, 172, 255)
FUR_SH = (18, 42, 94, 255)
MUZ_HI = (212, 218, 232, 255)
MUZ_MD = (146, 158, 182, 255)
SCARF_HI = (238, 48, 72, 255)
SCARF_MD = (164, 20, 42, 255)
SCARF_CR = (224, 200, 152, 255)
GOLD = (255, 218, 72, 255)
WHITE = (252, 254, 255, 255)
PUPIL = (16, 12, 26, 255)
CYAN = (98, 248, 255, 255)
BLOOD = (232, 32, 48, 255)
GLOVE_HI = (142, 156, 182, 255)
GLOVE_MD = (72, 84, 108, 255)
GLOVE_SH = (40, 46, 66, 255)


def write_png(path: Path, grid) -> None:
    raw = bytearray()
    for y in range(S):
        raw.append(0)
        for x in range(S):
            raw.extend(grid[y][x])
    def ch(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + ch(b"IHDR", struct.pack(">IIBBBBB", S, S, 8, 6, 0, 0, 0)) + ch(b"IDAT", zlib.compress(bytes(raw), 9)) + ch(b"IEND", b""))


class Face:
    def __init__(self, bg=(14, 10, 26, 255)):
        self.g = [[bg for _ in range(S)] for _ in range(S)]

    def px(self, x, y, col):
        ix, iy = int(round(x)), int(round(y))
        if 0 <= ix < S and 0 <= iy < S:
            self.g[iy][ix] = col

    def ellipse(self, cx, cy, rx, ry, col, hi=None, sh=None):
        for y in range(max(0, int(cy - ry - 1)), min(S, int(cy + ry + 2))):
            for x in range(max(0, int(cx - rx - 1)), min(S, int(cx + rx + 2))):
                dx, dy = x - cx, y - cy
                if (dx * dx) / max(0.2, rx * rx) + (dy * dy) / max(0.2, ry * ry) <= 1.0:
                    c = col
                    if hi is not None and sh is not None:
                        l = (-dx / max(1.0, rx)) * 0.55 + (-dy / max(1.0, ry)) * 0.65
                        c = hi if l > 0.42 else (sh if l < -0.35 else col)
                    self.px(x, y, c)

    def line(self, x0, y0, x1, y1, col):
        steps = int(max(abs(x1 - x0), abs(y1 - y0), 1)) + 1
        for i in range(steps):
            u = i / max(1, steps - 1)
            self.px(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, col)

    def tri(self, x0, y0, x1, y1, x2, y2, col):
        def e(ax, ay, bx, by, px, py): return (px - ax) * (by - ay) - (py - ay) * (bx - ax)
        area = e(x0, y0, x1, y1, x2, y2)
        if abs(area) < 0.01: return
        sgn = 1.0 if area > 0 else -1.0
        for y in range(max(0, int(min(y0, y1, y2))), min(S, int(max(y0, y1, y2)) + 2)):
            for x in range(max(0, int(min(x0, x1, x2))), min(S, int(max(x0, x1, x2)) + 2)):
                if e(x0, y0, x1, y1, x, y) * sgn >= -0.05 and e(x1, y1, x2, y2, x, y) * sgn >= -0.05 and e(x2, y2, x0, y0, x, y) * sgn >= -0.05:
                    self.px(x, y, col)

    def build_portrait(self, mode="idle_0"):
        # Theme palettes per state!
        if mode in ("ls_0", "ls_1"):
            bg_c = (42, 26, 6, 255)
            f_hi, f_md, f_sh = (255, 248, 178, 255), (255, 198, 42, 255), (168, 86, 16, 255)
            s_hi, s_md = (255, 252, 212, 255), (255, 168, 32, 255)
            eye_bg = (218, 255, 255, 255)
        elif mode == "ls_low":
            bg_c = (46, 10, 14, 255)
            f_hi, f_md, f_sh = (255, 216, 92, 255), (236, 114, 24, 255), (132, 34, 18, 255)
            s_hi, s_md = (255, 198, 62, 255), (206, 32, 48, 255)
            eye_bg = (255, 232, 168, 255)
        elif mode in ("low_0", "low_1"):
            bg_c = (28, 10, 18, 255)
            f_hi, f_md, f_sh = (104, 128, 166, 255), (56, 72, 104, 255), (26, 32, 54, 255)
            s_hi, s_md = (176, 48, 64, 255), (112, 20, 36, 255)
            eye_bg = (232, 212, 212, 255)
        elif mode == "hurt":
            bg_c = (62, 12, 22, 255)
            f_hi, f_md, f_sh = (118, 172, 232, 255), (48, 92, 168, 255), (24, 44, 92, 255)
            s_hi, s_md = SCARF_HI, SCARF_MD
            eye_bg = WHITE
        elif mode in ("block", "parry"):
            bg_c = (10, 34, 48, 255) if mode == "parry" else (12, 22, 40, 255)
            f_hi, f_md, f_sh = FUR_HI, FUR_MD, FUR_SH
            s_hi, s_md = SCARF_HI, SCARF_MD
            eye_bg = WHITE
        elif mode == "ko":
            bg_c = (18, 8, 14, 255)
            f_hi, f_md, f_sh = (82, 98, 128, 255), (42, 54, 78, 255), (22, 26, 42, 255)
            s_hi, s_md = (158, 36, 52, 255), (96, 18, 30, 255)
            eye_bg = (224, 210, 214, 255)
        else:
            bg_c = (16, 12, 30, 255)
            f_hi, f_md, f_sh = FUR_HI, FUR_MD, FUR_SH
            s_hi, s_md = SCARF_HI, SCARF_MD
            eye_bg = WHITE

        self.g = [[bg_c for _ in range(S)] for _ in range(S)]
        # Subtle Genesis scanline/stripe background aura
        for y in range(0, S, 4):
            for x in range(S):
                self.g[y][x] = (min(255, bg_c[0] + 6), min(255, bg_c[1] + 5), min(255, bg_c[2] + 10), 255)

        dy = 1 if mode in ("hurt", "ko") else (-1 if mode in ("ls_1", "parry") else 0)
        cx, cy = 12.0, 11.5 + dy

        # Halo for Last Stand modes!
        if mode in ("ls_0", "ls_1"):
            hy = 2 if mode == "ls_1" else 3
            self.line(6, hy, 17, hy, GOLD)
            self.line(8, hy, 15, hy, (255, 254, 212, 255))
        elif mode == "ls_low":
            self.line(6, 3, 10, 3, BLOOD)
            self.line(13, 4, 17, 4, GOLD)

        # Back spiky quills + triangular ears
        self.tri(4, 10 + dy, 0, 8 + dy, 5, 14 + dy, f_sh)
        self.tri(5, 7 + dy, 1, 2 + dy, 9, 6 + dy, f_hi)
        self.tri(14, 6 + dy, 19, 1 + dy, 19, 9 + dy, f_hi)
        self.tri(17, 10 + dy, 22, 8 + dy, 18, 14 + dy, f_md)
        # Main rounded head
        self.ellipse(cx, cy, 6.8, 6.2, f_md, f_hi, f_sh)
        # Cream/silver lower muzzle
        self.ellipse(cx + 0.8, cy + 3.2, 4.8, 2.8, MUZ_MD, MUZ_HI, (104, 114, 138, 255))
        # Iconic crimson scarf framing chin!
        self.ellipse(cx, 20.5 + min(0, dy), 9.2, 3.2, s_md, s_hi, s_md)
        self.line(5, 22, 18, 22, SCARF_CR)
        self.px(14, 19, GOLD); self.px(15, 19, GOLD)

        # Eyes + expressions!
        ey = cy - 0.8
        if mode in ("idle_1", "low_1"):
            # Gentle blink / weary squint
            self.line(8, ey, 11, ey, OUTLINE)
            self.line(13, ey, 16, ey, OUTLINE)
            if mode == "low_1":
                self.line(8, ey - 1, 11, ey, OUTLINE)
                self.line(16, ey - 1, 13, ey, OUTLINE)
        elif mode == "hurt":
            # Shocked ">" "<" wince eyes!
            self.ellipse(9.5, ey, 2.3, 2.1, eye_bg)
            self.ellipse(14.5, ey, 2.3, 2.1, eye_bg)
            self.px(8, ey - 1, OUTLINE); self.px(10, ey, OUTLINE); self.px(8, ey + 1, OUTLINE)
            self.px(16, ey - 1, OUTLINE); self.px(14, ey, OUTLINE); self.px(16, ey + 1, OUTLINE)
            self.px(20, 6, BLOOD); self.px(21, 9, BLOOD); self.px(4, 15, BLOOD)
        elif mode == "ko":
            # Defeated X eyes!
            for ex in (9, 15):
                self.ellipse(ex, ey, 2.1, 2.0, eye_bg)
                self.px(ex - 1, ey - 1, OUTLINE); self.px(ex + 1, ey + 1, OUTLINE)
                self.px(ex + 1, ey - 1, OUTLINE); self.px(ex - 1, ey + 1, OUTLINE)
                self.px(ex, ey, OUTLINE)
        else:
            # Crisp expressive Genesis eyes!
            self.ellipse(9.5, ey, 2.3, 2.5, eye_bg)
            self.ellipse(14.8, ey, 2.3, 2.5, eye_bg)
            pcol = CYAN if mode == "parry" else (BLOOD if mode == "ls_low" else PUPIL)
            self.px(10, ey, pcol); self.px(10, ey + 1, pcol)
            self.px(15, ey, pcol); self.px(15, ey + 1, pcol)
            self.px(9, ey - 1, WHITE); self.px(14, ey - 1, WHITE)
            # Brows per mood!
            if mode in ("block", "parry", "kick", "ls_0", "ls_1", "ls_low", "low_0"):
                self.line(7, ey - 3, 12, ey - 1.5, OUTLINE)
                self.line(17, ey - 3, 12.5, ey - 1.5, OUTLINE)
            if mode == "parry":
                # Blazing cyan gleam slash over eye!
                self.line(14, ey - 2, 20, ey - 5, CYAN)
                self.line(16, ey - 1, 21, ey - 1, WHITE)
                self.px(19, ey - 4, WHITE)
            if mode in ("low_0", "ls_low"):
                # Sweat drop + bruised cheek scuff!
                self.px(19, 8, (112, 224, 255, 255)); self.px(19, 9, WHITE)
                self.px(7, cy + 3, BLOOD); self.px(16, cy + 2, BLOOD)

        # Mouth
        my = cy + 3.4
        if mode in ("idle_0", "idle_1", "parry", "ls_0", "ls_1"):
            self.line(11, my + 0.5, 14, my, OUTLINE)
            if mode == "parry":
                self.line(12, my, 15, my - 0.5, WHITE)
        elif mode in ("hurt", "kick"):
            self.ellipse(12.5, my + 0.2, 2.3, 1.5, (52, 10, 20, 255))
            self.line(11, my - 0.6, 14, my - 0.6, WHITE)
        elif mode in ("low_0", "low_1", "ls_low"):
            self.line(10, my + 0.4, 15, my + 0.4, WHITE)
            self.px(12, my + 0.4, OUTLINE)
        elif mode == "ko":
            self.line(10, my + 0.5, 15, my + 0.5, OUTLINE)

        # Raised armored glove in front of chin/cheek during BLOCK!
        if mode == "block":
            self.ellipse(18.5, 16.5, 3.8, 5.2, GLOVE_MD, GLOVE_HI, GLOVE_SH)
            self.line(21.5, 13, 21.5, 20, CYAN)
            self.line(16.5, 16, 20.5, 16, GLOVE_SH)

        return self.g


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    modes = ["idle_0", "idle_1", "low_0", "low_1", "hurt", "block", "parry", "kick", "ls_0", "ls_1", "ls_low", "ko"]
    for m in modes:
        f = Face()
        write_png(OUT / f"gg_face_{m}.png", f.build_portrait(m))
        print(f"wrote gg_face_{m}.png (24x24)")
    print(f"DONE: {len(modes)} animated hero face mugshots!")


if __name__ == "__main__":
    main()
