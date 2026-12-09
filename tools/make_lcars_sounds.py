#!/usr/bin/env python3
"""
make_lcars_sounds.py

Synthesizes the LCARS key and notification sounds used by LCARSterm.

All sounds are generated from scratch out of simple sine tones. No samples
from other sources are used. The tone parameters below (pitch, duration,
volume) can be tweaked freely.

Usage:
    python3 tools/make_lcars_sounds.py src/sounds

The generated files are part of the repository, so the build itself does
not need Python. Run this script again after changing a sound.

Requires: numpy
"""

import os
import sys
import wave

import numpy as np

SAMPLE_RATE = 48000


# ---------------------------------------------------------------------------
# Building blocks
# ---------------------------------------------------------------------------

def tone(freqs, dur_ms, amp=1.0, attack_ms=3.0, release_ms=6.0):
    """One tone segment.

    freqs: list of (frequency_hz, relative_level) or plain frequencies.
    """
    n = int(SAMPLE_RATE * dur_ms / 1000.0)
    t = np.arange(n) / SAMPLE_RATE
    y = np.zeros(n)
    for f in freqs:
        if isinstance(f, (tuple, list)):
            f, level = f
        else:
            level = 1.0
        y += level * np.sin(2 * np.pi * f * t)
    # envelope
    env = np.ones(n)
    a = min(n, int(SAMPLE_RATE * attack_ms / 1000.0))
    r = min(n, int(SAMPLE_RATE * release_ms / 1000.0))
    if a > 0:
        env[:a] = np.linspace(0.0, 1.0, a)
    if r > 0:
        env[-r:] *= np.linspace(1.0, 0.0, r)
    return amp * y * env


def sequence(events, total_ms=None):
    """Mix a list of (start_ms, segment) into one signal."""
    end = max(int(SAMPLE_RATE * s / 1000.0) + len(seg) for s, seg in events)
    if total_ms is not None:
        end = max(end, int(SAMPLE_RATE * total_ms / 1000.0))
    out = np.zeros(end)
    for start_ms, seg in events:
        i = int(SAMPLE_RATE * start_ms / 1000.0)
        out[i:i + len(seg)] += seg
    return out


def steps(table, attack_ms=1.5, release_ms=2.5):
    """Tone sequence from a table of (start_ms, dur_ms, freqs, amp)."""
    return sequence([(s, tone(f, d, a, attack_ms, release_ms))
                     for s, d, f, a in table])


def warble(f_a, f_b, dur_ms, rate_hz, amp=1.0, harmonics=(), attack_ms=3.0,
           release_ms=8.0, softness=0.25):
    """Tone switching between f_a and f_b rate_hz times per second.

    Phase-continuous, so there are no clicks. softness 0 = hard switching,
    1 = pure sine vibrato. harmonics: list of (multiple, level).
    """
    n = int(SAMPLE_RATE * dur_ms / 1000.0)
    t = np.arange(n) / SAMPLE_RATE
    lfo = np.sin(2 * np.pi * rate_hz * t)
    if softness < 1.0:
        k = 1.0 / max(softness, 0.01)
        lfo = np.tanh(k * lfo) / np.tanh(k)
    f = (f_a + f_b) / 2.0 + (f_b - f_a) / 2.0 * lfo
    phase = 2 * np.pi * np.cumsum(f) / SAMPLE_RATE
    y = np.sin(phase)
    for mult, level in harmonics:
        y += level * np.sin(mult * phase)
    env = np.ones(n)
    a = min(n, int(SAMPLE_RATE * attack_ms / 1000.0))
    r = min(n, int(SAMPLE_RATE * release_ms / 1000.0))
    if a > 0:
        env[:a] = np.linspace(0.0, 1.0, a)
    if r > 0:
        env[-r:] *= np.linspace(1.0, 0.0, r)
    return amp * y * env


