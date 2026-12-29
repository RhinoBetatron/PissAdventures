"""Generates every sound effect and music loop in the game.

Chiptune-style: square, triangle, saw and noise voices with simple
envelopes, so it matches the pixel art and needs no recorded audio.
Change a recipe below and run it again to regenerate:

    python3 Tools/make_audio.py            # everything
    python3 Tools/make_audio.py coupon     # just the named sounds/tracks

Needs numpy. Music is encoded to .ogg with ffmpeg (libvorbis).
"""

import os
import subprocess
import sys
import wave

import numpy as np

RATE = 22050
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SFX_DIR = os.path.join(ROOT, "Assets", "Audio", "Sfx")
MUSIC_DIR = os.path.join(ROOT, "Assets", "Audio", "Music")

# ---------------------------------------------------------------- voices

def note(name):
    """'A4' -> Hz. Sharps as 'C#4'."""
    names = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}
    semis = names[name[0]]
    rest = name[1:]
    if rest.startswith("#"):
        semis += 1
        rest = rest[1:]
    elif rest.startswith("b"):
        semis -= 1
        rest = rest[1:]
    return 440.0 * 2 ** ((semis + (int(rest) - 4) * 12) / 12)


def slide(f0, f1, n):
    """exponential frequency slide over n samples"""
    if f0 == f1:
        return np.full(n, float(f0))
    return f0 * (f1 / f0) ** np.linspace(0, 1, n)


def osc(kind, freq, duty=0.5, rng=None):
    """freq: array of Hz per sample"""
    phase = np.cumsum(freq / RATE) % 1.0
    if kind == "square":
        return np.where(phase < duty, 1.0, -1.0)
    if kind == "triangle":
        return 4 * np.abs(phase - 0.5) - 1
    if kind == "saw":
        return 2 * phase - 1
    if kind == "sine":
        return np.sin(2 * np.pi * phase)
    if kind == "noise":
        # sample-and-hold noise: pitched by freq, like an old sound chip
        rng = rng or np.random.default_rng(1)
        steps = np.floor(np.cumsum(freq / RATE)).astype(int)
        values = rng.uniform(-1, 1, steps[-1] + 2)
        return values[steps]
    raise ValueError(kind)


def env(n, attack=0.005, release=None, curve=2.0):
    """attack in seconds, then a decay to silence over the rest"""
    a = min(int(attack * RATE), n)
    out = np.ones(n)
    if a > 0:
        out[:a] = np.linspace(0, 1, a)
    tail = n - a
    if tail > 0:
        out[a:] = np.linspace(1, 0, tail) ** curve
    return out


def lowpass(x, cutoff):
    """one-pole low-pass; cutoff in Hz"""
    alpha = 1 - np.exp(-2 * np.pi * cutoff / RATE)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += alpha * (v - acc)
        y[i] = acc
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def tone(kind, f0, f1, dur, vol=1.0, duty=0.5, attack=0.003, curve=2.0,
         vibrato=0.0, vibrato_rate=0.0, seed=1):
    n = max(int(dur * RATE), 1)
    freq = slide(f0, f1, n)
    if vibrato:
        t = np.arange(n) / RATE
        freq = freq * (1 + vibrato * np.sin(2 * np.pi * vibrato_rate * t))
    rng = np.random.default_rng(seed)
    return osc(kind, freq, duty, rng) * env(n, attack, curve=curve) * vol


def seq(*parts, gap=0.0):
    """plays parts one after another"""
    pad = np.zeros(int(gap * RATE))
    out = []
    for p in parts:
        out.append(p)
        if gap:
            out.append(pad)
    return np.concatenate(out)


def mix(*parts, offsets=None):
    """layers parts, optionally starting each at an offset in seconds"""
    offsets = offsets or [0.0] * len(parts)
    length = max(int(o * RATE) + len(p) for p, o in zip(parts, offsets))
    out = np.zeros(length)
    for p, o in zip(parts, offsets):
        s = int(o * RATE)
        out[s:s + len(p)] += p
    return out


