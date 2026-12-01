#!/usr/bin/env python3
"""Generates the spoken lines (P4-15): the announcer and each faction's unit
replies, as military radio traffic.

Speech comes from espeak-ng (formant synthesis: rules, not recordings or an
AI model, and no MBROLA voices), then a radio filter: a narrow telephone band,
a little drive, a squelch burst before and a click after, and faint static.
Every line is our own wording; none comes from another game. The output is
ours, licensed like the rest of the game's assets (CC-BY-SA-4.0).

Writes game/assets/audio/voice/*.ogg with their ASSET_MANIFEST.csv rows, and
game/src/view/voice_lines.gd (line id -> text, for subtitles; code, so it is
always exported).
Needs espeak-ng, ffmpeg and numpy.

    python3 tools/gen_voices.py
"""

import csv
import json
import os
import subprocess
import tempfile
import wave

import numpy as np

REPO = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT_DIR = os.path.join(REPO, "game", "assets", "audio", "voice")
MANIFEST = os.path.join(REPO, "ASSET_MANIFEST.csv")
rng = np.random.default_rng(20261201)

# espeak-ng voice, words per minute, pitch (0-99), radio band (low Hz, high Hz)
VOICES = {
    "announcer": ("en-us+f3", 150, 52, (250, 3800)),
    "us": ("en-us+m3", 168, 38, (320, 3200)),
    "ae": ("en+m5", 172, 46, (340, 3300)),
    "kp": ("en+m7", 156, 30, (300, 2900)),
    "eu": ("en-gb+m2", 162, 42, (330, 3400)),
}

# The command network's announcements (event id -> line).
ANNOUNCER = {
    "base_attack": "Warning. Hostile fire on our base.",
    "units_attack": "Our forces are taking fire.",
    "unit_ready": "Unit deployed.",
    "build_complete": "Construction finished.",
    "low_power": "Power grid overloaded.",
    "superweapon_detected": "Alert. Enemy strike weapon detected.",
    "strike_incoming": "Incoming strike. Take cover.",
    "rank_up": "Promotion received. New command powers available.",
    "research_done": "Research complete.",
    "structure_lost": "We lost a structure.",
    "hero_ready": "Field commander deployed.",
    "victory": "Victory. The field is ours.",
    "defeat": "Defeat. All units, withdraw.",
}

# Each faction's replies when selected, sent to move, or sent to attack.
REPLIES = {
    "us": {
        "select": ["Standing by.", "Sensors up. Ready.", "Go ahead, command."],
        "move": ["Moving out.", "Roger, relocating.", "On the way."],
        "attack": ["Engaging.", "Target locked.", "Weapons free."],
    },
    "ae": {
        "select": ["Ready for tasking.", "Awaiting your orders.", "At your service."],
        "move": ["Moving.", "Understood. En route.", "Proceeding now."],
        "attack": ["Attacking.", "Target in sight.", "Striking now."],
    },
    "kp": {
        "select": ["Unit ready.", "At your command.", "Orders?"],
        "move": ["Advancing.", "Moving forward.", "At once."],
        "attack": ["Open fire!", "Destroy them!", "Firing now!"],
    },
    "eu": {
        "select": ["Affirmative. Ready.", "Coalition unit standing by.", "Listening."],
        "move": ["Moving to position.", "Copy. On the move.", "Relocating."],
        "attack": ["Engaging target.", "Contact. Firing.", "Weapons hot."],
    },
}


def speak(text, voice):
    name, wpm, pitch, _band = VOICES[voice]
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        path = tmp.name
    subprocess.run(["espeak-ng", "-v", name, "-s", str(wpm), "-p", str(pitch), "-w", path, text], check=True)
    with wave.open(path, "rb") as w:
        rate = w.getframerate()
        data = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float64) / 32768.0
    os.unlink(path)
    return data, rate


def radio(signal, rate, band):
    """Telephone band, drive, squelch burst, click and static."""
    lo, hi = band
    spec = np.fft.rfft(signal)
    freqs = np.fft.rfftfreq(signal.size, 1.0 / rate)
    gain = np.clip((freqs - lo * 0.7) / (lo * 0.3), 0, 1) * np.clip((hi * 1.25 - freqs) / (hi * 0.25), 0, 1)
    voice = np.fft.irfft(spec * gain, n=signal.size)
    voice = np.tanh(voice * 3.2) / np.tanh(3.2)          # radio drive
    burst = int(rate * 0.07)
    hiss = rng.standard_normal(burst) * np.linspace(0.35, 0.0, burst)
    tail = np.zeros(int(rate * 0.06))
    tail[:40] = np.linspace(0.5, 0.0, 40)                   # key-up click
    out = np.concatenate([hiss, voice, tail])
    out += rng.standard_normal(out.size) * 0.012            # faint static under it all
    return out / max(np.abs(out).max(), 1e-9) * 0.8


def write_ogg(name, data, rate):
    os.makedirs(OUT_DIR, exist_ok=True)
    pcm = (np.clip(data, -1, 1) * 32767).astype(np.int16)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        wav_path = tmp.name
    with wave.open(wav_path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(pcm.tobytes())
    out = os.path.join(OUT_DIR, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "3", out], check=True)
    os.unlink(wav_path)
    return os.path.relpath(out, REPO).replace(os.sep, "/")


def lines():
    """(file name, voice, text) for every line."""
    out = [("announcer_" + k, "announcer", v) for k, v in ANNOUNCER.items()]
    for faction, kinds in REPLIES.items():
        for kind, texts in kinds.items():
            for i, text in enumerate(texts):
                out.append(("%s_%s_%d" % (faction, kind, i + 1), faction, text))
    return out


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
    rows = []
    texts = {}
    source = "tools/gen_voices.py (espeak-ng formant synthesis, radio filter)"
    for name, voice, text in lines():
        data, rate = speak(text, voice)
        rel = write_ogg(name, radio(data, rate, VOICES[voice][3]), rate)
        rows.append([rel, "Project Zero Hour contributors", source, "CC-BY-SA-4.0", "script", "voice line (placeholder quality)"])
        texts[name] = text
    code = os.path.join(REPO, "game", "src", "view", "voice_lines.gd")
    with open(code, "w", encoding="utf-8") as f:
        f.write("class_name VoiceLines\nextends RefCounted\n")
        f.write("## What each voice line says, for subtitles (P4-15). Generated by\n")
        f.write("## tools/gen_voices.py with the sounds in res://assets/audio/voice; don't edit by hand.\n\n")
        f.write("const TEXT: Dictionary = {\n")
        for k in sorted(texts):
            f.write("\t%s: %s,\n" % (json.dumps(k), json.dumps(texts[k])))
        f.write("}\n")
    update_manifest(rows)
    print("[gen_voices] done: %d lines" % len(texts))


if __name__ == "__main__":
    main()
