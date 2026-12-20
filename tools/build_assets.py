#!/usr/bin/env python3
"""Generate clean transparent sprites and synthesized retro audio for the game."""

import math
import os
import random
import struct
import subprocess
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "Projekt", "Assets")
SPRITES = os.path.join(ASSETS, "Sprites")
AUDIO = os.path.join(ASSETS, "Audio")
os.makedirs(SPRITES, exist_ok=True)
os.makedirs(AUDIO, exist_ok=True)


def write_rgba_png(path, w, h, pixels):
    """Write list/bytes of RGBA pixels (length w*h*4) via ImageMagick convert."""
    raw = bytes(pixels)
    assert len(raw) == w * h * 4, f"Expected {w*h*4} bytes, got {len(raw)}"
    cmd = ["convert", "-size", f"{w}x{h}", "-depth", "8", "rgba:-", f"PNG32:{path}"]
    subprocess.run(cmd, input=raw, check=True)


def read_rgba(path):
    w_h = subprocess.check_output(["identify", "-format", "%w %h", path]).decode().strip()
    w, h = map(int, w_h.split())
    data = subprocess.check_output(["convert", path, "-depth", "8", "rgba:-"])
    return w, h, bytearray(data)


def is_magenta(r, g, b, a):
    return a > 120 and r > 180 and g < 90 and b > 180


def crop_clean_sprite(src_data, sw, sh, box, out_w=32, out_h=38, recolor=None, flip_x=False, align_bottom=True):
    """Crop box (x0,y0,x1,y1) inclusive, remove magenta background, place on fixed canvas."""
    x0, y0, x1, y1 = box
    cw = x1 - x0 + 1
    ch = y1 - y0 + 1
    # Collect non-magenta pixels and trim empty margins
    pts = []
    for y in range(ch):
        for x in range(cw):
            i = ((y0 + y) * sw + (x0 + x)) * 4
            r, g, b, a = src_data[i], src_data[i + 1], src_data[i + 2], src_data[i + 3]
            if a < 100 or is_magenta(r, g, b, a):
                continue
            if recolor:
                r, g, b = recolor(r, g, b)
            pts.append((x, y, r, g, b, 255))
    if not pts:
        raise ValueError(f"No pixels in box {box}")
    minx = min(p[0] for p in pts)
    maxx = max(p[0] for p in pts)
    miny = min(p[1] for p in pts)
    maxy = max(p[1] for p in pts)
    tw = maxx - minx + 1
    th = maxy - miny + 1
    ow = max(out_w, tw)
    oh = max(out_h, th)
    ox = (ow - tw) // 2
    oy = (oh - th) if align_bottom else (oh - th) // 2
    out = bytearray(ow * oh * 4)
    for x, y, r, g, b, a in pts:
        dx = (maxx - x) if flip_x else (x - minx)
        dy = y - miny
        px = ox + dx
        py = oy + dy
        if 0 <= px < ow and 0 <= py < oh:
            idx = (py * ow + px) * 4
            out[idx:idx + 4] = bytes((r, g, b, a))
    return ow, oh, out


def boss_recolor(r, g, b):
    """Turn silver/red knight into intimidating crimson & gold Boss Knight."""
    if r > 180 and g > 180 and b > 180:  # white armor -> warm gold
        return (245, 204, 74)
    if r > 130 and g > 130 and b > 130:  # light grey -> bronze/dark gold
        return (196, 134, 42)
    if r > 110 and g < 70 and b < 70:  # red accent -> blazing crimson
        return (255, 42, 68)
    if r > 70 and g > 70 and b > 70:  # mid grey -> dark crimson steel
        return (120, 44, 58)
    return (r, g, b)


def axe_recolor(r, g, b):
    """Boost blue axe knight contrast slightly for visibility against dark stone."""
    if b > r + 40 and b > 120:
        return (min(255, r + 20), min(255, g + 45), min(255, b + 35))
    return (r, g, b)


def build_enemy_sprites():
    sw, sh, data = read_rgba(os.path.join(ROOT, "Projekt", "Mobs", "Infernax.png"))

    # Red Knight (column 2 = side profile facing RIGHT)
    red_frames = {
        "knight_red_idle": (45, 10, 62, 42),
        "knight_red_run_0": (51, 44, 75, 76),
        "knight_red_run_1": (51, 78, 75, 111),
        "knight_red_run_2": (51, 113, 75, 145),
        "knight_red_run_3": (51, 147, 75, 180),
        "knight_red_attack": (60, 221, 97, 253),
        "knight_red_dead_0": (1, 255, 25, 286),
        "knight_red_dead_1": (27, 255, 53, 286),
    }
    for name, box in red_frames.items():
        w, h, px = crop_clean_sprite(data, sw, sh, box, out_w=34, out_h=34)
        write_rgba_png(os.path.join(SPRITES, f"{name}.png"), w, h, px)

    # Boss Knight (crimson/gold recolor, uses raised-mace charge pose too)
    boss_frames = {
        "boss_idle": (45, 10, 62, 42),
        "boss_run_0": (51, 44, 75, 76),
        "boss_run_1": (51, 78, 75, 111),
        "boss_run_2": (51, 113, 75, 145),
        "boss_run_3": (51, 147, 75, 180),
        "boss_charge": (60, 221, 97, 253),
        "boss_windup": (67, 182, 93, 219),
        "boss_dead": (27, 255, 53, 286),
    }
    for name, box in boss_frames.items():
        w, h, px = crop_clean_sprite(data, sw, sh, box, out_w=38, out_h=38, recolor=boss_recolor)
        write_rgba_png(os.path.join(SPRITES, f"{name}.png"), w, h, px)

    # Hooded Blue Axe Knight (bottom left half, side view col 2 facing RIGHT)
    # Use the right-half MM8BDM bright blue version for extra pop? Let's check col 2 of bottom left (classic steel/blue hood)
    axe_frames = {
        "knight_axe_idle": (43, 290, 64, 322),
        "knight_axe_run_0": (51, 324, 74, 356),
        "knight_axe_run_1": (51, 358, 74, 391),
        "knight_axe_run_2": (51, 393, 74, 425),
        "knight_axe_run_3": (51, 427, 74, 460),
        "knight_axe_dead": (1, 530, 25, 561),
    }
    for name, box in axe_frames.items():
        w, h, px = crop_clean_sprite(data, sw, sh, box, out_w=34, out_h=34, recolor=axe_recolor)
        write_rgba_png(os.path.join(SPRITES, f"{name}.png"), w, h, px)


