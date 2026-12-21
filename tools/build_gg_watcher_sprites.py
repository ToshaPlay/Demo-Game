#!/usr/bin/env python3
"""Generate Sega Genesis 16-bit easter-egg WATCHER sprites faithful to the user's reference (image-81-1.png):
- gg_watcher_idle_0.png    (36x42 RGBA): calm umbrella stance, grinning skull, violet rim glow
- gg_watcher_idle_1.png    (36x42 RGBA): subtle breathing bob, coat/rope sway
- gg_watcher_ketchup_0.png (36x42 RGBA): pulling red ketchup bottle from pouch
- gg_watcher_ketchup_1.png (36x42 RGBA): tilting skull back, gulping straight from bottle!
- gg_watcher_ketchup_2.png (36x42 RGBA): satisfied grin, tossing empty ketchup bottle away
- gg_watcher_bottle.png    (10x14 RGBA): spinning red ketchup bottle w/ cream label & yellow cap
"""
import math
import struct
import zlib
from pathlib import Path

SPR = Path("Projekt/Assets/Sprites")
W, H = 36, 42

# Palette carefully sampled from image-81-1.png!
OUTLINE = (16, 12, 26, 255)
VIOLET = (126, 48, 255, 255)      # Iconic electric-purple outer silhouette glow!
VIOLET_DIM = (84, 28, 196, 255)

HOOD_HI = (142, 156, 196, 255)
HOOD_MD = (108, 122, 162, 255)
HOOD_SH = (68, 78, 112, 255)
HOOD_VOID = (14, 12, 32, 255)     # Deep shadow inside hood under skull

SKULL_HI = (232, 234, 238, 255)
SKULL_MD = (176, 178, 188, 255)
SKULL_SH = (120, 122, 138, 255)
SKULL_DARK = (12, 10, 22, 255)    # Hollow eye sockets & nose

COAT_HI = (168, 146, 124, 255)
COAT_MD = (138, 118, 98, 255)
COAT_SH = (96, 80, 68, 255)
LAPEL_HI = (204, 194, 162, 255)   # Cream/olive collar lapels & sewn patch!
LAPEL_MD = (168, 158, 128, 255)
BUTTON = (224, 214, 184, 255)

STRAP_HI = (78, 82, 92, 255)
STRAP_MD = (48, 52, 60, 255)
STRAP_SH = (28, 30, 38, 255)

ROPE_HI = (74, 70, 126, 255)      # Braided indigo cord/sash tail on left hip
ROPE_SH = (38, 34, 76, 255)

UMB_HI = (168, 78, 54, 255)       # Folded rust-brown umbrella!
UMB_MD = (130, 56, 42, 255)
UMB_SH = (84, 34, 28, 255)
UMB_HANDLE = (118, 52, 32, 255)

KET_HI = (255, 72, 72, 255)       # Iconic bright red ketchup bottle!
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
        """Crisp dark pixel outline + signature electric-violet outer halo matching image-81-1.png!"""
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
                # Emphasize right/bottom/left silhouette rim in bright purple like reference!
                for dx, dy in ((-1, 0), (1, 0), (0, 1), (0, -1)):
                    nc = self.get(x + dx, y + dy)
                    if nc == OUTLINE:
                        # Subtle thickness: always on right/bottom, slightly thinner on top
                        if dy == -1 and ((x + y) % 2 == 0):
                            continue
                        vio_add.append((x, y, VIOLET if (dx <= 0 or dy <= 0) else VIOLET_DIM))
                        break
        for x, y, col in vio_add:
            self.g[y][x] = col

    def to_grid(self):
        return [[self.g[y][x] if self.g[y][x] is not None else (0, 0, 0, 0) for x in range(self.w)] for y in range(self.h)]


