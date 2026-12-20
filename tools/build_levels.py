#!/usr/bin/env python3
"""Single-source-of-truth level builder (v2: reworked levels, verified oranges, power-ups, per-level BGM).

Generates:
  - web/levels.json (for the HTML5 Canvas live preview)
  - Projekt/Levels/level_1.tscn .. level_4.tscn (real Godot 4.1 scenes)
  - Projekt/Levels/2d_map.tscn (mirrors level_1.tscn for backwards compatibility)
"""

import json
import math
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WEB_DIR = os.path.join(ROOT, "web")
LEVELS_DIR = os.path.join(ROOT, "Projekt", "Levels")
os.makedirs(WEB_DIR, exist_ok=True)
os.makedirs(LEVELS_DIR, exist_ok=True)

TILE = 16

# TileSet atlas coordinates in Sewers.png (16 cols x 4 rows of 16x16)
T_STONE = (1, 0)
T_MOSS = (2, 0)
T_WHITE = (4, 0)
T_DOOR = (5, 0)
T_ARCH = (6, 0)
T_SPORES = (9, 0)
T_PIPE = (12, 0)
T_SCAFFOLD = (13, 0)
T_WOOD = (14, 0)
T_VINES = (15, 0)

T_GRATE_GREEN = (1, 1)
T_GRATE_ORANGE = (3, 1)
T_GRATE_GOLD = (5, 1)
T_SLIME = (8, 1)
T_GRATE_PURPLE = (11, 1)
T_SIGN = (13, 1)
T_GRATE_RED = (14, 1)

T_GRATE_BLUE = (0, 2)
T_GARGOYLE = (3, 2)
T_GARGOYLE_W = (4, 2)
T_GRATE_CYAN = (7, 2)
T_BOOK = (9, 2)
T_BARREL = (10, 2)
T_CASTLE_LIP = (13, 2)
T_HANG_MOSS = (14, 2)


class LevelBuilder:
    def __init__(self, idx, name_ru, subtitle_ru, bgm_name, width, height, bg_tint, overlay_color, is_boss=False, bg_style="jungle"):
        self.idx = idx
        self.name_ru = name_ru
        self.subtitle_ru = subtitle_ru
        self.bgm_name = bgm_name
        self.width = width
        self.height = height
        self.bg_tint = bg_tint
        self.overlay_color = overlay_color
        self.is_boss = is_boss
        self.bg_style = bg_style
        self.solid = {}
        self.decor = {}
        self.spawn = (3, height - 4)
        self.goal = (width - 5, height - 4)
        self.oranges = []
        self.enemies = []
        self.spikes = []
        self.springs = []
        self.checkpoints = []
        self.hearts = []
        self.keys = []
        self.powerups = []   # dicts: kind (shield|speed|magnet|feather|oneup), x, y
        self.gates = []
        self.platforms = []
        self.crumbles = []
        self.boss_arena = None

    def fill_solid(self, x0, y0, x1, y1, tile):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if 0 <= x < self.width and 0 <= y < self.height:
                    self.solid[(x, y)] = tile

    def put_decor(self, x, y, tile):
        if 0 <= x < self.width and 0 <= y < self.height:
            self.decor[(x, y)] = tile

    def orange_arc(self, x0, x1, base_y, peak_dy=1.6, count=None):
        if count is None:
            count = max(2, int(round(x1 - x0)) + 1)
        for i in range(count):
            t = i / (count - 1) if count > 1 else 0.5
            x = x0 + (x1 - x0) * t
            y = base_y - peak_dy * (4 * t * (1 - t))
            self.oranges.append((round(x, 2), round(y, 2)))

    def orange_line(self, x0, x1, y, step=1.5):
        x = x0
        while x <= x1 + 0.001:
            self.oranges.append((round(x, 2), round(float(y), 2)))
            x += step

    def add_spikes(self, x0, x1, y):
        for x in range(x0, x1 + 1):
            self.spikes.append((x, y))

    def add_crumbles(self, x0, x1, y):
        for x in range(x0, x1 + 1):
            self.crumbles.append((x, y))

    def add_powerup(self, kind, x, y):
        self.powerups.append({"kind": kind, "x": float(x), "y": float(y)})

    def add_enemy(self, etype, x, y, patrol_left, patrol_right, speed=None):
        defaults = {
            "red":  {"hp": 1, "speed": 48, "chase_speed": 74, "score": 100},
            "axe":  {"hp": 2, "speed": 42, "chase_speed": 68, "score": 250},
            "bat":  {"hp": 1, "speed": 58, "chase_speed": 58, "score": 150},
            "boss": {"hp": 5, "speed": 62, "chase_speed": 148, "score": 1000},
        }
        d = defaults[etype]
        self.enemies.append({
            "type": etype,
            "x": x,
            "y": y,
            "min_x": patrol_left,
            "max_x": patrol_right,
            "hp": d["hp"],
            "speed": speed if speed is not None else d["speed"],
            "chase_speed": d["chase_speed"],
            "score": d["score"],
        })

    def add_gunsaw(self, species, x, y, patrol_left, patrol_right):
        stats = {
            "experiment": (2, 46, 70),
            "albino":     (2, 34, 54),
            "orange":     (4, 38, 58),
            "milky":      (2, 54, 80),
            "leapy":      (2, 64, 92),
            "chompy":     (3, 42, 68),
            "roza":       (2, 50, 74),
            "voyager":    (2, 58, 88),
            "baron":      (5, 32, 50),
            "chik":       (2, 58, 82),
            "crystal":    (3, 46, 70),
            "velvet":     (3, 48, 76),
            "icke":       (3, 58, 94),
            "shelly":     (5, 26, 42),
            "dune":       (3, 56, 86),
        }
        hp, spd, chase = stats[species]
        self.enemies.append({
            "type": "gunsaw",
            "species": species,
            "x": x,
            "y": y,
            "min_x": patrol_left,
            "max_x": patrol_right,
            "hp": hp,
            "speed": spd,
            "chase_speed": chase,
            "score": 120 + hp * 40,
        })

    def add_borders(self, wall_tile=T_STONE):
        self.fill_solid(0, 0, 0, self.height - 1, wall_tile)
        self.fill_solid(self.width - 1, 0, self.width - 1, self.height - 1, wall_tile)

    def to_dict(self):
        return {
            "index": self.idx,
            "name": self.name_ru,
            "subtitle": self.subtitle_ru,
            "bgm": self.bgm_name,
            "width": self.width,
            "height": self.height,
            "tileSize": TILE,
            "bgTint": self.bg_tint,
            "overlayColor": self.overlay_color,
            "bgStyle": self.bg_style,
            "isBoss": self.is_boss,
            "spawn": {"x": self.spawn[0] * TILE + 8, "y": self.spawn[1] * TILE},
            "goal": {"x": self.goal[0] * TILE + 8, "y": self.goal[1] * TILE},
            "solid": [[x, y, ax, ay] for (x, y), (ax, ay) in sorted(self.solid.items())],
            "decor": [[x, y, ax, ay] for (x, y), (ax, ay) in sorted(self.decor.items())],
            "oranges": [{"x": round(x * TILE + 8), "y": round(y * TILE + 8)} for x, y in self.oranges],
            "enemies": [
                {
                    **e,
                    "x": e["x"] * TILE + 8,
                    "y": e["y"] * TILE,
                    "min_x": e["min_x"] * TILE + 8,
                    "max_x": e["max_x"] * TILE + 8,
                }
                for e in self.enemies
            ],
            "spikes": [{"x": x * TILE, "y": y * TILE} for x, y in self.spikes],
            "springs": [{"x": x * TILE + 8, "y": y * TILE + 8} for x, y in self.springs],
            "checkpoints": [{"x": x * TILE + 8, "y": y * TILE + 16} for x, y in self.checkpoints],
            "hearts": [{"x": x * TILE + 8, "y": y * TILE + 8} for x, y in self.hearts],
            "keys": [{"x": x * TILE + 8, "y": y * TILE + 8} for x, y in self.keys],
            "powerups": [
                {"kind": pw["kind"], "x": round(pw["x"] * TILE + 8), "y": round(pw["y"] * TILE + 8)}
                for pw in self.powerups
            ],
            "gates": [
                {
                    "x": g["x"] * TILE + 8,
                    "y": g["y"] * TILE + 16,
                    "heightTiles": g["height_tiles"],
                    "trigger": g["trigger"],
                }
                for g in self.gates
            ],
            "platforms": [
                {
                    "x": p["x"] * TILE + 24,
                    "y": p["y"] * TILE + 6,
                    "end_x": p["end_x"] * TILE + 24,
                    "end_y": p["end_y"] * TILE + 6,
                    "speed": p["speed"],
                }
                for p in self.platforms
            ],
            "crumbles": [{"x": x * TILE + 8, "y": y * TILE + 8} for x, y in self.crumbles],
            "bossArena": (
                {"x0": self.boss_arena["x0"] * TILE, "x1": self.boss_arena["x1"] * TILE}
                if self.boss_arena else None
            ),
        }

    def ascii_preview(self):
        grid = [["." for _ in range(self.width)] for _ in range(self.height)]
        for (x, y) in self.solid:
            grid[y][x] = "#"
        for (x, y) in self.spikes:
            grid[y][x] = "^"
        for (x, y) in self.springs:
            grid[y][x] = "S"
        for (x, y) in self.crumbles:
            grid[y][x] = "="
        for (x, y) in self.checkpoints:
            grid[y][x] = "C"
        for (x, y) in self.hearts:
            grid[int(round(y))][int(round(x))] = "+"
        for (x, y) in self.keys:
            grid[int(round(y))][int(round(x))] = "K"
        for pw in self.powerups:
            ch = {"shield": "D", "speed": "V", "magnet": "M", "feather": "F", "oneup": "1"}[pw["kind"]]
            ix, iy = int(round(pw["x"])), int(round(pw["y"]))
            if 0 <= ix < self.width and 0 <= iy < self.height:
                grid[iy][ix] = ch
        for g in self.gates:
            for dy in range(g["height_tiles"]):
                grid[g["y"] - dy][g["x"]] = "G"
        for x, y in self.oranges:
            ix, iy = int(round(x)), int(round(y))
            if 0 <= ix < self.width and 0 <= iy < self.height and grid[iy][ix] == ".":
                grid[iy][ix] = "o"
        for e in self.enemies:
            ch = {"red": "E", "axe": "A", "bat": "B", "boss": "X", "gunsaw": "W"}[e["type"]]
            if 0 <= e["y"] - 1 < self.height:
                grid[e["y"] - 1][e["x"]] = ch
        grid[self.spawn[1] - 1][self.spawn[0]] = "P"
        grid[self.goal[1] - 1][self.goal[0]] = "O"
        lines = [f"=== Level {self.idx}: {self.name_ru} ({self.width}x{self.height}) | bgm={self.bgm_name} oranges={len(self.oranges)} powerups={len(self.powerups)} enemies={len(self.enemies)} ==="]
        for y, row in enumerate(grid):
            lines.append(f"{y:2d}: {''.join(row)}")
        return "\n".join(lines)


