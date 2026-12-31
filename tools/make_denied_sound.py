"""Makes scenes/ui/kit/denied.wav, for a click that is not allowed.

Two short, low, padded taps that go down: a gentle "nuh-uh", not an alarm.
Needs numpy. Run from the project folder: python tools/make_denied_sound.py
"""
import wave

import numpy as np

RATE = 44100
SECONDS = 0.26
COUNT = int(RATE * SECONDS)
PEAK = 0.42

# When each tap starts, its note and its loudness. D and B fit the music.
TAPS = [(0.0, 293.66, 0.85), (0.095, 246.94, 1.0)]

sound = np.zeros(COUNT)
for start, note, loudness in TAPS:
    first = int(start * RATE)
    time = np.arange(COUNT - first) / RATE
    pitch = note * (1.0 + 0.10 * np.exp(-time / 0.010))
    phase = 2.0 * np.pi * np.cumsum(pitch) / RATE
    body = np.sin(phase) + 0.45 * np.sin(0.5 * phase) + 0.10 * np.sin(2.0 * phase)
    rise = 0.5 - 0.5 * np.cos(np.pi * np.minimum(time / 0.005, 1.0))
    sound[first:] += loudness * body * rise * np.exp(-time / 0.036)

# To silence at the end.
sound *= np.clip((SECONDS - np.arange(COUNT) / RATE) / 0.04, 0.0, 1.0)
sound *= PEAK / np.abs(sound).max()

with wave.open("scenes/ui/kit/denied.wav", "wb") as file:
    file.setnchannels(1)
    file.setsampwidth(2)
    file.setframerate(RATE)
    file.writeframes((sound * 32767).astype("<i2").tobytes())
