#!/usr/bin/env python3
"""Generate crisp 16-bit Sega Genesis-style pixel-art enemy projectile sprites for Gunsaw Rift.

Creates 14 RGBA PNGs (7 projectile types x 2 animation frames) in Projekt/Assets/Sprites/:
  gg_proj_bullet_{0,1}.png   16x10  Sleek horizontal energy bolt (pointing +X)
  gg_proj_shadow_{0,1}.png   16x12  Razor crescent void wave (pointing +X)
  gg_proj_heavy_{0,1}.png    16x16  Spiked 16-bit plasma cannon orb
  gg_proj_frost_{0,1}.png    16x12  Faceted cyan cryo-spear shard (pointing +X)
  gg_proj_web_{0,1}.png      16x16  Tangled spider-silk bola orb
  gg_proj_acid_{0,1}.png     14x14  Bubbling toxic bio-slime glob
  gg_proj_parry_{0,1}.png    16x16  Spinning Sonic-style cyan parry star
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
    assert all(len(r) == w for r in rows), f"{name}: ragged rows"
    buf = bytearray(w * h * 4)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                idx = (y * w + x) * 4
                buf[idx:idx + 4] = bytes(pal[ch])
    write_rgba_png(OUT / f"{name}.png", w, h, bytes(buf))
    print(f"wrote {OUT / name}.png ({w}x{h})")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)

    # 1. BULLET — classic Sonic/Streets-of-Rage high-velocity energy dart (+X)
    bul_pal = {
        "K": (20, 8, 28, 255),     # dark genesis outline
        "R": (204, 34, 52, 255),   # crimson tail
        "O": (255, 118, 32, 255),  # orange ramp
        "Y": (255, 224, 68, 255),  # golden body
        "W": (255, 252, 232, 255), # white specular core
    }
    save_grid("gg_proj_bullet_0", [
        "................",
        ".........KKK....",
        ".....KKKKOYYKK..",
        "..KKKRROOYYWWYK.",
        ".KRRROOYYWWWWWWK",
        ".KRRROOYYWWWWWWK",
        "..KKKRROOYYWWYK.",
        ".....KKKKOYYKK..",
        ".........KKK....",
        "................",
    ], bul_pal)
    save_grid("gg_proj_bullet_1", [
        "................",
        "........KKKK....",
        "...KKKKOOYYYK...",
        ".KKRRROOYWWWWYK.",
        "KOOYYYWWWWWWWWWK",
        "KOOYYYWWWWWWWWWK",
        ".KKRRROOYWWWWYK.",
        "...KKKKOOYYYK...",
        "........KKKK....",
        "................",
    ], bul_pal)

    # 2. SHADOW — razor magenta-violet Genesis energy crescent (+X)
    shd_pal = {
        "K": (18, 4, 30, 255),
        "D": (108, 24, 168, 255),
        "M": (214, 52, 235, 255),
        "P": (255, 148, 246, 255),
        "W": (255, 242, 255, 255),
    }
    save_grid("gg_proj_shadow_0", [
        "....KKKKKK......",
        "...KDDMMMPKK....",
        "....KDMMMPWWK...",
        ".....KDMMMPWWK..",
        "......KDMMPWWWK.",
        ".......KDMMPWWWK",
        ".......KDMMPWWWK",
        "......KDMMPWWWK.",
        ".....KDMMMPWWK..",
        "....KDMMMPWWK...",
        "...KDDMMMPKK....",
        "....KKKKKK......",
    ], shd_pal)
    save_grid("gg_proj_shadow_1", [
        "...KKKKKKK......",
        "..KDDMMMPPKK....",
        "...KDMMPWWWWK...",
        "....KDMPWWWWWK..",
        ".....KDMPWWWWWK.",
        "......KDMPWWWWWK",
        "......KDMPWWWWWK",
        ".....KDMPWWWWWK.",
        "....KDMPWWWWWK..",
        "...KDMMPWWWWK...",
        "..KDDMMMPPKK....",
        "...KKKKKKK......",
    ], shd_pal)

    # 3. HEAVY — chunky 16-bit Genesis spiked plasma/fire orb (Gunstar Heroes style!)
    hvy_pal = {
        "K": (28, 6, 14, 255),
        "D": (148, 24, 34, 255),
        "R": (228, 58, 34, 255),
        "O": (255, 148, 34, 255),
        "Y": (255, 232, 82, 255),
        "W": (255, 254, 236, 255),
    }
    save_grid("gg_proj_heavy_0", [
        "......K..K......",
        ".....KRKKRK.....",
        "...KKROYYORKK...",
        "..KRROYYYYORRK..",
        ".KDDROYWYWYRDDK.",
        ".KRROYWYYWYORRK.",
        "KROOYWWWWWWYOORK",
        "KROOYWWWWWYYOORK",
        ".KRROYWYYYYORRK.",
        ".KDDROYYYYORDDK.",
        "..KRROOYYOORRK..",
        "...KKRROORRK.K..",
        ".....KDKKDK.....",
        "......K..K......",
        "................",
        "................",
    ], hvy_pal)
    save_grid("gg_proj_heavy_1", [
        ".......KK.......",
        "....KKKOOKKK....",
        "..KKRROYYORRKK..",
        ".KDDROYYYYORDDK.",
        ".KROOYWWWWYOORK.",
        "KROOYWWWWWYYOORK",
        "KOYYWWWWWWWWYYOK",
        "KOYYWWWWWWWWYYOK",
        "KROOYWWWWWWYOORK",
        ".KROOYWWWWYOORK.",
        ".KDDROYYYYORDDK.",
        "..KKRROYYORRKK..",
        "....KKKDDKKK....",
        ".......KK.......",
        "................",
        "................",
    ], hvy_pal)

    # 4. FROST — faceted 16-bit cyan ice spear crystal (+X)
    ice_pal = {
        "K": (10, 28, 56, 255),
        "B": (34, 118, 214, 255),
        "C": (82, 224, 255, 255),
        "L": (182, 246, 255, 255),
        "W": (255, 255, 255, 255),
    }
    save_grid("gg_proj_frost_0", [
        "................",
        ".......K........",
        "....KKCLKKK.....",
        "..KKBCCCCLLKK...",
        ".KBBCLLLWWWWLK..",
        "KBBCLLWWWWWWWWWK",
        "KBBCLLLWWWWWWLK.",
        "..KKBCCCCLLKKK..",
        "....KKBCLK......",
        ".......K........",
        "................",
        "................",
    ], ice_pal)
    save_grid("gg_proj_frost_1", [
        "........K.......",
        ".....KKLLKK.....",
        "...KKCCLLWWKK...",
        ".KKBBCCLLWWWWKK.",
        "KBBCLLLWWWWWWWWK",
        "KBBCLLLWWWWWWWWK",
        ".KKBBCCLLWWWWKK.",
        "...KKCCBBLLKK...",
        ".....KKBCKK.....",
        "........K.......",
        "................",
        "................",
    ], ice_pal)

    # 5. WEB — crisp pixel-art tangled spider-silk bola orb
    web_pal = {
        "K": (42, 34, 62, 255),
        "G": (146, 138, 178, 255),
        "S": (212, 214, 240, 255),
        "W": (252, 252, 255, 255),
    }
    save_grid("gg_proj_web_0", [
        "K...KK....KK...K",
        ".K.KWWK..KWWK.K.",
        "..KWSSWKKWSSWK..",
        ".KWSGGWWWWGGSWK.",
        "KWSGWGSSSSGWGWSK",
        ".KWSGWKGGKWGWSK.",
        "..KSSWKWKWSWSSK.",
        "..KGSWKKKKWSGSK.",
        "..KSSWKWKWSWSSK.",
        ".KWSGWKGGKWGWSK.",
        "KWSGWGSSSSGWGWSK",
        ".KWSGGWWWWGGSWK.",
        "..KWSSWKKWSSWK..",
        ".K.KWWK..KWWK.K.",
        "K...KK....KK...K",
        "................",
    ], web_pal)
    save_grid("gg_proj_web_1", [
        "..K..KK..KK..K..",
        ".KWKKWSKKWSKKWK.",
        "KWSWWGWWWWGWWWSK",
        ".KGGSWSSSSWSGGK.",
        "KKWSGWWKKWWGSWKK",
        ".KWSGKWGGWKGSWK.",
        "..KWSWKWWKWSWK..",
        "..KSSWKKKKWSSK..",
        "..KWSWKWWKWSWK..",
        ".KWSGKWGGWKGSWK.",
        "KKWSGWWKKWWGSWKK",
        ".KGGSWSSSSWSGGK.",
        "KWSWWGWWWWGWWWSK",
        ".KWKKWSKKWSKKWK.",
        "..K..KK..KK..K..",
        "................",
    ], web_pal)

    # 6. ACID — bubbling toxic bio-slime orb
    acd_pal = {
        "K": (18, 34, 8, 255),
        "D": (62, 138, 18, 255),
        "G": (146, 232, 24, 255),
        "L": (222, 255, 92, 255),
        "W": (250, 255, 212, 255),
    }
    save_grid("gg_proj_acid_0", [
        "..............",
        "....KKKKKK....",
        "...KDGGGGDK...",
        "..KDGWWLGGDK..",
        ".KDGWWLLLLGDK.",
        ".KDGGLLLLGGDK.",
        ".KDGGLLLLGGDK.",
        "..KDDGGGGDDK..",
        "..K.KDDDDK.K..",
        ".KGK..KK..KGK.",
        "..K........K..",
        "..............",
        "..............",
        "..............",
    ], acd_pal)
    save_grid("gg_proj_acid_1", [
        "..............",
        ".....KKKK.....",
        "...KKGGGGKK...",
        "..KDGGLLGGDK..",
        ".KDGGWWLLGGDK.",
        ".KDGWWLLLLGDK.",
        ".KDGGLLLLGGDK.",
        ".KDGGGLLGGDDK.",
        "..KDDGGGGDDK..",
        "...KKKDDKKK...",
        "..KGK....K.K..",
        "...K......K...",
        "..............",
        "..............",
    ], acd_pal)

    # 7. PARRY — radiant electric Sonic cyan spinning star!
    pry_pal = {
        "K": (8, 30, 68, 255),
        "B": (34, 152, 255, 255),
        "C": (98, 242, 255, 255),
        "W": (255, 255, 255, 255),
    }
    save_grid("gg_proj_parry_0", [
        ".......KK.......",
        "......KCCK......",
        "......KWWK......",
        ".....KCWWCK.....",
        "...KKBCWWCBKK...",
        ".KKBBCWWWWCBBKK.",
        "KCCCWWWWWWWWCCCK",
        "KCCCWWWWWWWWCCCK",
        ".KKBBCWWWWCBBKK.",
        "...KKBCWWCBKK...",
        ".....KCWWCK.....",
        "......KWWK......",
        "......KCCK......",
        ".......KK.......",
        "................",
        "................",
    ], pry_pal)
    save_grid("gg_proj_parry_1", [
        ".KK..........KK.",
        "KCCK........KCCK",
        ".KWWK..KK..KWWK.",
        "..KWWKKBBKKWWK..",
        "...KWCWWWWCWK...",
        "...KBWWWWWWBK...",
        "..KBCWWWWWWCBK..",
        "..KBCWWWWWWCBK..",
        "...KBWWWWWWBK...",
        "...KWCWWWWCWK...",
        "..KWWKKBBKKWWK..",
        ".KWWK..KK..KWWK.",
        "KCCK........KCCK",
        ".KK..........KK.",
        "................",
        "................",
    ], pry_pal)


if __name__ == "__main__":
    main()