def build_level_1():
    lv = LevelBuilder(
        1,
        "Руины Джунглей",
        "Начало приключения",
        "level1",
        80, 22,
        bg_tint=[1.0, 1.0, 1.0, 1.0],
        overlay_color=[0.0, 0.0, 0.0, 0.0],
        bg_style="jungle",
    )
    lv.add_borders(T_MOSS)
    # Start courtyard (1..14)
    lv.fill_solid(1, 18, 14, 21, T_STONE)
    lv.fill_solid(1, 18, 14, 18, T_MOSS)
    lv.put_decor(2, 17, T_DOOR)
    lv.put_decor(5, 17, T_SIGN)
    lv.put_decor(1, 16, T_VINES)
    lv.spawn = (3, 17)
    lv.orange_line(6, 10, 16.5, step=1.3)

    # Gap 15..17 (3 tiles) -> Bridge 18..31
    lv.fill_solid(18, 17, 31, 21, T_STONE)
    lv.fill_solid(18, 17, 31, 17, T_MOSS)
    lv.orange_arc(14, 18, 16.4, peak_dy=1.3, count=5)
    lv.put_decor(21, 16, T_VINES)
    lv.put_decor(28, 16, T_BARREL)
    lv.add_enemy("red", 25, 17, 19, 30)

    # Overhead wooden bonus ledge with Feather (Triple Jump!)
    lv.fill_solid(22, 14, 27, 14, T_WOOD)
    lv.put_decor(22, 15, T_SCAFFOLD)
    lv.put_decor(27, 15, T_SCAFFOLD)
    lv.orange_line(22.5, 25.5, 12.6, step=1.0)
    lv.add_powerup("feather", 26.8, 12.6)

    # Elevated white stone ruin 32..39 with Spring to secret canopy!
    lv.fill_solid(32, 15, 39, 21, T_STONE)
    lv.fill_solid(32, 15, 39, 15, T_WHITE)
    lv.fill_solid(32, 16, 39, 16, T_CASTLE_LIP)
    lv.put_decor(35, 14, T_GARGOYLE)
    lv.springs.append((33, 14))
    # Secret high canopy ledge (35..46, y=8) — unobstructed spring launch from x=33!
    lv.fill_solid(35, 8, 46, 8, T_WOOD)
    lv.orange_line(36, 42, 6.8, step=1.2)
    lv.hearts.append((43.5, 6.8))
    lv.add_powerup("oneup", 45.2, 6.8)

    # Magnet right before spike pit!
    lv.add_powerup("magnet", 38.2, 13.6)

    # Spike pit 40..49 with wooden stepping islands
    lv.fill_solid(40, 20, 49, 21, T_STONE)
    lv.add_spikes(40, 49, 19)
    lv.fill_solid(41, 16, 43, 16, T_WOOD)
    lv.fill_solid(46, 15, 48, 15, T_WOOD)
    lv.orange_line(41, 43, 14.6, step=1.0)
    lv.orange_line(46, 48, 13.6, step=1.0)

    # Checkpoint Sanctuary 50..57
    lv.fill_solid(50, 15, 57, 21, T_STONE)
    lv.fill_solid(50, 15, 57, 15, T_MOSS)
    lv.put_decor(51, 14, T_SIGN)
    lv.checkpoints.append((53, 14))
    lv.add_powerup("shield", 55.5, 13.6)

    # Descent bridge + two Red Knights + wooden bonus arch
    lv.fill_solid(58, 17, 69, 21, T_STONE)
    lv.fill_solid(58, 17, 69, 17, T_MOSS)
    lv.add_enemy("red", 64, 17, 59, 68)
    lv.put_decor(60, 16, T_ARCH)
    lv.fill_solid(61, 14, 66, 14, T_WOOD)
    lv.add_enemy("red", 63, 14, 61, 66)
    lv.orange_line(61.5, 65.5, 12.6, step=1.0)

    # Final Temple Ascent 70..78
    lv.fill_solid(70, 15, 72, 21, T_WHITE)
    lv.fill_solid(73, 13, 78, 21, T_STONE)
    lv.fill_solid(73, 13, 78, 13, T_WHITE)
    lv.orange_line(70.5, 72, 13.6, step=1.5)
    lv.put_decor(76, 12, T_ARCH)
    lv.fill_solid(73, 9, 78, 9, T_WHITE)
    lv.goal = (76, 12)
    return lv


