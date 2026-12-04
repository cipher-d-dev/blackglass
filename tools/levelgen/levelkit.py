"""Shared scene builder for Levels 2 and 3 (Level 1 keeps its own script).

A level file fills in a config dict (layout + palette) and calls
build(cfg, out_path). Keys mirror level1.py's layout data; see level2.py.
"""
from scene_writer import SceneWriter

TRICK_IDS = {"SPEED_VAULT": 0, "WALL_FLIP": 1, "DIVE_ROLL": 2, "BAR_SWING": 3, "RAIL_GRIND": 4}
KINDS = {"building": 0, "railcar": 1, "container": 2}


def col(h, a=1.0):
    """'#rrggbb' -> Godot Color() text."""
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    return f"Color({r:.3f}, {g:.3f}, {b:.3f}, {a})"


# Shared, Simple-mode friendly building blocks ------------------------------

def shaft(blocks, name, x, floor_y, seed):
    """Wall-jump shaft (Level 1's S4 pattern). Returns the tower's roof y and
    right edge: run under the left wall, wall-run the tower, jump between."""
    blocks += [
        (f"{name}_Base", x, floor_y, 620, 1400, dict(seed_value=seed, wall_run=True, wall_run_left=True)),
        (f"{name}_Left", x + 420, floor_y - 740, 80, 640, dict(seed_value=seed + 1, props=False)),
        (f"{name}_Tower", x + 620, floor_y - 540, 500, 2000, dict(seed_value=seed + 2, warning_light=True)),
    ]
    return floor_y - 540, x + 1120


def dive_window(blocks, tricks, name, x, floor_y, seed):
    """A wall with a slot at floor level: dive-roll through (mandatory)."""
    blocks += [
        (f"{name}Low", x, floor_y - 60, 60, 60, dict(seed_value=seed, props=False)),
        (f"{name}High", x, floor_y - 700, 60, 590, dict(seed_value=seed + 1, props=False, warning_light=True)),
    ]
    tricks.append((f"Trick_{name}", "DIVE_ROLL", (x - 150, floor_y), (300, 85), True))


def wall_finale(blocks, tricks, name, x0, floor_y, seed):
    """Level 1's S7 pattern: flip onto a booth, wall-run the wall, drop over
    to the far side. Returns (outside_x, outside_y)."""
    blocks += [
        (f"{name}_Booth", x0 + 430, floor_y - 230, 160, 230, dict(seed_value=seed, props=False, warning_light=True)),
        (f"{name}_Wall", x0 + 780, floor_y - 540, 200, 2200, dict(seed_value=seed + 1, wall_run=True, wall_run_left=True, warning_light=True)),
    ]
    tricks.append((f"Trick_{name}Flip", "WALL_FLIP", (x0 + 280, floor_y), (190, 230), False))
    return x0 + 980, floor_y - 200


