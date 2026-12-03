# HALCYON

An original 2D cinematic parkour action-adventure for Android, built for the **Mavuly Hackathon 2026** (submission deadline: Sunday 6 December 2026, 11:59 PM WAT).

Halcyon, Unity Festival night. The city's autonomous defense network, SENTINEL, turns its drones on the crowd, the central spire is bombed, and every screen switches to **BLACKOUT PROTOCOL**: districts sealed, anyone without clearance treated as hostile. The official story calls it an attack.

In Server Hall 7, engineer **Iris Vale**, badly hurt, has pulled the files on **PROJECT BLACKGLASS** onto a device. She needs someone to carry it out of a sealed city, so she sends an SOS across every courier channel in Halcyon. Every courier hears it. Only one answers: **Kael**, a young rooftop courier. She presses the device into his hand: *"It wasn't an attack. They planned it. The proof is all on there. And the key."* Then SENTINEL finds the room: *"Don't let them scan you. Run!"*

The game is his run across ten districts of a sealed city, from the rooftops where it starts to the core of SENTINEL itself. He has no weapons and no armour, only speed, the routes over the city he knows better than anyone, and whatever he can drive. The proof has to reach a transmitter, and the key has to go into the one machine that can stop SENTINEL.

But one question never gets asked: in a city under blackout, with every channel locked down, **how did one injured engineer reach every courier in Halcyon?**

**Download:** the latest APK is on the [Releases page](https://github.com/cipher-d-dev/blackglass/releases/latest) (Android 7.0+, sideload).

## Screenshots

| | |
|---|---|
| ![Halcyon on Unity Festival night](docs/screenshots/01_festival.jpg) | ![The central spire is bombed](docs/screenshots/02_blast.jpg) |
| *Opening film: Halcyon, Unity Festival night* | *The spire is bombed* |
| ![Iris hands Kael the device](docs/screenshots/03_handoff.jpg) | ![District 01, the rooftops](docs/screenshots/04_rooftops.jpg) |
| *"It wasn't an attack. They planned it."* | *District 01: tips on the blimp, skill cards at the marks* |
| ![SENTINEL drones lock on](docs/screenshots/05_sentinels.jpg) | ![Parachute drop into District 03](docs/screenshots/06_parachute.jpg) |
| *SENTINEL drones: stun them with a pulse or stay out of the beam* | *District 03 opens with a parachute drop* |
| ![The hunter chase in the Skyway](docs/screenshots/07_skyway.jpg) | ![Scanned: game over](docs/screenshots/08_scanned.jpg) |
| *District 06: the hunter chase on the lower ring* | *Lose all three bars and SENTINEL has you* |

![District select](docs/screenshots/09_levels.jpg)

## How it plays

Kael runs on his own (Simple mode); you time the moves. Swipe up to jump, vault and wall-run; swipe down to slide, dive and grind; tap to pulse and stun a drone. Skill marks show a glass card with the move before you reach it. Some districts throw in a glider or a parachute.

Three health bars. A SENTINEL hit costs one, a new checkpoint gives one back. Falling sends you back to the last checkpoint but doesn't heal you. Lose all three and you've been **scanned**: the run is over and the district restarts from the beginning.

Ten districts in three acts: the Rooftops, the Transit Yards, the Central Spire, the Harbor, the Foundry, the Skyway, the Towers, the Expressway, the Uplink and the Core. On the way: SENTINEL drones, a hunter that chases you, mechatrons that shake the roofs, a car across the expressway, a crane ride up the Uplink, and a boss at the Core. Each district is ranked on time, and finishing one opens the next.

The first time you play the Rooftops it's a training run: time slows down at each new move, the screen shows the gesture, and the game waits until you do it. Once every move is ticked off, you're on your own.

Data shards are money. Spend **DATA** in the **STORE** on new skills (Bar Swing, Rail Grind, Wall Flip are locked at first; try one in its zone and it buys itself), gear (Kinetic Boots for a double jump, a Jet Pack, Pulse Gauntlet, Shard Magnet, Reinforced Jacket) and rim-light styles for Kael. Required moves always unlock, even when you're broke.

- **Design:** [GAME_DESIGN.md](GAME_DESIGN.md)
- **Plan & progress:** [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md)
- **Third-party assets:** [ASSET_CREDITS.md](ASSET_CREDITS.md)
- **Hackathon submission:** [HACKATHON.md](HACKATHON.md)
- **Privacy:** [PRIVACY.md](PRIVACY.md)

## Tech

| | |
|---|---|
| Engine | Godot **4.7.2 stable** (must match exactly, because export templates are version-locked) |
| Language | GDScript, statically typed |
| Renderer | Compatibility (OpenGL ES 3) |
| Target | Android APK, landscape, offline, single-player |
| Base resolution | 1280×720, `canvas_items` stretch, `expand` aspect (wider phones see more of the level) |
| Package id | `com.cipherd.halcyon` |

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

On a phone the game is played with touch: in **Simple** mode Kael runs on his own and you swipe up to jump and down to slide; the classic modes let you steer yourself, with swipes or on-screen buttons. Mouse clicks emulate touch so both can be tested on desktop.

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

The Mavuly tracker reads its App Key from `secrets/mavuly.cfg` (ignored by Git, packed into the APK at export):

```
[mavuly]
app_key="pk_live_..."
```

Without it the game runs normally and simply doesn't track.
