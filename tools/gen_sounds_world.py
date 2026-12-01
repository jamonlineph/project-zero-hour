#!/usr/bin/env python3
"""Sound pass 2 (P4-14): the sounds of the world around the fighting.

- Engine loops for the vehicles nearest the camera (EngineSounds): a diesel
  with track clatter, helicopter rotor slap, a jet's roar and a drone's
  four-motor buzz.
- Ambience per biome (GameSounds.start_ambience): wind and birdsong in
  temperate maps, gusting wind and blowing sand in the desert, a cold
  whistling wind in winter.
- A superweapon-sized blast, and sounds for placing and selling buildings,
  opening a panel and a refused order.

The loops are made seamless by building every part to repeat exactly over
the loop: noise is filtered in the frequency domain (which wraps around),
pulses and chirps wrap past the end, and every tone and modulation makes a
whole number of cycles. Everything is synthesized from code with a fixed
seed per sound (original, reproducible, CC BY-SA 4.0), with the helpers of
tools/gen_sounds.py. Needs numpy.

Usage: python3 tools/gen_sounds_world.py
"""

import os
import sys
import zlib

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_sounds as gs  # noqa: E402  (shared synthesis helpers)

RATE = gs.RATE


def _band(x, lo, hi):
    """Smooth band-pass in the frequency domain; wraps around, so loops stay seamless."""
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / RATE) + 1e-3
    gain = 1.0 / (1.0 + (lo / f) ** 4) / (1.0 + (f / hi) ** 4) if lo > 0 else 1.0 / (1.0 + (f / hi) ** 4)
    return np.fft.irfft(spec * gain, len(x))


def _wrap_add(out, x, at):
    """Adds `x` into the loop `out` from sample `at`, wrapping past the end."""
    idx = (np.arange(len(x)) + at) % len(out)
    np.add.at(out, idx, x)


def _cycles(seconds, hz):
    """A whole number of cycles over the loop, as near `hz` as possible."""
    return max(1, round(hz * seconds)) / seconds


def _lfo(seconds, hz, depth, phase=0.0):
    t = gs._t(seconds)
    return 1.0 - depth * 0.5 * (1.0 + np.sin(2 * np.pi * _cycles(seconds, hz) * t + phase))


def _pulses(seconds, hz, pulse, jitter=0.0):
    out = np.zeros(int(RATE * seconds))
    count = max(1, round(hz * seconds))
    for k in range(count):
        at = int((k / count + gs.RNG.uniform(-jitter, jitter) / count) * len(out)) % len(out)
        _wrap_add(out, pulse * gs.RNG.uniform(0.75, 1.0), at)
    return out


# --- engines (2 s loops) ----------------------------------------------------

def engine_loop():
    """A diesel at a steady idle-to-cruise, with track links clattering."""
    s = 2.0
    n = int(RATE * s)
    thump = gs._lowpass(gs._noise(0.05), 0.85) * gs._decay(0.05, 70)
    firing = _band(_pulses(s, 34, thump, 0.08), 20, 400)
    rumble = _band(gs._noise(s), 30, 260)
    link = gs._highpass(gs._noise(0.025), 0.3) * gs._decay(0.025, 220)
    clatter = _band(_pulses(s, 11, link, 0.15), 900, 5000)
    out = firing / np.max(np.abs(firing)) + 0.5 * rumble / np.max(np.abs(rumble)) \
        + 0.25 * clatter / np.max(np.abs(clatter))
    return gs._norm(out[:n] * _lfo(s, 3, 0.15), 0.7)


def rotor_loop():
    """A helicopter: blade slap, a turbine whine and rushing air."""
    s = 2.0
    t = gs._t(s)
    slap = gs._lowpass(gs._noise(0.04), 0.6) * gs._env(0.04, 0.002, 4.0)
    blades = _band(_pulses(s, 17, slap, 0.02), 40, 1500)
    whine = 0.05 * (np.sin(2 * np.pi * _cycles(s, 1480) * t) + 0.5 * np.sin(2 * np.pi * _cycles(s, 2960) * t))
    air = _band(gs._noise(s), 200, 2500)
    out = blades / np.max(np.abs(blades)) + whine + 0.25 * air / np.max(np.abs(air))
    return gs._norm(out, 0.7)