def chatter(palette, dur_ms, seed, step_ms=(8, 12, 16, 24), amp=(0.5, 1.0)):
    """Random but reproducible sequence of short tones ("computer working").

    palette: frequencies to choose from. seed: fixed, so the result is
    always the same.
    """
    rng = np.random.default_rng(seed)
    table = []
    t = 0
    last = None
    while t < dur_ms:
        f = rng.choice(palette)
        while f == last and len(palette) > 1:
            f = rng.choice(palette)
        last = f
        d = int(rng.choice(step_ms))
        table.append((t, d, [float(f)], float(rng.uniform(*amp))))
        t += d
    return steps(table)


def room(y, delay_ms=23.0, feedback=0.35, taps=6, level=0.25):
    """Very small 'room' tail: a few decaying echoes, slightly smeared."""
    d = int(SAMPLE_RATE * delay_ms / 1000.0)
    out = np.concatenate([y, np.zeros(d * taps)])
    echo = np.zeros_like(out)
    g = level
    for k in range(1, taps + 1):
        echo[k * d:k * d + len(y)] += g * y
        g *= feedback
    # soften the echoes a bit (simple moving-average low pass)
    kernel = np.ones(8) / 8.0
    echo = np.convolve(echo, kernel, mode="same")
    return out + echo


def finish(y, peak=0.85, lead_ms=5.0):
    """Normalize, add a little silence in front, trim trailing silence."""
    y = np.concatenate([np.zeros(int(SAMPLE_RATE * lead_ms / 1000.0)), y])
    m = np.max(np.abs(y))
    if m > 0:
        y = y / m * peak
    nz = np.nonzero(np.abs(y) > 1e-4)[0]
    if len(nz):
        y = y[:nz[-1] + int(SAMPLE_RATE * 0.005)]
    return y


def write_wav(path, y):
    data = np.clip(y, -1.0, 1.0)
    data = (data * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SAMPLE_RATE)
        w.writeframes(data.tobytes())


# ---------------------------------------------------------------------------
# Sound definitions
# ---------------------------------------------------------------------------

def keyok2():
    # standard key press: single clear beep ~2.05 kHz
    y = tone([(2050, 1.0), (4100, 0.2)], 65, attack_ms=4, release_ms=12)
    return room(y, level=0.06)


def keyok3():
    # brighter key press: ~1.53 kHz tone, strong 2nd and 3rd harmonic
    y = tone([(1533, 0.3), (3066, 1.0), (4600, 0.6)], 55,
             attack_ms=4, release_ms=10)
    return room(y, level=0.12)


def sound_214_1():
    # list selection: single beep ~2.84 kHz
    y = tone([(2842, 1.0), (1895, 0.09)], 70, attack_ms=4, release_ms=12)
    return room(y, level=0.04)


def single_scroll():
    # very short tick for scrolling
    return tone([(3865, 1.0), (5965, 0.8)], 24, attack_ms=1, release_ms=14)


def sound_206():
    # computer "chatter": fast sequence of short tones
    table = [
        # start, dur, freqs, amp
        (0,   12, [(2540, 1.0), (4050, 0.5)], 0.9),
        (12,  20, [(2340, 1.0), (4320, 0.5)], 1.0),
        (32,  10, [(4040, 1.0), (2500, 0.6)], 0.9),
        (42,   8, [(2660, 1.0), (1955, 0.5)], 0.6),
        (60,   8, [3090], 0.5),
        (68,  16, [1296], 0.6),
        (84,  16, [(525, 1.0), (3105, 0.6)], 0.7),
        (100, 24, [(1295, 1.0), (3110, 0.6)], 0.8),
        (124, 30, [(528, 1.0), (1290, 0.4)], 0.8),
        (155, 24, [4160], 0.35),
        (179,  8, [(2580, 1.0), (5960, 0.4)], 0.25),
        (191, 16, [1040], 0.3),
        (207, 24, [2583], 0.3),
        (231, 32, [1050], 0.35),
        (263, 24, [(3694, 1.0), (4728, 0.7)], 0.25),
        (287, 20, [4724], 0.25),
    ]
    return room(steps(table), level=0.1)


