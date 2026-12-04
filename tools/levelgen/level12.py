"""Level 12 — The Maglev Line. Dawn on the express line to the city edge:
Hale is on the train with Iris. Kael runs it car by car while the city
streams past (Act IV finale). Between cars is a fall. Three times Kael catches
sight of Hale ahead, Iris over his shoulder, and each time Hale gets away (owner's
brief, 4 Dec: build the suspense before the end).

Usage: python3 tools/levelgen/level12.py scenes/levels/level_12_maglev.tscn

  S1 Platform      — drop onto the moving train
  S2 Rear cars     — vault the roof gear, dive under a signal gantry
  S3 Flatcar       — a Sentinel riding the flatcar; swing the catenary gap
  S4 SIGHTING 1    — Hale runs the roofs ahead with Iris ("KAEL!"); he drops
                     through a roof hatch just before Kael reaches him
  S5 River bridge  — the line crosses the river under a steel truss;
                     SIGHTING 2: Hale again, across the bridge cars, gone
                     down another hatch
  S6 The hunter    — the hunter catches the train; an express blasts past
                     on the far track
  S7 SIGHTING 3    — closer this time; Hale looks back and runs into the
                     Spire Cut tunnel
  S8 Tunnel        — low ceiling, lamps streaming past
  S9 Hale's car    — out into the dawn, the front car (finish): Hale drops
                     Iris, his drones lift him away (truth finale, credits)
"""
import sys
from levelkit import build, col, dive_window

OUT = sys.argv[1] if len(sys.argv) > 1 else "scenes/levels/level_12_maglev.tscn"
blocks, tricks = [], []
NP = dict(props=False)
CAR_H = 110
cars = []   # (x, top, w)
seed = [700]


def car(name, x, w, top=0, gear=True):
    seed[0] += 1
    blocks.append((name, x, top, w, CAR_H if top == 0 else CAR_H - top, dict(seed_value=seed[0], kind="railcar", props=gear)))
    cars.append((x, top, w))
    return x + w


GAP = 180
blocks.append(("S1_Platform", -600, -40, 1500, 1500, dict(seed_value=699)))
# S2 rear cars
e = car("C01", 1000, 900)
e = car("C02", e + 160, 900)
blocks.append(("C02_Gear", 2500, -110, 50, 110, dict(seed_value=690, **NP)))
tricks.append(("Trick_Vault", "SPEED_VAULT", (2390, 0), (200, 110), False))
c03 = e + GAP
e = car("C03", c03, 1000)
dive_window(blocks, tricks, "Gantry1", c03 + 460, 0, 691)
# S3 flatcar + swing
flat1 = e + 200
e = car("C04", flat1, 1600, gear=False)
SWING_X = e
e = car("C05", e + 420, 1000)
tricks.append(("Trick_Swing", "BAR_SWING", (SWING_X - 10, 0), (420, 0), True))
# S4 sighting 1: three plain cars, the hatch on the last
S1_X = e - 300
e = car("C06", e + GAP, 1000, gear=False)
e = car("C07", e + GAP, 1100, gear=False)
c08 = e + GAP
e = car("C08", c08, 1200, gear=False)
HATCH_X = c08 + 820
e = car("C09", e + GAP, 900)
# S5 river bridge
bridge_x = e + GAP - 300
e = car("C10", e + GAP, 1000, top=-120)
e = car("C11", e + GAP, 900)
c12 = e + GAP
e = car("C12", c12, 1400, gear=False)
HATCH2_X = c12 + 520
dive_window(blocks, tricks, "Gantry2", c12 + 900, 0, 692)
bridge_end = e + 300
# S6 the hunter + the express
chase_start = e
e = car("C13", e + GAP, 1200)
c14 = e + GAP
e = car("C14", c14, 1000)
blocks.append(("C14_Gear", c14 + 540, -110, 50, 110, dict(seed_value=693, **NP)))
tricks.append(("Trick_Vault2", "SPEED_VAULT", (c14 + 430, 0), (200, 110), False))
flat2 = e + GAP
e = car("C15", flat2, 1600, gear=False)
PASS_X = flat2 + 200
e = car("C16", e + GAP, 900)
chase_end = e
# S7 sighting 2, into the tunnel
S2_X = e - 200
e = car("C17", e + GAP, 1100, gear=False)
c18 = e + GAP
e = car("C18", c18, 1200, gear=False)
TUNNEL_X = c18 + 700
# S8 tunnel
e = car("C19", e + GAP, 1000)
e = car("C20", e + GAP, 1100)
TUNNEL_END = e + 400
# S9 out into the dawn
c21 = e + GAP
e = car("C21", c21, 1100, top=-120)
dive_window(blocks, tricks, "Gantry3", c21 + 600, -120, 694)
e = car("C22", e + GAP, 900)
HALE_X = e + GAP
e = car("C23_Hale", HALE_X, 1400)
blocks.append(("S9_Terminal", e + 140, -40, 1800, 1500, dict(seed_value=721, railing=True, props=False)))
TERM = e + 140

