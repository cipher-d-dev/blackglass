"""Level 1 — Rooftop escape through the lockdown (GRAYBOX).

Usage: python3 tools/levelgen/level1.py scenes/levels/level_01_rooftops.tscn

Route (left to right, y grows downward, rooftop start = y 0):
  S1 Festival rooftops  — calm teaching: run, gaps, step-up, slide, vault
  S2 Festival Avenue    — choice: run under the hanging tank, or wall-run it
                          onto a girder walkway (shard)
  S3 Transit line       — sealed elevated rail: gantry slide, collapsed gaps,
                          a slide-jump gap with a lower fallback roof (shard)
  S4 The climb          — wall-jump shaft up the tower block (shard on top)
  S5 Open roof          — wide space with cover, RESERVED for the Phase 4
                          drone encounter (shard on the raised girder)
  S6 Descent            — flowing downhill run, RESERVED for the Phase 4 chase
                          (shard over the last gap)
  S7 District wall      — booth -> wall-run the barrier -> over and out (finish)
"""
import sys
from scene_writer import SceneWriter

OUT = sys.argv[1] if len(sys.argv) > 1 else "scenes/levels/level_01_rooftops.tscn"
KILL_Y = 900

w = SceneWriter()
roof = w.ext_resource("PackedScene", "res://scenes/levels/pieces/rooftop.tscn", "roof")
player = w.ext_resource("PackedScene", "res://scenes/player/player.tscn", "player")
S = {k: w.ext_resource("Script", p, k) for k, p in {
    "level": "res://scripts/levels/level.gd",
    "cam": "res://scripts/systems/follow_camera.gd",
    "cp": "res://scripts/systems/checkpoint.gd",
    "finish": "res://scripts/levels/finish_zone.gd",
    "shard": "res://scripts/systems/data_shard.gd",
    "sky": "res://scripts/environment/sky_backdrop.gd",
    "skyline": "res://scripts/environment/skyline_layer.gd",
    "vsky": "res://scripts/environment/vista_sky.gd",
    "vista": "res://scripts/environment/vista_layer.gd",
    "rain": "res://scripts/environment/rain_layer.gd",
    "board": "res://scripts/environment/billboard.gd",
    "lights": "res://scripts/environment/string_lights.gd",
    "drone": "res://scripts/enemies/drone_visual.gd",
    "debug": "res://scripts/ui/debug_overlay.gd",
    "touch": "res://scripts/ui/touch_controls.gd",
    "hud": "res://scripts/ui/run_hud.gd",
    "trick": "res://scripts/systems/trick_zone.gd",
    "chase": "res://scripts/levels/chase_director.gd",
    "ending": "res://scripts/cinematics/ending_sequence.gd",
    "room": "res://scripts/environment/room_interior.gd",
    "pause": "res://scripts/ui/pause_menu.gd",
    "hint": "res://scripts/ui/hint_label.gd",
    "glass": "res://scripts/environment/glass_pane.gd",
    "blimp": "res://scripts/ui/hint_blimp.gd",
}.items()}
drone_scene = w.ext_resource("PackedScene", "res://scenes/enemies/sentinel_drone.tscn", "drone_scene")
hunter_scene = w.ext_resource("PackedScene", "res://scenes/enemies/chase_hunter.tscn", "hunter_scene")
grade = w.ext_resource("Shader", "res://assets/effects/shaders/screen_grade.gdshader", "grade")
font_sb = w.ext_resource("FontFile", "res://assets/fonts/chakra_petch/ChakraPetch-SemiBold.ttf", "font_sb")
font_md = w.ext_resource("FontFile", "res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf", "font_md")

w.sub_resource(f'[sub_resource type="ShaderMaterial" id="grade_mat"]\nshader = {grade}\nshader_parameter/vignette_strength = 0.28\nshader_parameter/vignette_radius = 0.95\nshader_parameter/shadow_tint = Color(0, 0.015, 0.05, 1)\nshader_parameter/grain_amount = 0.025')
w.sub_resource('[sub_resource type="RectangleShape2D" id="cp_shape"]\nsize = Vector2(60, 160)')
w.sub_resource('[sub_resource type="RectangleShape2D" id="finish_shape"]\nsize = Vector2(80, 400)')

