"""Level 8 — The expressway at dusk. Kael takes a car.

Usage: python3 tools/levelgen/level8.py scenes/levels/level_08_expressway.tscn

  S1 Approach      — on foot over the roofs, dive the vent, wall-jump the shaft
  S3 Car park      — vault the deck, drop to the parking roof, run into the car
  S4 On-ramp       — ramp launch onto the elevated expressway
  S5 Overpass      — hop the barriers, a mechatron walks the deck
  S6 Broken spans  — ramps and hops over collapsed sections, drones overhead,
                     a second mechatron
  S7 Blockade      — the road ends at a SENTINEL wall; he is thrown over it
  S8 Toll roofs    — the hunter chase on foot, swing the gap
  S9 Service stack— wall-jump up, vault and dive the toll roofs
  S10 Toll tower   — wall finale (finish)
"""
import sys
from levelkit import build, col, shaft, wall_finale, dive_window

OUT = sys.argv[1] if len(sys.argv) > 1 else "scenes/levels/level_08_expressway.tscn"
blocks, tricks = [], []
DECK = dict(props=False, railing=True)
NP = dict(props=False)
blocks += [
    # S1 on foot.
    ("S1_Start", -600, 0, 1500, 1200, dict(seed_value=200)),
    ("S1_Roof2", 1100, -100, 900, 1300, dict(seed_value=201, warning_light=True)),
    ("S1_Roof3", 2100, -60, 900, 1300, dict(seed_value=202)),
]
dive_window(blocks, tricks, "Vent", 1700, -100, 203)
top, right = shaft(blocks, "S2", 3000, -60, 205)            # roof -600, edge 4120
blocks += [
    ("S3_Deck", 4300, -500, 1100, 1700, dict(seed_value=208)),
    ("S3_Cover", 4800, -610, 50, 110, dict(seed_value=209, **NP)),
    ("S3_Garage", 5600, -300, 1600, 1500, dict(seed_value=210, **NP)),
    # Drive.
    ("S5_Deck1", 7480, -260, 2300, 1500, dict(seed_value=211, **DECK)),
    ("S5_Barrier1", 8120, -302, 34, 42, dict(seed_value=212, **NP)),
    ("S6_Deck2", 10140, -340, 2500, 1500, dict(seed_value=214, **DECK)),
    ("S6_Barrier3", 11120, -382, 34, 42, dict(seed_value=215, **NP)),
    ("S6_Deck3", 12920, -260, 2100, 1500, dict(seed_value=216, **DECK)),
    ("S6_Deck4", 15400, -340, 2800, 1500, dict(seed_value=217, **DECK)),
    ("S6_Barrier4", 16100, -382, 34, 42, dict(seed_value=218, **NP)),
    ("S6_Barrier5", 17500, -382, 34, 42, dict(seed_value=219, **NP)),
    ("S7_Deck5", 18500, -260, 2100, 1500, dict(seed_value=220, **DECK)),
    ("S7_Blockade", 20600, -480, 120, 1700, dict(seed_value=221, warning_light=True, **NP)),
    # S8 on foot again.
    ("S8_Roof1", 20760, -540, 2240, 1700, dict(seed_value=222)),
    ("S8_Roof2", 23200, -480, 1400, 1700, dict(seed_value=223, warning_light=True)),
    ("S8_Roof3", 25020, -480, 1580, 1700, dict(seed_value=224)),
]
tricks.append(("Trick_Vault", "SPEED_VAULT", (4690, -500), (200, 110), False))
tricks.append(("Trick_Swing", "BAR_SWING", (24590, -480), (420, 0), True))
top3, right3 = shaft(blocks, "S9", 26600, -480, 226)     # roof -1020, edge 27720
blocks += [
    ("S9_Roof1", 27900, -900, 1500, 1800, dict(seed_value=230)),
    ("S9_Cover", 28500, -1010, 50, 110, dict(seed_value=231, **NP)),
    ("S9_Roof2", 29600, -860, 2400, 1800, dict(seed_value=233, railing=True)),
]
tricks.append(("Trick_Vault2", "SPEED_VAULT", (28390, -900), (200, 110), False))
dive_window(blocks, tricks, "Toll", 29200, -900, 234)
ox, oy = wall_finale(blocks, tricks, "S10", 31200, -860, 236)
blocks.append(("S10_Toll", ox, oy, 1400, 2000, dict(seed_value=228, **NP)))