def build_level_2():
    lv = LevelBuilder(
        2,
        "Забытая Канализация",
        "Холодные подземелья",
        "level2",
        88, 24,
        bg_tint=[0.66, 0.84, 0.94, 1.0],
        overlay_color=[0.04, 0.14, 0.24, 0.34],
        bg_style="sewers",
    )
    lv.add_borders(T_STONE)

    # Start tunnel 1..11
    lv.fill_solid(1, 19, 11, 23, T_STONE)
    lv.fill_solid(1, 19, 11, 19, T_CASTLE_LIP)
    lv.put_decor(2, 18, T_ARCH)
    lv.put_decor(5, 18, T_PIPE)
    lv.put_decor(7, 18, T_SIGN)
    lv.put_decor(9, 18, T_BARREL)
    lv.spawn = (3, 18)
    lv.orange_line(6, 10, 17.6, step=1.3)

    # Crumbling Stone Bridge over spikes (12..21) — comfortable 1-tile spacing!
    lv.fill_solid(12, 22, 21, 23, T_STONE)
    lv.add_spikes(12, 21, 21)
    lv.add_crumbles(13, 14, 19)
    lv.add_crumbles(16, 17, 18)
    lv.add_crumbles(19, 20, 17)
    lv.orange_line(13, 14, 17.6, step=1.0)
    lv.orange_line(16, 17, 16.6, step=1.0)
    lv.orange_line(19, 20, 15.6, step=1.0)

    # Stone sewer pier 22..29 with Red Knight + Magnet power-up
    lv.fill_solid(22, 17, 29, 23, T_STONE)
    lv.put_decor(24, 16, T_GRATE_GREEN)
    lv.put_decor(27, 16, T_PIPE)
    lv.add_enemy("red", 25, 17, 23, 28)
    lv.add_powerup("magnet", 28.0, 15.6)

    # Wide trench 30..43 with horizontal MOVING PLATFORM + tightly aligned reachable oranges!
    lv.fill_solid(30, 22, 43, 23, T_STONE)
    lv.add_spikes(30, 43, 21)
    lv.platforms.append({"x": 31, "y": 17, "end_x": 39, "end_y": 17, "speed": 52})
    lv.add_enemy("bat", 36, 12, 30, 43)
    # Aligned directly above moving platform range (x=32..40, y=15.3 — single hop!)
    lv.orange_line(32, 40, 15.3, step=1.6)

    # Midway Checkpoint Nexus 44..53
    lv.fill_solid(44, 17, 53, 23, T_STONE)
    lv.put_decor(45, 16, T_SIGN)
    lv.put_decor(49, 16, T_GRATE_CYAN)
    lv.checkpoints.append((51, 16))
    # Unobstructed spring on x=46 launching right beside Key Gallery (x=48..68, y=9)
    lv.springs.append((46, 16))

    # Upper Key Gallery (48..68, y=9..10)
    lv.fill_solid(48, 9, 68, 9, T_WHITE)
    lv.fill_solid(48, 10, 68, 10, T_CASTLE_LIP)
    lv.put_decor(50, 8, T_GRATE_BLUE)
    lv.put_decor(57, 8, T_PIPE)
    lv.put_decor(63, 8, T_GARGOYLE)
    lv.add_powerup("shield", 49.5, 7.6)
    lv.add_enemy("axe", 56, 9, 50, 63)
    lv.keys.append((66, 7.6))
    lv.orange_line(52, 62, 7.6, step=1.6)

    # Secret Heart + 1-UP alcove on upper-left ledge (39..44, y=9)
    lv.fill_solid(39, 9, 44, 9, T_WOOD)
    lv.put_decor(40, 8, T_BARREL)
    lv.add_powerup("oneup", 39.8, 7.6)
    lv.hearts.append((41.4, 7.6))
    lv.orange_line(42.6, 44.0, 7.6, step=1.4)

    # Lower main hall 54..73 with Speed Boots & crisp climb-back steps!
    lv.fill_solid(54, 18, 73, 23, T_STONE)
    lv.put_decor(56, 17, T_GRATE_GREEN)
    lv.put_decor(62, 17, T_SPORES)
    lv.put_decor(67, 17, T_SLIME)
    lv.add_powerup("speed", 55.2, 16.6)
    lv.add_enemy("red", 60, 18, 56, 65)
    lv.add_enemy("bat", 67, 14, 58, 72)
    lv.checkpoints.append((71, 17))
    # Clear single-jump return steps (y=18 -> 15 -> 13 -> 9) — ZERO overhang-blocked oranges!
    lv.fill_solid(61, 15, 63, 15, T_WOOD)
    lv.fill_solid(65, 13, 68, 13, T_WOOD)
    lv.fill_solid(70, 11, 73, 11, T_WOOD)
    lv.orange_line(61.5, 62.5, 13.6, step=1.0)
    lv.orange_line(65.5, 67.5, 11.6, step=1.0)
    lv.orange_line(70.5, 72.5, 9.6, step=1.0)

    # Locked Gate + Goal Shrine inside solid tower (x=74..86)
    lv.fill_solid(74, 17, 86, 23, T_STONE)
    lv.fill_solid(74, 17, 86, 17, T_WHITE)
    lv.fill_solid(77, 1, 86, 11, T_STONE)
    lv.fill_solid(77, 1, 77, 12, T_WHITE)
    lv.fill_solid(78, 12, 86, 12, T_WHITE)
    lv.gates.append({"x": 77, "y": 16, "height_tiles": 4, "trigger": "key"})
    lv.put_decor(79, 16, T_GRATE_GOLD)
    lv.put_decor(83, 16, T_ARCH)
    lv.put_decor(81, 16, T_GARGOYLE)
    # Oranges strictly BEFORE goal (x=79..81, goal at 83)
    lv.orange_line(79, 81, 15.6, step=1.0)
    lv.goal = (83, 16)
    return lv