def jet_loop():
    """A jet passing: a broad roar and a high, wavering whine."""
    s = 2.0
    t = gs._t(s)
    roar = _band(gs._noise(s), 60, 1800)
    hiss = _band(gs._noise(s), 2500, 8000)
    whine = np.sin(2 * np.pi * _cycles(s, 2200) * t + 2.0 * np.sin(2 * np.pi * _cycles(s, 1.5) * t))
    out = roar / np.max(np.abs(roar)) + 0.25 * hiss / np.max(np.abs(hiss)) + 0.08 * whine
    return gs._norm(out * _lfo(s, 1, 0.12), 0.7)


def drone_loop():
    """A quadcopter: four motors a few hertz apart, beating against each other."""
    s = 2.0
    t = gs._t(s)
    out = np.zeros(len(t))
    for hz in (148.0, 155.5, 163.0, 171.5):   # each from its own start, so no tick lines up
        phase = 2 * np.pi * _cycles(s, hz) * t + gs.RNG.uniform(0, 2 * np.pi)
        out += sum(np.sin(k * phase) / k for k in range(1, 7))
    air = _band(gs._noise(s), 400, 4000)
    return gs._norm(_band(out, 80, 3500) + 0.6 * air / np.max(np.abs(air)) * np.max(np.abs(out)) * 0.3, 0.6)


# --- ambience (8 s loops) ---------------------------------------------------

def _wind(s, lo, hi, gusts):
    wind = _band(gs._noise(s), lo, hi)
    wind /= np.max(np.abs(wind))
    for hz, depth, phase in gusts:
        wind *= _lfo(s, hz, depth, phase)
    return wind


def _bird(s, at, base):
    """One chirp: a quick warbling glide."""
    d = gs.RNG.uniform(0.06, 0.14)
    t = gs._t(d)
    f = base * (1.0 + 0.35 * np.sin(np.pi * t / d)) + 120.0 * np.sin(2 * np.pi * 38 * t)
    chirp = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.sin(np.pi * t / d) ** 2
    out = np.zeros(int(RATE * s))
    _wrap_add(out, chirp, int(at * RATE))
    return out


def ambience_temperate():
    s = 8.0
    out = 0.6 * _wind(s, 60, 700, [(0.125, 0.5, 0.0), (0.375, 0.3, 1.0)])
    for k in range(5):   # a few birds, in short phrases
        at = gs.RNG.uniform(0.0, s)
        base = gs.RNG.uniform(2600, 4200)
        for j in range(gs.RNG.integers(2, 5)):
            out += 0.18 * _bird(s, at + j * gs.RNG.uniform(0.12, 0.2), base * gs.RNG.uniform(0.92, 1.08))
    return gs._norm(out, 0.5)


def ambience_desert():
    s = 8.0
    wind = _wind(s, 80, 1400, [(0.125, 0.7, 0.0), (0.5, 0.35, 2.0)])
    sand = _band(gs._noise(s), 3000, 9000)
    sand = sand / np.max(np.abs(sand)) * _lfo(s, 0.125, 0.8, 0.4)
    return gs._norm(wind + 0.22 * sand, 0.5)


def ambience_winter():
    s = 8.0
    t = gs._t(s)
    wind = _wind(s, 50, 900, [(0.125, 0.6, 0.5), (0.25, 0.3, 0.0)])
    whistle_f = _cycles(s, 640) + 60.0 * np.sin(2 * np.pi * _cycles(s, 0.25) * t)
    whistle = _band(gs._noise(s) * np.sin(2 * np.pi * np.cumsum(whistle_f) / RATE), 400, 1200)
    whistle = whistle / np.max(np.abs(whistle)) * _lfo(s, 0.125, 0.9, 1.5)
    return gs._norm(wind + 0.3 * whistle, 0.5)


# --- one-shots ----------------------------------------------------------------