def draw_umbrella(c: Canvas, ux, uy, tilt=0.0):
    """Folded rust-brown umbrella with dark wood J-handle held upright!"""
    # Curved wood J-handle on top
    c.capsule(ux - 1.5, uy - 3.5, ux - 1.0, uy - 5.2, 0.9, UMB_HANDLE)
    c.capsule(ux - 1.0, uy - 5.2, ux + 0.8, uy - 4.8, 0.9, UMB_HANDLE)
    c.capsule(ux + 0.8, uy - 4.8, ux + 0.8, uy + 0.5, 0.9, UMB_HANDLE)
    # Gathered fabric canopy tapering down to metal tip
    c.tri(ux - 2.6 + tilt, uy + 2.5, ux + 4.4 + tilt, uy + 2.5, ux + 1.4 + tilt * 1.4, uy + 20.5, UMB_MD)
    c.tri(ux - 2.4 + tilt, uy + 2.5, ux + 0.8 + tilt, uy + 2.5, ux + 0.6 + tilt * 1.4, uy + 19.5, UMB_SH)
    c.line(ux + 2.2 + tilt, uy + 3.0, ux + 1.6 + tilt * 1.4, uy + 18.0, UMB_HI)
    c.line(ux + 0.5 + tilt, uy + 4.0, ux + 0.8 + tilt * 1.4, uy + 17.5, UMB_SH)
    # Tied strap band across middle of folded umbrella
    c.line(ux - 1.3 + tilt, uy + 8.5, ux + 3.2 + tilt, uy + 8.5, UMB_SH)
    # Metal ferrule tip
    c.line(ux + 1.2 + tilt * 1.4, uy + 19.5, ux + 1.4 + tilt * 1.4, uy + 22.0, UMB_HANDLE)


def draw_bottle_sprite(c: Canvas, cx, cy, angle_deg=0.0):
    """Compact red ketchup bottle with cream label & yellow cap tilted by angle_deg."""
    rad = math.radians(angle_deg)
    cs, sn = math.cos(rad), math.sin(rad)
    # Local coords: y from -5 (cap) to +4 (bottom), x from -2.2 to +2.2
    for ly in range(-5, 5):
        for lx in range(-2, 3):
            if ly == -5 and abs(lx) > 0:
                continue
            if ly == -4 and abs(lx) > 1:
                continue
            if ly == -3 and abs(lx) > 1:
                continue
            col = KET_CAP if ly <= -4 else (KET_LBL if 0 <= ly <= 1 else (KET_HI if lx < 0 else (KET_SH if lx > 1 else KET_MD)))
            wx = cx + lx * cs - ly * sn
            wy = cy + lx * sn + ly * cs
            c.px(wx, wy, col)


