"""Level 11 — The Undercity. The flooded old city under the Spire, at night:
the white-eyed drone leads Kael down to the Directorate's sealed archive,
where Project Blackglass is laid out on its own screens (Act IV, agreed
4 Dec). The water is a fall: miss a roof and the flood takes a life.

Usage: python3 tools/levelgen/level11.py scenes/levels/level_11_undercity.tscn

  S1 Flooded street — roofs over black water; the white eye says where to go
  S2 Archive hall   — drop into the archive: scan gates, BLACKGLASS / STAGE 1
  S3 Shaft          — wall-jump up out of the hall
  S4 Old roofs      — a Sentinel on the roofs, swing the gap
  S5 Records vault  — STAGE 2 · CLEARANCE, the courier blind spot, a Sentinel
  S6 Flood run      — the hunter comes in after him across the water
  S7 Shaft          — up to the old maglev platform
  S8 Platform       — SENTINEL: HALE IS RUNNING. HE HAS IRIS.
  S9 Finale         — wall finale over to the maglev station (finish)
"""
import sys
from levelkit import build, col, shaft, wall_finale

OUT = sys.argv[1] if len(sys.argv) > 1 else "scenes/levels/level_11_undercity.tscn"
blocks, tricks = [], []
NP = dict(props=False)
ARCH = dict(props=False, railing=True, overgrown=False)   # sealed concrete: nothing grows in here
WATER_Y = 150

blocks += [
    ("S1_Start", -600, 0, 1500, 1500, dict(seed_value=600)),
    ("S1_Roof2", 1100, -60, 1100, 1500, dict(seed_value=601, warning_light=True)),
    ("S1_Roof3", 2400, -20, 1000, 1500, dict(seed_value=602)),
    ("S1_Cover", 2950, -130, 50, 110, dict(seed_value=603, **NP)),
    ("S2_Archive", 3600, 60, 2400, 1500, dict(seed_value=604, **ARCH)),
]
tricks.append(("Trick_Vault", "SPEED_VAULT", (2840, -20), (200, 110), False))
top, right = shaft(blocks, "S3", 6200, 60, 605)               # roof -480, edge 7320
blocks += [
    ("S4_Roof1", 7500, -420, 1600, 1800, dict(seed_value=610, warning_light=True)),
    ("S4_Roof2", 9520, -420, 1500, 1800, dict(seed_value=611)),
    ("S5_Vault", 11200, -200, 2600, 1800, dict(seed_value=612, **ARCH)),
    ("S6_Roof1", 14000, -160, 1400, 1800, dict(seed_value=613)),
    ("S6_Roof2", 15600, -120, 1300, 1800, dict(seed_value=614, warning_light=True)),
    ("S6_Roof3", 17100, -160, 1400, 1800, dict(seed_value=615)),
]
tricks.append(("Trick_Swing", "BAR_SWING", (9090, -420), (420, 0), True))
top2, right2 = shaft(blocks, "S7", 18700, -160, 616)          # roof -700, edge 19820
blocks += [("S8_Platform", 20000, -760, 3380, 2400, dict(seed_value=620, props=False, railing=True))]
ox, oy = wall_finale(blocks, tricks, "S9", 22600, -760, 622)
blocks.append(("S9_Station", ox, oy, 1400, 2400, dict(seed_value=625, **NP)))

