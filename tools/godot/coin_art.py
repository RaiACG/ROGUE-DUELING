"""Models the two sides of the game's gold coin and bakes them with Blender.

A star is heads, a crescent tails; both lie in a field of fine rays within beads, runes and a raised lip. For each side the
picture holds which way the metal looks (red, green) and how much light reaches it (blue), for coin.gdshader.

Needs Blender as a Python module (pip install bpy pillow). Usage: coin_art.py [OUT.webp] [--samples N]
"""

import argparse
from pathlib import Path

import bpy
import numpy as np
from blender_studio import add_object, make_material, read_baked, relief_mesh
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "android/godot/art/tossed/coin.webp"
SIZE = 640  # points of a side
SOFTENINGS = 2  # round the edges of what is struck
# Shares of the coin's radius.
EMBLEM_HEIGHT = 0.18
BEAD_HEIGHT = 0.034
RUNE_HEIGHT = 0.02
LIP_HEIGHT = 0.06
RAY_HEIGHT = 0.006
BEADS, BEADS_AT, BEAD = 72, 0.835, 0.028
RUNES, RUNES_AT, RUNE = 26, 0.905, 0.03
LIP = 0.955
FIELD = 0.7  # the rays end here, at a fine ring
RING = 0.012
RAYS = 60
STAR = 0.6  # from the middle to a tip
STAR_WAIST = 0.36
CRESCENT, BITE, BITE_AT = 0.55, 0.45, (0.23, -0.1)
FIELD_LIGHT = 0.42  # the field is darker than its emblem, as on coins for collectors
DARKEST = 0.35  # how much light the deepest hollows keep


def slope_up(value, start, end):
    share = np.clip((value - start) / (end - start), 0, 1)
    return share * share * (3 - 2 * share)


def star(across, along):
    """A star of five arms, each a ridge with two slanted sides."""
    away = np.hypot(across, along)
    arm = 2 * np.pi / 5
    turn = np.mod(np.arctan2(across, along) + arm / 2, arm) - arm / 2
    out = np.stack([np.abs(np.sin(turn)), np.cos(turn)]) * away
    side = np.array([1.0, STAR_WAIST]) / np.hypot(1.0, STAR_WAIST)
    inside = -(out[0] * side[0] + (out[1] - STAR) * side[1])
    return slope_up(inside, 0, 0.012) * 0.3 + np.clip(inside / 0.2, 0, 1) * 0.7


def crescent(across, along):
    bitten = BITE - np.hypot(across - BITE_AT[0], along - BITE_AT[1])
    inside = -np.maximum(np.hypot(across, along) - CRESCENT, bitten)
    share = np.clip(inside / 0.13, 0, 1)
    return slope_up(inside, 0, 0.012) * 0.3 + np.sqrt(1 - (1 - share) ** 2) * 0.7


def stroke(spot, start, end):
    """How far a place is from a line, in the field of a rune."""
    way = (end[0] - start[0], end[1] - start[1])
    from_start = (spot[0] - start[0], spot[1] - start[1])
    along = from_start[0] * way[0] + from_start[1] * way[1]
    share = np.clip(along / (way[0] ** 2 + way[1] ** 2), 0, 1)
    return np.hypot(from_start[0] - way[0] * share, from_start[1] - way[1] * share)


def runes(away, turn):
    """A stem with one or two slanted branches, different in each field."""
    choices = np.random.default_rng(5).random((RUNES, 3))
    high = np.zeros_like(away)
    for number, (first, second, both) in enumerate(choices):
        beside = np.mod(turn * RUNES - number, RUNES) - 0.5
        spot = (beside * 4.4, (away - RUNES_AT) / RUNE)
        line = stroke(spot, (-0.35, -0.9), (-0.35, 0.9))
        line = np.minimum(line, stroke(spot, (-0.35, first), (0.4, first - 0.6)))
        if both > 0.4:
            line = np.minimum(line, stroke(spot, (-0.35, -second), (0.4, 0.4 - second)))
        inside = (np.abs(beside) < 0.5) & (np.abs(spot[1]) < 1.3)
        high = np.maximum(high, (1 - slope_up(line, 0.1, 0.3)) * inside)
    return high


def spots_of_side():
    line = (np.arange(SIZE) + 0.5) / SIZE * 2 - 1
    return np.meshgrid(line, line)


def model_side(emblem):
    """Heights of one side of the coin, from the near edge to the far one."""
    across, along = spots_of_side()
    away = np.hypot(across, along)
    turn = np.mod(np.arctan2(along, across) / (2 * np.pi), 1)
    beside = (np.mod(turn * BEADS, 1) - 0.5) * 2 * np.pi * BEADS_AT / BEADS
    from_bead = np.hypot(beside, away - BEADS_AT) / BEAD
    beads = np.sqrt(np.clip(1 - from_bead**2, 0, 1))
    lip = slope_up(away, LIP - 0.015, LIP + 0.01) * (1 - slope_up(away, 0.975, 1.0))
    ring = np.clip(1 - np.abs(away - FIELD) / RING, 0, 1)
    rays = (0.5 + 0.5 * np.cos(turn * 2 * np.pi * RAYS)) * slope_up(away, 0.1, 0.25)
    height = rays * (away < FIELD) * RAY_HEIGHT + ring * BEAD_HEIGHT
    height = np.maximum(height, emblem(across, along) * EMBLEM_HEIGHT)
    height = np.maximum(height, runes(away, turn) * RUNE_HEIGHT)
    return np.maximum(height, np.maximum(beads * BEAD_HEIGHT, lip * LIP_HEIGHT))


def field_light(emblem):
    """The share of light that a side keeps, from the far edge to the near one."""
    across, along = spots_of_side()
    in_field = 1 - slope_up(np.hypot(across, along), FIELD - 2 * RING, FIELD - RING)
    raised = slope_up(emblem(across, along), 0, 0.3)
    return (1 - (1 - FIELD_LIGHT) * in_field * (1 - raised))[::-1, :, None]


def soften(height):
    """Averages every point with those around it, a few times."""
    for _ in range(SOFTENINGS):
        for axis in (0, 1):
            beside = np.roll(height, 1, axis) + np.roll(height, -1, axis)
            height = height / 2 + beside / 4
    return height


def bake(height, samples):
    """Which way every point of a relief looks, and the share of light that reaches it."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    material = make_material("metal")
    nodes = material.node_tree.nodes
    target = nodes.new("ShaderNodeTexImage")
    nodes.active = target
    side = add_object("side", relief_mesh(height, (1, 1)), material, None)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    bpy.context.view_layer.objects.active = side
    side.select_set(True)
    baked = {}
    for kind in ("NORMAL", "AO"):
        target.image = bpy.data.images.new(kind, SIZE, SIZE, float_buffer=True)
        bpy.ops.object.bake(type=kind)
        baked[kind] = read_baked(target.image)
    light = np.clip((baked["AO"][..., :1] - DARKEST) / (1 - DARKEST), 0, 1)
    return np.concatenate([baked["NORMAL"][..., :2], light], -1)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", nargs="?", default=OUT)
    parser.add_argument("--samples", type=int, default=64)
    options = parser.parse_args()
    sides = []
    for emblem in (star, crescent):
        side = bake(soften(model_side(emblem)), options.samples)
        side[..., 2:] *= field_light(emblem)
        sides.append(side)
    picture = np.round(np.clip(np.hstack(sides), 0, 1) * 255).astype(np.uint8)
    Image.fromarray(picture).save(options.out, lossless=True)


if __name__ == "__main__":
    main()
