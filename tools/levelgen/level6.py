"""Level 6 — The skyway, highest towers at night.

Usage: python3 tools/levelgen/level6.py scenes/levels/level_06_skyway.tscn

  S1 Sky deck      — glider entrance; skybridges, grind, slide the gantry
  S2 Core          — wall-jump shaft
  S3 Terrace       — SENTINEL patrols, vault, raised girder (shard)
  S4 The long glide— off the terrace between the towers on rising air
  S5 Antenna roofs — slide the antenna gantry, dive through the relay wall
  S6 Second core   — wall-jump up, then a parachute drop to the lower ring
  S7 Lower ring    — SENTINEL hunter chase, swing the last gap
  S8 Crown         — flip, wall-run the crown wall, out (finish)
"""
import sys
from levelkit import build, col, shaft, wall_finale, dive_window

OUT = sys.argv[1] if len(sys.argv) > 1 else "scenes/levels/level_06_skyway.tscn"
blocks, tricks = [], []
blocks += [
    ("S1_Deck", -600, 0, 1500, 1600, dict(seed_value=150, railing=True)),
    ("S1_Bridge1", 900, 0, 700, 30, dict(seed_value=151, girder=True)),
    ("S1_Tower", 1600, -100, 500, 1700, dict(seed_value=152, warning_light=True)),
    ("S1_Bridge2", 2100, -100, 900, 30, dict(seed_value=153, girder=True)),
    ("S1_Gantry", 2700, -320, 60, 176, dict(seed_value=154, girder=True, warning_light=True)),
    ("S1_Tower2", 3000, -200, 500, 1800, dict(seed_value=155)),
]
tricks.append(("Trick_Grind", "RAIL_GRIND", (2150, -100), (430, 0), False))
top, right = shaft(blocks, "S2", 3500, -200, 156)        # roof -740, edge 4620
blocks += [
    ("S3_Terrace", right, top, 1500, 2400, dict(seed_value=160)),
    ("S3_Cover", 5200, top - 110, 50, 110, dict(seed_value=161, props=False)),
    ("S3_Raised", 5500, top - 140, 400, 16, dict(seed_value=162, girder=True, one_way=True)),
    ("S4_Landing", 8600, -400, 1500, 2000, dict(seed_value=163)),
    ("S5_RoofA", 10250, -300, 700, 1900, dict(seed_value=170, railing=True)),
    ("S5_Gantry", 10550, -520, 60, 176, dict(seed_value=171, girder=True, warning_light=True)),
    ("S5_RoofB", 11100, -200, 800, 1800, dict(seed_value=172)),
]
tricks.append(("Trick_Vault", "SPEED_VAULT", (5090, top), (200, 110), False))
dive_window(blocks, tricks, "Relay", 11600, -200, 173)
top2, right2 = shaft(blocks, "S6", 11900, -200, 175)     # roof -740, edge 13020
blocks += [
    ("S7_Low", 13600, 100, 1300, 1600, dict(seed_value=180, warning_light=True)),
    ("S7_Far", 15460, 100, 1300, 1600, dict(seed_value=181, railing=True)),
]
tricks.append(("Trick_Swing", "BAR_SWING", (14890, 100), (420, 0), True))
ox, oy = wall_finale(blocks, tricks, "S8", 15900, 100, 184)
blocks.append(("S8_Crown", ox, oy, 1400, 2200, dict(seed_value=187, props=False, warning_light=True)))