def build_hero_sprites():
    """Generate rich 32x34 pixel-art animated hero frames faithful to Life_icon.png.

    Articulated blue-feathered hero with expressive eyes, yellow beak, fluttering
    cream scarf, charcoal gloves, brown trousers + belt buckle, white cuffs and
    red laced sneakers. Uses a clean 1px dark outline post-pass for crisp clarity.
    """
    W, H = 32, 34

    # Palette (RGB)
    OUTLINE = (13, 15, 24)
    BLUE_HI = (94, 194, 255)
    BLUE = (24, 132, 242)
    BLUE_SH = (14, 78, 166)
    WHITE = (248, 250, 255)
    EYE_SH = (210, 224, 244)
    PUPIL = (16, 20, 32)
    BEAK_HI = (255, 232, 84)
    BEAK = (246, 194, 34)
    BEAK_SH = (196, 130, 14)
    BEAK_IN = (118, 28, 34)
    SCARF_HI = (255, 246, 206)
    SCARF = (238, 220, 164)
    SCARF_SH = (188, 164, 108)
    BELLY_HI = (255, 248, 212)
    BELLY = (242, 228, 178)
    BELT = (102, 62, 30)
    BUCKLE = (212, 224, 240)
    PANT = (134, 82, 42)
    PANT_SH = (88, 52, 24)
    GLOVE_HI = (128, 134, 150)
    GLOVE = (76, 80, 92)
    GLOVE_SH = (46, 48, 58)
    SOCK = (232, 238, 250)
    SHOE_HI = (238, 68, 72)
    SHOE = (198, 36, 42)
    SHOE_SH = (136, 20, 28)
    SOLE = (218, 222, 232)
    RED_FX = (255, 64, 72)

    class Canvas:
        def __init__(self, w=W, h=H):
            self.w, self.h = w, h
            self.px = {}  # (x, y) -> (r, g, b)

        def set(self, x, y, col):
            xi, yi = int(round(x)), int(round(y))
            if 0 <= xi < self.w and 0 <= yi < self.h:
                self.px[(xi, yi)] = col

        def ellipse(self, cx, cy, rx, ry, col, hi=None, sh=None):
            for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
                for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                    nx = (x - cx) / max(0.5, rx)
                    ny = (y - cy) / max(0.5, ry)
                    if nx * nx + ny * ny <= 1.0:
                        c = col
                        if hi and ny < -0.25 and nx < 0.45:
                            c = hi
                        elif sh and (ny > 0.38 or nx > 0.58):
                            c = sh
                        self.set(x, y, c)

        def line(self, x0, y0, x1, y1, r, col, hi=None, sh=None):
            dist = max(1.0, math.hypot(x1 - x0, y1 - y0))
            steps = int(dist * 2.5) + 1
            for i in range(steps + 1):
                t = i / float(steps)
                self.ellipse(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r, r, col, hi=hi, sh=sh)

        def poly(self, pts, col):
            ys = [p[1] for p in pts]
            y0, y1 = max(0, int(min(ys))), min(self.h - 1, int(max(ys)) + 1)
            for y in range(y0, y1 + 1):
                inter = []
                n = len(pts)
                for i in range(n):
                    ax, ay = pts[i]
                    bx, by = pts[(i + 1) % n]
                    if (ay <= y < by) or (by <= y < ay):
                        inter.append(ax + (y - ay) * (bx - ax) / (by - ay))
                inter.sort()
                for i in range(0, len(inter) - 1, 2):
                    for x in range(int(math.ceil(inter[i])), int(math.floor(inter[i + 1])) + 1):
                        self.set(x, y, col)

        def render_bytes(self, outline=OUTLINE, hurt=False, flip_x=False):
            buf = bytearray(self.w * self.h * 4)
            # 1px dark outline (4-neighbor)
            for (x, y) in list(self.px.keys()):
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and (nx, ny) not in self.px:
                        ox = (self.w - 1 - nx) if flip_x else nx
                        i = (ny * self.w + ox) * 4
                        buf[i:i + 4] = bytes((outline[0], outline[1], outline[2], 255))
            # Core pixels
            for (x, y), (r, g, b) in self.px.items():
                if hurt and (r, g, b) not in (WHITE, PUPIL, EYE_SH):
                    r = min(255, int(r * 0.45 + 152))
                    g = int(g * 0.35 + 34)
                    b = int(b * 0.35 + 34)
                ox = (self.w - 1 - x) if flip_x else x
                i = (y * self.w + ox) * 4
                buf[i:i + 4] = bytes((r, g, b, 255))
            return buf

    def draw_shoe(c, fx, fy, angle_deg=0.0):
        # White sock cuff
        c.ellipse(fx, fy - 2.3, 2.3, 1.3, SOCK, hi=WHITE, sh=EYE_SH)
        # Sneaker body facing right
        rad = math.radians(angle_deg)
        ca, sa = math.cos(rad), math.sin(rad)
        def pt(dx, dy):
            return fx + dx * ca - dy * sa, fy + dx * sa + dy * ca
        c.line(*pt(-1.6, 0.2), *pt(2.6, 0.3), 1.7, SHOE, hi=SHOE_HI, sh=SHOE_SH)
        # White sole strip
        c.line(*pt(-2.0, 1.6), *pt(2.8, 1.7), 0.55, SOLE, hi=WHITE)
        # Crisp white laces
        c.set(*pt(0.6, -0.7), WHITE)
        c.set(*pt(1.4, -0.5), WHITE)
        c.set(*pt(1.1, 0.1), EYE_SH)

    def draw_pose(
        body_dy=0.0, lean=0.0, squash_x=1.0, squash_y=1.0,
        l_foot=(12.5, 30.2, 0), r_foot=(19.0, 30.2, 0),
        l_hand=(9.5, 21.0), r_hand=(22.0, 17.0),
        l_elbow=None, r_elbow=None,
        scarf_wave=(0.0, -0.8), scarf_len=7.0,
        eyes="normal", beak="smile", hurt=False,
        head_dy=0.0, head_dx=0.0, back_quill_dy=0.0,
        victory_pose=False,
    ):
        c = Canvas()
        cx = 16.0
        hip_x = cx + lean * 0.3
        hip_y = 22.0 + body_dy
        sh_x = cx + lean * 1.15
        sh_y = 15.6 + body_dy * 0.9
        hd_x = sh_x + lean * 0.55 + head_dx
        hd_y = 9.8 + body_dy * 0.8 + head_dy

        # --- Back fluttering scarf tail ---
        sx0, sy0 = sh_x - 2.6, sh_y - 0.6
        sx1, sy1 = sx0 - scarf_len * 0.55, sy0 + scarf_wave[0]
        sx2, sy2 = sx0 - scarf_len, sy0 + scarf_wave[1]
        c.line(sx0, sy0, sx1, sy1, 1.45, SCARF_SH)
        c.line(sx1, sy1, sx2, sy2, 1.1, SCARF_SH)
        c.line(sx0, sy0 - 0.4, sx1, sy1 - 0.4, 0.85, SCARF)

        # --- Back leg (brown pants + shoe) ---
        lfx, lfy, lfa = l_foot
        lkx = (hip_x - 1.6 + lfx) * 0.5 + (0.6 if lfy < hip_y + 7 else 0.0)
        lky = (hip_y + 1.0 + lfy - 2.0) * 0.5
        c.line(hip_x - 1.6, hip_y + 0.8, lkx, lky, 1.65, PANT_SH)
        c.line(lkx, lky, lfx, lfy - 2.0, 1.5, PANT_SH)
        draw_shoe(c, lfx, lfy, lfa)

        # --- Back arm (blue sleeve + dark glove) ---
        lhx, lhy = l_hand
        if l_elbow is None:
            lex, ley = (sh_x - 3.0 + lhx) * 0.5 - 0.8, (sh_y + lhy) * 0.5 + 0.8
        else:
            lex, ley = l_elbow
        c.line(sh_x - 2.8, sh_y + 0.2, lex, ley, 1.35, BLUE_SH)
        c.line(lex, ley, lhx, lhy, 1.25, BLUE_SH)
        c.ellipse(lhx, lhy, 2.0, 1.9, GLOVE, hi=GLOVE_HI, sh=GLOVE_SH)

        # --- Torso (blue back + cream belly + belt) ---
        c.ellipse(sh_x, (sh_y + hip_y) * 0.5 + 0.4, 4.1 * squash_x, 4.4 * squash_y, BLUE, hi=BLUE_HI, sh=BLUE_SH)
        c.ellipse(sh_x + 1.2, (sh_y + hip_y) * 0.5 + 0.7, 2.8 * squash_x, 3.6 * squash_y, BELLY, hi=BELLY_HI, sh=SCARF)
        # Belt & silver buckle
        c.line(hip_x - 3.2, hip_y - 0.3, hip_x + 3.4, hip_y - 0.3, 1.25, BELT)
        c.ellipse(hip_x + 1.2, hip_y - 0.3, 1.0, 0.9, BUCKLE, hi=WHITE)

        # --- Front leg ---
        rfx, rfy, rfa = r_foot
        rkx = (hip_x + 1.6 + rfx) * 0.5 + (0.8 if rfy < hip_y + 7 else 0.0)
        rky = (hip_y + 1.0 + rfy - 2.0) * 0.5
        c.line(hip_x + 1.6, hip_y + 0.8, rkx, rky, 1.75, PANT, hi=PANT, sh=PANT_SH)
        c.line(rkx, rky, rfx, rfy - 2.0, 1.55, PANT, hi=PANT, sh=PANT_SH)
        draw_shoe(c, rfx, rfy, rfa)

        # --- Front scarf collar ---
        c.line(sh_x - 3.0, sh_y - 0.8, sh_x + 3.2, sh_y - 0.6, 1.6, SCARF, hi=SCARF_HI, sh=SCARF_SH)

        # --- Head & swept spiky blue feathers ---
        # Anchor spikes strictly to the squashed head ellipse so they never detach!
        ht = 3.2 * squash_y
        # Top crest
        c.poly([
            (hd_x - 3.2, hd_y - ht + 1.0),
            (hd_x - 4.4, hd_y - ht - 3.4 + back_quill_dy),
            (hd_x + 0.8, hd_y - ht - 0.8),
        ], BLUE_HI)
        c.poly([
            (hd_x - 0.2, hd_y - ht + 0.2),
            (hd_x + 1.2, hd_y - ht - 3.8 + back_quill_dy * 0.6),
            (hd_x + 4.2, hd_y - ht + 0.6),
        ], BLUE)
        # Side back quills sweeping backward
        c.poly([
            (hd_x - 2.8, hd_y - 2.0 * squash_y),
            (hd_x - 8.4, hd_y - 2.8 * squash_y + back_quill_dy),
            (hd_x - 4.8, hd_y + 0.8),
        ], BLUE)
        c.poly([
            (hd_x - 3.2, hd_y + 0.2),
            (hd_x - 7.6, hd_y + 1.2 + back_quill_dy * 0.8),
            (hd_x - 3.6, hd_y + 2.8 * squash_y),
        ], BLUE_SH)
        # Main head sphere
        c.ellipse(hd_x, hd_y, 5.4 * squash_x, 5.0 * squash_y, BLUE, hi=BLUE_HI, sh=BLUE_SH)

        # Expressive eyes
        if eyes == "blink":
            c.line(hd_x + 0.2, hd_y - 0.2, hd_x + 2.0, hd_y - 0.2, 0.55, PUPIL)
            c.line(hd_x + 3.2, hd_y - 0.2, hd_x + 4.8, hd_y - 0.2, 0.55, PUPIL)
        elif eyes == "happy":
            for ex in (hd_x + 0.8, hd_x + 3.8):
                c.line(ex - 0.9, hd_y - 0.1, ex, hd_y - 1.1, 0.55, WHITE)
                c.line(ex, hd_y - 1.1, ex + 0.9, hd_y - 0.1, 0.55, WHITE)
        elif eyes == "wide":
            c.ellipse(hd_x + 0.7, hd_y - 0.8, 1.8, 2.7, WHITE, sh=EYE_SH)
            c.ellipse(hd_x + 3.8, hd_y - 0.8, 1.6, 2.5, WHITE, sh=EYE_SH)
            c.ellipse(hd_x + 1.1, hd_y - 0.7, 0.65, 0.95, PUPIL)
            c.ellipse(hd_x + 4.1, hd_y - 0.7, 0.6, 0.9, PUPIL)
        elif eyes == "panic":
            c.ellipse(hd_x + 0.7, hd_y - 0.9, 2.0, 2.9, WHITE, sh=EYE_SH)
            c.ellipse(hd_x + 3.9, hd_y - 0.9, 1.8, 2.7, WHITE, sh=EYE_SH)
            # Tiny pinpoint pupils trembling inside the white eyes!
            c.ellipse(hd_x + 0.8 + max(-0.35, min(0.35, head_dx * 0.3)), hd_y - 0.8, 0.5, 0.6, PUPIL)
            c.ellipse(hd_x + 3.8 + max(-0.35, min(0.35, head_dx * 0.3)), hd_y - 0.8, 0.45, 0.55, PUPIL)
        elif eyes == "ko":
            c.ellipse(hd_x + 0.7, hd_y - 0.7, 1.9, 2.3, WHITE, sh=EYE_SH)
            c.ellipse(hd_x + 3.8, hd_y - 0.7, 1.7, 2.1, WHITE, sh=EYE_SH)
            for ex in (hd_x + 0.7, hd_x + 3.8):
                c.line(ex - 1.0, hd_y - 1.4, ex + 1.0, hd_y + 0.2, 0.45, PUPIL)
                c.line(ex + 1.0, hd_y - 1.4, ex - 1.0, hd_y + 0.2, 0.45, PUPIL)
        elif eyes == "determined":
            c.ellipse(hd_x + 0.7, hd_y - 0.6, 1.75, 2.35, WHITE, sh=EYE_SH)
            c.ellipse(hd_x + 3.8, hd_y - 0.6, 1.55, 2.2, WHITE, sh=EYE_SH)
            c.ellipse(hd_x + 1.3, hd_y - 0.5, 0.75, 1.25, PUPIL)
            c.ellipse(hd_x + 4.2, hd_y - 0.5, 0.65, 1.15, PUPIL)
            # Determined brow
            c.line(hd_x - 0.6, hd_y - 2.6, hd_x + 2.2, hd_y - 1.8, 0.5, BLUE_SH)
        else:  # normal
            c.ellipse(hd_x + 0.7, hd_y - 0.7, 1.8, 2.45, WHITE, sh=EYE_SH)
            c.ellipse(hd_x + 3.8, hd_y - 0.7, 1.55, 2.3, WHITE, sh=EYE_SH)
            c.ellipse(hd_x + 1.25, hd_y - 0.6, 0.75, 1.3, PUPIL)
            c.ellipse(hd_x + 4.2, hd_y - 0.6, 0.65, 1.2, PUPIL)

        # Yellow beak
        if beak == "open":
            c.poly([(hd_x + 0.6, hd_y + 1.4), (hd_x + 6.4, hd_y + 1.8), (hd_x + 2.6, hd_y + 2.8)], BEAK_HI)
            c.poly([(hd_x + 0.6, hd_y + 2.4), (hd_x + 5.8, hd_y + 4.2), (hd_x + 1.0, hd_y + 4.4)], BEAK_SH)
            c.ellipse(hd_x + 2.8, hd_y + 2.9, 1.6, 0.9, BEAK_IN)
        else:
            c.poly([
                (hd_x + 0.2, hd_y + 1.3),
                (hd_x + 6.2, hd_y + 2.3),
                (hd_x + 2.8, hd_y + 3.8),
                (hd_x + 0.0, hd_y + 3.0),
            ], BEAK)
            c.line(hd_x + 1.0, hd_y + 1.7, hd_x + 4.8, hd_y + 2.2, 0.45, BEAK_HI)
            c.line(hd_x + 0.8, hd_y + 2.7, hd_x + 4.2, hd_y + 2.8, 0.4, BEAK_SH)

        # --- Front arm ---
        rhx, rhy = r_hand
        if r_elbow is None:
            rex, rey = (sh_x + 2.5 + rhx) * 0.5 + 0.8, (sh_y + rhy) * 0.5 + 0.8
        else:
            rex, rey = r_elbow
        c.line(sh_x + 2.6, sh_y + 0.4, rex, rey, 1.4, BLUE, hi=BLUE_HI, sh=BLUE_SH)
        c.line(rex, rey, rhx, rhy, 1.3, BLUE, hi=BLUE_HI, sh=BLUE_SH)
        c.ellipse(rhx, rhy, 2.15, 2.0, GLOVE, hi=GLOVE_HI, sh=GLOVE_SH)
        if victory_pose:
            c.set(rhx + 0.8, rhy - 1.2, GLOVE_HI)

        return c.render_bytes(hurt=hurt)

    def draw_spin_ball(angle_deg, trail=True):
        c = Canvas()
        cx, cy = 16.0, 19.5
        # Swept Sonic-style feather spikes rotating around the curled body
        for i in range(5):
            a = math.radians(angle_deg + i * 72)
            ax = cx + math.cos(a - 0.35) * 6.4
            ay = cy + math.sin(a - 0.35) * 6.4
            bx = cx + math.cos(a + 0.35) * 6.4
            by = cy + math.sin(a + 0.35) * 6.4
            tx = cx + math.cos(a - 0.55) * 10.6
            ty = cy + math.sin(a - 0.55) * 10.6
            c.poly([(ax, ay), (bx, by), (tx, ty)], BLUE_HI if i % 2 == 0 else BLUE)
        # Outer blue core + bright curved motion swirl arcs
        c.ellipse(cx, cy, 7.6, 7.6, BLUE_SH)
        c.ellipse(cx, cy, 6.6, 6.6, BLUE, hi=BLUE_HI, sh=BLUE_SH)
        for seg in range(18):
            a0 = math.radians(angle_deg + seg * 10)
            a1 = math.radians(angle_deg + (seg + 1) * 10)
            col = WHITE if seg < 6 else (BLUE_HI if seg < 12 else SHOE_HI)
            r_arc = 5.4 if seg < 12 else 4.2
            c.line(cx + math.cos(a0) * r_arc, cy + math.sin(a0) * r_arc,
                   cx + math.cos(a1) * r_arc, cy + math.sin(a1) * r_arc, 0.85, col)
        # Inner cream/belly tuck flash
        ia = math.radians(angle_deg + 180)
        c.ellipse(cx + math.cos(ia) * 2.2, cy + math.sin(ia) * 2.2, 2.5, 2.5, BELLY_HI, sh=SCARF)
        return c.render_bytes()

    # 1. Idle (4 frames: breathing + scarf wave + blink on frame 2!)
    write_rgba_png(os.path.join(SPRITES, "hero_idle_0.png"), W, H, draw_pose(
        body_dy=0.0, l_foot=(11.8, 30.5, 0), r_foot=(20.2, 30.5, 0),
        l_hand=(9.2, 20.8), r_hand=(22.4, 17.5), scarf_wave=(0.4, -0.6),
    ))
    write_rgba_png(os.path.join(SPRITES, "hero_idle_1.png"), W, H, draw_pose(
        body_dy=0.7, squash_x=1.03, squash_y=0.97, l_foot=(11.8, 30.5, 0), r_foot=(20.2, 30.5, 0),
        l_hand=(9.0, 21.5), r_hand=(22.5, 18.4), scarf_wave=(1.3, 0.2), back_quill_dy=0.5,
    ))
    write_rgba_png(os.path.join(SPRITES, "hero_idle_2.png"), W, H, draw_pose(
        body_dy=0.3, l_foot=(11.8, 30.5, 0), r_foot=(20.2, 30.5, 0),
        l_hand=(9.2, 21.1), r_hand=(22.4, 17.9), scarf_wave=(0.6, 1.1), eyes="blink",
    ))
    write_rgba_png(os.path.join(SPRITES, "hero_idle_3.png"), W, H, draw_pose(
        body_dy=-0.4, squash_x=0.98, squash_y=1.02, l_foot=(11.8, 30.5, 0), r_foot=(20.2, 30.5, 0),
        l_hand=(9.5, 20.2), r_hand=(22.2, 16.9), scarf_wave=(-0.4, -1.2), back_quill_dy=-0.5,
    ))

    # 2. Fluid 6-frame Run Cycle!
    run_specs = [
        dict(body_dy=-0.8, lean=2.0, l_foot=(9.0, 28.5, 22), r_foot=(22.5, 29.8, -18), l_hand=(22.0, 19.6), r_hand=(9.2, 19.2), scarf_wave=(-0.6, -1.8), scarf_len=8.5, eyes="determined"),
        dict(body_dy=0.4, lean=1.8, l_foot=(12.5, 30.5, 6), r_foot=(19.5, 27.6, -10), l_hand=(18.8, 21.0), r_hand=(13.2, 20.4), scarf_wave=(0.4, -0.4), scarf_len=8.0, eyes="determined"),
        dict(body_dy=-1.4, lean=2.3, l_foot=(18.0, 29.5, -14), r_foot=(11.0, 27.5, 26), l_hand=(13.0, 19.8), r_hand=(20.6, 18.6), scarf_wave=(-1.2, -2.4), scarf_len=9.0, eyes="determined"),
        dict(body_dy=-0.7, lean=2.0, l_foot=(22.4, 29.8, -18), r_foot=(9.2, 28.6, 24), l_hand=(9.6, 19.5), r_hand=(22.2, 19.0), scarf_wave=(-0.4, 0.2), scarf_len=8.5, eyes="determined"),
        dict(body_dy=0.5, lean=1.8, l_foot=(19.6, 27.6, -12), r_foot=(12.6, 30.5, 4), l_hand=(13.2, 20.8), r_hand=(18.8, 20.4), scarf_wave=(0.8, 0.1), scarf_len=8.0, eyes="determined"),
        dict(body_dy=-1.3, lean=2.2, l_foot=(10.8, 27.4, 24), r_foot=(18.5, 29.6, -14), l_hand=(20.4, 18.8), r_hand=(12.8, 19.8), scarf_wave=(-1.0, -1.6), scarf_len=9.0, eyes="determined"),
    ]
    for i, kw in enumerate(run_specs):
        write_rgba_png(os.path.join(SPRITES, f"hero_run_{i}.png"), W, H, draw_pose(**kw))

    # 3. Jump (launch + apex tuck + legacy alias hero_jump.png)
    j0 = draw_pose(
        body_dy=-1.6, lean=1.6, squash_x=0.92, squash_y=1.08,
        l_foot=(11.0, 29.4, 30), r_foot=(20.2, 26.2, -22),
        l_hand=(8.2, 13.5), r_hand=(23.6, 10.6), scarf_wave=(2.4, 4.2), eyes="determined",
    )
    j1 = draw_pose(
        body_dy=-1.2, lean=2.0, squash_x=0.98, squash_y=1.0,
        l_foot=(12.5, 26.6, 20), r_foot=(20.0, 25.0, -12),
        l_hand=(8.6, 17.4), r_hand=(23.6, 14.8), scarf_wave=(0.6, 1.4), eyes="determined",
    )
    write_rgba_png(os.path.join(SPRITES, "hero_jump_0.png"), W, H, j0)
    write_rgba_png(os.path.join(SPRITES, "hero_jump_1.png"), W, H, j1)
    write_rgba_png(os.path.join(SPRITES, "hero_jump.png"), W, H, j0)

    # 4. Double Jump Spinning Somersault (4 frames!)
    for i in range(4):
        write_rgba_png(os.path.join(SPRITES, f"hero_double_jump_{i}.png"), W, H, draw_spin_ball(i * 90))

    # 5. Fall (2 frames + legacy alias hero_fall.png)
    f0 = draw_pose(
        body_dy=-0.4, lean=-0.8, squash_x=1.05, squash_y=0.96,
        l_foot=(11.0, 30.8, -16), r_foot=(20.8, 29.6, 14),
        l_hand=(6.8, 11.2), r_hand=(24.4, 11.8), scarf_wave=(-3.4, -6.2), scarf_len=8.5,
        eyes="wide", beak="open", back_quill_dy=-1.5,
    )
    f1 = draw_pose(
        body_dy=0.0, lean=-1.1, squash_x=1.06, squash_y=0.94,
        l_foot=(12.2, 29.6, -24), r_foot=(19.8, 30.6, 18),
        l_hand=(7.4, 9.8), r_hand=(23.8, 10.2), scarf_wave=(-4.6, -7.2), scarf_len=9.0,
        eyes="wide", beak="open", back_quill_dy=-2.0,
    )
    write_rgba_png(os.path.join(SPRITES, "hero_fall_0.png"), W, H, f0)
    write_rgba_png(os.path.join(SPRITES, "hero_fall_1.png"), W, H, f1)
    write_rgba_png(os.path.join(SPRITES, "hero_fall.png"), W, H, f0)

    # 6. Land squash, Skid brake, Crouch, Dash (Speed Boots)
    write_rgba_png(os.path.join(SPRITES, "hero_land.png"), W, H, draw_pose(
        body_dy=2.2, lean=0.4, squash_x=1.16, squash_y=0.86,
        l_foot=(11.0, 30.6, 0), r_foot=(21.0, 30.6, 0),
        l_hand=(7.2, 21.8), r_hand=(24.6, 21.8), scarf_wave=(2.2, 3.6), eyes="blink",
    ))
    write_rgba_png(os.path.join(SPRITES, "hero_skid.png"), W, H, draw_pose(
        body_dy=0.8, lean=-2.8, l_foot=(19.5, 30.6, -16), r_foot=(24.0, 30.4, -22),
        l_hand=(7.0, 17.5), r_hand=(22.5, 19.8), scarf_wave=(-2.2, -3.6), scarf_len=9.0,
        eyes="wide", beak="open",
    ))
    write_rgba_png(os.path.join(SPRITES, "hero_crouch.png"), W, H, draw_pose(
        body_dy=4.0, lean=1.6, squash_x=1.12, squash_y=0.80,
        l_foot=(11.2, 30.8, 0), r_foot=(20.6, 30.8, 0),
        l_hand=(8.8, 25.0), r_hand=(22.8, 24.4), scarf_wave=(0.4, 0.2), eyes="determined",
    ))
    write_rgba_png(os.path.join(SPRITES, "hero_dash_0.png"), W, H, draw_pose(
        body_dy=-0.4, lean=3.6, l_foot=(7.0, 29.0, 28), r_foot=(24.2, 29.6, -24),
        l_hand=(5.2, 18.8), r_hand=(22.8, 17.8), scarf_wave=(0.0, -0.5), scarf_len=10.5,
        eyes="determined",
    ))
    write_rgba_png(os.path.join(SPRITES, "hero_dash_1.png"), W, H, draw_pose(
        body_dy=-1.0, lean=3.8, l_foot=(22.8, 29.6, -22), r_foot=(7.4, 28.6, 30),
        l_hand=(5.6, 17.8), r_hand=(24.2, 18.8), scarf_wave=(-0.8, 0.4), scarf_len=10.5,
        eyes="determined",
    ))

    # 7. Hurt, Grabbed (by Sonic.exe!), Victory (2 frames!), and KO
    write_rgba_png(os.path.join(SPRITES, "hero_hurt.png"), W, H, draw_pose(
        body_dy=0.2, lean=-2.8, l_foot=(12.0, 30.0, 24), r_foot=(21.5, 29.4, -18),
        l_hand=(6.8, 15.2), r_hand=(24.6, 13.6), scarf_wave=(-2.0, -3.8),
        eyes="wide", beak="open", hurt=True,
    ))
    write_rgba_png(os.path.join(SPRITES, "hero_grabbed.png"), W, H, draw_pose(
        body_dy=-1.2, lean=-1.0, l_foot=(11.8, 30.8, 34), r_foot=(19.8, 29.2, -32),
        l_hand=(7.2, 8.8), r_hand=(24.6, 9.2), scarf_wave=(2.4, 5.2),
        eyes="wide", beak="open", head_dy=0.6,
    ))
    write_rgba_png(os.path.join(SPRITES, "hero_victory_0.png"), W, H, draw_pose(
        body_dy=-0.4, l_foot=(12.2, 30.6, 0), r_foot=(19.8, 30.6, 0),
        l_hand=(8.2, 18.2), r_hand=(23.6, 8.8), scarf_wave=(-0.6, -1.6),
        eyes="happy", victory_pose=True,
    ))
    write_rgba_png(os.path.join(SPRITES, "hero_victory_1.png"), W, H, draw_pose(
        body_dy=-2.2, l_foot=(12.8, 28.4, 14), r_foot=(19.6, 29.0, -10),
        l_hand=(7.8, 10.6), r_hand=(24.2, 7.6), scarf_wave=(1.8, 2.8),
        eyes="happy", victory_pose=True,
    ))
    write_rgba_png(os.path.join(SPRITES, "hero_ko.png"), W, H, draw_pose(
        body_dy=3.4, lean=-3.0, squash_x=1.08, squash_y=0.9,
        l_foot=(10.5, 30.8, 42), r_foot=(22.5, 30.8, -32),
        l_hand=(6.5, 23.0), r_hand=(25.5, 22.8), scarf_wave=(1.6, 2.4),
        eyes="ko", beak="open",
    ))

    # 7b. Last-Life PANIC sprites (4 trembling idle + 4 frantic flailing run frames!)
    def add_sweat(buf, drops):
        for sx, sy in drops:
            for dx, dy, col in (
                (0, 0, (148, 230, 255, 255)),
                (1, 0, (226, 248, 255, 255)),
                (0, 1, (86, 186, 248, 255)),
                (1, 1, (148, 230, 255, 255)),
            ):
                xx, yy = sx + dx, sy + dy
                if 0 <= xx < W and 0 <= yy < H:
                    di = (yy * W + xx) * 4
                    buf[di:di + 4] = bytes(col)
        return buf

    panic_idle_specs = [
        (dict(body_dy=1.4, squash_x=1.05, squash_y=0.95, l_foot=(11.5, 30.5, 6), r_foot=(20.2, 30.5, -6), l_hand=(7.8, 12.2), r_hand=(26.0, 12.6), scarf_wave=(1.4, 2.2), eyes="panic", beak="open", head_dx=-0.5, head_dy=0.4), [(7, 4), (24, 5)]),
        (dict(body_dy=0.8, squash_x=1.02, squash_y=0.98, l_foot=(12.2, 30.5, -4), r_foot=(19.6, 30.5, 6), l_hand=(8.6, 9.8), r_hand=(25.8, 8.6), scarf_wave=(-0.8, -1.6), eyes="panic", beak="open", head_dx=0.6, head_dy=0.1), [(5, 7), (26, 2)]),
        (dict(body_dy=1.7, squash_x=1.07, squash_y=0.93, l_foot=(11.2, 30.5, 10), r_foot=(20.6, 30.5, -10), l_hand=(9.0, 14.8), r_hand=(25.4, 15.8), scarf_wave=(2.0, 2.8), eyes="panic", beak="open", head_dx=-0.6, head_dy=0.7), [(8, 3), (26, 7)]),
        (dict(body_dy=0.6, squash_x=1.0, squash_y=1.0, l_foot=(12.4, 30.5, 0), r_foot=(19.4, 30.5, 0), l_hand=(7.2, 10.2), r_hand=(26.4, 10.4), scarf_wave=(-1.6, -2.4), eyes="panic", beak="open", head_dx=0.4, head_dy=-0.2), [(6, 5), (23, 2)]),
    ]
    for i, (kw, drops) in enumerate(panic_idle_specs):
        write_rgba_png(os.path.join(SPRITES, f"hero_panic_idle_{i}.png"), W, H, add_sweat(bytearray(draw_pose(**kw)), drops))

    panic_run_specs = [
        (dict(body_dy=-1.2, lean=3.0, l_foot=(7.8, 28.6, 30), r_foot=(23.6, 29.8, -24), l_hand=(5.2, 11.4), r_hand=(27.6, 15.2), scarf_wave=(-1.8, -3.2), scarf_len=9.8, eyes="panic", beak="open", head_dx=0.4), [(4, 6), (11, 2)]),
        (dict(body_dy=0.6, lean=2.6, l_foot=(12.6, 30.6, 8), r_foot=(19.8, 27.0, -14), l_hand=(6.8, 9.2), r_hand=(26.8, 17.6), scarf_wave=(0.8, 0.2), scarf_len=9.2, eyes="panic", beak="open", head_dx=-0.3), [(6, 4), (10, 7)]),
        (dict(body_dy=-1.6, lean=3.2, l_foot=(23.4, 29.4, -22), r_foot=(8.0, 28.2, 32), l_hand=(5.4, 14.0), r_hand=(27.8, 8.8), scarf_wave=(-2.2, -2.0), scarf_len=10.0, eyes="panic", beak="open", head_dx=0.5), [(3, 8), (12, 3)]),
        (dict(body_dy=0.4, lean=2.7, l_foot=(19.6, 27.2, -12), r_foot=(12.0, 30.6, 6), l_hand=(5.0, 10.6), r_hand=(27.0, 16.0), scarf_wave=(0.4, -1.2), scarf_len=9.4, eyes="panic", beak="open", head_dx=-0.4), [(5, 3), (9, 6)]),
    ]
    for i, (kw, drops) in enumerate(panic_run_specs):
        write_rgba_png(os.path.join(SPRITES, f"hero_panic_run_{i}.png"), W, H, add_sweat(bytearray(draw_pose(**kw)), drops))

    # 8. Upgraded sad sitting hero (32x34) for Continue lamp screen & Boss Defeat cutscene!
    write_rgba_png(os.path.join(SPRITES, "hero_sad_sit_0.png"), W, H, draw_pose(
        body_dy=3.8, lean=-0.6, squash_x=1.06, squash_y=0.92,
        l_foot=(13.6, 31.0, 6), r_foot=(21.2, 31.0, -4),
        l_hand=(10.2, 26.8), r_hand=(21.8, 26.6),
        scarf_wave=(1.8, 4.0), scarf_len=6.2,
        eyes="blink", head_dy=1.4, head_dx=-0.5, back_quill_dy=1.6,
    ))
    def make_sad_sit_1():
        c = Canvas()
        # Reuse draw_pose raw buffer for slumped sighing frame + glistening tear drop
        buf = bytearray(draw_pose(
            body_dy=4.4, lean=-1.0, squash_x=1.08, squash_y=0.90,
            l_foot=(13.4, 31.0, 8), r_foot=(21.4, 31.0, -6),
            l_hand=(10.0, 27.6), r_hand=(22.0, 27.4),
            scarf_wave=(2.4, 4.8), scarf_len=6.0,
            eyes="blink", head_dy=2.1, head_dx=-0.8, back_quill_dy=2.2,
        ))
        # Tiny bright cyan tear glint dropping right below the downcast eye line
        for tx, ty, col in ((16, 15, (142, 224, 255, 255)), (16, 16, (220, 248, 255, 255))):
            di = (ty * W + tx) * 4
            buf[di:di + 4] = bytes(col)
        return buf
    write_rgba_png(os.path.join(SPRITES, "hero_sad_sit_1.png"), W, H, make_sad_sit_1())

    # Mini 14x14 hero head icon for HUD lives counter
    p_hi = {
        ".": None,
        "K": (16, 16, 22, 255),
        "B": (30, 134, 240, 255),
        "b": (88, 184, 255, 255),
        "W": (250, 250, 255, 255),
        "Y": (250, 210, 48, 255),
        "y": (214, 152, 24, 255),
    }
    hero_icon = [
        "....KK..KKK...",
        "...KbbKKbbbK..",
        "..KbbbbBBBBK..",
        ".KKbBBBBBBBBK.",
        "KbbBBKWKWWKBK.",
        ".KKBBKWKWWKBK.",
        "...KBKYYYYKBK.",
        "...KBYyyyyYKK.",
        "...KKYYYYYYK..",
        "....KBBBBBK...",
        ".....KKKKK....",
        "..............",
        "..............",
        "..............",
    ]
    draw_grid(hero_icon, p_hi, os.path.join(SPRITES, "hero_icon.png"))

    # Hanging metal pendant lamp (32x22)
    p_lamp = {
        ".": None,
        "K": (16, 16, 22, 255),
        "D": (54, 60, 74, 255),
        "M": (108, 118, 138, 255),
        "L": (164, 174, 194, 255),
        "Y": (255, 226, 128, 255),
        "W": (255, 250, 222, 255),
    }
    lamp = [
        "..............KDDK..............",
        "..............KDDK..............",
        "..............KDDK..............",
        ".............KMMMMK.............",
        "............KMMLLMMK............",
        "...........KDDMMMMDDK...........",
        "..........KDDDDDDDDDDK..........",
        "........KKDDDDMMMMDDDDKK........",
        "......KKDDDDMMMMMMMMDDDDKK......",
        "....KKDDDDMMMMLLLLMMMMDDDDKK....",
        "...KDDDDMMMMMMLLLLMMMMMMDDDDK...",
        "..KDDDMMMMMMMMMMMMMMMMMMMMDDDK..",
        ".KDDMMMMMMMMMMMMMMMMMMMMMMMMDDK.",
        "KDDDMLLLLLLLLLLLLLLLLLLLLLLMDDDK",
        "KKKKKKKKKKKKKYYYYYYKKKKKKKKKKKKK",
        "...........KYYYYYYYYK...........",
        "...........KYWWWWWWYK...........",
        "............KYWWWWYK............",
        ".............KYYYYK.............",
        "..............KKKK..............",
        "................................",
        "................................",
    ]
    draw_grid(lamp, p_lamp, os.path.join(SPRITES, "hanging_lamp.png"))


