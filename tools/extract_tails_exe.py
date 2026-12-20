#!/usr/bin/env python3
"""Pure-stdlib extractor for Tails.exe (2011 Tails X) sprites and corrupted background."""

import os
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "Projekt", "Assets", "Sprites")
TAILS_SHEET = "/tmp/arena-coding-uploads/2011_tails_x_sprite_sheet_by_yazorasonicexe_dk9ju49.png"
BG_SHEET = "/tmp/arena-coding-uploads/sprite_randomness_1_by_yazorasonicexe_dkj0kie.png"


def read_png(path):
    data = open(path, "rb").read()
    assert data[:8] == b"\x89PNG\r\n\x1a\n"
    pos = 8
    idat = bytearray()
    plte = None
    trns = None
    while pos < len(data):
        length = struct.unpack(">I", data[pos : pos + 4])[0]
        ctype = data[pos + 4 : pos + 8]
        chunk = data[pos + 8 : pos + 8 + length]
        pos += 12 + length
        if ctype == b"IHDR":
            w, h, bd, ct, comp, flt, ilace = struct.unpack(">IIBBBBB", chunk)
            assert bd == 8 and ilace == 0
        elif ctype == b"PLTE":
            plte = [chunk[i : i + 3] for i in range(0, len(chunk), 3)]
        elif ctype == b"tRNS":
            trns = chunk
        elif ctype == b"IDAT":
            idat.extend(chunk)
        elif ctype == b"IEND":
            break
    raw = zlib.decompress(bytes(idat))
    bpp = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[ct]
    stride = w * bpp
    out = bytearray(h * stride)

    def paeth(a, b, c):
        p = a + b - c
        pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
        return a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)

    p = 0
    for y in range(h):
        ft = raw[p]
        p += 1
        rs = y * stride
        for x in range(stride):
            v = raw[p]
            p += 1
            a = out[rs + x - bpp] if x >= bpp else 0
            b = out[rs - stride + x] if y > 0 else 0
            c = out[rs - stride + x - bpp] if (x >= bpp and y > 0) else 0
            if ft == 0:
                out[rs + x] = v
            elif ft == 1:
                out[rs + x] = (v + a) & 255
            elif ft == 2:
                out[rs + x] = (v + b) & 255
            elif ft == 3:
                out[rs + x] = (v + ((a + b) >> 1)) & 255
            elif ft == 4:
                out[rs + x] = (v + paeth(a, b, c)) & 255

    rgba = bytearray(w * h * 4)
    for i in range(w * h):
        if ct == 6:
            rgba[i * 4 : i * 4 + 4] = out[i * 4 : i * 4 + 4]
        elif ct == 2:
            rgba[i * 4 : i * 4 + 3] = out[i * 3 : i * 3 + 3]
            rgba[i * 4 + 3] = 255
        elif ct == 3:
            idx = out[i]
            rgba[i * 4 : i * 4 + 3] = plte[idx]
            rgba[i * 4 + 3] = trns[idx] if (trns and idx < len(trns)) else 255
        elif ct == 0:
            v = out[i]
            rgba[i * 4 : i * 4 + 4] = bytes([v, v, v, 255])
        elif ct == 4:
            v, a = out[i * 2], out[i * 2 + 1]
            rgba[i * 4 : i * 4 + 4] = bytes([v, v, v, a])
    return w, h, rgba


def write_png(path, w, h, rgba):
    def chunk(ctype, payload):
        return (
            struct.pack(">I", len(payload))
            + ctype
            + payload
            + struct.pack(">I", zlib.crc32(ctype + payload) & 0xFFFFFFFF)
        )

    raw = bytearray()
    for y in range(h):
        raw.append(0)
        raw.extend(rgba[y * w * 4 : (y + 1) * w * 4])
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def crop(src_w, src_rgba, x0, y0, x1, y1, trim=False, pad=0, align_bottom_size=None):
    cw, ch = x1 - x0, y1 - y0
    if trim:
        tx0, ty0, tx1, ty1 = x1, y1, x0, y0
        for y in range(y0, y1):
            for x in range(x0, x1):
                if src_rgba[(y * src_w + x) * 4 + 3] > 0:
                    tx0 = min(tx0, x)
                    ty0 = min(ty0, y)
                    tx1 = max(tx1, x + 1)
                    ty1 = max(ty1, y + 1)
        x0, y0, x1, y1 = tx0, ty0, tx1, ty1
        cw, ch = x1 - x0, y1 - y0
    if align_bottom_size is not None:
        ow, oh = align_bottom_size
        out = bytearray(ow * oh * 4)
        ox = (ow - cw) // 2
        oy = oh - ch - pad
        for y in range(ch):
            for x in range(cw):
                dx, dy = ox + x, oy + y
                if 0 <= dx < ow and 0 <= dy < oh:
                    si = ((y0 + y) * src_w + (x0 + x)) * 4
                    di = (dy * ow + dx) * 4
                    out[di : di + 4] = src_rgba[si : si + 4]
        return ow, oh, out
    ow, oh = cw + pad * 2, ch + pad * 2
    out = bytearray(ow * oh * 4)
    for y in range(ch):
        si = ((y0 + y) * src_w + x0) * 4
        di = ((y + pad) * ow + pad) * 4
        out[di : di + cw * 4] = src_rgba[si : si + cw * 4]
    return ow, oh, out