def denybeep4():
    # "denied": short rising chatter, then a buzzing low two-tone
    table = [
        (0,   48, [(1900, 1.0), (3800, 0.3)], 0.4),
        (48,  12, [3067], 0.4),
        (60,  16, [1910], 0.55),
        (76,  20, [3044], 0.9),
        (96,  20, [1898], 0.35),
        (116, 80, [2648], 1.0),
        (200, 44, [(800, 1.0), (2004, 0.5)], 0.4),
        (244, 16, [(1972, 1.0), (816, 0.5)], 0.3),
    ]
    head = steps(table)
    # low part: 1.5 kHz and 0.6 kHz alternating quickly, then together
    tail_events = []
    t = 0.0
    for k in range(18):
        f = 1500 if k % 2 == 0 else 600
        tail_events.append((t, tone([f], 14, 0.3, 1.5, 2.5)))
        t += 12
    trill = sequence(tail_events)
    chord = tone([(600, 1.0), (1490, 0.55)], 330, 0.5,
                 attack_ms=8, release_ms=40)
    y = sequence([(0, head), (260, trill), (480, chord)])
    return room(y, level=0.1)


def keyok1():
    # key press variant: ~2.74 kHz with bright overtone, short dip
    f = [(2740, 1.0), (4730, 0.9), (2470, 0.5)]
    y = sequence([(0, tone(f, 20, 0.95, 3, 3)), (24, tone(f, 68, 1.0, 3, 12))])
    return room(y, level=0.06)


def sound_203():
    # three short low beeps ~1.26 kHz with a slight buzz
    def b(d):
        return warble(1140, 1390, d, 130, softness=1.0, attack_ms=4, release_ms=10)
    y = sequence([(0, b(50)), (80, 0.95 * b(45)), (156, 0.8 * b(45))])
    return room(y, level=0.1)


def sound_204(variant=0):
    # beep, short chatter, then a high warble with a low tone underneath
    head = steps([
        (0,  36, [2650], 1.0),
        (36, 8,  [(5750, 1.0), (2670, 0.9)], 0.45),
        (44, 12, [(1930, 1.0), (5930, 0.5)], 0.25),
        (56, 8,  [(4710, 1.0), (1960, 0.6)], 0.33),
        (64, 24, [(3040, 1.0), (4720, 0.9), (1890, 0.9)], 0.9),
        (88, 8,  [1920], 0.27),
        (96, 20, [(3030, 1.0), (1960, 0.9)], 0.4),
        (116, 20, [1920], 0.22),
        (136, 40, [(3750, 1.0), (6560, 0.9), (1890, 0.8)], 0.45),
    ])
    wl = 200 if variant == 0 else 190
    w = warble(3700, 4010, wl, 120, 0.5, attack_ms=4, release_ms=20)
    low = tone([1900], wl, 0.3, 4, 20)
    end = tone([(4620, 1.0), (1900, 0.6)], 20, 0.5, 2, 8)
    y = sequence([(0, head), (176, w), (176, low), (176 + wl - 4, end)])
    return room(y, level=0.1)


def sound_205():
    # beep, then fast alternation between two bright tones
    hi = [(3870, 1.0), (5960, 0.75)]
    lo = [(2460, 1.0), (1230, 0.6)]
    table = [
        (0,   64, [(2530, 1.0), (1290, 0.7)], 1.0),
        (64,  8,  hi, 0.8), (72, 16, lo, 0.5),
        (88,  16, hi, 0.8), (104, 24, lo, 0.65),
        (128, 12, hi, 0.85), (140, 20, lo, 0.75),
        (160, 8,  hi, 0.8), (168, 20, lo, 0.5),
        (223, 20, hi, 0.9), (243, 12, lo, 0.4),
        (255, 16, hi, 0.9), (271, 8, lo, 0.2),
        (279, 20, hi, 0.9), (307, 20, hi, 0.9),
    ]
    return room(steps(table), level=0.1)