def build_level_3():
    lv = LevelBuilder(
        3,
        "Библиотека Теней",
        "Древние архивы",
        "level3",
        92, 26,
        bg_tint=[0.84, 0.66, 0.54, 1.0],
        overlay_color=[0.18, 0.08, 0.04, 0.36],
        bg_style="library",
    )
    lv.add_borders(T_STONE)

    # Start Library Hall 1..15
    lv.fill_solid(1, 21, 15, 25, T_STONE)
    lv.fill_solid(1, 21, 15, 21, T_WOOD)
    lv.put_decor(2, 20, T_DOOR)
    for bx in (4, 5, 8, 9, 12, 13):
        lv.put_decor(bx, 20, T_BOOK)
        lv.put_decor(bx, 19, T_BOOK)
    lv.put_decor(6, 20, T_SIGN)
    lv.put_decor(11, 20, T_GARGOYLE_W)
    lv.spawn = (3, 20)
    lv.orange_line(7, 12, 19.6, step=1.5)
    lv.add_powerup("feather", 14.0, 19.6)

    # Continuous bottom spike floor
    lv.fill_solid(16, 24, 66, 25, T_STONE)
    lv.add_spikes(16, 66, 23)

    # Vertical Library Ascent (17..30)
    lv.add_crumbles(17, 18, 20)
    lv.orange_line(17, 18, 18.6, step=1.0)
    lv.fill_solid(21, 18, 25, 18, T_WOOD)
    lv.put_decor(22, 17, T_BOOK)
    lv.put_decor(24, 17, T_BOOK)
    lv.add_enemy("red", 23, 18, 21, 25)
    lv.platforms.append({"x": 27, "y": 19, "end_x": 27, "end_y": 11, "speed": 46})
    lv.add_enemy("bat", 26, 13, 19, 32)
    lv.orange_line(28, 28, 11.5, step=2.0)
    lv.orange_line(28, 28, 15.0, step=2.0)

    # Upper Gallery Checkpoint 1 (31..43, y=10)
    lv.fill_solid(31, 10, 43, 11, T_WHITE)
    lv.put_decor(32, 9, T_BOOK)
    lv.put_decor(33, 9, T_BOOK)
    lv.put_decor(38, 9, T_GARGOYLE)
    lv.put_decor(41, 9, T_GRATE_GOLD)
    lv.checkpoints.append((35, 9))
    lv.hearts.append((39, 8.6))
    lv.add_powerup("speed", 42.0, 8.6)

    # Vaulted Spring & Crumble Gauntlet (44..63)
    lv.add_crumbles(45, 46, 11)
    lv.orange_line(45, 46, 9.6, step=1.0)
    lv.fill_solid(49, 12, 52, 12, T_WOOD)
    lv.springs.append((51, 11))
    # High vaulted bookshelf platform (54..59, y=8) with bonus 1-UP!
    lv.fill_solid(54, 8, 59, 8, T_WOOD)
    lv.put_decor(55, 7, T_BOOK)
    lv.put_decor(57, 7, T_BOOK)
    lv.orange_line(54.5, 57.5, 6.6, step=1.0)
    lv.add_powerup("oneup", 58.6, 6.6)
    lv.add_enemy("bat", 56, 12, 46, 62)
    lv.add_crumbles(61, 62, 10)
    lv.orange_line(61, 62, 8.6, step=1.0)

    # Lower bonus shelf (46..63, y=18) with Magnet + Axe Knight + return spring!
    lv.fill_solid(46, 18, 63, 18, T_STONE)
    lv.put_decor(48, 17, T_BOOK)
    lv.put_decor(52, 17, T_BARREL)
    lv.put_decor(58, 17, T_GRATE_ORANGE)
    lv.add_powerup("magnet", 47.0, 16.6)
    lv.add_enemy("axe", 54, 18, 47, 58)
    lv.orange_line(49.5, 56.5, 16.6, step=1.6)
    lv.springs.append((59, 17))

    # Archive Key Chamber (64..75, y=10)
    lv.fill_solid(64, 10, 75, 11, T_WHITE)
    lv.put_decor(66, 9, T_BOOK)
    lv.put_decor(70, 9, T_BOOK)
    lv.put_decor(73, 9, T_GARGOYLE)
    lv.checkpoints.append((65, 9))
    lv.add_powerup("shield", 67.0, 8.6)
    lv.add_enemy("axe", 71, 10, 66, 74)
    lv.keys.append((74, 8.6))
    lv.orange_line(68.5, 72.5, 8.6, step=1.3)

    # Lower exit deck (64..90, y=19)
    lv.fill_solid(64, 19, 90, 25, T_STONE)
    lv.fill_solid(64, 19, 90, 19, T_WOOD)
    lv.add_crumbles(76, 77, 14)
    lv.fill_solid(66, 15, 70, 15, T_WOOD)
    lv.add_enemy("red", 72, 19, 65, 78)
    lv.put_decor(68, 18, T_BOOK)
    lv.put_decor(73, 18, T_BOOK)
    lv.hearts.append((66, 17.6))
    lv.put_decor(75, 18, T_SIGN)

    # Locked Cathedral Gate + Tower (x=80..90)
    lv.fill_solid(80, 1, 90, 11, T_STONE)
    lv.fill_solid(80, 1, 80, 14, T_WHITE)
    lv.fill_solid(80, 12, 90, 12, T_WHITE)
    lv.gates.append({"x": 80, "y": 18, "height_tiles": 4, "trigger": "key"})
    lv.put_decor(82, 18, T_GRATE_GOLD)
    lv.put_decor(86, 18, T_ARCH)
    lv.put_decor(84, 18, T_GARGOYLE_W)
    lv.put_decor(88, 18, T_GARGOYLE_W)
    # Oranges strictly BEFORE goal (82..84, goal at 86)
    lv.orange_line(82, 84, 17.6, step=1.0)
    lv.goal = (86, 18)
    return lv


def build_level_4():
    lv = LevelBuilder(
        4,
        "Цитадель Рыцарей",
        "Финальная битва",
        "level4",
        96, 24,
        bg_tint=[0.84, 0.56, 0.72, 1.0],
        overlay_color=[0.20, 0.04, 0.14, 0.34],
        is_boss=True,
        bg_style="citadel",
    )
    lv.add_borders(T_WHITE)

    # Approach Courtyard (1..12)
    lv.fill_solid(1, 19, 12, 23, T_STONE)
    lv.fill_solid(1, 19, 12, 19, T_WHITE)
    lv.put_decor(2, 18, T_DOOR)
    lv.put_decor(5, 18, T_GRATE_RED)
    lv.put_decor(8, 18, T_SIGN)
    lv.put_decor(10, 18, T_GARGOYLE)
    lv.spawn = (3, 18)
    lv.orange_line(5.5, 9.5, 17.6, step=1.3)
    lv.add_powerup("magnet", 11.2, 17.6)

    # Siege Moat (13..29) — ALL oranges directly above moving platform & crumble stones!
    lv.fill_solid(13, 22, 29, 23, T_STONE)
    lv.add_spikes(13, 29, 21)
    lv.platforms.append({"x": 14, "y": 18, "end_x": 20, "end_y": 16, "speed": 58})
    lv.add_crumbles(23, 24, 16)
    lv.add_crumbles(26, 27, 15)
    lv.add_enemy("bat", 21, 11, 14, 29)
    # Fixed reachable trail matching actual platform heights!
    lv.orange_line(15, 20, 15.2, step=1.6)
    lv.orange_line(23, 24, 14.6, step=1.0)
    lv.orange_line(26, 27, 13.6, step=1.0)

    # Outer Rampart (30..41)
    lv.fill_solid(30, 16, 41, 23, T_STONE)
    lv.fill_solid(30, 16, 41, 16, T_WHITE)
    lv.put_decor(32, 15, T_GRATE_PURPLE)
    lv.put_decor(38, 15, T_GARGOYLE)
    lv.checkpoints.append((31, 15))
    lv.add_enemy("axe", 37, 16, 33, 40)

    # Inner Fortress Gauntlet (42..57)
    lv.fill_solid(42, 22, 57, 23, T_STONE)
    lv.add_spikes(42, 57, 21)
    lv.fill_solid(43, 17, 45, 17, T_WOOD)
    lv.springs.append((44, 16))
    lv.fill_solid(47, 11, 53, 11, T_WHITE)
    lv.put_decor(49, 10, T_GRATE_RED)
    lv.add_enemy("red", 50, 11, 47, 53)
    lv.orange_line(47.2, 50.8, 9.6, step=1.2)
    lv.add_powerup("oneup", 52.3, 9.6)
    lv.add_crumbles(54, 55, 14)
    lv.orange_line(54, 55, 12.6, step=1.0)
    lv.platforms.append({"x": 47, "y": 18, "end_x": 54, "end_y": 18, "speed": 58})
    lv.add_enemy("bat", 54, 9, 44, 60)

    # Pre-Boss Sanctuary (58..64) — Shield + Heart!
    lv.fill_solid(58, 17, 64, 23, T_STONE)
    lv.fill_solid(58, 17, 64, 17, T_WHITE)
    lv.put_decor(60, 16, T_GRATE_GOLD)
    lv.put_decor(62, 16, T_SIGN)
    lv.checkpoints.append((59, 16))
    lv.add_powerup("shield", 61.0, 15.6)
    lv.hearts.append((63.0, 15.6))

    # Grand Boss Arena (65..86)
    lv.fill_solid(65, 19, 94, 23, T_STONE)
    lv.fill_solid(65, 19, 94, 19, T_WHITE)
    lv.fill_solid(67, 14, 71, 14, T_WOOD)
    lv.fill_solid(80, 14, 84, 14, T_WOOD)
    lv.springs.append((66, 18))
    lv.springs.append((85, 18))
    # Tactical power-ups + reachable oranges on arena balconies!
    lv.add_powerup("speed", 67.6, 12.6)
    lv.orange_line(69.0, 70.6, 12.6, step=1.0)
    lv.orange_line(80.6, 82.2, 12.6, step=1.0)
    lv.add_powerup("feather", 83.4, 12.6)
    for dx in (69, 73, 77, 81, 85):
        lv.put_decor(dx, 18, T_GRATE_RED if dx % 2 == 1 else T_GRATE_PURPLE)
    lv.put_decor(75, 18, T_GARGOYLE)
    lv.add_enemy("boss", 77, 19, 67, 85)
    lv.boss_arena = {"x0": 65, "x1": 87}

    # Final Boss-Locked Vault Tower (87..94) — ALL oranges strictly BEFORE goal orange!
    lv.fill_solid(87, 1, 94, 13, T_STONE)
    lv.fill_solid(87, 1, 87, 14, T_WHITE)
    lv.fill_solid(87, 14, 94, 14, T_WHITE)
    lv.gates.append({"x": 87, "y": 18, "height_tiles": 4, "trigger": "boss"})
    lv.put_decor(92, 18, T_ARCH)
    lv.put_decor(89, 18, T_GRATE_GOLD)
    lv.put_decor(93, 18, T_GRATE_GOLD)
    lv.hearts.append((88.5, 17.0))
    lv.orange_line(89.5, 90.6, 17.0, step=1.0)
    lv.goal = (92, 18)
    return lv


