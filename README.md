# HALCYON

![HALCYON: Escape the District](docs/screenshots/00_key.jpg)

**A story platformer for Android that you play with one thumb.**
Made by Team Cipher for the Mavuly Hackathon 2026.

### [Download the APK](https://github.com/cipher-d-dev/blackglass/releases/latest) · [Watch the demo video](https://storage.mavuly.com/mavuly-hackathon-videos/hackathon-demos/b1cd8d24-9521-435b-bfa1-81a51bd7ace8/d6a6618f-3649-4e23-9b28-45c4309e2294.mp4) · [Pitch deck (PDF)](docs/HALCYON_Pitch_Deck.pdf)

Android 7.0 or newer · 68 MB · free · no ads · no sign-up · plays offline

---

## What it is

On the night of the Unity Festival, the city's security drones turn on the crowd. Kael, a rooftop courier, ends up holding proof that the attack was planned. The city is locked down, the drones are everywhere, and the only way to get the proof out is to run.

The running is automatic. You swipe up to jump, swipe down to slide, and tap to stun a drone. That's all the controls there are, and they carry you through 12 districts: rooftops, rail yards, a flooded undercity, an expressway by car, construction cranes, glider flights, a motorbike run, a boss fight against the man behind the attack, and a chase across the roofs of a moving train.

I made it because most action games on phones are either endless runners with an ad after every run, or console ports with an on-screen joystick your thumb keeps covering. I wanted real levels, a story with an ending, and something that runs on the mid-range phones most people I know actually use.

| ![Swipe prompts on a phone](docs/screenshots/10_phone.jpg) | ![Gliding between towers](docs/screenshots/11_glide.jpg) |
|---|---|
| *Level 1 slows time and teaches each move* | *Glider flights between towers* |
| ![The expressway by car](docs/screenshots/12_expressway.jpg) | ![Riding a crane](docs/screenshots/13_crane.jpg) |
| *District 08: the expressway, by car* | *Hanging off the cranes* |
| ![Director Hale's command unit](docs/screenshots/15_boss.jpg) | ![The Maglev Line](docs/screenshots/16_maglev.jpg) |
| *District 10: kicking Director Hale's command unit* | *District 12: chasing Hale across a moving train* |

## What's in the game

- **12 districts**, each with something new: a move, an enemy, or a vehicle.
- **A full story** told with silhouette cutscenes, from the opening attack to an ending I won't spoil here.
- **A tutorial that doesn't feel like one.** The first time you play, time slows before each new move and waits for you to get it right.
- **A store.** Shards you collect become DATA, which buys skills, gear (jet pack, kinetic boots, pulse gauntlet) and outfits. No real money anywhere. Moves the route needs unlock for free, so you can never get stuck.
- **Easy, Medium and Hard**, plus on-screen buttons if you don't like swiping.
- **Ranks and best times** for every district, and a share card you can send on WhatsApp.

## How player tracking works

Players are counted with Mavuly's official in-app SDK.

- When the game opens on an Android phone, it starts a session with a random ID generated on that phone, then sends a heartbeat every 30 seconds while the game is on screen. Nothing is sent in the background.
- Only the real Android app sends anything. The Godot editor, desktop builds, my automated tests and the bots I use to record gameplay never call Mavuly, so none of them count as players. See `should_run()` in [`scripts/systems/mavuly_tracker.gd`](scripts/systems/mavuly_tracker.gd).
- The SDK key isn't in this repo. It lives in a git-ignored file and is packed into the APK when I export.
- No names, emails or accounts are collected. The full details are in [PRIVACY.md](PRIVACY.md).

## Why you'll play it again

Getting to the end of a district is the easy part.

- **Every district gives you a rank: S, A, B or C.** It's based on your time, and if you skip more than half the shards you drop a rank. So an S means going fast *and* taking the harder routes where the shards are.
- **Your best time is saved for every district**, and the timer is on screen the whole run, so there's always a time to beat. When you set a new record, the share card says so.
- **Shards only pay DATA the first time you pick them up.** The ones you missed are still out there, usually on the riskier route, and you need them to afford the jet pack, the kinetic boots and everything else in the store.
- **Hard mode is a different game.** You start with two lives instead of three, falling costs a life, checkpoints don't heal you, lasers are faster and the drones react quicker.
- **The story makes you want to go back.** Once you've seen the ending, the earlier levels look different.

## How I built it

| | |
|---|---|
| Engine | Godot **4.7.2 stable**, GDScript (statically typed), Compatibility renderer |
| Levels | A Python generator in `tools/levelgen/` builds all 12 districts from short config files |
| Characters | Mixamo motion capture for Kael, Iris and Director Hale, baked into the game |
| Audio | Every sound effect and all the music is synthesized in code (`tools/audiogen/`), no downloaded samples |
| Testing | Around 100 automated tests, plus bots that play every district from start to finish |
| Target | Android, landscape, offline, single-player. Package `com.cipherd.halcyon` |
| Resolution | 1280×720 base, `canvas_items` stretch, `expand` aspect (wider phones see more of the level) |

More detail:

- **Design:** [GAME_DESIGN.md](GAME_DESIGN.md)
- **Plan & progress:** [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md)
- **Third-party assets:** [ASSET_CREDITS.md](ASSET_CREDITS.md)

## The story so far (no spoilers)

In Server Hall 7, engineer **Iris Vale**, badly hurt, has pulled the files on **PROJECT BLACKGLASS** onto a device. She sends an SOS across every courier channel in Halcyon. Only one courier answers: **Kael**. She presses the device into his hand: *"It wasn't an attack. They planned it. The proof is all on there. And the key."* Then SENTINEL finds the room: *"Don't let them scan you. Run!"*

He has no weapons and no armour, only speed and the routes over the city he knows better than anyone.

But one question never gets asked: in a city under blackout, with every channel locked down, **how did one injured engineer reach every courier in Halcyon?**

## How it plays

Three health bars. A SENTINEL hit costs one, a new checkpoint gives one back. Falling sends you back to the last checkpoint but doesn't heal you. Lose all three and you've been **scanned**: the run is over and the district restarts.

Twelve districts in four acts: the Rooftops, the Transit Yards, the Central Spire, the Harbor, the Foundry, the Skyway, the Towers, the Expressway, the Uplink, the Core, the Undercity and the Maglev Line. Each district is ranked on time, and finishing one opens the next.

| | |
|---|---|
| ![Halcyon on Unity Festival night](docs/screenshots/01_festival.jpg) | ![The central spire is bombed](docs/screenshots/02_blast.jpg) |
| *Opening film: Unity Festival night* | *The spire is bombed* |
| ![Iris hands Kael the device](docs/screenshots/03_handoff.jpg) | ![SENTINEL drones lock on](docs/screenshots/05_sentinels.jpg) |
| *"It wasn't an attack. They planned it."* | *SENTINEL drones: stun them or stay out of the beam* |
| ![The in-game store](docs/screenshots/17_store.jpg) | ![District select](docs/screenshots/09_levels.jpg) |
| *The store* | *District select* |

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

The **Android** preset uses Godot's prebuilt template, so Android Studio isn't needed. There's also an **Android (Play Store)** preset that builds a signed App Bundle (`.aab`) through Gradle for Google Play. It needs the Android build template installed (**Project → Install Android Build Template**), and the upload key is passed in through the `GODOT_ANDROID_KEYSTORE_RELEASE_*` environment variables, never committed.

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
