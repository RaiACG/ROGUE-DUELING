"""Films a crystal lantern of the Celestial Sanctum as real cut glass, with Blender.

The crystal has six equal sides, so a sixth of a turn repeats for ever. The picture holds that sixth in steps, side by
side: red is the light in the glass, green the light on its golden setting, and its transparency is the outline. The game
colours both (lantern.gdshader).

Needs Blender as a Python module (pip install bpy pillow). Usage: crystal_art.py [OUT.webp] [--samples N]
"""

import argparse
import math
import tempfile
from pathlib import Path

import bpy  # first: it brings bmesh and mathutils along
import bmesh
import numpy as np
from blender_studio import (
    add_object,
    bevel,
    build_studio,
    make_material,
    prepare,
    save_sheet,
    shoot,
)

OUT = Path(__file__).resolve().parents[2] / "android/godot/art/sanctum/lantern.webp"
STEPS = 32
COLUMNS = 16
CELL = (128, 320)
SPAN = 3.4  # how much of the world a cell shows from above to below
TILT = math.radians(45)  # from how high the duel's camera looks at it

SIDES = 6
# Each ring of the stone: radius, height and whether its corners lie between those of the others.
STONE = [(0.13, 1.14, 0), (0.35, 0.6, 1), (0.48, 0.1, 0)]
HEART = [(0.01, 0.62), (0.05, 0.2), (0.065, 0.0)]
SETTING = [
    *[(0.14, 0.98), (0.24, 0.98), (0.26, 1.04), (0.19, 1.13), (0.1, 1.2)],
    *[(0.06, 1.34), (0.11, 1.41), (0.11, 1.45), (0.045, 1.53), (0.03, 1.68)],
    (0.004, 2.0),
]
SETTING_SIDES = 36
CLAW = [(0.23, 1.02), (0.27, 0.9), (0.29, 0.76), (0.335, 0.58)]
CLAW_WIDTH = 0.02
# Lights of the studio: place, size and power.
PANELS = [
    *[((-4, -3, 3.5), (1.2, 4), 420), ((4.5, -1, 1), (0.6, 4), 160)],
    *[((1, 4, 2.5), (3, 1.5), 260), ((0, -2, -5), (2, 2), 60)],
]
SKY = [(0.3, 0.01), (1.0, 0.5)]  # how bright the studio is, from below to above
MASK_SAMPLES = 16


def add_hull(name, rings, material, parent):
    """A stone around rings of corners, mirrored below."""
    shape = bmesh.new()
    for radius, height, between in rings:
        for side in range(SIDES):
            turn = math.tau * (side + between / 2) / SIDES
            spot = (radius * math.cos(turn), radius * math.sin(turn))
            shape.verts.new((*spot, height))
            if height:
                shape.verts.new((*spot, -height))
    bmesh.ops.convex_hull(shape, input=shape.verts)
    bmesh.ops.recalc_face_normals(shape, faces=shape.faces)
    mesh = bpy.data.meshes.new(name)
    shape.to_mesh(mesh)
    bevel(add_object(name, mesh, material, parent))


def add_setting(way, material, parent):
    """The turned golden cap at one end (`way` is 1 or -1) and the claws that hold the stone."""
    shape = bmesh.new()
    rings = []
    for radius, height in SETTING:
        turns = [math.tau * side / SETTING_SIDES for side in range(SETTING_SIDES)]
        spots = [(radius * math.cos(t), radius * math.sin(t)) for t in turns]
        rings.append([shape.verts.new((*spot, height * way)) for spot in spots])
    for low, high in zip(rings, rings[1:]):
        for side in range(SETTING_SIDES):
            after = (side + 1) % SETTING_SIDES
            shape.faces.new((low[side], low[after], high[after], high[side]))
    bmesh.ops.recalc_face_normals(shape, faces=shape.faces)
    mesh = bpy.data.meshes.new("cap")
    shape.to_mesh(mesh)
    bevel(add_object("cap", mesh, material, parent))
    for side in range(SIDES):
        add_claw(math.tau * side / SIDES, way, material, parent)


def add_claw(turn, way, material, parent):
    curve = bpy.data.curves.new("claw", "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = CLAW_WIDTH
    line = curve.splines.new("NURBS")
    line.points.add(len(CLAW) - 1)
    line.use_endpoint_u = True
    line.order_u = 3
    for point, (radius, height) in zip(line.points, CLAW):
        spot = (radius * math.cos(turn), radius * math.sin(turn), height * way, 1)
        point.co = spot
    add_object("claw", curve, material, parent)


def film(scene, crystal, folder):
    """Every step of a sixth of a turn, as shares of light and of the outline."""
    steps = []
    for step in range(STEPS):
        crystal.rotation_euler.z = math.tau / SIDES * step / STEPS
        steps.append(shoot(scene, folder))
    return steps


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", nargs="?", default=OUT)
    parser.add_argument("--samples", type=int, default=128)
    options = parser.parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    crystal = bpy.data.objects.new("crystal", None)
    scene.collection.objects.link(crystal)
    white = (1, 1, 1, 1)
    glass = make_material("glass", Roughness=0, IOR=1.75, Transmission_Weight=1)
    glow = make_material("glow", Emission_Color=white, Emission_Strength=2.2)
    gold = make_material("gold", Base_Color=white, Roughness=0.22, Metallic=1)
    add_hull("stone", STONE, glass, crystal)
    add_hull("heart", [(*ring, 0) for ring in HEART], glow, crystal)
    for way in (1, -1):
        add_setting(way, gold, crystal)
    build_studio(scene, PANELS, SKY, SPAN, TILT)
    prepare(scene, CELL, options.samples)
    with tempfile.TemporaryDirectory() as folder:
        lit = film(scene, crystal, folder)
        # Once more with nothing but the gold in white, to tell it from the glass.
        plain = make_material("plain", Emission_Color=white, Emission_Strength=1)
        black = make_material("black", Base_Color=(0, 0, 0, 1), Specular_IOR_Level=0)
        for node in crystal.children:
            is_gold = node.data.materials[0] == gold
            node.data.materials[0] = plain if is_gold else black
        scene.cycles.samples = MASK_SAMPLES
        masks = film(scene, crystal, folder)
    cells = []
    for light, mask in zip(lit, masks):
        cell = np.zeros_like(light)
        cell[..., 0] = light[..., 0] * (1 - mask[..., 0])
        cell[..., 1] = light[..., 0] * mask[..., 0]
        cell[..., 3] = light[..., 3]
        cells.append(cell)
    save_sheet(cells, COLUMNS, options.out)


if __name__ == "__main__":
    main()
