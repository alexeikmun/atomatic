"""Makes scenes/space/drill_sound.wav, a toy drill that loops without a seam.

Every part repeats a whole number of times in the loop. Needs numpy.
Run from the project folder: python tools/make_drill_sound.py
"""
import wave

import numpy as np

RATE = 44100
SECONDS = 2.0
COUNT = int(RATE * SECONDS)
PEAK = 0.6

time = np.arange(COUNT) / RATE
random = np.random.default_rng(7)


def turns(frequency: float) -> np.ndarray:
    """The angle of something that turns this often per second."""
    assert (frequency * SECONDS).is_integer()
    return 2.0 * np.pi * frequency * time


def looping_noise(low: float, high: float) -> np.ndarray:
    """Noise around a band of frequencies, made of waves that fit the loop."""
    frequencies = np.fft.rfftfreq(COUNT, 1.0 / RATE)
    middle = np.sqrt(low * high)
    width = np.log(high / low) / 2.0
    loudness = np.exp(-(np.log(np.maximum(frequencies, 1.0) / middle) / width) ** 2)
    phases = np.exp(2j * np.pi * random.random(frequencies.size))
    noise = np.fft.irfft(loudness * phases, COUNT)
    return noise / np.sqrt(np.mean(noise ** 2))


# The motor: a soft hum that wobbles a little.
wobble = 0.35 * np.sin(turns(6.0)) + 0.5 * np.sin(turns(1.5))
motor = sum(np.sin(n * (turns(130.0) + wobble)) / n ** 1.6 for n in range(1, 9))
whine = 0.16 * np.sin(turns(780.0) + 5.0 * wobble)
# The bit: it chews on the rock with every turn, never quite the same.
bite = (0.5 + 0.5 * np.sin(turns(19.0))) ** 3
uneven = 1.0 + 0.35 * np.sin(turns(3.5)) + 0.25 * np.sin(turns(5.0) + 1.0)
crunch = looping_noise(450.0, 1800.0) * bite * uneven

sound = motor * (0.75 + 0.25 * bite) + whine + 0.42 * crunch
sound = np.tanh(0.8 * sound)
sound *= PEAK / np.abs(sound).max()

with wave.open("scenes/space/drill_sound.wav", "wb") as file:
    file.setnchannels(1)
    file.setsampwidth(2)
    file.setframerate(RATE)
    file.writeframes((sound * 32767).astype("<i2").tobytes())