def sound_207():
    # short beep ~3.1 kHz, rich in overtones
    y = tone([(1550, 0.4), (3100, 1.0), (4590, 0.7)], 50, attack_ms=3, release_ms=10)
    return room(y, level=0.08)


def sound_211():
    # beep, mid-tone chatter, then a low buzz
    head = steps([
        (0,   44, [2610], 1.0),
        (84,  20, [(1220, 1.0), (1340, 0.6)], 0.6),
        (104, 40, [(2610, 1.0), (1220, 0.7)], 0.7),
        (192, 48, [1230], 0.5),
    ])
    mid = chatter([530, 960, 1040], 150, seed=211, step_ms=(8, 12, 16), amp=(0.2, 0.5))
    buzz = warble(200, 220, 420, 25, 0.45, harmonics=[(2, 0.5), (3, 0.3)],
                  attack_ms=20, release_ms=200, softness=1.0)
    y = sequence([(0, head), (144, mid), (300, buzz)])
    return room(y, level=0.08)


def sound_213():
    # longer computer sequence with a repeating pattern
    intro = steps([
        (0,   20, [2930], 0.4), (20, 32, [5200], 0.5), (56, 20, [2720], 0.7),
        (80,  40, [(6950, 1.0), (3460, 0.8)], 0.1),
        (124, 52, [(5280, 1.0), (3670, 0.6)], 0.8),
        (176, 28, [(1630, 1.0), (5310, 0.6)], 0.6),
        (204, 12, [2750], 0.9), (216, 12, [1790], 0.5),
    ])
    pattern = [(0, 20, [2460], 0.85), (20, 8, [4110], 1.0), (28, 12, [2680], 0.9),
               (40, 16, [(3480, 1.0), (2700, 0.6)], 0.25)]
    rep = []
    for k in range(5):
        rep += [(235 + 60 * k + s, d, f, a) for s, d, f, a in pattern]
    mid = steps(rep + [(515, 44, [3080], 0.8), (559, 84, [4730], 0.3)])
    pat2 = [(0, 8, [4730], 0.35), (8, 8, [(4360, 1.0), (2850, 0.7)], 0.25),
            (16, 12, [5300], 0.3)]
    rep2 = []
    for k in range(12):
        rep2 += [(660 + 28 * k + s, d, f, a * (0.8 + 0.02 * k)) for s, d, f, a in pat2]
    y = sequence([(0, intro), (0, mid), (0, steps(rep2))])
    return room(y, level=0.1)


def sound_231():
    # long "processing" sound: tones, then a mid-range chatter
    head = steps([
        (0,   28, [(540, 1.0), (480, 0.6)], 0.3),
        (32,  28, [3300], 0.4),
        (96,  36, [1520], 0.4),
        (156, 40, [(1510, 1.0), (1670, 0.5)], 1.0),
    ])
    w = warble(2410, 2520, 200, 25, 0.35, softness=0.2, attack_ms=5, release_ms=10)
    mid = steps([(0, 20, [1540], 0.3), (28, 20, [1200], 0.3), (48, 36, [1520], 0.5)])
    ch = chatter([530, 1210, 2410, 1210], 380, seed=231, step_ms=(4, 8, 12),
                 amp=(0.2, 0.35))
    ch2 = chatter([1000, 1210, 1310], 250, seed=232, step_ms=(4, 8, 12, 16),
                  amp=(0.15, 0.3))
    y = sequence([(0, head), (196, w), (403, mid), (491, ch), (871, ch2)])
    return room(y, level=0.1)


