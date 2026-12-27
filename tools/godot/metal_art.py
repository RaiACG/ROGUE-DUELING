"""Photographs polished gold and blue lacquer in a studio, with Blender, for the coins and dice of the game.

Each is a ball that fills its half of the picture: whatever way a surface looks, the same way on the ball shows how it
shines (coin.gdshader, die.gdshader).

Needs Blender as a Python module (pip install bpy pillow). Usage: metal_art.py [OUT.webp] [--samples N]
"""

import argparse
import tempfile
from pathlib import Path

import bpy  # first: it brings bmesh along
import bmesh
import numpy as np
from blender_studio import add_object, build_studio, make_material, prepare, shoot
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "android/godot/art/tossed/metals.webp"
CELL = (256, 256)
SPAN = 2.0  # the ball touches the edges
PANELS = [
    *[((-4, -4, 5), (3, 2), 480), ((5, -3, 1.5), (0.7, 5), 420)],
    *[((0, -5, -4), (4, 0.8), 130), ((-5, 2, -1), (1, 4), 260)],
]
SKY = [(0.42, 0.015), (0.8, 0.75)]
GOLD = {"Base_Color": (1.0, 0.56, 0.13, 1), "Metallic": 1, "Roughness": 0.3}
LACQUER = {
    **{"Base_Color": (0.002, 0.012, 0.11, 1), "Roughness": 0.5},
    **{"Coat_Weight": 0.6, "Coat_Roughness": 0.06},
}


def add_ball(material):
    shape = bmesh.new()
    bmesh.ops.create_uvsphere(shape, u_segments=128, v_segments=64, radius=1)
    for face in shape.faces:
        face.smooth = True
    mesh = bpy.data.meshes.new("ball")
    shape.to_mesh(mesh)
    return add_object("ball", mesh, material, None)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", nargs="?", default=OUT)
    parser.add_argument("--samples", type=int, default=256)
    options = parser.parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    build_studio(scene, PANELS, SKY, SPAN, 0)
    ball = add_ball(make_material("gold", **GOLD))
    prepare(scene, CELL, options.samples)
    with tempfile.TemporaryDirectory() as folder:
        gold = shoot(scene, folder)
        ball.data.materials[0] = make_material("lacquer", **LACQUER)
        lacquer = shoot(scene, folder)
    pair = np.hstack([gold, lacquer])[..., :3] * 255
    Image.fromarray(pair.astype(np.uint8)).save(options.out, quality=95)


if __name__ == "__main__":
    main()