def encode_tilemap_array(tiles_dict):
    arr = []
    for (x, y), (ax, ay) in sorted(tiles_dict.items()):
        packed = y * 65536 + x
        src_ax = ax * 65536 + 0
        alt_ay = ay
        arr.extend([packed, src_ax, alt_ay])
    return ", ".join(str(v) for v in arr)


def write_godot_tileset_resources():
    lines = []
    lines.append('[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_solid"]')
    lines.append('texture = ExtResource("2_sewers")')
    for y in range(4):
        for x in range(16):
            lines.append(f"{x}:{y}/0 = 0")
            lines.append(f"{x}:{y}/0/physics_layer_0/linear_velocity = Vector2(0, 0)")
            lines.append(f"{x}:{y}/0/physics_layer_0/angular_velocity = 0.0")
            lines.append(f"{x}:{y}/0/physics_layer_0/polygon_0/points = PackedVector2Array(-8, -8, 8, -8, 8, 8, -8, 8)")
    lines.append("")
    lines.append('[sub_resource type="TileSet" id="TileSet_solid"]')
    lines.append("physics_layer_0/collision_layer = 1")
    lines.append("physics_layer_0/collision_mask = 0")
    lines.append('sources/0 = SubResource("TileSetAtlasSource_solid")')
    lines.append("")
    lines.append('[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_decor"]')
    lines.append('texture = ExtResource("2_sewers")')
    for y in range(4):
        for x in range(16):
            lines.append(f"{x}:{y}/0 = 0")
    lines.append("")
    lines.append('[sub_resource type="TileSet" id="TileSet_decor"]')
    lines.append('sources/0 = SubResource("TileSetAtlasSource_decor")')
    return "\n".join(lines)


