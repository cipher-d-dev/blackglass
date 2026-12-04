"""HALCYON sound synthesizer: every sound effect and the music, made from
scratch (noise, oscillators, FFT filters, a convolution reverb). Original and
licence-free.

Usage:  python3 tools/audiogen/synth.py            (writes assets/audio/**.ogg)
Needs:  numpy, ffmpeg (libvorbis)
"""
import os
import subprocess
import tempfile
import wave

import numpy as np

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
MUSIC_DIR = os.path.join(ROOT, "assets", "audio", "music")
rng = np.random.default_rng(2026)


# ---------------------------------------------------------------- primitives
def t_axis(dur):
    return np.arange(int(dur * SR)) / SR


def noise(dur):
    return rng.uniform(-1, 1, int(dur * SR))


def env(dur, attack=0.005, decay=None, curve=4.0):
    """Attack then exponential-ish decay over the remaining time."""
    n = int(dur * SR)
    a = max(1, int(attack * SR))
    e = np.ones(n)
    e[:a] = np.linspace(0, 1, a)
    rest = n - a
    if rest > 0:
        e[a:] = np.exp(-curve * np.linspace(0, 1, rest)) if decay is None else np.exp(-np.arange(rest) / (decay * SR))
    return e


def sweep(f0, f1, dur, shape="sine"):
    t = t_axis(dur)
    f = np.geomspace(max(f0, 1), max(f1, 1), len(t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    if shape == "square":
        return np.sign(np.sin(ph)) * 0.6
    if shape == "saw":
        return 2 * ((ph / (2 * np.pi)) % 1.0) - 1
    return np.sin(ph)


def tone(freq, dur, shape="sine", detune=0.0):
    return sweep(freq * (1 + detune), freq * (1 + detune), dur, shape)


def fft_filter(x, lo=0.0, hi=None, soft=0.15):
    """Band-pass via FFT mask with soft edges (lo/hi in Hz)."""
    n = len(x)
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1 / SR)
    m = np.ones_like(f)
    if lo > 0:
        m *= 1 / (1 + np.exp(-(f - lo) / (lo * soft + 1)))
    if hi is not None:
        m *= 1 / (1 + np.exp((f - hi) / (hi * soft + 1)))
    return np.fft.irfft(X * m, n)


def lowpass(x, hi):
    return fft_filter(x, 0, hi)


def highpass(x, lo):
    return fft_filter(x, lo, None)


def reverb(x, seconds=1.2, mix=0.25, bright=6000):
    ir = noise(seconds) * np.exp(-np.linspace(0, 6, int(seconds * SR)))
    ir = lowpass(ir, bright)
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    wet = np.fft.irfft(np.fft.rfft(x, len(x) + len(ir)) * np.fft.rfft(ir, len(x) + len(ir)))[: len(x) + len(ir)]
    out = np.zeros(len(wet))
    out[: len(x)] += x * (1 - mix)
    out += wet * mix
    return out


def pad_to(x, n):
    return np.pad(x, (0, max(0, n - len(x))))[:n]


def mix(*parts):
    n = max(len(p) for p in parts)
    return sum(pad_to(p, n) for p in parts)


def normalize(x, peak=0.89):
    m = np.max(np.abs(x)) + 1e-9
    return x / m * peak


def fade(x, fin=0.002, fout=0.02):
    x = x.copy()
    a, b = int(fin * SR), int(fout * SR)
    if a:
        x[:a] *= np.linspace(0, 1, a)
    if b:
        x[-b:] *= np.linspace(1, 0, b)
    return x


# ---------------------------------------------------------------- writing
def write_ogg(path, data, quality=4):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    data = np.clip(data, -1, 1)
    stereo = data.ndim == 2
    pcm = (data * 32767).astype(np.int16)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        wav_path = tmp.name
    with wave.open(wav_path, "wb") as w:
        w.setnchannels(2 if stereo else 1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path, "-c:a", "libvorbis", "-q:a", str(quality), path], check=True)
    os.remove(wav_path)
    print("wrote", os.path.relpath(path, ROOT), f"{len(pcm) / SR:.2f}s")


def sfx(name, x, peak=0.85):
    write_ogg(os.path.join(SFX_DIR, name + ".ogg"), fade(normalize(x, peak)))


# ---------------------------------------------------------------- effects
def footstep(seed_shift):
    global rng
    rng = np.random.default_rng(100 + seed_shift)
    d = 0.09
    click = lowpass(noise(d), 1800 + seed_shift * 300) * env(d, 0.001, 0.018)
    thump = tone(70 + seed_shift * 8, d) * env(d, 0.002, 0.03)
    return mix(click * 0.8, thump * 0.7)


