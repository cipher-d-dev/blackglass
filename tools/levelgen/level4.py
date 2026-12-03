"""Level 4 — The harbor, storm at dusk.

Usage: python3 tools/levelgen/level4.py scenes/levels/level_04_harbor.tscn

  S1 Quay          — glider entrance; container stacks; vault the bollard crate
  S2 Freighter     — deck containers, slide the crane spreader, SENTINEL patrols
  S3 Crane tower   — wall-jump up the crane leg
  S4 The basin     — glide off the crane over the water (updraft, shard high up)
  S5 Pier          — flip, wall-run the terminal wall, out (finish)
"""
import sys
from levelkit import build, col, shaft, wall_finale

OUT = sys.argv[1] if len(sys.argv) > 1 else "scenes/levels/level_04_harbor.tscn"
blocks, tricks = [], []
blocks += [
    ("S1_Quay", -600, 0, 4000, 1000, dict(seed_value=110, railing=True)),
    ("S1_Stack1", 1100, -100, 260, 100, dict(seed_value=111, kind="container")),
    ("S1_Stack2", 1500, -200, 260, 200, dict(seed_value=112, kind="container")),
    ("S1_Stack2b", 1560, -300, 140, 100, dict(seed_value=113, kind="container")),
    ("S1_Stack3", 1900, -100, 260, 100, dict(seed_value=114, kind="container")),
    ("S1_Bollard", 2500, -110, 40, 110, dict(seed_value=115, props=False, warning_light=True)),
    ("S2_Hull", 3600, 60, 1600, 1000, dict(seed_value=116)),
    ("S2_Deck1", 3900, -40, 500, 100, dict(seed_value=117, kind="container")),
    ("S2_Spreader", 4600, -160, 60, 176, dict(seed_value=118, girder=True, warning_light=True)),
]
tricks.append(("Trick_Vault", "SPEED_VAULT", (2390, 0), (200, 110), False))
tricks.append(("Trick_Grind", "RAIL_GRIND", (4700, 60), (430, 0), False))
top, right = shaft(blocks, "S3", 5200, 60, 119)          # crane leg roof -480, edge 6320
blocks.append(("S4_Pier", 7700, -100, 1700, 1000, dict(seed_value=124, railing=True)))
ox, oy = wall_finale(blocks, tricks, "S5", 8600, -100, 125)
blocks.append(("S5_Terminal", ox, oy, 1400, 1200, dict(seed_value=128, props=False, warning_light=True)))

cfg = dict(
    node_name="Level04", level_id="level_04", kill_y=1000,
    intro=("DISTRICT 04", "THE HARBOR · STORM AT DUSK"), entrance="glider",
    sky=dict(top_color=col("0b1f2a"), mid_color=col("1f4d5a"), horizon_color=col("6fb3a8"), glow_color=col("c8f0d8"),
             glow_x=0.3, horizon_y=0.8, alarm_color="Color(1, 0.4, 0.3, 0)", shaft_color="Color(0.8, 1, 0.95, 0.06)", seed_value=21),
    palette=dict(face_color=col("2f5f68"), shade_color=col("1f444d"), edge_color=col("b8f0e6"), haze_color=col("5fa39c"),
                 window_dark=col("1d4048"), window_lit=col("e8fff6"), glow_color=col("9fe8d8"), accent_red=col("ff5a3c")),
    vista_board="PORT CLOSED",
    grade=dict(shadow="Color(0.0, 0.03, 0.035, 1)", vignette=0.32),
    rain=dict(count=260, speed=1100.0, wind=-0.35, color="Color(0.7, 0.9, 0.9, 0.18)"),
    blocks=blocks, tricks=tricks,
    glides=[dict(pos=(right + 10, top), size=(300, 700), card=(-160, -150), land_x=7850)],
    updrafts=[dict(pos=(6900, -1400), size=(220, 1800), lift=380.0, tint="Color(0.7, 1, 0.95, 0.2)")],
    cranes=[
        dict(pos=(5900, 900), height=1700.0, jib_right=1300.0, jib_left=320.0, hook_x=900.0, hook_len=560.0),
        dict(pos=(1300, 900), height=1500.0, jib_right=700.0, jib_left=260.0, hook_x=420.0, hook_len=640.0, color="Color(0.08, 0.14, 0.16, 1)"),
        dict(pos=(3200, 900), height=1400.0, jib_right=650.0, jib_left=240.0, hook_x=500.0, hook_len=600.0, color="Color(0.09, 0.16, 0.18, 1)"),
    ],
    checkpoints=[(1000, 0), (2700, 0), (3700, 60), (5260, 60), (5900, top), (7800, -100), (8650, -100)],
    shards=[(1630, -400), (4150, -150), (5650, -560), (6990, -820), (9000, -420)],
    billboards=[
        (-300, 0, ["HARBOR AUTHORITY"], 0, (260, 60), 70),
        (2900, 0, ["PORT CLOSED", "SENTINEL INSPECTION"], 0, (300, 90), 70),
        (7900, -100, ["DISTRICT 05 · FOUNDRY"], 0, (300, 60), 80),
    ],
    wanted_text="HARBOR AUTHORITY",
    wanted=[(ox + 360, oy, (250, 76), 120), (ox + 920, oy, (320, 96), 100), (ox + 640, oy, (360, 110), 330)],
    ending=dict(stop_x=ox + 420, look_at=(ox + 640, oy - 380), kicker="DISTRICT 04  ·  THE HARBOR",
                outro=("THE FOUNDRY", "NEXT  ·  DISTRICT 05"), par=(33, 44, 58)),
    drones=[((4200, -330), (360, 0)), ((4900, -360), (-280, 0)), ((7300, -900), (300, 0))],
    sky_drones=[(1800, -520, 20), (5200, -700, -25), (8600, -640, 15)],
    hints=[
        (6000, -760, "RUN OFF THE EDGE: THE GLIDER OPENS · W TO CLIMB", "RUN OFF THE EDGE: THE GLIDER OPENS · SWIPE UP TO CLIMB", "RUN OFF THE EDGE: THE GLIDER OPENS · JUMP TO CLIMB"),
        (6700, -900, "WARM AIR LIFTS YOU · S TO LET GO", "WARM AIR LIFTS YOU · SWIPE DOWN TO LET GO", "WARM AIR LIFTS YOU · SLIDE TO LET GO"),
    ],
    spawn=(-300, 0), finish=(ox + 260, oy),
)
build(cfg, OUT)