def arp(kind, notes, step, vol=1.0, duty=0.5, curve=1.5, tail=1.0):
    """notes played quickly in turn, each ringing for step * tail"""
    parts = [tone(kind, note(n), note(n), step * tail, vol, duty, curve=curve) for n in notes]
    return mix(*parts, offsets=[i * step for i in range(len(notes))])


def silence(dur):
    return np.zeros(int(dur * RATE))

# ----------------------------------------------------------- sound effects
# Each recipe returns a mono float array; it's normalised to `peak` on save.

SFX = {}


def sfx(peak=0.7):
    def wrap(fn):
        SFX[fn.__name__] = (fn, peak)
        return fn
    return wrap


# weapons
@sfx(0.55)
def shot_revolver():
    crack = lowpass(tone("noise", 9000, 3000, 0.09, curve=3), 5000)
    body = tone("square", 320, 70, 0.11, 0.6, duty=0.3)
    return mix(crack, body)

@sfx(0.4)
def shot_bee():
    return tone("saw", 260, 380, 0.1, vibrato=0.08, vibrato_rate=55, curve=1.5)

@sfx(0.45)
def shot_fish():
    return mix(tone("sine", 700, 180, 0.11, curve=1.2), tone("square", 350, 90, 0.06, 0.25))

@sfx(0.35)
def shot_pencil():
    swish = highpass(tone("noise", 12000, 6000, 0.07, curve=2), 2500)
    return mix(swish, tone("square", 900, 1500, 0.04, 0.25, duty=0.25))

@sfx(0.3)
def shot_cactus():
    return tone("square", 1300, 650, 0.05, duty=0.25)

@sfx(0.7)
def shot_sniper():
    crack = lowpass(tone("noise", 11000, 1500, 0.28, curve=2.5), 6000)
    boom = tone("triangle", 160, 38, 0.35, 0.9)
    return mix(crack, boom)

@sfx(0.3)
def shot_blower():
    return highpass(tone("noise", 2500, 6000, 0.12, curve=1.0), 1200)

@sfx(0.4)
def shot_stapler():
    return mix(tone("square", 1800, 900, 0.03, duty=0.125), lowpass(tone("noise", 5000, 3000, 0.04, 0.6), 4000))

@sfx(0.4)
def shot_frisbee():
    return tone("sine", 500, 900, 0.18, vibrato=0.05, vibrato_rate=20, curve=1.2)

@sfx(0.35)
def enemy_shot():
    return tone("square", 480, 900, 0.08, duty=0.25, curve=1.5)

# combat
@sfx(0.4)
def hit():
    return mix(tone("noise", 6000, 2000, 0.035, curve=2), tone("square", 220, 120, 0.05, 0.6))

@sfx(0.5)
def crit():
    return mix(tone("square", 900, 1700, 0.07, duty=0.25), tone("noise", 8000, 4000, 0.05, 0.6))

@sfx(0.5)
def enemy_die():
    return mix(tone("square", 420, 55, 0.2, duty=0.5, curve=1.5),
               lowpass(tone("noise", 5000, 800, 0.16, 0.7), 3000))

@sfx(0.6)
def player_hurt():
    return tone("square", 320, 110, 0.22, duty=0.5, vibrato=0.15, vibrato_rate=40, curve=1.3)

@sfx(0.6)
def player_die():
    return seq(*[tone("square", note(n), note(n) * 0.97, 0.16, duty=0.5, curve=1.2)
                 for n in ["G4", "E4", "C4", "G3"]], tone("triangle", note("C3"), 40, 0.5))

@sfx(0.4)
def dash():
    n = int(0.16 * RATE)
    noise = tone("noise", 3000, 9000, 0.16, curve=1.0)
    return highpass(noise, 1500) * np.sin(np.linspace(0, np.pi, n))

@sfx(0.6)
def explosion():
    return mix(lowpass(tone("noise", 4000, 400, 0.5, curve=2), 2500), tone("triangle", 110, 30, 0.4))