def draw_grid(pattern, palette, path):
    h = len(pattern)
    w = len(pattern[0])
    out = bytearray(w * h * 4)
    for y, row in enumerate(pattern):
        for x, ch in enumerate(row):
            col = palette.get(ch)
            if col:
                i = (y * w + x) * 4
                out[i:i + 4] = bytes(col)
    write_rgba_png(path, w, h, out)


def build_props():
    # Goal Orange: clean trimmed 44x44 version of original pngwing.com.png
    subprocess.check_call([
        "convert", os.path.join(ROOT, "Projekt", "Mobs", "pngwing.com.png"),
        "-trim", "+repage", "-resize", "40x40",
        "-background", "none", "-gravity", "Center", "-extent", "44x44",
        f"PNG32:{os.path.join(SPRITES, 'goal_orange.png')}"
    ])

    # Collectible mini orange (14x14)
    p_orange = {
        ".": None,
        "G": (46, 152, 54, 255),
        "g": (98, 206, 78, 255),
        "B": (108, 60, 22, 255),
        "K": (58, 22, 6, 255),
        "O": (255, 134, 18, 255),
        "o": (255, 184, 52, 255),
        "d": (214, 82, 10, 255),
        "W": (255, 248, 210, 255),
    }
    orange_0 = [
        "......BB......",
        ".....gGG......",
        "....KKKKKK....",
        "..KKooOOooKK..",
        ".KooWWoOOOOdK.",
        ".KoOWoOOOOOdK.",
        "KooOOOOOOOOddK",
        "KOOOOOOOOOOddK",
        "KOOOOOOOdddOdK",
        ".KOOOOOddddoK.",
        ".KOOddddddoK..",
        "..KKddddddKK..",
        "....KKKKKK....",
        "..............",
    ]
    orange_1 = [
        "......BB......",
        ".....gGgg.....",
        "....KKKKKK....",
        "..KKooOWooKK..",
        ".KooooWWOOOdK.",
        ".KoOOOOOOOOdK.",
        "KooOOOOOOOWddK",
        "KOOOOOOOOOOddK",
        "KOOOOOOOdddOdK",
        ".KOOOOOddddoK.",
        ".KOOddddddoK..",
        "..KKddddddKK..",
        "....KKKKKK....",
        "..............",
    ]
    draw_grid(orange_0, p_orange, os.path.join(SPRITES, "orange_coin_0.png"))
    draw_grid(orange_1, p_orange, os.path.join(SPRITES, "orange_coin_1.png"))

    # Dungeon spikes (16x16, metallic silver with red warning glint at tips)
    p_spike = {
        ".": None,
        "K": (32, 32, 42, 255),
        "D": (88, 96, 114, 255),
        "M": (162, 174, 196, 255),
        "W": (235, 242, 252, 255),
        "R": (220, 62, 68, 255),
    }
    spikes = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "..R....R....R...",
        "..K....K....K...",
        ".KWK..KWK..KWK..",
        ".KMK..KMK..KMK..",
        ".KMD..KMD..KMD..",
        "KWMK.KWMK.KWMK..",
        "KWMDKKWMDKKWMDK.",
        "KMDMKMDMKMDMKMDK",
        "DDDDDDDDDDDDDDDD",
        "KKKKKKKKKKKKKKKK",
    ]
    # Keep spikes exact 16 chars
    spikes = [r[:16].ljust(16, ".") for r in spikes]
    draw_grid(spikes, p_spike, os.path.join(SPRITES, "spikes.png"))

    # Spring pad (16x16)
    p_spring = {
        ".": None,
        "K": (36, 20, 20, 255),
        "R": (226, 54, 62, 255),
        "r": (255, 118, 108, 255),
        "Y": (246, 200, 66, 255),
        "S": (150, 160, 176, 255),
        "D": (88, 94, 110, 255),
    }
    spring_idle = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        ".KKKKKKKKKKKKKK.",
        "KrrrYYYYYYYYrrrK",
        "KRRRRRRRRRRRRRRK",
        ".KKKKKKKKKKKKKK.",
        "...KSSK..KSSK...",
        "...KDDK..KDDK...",
        "..KSSK....KSSK..",
        ".KKKKKKKKKKKKKK.",
        "KDDDDDDDDDDDDDDK",
        "KKKKKKKKKKKKKKKK",
    ]
    spring_bounce = [
        ".KKKKKKKKKKKKKK.",
        "KrrrYYYYYYYYrrrK",
        "KRRRRRRRRRRRRRRK",
        ".KKKKKKKKKKKKKK.",
        "...KSSK..KSSK...",
        "....KDDKKDDK....",
        "...KSSK..KSSK...",
        "....KDDKKDDK....",
        "...KSSK..KSSK...",
        "....KDDKKDDK....",
        "...KSSK..KSSK...",
        "...KDDK..KDDK...",
        "..KSSK....KSSK..",
        ".KKKKKKKKKKKKKK.",
        "KDDDDDDDDDDDDDDK",
        "KKKKKKKKKKKKKKKK",
    ]
    draw_grid(spring_idle, p_spring, os.path.join(SPRITES, "spring_idle.png"))
    draw_grid(spring_bounce, p_spring, os.path.join(SPRITES, "spring_bounce.png"))

    # Checkpoint brazier torch (16x24)
    p_cp = {
        ".": None,
        "K": (28, 24, 30, 255),
        "S": (118, 122, 134, 255),
        "s": (176, 180, 192, 255),
        "B": (118, 72, 34, 255),
        "F": (255, 118, 24, 255),
        "f": (255, 206, 56, 255),
        "W": (255, 250, 212, 255),
    }
    cp_off = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "....KKKKKKKK....",
        "...KSSssssSSK...",
        "...KSSBBBBSSK...",
        "....KKSSSSKK....",
        ".....KSSsSK.....",
        "......KSSK......",
        "......KSSK......",
        "......KSSK......",
        ".....KSSsSK.....",
        "....KSSssSSK....",
        "...KSSSSSSSSK...",
        "..KKKKKKKKKKKK..",
    ]
    cp_on_0 = [
        "................",
        "................",
        "................",
        ".......FF.......",
        "......FffF......",
        ".....FFfWFF.....",
        "....FFfWWfFF....",
        "....FFfWWfFF....",
        "....FFffffFF....",
        ".....FFffFF.....",
        "......FFFF......",
        ".....FFFFFF.....",
        "....KKKKKKKK....",
        "...KSSssssSSK...",
        "...KSSBBBBSSK...",
        "....KKSSSSKK....",
        ".....KSSsSK.....",
        "......KSSK......",
        "......KSSK......",
        "......KSSK......",
        ".....KSSsSK.....",
        "....KSSssSSK....",
        "...KSSSSSSSSK...",
        "..KKKKKKKKKKKK..",
    ]
    cp_on_1 = [
        "................",
        "................",
        "........F.......",
        ".......FF.......",
        ".....FFffF......",
        "....FFfWWFF.....",
        "....FFfWWfFF....",
        ".....FfWWfFF....",
        "....FFffffFF....",
        ".....FFffFF.....",
        "......FFFF......",
        ".....FFFFFF.....",
        "....KKKKKKKK....",
        "...KSSssssSSK...",
        "...KSSBBBBSSK...",
        "....KKSSSSKK....",
        ".....KSSsSK.....",
        "......KSSK......",
        "......KSSK......",
        "......KSSK......",
        ".....KSSsSK.....",
        "....KSSssSSK....",
        "...KSSSSSSSSK...",
        "..KKKKKKKKKKKK..",
    ]
    draw_grid(cp_off, p_cp, os.path.join(SPRITES, "checkpoint_off.png"))
    draw_grid(cp_on_0, p_cp, os.path.join(SPRITES, "checkpoint_on_0.png"))
    draw_grid(cp_on_1, p_cp, os.path.join(SPRITES, "checkpoint_on_1.png"))

    # Golden Key (16x16)
    p_key = {
        ".": None,
        "K": (72, 42, 6, 255),
        "G": (244, 186, 36, 255),
        "Y": (255, 238, 128, 255),
        "D": (184, 118, 18, 255),
    }
    key = [
        "................",
        "....KKKKKK......",
        "...KYYYYGGK.....",
        "..KYYKKKKGGK....",
        "..KYK....KDK....",
        "..KYK....KDK....",
        "..KGGKKKKGDK....",
        "...KGGGGDDK.....",
        "....KKGGKK......",
        ".....KGYK.......",
        ".....KGDK.......",
        ".....KGGKKK.....",
        ".....KGDGGK.....",
        ".....KGGKKK.....",
        ".....KGDGGK.....",
        ".....KKKKKK.....",
    ]
    draw_grid(key, p_key, os.path.join(SPRITES, "key_gold.png"))

    # Locked Gate (16x32)
    p_gate = {
        ".": None,
        "K": (22, 22, 28, 255),
        "S": (106, 112, 128, 255),
        "s": (162, 168, 186, 255),
        "G": (244, 186, 36, 255),
        "Y": (255, 238, 128, 255),
        "D": (168, 108, 18, 255),
    }
    gate = []
    for y in range(32):
        if y in (0, 1, 30, 31):
            gate.append("KKKSSssSSssSSKKK")
        elif y == 11:
            gate.append("KKKSSKKKKKKSSKKK")
        elif y == 12:
            gate.append("KKKSSKGGGGKSSKKK")
        elif y == 13:
            gate.append("KKKSSKGKKGKSSKKK")
        elif y == 14:
            gate.append("KKKSSKGKKGKSSKKK")
        elif y == 15:
            gate.append("KKKSSKYYYYKSSKKK")
        elif y == 16:
            gate.append("KKKSSKGGGGKSSKKK")
        elif y == 17:
            gate.append("KKKSSKGKKGKSSKKK")
        elif y == 18:
            gate.append("KKKSSKGKKGKSSKKK")
        elif y == 19:
            gate.append("KKKSSKDDDDKSSKKK")
        elif y == 20:
            gate.append("KKKSSKKKKKKSSKKK")
        elif y % 8 == 0:
            gate.append("KssSSssSSssSSssK")
        else:
            gate.append("KS.KS..KS..KS.SK")
    draw_grid(gate, p_gate, os.path.join(SPRITES, "locked_gate.png"))

    # Moving Platform (48x12 wood & iron bridge)
    p_plat = {
        ".": None,
        "K": (32, 22, 16, 255),
        "B": (122, 74, 38, 255),
        "b": (166, 108, 56, 255),
        "d": (84, 48, 24, 255),
        "S": (146, 158, 178, 255),
        "G": (244, 198, 72, 255),
    }
    plat = [
        "KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK",
        "KSSbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbSSK",
        "KSGBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBGKS",
        "KSSbbbbbKbbbbbbbKbbbbbbbKbbbbbbbKbbbbbbbKbbbbSSK",
        "KddBBBBBKBBBBBBBKBBBBBBBKBBBBBBBKBBBBBBBKBBBBddK",
        "KddddddddddddddddddddddddddddddddddddddddddddddK",
        "KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK",
        "..KSSK....................................KSSK..",
        "..KDDK....................................KDDK..",
        "................................................",
        "................................................",
        "................................................",
    ]
    p_plat["D"] = (84, 90, 108, 255)
    plat = [r[:48].ljust(48, ".") for r in plat]
    draw_grid(plat, p_plat, os.path.join(SPRITES, "moving_platform.png"))

    # Crumbling Stone Block (16x16)
    p_cr = {
        "K": (28, 26, 32, 255),
        "S": (118, 114, 108, 255),
        "s": (160, 154, 144, 255),
        "D": (76, 72, 68, 255),
        "M": (92, 148, 78, 255),
        "C": (18, 12, 12, 255),
        "O": (235, 168, 86, 255),
    }
    cr0 = [
        "KKKKKKKKKKKKKKKK",
        "KMsMsssMMsssssSK",
        "KSSssssSSssSSssK",
        "KSSSSKSSSSSSKSSK",
        "KSSDDKSSDDSSKDSK",
        "KKKKKKKDDKKKKKKK",
        "KssSSssKssssSSsK",
        "KSSDDSSKSSDDSSDK",
        "KSSSDSSKSSSSSDDK",
        "KKKKKKKKKKKKKKKK",
        "KSSssssKssssSSsK",
        "KSSDDSSKSSDSKDSK",
        "KSSSDSSKSSDDKDSK",
        "KDDDDDDKDDDDKDDK",
        "KDDDDDDKDDDDDDDK",
        "KKKKKKKKKKKKKKKK",
    ]
    cr1 = [
        "KKKKKKKKKKKKKKKK",
        "KOsCsssCCsssssOK",
        "KSSCsssSCssSCssK",
        "KSSSCKCSCCSSKCSK",
        "KSSDCKCSCCDSKCSK",
        "KKKKCKKCCKKCKKKK",
        "KssSCssCssssCSsK",
        "KSSDCSSCSSDCCSDK",
        "KSSCCSSCSSCCCDDK",
        "KKCKKKKKCCKKKKCK",
        "KSCssssCssssCSsK",
        "KSCODSSCOSOSCOSK",
        "KSSCDSSCSSCCKCSK",
        "KDDCDDDCDDDDKCDK",
        "KDDDDDCCDDDDDDDK",
        "KKKKKKKKKKKKKKKK",
    ]
    draw_grid(cr0, p_cr, os.path.join(SPRITES, "crumble_block.png"))
    draw_grid(cr1, p_cr, os.path.join(SPRITES, "crumble_cracked.png"))

    # Dungeon Bat (20x14)
    p_bat = {
        ".": None,
        "K": (20, 14, 28, 255),
        "P": (88, 52, 118, 255),
        "p": (134, 86, 172, 255),
        "R": (255, 62, 74, 255),
        "W": (255, 240, 240, 255),
    }
    bat_0 = [
        ".KK..............KK.",
        "KppK...K....K...KppK",
        "KPPpK..KPKKPK..KpPPK",
        "KPPPPKKPPPPPPKKPPPPK",
        ".KPPPKPPWRRWPPKPPPK.",
        "..KPPKPPPPPPPPKPPK..",
        "...KK.KPWKKWPK.KK...",
        ".......KPPPPK.......",
        "........KKKK........",
        "....................",
        "....................",
        "....................",
        "....................",
        "....................",
    ]
    bat_1 = [
        "....................",
        "....................",
        ".......K....K.......",
        ".......KPKKPK.......",
        "..KKKKKPPPPPPKKKKK..",
        ".KppppKPPWRRWKppppK.",
        "KPPPPPKPPPPPPKPPPPPK",
        "KPPKKPKPWKKWPKPKKPPK",
        "KP..KK.KPPPPK.KK..PK",
        "K.......KKKK.......K",
        "....................",
        "....................",
        "....................",
        "....................",
    ]
    draw_grid(bat_0, p_bat, os.path.join(SPRITES, "bat_0.png"))
    draw_grid(bat_1, p_bat, os.path.join(SPRITES, "bat_1.png"))

    # Hearts (12x12)
    p_heart = {
        ".": None,
        "K": (48, 12, 20, 255),
        "R": (236, 44, 62, 255),
        "r": (255, 112, 124, 255),
        "W": (255, 224, 228, 255),
        "D": (76, 62, 70, 255),
        "d": (46, 38, 44, 255),
    }
    heart_full = [
        "..KKK..KKK..",
        ".KrWRKKRRRK.",
        "KrWRRRRRRRRK",
        "KRRRRRRRRRRK",
        "KRRRRRRRRRRK",
        ".KRRRRRRRRK.",
        "..KRRRRRRK..",
        "...KRRRRK...",
        "....KRRK....",
        ".....KK.....",
        "............",
        "............",
    ]
    heart_empty = [
        "..KKK..KKK..",
        ".KDDDKDDDK..",
        "KDDdDDDDDDDK",
        "KDddddddddDK",
        "KDddddddddDK",
        ".KDddddddDK.",
        "..KDddddDK..",
        "...KDddDK...",
        "....KddK....",
        ".....KK.....",
        "............",
        "............",
    ]
    heart_empty = [r[:12].ljust(12, ".") for r in heart_empty]
    draw_grid(heart_full, p_heart, os.path.join(SPRITES, "heart_full.png"))
    draw_grid(heart_empty, p_heart, os.path.join(SPRITES, "heart_empty.png"))

    # Stars (14x14)
    p_star = {
        ".": None,
        "K": (72, 46, 10, 255),
        "G": (246, 194, 42, 255),
        "Y": (255, 240, 146, 255),
        "D": (82, 78, 92, 255),
        "d": (50, 48, 58, 255),
    }
    star_full = [
        "......KK......",
        ".....KYYK.....",
        ".....KYGK.....",
        ".KKKKYYGGKKKK.",
        "KYYYYGGGGGGGGK",
        ".KYYGGGGGGGGK.",
        "..KGGGGGGGGK..",
        "...KGGGGGGK...",
        "..KGGKKKKGGK..",
        "..KGK....KGK..",
        ".KGK......KGK.",
        ".KK........KK.",
        "..............",
        "..............",
    ]
    star_empty = [
        "......KK......",
        ".....KDDK.....",
        ".....KDdK.....",
        ".KKKKDDddKKKK.",
        "KDDDDddddddddK",
        ".KDDddddddddK.",
        "..KddddddddK..",
        "...KddddddK...",
        "..KddKKKKddK..",
        "..KdK....KdK..",
        ".KdK......KdK.",
        ".KK........KK.",
        "..............",
        "..............",
    ]
    draw_grid(star_full, p_star, os.path.join(SPRITES, "star_full.png"))
    draw_grid(star_empty, p_star, os.path.join(SPRITES, "star_empty.png"))

    # Golden radial glow halo (64x64)
    gw, gh = 64, 64
    glow = bytearray(gw * gh * 4)
    for y in range(gh):
        for x in range(gw):
            d = math.hypot(x - 31.5, y - 31.5) / 31.5
            if d < 1.0:
                a = int(170 * (1.0 - d) ** 2.2)
                i = (y * gw + x) * 4
                glow[i:i + 4] = bytes((255, 224, 96, a))
    write_rgba_png(os.path.join(SPRITES, "portal_glow.png"), gw, gh, glow)

    # Power-up: Shield (16x16 cyan-gold energy shield)
    p_sh = {
        ".": None,
        "K": (16, 36, 58, 255),
        "C": (48, 206, 255, 255),
        "c": (152, 240, 255, 255),
        "D": (24, 128, 204, 255),
        "W": (245, 255, 255, 255),
        "G": (248, 202, 58, 255),
    }
    shield = [
        "......KKKK......",
        "...KKKGGGGKKK...",
        "..KGGcCCCCcGGK..",
        ".KGcWWCCCCCCCGG.",
        ".KGCWCCCCCCCDDK.",
        ".KGCcCCCCCCDDDK.",
        ".KGCCCCCCCCDDDK.",
        ".KGCCCCCCCCDDDK.",
        "..KGCCCCCCDDDK..",
        "..KGCCCCCDDDK...",
        "...KGCCCDDDK....",
        "....KGCDDDK.....",
        ".....KGDDK......",
        "......KGGK......",
        ".......KK.......",
        "................",
    ]
    draw_grid(shield, p_sh, os.path.join(SPRITES, "power_shield.png"))

    # Power-up: Speed Boots (16x16 winged turbo boot)
    p_sp = {
        ".": None,
        "K": (42, 16, 12, 255),
        "R": (236, 54, 48, 255),
        "r": (255, 118, 92, 255),
        "Y": (255, 214, 62, 255),
        "W": (255, 250, 232, 255),
        "S": (200, 216, 242, 255),
    }
    speed_boot = [
        "................",
        "....KKKKKK......",
        "...KrrrrrRK..KK.",
        "..KKRRRRRRKKKWWK",
        ".KWWKRRRRRRKSSWK",
        "KWWWSKRRRRRRKKK.",
        ".KKSSKRRRRRRRKK.",
        "...KKKRRRYYYYRRK",
        ".....KRRYYYYYRRK",
        "....KRRRRRYYYYKK",
        "...KRRRRRRRRRRRK",
        "...KYYYYYYYYYYYK",
        "...KWWWWWWWWWWWK",
        "....KKKKKKKKKKK.",
        "................",
        "................",
    ]
    draw_grid(speed_boot, p_sp, os.path.join(SPRITES, "power_speed.png"))

    # Power-up: Magnet (16x16 horseshoe magnet)
    p_mg = {
        ".": None,
        "K": (28, 16, 24, 255),
        "R": (230, 44, 66, 255),
        "r": (255, 112, 126, 255),
        "S": (196, 206, 224, 255),
        "W": (250, 252, 255, 255),
        "Y": (255, 226, 92, 255),
    }
    magnet = [
        "................",
        "..KKKK....KKKK..",
        ".KWWSSK..KSSWWK.",
        ".KSSWWK..KWWSSK.",
        ".KRRRRK..KRRRRK.",
        ".KrRRRK..KRRRrK.",
        ".KRRRRK..KRRRRK.",
        ".KRRRRK..KRRRRK.",
        ".KrRRRKKKKRRRrK.",
        "..KRRRRRRRRRRK..",
        "..KRRRRRRRRRRK..",
        "...KrrRRRRrrK...",
        "....KKKKKKKK....",
        ".....Y....Y.....",
        "................",
        "................",
    ]
    draw_grid(magnet, p_mg, os.path.join(SPRITES, "power_magnet.png"))

    # Power-up: Wing Feather (16x16 triple-jump feather)
    p_fe = {
        ".": None,
        "K": (20, 42, 72, 255),
        "C": (98, 212, 255, 255),
        "B": (42, 144, 236, 255),
        "W": (250, 255, 255, 255),
        "Y": (255, 236, 120, 255),
    }
    feather = [
        "..........KKKK..",
        "........KKWWWWK.",
        ".......KWWCCCWK.",
        "......KWWCCBBWK.",
        ".....KWCCCBWKK..",
        "....KWCCBWBBK...",
        "...KWCBBWBBK....",
        "..KWCBBWCCK.....",
        "..KCBWWBCK......",
        ".KCBWBBKK.......",
        ".KWWBKK.........",
        ".KWKK...........",
        "KYK.............",
        "KK..............",
        "................",
        "................",
    ]
    draw_grid(feather, p_fe, os.path.join(SPRITES, "power_feather.png"))

    # Power-up: 1-UP Golden Egg (16x16 extra continue life!)
    p_1up = {
        ".": None,
        "K": (58, 34, 6, 255),
        "G": (244, 190, 34, 255),
        "Y": (255, 238, 124, 255),
        "D": (190, 122, 18, 255),
        "W": (255, 252, 224, 255),
        "E": (52, 196, 84, 255),
    }
    oneup = [
        "......KKKK......",
        "....KKYYYYKK....",
        "...KYWWYYYYGK...",
        "..KYWYYYYGGGDK..",
        "..KYYYYGGEGGDK..",
        ".KYYYYGEEEGGGDK.",
        ".KYYGGEEEEGGDDK.",
        ".KGGGGGEGGGGGDK.",
        ".KGGGGGEGGGGDDK.",
        ".KGGGGGEGGGGDDK.",
        "..KGGDDDDDDDDK..",
        "..KDDDDDDDDDDK..",
        "...KKDDDDDDKK...",
        ".....KKKKKK.....",
        "................",
        "................",
    ]
    draw_grid(oneup, p_1up, os.path.join(SPRITES, "power_1up.png"))

    # Tiny Golden Crown (14x10) for True Ending 100% hero!
    p_cr = {
        ".": None,
        "K": (58, 36, 6, 255),
        "G": (244, 186, 30, 255),
        "Y": (255, 240, 128, 255),
        "R": (236, 52, 72, 255),
        "C": (88, 224, 255, 255),
    }
    crown = [
        "......KK......",
        ".KK..KYYK..KK.",
        "KYYKKYGGYKKYYK",
        "KGGYYGGGGYYGGK",
        "KGGGYRGGCYGGGK",
        "KGGGGGGGGGGGGK",
        ".KYYGGGGGGYYK.",
        ".KGGGGGGGGGGK.",
        "..KKKKKKKKKK..",
        "..............",
    ]
    draw_grid(crown, p_cr, os.path.join(SPRITES, "hero_crown.png"))

    # Blossoming Golden Orange Tree (32x36) for Good & True Ending cutscenes!
    p_tr = {
        ".": None,
        "K": (20, 34, 18, 255),
        "g": (34, 118, 42, 255),
        "G": (56, 168, 56, 255),
        "L": (118, 218, 86, 255),
        "b": (108, 66, 34, 255),
        "B": (148, 94, 48, 255),
        "d": (72, 42, 22, 255),
        "O": (255, 152, 20, 255),
        "Y": (255, 224, 92, 255),
    }
    tree_grid = [
        "...........KKKKKKKKKK...........",
        ".........KKLLLLLLLLLLKK.........",
        ".......KKLLGGGGGGLLGGLLKK.......",
        "......KLGGGGGGOYGGGGGGLGLK......",
        ".....KLGGGLGGGOOGGGLGGGGLGK.....",
        "....KLGGOYGGGGGGGGGGGOYGGLGK....",
        "...KLGGGOOGGGLGGLGGGGGOOGGGLK...",
        "..KLGGGGGGGGGLGGLGGGGGGGGGGLGK..",
        "..KGGGLGGGGGGGGGGOYGGGLGGGGGGK..",
        ".KLGGGGGOYGGGGGGGOOGGGGGOYGGGLK.",
        ".KGGGGGOOGGLGGGGGGGGGGGOOGGGGGK.",
        ".KggggGGGGGGGGGGGLGGLGGGGGggggK.",
        "KgggGGGGGGGGGOYGGGGGGOYGGGGGgggK",
        "KggGGGGGLGGGGOOGGGGGGOOGGGGGgggK",
        "KggGGGGGGGGGGGGGGGGGGGGGGGGGgggK",
        "KggggggGGGGGGggGGGGGggGGGGgggggK",
        ".KgggggGOYgggGGgggggGGgGOYggggK.",
        ".KgggggGOOgggggGGggggggGOOggggK.",
        "..KggggggggggggggggggggggggggK..",
        "...KKggggggdBBBBBBBBdggggggKK...",
        ".....KKKKKKdBBbBBbBBdKKKKKK.....",
        "...........KBbBBBBbBK...........",
        "...........KdbBBBBbdK...........",
        "...........KdbBBBBbdK...........",
        "...........KdbBbbBbdK...........",
        "...........KdBBBBBBdK...........",
        "...........KdBBbBBBdK...........",
        "...........KdBBBBBBdK...........",
        "...........KdBBbbBBdK...........",
        "..........KdBBbBBBBbKd..........",
        ".........KddBBBBBBBBddK.........",
        "........KddBBbBBBBbBBddK........",
        ".......KdddBBdBBBBdBBdddK.......",
        "......KKKKKKKKKKKKKKKKKKKK......",
        "................................",
        "................................",
    ]
    draw_grid(tree_grid, p_tr, os.path.join(SPRITES, "orange_tree.png"))


