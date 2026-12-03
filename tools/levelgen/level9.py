"""Level 9 — The Uplink. The half-built broadcast tower at dawn: the one
transmitter in Halcyon SENTINEL does not run. Cranes everywhere.

Usage: python3 tools/levelgen/level9.py scenes/levels/level_09_uplink.tscn

  S1 Site          — site roofs, a SENTINEL patrol, vault the stack of panels
  S2 Crane one     — run onto the hanging container, ride it over the gap
  S3 Deck          — a mechatron on the deck; wall-jump the core
  S4 Crane two     — from the core top across the drop, drones on the jib
  S5 Access roads  — a motorbike down the access roads: ramps, barriers
  S6 Bail          — thrown over the barrier at the bottom
  S7 Tower base    — the hunter chase, swing the gap, wall-jump the base
  S8 Crane three   — the last ride, up to the summit (white eye watching)
  S9 Summit        — wall finale onto the transmitter deck (finish)
"""
import sys
from levelkit import build, col, shaft, wall_finale

OUT = sys.argv[1] if len(sys.argv) > 1 else "scenes/levels/level_09_uplink.tscn"
blocks, tricks = [], []
NP = dict(props=False)
DECK = dict(props=False, railing=True)
blocks += [
    ("S1_Start", -600, 0, 1500, 1500, dict(seed_value=400)),
    ("S1_Roof2", 1100, -80, 1100, 1500, dict(seed_value=401, warning_light=True)),
    ("S1_Roof3", 2400, -40, 900, 1500, dict(seed_value=402)),
    ("S1_Panels", 2850, -150, 50, 110, dict(seed_value=403, **NP)),
    ("S3_Deck", 4780, -230, 1820, 1600, dict(seed_value=404, railing=True)),
]
tricks.append(("Trick_Vault", "SPEED_VAULT", (2740, -40), (200, 110), False))
top, right = shaft(blocks, "S3", 6600, -230, 405)            # roof -770, edge 7720
blocks += [
    ("S4_Roof", 9400, -880, 1600, 1800, dict(seed_value=410, **NP)),
    # Access roads, stepping down.
    ("S5_Road1", 11100, -800, 1800, 1800, dict(seed_value=411, **DECK)),
    ("S5_Road2", 13200, -700, 1800, 1800, dict(seed_value=412, **DECK)),
    ("S5_Barrier1", 13900, -742, 34, 42, dict(seed_value=413, **NP)),
    ("S5_Road3", 15300, -620, 1900, 1800, dict(seed_value=414, **DECK)),
    ("S5_Road4", 17500, -560, 2000, 1800, dict(seed_value=415, **DECK)),
    ("S5_Barrier2", 18100, -602, 34, 42, dict(seed_value=416, **NP)),
    ("S6_Wall", 19500, -760, 120, 1800, dict(seed_value=417, warning_light=True, **NP)),
    ("S7_Roof1", 19660, -820, 2140, 1900, dict(seed_value=418)),
    ("S7_Roof2", 22000, -760, 1400, 1900, dict(seed_value=419, warning_light=True)),
    ("S7_Roof3", 23820, -760, 1180, 1900, dict(seed_value=420)),
]
tricks.append(("Trick_Swing", "BAR_SWING", (23390, -760), (420, 0), True))
top2, right2 = shaft(blocks, "S7", 25000, -760, 421)         # roof -1300, edge 26120
blocks += [
    ("S9_Summit", 27700, -1540, 2200, 2400, dict(seed_value=425)),
]
ox, oy = wall_finale(blocks, tricks, "S9", 28400, -1540, 426)
blocks.append(("S9_Transmitter", ox, oy, 1400, 2400, dict(seed_value=429, **NP)))