@sfx(0.3)
def spawn_warning():
    return tone("triangle", 700, 900, 0.09, curve=1.5)

@sfx(0.5)
def froggy_land():
    return mix(tone("sine", 140, 45, 0.14, curve=1.5), lowpass(tone("noise", 2000, 500, 0.08, 0.5), 1500))

@sfx(0.65)
def shockwave():
    return mix(tone("triangle", 120, 35, 0.45), lowpass(tone("noise", 3000, 300, 0.4, 0.8), 1800))

@sfx(0.35)
def spike():
    return mix(tone("square", 1600, 1400, 0.05, duty=0.125), tone("noise", 9000, 9000, 0.03, 0.5))

@sfx(0.55)
def charge():
    return tone("saw", 90, 260, 0.6, vibrato=0.05, vibrato_rate=18, attack=0.3, curve=0.5)

@sfx(0.55)
def revive():
    return arp("square", ["C5", "E5", "G5", "C6"], 0.07, duty=0.25)

@sfx(0.35)
def hoover():
    return mix(highpass(tone("noise", 5000, 9000, 0.12, curve=1.2), 2500), tone("square", 300, 700, 0.1, 0.4, duty=0.25))

@sfx(0.6)
def crash():
    clatter = mix(*[tone("square", f, f * 0.8, 0.12, 0.5, duty=0.125) for f in (1400, 1900, 1100)],
                  offsets=[0.0, 0.04, 0.08])
    return mix(lowpass(tone("noise", 4000, 600, 0.25, curve=2), 2500), tone("triangle", 120, 45, 0.2), clatter)

@sfx(0.5)
def steal():
    return seq(tone("square", 900, 1300, 0.06, duty=0.25, curve=0.5), tone("square", 1300, 600, 0.12, duty=0.25))

# economy & pickups
@sfx(0.45)
def coupon():
    return seq(tone("square", note("B5"), note("B5"), 0.05, duty=0.5, curve=0.3),
               tone("square", note("E6"), note("E6"), 0.14, duty=0.5, curve=1.5))

@sfx(0.25)
def xp():
    return tone("triangle", 1400, 2000, 0.05, curve=1.5)

@sfx(0.5)
def item_pickup():
    return arp("square", ["C5", "E5", "G5", "C6"], 0.05, duty=0.25, tail=2)

@sfx(0.5)
def heart():
    return arp("triangle", ["E5", "G#5", "B5", "E6"], 0.06, tail=2)

@sfx(0.45)
def key():
    jingle = arp("triangle", ["G6", "C7", "G6", "C7"], 0.06, tail=1.5)
    return mix(jingle, tone("noise", 10000, 10000, 0.05, 0.3))

@sfx(0.55)
def buy():
    click = lowpass(tone("noise", 6000, 6000, 0.03), 4000)
    bell = mix(tone("square", note("E6"), note("E6"), 0.4, 0.5, duty=0.25, curve=2.5),
               tone("square", note("A6"), note("A6"), 0.35, 0.5, duty=0.25, curve=2.5),
               offsets=[0.0, 0.07])
    return mix(click, bell, offsets=[0.0, 0.03])

@sfx(0.4)
def deny():
    return seq(tone("square", 110, 105, 0.08, curve=0.3), tone("square", 110, 100, 0.1, curve=0.5), gap=0.03)

@sfx(0.55)
def level_up():
    return arp("square", ["C5", "E5", "G5", "C6", "E6", "G6"], 0.055, duty=0.25, tail=2.5)

@sfx(0.45)
def upgrade_pick():
    return tone("triangle", 660, 1000, 0.13, curve=1.2)

# rooms & floors
@sfx(0.65)
def door_lock():
    thud = lowpass(tone("noise", 2500, 600, 0.18, curve=2), 1200)
    return mix(thud, tone("square", 95, 55, 0.25, 0.7, duty=0.5), seq(silence(0.09), tone("square", 70, 50, 0.15, 0.5)))

@sfx(0.45)
def door_open():
    return tone("square", 180, 420, 0.2, duty=0.5, curve=1.2)