def keyok6():
    # high double-tone with a low partial, then alternating high tones
    table = [
        (0,  12, [(4410, 1.0), (980, 0.6)], 0.9),
        (12, 12, [(1610, 1.0), (4410, 0.6)], 0.9),
        (28, 12, [(4410, 1.0), (980, 0.6)], 1.0),
        (40, 12, [(1700, 1.0), (1000, 0.6)], 0.9),
        (52, 12, [1000], 0.5),
        (64, 84, [(4410, 1.0), (990, 0.6)], 0.7),
        (152, 88, [(3160, 1.0), (4750, 0.7)], 0.5),
        (252, 50, [(4390, 1.0), (3930, 0.6)], 0.6),
        (316, 88, [(4420, 1.0), (3960, 0.6)], 0.6),
        (404, 28, [(3160, 1.0), (4730, 0.7)], 0.5),
        (432, 36, [4320], 0.6),
        (468, 28, [(3150, 1.0), (4750, 0.7)], 0.5),
        (496, 36, [4340], 0.6),
        (532, 28, [(3180, 1.0), (4730, 0.7)], 0.5),
        (572, 56, [(4400, 1.0), (3940, 0.6)], 0.6),
    ]
    return room(steps(table, 2, 4), level=0.12)


def computerbeep_3():
    # soft high blip, then a long ~1.2 kHz tone that ends in a warble
    y = sequence([
        (0, tone([(1790, 1.0), (1970, 0.6)], 70, 0.35, 5, 10)),
        (74, tone([1210], 284, 1.0, 4, 2)),
        (356, warble(1185, 1245, 76, 62, 1.0, attack_ms=1, release_ms=14)),
    ])
    return room(y, level=0.1)


def computerbeep_4():
    # two rising two-step beeps
    def b():
        return steps([(0, 16, [(2090, 1.0), (2300, 0.5)], 0.9),
                      (16, 52, [(3110, 1.0), (2070, 0.5)], 1.0),
                      (68, 8, [(2890, 1.0), (2240, 0.6)], 0.4)])
    return room(sequence([(0, b()), (116, b())]), level=0.08)


def computerbeep_7():
    # beep, high shimmer, a busy tone pattern that gets louder, then a
    # high whistle (~10 kHz) and the shimmer again. Tones switch hard
    # (no soft fades), which gives the slightly gritty character.
    def shimmer(d, amp):
        return warble(7250, 8300, d, 30, amp, softness=0.1, attack_ms=2, release_ms=4)

    def ramp(t, t0, t1, a0, a1):
        return a0 + (a1 - a0) * min(max((t - t0) / (t1 - t0), 0.0), 1.0)

    hard = dict(attack_ms=0.3, release_ms=0.3)
    ev = []
    # part 1 (260..560 ms): low and high tone alternate every 8 ms,
    # the middle tone joins in now and then
    t = 260
    k = 0
    while t < 560:
        a = ramp(t, 260, 560, 0.4, 0.6)
        f = 1440 if k % 2 == 0 else 6410
        ev.append((t, tone([f], 8, a, **hard)))
        if k % 5 == 3:
            ev.append((t, tone([4428], 10, 0.5 * a, **hard)))
        t += 8
        k += 1
    # part 2 (560..1100 ms): high tone held, middle tone pulsing on top
    t = 560
    while t < 1100:
        a = ramp(t, 560, 1060, 0.55, 1.0)
        ev.append((t, tone([6410], 26, a, **hard)))
        ev.append((t, tone([4428], 12, 0.85 * a, **hard)))
        ev.append((t + 12, tone([4428], 14, 0.45 * a, **hard)))
        t += 26
    # part 3: short mid tone, then a high whistle with small pulses
    ev.append((1100, tone([(6410, 1.0), (4428, 0.6)], 40, 0.6, 0.3, 3)))
    ev.append((1140, tone([(2000, 1.0), (9960, 0.6)], 22, 0.7, 0.5, 1)))
    t = 1160
    while t < 1460:
        ev.append((t, tone([9960], 40, 0.55, 3, 6)))
        t += 40
    for tb in (1266, 1324, 1386):
        ev.append((tb, tone([840], 10, 0.5, 1, 3)))
    y = sequence([
        (94, tone([(3130, 1.0), (4570, 0.5)], 44, 1.0, 3, 6)),
        (138, shimmer(118, 0.5)),
        (0, sequence(ev)),
        (1460, shimmer(45, 0.5)),
    ])
    return room(y, level=0.06)