def whoosh(d, lo=300, hi=2600, peak_at=0.5):
    n = noise(d)
    parts = []
    steps = 10
    seg = len(n) // steps
    for i in range(steps):
        k = i / (steps - 1)
        c = lo + (hi - lo) * np.exp(-((k - peak_at) ** 2) / 0.08)
        s = fft_filter(n[i * seg:(i + 1) * seg + 64], c * 0.6, c * 1.5)
        parts.append(s[:seg])
    w = np.concatenate(parts)
    t = np.linspace(0, 1, len(w))
    return w * np.sin(np.pi * t) ** 1.5


def make_sfx():
    for i in range(3):
        sfx(f"step_{i}", footstep(i), 0.5)
    sfx("jump", mix(whoosh(0.2, 600, 2600, 0.35) * 0.8, lowpass(noise(0.05), 900) * env(0.05, 0.001, 0.01) * 0.5), 0.6)
    sfx("land", mix(tone(55, 0.18) * env(0.18, 0.002, 0.05), lowpass(noise(0.12), 1200) * env(0.12, 0.001, 0.03) * 0.8), 0.75)
    sfx("land_hard", mix(tone(45, 0.3) * env(0.3, 0.002, 0.08), lowpass(noise(0.25), 1600) * env(0.25, 0.001, 0.05)), 0.9)
    s = lowpass(noise(0.5), 2400) * env(0.5, 0.03, 0.18)
    s *= 0.7 + 0.3 * np.sin(2 * np.pi * 38 * t_axis(0.5))
    sfx("slide", s, 0.55)
    sfx("whoosh", whoosh(0.32, 350, 2800), 0.65)
    sfx("trick", mix(whoosh(0.4, 400, 3200, 0.4) * 0.8,
                     sum(tone(f, 0.5) * env(0.5, 0.005, 0.12) for f in (1568, 2093, 2637)) * 0.25), 0.75)
    sfx("head_bump", mix(tone(90, 0.12) * env(0.12, 0.001, 0.03), lowpass(noise(0.06), 700) * env(0.06, 0.001, 0.012)), 0.6)
    # Pulse: a sub drop, a zap and a ringing tail.
    d = 0.7
    sub = sweep(220, 40, d) * env(d, 0.003, 0.18)
    zap = sweep(3200, 300, 0.2, "saw") * env(0.2, 0.001, 0.05) * 0.4
    ring = tone(1180, d) * env(d, 0.01, 0.2) * 0.25
    crackle = highpass(noise(0.3), 3000) * env(0.3, 0.001, 0.06) * 0.35
    sfx("pulse", reverb(mix(sub, zap, ring, crackle), 0.8, 0.25), 0.9)
    sfx("bolt_fire", reverb(sweep(2600, 260, 0.18, "square") * env(0.18, 0.001, 0.05), 0.5, 0.2), 0.55)
    sfx("bolt_pop", highpass(noise(0.08), 1500) * env(0.08, 0.001, 0.015), 0.45)
    lock = np.concatenate([tone(880, 0.07, "square") * env(0.07, 0.002, 0.03), np.zeros(int(0.05 * SR)),
                           tone(1320, 0.09, "square") * env(0.09, 0.002, 0.04)])
    sfx("lock_on", lowpass(lock, 4000), 0.4)
    glitch = noise(0.3)
    glitch = np.round(glitch * 6) / 6  # crude bit-crush
    sfx("hurt", mix(tone(70, 0.3) * env(0.3, 0.002, 0.07), lowpass(glitch, 3000) * env(0.3, 0.002, 0.08) * 0.6), 0.85)
    boom = lowpass(noise(0.9), 900) * env(0.9, 0.002, 0.22)
    sparks = highpass(noise(0.6), 4000) * env(0.6, 0.002, 0.1) * 0.4
    sfx("drone_down", reverb(mix(boom, sparks, sweep(600, 80, 0.5) * env(0.5, 0.002, 0.12) * 0.5), 1.0, 0.25), 0.85)
    chime = sum(tone(f, 0.9) * env(0.9, 0.002, 0.25 + i * 0.05) for i, f in enumerate((1318.5, 1975.5, 2637.0, 3951.0)))
    sfx("shard", reverb(chime, 1.2, 0.35), 0.6)
    cp = np.concatenate([tone(660, 0.16) * env(0.16, 0.005, 0.08), tone(990, 0.3) * env(0.3, 0.005, 0.12)])
    sfx("checkpoint", reverb(cp, 1.0, 0.3), 0.5)
    # Glass: a bright crash plus many tiny tinkles.
    d = 1.1
    crash = highpass(noise(d), 2500) * env(d, 0.001, 0.12)
    tinkles = np.zeros(int(d * SR))
    for _ in range(70):
        start = int(rng.uniform(0, d - 0.12) * SR)
        f = rng.uniform(3000, 7500)
        p = tone(f, 0.1) * env(0.1, 0.0005, 0.02) * rng.uniform(0.2, 0.6)
        tinkles[start:start + len(p)] += p
    sfx("glass", reverb(mix(crash, tinkles, tone(80, 0.25) * env(0.25, 0.001, 0.06) * 0.6), 0.9, 0.2), 0.9)
    d = 3.2
    sfx("explosion", reverb(mix(lowpass(noise(d), 700) * env(d, 0.005, 0.7), sweep(90, 30, 1.5) * env(1.5, 0.005, 0.4)), 2.0, 0.3), 0.95)
    sfx("ui_click", tone(2200, 0.035) * env(0.035, 0.001, 0.008), 0.35)
    sfx("ui_back", tone(1300, 0.05) * env(0.05, 0.001, 0.012), 0.3)
    sfx("device_beep", np.concatenate([tone(1200, 0.05) * env(0.05, 0.002, 0.02), np.zeros(int(0.07 * SR)), tone(1600, 0.07) * env(0.07, 0.002, 0.03)]), 0.35)
    # Typewriter key for film dialogue: a short clack with a little body.
    sfx("type_tick", mix(highpass(noise(0.025), 2500) * env(0.025, 0.0005, 0.006),
                         tone(180, 0.03) * env(0.03, 0.001, 0.01) * 0.5), 0.3)
    # Engine loop for vehicles: a low four-stroke rumble, exactly 1 s so it
    # loops seamlessly (no fades); pitch follows speed in game.
    t = t_axis(1.0)
    fire = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 30 * t)) * 0.6
    eng = (np.sin(2 * np.pi * 60 * t) * 0.6 + np.sin(2 * np.pi * 120 * t + 0.5) * 0.3 + np.sin(2 * np.pi * 180 * t) * 0.12) * fire
    eng = eng + lowpass(rng.standard_normal(len(t)), 900) * 0.08
    write_ogg(os.path.join(SFX_DIR, "engine_loop.ogg"), normalize(lowpass(eng, 1400), 0.6))
    sfx("death", reverb(mix(sweep(300, 40, 0.8, "saw") * env(0.8, 0.005, 0.25) * 0.5, lowpass(noise(0.6), 1500) * env(0.6, 0.005, 0.15)), 1.0, 0.3), 0.8)


