"""Level 5 — The foundry at night.

Usage: python3 tools/levelgen/level5.py scenes/levels/level_05_foundry.tscn

  S1 Gate          — furnace roofs, slide the steam pipe, dive through the vent
  S2 Smokestack    — wall-jump up the stack housing
  S3 The pits      — glide over the molten pits riding the vent updrafts
  S4 Casting hall  — SENTINEL patrols, vault, raised girder (shard), the first mechatron
  S5 Run-out       — chase down the roofs, swing the last gap (finish)
"""
import sys
from levelkit import build, col, shaft, dive_window

OUT = sys.argv[1] if len(sys.argv) > 1 else "scenes/levels/level_05_foundry.tscn"
blocks, tricks = [], []
blocks += [
    ("S1_Gate", -600, 0, 1400, 1000, dict(seed_value=130)),
    ("S1_Furnace1", 950, -100, 500, 1100, dict(seed_value=131, warning_light=True)),
    ("S1_Pipe", 1150, -320, 60, 176, dict(seed_value=132, girder=True)),
    ("S1_Furnace2", 1600, -200, 700, 1200, dict(seed_value=133)),
]
dive_window(blocks, tricks, "Vent", 2080, -200, 134)
top, right = shaft(blocks, "S2", 2300, -200, 136)        # roof -740, edge 3420
blocks += [
    ("S4_Hall", 6000, -400, 1600, 1400, dict(seed_value=140)),
    ("S4_Cover", 6700, -510, 50, 110, dict(seed_value=141, props=False)),
    ("S4_Raised", 7000, -540, 400, 16, dict(seed_value=142, girder=True, one_way=True)),
    ("S5_Roof1", 7800, -300, 600, 1300, dict(seed_value=143)),
    ("S5_Roof2", 8550, -200, 700, 1200, dict(seed_value=144, warning_light=True)),
    ("S5_End", 9810, -200, 1500, 1200, dict(seed_value=145, railing=True)),
]
tricks.append(("Trick_Vault", "SPEED_VAULT", (6590, -400), (200, 110), False))
tricks.append(("Trick_Swing", "BAR_SWING", (9240, -200), (420, 0), True))
ox, oy = 9810, -200

cfg = dict(
    node_name="Level05", level_id="level_05", kill_y=1100,
    intro=("DISTRICT 05", "THE FOUNDRY · NIGHT SHIFT"),
    sky=dict(top_color=col("1a0a06"), mid_color=col("5a1e0c"), horizon_color=col("ff7a2a"), glow_color=col("ffc070"),
             glow_x=0.5, horizon_y=0.82, alarm_color="Color(1, 0.45, 0.2, 0.3)", shaft_color="Color(1, 0.7, 0.4, 0.05)", seed_value=31),
    palette=dict(face_color=col("6a2a18"), shade_color=col("4a1c10"), edge_color=col("ffb080"), haze_color=col("c2502a"),
                 window_dark=col("3a1408"), window_lit=col("ffe0b0"), glow_color=col("ff9a50"), accent_red=col("ff4030")),
    vista_board="QUOTA · COMPLIANCE",
    grade=dict(shadow="Color(0.05, 0.01, 0.0, 1)", vignette=0.34),
    blocks=blocks, tricks=tricks,
    swing_bars=[((9340, -280), (9600, -280))],
    glides=[dict(pos=(right + 10, top), size=(300, 700), card=(-160, -150), land_x=6150)],
    updrafts=[dict(pos=(3950, -1500), size=(220, 2300), lift=520.0), dict(pos=(4900, -1500), size=(220, 2300), lift=520.0)],
    stacks=[dict(pos=(3700, 1000), height=2100.0, width=120.0), dict(pos=(5400, 1000), height=1900.0, width=100.0),
            dict(pos=(800, 1000), height=1500.0, width=90.0), dict(pos=(8200, 1000), height=1700.0, width=110.0)],
    checkpoints=[(1000, -100), (1650, -200), (2350, -200), (2950, top), (6100, -400), (7850, -300), (8600, -200)],
    shards=[(1180, -460), (2900, -1000), (4060, -1150), (5010, -1100), (7200, -640)],
    billboards=[
        (-300, 0, ["FOUNDRY GATE 3"], 0, (240, 60), 70),
        (6200, -400, ["SENTINEL ACTIVE"], 0, (240, 60), 80),
        (10000, -200, ["DISTRICT 06 · SKYWAY"], 0, (300, 60), 90),
    ],
    wanted_text="FOUNDRY SECURITY",
    wanted=[(ox + 560, oy, (250, 76), 120), (ox + 1120, oy, (320, 96), 100), (ox + 840, oy, (360, 110), 330)],
    ending=dict(stop_x=ox + 620, look_at=(ox + 840, oy - 380), kicker="DISTRICT 05  ·  THE FOUNDRY",
                outro=("THE SKYWAY", "NEXT  ·  DISTRICT 06"), par=(33, 44, 58)),
    drones=[((6400, -730), (360, 0))],
    # The first mechatron: SENTINEL builds them here.
    mechs=[dict(pos=(7420, -400), half=110.0)],
    chase=dict(start_x=7800, end_x=9700, hunter_at=(7300, -900)),
    sky_drones=[(1500, -500, 20), (4500, -900, -25), (8800, -700, 15)],
    hints=[
        (2900, -1000, "RUN OFF THE STACK: THE GLIDER OPENS", "RUN OFF THE STACK: THE GLIDER OPENS", "RUN OFF THE STACK: THE GLIDER OPENS"),
        (3800, -1000, "RIDE THE HOT VENTS UP", "RIDE THE HOT VENTS UP", "RIDE THE HOT VENTS UP"),
        (6700, -400, "MECHATRON: JUMP ITS SHOCKWAVE", "MECHATRON: JUMP ITS SHOCKWAVE", "MECHATRON: JUMP ITS SHOCKWAVE"),
    ],
    spawn=(-300, 0), finish=(ox + 460, oy),
)
build(cfg, OUT)