@sfx(0.5)
def room_clear():
    lead = arp("square", ["G5", "C6", "E6", "G6"], 0.09, duty=0.25, tail=1.5)
    bass = arp("triangle", ["C4", "G4"], 0.18, tail=1.6)
    return mix(lead, bass)

@sfx(0.5)
def portal_open():
    return tone("sine", 200, 1400, 1.0, vibrato=0.06, vibrato_rate=9, attack=0.2, curve=1.0)

@sfx(0.5)
def portal_enter():
    return mix(tone("square", 300, 2400, 0.45, duty=0.25, curve=1.0), highpass(tone("noise", 4000, 12000, 0.45, 0.5), 2000))

@sfx(0.6)
def boss_intro():
    chord = mix(*[tone("saw", note(n), note(n) * 0.98, 1.6, 0.4, attack=0.05, curve=1.2,
                       vibrato=0.01, vibrato_rate=6) for n in ["C2", "F#2", "C3"]])
    return lowpass(chord, 1400)

@sfx(0.7)
def boss_die():
    boom = mix(lowpass(tone("noise", 3000, 200, 1.6, curve=1.6), 2000), tone("triangle", 90, 25, 1.2))
    fall = seq(*[tone("square", note(n), note(n), 0.12, 0.4, duty=0.25) for n in ["C6", "G5", "E5", "C5", "G4", "E4", "C4"]])
    return mix(boom, fall)

@sfx(0.55)
def vault_open():
    creak = lowpass(tone("saw", 70, 110, 0.45, 0.6, vibrato=0.2, vibrato_rate=23, attack=0.1, curve=1), 900)
    return mix(creak, arp("square", ["C6", "E6", "G6"], 0.07, duty=0.25, tail=2), offsets=[0, 0.4])

@sfx(0.6)
def victory():
    lead = seq(*[tone("square", note(n), note(n), d, duty=0.25, curve=c)
                 for n, d, c in [("G5", .14, .5), ("G5", .14, .5), ("G5", .14, .5), ("C6", .7, 1.5),
                                 ("A#5", .2, .5), ("C6", .9, 2)]])
    bass = seq(*[tone("triangle", note(n), note(n), d, curve=1) for n, d in [("C4", .42), ("F3", .7), ("G3", .2), ("C3", .9)]])
    return mix(lead, bass)

@sfx(0.55)
def game_over():
    return seq(*[tone("triangle", note(n), note(n) * 0.99, d, curve=1.2)
                 for n, d in [("E4", .3), ("D#4", .3), ("D4", .3), ("C#4", 1.0)]])

# ui
@sfx(0.25)
def ui_move():
    return tone("square", 880, 880, 0.03, duty=0.25, curve=1)

@sfx(0.35)
def ui_select():
    return tone("square", 660, 1320, 0.07, duty=0.25, curve=1)

@sfx(0.3)
def ui_back():
    return tone("square", 660, 440, 0.07, duty=0.25, curve=1)

@sfx(0.35)
def backpack_place():
    return mix(lowpass(tone("noise", 3000, 1500, 0.05), 2500), tone("square", 180, 140, 0.05, 0.5))

@sfx(0.25)
def backpack_rotate():
    return tone("square", 1200, 1500, 0.03, duty=0.125)

# -------------------------------------------------------------------- music

def drum(kind):
    if kind == "kick":
        return tone("sine", 150, 40, 0.14, 1.0, curve=1.6)
    if kind == "snare":
        return mix(tone("noise", 7000, 4000, 0.12, 0.6, curve=2), tone("triangle", 220, 160, 0.06, 0.4))
    if kind == "hat":
        return highpass(tone("noise", 12000, 12000, 0.035, 0.35, curve=3), 5000)
    raise ValueError(kind)


CHORD_TONES = {"": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "m7": [0, 3, 7, 10], "dim": [0, 3, 6]}


def chord_notes(root, quality):
    base = 12 * np.log2(note(root) / 440.0)
    return [440.0 * 2 ** ((base + s) / 12) for s in CHORD_TONES[quality]]