# ---------------------------------------------------------------- ambience
def make_ambience():
    # A soft, continuous bed of rain: no clicks. Each channel is its own
    # noise (wide, not phasey), shaped pink-ish and rolled off before it gets
    # hissy; the "drops" are many tiny low-passed patters buried in it.
    d = 24.0
    n = int(d * SR)
    t = t_axis(d)

    def bed():
        w = rng.standard_normal(n)
        X = np.fft.rfft(w)
        f = np.fft.rfftfreq(n, 1 / SR)
        X /= np.sqrt(np.maximum(f, 60.0))           # pink-ish
        x = np.fft.irfft(X, n)
        x = fft_filter(x, 250, 5200, 0.3)
        return x / np.max(np.abs(x))

    def patter():
        x = np.zeros(n)
        for _ in range(9000):
            s = int(rng.uniform(0, d - 0.05) * SR)
            ln = int(rng.uniform(0.02, 0.04) * SR)
            e = np.exp(-np.arange(ln) / (rng.uniform(0.004, 0.009) * SR))
            e[: int(0.002 * SR)] *= np.linspace(0, 1, int(0.002 * SR))   # no click
            fr = rng.uniform(900, 2600)
            x[s:s + ln] += np.sin(2 * np.pi * fr * np.arange(ln) / SR) * e * rng.uniform(0.05, 0.25)
        return lowpass(x, 4000)

    swell = 0.85 + 0.15 * np.sin(2 * np.pi * t / 12.0)     # gusts, period divides d
    wind = lowpass(rng.standard_normal(n), 300)
    wind = wind / np.max(np.abs(wind)) * (0.6 + 0.4 * np.sin(2 * np.pi * t / 8.0))
    siren = np.sin(2 * np.pi * np.cumsum(700 + 180 * np.sin(2 * np.pi * t / 3.0)) / SR) * 0.03
    siren *= 0.5 - 0.5 * np.cos(2 * np.pi * t / d)          # comes and goes, 0 at the seam
    chans = []
    for _ in range(2):
        c = bed() * 0.55 * swell + patter() * 0.5 + wind * 0.35 + lowpass(siren, 2000)
        # Seamless loop: equal-power crossfade of the tail into the head.
        x = int(2.0 * SR)
        k = np.linspace(0, np.pi / 2, x)
        c[:x] = c[:x] * np.sin(k) + c[-x:] * np.cos(k)
        chans.append(c[:-x])
    st = np.stack(chans, axis=1)
    write_ogg(os.path.join(SFX_DIR, "ambience_rain.ogg"), normalize(st, 0.5), 7)