def computerbeep_8():
    # busy computer chatter over a wide frequency range
    a = chatter([1270, 2310, 4900, 5700, 6740], 300, seed=8, step_ms=(4, 8, 12, 16),
                amp=(0.6, 0.9))
    b = steps([(0, 12, [3050], 1.0), (12, 12, [(5700, 1.0), (6690, 0.9)], 1.0),
               (24, 12, [520], 0.7), (36, 8, [3050], 0.8), (44, 16, [3080], 0.8),
               (60, 28, [(520, 1.0), (570, 0.6)], 0.8),
               (88, 28, [(4080, 1.0), (7650, 0.5)], 0.5),
               (116, 32, [7710], 0.6), (148, 20, [11120], 0.4),
               (168, 24, [7450], 0.5), (192, 12, [4940], 0.6),
               (204, 20, [3900], 0.3), (224, 36, [4910], 0.5)])
    y = sequence([(40, a), (292, b)])
    return room(y, level=0.08)


def computerbeep_41():
    # quick chatter followed by a descending/ascending ladder of tones
    table = [
        (0,   56, [2000], 0.25),
        (60,  12, [2290], 0.8), (72, 24, [1250], 0.9), (96, 12, [5810], 1.0),
        (108, 16, [2300], 0.8), (124, 12, [5790], 0.9), (136, 4, [2270], 0.7),
        (140, 20, [510], 0.9),
        (160, 28, [4040], 0.8), (188, 28, [7570], 0.6),
        (216, 28, [2510], 0.5), (244, 28, [1020], 0.4),
        (272, 28, [4550], 0.3), (300, 36, [10080], 0.3),
    ]
    return room(steps(table), level=0.1)


def computerbeep_70():
    # low warbling tone, then a higher warbling tone (two parts)
    lo = warble(370, 410, 270, 40, 1.0, harmonics=[(2, 0.2)], attack_ms=4,
                release_ms=6, softness=0.3)
    hi1 = warble(560, 670, 72, 40, 1.0, harmonics=[(2, 0.2)], softness=0.3)
    hi2 = warble(550, 670, 72, 40, 1.0, harmonics=[(2, 0.2)], softness=0.3)
    return room(sequence([(0, lo), (280, hi1), (380, hi2)]), level=0.08)


def computerbeep_71():
    # low warble rising into a longer higher warble
    lo = warble(370, 410, 116, 40, 1.0, harmonics=[(2, 0.2)], softness=0.3)
    hi = warble(550, 670, 400, 40, 0.9, harmonics=[(2, 0.2)], softness=0.3,
                release_ms=10)
    return room(sequence([(0, lo), (116, hi)]), level=0.08)


def computerbeep_74():
    # long ~1.25 kHz tone, then a lower warble
    y = sequence([
        (0, tone([(1250, 1.0), (1120, 0.4)], 284, 1.0, 4, 3)),
        (280, warble(830, 880, 270, 30, 0.8, attack_ms=2, release_ms=30)),
    ])
    return room(y, level=0.08)


def computerbeep_75():
    # lower tone, higher tone, then a warble
    y = sequence([
        (0, tone([(850, 1.0), (760, 0.4)], 270, 0.8, 8, 3)),
        (268, tone([(1250, 1.0), (1130, 0.4)], 128, 1.0, 2, 3)),
        (394, warble(830, 880, 170, 30, 0.8, attack_ms=2, release_ms=30)),
    ])
    return room(y, level=0.08)


