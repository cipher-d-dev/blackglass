# BLACKGLASS — Opening film: Gemini image prompt pack

The opening is built in the game engine from still illustrations: depth layers, camera moves, real-time rain, smoke, light, drones and glass. You generate the stills with **Gemini** (free); Claude cuts them into layers and animates them.

## How to use Gemini for this

1. In the Gemini app, ask it to create an image and paste a prompt from below. Add the **style block** to the end of *every* prompt.
2. **Make `CH1` (the Castro reference sheet) first.** For every later prompt that shows Castro, **attach the CH1 image** and start with: *"Using the attached character as reference, keep his face, outfit and scarf identical."* Do the same with `CH5` for Iris if she appears twice.
3. Ask for **16:9 widescreen landscape** for backgrounds. Character cut-outs can be any shape.
4. Regenerate until it's right. Things to reject:
   - any text or logos in the image
   - extra fingers or a warped face
   - the wrong scarf colour
   - a busy background on a cut-out
5. Download the **full-resolution** image and name it exactly as listed (e.g. `BG1_festival.png`). Upload them all in the chat with Claude.
6. Check Gemini's terms allow public use of generated images (they generally do).

### Style block (paste at the end of every prompt)

> Cinematic 2D digital illustration, graphic-novel style, painterly but clean, strong readable silhouettes. Night. Deep navy and near-black shadows, cyan technology light used sparingly, warm red-orange fire and alarm light. Atmospheric haze, light rain, strong rim lighting. Futuristic city, not cyberpunk neon overload. No text, no letters, no logos, no watermark, no UI.

### Cut-out rule (add to every `CH` and `DR` prompt)

> Full body, the whole figure visible, isolated on a plain flat solid bright green (#00FF00) background, no ground shadow, no other objects.

---

## Characters (make these first)

**CH1_castro_sheet.png**: the reference sheet
> Character reference sheet of Castro, a 19-year-old rooftop courier, slim and athletic, a young Black man with short dark hair. Dark charcoal hooded jacket (hood down), a long pale off-white scarf, a dark cross-body courier sling bag, dark slim cargo trousers, worn dark running shoes. Three views side by side: front, side, back. Neutral standing pose. Plain light grey background.

*(Castro's look is a default proposal. Change any detail you like **before** generating; everything later is matched to this sheet.)*

**CH2_castro_watch.png** (attach CH1)
> Castro standing at the edge of a rooftop seen from the side, facing right, scarf moving in the wind, looking out at fireworks, relaxed. Strong warm rim light from the right.

**CH3_castro_run.png** (attach CH1)
> Castro sprinting, side view facing right, mid-stride, leaning forward, scarf streaming behind him, determined.

**CH4_castro_kneel.png** (attach CH1)
> Castro kneeling on one knee, side view facing right, leaning forward with one hand reaching out to help someone, worried expression.

**CH5_iris.png**
> Engineer Iris Vale, a woman in her forties, short dark hair, a long dark grey technical coat with a small glowing cyan ID badge, dust-covered and hurt but determined. She sits slumped against a wall, side view facing left, holding out a small slim black-glass device glowing with a single cyan line.

**CH6_castro_leap.png** (attach CH1)
> Castro mid-leap, side view facing right, body stretched forward, arms up in front of his face as if about to crash through glass, scarf whipping behind, a slim black device glowing cyan on his left forearm. Dynamic action pose.

**DR1_drone.png**
> A SENTINEL security drone: angular matte-black hovering drone, compact hull with two rotor pods, a single large glowing red eye at the front, a faint red searchlight cone. Side view.

---

## Backgrounds (16:9, no people in the foreground unless stated)

**BG1_festival.png**
> Wide aerial view of a futuristic glass-tower city at night during a celebration, the Unity Festival: fireworks in gold and teal over the skyline, lanterns and string lights over a huge plaza full of tiny cheering crowds, several sleek black drones with calm cyan lights hovering above the crowd. Hopeful, warm, beautiful.

**BG2_scan.png**
> Street-level view in a festival crowd at night, a black security drone with a cyan eye hovers above people, projecting thin cyan scanning lines and square face-tracking frames onto faces in the crowd. Uneasy surveillance mood.

**BG3_blast.png**
> The same futuristic city at night: a huge explosion bursts from the middle of the tallest glass tower, fireball and smoke, shattered glass raining down in slow motion over the festival plaza, fireworks still in the sky. Dramatic, shocking.

**BG4_lockdown.png**
> A city street at night in chaos: crowds fleeing, smoke, black drones with glowing red eyes sweeping red searchlights over people, giant street screens glowing solid red, fire glow on the skyline. Oppressive, frightening.

**BG5_rooftop_fire.png**
> An empty rooftop at night high above the city, air vents and antennas, the central district burning in the distance with a tall smoke column, red-orange glow, light rain. No people.

**BG6_server_room.png**
> Interior of a high-floor glass-walled server room at night: floor-to-ceiling windows showing the burning city outside, toppled server racks, sparks, scattered papers, cool cyan screen light inside versus warm fire light outside. No people.

**BG7_server_room_alarm.png**
> The same glass-walled server room at night, now flooded by a harsh red searchlight beam shining in through the windows from a drone outside, red light across the floor, tense. No people.

---

## How the shots use them (for reference)

| Film shot | Images | On-screen text (added in-engine) |
|---|---|---|
| 1 City celebration | BG1 | **HALCYON** |
| 2 Being watched | BG2 | *Every street watched by SENTINEL* |
| 3 The blast | BG3 (+ in-engine flash, shake, glass) | — |
| 4 Lockdown | BG4 + DR1 | *BLACKOUT PROTOCOL* |
| 5 Castro | BG5 + CH2 → CH3 | **CASTRO** |
| 6 Handover | BG6 + CH4 + CH5 | *"It wasn't an attack. They planned it."* |
| 7 Found | BG7 + DR1 | *"Evidence, and the key. Don't let them scan you. Run."* |
| 8 The jump | BG7 + CH6 → in-game glass shatter | (gameplay begins) |
