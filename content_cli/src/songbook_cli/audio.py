"""Offline demo audio: synthesizes a short organ-like loop per song.

Pure standard library (wave + math), deterministic output, no external samples.
Real recordings can later replace these files without changing the schema.
"""

from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

from .catalog import Catalog, Song

SAMPLE_RATE = 22050
CHORD_SECONDS = 1.6
NOTE_SECONDS = 0.4

_SHARP = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
_MAJOR = [0, 2, 4, 5, 7, 9, 11]


def _note_index(name: str) -> int:
    base = name[0].upper()
    idx = _SHARP.index(base) if base in _SHARP else 0
    if len(name) > 1 and name[1] == "#":
        idx = (idx + 1) % 12
    elif len(name) > 1 and name[1] == "b":
        idx = (idx - 1) % 12
    return idx


def _freq(note: str, octave: int = 4) -> float:
    midi = 12 * (octave + 1) + _note_index(note)
    return 440.0 * (2 ** ((midi - 69) / 12))


def _envelope(t: float, length: float) -> float:
    attack = 0.02
    release = 0.15
    if t < attack:
        return t / attack
    if t > length - release:
        return max(0.0, (length - t) / release)
    return 1.0


def _add_tone(buffer: list[float], start: int, freq: float, seconds: float, gain: float) -> None:
    count = int(seconds * SAMPLE_RATE)
    for i in range(count):
        pos = start + i
        if pos >= len(buffer):
            break
        t = i / SAMPLE_RATE
        env = _envelope(t, seconds)
        # fundamental + soft octave for an organ timbre
        value = math.sin(2 * math.pi * freq * t) + 0.35 * math.sin(2 * math.pi * freq * 2 * t)
        buffer[pos] += value * env * gain


def synth_song(song: Song, path: Path) -> None:
    chords = song.chords or [song.key]
    # 3 passes over the progression keeps the loop ~10-20 seconds.
    total_seconds = CHORD_SECONDS * len(chords) * 3
    buffer = [0.0] * int(total_seconds * SAMPLE_RATE)

    root = _note_index(song.key)
    scale = [(root + step) % 12 for step in _MAJOR]

    position = 0
    for _ in range(3):
        for chord in chords:
            # bass + triad arpeggio for the chord window
            chord_root = _note_index(chord)
            triad = [chord_root, (chord_root + 4) % 12, (chord_root + 7) % 12]
            _add_tone(buffer, position, _freq(_SHARP[chord_root], 3), CHORD_SECONDS, 0.16)

            step = int(CHORD_SECONDS / 4 * SAMPLE_RATE)
            for i, note in enumerate(triad + [triad[0]]):
                _add_tone(
                    buffer,
                    position + i * step,
                    _freq(_SHARP[note], 4),
                    NOTE_SECONDS,
                    0.10,
                )

            # simple melodic line from the scale
            melody = [scale[0], scale[2], scale[4], scale[2]]
            for i, note in enumerate(melody):
                _add_tone(
                    buffer,
                    position + int(i * NOTE_SECONDS * SAMPLE_RATE) + step // 2,
                    _freq(_SHARP[note], 5),
                    NOTE_SECONDS * 0.9,
                    0.07,
                )

            position += int(CHORD_SECONDS * SAMPLE_RATE)

    peak = max(abs(v) for v in buffer) or 1.0
    scale_gain = 0.85 / peak

    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for value in buffer:
            sample = int(max(-1.0, min(1.0, value * scale_gain)) * 32767)
            frames += struct.pack("<h", sample)
        wav.writeframes(bytes(frames))


def build_audio(catalog: Catalog, out_dir: Path) -> list[Path]:
    out_dir.mkdir(parents=True, exist_ok=True)
    files: list[Path] = []
    for song in catalog.songs:
        # Imported scores do not carry a chord progression; do not invent one.
        if not song.chords:
            continue
        name = f"sb-{song.number:03d}.wav"
        path = out_dir / name
        synth_song(song, path)
        files.append(path)
    return files
