"""Level 3 — The central spire at night: the finale climb.

Usage: python3 tools/levelgen/level3.py scenes/levels/level_03_spire.tscn

Always up and to the right, built for Simple (auto-run) first.
  S1 Spire plaza    — step-up roofs, slide the gantry
  S2 First shaft    — wall-jump up the service core
  S3 Ring terrace   — SENTINEL swarm, vault the cover, raised girder (shard)
  S4 Second shaft   — higher
  S5 The void       — swing across
  S6 Summit stairs  — step-ups, flip onto the booth, wall-run the crown wall
  S7 Crown deck     — the top (finish)
"""
import sys
from levelkit import build, col, shaft, wall_finale

OUT = sys.argv[1] if len(sys.argv) > 1 else "scenes/levels/level_03_spire.tscn"

blocks, tricks = [], []
# S1
blocks += [
    ("S1_Plaza", -600, 0, 1400, 1000, dict(seed_value=80, festival_banner=True)),
    ("S1_Step1", 950, -100, 420, 1100, dict(seed_value=81)),
    ("S1_Step2", 1520, -200, 420, 1200, dict(seed_value=82, railing=True)),
    ("S1_Step3", 2090, -300, 700, 1300, dict(seed_value=83)),
    ("S1_Gantry", 2350, -520, 60, 176, dict(seed_value=84, girder=True, warning_light=True)),
]
# S2
top1, x1 = shaft(blocks, "S2", 2790, -300, 85)          # tower roof -840, right edge 3910
# S3
blocks += [
    ("S3_Ring", x1, top1, 1700, 2400, dict(seed_value=90)),
    ("S3_Cover", 4500, top1 - 110, 50, 110, dict(seed_value=91, props=False)),
    ("S3_Raised", 4800, top1 - 140, 400, 16, dict(seed_value=92, girder=True, one_way=True)),
]
tricks.append(("Trick_Vault", "SPEED_VAULT", (4390, top1), (200, 110), False))
# S4
top2, x2 = shaft(blocks, "S4", x1 + 1700, top1, 93)     # roof -1380, right edge 6730
# S5: 560 px void, swing only
tricks.append(("Trick_Swing", "BAR_SWING", (x2 - 10, top2), (420, 0), True))
blocks += [
    ("S5_Landing", x2 + 560, top2, 600, 2400, dict(seed_value=96)),
    ("S6_Stair1", x2 + 1310, top2 - 100, 450, 2400, dict(seed_value=97)),
]
fx = x2 + 1910
blocks.append(("S6_Stair2", fx, top2 - 200, 900, 2400, dict(seed_value=98, railing=True)))
ox, oy = wall_finale(blocks, tricks, "S6", fx, top2 - 200, 99)
blocks.append(("S7_Crown", ox, oy, 1300, 2600, dict(seed_value=102, props=False, railing=True, warning_light=True)))
blocks.append(("S7_Mast", ox + 1300, oy - 600, 120, 3200, dict(seed_value=103, props=False, warning_light=True)))

cfg = dict(
    node_name="Level03", level_id="level_03", kill_y=1400,
    intro=("DISTRICT 03", "THE CENTRAL SPIRE · NIGHT"),
    entrance="parachute",
    sky=dict(top_color=col("0a0614"), mid_color=col("3a1030"), horizon_color=col("c2384a"), glow_color=col("ff8a70"),
             glow_x=0.6, horizon_y=0.8, alarm_color="Color(1, 0.25, 0.2, 0.5)", shaft_color="Color(1, 0.5, 0.45, 0.06)", seed_value=11),
    palette=dict(face_color=col("4a2140"), shade_color=col("311630"), edge_color=col("ff9a8a"), haze_color=col("b04a5c"),
                 window_dark=col("2e1430"), window_lit=col("ffd6c8"), glow_color=col("ff7a6a"), accent_red=col("ff4636")),
    spire=dict(scroll=(0.06, 0.1), pos=(1450, 1060), height=1000.0, base_width=440.0, top_width=150.0,
               body_color="Color(0.07, 0.03, 0.07, 1)", band_color="Color(1, 0.6, 0.55, 0.5)"),
    vista_board="BLACKOUT PROTOCOL",
    grade=dict(shadow="Color(0.04, 0.0, 0.03, 1)", vignette=0.34),
    rain=dict(count=220, color="Color(0.85, 0.65, 0.7, 0.16)"),
    blocks=blocks, tricks=tricks,
    swing_bars=[((x2 + 90, top2 - 80), (x2 + 350, top2 - 80))],
    checkpoints=[(1000, -100), (2140, -300), (3450, top1), (4100, top1), (6280, top2), (x2 + 620, top2), (fx + 60, top2 - 200)],
    shards=[(2380, -620), (5000, top1 - 220), (x2 + 220, top2 - 200), (fx + 510, top2 - 520), (3100, -900)],
    billboards=[
        (-300, 0, ["CENTRAL SPIRE"], 1, (240, 60), 70),
        (1650, -200, ["BLACKOUT PROTOCOL", "ALL DISTRICTS SEALED"], 0, (300, 90), 60),
        (4100, top1, ["SENTINEL ACTIVE"], 0, (240, 60), 80),
        (x2 + 700, top2, ["RESTRICTED · SPIRE ACCESS"], 0, (300, 60), 70),
    ],
    wanted_text="SPIRE ACCESS",
    wanted=[(ox + 360, oy, (250, 76), 120), (ox + 920, oy, (320, 96), 100), (ox + 640, oy, (360, 110), 330)],
    ending=dict(stop_x=ox + 420, look_at=(ox + 640, oy - 380), kicker="DISTRICT 03  ·  CENTRAL SPIRE",
                outro=("THE HARBOR", "NEXT  ·  DISTRICT 04"), par=(34, 45, 60)),
    drones=[((4300, top1 - 330), (380, 0)), ((5000, top1 - 370), (-300, 0)), ((5450, top1 - 300), (260, 0))],
    watchers=[(6400, -1700, 200)],
    sky_drones=[(1400, -520, 20), (4800, -1300, -25), (8000, -1800, 15)],
    hints=[
        (-560, -300, "A / D  RUN      W / SPACE  JUMP", "HOLD LEFT SIDE TO RUN · SWIPE UP TO JUMP", "◀ ▶ RUN · JUMP BUTTON TO JUMP"),
        (2700, -760, "JUMP BETWEEN WALLS", "JUMP BETWEEN WALLS", "JUMP BETWEEN WALLS"),
        (3950, top1 - 260, "J / F  PULSE · HIT A STUNNED DRONE AGAIN", "TAP TO PULSE · HIT A STUNNED DRONE AGAIN", "PULSE BUTTON · HIT A STUNNED DRONE AGAIN"),
        (x2 - 360, top2 - 330, "S / ↓ AT THE MARKER: SWING ACROSS", "SWIPE DOWN AT THE MARKER: SWING ACROSS", "SLIDE AT THE MARKER: SWING ACROSS"),
        (fx + 300, top2 - 620, "CLIMB THE WALL", "CLIMB THE WALL", "CLIMB THE WALL"),
    ],
    spawn=(-300, 0), finish=(ox + 260, oy),
)
build(cfg, OUT)
