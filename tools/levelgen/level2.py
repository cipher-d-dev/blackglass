"""Level 2 — The transit yards at dawn.

Usage: python3 tools/levelgen/level2.py scenes/levels/level_02_transit.tscn

Built for Simple (auto-run) first: forward-only, every gap clears with a
full jump at run speed. Shards sit on the high lines for Classic players.
  S1 Platform + Viaduct A — onto the roofs of a parked train, slide the
                            signal gantry
  S2 Viaduct B            — container stack (shard), vault the buffer stop
  S3 Crane gap            — swing from the crane spreader across the gap
  S4 Viaduct C            — double-stack wagon (shard), grind the rail,
                            SENTINEL patrols
  S5 Crane climb          — wall-run the container tower, cross the jib
                            (shard), drop to the last line
  S6 Viaduct D            — chase along the night train (shard), dive
                            through the signal box
  S7 Control roof         — out of the yards (finish)
"""
import sys
from levelkit import build, col, dive_window

OUT = sys.argv[1] if len(sys.argv) > 1 else "scenes/levels/level_02_transit.tscn"

blocks, tricks = [], []


def viaduct(name, x0, x1, y, seed):
    blocks.append((f"{name}_Deck", x0, y, x1 - x0, 30, dict(seed_value=seed, girder=True)))
    x = x0 + 60
    i = 0
    while x < x1 - 80:
        blocks.append((f"{name}_Pier{i}", x, y + 30, 46, 1400, dict(seed_value=seed + 10 + i, props=False)))
        x += 420
        i += 1


def car(name, x, top, width, seed, **kw):
    blocks.append((name, x, top, width, 110, dict(seed_value=seed, kind="railcar", **kw)))


# S1
blocks.append(("S1_Platform", -600, 0, 1000, 900, dict(seed_value=60, railing=True)))
viaduct("A", 560, 2500, 60, 100)
car("A_Car1", 640, -50, 440, 61)
car("A_Car2", 1120, -50, 440, 62)
car("A_Car3", 1600, -50, 400, 63, warning_light=True)
blocks.append(("A_Gantry", 2180, -160, 60, 176, dict(seed_value=64, girder=True, warning_light=True)))
# S2
viaduct("B", 2700, 4300, 0, 120)
blocks.append(("B_Stack1", 2950, -100, 260, 100, dict(seed_value=65, kind="container")))
blocks.append(("B_Stack2", 3060, -200, 150, 100, dict(seed_value=66, kind="container")))
blocks.append(("B_Buffer", 3700, -110, 40, 110, dict(seed_value=67, props=False, warning_light=True)))
tricks.append(("Trick_Vault", "SPEED_VAULT", (3590, 0), (200, 110), False))
# S3: 560 px crane gap, swing only
tricks.append(("Trick_Swing", "BAR_SWING", (4290, 0), (420, 0), True))
# S4
viaduct("C", 4860, 6500, 0, 140)
car("C_Wagon", 5100, -110, 520, 68)
blocks.append(("C_TopBox", 5200, -210, 300, 100, dict(seed_value=69, kind="container")))
tricks.append(("Trick_Grind", "RAIL_GRIND", (5800, 0), (430, 0), False))
# S5: container tower (wall-run) and the crane jib walkway
blocks.append(("S5_Tower", 6500, -260, 220, 1500, dict(seed_value=70, kind="container", wall_run=True, wall_run_left=True)))
blocks.append(("S5_Jib", 6720, -260, 1000, 16, dict(seed_value=71, girder=True, one_way=True, warning_light=True)))
# S6
viaduct("D", 7800, 10000, -40, 160)
car("D_Car1", 8000, -150, 420, 72)
car("D_Car2", 8460, -150, 420, 73)
car("D_Car3", 8920, -150, 420, 74, warning_light=True)
dive_window(blocks, tricks, "SignalBox", 9640, -40, 75)
# S7
blocks.append(("S7_Control", 10100, -40, 1300, 1000, dict(seed_value=77, railing=True)))
blocks.append(("S7_Beyond", 11400, 60, 900, 1200, dict(seed_value=78, warning_light=True)))