def build_watcher(mode="idle_0"):
    """mode: idle_0, idle_1, ketchup_0 (pull), ketchup_1 (drink), ketchup_2 (toss)."""
    c = Canvas()
    bob = 1 if mode == "idle_1" else 0
    rope_sway = 1 if mode in ("idle_1", "ketchup_2") else 0
    head_tilt = -2 if mode == "ketchup_1" else 0

    # 1. Stubby dark charcoal boots planted solidly near y=37..39
    c.ellipse(11.5, 37.2, 3.6, 2.0, STRAP_MD, STRAP_HI, STRAP_SH)
    c.ellipse(21.5, 37.2, 3.6, 2.0, STRAP_MD, STRAP_HI, STRAP_SH)
    c.rect(9.0, 32.0 + bob, 14.0, 36.2, STRAP_SH)
    c.rect(18.0, 32.0 + bob, 23.8, 36.2, STRAP_SH)

    # 2. Iconic khaki/taupe patched coat torso (flared box shape!)
    c.tri(8.0, 18.0 + bob, 25.0, 18.0 + bob, 26.5, 34.5 + bob, COAT_MD)
    c.tri(8.0, 18.0 + bob, 15.0, 18.0 + bob, 6.5, 34.5 + bob, COAT_MD)
    c.rect(7.2, 20.0 + bob, 25.6, 34.0 + bob, COAT_MD)
    # Coat subtle shading & vertical seam + hem split
    c.rect(7.2, 20.0 + bob, 10.5, 33.8 + bob, COAT_SH)
    c.rect(22.2, 20.0 + bob, 25.6, 33.8 + bob, COAT_HI)
    c.line(16.2, 22.0 + bob, 16.2, 33.8 + bob, COAT_SH)
    c.line(16.2, 31.8 + bob, 17.5, 34.0 + bob, OUTLINE)
    # Two cream buttons down coat front
    c.ellipse(14.5, 25.0 + bob, 0.9, 0.9, BUTTON)
    c.ellipse(14.5, 29.8 + bob, 0.9, 0.9, BUTTON)
    # Sewn cream patch on lower-left coat hem (matches image-81-1.png!)
    c.rect(8.5, 29.2 + bob, 12.2, 33.0 + bob, LAPEL_HI)
    c.line(8.5, 29.2 + bob, 12.2, 29.2 + bob, COAT_SH)
    c.px(9, 30 + bob, COAT_SH); c.px(11, 30 + bob, COAT_SH); c.px(10, 32 + bob, COAT_SH)

    # Cream/olive collar lapels wrapping hood base
    c.tri(7.0, 17.5 + bob, 14.5, 16.0 + bob, 11.5, 21.8 + bob, LAPEL_HI)
    c.tri(25.5, 17.5 + bob, 18.5, 16.0 + bob, 21.5, 21.8 + bob, LAPEL_MD)

    # 3. Sleeves (left/back arm resting; right/umbrella arm holding folded rust umbrella)
    c.capsule(7.5, 19.5 + bob, 4.8, 25.2 + bob, 2.3, COAT_MD, COAT_HI, COAT_SH)
    c.capsule(24.5, 19.5 + bob, 27.6, 23.0 + bob, 2.3, COAT_MD, COAT_HI, COAT_SH)

    # Braided indigo rope sash hanging from left sleeve/hip (matches reference!)
    c.capsule(7.2, 23.5 + bob, 6.2 + rope_sway, 31.8 + bob, 1.0, ROPE_HI, ROPE_HI, ROPE_SH)
    c.px(5.2 + rope_sway, 32.8 + bob, ROPE_SH)
    c.px(6.8 + rope_sway, 32.8 + bob, ROPE_HI)

    # 4. Crossbody dark charcoal belt strap + TWO chunky rectangular pouches!
    c.capsule(8.8, 18.8 + bob, 24.8, 30.8 + bob, 1.35, STRAP_MD, STRAP_HI, STRAP_SH)
    # Pouch 1 (upper center-left)
    c.rect(12.2, 24.0 + bob, 17.0, 28.6 + bob, STRAP_MD)
    c.line(12.2, 24.0 + bob, 17.0, 24.0 + bob, STRAP_HI)
    c.line(12.2, 26.0 + bob, 17.0, 26.0 + bob, STRAP_SH)
    # Pouch 2 (lower right)
    c.rect(19.0, 27.6 + bob, 23.8, 32.2 + bob, STRAP_MD)
    c.line(19.0, 27.6 + bob, 23.8, 27.6 + bob, STRAP_HI)
    c.line(19.0, 29.6 + bob, 23.8, 29.6 + bob, STRAP_SH)

    # 5. Umbrella held firmly in right dark-gloved hand!
    umb_x = 28.5
    umb_y = 16.5 + bob + (1 if mode == "ketchup_1" else 0)
    draw_umbrella(c, umb_x, umb_y, tilt=0.5 if mode == "ketchup_1" else 0.0)
    # Dark glove clutching umbrella top handle
    c.ellipse(28.0, 17.2 + bob + (1 if mode == "ketchup_1" else 0), 2.5, 2.1, STRAP_MD, STRAP_HI, STRAP_SH)

    # 6. Slate-blue hood wrapping around unmistakable wide grinning skull!
    hx, hy = 16.5, 10.8 + bob + head_tilt * 0.4
    c.ellipse(hx, hy + 0.4, 8.2, 7.8, HOOD_MD, HOOD_HI, HOOD_SH)
    c.ellipse(hx, hy + 0.8, 6.4, 6.1, HOOD_VOID)
    # Neck bone inside dark hood void
    c.rect(hx - 1.8, hy + 4.4, hx + 1.8, hy + 6.4, SKULL_MD)
    # Big bright pale grinning skull filling the hood!
    c.ellipse(hx, hy + 0.2, 5.5, 4.9, SKULL_HI, SKULL_HI, SKULL_MD)
    # Subtle cheekbone shading on outer sides
    c.px(hx - 4.5, hy + 1.0, SKULL_SH); c.px(hx + 4.5, hy + 1.0, SKULL_SH)
    # Iconic wide cheeky toothy crescent grin!
    if mode == "ketchup_1":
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
    # Distinct round dark hollow eye sockets & small nose (wide bright skull visible all around!)
    eye_dy = -0.8 if mode == "ketchup_1" else 0.0
    c.ellipse(hx - 2.3, hy - 1.3 + eye_dy, 1.15, 1.3, SKULL_DARK)
    c.ellipse(hx + 2.3, hy - 1.3 + eye_dy, 1.15, 1.3, SKULL_DARK)
    c.px(hx, hy + 0.3 + eye_dy * 0.5, SKULL_DARK)
    c.px(hx - 0.4, hy + 0.9 + eye_dy * 0.5, SKULL_DARK)
    c.px(hx + 0.4, hy + 0.9 + eye_dy * 0.5, SKULL_DARK)
    # Soft blue hood scarf wrap drawn BELOW chin so the grin never gets clipped!
    c.capsule(hx - 5.6, hy + 6.0, hx + 5.6, hy + 6.0, 1.35, HOOD_MD, HOOD_HI, HOOD_SH)

    # 7. Left hand action for ketchup sequence!
    if mode == "ketchup_0":
        # Pulling red ketchup bottle out from front pouch!
        draw_bottle_sprite(c, 8.8, 20.5 + bob, angle_deg=-22)
        c.ellipse(8.2, 23.0 + bob, 2.0, 1.7, STRAP_MD, STRAP_HI, STRAP_SH)
    elif mode == "ketchup_1":
        # Tilting bright red bottle upside down toward grin (eyes & smile still clear!)
        draw_bottle_sprite(c, 10.2, 9.6 + bob, angle_deg=128)
        c.ellipse(7.2, 12.6 + bob, 2.0, 1.7, STRAP_MD, STRAP_HI, STRAP_SH)
        c.px(14, 12 + bob, KET_HI)
    elif mode == "ketchup_2":
        # Flicking arm outward sideways after tossing bottle!
        c.capsule(7.5, 19.5 + bob, 3.0, 16.5 + bob, 2.0, COAT_MD, COAT_HI, COAT_SH)
        c.ellipse(2.6, 15.8 + bob, 1.9, 1.6, STRAP_MD, STRAP_HI, STRAP_SH)

    c.outline_with_violet_rim()
    return c.to_grid()


def build_bottle_png():
    c = Canvas(w=10, h=14)
    draw_bottle_sprite(c, 5.0, 7.2, angle_deg=0.0)
    # Dark outline around bottle
    add = []
    for y in range(14):
        for x in range(10):
            if c.g[y][x] is not None:
                continue
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nc = c.get(x + dx, y + dy)
                if nc is not None and nc[3] > 200:
                    add.append((x, y))
                    break
    for x, y in add:
        c.g[y][x] = OUTLINE
    return c.to_grid()


def main():
    SPR.mkdir(parents=True, exist_ok=True)
    modes = ["idle_0", "idle_1", "ketchup_0", "ketchup_1", "ketchup_2"]
    for m in modes:
        p = SPR / f"gg_watcher_{m}.png"
        write_png(p, W, H, build_watcher(m))
        print(f"wrote {p.name} ({W}x{H} RGBA)")
    bp = SPR / "gg_watcher_bottle.png"
    write_png(bp, 10, 14, build_bottle_png())
    print(f"wrote {bp.name} (10x14 RGBA)")


if __name__ == "__main__":
    main()