def parse_chord(name):
    for q in ["m7", "dim", "7", "m"]:
        if name.endswith(q) and len(name) > len(q) + 1:
            return name[: -len(q)], q
    return name, ""


def track(bpm, chords, scale, *, lead_kind="square", lead_duty=0.25, bass_style="root8",
          drums="four", arp_kind="triangle", arp_vol=0.0, lead_density=0.6, lead_vol=0.35,
          bass_vol=0.55, drum_vol=0.5, swing=0.0, seed=1, repeats=2, lowpass_hz=None):
    """one bar per chord, chords like 'A3m'; repeats the progression with a
    varied melody. Loops seamlessly: every note ends inside the loop."""
    rng = np.random.default_rng(seed)
    beat = 60.0 / bpm
    bar = beat * 4
    step = beat / 2  # eighth notes
    bars = len(chords) * repeats
    total = int(round(bars * bar * RATE))
    out = np.zeros(total)

    def put(sig, t):
        s = int(round(t * RATE)) % total
        e = s + len(sig)
        if e <= total:
            out[s:e] += sig
        else:  # wrap the tail round to the start so the loop is seamless
            out[s:] += sig[: total - s]
            out[: e - total] += sig[total - s:]

    scale_hz = sorted(note(n) for n in scale)
    for b in range(bars):
        root, quality = parse_chord(chords[b % len(chords)])
        tones = chord_notes(root, quality)
        t0 = b * bar
        # bass
        bass_root = tones[0] / 2
        if bass_style == "root8":
            pattern = [bass_root] * 8
        elif bass_style == "octave":
            pattern = [bass_root, bass_root * 2] * 4
        elif bass_style == "walk":
            pattern = [bass_root, bass_root, tones[1] / 2, tones[1] / 2, tones[2] / 2, tones[2] / 2, bass_root * 2, tones[2] / 2]
        else:  # "half": long notes
            pattern = [bass_root, None, None, None, tones[2] / 2, None, None, None]
        for i, f in enumerate(pattern):
            if f is None:
                continue
            length = step * (4 if bass_style == "half" else 0.9)
            put(tone("triangle", f, f, length, bass_vol, curve=0.6), t0 + i * step)
        # arpeggio
        if arp_vol > 0:
            for i in range(8):
                f = tones[i % len(tones)] * 2
                put(tone(arp_kind, f, f, step * 0.8, arp_vol, duty=0.5, curve=1.5), t0 + i * step)
        # drums
        for i in range(8):
            t = t0 + i * step + (swing * step if i % 2 else 0)
            if drums == "four":
                if i % 2 == 0: put(drum("kick") * drum_vol, t)
                if i in (2, 6): put(drum("snare") * drum_vol, t)
                put(drum("hat") * drum_vol, t)
            elif drums == "rock":
                if i in (0, 3, 4): put(drum("kick") * drum_vol, t)
                if i in (2, 6): put(drum("snare") * drum_vol, t)
                put(drum("hat") * drum_vol, t)
            elif drums == "sparse":
                if i == 0: put(drum("kick") * drum_vol, t)
                if i == 4: put(drum("snare") * drum_vol * 0.6, t)
                if i % 2 == 1: put(drum("hat") * drum_vol * 0.6, t)
            elif drums == "drive":
                if i % 2 == 0: put(drum("kick") * drum_vol, t)
                if i in (2, 6): put(drum("snare") * drum_vol, t)
                put(drum("hat") * drum_vol, t)
                if i in (7,): put(drum("snare") * drum_vol * 0.5, t)
        # lead: chord tones on strong beats, scale steps between
        candidates = [f for f in scale_hz if any(abs(12 * np.log2(f / (c * k))) < 0.1
                                               for c in tones for k in (1, 2, 4, 0.5))]
        if not candidates:
            candidates = scale_hz
        i = 0
        last = rng.choice(candidates)
        while i < 8:
            if rng.random() < lead_density:
                strong = i % 2 == 0
                pool = candidates if strong else scale_hz
                # stay close to the previous note
                pool = sorted(pool, key=lambda f: abs(np.log2(f / last)))[:4]
                f = rng.choice(pool)
                length_steps = rng.choice([1, 1, 2, 2, 3]) if i < 7 else 1
                length_steps = min(length_steps, 8 - i)
                put(tone(lead_kind, f, f, step * length_steps * 0.95, lead_vol, duty=lead_duty, curve=0.8,
                         vibrato=0.006 if length_steps > 1 else 0, vibrato_rate=5.5), t0 + i * step)
                last = f
                i += length_steps
            else:
                i += 1
    if lowpass_hz:
        out = lowpass(out, lowpass_hz)
    return out


