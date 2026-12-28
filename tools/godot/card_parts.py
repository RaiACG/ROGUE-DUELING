"""Cuts the monster of a card into layers that move on their own (card_rig.py makes them move).

    python tools/godot/card_parts.py ARTWORK CARD_ID
ARTWORK is a picture of the card's artwork, as card_layers.py crops it. Writes <card id>.webp in android/godot/art/rigs:
the layers from far to near in a square of cells. What a nearer layer hides is continued, so that no gap opens.

Needs numpy, Pillow and scikit-image.
"""

import sys

import numpy as np
from card_layers import FIGURES, ROOT, continued
from PIL import Image, ImageDraw, ImageFilter
from skimage.filters import gaussian
from skimage.segmentation import watershed

RIGS = ROOT / "android/godot/art/rigs"
SIZE = 1024  # pixels of a layer while it is made; a power of two for continued()
CELL = 768
COLUMNS = 2
QUALITY = 92
# How far from the outlines below the real ones may lie, in shares of the artwork: there the cut follows the ink.
UNSURE = 0.009
EVEN = 3  # pixels: how much a cut is smoothed
INK = 7  # pixels: the ink of an outline belongs to the nearer layer
SOFT = 0.7  # pixels
SLIVER = 13  # pixels: what is thinner beside a nearer layer is a rest of that one

# Each card's layers from far to near; every outline in hundredths of the artwork. The first layer has all the rest.
CUTS = {
    89631139: {
        "body": None,
        "far wing": [
            [
                (86, 0),
                (89, 0),
                (91, 18),
                (91, 32),
                (89.5, 43),
                (84, 49.6),
                (79, 58),
                (77, 61),
                (76.7, 57),
            ]
            + [
                (79, 52),
                (80, 45),
                (79.5, 39),
                (77.5, 34),
                (77, 30),
                (81, 22),
                (83.5, 14),
            ],
        ],
        "near wing": [
            [
                (52, 0),
                (45.5, 5),
                (42, 12),
                (41, 14.3),
                (34.5, 18),
                (25, 25),
                (20.5, 29.8),
                (18.3, 35),
                (17.2, 42.3),
            ]
            + [
                (20.5, 44.4),
                (24.4, 44),
                (27.5, 42),
                (31, 40.6),
                (34, 38.6),
                (37, 37),
                (37.5, 43),
                (36, 46),
            ]
            + [
                (34.6, 49.4),
                (36.6, 52),
                (39.5, 49.8),
                (45, 52),
                (47.6, 54),
                (46.6, 57),
                (43.5, 58.4),
                (39, 57.2),
            ]
            + [(33, 56.6), (25, 65), (17, 74), (12, 84), (5, 84), (5, 0)],
        ],
        "head": [
            [
                (17.2, 42.4),
                (18.3, 35),
                (20.5, 29.8),
                (25, 25),
                (34.5, 18),
                (41, 14.3),
                (52, 9),
                (65, 4),
                (73, 1.5),
            ]
            + [
                (79, 6),
                (83, 14.5),
                (80.3, 18.6),
                (88, 15.5),
                (84, 20),
                (81.5, 24),
                (83.5, 28),
                (88, 28.8),
                (79, 30.3),
            ]
            + [
                (76, 32.5),
                (80, 36.2),
                (74, 34.9),
                (62, 34.9),
                (52.5, 34.8),
                (59, 38),
                (54, 41.6),
                (45, 45.2),
            ]
            + [
                (39.5, 49.8),
                (36.6, 52.2),
                (34.4, 49.2),
                (36.4, 44.8),
                (38.3, 41),
                (37.4, 37),
                (34, 39.2),
            ]
            + [(31, 40.8), (27.5, 42.2), (24.4, 44.2), (20.5, 44.6)],
        ],
    },
}
ORDER = {89631139: ("far wing", "body", "near wing", "head")}
# Parts too thin to be found by their outline: lines that surely belong to a layer.
SURE = {
    89631139: {
        "head": [
            [(80, 28.6), (86.4, 28.8)],
            [(78, 19.8), (84.5, 17.8), (86.6, 16.4)],
            [(74, 34.3), (79, 35.7)],
        ],
        "near wing": [[(47, 1), (43, 7), (40.7, 13)], [(10, 70), (11.3, 81)]]
        + [[(25.3, 63.6), (29.5, 56.5)], [(16.8, 72.6), (20, 63)]],
        "far wing": [
            [(86.4, 1), (86.6, 8)],
            [(87.8, 38), (86.3, 45), (83.6, 50), (80, 57), (77.6, 60)],
        ],
    },
}
# Where a layer goes on below the nearer ones.
UNDER = {
    89631139: {
        "far wing": [
            [
                (74, 36),
                (81.5, 25),
                (84.6, 14),
                (88, 13),
                (87, 30),
                (82, 50),
                (77, 60),
                (74, 60),
            ]
        ],
        "body": [
            [(70, 37), (69, 28), (77, 28), (79.5, 37)],
            [(42, 52.5), (49, 51), (49, 60), (39, 60)],
        ],
        "near wing": [
            [
                (16, 45),
                (16, 30),
                (33, 15),
                (42, 10),
                (43, 19),
                (37, 30),
                (38, 40),
                (39, 51),
                (30, 51),
            ],
            [(28, 48), (39, 48), (43, 51), (47, 53.5), (43, 58), (38, 57), (29, 57)],
        ],
    },
}