cfg = dict(
    node_name="Level09", level_id="level_09", kill_y=1500,
    intro=("DISTRICT 09", "THE UPLINK · DAWN"),
    sky=dict(top_color=col("16223e"), mid_color=col("5a6688"), horizon_color=col("ffb48a"), glow_color=col("ffe4b8"),
             glow_x=0.35, horizon_y=0.8, alarm_color="Color(1, 0.5, 0.3, 0)", shaft_color="Color(1, 0.85, 0.6, 0.07)", seed_value=57),
    palette=dict(face_color=col("4a5470"), shade_color=col("323a52"), edge_color=col("ffd2b0"), haze_color=col("8a8aa8"),
                 window_dark=col("262c40"), window_lit=col("ffe8c8"), glow_color=col("ffb88a"), accent_red=col("ff5040")),
    vista_board="UPLINK · NO UNAUTHORISED TRANSMISSION",
    grade=dict(shadow="Color(0.02, 0.02, 0.06, 1)", vignette=0.28),
    layer_overrides={"Far": dict(base_y=760.0), "Back": dict(base_y=800.0), "Mid": dict(base_y=860.0), "Near": dict(base_y=900.0)},
    blocks=blocks, tricks=tricks,
    crane_rides=[
        dict(pos=(3430, -10), travel=(1400, -280), duration=3.8, launch=(380, -380)),
        dict(pos=(7850, -740), travel=(1620, -170), duration=4.2, launch=(380, -380)),
        dict(pos=(26250, -1270), travel=(1500, -300), duration=4.4, launch=(380, -380)),
    ],
    ramps=[dict(pos=(12650, -800), length=250, rise=70), dict(pos=(14750, -700), length=250, rise=70),
           dict(pos=(16950, -620), length=250, rise=70)],
    vehicles=[dict(pos=(9800, -880), kind="bike", exit_x=19330, paint="ffb020", cruise_speed=720.0, boost_speed=1000.0)],
    mechs=[dict(pos=(5700, -230), half=150.0, speed=55.0, range=700.0)],
    drones=[((1700, -420), (320, 0)), ((5200, -620), (-300, 0)), ((8600, -1300), (400, 0)), ((14200, -1100), (500, 0)),
            ((16400, -1000), (-400, 0)), ((22600, -1150), (300, 0))],
    watchers=[(28900, -2050, 160)],
    chase=dict(start_x=19800, end_x=24800, hunter_at=(19200, -1400)),
    swing_bars=[((23490, -840), (23750, -840))],
    checkpoints=[(1150, -80), (2450, -40), (4900, -230), (6650, -230), (7600, top), (9450, -880), (11200, -800),
                 (13300, -700), (15400, -620), (17600, -560), (19700, -820), (22050, -760), (23870, -760),
                 (25050, -760), (26000, top2), (27800, -1540)],
    shards=[(1600, -300), (3000, -300), (4130, -190), (6100, -480), (7000, -1100), (8660, -865), (10400, -1100),
            (12400, -1000), (14600, -950), (16800, -860), (18800, -720), (21000, -1050), (23600, -1000),
            (25600, -1300), (27000, -1460)],
    cranes=[dict(pos=(1800, 1200), height=1700.0, jib_right=700.0, jib_left=260.0, hook_x=420.0, hook_len=600.0),
            dict(pos=(12000, 1200), height=2300.0, jib_right=760.0, jib_left=300.0, hook_x=500.0, hook_len=900.0),
            dict(pos=(21000, 1200), height=2400.0, jib_right=680.0, jib_left=260.0, hook_x=380.0, hook_len=700.0)],
    billboards=[
        (-300, 0, ["UPLINK SITE · HARD HATS"], 0, (300, 60), 70),
        (4900, -230, ["DECK 3 · LOAD ZONE"], 0, (260, 60), 80),
        (9500, -880, ["ACCESS ROAD · SITE VEHICLES"], 0, (360, 60), 90),
        (19800, -820, ["TOWER BASE"], 0, (220, 60), 80),
        (27900, -1540, ["TRANSMITTER DECK"], 0, (280, 60), 90),
    ],
    wanted_text="UPLINK SECURITY",
    wanted=[(ox + 360, oy, (250, 76), 120), (ox + 920, oy, (320, 96), 100), (ox + 640, oy, (360, 110), 330)],
    ending=dict(stop_x=ox + 420, look_at=(ox + 640, oy - 380), kicker="DISTRICT 09  ·  THE UPLINK",
                outro=("THE CORE", "NEXT  ·  DISTRICT 10"), par=(75, 95, 125)),
    sky_drones=[(3000, -900, 20), (11000, -1500, -20), (20000, -1500, 15), (26000, -2000, -10)],
    hints=[
        (2900, -320, "RUN ONTO THE CONTAINER: RIDE THE CRANE", "RUN ONTO THE CONTAINER: RIDE THE CRANE", "RUN ONTO THE CONTAINER: RIDE THE CRANE"),
        (9500, -1060, "RUN INTO THE BIKE", "RUN INTO THE BIKE", "RUN INTO THE BIKE"),
    ],
    spawn=(-300, 0), finish=(ox + 260, oy),
)
build(cfg, OUT)
