"""Films a blue stone of the duel table as a real cut gem, with Blender.

It is seen from above while the light goes round it, so that its facets flash one after another. The steps lie side by side
in one picture, whose grey is the light in the stone (gem.gdshader).

Needs Blender as a Python module (pip install bpy pillow). Usage: stone_art.py [OUT.webp] [--samples N]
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

OUT = Path(__file__).resolve().parents[2] / "android/godot/art/sanctum/stone.webp"
STEPS = 32
COLUMNS = 8
CELL = (128, 128)
SPAN = 2.0
TILT = math.radians(
    89.9
)  # from straight above, where the camera still knows which way is up

SIDES = 8
# Each ring of the stone from its table to its tip: radius, height and whether its corners lie between the others'.
STONE = [
    *[(0.5, 0.36, 0), (0.78, 0.22, 1), (1.0, 0.04, 0), (1.0, -0.04, 0)],
    *[(0.62, -0.42, 1), (0.02, -0.85, 0)],
]
SETTING_RADIUS = 1.06
SETTING_DEPTH = 0.95
PANELS = [
    *[((-3, -3, 5), (1.0, 3), 420), ((4, 1, 4), (0.6, 3), 300)],
    *[((-1, 4, 3), (2.5, 0.8), 260), ((3, -4, 2.5), (0.8, 2), 300)],
    ((-4, 1.5, 2), (0.8, 2), 260),
]
SKY = [(0.6, 0.75), (0.88, 0.0)]  # light from the sides; dark above, or it looks milky


def add_stone(material, parent):
    shape = bmesh.new()
    for radius, height, between in STONE:
        for side in range(SIDES):
            turn = math.tau * (side + between / 2) / SIDES
            spot = (radius * math.cos(turn), radius * math.sin(turn), height)
            shape.verts.new(spot)
    bmesh.ops.convex_hull(shape, input=shape.verts)
    bmesh.ops.recalc_face_normals(shape, faces=shape.faces)
    mesh = bpy.data.meshes.new("stone")
    shape.to_mesh(mesh)
    bevel(add_object("stone", mesh, material, parent))


def add_cup(material, parent):
    """Foil beneath the stone, as jewellers use it: it throws the light back out."""
    shape = bmesh.new()
    bmesh.ops.create_cone(
        shape,
        segments=SIDES * 2,
        radius1=0.02,
        radius2=SETTING_RADIUS,
        depth=SETTING_DEPTH,
    )
    mesh = bpy.data.meshes.new("cup")
    shape.to_mesh(mesh)
    cup = add_object("cup", mesh, material, parent)
    cup.location.z = -SETTING_DEPTH / 2 - 0.05


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", nargs="?", default=OUT)
    parser.add_argument("--samples", type=int, default=96)
    options = parser.parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    build_studio(scene, PANELS, SKY, SPAN, TILT)
    # The studio goes round; the stone stays as it lies in the table.
    lights = bpy.data.objects.new("lights", None)
    scene.collection.objects.link(lights)
    for node in scene.objects:
        if node.type == "LIGHT":
            node.parent = lights
    glass = make_material("glass", Roughness=0, IOR=1.77, Transmission_Weight=1)
    foil = make_material("foil", Base_Color=(1, 1, 1, 1), Metallic=1, Roughness=0.08)
    add_stone(glass, None)
    add_cup(foil, None)
    prepare(scene, CELL, options.samples)
    steps = []
    with tempfile.TemporaryDirectory() as folder:
        for step in range(STEPS):
            lights.rotation_euler.z = math.tau * step / STEPS
            steps.append(shoot(scene, folder))
    save_sheet(steps, COLUMNS, options.out)


if __name__ == "__main__":
    main()
