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
| Wed 2 Dec | 0, 1, 2, 3 (done), Phase 4 started | Foundation, movement, Level 1 graybox. ~1.5 days ahead of the original plan |
| Thu 3 Dec | 4 (incl. trick system) | Drones, pulse, health, **trick system**, chase. **First public build Thursday night** |
| Fri 4 Dec | 5 + art pass | Opening/ending sequences; dedicated art pass (runner, facades, lighting, effects) |
| Sat 5 Dec | 6 | Menus, swipe touch controls (+ buttons option), tutorial, audio, phone testing |
| Sun 6 Dec | 7 + 8 | Release candidate, Mavuly tracker, demo video, **submit Sunday afternoon** |

*Original plan (for reference): Wed 0+1, Thu 2, Fri 3+4, Sat 5+6, Sun 7+8.*

If behind schedule, cut in this order: extra optional trick spots → ending cinematic polish → data shards/rank → extra effects. Never cut: movement feel, touch controls, one complete level, stability.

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

### Phase 4 — Enemy, combat, tricks, chase
Build order (each step tested before the next):
1. [x] Playtest fixes: W/↑ also jump; collision box matches the drawn body (82 px); head-bump reaction instead of the head sinking into ceilings.
2. [x] Player health (3 hits), damage knockback, brief invulnerability, death → checkpoint respawn with full health.
3. [x] Pulse / EMP: short-range burst with cooldown; stuns Sentinel drones, a second hit on a stunned drone disables it; destroys bolts.
4. [x] Sentinel drone: patrol → spot (searchlight cone + line of sight, so cover works) → telegraph (beam locks) → fire bolt → cooldown; stunned/disabled states.
5. [x] Drone encounter in S5 (open roof) using cover, movement and the pulse together.
6. [x] **Trick system** (added 2 Dec on owner request): marked trick spots; a matching gesture inside a timing window triggers a dedicated parkour move (see GAME_DESIGN §3a). 5 trick types; ~5–6 spots in Level 1, 2 mandatory with a soft fail.
7. [x] Chase in S6: a hunter drone pursues using existing geometry; fair telegraphed shots; resets on respawn; ends at the district wall. Uses tricks.
8. [x] HUD: health pips, pulse cooldown, trick popup.
9. [x] Tests: combat/drone unit tests, trick tests, level bot updated to fight, trick and survive the chase.
- Accept: encounter understandable, enemy consistent, pulse works, damage/recovery correct, tricks trigger reliably on the right gesture, chase completable, movement stays primary.
- Level 1 trick spots: S1 dive roll through a window (**mandatory**), S2 speed vault, S3 rail grind, S5 speed vault, S6 bar swing over a 560 px gap (**mandatory**), S7 wall flip onto the booth.
- Fairness fixes found by the bot: the S5 vent tower lowered (players were pinned mid-ledge-grab under fire); the hunter flies higher so roof corners stop blocking its shots, and holds a charged shot until its line clears.
- [ ] Human play-test (keyboard + phone): owner.

