#!/usr/bin/env python3
"""Composes the battle music and the end-of-match stings (P4-16), with the
synthesis building blocks of tools/gen_music.py.

- battle_theme.ogg: an original, loopable piece in E minor at 132 BPM (32 bars,
  about 58 s): driving drums (low hits on every beat, snare backbeat with
  rolls), a sixteenth-note bass ostinato, power-chord pads and a brass line.
  MusicPlayer fades it in over the main theme while a fight is on.
- victory.ogg: a short brass fanfare in D major over a timpani roll.
- defeat.ogg: a short falling line in D minor over a slow drum.

Everything is synthesized here (no samples) with a fixed seed, so the music is
original, reproducible and licensed like the project's assets (CC BY-SA 4.0).
Needs numpy and ffmpeg.

Usage: python3 tools/gen_music_battle.py
"""

import os
import subprocess
import sys
import tempfile

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_music as gm  # noqa: E402  (shared synthesis helpers)

OUT_DIR = os.path.join(gm.REPO, "game", "assets", "audio", "music")
E, Fs, G, A, B, C, D = 64, 66, 67, 69, 71, 72, 74
MINOR = (0, 3, 7)
MAJOR = (0, 4, 7)
POWER = (0, 7, 12)


def brass_note(note, n, bright=9):
    t = np.arange(n) / gm.RATE
    f = gm.hz(note) * (1.0 + 0.004 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / 0.25, 0, 1))
    phase = 2 * np.pi * np.cumsum(f) / gm.RATE
    return sum(np.sin(k * phase) / (k ** 1.1) for k in range(1, bright)) * gm.adsr(n, 0.03, 0.1)


def kick():
    n = gm.samples(0.35)
    t = np.arange(n) / gm.RATE
    f = 110 * np.exp(-t * 18) + 45
    return np.sin(2 * np.pi * np.cumsum(f) / gm.RATE) * np.exp(-t * 9)


def battle():
    bpm = 132
    beat = 60.0 / bpm
    bar = 4 * beat
    bars = 32
    total = gm.samples(bars * bar)
    form = [(E, MINOR), (C, MAJOR), (A, MINOR), (B, MAJOR)] * 2 + [(G, MAJOR), (D, MAJOR), (C, MAJOR), (B, MAJOR)] \
        + [(E, MINOR), (C, MAJOR), (D, MAJOR), (B, MAJOR)]   # 16 chords x 2 bars
    drums = np.zeros(total)
    bass = np.zeros(total)
    left = np.zeros(total)
    right = np.zeros(total)
    lead = np.zeros(total)
    for b in range(bars):
        t0 = b * bar
        for k in range(4):
            gm.place(drums, t0 + k * beat, kick() * (1.0 if k % 2 == 0 else 0.8))
        gm.place(drums, t0 + beat, gm.snare(True))
        gm.place(drums, t0 + 3 * beat, gm.snare(True))
        for k in range(8):
            gm.place(drums, t0 + k * beat / 2 + beat / 4, gm.snare(False) * 0.35)
        if b % 4 == 3:   # a roll into every fourth bar
            for k in range(12):
                gm.place(drums, t0 + 3 * beat + k * beat / 12, gm.snare(False) * (0.3 + 0.06 * k))
        if b % 8 == 0:
            gm.place(drums, t0, gm.timpani() * 1.2)
    pattern = [0, 0, 12, 0, 7, 0, 12, 10, 0, 0, 12, 0, 7, 12, 10, 7]   # sixteenths
    for i, (root, chord) in enumerate(form):
        for half in range(2):
            t0 = (i * 2 + half) * bar
            for step, interval in enumerate(pattern):
                n = gm.samples(beat / 4 * 0.85)
                tone = gm.saw(gm.hz(root - 36 + interval), n, 8) * gm.adsr(n, 0.003, 0.04)
                gm.place(bass, t0 + step * beat / 4, np.tanh(tone * 2.0))
        n = gm.samples(2 * bar + 0.2)
        vl = np.zeros(n)
        vr = np.zeros(n)
        for interval in POWER:
            f = gm.hz(root - 12 + interval)
            vl += gm.saw(f * 0.996, n, 12)
            vr += gm.saw(f * 1.004, n, 12)
        env = gm.adsr(n, 0.05, 0.3)
        gm.place(left, i * 2 * bar, np.tanh(vl * env * 1.5))
        gm.place(right, i * 2 * bar, np.tanh(vr * env * 1.5))
    # Brass line over bars 8-15 and 24-31: our own motif, rising then answering.
    motif = [(B, 0, 1), (E + 12, 1, 1), (D + 12 - 12 + 12, 2, 0.5), (B, 2.5, 0.5), (A, 3, 1),
             (G, 4, 1.5), (A, 5.5, 0.5), (B, 6, 2), (E, 8, 1), (G, 9, 1), (A, 10, 1), (B, 11, 1),
             (C + 12 - 12 + 12, 12, 1.5), (B, 13.5, 0.5), (A, 14, 1), (G, 15, 1)]
    for start_bar in (8, 24):
        for rep in range(2):
            for note, at, beats in motif:
                n = gm.samples(beats * beat * 0.95)
                gm.place(lead, (start_bar + rep * 4) * bar + at * beat, brass_note(note, n))
    return mix([(drums, 0.46, 0.46), (gm.lowpass(bass, 900.0), 0.36, 0.36), (gm.lowpass(left, 2200.0), 0.30, 0.0),
                (gm.lowpass(right, 2200.0), 0.0, 0.30), (gm.lowpass(lead, 3000.0), 0.34, 0.30)], total)


