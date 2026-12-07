#!/usr/bin/env python3
"""Generates the placeholder sound effects (P1-29) from code.

Every sound is synthesized here from noise, sine waves and envelopes, with a
fixed random seed, so the files are original, reproducible and licensed like
the rest of the project's assets (CC BY-SA 4.0). The P2-18 audio pass added
alerts, protection, jamming and acknowledgement sounds. Sound pass 2 (P4-14)
layered the weapons and explosions (a sharp crack, a body, and a tail that
echoes off the terrain) and gave each sound its own random stream; the loops,
ambience and building sounds are in tools/gen_sounds_world.py. Writes
game/assets/audio/sfx/*.wav and updates ASSET_MANIFEST.csv.

Usage: python3 tools/gen_sounds.py
"""

import csv
import os
import wave
import zlib

import numpy as np

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(REPO, "game", "assets", "audio", "sfx")
MANIFEST = os.path.join(REPO, "ASSET_MANIFEST.csv")
RATE = 22050
SEED = 20261126
RNG = np.random.default_rng(SEED)   # reseeded per sound in main(), so adding one changes no other


def _t(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def _noise(seconds):
    return RNG.uniform(-1.0, 1.0, int(RATE * seconds))


def _lowpass(x, strength):
    """One-pole low-pass; strength 0..1 (higher = darker)."""
    y = np.empty_like(x)
    acc = 0.0
    a = 1.0 - strength
    for i, v in enumerate(x):
        acc += a * (v - acc)
        y[i] = acc
    return y


def _env(seconds, attack, decay_power):
    t = _t(seconds)
    rise = np.clip(t / max(attack, 1e-4), 0.0, 1.0)
    fall = (1.0 - t / seconds) ** decay_power
    return rise * fall


def _norm(x, peak=0.85):
    m = np.max(np.abs(x))
    return x * (peak / m) if m > 0 else x


def _highpass(x, strength):
    return x - _lowpass(x, strength)


def _decay(seconds, rate):
    return np.exp(-_t(seconds) * rate)


def _delayed(x, seconds, total):
    """`x` starting `seconds` in, in a buffer `total` samples long."""
    out = np.zeros(total)
    at = int(RATE * seconds)
    n = min(len(x), total - at)
    if n > 0:
        out[at:at + n] = x[:n]
    return out


def _tail(x, delays, gain):
    """Echoes off hills and buildings: darker, quieter copies of `x`."""
    out = x.copy()
    for k, d in enumerate(delays):
        out += _delayed(_lowpass(x, 0.6 + 0.1 * k), d, len(x)) * gain * (0.6 ** k)
    return out


def _sweep(seconds, f0, f1, power=1.0):
    t = _t(seconds)
    f = f1 + (f0 - f1) * (1.0 - t / seconds) ** power
    return np.sin(2 * np.pi * np.cumsum(f) / RATE)


def _rattle(seconds, start, count, strength=0.5):
    """Debris landing: short dull clicks thinning out after `start`."""
    out = np.zeros(int(RATE * seconds))
    for _ in range(count):
        at = start + (seconds - start) * RNG.random() ** 1.8
        click = _lowpass(_noise(0.03), strength) * _decay(0.03, 160) * RNG.uniform(0.2, 1.0)
        out += _delayed(click, at, len(out))
    return out


def rifle():
    s = 0.32
    crack = _highpass(_noise(s), 0.5) * _decay(s, 140)
    body = _lowpass(_noise(s), 0.35) * _env(s, 0.002, 9.0)
    return _norm(_tail(0.7 * crack + body, [0.07, 0.15], 0.35))


def autocannon():
    s = 0.34
    crack = _highpass(_noise(s), 0.4) * _decay(s, 90)
    thump = _sweep(s, 130, 60, 2.0) * _env(s, 0.001, 6.0)
    clank = sum(np.sin(2 * np.pi * f * _t(s)) for f in (1210, 1730, 2470)) * _decay(s, 45) * 0.12
    body = _lowpass(_noise(s), 0.55) * _env(s, 0.001, 6.0)
    return _norm(_tail(0.6 * crack + 0.7 * thump + 0.6 * body + _delayed(clank, 0.04, int(RATE * s)), [0.09], 0.3))


def cannon():
    """A tank gun: a hard crack, a deep boom and a long rolling tail."""
    s = 1.4
    crack = _highpass(_noise(s), 0.3) * _decay(s, 70)
    boom = _sweep(s, 95, 34, 3.0) * _env(s, 0.002, 5.0)
    blast = _lowpass(_noise(s), 0.75) * _env(s, 0.002, 6.0)
    roll = _lowpass(_noise(s), 0.93) * _env(s, 0.06, 2.0)
    return _norm(_tail(0.55 * crack + 0.8 * boom + 0.6 * blast + 0.7 * roll, [0.28, 0.55], 0.32))


def artillery():
    """A howitzer: a heavier, slower boom with a longer echo."""
    s = 1.9
    crack = _highpass(_noise(s), 0.25) * _decay(s, 55)
    boom = _sweep(s, 70, 26, 3.0) * _env(s, 0.003, 4.0)
    blast = _lowpass(_noise(s), 0.8) * _env(s, 0.003, 5.0)
    roll = _lowpass(_noise(s), 0.95) * _env(s, 0.1, 1.8)
    return _norm(_tail(0.45 * crack + 0.9 * boom + 0.6 * blast + 0.8 * roll, [0.35, 0.8], 0.35))


def missile():
    """Ignition pop, then a rushing whoosh that fades as it flies off."""
    s = 1.0
    t = _t(s)
    pop = _highpass(_noise(s), 0.4) * _decay(s, 60) * 0.6
    rush = _lowpass(_highpass(_noise(s), 0.2), 0.45) * _env(s, 0.06, 1.6)
    tone = 0.12 * _sweep(s, 900, 420) * _env(s, 0.04, 2.0)
    return _norm(pop + rush * (1.0 - 0.3 * t / s) + tone)


def laser():
    s = 0.35
    t = _t(s)
    f = 1400 - 800 * t / s
    phase = 2 * np.pi * np.cumsum(f) / RATE
    tone = np.sin(phase) + 0.3 * np.sin(2 * phase)
    return _norm(tone * _env(s, 0.005, 2.0), 0.6)


def explosion_small():
    s = 1.0
    crack = _highpass(_noise(s), 0.35) * _decay(s, 60)
    crunch = _lowpass(_noise(s), 0.8) * _env(s, 0.003, 4.0)
    thud = _sweep(s, 80, 40, 2.0) * _env(s, 0.002, 6.0)
    return _norm(0.5 * crack + crunch + 0.6 * thud + 0.5 * _rattle(s, 0.25, 9))


def explosion_large():
    s = 2.2
    crack = _highpass(_noise(s), 0.3) * _decay(s, 45)
    sub = _sweep(s, 55, 24, 2.5) * _env(s, 0.004, 3.0)
    rumble = _lowpass(_noise(s), 0.95) * _env(s, 0.01, 1.8)
    return _norm(_tail(0.45 * crack + 0.8 * sub + rumble + 0.45 * _rattle(s, 0.35, 22), [0.4], 0.3))


def ui_click():
    s = 0.05
    t = _t(s)
    return _norm(np.sin(2 * np.pi * 1500 * t) * _env(s, 0.001, 3.0), 0.5)


def ack():
    s = 0.16
    t = _t(s)
    f = np.where(t < s / 2, 600.0, 900.0)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    return _norm(np.sin(phase) * _env(s, 0.005, 1.5), 0.45)


def build_complete():
    s = 0.45
    t = _t(s)
    f = np.select([t < 0.15, t < 0.3], [520.0, 660.0], 780.0)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    return _norm(np.sin(phase) * _env(s, 0.005, 1.2), 0.5)


# --- P2-18 additions ------------------------------------------------------

def _tones(seconds, steps, attack=0.005, decay=1.2, peak=0.5):
    """Notes in sequence: steps = [(frequency, start_seconds), ...]."""
    t = _t(seconds)
    f = np.full_like(t, steps[0][0])
    for freq, start in steps[1:]:
        f = np.where(t >= start, freq, f)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    tone = np.sin(phase) + 0.25 * np.sin(2 * phase)
    return _norm(tone * _env(seconds, attack, decay), peak)


def _chirp(seconds, f0, f1, squelch):
    """Radio acknowledgement: a squelch burst, then a short tone glide."""
    t = _t(seconds)
    f = f0 + (f1 - f0) * t / seconds
    phase = 2 * np.pi * np.cumsum(f) / RATE
    tone = np.sin(phase) * _env(seconds, 0.01, 1.5)
    burst = _lowpass(_noise(seconds), 0.3) * np.clip(1.0 - t / squelch, 0.0, 1.0) * 0.5
    return _norm(tone + burst, 0.45)


def ack_2():
    return _chirp(0.18, 700.0, 1000.0, 0.04)


def ack_3():
    return _chirp(0.2, 950.0, 650.0, 0.05)


def aps_intercept():
    """Active protection: a sharp crack and a short whoosh."""
    s = 0.4
    t = _t(s)
    crack = _noise(s) * np.exp(-t * 60.0)
    whoosh = _lowpass(_noise(s), 0.7) * _env(s, 0.02, 2.5) * 0.6
    return _norm(crack + whoosh)


def jam_static():
    """Jamming: warbling radio static."""
    s = 0.5
    t = _t(s)
    warble = 0.5 + 0.5 * np.sin(2 * np.pi * 14 * t)
    return _norm(_noise(s) * warble * _env(s, 0.02, 1.0), 0.55)


def power_alert():
    """A commander power was used: a two-tone rising alert."""
    return _tones(0.5, [(440.0, 0.0), (660.0, 0.12), (880.0, 0.24)], decay=1.0, peak=0.5)


def upgrade_complete():
    return _tones(0.6, [(523.0, 0.0), (659.0, 0.12), (784.0, 0.24), (1047.0, 0.36)], decay=1.4)


def rank_up():
    """Promotion: a short brass-like fanfare (stacked harmonics)."""
    s = 0.9
    t = _t(s)
    f = np.select([t < 0.15, t < 0.3], [392.0, 523.0], 659.0)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    brass = sum(np.sin(k * phase) / k for k in range(1, 6))
    return _norm(brass * _env(s, 0.02, 1.3), 0.5)


def strike_incoming():
    """An enemy strike was launched: a falling whistle."""
    s = 1.2
    t = _t(s)
    f = 1500.0 - 900.0 * t / s
    phase = 2 * np.pi * np.cumsum(f) / RATE
    return _norm(np.sin(phase) * _env(s, 0.1, 0.8), 0.4)


def under_attack():
    """Low two-pulse alarm when our units or buildings are lost."""
    s = 0.8
    t = _t(s)
    gate = ((t % 0.4) < 0.25).astype(float)
    tone = np.sign(np.sin(2 * np.pi * 330 * t)) * 0.4 + np.sin(2 * np.pi * 165 * t)
    return _norm(_lowpass(tone * gate, 0.5) * _env(s, 0.01, 0.6), 0.5)


# --- P4-09 additions ------------------------------------------------------

def unit_ready():
    """A unit rolled out of a factory: two quick rising pips."""
    return _tones(0.32, [(740.0, 0.0), (988.0, 0.11)], decay=1.6, peak=0.4)


SOUNDS = {
    "rifle": rifle, "autocannon": autocannon, "cannon": cannon, "artillery": artillery,
    "missile": missile, "laser": laser, "explosion_small": explosion_small,
    "explosion_large": explosion_large, "ui_click": ui_click, "ack": ack,
    "build_complete": build_complete,
    # P2-18
    "ack_2": ack_2, "ack_3": ack_3, "aps_intercept": aps_intercept, "jam_static": jam_static,
    "power_alert": power_alert, "upgrade_complete": upgrade_complete, "rank_up": rank_up,
    "strike_incoming": strike_incoming, "under_attack": under_attack,
    # P4-09
    "unit_ready": unit_ready,
}


def write_wav(path, samples):
    data = (np.clip(samples, -1.0, 1.0) * 32767).astype("<i2").tobytes()
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data)


def update_manifest(rows):
    with open(MANIFEST, newline="", encoding="utf-8") as f:
        existing = list(csv.reader(f))
    header, body = existing[0], existing[1:]
    by_path = {r[0]: r for r in body}
    for r in rows:
        by_path[r[0]] = r
    with open(MANIFEST, "w", newline="", encoding="utf-8") as f:
        out = csv.writer(f, lineterminator="\n")
        out.writerow(header)
        for p in sorted(by_path):
            out.writerow(by_path[p])


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    rows = []
    global RNG
    for name, make in SOUNDS.items():
        RNG = np.random.default_rng([SEED, zlib.crc32(name.encode())])
        path = os.path.join(OUT_DIR, name + ".wav")
        write_wav(path, make())
        rel = os.path.relpath(path, REPO).replace(os.sep, "/")
        rows.append([rel, "Project Zero Hour contributors", "tools/gen_sounds.py (procedural)",
                     "CC-BY-SA-4.0", "script", "placeholder"])
        print("[gen_sounds] %s" % rel)
    update_manifest(rows)
    print("[gen_sounds] done: %d sounds" % len(rows))


if __name__ == "__main__":
    main()
