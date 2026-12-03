# BLACKGLASS

An original 2D cinematic parkour action-adventure for Android, built for the **Mavuly Hackathon 2026** (submission deadline: Sunday 6 December 2026, 11:59 PM WAT).

Halcyon, Unity Festival night. The city's autonomous defense network, SENTINEL, turns its drones on the crowd, the central spire is bombed, and every screen switches to **BLACKOUT PROTOCOL**: districts sealed, anyone without clearance treated as hostile. The official story calls it an attack.

In Server Hall 7, engineer **Iris Vale**, badly hurt, has pulled the files on **PROJECT BLACKGLASS** onto a device and sent out a distress ping. **Castro**, a young rooftop courier, answers it. She presses the device into his hand: *"It wasn't an attack. They planned it."* It holds the evidence and an authentication key. Then SENTINEL finds the room: *"Don't let them scan you. Run."*

The game is his escape across six sealed districts: the Rooftops, the Transit Yards, the Central Spire, the Harbor, the Foundry and the Skyway. He has no weapons and no armour, only speed and the routes over the city he knows better than anyone. Who planned the attack and what the key unlocks are left open for later chapters.

- **Design:** [GAME_DESIGN.md](GAME_DESIGN.md)
- **Plan & progress:** [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md)
- **Third-party assets:** [ASSET_CREDITS.md](ASSET_CREDITS.md)

## Tech

| | |
|---|---|
| Engine | Godot **4.7.2 stable** (must match exactly, because export templates are version-locked) |
| Language | GDScript, statically typed |
| Renderer | Compatibility (OpenGL ES 3) |
| Target | Android APK, landscape, offline, single-player |
| Base resolution | 1280×720, `canvas_items` stretch, `expand` aspect (wider phones see more of the level) |
| Package id | `com.cipherd.blackglass` |

## Running the project

1. Install **Godot 4.7.2 stable** (standard build, not .NET).
2. Clone this repo and open `project.godot` from the Godot Project Manager (Import → select the folder).
3. Press **F5** to run.

The first open takes a minute while Godot imports assets into `.godot/`. That folder is a local cache and is not committed.

### Keyboard controls (development)

| Action | Keys | Gamepad |
|---|---|---|
| Move | A / D or ← / → | D-pad / left stick |
| Drop from a ledge | S / ↓ | D-pad down |
| Jump (also climbs ledges) | W, ↑, Space or K | A |
| Slide (while running) | S / ↓, Shift or L | B |
| Pulse | J or F | X |
| Pause | Esc or P | Start |
| Debug overlay | F3 | — |

On a phone the game is played with touch: in **Simple** mode Castro runs on his own and you swipe up to jump and down to slide; the classic modes let you steer yourself, with swipes or on-screen buttons. Mouse clicks emulate touch so both can be tested on desktop.

## Building the Android APK

One-time setup in Godot:

1. **Editor → Manage Export Templates → Download and Install** (for 4.7.2).
2. **Editor → Editor Settings → Export → Android**:
   - *Java SDK Path:* your JDK 17 folder.
   - *Android SDK Path:* your Android SDK folder (needs `platform-tools` and `build-tools`).
   - *Debug Keystore:* leave empty and Godot generates one, or point it at your own debug keystore.

Then **Project → Export → Android → Export Project** (untick *Export With Debug* for a release build). Output goes to `build/android/`, which is git-ignored.

The preset uses Godot's prebuilt template (no Gradle build), so Android Studio is not needed.

## Repository layout

```text
assets/      art, audio, fonts, effects (source + imported files)
scenes/      .tscn scenes: main, player, enemies, levels, ui, cinematics
scripts/     .gd scripts, mirroring the scenes/ folders + combat/ and systems/
resources/   .tres data resources (movement tuning, enemy stats, level data)
```

The character animations are baked from Mixamo FBX files into `assets/characters/` by `tools/characters/build_characters.gd`. The raw FBX files are not in the repo (Mixamo's terms don't allow redistributing them); to rebuild, download the same clips from Mixamo into `assets/fbx/`.

## Never commit

Keystores, signing passwords, the Mavuly SDK key, or build output. `.gitignore` covers the usual paths. Put local secrets in `secrets/` (ignored).