MUSIC = {
    # calm and a bit wonky: the main menu
    "menu": lambda: track(96, ["C4", "A3m", "F3", "G3"], ["C5", "D5", "E5", "G5", "A5", "C6"],
                          bass_style="half", drums="sparse", arp_vol=0.18, lead_density=0.45, seed=3),
    # act 1, the stockroom: steady, a little moody
    "act1": lambda: track(118, ["A3m", "F3", "C4", "G3", "A3m", "F3", "D3m", "E3"],
                          ["A4", "B4", "C5", "D5", "E5", "G5", "A5"], bass_style="root8", drums="four",
                          arp_vol=0.12, lead_density=0.55, seed=11),
    # act 2, the flea market: bouncy, swung
    "act2": lambda: track(132, ["F3", "D3m", "G3m", "C4", "F3", "A3m", "Bb3", "C4"],
                          ["F4", "G4", "A4", "C5", "D5", "F5", "G5"], bass_style="walk", drums="four",
                          swing=0.25, arp_vol=0.0, lead_density=0.7, lead_duty=0.5, seed=21),
    # act 3, the landfill: tense and driving
    "act3": lambda: track(144, ["E3m", "E3m", "C4", "D4", "E3m", "E3m", "A3m", "B3"],
                          ["E4", "F#4", "G4", "A4", "B4", "D5", "E5"], bass_style="octave", drums="drive",
                          arp_vol=0.1, arp_kind="square", lead_density=0.6, seed=31),
    # bosses
    "boss": lambda: track(156, ["D3m", "D3m", "Bb3", "A3", "D3m", "D3m", "G3m", "A3"],
                          ["D4", "E4", "F4", "G4", "A4", "C#5", "D5"], bass_style="octave", drums="rock",
                          lead_kind="saw", lead_vol=0.25, arp_vol=0.12, arp_kind="square", lead_density=0.75,
                          seed=41, lowpass_hz=7000),
}

# --------------------------------------------------------------------- output

def to_int16(x, peak):
    top = np.max(np.abs(x)) or 1.0
    # short fade out so nothing clicks at the end
    fade = min(len(x), int(0.004 * RATE))
    x = x.copy()
    x[len(x) - fade:] *= np.linspace(1, 0, fade)
    return (x / top * peak * 32767).astype(np.int16)


def write_wav(path, data):
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data.tobytes())


def main(only):
    os.makedirs(SFX_DIR, exist_ok=True)
    os.makedirs(MUSIC_DIR, exist_ok=True)
    for name, (fn, peak) in SFX.items():
        if only and name not in only:
            continue
        write_wav(os.path.join(SFX_DIR, name + ".wav"), to_int16(fn(), peak))
        print("sfx  ", name)
    for name, fn in MUSIC.items():
        if only and name not in only:
            continue
        data = fn()
        top = np.max(np.abs(data)) or 1.0
        pcm = (data / top * 0.6 * 32767).astype(np.int16)
        tmp = os.path.join(MUSIC_DIR, name + ".tmp.wav")
        write_wav(tmp, pcm)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "3",
                        os.path.join(MUSIC_DIR, name + ".ogg")], check=True)
        os.remove(tmp)
        print("music", name, "%.1fs" % (len(data) / RATE))


if __name__ == "__main__":
    main(set(sys.argv[1:]))