def victory():
    beat = 60.0 / 100
    total = gm.samples(8.0)
    drums = np.zeros(total)
    lead = np.zeros(total)
    pad_l = np.zeros(total)
    for k in range(16):   # a timpani roll swelling into the last chord
        gm.place(drums, k * beat / 4, gm.timpani() * (0.3 + 0.04 * k))
    gm.place(drums, 4 * beat, gm.timpani() * 1.2)
    fanfare = [(D, 0, 0.75), (Fs, 0.75, 0.25), (A, 1, 1), (D + 12, 2, 1), (Fs + 12, 3, 0.5), (A + 12 - 12, 3.5, 0.5),
               (D + 12, 4, 4)]
    for note, at, beats in fanfare:
        n = gm.samples(beats * beat)
        gm.place(lead, at * beat, brass_note(note, n, 10))
    n = gm.samples(4 * beat + 2.0)
    chord = sum(gm.saw(gm.hz(D - 12 + i), n, 10) for i in MAJOR)
    gm.place(pad_l, 4 * beat, chord * gm.adsr(n, 0.1, 1.5))
    return mix([(drums, 0.45, 0.45), (gm.lowpass(lead, 3200.0), 0.42, 0.40), (gm.lowpass(pad_l, 2000.0), 0.3, 0.3)], total)


def defeat():
    beat = 60.0 / 70
    total = gm.samples(8.5)
    drums = np.zeros(total)
    lead = np.zeros(total)
    pad = np.zeros(total)
    for k in range(4):
        gm.place(drums, k * beat * 2, gm.timpani() * (1.0 - 0.15 * k))
    line = [(A, 0, 1), (G, 1, 1), (F := 65, 2, 1), (E, 3, 1), (D, 4, 4)]
    for note, at, beats in line:
        n = gm.samples(beats * beat)
        gm.place(lead, at * beat, brass_note(note, n, 6))
    n = gm.samples(8 * beat)
    chord = sum(gm.saw(gm.hz(D - 24 + i), n, 8) for i in MINOR)
    gm.place(pad, 0, chord * gm.adsr(n, 1.0, 2.0))
    return mix([(drums, 0.4, 0.4), (gm.lowpass(lead, 2000.0), 0.4, 0.38), (gm.lowpass(pad, 900.0), 0.34, 0.34)], total)


def mix(parts, total):
    left = np.zeros(total)
    right = np.zeros(total)
    for sig, gl, gr in parts:
        peak = np.max(np.abs(sig))
        sig = sig / peak if peak > 0 else sig
        left += gl * sig[:total]
        right += gr * sig[:total]
    stereo = np.tanh(np.stack([left, right], axis=1) * 1.2)
    return stereo / np.max(np.abs(stereo)) * 0.89


def encode(name, stereo, note):
    out = os.path.join(OUT_DIR, name + ".ogg")
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, name + ".wav")
        gm.write_wav(wav, stereo)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "5",
                        "-map_metadata", "-1", out], check=True)
    rel = os.path.relpath(out, gm.REPO).replace(os.sep, "/")
    gm.update_manifest([rel, "Project Zero Hour contributors", "tools/gen_music_battle.py (procedural)",
                        "CC-BY-SA-4.0", "script", note])
    print("[gen_music_battle] %s: %.1f s, %d KB" % (rel, len(stereo) / gm.RATE, os.path.getsize(out) // 1024))


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    encode("battle_theme", battle(), "music: battle theme (P4-16)")
    encode("victory", victory(), "music: victory sting (P4-16)")
    encode("defeat", defeat(), "music: defeat sting (P4-16)")


if __name__ == "__main__":
    main()
