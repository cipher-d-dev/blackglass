"""Level 7 — The Towers. The business district by day: glass office towers,
one still going up, and SENTINEL's scanners in every lobby. A bright,
detailed city behind a black play layer.

Usage: python3 tools/levelgen/level7.py scenes/levels/level_07_towers.tscn

  S1 Plaza roofs    — lobby scanners on the roofs (jump low, slide high)
  S2 Service stack  — wall-jump shaft up the tower
  S3 Updrafts       — long glide between the towers on rising air
  S4 Office floor   — run through an open-plan floor, scanners, the wall
                      screen (COURIER: PROCEED.), dive out of the window
  S5 Plant deck     — a mechatron on the deck, high gates, drones
  S6 Second stack   — shaft, then the parachute drop to the low roofs
  S7 Low roofs      — the long hunter chase under the towers; swing
  S8 Tower crown    — flip, wall-run the crown, over (finish)
"""
import sys
from levelkit import build, col, shaft, wall_finale, dive_window

OUT = sys.argv[1] if len(sys.argv) > 1 else "scenes/levels/level_07_towers.tscn"
blocks, tricks = [], []
NP = dict(props=False)
blocks += [
    ("S1_Boot", -600, 0, 1500, 1600, dict(seed_value=300)),
    ("S1_Slab1", 1100, -60, 800, 1600, dict(seed_value=301)),
    ("S1_Slab2", 2100, -140, 1000, 1600, dict(seed_value=302)),
]
top, right = shaft(blocks, "S2", 3100, -140, 303)          # roof -680, edge 4220
blocks += [
    ("S4_Wall", 7600, -500, 1450, 1800, dict(seed_value=310)),
    # The floors above the office Kael runs through.
    ("S4_Upper", 7950, -1400, 900, 560, dict(seed_value=319, **NP)),
]
dive_window(blocks, tricks, "Firewall", 8850, -500, 311)
blocks += [
    ("S4_Slab", 9200, -420, 1000, 1800, dict(seed_value=313)),
    ("S4_Step", 10400, -560, 500, 1800, dict(seed_value=314)),
    ("S4_Cover", 10700, -670, 50, 110, dict(seed_value=315, **NP)),
    ("S5_Hall", 11050, -560, 2250, 1800, dict(seed_value=316)),
    ("S5_Raised", 12500, -700, 420, 16, dict(seed_value=317, girder=True, one_way=True)),
]
tricks.append(("Trick_Vault", "SPEED_VAULT", (10590, -560), (200, 110), False))
top2, right2 = shaft(blocks, "S6", 13500, -560, 318)       # roof -1100, edge 14620
blocks += [
    ("S7_Stream1", 15700, -300, 2800, 1800, dict(seed_value=320)),
    ("S7_Stream2", 18700, -360, 1900, 1800, dict(seed_value=321)),
    ("S7_Stream3", 21020, -360, 2180, 1800, dict(seed_value=322)),
    ("S7_Stream4", 23450, -440, 2700, 1800, dict(seed_value=324)),
]
tricks.append(("Trick_Swing", "BAR_SWING", (20590, -360), (420, 0), True))
ox, oy = wall_finale(blocks, tricks, "S8", 25370, -440, 323)
blocks.append(("S8_Node", ox, oy, 1400, 2200, dict(seed_value=326, **NP)))

