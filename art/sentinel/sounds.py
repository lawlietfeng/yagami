"""以噪声包络、衰减泛音和弦音合成桥头岗短音效。"""

import wave
from pathlib import Path

import numpy as np

out = Path(__file__).resolve().parents[2] / "game/battle"
rate = 24000
rng = np.random.default_rng(172)


def effect(name, duration, tones=(), noise=0, width=4, decay=8, rise=0.004, shift=0):
    t = np.arange(int(duration * rate)) / rate
    y = np.zeros_like(t)
    for i, (hz, weight, start) in enumerate(tones):
        u = np.maximum(t - start, 0)
        y += (
            weight
            * np.sin(2 * np.pi * hz * (u + shift * u * u))
            * np.exp(-decay * (1 + i * 0.08) * u)
            * (1 - np.exp(-u / rise))
        )
    hiss = np.convolve(rng.normal(size=t.size), np.ones(width) / width, "same")
    y += noise * hiss * np.exp(-t * decay) * (1 - np.exp(-t / rise))
    y *= np.minimum(1, (duration - t) * 40)
    with wave.open(str(out / (name + ".wav")), "w") as w:
        w.setparams((1, 2, rate, 0, "NONE", "NONE"))
        w.writeframes((y / max(abs(y)) * 24000).astype("<i2").tobytes())


effect("cut", 0.29, [(340, 0.07, 0)], 1, 8, 18, 0.07, -0.85)
effect("swing", 0.43, [(215, 0.07, 0)], 1, 14, 11, 0.04, -0.7)
effect(
    "strike",
    0.46,
    [(95, 1, 0), (1470, 0.37, 0), (2236, 0.18, 0.004), (3930, 0.15, 0.012)],
    1.4,
    3,
    13,
    0.001,
    -0.19,
)
effect("hurt", 0.44, [(125, 1, 0), (63, 0.82, 0.01)], 1.34, 9, 9, 0.003, -0.8)
effect(
    "break",
    0.62,
    [
        (136, 0.5, 0),
        (1081, 0.3, 0.06),
        (754, 0.4, 0.14),
        (228, 0.8, 0.22),
        (1349, 0.18, 0.37),
    ],
    1.23,
    3,
    14,
)
effect("alert", 0.6, [(794, 0.5, 0), (1596, 0.36, 0), (3560, 0.18, 0.04)], 0.2, 4, 7)
effect(
    "soul",
    1.48,
    [
        (523, 0.5, 0),
        (784, 0.39, 0.09),
        (988, 0.4, 0.18),
        (1568, 0.16, 0.27),
        (1975, 0.14, 0.36),
    ],
    0.08,
    12,
    3,
    0.03,
)
effect("pickup", 0.8, [(660, 0.4, 0), (990, 0.35, 0.07), (1320, 0.2, 0.14)], 0.12, 4, 6)
effect(
    "down",
    1.54,
    [(146, 0.8, 0), (220, 0.38, 0.08), (293, 0.25, 0.14), (524, 0.24, 0.24)],
    0.4,
    16,
    3,
    0.04,
    -0.09,
)
