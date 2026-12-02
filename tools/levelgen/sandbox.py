# Graybox generator for scenes/levels/movement_sandbox.tscn
# Usage: python3 tools/levelgen/sandbox.py scenes/levels/movement_sandbox.tscn
# Generates scenes/levels/movement_sandbox.tscn from a layout list.
import sys
out = sys.argv[1]

# (name, x, top_y, w, h, extra props dict)
blocks = [
    ("Start",      -500,    0, 1500,  600, {"seed_value": 3, "festival_banner": True}),
    ("JumpGap",    1150,    0,  450,  600, {"seed_value": 4}),
    ("StepUp",     1600, -110,  500,  710, {"seed_value": 5, "railing": True}),
    ("SlideRun",   2100, -110,  900,  710, {"seed_value": 6, "props": False}),
    ("SlideBeam",  2250, -414,  300,  260, {"seed_value": 7, "props": False}),
    ("Crate1",     2630, -150,   50,   40, {"seed_value": 8, "props": False}),
    ("Crate2",     2830, -160,   50,   50, {"seed_value": 9, "props": False}),
    ("WallRunTower", 3000, -400, 380, 1000, {"seed_value": 10, "wall_run": True, "wall_run_left": True}),
    ("Landing",    3380, -100,  520,  700, {"seed_value": 11}),
    ("ShaftLeft",  3700, -900,   80,  670, {"seed_value": 12, "props": False}),
    ("ShaftRight", 3900, -560,  640, 1400, {"seed_value": 13, "warning_light": True}),
    ("FarSide",    4930, -560,  690, 1400, {"seed_value": 14}),
    ("LedgeWall",  5300, -760,  520, 1600, {"seed_value": 15, "props": False}),
    ("DropZone",   5780, -200, 1220,  800, {"seed_value": 16, "festival_banner": True}),
]
checkpoints = [(1700, -110), (2700 - 120, -110), (3450, -100), (4200, -560), (5000, -560), (5450, -760), (6100, -200)]
signs = [
    (-150, -150, "RUN   A / D  or  ARROWS"),
    (820, -170, "JUMP   SPACE  —  HOLD FOR HEIGHT"),
    (2060, -300, "SLIDE   SHIFT  —  UNDER THE BEAM"),
    (2600, -300, "VAULT   JUST KEEP RUNNING"),
    (2830, -470, "WALL-RUN   JUMP INTO CYAN WALLS"),
    (3480, -330, "WALL-JUMP   JUMP BETWEEN WALLS"),
    (4250, -700, "SLIDE-JUMP   SLIDE, THEN JUMP"),
    (5060, -900, "LEDGE GRAB   HOLD TOWARD THE LEDGE"),
    (5640, -910, "ROLL   HOLD A DIRECTION WHEN YOU LAND"),
]
spawn = (0, 0)
finish = (6800, -200)
kill_y = 450

L = []
w = L.append
ext = [
    ("PackedScene", "res://scenes/levels/pieces/rooftop.tscn", "roof"),
    ("PackedScene", "res://scenes/player/player.tscn", "player"),
    ("Script", "res://scripts/levels/level.gd", "level"),
    ("Script", "res://scripts/systems/follow_camera.gd", "cam"),
    ("Script", "res://scripts/systems/checkpoint.gd", "cp"),
    ("Script", "res://scripts/levels/finish_zone.gd", "finish"),
    ("Script", "res://scripts/environment/sky_backdrop.gd", "sky"),
    ("Script", "res://scripts/environment/skyline_layer.gd", "skyline"),
    ("Script", "res://scripts/environment/rain_layer.gd", "rain"),
    ("Shader", "res://assets/effects/shaders/screen_grade.gdshader", "grade"),
    ("Script", "res://scripts/ui/debug_overlay.gd", "debug"),
    ("Script", "res://scripts/ui/touch_controls.gd", "touch"),
    ("Script", "res://scripts/ui/run_hud.gd", "hud"),
    ("FontFile", "res://assets/fonts/chakra_petch/ChakraPetch-SemiBold.ttf", "font_sb"),
    ("FontFile", "res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf", "font_md"),
]
w('[gd_scene format=3]\n')
for t, p, i in ext:
    w(f'[ext_resource type="{t}" path="{p}" id="{i}"]')
w('')
w('[sub_resource type="ShaderMaterial" id="grade_mat"]\nshader = ExtResource("grade")\nshader_parameter/vignette_strength = 0.55\nshader_parameter/vignette_radius = 0.95\nshader_parameter/shadow_tint = Color(0, 0.015, 0.05, 1)\nshader_parameter/grain_amount = 0.025\n')
w('[sub_resource type="RectangleShape2D" id="cp_shape"]\nsize = Vector2(60, 160)\n')
w('[sub_resource type="RectangleShape2D" id="finish_shape"]\nsize = Vector2(80, 300)\n')