AIR = "Color(1, 1, 1, 0.16)"
cfg = dict(
    node_name="Level07", level_id="level_07", kill_y=1500, world="towers",
    intro=("DISTRICT 07", "THE TOWERS · BUSINESS DISTRICT · DAY"),
    sky=dict(seed_value=7),
    palette=dict(edge_color=col("ffffff"), accent_red=col("ff4030")),
    grade=dict(shadow="Color(0.0, 0.0, 0.0, 1)", vignette=0.14),
    blocks=blocks, tricks=tricks,
    scan_gates=[
        # S1: learn them one at a time, then together.
        dict(pos=(500, 0), height=56), dict(pos=(1500, -60), height=420, gap=54),
        dict(pos=(2400, -140), height=56), dict(pos=(2900, -140), height=420, gap=54),
        # S4 gauntlet.
        dict(pos=(8150, -500), height=56), dict(pos=(8560, -500), height=300, gap=54),
        dict(pos=(9620, -420), height=420, gap=54), dict(pos=(9990, -420), height=56),
        # S5 hall.
        dict(pos=(11400, -560), height=420, gap=54), dict(pos=(12380, -560), height=56),
        # S7 trace: fast alternation under the chase.
        dict(pos=(16300, -300), height=56), dict(pos=(16750, -300), height=420, gap=54),
        dict(pos=(17250, -300), height=56), dict(pos=(17700, -300), height=420, gap=54),
        dict(pos=(18150, -300), height=56), dict(pos=(19200, -360), height=420, gap=54),
        dict(pos=(19650, -360), height=56), dict(pos=(21500, -360), height=420, gap=54),
        dict(pos=(21950, -360), height=56), dict(pos=(22500, -360), height=420, gap=54),
        dict(pos=(23900, -440), height=420, gap=54), dict(pos=(24350, -440), height=56),
        dict(pos=(24800, -440), height=420, gap=54),
    ],
    # The office's wall screen: SENTINEL's own words, in the SOS typeface.
    system_texts=[dict(pos=(8240, -700), text="COURIER: PROCEED.", range=380)],
    offices=[dict(pos=(7950, -500), size=(900, 340))],
    billboards=[
        (-300, 0, ["HALCYON FINANCIAL", "TOWER 3"], 0, (300, 80), 70),
        (11150, -560, ["PLANT DECK · STAFF ONLY"], 0, (320, 60), 80),
        (15900, -300, ["SCAN IN · SCAN OUT"], 0, (280, 60), 90),
    ],
    glides=[dict(pos=(right + 10, top), size=(300, 700), card=(-160, -150), land_x=7700),
            dict(pos=(right2 + 10, top2), size=(300, 700), card=(-160, -150), land_x=15800, mode="parachute")],
    updrafts=[dict(pos=(5000, -1700), size=(220, 2600), lift=430.0, tint=AIR),
              dict(pos=(5900, -1700), size=(220, 2600), lift=430.0, tint=AIR),
              dict(pos=(6800, -1700), size=(220, 2600), lift=430.0, tint=AIR)],
    swing_bars=[((20690, -440), (20950, -440))],
    chase=dict(start_x=15800, end_x=24900, hunter_at=(15300, -900)),
    mechs=[dict(pos=(12100, -560), half=160.0, speed=55.0, range=700.0)],
    drones=[((2500, -470), (300, 0)), ((9600, -760), (-280, 0)), ((11800, -900), (360, 0)), ((12900, -950), (-300, 0)),
            ((17000, -650), (-300, 0))],
    checkpoints=[(1150, -60), (2150, -140), (3150, -140), (4100, top), (7700, -500), (9250, -420), (10450, -560),
                 (11100, -560), (13550, -560), (14100, top2), (15800, -300), (18750, -360), (21100, -360), (23500, -440), (25400, -440)],
    shards=[(1500, -200), (2950, -360), (5000, -1250), (6800, -1300), (8250, -620), (10150, -560),
            (12700, -900), (14400, -1300), (17700, -470), (20400, -560), (23330, -620), (24600, -560)],
    hints=[
        (300, -200, "RED BEAM LOW: JUMP IT", "RED BEAM LOW: SWIPE UP", "RED BEAM LOW: JUMP IT"),
        (1250, -260, "RED BEAM HIGH: SLIDE UNDER", "RED BEAM HIGH: SWIPE DOWN", "RED BEAM HIGH: SLIDE UNDER"),
        (4400, top - 260, "OFF THE STACK: RIDE THE AIR UP", "OFF THE STACK: RIDE THE AIR UP", "OFF THE STACK: RIDE THE AIR UP"),
        (14700, top2 - 260, "OFF THE STACK: THE CHUTE OPENS", "OFF THE STACK: THE CHUTE OPENS", "OFF THE STACK: THE CHUTE OPENS"),
    ],
    wanted_text="TOWERS SECURITY",
    wanted=[(ox + 360, oy, (250, 76), 120), (ox + 920, oy, (320, 96), 100), (ox + 640, oy, (360, 110), 330)],
    ending=dict(stop_x=ox + 420, look_at=(ox + 640, oy - 380), kicker="DISTRICT 07  ·  THE TOWERS",
                outro=("THE EXPRESSWAY", "NEXT  ·  DISTRICT 08"), par=(75, 95, 125)),
    spawn=(-300, 0), finish=(ox + 260, oy),
)
build(cfg, OUT)
