#!/usr/bin/env python3
"""Generate epic Rift-Slayer hero sprites (gg_hero_*.png) and 15 bespoke
composite Glory Kill action vignettes (gk_scene_<species>.png) for Gunsaw Gauntlet."""

import math
import os
import random
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPR = os.path.join(ROOT, "Projekt", "Assets", "Sprites")

HERO_KEYS = [
    "hero_idle_0", "hero_idle_1",
    "hero_run_0", "hero_run_1", "hero_run_2", "hero_run_3",
    "hero_jump_0", "hero_fall_0", "hero_crouch",
    "hero_double_jump_0", "hero_double_jump_1", "hero_double_jump_2", "hero_double_jump_3",
    "hero_dropkick_0", "hero_hurt", "hero_ko",
    "hero_victory_0", "hero_victory_1",
]

SPECIES_META = {
    "experiment": ((255, 204, 145), "shot"),
    "albino": ((247, 240, 224), "sniper"),
    "orange": ((242, 191, 115), "heavy"),
    "milky": ((220, 220, 220), "protocol"),
    "leapy": ((224, 230, 107), "dive"),
    "chompy": ((130, 148, 235), "wave"),
    "roza": ((166, 245, 255), "frost"),
    "voyager": ((209, 92, 184), "shadow"),
    "baron": ((245, 82, 66), "royal"),
    "chik": ((217, 92, 163), "feather"),
    "crystal": ((102, 255, 140), "tongue"),
    "velvet": ((255, 51, 61), "web"),
    "icke": ((230, 128, 133), "rage"),
    "shelly": ((189, 255, 0), "acid"),
    "dune": ((209, 143, 143), "claw"),
}


# -------- Minimal pure-stdlib PNG read/write (8-bit RGBA/RGB) --------
def _paeth(a, b, c):
    p = a + b - c
    pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
    if pa <= pb and pa <= pc:
        return a
    return b if pb <= pc else c


def read_png(path):
    with open(path, "rb") as f:
        data = f.read()
    assert data[:8] == b"\x89PNG\r\n\x1a\n", f"Not PNG: {path}"
    pos = 8
    w = h = bd = ct = 0
    idat = bytearray()
    while pos < len(data):
        ln, tag = struct.unpack(">I4s", data[pos:pos + 8])
        chunk = data[pos + 8:pos + 8 + ln]
        pos += 12 + ln
        if tag == b"IHDR":
            w, h, bd, ct = struct.unpack(">IIBB", chunk[:10])
        elif tag == b"IDAT":
            idat.extend(chunk)
        elif tag == b"IEND":
            break
    assert bd == 8 and ct in (2, 6), f"Unsupported PNG mode {bd}/{ct} in {path}"
    bpp = 4 if ct == 6 else 3
    raw = zlib.decompress(bytes(idat))
    stride = w * bpp
    rows = []
    prev = bytearray(stride)
    idx = 0
    for _ in range(h):
        ft = raw[idx]
        idx += 1
        row = bytearray(raw[idx:idx + stride])
        idx += stride
        if ft == 1:
            for i in range(bpp, stride):
                row[i] = (row[i] + row[i - bpp]) & 0xFF
        elif ft == 2:
            for i in range(stride):
                row[i] = (row[i] + prev[i]) & 0xFF
        elif ft == 3:
            for i in range(stride):
                a = row[i - bpp] if i >= bpp else 0
                row[i] = (row[i] + ((a + prev[i]) >> 1)) & 0xFF
        elif ft == 4:
            for i in range(stride):
                a = row[i - bpp] if i >= bpp else 0
                b = prev[i]
                c = prev[i - bpp] if i >= bpp else 0
                row[i] = (row[i] + _paeth(a, b, c)) & 0xFF
        prev = row
        px = []
        for x in range(w):
            o = x * bpp
            px.append((row[o], row[o + 1], row[o + 2], row[o + 3] if bpp == 4 else 255))
        rows.append(px)
    return w, h, rows


