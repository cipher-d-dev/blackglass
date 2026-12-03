"""Level 8 — The expressway at dusk. Kael takes a car.

Usage: python3 tools/levelgen/level8.py scenes/levels/level_08_expressway.tscn

  S1 Car park      — on foot over the parking-deck roofs to a parked car
  S2 On-ramp       — he gets in; ramp launch onto the elevated expressway
  S3 Overpass      — hop the barriers, a mechatron walks the deck (hop its wave)
  S4 Broken span   — ramp + hop the collapsed section, drones overhead, boost
  S5 Bail-out      — the road ends at a SENTINEL blockade; he bails onto the roofs
  S6 Toll tower    — on foot: wall finale up the toll tower (finish)
"""
import sys
from levelkit import build, col, wall_finale

OUT = sys.argv[1] if len(sys.argv) > 1 else "scenes/levels/level_08_expressway.tscn"
blocks, tricks = [], []
DECK = dict(props=False, railing=True)
blocks += [
    # S1 on foot.
    ("S1_Start", -600, 0, 1300, 1000, dict(seed_value=200)),
    ("S1_Deck1", 850, -80, 600, 1080, dict(seed_value=201, warning_light=True)),
    ("S1_Garage", 1580, -60, 1000, 1060, dict(seed_value=202, props=False)),
    # S2/S3: expressway deck, slightly lower than the ramp lip.
    ("S3_Deck1", 2860, -40, 2300, 1040, dict(seed_value=203, **DECK)),
    ("S3_Barrier1", 3500, -82, 34, 42, dict(seed_value=204, props=False)),
    ("S3_Barrier2", 4700, -82, 34, 42, dict(seed_value=205, props=False)),
    # S4: span collapsed; the far side sits higher.
    ("S4_Deck2", 5520, -120, 2500, 1120, dict(seed_value=206, **DECK)),
    ("S4_Barrier3", 6500, -162, 34, 42, dict(seed_value=207, props=False)),
    ("S4_Deck3", 8300, -40, 2100, 1040, dict(seed_value=208, **DECK)),
    # S5: the blockade wall at the end of the road.
    ("S5_Blockade", 10400, -260, 120, 1260, dict(seed_value=209, warning_light=True, props=False)),
    ("S6_Roof1", 10560, -320, 1640, 1320, dict(seed_value=210)),
]
ox, oy = wall_finale(blocks, tricks, "S6", 11400, -320, 211)
blocks.append(("S6_Toll", ox, oy, 1400, 1520, dict(seed_value=213, props=False, warning_light=True)))

cfg = dict(
    node_name="Level08", level_id="level_08", kill_y=1100,
    intro=("DISTRICT 08", "THE EXPRESSWAY · DUSK"),
    sky=dict(top_color=col("120a24"), mid_color=col("4a1c4a"), horizon_color=col("ff8a4a"), glow_color=col("ffd08a"),
             glow_x=0.7, horizon_y=0.8, alarm_color="Color(1, 0.4, 0.5, 0.25)", shaft_color="Color(1, 0.75, 0.5, 0.05)", seed_value=48),
    palette=dict(face_color=col("3a2040"), shade_color=col("26142e"), edge_color=col("ffb890"), haze_color=col("a0506a"),
                 window_dark=col("1e0c22"), window_lit=col("ffe2b8"), glow_color=col("ff9a6a"), accent_red=col("ff4060")),
    vista_board="KEEP MOVING · KEEP SCANNED",
    grade=dict(shadow="Color(0.03, 0.0, 0.05, 1)", vignette=0.3),
    blocks=blocks, tricks=tricks,
    ramps=[dict(pos=(2330, -60), length=250, rise=70), dict(pos=(4900, -40), length=260, rise=80)],
    vehicles=[dict(pos=(1900, -60), kind="car", exit_x=10230, paint="d63a2a")],
    mechs=[dict(pos=(4200, -40), half=140.0, speed=40.0, range=900.0)],
    drones=[((6200, -560), (500, 0)), ((7600, -520), (400, 0))],
    checkpoints=[(900, -80), (1650, -60), (3000, -40), (5600, -120), (8400, -40), (10600, -320)],
    shards=[(1200, -300), (2700, -210), (5340, -240), (6900, -200), (9300, -110), (10900, -560)],
    cranes=[dict(pos=(3400, 1000), height=1500.0, jib_right=760.0, jib_left=260.0, hook_x=520.0, hook_len=520.0),
            dict(pos=(9000, 1000), height=1700.0, jib_right=640.0, jib_left=300.0, hook_x=360.0, hook_len=640.0)],
    billboards=[
        (-300, 0, ["LEVEL 4 · PARKING"], 0, (240, 60), 70),
        (2900, -40, ["EXPRESSWAY · NO PEDESTRIANS"], 0, (360, 60), 110),
        (5700, -120, ["SPAN CLOSED"], 0, (220, 60), 90),
        (10600, -320, ["DISTRICT 09 · UPLINK"], 0, (300, 60), 90),
    ],
    wanted_text="EXPRESSWAY SECURITY",
    wanted=[(ox + 560, oy, (250, 76), 120), (ox + 1120, oy, (320, 96), 100), (ox + 840, oy, (360, 110), 330)],
    ending=dict(stop_x=ox + 620, look_at=(ox + 840, oy - 380), kicker="DISTRICT 08  ·  THE EXPRESSWAY",
                outro=("THE UPLINK", "NEXT  ·  DISTRICT 09"), par=(40, 52, 70)),
    sky_drones=[(2500, -600, 20), (6000, -800, -20), (9800, -700, 15)],
    hints=[
        (1700, -260, "RUN INTO THE CAR", "RUN INTO THE CAR", "RUN INTO THE CAR"),
        (3100, -260, "JUMP: HOP   ·   SLIDE: BOOST", "SWIPE UP: HOP   ·   SWIPE DOWN: BOOST", "JUMP: HOP   ·   SLIDE: BOOST"),
        (4700, -280, "HOP OFF THE RAMP", "SWIPE UP OFF THE RAMP", "HOP OFF THE RAMP"),
    ],
    spawn=(-300, 0), finish=(ox + 460, oy),
)
build(cfg, OUT)