def write_godot_scene(lv, path):
    d = lv.to_dict()
    tint = lv.bg_tint
    ov = lv.overlay_color
    ext = [
        '[ext_resource type="Script" path="res://Levels/level_controller.gd" id="1_ctrl"]',
        '[ext_resource type="Texture2D" path="res://Levels/Sewers.png" id="2_sewers"]',
        '[ext_resource type="Texture2D" path="res://Bacground/jyngli.png" id="3_bg"]',
        '[ext_resource type="PackedScene" path="res://Player/Hero.tscn" id="4_hero"]',
        '[ext_resource type="PackedScene" path="res://Mobs/enemy.tscn" id="5_enemy"]',
        '[ext_resource type="PackedScene" path="res://Mobs/bat.tscn" id="6_bat"]',
        '[ext_resource type="PackedScene" path="res://Mobs/boss.tscn" id="7_boss"]',
        '[ext_resource type="PackedScene" path="res://Objects/orange_coin.tscn" id="8_coin"]',
        '[ext_resource type="PackedScene" path="res://Objects/goal_orange.tscn" id="9_goal"]',
        '[ext_resource type="PackedScene" path="res://Objects/spikes.tscn" id="10_spikes"]',
        '[ext_resource type="PackedScene" path="res://Objects/spring.tscn" id="11_spring"]',
        '[ext_resource type="PackedScene" path="res://Objects/checkpoint.tscn" id="12_cp"]',
        '[ext_resource type="PackedScene" path="res://Objects/heart_pickup.tscn" id="13_heart"]',
        '[ext_resource type="PackedScene" path="res://Objects/key_pickup.tscn" id="14_key"]',
        '[ext_resource type="PackedScene" path="res://Objects/locked_gate.tscn" id="15_gate"]',
        '[ext_resource type="PackedScene" path="res://Objects/moving_platform.tscn" id="16_plat"]',
        '[ext_resource type="PackedScene" path="res://Objects/crumble_block.tscn" id="17_crumble"]',
        '[ext_resource type="PackedScene" path="res://UI/hud.tscn" id="18_hud"]',
        '[ext_resource type="PackedScene" path="res://Objects/powerup.tscn" id="19_powerup"]',
        '[ext_resource type="PackedScene" path="res://Mobs/gunsaw_enemy.tscn" id="20_gunsaw"]',
    ]

    solid_data = encode_tilemap_array(lv.solid)
    decor_data = encode_tilemap_array(lv.decor)
    px_w = lv.width * TILE
    px_h = lv.height * TILE

    out = [
        f'[gd_scene load_steps={len(ext) + 5} format=3]',
        "",
        "\n".join(ext),
        "",
        write_godot_tileset_resources(),
        "",
        '[node name="LevelRoot" type="Node2D"]',
        'script = ExtResource("1_ctrl")',
        f'level_index = {lv.idx}',
        f'level_name = "{lv.name_ru}"',
        f'level_subtitle = "{lv.subtitle_ru}"',
        f'bgm_name = "{lv.bgm_name}"',
        f'level_width_px = {px_w}',
        f'level_height_px = {px_h}',
        f'is_boss_level = {"true" if lv.is_boss else "false"}',
        f'total_oranges = {len(lv.oranges)}',
        f'boss_arena_x0 = {d["bossArena"]["x0"] if d["bossArena"] else 0}',
        f'boss_arena_x1 = {d["bossArena"]["x1"] if d["bossArena"] else 0}',
        "",
        '[node name="ParallaxBackground" type="ParallaxBackground" parent="."]',
        "",
        '[node name="SkyLayer" type="ParallaxLayer" parent="ParallaxBackground"]',
        'motion_scale = Vector2(0.18, 0.08)',
        'motion_mirroring = Vector2(1152, 0)',
        "",
        '[node name="Backdrop" type="Sprite2D" parent="ParallaxBackground/SkyLayer"]',
        'position = Vector2(576, 324)',
        'scale = Vector2(0.6, 0.6)',
        f'modulate = Color({tint[0]}, {tint[1]}, {tint[2]}, {tint[3]})',
        'texture = ExtResource("3_bg")',
        "",
        '[node name="TintLayer" type="CanvasLayer" parent="ParallaxBackground"]',
        'layer = -5',
        "",
        '[node name="ColorRect" type="ColorRect" parent="ParallaxBackground/TintLayer"]',
        'anchors_preset = 15',
        'anchor_right = 1.0',
        'anchor_bottom = 1.0',
        'grow_horizontal = 2',
        'grow_vertical = 2',
        'mouse_filter = 2',
        f'color = Color({ov[0]}, {ov[1]}, {ov[2]}, {ov[3]})',
        "",
        '[node name="DecorMap" type="TileMap" parent="."]',
        'tile_set = SubResource("TileSet_decor")',
        'format = 2',
        f'layer_0/tile_data = PackedInt32Array({decor_data})',
        "",
        '[node name="SolidMap" type="TileMap" parent="."]',
        'tile_set = SubResource("TileSet_solid")',
        'format = 2',
        f'layer_0/tile_data = PackedInt32Array({solid_data})',
        "",
        '[node name="Platforms" type="Node2D" parent="."]',
        '[node name="Crumbles" type="Node2D" parent="."]',
        '[node name="Hazards" type="Node2D" parent="."]',
        '[node name="Interactables" type="Node2D" parent="."]',
        '[node name="Collectibles" type="Node2D" parent="."]',
        '[node name="Enemies" type="Node2D" parent="."]',
        "",
    ]

    for i, p in enumerate(d["platforms"]):
        out += [
            f'[node name="Platform_{i}" parent="Platforms" instance=ExtResource("16_plat")]',
            f'position = Vector2({p["x"]}, {p["y"]})',
            f'end_offset = Vector2({p["end_x"] - p["x"]}, {p["end_y"] - p["y"]})',
            f'move_speed = {p["speed"]}.0',
            "",
        ]

    for i, c in enumerate(d["crumbles"]):
        out += [
            f'[node name="Crumble_{i}" parent="Crumbles" instance=ExtResource("17_crumble")]',
            f'position = Vector2({c["x"]}, {c["y"]})',
            "",
        ]

    for i, s in enumerate(d["spikes"]):
        out += [
            f'[node name="Spike_{i}" parent="Hazards" instance=ExtResource("10_spikes")]',
            f'position = Vector2({s["x"] + 8}, {s["y"] + 8})',
            "",
        ]

    for i, sp in enumerate(d["springs"]):
        out += [
            f'[node name="Spring_{i}" parent="Interactables" instance=ExtResource("11_spring")]',
            f'position = Vector2({sp["x"]}, {sp["y"]})',
            "",
        ]

    for i, cp in enumerate(d["checkpoints"]):
        out += [
            f'[node name="Checkpoint_{i}" parent="Interactables" instance=ExtResource("12_cp")]',
            f'position = Vector2({cp["x"]}, {cp["y"] - 12})',
            "",
        ]

    for i, g in enumerate(d["gates"]):
        out += [
            f'[node name="Gate_{i}" parent="Interactables" instance=ExtResource("15_gate")]',
            f'position = Vector2({g["x"]}, {g["y"] - g["heightTiles"] * 8})',
            f'height_tiles = {g["heightTiles"]}',
            f'trigger_type = "{g["trigger"]}"',
            "",
        ]

    for i, o in enumerate(d["oranges"]):
        out += [
            f'[node name="Orange_{i}" parent="Collectibles" instance=ExtResource("8_coin")]',
            f'position = Vector2({o["x"]}, {o["y"]})',
            "",
        ]
    for i, h in enumerate(d["hearts"]):
        out += [
            f'[node name="Heart_{i}" parent="Collectibles" instance=ExtResource("13_heart")]',
            f'position = Vector2({h["x"]}, {h["y"]})',
            "",
        ]
    for i, k in enumerate(d["keys"]):
        out += [
            f'[node name="Key_{i}" parent="Collectibles" instance=ExtResource("14_key")]',
            f'position = Vector2({k["x"]}, {k["y"]})',
            "",
        ]
    for i, pw in enumerate(d["powerups"]):
        out += [
            f'[node name="PowerUp_{i}" parent="Collectibles" instance=ExtResource("19_powerup")]',
            f'position = Vector2({pw["x"]}, {pw["y"]})',
            f'power_kind = "{pw["kind"]}"',
            "",
        ]

    out += [
        '[node name="GoalOrange" parent="Collectibles" instance=ExtResource("9_goal")]',
        f'position = Vector2({d["goal"]["x"]}, {d["goal"]["y"] - 4})',
        "",
    ]

    for i, e in enumerate(d["enemies"]):
        if e["type"] == "bat":
            out += [
                f'[node name="Bat_{i}" parent="Enemies" instance=ExtResource("6_bat")]',
                f'position = Vector2({e["x"]}, {e["y"]})',
                f'patrol_left = {e["min_x"]}.0',
                f'patrol_right = {e["max_x"]}.0',
                f'move_speed = {e["speed"]}.0',
                "",
            ]
        elif e["type"] == "boss":
            out += [
                f'[node name="BossKnight" parent="Enemies" instance=ExtResource("7_boss")]',
                f'position = Vector2({e["x"]}, {e["y"] - 19})',
                f'patrol_left = {e["min_x"]}.0',
                f'patrol_right = {e["max_x"]}.0',
                f'max_hp = {e["hp"]}',
                "",
            ]
        elif e["type"] == "gunsaw":
            out += [
                f'[node name="Gunsaw_{i}_{e["species"]}" parent="Enemies" instance=ExtResource("20_gunsaw")]',
                f'position = Vector2({e["x"]}, {e["y"] - 14})',
                f'species_id = "{e["species"]}"',
                f'patrol_left = {e["min_x"]}.0',
                f'patrol_right = {e["max_x"]}.0',
                f'max_hp = {e["hp"]}',
                f'patrol_speed = {e["speed"]}.0',
                f'chase_speed = {e["chase_speed"]}.0',
                "",
            ]
        else:
            out += [
                f'[node name="Enemy_{i}" parent="Enemies" instance=ExtResource("5_enemy")]',
                f'position = Vector2({e["x"]}, {e["y"] - 16})',
                f'enemy_kind = "{e["type"]}"',
                f'patrol_left = {e["min_x"]}.0',
                f'patrol_right = {e["max_x"]}.0',
                f'max_hp = {e["hp"]}',
                f'patrol_speed = {e["speed"]}.0',
                f'chase_speed = {e["chase_speed"]}.0',
                "",
            ]

    out += [
        '[node name="Hero" parent="." instance=ExtResource("4_hero")]',
        f'position = Vector2({d["spawn"]["x"]}, {d["spawn"]["y"] - 12})',
        "",
        '[node name="HUD" parent="." instance=ExtResource("18_hud")]',
        "",
    ]

    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(out))


