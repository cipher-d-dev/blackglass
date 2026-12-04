"""Level 10 — The Core. Inside the Central Spire, down to SENTINEL's core and
the transmitter Iris built the key for. Director Hale's command unit is on
the deck.

Usage: python3 tools/levelgen/level10.py scenes/levels/level_10_core.tscn

  S1 Breach        — the spire's outer decks: vent dive, vault, drones
  S2 Shaft         — wall-jump up into the spire
  S3 Server hall   — scan gates and a mechatron between the racks
  S4 Cooling roofs — swing the gap
  S5 Coolant drop  — down to the core hall: gates, a second mechatron
  S6 Shaft         — up to the command deck
  S7 Command deck  — the arena: the deck seals and Kael fights Hale's
                     command unit head-on (kicks while its vents glow; jump
                     shockwaves and low lasers, slide under high ones)
  S8 Transmitter   — wall finale onto the transmitter (finish, finale)
"""
import sys
from levelkit import build, col, shaft, wall_finale, dive_window

OUT = sys.argv[1] if len(sys.argv) > 1 else "scenes/levels/level_10_core.tscn"
blocks, tricks = [], []
NP = dict(props=False)
DECK = dict(props=False, railing=True)
blocks += [
    ("S1_Start", -600, 0, 1500, 1500, dict(seed_value=500)),
    ("S1_Roof2", 1100, -80, 1000, 1500, dict(seed_value=501, warning_light=True)),
    ("S1_Roof3", 2300, -40, 1200, 1500, dict(seed_value=503)),
    ("S1_Cover", 2900, -150, 50, 110, dict(seed_value=504, **NP)),
]
dive_window(blocks, tricks, "Vent", 1700, -80, 505)
tricks.append(("Trick_Vault", "SPEED_VAULT", (2790, -40), (200, 110), False))
top, right = shaft(blocks, "S2", 3700, -40, 507)               # roof -580, edge 4820
blocks += [
    ("S3_Hall", 5000, -500, 2600, 1800, dict(seed_value=510)),
    ("S4_Roof1", 7800, -460, 1600, 1800, dict(seed_value=511, warning_light=True)),
    ("S4_Roof2", 9820, -460, 1500, 1800, dict(seed_value=512)),
    ("S5_Core", 11500, -300, 2200, 1800, dict(seed_value=513, railing=True)),
]
tricks.append(("Trick_Swing", "BAR_SWING", (9390, -460), (420, 0), True))
top2, right2 = shaft(blocks, "S6", 13900, -300, 515)            # roof -840, edge 15020
DECK_Y = -760
ARENA = (15400, 17800)
blocks += [("S7_Deck", 15020, DECK_Y, 5160, 2000, dict(seed_value=520, **DECK))]
ox, oy = wall_finale(blocks, tricks, "S8", 19200, DECK_Y, 522)
blocks.append(("S8_Transmitter", ox, oy, 1400, 2400, dict(seed_value=525, **NP)))


cfg = dict(
    node_name="Level10", level_id="level_10", kill_y=1500, world="core",
    intro=("DISTRICT 10", "THE CORE · SENTINEL"),
    sky=dict(top_color=col("050206"), mid_color=col("220810"), horizon_color=col("8a1822"), glow_color=col("ff4a3a"),
             glow_x=0.6, horizon_y=0.82, alarm_color="Color(1, 0.2, 0.15, 0.35)", shaft_color="Color(1, 0.3, 0.25, 0.05)", seed_value=71),
    palette=dict(face_color=col("2a1418"), shade_color=col("1a0a0e"), edge_color=col("ff7a66"), haze_color=col("6a2028"),
                 window_dark=col("140608"), window_lit=col("ffb0a0"), glow_color=col("ff5a48"), accent_red=col("ff3030")),
    vista_board="SENTINEL CORE · ALL SYSTEMS NOMINAL",
    grade=dict(shadow="Color(0.04, 0.0, 0.01, 1)", vignette=0.36),
    blocks=blocks, tricks=tricks,
    scan_gates=[
        dict(pos=(5700, -500), height=56), dict(pos=(6300, -500), height=420, gap=54),
        dict(pos=(12100, -300), height=420, gap=54), dict(pos=(13200, -300), height=56),
    ],
    mechs=[dict(pos=(7000, -500), half=120.0, speed=45.0, range=700.0),
           dict(pos=(12700, -300), half=120.0, speed=50.0, range=700.0)],
    boss=dict(pos=(ARENA[1] - 500, DECK_Y), script="res://scripts/enemies/hale_duel.gd", min_x=ARENA[0]),
    arena=dict(start_x=ARENA[0] + 250, min_x=ARENA[0], max_x=ARENA[1], floor_y=DECK_Y),
    drones=[((1500, -420), (300, 0)), ((5600, -900), (-300, 0)), ((8600, -900), (360, 0)), ((10400, -900), (-300, 0)),
            ((12400, -760), (400, 0))],
    swing_bars=[((9490, -540), (9750, -540))],
    checkpoints=[(1150, -80), (2350, -40), (3750, -40), (4700, top), (5050, -500), (7850, -460), (9870, -460),
                 (11550, -300), (13950, -300), (14900, top2), (15100, DECK_Y), (ARENA[1] + 150, DECK_Y)],
    shards=[(1400, -300), (3100, -300), (4300, -1000), (6000, -800), (8400, -700), (9620, -760), (10800, -700),
            (12600, -600), (14400, -1100), (16000, -1000), (16700, -1050), (17300, -1000), (18300, -1000),
            (19600, -1200), (ox + 200, oy - 200)],
    billboards=[
        (-300, 0, ["SPIRE · SERVICE LEVEL"], 0, (300, 60), 70),
        (5100, -500, ["SERVER HALL B"], 0, (240, 60), 80),
        (11600, -300, ["CORE COOLANT"], 0, (240, 60), 80),
        (15200, DECK_Y, ["COMMAND DECK · DIR. HALE"], 0, (340, 60), 100),
    ],
    wanted_text="SENTINEL CORE",
    wanted=[(ox + 360, oy, (250, 76), 120), (ox + 920, oy, (320, 96), 100), (ox + 640, oy, (360, 110), 330)],
    ending=dict(stop_x=ox + 420, look_at=(ox + 640, oy - 380), kicker="DISTRICT 10  ·  THE CORE",
                outro=("THE UNDERCITY", "NEXT  ·  DISTRICT 11"), par=(85, 105, 140), finale=True, camera_offset=(140, -90)),
    sky_drones=[(3000, -900, 20), (9000, -1200, -20), (16000, -1500, 15), (21000, -1500, -15), (26000, -1700, 10)],
    hints=[
        (15100, DECK_Y - 300, "HALE'S COMMAND UNIT IS AHEAD", "HALE'S COMMAND UNIT IS AHEAD", "HALE'S COMMAND UNIT IS AHEAD"),
    ],
    spawn=(-300, 0), finish=(ox + 260, oy),
)
build(cfg, OUT)
