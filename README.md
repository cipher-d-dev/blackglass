# BLACKGLASS

An original 2D cinematic parkour action-adventure for Android, built for the **Mavuly Hackathon 2026** (submission deadline: Sunday 6 December 2026, 11:59 PM WAT).

During the city's Unity Festival, the autonomous defense network SENTINEL turns on civilians and BLACKOUT PROTOCOL seals the districts. A young rooftop courier is handed evidence of PROJECT BLACKGLASS by a dying engineer, and has to get it out of the city using the one thing he knows better than anyone: the rooftops.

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

Touch controls arrive in Phase 6. Mouse clicks emulate touch so they can be tested on desktop.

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

## Never commit

Keystores, signing passwords, the Mavuly SDK key, or build output. `.gitignore` covers the usual paths. Put local secrets in `secrets/` (ignored).
