"""Films a solid golden star as it turns half around, with Blender: the Levels in the gate of a Synchro Summon.

Its steps stand side by side in one picture (gate_synchro.gdshader); it looks the same from behind, so half a turn is a
whole one.

Needs Blender as a Python module (pip install bpy pillow). Usage: star_art.py [OUT.webp] [--samples N]
"""

import argparse
import math
import tempfile
from pathlib import Path

import bpy  # first: it brings bmesh along
import bmesh
from badge_art import TIPS
from blender_studio import (
    add_object,
    bevel,
    build_studio,
    make_material,
    prepare,
    save_sheet,
    shoot,
)

OUT = Path(__file__).resolve().parents[2] / "android/godot/art/gates/star.webp"
CELL = (128, 128)
SPAN = 2.1  # a star almost touches the edges
STEPS = 16
TIP, WAIST, HEART = 1.0, 0.47, 0.3
PANELS = [
    *[((-3, -4, 4), (3, 2), 700), ((4, -3, 1), (1, 5), 380)],
    ((0, -4, -4), (4, 1), 150),
]
SKY = [(0.4, 0.12), (0.9, 0.6)]
GOLD = {"Base_Color": (1.0, 0.62, 0.16, 1), "Metallic": 1, "Roughness": 0.3}


def add_star(material):
    """A star of ridges, the same on both sides, that stands upright and faces the camera."""
    shape = bmesh.new()
    hearts = [shape.verts.new((0, side * HEART, 0)) for side in (-1, 1)]
    edge = []
    for corner in range(TIPS * 2):
        turn = math.pi / 2 + math.pi * corner / TIPS
        radius = WAIST if corner % 2 else TIP
        spot = (radius * math.cos(turn), 0, radius * math.sin(turn))
        edge.append(shape.verts.new(spot))
    for corner in range(TIPS * 2):
        for heart in hearts:
            shape.faces.new((heart, edge[corner], edge[(corner + 1) % (TIPS * 2)]))
    bmesh.ops.recalc_face_normals(shape, faces=shape.faces)
    mesh = bpy.data.meshes.new("star")
    shape.to_mesh(mesh)
    star = add_object("star", mesh, material, None)
    bevel(star)
    return star


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", nargs="?", default=OUT)
    parser.add_argument("--samples", type=int, default=96)
    options = parser.parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    build_studio(scene, PANELS, SKY, SPAN, 0)
    star = add_star(make_material("gold", **GOLD))
    prepare(scene, CELL, options.samples)
    steps = []
    with tempfile.TemporaryDirectory() as folder:
        for step in range(STEPS):
            star.rotation_euler.z = math.pi * step / STEPS
            steps.append(shoot(scene, folder))
    save_sheet(steps, STEPS, options.out)


if __name__ == "__main__":
    main()