def make_grey_tint(rgba, red_eyes=True):
    out = bytearray(rgba)
    for i in range(0, len(out), 4):
        if out[i + 3] == 0:
            continue
        r, g, b = out[i], out[i + 1], out[i + 2]
        if red_eyes and r > 150 and g < 80 and b < 80:
            continue
        lum = int(0.299 * r + 0.587 * g + 0.114 * b)
        out[i] = lum
        out[i + 1] = lum
        out[i + 2] = lum
    return out


def make_dither_fade(w, h, rgba, threshold=0.5):
    out = bytearray(rgba)
    for y in range(h):
        for x in range(w):
            i = (y * w + x) * 4
            if out[i + 3] == 0:
                continue
            bayer = ((x & 1) * 2 + (y & 1) * 3) % 4 / 4.0
            if bayer < threshold:
                out[i + 3] = 0
    return out


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    tw, th, trgba = read_png(TAILS_SHEET)
    bw, bh, brgba = read_png(BG_SHEET)

    saved = []

    def save(name, w, h, rgba):
        path = os.path.join(OUT_DIR, f"{name}.png")
        write_png(path, w, h, rgba)
        saved.append((name, w, h))

    # --- Normalize main character boxes (48x48 canvas, bottom-centered) ---
    # Row 1: IDLE (3), APPEAR (3), JUMP (2)
    idle_boxes = [(25, 86, 59, 114), (76, 83, 107, 114), (127, 83, 158, 114)]
    for i, bx in enumerate(idle_boxes):
        save(f"tx_idle_{i}", *crop(tw, trgba, *bx, pad=1, align_bottom_size=(48, 48)))

    appear_boxes = [(188, 74, 214, 114), (234, 84, 263, 114), (285, 85, 314, 114)]
    for i, bx in enumerate(appear_boxes):
        save(f"tx_appear_{i}", *crop(tw, trgba, *bx, pad=1, align_bottom_size=(48, 48)))

    jump_boxes = [(335, 78, 363, 114), (387, 87, 419, 113)]
    for i, bx in enumerate(jump_boxes):
        save(f"tx_jump_{i}", *crop(tw, trgba, *bx, pad=1, align_bottom_size=(48, 48)))

    # Row 2: CHASE (2)
    chase_boxes = [(24, 138, 63, 158), (76, 138, 115, 158)]
    for i, bx in enumerate(chase_boxes):
        save(f"tx_chase_{i}", *crop(tw, trgba, *bx, pad=4, align_bottom_size=(48, 48)))

    # Row 3: FLY / SWOOP (4)
    fly_boxes = [(24, 194, 63, 214), (76, 194, 113, 214), (128, 194, 167, 214), (180, 194, 217, 214)]
    for i, bx in enumerate(fly_boxes):
        save(f"tx_fly_{i}", *crop(tw, trgba, *bx, pad=4, align_bottom_size=(48, 48)))

    # Row 4: LUNGE (4)
    lunge_boxes = [(39, 297, 73, 339), (89, 299, 125, 338), (138, 299, 173, 335), (182, 299, 224, 335)]
    for i, bx in enumerate(lunge_boxes):
        save(f"tx_lunge_{i}", *crop(tw, trgba, *bx, pad=1, align_bottom_size=(48, 48)))

    # Row 5: LOOP / GLITCH SPIN (5) — skip Sonic death frames right of x=279
    loop_boxes = [(34, 364, 68, 396), (85, 364, 119, 396), (136, 364, 170, 396), (187, 364, 221, 396), (238, 364, 272, 396)]
    for i, bx in enumerate(loop_boxes):
        save(f"tx_loop_{i}", *crop(tw, trgba, *bx, pad=1, align_bottom_size=(48, 48)))

    # Row 6: TAUNT A (5) — front view with dither + mono + eye flash
    taunt_a = [(32, 423, 61, 453), (83, 423, 112, 453), (135, 423, 164, 453), (186, 423, 215, 453), (250, 423, 279, 453)]
    for i, bx in enumerate(taunt_a):
        save(f"tx_taunt_a_{i}", *crop(tw, trgba, *bx, pad=1, align_bottom_size=(48, 48)))

    # Row 7: TAUNT B (8) — look-back / turn / creep (note: strip any label bleed above y=478 -> start y=482 for box 0 if needed)
    taunt_b = [
        (28, 478, 60, 510), (83, 478, 112, 510), (134, 478, 163, 510), (185, 478, 215, 514),
        (249, 478, 279, 510), (300, 478, 329, 510), (351, 478, 380, 510), (402, 478, 432, 514),
    ]
    for i, bx in enumerate(taunt_b):
        save(f"tx_taunt_b_{i}", *crop(tw, trgba, *bx, trim=True, pad=1, align_bottom_size=(48, 48)))

    # Row 8: TAUNT C (8) — menacing grin / crouch / dither (perfect for neck-snap!)
    taunt_c = [
        (31, 535, 65, 567), (82, 536, 115, 567), (133, 536, 167, 567), (183, 535, 218, 567),
        (249, 535, 283, 567), (300, 536, 333, 567), (351, 536, 385, 567), (401, 535, 436, 567),
    ]
    for i, bx in enumerate(taunt_c):
        save(f"tx_taunt_c_{i}", *crop(tw, trgba, *bx, pad=1, align_bottom_size=(48, 48)))

    # Row 9: DEATH / MELTDOWN (6)
    death_boxes = [
        (24, 597, 58, 629), (75, 597, 109, 629), (126, 597, 161, 629),
        (177, 596, 211, 629), (228, 592, 261, 629), (282, 581, 317, 629),
    ]
    for i, bx in enumerate(death_boxes):
        save(f"tx_death_{i}", *crop(tw, trgba, *bx, pad=1, align_bottom_size=(48, 52)))

    # --- Extract Background & Props from sprite_randomness_1 sheet ---
    # Blood ocean / dark clouds / grey jagged hills background: (19, 231, 523, 479) -> 504x248
    save("tx_bg_blood", *crop(bw, brgba, 19, 231, 523, 479))

    # Grey spike strip: find actual dense start row (skip stray 1-px dust at y=525..529)
    sy0 = 525
    while sy0 < 563 and sum(1 for x in range(40, 514) if brgba[(sy0 * bw + x) * 4 + 3] > 0) < 12:
        sy0 += 1
    save("tx_spikes", *crop(bw, brgba, 40, sy0, 514, 563))

    # Dead grey palm trees
    save("tx_palm_0", *crop(bw, brgba, 521, 102, 592, 202, trim=True))
    save("tx_palm_1", *crop(bw, brgba, 610, 65, 681, 221, trim=True))

    # Dead grey metallic flowers (4 distinct flowers: split middle cluster)
    # Inspect col gaps inside x=375..442
    col_has = [any(brgba[(y * bw + x) * 4 + 3] > 0 for y in range(130, 212)) for x in range(375, 442)]
    split_x = 408
    for i, v in enumerate(col_has):
        if not v and 22 <= i <= 45:
            split_x = 375 + i
            break
    save("tx_flower_0", *crop(bw, brgba, 332, 130, 361, 210, trim=True))
    save("tx_flower_1", *crop(bw, brgba, 375, 130, split_x, 211, trim=True))
    save("tx_flower_2", *crop(bw, brgba, split_x + 1, 130, 443, 211, trim=True))
    save("tx_flower_3", *crop(bw, brgba, 454, 156, 486, 212, trim=True))

    # Extra eerie severed tail / drone projectile sprite from randomness sheet row 1 (294,35,314,50)
    save("tx_tail_proj", *crop(bw, brgba, 294, 35, 314, 50, trim=True, pad=1))

    # Also build monochrome/glitch silhouette of tx_idle_0 for phantom illusions
    w0, h0, r0 = crop(tw, trgba, *idle_boxes[0], pad=1, align_bottom_size=(48, 48))
    save("tx_phantom_grey", w0, h0, make_grey_tint(r0, red_eyes=True))
    save("tx_phantom_fade", w0, h0, make_dither_fade(w0, h0, make_grey_tint(r0, red_eyes=True), 0.5))

    print(f"Extracted {len(saved)} Tails.exe sprites & BG assets into {OUT_DIR}")
    for n, w, h in saved:
        print(f"  {n}.png: {w}x{h}")


if __name__ == "__main__":
    main()
