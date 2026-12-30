#!/usr/bin/env python3
"""Generate 16-bit Sega-style sprites for all 4 Rift barrel types (fire, ice, shock, toxic)
plus 4-frame explosion animations for each type!

Outputs (in Projekt/Assets/Sprites/):
  gg_barrel_{type}_{0,1}.png          (24x28: intact & damaged/lit-fuse)
  gg_barrel_boom_{type}_{0,1,2,3}.png (48x48: 4-frame explosion animation)
"""
import math
import os
import struct
import zlib

OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "Projekt", "Assets", "Sprites")


def write_png(path, w, h, grid):
    raw_rows = []
    for y in range(h):
        row = bytearray([0])
        for x in range(w):
            c = grid[y][x]
            if c is None:
                row.extend((0, 0, 0, 0))
            else:
                row.extend((int(c[0]) & 255, int(c[1]) & 255, int(c[2]) & 255, int(c[3]) & 255))
        raw_rows.append(bytes(row))
    raw = b"".join(raw_rows)

    def chunk(tp, data):
        return struct.pack(">I", len(data)) + tp + data + struct.pack(">I", zlib.crc32(tp + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


class Canvas:
    def __init__(self, w, h):
        self.w = w
        self.h = h
        self.g = [[None for _ in range(w)] for _ in range(h)]

    def px(self, x, y, c):
        ix, iy = int(round(x)), int(round(y))
        if 0 <= ix < self.w and 0 <= iy < self.h:
            if c[3] >= 255 or self.g[iy][ix] is None:
                self.g[iy][ix] = c
            else:
                bg = self.g[iy][ix]
                a = c[3] / 255.0
                self.g[iy][ix] = (
                    int(c[0] * a + bg[0] * (1 - a)),
                    int(c[1] * a + bg[1] * (1 - a)),
                    int(c[2] * a + bg[2] * (1 - a)),
                    min(255, int(bg[3] + c[3] * (1 - bg[3] / 255.0))),
                )

    def rect(self, x0, y0, x1, y1, c):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                self.px(x, y, c)

    def ellipse(self, cx, cy, rx, ry, c):
        for y in range(int(cy - ry - 1), int(cy + ry + 2)):
            for x in range(int(cx - rx - 1), int(cx + rx + 2)):
                if ((x - cx) / max(0.1, rx)) ** 2 + ((y - cy) / max(0.1, ry)) ** 2 <= 1.0:
                    self.px(x, y, c)

    def ring(self, cx, cy, rx, ry, thick, c):
        for y in range(int(cy - ry - 2), int(cy + ry + 3)):
            for x in range(int(cx - rx - 2), int(cx + rx + 3)):
                d = math.sqrt(((x - cx) / max(0.1, rx)) ** 2 + ((y - cy) / max(0.1, ry)) ** 2)
                if 1.0 - thick / max(0.1, rx) <= d <= 1.0:
                    self.px(x, y, c)

    def line(self, x0, y0, x1, y1, c, w=1):
        steps = max(1, int(max(abs(x1 - x0), abs(y1 - y0)) * 2))
        for i in range(steps + 1):
            t = i / steps
            x = x0 + (x1 - x0) * t
            y = y0 + (y1 - y0) * t
            if w <= 1:
                self.px(x, y, c)
            else:
                self.ellipse(x, y, w * 0.5, w * 0.5, c)

    def outline(self, col=(18, 12, 24, 255)):
        copy = [row[:] for row in self.g]
        for y in range(self.h):
            for x in range(self.w):
                if copy[y][x] is None:
                    for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                        nx, ny = x + ox, y + oy
                        if 0 <= nx < self.w and 0 <= ny < self.h and copy[ny][nx] is not None and copy[ny][nx][3] > 200:
                            self.g[y][x] = col
                            break


BARREL_PALS = {
    "fire": {
        "dark": (118, 22, 28, 255),
        "mid": (196, 40, 44, 255),
        "hi": (244, 88, 62, 255),
        "spec": (255, 168, 130, 255),
        "band_d": (38, 30, 42, 255),
        "band_m": (72, 62, 82, 255),
        "band_h": (122, 112, 138, 255),
        "icon_a": (255, 228, 68, 255),
        "icon_b": (255, 118, 28, 255),
        "boom": [(255, 255, 220, 255), (255, 226, 72, 255), (255, 118, 32, 255), (168, 36, 36, 255), (48, 34, 42, 255)],
        "spark": (255, 232, 88, 255),
    },
    "ice": {
        "dark": (28, 92, 146, 255),
        "mid": (54, 152, 212, 255),
        "hi": (114, 216, 252, 255),
        "spec": (220, 252, 255, 255),
        "band_d": (44, 62, 86, 255),
        "band_m": (110, 146, 178, 255),
        "band_h": (198, 226, 246, 255),
        "icon_a": (236, 255, 255, 255),
        "icon_b": (120, 236, 255, 255),
        "boom": [(255, 255, 255, 255), (190, 248, 255, 255), (92, 206, 255, 255), (42, 118, 198, 255), (24, 52, 92, 255)],
        "spark": (198, 250, 255, 255),
    },
    "shock": {
        "dark": (34, 38, 98, 255),
        "mid": (66, 78, 168, 255),
        "hi": (114, 134, 224, 255),
        "spec": (190, 216, 255, 255),
        "band_d": (112, 74, 24, 255),
        "band_m": (196, 144, 42, 255),
        "band_h": (255, 222, 92, 255),
        "icon_a": (255, 246, 86, 255),
        "icon_b": (108, 236, 255, 255),
        "boom": [(255, 255, 255, 255), (144, 248, 255, 255), (255, 236, 74, 255), (98, 112, 255, 255), (36, 32, 92, 255)],
        "spark": (136, 246, 255, 255),
    },
    "toxic": {
        "dark": (36, 72, 34, 255),
        "mid": (58, 124, 46, 255),
        "hi": (112, 194, 58, 255),
        "spec": (198, 255, 112, 255),
        "band_d": (36, 34, 28, 255),
        "band_m": (82, 78, 52, 255),
        "band_h": (224, 198, 52, 255),
        "icon_a": (204, 255, 76, 255),
        "icon_b": (94, 212, 48, 255),
        "boom": [(236, 255, 180, 255), (176, 255, 64, 255), (94, 198, 42, 255), (48, 112, 36, 255), (26, 44, 28, 255)],
        "spark": (198, 255, 72, 255),
    },
}


def draw_icon(cv, kind, cx, cy, pal):
    a, b = pal["icon_a"], pal["icon_b"]
    if kind == "fire":
        # Crisp Sega flame diamond
        cv.ellipse(cx, cy + 1.5, 3.0, 2.8, b)
        cv.px(cx, cy - 3, b); cv.px(cx, cy - 2, b); cv.px(cx - 1, cy - 1, b); cv.px(cx + 1, cy - 1, b)
        cv.px(cx + 2, cy - 2, b); cv.px(cx - 2, cy, b)
        cv.ellipse(cx, cy + 2, 1.7, 1.9, a)
        cv.px(cx, cy - 1, a); cv.px(cx, cy, a)
    elif kind == "ice":
        # Crisp snowflake / crystal star
        cv.line(cx, cy - 3.5, cx, cy + 3.5, a)
        cv.line(cx - 3.5, cy, cx + 3.5, cy, a)
        cv.line(cx - 2.4, cy - 2.4, cx + 2.4, cy + 2.4, b)
        cv.line(cx + 2.4, cy - 2.4, cx - 2.4, cy + 2.4, b)
        cv.px(cx, cy, (255, 255, 255, 255))
    elif kind == "shock":
        # Crisp lightning bolt
        for ox, oy in ((1, -3), (0, -2), (-1, -1), (0, 0), (1, 0), (0, 1), (-1, 2), (-2, 3)):
            cv.px(cx + ox, cy + oy, a)
            cv.px(cx + ox + 1, cy + oy, b)
        cv.px(cx, cy - 3, b); cv.px(cx - 1, cy + 1, a)
    elif kind == "toxic":
        # Mini biohazard / skull droplet
        cv.ellipse(cx, cy - 0.5, 2.8, 2.3, a)
        cv.rect(cx - 2, cy + 1, cx + 2, cy + 2, a)
        cv.px(cx - 1, cy - 1, (22, 34, 18, 255))
        cv.px(cx + 1, cy - 1, (22, 34, 18, 255))
        cv.px(cx, cy + 2, (22, 34, 18, 255))
        cv.px(cx - 2, cy + 3, b); cv.px(cx + 2, cy + 3, b)


def make_barrel(kind, damaged):
    pal = BARREL_PALS[kind]
    cv = Canvas(24, 28)
    # 16-bit Sega cylindrical shading across x=5..18, y=5..25
    for y in range(6, 26):
        # Slight barrel bulge in the middle
        bulge = 1 if 10 <= y <= 21 else 0
        x0 = 5 - bulge
        x1 = 18 + bulge
        for x in range(x0, x1 + 1):
            u = (x - x0) / max(1, x1 - x0)
            if u < 0.16 or u > 0.80:
                col = pal["dark"]
            elif 0.22 <= u <= 0.36:
                col = pal["hi"]
            elif 0.36 < u <= 0.44 and (x + y) % 2 == 0:
                col = pal["spec"]
            elif u > 0.62:
                col = pal["dark"] if (x + y) % 3 == 0 else pal["mid"]
            else:
                col = pal["mid"]
            cv.px(x, y, col)
    # Metallic top lid rim & subtle specular
    for x in range(6, 18):
        cv.px(x, 5, pal["band_h"] if 7 <= x <= 11 else pal["band_m"])
        cv.px(x, 6, pal["band_d"])
    # Bottom rim
    for x in range(5, 19):
        cv.px(x, 25, pal["band_d"])
        cv.px(x, 24, pal["band_m"] if 7 <= x <= 11 else pal["band_d"])
    # Upper & lower riveted metal bands
    for by in (9, 21):
        for x in range(4, 20):
            if by == 9 and (x == 4 or x == 19):
                continue
            c = pal["band_h"] if 6 <= x <= 10 else (pal["band_d"] if x >= 16 else pal["band_m"])
            cv.px(x, by, c)
            cv.px(x, by + 1, pal["band_d"])
        # Rivets
        for rx in (6, 11, 17):
            cv.px(rx, by, pal["spec"] if kind == "ice" else (242, 236, 214, 255))
    # Hazard stripe accent on toxic
    if kind == "toxic":
        for x in range(5, 19):
            cv.px(x, 21, (240, 210, 48, 255) if (x // 2) % 2 == 0 else (28, 28, 24, 255))
    # Center emblem icon
    draw_icon(cv, kind, 11, 15, pal)
    # Top cap / valve
    cv.rect(9, 3, 12, 4, pal["band_m"])
    cv.px(9, 3, pal["band_h"])
    # Special element garnish
    if kind == "ice":
        # Frost drips along top rim
        for fx in (7, 13, 16):
            cv.px(fx, 7, pal["spec"])
            cv.px(fx, 8, pal["hi"])
    elif kind == "shock":
        # Dual copper mini-coils protruding from lid
        cv.px(7, 4, pal["band_h"]); cv.px(16, 4, pal["band_h"])
        cv.px(7, 3, pal["icon_b"]); cv.px(16, 3, pal["icon_b"])
    elif kind == "toxic":
        # Oozing green slime drip on right side
        cv.px(15, 7, pal["icon_a"]); cv.px(15, 8, pal["icon_a"]); cv.px(15, 9, pal["icon_b"])
        cv.px(16, 7, pal["icon_b"])
    # Damaged / lit-fuse frame!
    if damaged:
        # Dark jagged crack across upper side
        for cx0, cy0 in ((7, 11), (8, 12), (9, 12), (14, 17), (15, 18), (16, 17)):
            cv.px(cx0, cy0, (24, 12, 20, 255))
        # Bright glowing leak / spark at top cap!
        cv.ellipse(11, 2.2, 2.5, 2.0, pal["spark"])
        cv.px(11, 2, (255, 255, 255, 255))
        cv.px(8, 1, pal["icon_b"]); cv.px(14, 1, pal["icon_a"]); cv.px(11, 0, pal["icon_a"])
        # Elemental leak pixels
        cv.px(7, 13, pal["icon_a"]); cv.px(16, 18, pal["icon_a"])
    cv.outline((16, 10, 22, 255))
    return cv


def make_boom(kind, frame):
    pal = BARREL_PALS[kind]
    c0, c1, c2, c3, c4 = pal["boom"]
    cv = Canvas(48, 48)
    cx, cy = 24.0, 24.0
    if frame == 0:
        # Core flash + tight shock ring + sharp spikes
        cv.ellipse(cx, cy, 12, 12, c2)
        cv.ellipse(cx, cy, 9, 9, c1)
        cv.ellipse(cx, cy, 5.5, 5.5, c0)
        for ang_d in range(0, 360, 45):
            a = math.radians(ang_d)
            cv.line(cx + math.cos(a) * 8, cy + math.sin(a) * 8, cx + math.cos(a) * 16, cy + math.sin(a) * 16, c1, 2)
    elif frame == 1:
        # Full billowing 16-bit Sega explosion burst!
        blobs = [(0, 0, 14), (-9, -6, 8), (10, -5, 8), (-8, 7, 7), (9, 7, 8), (0, -10, 8), (0, 10, 7)]
        for bx, by, br in blobs:
            cv.ellipse(cx + bx, cy + by, br + 1.5, br + 1.5, c3)
        for bx, by, br in blobs:
            cv.ellipse(cx + bx, cy + by, br - 1.2, br - 1.2, c2)
        cv.ellipse(cx - 1, cy - 1, 10, 9, c1)
        cv.ellipse(cx - 1, cy - 2, 5.5, 5.0, c0)
        # Sharp radial sparks / shards
        for ang_d in (20, 70, 125, 165, 215, 260, 310, 350):
            a = math.radians(ang_d)
            cv.line(cx + math.cos(a) * 14, cy + math.sin(a) * 14, cx + math.cos(a) * 21, cy + math.sin(a) * 21, c1, 1)
    elif frame == 2:
        # Expanding smoky / elemental ring + debris
        blobs = [(-11, -8, 8), (11, -9, 9), (-12, 8, 8), (10, 9, 8), (0, -13, 7), (0, 12, 7)]
        for bx, by, br in blobs:
            cv.ellipse(cx + bx, cy + by, br + 1, br + 1, c4)
        for bx, by, br in blobs:
            cv.ellipse(cx + bx, cy + by, br - 2, br - 2, c3)
        cv.ring(cx, cy, 17, 17, 3.0, c2)
        for bx, by in ((-8, -5), (7, -4), (-5, 7), (8, 5), (0, -11)):
            cv.ellipse(cx + bx, cy + by, 2.8, 2.5, c1)
        # Flying metal hoop fragments
        for fx, fy in ((5, 6), (42, 9), (7, 41), (40, 39)):
            cv.rect(fx, fy, fx + 2, fy + 1, pal["band_m"])
    else:
        # Dissipating wisps + fading embers/crystals/bubbles
        for bx, by, br in ((-14, -10, 5.5), (13, -12, 6.0), (-13, 11, 5.0), (14, 10, 5.5), (1, -15, 5.0), (-2, 15, 4.5)):
            cv.ellipse(cx + bx, cy + by, br, br, (c4[0], c4[1], c4[2], 195))
            cv.ellipse(cx + bx - 1, cy + by - 1, br * 0.5, br * 0.5, (c3[0], c3[1], c3[2], 175))
        for ex, ey in ((14, 16), (34, 15), (17, 33), (33, 31), (24, 9), (25, 38)):
            cv.px(ex, ey, c1)
            cv.px(ex + 1, ey, (c2[0], c2[1], c2[2], 190))

    # Type-specific extra VFX signature on frames 0-2!
    if kind == "shock" and frame <= 2:
        # Jagged electric arcs shooting out!
        for x0, y0, x1, y1 in ((24, 24, 6, 12), (24, 24, 42, 14), (24, 24, 8, 36), (24, 24, 40, 38)):
            mx1 = (x0 + x1) * 0.5 + (3 if frame % 2 == 0 else -3)
            my1 = (y0 + y1) * 0.5 + (-3 if frame % 2 == 0 else 3)
            cv.line(x0, y0, mx1, my1, c0 if frame == 0 else c1, 1)
            cv.line(mx1, my1, x1, y1, c2, 1)
    elif kind == "ice" and frame <= 2:
        # Sharp diamond ice shards
        r = 12 + frame * 5
        for ang_d in (0, 60, 120, 180, 240, 300):
            a = math.radians(ang_d + 15)
            sx, sy = cx + math.cos(a) * r, cy + math.sin(a) * r
            cv.ellipse(sx, sy, 2.2, 2.2, c0)
            cv.px(sx, sy - 2, c1)
    elif kind == "toxic" and frame <= 2:
        # Bubbling acid droplets
        for bx, by, br in ((10, 14, 2.5), (37, 16, 3.0), (14, 34, 2.8), (35, 33, 2.4)):
            cv.ellipse(bx, by - frame * 2, br, br, c1)
            cv.px(bx - 1, by - frame * 2 - 1, c0)
    return cv


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    count = 0
    for kind in ("fire", "ice", "shock", "toxic"):
        for dmg in (0, 1):
            cv = make_barrel(kind, bool(dmg))
            p = os.path.join(OUT_DIR, f"gg_barrel_{kind}_{dmg}.png")
            write_png(p, cv.w, cv.h, cv.g)
            count += 1
        for fr in range(4):
            cv = make_boom(kind, fr)
            p = os.path.join(OUT_DIR, f"gg_barrel_boom_{kind}_{fr}.png")
            write_png(p, cv.w, cv.h, cv.g)
            count += 1
    print(f"Generated {count} Sega barrel & explosion sprites in {OUT_DIR}")


if __name__ == "__main__":
    main()
