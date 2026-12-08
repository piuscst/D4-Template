# /// script
# requires-python = "==3.13.*"
# dependencies = []
# ///
"""Synthesize the game's sound effects into sfx/*.wav, like build_art.py does for models.

deno task sfx      writes every sound listed in SOUNDS

Each sound is a builder function listed in SOUNDS; the key is the file name.
"""

import math
import random
import struct
import wave
from pathlib import Path

SFX = Path(__file__).resolve().parent.parent / "sfx"
RATE = 22050


def tone(start, end, seconds, shape="square", volume=0.4):
    """A note gliding from start to end Hz, fading out. shape: sine, square, or noise."""
    rng = random.Random(7)  # same noise every run, so the files are reproducible
    count = int(RATE * seconds)
    phase = 0.0
    samples = []
    for i in range(count):
        t = i / count
        phase += (start + (end - start) * t) / RATE
        if shape == "sine":
            value = math.sin(2 * math.pi * phase)
        elif shape == "square":
            value = 1.0 if (phase % 1.0) < 0.5 else -1.0
        else:
            value = rng.uniform(-1, 1)
        attack = min(1.0, i / (RATE * 0.005))  # 5 ms ramp, so there is no click
        samples.append(value * volume * attack * (1 - t))
    return samples


def build_start():
    return tone(440, 440, 0.18, "sine", 0.3) + tone(660, 660, 0.28, "sine", 0.3)


def build_passenger():
    return tone(520, 880, 0.12, "square", 0.3)


def build_powerup():  # a quick rising arpeggio
    return sum((tone(f, f, 0.07, "square", 0.3) for f in (440, 554, 659, 880)), [])


def build_expire():
    return tone(660, 220, 0.25, "sine", 0.4)


def build_crash():
    rumble = tone(220, 40, 0.5, "sine", 0.5)
    crunch = tone(0, 0, 0.5, "noise", 0.35)
    return [a + b for a, b in zip(rumble, crunch)]

def mix(*tracks):
    length = max(len(t) for t in tracks)
    return [sum(t[i] for t in tracks if i < len(t)) for i in range(length)]

def build_music():
    """A 3.2 second loop: a minor-key arpeggio over a bass line, one chord per 0.8 s.
    It ends on the chord that leads back into the start, so the loop seam is smooth."""
    note = 0.1
    chords = [
        (110.00, (220.00, 261.63, 329.63)),
        (87.31, (174.61, 220.00, 261.63)),
        (130.81, (261.63, 329.63, 392.00)),
        (98.00, (196.00, 246.94, 293.66)),
    ]
    pattern = [0, 1, 2, 1, 0, 1, 2, 1]
    lead, bass = [], []
    for root, tones in chords:
        for step in pattern:
            lead += tone(tones[step] * 2, tones[step] * 2, note, "square", 0.08)
        bass += tone(root, root, note * len(pattern), "sine", 0.3)
    return mix(lead, bass)


SOUNDS = {  # file name -> builder; a new sound is one builder and one line
    "start": build_start,
    "passenger": build_passenger,
    "powerup": build_powerup,
    "expire": build_expire,
    "crash": build_crash,
    "music": build_music,
}


def write(name, samples):
    SFX.mkdir(exist_ok=True)
    with wave.open(str(SFX / f"{name}.wav"), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b"".join(
            struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767)) for s in samples
        ))


def main():
    for name, build in SOUNDS.items():
        write(name, build())
    print(f"Built {len(SOUNDS)} sounds in {SFX}")


if __name__ == "__main__":
    main()