def validate_level(lv):
    """Strict reachability & placement checks for every single orange, power-up, spawn, gate, and goal."""
    assert lv.spawn not in lv.solid, f"L{lv.idx}: spawn in solid"
    assert lv.goal not in lv.solid, f"L{lv.idx}: goal in solid"
    sx, sy = lv.spawn
    assert (sx, sy + 1) in lv.solid, f"L{lv.idx}: spawn has no floor"
    gx, gy = lv.goal
    assert (gx, gy + 1) in lv.solid, f"L{lv.idx}: goal has no floor"
    for x, y in lv.spikes:
        assert (x, y + 1) in lv.solid, f"L{lv.idx}: spike {(x,y)} floating"

    # Build list of all reachable standing surfaces (x, y_top_surface)
    surfaces = list(lv.solid.keys()) + list(lv.crumbles)
    for p in lv.platforms:
        steps = max(2, int(max(abs(p["end_x"] - p["x"]), abs(p["end_y"] - p["y"])) * 2) + 1)
        for i in range(steps):
            t = i / (steps - 1)
            px = p["x"] + (p["end_x"] - p["x"]) * t
            py = p["y"] + (p["end_y"] - p["y"]) * t
            for dx in (-1.0, 0.0, 1.0):
                surfaces.append((px + dx, py))

    # Verify EVERY orange is not in solid, not behind goal, and comfortably single-jump reachable!
    for idx, (ox, oy) in enumerate(lv.oranges):
        tx, ty = int(math.floor(ox + 0.5)), int(math.floor(oy + 0.5))
        assert (tx, ty) not in lv.solid, f"L{lv.idx}: orange #{idx} ({ox},{oy}) INSIDE solid tile ({tx},{ty})!"
        assert ox <= lv.goal[0] - 0.8, f"L{lv.idx}: orange #{idx} ({ox},{oy}) is AT/PAST goal ({lv.goal[0]})!"
        # Find nearest surface below or near orange (single-jump or bridging a <=4-tile gap)
        ok = False
        best_dist = 999.0
        for (fx, fy) in surfaces:
            dy = fy - oy  # positive means surface is below orange
            dx = abs(fx - ox)
            if -0.2 <= dy <= 3.1 and dx <= 1.6:
                ok = True
                break
            if dy > 0:
                best_dist = min(best_dist, math.hypot(dx, dy))
        if not ok:
            # Allow clean jump arc bridging a gap (<= 5 tiles wide)
            left_s = [fy for (fx, fy) in surfaces if ox - 3.2 <= fx < ox and 0 <= fy - oy <= 3.4]
            right_s = [fy for (fx, fy) in surfaces if ox < fx <= ox + 3.2 and 0 <= fy - oy <= 3.4]
            if left_s and right_s:
                ok = True
        if not ok:
            # Allow spring trajectory
            for (sp_x, sp_y) in lv.springs:
                if abs(sp_x - ox) <= 4.5 and 0 <= sp_y - oy <= 8.5:
                    ok = True
                    break
        assert ok, f"L{lv.idx}: UNREACHABLE orange #{idx} at ({ox}, {oy})! Nearest surface dist={best_dist:.2f}"

    # Verify every powerup is clear of solid tiles and not past goal
    for pw in lv.powerups:
        tx, ty = int(math.floor(pw["x"] + 0.5)), int(math.floor(pw["y"] + 0.5))
        assert (tx, ty) not in lv.solid, f"L{lv.idx}: powerup {pw} in solid!"
        assert pw["x"] < lv.goal[0], f"L{lv.idx}: powerup {pw} past goal!"

    if any(g["trigger"] == "key" for g in lv.gates):
        assert len(lv.keys) >= 1, f"L{lv.idx}: missing key!"
    if any(g["trigger"] == "boss" for g in lv.gates):
        assert any(e["type"] == "boss" for e in lv.enemies), f"L{lv.idx}: missing boss!"


def build_level_5():
    """Level 5: Outpost Gunsaw — Experiment, Albino, Orange, Milky, Leapy."""
    lv = LevelBuilder(
        5,
        "Аванпост Гансо",
        "Сектор испытаний",
        "level1",
        92, 24,
        bg_tint=[0.96, 0.80, 0.56, 1.0],
        overlay_color=[0.22, 0.12, 0.04, 0.26],
        bg_style="jungle",
    )
    lv.add_borders(T_STONE)

    # Landing zone (1..16)
    lv.fill_solid(1, 19, 16, 23, T_STONE)
    lv.fill_solid(1, 19, 16, 19, T_SCAFFOLD)
    lv.put_decor(2, 18, T_SIGN)
    lv.put_decor(6, 18, T_BARREL)
    lv.put_decor(12, 18, T_GRATE_ORANGE)
    lv.spawn = (3, 18)
    lv.add_gunsaw("experiment", 11, 19, 7, 15)
    lv.orange_line(5, 11, 17.6, step=1.5) # 5 oranges

    # Outpost Bridge (17..33)
    lv.fill_solid(17, 22, 33, 23, T_STONE)
    lv.add_spikes(17, 33, 21)
    lv.fill_solid(18, 17, 23, 17, T_WOOD)
    lv.add_gunsaw("albino", 21, 17, 18, 23)
    lv.orange_line(19, 22, 15.6, step=1.5) # 3 oranges -> 8
    lv.add_crumbles(25, 27, 15)
    lv.orange_line(25, 27, 13.6, step=1.0) # 3 oranges -> 11
    lv.platforms.append({"x": 29, "y": 17, "end_x": 32, "end_y": 15, "speed": 52})

    # Comms Deck (34..52)
    lv.fill_solid(34, 16, 52, 23, T_STONE)
    lv.fill_solid(34, 16, 52, 16, T_WHITE)
    lv.put_decor(35, 15, T_GRATE_GOLD)
    lv.put_decor(46, 15, T_PIPE)
    lv.checkpoints.append((36, 15))
    lv.add_gunsaw("orange", 43, 16, 39, 51)
    lv.fill_solid(40, 12, 46, 12, T_SCAFFOLD)
    lv.orange_line(40.5, 45.0, 10.6, step=1.5) # 4 oranges -> 15
    lv.add_powerup("shield", 49, 14.6)

    # Lab Pit (53..69)
    lv.fill_solid(53, 22, 69, 23, T_STONE)
    lv.add_spikes(53, 69, 21)
    lv.fill_solid(54, 17, 61, 17, T_WOOD)
    lv.add_gunsaw("milky", 58, 17, 54, 61)
    lv.orange_line(55, 61, 15.6, step=1.5) # 5 oranges -> 20
    lv.springs.append((60, 16))
    lv.fill_solid(63, 13, 68, 13, T_WHITE)
    lv.orange_line(63.5, 68.0, 11.6, step=1.5) # 4 oranges -> 24

    # Extraction Yard (70..90)
    lv.fill_solid(70, 18, 90, 23, T_STONE)
    lv.fill_solid(70, 18, 90, 18, T_SCAFFOLD)
    lv.put_decor(73, 17, T_GRATE_ORANGE)
    lv.put_decor(84, 17, T_DOOR)
    lv.add_gunsaw("leapy", 76, 18, 71, 82)
    lv.add_gunsaw("experiment", 81, 18, 76, 84)
    lv.orange_line(72, 79.5, 16.6, step=1.5) # 6 oranges -> 30
    lv.hearts.append((83, 17))
    lv.add_powerup("speed", 71, 16.6)
    lv.goal = (87, 17)
    return lv