def write_png(path, w, h, rows):
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for r, g, b, a in rows[y]:
            raw.extend((max(0, min(255, int(r))), max(0, min(255, int(g))),
                        max(0, min(255, int(b))), max(0, min(255, int(a)))))

    def ck(tag, d):
        return struct.pack(">I", len(d)) + tag + d + struct.pack(">I", zlib.crc32(tag + d) & 0xFFFFFFFF)

    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + ck(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
                + ck(b"IDAT", zlib.compress(bytes(raw), 9)) + ck(b"IEND", b""))


def blank(w, h, col=(0, 0, 0, 0)):
    return [[col for _ in range(w)] for _ in range(h)]


def put(p, x, y, col):
    x, y = int(x), int(y)
    if 0 <= y < len(p) and 0 <= x < len(p[0]):
        sa = col[3] / 255.0
        if sa <= 0:
            return
        if sa >= 0.999 or p[y][x][3] == 0:
            p[y][x] = col
        else:
            dr, dg, db, da = p[y][x]
            da /= 255.0
            oa = sa + da * (1.0 - sa)
            r = int((col[0] * sa + dr * da * (1.0 - sa)) / oa)
            g = int((col[1] * sa + dg * da * (1.0 - sa)) / oa)
            b = int((col[2] * sa + db * da * (1.0 - sa)) / oa)
            p[y][x] = (r, g, b, int(oa * 255))


def draw_line(p, x0, y0, x1, y1, col, thickness=1):
    steps = max(1, int(max(abs(x1 - x0), abs(y1 - y0)) * 1.5))
    r = thickness // 2
    for i in range(steps + 1):
        t = i / steps
        px = x0 + (x1 - x0) * t
        py = y0 + (y1 - y0) * t
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                if dx * dx + dy * dy <= r * r + 0.5:
                    put(p, px + dx, py + dy, col)


def fill_circle(p, cx, cy, rad, col):
    for y in range(int(cy - rad - 1), int(cy + rad + 2)):
        for x in range(int(cx - rad - 1), int(cx + rad + 2)):
            if (x - cx) ** 2 + (y - cy) ** 2 <= rad * rad:
                put(p, x, y, col)


def blit(dst, src, dx, dy, scale=1, flip_x=False, tint=None, rot_deg=0.0):
    sh, sw = len(src), len(src[0])
    dw, dh = int(sw * scale), int(sh * scale)
    cx, cy = dw * 0.5, dh * 0.5
    rad = math.radians(rot_deg)
    cs, sn = math.cos(rad), math.sin(rad)
    for y in range(dh):
        for x in range(dw):
            sx = int(x / scale)
            sy = int(y / scale)
            if flip_x:
                sx = sw - 1 - sx
            r, g, b, a = src[sy][sx]
            if a < 20:
                continue
            if tint is not None:
                tr, tg, tb, ta = tint
                r = int(r * (1.0 - ta) + tr * ta)
                g = int(g * (1.0 - ta) + tg * ta)
                b = int(b * (1.0 - ta) + tb * ta)
            if rot_deg != 0.0:
                ox, oy = x - cx, y - cy
                rx = dx + cx + ox * cs - oy * sn
                ry = dy + cy + ox * sn + oy * cs
                put(dst, rx, ry, (r, g, b, a))
            else:
                put(dst, dx + x, dy + y, (r, g, b, a))


