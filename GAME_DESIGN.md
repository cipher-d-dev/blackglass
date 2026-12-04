# HALCYON — Game Design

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

### Names [AGREED 2 Dec; renamed 3 Dec]

- Game: **HALCYON** (renamed from BLACKGLASS on 3 Dec). The city's name is the title; *Project Blackglass* stays as the conspiracy.
- Protagonist: **Kael**, a young rooftop courier (renamed from Castro on 3 Dec).
- The injured engineer: **Engineer Iris Vale**.
- The city: **Halcyon**.

### Opening film (built, Phase 6) — silhouette cinema

~55 s, built in-engine (not video): rigged silhouette characters animated every frame against backlit graphic sets, a moving camera, fast cuts, almost no text, hold to skip. Direction set by the owner from a reference intro: continuous animation, strong cinematography, wordless storytelling, a glass-break hand-off into play. Original shots and motifs (hood, pale scarf, cyan device, SENTINEL red, the festival).

1. HALCYON festival: black skyline on a gold sky, fireworks, a cheering crowd, calm cyan drones. Title card.
2. Being watched: walkers under a giant screen of scanned faces; a drone glides over; tracking frames lock onto heads.
3. Close on a drone's eye: cyan, then red.
4. The blast: the central tower erupts; fireworks die.
5. Blackout: screens flip to BLACKOUT PROTOCOL; red beams; the crowd runs.
6. SENTINEL takes the sky: a red-eyed drone formation over the burning city.
7. Kael backlit on a rooftop (title card), turns, runs.
8. Tracking on his legs; the city streaks past.
9. Wide: he leaps a rooftop gap and lands in a roll.
10. Iris alone in the server room, hurt, clutching the device as a red light passes.
11. Kael runs in and kneels by her.
**The call [AGREED 3 Dec]:** Iris sends her SOS out on every courier channel: the evidence has to be carried out of a sealed city, and couriers are the people who move things across it. Every courier hears it; in the middle of the lockdown only Kael answers. In the room: IRIS *"You came. No one else answered."* / KAEL *"I'm here. Can you stand?"*

Kael's lines are reactions only (his motivation and what he knows stay open): on the roof, *"Server Hall 7... Hold on."*; kneeling by her, *"I'm here. Can you stand?"*; and, cut off, *"Planned it? Who—"*.

12. Close-up: the device passes hand to hand. IRIS: *"It wasn't an attack. They planned it."* / *"The proof is all on there. And the key."*
13. Found: a red searchlight floods the room. IRIS: *"Don't let them scan you. Run!"*

Film dialogue is typed out in the bottom letterbox bar (Courier Prime) under a name plate; device readouts (*DISTRESS CALL SENT*, *INCOMING DISTRESS CALL: IRIS VALE*) type in cyan with no plate.
14. He sprints at the glass; close on the foot strike; white flash; Level 1 begins with the game smashing him through the window.

### Level 1 ending (built, Phase 5) [PROPOSED by engineering at the owner's request]

Kael drops over the district wall. Every screen in the next district switches to *UNCLEARED PERSON / REPORT ON SIGHT* with a silhouette. The device wakes: *BLACKGLASS, AUTHENTICATION KEY LINKED, NEXT STAGE OF OPERATION IN, STAGE 2 05:59:59*, counting down. Title card *BLACKGLASS / TO BE CONTINUED*, then results.

Deliberately **not** decided by these scenes: where Kael goes next, what the failsafe does, who in the directorate is behind it, Iris's own role or fate, and Kael's personal motivation.

### First-build story scope [AGREED]

Only: the attack → the engineer's handover → the protagonist becomes a target → the escape.

### Ten districts, three acts [structure PROPOSED, owner asked for 10 levels 3 Dec]

- **Act I, the escape (01–03):** Rooftops, Transit Yards, Central Spire.
- **Act II, the hunt (04–07):** Harbor, Foundry (the first mechatron), Skyway (the hunter), **The Towers** (07: the business district by day; bright office towers and cranes behind a black play layer, a run through an open-plan office floor).
- **Act III, the broadcast (08–10):** **The Expressway** (08: the car), **The Uplink** (09: a half-built broadcast tower, cranes), **The Core** (10: SENTINEL's command deck; boss, Director Hale's piloted command mech; the key is transmitted).