def explosion_huge():
    """A superweapon: a crack, a long falling sub-bass and rolling thunder."""
    s = 4.5
    crack = gs._highpass(gs._noise(s), 0.25) * gs._decay(s, 25)
    sub = gs._sweep(s, 48, 18, 2.0) * gs._env(s, 0.01, 2.0)
    roll = gs._lowpass(gs._noise(s), 0.96) * gs._env(s, 0.05, 1.2) * _lfo(s, 1.3, 0.5)
    return gs._norm(gs._tail(0.4 * crack + sub + 1.2 * roll + 0.4 * gs._rattle(s, 0.6, 40), [0.6, 1.3], 0.35))


def building_placed():
    """Ground broken for a building: a heavy thud, two clanks and a ratchet."""
    s = 0.75
    thud = gs._sweep(s, 90, 45, 2.0) * gs._env(s, 0.002, 7.0)
    clank = sum(np.sin(2 * np.pi * f * gs._t(0.25)) for f in (870, 1390, 2110)) * gs._decay(0.25, 30) * 0.25
    n = int(RATE * s)
    ratchet = np.zeros(n)
    for k in range(6):
        ratchet += gs._delayed(gs._highpass(gs._noise(0.015), 0.4) * gs._decay(0.015, 300) * 0.4, 0.4 + k * 0.045, n)
    return gs._norm(thud + gs._delayed(clank, 0.08, n) + gs._delayed(clank * 0.8, 0.24, n) + ratchet, 0.6)


def building_sold():
    """A building packed up: a falling whir and a clatter."""
    s = 0.85
    whir = gs._lowpass(np.sign(gs._sweep(s, 520, 140)), 0.7) * gs._env(s, 0.02, 1.5)
    return gs._norm(0.6 * whir + 0.6 * gs._rattle(s, 0.3, 10, 0.3), 0.55)


def ui_open():
    """A panel or the placement ghost opens: a short rising swish and a tick."""
    s = 0.18
    t = gs._t(s)
    swish = gs._highpass(gs._noise(s), 0.3) * np.sin(np.pi * t / s) ** 2 * 0.4
    tick = np.sin(2 * np.pi * 2200 * t) * gs._decay(s, 90)
    return gs._norm(gs._lowpass(swish, 0.2) + gs._delayed(tick, 0.1, len(t)), 0.4)


def ui_error():
    """An order that can't be carried out: two low buzzes."""
    s = 0.32
    t = gs._t(s)
    buzz = np.sign(np.sin(2 * np.pi * 185 * t)) * (((t % 0.16) < 0.09).astype(float))
    return gs._norm(gs._lowpass(buzz, 0.55) * gs._env(s, 0.005, 0.8), 0.45)


SOUNDS = {
    "engine_loop": engine_loop, "rotor_loop": rotor_loop, "jet_loop": jet_loop, "drone_loop": drone_loop,
    "ambience_temperate": ambience_temperate, "ambience_desert": ambience_desert,
    "ambience_winter": ambience_winter, "explosion_huge": explosion_huge,
    "building_placed": building_placed, "building_sold": building_sold, "ui_open": ui_open, "ui_error": ui_error,
}


def main():
    os.makedirs(gs.OUT_DIR, exist_ok=True)
    rows = []
    for name, make in SOUNDS.items():
        gs.RNG = np.random.default_rng([gs.SEED, zlib.crc32(name.encode())])
        path = os.path.join(gs.OUT_DIR, name + ".wav")
        gs.write_wav(path, make())
        rel = os.path.relpath(path, gs.REPO).replace(os.sep, "/")
        loop = name.endswith("_loop") or name.startswith("ambience_")
        rows.append([rel, "Project Zero Hour contributors", "tools/gen_sounds_world.py (procedural)",
                     "CC-BY-SA-4.0", "script", "seamless loop (P4-14)" if loop else "placeholder (P4-14)"])
        print("[gen_sounds_world] %s" % rel)
    gs.update_manifest(rows)
    print("[gen_sounds_world] done: %d sounds" % len(rows))


if __name__ == "__main__":
    main()