# ---------------------------------------------------------------------------
# Layout data
# ---------------------------------------------------------------------------
# (name, x, top_y, width, height, options)
blocks = [
    # S0 The server room Castro bursts out of (film hand-off)
    ("S0_RoomFloor",   -1100, -160,  480, 1000, dict(seed_value=50, props=False)),
    ("S0_RoomCeiling", -1100,-1400,  480, 1000, dict(seed_value=51, warning_light=True)),
    ("S0_RoomBack",    -1180,-1400,   80, 2400, dict(seed_value=52, props=False)),
    # S1 Festival rooftops
    ("S1_Start",        -600,    0, 1700,  800, dict(seed_value=3, festival_banner=True)),
    ("S1_Second",       1280,    0,  620,  800, dict(seed_value=4)),
    ("S1_DiveLow",      1560,  -60,   60,   60, dict(seed_value=40, props=False)),           # window sill
    ("S1_DiveHigh",     1560, -700,   60,  590, dict(seed_value=41, props=False, warning_light=True)),  # wall above window
    ("S1_StepUp",       1900, -100,  500,  900, dict(seed_value=5, railing=True)),
    ("S1_LowRoof",      2620,   60,  760,  760, dict(seed_value=6, props=False)),
    ("S1_FallenSign",   2960, -160,  280,  176, dict(seed_value=7, girder=True, warning_light=True)),
    # S2 Festival Avenue
    ("S2_Avenue",       3500,   40,  900,  760, dict(seed_value=9, festival_banner=True)),
    ("S2_Crate",        3640,    0,   50,   40, dict(seed_value=8, props=False)),
    ("S2_HangingTank",  3900, -300,  160,  220, dict(seed_value=10, wall_run=True, props=False)),
    ("S2_Walkway",      4060, -290,  840,   16, dict(seed_value=11, girder=True, one_way=True)),
    ("S2_Plaza",        4560,    0,  560,  800, dict(seed_value=12)),
    ("S2_Barrier",      4800, -110,   40,  110, dict(seed_value=42, props=False, warning_light=True)),
    ("S2_Corner",       5300,  -40,  700,  840, dict(seed_value=13, railing=True)),
    # S3 Transit line
    ("S3_Station",      6000, -160,  300,  960, dict(seed_value=14, warning_light=True)),
    ("S3_Rail1",        6300, -160,  700,   30, dict(seed_value=15, girder=True, warning_light=True)),
    ("S3_Gantry",       6650, -380,   60,  176, dict(seed_value=16, girder=True)),
    ("S3_Rail2",        7260, -160,  600,   30, dict(seed_value=17, girder=True)),
    ("S3_Fallback",     7880,  120,  700,  700, dict(seed_value=19)),
    ("S3_Rail3",        8220, -160,  360,   30, dict(seed_value=20, girder=True, one_way=True)),
    # S4 The climb
    ("S4_Station2",     8580, -160,  620,  960, dict(seed_value=21, wall_run=True, wall_run_left=True)),
    ("S4_ShaftLeft",    9000, -900,   80,  640, dict(seed_value=22, props=False)),
    ("S4_Tower",        9200, -700,  500, 1500, dict(seed_value=23, warning_light=True)),
    # S5 Open roof: drone encounter
    ("S5_Roof",         9700, -620, 1700, 1500, dict(seed_value=24)),
    ("S5_CoverA",      10000, -660,   50,   40, dict(seed_value=25, props=False)),
    ("S5_Raised",      10200, -760,  400,   16, dict(seed_value=26, girder=True, one_way=True)),
    ("S5_TallCoverA",  10700, -730,   50,  110, dict(seed_value=27, props=False)),
    ("S5_VentTower",   10900, -740,  120,  120, dict(seed_value=28, props=False)),
    ("S5_TallCoverB",  11150, -730,   60,  110, dict(seed_value=43, props=False)),
    # S6 Descent: chase
    ("S6_C1",          11560, -480,  520, 1400, dict(seed_value=29)),
    ("S6_Beam",        11860, -640,  200,  116, dict(seed_value=30, girder=True)),
    ("S6_C2",          12260, -360,  600, 1300, dict(seed_value=31)),
    ("S6_Crate",       12500, -400,   50,   40, dict(seed_value=32, props=False)),
    ("S6_C3",          13060, -220,  700, 1200, dict(seed_value=33, festival_banner=True)),
    ("S6_C4",          14320, -220, 1000, 1200, dict(seed_value=34)),       # 560 px gap: bar swing only
    # S7 District wall
    ("S7_Booth",       14750, -450,  160,  230, dict(seed_value=35, props=False, warning_light=True)),
    ("S7_Wall",        15100, -760,  200, 1800, dict(seed_value=36, wall_run=True, wall_run_left=True, warning_light=True)),
    ("S7_Outside",     15300, -420, 1000, 1300, dict(seed_value=37)),
    ("S7_Beyond",      16420, -330,  900, 1200, dict(seed_value=44, warning_light=True)),
]
checkpoints = [(1300, 0), (2700, 60), (4620, 0), (6100, -160), (8700, -160), (9300, -700), (11620, -480), (13120, -220), (14420, -220)]
shards = [(4450, -360), (8050, -300), (9040, -960), (10400, -830), (14830, -500)]
billboards = [
    # x, roof_y, lines, mode, size, post
    (300, 0, ["UNITY FESTIVAL"], 1, (240, 60), 70),
    (2120, -100, ["BLACKOUT PROTOCOL", "REMAIN INDOORS"], 0, (280, 90), 60),
    (5000, 0, ["CLEARANCE REQUIRED"], 0, (260, 60), 80),
    (6150, -160, ["TRANSIT SUSPENDED"], 0, (240, 60), 70),
    (9450, -700, ["SENTINEL ACTIVE", "REPORT UNCLEARED PERSONS"], 0, (320, 90), 70),
    (13400, -220, ["UNITY FESTIVAL"], 2, (240, 60), 60),
    (14530, -220, ["DISTRICT SEALED"], 0, (240, 60), 120),
]
# Ending: screens beyond the wall that turn into wanted notices (start dark).
wanted = [  # x, roof_y, size, post
    (15600, -420, (250, 76), 120),
    (16140, -420, (320, 96), 100),
    (15870, -420, (360, 110), 330),   # tall one, high above Castro
]
ending = dict(stop_x=15950, look_at=(15900, -640))

