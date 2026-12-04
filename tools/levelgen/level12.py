"""Level 12 — The Maglev Line. Dawn on the express line to the city edge:
Hale is on the front car with Iris. Kael runs the train car by car while the
city streams past (Act IV finale, agreed 4 Dec). Between cars is a fall.

Usage: python3 tools/levelgen/level12.py scenes/levels/level_12_maglev.tscn

  S1 Platform      — drop onto the moving train
  S2 Rear cars     — vault the roof gear, dive under a signal gantry
  S3 Flatcar       — a Sentinel riding the flatcar; swing the catenary gap
  S4 Double-deck   — up onto the tall car, dive the second gantry
  S5 The hunter    — the hunter catches the train: run
  S6 Front cars    — a second Sentinel, the last gantry
  S7 Hale's car    — the front car (finish): SENTINEL halts the line at the
                     city-edge terminal (truth finale, credits)
"""
import sys
from levelkit import build, col, dive_window

OUT = sys.argv[1] if len(sys.argv) > 1 else "scenes/levels/level_12_maglev.tscn"
blocks, tricks = [], []
NP = dict(props=False)
CAR_H = 110


def car(name, x, w, top=0, seed=700, gear=True):
    blocks.append((name, x, top, w, CAR_H if top == 0 else CAR_H - top, dict(seed_value=seed, kind="railcar", props=gear)))
    return x + w


blocks.append(("S1_Platform", -600, -40, 1500, 1500, dict(seed_value=699)))
e = car("C01", 1000, 900, seed=701)
e = car("C02", e + 160, 900, seed=702)
blocks.append(("C02_Gear", 2500, -110, 50, 110, dict(seed_value=703, **NP)))
tricks.append(("Trick_Vault", "SPEED_VAULT", (2390, 0), (200, 110), False))
e = car("C03", e + 180, 1000, seed=704)                         # 3140-4140
dive_window(blocks, tricks, "Gantry1", 3600, 0, 705)
e = car("C04", e + 200, 1600, seed=706, gear=False)             # flatcar 4340-5940
SWING_X = e
e = car("C05", e + 420, 1000, seed=707)                          # 6360-7360
tricks.append(("Trick_Swing", "BAR_SWING", (SWING_X - 10, 0), (420, 0), True))
e = car("C06", e + 180, 900, seed=708)                           # 7540-8440
e = car("C07", e + 180, 1000, top=-120, seed=709)                # double-deck 8620-9620
e = car("C08", e + 180, 900, seed=710)                           # 9800-10700
dive_window(blocks, tricks, "Gantry2", 10200, 0, 711)
e = car("C09", e + 180, 1200, seed=712)                          # 10880-12080
e = car("C10", e + 180, 1000, seed=713)                          # 12260-13260
blocks.append(("C10_Gear", 12800, -110, 50, 110, dict(seed_value=714, **NP)))
tricks.append(("Trick_Vault2", "SPEED_VAULT", (12690, 0), (200, 110), False))
e = car("C11", e + 180, 1600, seed=715, gear=False)              # flatcar 13440-15040
e = car("C12", e + 180, 900, seed=716)                           # 15220-16120
e = car("C13", e + 180, 1100, top=-120, seed=717)                # double-deck 16300-17400
dive_window(blocks, tricks, "Gantry3", 16900, -120, 718)
e = car("C14", e + 180, 900, seed=719)                           # 17580-18480
HALE_X = e + 180
e = car("C15_Hale", HALE_X, 1400, seed=720)                      # 18660-20060
blocks.append(("S9_Terminal", e + 140, -40, 1800, 1500, dict(seed_value=721, railing=True, props=False)))
TERM = e + 140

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
    mechs=[dict(pos=(5200, 0), half=140.0, speed=50.0, range=680.0),
           dict(pos=(14300, 0), half=140.0, speed=55.0, range=700.0)],
    drones=[((1800, -420), (300, 0)), ((7200, -520), (-300, 0)), ((9300, -620), (300, 0)), ((15800, -520), (-300, 0)),
            ((18200, -620), (300, 0))],
    watchers=[(1600, -620, 160), (11200, -760, 170)],
    chase=dict(start_x=10900, end_x=15100, hunter_at=(10300, -800)),
    system_texts=[
        dict(pos=(1500, -330), text="HALE IS ON THE FRONT CAR.", range=520),
        dict(pos=(11200, -330), text="GET TO THE FRONT. I WILL STOP THE LINE.", range=520),
    ],
    billboards=[(-300, -40, ["MAGLEV LINE 1 · EXPRESS"], 0, (320, 60), 80)],
    wanted_text="CLEARANCE · STAGE 2 · 06:00",
    wanted=[(TERM + 300, -40, (250, 76), 120), (TERM + 860, -40, (320, 96), 100), (TERM + 580, -40, (360, 110), 330)],
    ending=dict(stop_x=HALE_X + 1150, look_at=(TERM + 500, -400), kicker="DISTRICT 12  ·  THE MAGLEV LINE",
                outro=("HALCYON", "THE END"), par=(70, 90, 120), finale="truth", camera_offset=(220, -160)),
    sky_drones=[(3000, -900, 20), (9000, -1100, -20), (16000, -1100, 15)],
    checkpoints=[(1050, 0), (2110, 0), (3190, 0), (4390, 0), (6410, 0), (7590, 0), (8670, -120), (9850, 0),
                 (10930, 0), (12310, 0), (13490, 0), (15270, 0), (16350, -120), (17630, 0), (HALE_X + 50, 0)],
    shards=[(1500, -260), (2700, -300), (3900, -260), (4700, -260), (6150, -380), (7000, -260), (8100, -260),
            (9100, -400), (10500, -260), (11600, -260), (13000, -300), (14700, -260), (15700, -260), (17200, -400),
            (19200, -260)],
    hints=[(1100, -250, "DON'T FALL BETWEEN THE CARS", "DON'T FALL BETWEEN THE CARS", "DON'T FALL BETWEEN THE CARS")],
    spawn=(-300, -40), finish=(HALE_X + 1100, 0),
)
build(cfg, OUT)
