"""Films the crystal of a Pendulum Summon as cut emerald under a golden cap while it turns, with Blender.

Its sides are alike, so the turn from one to the next repeats for ever; its steps stand side by side in one picture
(gate_pendulum.gdshader).

Needs Blender as a Python module (pip install bpy pillow). Usage: pendulum_art.py [OUT.webp] [--samples N]
"""

import argparse
import math
import tempfile
from pathlib import Path

import bpy  # first: it brings bmesh along
import bmesh
from blender_studio import (
    add_object,
    bevel,
    build_studio,
    make_material,
    prepare,
    save_sheet,
    shoot,
)

OUT = Path(__file__).resolve().parents[2] / "android/godot/art/gates/crystal.webp"
CELL = (128, 256)
SPAN = 2.0  # of the world, from above to below
STEPS = 16
SIDES = 6
# Each ring of corners: radius, height and whether they lie between those of the others.
STONE = [
    (0.17, 0.72, 0),
    (0.36, 0.4, 1),
    (0.42, 0.2, 0),
    (0.3, -0.25, 1),
    (0.01, -0.96, 0),
]
HEART = [(0.01, 0.5, 0), (0.07, 0.2, 0), (0.01, -0.6, 0)]
CAP = [(0.2, 0.66, 0), (0.22, 0.72, 0), (0.15, 0.82, 0), (0.03, 0.96, 0)]
CAP_SIDES = 36
PANELS = [
    *[((-4, -3, 3.5), (1.5, 4), 520), ((4.5, -1, 1), (0.7, 4), 260)],
    *[((1, 4, 2.5), (3, 2), 420), ((0, -3, -5), (2, 2), 120)],
]
SKY = [(0.3, 0.02), (1.0, 0.7)]
EMERALD = {
    **{"Base_Color": (0.12, 1.0, 0.62, 1), "Transmission_Weight": 1},
    **{"Roughness": 0, "IOR": 1.6},
}
GLOW = {"Emission_Color": (0.5, 1, 0.8, 1), "Emission_Strength": 2.5}
GOLD = {"Base_Color": (1.0, 0.68, 0.25, 1), "Metallic": 1, "Roughness": 0.22}


def add_hull(name, rings, sides, material, parent):
    """What a skin drawn tightly around rings of corners encloses."""
    shape = bmesh.new()
    for radius, height, between in rings:
        for side in range(sides):
            turn = math.tau * (side + between / 2) / sides
            shape.verts.new((radius * math.cos(turn), radius * math.sin(turn), height))
    bmesh.ops.convex_hull(shape, input=shape.verts)
    bmesh.ops.recalc_face_normals(shape, faces=shape.faces)
    mesh = bpy.data.meshes.new(name)
    shape.to_mesh(mesh)
    bevel(add_object(name, mesh, material, parent))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", nargs="?", default=OUT)
    parser.add_argument("--samples", type=int, default=128)
    options = parser.parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    crystal = bpy.data.objects.new("crystal", None)
    scene.collection.objects.link(crystal)
    add_hull("stone", STONE, SIDES, make_material("emerald", **EMERALD), crystal)
    add_hull("heart", HEART, SIDES, make_material("glow", **GLOW), crystal)
    add_hull("cap", CAP, CAP_SIDES, make_material("gold", **GOLD), crystal)
    build_studio(scene, PANELS, SKY, SPAN, 0)
    prepare(scene, CELL, options.samples)
    steps = []
    with tempfile.TemporaryDirectory() as folder:
        for step in range(STEPS):
            crystal.rotation_euler.z = math.tau / SIDES * step / STEPS
            steps.append(shoot(scene, folder))
    save_sheet(steps, STEPS, options.out)


if __name__ == "__main__":
    main()