string_lights = [  # start, end (relative), sag, seed
    ((620, -150), (420, -20), 50, 1),
    ((3560, -120), (330, 10), 40, 2),
    ((13100, -330), (500, -30), 60, 3),
]
# Trick spots: name, trick, origin (take-off at floor level), span (w, h), mandatory
tricks = [
    ("Trick_Dive",   "DIVE_ROLL",   (1410, 0),     (300, 85),  True),   # through the window in the wall
    ("Trick_Vault",  "SPEED_VAULT", (4690, 0),     (200, 110), False),  # over the plaza barrier
    ("Trick_Grind",  "RAIL_GRIND",  (7300, -160),  (430, 0),   False),  # along the transit rail
    ("Trick_Vault2", "SPEED_VAULT", (10590, -620), (180, 110), False),  # over tall cover mid-fight
    ("Trick_Swing",  "BAR_SWING",   (13750, -220), (420, 0),   True),   # across the 560 px chase gap
    ("Trick_Flip",   "WALL_FLIP",   (14600, -220), (190, 230), False),  # straight onto the booth
]
swing_bar = ((13850, -300), (14110, -300))  # decorative pipe the swing hangs from
drones = [  # position, patrol offset
    ((10050, -980), (380, 0)),
    ((10750, -1010), (320, 0)),
    ((11200, -940), (-260, 0)),
]
chase = dict(start_x=11450, end_x=15080, hunter_at=(11000, -900))
hints = [  # x, y, keyboard text, swipe text, buttons text
    (-980, -330, "A / D  RUN      W / SPACE  JUMP", "HOLD LEFT SIDE TO RUN · SWIPE UP TO JUMP · DOWN TO SLIDE", "◀ ▶ RUN · JUMP BUTTON TO JUMP"),
    (1180, -260, "S / ↓ AT THE MARKER: DIVE THROUGH", "SWIPE DOWN AT THE MARKER: DIVE THROUGH", "SLIDE AT THE MARKER: DIVE THROUGH"),
    (2820, -130, "S / ↓ / SHIFT WHILE RUNNING: SLIDE", "SWIPE DOWN WHILE RUNNING: SLIDE", "SLIDE BUTTON WHILE RUNNING"),
    (3600, -200, "OR RUN AND JUMP INTO THE CYAN WALL", "", ""),
    (4520, -260, "W AT THE MARKER: SPEED VAULT", "SWIPE UP AT THE MARKER: SPEED VAULT", "JUMP AT THE MARKER: SPEED VAULT"),
    (7700, -320, "SLIDE, THEN JUMP", "SWIPE DOWN, THEN SWIPE UP", "SLIDE, THEN JUMP"),
    (8880, -420, "JUMP BETWEEN WALLS", "", ""),
    (9740, -840, "J / F  PULSE · HIT A STUNNED DRONE AGAIN", "TAP TO PULSE · HIT A STUNNED DRONE AGAIN", "PULSE BUTTON · HIT A STUNNED DRONE AGAIN"),
    (11560, -700, "RUN", "", ""),
    (13380, -460, "S / ↓ AT THE MARKER: SWING ACROSS", "SWIPE DOWN AT THE MARKER: SWING ACROSS", "SLIDE AT THE MARKER: SWING ACROSS"),
    (14650, -620, "CLIMB THE WALL", "", ""),
]
reserved = [  # Phase 4 placeholders
    ("EncounterZone", 9700, 11400, -620),
    ("ChaseZone", 11450, 15080, -480),
]
spawn = (-1000, -160)
room = dict(pos=(-1100, -400), size=(480, 240))
glass = dict(pos=(-632, -400), size=(12, 240))
finish = (15700, -420)