cfg = dict(
    node_name="Level02", level_id="level_02", kill_y=900,
    intro=("DISTRICT 02", "THE TRANSIT YARDS · DAWN"),
    sky=dict(top_color=col("1f2a52"), mid_color=col("8a4f7a"), horizon_color=col("ffb070"), glow_color=col("ffe0a8"),
             glow_x=0.72, horizon_y=0.8, alarm_color="Color(1, 0.4, 0.25, 0)", shaft_color="Color(1, 0.85, 0.6, 0.08)", seed_value=7),
    palette=dict(face_color=col("7a5878"), shade_color=col("563e63"), edge_color=col("ffd6ae"), haze_color=col("f3b08e"),
                 window_dark=col("4e3a63"), window_lit=col("ffe7c2"), glow_color=col("ffc890"), accent_red=col("ff5a3c")),
    vista_board="TRANSIT SUSPENDED",
    grade=dict(shadow="Color(0.05, 0.015, 0.035, 1)", vignette=0.3),
    blocks=blocks, tricks=tricks,
    swing_bars=[((4390, -80), (4650, -80))],
    cranes=[
        dict(pos=(4100, 700), height=1500.0, jib_right=760.0, jib_left=260.0, hook_x=420.0, hook_len=692.0, load_container=False),
        dict(pos=(6610, 700), height=1240.0, jib_right=1200.0, jib_left=300.0, hook_x=900.0, hook_len=420.0),
        dict(pos=(1300, 700), height=1300.0, jib_right=600.0, jib_left=220.0, hook_x=380.0, hook_len=520.0, color="Color(0.12, 0.08, 0.12, 1)"),
    ],
    checkpoints=[(2300, 60), (2800, 0), (4950, 0), (6300, 0), (7900, -40), (9420, -40)],
    shards=[(1340, -190), (3135, -300), (5350, -320), (7600, -360), (9130, -290)],
    billboards=[
        (-250, 0, ["TRANSIT YARDS", "NORTH"], 0, (260, 90), 70),
        (2900, 0, ["SENTINEL ACTIVE"], 0, (240, 60), 60),
        (5000, 0, ["REMAIN INDOORS"], 2, (240, 60), 60),
        (10300, -40, ["DISTRICT 03 · CENTRAL SPIRE"], 0, (320, 60), 90),
    ],
    wanted_text="TRANSIT AUTHORITY",
    wanted=[(10950, -40, (250, 76), 120), (11520, 60, (320, 96), 100), (11220, -40, (360, 110), 330)],
    ending=dict(stop_x=10820, look_at=(11200, -380), kicker="DISTRICT 02  ·  TRANSIT YARDS",
                outro=("THE SPIRE", "NEXT  ·  DISTRICT 03"), par=(32, 42, 55)),
    drones=[((5400, -430), (380, 0)), ((6150, -460), (-300, 0))],
    chase=dict(start_x=7900, end_x=9600, hunter_at=(7400, -700)),
    sky_drones=[(1800, -420, 20), (4600, -520, -25), (8400, -560, 15)],
    hints=[
        (-560, -300, "A / D  RUN      W / SPACE  JUMP", "HOLD LEFT SIDE TO RUN · SWIPE UP TO JUMP", "◀ ▶ RUN · JUMP BUTTON TO JUMP"),
        (1960, -260, "S / ↓ / SHIFT WHILE RUNNING: SLIDE", "SWIPE DOWN: SLIDE UNDER THE GANTRY", "SLIDE BUTTON UNDER THE GANTRY"),
        (4020, -330, "S / ↓ AT THE MARKER: SWING ACROSS", "SWIPE DOWN AT THE MARKER: SWING ACROSS", "SLIDE AT THE MARKER: SWING ACROSS"),
        (6200, -420, "RUN INTO THE CYAN WALL", "RUN INTO THE CYAN WALL", "RUN INTO THE CYAN WALL"),
        (9300, -330, "S / ↓ AT THE MARKER: DIVE THROUGH", "SWIPE DOWN AT THE MARKER: DIVE THROUGH", "SLIDE AT THE MARKER: DIVE THROUGH"),
    ],
    spawn=(-300, 0), finish=(10500, -40),
)
build(cfg, OUT)
