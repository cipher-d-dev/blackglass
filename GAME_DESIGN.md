# BLACKGLASS — Game Design

Status markers used below:

- **[AGREED]**: decided by the project owner.
- **[PROPOSED]**: lead engineer's recommendation, in use unless the owner overrides it.
- **[OPEN]**: not decided; do not build content that depends on it.

## 1. Pillars

1. **Movement is the game.** Parkour is how you get through the level, how you escape threats, and what makes the game fun to replay. Everything else supports it.
2. **Readable under pressure.** The player, hazards and enemies stay legible at speed and on a small phone screen.
3. **Story through motion.** Story beats flow into and out of play with minimal hard cuts.
4. **Small and polished.** One complete, replayable level beats several unfinished ones.

## 2. Premise [AGREED]

A futuristic city's public security is run by the autonomous defense network **SENTINEL**. During the annual **Unity Festival**, a coordinated attack hits the central district and security units turn on civilians. The authorities blame an extremist infiltration and activate **BLACKOUT PROTOCOL**: districts sealed, transit suspended, checkpoints up, and anyone without clearance treated as hostile.

In truth, an internal faction in the security directorate staged the attack to justify activating **PROJECT BLACKGLASS**, which lets SENTINEL identify, track and eliminate "threats" without human authorization.

**Protagonist:** a young underground courier and rooftop runner. He is not a soldier or a superhero; his edge is knowing the rooftops, shortcuts, service passages and infrastructure. A critically injured engineer hands him a device holding evidence of PROJECT BLACKGLASS, its control architecture, and an authentication key for an emergency failsafe. He has to escape the lockdown and reach somewhere that can transmit the failsafe.

### First-build story scope [AGREED]

Only: the attack → the engineer's handover → the protagonist becomes a target → the escape.

### Open story decisions [OPEN]

Do not invent canon for these without the owner:

- The protagonist's personal motivation and connection to the events.
- Relationship between the independent radio station and the Central Relay Spire.
- How the failsafe works and what it does.
- Identity, motivation and structure of the faction behind the attack.
- The major twist.
- Names: protagonist, engineer, city, district.

## 3. Movement

### Ability list (build order) [AGREED]

1. Run with acceleration/deceleration
2. Variable-height jump
3. Air control
4. Coyote time + jump buffering
5. Slide / roll
6. Wall-run
7. Wall-jump
8. Vault, and ledge grab if feasible

### Control philosophy: contextual parkour [AGREED, owner left it to engineering]

Phones can't fit a button per move, so complex moves are **contextual**: they trigger when the player runs or jumps into the right geometry, instead of needing their own button.

| Move | How it triggers |
|---|---|
| Run | Hold left/right |
| Jump | Jump button; hold longer for a higher jump |
| Slide | Slide button while running; keeps momentum; jumping out of a slide carries speed |
| Roll | Automatic on a hard landing while holding a direction (cancels landing lag) |
| Wall-run | Jump into a marked wall-run surface while moving fast |
| Wall-jump | Jump during a wall-run or while sliding down a wall |
| Vault | Run into a waist-high obstacle; no button needed |
| Ledge grab | Automatic when airborne near a ledge edge; jump or up to climb |
| Pulse | Pulse button |

So the touch layout only needs **left, right, jump, slide, pulse** (plus pause). Keyboard and gamepad use the same actions.

### Feel targets [PROPOSED]

- Reach top speed in about 0.15 s, stop in about 0.1 s on the ground; looser control in the air.
- Coyote time about 0.1 s, jump buffer about 0.12 s.
- Momentum is kept through slide → jump, wall-run → wall-jump, and vault.
- All tuning values live in a movement `Resource` so they can be changed without editing code.

## 4. Combat [AGREED]

One ability for the first release: a short-range **pulse / EMP** that stuns and knocks back Sentinel units, with a cooldown. It's meant to clear a path, not to farm kills. Future equipment (kinetic boots, pulse gauntlet, grapple, energy blade, pulse pistol) is out of scope.

**First enemy [PROPOSED]:** an autonomous security drone that patrols, locks on with a visible telegraph (red beam), and fires or charges. The pulse stuns it; good movement avoids it.

## 5. Level 1 — rooftop escape [AGREED scope, PROPOSED details]

The opening cinematic flows directly into control. The route runs across festival-district rooftops under lockdown:

1. **Teach:** run, jump and slide with no threat.
2. **Build:** wall-runs, vertical climbs, the first checkpoint.
3. **Encounter:** the first drone; teaches the pulse plus movement together.
4. **Chase:** Sentinel pursuit through existing geometry (no separate game mode).
5. **Destination:** a story hook / ending sequence.

Environmental storytelling: festival banners, sealed transit, checkpoint lights, broadcasts.

### Replay features [AGREED]

- Run timer and best time (saved locally).
- Hidden **data shards** on harder optional routes.
- End-of-run rank based on time and shards.

## 6. Art direction [AGREED: "must look good, not slop"; style PROPOSED]

- **Silhouette-forward.** Dark, strongly shaped foreground (player and architecture) against layered, atmospheric, lit backgrounds. This is our own look, not a copy of any reference game.
- **Palette:** near-black blues for structure; **cyan/blue** for technology lighting, used sparingly; **red/orange** only for security warnings and danger. Danger stays red, so anything red means a threat.
- **Character:** a 2D cutout rig (jointed parts on `Skeleton2D` / `Bone2D` or `Node2D` hierarchies) with **code-driven procedural animation** layered on authored key poses. This gives many fluid parkour poses quickly. Secondary motion (scarf, jacket) sells speed.
- **Depth:** 3–5 parallax layers, fog gradients, distant city lights.
- **Effects:** purposeful only: speed lines, landing dust, pulse shockwave, hit sparks, small screen shake.
- Temporary art is always labelled TEMPORARY in its scene or script.

## 7. Audio [PROPOSED]

Footsteps (surface-aware if time allows), jump/land/slide/wall-run, pulse charge and discharge, drone hum, alarms, a city ambience bed, and one adaptive music track (calm and chase intensities). Sources must be original or properly licensed and listed in `ASSET_CREDITS.md`.

## 8. Platform and distribution [AGREED]

- Android APK, landscape, offline. Distributed through the Mavuly Launch/Download link; testers install it directly.
- A web export is **not** planned (owner decision); it can be revisited if wanted.
- Mavuly telemetry: integrate only from official documentation, with no fabricated or automated engagement. The SDK key is never committed.
