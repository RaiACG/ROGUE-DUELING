"""Photographs the game's small badges, with Blender: the star of a Level, the star of a Rank, a coin, the gem that
counts counters and the plain disc that counts Xyz materials.

Each is a golden rim around a field of enamel or gold, mostly with a raised star, or around a cut stone. They stand
side by side in one picture, from left to right as above (badges.gd).

Needs Blender as a Python module (pip install bpy pillow). Usage: badge_art.py [OUT.webp] [--samples N]
"""

import argparse
import math
import tempfile
from pathlib import Path

import bpy  # first: it brings bmesh along
import bmesh
import numpy as np
from blender_studio import add_object, build_studio, make_material, prepare, shoot
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "android/godot/art/badges/badges.webp"
CELL = (160, 160)
SPAN = 2.06  # a badge almost touches the edges
# From straight above, where the camera still knows which way is up.
TILT = math.radians(89.9)
PANELS = [
    *[((-3, 4, 5), (3, 2), 470), ((4, 2, 2.5), (1.5, 4), 240)],
    ((0, -5, 4), (4, 1.5), 170),
]
SKY = [(0.45, 0.15), (1.0, 0.36)]
SIDES = 96
# Radius and height from the foot of the rim over its round top down to the field, which swells towards the middle.
RIM = [(0.95, 0.0), (1.0, 0.08), (0.99, 0.17), (0.94, 0.21), (0.88, 0.18), (0.84, 0.08)]
FIELD = [(0.85, 0.08), (0.6, 0.13), (0.3, 0.16), (0.001, 0.17)]
STONE = [(0.86, 0.08), (0.58, 0.32), (0.001, 0.32)]
STONE_SIDES = 6
STAR_TIP, STAR_WAIST = 0.72, 0.33
STAR_FOOT, STAR_EDGE, STAR_HEART = 0.0, 0.22, 0.36
TIPS = 5
GOLD = {"Base_Color": (1.0, 0.56, 0.13, 1), "Metallic": 1, "Roughness": 0.24}
PALE_GOLD = {"Base_Color": (1.0, 0.74, 0.28, 1), "Metallic": 1, "Roughness": 0.42}
ORANGE = {"Base_Color": (0.5, 0.035, 0.001, 1), "Roughness": 0.5, "Coat_Weight": 0.5}
NIGHT = {"Base_Color": (0.004, 0.003, 0.02, 1), "Roughness": 0.4, "Coat_Weight": 0.4}
BLUE = {"Base_Color": (0.035, 0.09, 0.85, 1), "Metallic": 0.85, "Roughness": 0.28}
# Of each badge: rim, field, star if it has one, and its sides.
BADGES = [
    (GOLD, ORANGE, PALE_GOLD, SIDES),
    (GOLD, NIGHT, PALE_GOLD, SIDES),
    (GOLD, GOLD, PALE_GOLD, SIDES),
    (PALE_GOLD, BLUE, None, STONE_SIDES),
    (GOLD, NIGHT, None, SIDES),
]


def add_turned(profile, material, sides):
    """A body turned around the upright axis; with few sides it is cut like a stone, with a corner on top."""
    shape = bmesh.new()
    rings = []
    for radius, height in profile:
        turns = [math.pi / 2 + math.tau * side / sides for side in range(sides)]
        spots = [(radius * math.cos(t), radius * math.sin(t), height) for t in turns]
        rings.append([shape.verts.new(spot) for spot in spots])
    for outer, inner in zip(rings, rings[1:]):
        for side in range(sides):
            after = (side + 1) % sides
            shape.faces.new((outer[side], outer[after], inner[after], inner[side]))
    finish(shape, material, smooth=sides == SIDES)


def add_star(material):
    """A star whose arms are ridges: every arm has a bright and a dark side."""
    shape = bmesh.new()
    heart = shape.verts.new((0, 0, STAR_HEART))
    edge, foot = [], []
    for corner in range(TIPS * 2):
        turn = math.pi / 2 + math.pi * corner / TIPS
        radius = STAR_WAIST if corner % 2 else STAR_TIP
        spot = (radius * math.cos(turn), radius * math.sin(turn))
        edge.append(shape.verts.new((*spot, STAR_EDGE)))
        foot.append(shape.verts.new((*spot, STAR_FOOT)))
    for corner in range(TIPS * 2):
        after = (corner + 1) % (TIPS * 2)
        shape.faces.new((heart, edge[corner], edge[after]))
        shape.faces.new((edge[corner], foot[corner], foot[after], edge[after]))
    finish(shape, material, smooth=False)


def finish(shape, material, smooth):
    bmesh.ops.recalc_face_normals(shape, faces=shape.faces)
    for face in shape.faces:
        face.smooth = smooth
    mesh = bpy.data.meshes.new("badge")
    shape.to_mesh(mesh)
    add_object("badge", mesh, make_material("badge", **material), None)


def photograph(badge, folder, samples):
    rim, field, star, sides = badge
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    build_studio(scene, PANELS, SKY, SPAN, TILT)
    add_turned(RIM, rim, sides)
    add_turned(STONE if sides == STONE_SIDES else FIELD, field, sides)
    if star:
        add_star(star)
    prepare(scene, CELL, samples)
    return shoot(scene, folder)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", nargs="?", default=OUT)
    parser.add_argument("--samples", type=int, default=128)
    options = parser.parse_args()
    with tempfile.TemporaryDirectory() as folder:
        badges = [photograph(badge, folder, options.samples) for badge in BADGES]
    picture = np.round(np.hstack(badges) * 255).astype(np.uint8)
    Image.fromarray(picture).save(options.out, lossless=True)


if __name__ == "__main__":
    main()