w('[node name="MovementSandbox" type="Node2D" node_paths=PackedStringArray("player", "camera", "spawn_point")]')
w('script = ExtResource("level")\nplayer = NodePath("Player")\ncamera = NodePath("Camera")\nspawn_point = NodePath("Spawn")')
w(f'kill_y = {kill_y}.0\n')

# Background: screen-fixed sky, parallax city layers.
w('[node name="SkyLayer" type="CanvasLayer" parent="."]\nlayer = -10\n')
w('[node name="Sky" type="Node2D" parent="SkyLayer"]\nscript = ExtResource("sky")\nsize = Vector2(2000, 720)\nhorizon_color = Color(0.24, 0.12, 0.11, 1)\nglow_color = Color(1, 0.38, 0.16, 0.9)\nglow_center_x = 0.55\nhorizon_y = 0.76\n')
layers = [
    # name, scroll, base_y, props
    ("Far", (0.08, 0.05), 560, dict(seed_value=41, height_range="Vector2(130, 320)", width_range="Vector2(28, 80)", gap_range="Vector2(0, 8)",
        body_color="Color(0.13, 0.11, 0.135, 1)", rim_color="Color(0.4, 0.5, 0.65, 0.18)", window_cool="Color(0.55, 0.8, 1, 0.45)",
        window_warm="Color(1, 0.7, 0.45, 0.45)", fog_color="Color(0.3, 0.15, 0.13, 0.8)", fog_height="200.0", window_size="Vector2(2, 2)",
        window_spacing="Vector2(5, 6)", lit_ratio="0.06", crown_chance="0.5", sign_chance="0.0")),
    ("Mid", (0.2, 0.1), 630, dict(seed_value=7, height_range="Vector2(110, 270)", width_range="Vector2(50, 130)", gap_range="Vector2(4, 20)",
        body_color="Color(0.075, 0.075, 0.1, 1)", rim_color="Color(0.45, 0.65, 0.8, 0.25)", window_cool="Color(0.55, 0.85, 1, 0.65)",
        fog_color="Color(0.17, 0.1, 0.1, 0.85)", fog_height="170.0", window_size="Vector2(3, 2)", window_spacing="Vector2(7, 8)",
        lit_ratio="0.08", sign_chance="0.14")),
    ("Near", (0.4, 0.2), 760, dict(seed_value=1234, height_range="Vector2(150, 330)", width_range="Vector2(80, 180)", gap_range="Vector2(10, 40)",
        body_color="Color(0.045, 0.05, 0.068, 1)", rim_color="Color(0.45, 0.75, 0.9, 0.3)", fog_color="Color(0.16, 0.1, 0.1, 0.97)",
        fog_height="260.0", window_size="Vector2(4, 3)", window_spacing="Vector2(10, 12)", lit_ratio="0.05", sign_chance="0.25")),
]
for name, (sx, sy), base, props in layers:
    w(f'[node name="{name}Parallax" type="Parallax2D" parent="."]\nz_index = -5\nscroll_scale = Vector2({sx}, {sy})\nrepeat_size = Vector2(1800, 0)\nrepeat_times = 1\n')
    w(f'[node name="{name}City" type="Node2D" parent="{name}Parallax"]\nscript = ExtResource("skyline")\nwidth = 1800.0\nbase_y = {base}.0')
    for k, v in props.items():
        w(f'{k} = {v}')
    w('')

w('[node name="Geometry" type="Node2D" parent="."]\n')
for name, x, y, bw, bh, props in blocks:
    w(f'[node name="{name}" parent="Geometry" instance=ExtResource("roof")]\nposition = Vector2({x}, {y})\nsize = Vector2({bw}, {bh})')
    for k, v in props.items():
        if isinstance(v, bool):
            v = "true" if v else "false"
        w(f'{k} = {v}')
    w('')

w('[node name="Signs" type="Node2D" parent="."]\n')
for i, (x, y, text) in enumerate(signs):
    w(f'[node name="Sign{i}" type="Label" parent="Signs"]\noffset_left = {x}.0\noffset_top = {y}.0\noffset_right = {x + 520}.0\noffset_bottom = {y + 30}.0\ntheme_override_colors/font_color = Color(0.55, 0.85, 1, 0.75)\ntheme_override_fonts/font = ExtResource("font_md")\ntheme_override_font_sizes/font_size = 18\ntext = "{text}"\n')