def build_level_6():
    """Level 6: Frost Sector — Chompy, Roza, Voyager, Chik, Crystal."""
    lv = LevelBuilder(
        6,
        "Морозный Сектор",
        "Ледяной комплекс",
        "level2",
        94, 24,
        bg_tint=[0.66, 0.88, 1.0, 1.0],
        overlay_color=[0.05, 0.14, 0.24, 0.30],
        bg_style="sewer",
    )
    lv.add_borders(T_WHITE)

    # Frost Airlock (1..16)
    lv.fill_solid(1, 19, 16, 23, T_STONE)
    lv.fill_solid(1, 19, 16, 19, T_WHITE)
    lv.put_decor(2, 18, T_GRATE_CYAN)
    lv.put_decor(9, 18, T_PIPE)
    lv.spawn = (3, 18)
    lv.add_gunsaw("chompy", 11, 19, 7, 15)
    lv.orange_line(5, 11, 17.6, step=1.5) # 5 oranges

    # Cryo Basin (17..35)
    lv.fill_solid(17, 22, 35, 23, T_STONE)
    lv.add_spikes(17, 35, 21)
    lv.platforms.append({"x": 18, "y": 17, "end_x": 23, "end_y": 16, "speed": 56})
    lv.fill_solid(24, 16, 33, 16, T_WHITE)
    lv.add_gunsaw("roza", 29, 16, 24, 33)
    lv.orange_line(25, 31, 14.6, step=1.5) # 5 oranges -> 10
    lv.add_powerup("feather", 33, 14.6)

    # Cloaked Corridor (36..54)
    lv.fill_solid(36, 18, 54, 23, T_STONE)
    lv.fill_solid(36, 18, 54, 18, T_WHITE)
    lv.put_decor(39, 17, T_GRATE_BLUE)
    lv.put_decor(50, 17, T_GRATE_CYAN)
    lv.checkpoints.append((38, 17))
    lv.add_gunsaw("voyager", 46, 18, 40, 53)
    lv.fill_solid(41, 13, 49, 13, T_SCAFFOLD)
    lv.orange_line(42, 48, 11.6, step=1.5) # 5 oranges -> 15
    lv.orange_line(41, 47, 16.6, step=1.5) # 5 oranges -> 20

    # Radar Towers (55..73)
    lv.fill_solid(55, 22, 73, 23, T_STONE)
    lv.add_spikes(55, 73, 21)
    lv.fill_solid(56, 17, 63, 17, T_WOOD)
    lv.add_gunsaw("chik", 60, 17, 56, 63)
    lv.add_crumbles(65, 67, 15)
    lv.orange_line(65, 67, 13.6, step=1.0) # 3 oranges -> 23
    lv.fill_solid(69, 14, 72, 14, T_WHITE)
    lv.orange_line(69.5, 71.5, 12.6, step=1.0) # 3 oranges -> 26

    # Greenhouse Gate (74..92)
    lv.fill_solid(74, 17, 92, 23, T_STONE)
    lv.fill_solid(74, 17, 92, 17, T_WHITE)
    lv.put_decor(78, 16, T_GRATE_GREEN)
    lv.put_decor(88, 16, T_DOOR)
    lv.add_gunsaw("crystal", 80, 17, 75, 86)
    lv.add_gunsaw("roza", 84, 17, 78, 88)
    lv.orange_line(77, 81.5, 15.6, step=1.5) # 4 oranges -> 30
    lv.hearts.append((86, 16))
    lv.goal = (89, 16)
    return lv


def build_level_7():
    """Level 7: Citadel of the Baron — Baron, Velvet, Icke, Shelly, Dune."""
    lv = LevelBuilder(
        7,
        "Цитадель Барона",
        "Логово элиты Гансо",
        "level4",
        96, 24,
        bg_tint=[0.90, 0.44, 0.48, 1.0],
        overlay_color=[0.24, 0.04, 0.08, 0.34],
        bg_style="citadel",
    )
    lv.add_borders(T_STONE)

    # Outer Keep (1..17)
    lv.fill_solid(1, 19, 17, 23, T_STONE)
    lv.fill_solid(1, 19, 17, 19, T_CASTLE_LIP)
    lv.put_decor(3, 18, T_GRATE_RED)
    lv.put_decor(12, 18, T_GARGOYLE)
    lv.spawn = (3, 18)
    lv.add_gunsaw("velvet", 12, 19, 7, 16)
    lv.orange_line(5, 11, 17.6, step=1.5) # 5 oranges
    lv.add_powerup("magnet", 15, 17.6)

    # Crimson Chasm (18..34)
    lv.fill_solid(18, 22, 34, 23, T_STONE)
    lv.add_spikes(18, 34, 21)
    lv.fill_solid(19, 17, 26, 17, T_WOOD)
    lv.add_gunsaw("icke", 23, 17, 19, 26)
    lv.orange_line(20, 26, 15.6, step=1.5) # 5 oranges -> 10
    lv.platforms.append({"x": 28, "y": 17, "end_x": 33, "end_y": 15, "speed": 58})

    # Armored Hall (35..54)
    lv.fill_solid(35, 16, 54, 23, T_STONE)
    lv.fill_solid(35, 16, 54, 16, T_WHITE)
    lv.put_decor(39, 15, T_GRATE_PURPLE)
    lv.put_decor(50, 15, T_GARGOYLE_W)
    lv.checkpoints.append((37, 15))
    lv.add_gunsaw("shelly", 44, 16, 39, 52)
    lv.fill_solid(40, 12, 48, 12, T_SCAFFOLD)
    lv.orange_line(41, 47, 10.6, step=1.5) # 5 oranges -> 15
    lv.orange_line(40, 46, 14.6, step=1.5) # 5 oranges -> 20
    lv.add_powerup("shield", 52, 14.6)

    # Hunter Bridge (55..72)
    lv.fill_solid(55, 22, 72, 23, T_STONE)
    lv.add_spikes(55, 72, 21)
    lv.fill_solid(56, 17, 65, 17, T_STONE)
    lv.add_gunsaw("dune", 61, 17, 56, 65)
    lv.orange_line(57, 63, 15.6, step=1.5) # 5 oranges -> 25
    lv.add_crumbles(67, 70, 15)

    # Baron's Throne (73..94)
    lv.fill_solid(73, 17, 94, 23, T_STONE)
    lv.fill_solid(73, 17, 94, 17, T_CASTLE_LIP)
    lv.put_decor(76, 16, T_GRATE_RED)
    lv.put_decor(86, 16, T_GRATE_GOLD)
    lv.put_decor(90, 16, T_DOOR)
    lv.add_gunsaw("baron", 82, 17, 75, 88)
    lv.orange_line(75, 81, 15.6, step=1.5) # 5 oranges -> 30
    lv.hearts.append((87, 16))
    lv.add_powerup("oneup", 74, 15.6)
    lv.goal = (91, 16)
    return lv


def main():
    levels = [
        build_level_1(),
        build_level_2(),
        build_level_3(),
        build_level_4(),
        build_level_5(),
        build_level_6(),
        build_level_7(),
    ]
    payload = []
    for lv in levels:
        validate_level(lv)
        print(lv.ascii_preview())
        print()
        payload.append(lv.to_dict())
        write_godot_scene(lv, os.path.join(LEVELS_DIR, f"level_{lv.idx}.tscn"))
    write_godot_scene(levels[0], os.path.join(LEVELS_DIR, "2d_map.tscn"))

    with open(os.path.join(WEB_DIR, "levels.json"), "w", encoding="utf-8") as f:
        json.dump({"levels": payload}, f, ensure_ascii=False, indent=2)
    print(f"ALL {len(levels)} levels passed strict orange-reachability & placement validation!")


if __name__ == "__main__":
    main()
