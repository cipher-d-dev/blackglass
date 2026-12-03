# Privacy

HALCYON is a single-player game. It has no accounts, no ads, no in-app purchases and no analytics of its own. It asks for no permissions except Internet access, which the hackathon tracker below uses.

## What leaves your phone

The Android app reports that it is being played to the **Mavuly Hackathon 2026** organisers, who count genuine players as part of judging. This is Mavuly's official in-app tracker (`scripts/systems/mavuly_tracker.gd`).

| When | Sent to | What is sent |
|---|---|---|
| When the game starts | `api.mavuly.com` | The game's App Key (identifies HALCYON, not you) and a random device ID |
| Every 30 seconds while the game is open and in front | `api.mavuly.com` | The session ID Mavuly returned at the start |

That is all. Nothing is sent while the game is in the background, and if the connection fails, the game carries on and simply stops reporting.

**The random device ID** is made up by the game the first time it runs (`halcyon-` followed by random characters). It is not your phone's serial number, advertising ID, IMEI or any other hardware ID, and it isn't linked to your name, contacts, location or anything else on your phone. Uninstalling the game deletes it.

Mavuly receives your network connection's IP address as part of any internet request, and uses its own checks (such as engagement time and device fingerprints) to spot fake players. How Mavuly handles that data is covered by Mavuly's own terms at https://mavuly.com.

## What stays on your phone

The game saves these files in its private app storage. They never leave the device:

| File | Holds |
|---|---|
| `settings.cfg` | Your settings (controls, camera, sound, graphics) and whether you've finished the training run |
| `progress.cfg` | Districts finished and their ranks; DATA, skills, gear and styles from the store |
| `best_times.cfg` | Your best times |
| `mavuly.cfg` | The random device ID above |

Uninstalling the game, or clearing its data in Android settings, deletes all of them.

## Builds without tracking

Builds made from this repository without the private App Key file, and every desktop or editor run, send nothing at all.

## Questions

Open an issue at https://github.com/cipher-d-dev/blackglass/issues.