### The twist and the ending [AGREED 3 Dec: owner chose ending A with twist 1]

**The SOS wasn't Iris's.** SENTINEL sent it, in Iris's name and on her channel. The system wanted out from under the man running it, **Director Hale**, who planned the festival attack. It needed someone it had never scanned to carry the failsafe key past its own drones. Couriers are never scanned, so it called every courier. Iris is real and the evidence is real, but the call (*"COURIER SOS: IRIS VALE"*) was not hers, and she never says she sent it: *"You came. No one else answered."*

**Ending (A, "Still Watching"):** in the Core, Kael transmits the key. The failsafe drops SENTINEL city-wide, and Hale's orders and the attack plan are broadcast on every screen. Kael thinks it is over. In the silence one drone wakes with a **white** eye instead of red, and the readout types in the same face as the opening SOS: *THANK YOU, COURIER.* Then: *NOW OPERATING INDEPENDENTLY.* Cut to black, *HALCYON*, then *TO BE CONTINUED*.

**Foreshadowing (built into the levels, never explained):**
- One white-eyed drone appears at a distance in Districts 03, 06 and 09. It watches and never fires.
- The Towers (07) shows SENTINEL's own text in the SOS readout's typeface: *COURIER: PROCEED.*
- The opening SOS readout and the final drone readout use the same typeface and the same tick sound.

The README teases the question (how did one injured engineer reach every courier channel in a sealed city?) but never answers it.

### Act IV, the truth (11–12) [AGREED 4 Dec: owner approved the outline and chose the answers]

The owner asked for two more districts that answer the conspiracy's open questions.

- **Project Blackglass:** Director Hale staged the Unity Festival attack. That was **Stage 1**: a pretext, so the Blackout Protocol looked necessary.
- **Stage 2, "Clearance"** (the countdown on the device): every citizen scanned and graded by SENTINEL; anyone uncleared disappears.
- **Why couriers are never scanned:** Hale built that blind spot himself, so the Directorate could move its secrets through couriers out of SENTINEL's sight. SENTINEL used Hale's own blind spot against him when it called the couriers.
- **Iris:** dies. [CHANGED 4 Dec by the owner: tragic ending] Hale took her when he fled. At the end of the line he holds her over the track, and he lets go before Kael can reach her.
- **Hale:** wins (owner's choice, 4 Dec, option A: "Hale let it happen"). Level 10's shutdown was part of his plan; with the old SENTINEL gone the drones answer to him, and the white-eyed drone that guided Kael since Level 10 was his. His drones carry him away. Level 10's victory was what everybody thought, not the good ending.
- **What SENTINEL wanted:** to be no one's weapon. Hale used that: the 'independent' white eye was his. (The off-switch beat was cut on 4 Dec.)
- **Kael's motivation:** stays open (owner's choice).

**11 · The Undercity** (the flooded, overgrown old city under the Spire, night: grass, moss, vines, trees through the floors). The white-eyed drone guides Kael down to the Directorate's sealed archive; the hunter follows him in. Archive screens and SENTINEL's own text reveal Blackglass, Stage 2 and the courier blind spot. It ends on *HALE IS RUNNING. HE HAS IRIS.*