def drawn(outlines):
    """The area inside outlines, SIZE pixels square."""
    area = Image.new("L", (SIZE, SIZE))
    for outline in outlines:
        spots = [(x * SIZE / 100, y * SIZE / 100) for x, y in outline]
        ImageDraw.Draw(area).polygon(spots, fill=255)
    return area


# What a hidden place looks like instead of its surroundings' colours: [area, how far away that is seen].
BORROWED = {
    89631139: {"body": [([(66, 38), (66, 24), (80, 24), (81, 38)], (0.4, 9.0))]},
}


def stroked(lines, width):
    """The places on lines."""
    strokes = Image.new("L", (SIZE, SIZE))
    for line in lines:
        spots = [(x * SIZE / 100, y * SIZE / 100) for x, y in line]
        ImageDraw.Draw(strokes).line(spots, fill=255, width=width)
    return np.asarray(strokes) > 0


def shrunk(area, share):
    return (
        np.asarray(area.filter(ImageFilter.MinFilter(2 * round(share * SIZE) + 1))) > 0
    )


def cut(picture, figure, outlines, lines):
    """The number of the layer that every place of the monster belongs to; borders run along the darkest lines."""
    ink = 1 - gaussian(np.asarray(picture.convert("L"), float) / 255, 1.2)
    marks = np.zeros((SIZE, SIZE), int)
    others = np.zeros((SIZE, SIZE), np.uint8)
    for number, outline in enumerate(outlines.values(), 1):
        if outline:
            area = drawn(outline)
            marks[shrunk(area, UNSURE)] = number
            others = np.maximum(others, area)
    marks[shrunk(Image.fromarray(255 - others), UNSURE)] = 1
    for number, name in enumerate(outlines, 1):
        marks[stroked(lines.get(name, []), 3)] = number
    return watershed(ink, marks, mask=figure > 0.02)


def evened(area, sure):
    return (gaussian(area.astype(float), EVEN) > 0.5) | (area & sure)


def without_slivers(area, beside, sure):
    """The area without the thin rests that a nearer layer left of its own edge."""
    picture = Image.fromarray((area * 255).astype(np.uint8))
    solid = picture.filter(ImageFilter.MinFilter(SLIVER))
    solid = np.asarray(solid.filter(ImageFilter.MaxFilter(SLIVER + 6))) > 0
    return area & (solid | sure | ~beside)


def grown(area, pixels):
    wide = Image.fromarray((area * 255).astype(np.uint8))
    return np.asarray(wide.filter(ImageFilter.MaxFilter(pixels))) > 0


def layer(picture, figure, area, nearer, under, borrowed):
    """The colours and the shape of a layer, continued below the nearer ones."""
    beside = grown(nearer, 2 * INK + 1)
    hidden = ~area | beside
    colors = np.asarray(
        continued(picture, Image.fromarray((hidden * 255).astype(np.uint8))), float
    )
    for outline, away in borrowed:
        across, down = (round(share * SIZE / 100) for share in away)
        there = np.roll(np.asarray(picture, float), (-down, -across), (0, 1))
        here = gaussian((np.asarray(drawn([outline])) > 0) * 1.0, 4 * SOFT)[..., None]
        colors = there * here + colors * (1 - here)
    # What shows through the soft edge around the monster keeps its colour.
    seen = gaussian((area & ~beside).astype(float), SOFT)[..., None]
    colors = np.asarray(picture, float) * seen + colors * (1 - seen)
    shape = gaussian((area | (under & beside)).astype(float), SOFT)
    shape *= np.where(beside, 1, figure)
    return np.dstack([colors, shape * 255]).clip(0, 255).astype(np.uint8)


def main():
    picture = Image.open(sys.argv[1]).convert("RGB").resize((SIZE, SIZE), Image.LANCZOS)
    card = int(sys.argv[2])
    shape = Image.open(FIGURES / f"{card}.webp").convert("RGBA").getchannel("A")
    figure = np.asarray(shape.resize((SIZE, SIZE), Image.LANCZOS), float) / 255
    cuts, order = CUTS[card], ORDER[card]
    numbers = cut(picture, figure, cuts, SURE[card])
    names = list(cuts)
    areas = [numbers == names.index(name) + 1 for name in order]
    sheet = Image.new("RGBA", (CELL * COLUMNS,) * 2)
    nearer = np.zeros((SIZE, SIZE), bool)
    for i in reversed(range(len(order))):
        area = areas[i] & ~nearer
        if i:
            area = grown(area, INK) & (figure > 0.02) & ~nearer
        sure = stroked(SURE[card].get(order[i], []), 3 * SLIVER)
        beside = nearer | areas[i - 1] if i else nearer
        area = without_slivers(area, grown(beside, 6 * INK + 1), sure)
        area = evened(area, sure) & ~nearer
        under = np.asarray(drawn(UNDER[card].get(order[i], []))) > 0
        borrowed = BORROWED[card].get(order[i], [])
        cell = layer(picture, figure, area, nearer, under, borrowed)
        cell = Image.fromarray(cell, "RGBA")
        nearer |= area
        cell = cell.resize((CELL, CELL), Image.LANCZOS)
        sheet.paste(cell, (i % COLUMNS * CELL, i // COLUMNS * CELL))
    RIGS.mkdir(exist_ok=True)
    sheet.save(RIGS / f"{card}.webp", quality=QUALITY, exact=True)


if __name__ == "__main__":
    main()
