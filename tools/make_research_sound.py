"""Makes scenes/ui/research/research_done.wav, the chime of finished research.

Four bubbles rise through a G major chord, the key of the ship's music, and end
in one warm, round note. Needs numpy.
Run from the project folder: python tools/make_research_sound.py
"""
import wave

import numpy as np

RATE = 44100
SECONDS = 1.15
COUNT = int(RATE * SECONDS)
PEAK = 0.5

# When each bubble starts, its note and its loudness. They get a bit louder.
BUBBLES = [(0.000, 392.00, 0.34), (0.075, 493.88, 0.40), (0.150, 587.33, 0.46), (0.225, 659.26, 0.50)]
LAST_AT = 0.310
LAST_NOTE = 783.99

sound = np.zeros(COUNT)


def add(start: float, wave_form: np.ndarray) -> None:
    first = int(start * RATE)
    last = min(COUNT, first + wave_form.size)
    sound[first:last] += wave_form[: last - first]


def fade_in(time: np.ndarray, seconds: float) -> np.ndarray:
    """A soft start, so nothing clicks."""
    return 0.5 - 0.5 * np.cos(np.pi * np.minimum(time / seconds, 1.0))


def bubble(note: float, loudness: float) -> np.ndarray:
    """A drop: the pitch slides up to the note while it dies away."""
    time = np.arange(int(0.16 * RATE)) / RATE
    pitch = note * (1.0 - 0.32 * np.exp(-time / 0.018))
    phase = 2.0 * np.pi * np.cumsum(pitch) / RATE
    body = np.sin(phase) + 0.12 * np.sin(2.0 * phase)
    return loudness * body * fade_in(time, 0.004) * np.exp(-time / 0.034)


def round_note(note: float) -> np.ndarray:
    """Like a big wooden bar with a soft mallet: few overtones, and the high ones
    go first. The octave below makes it warm."""
    time = np.arange(COUNT) / RATE
    partials = [(0.5, 0.50, 0.30), (1.0, 1.00, 0.24), (1.5, 0.16, 0.20), (2.0, 0.20, 0.11), (4.0, 0.05, 0.035)]
    slide = 1.0 - 0.05 * np.exp(-time / 0.012)
    phase = 2.0 * np.pi * np.cumsum(note * slide) / RATE
    body = sum(level * np.sin(ratio * phase) * np.exp(-time / decay)
               for ratio, level, decay in partials)
    # A slow, shallow wobble keeps it alive.
    wobble = 1.0 + 0.05 * np.sin(2.0 * np.pi * 5.0 * time)
    return 0.8 * body * wobble * fade_in(time, 0.006)


for at, tone, level in BUBBLES:
    add(at, bubble(tone, level))
add(LAST_AT, round_note(LAST_NOTE))

# To silence at the end.
sound *= np.clip((SECONDS - np.arange(COUNT) / RATE) / 0.12, 0.0, 1.0)
sound *= PEAK / np.abs(sound).max()

with wave.open("scenes/ui/research/research_done.wav", "wb") as file:
    file.setnchannels(1)
    file.setsampwidth(2)
    file.setframerate(RATE)
    file.writeframes((sound * 32767).astype("<i2").tobytes())