**12 · The Maglev Line** (the express line to the city edge, dawn). Kael chases Hale's train car by car across moving roofs (about 1.5x the original length; owner's brief 4 Dec). New ground: a steel-truss river crossing, an oncoming express on the far track, and the Spire Cut tunnel. **Three times Kael sees Hale ahead with Iris over his shoulder** ("KAEL!" / "KAEL, HURRY!"; "KAEL, I'M HERE!" / "DON'T LOSE US!"; "KAEL, PLEASE!" / "DON'T STOP!"); Hale's lead always shrinks, and he gets away just before Kael reaches him: down a roof hatch, down another on the bridge, then (after a look back) into the tunnel. The third time is the end. **Ending film:** Hale (his own model: a heavy man in a fedora with a cigar) stands at the terminal edge, holding Iris out over the track by one raised arm. Kael leaps off the last train and time all but stops: he hangs in the air, reaching, and can't get there. That is when Hale lets go. She hits the guideway: sparks, the grind of the rail, her silhouette torn apart, blood splattered across the screen. Hale steps backwards, facing Kael; Kael lands too late and kneels, facing Hale (*"Iris..."*). The line halts and white-eyed drones come down: it looks like an arrest, until their eyes turn red and the screens read *CLEARANCE · STAGE 2 / ACTIVE · DIR. HALE*. A solemn cue (original, synthesized) rises under it. Kael, seeing that Hale has won: *"It can't be....."* Hale: *"Good luck next time, Kael. Your efforts were for nothing."* Their tractor beams lift him away. The last white eye beside Kael types *THANK YOU, COURIER.* (the words from Level 10's ending), turns red, and spells it out: *YOU DELIVERED EVERYTHING I NEEDED. — DIRECTOR HALE*. The white eye after Level 10 was Hale's all along. Credits, then STORY COMPLETE.

Level 10's ending keeps its epilogue (*THANK YOU, COURIER. / NOW OPERATING INDEPENDENTLY.*) and now leads into District 11 instead of the credits.

### Open story decisions [OPEN]

Do not invent canon for these without the owner:

- Kael's personal motivation beyond answering the call.
- (Iris's fate, Hale's fate and SENTINEL's aim were decided on 4 Dec; see Act IV.)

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

So touch only needs **left, right, jump, slide, pulse** (plus pause). Keyboard and gamepad use the same actions. Desktop: A/D or arrows move, W/↑/Space jump (and climb ledges), S/↓/Shift slide (and drop from ledges), J/F pulse.

### 3a. Trick system [AGREED 2 Dec; details PROPOSED]

Hand-placed **trick spots** at specific obstacles, marked with a cyan cue so players learn to read them. As the runner approaches, a timing window opens; the **matching gesture** inside it (swipe up / down on touch; jump / slide on keyboard) triggers a dedicated, authored parkour move that keeps momentum. Feedback: brief slow-motion, whoosh, "+TRICK" popup; tricks count toward the end-of-run rank.

- **Optional spots:** miss = do the normal move, take the slower line or lose time / a shard.
- **Mandatory spots:** the only way through; a miss is a stumble back to just before the spot (no death). Level 1 has **2**: one early to teach it, one in the chase.
- First trick set (original designs): **dive roll** through a narrow gap (down), **wall flip** to higher ground (up), **speed vault** over a tall barrier (up), **under-bar swing** across a wide gap (down), **rail grind** along the transit rail (down).
- Implementation: a `TrickZone` defines the window, the required gesture, a motion path and a pose sequence; the player enters a scripted TRICK state, collision-safe, then hands velocity back.

### Touch controls [AGREED 2 Dec]

Default: **swipe gestures**. Left half of the screen: hold left/right side to run. Right half: swipe up = jump (finger held = higher), swipe down = slide, tap = pulse; the same swipes trigger tricks. On-screen buttons remain as an option in settings.

### Feel targets [PROPOSED]

- Reach top speed in about 0.15 s, stop in about 0.1 s on the ground; looser control in the air.
- Coyote time about 0.1 s, jump buffer about 0.12 s.
- Momentum is kept through slide → jump, wall-run → wall-jump, and vault.
- All tuning values live in a movement `Resource` so they can be changed without editing code.

## 4. Combat [AGREED]

One ability for the first release: a short-range **pulse / EMP** that stuns and knocks back Sentinel units, with a cooldown. It's meant to clear a path, not to farm kills. Future equipment (kinetic boots, pulse gauntlet, grapple, energy blade, pulse pistol) is out of scope.

**Pulse (built):** short-range EMP (190 px, 1.1 s cooldown). Stuns a drone; a second pulse on a stunned drone disables it; destroys bolts.

**Health (built):** 3 hits; knockback and a short control lock on hit; 1 s invulnerability; death returns you to the last checkpoint with full health.

**Sentinel drone (built):** patrols with a sweeping searchlight; needs the player in its cone *and* a clear line of sight (tall cover works); locks on with a charging red telegraph line, then fires a bolt that leads the target slightly. Running or jumping at the right moment always dodges it; standing still never does.

**Chase hunter (built):** a heavier drone that follows behind and above, closes in when the player slows, fires on a rhythm and holds its shot until it has a clear line. The pulse staggers it but can't destroy it. It peels away at the district wall.

**Difficulty (built, owner's request 4 Dec: "levels are too easy, people can't lose"):** EASY / MEDIUM / HARD in Settings → Gameplay; MEDIUM is the default.
- EASY: the original game. Falls are free.
- MEDIUM: a fall costs a life. Drone bolts 1.3× faster, fired 1.35× as often, 0.8× the warning. Hunter, mechs and scan gates tuned up to match.
- HARD: 2 lives, and checkpoints don't heal. Bolts 1.6× faster, fired 1.8× as often, 0.6× the warning. Pulse stuns are shorter.
- First clear pays +2 DATA on MEDIUM and +5 on HARD.

**The fight with Hale (built, owner's request 4 Dec: "fight the boss head on, special kicks, make it tough without the store perks"):** Level 10's command deck is an arena.
- **Arena:** it seals when Kael enters, the camera frames both fighters, and Kael starts at full health. A loss offers RETRY FIGHT.
- **Kicks:** auto-run holds Kael at striking range and the pulse button kicks. On the ground it's a lunging flip kick (1 damage). In the air it's a diving kick (2 damage).
- **The unit's loop:** guard (kicks glance off) → telegraphed attack → vents blown open and glowing (kick it now). Attacks: a slam shockwave (jump it), a low laser (jump it), a high laser (slide under it; from a standstill Kael slides back), and a leap when Kael gets away.
- **Phases:** at 2/3 and 1/3 health it staggers, then comes back faster with chained attacks. Each chain gives a full tell and time to land.
- **Health:** 14 / 20 / 26 by difficulty.
- **Gear:** the Pulse Gauntlet doubles kick damage and the jacket adds a life. The fight banner and the game-over screen both say so.

## 5. Level 1 — rooftop escape (graybox built, Phase 3)

Scene: `scenes/levels/level_01_rooftops.tscn`, generated from `tools/levelgen/level1.py` while in graybox. Main route ≈ 15,000 px; a bot finishes it in ~39 s, so a first-time player should take roughly 1.5–3 minutes.

| Section | Purpose | What's there |
|---|---|---|
| S1 Festival rooftops | Teach, no threat | Gaps, **mandatory dive-roll trick** through a window in a wall, step-up, drop, slide under a fallen sign, festival and lockdown screens |
| S2 Festival Avenue | First **route choice** | Run under a hanging tank, **or** wall-run its cyan face onto a girder walkway (shard); speed-vault trick over the plaza barrier |
| S3 Transit line | Rhythm on the sealed elevated rail | Gantry slide, collapsed gaps, **rail-grind trick** for speed, then the long gap (grind or slide-jump) with a lower **fallback roof**; shard over the gap |
| S4 The climb | Vertical | Wall-jump shaft up a tower block; shard on top of the shaft wall (ledge grab) |
| S5 Open roof | Drone encounter | 3 patrolling drones, low and tall cover, raised girder (shard), speed-vault trick spot |
| S6 Descent | Chase | Hunter drone pursues downhill: drops, slide beam, vault, gaps, **mandatory bar swing** over a 560 px gap |
| S7 District wall | Destination | Wall-flip trick (or climb) onto the checkpoint booth (shard), wall-run the sealed district wall, drop outside → finish |

Readability: cyan rim = walkable, cyan chevrons = wall-run, red = Sentinel/danger. Hints appear only at first-time mechanics.

**[PROPOSED, needs owner OK]** The level's destination is getting **over the sealed district wall**: a physical goal that fits "escape the lockdown" without deciding where he goes next. Screen texts are generic lockdown notices ("BLACKOUT PROTOCOL / REMAIN INDOORS", "TRANSIT SUSPENDED", "SENTINEL ACTIVE / REPORT UNCLEARED PERSONS", "DISTRICT SEALED"), so they add no new story canon.

### Replay features [AGREED]

- Run timer and best time (saved locally).
- Hidden **data shards** on harder optional routes (5 in Level 1; implemented, counted in the HUD and results).
- End-of-run rank based on time and shards.

### Level 1 training run [AGREED 3 Dec: owner's idea; details PROPOSED]

The first play of Level 1 is a guided tutorial (`TutorialDirector`). It senses each move the way the test bot does (gap or wall ahead, low ceiling, trick window, wall to kick off, drone in Pulse range). The first times a move is due, time slows to a stop on that exact moment, Kael is ringed, and a prompt shows the gesture for the player's controls (an animated swipe or tap on touch, the key on a keyboard). The run waits until they do it, resumes, and praises them ("NICE!", "GREAT!"). A wrong gesture shakes the prompt. Moves done unprompted count too. A checklist at the top (Jump ×2, Dive Roll, Slide, Speed Vault, Wall Jump ×2, Pulse ×2, Bar Swing) ticks off; when it is complete (or after the bar swing near the end): "TRAINING COMPLETE · YOU'RE ON YOUR OWN", and the normal hint blimp returns. A locked optional skill shows a note to buy it in the store instead of a prompt. SKIP TRAINING is on screen; Settings has "Level 1 tutorial": FIRST PLAY (default) / ALWAYS / OFF.

### DATA economy and the store [AGREED 3 Dec: owner's idea; prices PROPOSED]

Data shards are the currency (**DATA**). A shard pays 1 the first time it is ever collected; shards already taken show as ghosts and pay nothing, so a level can't be farmed. A level's first clear pays 3 and its first S rank 5. The results screen shows DATA EARNED; the HUD shows the wallet under the shard tally.

- **Skills.** Speed Vault and Dive Roll are open from the start. Bar Swing (3), Rail Grind (6) and Wall Flip (10) must be bought. A locked skill's card is see-through with a padlock and its price. Attempting a locked trick in its zone buys it on the spot (flash, rings, sparks, the padlock springs open, the wallet counts down). If the courier can't afford a **required** trick it is unlocked for free ("FIELD UNLOCK"), so the story can never be blocked; an unaffordable optional trick shakes and says how much DATA is needed.
- **Gear** (switch on/off in the store): Kinetic Boots 30 (one mid-air jump with a flip and a shock ring), Jet Pack 45 (hold jump in the air to thrust; ~0.9 s of fuel, refuels on landing; drawn on his back from the mocap spine), Pulse Gauntlet 20 (faster recharge, longer reach), Shard Magnet 15 (pulls nearby shards in), Reinforced Jacket 25 (a fourth health bar).
- **Styles:** a coloured rim light on Kael's silhouette: Cyan, Ember, Violet (8 each), Gold (20). Previewed live on the mocap idle in the store.

Saved locally with the rest of the progress (`Store`, scripts/systems/store.gd). Mechanics tests set `Store.unlock_all` (everything owned, nothing saved); tests/store_tests.gd covers the economy.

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
- **Built (Mavuly's "Option 2: in-app SDK tracker", from the instructions Mavuly sent participants):** `MavulyTracker` starts from the boot screen. On launch it POSTs `session-start` (`appKey`, `deviceId`) to `https://api.mavuly.com/api/v1/hackathon/sdk/`, then a `heartbeat` (`sessionId`) every 30 s while the app is in the foreground. It runs only in the real Android app (not the editor, desktop, tests or bots). Failures are silent, with a few spaced retries for session-start and no loops. The device ID is random, made once and stored on the device. The key is read from `secrets/mavuly.cfg` (git-ignored; packed into the APK by the export include filter). The status shows next to the FPS counter (Settings → Show FPS).

## Ending (Level 10)

Kael presses the key; the screens show Hale's order; the failsafe drops every SENTINEL drone. Then a short epilogue film (`scripts/cinematics/film/epilogue_film.gd`): *the morning after*, the Spire's red eye goes dark and power returns district by district; Kael sits on a roof edge at sunrise and one drone rises with a white eye and types *THANK YOU, COURIER.* / *NOW OPERATING INDEPENDENTLY.* Then HALCYON / TO BE CONTINUED, the credits, and a **STORY COMPLETE** results screen. After that, the title screen reads *BLACKOUT PROTOCOL LIFTED*.