w('[node name="Checkpoints" type="Node2D" parent="."]\n')
for i, (x, y) in enumerate(checkpoints):
    w(f'[node name="CP{i}" type="Area2D" parent="Checkpoints"]\nposition = Vector2({x}, {y})\ncollision_layer = 16\ncollision_mask = 2\nscript = ExtResource("cp")\n')
    w(f'[node name="Shape" type="CollisionShape2D" parent="Checkpoints/CP{i}"]\nposition = Vector2(0, -80)\nshape = SubResource("cp_shape")\n')

w(f'[node name="Finish" type="Area2D" parent="."]\nposition = Vector2({finish[0]}, {finish[1]})\ncollision_layer = 16\ncollision_mask = 2\nscript = ExtResource("finish")\n')
w('[node name="Shape" type="CollisionShape2D" parent="Finish"]\nposition = Vector2(0, -150)\nshape = SubResource("finish_shape")\n')
w(f'[node name="FinishSign" type="Label" parent="Finish"]\noffset_left = -120.0\noffset_top = -140.0\noffset_right = 120.0\noffset_bottom = -110.0\ntheme_override_colors/font_color = Color(0.55, 0.9, 1, 1)\ntheme_override_fonts/font = ExtResource("font_sb")\ntheme_override_font_sizes/font_size = 22\ntext = "FINISH"\nhorizontal_alignment = 1\n')

w(f'[node name="Spawn" type="Marker2D" parent="."]\nposition = Vector2({spawn[0]}, {spawn[1]})\n')
w(f'[node name="Player" parent="." instance=ExtResource("player")]\nposition = Vector2({spawn[0]}, {spawn[1]})\n')
w('[node name="Camera" type="Camera2D" parent="." node_paths=PackedStringArray("target")]\nscript = ExtResource("cam")\nprocess_callback = 0\nzoom = Vector2(1.1, 1.1)\ntarget = NodePath("../Player")\n')

w('[node name="Weather" type="CanvasLayer" parent="."]\nlayer = 1\n')
w('[node name="Rain" type="Node2D" parent="Weather"]\nscript = ExtResource("rain")\narea = Vector2(2000, 800)\ncount = 200\n')
w('[node name="Grade" type="CanvasLayer" parent="."]\nlayer = 5\n')
w('[node name="Overlay" type="ColorRect" parent="Grade"]\nmaterial = SubResource("grade_mat")\nanchors_preset = 15\nanchor_right = 1.0\nanchor_bottom = 1.0\ngrow_horizontal = 2\ngrow_vertical = 2\nmouse_filter = 2\n')

w('[node name="HUD" type="CanvasLayer" parent="." node_paths=PackedStringArray("level")]\nlayer = 10\nscript = ExtResource("hud")\nlevel = NodePath("..")\n')
w('[node name="Time" type="Label" parent="HUD"]\nunique_name_in_owner = true\noffset_left = 32.0\noffset_top = 20.0\noffset_right = 300.0\noffset_bottom = 62.0\ntheme_override_colors/font_color = Color(0.93, 0.96, 1, 1)\ntheme_override_colors/font_shadow_color = Color(0, 0, 0, 0.6)\ntheme_override_constants/shadow_offset_y = 2\ntheme_override_fonts/font = ExtResource("font_sb")\ntheme_override_font_sizes/font_size = 32\ntext = "00:00.00"\n')
w('[node name="Best" type="Label" parent="HUD"]\nunique_name_in_owner = true\noffset_left = 34.0\noffset_top = 60.0\noffset_right = 300.0\noffset_bottom = 82.0\ntheme_override_colors/font_color = Color(0.5, 0.62, 0.72, 1)\ntheme_override_fonts/font = ExtResource("font_md")\ntheme_override_font_sizes/font_size = 15\ntext = "BEST"\n')
w('[node name="Message" type="Label" parent="HUD"]\nunique_name_in_owner = true\nanchors_preset = 5\nanchor_left = 0.5\nanchor_right = 0.5\noffset_left = -300.0\noffset_top = 120.0\noffset_right = 300.0\noffset_bottom = 170.0\ngrow_horizontal = 2\ntheme_override_colors/font_color = Color(0.55, 0.9, 1, 1)\ntheme_override_fonts/font = ExtResource("font_sb")\ntheme_override_font_sizes/font_size = 34\nhorizontal_alignment = 1\n')
w('[node name="Touch" type="Control" parent="HUD"]\nlayout_mode = 3\nanchors_preset = 15\nanchor_right = 1.0\nanchor_bottom = 1.0\ngrow_horizontal = 2\ngrow_vertical = 2\nmouse_filter = 2\nscript = ExtResource("touch")\n')
w('[node name="Debug" type="CanvasLayer" parent="." node_paths=PackedStringArray("player")]\nscript = ExtResource("debug")\nplayer = NodePath("../Player")\n')

open(out, "w").write("\n".join(L) + "\n")
print("wrote", out)