# ---------------------------------------------------------------------------
# Scene
# ---------------------------------------------------------------------------
w.node("Level01", "Node2D", node_paths=["player", "camera", "spawn_point"],
       script=S["level"], player="NodePath(\"Player\")", camera="NodePath(\"Camera\")",
       spawn_point="NodePath(\"Spawn\")", kill_y=float(KILL_Y))

w.node("SkyLayer", "CanvasLayer", ".", layer=-10)
# Painted look: a luminous night sky, hazy illustrated city layers (lighter
# and bluer with distance) behind a pure black play layer.
w.node("Sky", "Node2D", "SkyLayer", script=S["vsky"], size=(1280, 720),
       alarm_color="Color(1, 0.32, 0.22, 0.55)")

layers = [
    ("Far", (0.06, 0.04), 545, dict(seed_value=5, depth=0.92, height_range=(230, 470), width_range=(45, 110),
        gap_range=(-10, 20), floor_h=9.0, detail=0.3, lit_ratio=0.16, fog_height=200.0, shape_mix="Vector3(0.25, 0.25, 0.1)")),
    ("Back", (0.12, 0.07), 575, dict(seed_value=9, depth=0.66, height_range=(170, 360), width_range=(90, 190),
        gap_range=(10, 70), floor_h=15.0, detail=0.6, lit_ratio=0.2, fog_height=170.0)),
    ("Mid", (0.24, 0.12), 605, dict(seed_value=21, depth=0.36, height_range=(150, 330), width_range=(170, 300),
        gap_range=(40, 140), floor_h=24.0, detail=1.0, lit_ratio=0.24, fog_height=150.0, billboards=1,
        billboard_texts='PackedStringArray("UNITY FESTIVAL")')),
    ("Near", (0.45, 0.22), 575, dict(seed_value=33, depth=0.14, height_range=(70, 150), width_range=(180, 320),
        gap_range=(60, 200), floor_h=30.0, detail=0.7, lit_ratio=0.12, fog_height=60.0, fog_alpha=0.4,
        shape_mix="Vector3(0, 0, 0)")),
]
for name, (sx, sy), base, props in layers:
    w.node(f"{name}Parallax", "Parallax2D", ".", z_index=-5, scroll_scale=(sx, sy), repeat_size=(1800, 0), repeat_times=1)
    w.node(f"{name}City", "Node2D", f"{name}Parallax", script=S["vista"], width=1800.0, base_y=float(base), **props)

# Distant patrol drones (decoration only until Phase 4).
w.node("SkyDrones", "Node2D", ".", z_index=-2)
for i, (x, y, ang) in enumerate([(1500, -380, 20), (5200, -420, -25), (8000, -650, 15)]):
    w.node(f"Drone{i}", "Node2D", "SkyDrones", position=(x, y), scale=(0.6, 0.6), script=S["drone"],
           beam_angle=float(ang), beam_length=520.0, beam_alpha=0.07)

