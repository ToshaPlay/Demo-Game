#!/usr/bin/env python3
"""Generate ALL 27 crisp 24x24 RGBA Sega Genesis mugshot portraits for the Rift-Slayer hero HUD:
Base states x actions:
- normal : idle_0, idle_1, hurt, block, parry, kick, heal
- low    : low_0, low_1, low_hurt, low_block, low_parry, low_kick, low_heal
- ls     : ls_0, ls_1, ls_hurt, ls_block, ls_parry, ls_kick, ls_heal
- ls_low : ls_low, ls_low_hurt, ls_low_block, ls_low_parry, ls_low_kick
- ko     : ko (also slides over the countdown timer in the Rift Game Over dark room!)
"""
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
HEAL_HI = (118, 255, 192, 255)
HEAL_MD = (36, 214, 128, 255)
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
    def __init__(self):
        self.g = [[(14, 10, 26, 255) for _ in range(S)] for _ in range(S)]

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
        if abs(area) < 0.01:
            return
        sgn = 1.0 if area > 0 else -1.0
        for y in range(max(0, int(min(y0, y1, y2))), min(S, int(max(y0, y1, y2)) + 2)):
            for x in range(max(0, int(min(x0, x1, x2))), min(S, int(max(x0, x1, x2)) + 2)):
                if e(x0, y0, x1, y1, x, y) * sgn >= -0.05 and e(x1, y1, x2, y2, x, y) * sgn >= -0.05 and e(x2, y2, x0, y0, x, y) * sgn >= -0.05:
                    self.px(x, y, col)

    def build_portrait(self, hp_state: str, action: str):
        # 1. Theme palette per HP/LS state!
        if hp_state == "ko":
            bg_c = (18, 8, 14, 255)
            f_hi, f_md, f_sh = (82, 98, 128, 255), (42, 54, 78, 255), (22, 26, 42, 255)
            s_hi, s_md = (158, 36, 52, 255), (96, 18, 30, 255)
            eye_bg = (224, 210, 214, 255)
            g_hi, g_md, g_sh = GLOVE_HI, GLOVE_MD, GLOVE_SH
        elif hp_state == "ls":
            bg_c = (44, 26, 6, 255)
            f_hi, f_md, f_sh = (255, 248, 178, 255), (255, 198, 42, 255), (168, 86, 16, 255)
            s_hi, s_md = (255, 252, 212, 255), (255, 168, 32, 255)
            eye_bg = (218, 255, 255, 255)
            g_hi, g_md, g_sh = (255, 244, 168, 255), (224, 152, 34, 255), (128, 62, 14, 255)
        elif hp_state == "ls_low":
            bg_c = (48, 10, 14, 255)
            f_hi, f_md, f_sh = (255, 216, 92, 255), (236, 114, 24, 255), (132, 34, 18, 255)
            s_hi, s_md = (255, 198, 62, 255), (206, 32, 48, 255)
            eye_bg = (255, 232, 168, 255)
            g_hi, g_md, g_sh = (255, 192, 82, 255), (192, 62, 28, 255), (96, 22, 18, 255)
        elif hp_state == "low":
            bg_c = (28, 10, 18, 255)
            f_hi, f_md, f_sh = (104, 128, 166, 255), (56, 72, 104, 255), (26, 32, 54, 255)
            s_hi, s_md = (176, 48, 64, 255), (112, 20, 36, 255)
            eye_bg = (232, 212, 212, 255)
            g_hi, g_md, g_sh = (128, 134, 158, 255), (68, 72, 92, 255), (36, 38, 52, 255)
        else:
            bg_c = (16, 12, 30, 255)
            f_hi, f_md, f_sh = FUR_HI, FUR_MD, FUR_SH
            s_hi, s_md = SCARF_HI, SCARF_MD
            eye_bg = WHITE
            g_hi, g_md, g_sh = GLOVE_HI, GLOVE_MD, GLOVE_SH

        # Action background tint accent!
        if action == "hurt":
            bg_c = (min(255, bg_c[0] + 40), max(0, bg_c[1] - 4), max(0, bg_c[2] - 4), 255)
        elif action == "parry":
            bg_c = (min(255, bg_c[0] + 6), min(255, bg_c[1] + 24), min(255, bg_c[2] + 30), 255)
        elif action == "heal":
            bg_c = (min(255, bg_c[0] + 4), min(255, bg_c[1] + 38), min(255, bg_c[2] + 22), 255)
        elif action == "block":
            bg_c = (min(255, bg_c[0] + 2), min(255, bg_c[1] + 10), min(255, bg_c[2] + 18), 255)

        self.g = [[bg_c for _ in range(S)] for _ in range(S)]
        for y in range(0, S, 4):
            for x in range(S):
                self.g[y][x] = (min(255, bg_c[0] + 6), min(255, bg_c[1] + 5), min(255, bg_c[2] + 10), 255)

        dy = 1 if (hp_state == "ko" or action == "hurt") else (-1 if action in ("parry", "idle_1_ls", "heal") else 0)
        cx, cy = 12.0, 11.5 + dy

        # Halo for Last Stand states!
        if hp_state == "ls":
            hy = 2 if action in ("idle_1_ls", "parry", "kick", "heal") else 3
            if action == "hurt":
                # Flickering slanted halo on hit!
                self.line(5, hy + 1, 16, hy - 1, GOLD)
            else:
                self.line(6, hy, 17, hy, GOLD)
                self.line(8, hy, 15, hy, (255, 254, 212, 255))
        elif hp_state == "ls_low":
            self.line(5, 3 + (1 if action == "hurt" else 0), 10, 3, BLOOD)
            self.line(13, 4, 18, 3, GOLD)

        # Back spiky quills + triangular ears
        self.tri(4, 10 + dy, 0, 8 + dy, 5, 14 + dy, f_sh)
        self.tri(5, 7 + dy, 1, 2 + dy, 9, 6 + dy, f_hi)
        self.tri(14, 6 + dy, 19, 1 + dy, 19, 9 + dy, f_hi)
        self.tri(17, 10 + dy, 22, 8 + dy, 18, 14 + dy, f_md)
        # Main rounded head
        self.ellipse(cx, cy, 6.8, 6.2, f_md, f_hi, f_sh)
        # Muzzle
        self.ellipse(cx + 0.8, cy + 3.2, 4.8, 2.8, MUZ_MD, MUZ_HI, (104, 114, 138, 255))
        # Iconic scarf framing chin!
        self.ellipse(cx, 20.5 + min(0, dy), 9.2, 3.2, s_md, s_hi, s_md)
        self.line(5, 22, 18, 22, SCARF_CR)
        self.px(14, 19, GOLD); self.px(15, 19, GOLD)

        # Eyes + expressions!
        ey = cy - 0.8
        if hp_state == "ko":
            for ex in (9, 15):
                self.ellipse(ex, ey, 2.1, 2.0, eye_bg)
                self.px(ex - 1, ey - 1, OUTLINE); self.px(ex + 1, ey + 1, OUTLINE)
                self.px(ex + 1, ey - 1, OUTLINE); self.px(ex - 1, ey + 1, OUTLINE)
                self.px(ex, ey, OUTLINE)
        elif action == "blink":
            self.line(8, ey, 11, ey, OUTLINE)
            self.line(13, ey, 16, ey, OUTLINE)
            if hp_state == "low":
                self.line(8, ey - 1, 11, ey, OUTLINE)
                self.line(16, ey - 1, 13, ey, OUTLINE)
        elif action == "heal":
            # Relieved joyful closed "^  ^" healing eyes!
            self.px(8, ey, OUTLINE); self.px(9, ey - 1, OUTLINE); self.px(10, ey - 1, OUTLINE); self.px(11, ey, OUTLINE)
            self.px(13, ey, OUTLINE); self.px(14, ey - 1, OUTLINE); self.px(15, ey - 1, OUTLINE); self.px(16, ey, OUTLINE)
            # Soft glowing emerald-cyan sparkles + crisp "+" cross!
            for sx, sy, sc in ((3, 6, HEAL_HI), (20, 5, HEAL_HI), (20, 14, HEAL_MD), (4, 15, HEAL_MD)):
                self.px(sx, sy, sc)
            self.line(18, 7, 22, 7, HEAL_HI)
            self.line(20, 5, 20, 9, HEAL_HI)
            self.px(20, 7, WHITE)
        elif action == "hurt":
            # Shocked ">" "<" wince eyes + crimson pain sparks!
            self.ellipse(9.5, ey, 2.3, 2.1, eye_bg)
            self.ellipse(14.5, ey, 2.3, 2.1, eye_bg)
            self.px(8, ey - 1, OUTLINE); self.px(10, ey, OUTLINE); self.px(8, ey + 1, OUTLINE)
            self.px(16, ey - 1, OUTLINE); self.px(14, ey, OUTLINE); self.px(16, ey + 1, OUTLINE)
            self.px(20, 6, BLOOD); self.px(21, 9, BLOOD); self.px(4, 15, BLOOD)
            if hp_state in ("low", "ls_low"):
                self.px(6, cy + 3, BLOOD); self.px(17, cy + 2, BLOOD)
                self.px(19, 13, BLOOD)
            if hp_state in ("ls", "ls_low"):
                self.px(3, 5, GOLD); self.px(21, 4, GOLD)
        else:
            # Crisp expressive Genesis eyes!
            self.ellipse(9.5, ey, 2.3, 2.5, eye_bg)
            self.ellipse(14.8, ey, 2.3, 2.5, eye_bg)
            pcol = CYAN if action == "parry" else (BLOOD if hp_state == "ls_low" else PUPIL)
            self.px(10, ey, pcol); self.px(10, ey + 1, pcol)
            self.px(15, ey, pcol); self.px(15, ey + 1, pcol)
            self.px(9, ey - 1, WHITE); self.px(14, ey - 1, WHITE)
            if action in ("block", "parry", "kick") or hp_state in ("ls", "ls_low", "low"):
                self.line(7, ey - 3, 12, ey - 1.5, OUTLINE)
                self.line(17, ey - 3, 12.5, ey - 1.5, OUTLINE)
            if action == "parry":
                sc_p = GOLD if hp_state == "ls" else (BLOOD if hp_state == "ls_low" else CYAN)
                self.line(14, ey - 2, 20, ey - 5, sc_p)
                self.line(16, ey - 1, 21, ey - 1, WHITE)
                self.px(19, ey - 4, WHITE)
            if hp_state in ("low", "ls_low"):
                self.px(19, 8, (112, 224, 255, 255)); self.px(19, 9, WHITE)
                self.px(7, cy + 3, BLOOD); self.px(16, cy + 2, BLOOD)
            if hp_state == "ls" and action == "kick":
                self.px(3, 6, GOLD); self.px(20, 6, WHITE); self.px(21, 13, GOLD)

        # Mouth (always readable!)
        my = cy + 3.4
        if action == "heal":
            self.line(10, my, 12, my + 1, OUTLINE)
            self.line(12, my + 1, 15, my, OUTLINE)
        elif action in ("hurt", "kick"):
            self.ellipse(12.5, my + 0.2, 2.3, 1.5, (52, 10, 20, 255))
            self.line(11, my - 0.6, 14, my - 0.6, WHITE)
            if action == "kick" and hp_state == "ls_low":
                self.px(20, 12, BLOOD); self.px(3, 11, GOLD)
        elif action in ("idle", "blink", "parry", "idle_1_ls"):
            if hp_state in ("low", "ls_low") and action != "parry":
                self.line(10, my + 0.4, 15, my + 0.4, WHITE)
                self.px(12, my + 0.4, OUTLINE)
            else:
                self.line(11, my + 0.5, 14, my, OUTLINE)
                if action == "parry":
                    self.line(12, my, 15, my - 0.5, WHITE)
        elif hp_state == "ko":
            self.line(10, my + 0.5, 15, my + 0.5, OUTLINE)

        # Raised armored forearm glove during BLOCK!
        if action == "block":
            self.ellipse(18.5, 16.5, 3.8, 5.2, g_md, g_hi, g_sh)
            edge_c = GOLD if hp_state == "ls" else (BLOOD if hp_state == "ls_low" else CYAN)
            self.line(21.5, 13, 21.5, 20, edge_c)
            self.line(16.5, 16, 20.5, 16, g_sh)

        return self.g


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    specs = [
        ("idle_0", "normal", "idle"),
        ("idle_1", "normal", "blink"),
        ("hurt", "normal", "hurt"),
        ("block", "normal", "block"),
        ("parry", "normal", "parry"),
        ("kick", "normal", "kick"),
        ("heal", "normal", "heal"),
        ("low_0", "low", "idle"),
        ("low_1", "low", "blink"),
        ("low_hurt", "low", "hurt"),
        ("low_block", "low", "block"),
        ("low_parry", "low", "parry"),
        ("low_kick", "low", "kick"),
        ("low_heal", "low", "heal"),
        ("ls_0", "ls", "idle"),
        ("ls_1", "ls", "idle_1_ls"),
        ("ls_hurt", "ls", "hurt"),
        ("ls_block", "ls", "block"),
        ("ls_parry", "ls", "parry"),
        ("ls_kick", "ls", "kick"),
        ("ls_heal", "ls", "heal"),
        ("ls_low", "ls_low", "idle"),
        ("ls_low_hurt", "ls_low", "hurt"),
        ("ls_low_block", "ls_low", "block"),
        ("ls_low_parry", "ls_low", "parry"),
        ("ls_low_kick", "ls_low", "kick"),
        ("ko", "ko", "idle"),
    ]
    for name, hs, act in specs:
        f = Face()
        write_png(OUT / f"gg_face_{name}.png", f.build_portrait(hs, act))
        print(f"wrote gg_face_{name}.png (24x24)")
    print(f"DONE: {len(specs)} animated hero face mugshots!")


if __name__ == "__main__":
    main()
