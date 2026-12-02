# BLACKGLASS — Development Plan

**Deadline:** Sunday 6 December 2026, 11:59 PM WAT. **Target submission:** Sunday afternoon, not the last hour.
**Team:** 2 (project owner + teammate). One submission for the team.

## Verification levels

Every feature is reported at exactly one of these levels. Never claim a higher level than was reached.

| Level | Meaning |
|---|---|
| **Implemented** | Code/scenes written |
| **Validated** | Godot imports it and runs it headless with no errors or warnings |
| **Play-tested** | Actually played (keyboard), behaves as intended |
| **Device-tested** | Played in an APK on a physical Android phone |

Lead engineer (cloud) can reach *Validated* and partially *Play-tested* (scripted runs and screenshots). *Device-tested* always requires the owner or testers.

## Workflow

1. Engineer works in a cloud container with Godot 4.7.2 headless, export templates, JDK 17 and the Android SDK. It validates the project, renders screenshots and builds APKs.
2. Changes are pushed to GitHub in phase-sized commits.
3. Owner runs `git pull`, opens the project in local Godot 4.7.2, plays it, installs the APK on a phone, and reports back.
4. Feedback → fixes → next push.

## Schedule

| Day | Phases | Goal |
|---|---|---|
| Wed 2 Dec | 0 + 1 | Foundation, Android build proven |
| Thu 3 Dec | 2 | Movement sandbox that feels great; touch input tested on a phone |
| Fri 4 Dec | 3 + 4 | Level 1 graybox, drone, pulse, chase. **First stable public build** |
| Sat 5 Dec | 5 + 6 | Cinematics, menus, touch UI, audio, art pass |
| Sun 6 Dec | 7 + 8 | Release candidate, Mavuly tracker (if docs arrive), submission |

If behind schedule, cut in this order: ledge grab → ending cinematic polish → data shards/rank → extra effects. Never cut: movement feel, touch controls, one complete level, stability.

## Phases and acceptance checks

### Phase 0 — Inspection and planning
- [x] Toolchain inspected and recorded (see *Environment*).
- [x] README, GAME_DESIGN, DEVELOPMENT_PLAN, ASSET_CREDITS, .gitignore, folder structure.
- [x] Scope and open decisions documented; no story canon invented.

### Phase 1 — Godot foundation and Android proof (merged with Phase 0)
- [x] Godot 4.7.2 project, Compatibility renderer, landscape, 1280×720 `canvas_items`/`expand`.
- [x] InputMap: `move_left/right/up/down`, `jump`, `slide`, `pulse`, `pause`, `debug_toggle`.
- [x] Main scene (temporary boot screen) runs without errors.
- [x] Android export preset; debug APK exports and is signed.
- [ ] **APK installs and launches on a physical device** (owner).

### Phase 2 — Player controller and movement sandbox
- [x] Player scene (`CharacterBody2D`) + `MovementTuning` resource (`resources/player/default_movement.tres`).
- [x] Run, variable jump, air control, coyote + buffer, slide, slide-jump, wall-run, wall-slide, wall-jump, vault (running / from slide / from standstill), ledge grab + climb, hard-landing roll.
- [x] Animator driving the cutout rig: procedural run cycle, pose blending, foot planting, squash & stretch, roll spin, wall-run lean, scarf wind.
- [x] Follow camera with look-ahead and vertical dead zone.
- [x] Sandbox course (`scenes/levels/movement_sandbox.tscn`) with a section per move, checkpoints, fall respawn, finish, run timer + saved best time.
- [x] F3 debug overlay; multi-touch on-screen buttons (functional, final art in Phase 6).
- [x] 12 automated movement tests + a bot that completes the sandbox (both pass).
- [ ] **Play-tested by a human (keyboard)** and **device-tested (touch)**: owner.
- Reusable player scene (`CharacterBody2D`), movement tuning `Resource`, camera with look-ahead.
- Abilities in order: run → jump → air control → coyote/buffer → slide/roll → wall-run → wall-jump → vault/ledge.
- Sandbox course with gaps, heights, walls, landing areas; F3 debug overlay (state, velocity).
- Minimal on-screen touch buttons for early phone testing (final UI comes in Phase 6).
- Accept: responsive, no getting stuck in geometry, reliable transitions, smooth camera, fun to replay.

### Phase 3 — Level 1 graybox
- [x] Seven-section route with beginning, middle and end; 7 checkpoints; finish at the district wall.
- [x] Route choice (S2), fallback roof (S3), 5 data shards on optional routes.
- [x] Story set dressing: lockdown/festival screens, string lights, sky drones, banners.
- [x] New pieces: girder walkways, jump-through platforms (own physics layer), billboards, string lights, data shards.
- [x] Encounter and chase spaces reserved for Phase 4 (`Reserved/EncounterZone`, `Reserved/ChaseZone`).
- [x] Title screen now starts Level 1.
- [x] Validated: bot completes the main route (38.5 s, 0 deaths); all 4 optional routes reachable; movement tests and sandbox bot still pass.
- [ ] Human play-test (keyboard + phone): owner.
- Rooftop escape with gaps, slides, wall-runs, vertical sections, at least one checkpoint, a clear destination, environmental storytelling.
- First pass of parallax and camera composition.
- Accept: beginning/middle/end, completable, readable, no collision holes, parkour clearly central.