checkpoints = [(x + 50, top) for (x, top, w) in cars]
shards = [(x + w // 2, top - 260 - (140 if i % 4 == 3 else 0)) for i, (x, top, w) in enumerate(cars)]

cfg = dict(
    node_name="Level12", level_id="level_12", kill_y=330,
    intro=("DISTRICT 12", "THE MAGLEV LINE · DAWN"),
    sky=dict(top_color=col("1a1838"), mid_color=col("6a4a78"), horizon_color=col("ffa07a"), glow_color=col("ffe0b0"),
             glow_x=0.75, horizon_y=0.78, alarm_color="Color(1, 0.5, 0.3, 0)", shaft_color="Color(1, 0.85, 0.65, 0.06)", seed_value=91),
    palette=dict(face_color=col("4a4060"), shade_color=col("302842"), edge_color=col("ffc8a8"), haze_color=col("9a7a98"),
                 window_dark=col("281f38"), window_lit=col("ffe2c0"), glow_color=col("ffb090"), accent_red=col("ff5040")),
    vista_board="MAGLEV LINE 1 · EXPRESS",
    grade=dict(shadow="Color(0.03, 0.01, 0.05, 1)", vignette=0.3),
    layer_overrides={"Far": dict(base_y=640.0), "Back": dict(base_y=680.0), "Mid": dict(base_y=740.0), "Near": dict(base_y=800.0)},
    autoscroll=3000,
    guideway=dict(y=CAR_H - 6, x_range=(900, TERM)),
    rain=dict(count=46, speed=160.0, wind=-9.0, length_range="Vector2(40, 90)", color="Color(1, 0.95, 0.9, 0.1)"),
    blocks=blocks, tricks=tricks,
    swing_bars=[((SWING_X + 90, -80), (SWING_X + 350, -80))],
    mechs=[dict(pos=(flat1 + 860, 0), half=140.0, speed=50.0, range=680.0),
           dict(pos=(flat2 + 860, 0), half=140.0, speed=55.0, range=700.0)],
    drones=[((1800, -420), (300, 0)), ((bridge_x + 1400, -560), (-300, 0)), ((chase_start + 1600, -620), (300, 0)),
            ((TUNNEL_END + 900, -560), (-300, 0)), ((HALE_X - 500, -620), (300, 0))],
    watchers=[(1600, -620, 160), (chase_start + 300, -760, 170)],
    chase=dict(start_x=chase_start, end_x=chase_end, hunter_at=(chase_start - 600, -800)),
    system_texts=[
        dict(pos=(1500, -330), text="HALE IS ON THIS TRAIN.", range=520),
        dict(pos=(bridge_x + 600, -360), text="HE IS HEADING FOR THE FRONT.", range=520),
        dict(pos=(TUNNEL_END + 300, -330), text="GET TO THE FRONT. HE IS WAITING FOR YOU.", range=520),
    ],
    tunnels=[dict(x=TUNNEL_X, length=TUNNEL_END - TUNNEL_X, ceiling=-420)],
    bridges=[dict(x=bridge_x, length=bridge_end - bridge_x)],
    water=dict(y=148, x_range=(bridge_x - 200, bridge_end + 200)),
    passing_trains=[PASS_X],
    sightings=[
        dict(x=S1_X, vanish_x=HATCH_X, vanish="hatch", lines=["KAEL!", "KAEL, HURRY!"], ahead=700),
        dict(x=bridge_x + 200, vanish_x=HATCH2_X, vanish="hatch", lines=["KAEL, I'M HERE!", "DON'T LOSE US!"], ahead=640),
        dict(x=S2_X, vanish_x=TUNNEL_X + 40, vanish="tunnel", lines=["KAEL, PLEASE!", "DON'T STOP!"], ahead=640, glance=True),
    ],
    billboards=[(-300, -40, ["MAGLEV LINE 1 · EXPRESS"], 0, (320, 60), 80)],
    wanted_text="CLEARANCE · STAGE 2 · 06:00",
    wanted=[(TERM + 300, -40, (250, 76), 120), (TERM + 860, -40, (320, 96), 100), (TERM + 580, -40, (360, 110), 330)],
    ending=dict(stop_x=HALE_X + 1150, look_at=(TERM + 500, -400), kicker="DISTRICT 12  ·  THE MAGLEV LINE",
                outro=("HALCYON", "THE END"), par=(105, 135, 180), finale="truth", camera_offset=(220, -160)),
    sky_drones=[(3000, -900, 20), (bridge_x + 600, -1100, -20), (chase_end, -1100, 15), (HALE_X - 1500, -1000, -10)],
    checkpoints=checkpoints,
    shards=shards,
    hints=[(1100, -250, "DON'T FALL BETWEEN THE CARS", "DON'T FALL BETWEEN THE CARS", "DON'T FALL BETWEEN THE CARS")],
    spawn=(-300, -40), finish=(HALE_X + 1100, 0),
)
build(cfg, OUT)