# -------- Step 1: Epic Rift-Slayer Hero Variant --------
def transform_hero(key, w, h, rows):
    out = blank(w, h)
    # Find rough vertical bounds of opaque pixels to anchor scarf & visor cleanly
    ys = [y for y in range(h) for x in range(w) if rows[y][x][3] > 180]
    y_top = min(ys) if ys else 4
    y_bot = max(ys) if ys else h - 2
    y_mid = (y_top + y_bot) // 2

    is_hurt = key in ("hero_hurt", "hero_ko")
    is_kick = key == "hero_dropkick_0"
    is_djump = key.startswith("hero_double_jump_")

    # Palette transformation: gritty dark steel-indigo + crimson combat scarf/boots + cyan glint
    for y in range(h):
        for x in range(w):
            r, g, b, a = rows[y][x]
            if a < 20:
                continue
            mx = max(r, g, b)
            mn = min(r, g, b)
            # Dark outline -> deeper obsidian navy
            if mx < 60:
                nr, ng, nb = 14, 12, 24
            # Blue fur -> cool gunmetal-cobalt armor blue
            elif b > r + 25 and b >= g:
                lum = (r * 0.2 + g * 0.4 + b * 0.4) / 255.0
                if lum > 0.65:
                    nr, ng, nb = 92, 168, 224  # electric edge highlight
                elif lum > 0.42:
                    nr, ng, nb = 38, 78, 132   # deep tactical steel-blue
                else:
                    nr, ng, nb = 20, 36, 74    # midnight indigo shadow
            # Red sneakers -> blazing crimson-gunmetal combat boots
            elif r > g + 45 and r > b + 40:
                lum = r / 255.0
                nr, ng, nb = (232, 46, 72) if lum > 0.65 else (142, 22, 44)
            # Warm cream belly / muzzle -> tactical slate-titanium (keep slight light for face)
            elif r > 175 and g > 140 and b > 90 and y >= y_mid - 2 and y <= y_bot - 6:
                lum = (r + g + b) / 765.0
                nr, ng, nb = (118, 128, 152) if lum > 0.78 else (64, 72, 92)
            # Brown pants -> matte charcoal armor greaves
            elif r > g and g >= b and mx < 175:
                nr, ng, nb = (54, 58, 72) if r > 100 else (30, 32, 44)
            # White gloves/eyes -> crisp cool steel-white
            elif mn > 185:
                nr, ng, nb = (228, 240, 255)
            else:
                # Slightly cooler & contrastier
                nr, ng, nb = int(r * 0.85), int(g * 0.88), min(255, int(b * 0.96))
            out[y][x] = (nr, ng, nb, a)

    # Add glowing cyan chest core on standing/run/jump/victory poses
    if key in ("hero_idle_0", "hero_idle_1", "hero_victory_0", "hero_victory_1", "hero_run_0", "hero_run_2"):
        cx_c = 17
        cy_c = y_mid + 2
        put(out, cx_c, cy_c, (96, 244, 255, 255))
        put(out, cx_c + 1, cy_c, (220, 255, 255, 255))
        put(out, cx_c, cy_c + 1, (38, 168, 228, 255))

    # Add epic flowing crimson Rift Scarf behind neck (or orbiting Rift vortex on double_jump)!
    if is_djump:
        frame_i = int(key.split("_")[-1])
        cx, cy = w * 0.5, h * 0.5
        base_deg = frame_i * 90
        # Sweeping dual-ribbon spinning Rift crescent arc!
        for d in range(0, 120, 8):
            ang1 = math.radians(base_deg + d)
            ang2 = math.radians(base_deg + 180 + d)
            col1 = (115, 248, 255, 255) if d > 35 else (38, 175, 232, 215)
            col2 = (255, 76, 118, 255) if d > 35 else (178, 28, 62, 215)
            put(out, cx + math.cos(ang1) * 10.5, cy + math.sin(ang1) * 10.5, col1)
            if d > 50:
                put(out, cx + math.cos(ang1) * 11.8, cy + math.sin(ang1) * 11.8, (220, 255, 255, 240))
            put(out, cx + math.cos(ang2) * 10.2, cy + math.sin(ang2) * 10.2, col2)
            if d > 55:
                put(out, cx + math.cos(ang2) * 11.4, cy + math.sin(ang2) * 11.4, (255, 168, 192, 230))
        put(out, cx, cy, (200, 255, 255, 255))
    elif key != "hero_ko":
        ny = y_top + (9 if key != "hero_crouch" else 8)
        scarf_len = 13 if (key.startswith("hero_run") or is_kick or key == "hero_jump_0") else 9
        dy_wave = -1 if is_kick else (1 if key == "hero_fall_0" else 0)
        # Collar band
        for sx in range(11, 20):
            if 0 <= ny < h and 0 <= sx < w and out[ny][sx][3] > 180:
                out[ny][sx] = (232, 42, 74, 255)
                if ny + 1 < h and out[ny + 1][sx][3] > 180:
                    out[ny + 1][sx] = (158, 22, 46, 255)
        # Flowing tail to the left
        tail_x = 11
        for i in range(scarf_len):
            tx = tail_x - i
            ty = ny + dy_wave * (i // 3) + (1 if (i % 4 in (2, 3)) else 0)
            if 0 <= tx < w and 0 <= ty < h:
                if out[ty][tx][3] < 100 or i >= 2:
                    put(out, tx, ty, (255, 76, 108, 255) if i < 3 else (218, 36, 68, 255))
                if ty + 1 < h and (out[ty + 1][tx][3] < 100 or i >= 2):
                    put(out, tx, ty + 1, (148, 20, 44, 255))

    # Fierce cyan/white battle glint near eye (except hurt/ko/djump)
    if not is_hurt and not is_djump:
        ex, ey = (19, y_top + 6) if not is_kick else (20, y_top + 5)
        put(out, ex, ey, (120, 248, 255, 255))
        put(out, ex + 1, ey, (240, 255, 255, 255))
        # Subtle furrowed shadow brow
        put(out, ex - 1, ey - 1, (18, 22, 38, 255))
        put(out, ex, ey - 1, (18, 22, 38, 255))

    # Re-strengthen outer outline pixels slightly for razor clarity on dark Rift Arena
    final = [row[:] for row in out]
    for y in range(h):
        for x in range(w):
            if out[y][x][3] < 60:
                near = False
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    if 0 <= nx < w and 0 <= ny < h and out[ny][nx][3] > 200:
                        near = True
                        break
                if near:
                    final[y][x] = (10, 8, 20, 215)
    return final


# -------- Step 2: 15 Bespoke Composite Glory Kill Vignettes (144x88) --------
def make_gk_scene(sid, rgb, fx_kind, atk_spr, hero_hurt, hero_ko):
    W, H = 144, 88
    p = blank(W, H, (12, 5, 14, 255))
    rng = random.Random(hash(sid) & 0xFFFFFFFF)
    r, g, b = rgb

    # Dramatic diagonal comic backdrop gradient + halftone bars
    for y in range(H):
        for x in range(W):
            dist = math.hypot((x - 72) * 0.85, (y - 44) * 1.15)
            glow = max(0.0, 1.0 - dist / 86.0)
            br = int(14 + r * glow * 0.28)
            bg = int(6 + g * glow * 0.22)
            bb = int(18 + b * glow * 0.28)
            if (x + y * 2) % 14 == 0:
                br = min(255, br + 10)
                bg = min(255, bg + 6)
                bb = min(255, bb + 12)
            p[y][x] = (br, bg, bb, 255)

    # Radial comic speed lines
    for i in range(22):
        ang = (i / 22.0) * math.tau + rng.uniform(-0.08, 0.08)
        r0 = rng.randint(24, 38)
        r1 = 92
        draw_line(p, 72 + math.cos(ang) * r0, 44 + math.sin(ang) * r0,
                  72 + math.cos(ang) * r1, 44 + math.sin(ang) * r1,
                  (r, g, b, rng.randint(55, 130)), 1)

    # Floor cracked rift strip
    for x in range(W):
        for y in range(74, H):
            p[y][x] = (20, 12, 26, 255)
        put(p, x, 74, (r, g, b, 210))
        put(p, x, 75, (min(255, r + 40), min(255, g + 40), min(255, b + 40), 140))

    # Position attacker (left) & hero (right) cleanly grounded above floor y=74!
    ax, ay = 18, 6
    hx, hy = 68, 8
    h_tint = (r, g, b, 0.24)
    h_rot = -8.0

    if fx_kind == "tongue":
        hx, hy, h_rot = 74, 12, -16.0
    elif fx_kind == "dive":
        ax, ay = 16, 2
        hx, hy, h_rot = 72, 10, -14.0
    elif fx_kind == "wave":
        hx, hy, h_rot = 72, 10, -12.0
    elif fx_kind == "claw":
        ax, ay = 22, 6
        hx, hy, h_rot = 64, 8, -14.0
    elif fx_kind == "rage":
        ax, ay = 22, 4
        hx, hy, h_rot = 74, 8, -18.0

    # Background energy burst behind clash center
    fill_circle(p, 72, 44, 26, (r, g, b, 68))
    fill_circle(p, 72, 44, 16, (255, 245, 220, 56))

    # Composite hero & attacker together at crisp 2x scale
    use_hero = hero_ko if fx_kind in ("frost", "web", "tongue") else hero_hurt
    blit(p, atk_spr, ax, ay, scale=2, flip_x=False, tint=(r, g, b, 0.14))
    blit(p, use_hero, hx, hy, scale=2, flip_x=True, tint=h_tint, rot_deg=h_rot)

    # Species-specific signature foreground VFX!
    if fx_kind in ("shot", "sniper"):
        y_beam = 42 if fx_kind == "sniper" else 44
        w_beam = 3 if fx_kind == "sniper" else 4
        draw_line(p, 48, y_beam, 140, y_beam, (r, g, b, 230), w_beam)
        draw_line(p, 48, y_beam, 140, y_beam, (255, 255, 255, 245), 1)
        fill_circle(p, 56, y_beam, 8, (255, 250, 200, 220))
        fill_circle(p, 96, y_beam, 10, (255, 110, 80, 175))
    elif fx_kind == "heavy":
        for dy in (-10, 2, 12):
            draw_line(p, 48, 42 + dy, 108, 42 + dy * 1.4, (255, 168, 48, 220), 4)
            draw_line(p, 54, 42 + dy, 106, 42 + dy * 1.4, (255, 250, 200, 235), 2)
        fill_circle(p, 98, 44, 15, (255, 92, 32, 170))
        fill_circle(p, 98, 44, 8, (255, 248, 175, 225))
    elif fx_kind == "protocol":
        for dy in (-8, 0, 8):
            draw_line(p, 46, 42 + dy, 126, 42 + dy, (120, 244, 255, 230), 2)
        # Tactical reticle around hero
        for deg in range(0, 360, 12):
            ra = math.radians(deg)
            put(p, 98 + math.cos(ra) * 20, 44 + math.sin(ra) * 20, (255, 64, 72, 235))
        draw_line(p, 74, 44, 122, 44, (255, 64, 72, 210), 1)
        draw_line(p, 98, 20, 98, 68, (255, 64, 72, 210), 1)
    elif fx_kind == "dive":
        draw_line(p, 16, 12, 106, 62, (255, 245, 92, 220), 3)
        draw_line(p, 12, 20, 96, 68, (255, 255, 255, 200), 1)
        fill_circle(p, 92, 48, 13, (255, 236, 98, 165))
    elif fx_kind == "wave":
        for rad_w in (22, 30):
            for deg in range(-60, 61, 6):
                ra = math.radians(deg)
                put(p, 72 + math.cos(ra) * rad_w, 46 + math.sin(ra) * rad_w, (164, 224, 255, 220))
        for _ in range(12):
            fill_circle(p, rng.randint(58, 122), rng.randint(24, 68), rng.randint(2, 5), (188, 236, 255, 190))
    elif fx_kind == "frost":
        # Jagged crystal ice block encasing hero!
        for y in range(10, 74):
            for x in range(72, 126):
                if (x + y) % 9 == 0:
                    put(p, x, y, (235, 255, 255, 150))
                else:
                    put(p, x, y, (108, 228, 255, 88))
        draw_line(p, 72, 10, 126, 10, (235, 255, 255, 240), 2)
        draw_line(p, 126, 10, 126, 74, (168, 245, 255, 240), 2)
        draw_line(p, 72, 74, 126, 74, (108, 228, 255, 240), 2)
        draw_line(p, 72, 10, 72, 74, (235, 255, 255, 240), 2)
        draw_line(p, 76, 68, 122, 18, (255, 255, 255, 210), 2)
    elif fx_kind in ("shadow", "feather", "claw"):
        for s in range(3):
            y0 = 16 + s * 20
            draw_line(p, 48, y0, 134, y0 + 24, (r, g, b, 240), 4)
            draw_line(p, 52, y0, 130, y0 + 24, (255, 255, 255, 230), 2)
    elif fx_kind == "royal":
        for deg in (-32, -16, 0, 16, 32):
            ra = math.radians(deg)
            draw_line(p, 74, 38, 74 + math.cos(ra) * 66, 38 + math.sin(ra) * 66, (255, 204, 62, 220), 3)
            draw_line(p, 74, 38, 74 + math.cos(ra) * 66, 38 + math.sin(ra) * 66, (255, 72, 52, 240), 1)
        fill_circle(p, 102, 38, 15, (255, 92, 52, 150))
    elif fx_kind == "tongue":
        draw_line(p, 64, 36, 106, 40, (255, 108, 186, 250), 5)
        draw_line(p, 64, 36, 106, 40, (255, 212, 236, 250), 2)
        # Wrapped loop around hero
        for deg in range(0, 360, 14):
            ra = math.radians(deg)
            put(p, 104 + math.cos(ra) * 18, 42 + math.sin(ra) * 9, (255, 108, 186, 245))
        draw_line(p, 74, 72, 130, 72, (102, 255, 140, 235), 2)
    elif fx_kind == "web":
        for i in range(6):
            draw_line(p, 0, i * 16, W, H - i * 12, (240, 246, 255, 175), 1)
            draw_line(p, 72 + i * 12, 0, 138 - i * 8, H, (240, 246, 255, 150), 1)
        fill_circle(p, 96, 44, 18, (255, 250, 255, 70))
    elif fx_kind == "rage":
        fill_circle(p, 76, 42, 18, (255, 58, 48, 185))
        fill_circle(p, 76, 42, 9, (255, 248, 180, 240))
        for ang_d in range(0, 360, 45):
            ra = math.radians(ang_d)
            draw_line(p, 76 + math.cos(ra) * 10, 42 + math.sin(ra) * 10,
                      76 + math.cos(ra) * 42, 42 + math.sin(ra) * 42, (255, 224, 96, 235), 2)
    elif fx_kind == "acid":
        for _ in range(18):
            fill_circle(p, rng.randint(68, 132), rng.randint(36, 76), rng.randint(2, 6), (189, 255, 0, 195))
        fill_circle(p, 98, 66, 18, (152, 238, 0, 185))

    # Impact sparks everywhere
    for _ in range(20):
        sx = rng.randint(44, 136)
        sy = rng.randint(12, 74)
        put(p, sx, sy, (255, 255, 225, 240))
        put(p, sx + 1, sy, (r, g, b, 220))

    # Razor comic frame border
    for x in range(W):
        for y in (0, 1, H - 2, H - 1):
            p[y][x] = (r, g, b, 255)
    for y in range(H):
        for x in (0, 1, W - 2, W - 1):
            p[y][x] = (r, g, b, 255)
    return p


def main():
    gg_heroes = {}
    for hk in HERO_KEYS:
        src_p = os.path.join(SPR, f"{hk}.png")
        w, h, rows = read_png(src_p)
        tx = transform_hero(hk, w, h, rows)
        out_name = f"gg_{hk}.png"
        write_png(os.path.join(SPR, out_name), w, h, tx)
        gg_heroes[hk] = tx
        print(f"Wrote {out_name} ({w}x{h})")

    for sid, (rgb, fx_kind) in SPECIES_META.items():
        atk_p = os.path.join(SPR, f"gunsaw_{sid}_attack.png")
        _, _, atk_rows = read_png(atk_p)
        scene = make_gk_scene(sid, rgb, fx_kind, atk_rows, gg_heroes["hero_hurt"], gg_heroes["hero_ko"])
        out_name = f"gk_scene_{sid}.png"
        write_png(os.path.join(SPR, out_name), 144, 88, scene)
        print(f"Wrote {out_name} (144x88)")


if __name__ == "__main__":
    main()