# --- Synthesized Retro Chiptune Audio ---
SR = 22050


def save_wav(path, samples):
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        clamped = [max(-32767, min(32767, int(s * 32767))) for s in samples]
        wf.writeframes(struct.pack("<" + "h" * len(clamped), *clamped))


def osc(wave_type, phase):
    p = phase % 1.0
    if wave_type == "square":
        return 1.0 if p < 0.5 else -1.0
    if wave_type == "pulse25":
        return 1.0 if p < 0.25 else -1.0
    if wave_type == "tri":
        return 4.0 * p - 1.0 if p < 0.5 else 3.0 - 4.0 * p
    if wave_type == "saw":
        return 2.0 * p - 1.0
    if wave_type == "noise":
        return random.uniform(-1.0, 1.0)
    return math.sin(2.0 * math.pi * p)


def synth_sweep(f0, f1, dur, wtype="square", vol=0.25, decay=True):
    n = int(SR * dur)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / n
        freq = f0 + (f1 - f0) * t
        ph += freq / SR
        env = (1.0 - t) if decay else 1.0
        env = env ** 0.7 if decay else env
        out.append(osc(wtype, ph) * vol * env)
    return out


def synth_notes(notes, wtype="square", vol=0.22):
    out = []
    for freq, dur in notes:
        n = int(SR * dur)
        ph = 0.0
        for i in range(n):
            t = i / max(1, n)
            env = min(1.0, t * 20.0) * (1.0 - t * 0.75)
            ph += freq / SR
            s = osc(wtype, ph) if freq > 0 else 0.0
            out.append(s * vol * env)
    return out


