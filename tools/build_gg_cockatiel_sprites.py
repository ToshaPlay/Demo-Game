#!/usr/bin/env python3
"""Generate Sega Genesis 16-bit decorative Molotov Cockatiel (GT_oW7IWkAAcBmV.png)!
Sits exclusively on the Rift setup panel and never appears elsewhere.
2-frame animated flame crest + warm yellow plump cockatiel + pink cheek patch + tiny feet.
"""
import math
import struct
import zlib
from pathlib import Path

SPR = Path("Projekt/Assets/Sprites")
W, H = 32, 40

OUT = (16, 8, 8, 255)
BODY_HI = (252, 232, 134, 255)
BODY_MD = (224, 194, 88, 255)
BODY_SH = (168, 136, 54, 255)
CREST_Y = (255, 224, 82, 255)
CHEEK = (226, 98, 118, 255)
CHEEK_HI = (248, 146, 158, 255)
BEAK = (140, 108, 92, 255)
BEAK_DK = (82, 58, 48, 255)
EYE = (22, 14, 16, 255)
WHITE = (255, 248, 232, 255)
FEET = (182, 128, 112, 255)
FIRE_W = (255, 246, 178, 255)
FIRE_Y = (255, 196, 48, 255)
FIRE_O = (240, 96, 26, 255)
FIRE_R = (178, 34, 18, 255)
SMOKE = (58, 38, 36, 220)

def write_png(path: Path, w: int, h: int, grid):
    def ck(t, d):
        return struct.pack(">I4s", len(d), t) + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for p in grid[y]: raw.extend(p)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + ck(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + ck(b"IDAT", zlib.compress(bytes(raw), 6)) + ck(b"IEND", b""))

class C:
    def __init__(self):
        self.g = [[None] * W for _ in range(H)]
    def px(self, x, y, col):
        ix, iy = int(round(x)), int(round(y))
        if 0 <= ix < W and 0 <= iy < H: self.g[iy][ix] = col
    def get(self, x, y):
        return self.g[y][x] if 0 <= x < W and 0 <= y < H else None
    def ellipse(self, cx, cy, rx, ry, col, hi=None, sh=None):
        for y in range(int(cy - ry - 1), int(cy + ry + 2)):
            for x in range(int(cx - rx - 1), int(cx + rx + 2)):
                dx, dy = x - cx, y - cy
                if (dx*dx)/max(0.2, rx*rx) + (dy*dy)/max(0.2, ry*ry) <= 1.0:
                    cc = col
                    if hi is not None and sh is not None:
                        l = (-dx / max(1.0, rx)) * 0.4 + (-dy / max(1.0, ry)) * 0.65
                        cc = hi if l > 0.35 else (sh if l < -0.35 else col)
                    self.px(x, y, cc)
    def tri(self, x0, y0, x1, y1, x2, y2, col):
        def e(ax, ay, bx, by, px, py): return (px - ax)*(by - ay) - (py - ay)*(bx - ax)
        a = e(x0, y0, x1, y1, x2, y2)
        if abs(a) < 0.01: return
        s = 1.0 if a > 0 else -1.0
        for y in range(int(min(y0, y1, y2)), int(max(y0, y1, y2)) + 2):
            for x in range(int(min(x0, x1, x2)), int(max(x0, x1, x2)) + 2):
                if e(x0,y0,x1,y1,x,y)*s >= -0.05 and e(x1,y1,x2,y2,x,y)*s >= -0.05 and e(x2,y2,x0,y0,x,y)*s >= -0.05:
                    self.px(x, y, col)
    def outline(self):
        add = []
        for y in range(H):
            for x in range(W):
                if self.g[y][x] is not None: continue
                for dx, dy in ((-1,0),(1,0),(0,-1),(0,1)):
                    nc = self.get(x+dx, y+dy)
                    if nc is not None and nc[3] > 230:
                        add.append((x, y)); break
        for x, y in add: self.g[y][x] = OUT
    def to_grid(self):
        return [[self.g[y][x] if self.g[y][x] is not None else (0,0,0,0) for x in range(W)] for y in range(H)]

