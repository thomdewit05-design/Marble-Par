"""Synthesises the placeholder sound effects of the game.

Everything is generated from sine waves and noise, so the files are our own
work. Replace them with recorded, licensed effects before release; keep the
file names.

    python3 Tools/make_sounds.py
"""
import os
import wave

import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "MarblePar", "Resources", "Sounds")
rng = np.random.default_rng(7)


def t(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def lowpass(signal, cutoff):
    alpha = 1 - np.exp(-2 * np.pi * cutoff / RATE)
    out = np.empty_like(signal)
    value = 0.0
    for i, sample in enumerate(signal):
        value += alpha * (sample - value)
        out[i] = value
    return out


def save(name, signal, peak=0.85):
    signal = signal / np.max(np.abs(signal)) * peak
    data = (signal * 32767).astype("<i2")
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data.tobytes())


def tick():
    """Glass on wood: a dull knock with a short bright edge."""
    x = t(0.09)
    knock = np.sin(2 * np.pi * 210 * x) * np.exp(-x * 70)
    body = np.sin(2 * np.pi * 480 * x) * np.exp(-x * 110) * 0.5
    edge = lowpass(rng.standard_normal(x.size), 5000) * np.exp(-x * 400) * 0.6
    glass = np.sin(2 * np.pi * 2900 * x) * np.exp(-x * 160) * 0.12
    return knock + body + edge + glass


def clink():
    """Glass on glass: bright partials that ring briefly."""
    x = t(0.22)
    out = np.zeros_like(x)
    for freq, level, decay in [(3150, 1.0, 38), (4720, 0.6, 50), (6890, 0.35, 70), (9400, 0.18, 95)]:
        out += np.sin(2 * np.pi * freq * x) * np.exp(-x * decay) * level
    out += lowpass(rng.standard_normal(x.size), 9000) * np.exp(-x * 900) * 0.5
    return out


def plop():
    """A marble dropping into the cup: a deep falling tone."""
    x = t(0.24)
    freq = 95 + 230 * np.exp(-x * 26)
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    out = np.sin(phase) * np.exp(-x * 15) * np.minimum(x * 400, 1)
    out += np.sin(2 * np.pi * 2600 * x) * np.exp(-x * 140) * 0.08
    return out


def fall():
    """A marble lost: a hollow tone that drops away."""
    x = t(0.4)
    freq = 70 + 260 * np.exp(-x * 7)
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    out = np.sin(phase) * np.exp(-x * 7) * np.minimum(x * 300, 1)
    out += lowpass(rng.standard_normal(x.size), 700) * np.exp(-x * 12) * 0.25
    return out


def win():
    """Three glass notes going up."""
    x = t(0.9)
    out = np.zeros_like(x)
    for index, freq in enumerate([1046.5, 1318.5, 1568.0]):
        start = int(RATE * 0.11 * index)
        y = x[: x.size - start]
        note = np.sin(2 * np.pi * freq * y) + 0.35 * np.sin(2 * np.pi * freq * 2.76 * y) * np.exp(-y * 12)
        out[start:] += note * np.exp(-y * 6.5) * np.minimum(y * 500, 1)
    return out


def roll():
    """Marbles rolling on wood: a low rumble that loops without a click."""
    seconds = 1.0
    x = t(seconds)
    noise = rng.standard_normal(x.size * 2)
    rumble = lowpass(noise, 420)[x.size:]
    grain = lowpass(rng.standard_normal(x.size * 2), 2200)[x.size:] * 0.25
    out = (rumble + grain) * (0.75 + 0.25 * np.sin(2 * np.pi * 9 * x))
    # Crossfade the ends so the loop is seamless.
    fade = int(RATE * 0.08)
    ramp = np.linspace(0, 1, fade)
    out[:fade] = out[:fade] * ramp + out[-fade:] * (1 - ramp)
    return out[: x.size - fade]


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    save("tick", tick())
    save("clink", clink(), peak=0.6)
    save("plop", plop())
    save("fall", fall(), peak=0.7)
    save("win", win(), peak=0.6)
    save("roll", roll(), peak=0.45)