# ---------------------------------------------------------------- music
# Driving sci-fi action, 132 BPM, D minor. Two stems that *layer* (the audio
# system keeps the base playing and raises the danger stem on top), so:
#   music_calm    = base: kick, bassline, hats, pumping chord stabs
#   music_intense = danger-only: claps, arpeggios, tom fills (added when drones
#                   lock on or the chase starts) -- never repeats the base.
BPM = 132
BEAT = 60 / BPM
BARS = 16
LEN = BARS * 4 * BEAT


def note_freq(n):  # MIDI note number -> Hz
    return 440.0 * 2 ** ((n - 69) / 12)


CHORDS = [  # D minor: i - VI - III - VII, then i - VI - iv - V
    [50, 53, 57], [46, 50, 53], [53, 57, 60], [48, 52, 55],
    [50, 53, 57], [46, 50, 53], [43, 46, 50], [45, 49, 52],
]


def place(buf, start_s, sig):
    s = int(start_s * SR)
    e = min(len(buf), s + len(sig))
    buf[s:e] += sig[: e - s]


def kick_hit(d=0.26):
    return mix(sweep(150, 45, d) * env(d, 0.001, 0.06),
               lowpass(noise(0.02), 1200) * env(0.02, 0.0005, 0.006) * 0.6)


def clap_hit(d=0.22):
    """A layered clap: three short noise bursts at small offsets, each padded
    to the full length before summing so the copies line up cleanly."""
    body = highpass(noise(d), 1400)
    n = int(d * SR)
    layers = []
    for off in (0.0, 0.008, 0.016):
        o = int(off * SR)
        layer = pad_to(body[o:], n) * env(d, 0.001, 0.03 + off)
        layers.append(layer)
    return mix(*layers) * 0.5


def pump_env(n, bar_s):
    """Sidechain-style ducking that dips on every beat, for the 'pumping' feel."""
    t = np.arange(n) / SR
    phase = (t % BEAT) / BEAT
    return 0.35 + 0.65 * (1 - np.exp(-4.0 * phase))


