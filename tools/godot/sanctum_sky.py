"""Paints the clouds that stand around the Celestial Sanctum (android/godot/art/sanctum/clouds.webp).

usage: sanctum_sky.py

Needs numpy and Pillow. The picture goes halfway around the horizon and repeats; shaders/night_sky.gdshader sets it before
the moon and the stars. A cloud is a field of density: moonlight comes from above and is lost the deeper it has to go, which
gives bright rims, soft bodies and dark feet. `sky_light.webp` is the sky's former picture, a sunset. It is no longer seen
but still lights the board.
"""

import numpy as np
from PIL import Image
from sanctum_board import TARGET, blurred, step

SIZE = (8192, 1024)
SEED = 11
OCTAVES = 6
MARCH = 22  # steps towards the moon
STRIDE = 7  # pixels each
CRUMB = 34  # pixels
LEAN = -0.45  # how far to the side the light comes from, for each pixel up
# From shade to light.
TONES = np.array(
    [
        [0.035, 0.03, 0.15],
        [0.11, 0.09, 0.34],
        [0.3, 0.25, 0.62],
        [0.66, 0.62, 0.95],
        [1.0, 0.98, 1.0],
    ]
)
STEPS = [0.0, 0.2, 0.45, 0.75, 1.0]
HAZE = np.array([0.2, 0.11, 0.38])
# Banks from far to near: [height of the tops, how much they rise and fall, size of the largest puffs, haze].
BANKS = [
    [430, 260, 300, 0.55],
    [250, 330, 430, 0.25],
    [60, 260, 520, 0.0],
]


def puffs(size, seed):
    """Round bumps with sharp valleys between them, in ever smaller octaves; repeats on all sides."""
    width, tall = SIZE
    chance = np.random.default_rng(seed)
    down = np.fft.fftfreq(tall)[:, None]
    along = np.fft.rfftfreq(width)[None]
    pitch = np.hypot(down * 0.8, along)
    total = np.zeros((tall, width), np.float32)
    for octave in range(OCTAVES):
        center = 2.0**octave / size
        band = np.exp(-(((pitch - center) / (center * 0.45)) ** 2))
        wave = np.fft.irfft2(
            np.fft.rfft2(chance.standard_normal((tall, width))) * band,
            s=(tall, width),
        )
        total += (np.abs(wave / wave.std()) * 0.52**octave).astype(np.float32)
    return total - total.mean()


def skyline(rise, seed):
    """How high a bank stands at each place along the horizon."""
    width = SIZE[0]
    chance = np.random.default_rng(seed)
    turn = np.arange(width) / width * 2 * np.pi
    line = sum(
        np.sin(turn * waves + chance.random() * 7) / waves**0.6
        for waves in (2, 3, 5, 8, 13)
    )
    return line / np.abs(line).max() * rise


def lit(density):
    """How much moonlight reaches each place, from 0 to 1."""
    crossed = np.zeros_like(density)
    for i in range(1, MARCH):
        shifted = np.roll(density, (i * STRIDE, int(-i * STRIDE * LEAN)), (0, 1))
        shifted[: i * STRIDE] = 0
        crossed += np.clip(shifted, 0, 1)
    return np.exp(-crossed * 0.24)


def paint():
    width, tall = SIZE
    up = np.arange(tall, 0, -1, dtype=np.float32)[:, None]
    color = np.zeros((tall, width, 3), np.float32)
    cover = np.zeros((tall, width, 1), np.float32)
    for bank, (top, rise, size, haze) in enumerate(BANKS):
        line = top + skyline(rise, SEED + bank)[None]
        density = (line - up) / size * 1.7 + puffs(size, SEED * 7 + bank) * 0.62
        # A puff that hangs loose is no cloud.
        density -= 1.2 * step(0.68, 0.42, blurred(step(0.0, 0.16, density), CRUMB))
        light = lit(density)
        # Within the shade the small puffs still catch what the sky gives.
        near = density - np.roll(density, (10, 4), (0, 1))
        shade = 0.16 + 0.2 * np.clip(near * 2.2, -0.5, 1) + 0.12 * up / tall
        tone = np.clip(shade + light * 0.85, 0, 1)
        paint_of = np.stack(
            [np.interp(tone, STEPS, TONES[:, i]) for i in range(3)], axis=-1
        )
        veil = np.clip(haze + 0.75 * np.exp(-up / 150), 0, 1)[..., None]
        paint_of = paint_of * (1 - veil) + HAZE * veil
        here = step(0.0, 0.16, density)[..., None]
        color = color * (1 - here) + paint_of * here
        cover = cover * (1 - here) + here
    picture = np.concatenate([color / np.maximum(cover, 0.001), cover], axis=-1)
    picture = (np.clip(picture, 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(picture, "RGBA").save(TARGET / "clouds.webp", quality=88)


if __name__ == "__main__":
    paint()