def build(cfg, out):
    w = SceneWriter()
    roof = w.ext_resource("PackedScene", "res://scenes/levels/pieces/rooftop.tscn", "roof")
    player = w.ext_resource("PackedScene", "res://scenes/player/player.tscn", "player")
    S = {k: w.ext_resource("Script", p, k) for k, p in {
        "level": "res://scripts/levels/level.gd",
        "cam": "res://scripts/systems/follow_camera.gd",
        "cp": "res://scripts/systems/checkpoint.gd",
        "finish": "res://scripts/levels/finish_zone.gd",
        "shard": "res://scripts/systems/data_shard.gd",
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
        "pause": "res://scripts/ui/pause_menu.gd",
        "hint": "res://scripts/ui/hint_label.gd",
        "crane": "res://scripts/environment/crane.gd",
        "spire": "res://scripts/environment/spire_backdrop.gd",
        "blimp": "res://scripts/ui/hint_blimp.gd",
        "glide": "res://scripts/systems/glide_zone.gd",
        "stack": "res://scripts/environment/smokestack.gd",
        "updraft": "res://scripts/systems/updraft.gd",
    }.items()}
    drone_scene = w.ext_resource("PackedScene", "res://scenes/enemies/sentinel_drone.tscn", "drone_scene")
    hunter_scene = w.ext_resource("PackedScene", "res://scenes/enemies/chase_hunter.tscn", "hunter_scene")
    grade = w.ext_resource("Shader", "res://assets/effects/shaders/screen_grade.gdshader", "grade")
    font_sb = w.ext_resource("FontFile", "res://assets/fonts/chakra_petch/ChakraPetch-SemiBold.ttf", "font_sb")
    font_md = w.ext_resource("FontFile", "res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf", "font_md")

    g = cfg["grade"]
    w.sub_resource(f'[sub_resource type="ShaderMaterial" id="grade_mat"]\nshader = {grade}\nshader_parameter/vignette_strength = {g.get("vignette", 0.28)}\nshader_parameter/vignette_radius = 0.95\nshader_parameter/shadow_tint = {g["shadow"]}\nshader_parameter/grain_amount = 0.025')
    w.sub_resource('[sub_resource type="RectangleShape2D" id="cp_shape"]\nsize = Vector2(60, 160)')
    w.sub_resource('[sub_resource type="RectangleShape2D" id="finish_shape"]\nsize = Vector2(80, 400)')

    w.node(cfg["node_name"], "Node2D", node_paths=["player", "camera", "spawn_point"],
           script=S["level"], player='NodePath("Player")', camera='NodePath("Camera")',
           spawn_point='NodePath("Spawn")', kill_y=float(cfg["kill_y"]),
           intro_title=cfg["intro"][0], intro_sub=cfg["intro"][1],
           entrance={"run": 0, "parachute": 1, "glider": 2}[cfg.get("entrance", "run")])

    w.node("SkyLayer", "CanvasLayer", ".", layer=-10)
    grid_world = cfg.get("world") in ("towers", "core")
    if cfg.get("world") == "core":
        cb = w.ext_resource("Script", "res://scripts/environment/core_backdrop.gd", "corebg")
        w.node("Sky", "Node2D", "SkyLayer", script=cb, size=(1280, 720))
    elif cfg.get("world") == "towers":
        tb = w.ext_resource("Script", "res://scripts/environment/towers_backdrop.gd", "towersbg")
        w.node("Sky", "Node2D", "SkyLayer", script=tb, size=(1280, 720), **cfg.get("sky", {}))
    else:
        w.node("Sky", "Node2D", "SkyLayer", script=S["vsky"], size=(1280, 720), **cfg["sky"])

    pal = cfg.get("palette", {})
    layers = [
        ("Far", (0.06, 0.04), 545, dict(seed_value=5, depth=0.92, height_range=(230, 470), width_range=(45, 110),
            gap_range=(-10, 20), floor_h=9.0, detail=0.3, lit_ratio=0.16, fog_height=200.0, shape_mix="Vector3(0.25, 0.25, 0.1)")),
        ("Back", (0.12, 0.07), 575, dict(seed_value=9, depth=0.66, height_range=(170, 360), width_range=(90, 190),
            gap_range=(10, 70), floor_h=15.0, detail=0.6, lit_ratio=0.2, fog_height=170.0)),
        ("Mid", (0.24, 0.12), 605, dict(seed_value=21, depth=0.36, height_range=(150, 330), width_range=(170, 300),
            gap_range=(40, 140), floor_h=24.0, detail=1.0, lit_ratio=0.24, fog_height=150.0, billboards=1,
            billboard_texts=f'PackedStringArray("{cfg.get("vista_board", "")}")')),
        ("Near", (0.45, 0.22), 575, dict(seed_value=33, depth=0.14, height_range=(70, 150), width_range=(180, 320),
            gap_range=(60, 200), floor_h=30.0, detail=0.7, lit_ratio=0.12, fog_height=60.0, fog_alpha=0.4,
            shape_mix="Vector3(0, 0, 0)")),
    ]
    for name, (sx, sy), base, props in ([] if grid_world else layers):
        props = dict(props, **pal)
        props.update(cfg.get("layer_overrides", {}).get(name, {}))
        base = props.pop("base_y", base)
        extra = {}
        if cfg.get("autoscroll"):
            # A moving train: the city streams past, nearer layers faster.
            extra["autoscroll"] = (-float(cfg["autoscroll"]) * sx, 0.0)
        w.node(f"{name}Parallax", "Parallax2D", ".", z_index=-5, scroll_scale=(sx, sy), repeat_size=(1800, 0), repeat_times=1, **extra)
        w.node(f"{name}City", "Node2D", f"{name}Parallax", script=S["vista"], width=1800.0, base_y=float(base), **props)
        sp = cfg.get("spire")
        if sp and name == "Mid":
            # The landmark looms in front of the mid city, behind the near roofs.
            w.node("SpireParallax", "Parallax2D", ".", z_index=-5, scroll_scale=sp["scroll"])
            w.node("Spire", "Node2D", "SpireParallax", position=sp["pos"], script=S["spire"],
                   **{k: v for k, v in sp.items() if k not in ("scroll", "pos")})

    w.node("SkyDrones", "Node2D", ".", z_index=-2)
    for i, (x, y, ang) in enumerate(cfg.get("sky_drones", [])):
        w.node(f"Drone{i}", "Node2D", "SkyDrones", position=(x, y), scale=(0.6, 0.6), script=S["drone"],
               beam_angle=float(ang), beam_length=520.0, beam_alpha=0.07, drift=12.0, drift_seed=float(i * 3 + 1))

    w.node("Dressing", "Node2D", ".")
    for i, c in enumerate(cfg.get("cranes", [])):
        c = dict(c)
        pos = c.pop("pos")
        w.node(f"Crane{i}", "Node2D", "Dressing", position=pos, z_index=-1, script=S["crane"], **c)
    for i, st in enumerate(cfg.get("stacks", [])):
        st = dict(st)
        pos = st.pop("pos")
        w.node(f"Stack{i}", "Node2D", "Dressing", position=pos, z_index=-1, script=S["stack"], seed_value=i + 1, **st)
    for i, (x, y, lines, mode, size, post) in enumerate(cfg.get("billboards", [])):
        arr = "PackedStringArray(" + ", ".join(f'"{l}"' for l in lines) + ")"
        w.node(f"Board{i}", "Node2D", "Dressing", position=(x, y), script=S["board"], lines=arr, mode=mode,
               panel_size=size, post_height=float(post), font_size=20 if len(lines) > 1 else 22, seed_value=i + 1)
    for i, (x, y, size, post) in enumerate(cfg.get("wanted", [])):
        w.node(f"Wanted{i}", "Node2D", "Dressing", position=(x, y), script=S["board"],
               lines=f'PackedStringArray("{cfg["wanted_text"]}")', mode=2, panel_size=size, post_height=float(post),
               font_size=22, seed_value=20 + i)
    for i, ((x, y), end, sag, seed) in enumerate(cfg.get("string_lights", [])):
        w.node(f"Lights{i}", "Node2D", "Dressing", position=(x, y), script=S["lights"], end_point=end, sag=float(sag), seed_value=seed)

    if cfg.get("guideway"):
        gw = w.ext_resource("Script", "res://scripts/environment/guideway.gd", "guideway")
        g = cfg["guideway"]
        w.node("Guideway", "Node2D", ".", position=(0, g["y"]), script=gw, x_range=g["x_range"], speed=float(g.get("speed", 1500.0)))

    w.node("Geometry", "Node2D", ".")
    for name, x, y, bw, bh, opts in cfg["blocks"]:
        opts = dict(opts)
        if "kind" in opts:
            opts["kind"] = KINDS[opts["kind"]]
        if cfg.get("overgrown") and "kind" not in opts and opts.setdefault("overgrown", True):
            opts.setdefault("moss_color", cfg["overgrown"])
        if cfg.get("world") == "core":
            # Interior: no water towers or roof vents.
            opts["props"] = False

        w.node(name, None, "Geometry", instance=roof, position=(x, y), size=(bw, bh), **opts)

    w.node("Hints", "Node2D", ".")
    for i, (x, y, kb, sw, bt) in enumerate(cfg.get("hints", [])):
        w.node(f"Hint{i}", "Label", "Hints", offset_left=float(x), offset_top=float(y), offset_right=float(x + 520),
               offset_bottom=float(y + 26), theme_override_colors__font_color="Color(0.6, 0.88, 1, 0.85)",
               theme_override_colors__font_outline_color="Color(0, 0.02, 0.05, 0.9)", theme_override_constants__outline_size=5,
               theme_override_fonts__font=font_md, theme_override_font_sizes__font_size=18, script=S["hint"],
               keyboard_text=kb, swipe_text=sw, buttons_text=bt, text=kb)

    w.node("HintSky", "Node2D", ".", script=S["blimp"])
    w.node("Checkpoints", "Node2D", ".")
    for i, (x, y) in enumerate(cfg["checkpoints"]):
        w.node(f"CP{i}", "Area2D", "Checkpoints", position=(x, y), collision_layer=16, collision_mask=2, script=S["cp"])
        w.node("Shape", "CollisionShape2D", f"Checkpoints/CP{i}", position=(0, -80), shape='SubResource("cp_shape")')

    w.node("Shards", "Node2D", ".")
    for i, (x, y) in enumerate(cfg["shards"]):
        w.node(f"Shard{i}", "Area2D", "Shards", position=(x, y), script=S["shard"])

    w.node("Tricks", "Node2D", ".")
    for name, kind, (x, y), (sw, sh), mand in cfg["tricks"]:
        w.node(name, "Area2D", "Tricks", position=(x, y), script=S["trick"], trick=TRICK_IDS[kind],
               span=(sw, sh), mandatory=mand)
    for i, ((bx0, by0), (bx1, by1)) in enumerate(cfg.get("swing_bars", [])):
        w.node(f"SwingBar{i}", "Line2D", "Tricks", points=f"PackedVector2Array({bx0}, {by0}, {bx1}, {by1})", width=7.0,
               default_color="Color(0.09, 0.1, 0.13, 1)")
        w.node(f"SwingBarRim{i}", "Line2D", "Tricks", points=f"PackedVector2Array({bx0}, {by0 - 3}, {bx1}, {by1 - 3})",
               width=1.5, default_color="Color(0.45, 0.88, 1, 0.8)")

    # Flight: glide zones past high edges, updraft columns.
    w.node("Flight", "Node2D", ".")
    for i, g in enumerate(cfg.get("glides", [])):
        w.node(f"Glide{i}", "Area2D", "Flight", position=g["pos"], script=S["glide"],
               mode=0 if g.get("mode", "glider") == "glider" else 1, size=g.get("size", (260, 600)),
               card_offset=g.get("card", (-120, -150)), land_x=float(g.get("land_x", 0.0)))
    for i, u in enumerate(cfg.get("updrafts", [])):
        w.node(f"Updraft{i}", "Area2D", "Flight", position=u["pos"], script=S["updraft"], size=u["size"],
               lift=float(u.get("lift", 420.0)), **({"tint": u["tint"]} if "tint" in u else {}))

    w.node("Enemies", "Node2D", ".")
    for i, ((x, y), (px, py)) in enumerate(cfg.get("drones", [])):
        w.node(f"Drone{i}", None, "Enemies", instance=drone_scene, position=(x, y), patrol_offset=(px, py))
    if cfg.get("mechs"):
        mech = w.ext_resource("Script", "res://scripts/enemies/mechatron.gd", "mech")
        for i, m in enumerate(cfg["mechs"]):
            w.node(f"Mech{i}", "Node2D", "Enemies", position=m["pos"], script=mech,
                   patrol_half=float(m.get("half", 220.0)), walk_speed=float(m.get("speed", 62.0)),
                   trigger_range=float(m.get("range", 560.0)))
    if cfg.get("ramps"):
        ramp = w.ext_resource("Script", "res://scripts/environment/ramp.gd", "ramp")
        for i, r in enumerate(cfg["ramps"]):
            w.node(f"Ramp{i}", "StaticBody2D", "Geometry", position=r["pos"], script=ramp,
                   length=float(r.get("length", 260.0)), rise=float(r.get("rise", 90.0)))
    if cfg.get("crane_rides"):
        cr = w.ext_resource("Script", "res://scripts/vehicles/crane_ride.gd", "craneride")
        for i, c in enumerate(cfg["crane_rides"]):
            w.node(f"CraneRide{i}", "Node2D", ".", position=c["pos"], script=cr, travel=c["travel"],
                   duration=float(c.get("duration", 3.6)), jib_height=float(c.get("jib", 520.0)),
                   launch=c.get("launch", (420, -560)))
    if cfg.get("watchers"):
        # SENTINEL's one white-eyed drone: watches, never fires (foreshadowing).
        for i, (x, y, ang) in enumerate(cfg["watchers"]):
            w.node(f"Watcher{i}", "Node2D", "SkyDrones", position=(x, y), scale=(0.75, 0.75), script=S["drone"],
                   eye_color="Color(1, 1, 1, 1)", beam_angle=float(ang), beam_length=420.0, beam_alpha=0.06,
                   auto_sweep=False, drift=8.0, drift_seed=float(i * 5 + 2))
    if cfg.get("vehicles"):
        veh = w.ext_resource("Script", "res://scripts/vehicles/vehicle.gd", "veh")
        for i, v in enumerate(cfg["vehicles"]):
            extra = {k: (float(v[k]) if isinstance(v[k], (int, float)) else v[k])
                     for k in ("cruise_speed", "boost_speed", "hop_velocity") if k in v}
            if "paint" in v:
                extra["paint_color"] = col(v["paint"])
            w.node(f"Vehicle{i}", "CharacterBody2D", ".", position=v["pos"], script=veh,
                   kind={"car": 0, "bike": 1}[v.get("kind", "car")], exit_x=float(v.get("exit_x", 1e9)), **extra)
    if cfg.get("scan_gates"):
        sg = w.ext_resource("Script", "res://scripts/systems/scan_gate.gd", "scangate")
        for i, g in enumerate(cfg["scan_gates"]):
            w.node(f"ScanGate{i}", "Area2D", "Enemies", position=g["pos"], script=sg,
                   height=float(g.get("height", 260.0)), gap=float(g.get("gap", 0.0)), on_time=float(g.get("on", 1.0)),
                   off_time=float(g.get("off", 0.0)), phase=float(g.get("phase", 0.0)))
    if cfg.get("offices"):
        oi = w.ext_resource("Script", "res://scripts/environment/office_interior.gd", "office")
        for i, o in enumerate(cfg["offices"]):
            w.node(f"Office{i}", "Node2D", "Dressing", position=o["pos"], z_index=-1, script=oi,
                   size=o["size"], seed_value=i + 11)
    if cfg.get("system_texts"):
        st = w.ext_resource("Script", "res://scripts/environment/system_text.gd", "systext")
        for i, t in enumerate(cfg["system_texts"]):
            w.node(f"SystemText{i}", "Node2D", "Dressing", position=t["pos"], script=st, text=t["text"],
                   trigger_range=float(t.get("range", 420.0)))
    if cfg.get("boss"):
        b = cfg["boss"]
        bs = w.ext_resource("Script", b.get("script", "res://scripts/enemies/command_mech.gd"), "boss")
        w.node("Boss", "Node2D", "Enemies", position=b["pos"], script=bs, patrol_half=0.0,
               wake_x=float(b.get("wake_x", -1e9)), min_x=float(b.get("min_x", -1e9)))
    if cfg.get("arena"):
        ar = w.ext_resource("Script", "res://scripts/levels/boss_arena.gd", "arena")
        a = cfg["arena"]
        w.node("BossArena", "Node2D", ".", node_paths=["level", "boss", "camera"], script=ar, level='NodePath("..")',
               boss='NodePath("../Enemies/Boss")', camera='NodePath("../Camera")', start_x=float(a["start_x"]),
               min_x=float(a["min_x"]), max_x=float(a["max_x"]), floor_y=float(a["floor_y"]))
    if cfg.get("relays"):
        rg = w.ext_resource("Script", "res://scripts/systems/relay_gate.gd", "relay")
        for i, r in enumerate(cfg["relays"]):
            w.node(f"Relay{i}", "Node2D", ".", position=r[:2], script=rg,
                   door_height=float(r[2]) if len(r) > 2 else 640.0)
    if cfg.get("tunnels"):
        tn = w.ext_resource("Script", "res://scripts/environment/train_tunnel.gd", "tunnel")
        for i, t in enumerate(cfg["tunnels"]):
            w.node(f"Tunnel{i}", "Node2D", "Dressing", position=(t["x"], 0), script=tn, length=float(t["length"]),
                   ceiling_y=float(t.get("ceiling", -400.0)))
    if cfg.get("bridges"):
        br = w.ext_resource("Script", "res://scripts/environment/truss_bridge.gd", "bridge")
        for i, b in enumerate(cfg["bridges"]):
            w.node(f"Bridge{i}", "Node2D", "Dressing", position=(b["x"], 0), script=br, length=float(b["length"]))
    if cfg.get("passing_trains"):
        pt = w.ext_resource("Script", "res://scripts/environment/passing_train.gd", "passtrain")
        for i, x in enumerate(cfg["passing_trains"]):
            w.node(f"PassingTrain{i}", "Node2D", "Dressing", position=(x, 0), script=pt)
    if cfg.get("sightings"):
        cs = w.ext_resource("Script", "res://scripts/levels/chase_sighting.gd", "sighting")
        for i, s in enumerate(cfg["sightings"]):
            lines = ", ".join(f'"{l}"' for l in s["lines"])
            w.node(f"Sighting{i}", "Node2D", ".", node_paths=["level"], position=(s["x"], 0), script=cs,
                   level='NodePath("..")', ahead=float(s.get("ahead", 820.0)), vanish_x=float(s["vanish_x"]),
                   vanish=s["vanish"], lines=f"PackedStringArray({lines})", glance=s.get("glance", False))
    chase = cfg.get("chase")
    if chase:
        w.node("Hunter", None, "Enemies", instance=hunter_scene, position=chase["hunter_at"])
        w.node("Chase", "Node", ".", node_paths=["level", "hunter"], script=S["chase"], level='NodePath("..")',
               hunter='NodePath("../Enemies/Hunter")', start_x=float(chase["start_x"]), end_x=float(chase["end_x"]))

    e = cfg["ending"]
    screens = ", ".join(f'NodePath("../Dressing/Wanted{i}")' for i in range(len(cfg.get("wanted", []))))
    end_script = S["ending"]
    if e.get("finale") == "truth":
        end_script = w.ext_resource("Script", "res://scripts/cinematics/truth_finale.gd", "finale")
    elif e.get("finale"):
        end_script = w.ext_resource("Script", "res://scripts/cinematics/finale_sequence.gd", "finale")
    w.node("Ending", "Node", ".", node_paths=["level", "camera"], script=end_script, level='NodePath("..")',
           camera='NodePath("../Camera")', stop_x=float(e["stop_x"]), look_at=e["look_at"],
           screens=f"Array[NodePath]([{screens}])", device=False, kicker=e["kicker"],
           outro_title=e["outro"][0], outro_sub=e["outro"][1], camera_offset=e.get("camera_offset", (260, -230)),
           par=f"Vector3({e['par'][0]}, {e['par'][1]}, {e['par'][2]})")

    w.node("Finish", "Area2D", ".", position=cfg["finish"], collision_layer=16, collision_mask=2, script=S["finish"])
    w.node("Shape", "CollisionShape2D", "Finish", position=(0, -200), shape='SubResource("finish_shape")')

    w.node("Spawn", "Marker2D", ".", position=cfg["spawn"])
    w.node("Player", None, ".", instance=player, position=cfg["spawn"])
    w.node("Camera", "Camera2D", ".", node_paths=["target"], script=S["cam"], process_callback=0,
           zoom=(1.1, 1.1), target='NodePath("../Player")')

    if cfg.get("water"):
        fw = w.ext_resource("Script", "res://scripts/environment/flood_water.gd", "flood")
        wt = cfg["water"]
        w.node("Flood", "Node2D", ".", position=(0, wt["y"]), script=fw, x_range=wt.get("x_range", (-3000, 40000)))

    rain = cfg.get("rain")
    if rain:
        w.node("Weather", "CanvasLayer", ".", layer=1)
        w.node("Rain", "Node2D", "Weather", script=S["rain"], area=(2000, 800), **rain)
    w.node("Grade", "CanvasLayer", ".", layer=5)
    w.node("Overlay", "ColorRect", "Grade", material='SubResource("grade_mat")', anchors_preset=15, anchor_right=1.0,
           anchor_bottom=1.0, grow_horizontal=2, grow_vertical=2, mouse_filter=2)

    w.node("HUD", "CanvasLayer", ".", node_paths=["level"], layer=10, script=S["hud"], level='NodePath("..")', level_id=cfg["level_id"])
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

    w.save(out)
    print("wrote", out)