### Phase 5 — Cinematics and story
- [x] Story names agreed: Castro, Engineer Iris Vale, Halcyon.
- [x] Reusable cinematic layer: letterbox, captions, typewriter dialogue, fades, flash, hold-to-skip (every step skips cleanly).
- [x] Story pieces: crowd that panics, fireworks, explosion, rig outfits (Iris's coat, no courier kit) and story poses, RigActor puppet with the gameplay run cycle.
- [x] Opening motion comic (~60 s): festival → attack → blackout and SENTINEL turns → handover → run, flowing directly into Level 1's intro run.
- [x] Level 1 ending: wanted screens, device wakes with the Stage 2 countdown, title card, results, tap to return to the title.
- [x] Flow: title → opening → Level 1 → ending → title.
- [x] Story tests (5/5): opening plays and hands into the level, skip works, intro returns control, ending plays, screens switch.
- [ ] Human review of the story beats and dialogue: owner.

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
| 2 Dec | Desktop controls simplified: W/↑/Space jump, S/↓/Shift slide | Owner feedback |
| 2 Dec | Phone default = swipe gestures (left half: hold side to run; right half: swipe up jump, swipe down slide, tap pulse); buttons as a setting | Owner |
| 2 Dec | **Trick system** added to Phase 4 | Owner |
| 2 Dec | Trick gesture must **match** the trick (up = flips/vaults, down = dives/grinds), generous window; 2 mandatory trick spots in Level 1 with soft fail | Engineering default (owner didn't pick; can change) |
| 2 Dec | Demo video: 2–3 min, 720p, ~30 MB; also uploaded to YouTube/Drive as a fallback link (max allowed 5 min) | From hackathon group |
| 2 Dec | Tracker never runs in editor, tests or bot recordings (Mavuly flags automated play); INTERNET permission only when the tracker is added | Engineering |
| 2 Dec | Names: Castro, Engineer Iris Vale, Halcyon | Owner |
| 2 Dec | Level 1 ending hook: wanted screens + device Stage 2 countdown | Owner delegated → engineering |
| 2 Dec | Commits now authored as the owner (cipher-d-dev); Claude stays as co-author | Owner |
| 2 Dec | Package id `com.cipherd.blackglass` (cannot change after public release without breaking updates) | Engineering, owner to confirm |

## Progress

- **2 Dec:** Phase 0 + 1 complete up to the device test. Godot project created and validated headless; boot screen renders correctly at 20:9 (screenshot under Xvfb); debug APK (arm64-v8a + armeabi-v7a, targetSdk 36, landscape, no permissions) exported and signed. **Waiting on:** owner installs APK on a phone.
- **2 Dec:** Style frame: procedural sky (fire glow, smoke, searchlights), 3 skyline depth layers, foreground rooftops with readability language (cyan rim = walkable, cyan chevrons = wall-run, red = danger), runner rig with rim lighting and signature scarf, Sentinel drone, rain, vignette/grain grade, HUD font sample. Rendered at 16:9 and 20:9. **Waiting on:** owner approval of the look.
- **2 Dec:** Phase 2 implemented. Validated: all scripts compile, 12/12 movement tests pass, bot completes the sandbox in 17.9 s with no falls. Title screen rebuilt in the style-frame look and now starts the sandbox. Debug APK v0.2.0 exported. Performance on a real phone is **unknown** (the cloud container renders on CPU only). **Waiting on:** owner play-test (keyboard + phone).
- **2 Dec:** Phase 3 implemented. Level 1 graybox built and validated by bot and route tests. Controller fixes found while building it: down = slide while running, roll → slide, slide/standstill vaults, vault → wall-run chaining, wall-run approach-speed memory, slide-jump carries momentum, ledge reach 26 → 36 px. APK v0.3.0. **Waiting on:** owner play-test.
- **2 Dec:** Phase 4 implemented. Health, pulse, Sentinel drones, chase hunter, trick system (5 tricks, 6 spots), HUD. Validated: 13 movement + 6 combat + 7 trick tests pass; bot finishes Level 1 in 37.4 s performing all 6 tricks, fighting the drones and surviving the chase; all optional routes reachable. APK v0.4.0. **Waiting on:** owner play-test.
- **2 Dec:** Phase 5 implemented. Opening motion comic, intro handoff, Level 1 ending with results; title → opening → level → ending → title. Fixed: the swing bar was invisible in v0.4.0 (points saved as text). All 7 suites pass. APK v0.5.0. **Waiting on:** owner review of story beats.

## Running the tests

```bash
godot --headless --path . --fixed-fps 60 --script res://tests/movement_tests.gd
godot --headless --path . --fixed-fps 60 --script res://tests/combat_tests.gd
godot --headless --path . --fixed-fps 60 --script res://tests/trick_tests.gd
godot --headless --path . --fixed-fps 60 --script res://tests/story_tests.gd
godot --headless --path . --fixed-fps 60 --script res://tests/sandbox_bot.gd
godot --headless --path . --fixed-fps 60 --script res://tests/level01_bot.gd
godot --headless --path . --fixed-fps 60 --script res://tests/level01_routes.gd
```

All exit with code 0 on success.

Regenerate a graybox level after editing its layout (graybox phase only):

```bash
cd tools/levelgen && python3 level1.py ../../scenes/levels/level_01_rooftops.tscn
```