cfg = dict(
    node_name="Level06", level_id="level_06", kill_y=1500,
    intro=("DISTRICT 06", "THE SKYWAY · ABOVE THE CITY"), entrance="glider",
    sky=dict(top_color=col("060818"), mid_color=col("1a1648"), horizon_color=col("6a5ad0"), glow_color=col("b8a8ff"),
             glow_x=0.65, horizon_y=0.78, alarm_color="Color(1, 0.3, 0.3, 0)", shaft_color="Color(0.75, 0.7, 1, 0.07)", seed_value=41),
    palette=dict(face_color=col("2a2a6a"), shade_color=col("1c1c4a"), edge_color=col("c8c0ff"), haze_color=col("5a50b0"),
                 window_dark=col("1c1a48"), window_lit=col("e8e4ff"), glow_color=col("a89cff"), accent_red=col("ff4a5a")),
    vista_board="SENTINEL · ALWAYS WATCHING",
    grade=dict(shadow="Color(0.01, 0.0, 0.05, 1)", vignette=0.32),
    layer_overrides={"Far": dict(base_y=700.0), "Back": dict(base_y=720.0), "Mid": dict(base_y=760.0), "Near": dict(base_y=800.0)},
    blocks=blocks, tricks=tricks,
    glides=[dict(pos=(right + 1510, top), size=(300, 700), card=(-160, -150), land_x=8750),
            dict(pos=(right2 + 10, top2), size=(300, 700), card=(-160, -150), land_x=14500, mode="parachute")],
    swing_bars=[((14990, 20), (15250, 20))],
    chase=dict(start_x=13700, end_x=15700, hunter_at=(13200, -600)),
    updrafts=[dict(pos=(6900, -1600), size=(220, 2600), lift=400.0, tint="Color(0.75, 0.7, 1, 0.2)"),
              dict(pos=(7900, -1600), size=(220, 2600), lift=400.0, tint="Color(0.75, 0.7, 1, 0.2)")],
    checkpoints=[(1000, 0), (1700, -100), (3050, -200), (4100, top), (4700, top), (8700, -400),
                 (10300, -300), (11150, -200), (11950, -200), (12550, top2), (13700, 100), (15500, 100), (15950, 100)],
    shards=[(1250, -150), (3140, -1000), (5700, top - 220), (7000, -1200), (8000, -1150),
            (11030, -450), (13450, -250), (15120, -150)],
    billboards=[
        (-300, 0, ["SKYWAY · LEVEL 210"], 0, (260, 60), 70),
        (4800, top, ["SENTINEL ACTIVE"], 0, (240, 60), 80),
        (8800, -400, ["RESTRICTED AIRSPACE"], 0, (300, 60), 80),
        (10400, -300, ["RELAY 7 · NO ACCESS"], 0, (260, 60), 80),
        (13800, 100, ["SKYWAY · LOWER RING"], 0, (280, 60), 80),
    ],
    wanted_text="SKYWAY CONTROL",
    wanted=[(ox + 360, oy, (250, 76), 120), (ox + 920, oy, (320, 96), 100), (ox + 640, oy, (360, 110), 330)],
    ending=dict(stop_x=ox + 420, look_at=(ox + 640, oy - 380), kicker="DISTRICT 06  ·  THE SKYWAY",
                outro=("THE ARCHIVE", "NEXT  ·  DISTRICT 07"), par=(56, 74, 98)),
    drones=[((5000, top - 330), (360, 0)), ((5700, top - 360), (-280, 0)), ((7400, -1150), (300, 0)), ((8300, -1100), (-260, 0)),
            ((11300, -560), (300, 0)), ((16200, -250), (-300, 0))],
    watchers=[(13200, -1500, 150)],
    sky_drones=[(1400, -500, 20), (5200, -1200, -25), (9000, -900, 15), (12500, -1300, -20), (15000, -600, 25)],
    hints=[
        (5900, top - 260, "OFF THE EDGE: GLIDE BETWEEN THE TOWERS", "OFF THE EDGE: GLIDE BETWEEN THE TOWERS", "OFF THE EDGE: GLIDE BETWEEN THE TOWERS"),
        (12700, top2 - 260, "OFF THE TOWER: THE CHUTE OPENS", "OFF THE TOWER: THE CHUTE OPENS", "OFF THE TOWER: THE CHUTE OPENS"),
    ],
    spawn=(-300, 0), finish=(ox + 260, oy),
)
build(cfg, OUT)
