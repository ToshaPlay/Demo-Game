#!/usr/bin/env python3
"""Rebuild ALL 120 Gunsaw enemy sprites (15 species x 8 states) at 32x34 RGBA
in crisp 16-bit Sega Genesis style, strictly faithful to lorebook.json anatomy & palettes.

Zero external dependencies (stdlib math + struct + zlib only).
Uses smart colored dark Genesis outlines, 4-step cel shading from top-left light,
distinctive lore silhouettes (no clothes — pure fur/scales/plates/bandages),
and expressive poses for: base, idle, alert, move, attack, death, panic_0, panic_1.
"""
import math
import struct
import zlib
from pathlib import Path

OUT = Path("Projekt/Assets/Sprites")
W, H = 32, 34


def write_png(path: Path, w: int, h: int, buf: bytes) -> None:
    def chunk(ct: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + ct + data + struct.pack(">I", zlib.crc32(ct + data) & 0xFFFFFFFF)

    raw = bytearray()
    stride = w * 4
    for y in range(h):
        raw.append(0)
        raw.extend(buf[y * stride:(y + 1) * stride])
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def clamp8(v: float) -> int:
    return max(0, min(255, int(round(v))))


def shade(col, f: float):
    if f >= 1.0:
        return (clamp8(col[0] + (255 - col[0]) * (f - 1.0)),
                clamp8(col[1] + (255 - col[1]) * (f - 1.0)),
                clamp8(col[2] + (255 - col[2]) * (f - 1.0)), col[3])
    return (clamp8(col[0] * f), clamp8(col[1] * f), clamp8(col[2] * f), col[3])


def mix(c1, c2, t: float):
    return (clamp8(c1[0] + (c2[0] - c1[0]) * t),
            clamp8(c1[1] + (c2[1] - c1[1]) * t),
            clamp8(c1[2] + (c2[2] - c1[2]) * t), 255)


class Sprite:
    def __init__(self, w=W, h=H):
        self.w = w
        self.h = h
        self.grid = [[None] * w for _ in range(h)]

    def px(self, x: float, y: float, col) -> None:
        ix, iy = int(round(x)), int(round(y))
        if 0 <= ix < self.w and 0 <= iy < self.h:
            self.grid[iy][ix] = col

    def get(self, x: int, y: int):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.grid[y][x]
        return None

    def ellipse(self, cx, cy, rx, ry, col, cel=True, hi_col=None, sh_col=None):
        minx, maxx = int(math.floor(cx - rx - 1)), int(math.ceil(cx + rx + 1))
        miny, maxy = int(math.floor(cy - ry - 1)), int(math.ceil(cy + ry + 1))
        rx2, ry2 = max(0.2, rx * rx), max(0.2, ry * ry)
        for y in range(miny, maxy + 1):
            for x in range(minx, maxx + 1):
                dx = x - cx
                dy = y - cy
                d = (dx * dx) / rx2 + (dy * dy) / ry2
                if d <= 1.0:
                    c = col
                    if cel and rx >= 1.5 and ry >= 1.5:
                        # Directional top-left Genesis cel ramp
                        l = (-dx / max(1.0, rx)) * 0.55 + (-dy / max(1.0, ry)) * 0.65
                        if l > 0.58:
                            c = hi_col if hi_col else shade(col, 1.24)
                        elif l < -0.35:
                            c = sh_col if sh_col else shade(col, 0.72)
                    self.px(x, y, c)

    def capsule(self, x0, y0, x1, y1, r, col, cel=True):
        steps = int(max(abs(x1 - x0), abs(y1 - y0), 1) * 2) + 1
        for s in range(steps):
            u = s / max(1, steps - 1)
            self.ellipse(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, r, r, col, cel=cel)

    def line(self, x0, y0, x1, y1, col):
        steps = int(max(abs(x1 - x0), abs(y1 - y0), 1)) + 1
        for s in range(steps):
            u = s / max(1, steps - 1)
            self.px(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, col)

    def tri(self, x0, y0, x1, y1, x2, y2, col):
        minx, maxx = int(math.floor(min(x0, x1, x2))), int(math.ceil(max(x0, x1, x2)))
        miny, maxy = int(math.floor(min(y0, y1, y2))), int(math.ceil(max(y0, y1, y2)))

        def e(ax, ay, bx, by, px, py):
            return (px - ax) * (by - ay) - (py - ay) * (bx - ax)

        area = e(x0, y0, x1, y1, x2, y2)
        if abs(area) < 0.001:
            return
        sgn = 1.0 if area > 0 else -1.0
        for y in range(miny, maxy + 1):
            for x in range(minx, maxx + 1):
                if (e(x0, y0, x1, y1, x, y) * sgn >= -0.05 and
                        e(x1, y1, x2, y2, x, y) * sgn >= -0.05 and
                        e(x2, y2, x0, y0, x, y) * sgn >= -0.05):
                    self.px(x, y, col)

    def outline(self, tint=None):
        """Smart colored dark Genesis outline around every transparent border pixel."""
        add = []
        for y in range(self.h):
            for x in range(self.w):
                if self.grid[y][x] is not None:
                    continue
                nbrs = []
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nc = self.get(x + dx, y + dy)
                    if nc is not None and nc[3] > 200:
                        nbrs.append(nc)
                if nbrs:
                    avg = (sum(c[0] for c in nbrs) // len(nbrs),
                           sum(c[1] for c in nbrs) // len(nbrs),
                           sum(c[2] for c in nbrs) // len(nbrs), 255)
                    if tint is not None:
                        oc = tint
                    else:
                        # Deep colored shadow outline (keeps palette vivid & 16-bit authentic!)
                        oc = (clamp8(avg[0] * 0.22 + 8),
                              clamp8(avg[1] * 0.16 + 4),
                              clamp8(avg[2] * 0.24 + 14), 255)
                    add.append((x, y, oc))
        for x, y, oc in add:
            self.grid[y][x] = oc

    def to_bytes(self) -> bytes:
        buf = bytearray(self.w * self.h * 4)
        for y in range(self.h):
            for x in range(self.w):
                c = self.grid[y][x]
                if c is not None:
                    i = (y * self.w + x) * 4
                    buf[i:i + 4] = bytes(c)
        return bytes(buf)

    def save(self, name: str) -> None:
        write_png(OUT / f"{name}.png", self.w, self.h, self.to_bytes())


# ===================== 15 LOREBOOK-FAITHFUL SPECIES SPECS =====================

SPECIES = {
    "experiment": {
        "fur": (42, 38, 52, 255), "belly": (72, 66, 86, 255), "accent": (255, 134, 34, 255),
        "pad": (250, 146, 178, 255), "sclera": (255, 148, 34, 255), "iris": (18, 12, 24, 255),
        "body_w": 3.8, "body_h": 5.0, "head_r": 4.8, "y_off": 1, "leg_len": 5.5,
        "ears": "none", "head_spikes": 3, "tail": "bushy_tip", "digiti": True, "snout": 2.2,
    },
    "albino": {
        "fur": (240, 236, 228, 255), "belly": (254, 252, 248, 255), "accent": (255, 168, 88, 255),
        "pad": (252, 162, 188, 255), "sclera": (255, 174, 68, 255), "iris": (28, 14, 24, 255),
        "body_w": 3.6, "body_h": 5.0, "head_r": 4.8, "y_off": 1, "leg_len": 5.5,
        "ears": "none", "head_spikes": 3, "tail": "bushy_tip", "digiti": True, "snout": 2.2,
    },
    "orange": {
        "fur": (242, 182, 118, 255), "belly": (254, 228, 192, 255), "accent": (212, 132, 72, 255),
        "pad": (246, 152, 168, 255), "sclera": (255, 255, 255, 255), "iris": (252, 158, 194, 255),
        "body_w": 5.4, "body_h": 5.8, "head_r": 5.4, "y_off": -1, "leg_len": 5.2,
        "ears": "fluffy", "tail": "fluffy", "snout": 2.0, "no_nose": True,
        "four_arms": True, "bandages": "belly", "digiti": True,
    },
    "milky": {
        "fur": (242, 248, 255, 255), "belly": (208, 234, 252, 255), "accent": (98, 212, 255, 255),
        "pad": (196, 218, 242, 255), "sclera": (18, 22, 34, 255), "iris": (86, 222, 255, 255),
        "body_w": 3.2, "body_h": 3.8, "head_r": 4.6, "y_off": 4, "leg_len": 3.8,
        "ears": "none", "back_fins": True, "back_spines": True, "tail": "fluffy_big",
        "snout": 1.0, "no_nose": True, "digiti": True,
    },
    "leapy": {
        "fur": (48, 178, 128, 255), "belly": (164, 238, 162, 255), "accent": (198, 236, 98, 255),
        "mane": (248, 252, 244, 255), "horn": (24, 92, 54, 255),
        "sclera": (255, 246, 214, 255), "iris": (255, 168, 32, 255),
        "body_w": 3.4, "body_h": 5.2, "head_r": 4.6, "y_off": 0, "leg_len": 6.0,
        "ears": "spiky", "horns": "leapy4", "tail": "leaf2", "snout": 2.4, "digiti": True,
    },
    "chompy": {
        "fur": (54, 118, 214, 255), "belly": (168, 218, 252, 255), "accent": (32, 74, 152, 255),
        "pad": (26, 48, 98, 255), "sclera": (255, 255, 255, 255), "iris": (242, 42, 56, 255),
        "body_w": 4.8, "body_h": 5.2, "head_r": 5.2, "y_off": 1, "leg_len": 4.8,
        "ears": "shark_fins", "back_fins": True, "tail": "shark", "snout": 2.8, "digiti": True,
    },
    "roza": {
        "fur": (52, 188, 198, 255), "belly": (198, 248, 248, 255), "accent": (46, 112, 216, 255),
        "sclera": (248, 255, 255, 255), "iris": (62, 196, 255, 255),
        "body_w": 4.6, "body_h": 5.2, "head_r": 4.8, "y_off": 1, "leg_len": 5.0,
        "ears": "none", "ridges": True, "tail": "finned", "snout": 2.2, "cryo": True, "digiti": True,
    },
    "voyager": {
        "fur": (84, 34, 78, 255), "belly": (164, 108, 158, 255), "accent": (118, 216, 146, 255),
        "nose": (255, 134, 186, 255), "sclera": (16, 10, 22, 255), "iris": (255, 232, 58, 255),
        "body_w": 3.4, "body_h": 4.8, "head_r": 4.5, "y_off": 1, "leg_len": 5.5,
        "ears": "feline", "tail": "spurred_thin", "wrist_spurs": True, "snout": 1.6, "digiti": True,
    },
    "baron": {
        "fur": (146, 66, 38, 255), "belly": (198, 128, 92, 255), "accent": (58, 28, 20, 255),
        "horn": (30, 22, 28, 255), "sclera": (18, 16, 24, 255), "iris": (76, 236, 98, 255),
        "body_w": 5.6, "body_h": 6.2, "head_r": 5.4, "y_off": -2, "leg_len": 5.6,
        "ears": "goat", "horns": "baron5", "tail": "stub", "hooves": True, "ruff": True, "snout": 2.4,
    },
    "chik": {
        "fur": (244, 138, 182, 255), "belly": (254, 242, 246, 255), "accent": (32, 24, 34, 255),
        "sclera": (255, 255, 255, 255), "iris": (118, 72, 42, 255),
        "body_w": 3.0, "body_h": 4.6, "head_r": 4.5, "y_off": 2, "leg_len": 5.4,
        "ears": "moth", "wings": True, "tail": "chik_curve", "insect_legs": True, "snout": 1.4,
    },
    "crystal": {
        "fur": (122, 92, 188, 255), "belly": (242, 244, 254, 255), "accent": (112, 246, 204, 255),
        "sclera": (248, 255, 254, 255), "iris": (82, 242, 198, 255),
        "body_w": 4.8, "body_h": 5.4, "head_r": 4.9, "y_off": 0, "leg_len": 5.2,
        "ears": "crystal4", "horns": "crystal2", "tail": "crystal", "claws": True, "snout": 2.8, "tongue": True,
    },
    "velvet": {
        "fur": (34, 26, 40, 255), "belly": (228, 36, 82, 255), "accent": (255, 82, 128, 255),
        "sclera": (255, 250, 250, 255), "iris": (242, 28, 62, 255),
        "body_w": 3.6, "body_h": 5.2, "head_r": 4.7, "y_off": -1, "leg_len": 5.8,
        "ears": "feline", "spider_legs": True, "tail": "abdomen", "six_eyes": True, "snout": 1.6, "digiti": True,
    },
    "dune": {
        "fur": (198, 168, 120, 255), "belly": (232, 212, 174, 255), "accent": (122, 92, 56, 255),
        "sclera": (16, 14, 18, 255), "iris": (255, 255, 255, 255),
        "body_w": 5.2, "body_h": 5.6, "head_r": 5.0, "y_off": 0, "leg_len": 5.2,
        "ears": "dune_ant", "head_spikes": 6, "gills": True, "arm_fins": True, "tail": "wavy_fluff",
        "big_mouth": True, "snout": 2.6, "digiti": True,
    },
    "shelly": {
        "fur": (48, 54, 68, 255), "belly": (84, 92, 114, 255), "accent": (106, 255, 78, 255),
        "sclera": (24, 34, 28, 255), "iris": (118, 255, 88, 255),
        "body_w": 5.4, "body_h": 5.8, "head_r": 5.1, "y_off": -1, "leg_len": 5.4,
        "ears": "none", "armor": True, "tail": "scorpion", "four_eyes": True, "no_mouth": True, "snout": 1.6,
    },
    "icke": {
        "fur": (162, 108, 68, 255), "belly": (234, 206, 172, 255), "accent": (112, 68, 38, 255),
        "pad": (246, 162, 186, 255), "sclera": (255, 255, 255, 255), "iris": (255, 194, 62, 255),
        "body_w": 3.4, "body_h": 4.2, "head_r": 4.6, "y_off": 3, "leg_len": 5.2,
        "ears": "bunny", "tail": "puff", "bandages": "limbs", "big_legs": True, "snout": 1.8, "digiti": True,
    },
}


def render_species_state(sid: str, spec: dict, state: str) -> Sprite:
    s = Sprite(W, H)
    fur = spec["fur"]
    belly = spec["belly"]
    acc = spec["accent"]
    sclera = spec["sclera"]
    iris = spec["iris"]
    bw = spec["body_w"]
    bh = spec["body_h"]
    hr = spec["head_r"]
    yo = spec["y_off"]
    ll = spec["leg_len"]

    # Base anchor coords (facing RIGHT)
    cx = 15.0
    foot_y = 30.0
    hip_y = foot_y - ll
    torso_y = hip_y - bh * 0.65
    head_y = torso_y - bh * 0.62 - hr * 0.78 + yo * 0.15

    # Pose transforms per animation state!
    lean = 0.0
    bob = 0.0
    arm_f = (3.5, 1.5)
    arm_b = (-3.0, 2.0)
    leg_f = (1.6, 0.0)
    leg_b = (-1.6, 0.0)
    panic = state in ("panic_0", "panic_1") or state.startswith("panic_idle_") or state.startswith("panic_move_")

    if state == "idle_1":
        # 4-frame breathing idle cycle: 0 neutral -> 1 inhale slightly down -> 2 deepest exhale -> 3 rise + blink!
        lean = 0.0
        bob = 0.9
        arm_f = (3.2, 2.2)
        arm_b = (-2.6, 2.4)
        leg_f = (1.6, 0.0)
        leg_b = (-1.6, 0.0)
    elif state == "idle_2":
        lean = 0.4
        bob = 1.6
        arm_f = (2.8, 2.8)
        arm_b = (-2.3, 2.9)
        leg_f = (1.6, 0.0)
        leg_b = (-1.6, 0.0)
    elif state == "idle_3":
        lean = -0.3
        bob = 0.5
        arm_f = (3.8, 1.1)
        arm_b = (-3.3, 1.4)
        leg_f = (1.6, 0.0)
        leg_b = (-1.6, 0.0)
    elif state == "alert":
        lean = -0.8
        bob = -1.6
        arm_f = (4.8, -1.6)
        arm_b = (-4.8, -2.0)
    elif state == "move":
        # 4-frame Genesis walk/run cycle: 0 contact R -> 1 passing low -> 2 contact L -> 3 passing high!
        lean = 1.8
        bob = -0.8
        arm_f = (5.2, -0.4)
        arm_b = (-5.2, 1.2)
        leg_f = (4.2, -1.8)
        leg_b = (-4.0, -0.6)
    elif state == "move_1":
        lean = 1.0
        bob = 0.8
        arm_f = (1.0, 2.0)
        arm_b = (-0.8, 2.2)
        leg_f = (0.8, -0.4)
        leg_b = (-0.8, -1.6)
    elif state == "move_2":
        lean = 1.9
        bob = -0.9
        arm_f = (-4.8, 1.2)
        arm_b = (5.0, -0.5)
        leg_f = (-4.0, -0.8)
        leg_b = (4.2, -1.8)
    elif state == "move_3":
        lean = 1.3
        bob = 0.2
        arm_f = (-1.4, 2.0)
        arm_b = (1.2, 1.4)
        leg_f = (-1.2, -1.8)
        leg_b = (1.0, -0.2)
    elif state == "jump_0":
        # Rising airborne leap: tucked knees, arms pumping upward, streamlined body
        lean = 1.4
        bob = -2.2
        arm_f = (5.0, -4.4)
        arm_b = (-4.4, 2.6)
        leg_f = (3.4, -3.6)
        leg_b = (-2.6, -1.4)
    elif state == "jump_1":
        # Falling anticipation: splayed limbs catching air, arms raised for balance
        lean = -0.6
        bob = -1.0
        arm_f = (5.4, -3.2)
        arm_b = (-5.2, -3.0)
        leg_f = (2.8, -1.8)
        leg_b = (-3.0, -2.4)
    elif state == "hurt_0":
        # Sharp backward recoil flinch frame!
        lean = -3.0
        bob = -1.2
        arm_f = (5.8, -3.4)
        arm_b = (-5.4, -2.2)
        leg_f = (3.4, -1.8)
        leg_b = (-1.6, 0.0)
    elif state == "hurt_1":
        # Stagger rebound crouched defensive recovery frame!
        lean = -1.3
        bob = 1.4
        arm_f = (2.6, 0.6)
        arm_b = (-2.4, 1.0)
        leg_f = (2.0, 0.0)
        leg_b = (-2.4, -0.6)
    elif state == "attack":
        lean = 2.6
        bob = 0.8
        arm_f = (7.8, -0.6)
        arm_b = (-3.6, 1.5)
        leg_f = (3.4, 0.0)
        leg_b = (-3.4, 0.0)
    elif state == "panic_0":
        cx -= 1.0
        bob = -0.8
        arm_f = (4.6, -5.2)
        arm_b = (-4.6, -5.6)
        leg_f = (2.6, 0.0)
        leg_b = (-2.4, 0.0)
    elif state == "panic_1":
        cx += 1.0
        bob = 1.4
        arm_f = (6.4, -2.8)
        arm_b = (-6.0, -2.6)
        leg_f = (3.0, 0.0)
        leg_b = (-3.0, 0.0)
    elif state == "panic_idle_0":
        # 4-frame panicked cowering idle: shivering in place, arms fluttering wildly!
        cx -= 1.1
        bob = -0.5
        arm_f = (4.6, -5.0)
        arm_b = (-4.6, -5.4)
        leg_f = (2.4, 0.0)
        leg_b = (-2.4, 0.0)
    elif state == "panic_idle_1":
        cx += 1.1
        bob = 1.1
        arm_f = (6.0, -2.8)
        arm_b = (-5.8, -3.0)
        leg_f = (2.8, 0.0)
        leg_b = (-2.8, 0.0)
    elif state == "panic_idle_2":
        cx -= 0.8
        bob = 1.8
        arm_f = (3.4, -6.2)
        arm_b = (-3.8, -5.8)
        leg_f = (2.6, 0.0)
        leg_b = (-2.2, 0.0)
    elif state == "panic_idle_3":
        cx += 0.8
        bob = -1.2
        arm_f = (5.4, -4.0)
        arm_b = (-5.2, -4.2)
        leg_f = (2.2, 0.0)
        leg_b = (-2.6, 0.0)
    elif state == "panic_move_0":
        # 4-frame frantic fleeing scramble run: arms waving wildly high, wide strides!
        lean = 2.4
        bob = -1.4
        arm_f = (5.4, -5.6)
        arm_b = (-5.2, -4.4)
        leg_f = (4.6, -2.2)
        leg_b = (-4.4, -0.8)
    elif state == "panic_move_1":
        lean = 1.6
        bob = 1.1
        arm_f = (2.8, -6.4)
        arm_b = (-3.4, -5.2)
        leg_f = (1.2, -0.5)
        leg_b = (-1.4, -2.2)
    elif state == "panic_move_2":
        lean = 2.6
        bob = -1.5
        arm_f = (-4.2, -5.0)
        arm_b = (5.8, -5.4)
        leg_f = (-4.4, -1.0)
        leg_b = (4.6, -2.2)
    elif state == "panic_move_3":
        lean = 1.8
        bob = 0.6
        arm_f = (-2.6, -6.2)
        arm_b = (4.0, -4.6)
        leg_f = (-1.8, -2.0)
        leg_b = (1.6, -0.4)

    # ---- DEATH POSE (knocked flat on ground + yellow Sovian blood droplets!) ----
    if state == "death":
        gy = 26.0
        # Yellow blood pool (lore: chemical-based yellow blood!)
        s.ellipse(16, 29, 10.5, 2.5, (255, 214, 34, 255), cel=False)
        s.ellipse(14, 29, 6.0, 1.4, (255, 248, 138, 255), cel=False)
        # Body splayed horizontally
        s.ellipse(16, gy - 1, bh * 1.15, bw * 0.72, fur)
        s.ellipse(16, gy + 0.5, bh * 0.65, bw * 0.36, belly, cel=False)
        # Tail limp
        s.capsule(6, gy, 2, gy + 2, 1.5, acc if spec.get("tail") == "bushy_tip" else fur)
        # Head tilted down on right
        hx_d, hy_d = 23.0, gy - 1.5
        s.ellipse(hx_d, hy_d, hr * 0.92, hr * 0.78, fur)
        # Knocked-out X eye over crisp bright eye socket!
        ex, ey = int(hx_d + 1), int(hy_d - 1)
        s.ellipse(ex, ey, 1.8, 1.5, sclera if sid not in ("milky", "voyager", "dune", "shelly", "baron") else (255, 248, 224, 255), cel=False)
        xcol = (24, 10, 18, 255)
        s.px(ex - 1, ey - 1, xcol); s.px(ex + 1, ey + 1, xcol)
        s.px(ex + 1, ey - 1, xcol); s.px(ex - 1, ey + 1, xcol); s.px(ex, ey, xcol)
        # Feet sticking up/sideways
        s.capsule(9, gy + 1, 6, gy + 4, 1.6, spec.get("pad", fur))
        # Tiny iconic feature (horns/ears/stinger)
        if spec.get("ears") == "bunny":
            s.capsule(hx_d - 2, hy_d - 3, hx_d - 8, hy_d + 2, 1.5, fur)
        elif spec.get("tail") == "scorpion":
            s.capsule(7, gy - 1, 3, gy - 5, 1.8, fur)
            s.ellipse(3, gy - 6, 1.6, 1.6, acc, cel=False)
        elif spec.get("horns") == "baron5":
            s.line(hx_d - 1, hy_d - 4, hx_d - 4, hy_d - 7, spec["horn"])
        # Deep colored shadow outline (crisp 16-bit contrast even on dark fur!)
        if sid in ("experiment", "voyager", "velvet", "shelly"):
            rim_c = shade(fur, 1.48)
            for ry in range(1, s.h - 2):
                for rx in range(1, s.w - 2):
                    if s.get(rx, ry) == fur and (s.get(rx, ry - 1) is None or s.get(rx - 1, ry) is None):
                        s.grid[ry][rx] = rim_c
        s.outline()
        return s

    tx = cx + lean * 0.6
    ty = torso_y + bob
    hx = cx + lean * 1.15
    hy = head_y + bob

    # Tail vertical animation offset so 4-frame idle/walk/jump/hurt feel super alive!
    t_dy = 1.6 if state in ("idle_1", "move_1", "jump_0") else (2.4 if state == "idle_2" else (-1.6 if state in ("idle_3", "move_2") else (-2.0 if state in ("jump_1", "hurt_0") else (-0.8 if state in ("move", "move_3") else 0.0))))
    hip_t = hip_y + t_dy

    # ---------------- 1. BACK APPENDAGES / TAIL / WINGS ----------------
    tail = spec.get("tail")
    if tail == "bushy_tip":
        s.capsule(tx - 3, hip_y - 1, tx - 9, hip_t - 4, 2.4, fur)
        s.ellipse(tx - 10, hip_t - 5, 2.4, 2.0, acc)
    elif tail in ("fluffy", "fluffy_big"):
        rr = 3.2 if tail == "fluffy_big" else 2.6
        s.capsule(tx - 3, hip_y, tx - 8, hip_t - 4, rr, fur)
        s.ellipse(tx - 9, hip_t - 5, rr * 0.9, rr * 0.9, belly)
    elif tail == "leaf2":
        s.capsule(tx - 2, hip_y - 1, tx - 9, hip_t - 6, 2.1, acc)
        s.capsule(tx - 2, hip_y + 1, tx - 10, hip_t + 1, 1.9, fur)
        s.line(tx - 4, hip_y - 3, tx - 10, hip_t - 6, shade(acc, 0.72))
    elif tail == "shark":
        s.capsule(tx - 3, hip_y, tx - 10, hip_t + 2, 2.9, fur)
        s.tri(tx - 9, hip_t + 2, tx - 13, hip_t - 4, tx - 12, hip_t + 2, fur)
        s.tri(tx - 9, hip_t + 2, tx - 13, hip_t + 6, tx - 12, hip_t + 2, acc)
    elif tail == "finned":
        s.capsule(tx - 3, hip_y, tx - 10, hip_t - 2, 2.6, fur)
        s.tri(tx - 7, hip_t - 3, tx - 11, hip_t - 7, tx - 10, hip_t - 2, acc)
        s.tri(tx - 9, hip_t + 1, tx - 12, hip_t + 4, tx - 11, hip_t, acc)
    elif tail == "spurred_thin":
        s.line(tx - 3, hip_y, tx - 10, hip_t - 3, fur)
        s.line(tx - 3, hip_y + 1, tx - 10, hip_t - 2, fur)
        s.tri(tx - 8, hip_t - 2, tx - 10, hip_t - 6, tx - 6, hip_t - 3, acc)
        s.px(tx - 11, hip_t - 4, acc)
    elif tail == "scorpion":
        # Massive curved glowing radioactive tail!
        pts = [(tx - 3, hip_y), (tx - 9, hip_t - 4), (tx - 11, hip_t - 12), (tx - 6, hip_t - 19),
               (tx + (3 if state == "attack" else -1), hip_t - (18 if state == "attack" else 20))]
        for i in range(len(pts) - 1):
            s.capsule(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], 2.1 - i * 0.15, fur)
            s.px(pts[i][0], pts[i][1], acc) # neon green ring pattern!
        stx, sty = pts[-1]
        s.tri(stx, sty - 1, stx + 4, sty + 1, stx, sty + 2, acc)
    elif tail == "abdomen":
        s.ellipse(tx - 6, hip_t + 1, 3.6, 2.8, fur)
        s.line(tx - 8, hip_t, tx - 4, hip_t, acc)
        s.line(tx - 8, hip_t + 2, tx - 4, hip_t + 2, acc)
    elif tail == "chik_curve":
        s.capsule(tx - 3, hip_y, tx - 8, hip_t - 4, 1.8, belly)
        s.ellipse(tx - 9, hip_t - 6, 1.8, 1.6, acc)
    elif tail == "crystal":
        s.capsule(tx - 3, hip_y, tx - 10, hip_t + 1, 2.2, fur)
        for ox, oy in [(-5, -2), (-8, -1), (-11, 0)]:
            s.tri(tx + ox, oy + hip_t + 1, tx + ox - 2, oy + hip_t - 3, tx + ox + 1, oy + hip_t, acc)
    elif tail == "wavy_fluff":
        s.line(tx - 3, hip_y, tx - 10, hip_t - 2, fur)
        s.line(tx - 10, hip_t - 2, tx - 13, hip_t + 1, fur)
        s.ellipse(tx - 8, hip_t - 1, 1.6, 1.4, belly)
        s.ellipse(tx - 12, hip_t + 1, 1.6, 1.4, belly)
    elif tail == "puff":
        s.ellipse(tx - 4.5, hip_t - 0.5, 2.3, 2.3, belly)
    elif tail == "stub":
        s.ellipse(tx - 4.5, hip_t - 1, 1.8, 1.6, fur)

    # Extra back appendages (Velvet's 4 spider legs / Chik's wings / Milky & Chompy dorsal fins)
    if spec.get("spider_legs"):
        sl_sway = 12 if state in ("panic_1", "hurt_0", "jump_1", "panic_idle_1", "panic_move_0") else (-10 if state in ("jump_0", "idle_1", "idle_3", "panic_idle_2", "panic_move_2") else (10 if state in ("move_1", "idle_2", "panic_idle_3", "panic_move_1") else (-6 if state in ("move_2", "panic_move_3") else (4 if state == "move_3" else 0))))
        for ang_d, l_s in [(-168, 9.5), (-145, 10.5), (-122, 9.5), (-102, 8.0)]:
            ar = math.radians(ang_d + sl_sway)
            mx = tx - 2.0 + math.cos(ar) * 5.2
            my = ty - 1.5 + math.sin(ar) * 4.8
            ex0 = mx + math.cos(ar - 0.55) * (l_s * 0.62)
            ey0 = my + math.sin(ar - 0.55) * (l_s * 0.62)
            s.capsule(tx - 1.5, ty - 2, mx, my, 0.85, fur)
            s.capsule(mx, my, ex0, ey0, 0.72, acc)
    if spec.get("wings"):
        wf = -3.8 if state in ("jump_0", "panic_0", "hurt_0", "panic_move_0", "panic_idle_2") else (-2.4 if state in ("move", "attack", "idle_3", "panic_idle_0", "panic_move_2") else (2.2 if state in ("move_1", "idle_2", "jump_1", "panic_idle_1", "panic_move_1") else (1.0 if state in ("idle_1", "move_3", "panic_idle_3", "panic_move_3") else (-1.4 if state == "move_2" else 0.0))))
        # Upper & lower moth-bird wings!
        s.tri(tx - 2, ty - 2, tx - 11, ty - 9 + wf, tx - 10, ty - 1 + wf, belly)
        s.tri(tx - 2, ty - 2, tx - 11, ty - 9 + wf, tx - 7, ty - 2 + wf, fur)
        s.tri(tx - 2, ty + 2, tx - 9, ty + 4 + wf * 0.5, tx - 6, ty + 7, fur)
    if spec.get("back_fins"):
        s.tri(tx - 2, ty - 4, tx - 8, ty - 8, tx - 4, ty + 1, acc if sid == "milky" else fur)
    if spec.get("back_spines"):
        s.tri(tx - 2, ty - 2, tx - 6, ty - 4, tx - 3, ty, belly)
        s.tri(tx - 2, ty + 1, tx - 6, ty + 2, tx - 3, ty + 3, belly)

    # ---------------- 2. BACK ARM + LEGS ----------------
    ab_col = shade(fur, 0.82)
    s.capsule(tx - 1, ty - 1, tx + arm_b[0], ty + arm_b[1], 1.5, ab_col)
    if spec.get("four_arms"):
        # Orange's lower pair (often bandaged/shorter stumps!)
        s.capsule(tx - 1, ty + 2.5, tx - 4.5, ty + 4.5, 1.3, ab_col)
        s.ellipse(tx - 4.8, ty + 4.6, 1.3, 1.1, (248, 246, 240, 255), cel=False)

    # Digitigrade / muscular / insectoid legs
    lr_back = 1.1 if spec.get("insect_legs") else (2.1 if spec.get("big_legs") else 1.7)
    for is_front, loff in ((False, leg_b), (True, leg_f)):
        lc = fur if is_front else shade(fur, 0.80)
        knee_x = tx + loff[0] * 0.55 + (1.2 if spec.get("digiti") else 0.4)
        knee_y = hip_y + ll * 0.48
        fx = tx + loff[0]
        fy = foot_y + loff[1]
        s.capsule(tx + (1.0 if is_front else -1.0), hip_y, knee_x, knee_y, lr_back, lc)
        s.capsule(knee_x, knee_y, fx, fy - 1, lr_back * 0.88, lc)
        if spec.get("bandages") == "limbs":
            s.ellipse(knee_x, knee_y, 1.8, 1.2, (248, 246, 240, 255), cel=False)
        if spec.get("hooves"):
            s.ellipse(fx + 0.5, fy, 1.8, 1.2, (28, 20, 24, 255), cel=False)
        else:
            s.ellipse(fx + 1.0, fy, 2.0, 1.2, spec.get("pad", acc if spec.get("insect_legs") else fur))
        if spec.get("wrist_spurs"):
            s.px(fx - 1.5, fy - 1.5, acc)

    # ---------------- 3. TORSO (+ lore bandages / plates / gills) ----------------
    s.ellipse(tx, ty, bw, bh, fur)
    s.ellipse(tx + bw * 0.25, ty + 0.4, bw * 0.56, bh * 0.72, belly)
    if spec.get("bandages") == "belly":
        s.capsule(tx - bw + 1, ty + 2, tx + bw - 1, ty + 2, 1.4, (248, 246, 240, 255), cel=False)
        s.line(tx - bw + 1, ty + 2, tx + bw - 1, ty + 2, (208, 202, 192, 255))
    if spec.get("ruff"):
        s.ellipse(tx, ty - bh * 0.65, bw * 0.92, 2.3, shade(fur, 0.72))
    if spec.get("mane"):
        s.ellipse(tx, ty - bh * 0.70, bw * 1.15, 2.5, spec["mane"])
    if spec.get("gills"):
        for gy_o in (-1, 1, 3):
            s.line(tx - 1, ty + gy_o, tx + 2, ty + gy_o, shade(fur, 0.48))
    if spec.get("armor"):
        # Shelly heavy armored chest plates + neon green core stripe
        s.ellipse(tx + 0.5, ty - 0.5, bw * 0.85, bh * 0.72, shade(fur, 1.18))
        s.line(tx + 1, ty - 3, tx + 1, ty + 2, acc)
    if spec.get("ridges"):
        s.px(tx - bw + 0.5, ty + 2, acc)
    if sid == "crystal":
        s.tri(tx + 1, ty - 2, tx + 4, ty - 1, tx + 2, ty + 2, acc)
    if sid == "velvet":
        # Sleek red stripes along black torso
        s.line(tx - 2, ty - 1, tx + 2, ty - 1, acc)
        s.line(tx - 2, ty + 2, tx + 2, ty + 2, acc)

    # ---------------- 4. HEAD, EARS, HORNS, SPIKES & FACE ----------------
    # Back head spikes (Experiment / Albino = 3 soft spikes; Dune = 6)
    if spec.get("head_spikes") == 3:
        s.tri(hx - 2, hy - 3, hx - 7, hy - 6, hx - 4, hy - 1, fur)
        s.tri(hx - 3, hy - 1, hx - 8, hy - 1, hx - 4, hy + 1, fur)
        s.tri(hx - 2, hy + 2, hx - 6, hy + 4, hx - 3, hy + 4, acc if sid == "albino" else fur)
    elif spec.get("head_spikes") == 6:
        for sy_o in (-4, -1, 2):
            s.tri(hx - 2, hy + sy_o, hx - 8, hy + sy_o - 1, hx - 4, hy + sy_o + 1, acc)

    # Ears
    ears = spec.get("ears")
    if ears == "fluffy":
        s.tri(hx - 2, hy - 2, hx - 5, hy - 9, hx + 1, hy - 4, fur)
        s.tri(hx + 2, hy - 2, hx + 4, hy - 9, hx + 5, hy - 3, fur)
    elif ears == "feline":
        s.tri(hx - 2, hy - 3, hx - 5, hy - 9, hx + 0.5, hy - 4, fur)
        s.tri(hx + 1.5, hy - 3, hx + 3.5, hy - 9, hx + 4.5, hy - 3.5, fur)
        s.px(hx - 3, hy - 6, belly)
    elif ears == "goat":
        s.capsule(hx - 4, hy - 1, hx - 7.5, hy + 2, 1.3, shade(fur, 0.85))
        s.capsule(hx + 3, hy - 2, hx + 6.5, hy + 1, 1.2, fur)
    elif ears == "bunny":
        ef = -2.6 if state in ("jump_0", "hurt_0", "panic_0") else (2.4 if state == "jump_1" else (-1.4 if state == "move" else (1.2 if state in ("move_1", "idle_1") else 0.0)))
        s.capsule(hx - 2, hy - 3, hx - 6.5, hy - 11 + ef, 1.7, fur)
        s.capsule(hx - 2, hy - 4, hx - 8.5, hy - 3 + ef, 1.4, shade(fur, 0.82))
        s.line(hx - 3, hy - 5, hx - 6, hy - 10 + ef, belly)
    elif ears == "shark_fins":
        # 3 iconic head fins (top + side audio fins!)
        s.tri(hx - 1, hy - 4, hx - 5, hy - 10, hx + 2, hy - 4, fur)
        s.tri(hx - 3, hy - 1, hx - 8, hy - 3, hx - 4, hy + 2, acc)
    elif ears == "moth":
        # Lunar moth antennae!
        s.line(hx - 1, hy - 4, hx - 4, hy - 10, (254, 240, 246, 255))
        s.line(hx + 2, hy - 4, hx + 5, hy - 10, (254, 240, 246, 255))
        s.px(hx - 5, hy - 9, acc); s.px(hx + 6, hy - 9, acc)
    elif ears == "dune_ant":
        s.line(hx + 1, hy - 4, hx + 4, hy - 10, acc)
        s.line(hx - 1, hy - 4, hx - 5, hy - 9, acc)
        s.px(hx + 5, hy - 10, belly); s.px(hx - 6, hy - 9, belly)
    elif ears == "crystal4":
        for ex_o, ey_o in [(-4, -3), (-5, 0), (2, -4)]:
            s.line(hx + ex_o, hy + ey_o, hx + ex_o - 2, hy + ey_o - 2, acc)
    elif ears == "spiky":
        s.tri(hx - 2, hy - 3, hx - 6, hy - 8, hx, hy - 4, fur)

    # Head base + snout
    s.ellipse(hx, hy, hr, hr * 0.90, fur)
    sn = spec.get("snout", 1.8)
    s.ellipse(hx + hr * 0.65, hy + 1.1, sn, sn * 0.68, belly if sid not in ("experiment", "shelly") else shade(fur, 1.15))

    # Horns / Cartilage ridges
    horns = spec.get("horns")
    if horns == "baron5":
        hc = spec["horn"]
        # 2 tall curved + 2 cheek ram + 1 small forehead horn!
        s.capsule(hx - 2, hy - 4, hx - 5, hy - 11, 1.2, hc)
        s.capsule(hx + 2, hy - 4, hx + 5, hy - 11, 1.1, hc)
        s.capsule(hx - 3, hy + 0, hx - 7, hy + 1, 1.0, hc)
        s.capsule(hx, hy - 5, hx + 0.5, hy - 8.5, 0.85, (72, 54, 62, 255))
    elif horns == "leapy4":
        hc = spec["horn"]
        s.capsule(hx - 2, hy - 4, hx - 6, hy - 9, 1.0, hc)
        s.capsule(hx + 1, hy - 4, hx - 1, hy - 9, 1.0, hc)
        s.px(hx - 4, hy + 1, hc); s.px(hx - 5, hy + 1, hc)
    elif horns == "crystal2":
        s.tri(hx - 1, hy - 4, hx - 3, hy - 10, hx + 1, hy - 4, acc)
        s.tri(hx + 1, hy - 4, hx + 3, hy - 9, hx + 4, hy - 3, acc)
    if spec.get("ridges"):
        # Roza's 3 blue head ridges per side!
        for ry_o in (-3, 0, 3):
            s.tri(hx - 2, hy + ry_o, hx - 7, hy + ry_o - 1, hx - 4, hy + ry_o + 1, acc)

    # Distinct nose (Voyager pink nose!; Orange & Milky have NO visible nose!)
    if spec.get("nose"):
        s.px(hx + hr * 0.65 + sn * 0.7, hy + 0.6, spec["nose"])

    # Dune giant toothy jaw / Crystal whip tongue on attack!
    if spec.get("big_mouth"):
        s.line(hx + 1, hy + 2.5, hx + hr + 1.5, hy + 2.5, (28, 14, 18, 255))
        for tx_o in (2, 4, 6):
            s.px(hx + tx_o, hy + 2.0, (255, 255, 255, 255))
    if spec.get("tongue") and state == "attack":
        s.capsule(hx + hr + 1, hy + 1.5, 30, hy + 0.5, 0.9, (255, 108, 184, 255))

    # Eyes! (panic = wide scared LORE-COLORED eyes + trembling tiny iris!)
    ex_f = hx + 2.4
    ey_f = hy - 0.8
    if panic:
        p_idx = 0 if state in ("panic_0", "panic_idle_0", "panic_move_0") else (1 if state in ("panic_1", "panic_idle_1", "panic_move_1") else (2 if state.endswith("_2") else 3))
        pdx = (0.9, -0.6, 0.2, -0.8)[p_idx]
        pdy = (0.0, 0.2, -0.6, 0.3)[p_idx]
        if spec.get("four_eyes"):
            # Shelly: 4 wide panicked glowing green eyes in dark visor!
            s.ellipse(ex_f, ey_f, 2.5, 2.3, sclera, cel=False)
            for ox, oy in [(-1.4, -1.0), (1.0, -1.0), (-1.4, 1.0), (1.0, 1.0)]:
                s.px(ex_f + ox + pdx * 0.4, ey_f + oy + pdy * 0.5, (176, 255, 142, 255))
        elif spec.get("six_eyes"):
            # Velvet: 2 wide main white-sclera/crimson-iris + 4 startled crimson eyes!
            s.ellipse(ex_f, ey_f, 2.2, 2.4, sclera, cel=False)
            s.px(ex_f + pdx, ey_f + pdy, iris)
            s.px(ex_f + pdx - 0.6, ey_f - 0.9, (255, 255, 255, 255))
            for ox, oy in [(-2.6, -2.2), (-2.2, 1.2), (1.2, -3.0), (2.9, -1.9)]:
                s.px(ex_f + ox, ey_f + oy, iris)
        else:
            # Species-accurate lorebook sclera & iris colors (NO forced white sclera!)
            s.ellipse(ex_f, ey_f, 2.2, 2.4, sclera, cel=False)
            s.px(ex_f + pdx, ey_f + pdy, iris)
            if sid not in ("dune",):
                s.px(ex_f + pdx - 0.5, ey_f - 1.0, (255, 255, 255, 255))
            s.ellipse(ex_f - 2.6, ey_f, 1.4, 2.0, sclera, cel=False)
            s.px(ex_f - 2.3 + pdx * 0.5, ey_f + pdy * 0.5, iris)
        # Screaming mouth "O"
        if not spec.get("no_mouth"):
            s.ellipse(hx + hr * 0.65, hy + 2.2, 1.2 + (0.3 if p_idx % 2 == 0 else 0.0), 1.4, (24, 10, 18, 255), cel=False)
        # Blue panic sweat drops oscillating/trailing in panic idle & panic run!
        sy_sw = hy - (5.5, 2.0, 4.2, 0.8)[p_idx]
        sx_sw = hx - (4.8 if state.startswith("panic_move_") else 4.5) - (1.5 if state.startswith("panic_move_") and p_idx % 2 == 1 else 0.0)
        s.px(sx_sw, sy_sw, (112, 224, 255, 255))
        s.px(sx_sw, sy_sw + 1, (224, 250, 255, 255))
        if state.startswith("panic_move_"):
            s.px(sx_sw - 2.5, sy_sw - 1.2, (112, 224, 255, 255))
    elif state in ("hurt_0", "hurt_1"):
        # Wincing squeezed hit eyes in species lore colors + recoil grimace!
        s.ellipse(ex_f, ey_f, 2.1, 1.6, sclera, cel=False)
        wc = iris if sid in ("milky", "voyager", "baron", "dune", "shelly") else (28, 12, 20, 255)
        if state == "hurt_0":
            # Sharp ">" squeezed wince
            s.px(ex_f - 1.0, ey_f - 1.0, wc); s.px(ex_f + 0.4, ey_f, wc); s.px(ex_f - 1.0, ey_f + 1.0, wc)
        else:
            # Squinted tight horizontal shut wince
            s.line(ex_f - 1.2, ey_f, ex_f + 1.2, ey_f, wc)
        if not spec.get("no_mouth"):
            s.ellipse(hx + hr * 0.65, hy + 2.2, 1.4 if state == "hurt_0" else 1.0, 1.1, (28, 10, 18, 255), cel=False)
        # Bright yellow/white impact spark on hurt_0!
        if state == "hurt_0":
            sx_h, sy_h = tx + bw * 0.7 + 2.0, ty - 2.0
            s.px(sx_h, sy_h, (255, 255, 232, 255))
            s.px(sx_h + 2, sy_h - 2, (255, 228, 72, 255))
            s.px(sx_h + 2, sy_h + 2, (255, 228, 72, 255))
            s.px(sx_h + 3, sy_h, (255, 168, 42, 255))
    elif state == "idle_3":
        # Natural gentle blink frame on frame 4 of idle cycle!
        if spec.get("four_eyes"):
            s.ellipse(ex_f, ey_f - 0.2, 2.4, 2.0, sclera, cel=False)
            s.line(ex_f - 1.5, ey_f - 0.8, ex_f + 1.5, ey_f - 0.8, iris)
            s.line(ex_f - 1.5, ey_f + 0.8, ex_f + 1.5, ey_f + 0.8, iris)
        elif spec.get("six_eyes"):
            s.ellipse(ex_f, ey_f, 2.0, 1.4, sclera, cel=False)
            s.line(ex_f - 1.4, ey_f, ex_f + 1.4, ey_f, iris)
            for ox, oy in [(-2.4, -2.0), (-2.0, 1.0), (1.0, -2.8), (2.8, -1.8)]:
                s.px(ex_f + ox, ey_f + oy, iris)
        else:
            s.ellipse(ex_f, ey_f, 1.9, 1.2, shade(fur, 0.72), cel=False)
            s.line(ex_f - 1.4, ey_f, ex_f + 1.4, ey_f, iris if sid in ("milky", "voyager", "baron", "dune") else (28, 14, 24, 255))
    else:
        if spec.get("four_eyes"):
            # Shelly's 4 glowing green visor eyes!
            s.ellipse(ex_f, ey_f - 0.2, 2.4, 2.0, sclera, cel=False)
            s.px(ex_f - 1, ey_f - 1, iris); s.px(ex_f + 1, ey_f - 1, iris)
            s.px(ex_f - 1, ey_f + 1, iris); s.px(ex_f + 1, ey_f + 1, iris)
        elif spec.get("six_eyes"):
            # Velvet's 2 main + 4 small crimson eyes!
            s.ellipse(ex_f, ey_f, 2.0, 2.0, sclera, cel=False)
            s.ellipse(ex_f + 0.5, ey_f, 0.9, 1.2, iris, cel=False)
            s.px(ex_f + 1.0, ey_f - 1.0, (255, 255, 255, 255))
            for ox, oy in [(-2.4, -2.0), (-2.0, 1.0), (1.0, -2.8), (2.8, -1.8)]:
                s.px(ex_f + ox, ey_f + oy, iris)
        else:
            s.ellipse(ex_f, ey_f, 1.9, 2.0, sclera, cel=False)
            s.ellipse(ex_f + 0.6, ey_f, 0.9, 1.3, iris, cel=False)
            s.px(ex_f + 0.1, ey_f - 0.9, (255, 255, 255, 255))
        # Fierce tilted brow on attack!
        if state == "attack":
            s.line(ex_f - 2, ey_f - 3, ex_f + 2, ey_f - 1.5, shade(fur, 0.35))

    # Alert exclamation mark pixel glint!
    if state == "alert":
        s.px(hx, hy - hr - 4.5, (255, 236, 72, 255))
        s.px(hx, hy - hr - 3.5, (255, 236, 72, 255))
        s.px(hx, hy - hr - 1.5, (255, 236, 72, 255))

    # ---------------- 5. FRONT ARM (+ claws / bandages / muzzle flash!) ----------------
    s.capsule(tx + 1.5, ty - 0.5, tx + arm_f[0], ty + arm_f[1], 1.5, fur)
    if spec.get("four_arms"):
        s.capsule(tx + 2.0, ty + 2.4, tx + 5.0, ty + 4.4, 1.3, fur)
        s.ellipse(tx + 5.2, ty + 4.5, 1.3, 1.1, (248, 246, 240, 255), cel=False)
    if spec.get("bandages") == "limbs":
        s.ellipse(tx + arm_f[0] * 0.6, ty + arm_f[1] * 0.6, 1.3, 1.3, (248, 246, 240, 255), cel=False)
    if spec.get("arm_fins"):
        s.tri(tx + arm_f[0] * 0.4, ty, tx + arm_f[0] * 0.2 - 2, ty + 3, tx + arm_f[0] * 0.7, ty + 2, acc)
    if spec.get("wrist_spurs"):
        s.px(tx + arm_f[0] - 1, ty + arm_f[1] - 1.5, acc)
    # Paw/claw tip
    paw_c = acc if (spec.get("claws") or spec.get("cryo") and state == "attack") else spec.get("pad", fur)
    s.ellipse(tx + arm_f[0], ty + arm_f[1], 1.6, 1.4, paw_c)
    if state == "attack" and not spec.get("tongue"):
        # Crisp 16-bit Genesis attack spark/slash flash!
        fx_a, fy_a = tx + arm_f[0] + 2.8, ty + arm_f[1]
        s.ellipse(fx_a, fy_a, 2.0, 2.0, acc, cel=False)
        s.px(fx_a, fy_a, (255, 255, 240, 255))

    # Dark-furred species get a crisp top-left Genesis specular rim before outlining!
    if sid in ("experiment", "voyager", "velvet", "shelly"):
        rim_c = shade(fur, 1.52)
        for ry in range(1, s.h - 2):
            for rx in range(1, s.w - 2):
                if s.get(rx, ry) == fur and (s.get(rx, ry - 1) is None or s.get(rx - 1, ry) is None):
                    s.grid[ry][rx] = rim_c

    s.outline()
    return s


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    extra_states = (
        "idle_1", "idle_2", "idle_3", "alert",
        "move", "move_1", "move_2", "move_3",
        "jump_0", "jump_1", "attack", "hurt_0", "hurt_1", "death",
        "panic_0", "panic_1",
        "panic_idle_0", "panic_idle_1", "panic_idle_2", "panic_idle_3",
        "panic_move_0", "panic_move_1", "panic_move_2", "panic_move_3",
    )
    total = 0
    for sid, spec in SPECIES.items():
        idle_sp = render_species_state(sid, spec, "idle")
        idle_sp.save(f"gunsaw_{sid}")
        idle_sp.save(f"gunsaw_{sid}_idle")
        total += 2
        for st in extra_states:
            render_species_state(sid, spec, st).save(f"gunsaw_{sid}_{st}")
            total += 1
        print(f"rebuilt {sid}: {2 + len(extra_states)} sprites (32x34)")
    print(f"DONE: {total} Sega Genesis lore-faithful Gunsaw sprites written!")


if __name__ == "__main__":
    main()