def note_freq(midi):
    return 440.0 * (2.0 ** ((midi - 69) / 12.0))


def build_audio():
    random.seed(42)
    save_wav(os.path.join(AUDIO, "jump.wav"), synth_sweep(220, 560, 0.14, "pulse25", 0.22))
    save_wav(os.path.join(AUDIO, "double_jump.wav"), synth_sweep(380, 880, 0.14, "square", 0.20))
    save_wav(os.path.join(AUDIO, "coin.wav"), synth_notes([(988, 0.055), (1319, 0.12)], "square", 0.18))
    save_wav(os.path.join(AUDIO, "stomp.wav"), synth_sweep(260, 75, 0.13, "saw", 0.26) + synth_sweep(180, 320, 0.06, "pulse25", 0.15))
    save_wav(os.path.join(AUDIO, "hurt.wav"), synth_sweep(280, 70, 0.22, "noise", 0.24))
    save_wav(os.path.join(AUDIO, "spring.wav"), synth_sweep(190, 820, 0.24, "tri", 0.30))
    save_wav(os.path.join(AUDIO, "checkpoint.wav"), synth_notes([(523, 0.08), (659, 0.08), (784, 0.08), (1047, 0.20)], "pulse25", 0.20))
    save_wav(os.path.join(AUDIO, "key.wav"), synth_notes([(784, 0.07), (988, 0.07), (1175, 0.07), (1568, 0.18)], "square", 0.20))
    save_wav(os.path.join(AUDIO, "unlock.wav"), synth_notes([(392, 0.08), (523, 0.08), (659, 0.14), (784, 0.22)], "tri", 0.26))
    save_wav(os.path.join(AUDIO, "crumble.wav"), synth_sweep(140, 50, 0.20, "noise", 0.22))
    save_wav(os.path.join(AUDIO, "click.wav"), synth_sweep(640, 860, 0.04, "pulse25", 0.14))
    save_wav(os.path.join(AUDIO, "boss_hit.wav"), synth_sweep(200, 60, 0.18, "saw", 0.28))
    save_wav(os.path.join(AUDIO, "boss_defeat.wav"), synth_notes([
        (523, 0.09), (659, 0.09), (784, 0.09), (1047, 0.14),
        (988, 0.09), (1047, 0.12), (1319, 0.35),
    ], "square", 0.22))
    save_wav(os.path.join(AUDIO, "level_clear.wav"), synth_notes([
        (523, 0.10), (659, 0.10), (784, 0.10), (1047, 0.16),
        (784, 0.08), (1047, 0.30),
    ], "pulse25", 0.22))
    save_wav(os.path.join(AUDIO, "game_over.wav"), synth_notes([
        (392, 0.18), (349, 0.18), (330, 0.20), (262, 0.42),
    ], "saw", 0.18))
    save_wav(os.path.join(AUDIO, "victory.wav"), synth_notes([
        (523, 0.10), (659, 0.10), (784, 0.10), (1047, 0.18),
        (880, 0.10), (1047, 0.10), (1175, 0.10), (1568, 0.45),
    ], "pulse25", 0.22))
    # New SFX for power-ups, deaths, continue timer, lamp
    save_wav(os.path.join(AUDIO, "powerup.wav"), synth_notes([
        (523, 0.055), (659, 0.055), (784, 0.055), (1047, 0.055), (1319, 0.16)
    ], "pulse25", 0.22))
    save_wav(os.path.join(AUDIO, "shield_break.wav"), synth_sweep(780, 140, 0.22, "saw", 0.22))
    save_wav(os.path.join(AUDIO, "one_up.wav"), synth_notes([
        (659, 0.07), (784, 0.07), (1319, 0.07), (1047, 0.07), (1175, 0.07), (1568, 0.24)
    ], "square", 0.22))
    save_wav(os.path.join(AUDIO, "tick.wav"), synth_sweep(980, 420, 0.045, "pulse25", 0.16))
    save_wav(os.path.join(AUDIO, "lamp_off.wav"), synth_sweep(340, 58, 0.35, "saw", 0.24))
    save_wav(os.path.join(AUDIO, "continue_yes.wav"), synth_notes([
        (440, 0.07), (554, 0.07), (659, 0.07), (880, 0.22)
    ], "pulse25", 0.24))
    save_wav(os.path.join(AUDIO, "death_fall.wav"), synth_sweep(720, 95, 0.65, "tri", 0.26))
    save_wav(os.path.join(AUDIO, "death_spikes.wav"), synth_sweep(420, 62, 0.28, "noise", 0.28) + synth_sweep(220, 70, 0.22, "saw", 0.22))
    save_wav(os.path.join(AUDIO, "death_enemy.wav"), synth_sweep(500, 110, 0.18, "square", 0.25) + synth_sweep(190, 55, 0.32, "saw", 0.24))
    save_wav(os.path.join(AUDIO, "life_lost.wav"), synth_notes([(440, 0.10), (392, 0.10), (330, 0.18)], "tri", 0.24))
    # Story / Cutscene SFX
    save_wav(os.path.join(AUDIO, "text_blip.wav"), synth_sweep(780, 920, 0.025, "square", 0.11))
    save_wav(os.path.join(AUDIO, "lightning.wav"), synth_sweep(1200, 48, 0.48, "noise", 0.28) + synth_sweep(180, 42, 0.30, "noise", 0.18))
    save_wav(os.path.join(AUDIO, "boss_laugh.wav"), synth_notes([
        (220, 0.10), (165, 0.10), (0, 0.06),
        (208, 0.10), (156, 0.10), (0, 0.06),
        (196, 0.11), (147, 0.14), (0, 0.06),
        (185, 0.12), (110, 0.28),
    ], "saw", 0.22))
    save_wav(os.path.join(AUDIO, "intro_sting.wav"), synth_notes([
        (392, 0.08), (523, 0.08), (659, 0.08), (784, 0.16),
        (0, 0.04), (659, 0.08), (1047, 0.38),
    ], "pulse25", 0.24))
    # Secret Sonic.exe Boss SFX
    save_wav(os.path.join(AUDIO, "exe_teleport.wav"), synth_sweep(1480, 180, 0.14, "noise", 0.20) + synth_sweep(220, 960, 0.10, "square", 0.18))
    save_wav(os.path.join(AUDIO, "exe_deflect.wav"), synth_sweep(880, 310, 0.10, "saw", 0.22) + synth_sweep(1320, 1180, 0.08, "pulse25", 0.16))
    save_wav(os.path.join(AUDIO, "exe_hit.wav"), synth_sweep(420, 75, 0.24, "saw", 0.28) + synth_sweep(1120, 240, 0.16, "noise", 0.22))

    def render_bgm(mel_arr, bass_arr, arp_arr, step_dur, mel_w="pulse25", bass_w="tri", arp_vol=0.025, hat_vol=0.022, kick_steps=None):
        total = int(SR * step_dur * len(mel_arr))
        buf = [0.0] * total
        for idx in range(len(mel_arr)):
            start = int(idx * step_dur * SR)
            length = int(step_dur * SR)
            mf = note_freq(mel_arr[idx]) if mel_arr[idx] else 0
            bf = note_freq(bass_arr[idx]) if bass_arr[idx] else 0
            af = note_freq(arp_arr[idx]) if arp_arr[idx] else 0
            is_kick = kick_steps and (idx % 8 in kick_steps)
            for j in range(length):
                t = j / length
                pos = start + j
                if pos >= total:
                    break
                val = 0.0
                if mf > 0:
                    val += osc(mel_w, (j / SR) * mf) * 0.095 * (1.0 - 0.35 * t)
                if bf > 0:
                    val += osc(bass_w, (j / SR) * bf) * 0.13 * (1.0 - 0.25 * t)
                if af > 0:
                    val += osc("square", (j / SR) * af) * arp_vol * (1.0 - 0.65 * t)
                if hat_vol > 0 and idx % 2 == 1 and j < length * 0.18:
                    val += random.uniform(-1, 1) * hat_vol * (1.0 - j / (length * 0.18))
                if is_kick and j < length * 0.35:
                    kt = j / (length * 0.35)
                    kf = 135.0 * (1.0 - kt * 0.72)
                    val += math.sin(2.0 * math.pi * kf * (j / SR)) * 0.16 * (1.0 - kt)
                buf[pos] = val
        return buf

    # Menu theme (warm calm nostalgic C major, 108 BPM)
    mstep = (60.0 / 108.0) / 2.0
    m_mel = [
        72, 0, 76, 0, 79, 0, 76, 0,   74, 0, 77, 0, 72, 0, 0, 0,
        69, 0, 72, 0, 76, 0, 72, 0,   71, 0, 74, 0, 79, 0, 0, 0,
    ]
    m_bas = [
        48, 0, 55, 0, 48, 0, 55, 0,   50, 0, 57, 0, 48, 0, 55, 0,
        45, 0, 52, 0, 45, 0, 52, 0,   43, 0, 50, 0, 43, 0, 50, 0,
    ]
    m_arp = [60, 64, 67, 64] * 8
    save_wav(os.path.join(AUDIO, "bgm_menu.wav"), render_bgm(m_mel, m_bas, m_arp, mstep, mel_w="tri", bass_w="tri", arp_vol=0.022, hat_vol=0.0))

    # Level 1 — Jungle Ruins (sunny bouncy C major adventure, 138 BPM)
    step1 = (60.0 / 138.0) / 2.0
    mel1 = [
        72, 0, 76, 79, 84, 0, 79, 76,   74, 0, 77, 81, 79, 0, 76, 0,
        72, 0, 76, 79, 83, 0, 79, 74,   76, 74, 72, 0, 71, 72, 74, 0,
        76, 0, 79, 84, 81, 0, 79, 76,   77, 0, 81, 84, 83, 0, 79, 0,
        84, 0, 83, 79, 81, 0, 76, 79,   74, 72, 74, 76, 72, 0, 0, 0,
    ]
    bas1 = [
        48, 0, 48, 55, 48, 0, 52, 0,    45, 0, 45, 52, 43, 0, 50, 0,
        48, 0, 48, 55, 47, 0, 55, 0,    45, 0, 45, 52, 43, 0, 50, 55,
        48, 0, 55, 48, 53, 0, 60, 53,   50, 0, 57, 50, 55, 0, 62, 55,
        48, 0, 55, 52, 45, 0, 52, 48,   50, 0, 55, 0,  48, 0, 55, 0,
    ]
    arp1 = [
        60, 64, 67, 64, 60, 64, 67, 64, 57, 60, 64, 60, 55, 59, 62, 59,
        60, 64, 67, 64, 55, 59, 62, 59, 57, 60, 64, 60, 55, 59, 62, 59,
        60, 64, 67, 64, 53, 57, 60, 57, 50, 53, 57, 53, 55, 59, 62, 59,
        60, 64, 67, 64, 57, 60, 64, 60, 55, 59, 62, 55, 60, 64, 67, 64,
    ]
    l1_buf = render_bgm(mel1, bas1, arp1, step1, kick_steps=(0, 4))
    save_wav(os.path.join(AUDIO, "bgm_level1.wav"), l1_buf)
    save_wav(os.path.join(AUDIO, "bgm_main.wav"), l1_buf)

    # Level 2 — Forgotten Sewers (cool subterranean D minor mystery groove, 118 BPM)
    step2 = (60.0 / 118.0) / 2.0
    mel2 = [
        62, 0, 65, 69, 67, 0, 65, 64,   62, 0, 0, 69, 70, 0, 69, 0,
        65, 0, 67, 69, 72, 0, 70, 69,   67, 0, 64, 62, 64, 0, 0, 0,
        62, 0, 69, 67, 65, 0, 62, 60,   62, 0, 65, 67, 69, 0, 65, 0,
        70, 0, 69, 67, 65, 0, 64, 62,   60, 62, 64, 62, 0, 0, 0, 0,
    ]
    bas2 = [
        38, 38, 45, 0, 38, 38, 43, 0,   38, 38, 45, 0, 41, 41, 48, 0,
        41, 41, 48, 0, 43, 43, 50, 0,   45, 45, 52, 0, 45, 45, 40, 0,
        38, 38, 45, 0, 38, 38, 43, 0,   36, 36, 43, 0, 38, 38, 45, 0,
        46, 46, 53, 0, 43, 43, 50, 0,   45, 45, 40, 0, 38, 0, 45, 0,
    ]
    arp2 = [50, 53, 57, 53] * 16
    save_wav(os.path.join(AUDIO, "bgm_level2.wav"), render_bgm(mel2, bas2, arp2, step2, mel_w="square", bass_w="tri", arp_vol=0.018, hat_vol=0.015, kick_steps=(0, 3)))

    # Level 3 — Shadow Library (gothic baroque E harmonic minor harpsichord, 128 BPM)
    step3 = (60.0 / 128.0) / 2.0
    mel3 = [
        76, 75, 76, 79, 83, 0, 79, 76,  75, 0, 71, 75, 79, 0, 75, 0,
        72, 0, 76, 79, 81, 0, 79, 76,   74, 0, 78, 81, 79, 0, 75, 0,
        76, 79, 83, 88, 87, 0, 83, 79,  84, 0, 81, 79, 78, 0, 75, 0,
        76, 0, 79, 76, 74, 0, 72, 71,   75, 71, 76, 0, 0, 0, 0, 0,
    ]
    bas3 = [
        40, 0, 47, 0, 40, 0, 47, 0,     39, 0, 47, 0, 39, 0, 47, 0,
        48, 0, 48, 0, 45, 0, 45, 0,     43, 0, 47, 0, 47, 0, 42, 0,
        40, 0, 47, 0, 40, 0, 47, 0,     48, 0, 45, 0, 47, 0, 39, 0,
        40, 0, 43, 0, 45, 0, 48, 0,     47, 0, 40, 0, 47, 0, 40, 0,
    ]
    arp3 = [
        64, 67, 71, 67, 64, 67, 71, 67, 63, 66, 71, 66, 63, 66, 71, 66,
        60, 64, 67, 64, 60, 64, 69, 64, 62, 66, 69, 66, 63, 67, 71, 67,
    ] * 2
    save_wav(os.path.join(AUDIO, "bgm_level3.wav"), render_bgm(mel3, bas3, arp3, step3, mel_w="pulse25", bass_w="tri", arp_vol=0.036, hat_vol=0.012, kick_steps=(0, 6)))

    # Level 4 — Knight Citadel (heroic urgent F# minor march, 148 BPM)
    step4 = (60.0 / 148.0) / 2.0
    mel4 = [
        66, 0, 69, 73, 78, 0, 76, 73,   74, 0, 73, 71, 73, 0, 68, 0,
        66, 0, 69, 73, 81, 0, 78, 76,   74, 73, 71, 69, 68, 0, 73, 0,
        78, 0, 76, 74, 73, 0, 76, 78,   79, 0, 78, 76, 74, 0, 73, 0,
        71, 0, 73, 74, 76, 0, 73, 69,   68, 71, 73, 68, 66, 0, 0, 0,
    ]
    bas4 = [
        42, 42, 49, 42, 42, 42, 49, 42, 50, 50, 54, 50, 49, 49, 44, 44,
        42, 42, 49, 42, 45, 45, 52, 45, 47, 47, 50, 47, 49, 49, 44, 49,
        42, 42, 49, 42, 45, 45, 52, 45, 47, 47, 54, 47, 50, 50, 49, 49,
        47, 47, 54, 47, 49, 49, 44, 49, 49, 44, 49, 44, 42, 0, 49, 0,
    ]
    arp4 = [54, 57, 61, 57] * 16
    save_wav(os.path.join(AUDIO, "bgm_level4.wav"), render_bgm(mel4, bas4, arp4, step4, mel_w="saw", bass_w="square", arp_vol=0.022, hat_vol=0.026, kick_steps=(0, 4)))

    # Boss loop (blazing A minor battle theme, 158 BPM)
    bstep = (60.0 / 158.0) / 2.0
    bmel = [
        69, 0, 72, 71, 69, 0, 64, 0,   68, 0, 71, 76, 75, 0, 71, 0,
        69, 0, 72, 76, 81, 0, 79, 76,  77, 76, 74, 72, 71, 0, 76, 0,
    ]
    bbass = [
        45, 45, 52, 45, 45, 45, 52, 45, 40, 40, 47, 40, 40, 40, 47, 40,
        45, 45, 52, 45, 41, 41, 48, 41, 43, 43, 50, 43, 40, 47, 52, 40,
    ]
    barp = [
        57, 60, 64, 60, 57, 60, 64, 60, 56, 59, 64, 59, 56, 59, 64, 59,
        57, 60, 64, 60, 53, 57, 60, 57, 55, 59, 62, 59, 52, 56, 59, 64,
    ]
    save_wav(os.path.join(AUDIO, "bgm_boss.wav"), render_bgm(bmel, bbass, barp, bstep, mel_w="saw", bass_w="square", hat_vol=0.03, kick_steps=(0, 2, 4)))

    # Continue Screen — Lonely flickering spotlight under the lamp (A minor music box, 84 BPM)
    cstep = (60.0 / 84.0) / 2.0
    c_mel = [
        69, 0, 72, 0, 76, 0, 72, 0,   68, 0, 71, 0, 76, 0, 0, 0,
        65, 0, 69, 0, 72, 0, 69, 0,   64, 0, 68, 0, 71, 0, 0, 0,
    ]
    c_bas = [
        45, 0, 0, 0, 52, 0, 0, 0,     40, 0, 0, 0, 47, 0, 0, 0,
        41, 0, 0, 0, 48, 0, 0, 0,     40, 0, 0, 0, 44, 0, 0, 0,
    ]
    c_arp = [57, 0, 60, 0, 64, 0, 60, 0] * 4
    save_wav(os.path.join(AUDIO, "bgm_continue.wav"), render_bgm(c_mel, c_bas, c_arp, cstep, mel_w="sin", bass_w="tri", arp_vol=0.015, hat_vol=0.0))

    # Game Over Music — Dramatic somber slow minor retro theme (~9.5s looping gently!)
    gstep = 0.28
    g_mel = [
        69, 0, 67, 0, 65, 0, 64, 0,   62, 0, 64, 0, 65, 0, 64, 0,
        60, 0, 59, 0, 57, 0, 0, 0,    56, 0, 59, 0, 57, 0, 0, 0,
    ]
    g_bas = [
        45, 45, 43, 43, 41, 41, 40, 40, 38, 38, 40, 40, 41, 41, 40, 40,
        36, 36, 35, 35, 33, 33, 33, 33, 32, 32, 40, 40, 33, 33, 33, 0,
    ]
    g_arp = [57, 60, 64, 60, 55, 59, 62, 59] * 4
    save_wav(os.path.join(AUDIO, "bgm_gameover.wav"), render_bgm(g_mel, g_bas, g_arp, gstep, mel_w="tri", bass_w="saw", arp_vol=0.014, hat_vol=0.0))

    # Mega Man 2 style Opening Cutscene Music (brooding E minor build -> heroic rise, ~15s loop)
    istep = (60.0 / 124.0) / 2.0
    i_mel = [
        64, 0, 0, 0, 67, 0, 66, 0,   64, 0, 0, 0, 71, 0, 69, 0,
        67, 0, 0, 0, 71, 0, 69, 0,   66, 0, 67, 0, 71, 0, 0, 0,
        76, 0, 76, 79, 83, 0, 79, 76, 78, 0, 79, 81, 83, 0, 76, 0,
        84, 0, 83, 79, 81, 0, 79, 78, 76, 0, 74, 71, 76, 0, 0, 0,
    ]
    i_bas = [
        40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 43, 43, 42, 42,
        43, 43, 43, 43, 43, 43, 43, 43, 42, 42, 43, 43, 47, 47, 47, 47,
        40, 40, 47, 40, 40, 40, 47, 40, 42, 42, 49, 42, 47, 47, 52, 47,
        48, 48, 55, 48, 45, 45, 52, 45, 47, 47, 42, 47, 40, 0, 47, 0,
    ]
    i_arp = [52, 55, 59, 55] * 8 + [64, 67, 71, 67, 64, 67, 71, 67, 66, 69, 74, 69, 63, 66, 71, 66] * 2
    save_wav(os.path.join(AUDIO, "bgm_intro.wav"), render_bgm(i_mel, i_bas, i_arp, istep, mel_w="pulse25", bass_w="saw", arp_vol=0.026, hat_vol=0.020, kick_steps=(0, 4)))

    # Boss Defeat Cutscene — Ominous crimson dirge (D minor, 86 BPM)
    bfstep = (60.0 / 86.0) / 2.0
    bf_mel = [
        62, 0, 0, 65, 64, 0, 61, 0,  62, 0, 0, 57, 58, 0, 57, 0,
        55, 0, 58, 0, 57, 0, 52, 0,  50, 0, 53, 0, 52, 0, 0, 0,
    ]
    bf_bas = [
        38, 38, 38, 38, 37, 37, 37, 37, 38, 38, 38, 38, 34, 34, 33, 33,
        31, 31, 34, 34, 33, 33, 37, 37, 38, 38, 33, 33, 38, 0, 0, 0,
    ]
    bf_arp = [50, 53, 57, 53] * 8
    save_wav(os.path.join(AUDIO, "bgm_boss_fail.wav"), render_bgm(bf_mel, bf_bas, bf_arp, bfstep, mel_w="saw", bass_w="square", arp_vol=0.015, hat_vol=0.0, kick_steps=(0,)))

    # Good / Normal Ending — Warm golden sunset ballad (G major, 102 BPM)
    egstep = (60.0 / 102.0) / 2.0
    eg_mel = [
        71, 0, 74, 0, 79, 0, 78, 76,  74, 0, 71, 0, 72, 0, 0, 0,
        74, 0, 76, 0, 79, 0, 81, 0,   79, 0, 76, 0, 74, 0, 0, 0,
    ]
    eg_bas = [
        43, 0, 50, 0, 43, 0, 50, 0,   48, 0, 55, 0, 48, 0, 55, 0,
        45, 0, 52, 0, 50, 0, 57, 0,   43, 0, 50, 0, 43, 0, 50, 0,
    ]
    eg_arp = [55, 59, 62, 59] * 8
    save_wav(os.path.join(AUDIO, "bgm_ending_good.wav"), render_bgm(eg_mel, eg_bas, eg_arp, egstep, mel_w="tri", bass_w="tri", arp_vol=0.020, hat_vol=0.0))

    # True 100% Ending — Radiant sparkling festival anthem (C major, 134 BPM)
    etstep = (60.0 / 134.0) / 2.0
    et_mel = [
        72, 0, 76, 79, 84, 0, 83, 79,  81, 0, 84, 88, 86, 0, 84, 0,
        83, 0, 84, 86, 88, 0, 84, 79,  81, 0, 79, 76, 74, 0, 79, 0,
        84, 0, 88, 91, 88, 0, 84, 81,  86, 0, 84, 83, 84, 0, 0, 0,
    ]
    et_bas = [
        48, 0, 55, 48, 48, 0, 55, 48,  45, 0, 52, 45, 50, 0, 57, 50,
        43, 0, 50, 43, 48, 0, 55, 48,  53, 0, 60, 53, 55, 0, 62, 55,
        48, 0, 55, 48, 45, 0, 52, 45,  50, 0, 55, 50, 48, 0, 55, 0,
    ]
    et_arp = [60, 64, 67, 72, 67, 64] * 8
    save_wav(os.path.join(AUDIO, "bgm_ending_true.wav"), render_bgm(et_mel, et_bas, et_arp, etstep, mel_w="pulse25", bass_w="tri", arp_vol=0.032, hat_vol=0.018, kick_steps=(0, 4)))

    # Secret Sonic.exe Boss Battle (frantic dissonant D# minor Genesis-style, 164 BPM)
    estep = (60.0 / 164.0) / 2.0
    e_mel = [
        63, 0, 66, 70, 69, 0, 66, 63,   62, 0, 66, 70, 74, 0, 70, 66,
        75, 0, 74, 70, 69, 0, 66, 63,   70, 69, 66, 63, 62, 0, 70, 0,
        63, 66, 70, 75, 74, 0, 70, 69,  71, 0, 70, 66, 63, 0, 62, 0,
        69, 0, 70, 74, 75, 0, 74, 70,   66, 63, 62, 58, 63, 0, 0, 0,
    ]
    e_bas = [
        39, 39, 46, 39, 39, 39, 45, 39, 38, 38, 45, 38, 38, 38, 46, 38,
        39, 39, 46, 39, 42, 42, 49, 42, 40, 40, 47, 40, 38, 38, 45, 38,
        39, 39, 46, 39, 38, 38, 45, 38, 40, 40, 47, 40, 39, 39, 46, 39,
        42, 42, 49, 42, 39, 39, 46, 39, 38, 38, 37, 38, 39, 0, 46, 0,
    ]
    e_arp = [51, 54, 58, 57, 51, 54, 58, 57, 50, 54, 57, 54, 50, 54, 58, 54] * 4
    save_wav(os.path.join(AUDIO, "bgm_exe_boss.wav"), render_bgm(e_mel, e_bas, e_arp, estep, mel_w="saw", bass_w="square", arp_vol=0.024, hat_vol=0.032, kick_steps=(0, 2, 4, 6)))

    # Secret Sonic.exe Defeat Screen (eerie distorted slow minor drone, ~11s loop)
    efstep = 0.34
    ef_mel = [
        63, 0, 62, 0, 58, 0, 57, 0,  55, 0, 54, 0, 51, 0, 0, 0,
        58, 0, 57, 0, 54, 0, 50, 0,  51, 0, 46, 0, 51, 0, 0, 0,
    ]
    ef_bas = [
        39, 39, 38, 38, 34, 34, 33, 33, 31, 31, 30, 30, 27, 27, 27, 27,
        34, 34, 33, 33, 30, 30, 26, 26, 27, 27, 34, 34, 27, 0, 0, 0,
    ]
    ef_arp = [51, 54, 57, 54] * 8
    save_wav(os.path.join(AUDIO, "bgm_exe_fail.wav"), render_bgm(ef_mel, ef_bas, ef_arp, efstep, mel_w="tri", bass_w="saw", arp_vol=0.016, hat_vol=0.0))


if __name__ == "__main__":
    build_enemy_sprites()
    build_hero_sprites()
    build_props()
    build_audio()
    print(f"Generated sprites: {len(os.listdir(SPRITES))}, audio: {len(os.listdir(AUDIO))}")