def build(f: int):
    c = C()
    # Soft warm smoke puffs behind flame
    c.ellipse(15 + f, 5, 4.5, 3.2, SMOKE)
    c.ellipse(18 - f, 7, 3.2, 2.5, SMOKE)

    # Cozy fire wisps behind feet/wings (matching meme's painted fire aura!)
    for fx, fh, fc in ((6, 10+f*2, FIRE_R), (8, 7, FIRE_O), (25, 11-f*2, FIRE_R), (23, 8, FIRE_O)):
        c.tri(fx - 2.5, 37, fx + 2.5, 37, fx + (f - 0.5), 37 - fh, fc)
    c.px(5, 22 - f * 2, FIRE_Y)
    c.px(26, 20 + f * 2, FIRE_O)

    # Tiny cockatiel feet perched on the panel edge!
    for lx in (13, 18):
        c.px(lx, 36, FEET); c.px(lx, 37, FEET)
        c.px(lx - 1, 38, FEET); c.px(lx, 38, FEET); c.px(lx + 1, 38, FEET)

    # Plump fluffy yellow cockatiel body & folded wing
    c.ellipse(16, 29, 7.6, 8.2, BODY_MD, BODY_HI, BODY_SH)
    c.ellipse(15, 29, 5.2, 6.4, BODY_HI)
    # Soft wing contours
    c.ellipse(10.5, 29.5, 2.6, 5.5, BODY_SH)
    c.ellipse(21.5, 29.5, 2.6, 5.5, BODY_SH)

    # Round head tilted slightly forward with stern cute expression!
    c.ellipse(16, 20.5, 5.6, 5.2, BODY_MD, BODY_HI, BODY_SH)
    # Signature bright rosy pink cheek patch!
    c.ellipse(12.2, 21.8, 1.9, 1.7, CHEEK, CHEEK_HI, CHEEK)
    # Serious dark eye w/ sharp brow ridge & glint!
    c.ellipse(15.2, 19.8, 1.2, 1.2, EYE)
    c.px(15.0, 19.5, WHITE)
    c.px(14.5, 18.6, BODY_SH); c.px(15.5, 18.6, BODY_SH)
    # Little curved grey-tan beak
    c.tri(17.5, 19.6, 20.8, 20.8, 18.0, 22.4, BEAK)
    c.px(19.8, 21.3, BEAK_DK)

    # Signature cockatiel crest sweeping UP and ERUPTING into blazing Molotov flames!!
    sway = 1.0 if f == 1 else -0.5
    c.tri(13, 16, 18.5, 16, 15.5 + sway, 10, CREST_Y)
    c.tri(13.5, 13, 17.5, 13, 16 + sway * 1.4, 8, FIRE_O)
    # Outer red/orange flame tongue
    c.ellipse(16 + sway, 8.5, 4.4, 4.8, FIRE_R)
    c.tri(12 + sway, 9, 20 + sway, 9, 16 + sway * 2, 1 + f, FIRE_O)
    # Mid golden flame core
    c.ellipse(16 + sway * 0.8, 9.2, 3.0, 3.5, FIRE_O)
    c.tri(13.5 + sway, 10, 18.5 + sway, 10, 15.8 + sway, 3.5 - f, FIRE_Y)
    # Bright white-hot wick center
    c.ellipse(16 + sway * 0.5, 10.5, 1.6, 2.0, FIRE_W)
    # Stray embers rising above crest
    c.px(13 + f, 3, FIRE_Y)
    c.px(19 - f, 2, FIRE_O)

    c.outline()
    return c.to_grid()

def main():
    SPR.mkdir(parents=True, exist_ok=True)
    for f in (0, 1):
        write_png(SPR / f"gg_cockatiel_{f}.png", W, H, build(f))
    print("wrote gg_cockatiel_0.png & gg_cockatiel_1.png!")

if __name__ == "__main__":
    main()