def make_music():
    n = int(LEN * SR)
    kick = np.zeros(n)
    bass = np.zeros(n)
    hats = np.zeros(n)
    stabs = np.zeros(n)
    claps = np.zeros(n)
    arp = np.zeros(n)
    toms = np.zeros(n)
    bar = 4 * BEAT
    for b in range(BARS):
        chord = CHORDS[(b // 2) % len(CHORDS)]
        t0 = b * bar
        # --- BASE ---
        # Kick: four-on-the-floor, driving.
        for beat in range(4):
            place(kick, t0 + beat * BEAT, kick_hit() * 0.7)
        # Bass: sixteenth root pattern, syncopated accents.
        root = note_freq(chord[0] - 12)
        bass_gain = [0.34, 0.0, 0.22, 0.26, 0.0, 0.24, 0.30, 0.0,
                     0.34, 0.0, 0.22, 0.26, 0.24, 0.0, 0.28, 0.20]
        for k in range(16):
            if bass_gain[k] <= 0:
                continue
            d = BEAT / 4
            sig = lowpass(tone(root, d * 1.1, "saw"), 520) * env(d * 1.1, 0.003, 0.05)
            place(bass, t0 + k * (BEAT / 4), sig * bass_gain[k])
        # Hats: closed on every eighth, accented offbeats; an open hat each bar.
        for k in range(8):
            d = 0.04
            hat = highpass(noise(d), 7500) * env(d, 0.001, 0.008)
            place(hats, t0 + k * (BEAT / 2), hat * (0.16 if k % 2 else 0.09))
        oh = highpass(noise(0.14), 6500) * env(0.14, 0.001, 0.05)
        place(hats, t0 + 3.5 * BEAT, oh * 0.12)
        # Pumping stabs: short detuned saw chords on the offbeats, ducked.
        for beat in range(4):
            d = BEAT * 0.45
            s = sum(tone(note_freq(m), d, "saw", det)
                    for m in chord for det in (-0.006, 0.006))
            s = lowpass(s, 2200) * env(d, 0.004, 0.06)
            place(stabs, t0 + beat * BEAT + BEAT / 2, s * 0.045)
        # --- DANGER ---
        # Claps on the backbeat (beats 2 and 4).
        for beat in (1, 3):
            place(claps, t0 + beat * BEAT, clap_hit() * 0.5)
        # Arpeggio: bright sixteenth run through chord tones, two octaves up.
        seq = [chord[0], chord[1], chord[2], chord[1] + 12,
               chord[2], chord[2] + 12, chord[1] + 12, chord[0] + 12]
        for k in range(16):
            d = BEAT / 4
            m = seq[k % len(seq)] + 24
            sig = lowpass(tone(note_freq(m), d * 1.4, "square"), 4200) * env(d * 1.4, 0.001, 0.04)
            place(arp, t0 + k * d, sig * 0.055)
        # Tom fill at the end of every four-bar phrase.
        if b % 4 == 3:
            for i, pitch in enumerate((150, 130, 110, 92, 150, 130, 110, 92)):
                d = BEAT / 4
                tm = mix(tone(pitch, d, "sine") * env(d, 0.002, 0.05),
                         lowpass(noise(0.03), 1800) * env(0.03, 0.001, 0.01) * 0.4)
                place(toms, t0 + 2 * BEAT + i * (BEAT / 4), tm * 0.4)
    pump = pump_env(n, bar)
    base = mix(kick, bass, hats, stabs * pump)
    danger = mix(claps, arp * pump, toms)
    calm = reverb(base, 0.6, 0.12)[:n]
    intense = reverb(danger, 0.9, 0.16)[:n]
    for name, layer in (("music_calm", calm), ("music_intense", intense)):
        x = int(0.01 * SR)
        layer[:x] *= np.linspace(0, 1, x)
        layer[-x:] *= np.linspace(1, 0, x)
        st = np.stack([layer, np.roll(layer, 441)], axis=1)
        write_ogg(os.path.join(MUSIC_DIR, name + ".ogg"), normalize(st, 0.7), 4)


# ---------------------------------------------------------------- solemn
# music_solemn: the Level 12 ending, Hale's taunt. D minor, slow strings, a
# low drone and a few piano notes in a long room. Loops (the reverb tail is
# folded back onto the start).
def make_solemn():
    bar = 4.0
    prog = [(50, [62, 65, 69]), (46, [62, 65, 70]), (43, [62, 67, 70]), (45, [61, 64, 69]),
            (50, [62, 65, 69]), (46, [62, 65, 70]), (48, [64, 67, 72]), (45, [61, 64, 69])]
    total = bar * len(prog)
    n = int(total * SR)
    out = np.zeros(n)
    for i, (root, chord) in enumerate(prog):
        start = i * bar
        d = bar + 1.2
        e = np.minimum(np.linspace(0, 1, int(d * SR)) / 0.35, 1.0) * np.exp(-np.linspace(0, 1.6, int(d * SR)))
        e = np.minimum(e, np.linspace(1, 0, int(d * SR)) / 0.25)
        pad = sum(tone(note_freq(m), d, "saw", det) for m in chord for det in (-0.004, 0.003))
        pad = lowpass(pad, 900) * e * 0.10
        drone = (tone(note_freq(root - 12), d, "sine") * 0.6 + lowpass(tone(note_freq(root - 12), d, "saw"), 300) * 0.25) * e * 0.35
        place(out, start, pad + drone)
    # Sparse piano: a falling line, one note every bar or two.
    mel = [(0.5, 74), (4.6, 72), (8.4, 70), (10.4, 69), (12.6, 69), (16.5, 74), (20.6, 77), (24.4, 76), (26.5, 74), (28.6, 73)]
    for t0, m in mel:
        d = 3.2
        f = note_freq(m)
        k = tone(f, d) + 0.35 * tone(f * 2, d) + 0.12 * tone(f * 3, d)
        place(out, t0, k * env(d, 0.004, decay=0.9) * 0.22)
    wet = reverb(out, seconds=3.5, mix=0.45, bright=3500)
    loop = wet[:n].copy()
    tail = wet[n:]
    loop[: len(tail)] += tail
    st = np.stack([loop, np.roll(loop, 661)], axis=1)
    write_ogg(os.path.join(MUSIC_DIR, "music_solemn.ogg"), normalize(st, 0.6), 4)


if __name__ == "__main__":
    import sys
    if "solemn" in sys.argv:
        make_solemn()
        sys.exit(0)
    if "rain" in sys.argv:
        make_ambience()
        sys.exit(0)
    make_sfx()
    make_ambience()
    make_music()
    make_solemn()