w.node("Dressing", "Node2D", ".")
for i, (x, y, lines, mode, size, post) in enumerate(billboards):
    arr = "PackedStringArray(" + ", ".join(f'"{l}"' for l in lines) + ")"
    w.node(f"Board{i}", "Node2D", "Dressing", position=(x, y), script=S["board"], lines=arr, mode=mode,
           panel_size=size, post_height=float(post), font_size=20 if len(lines) > 1 else 22, seed_value=i + 1)
for i, (x, y, size, post) in enumerate(wanted):
    w.node(f"Wanted{i}", "Node2D", "Dressing", position=(x, y), script=S["board"], lines='PackedStringArray("HALCYON", "UNITY FESTIVAL")',
           mode=2, panel_size=size, post_height=float(post), font_size=22, seed_value=20 + i)
for i, ((x, y), end, sag, seed) in enumerate(string_lights):
    w.node(f"Lights{i}", "Node2D", "Dressing", position=(x, y), script=S["lights"], end_point=end, sag=float(sag), seed_value=seed)

w.node("Interior", "Node2D", ".", position=room["pos"], script=S["room"], size=room["size"])
w.node("Geometry", "Node2D", ".")
for name, x, y, bw, bh, opts in blocks:
    w.node(name, None, "Geometry", instance=roof, position=(x, y), size=(bw, bh), **opts)

w.node("Hints", "Node2D", ".")
for i, (x, y, kb, sw, bt) in enumerate(hints):
    w.node(f"Hint{i}", "Label", "Hints", offset_left=float(x), offset_top=float(y), offset_right=float(x + 520),
           offset_bottom=float(y + 26), theme_override_colors__font_color="Color(0.6, 0.88, 1, 0.85)",
           theme_override_colors__font_outline_color="Color(0, 0.02, 0.05, 0.9)", theme_override_constants__outline_size=5,
           theme_override_fonts__font=font_md, theme_override_font_sizes__font_size=18, script=S["hint"],
           keyboard_text=kb, swipe_text=sw, buttons_text=bt, text=kb)

w.node("HintSky", "Node2D", ".", script=S["blimp"])
w.node("Reserved", "Node2D", ".")
for name, x0, x1, y in reserved:
    w.node(name, "Marker2D", "Reserved", position=(float(x0), float(y)))
    w.node("End", "Marker2D", f"Reserved/{name}", position=(float(x1 - x0), 0.0))

w.node("Checkpoints", "Node2D", ".")
for i, (x, y) in enumerate(checkpoints):
    w.node(f"CP{i}", "Area2D", "Checkpoints", position=(x, y), collision_layer=16, collision_mask=2, script=S["cp"])
    w.node("Shape", "CollisionShape2D", f"Checkpoints/CP{i}", position=(0, -80), shape='SubResource("cp_shape")')

w.node("Shards", "Node2D", ".")
for i, (x, y) in enumerate(shards):
    w.node(f"Shard{i}", "Area2D", "Shards", position=(x, y), script=S["shard"])

TRICK_IDS = {"SPEED_VAULT": 0, "WALL_FLIP": 1, "DIVE_ROLL": 2, "BAR_SWING": 3, "RAIL_GRIND": 4}
w.node("Tricks", "Node2D", ".")
for name, kind, (x, y), (sw, sh), mand in tricks:
    w.node(name, "Area2D", "Tricks", position=(x, y), script=S["trick"], trick=TRICK_IDS[kind],
           span=(sw, sh), mandatory=mand)
(bx0, by0), (bx1, by1) = swing_bar
w.node("SwingBar", "Line2D", "Tricks", points=f"PackedVector2Array({bx0}, {by0}, {bx1}, {by1})", width=7.0,
       default_color="Color(0.09, 0.1, 0.13, 1)")
w.node("SwingBarRim", "Line2D", "Tricks", points=f"PackedVector2Array({bx0}, {by0 - 3}, {bx1}, {by1 - 3})", width=1.5,
       default_color="Color(0.45, 0.88, 1, 0.8)")

w.node("Enemies", "Node2D", ".")
for i, ((x, y), (px, py)) in enumerate(drones):
    w.node(f"Drone{i}", None, "Enemies", instance=drone_scene, position=(x, y), patrol_offset=(px, py))
