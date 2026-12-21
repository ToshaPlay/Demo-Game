#!/usr/bin/env python3
"""Generate crisp 16-bit Sega Genesis Rift-Slayer hero BLOCK & HURT sprites (32x34 RGBA)
across ALL 4 hero states: normal, low (HP < 10), ls (Last Stand), ls_low (Last Stand + HP < 10).

New sprites per state (20 files total + upgrades gg_hero_*_hurt.png to match hurt_0!):
- block     : braced double-forearm martial guard stance shielding face & chest
- block_hit : impact recoil guard with glowing white-cyan deflection crescent across forearms
- hurt_0    : violent backward flinch recoil, flying scarf, arms thrown apart, wincing > eye
- hurt_1    : staggered forward-down recovery, hand clutching chest plate, squinted grimace eye
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_gg_hero_states as hst

SPR = Path("Projekt/Assets/Sprites")
W, H = 32, 34

# Exact Rift-Slayer hero Sega Genesis palette sampled from gg_hero_idle_0.png
OUTLINE = (20, 13, 29, 255)
FUR_HI = (78, 162, 232, 255)
FUR_MD = (34, 88, 164, 255)
FUR_SH = (20, 44, 96, 255)
ARMOR_HI = (162, 172, 190, 255)
ARMOR_MD = (102, 114, 136, 255)
ARMOR_SH = (58, 66, 86, 255)
GLOVE_HI = (112, 126, 152, 255)
GLOVE_MD = (62, 72, 94, 255)
CYAN_CORE = (99, 242, 255, 255)
SCARF_HI = (232, 46, 70, 255)
SCARF_MD = (168, 22, 44, 255)
SCARF_CREAM = (218, 194, 146, 255)
GOLD = (255, 212, 72, 255)
LEG_L = (32, 34, 46, 255)
LEG_R_HI = (182, 34, 52, 255)
LEG_R_SH = (112, 18, 32, 255)
SHOE_RED = (230, 34, 54, 255)
SHOE_WHT = (244, 246, 252, 255)
EYE_WHT = (250, 252, 255, 255)
PUPIL = (18, 14, 26, 255)
BLOOD_HI = (255, 64, 82, 255)
BLOOD_MD = (196, 16, 36, 255)


class HeroCanvas:
    def __init__(self):
        self.g = [[None] * W for _ in range(H)]

    def px(self, x, y, col):
        ix, iy = int(round(x)), int(round(y))
        if 0 <= ix < W and 0 <= iy < H:
            self.g[iy][ix] = col

    def get(self, x, y):
        if 0 <= x < W and 0 <= y < H:
            return self.g[y][x]
        return None

    def ellipse(self, cx, cy, rx, ry, col, hi=None, sh=None):
        for y in range(int(math.floor(cy - ry - 1)), int(math.ceil(cy + ry + 1)) + 1):
            for x in range(int(math.floor(cx - rx - 1)), int(math.ceil(cx + rx + 1)) + 1):
                dx, dy = x - cx, y - cy
                if (dx * dx) / max(0.2, rx * rx) + (dy * dy) / max(0.2, ry * ry) <= 1.0:
                    c = col
                    if hi is not None and sh is not None:
                        l = (-dx / max(1.0, rx)) * 0.55 + (-dy / max(1.0, ry)) * 0.65
                        c = hi if l > 0.45 else (sh if l < -0.35 else col)
                    self.px(x, y, c)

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

    def line(self, x0, y0, x1, y1, col):
        steps = int(max(abs(x1 - x0), abs(y1 - y0), 1)) + 1
        for i in range(steps):
            u = i / max(1, steps - 1)
            self.px(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, col)

    def shoe(self, fx, fy, tilt=0):
        self.capsule(fx - 2, fy, fx + 3, fy + tilt, 1.5, SHOE_RED)
        self.line(fx - 1, fy + 1 + tilt, fx + 3, fy + 1 + tilt, SHOE_WHT)
        self.px(fx + 1, fy - 1 + tilt, SHOE_WHT)

    def outline(self):
        add = []
        for y in range(H):
            for x in range(W):
                if self.g[y][x] is not None:
                    continue
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nc = self.get(x + dx, y + dy)
                    if nc is not None and nc[3] > 200:
                        add.append((x, y))
                        break
        for x, y in add:
            self.g[y][x] = OUTLINE

    def to_grid(self):
        return [[self.g[y][x] if self.g[y][x] is not None else (0, 0, 0, 0) for x in range(W)] for y in range(H)]


def draw_head(c: HeroCanvas, hx, hy, eye_mode="focus", tilt=0):
    # Blue spiky Sonic-style quills behind + ears on top!
    c.tri(hx - 2, hy - 2, hx - 9, hy - 4 + tilt, hx - 4, hy + 2, FUR_MD)
    c.tri(hx - 3, hy + 1, hx - 8, hy + 3 + tilt, hx - 2, hy + 4, FUR_SH)
    c.tri(hx - 1, hy - 3, hx - 4, hy - 9 + tilt, hx + 1, hy - 4, FUR_HI)
    c.tri(hx + 2, hy - 3, hx + 3, hy - 9 + tilt, hx + 5, hy - 3, FUR_HI)
    # Main head sphere
    c.ellipse(hx, hy, 4.7, 4.3, FUR_MD, FUR_HI, FUR_SH)
    # Muzzle
    c.ellipse(hx + 3.0, hy + 1.5, 2.3, 1.6, ARMOR_HI, EYE_WHT, ARMOR_MD)
    # Eyes
    ex, ey = hx + 2.2, hy - 0.8
    if eye_mode == "focus":
        # Determined narrowed white eyes peering over guard!
        c.ellipse(ex, ey, 2.1, 1.7, EYE_WHT)
        c.line(ex - 2, ey - 1.7, ex + 2.2, ey - 1.0, FUR_SH)
        c.px(ex + 1, ey, PUPIL); c.px(ex + 1, ey + 1, PUPIL)
    elif eye_mode == "wince_0":
        # Hard hit ">" wince eye!
        c.ellipse(ex, ey, 2.2, 2.0, EYE_WHT)
        c.px(ex - 1, ey - 1, PUPIL); c.px(ex + 0.5, ey, PUPIL); c.px(ex - 1, ey + 1, PUPIL)
        c.px(ex + 2, ey + 2, (255, 110, 125, 255))
    elif eye_mode == "wince_1":
        # Squinted horizontal shut recovery eye!
        c.ellipse(ex, ey, 2.0, 1.5, EYE_WHT)
        c.line(ex - 1.5, ey, ex + 1.5, ey, PUPIL)
    # Small grimace mouth on hurt
    if eye_mode.startswith("wince"):
        c.ellipse(hx + 3.4, hy + 2.1, 1.2, 1.0, (48, 12, 24, 255))


def draw_scarf(c: HeroCanvas, nx, ny, dy_tail=0, whip=0):
    # Cream inner flowing scarf tail
    c.capsule(nx - 2, ny + 1, max(2, nx - 10 - whip), ny + 2 + dy_tail, 1.1, SCARF_CREAM)
    # Iconic crimson scarf + gold buckle!
    c.capsule(nx - 1, ny, max(1, nx - 11 - whip), ny - 1 + dy_tail, 1.35, SCARF_MD, SCARF_HI, SCARF_MD)
    c.line(nx - 2, ny, nx + 3, ny, SCARF_HI)
    c.px(nx + 2.5, ny + 0.5, GOLD)
    c.px(nx + 3.5, ny + 0.5, GOLD)


def build_block(hit=False):
    c = HeroCanvas()
    sx = -1.6 if hit else 0.0
    # Wide braced legs (charcoal back leg + crimson front leg!)
    c.capsule(13 + sx, 22, 10 + sx, 29, 1.9, LEG_L)
    c.shoe(9 + sx, 30)
    c.capsule(17 + sx, 22, 20 + sx, 29, 1.9, LEG_R_HI, LEG_R_HI, LEG_R_SH)
    c.shoe(21 + sx, 30)
    # Armored chest torso leaned slightly back in guard stance
    tx, ty = 15 + sx, 18.5
    c.ellipse(tx, ty, 4.3, 4.8, ARMOR_MD, ARMOR_HI, ARMOR_SH)
    c.px(tx + 1, ty + 1, CYAN_CORE)
    # Scarf whipped back hard on impact!
    draw_scarf(c, tx, ty - 4.0, dy_tail=-1 if hit else 1, whip=2 if hit else 0)
    # Head tucked low behind forearms
    draw_head(c, tx - 0.5, ty - 7.8, eye_mode="focus", tilt=-1 if hit else 0)
    # Back arm supporting upper forearm guard (bent elbow visible!)
    c.capsule(tx - 1.0, ty - 1.5, tx + 2.8, ty - 0.5, 1.5, GLOVE_MD, GLOVE_HI, ARMOR_SH)
    c.capsule(tx + 2.8, ty - 0.5, tx + 4.8, ty - 6.0, 1.5, GLOVE_MD, GLOVE_HI, ARMOR_SH)
    # Front armored forearm bent across chest & raised vertically with clenched fist!
    c.capsule(tx + 1.0, ty - 0.8, tx + 4.8, ty + 0.4, 1.65, GLOVE_HI, ARMOR_HI, GLOVE_MD)
    c.capsule(tx + 5.2, ty - 0.2, tx + 5.2, ty - 6.2, 1.6, GLOVE_HI, ARMOR_HI, GLOVE_MD)
    # Clenched fist knuckles at top of guard + darker forearm cuff seam
    c.ellipse(tx + 5.2, ty - 6.8, 1.75, 1.4, ARMOR_HI, EYE_WHT, ARMOR_SH)
    c.line(tx + 3.8, ty - 2.6, tx + 6.4, ty - 2.6, ARMOR_SH)
    c.line(tx + 6.6, ty - 6.2, tx + 6.6, ty - 0.4, CYAN_CORE if hit else ARMOR_HI)
    c.outline()
    # Impact starburst crescent on block_hit (painted over outline for razor pop!)
    if hit:
        bx, by = int(tx + 8.5), int(ty - 3.5)
        for dy in range(-5, 6):
            cx_a = bx + (2 if abs(dy) <= 1 else (1 if abs(dy) <= 3 else -1))
            c.px(cx_a, by + dy, (255, 255, 232, 255) if abs(dy) <= 2 else CYAN_CORE)
        c.px(bx + 4, by - 4, GOLD); c.px(bx + 4, by + 4, GOLD); c.px(bx + 5, by, (255, 255, 255, 255))
    return c.to_grid()


def build_hurt_0():
    """Sharp backward recoil flinch frame — scarf flung high, arms wide, wincing > eye."""
    c = HeroCanvas()
    # Back leg buckled behind, front leg lifted off balance
    c.capsule(13, 21, 10, 29, 1.8, LEG_L)
    c.shoe(9, 30)
    c.capsule(16, 21, 22, 26, 1.85, LEG_R_HI, LEG_R_HI, LEG_R_SH)
    c.shoe(23, 27, tilt=-1)
    # Torso snapped backward!
    tx, ty = 13.5, 17.5
    c.ellipse(tx, ty, 4.1, 4.7, ARMOR_MD, ARMOR_HI, ARMOR_SH)
    c.px(tx + 1.5, ty + 0.5, CYAN_CORE)
    # Back arm flung behind head
    c.capsule(tx - 2.0, ty - 2.0, tx - 7.5, ty - 4.8, 1.55, GLOVE_MD, GLOVE_HI, ARMOR_SH)
    # Scarf flying straight up-left in shock
    draw_scarf(c, tx, ty - 4.2, dy_tail=-3, whip=2)
    # Head jerked back/up
    draw_head(c, tx - 1.2, ty - 8.2, eye_mode="wince_0", tilt=-2)
    # Front arm tossed forward-up
    c.capsule(tx + 2.2, ty - 1.5, tx + 8.0, ty - 3.6, 1.55, GLOVE_HI, ARMOR_HI, GLOVE_MD)
    c.outline()
    # Crisp crimson hit glint + tiny red blood speck!
    c.px(21, 14, BLOOD_HI); c.px(22, 13, (255, 255, 225, 255))
    c.px(24, 15, BLOOD_HI); c.px(26, 17, BLOOD_MD)
    return c.to_grid()


def build_hurt_1():
    """Staggered crouch rebound frame — hand clutching chest armor, squinted eye."""
    c = HeroCanvas()
    # Planted staggered legs slightly bent
    c.capsule(13, 23, 11, 29, 1.85, LEG_L)
    c.shoe(10, 30)
    c.capsule(17, 23, 19, 29, 1.85, LEG_R_HI, LEG_R_HI, LEG_R_SH)
    c.shoe(20, 30)
    # Torso hunched slightly down/forward
    tx, ty = 15.0, 20.0
    c.ellipse(tx, ty, 4.3, 4.5, ARMOR_MD, ARMOR_HI, ARMOR_SH)
    c.px(tx + 1.5, ty + 1.0, CYAN_CORE)
    # Back arm drooping for balance
    c.capsule(tx - 2.5, ty - 1.5, tx - 6.8, ty + 2.2, 1.5, GLOVE_MD, GLOVE_HI, ARMOR_SH)
    # Drooping scarf
    draw_scarf(c, tx, ty - 3.8, dy_tail=2, whip=1)
    # Head bowed forward 1.5px
    draw_head(c, tx + 0.8, ty - 7.4, eye_mode="wince_1", tilt=1)
    # Front hand clutching chest armor!
    c.capsule(tx + 2.5, ty - 1.0, tx + 3.0, ty + 1.5, 1.55, GLOVE_HI, ARMOR_HI, GLOVE_MD)
    c.outline()
    # Small falling red blood drop!
    c.px(22, 18, BLOOD_HI); c.px(23, 21, BLOOD_MD)
    return c.to_grid()


def build_parry_0():
    """Explosive outstretched forearm deflect swipe with blazing white-cyan parry crescent!"""
    c = HeroCanvas()
    # Dynamic forward lunge stance
    c.capsule(12, 22, 7, 29, 1.85, LEG_L)
    c.shoe(6, 30)
    c.capsule(16, 22, 21, 29, 1.85, LEG_R_HI, LEG_R_HI, LEG_R_SH)
    c.shoe(22, 30)
    # Torso twisted forward
    tx, ty = 15.5, 18.0
    c.ellipse(tx, ty, 4.3, 4.7, ARMOR_MD, ARMOR_HI, ARMOR_SH)
    c.px(tx + 1.5, ty + 0.5, CYAN_CORE)
    # Back arm drawn back for torque
    c.capsule(tx - 2.0, ty - 2.0, tx - 6.8, ty + 0.5, 1.5, GLOVE_MD, GLOVE_HI, ARMOR_SH)
    # Whipping scarf flaring behind
    draw_scarf(c, tx, ty - 4.0, dy_tail=-2, whip=2)
    # Focused head leaning slightly into parry
    draw_head(c, tx + 0.5, ty - 8.0, eye_mode="focus", tilt=-1)
    # Outstretched armored front arm & open palm deflect!
    c.capsule(tx + 2.0, ty - 2.0, tx + 9.0, ty - 3.5, 1.65, GLOVE_HI, ARMOR_HI, GLOVE_MD)
    c.ellipse(tx + 9.8, ty - 3.6, 1.8, 2.0, ARMOR_HI, EYE_WHT, CYAN_CORE)
    c.outline()
    # Blazing curved Sega Genesis cyan-white slash crescent right in front of palm!
    for dy in range(-7, 8):
        curve = int(round(2.4 - (dy * dy) * 0.08))
        sx = int(tx + 10.5 + curve)
        sy = int(ty - 3.5 + dy)
        c.px(sx, sy, (255, 255, 255, 255) if abs(dy) <= 3 else CYAN_CORE)
        c.px(sx - 1, sy, CYAN_CORE)
    c.px(tx + 13.5, ty - 8.5, GOLD); c.px(tx + 13.5, ty + 1.5, GOLD)
    return c.to_grid()


def build_parry_1():
    """Follow-through parry sweep stance with trailing cyan-gold sparks!"""
    c = HeroCanvas()
    c.capsule(13, 22, 10, 29, 1.85, LEG_L)
    c.shoe(9, 30)
    c.capsule(16, 22, 20, 29, 1.85, LEG_R_HI, LEG_R_HI, LEG_R_SH)
    c.shoe(21, 30)
    tx, ty = 15.0, 18.5
    c.ellipse(tx, ty, 4.3, 4.7, ARMOR_MD, ARMOR_HI, ARMOR_SH)
    c.px(tx + 1.2, ty + 0.5, CYAN_CORE)
    # Back arm raised high
    c.capsule(tx - 2.0, ty - 2.5, tx - 5.8, ty - 5.8, 1.5, GLOVE_MD, GLOVE_HI, ARMOR_SH)
    draw_scarf(c, tx, ty - 4.0, dy_tail=0, whip=1)
    draw_head(c, tx, ty - 8.0, eye_mode="focus", tilt=0)
    # Front arm swept down-forward in cool follow-through arc
    c.capsule(tx + 2.0, ty - 1.5, tx + 7.2, ty + 1.5, 1.6, GLOVE_HI, ARMOR_HI, GLOVE_MD)
    c.outline()
    # Trailing spark dots curving downward
    for sx, sy, col in ((25, 10, CYAN_CORE), (27, 13, (255, 255, 255, 255)), (26, 17, GOLD), (24, 21, CYAN_CORE)):
        c.px(sx, sy, col)
    return c.to_grid()


def build_idle_variant(src_grid, shift_dy=1, scarf_dy=0, blink=False):
    """Derive pixel-identical idle_2 / idle_3 breathing & blinking frames directly from gg_hero_idle_0/1."""
    out = hst.empty(W, H)
    for y in range(H):
        for x in range(W):
            col = src_grid[y][x]
            if col[3] < 10:
                continue
            r, gg, b, a = col
            nx, ny = x, y
            # Breathe upper torso & head smoothly while keeping feet planted on floor!
            if y < 22:
                ny = max(0, min(H - 1, y + shift_dy))
            # Ripple flowing scarf tail on left (x < 10)
            if x < 10 and 10 <= y <= 19:
                ny = max(0, min(H - 1, ny + scarf_dy))
            out[ny][nx] = (r, gg, b, a)
    if blink:
        # Subtle eye blink: replace bright white eye pixels inside head zone with dark eyelid line!
        for y in range(6, 14):
            for x in range(16, 22):
                r, gg, b, a = out[y][x]
                if a > 200 and r > 220 and gg > 220 and b > 220:
                    out[y][x] = (34, 88, 164, 255) if y < 10 else (20, 13, 29, 255)
    return out


def build_block_walk(phase=0):
    """4-frame guarded march cycle with raised double-forearm martial block held tight!
    phase 0: right(crimson) leg forward heel down, left(dark) leg trailing
    phase 1: passing low crouch step, guard dips slightly
    phase 2: left(dark) leg stepping forward, right(crimson) leg trailing
    phase 3: passing upright recovery step, guard braced tightly
    """
    c = HeroCanvas()
    # (back_knee_x, back_foot_x, back_fy, front_knee_x, front_foot_x, front_fy, bob_y, guard_dy, scarf_dy)
    poses = [
        (12.0, 9.0, 30, 18.0, 21.0, 29.5, -0.2, 0.0, -0.8),
        (14.5, 13.0, 30, 16.5, 17.5, 28.5, 1.1, 0.8, 1.2),
        (18.0, 20.5, 29.5, 12.0, 9.5, 30, -0.2, -0.4, -0.5),
        (16.0, 17.0, 28.5, 14.0, 13.0, 30, 0.8, 0.4, 0.8),
    ]
    bx, bfx, bfy, fx, ffx, ffy, bob, gdy, sdy = poses[phase % 4]
    # Back leg (charcoal for phases 0/1, crimson for phases 2/3 so legs alternate smoothly!)
    if phase in (0, 1):
        c.capsule(14.0, 21.5 + bob, bx, bfy - 1.5, 1.8, LEG_L)
        c.shoe(bfx, bfy)
        c.capsule(16.5, 21.5 + bob, fx, ffy - 1.5, 1.85, LEG_R_HI, LEG_R_HI, LEG_R_SH)
        c.shoe(ffx, ffy, tilt=-0.5 if phase == 0 else 0)
    else:
        c.capsule(16.0, 21.5 + bob, bx, bfy - 1.5, 1.85, LEG_R_HI, LEG_R_HI, LEG_R_SH)
        c.shoe(bfx, bfy, tilt=-0.5 if phase == 2 else 0)
        c.capsule(14.0, 21.5 + bob, fx, ffy - 1.5, 1.8, LEG_L)
        c.shoe(ffx, ffy)
    # Braced armored chest leaning forward cautiously into the march
    tx, ty = 15.2, 18.2 + bob
    c.ellipse(tx, ty, 4.3, 4.8, ARMOR_MD, ARMOR_HI, ARMOR_SH)
    c.px(tx + 1.2, ty + 0.8, CYAN_CORE)
    draw_scarf(c, tx, ty - 4.0, dy_tail=sdy, whip=1 if phase in (0, 2) else 0)
    # Tucked determined head peering over forearms
    draw_head(c, tx - 0.3, ty - 7.8, eye_mode="focus", tilt=0)
    # Double armored forearm martial block held up & pulsing slightly with stride
    gy = ty + gdy
    c.capsule(tx - 0.8, gy - 1.4, tx + 3.0, gy - 0.4, 1.5, GLOVE_MD, GLOVE_HI, ARMOR_SH)
    c.capsule(tx + 3.0, gy - 0.4, tx + 4.9, gy - 6.0, 1.5, GLOVE_MD, GLOVE_HI, ARMOR_SH)
    c.capsule(tx + 1.0, gy - 0.7, tx + 5.0, gy + 0.4, 1.65, GLOVE_HI, ARMOR_HI, GLOVE_MD)
    c.capsule(tx + 5.4, gy - 0.2, tx + 5.4, gy - 6.3, 1.6, GLOVE_HI, ARMOR_HI, GLOVE_MD)
    c.ellipse(tx + 5.4, gy - 6.8, 1.75, 1.4, ARMOR_HI, EYE_WHT, ARMOR_SH)
    c.line(tx + 4.0, gy - 2.6, tx + 6.6, gy - 2.6, ARMOR_SH)
    c.line(tx + 6.8, gy - 6.0, tx + 6.8, gy - 0.6, CYAN_CORE if phase in (0, 2) else ARMOR_HI)
    c.outline()
    return c.to_grid()


def build_block_hit_frame(stage=0):
    """3-frame punchy successful-block deflection!
    stage 0: sharp recoil + blazing white-cyan crescent starburst + gold impact sparks
    stage 1: braced hold + expanding broken shockwave arc + shimmering cuff
    stage 2: settling forward into tight counter-ready guard + fading spark specks
    """
    c = HeroCanvas()
    sxs = (-2.3, -1.3, -0.4)
    sx = sxs[stage]
    dy_bob = (0.2, 0.7, 0.2)[stage]
    # Planted braced legs sliding slightly back on heavy impact
    c.capsule(13 + sx, 22 + dy_bob, 9.5 + sx, 29, 1.9, LEG_L)
    c.shoe(8.5 + sx, 30)
    c.capsule(17 + sx, 22 + dy_bob, 20.5 + sx, 29, 1.9, LEG_R_HI, LEG_R_HI, LEG_R_SH)
    c.shoe(21.5 + sx, 30)
    tx, ty = 15.0 + sx, 18.4 + dy_bob
    c.ellipse(tx, ty, 4.3, 4.8, ARMOR_MD, ARMOR_HI, ARMOR_SH)
    c.px(tx + 1.0, ty + 1.0, CYAN_CORE)
    draw_scarf(c, tx, ty - 4.0, dy_tail=-2 if stage == 0 else (-1 if stage == 1 else 0), whip=2 if stage == 0 else (1 if stage == 1 else 0))
    draw_head(c, tx - 0.5, ty - 7.8, eye_mode="focus", tilt=-1 if stage == 0 else 0)
    # Braced arms pressed harder into front deflect plane
    fx_arm = tx + (5.2 if stage == 0 else (5.5 if stage == 1 else 5.3))
    c.capsule(tx - 1.0, ty - 1.5, tx + 2.8, ty - 0.5, 1.5, GLOVE_MD, GLOVE_HI, ARMOR_SH)
    c.capsule(tx + 2.8, ty - 0.5, fx_arm - 0.4, ty - 6.0, 1.5, GLOVE_MD, GLOVE_HI, ARMOR_SH)
    c.capsule(tx + 1.0, ty - 0.8, fx_arm - 0.4, ty + 0.4, 1.65, GLOVE_HI, ARMOR_HI, GLOVE_MD)
    c.capsule(fx_arm, ty - 0.2, fx_arm, ty - 6.2, 1.6, GLOVE_HI, ARMOR_HI, GLOVE_MD)
    c.ellipse(fx_arm, ty - 6.8, 1.75, 1.4, ARMOR_HI, EYE_WHT, ARMOR_SH)
    c.line(fx_arm - 1.4, ty - 2.6, fx_arm + 1.2, ty - 2.6, ARMOR_SH)
    c.line(fx_arm + 1.4, ty - 6.3, fx_arm + 1.4, ty - 0.3, (255, 255, 255, 255) if stage == 0 else CYAN_CORE)
    c.outline()
    bx, by = int(fx_arm + 3.2), int(ty - 3.4)
    if stage == 0:
        for dy in range(-6, 7):
            cx_a = bx + (2 if abs(dy) <= 1 else (1 if abs(dy) <= 4 else -1))
            c.px(cx_a, by + dy, (255, 255, 235, 255) if abs(dy) <= 3 else CYAN_CORE)
            if abs(dy) <= 2:
                c.px(cx_a + 1, by + dy, CYAN_CORE)
        c.px(bx + 4, by - 5, GOLD); c.px(bx + 4, by + 5, GOLD)
        c.px(bx + 5, by - 2, (255, 255, 255, 255)); c.px(bx + 6, by, (255, 255, 255, 255))
        c.px(bx + 5, by + 2, GOLD)
    elif stage == 1:
        for dy in range(-7, 8):
            if abs(dy) in (0, 1, 4, 5, 7):
                cx_a = bx + 2 + (1 if abs(dy) <= 2 else (-1 if abs(dy) >= 6 else 0))
                c.px(cx_a, by + dy, CYAN_CORE if abs(dy) >= 3 else (255, 255, 240, 255))
        c.px(bx + 5, by - 6, GOLD); c.px(bx + 5, by + 6, GOLD)
        c.px(bx + 6, by - 1, CYAN_CORE); c.px(bx + 6, by + 1, CYAN_CORE)
    else:
        for sx_p, sy_p, col in ((bx + 2, by - 5, CYAN_CORE), (bx + 4, by, GOLD), (bx + 2, by + 4, CYAN_CORE)):
            c.px(sx_p, sy_p, col)
    return c.to_grid()


def build_kick_charge_walk(phase=0):
    """4-frame low coiled prowling shuffle while charging the dropkick on the ground!
    Trailing spark glows brighter cyan/gold/white across the cycle right off the lead heel!
    """
    c = HeroCanvas()
    # (back_knee, back_foot, back_fy, front_knee, front_foot, front_fy, bob, scarf_dy)
    poses = [
        (11.0, 8.0, 30.0, 18.5, 21.5, 29.5, 2.2, -0.5),
        (13.8, 12.2, 30.0, 16.5, 17.8, 28.5, 3.1, 0.8),
        (18.0, 20.8, 29.5, 11.2, 8.5, 30.0, 2.2, -0.4),
        (15.8, 17.2, 28.5, 13.6, 12.4, 30.0, 2.9, 0.6),
    ]
    bx, bfx, bfy, fx, ffx, ffy, bob, sdy = poses[phase % 4]
    if phase in (0, 1):
        c.capsule(13.5, 22.0 + bob, bx, bfy - 1.4, 1.85, LEG_L)
        c.shoe(bfx, bfy)
        c.capsule(16.5, 22.0 + bob, fx, ffy - 1.4, 1.9, LEG_R_HI, LEG_R_HI, LEG_R_SH)
        c.shoe(ffx, ffy, tilt=-0.6 if phase == 0 else 0)
    else:
        c.capsule(16.5, 22.0 + bob, bx, bfy - 1.4, 1.9, LEG_R_HI, LEG_R_HI, LEG_R_SH)
        c.shoe(bfx, bfy, tilt=-0.6 if phase == 2 else 0)
        c.capsule(13.5, 22.0 + bob, fx, ffy - 1.4, 1.85, LEG_L)
        c.shoe(ffx, ffy)
    # Hunched coiled torso tilted forward!
    tx, ty = 15.8, 18.8 + bob
    c.ellipse(tx, ty, 4.4, 4.3, ARMOR_MD, ARMOR_HI, ARMOR_SH)
    c.px(tx + 1.5, ty + 0.5, GOLD if phase in (0, 2) else CYAN_CORE)
    # Back arm swept behind for spring tension
    c.capsule(tx - 1.8, ty - 1.2, tx - 6.8, ty + 0.2, 1.5, GLOVE_MD, GLOVE_HI, ARMOR_SH)
    draw_scarf(c, tx - 0.5, ty - 3.6, dy_tail=sdy - 1.0, whip=2)
    # Low tucked head peering fiercely ahead
    draw_head(c, tx + 1.0, ty - 6.8, eye_mode="focus", tilt=1)
    # Front clenched fist coiled near chest/knee
    c.capsule(tx + 1.5, ty - 0.5, tx + 5.2, ty + 1.4, 1.55, GLOVE_HI, ARMOR_HI, GLOVE_MD)
    c.outline()
    # Dynamic charging energy sparks off lead heel & back!
    sc = GOLD if phase in (0, 2) else (255, 255, 230, 255)
    c.px(int(ffx - 1), int(ffy + 1), sc)
    c.px(int(bfx - 2), int(bfy - 2), CYAN_CORE)
    c.px(int(tx - 4 + (phase % 2) * 2), int(ty - 10), sc)
    return c.to_grid()


def build_kick_charge_air(falling=False):
    """2-frame mid-air coiled spring pose while charging dropkick in flight!
    rising: knees tucked ultra-tight up to chest
    falling: front red boot cocked ready to blast straight forward horizontally!
    """
    c = HeroCanvas()
    dy = 0.8 if falling else -0.8
    # Back dark leg tucked behind hip
    c.capsule(13.0, 20.5 + dy, 8.8, 25.0 + dy, 1.85, LEG_L)
    c.shoe(7.5, 26.2 + dy, tilt=0.8)
    # Front crimson leg coiled tight (high knee) -> cocked forward slightly when descending
    if falling:
        c.capsule(16.0, 20.0 + dy, 21.0, 23.0 + dy, 1.9, LEG_R_HI, LEG_R_HI, LEG_R_SH)
        c.shoe(22.5, 24.0 + dy, tilt=0.5)
    else:
        c.capsule(15.5, 20.0 + dy, 19.5, 19.8 + dy, 1.9, LEG_R_HI, LEG_R_HI, LEG_R_SH)
        c.shoe(20.5, 22.8 + dy, tilt=-0.8)
    tx, ty = 14.5, 16.5 + dy
    c.ellipse(tx, ty, 4.3, 4.4, ARMOR_MD, ARMOR_HI, ARMOR_SH)
    c.px(tx + 1.5, ty + 0.5, GOLD)
    c.capsule(tx - 2.0, ty - 1.4, tx - 7.0, ty - 2.6, 1.5, GLOVE_MD, GLOVE_HI, ARMOR_SH)
    draw_scarf(c, tx - 0.5, ty - 3.6, dy_tail=-1.5 if not falling else -2.8, whip=2)
    draw_head(c, tx + 0.6, ty - 7.0, eye_mode="focus", tilt=-1 if falling else 0)
    c.capsule(tx + 1.8, ty - 0.8, tx + 5.8, ty - 2.0, 1.55, GLOVE_HI, ARMOR_HI, GLOVE_MD)
    c.outline()
    # Mid-air dropkick charge spark halo around cocked red boot!
    bx, by = (23, 24) if falling else (21, 23)
    for sx, sy, col in ((bx + 2, by - 2, GOLD), (bx + 3, by + 1, (255, 255, 235, 255)), (bx, by + 3, CYAN_CORE), (10, 10, GOLD)):
        c.px(sx, sy, col)
    return c.to_grid()


def main():
    base_poses = {
        "block": build_block(hit=False),
        "block_hit": build_block_hit_frame(0),
        "block_hit_0": build_block_hit_frame(0),
        "block_hit_1": build_block_hit_frame(1),
        "block_hit_2": build_block_hit_frame(2),
        "block_walk_0": build_block_walk(0),
        "block_walk_1": build_block_walk(1),
        "block_walk_2": build_block_walk(2),
        "block_walk_3": build_block_walk(3),
        "kick_charge_walk_0": build_kick_charge_walk(0),
        "kick_charge_walk_1": build_kick_charge_walk(1),
        "kick_charge_walk_2": build_kick_charge_walk(2),
        "kick_charge_walk_3": build_kick_charge_walk(3),
        "kick_charge_air_0": build_kick_charge_air(falling=False),
        "kick_charge_air_1": build_kick_charge_air(falling=True),
        "hurt_0": build_hurt_0(),
        "hurt_1": build_hurt_1(),
        "parry_0": build_parry_0(),
        "parry_1": build_parry_1(),
    }
    count = 0
    # Add true 4-frame idle cycle (idle_2 & idle_3) across ALL 4 hero states!
    _, _, idle0 = hst.read_png_rgba(str(SPR / "gg_hero_idle_0.png"))
    _, _, idle1 = hst.read_png_rgba(str(SPR / "gg_hero_idle_1.png"))
    base_poses["idle_2"] = build_idle_variant(idle1, shift_dy=1, scarf_dy=1, blink=False)
    base_poses["idle_3"] = build_idle_variant(idle0, shift_dy=0, scarf_dy=-1, blink=True)

    for idx, (k, g) in enumerate(base_poses.items()):
        tkey = "hurt" if k.startswith("hurt") else (k if k.startswith("idle") else "crouch")
        hst.write_png_rgba(str(SPR / f"gg_hero_{k}.png"), g)
        hst.write_png_rgba(str(SPR / f"gg_hero_low_{k}.png"), hst.make_low(g, tkey))
        hst.write_png_rgba(str(SPR / f"gg_hero_ls_{k}.png"), hst.make_last_stand(g, tkey, idx))
        hst.write_png_rgba(str(SPR / f"gg_hero_ls_low_{k}.png"), hst.make_ls_low(g, tkey, idx))
        count += 4
        print(f"wrote gg_hero_[low_/ls_/ls_low_]{k}.png (4 files)")

    # Upgrade legacy static gg_hero_*_hurt.png to crisp animated hurt_0 across all 4 states!
    h0 = base_poses["hurt_0"]
    hst.write_png_rgba(str(SPR / "gg_hero_hurt.png"), h0)
    hst.write_png_rgba(str(SPR / "gg_hero_low_hurt.png"), hst.make_low(h0, "hurt"))
    hst.write_png_rgba(str(SPR / "gg_hero_ls_hurt.png"), hst.make_last_stand(h0, "hurt", 0))
    hst.write_png_rgba(str(SPR / "gg_hero_ls_low_hurt.png"), hst.make_ls_low(h0, "hurt", 0))
    count += 4
    print(f"DONE: {count} hero block, hurt, parry & idle sprites written (32x34 RGBA)!")


if __name__ == "__main__":
    main()