def endcredits():
    # confirmation: bright chord, steps, a long tone and a closing chord
    table = [
        (0,   76, [(2740, 1.0), (4850, 0.7)], 0.5),
        (76,  36, [(2100, 1.0), (1790, 0.6)], 0.65),
        (128, 56, [(2730, 1.0), (2110, 0.6)], 0.3),
        (184, 20, [(3330, 1.0), (2680, 0.6)], 0.5),
        (204, 68, [(2740, 1.0), (4840, 0.7)], 0.45),
    ]
    y = sequence([
        (0, steps(table)),
        (272, tone([3320], 296, 0.5, 4, 8)),
        (572, tone([(2120, 1.0), (1780, 0.8)], 172, 1.0, 4, 40)),
    ])
    return room(y, level=0.1)


def alert09():
    # timer alarm: the pitch "spins up" from ~1.15 kHz to ~2.03 kHz within
    # a quarter second, all the time trilling with short dips downwards
    # (~20 % lower). After that: steady trill, then a slow fade out.
    dur_s = 2.1
    n = int(SAMPLE_RATE * dur_s)
    t = np.arange(n) / SAMPLE_RATE
    # main pitch: glide up, mostly in the first 0.25 s
    glide = np.interp(t, [0.0, 0.04, 0.10, 0.17, 0.24, 0.27, 9.0],
                         [1150, 1250, 1360, 1470, 1490, 2030, 2030])
    # a little nervous jitter at the very start
    rng = np.random.default_rng(9)
    jitter = np.repeat(rng.uniform(-90, 90, n // 96 + 1), 96)[:n]
    jitter *= np.clip(1.0 - t / 0.12, 0.0, 1.0)
    # trill: every 24 ms a 7 ms dip down to ~81 %
    period = 0.024
    dip = (np.mod(t, period) > 0.017).astype(float)
    dip = np.convolve(dip, np.ones(24) / 24.0, mode="same")   # tiny smoothing
    f = (glide + jitter) * (1.0 - 0.19 * dip)
    phase = 2 * np.pi * np.cumsum(f) / SAMPLE_RATE
    y = np.sin(phase) + 0.08 * np.sin(2 * phase)
    # volume: quick start, slight pulsing in the first part, fade at the end
    env = np.interp(t, [0.0, 0.02, 0.06, 0.10, 0.13, 0.18, 0.21, 9.0],
                       [0.0, 0.3, 0.8, 0.6, 0.4, 0.7, 0.8, 0.8])
    env *= 1.0 - 0.15 * dip
    d0 = 1.05
    env = np.where(t > d0, env * np.exp(-(t - d0) * 4.5), env)
    env[-int(SAMPLE_RATE * 0.02):] *= np.linspace(1, 0, int(SAMPLE_RATE * 0.02))
    return room(y * env, level=0.1)


SOUNDS = {
    "keyok1.wav": keyok1,
    "keyok2.wav": keyok2,
    "keyok3.wav": keyok3,
    "keyok6.wav": keyok6,
    "single_scroll.wav": single_scroll,
    "203.wav": sound_203,
    "204.wav": sound_204,
    "205.wav": sound_205,
    "206.wav": sound_206,
    "207.wav": sound_207,
    "208.wav": lambda: sound_204(variant=1),
    "211.wav": sound_211,
    "213.wav": sound_213,
    "214_1.wav": sound_214_1,
    "231.wav": sound_231,
    "computerbeep_3.wav": computerbeep_3,
    "computerbeep_4.wav": computerbeep_4,
    "computerbeep_7.wav": computerbeep_7,
    "computerbeep_8.wav": computerbeep_8,
    "computerbeep_41.wav": computerbeep_41,
    "computerbeep_70.wav": computerbeep_70,
    "computerbeep_71.wav": computerbeep_71,
    "computerbeep_74.wav": computerbeep_74,
    "computerbeep_75.wav": computerbeep_75,
    "denybeep4.wav": denybeep4,
    "endcredits.wav": endcredits,
    "alert09.wav": alert09,
}


def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "src/sounds"
    os.makedirs(out_dir, exist_ok=True)
    for name, func in SOUNDS.items():
        path = os.path.join(out_dir, name)
        write_wav(path, finish(func()))
        print("written:", path)


if __name__ == "__main__":
    main()
