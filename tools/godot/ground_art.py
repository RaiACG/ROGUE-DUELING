"""Makes the grounds far below the arenas: the lava sea of the Dragon's Forge (android/godot/art/forge/lava.webp), the ice
of the Aurora Glacier (android/godot/art/aurora/ice.webp) and the sea of clouds below the Celestial Sanctum
(android/godot/art/sanctum/billows.webp).

usage: ground_art.py

Needs numpy, scipy and Pillow. The pictures repeat on all sides. Lava and ice are plates that drift apart: every place
belongs to the nearest of many strewn points, and how much farther the second nearest is tells how far away the gap is.
Their channels: how far a place lies inside its plate, how high it stands, and a chance number of its plate. The clouds'
channels: how thick they are, the moonlight that reaches them, and how far each puff stands out of its neighbours.
"""

from pathlib import Path

import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

TARGET = Path(__file__).resolve().parents[2] / "android/godot/art"
SIZE = 2048
QUALITY = 92
# The clouds, in pixels: the size of the largest puffs, how many sizes there are, and the way to the moon:
# for each step up the picture, how far to the side and how far above the clouds.
PUFFS, PUFF_SIZES = 420, 6
SHADOW_STEPS, SHADOW_STEP, MOON_SIDE, SLANT = 22, 7, -0.6, 0.022
BENT = 2.7  # the same for the edges of plates, which are smoother
ROUGHNESS = 1.9  # how fast fine shapes fade: 2 is cloudlike, less is rougher


def noise(seed, coarsest, power=ROUGHNESS):
    """Cloudlike heights around 0 that repeat; no shape is larger than `coarsest` of the picture."""
    chance = np.random.default_rng(seed)
    y = np.fft.fftfreq(SIZE)[:, None] * SIZE
    x = np.fft.rfftfreq(SIZE)[None] * SIZE
    pitch = np.maximum(np.hypot(x, y), 1)
    waves = np.fft.rfft2(chance.standard_normal((SIZE, SIZE)))
    field = np.fft.irfft2(waves / pitch**power * (pitch * coarsest >= 1), (SIZE, SIZE))
    return field / field.std()


def plates(seed, count, bend, coarsest=0.12):
    """[how far inside its plate a place is, a chance number of the plate]; `bend` makes the edges crooked, in pixels."""
    chance = np.random.default_rng(seed)
    points = chance.random((count, 2)) * SIZE
    values = chance.random(count)
    tree = cKDTree(points, boxsize=SIZE)
    spots = np.stack(np.mgrid[:SIZE, :SIZE], -1).astype(float)
    for axis in range(2):
        spots[..., axis] += noise(seed + 1 + axis, coarsest, BENT) * bend
    far, nearest = tree.query(spots.reshape(-1, 2) % SIZE, k=2, workers=-1)
    inside = (far[:, 1] - far[:, 0]).reshape(SIZE, SIZE)
    return inside, values[nearest[:, 0]].reshape(SIZE, SIZE)


def step(low, high, value):
    share = np.clip((value - low) / (high - low), 0, 1)
    return share * share * (3 - 2 * share)


def save(folder, name, *channels):
    picture = np.stack([np.clip(channel, 0, 1) for channel in channels], -1)
    path = TARGET / folder / f"{name}.webp"
    path.parent.mkdir(exist_ok=True)
    Image.fromarray((picture * 255 + 0.5).astype(np.uint8)).save(path, quality=QUALITY)


def puffs(seed):
    """Round bumps with sharp valleys between them, in ever smaller sizes, as sanctum_sky.py paints them from the side."""
    chance = np.random.default_rng(seed)
    pitch = np.hypot(np.fft.fftfreq(SIZE)[:, None], np.fft.rfftfreq(SIZE)[None])
    total = np.zeros((SIZE, SIZE))
    for size in range(PUFF_SIZES):
        center = 2.0**size / PUFFS
        band = np.exp(-(((pitch - center) / (center * 0.45)) ** 2))
        waves = np.fft.rfft2(chance.standard_normal((SIZE, SIZE))) * band
        wave = np.fft.irfft2(waves, (SIZE, SIZE))
        total += np.abs(wave / wave.std()) * 0.52**size
    return total - total.mean()


def make_clouds():
    thick = noise(70, 0.4, 2.8) * 0.75 + 0.35 + puffs(71) * 0.62
    solid = np.maximum(thick, 0)
    crossed = np.zeros_like(thick)
    for i in range(1, SHADOW_STEPS):
        shift = (i * SHADOW_STEP, int(i * SHADOW_STEP * MOON_SIDE))
        # Moonlight comes down at a slant: only what stands higher than the place itself is in its way.
        crossed += np.clip(np.roll(solid, shift, (0, 1)) - solid - i * SLANT, 0, 1)
    light = np.exp(-crossed * 0.55)
    near = sum(thick - np.roll(thick, (far, -far // 2), (0, 1)) for far in (10, 30)) / 2
    save("sanctum", "billows", thick / 3, light, near * 0.7 + 0.4)


def make_lava():
    """Black crust: large plates between streams, each broken again into small ones by fine cracks."""
    broad, tone = plates(3, 60, 22)
    fine, _ = plates(13, 420, 9, 0.06)
    # The streams are wide in some places and closed in others.
    width = 12 + 12 * noise(23, 0.5, 2.6)
    inside = np.minimum((broad - width) / 90, (fine + 5) / 60 + 0.05)
    folds = np.abs(noise(31, 0.03, 1.6))
    height = 0.45 + 0.12 * noise(37, 0.1) - 0.13 * folds + 0.2 * step(0, 0.5, inside)
    save("forge", "lava", inside * 0.9 + 0.1, height, tone)


def make_ice():
    """Floes: plates with wide gaps of water, small ones between them, their snow blown into drifts."""
    large, tone = plates(5, 90, 13)
    small, small_tone = plates(17, 1300, 5, 0.05)
    lead = 15 + 9 * noise(29, 0.4, 2.4)  # the open water around a floe, in pixels
    floe = (large - lead) / 70
    loose = (small - 9) / 60 * (large < lead + 2)
    inside = np.where(floe > 0, floe, loose)
    drifts = noise(41, 0.06) * 0.11 + noise(43, 0.015, 1.4) * 0.03
    height = 0.42 + drifts + 0.25 * step(0, 0.25, inside)
    save(
        "aurora",
        "ice",
        inside * 0.9 + 0.1,
        height,
        np.where(floe > 0, tone, small_tone),
    )


if __name__ == "__main__":
    make_lava()
    make_ice()
    make_clouds()