w.node("Hunter", None, "Enemies", instance=hunter_scene, position=chase["hunter_at"])
w.node("Chase", "Node", ".", node_paths=["level", "hunter"], script=S["chase"], level='NodePath("..")',
       hunter='NodePath("../Enemies/Hunter")', start_x=float(chase["start_x"]), end_x=float(chase["end_x"]))

screens = ", ".join(f'NodePath("../Dressing/Wanted{i}")' for i in range(len(wanted)))
w.node("Ending", "Node", ".", node_paths=["level", "camera"], script=S["ending"], level='NodePath("..")',
       camera='NodePath("../Camera")', stop_x=float(ending["stop_x"]),
       look_at=ending["look_at"], screens=f"Array[NodePath]([{screens}])")

w.node("Finish", "Area2D", ".", position=finish, collision_layer=16, collision_mask=2, script=S["finish"])
w.node("Shape", "CollisionShape2D", "Finish", position=(0, -200), shape='SubResource("finish_shape")')

w.node("Glass", "StaticBody2D", ".", position=glass["pos"], script=S["glass"], size=glass["size"])
w.node("Spawn", "Marker2D", ".", position=spawn)
w.node("Player", None, ".", instance=player, position=spawn)
w.node("Camera", "Camera2D", ".", node_paths=["target"], script=S["cam"], process_callback=0,
       zoom=(1.1, 1.1), target='NodePath("../Player")')

w.node("Weather", "CanvasLayer", ".", layer=1)
w.node("Rain", "Node2D", "Weather", script=S["rain"], area=(2000, 800), count=200)
w.node("Grade", "CanvasLayer", ".", layer=5)
w.node("Overlay", "ColorRect", "Grade", material='SubResource("grade_mat")', anchors_preset=15, anchor_right=1.0,
       anchor_bottom=1.0, grow_horizontal=2, grow_vertical=2, mouse_filter=2)

w.node("HUD", "CanvasLayer", ".", node_paths=["level"], layer=10, script=S["hud"], level='NodePath("..")', level_id="level_01")
w.node("Time", "Label", "HUD", unique_name_in_owner=True, offset_left=32.0, offset_top=20.0, offset_right=300.0,
       offset_bottom=62.0, theme_override_colors__font_color="Color(0.93, 0.96, 1, 1)",
       theme_override_colors__font_shadow_color="Color(0, 0, 0, 0.6)", theme_override_constants__shadow_offset_y=2,
       theme_override_fonts__font=font_sb, theme_override_font_sizes__font_size=32, text="00:00.00")
w.node("Best", "Label", "HUD", unique_name_in_owner=True, offset_left=34.0, offset_top=60.0, offset_right=300.0,
       offset_bottom=82.0, theme_override_colors__font_color="Color(0.5, 0.62, 0.72, 1)",
       theme_override_fonts__font=font_md, theme_override_font_sizes__font_size=15, text="BEST")
w.node("Shards", "Label", "HUD", unique_name_in_owner=True, anchors_preset=1, anchor_left=1.0, anchor_right=1.0,
       offset_left=-360.0, offset_top=26.0, offset_right=-124.0, offset_bottom=58.0, grow_horizontal=0,
       theme_override_colors__font_color="Color(0.45, 0.9, 1, 1)", theme_override_fonts__font=font_sb,
       theme_override_font_sizes__font_size=22, text="DATA  0 / 0", horizontal_alignment=2)
w.node("Message", "Label", "HUD", unique_name_in_owner=True, anchors_preset=5, anchor_left=0.5, anchor_right=0.5,
       offset_left=-300.0, offset_top=120.0, offset_right=300.0, offset_bottom=210.0, grow_horizontal=2,
       theme_override_colors__font_color="Color(0.55, 0.9, 1, 1)", theme_override_fonts__font=font_sb,
       theme_override_font_sizes__font_size=34, horizontal_alignment=1)
w.node("Touch", "Control", "HUD", layout_mode=3, anchors_preset=15, anchor_right=1.0, anchor_bottom=1.0,
       grow_horizontal=2, grow_vertical=2, mouse_filter=2, script=S["touch"])
w.node("Pause", "CanvasLayer", ".", node_paths=["level"], script=S["pause"], level='NodePath("..")')
w.node("Debug", "CanvasLayer", ".", node_paths=["player"], script=S["debug"], player='NodePath("../Player")',
       start_visible=False)

w.save(OUT)
print("wrote", OUT)