cfg = dict(
    node_name="Level08", level_id="level_08", kill_y=1300,
    intro=("DISTRICT 08", "THE EXPRESSWAY · DUSK"),
    sky=dict(top_color=col("120a24"), mid_color=col("4a1c4a"), horizon_color=col("ff8a4a"), glow_color=col("ffd08a"),
             glow_x=0.7, horizon_y=0.8, alarm_color="Color(1, 0.4, 0.5, 0.25)", shaft_color="Color(1, 0.75, 0.5, 0.05)", seed_value=48),
    palette=dict(face_color=col("3a2040"), shade_color=col("26142e"), edge_color=col("ffb890"), haze_color=col("a0506a"),
                 window_dark=col("1e0c22"), window_lit=col("ffe2b8"), glow_color=col("ff9a6a"), accent_red=col("ff4060")),
    vista_board="KEEP MOVING · KEEP SCANNED",
    grade=dict(shadow="Color(0.03, 0.0, 0.05, 1)", vignette=0.3),
    blocks=blocks, tricks=tricks,
    ramps=[dict(pos=(6950, -300), length=250, rise=70), dict(pos=(9520, -260), length=260, rise=80),
           dict(pos=(14760, -260), length=260, rise=80)],
    vehicles=[dict(pos=(6000, -300), kind="car", exit_x=20430, paint="d63a2a")],
    mechs=[dict(pos=(8820, -260), half=140.0, speed=40.0, range=900.0),
           dict(pos=(16800, -340), half=160.0, speed=45.0, range=900.0)],
    drones=[((1500, -420), (300, 0)), ((4900, -850), (-260, 0)), ((10800, -680), (500, 0)), ((12200, -640), (400, 0)),
            ((16000, -720), (500, 0)), ((17700, -660), (-400, 0)), ((22000, -900), (400, 0)), ((28800, -1250), (-300, 0)), ((30400, -1200), (360, 0))],
    chase=dict(start_x=20900, end_x=26300, hunter_at=(20300, -1100)),
    swing_bars=[((24690, -560), (24950, -560))],
    checkpoints=[(1150, -100), (2150, -60), (3050, -60), (4000, top), (4350, -500), (5650, -300), (7600, -260),
                 (10250, -340), (13000, -260), (15500, -340), (18600, -260), (20800, -540), (23250, -480), (25100, -480), (26650, -480), (27950, -900), (29650, -860)],
    shards=[(1200, -300), (3500, -900), (5100, -800), (7300, -440), (8900, -420), (10000, -520), (11800, -440),
            (14600, -460), (15200, -560), (17000, -460), (19500, -380), (22500, -760), (24800, -700), (27000, -1400), (28700, -1150), (30500, -1060)],
    cranes=[dict(pos=(3400, 1000), height=1500.0, jib_right=760.0, jib_left=260.0, hook_x=520.0, hook_len=520.0),
            dict(pos=(13600, 1000), height=1700.0, jib_right=640.0, jib_left=300.0, hook_x=360.0, hook_len=640.0),
            dict(pos=(22600, 1000), height=1900.0, jib_right=700.0, jib_left=280.0, hook_x=420.0, hook_len=700.0)],
    billboards=[
        (-300, 0, ["DISTRICT 08 · WESTSIDE"], 0, (300, 60), 70),
        (5700, -300, ["LEVEL 4 · PARKING"], 0, (240, 60), 70),
        (7600, -260, ["EXPRESSWAY · NO PEDESTRIANS"], 0, (360, 60), 110),
        (10300, -340, ["SPAN CLOSED"], 0, (220, 60), 90),
        (15500, -340, ["SENTINEL CHECKPOINT AHEAD"], 0, (340, 60), 100),
        (20900, -540, ["DISTRICT 09 · UPLINK"], 0, (300, 60), 90),
    ],
    wanted_text="EXPRESSWAY SECURITY",
    wanted=[(ox + 360, oy, (250, 76), 120), (ox + 920, oy, (320, 96), 100), (ox + 640, oy, (360, 110), 330)],
    ending=dict(stop_x=ox + 420, look_at=(ox + 640, oy - 380), kicker="DISTRICT 08  ·  THE EXPRESSWAY",
                outro=("THE UPLINK", "NEXT  ·  DISTRICT 09"), par=(70, 90, 120)),
    sky_drones=[(2500, -800, 20), (9000, -800, -20), (16000, -900, 15), (23000, -1100, -15)],
    hints=[
        (5800, -480, "RUN INTO THE CAR", "RUN INTO THE CAR", "RUN INTO THE CAR"),
        (7700, -480, "JUMP: HOP   ·   SLIDE: BOOST", "SWIPE UP: HOP   ·   SWIPE DOWN: BOOST", "JUMP: HOP   ·   SLIDE: BOOST"),
        (9300, -500, "HOP OFF THE RAMP", "SWIPE UP OFF THE RAMP", "HOP OFF THE RAMP"),
    ],
    spawn=(-300, 0), finish=(ox + 260, oy),
)
build(cfg, OUT)
