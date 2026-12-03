# HALCYON at the Mavuly Hackathon 2026

What the team needs to know to submit HALCYON on time. The rules below come from the organisers' messages in the participants' WhatsApp group (up to 2 Dec 2026) and the onboarding call. If anything here disagrees with https://mavuly.com/hackathon/submit or a newer organiser message, the organisers win: update this file.

## Key facts

| | |
|---|---|
| **Deadline** | **Sunday 6 December 2026, 11:59 PM WAT.** Aim for Sunday afternoon, not the last hour. |
| **Where to submit** | https://mavuly.com/hackathon/submit (always through this page, never by opening storage.mavuly.com directly) |
| **Who submits** | One person for the whole team. One project, one submission. Two submissions of the same project is against the rules. |
| **What counts** | A mobile game or mobile app. Hosted web links are accepted too. |
| **Judged on** | Creativity, originality, functionality, overall quality **and** real users (number and engagement). |

## What to submit

| Item | Required? | Status | Notes |
|---|---|---|---|
| Team name | Yes | ☐ | |
| Project name | Yes | ☐ | **HALCYON** (the repo is still called `blackglass`) |
| Project description | Yes | ☐ | Draft from the README intro |
| **Demo video** | **Yes, mandatory** | ☐ | See below |
| GitHub repository URL | Yes | ✅ | https://github.com/cipher-d-dev/blackglass (public) |
| APK **or** a playable link | One of the two | ✅ APK | [v0.19.1 release](https://github.com/cipher-d-dev/blackglass/releases/tag/Halcyon), `halcyon-0.19.1-debug.apk`, 67 MB. Replace with the final build before submitting. |
| Pitch deck (PDF / DOCX) | Optional | ☐ | "Demo video and/or pitch deck": the video alone is enough |

### Demo video

- **Length:** no minimum, **5 minutes maximum** (3–5 suggested). Our plan: 2–3 minutes.
- **Format:** MP4, 720p or 1080p, ideally **30–50 MB**. Compress anything bigger (HandBrake, CapCut).
- **Uploading:** direct uploads have been getting stuck on mobile data. If it fails, upload to **YouTube, Google Drive or Loom** and paste the link. Drive files must be shared as **"Anyone with the link can view"**.
- **Content:** record on a real phone where possible. Show the opening film briefly (it has a skip button), the training run, two or three districts, the store and the boss.

### File limits

Direct uploads to Mavuly storage: up to **300 MB per file** (APK, ZIP, MP4/MOV/WebM, PDF/DOC/DOCX). Our APK is 67 MB, well under.

## Getting players

User numbers are part of the score, but they are not the only factor. Only **genuine** players count.

| Platform | How players get it | HALCYON today |
|---|---|---|
| Android | APK download through our **Mavuly Launch/Download link** (from the hackathon dashboard), or GitHub Releases | ✅ Works (Android 7.0+, sideload) |
| Web (any phone or PC) | A live hosted HTML5 / WebGL link | ☐ Not built. Godot can export to the web; see *Open questions* |
| iPhone | **TestFlight or App Store link only** | ❌ Needs a Mac build and a paid Apple Developer account ($99/yr). An APK cannot be installed on an iPhone. |
| Play Store | Not required | Not planned |

Share the **Mavuly Launch link** rather than the raw GitHub link where possible: Mavuly counts downloads through it.

## User tracking (the Mavuly tracker)

Mavuly tracks users two ways: downloads through our Launch link, and the in-app tracker. HALCYON uses the official in-app tracker ("Option 2"), in `scripts/systems/mavuly_tracker.gd`:

- On launch it opens a session; every 30 s while the app is in the foreground it sends a heartbeat.
- It runs **only in the real Android app**: never in the editor, on desktop, in tests or bot runs.
- The App Key lives in `secrets/mavuly.cfg`, which is git-ignored. **Never commit it.** Whoever builds the final APK needs that file locally (see README, *Never commit*).
- What it sends is listed in [PRIVACY.md](PRIVACY.md).

**Anti-cheat:** Mavuly checks engagement time, device fingerprints and network activity. Opening and closing the app, or running scripts and bots, does not count and gets flagged to the judges. **Never** run bots or automated recordings on a build that has the App Key in it.

## Countdown

| When | To do |
|---|---|
| **Thu 3 Dec** | ☐ Install v0.19.1 on at least one real Android phone and play Level 1 end to end ([Device testing](#device-testing)) |
| **Fri 4 Dec** | ☐ Fix what the phone test finds · ☐ Get the Mavuly Launch link from the dashboard · ☐ Start sharing the game for players |
| **Sat 5 Dec** | ☐ Test on 2–3 more phones (one budget phone) · ☐ Record the demo video · ☐ Write the project description |
| **Sun 6 Dec** | ☐ Final build with the App Key, signed, uploaded as a GitHub release · ☐ Check the tracker shows sessions on the dashboard · ☐ **Submit by the afternoon** · ☐ Check the submission went through |

## Device testing

Every claim of "works on phones" needs a row here. Use the verification levels from [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md).

| Date | Tester | Phone (model, Android version) | Build | Result | Problems found |
|---|---|---|---|---|---|
| | | | | | |

## Open questions for the organisers

Ask these in the group before Saturday:

1. **Is the SDK tracker required, or is the Launch link enough?** A participant asked on 2 Dec; no answer yet. We have the tracker either way.
2. **Can the in-app tracker run in a web build?** The API would have to accept browser requests (CORS), and the App Key would be readable in the public web files. Only matters if we ship a web link.
3. **Does a web link count toward users alongside the APK**, or must we pick one link for the submission?

## Before submitting: final checks

- [ ] Final APK installs on a clean phone (uninstall the old one first) and the game is completable
- [ ] App name, icon and version number are right
- [ ] Tracker sessions appear on the Mavuly dashboard (from a real person playing, not a bot)
- [ ] No keystore, App Key or password in the repo (`git log -p` the last commits)
- [ ] README download link points at the final release
- [ ] Demo video link opens in a private/incognito window
- [ ] Submitted once, by one person, and the confirmation saved
