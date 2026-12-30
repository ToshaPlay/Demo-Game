#!/usr/bin/env python3
"""Generate 12 crisp 16-bit pixel-art organ & bone overkill gib sprites for Gunsaw Rift.

Inspired by classic cartoon character organ sheets (Orsoniks / Gunsaw), adapted into
our own Sega Genesis 16-bit pixel-art style with Sovian yellow-blood lore tinting.
Outputs RGBA PNGs to Projekt/Assets/Sprites/gg_gib_*.png.
"""
import struct
import zlib
from pathlib import Path

OUT = Path("Projekt/Assets/Sprites")


def write_rgba_png(path: Path, w: int, h: int, pixels: bytes) -> None:
    def chunk(ctype: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", zlib.crc32(ctype + data) & 0xFFFFFFFF)

    raw = bytearray()
    stride = w * 4
    for y in range(h):
        raw.append(0)
        raw.extend(pixels[y * stride:(y + 1) * stride])
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def save_grid(name: str, rows: list[str], pal: dict[str, tuple[int, int, int, int]]) -> None:
    h = len(rows)
    w = len(rows[0])
    assert all(len(r) == w for r in rows), f"{name}: ragged row lengths {[len(r) for r in rows]}"
    buf = bytearray(w * h * 4)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                i = (y * w + x) * 4
                buf[i:i + 4] = bytes(pal[ch])
    write_rgba_png(OUT / f"{name}.png", w, h, bytes(buf))
    print(f"wrote {OUT / name}.png ({w}x{h})")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    # Unified dark outline (warm brownish-obsidian for organic Genesis contrast!)
    K = (34, 18, 22, 255)
    # Sovian yellow-blood accent
    Y = (255, 224, 52, 255)
    YH = (255, 250, 152, 255)
    YD = (186, 126, 10, 255)

    # 1. Brain lobe (squiggly amber-cream convolutions + dark seams)
    save_grid("gg_gib_brain", [
        ".....KKKKKKKK.....",
        "...KKHHHHHHHHKK...",
        "..KHHMMKHHKMMHHK..",
        ".KHMMMKMMMKMMHMHK.",
        "KHMMLKMMHHKMLKMHHK",
        "KMMKMMKMMMKMMKMMMK",
        "KMLMHHKMLMKHHMMLMK",
        "KDMKMMKDDDKMMKMMDK",
        ".KDDKMLMKMMKMLKDK.",
        ".KDDDMKDDDDKMMDDK.",
        "..KKDDDMKMMKDDKK..",
        "...KKKDDDDDDKKK...",
        "......KKKKKK......",
        "..................",
    ], {
        "K": K,
        "H": (252, 232, 164, 255),
        "M": (228, 186, 98, 255),
        "L": (184, 134, 56, 255),
        "D": (132, 86, 36, 255),
    })

    # 2. Heart (stylized aortic tubes, warm coral-amber Sovian hue + yellow blood glint)
    save_grid("gg_gib_heart", [
        "....KK..KK......",
        "...KTTKKTTKK....",
        "...KTK..KTHTK...",
        "..KKKK..KHHKK...",
        ".KDDDDKKHHTTTK..",
        "KDDMMMHKKHHTMMK.",
        "KDMMHWWYMMMTMMMK",
        "KDMMHWYMMMMMMDDK",
        "KDDMMMMMMMDDDDK.",
        ".KDDMMMMMMDDDDK.",
        "..KDDMMMMDDDDK..",
        "...KDDMMDDCDK...",
        "....KDDDDDDK....",
        ".....KDDDDK.....",
        "......KKKK......",
        "................",
    ], {
        "K": K,
        "T": (198, 118, 66, 255),
        "H": (252, 178, 92, 255),
        "M": (214, 108, 48, 255),
        "D": (146, 56, 28, 255),
        "C": (108, 38, 18, 255),
        "W": YH,
        "Y": Y,
    })

    # 3. Kidney (iconic sage-green bean — drawn behind other organs!)
    save_grid("gg_gib_kidney", [
        "...KKKK...",
        "..KLLLLK..",
        ".KLWWLLGK.",
        ".KLWLLGGK.",
        "KLLGLGGDK.",
        "KLLGGGGK..",
        "KLLGGGGDK.",
        ".KLGGGGDK.",
        ".KGGDGDDK.",
        "..KGDDDDK.",
        "..KDDDDK..",
        "...KKKK...",
        "..........",
        "..........",
    ], {
        "K": (18, 30, 18, 255),
        "W": (198, 240, 172, 255),
        "L": (128, 192, 106, 255),
        "G": (82, 142, 70, 255),
        "D": (44, 88, 42, 255),
    })

    # 4. Lungs (arched paired tan-ochre lobes + central trachea)
    save_grid("gg_gib_lungs", [
        "........KKKK........",
        ".....KKKTTTTKKK.....",
        "...KKMMKTKKTKMMKK...",
        "..KMMHHMKKKKMHHMMK..",
        ".KMMHWWMMKKMMWWHMMK.",
        ".KMMHMMMMKKMMMMHMMK.",
        "KMMMMLMMLKKLMMLMMMMK",
        "KMMDMLLMDKKDMLLMDMMK",
        "KMMDDLLDDKKDDLLDDMMK",
        ".KDDDDDDK..KDDDDDDK.",
        "..KDDDDK....KDDDDK..",
        "...KKKK......KKKK...",
        "....................",
        "....................",
    ], {
        "K": K,
        "T": (214, 190, 148, 255),
        "W": (244, 214, 166, 255),
        "H": (204, 162, 118, 255),
        "M": (162, 120, 82, 255),
        "L": (132, 92, 62, 255),
        "D": (92, 58, 40, 255),
    })

    # 5. Liver (bronze-brown asymmetric wedge lobe)
    save_grid("gg_gib_liver", [
        "......KKKKKK....",
        "....KKMMMMMMKK..",
        "..KKHHWWMMMMMMK.",
        ".KHHWWMMMMMMMMDK",
        "KHHMMMMMMMMDDCDK",
        "KMMMMMMMMDDDCDDK",
        "KMMDDDDDDDDCDDK.",
        ".KDDDDDDDDDDKK..",
        "..KKDDDDDDKK....",
        "....KKKKKK......",
        "................",
        "................",
    ], {
        "K": K,
        "W": (196, 152, 96, 255),
        "H": (158, 108, 62, 255),
        "M": (122, 76, 40, 255),
        "D": (82, 48, 26, 255),
        "C": (54, 30, 16, 255),
    })

    # 6. Spleen / organ sack (pale ochre-cream oval with warm sheen)
    save_grid("gg_gib_spleen", [
        "......KKKK....",
        "....KKWWWWKK..",
        "...KWWLLLWWLK.",
        "..KWWLLLLLLLLK",
        "..KWLWLLLLMDLK",
        ".KWWLLLLLMMDDK",
        ".KWWLLLLMMDDDK",
        ".KWLLLLMMMDCDK",
        ".KLLLLMMMCDCK.",
        "..KLLMMMCDCK..",
        "..KMMMMCDCK...",
        "...KMMCCCK....",
        "....KKKKK.....",
        "..............",
        "..............",
        "..............",
    ], {
        "K": K,
        "W": (244, 232, 198, 255),
        "L": (212, 190, 148, 255),
        "M": (170, 142, 102, 255),
        "D": (130, 102, 68, 255),
        "C": (92, 68, 44, 255),
    })

    # 7. Intestine (coiled looping peach-gold tubular mass)
    save_grid("gg_gib_intestine", [
        "..KKKKK..KKKKK..",
        ".KWWMMMK.KMMWWK.",
        "KWMMKMMKKMMKMMWK",
        "KMMKDDMMMMDDKMMK",
        ".KMKMMWWWWMMKMK.",
        ".KKDMMKDDKMMDKK.",
        "KWMMKMMWWMMKMMWK",
        "KMMKDDMMMMDDKMMK",
        ".KMMKMMKKMMKMMK.",
        "..KKDDMKKMDDKK..",
        "...KKDDDDDDKK...",
        ".....KKKKKK.....",
        "................",
        "................",
    ], {
        "K": K,
        "W": (252, 214, 152, 255),
        "M": (232, 162, 102, 255),
        "D": (166, 98, 52, 255),
    })

    # 8. Stomach (curved J-shaped pale yellow-cream sac)
    save_grid("gg_gib_stomach", [
        "...KKKK.......",
        "...KWWK.......",
        "...KWLK.......",
        "..KWWLK..KKK..",
        ".KWWLLKKKWWWK.",
        "KWWLLLLLWWLLMK",
        "KWWLLLLLLLMMMK",
        "KWLWWWWLLMMDDK",
        ".KWWLLLLMMDDK.",
        ".KWWLLLMMDDK..",
        "..KWWLMMDDK...",
        "...KMMMDDK....",
        "....KDDDK.....",
        ".....KKK......",
        "..............",
        "..............",
    ], {
        "K": K,
        "W": (254, 244, 196, 255),
        "L": (232, 206, 134, 255),
        "M": (188, 154, 84, 255),
        "D": (132, 98, 46, 255),
    })

    # 9. Rib / jaw bone segment (ivory curved arc)
    save_grid("gg_gib_rib", [
        "..KKKKKKKKKK..",
        ".KWWWWWWWWWLLK",
        "KWWLLKKKLLLMDK",
        "KWLK....KLMDDK",
        "KMDK.....KDDK.",
        ".KK.......KK..",
        "..............",
        "..............",
    ], {
        "K": (36, 30, 44, 255),
        "W": (250, 246, 232, 255),
        "L": (214, 206, 186, 255),
        "M": (176, 166, 146, 255),
        "D": (128, 118, 108, 255),
    })

    # 10. Skull / bone fragment (cracked ivory shard)
    save_grid("gg_gib_skull_chip", [
        "...KKKKKK...",
        ".KKWWWWLLKK.",
        "KWWWWWWLLMDK",
        "KWWLKWWLLMDD",
        "KWLKKLLMMDDK",
        ".KLLKMMDDKK.",
        "..KMMDDDKK..",
        "...KKKKKK...",
        "............",
        "............",
    ], {
        "K": (36, 30, 44, 255),
        "W": (252, 248, 236, 255),
        "L": (216, 206, 184, 255),
        "M": (178, 166, 144, 255),
        "D": (126, 114, 98, 255),
    })

    # 11. Gore chunk (bright yellow-gold Sovian tissue glob!)
    save_grid("gg_gib_gore", [
        "..KKKK..",
        ".KHYYYK.",
        "KHWWYYDK",
        "KYYYYYDK",
        "KYYDDCDK",
        ".KDDDDK.",
        "..KKKK..",
        "........",
    ], {
        "K": (58, 34, 4, 255),
        "W": (255, 255, 206, 255),
        "H": YH,
        "Y": Y,
        "D": YD,
        "C": (122, 76, 6, 255),
    })

    # 12. Bone chip (tiny crisp pale-lavender pixel bone shard!)
    save_grid("gg_gib_bone", [
        ".KK..KK.",
        "KWWKKWLK",
        ".KWWWWK.",
        "..KLLK..",
        ".KWLLMK.",
        "KLMKKMLK",
        ".KK..KK.",
        "........",
    ], {
        "K": (42, 34, 58, 255),
        "W": (252, 250, 255, 255),
        "L": (214, 206, 232, 255),
        "M": (162, 152, 184, 255),
    })


if __name__ == "__main__":
    main()