### Phase 4 — Enemy, combat, chase
- Security drone: patrol → detect → telegraph → attack; stun via pulse.
- Player health, damage reaction, death → checkpoint respawn.
- One movement + pulse encounter; one chase using existing geometry.
- Accept: understandable, consistent, recoverable, chase completable, movement stays primary.

### Phase 5 — Cinematics and story
- Motion-comic opening (festival → attack → hostile SENTINEL → engineer → device → escape) flowing into control.
- Ending story hook.
- Accept: premise is clear, smooth handoff to gameplay, no contradictions.

### Phase 6 — UI, touch, audio, polish
- Main menu, pause/resume/restart, HUD, game over/retry, level complete (with time, best time, shards, rank).
- Final touch layout, SFX, music, effects, screen shake, animation polish.
- Accept: whole level playable by touch, readable UI on a phone, pause/restart correct, responsive.

### Phase 7 — Release candidate
- App name, package id, launcher icon (incl. adaptive/themed icon), permissions (none), release signing with a keystore kept **outside** the repo, size, startup, pause/resume on app switch, performance, crash check, clean install.
- Accept: fresh install works, game completable, no blockers.

### Phase 8 — Mavuly integration and submission
- Integrate the tracker only from official docs; key not committed.
- Repo public, description, demo video (≤ 50 MB, 720p/1080p MP4), optional pitch deck, final APK, submit via https://mavuly.com/hackathon/submit.

## Environment (recorded 2 Dec 2026)

| Item | Cloud container | Owner's machine |
|---|---|---|
| Godot | 4.7.2.stable.official.ed1daf0bf (headless/Xvfb) | 4.7.2 stable |
| Export templates | 4.7.2 installed | Install via Editor → Manage Export Templates |
| JDK | OpenJDK 17.0.21 | Installed (owner reports) |
| Android SDK | platform-tools, build-tools 36.1.0, platform 36 | Installed (owner reports) |
| Android device | None (cannot connect) | Owner's / testers' phones |
| Build mode | Prebuilt template (no Gradle) | Same |

## Decisions log

| Date | Decision | By |
|---|---|---|
| 2 Dec | Team of two | Owner |
| 2 Dec | Phases 0 and 1 merged | Owner (agreed) |
| 2 Dec | Contextual parkour; touch = left/right/jump/slide/pulse | Owner delegated → engineering |
| 2 Dec | Art must be genuinely good; silhouette + procedural cutout rig style | Owner / engineering |
| 2 Dec | APK only; no web build for now | Owner |
| 2 Dec | Run timer, best time, data shards, rank: in scope after core level | Owner |
| 2 Dec | Style frame built before Phase 2 to lock the visual bar (`scenes/dev/style_frame.tscn`) | Owner |
| 2 Dec | UI/HUD font: Chakra Petch (OFL) | Engineering |
| 2 Dec | Package id `com.cipherd.blackglass` (cannot change after public release without breaking updates) | Engineering, owner to confirm |

## Progress

- **2 Dec:** Phase 0 + 1 complete up to the device test. Godot project created and validated headless; boot screen renders correctly at 20:9 (screenshot under Xvfb); debug APK (arm64-v8a + armeabi-v7a, targetSdk 36, landscape, no permissions) exported and signed. **Waiting on:** owner installs APK on a phone.
- **2 Dec:** Style frame: procedural sky (fire glow, smoke, searchlights), 3 skyline depth layers, foreground rooftops with readability language (cyan rim = walkable, cyan chevrons = wall-run, red = danger), runner rig with rim lighting and signature scarf, Sentinel drone, rain, vignette/grain grade, HUD font sample. Rendered at 16:9 and 20:9. **Waiting on:** owner approval of the look.
- **2 Dec:** Phase 2 implemented. Validated: all scripts compile, 12/12 movement tests pass, bot completes the sandbox in 17.9 s with no falls. Title screen rebuilt in the style-frame look and now starts the sandbox. Debug APK v0.2.0 exported. Performance on a real phone is **unknown** (the cloud container renders on CPU only). **Waiting on:** owner play-test (keyboard + phone).
- **2 Dec:** Phase 3 implemented. Level 1 graybox built and validated by bot and route tests. Controller fixes found while building it: down = slide while running, roll → slide, slide/standstill vaults, vault → wall-run chaining, wall-run approach-speed memory, slide-jump carries momentum, ledge reach 26 → 36 px. APK v0.3.0. **Waiting on:** owner play-test.

## Running the tests

```bash
godot --headless --path . --fixed-fps 60 --script res://tests/movement_tests.gd
godot --headless --path . --fixed-fps 60 --script res://tests/sandbox_bot.gd
godot --headless --path . --fixed-fps 60 --script res://tests/level01_bot.gd
godot --headless --path . --fixed-fps 60 --script res://tests/level01_routes.gd
```

All exit with code 0 on success.

Regenerate a graybox level after editing its layout (graybox phase only):

```bash
cd tools/levelgen && python3 level1.py ../../scenes/levels/level_01_rooftops.tscn
```