cfg = dict(
    node_name="Level11", level_id="level_11", kill_y=WATER_Y + 70,
    intro=("DISTRICT 11", "THE UNDERCITY · NIGHT"),
    sky=dict(top_color=col("020608"), mid_color=col("08181c"), horizon_color=col("1c4a4c"), glow_color=col("6fd6c8"),
             glow_x=0.3, horizon_y=0.86, alarm_color="Color(0.4, 1, 0.9, 0)", shaft_color="Color(0.5, 1, 0.9, 0.04)", seed_value=81),
    palette=dict(face_color=col("16262a"), shade_color=col("0d181b"), edge_color=col("7ad8cc"), haze_color=col("1e3e40"),
                 window_dark=col("0a1416"), window_lit=col("bff2e8"), glow_color=col("5ccfc0"), accent_red=col("ff5040"), lit_ratio=0.1,
                 overgrown=True, foliage_color=col("173a33")),
    overgrown="Color(0.09, 0.26, 0.2, 1)",
    vista_board="LOWER HALCYON · SEALED 2031",
    grade=dict(shadow="Color(0.0, 0.03, 0.04, 1)", vignette=0.38),
    layer_overrides={"Far": dict(base_y=700.0), "Back": dict(base_y=740.0), "Mid": dict(base_y=800.0), "Near": dict(base_y=860.0)},
    water=dict(y=WATER_Y),
    rain=dict(count=70, speed=520.0, wind=-0.05, color="Color(0.6, 0.95, 0.9, 0.12)"),
    blocks=blocks, tricks=tricks,
    scan_gates=[dict(pos=(4300, 60), height=56), dict(pos=(5100, 60), height=420, gap=54)],
    mechs=[dict(pos=(8300, -420), half=140.0, speed=50.0, range=680.0),
           dict(pos=(12700, -200), half=140.0, speed=55.0, range=700.0)],
    drones=[((1700, -420), (300, 0)), ((6800, -900), (-300, 0)), ((10200, -900), (360, 0)), ((15000, -600), (-300, 0)),
            ((16600, -620), (400, 0)), ((21000, -1200), (300, 0))],
    watchers=[(700, -520, 150), (11600, -760, 170), (20600, -1300, 160)],
    chase=dict(start_x=14100, end_x=18500, hunter_at=(13500, -800)),
    swing_bars=[((9190, -500), (9450, -500))],
    system_texts=[
        dict(pos=(700, -240), text="COURIER. THE TRUTH IS BELOW.", range=520),
        dict(pos=(11900, -420), text="HE MADE COURIERS INVISIBLE TO ME.", range=460),
        dict(pos=(13300, -420), text="SO I CALLED THEM.", range=460),
        dict(pos=(20900, -990), text="HALE IS RUNNING. HE HAS IRIS.", range=520),
    ],
    billboards=[
        (-300, 0, ["LOWER HALCYON · FLOOD ZONE"], 0, (340, 60), 70),
        (3800, 60, ["PROJECT BLACKGLASS", "STAGE 1 · UNITY FESTIVAL"], 0, (380, 96), 120),
        (4700, 60, ["ORDER 0417 · STAGE THE ATTACK", "AUTHORISED · DIR. HALE"], 0, (420, 96), 120),
        (11400, -200, ["STAGE 2 · CLEARANCE", "SCAN · GRADE · REMOVE"], 0, (380, 96), 120),
        (12200, -200, ["COURIER NETWORK · NEVER SCAN", "DIRECTORATE DELIVERIES ONLY"], 0, (440, 96), 120),
        (20100, -760, ["MAGLEV LINE 1 · CITY EDGE"], 0, (340, 60), 90),
    ],
    wanted_text="CLEARANCE · STAGE 2",
    wanted=[(ox + 360, oy, (250, 76), 120), (ox + 920, oy, (320, 96), 100), (ox + 640, oy, (360, 110), 330)],
    ending=dict(stop_x=ox + 420, look_at=(ox + 640, oy - 380), kicker="DISTRICT 11  ·  THE UNDERCITY",
                outro=("THE MAGLEV LINE", "NEXT  ·  DISTRICT 12"), par=(85, 105, 140)),
    sky_drones=[(3000, -900, 20), (9000, -1200, -20), (16000, -1300, 15), (21500, -1600, -10)],
    checkpoints=[(1150, -60), (2450, -20), (3700, 60), (6250, 60), (7100, top), (7550, -420), (9570, -420),
                 (11250, -200), (14050, -160), (15650, -120), (17150, -160), (18750, -160), (19700, top2),
                 (20050, -760)],
    shards=[(1500, -300), (3050, -300), (4700, -240), (5700, -240), (6900, -900), (8800, -700), (9300, -760),
            (10600, -700), (12000, -480), (13400, -480), (15200, -420), (16800, -420), (19300, -1100),
            (21600, -1000), (ox + 200, oy - 200)],
    hints=[(3700, -230, "THE ARCHIVE · READ THE SCREENS", "THE ARCHIVE · READ THE SCREENS", "THE ARCHIVE · READ THE SCREENS")],
    spawn=(-300, 0), finish=(ox + 260, oy),
)
build(cfg, OUT)
