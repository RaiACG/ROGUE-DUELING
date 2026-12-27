"""Blows up a foil pouch with Blender's cloth simulation: the creases of the booster packs (pack.gdshader).

The picture tells how the front leans: red to the right, green downwards, as shares of LEAN around the middle.

Needs Blender as a Python module (pip install bpy pillow). Usage: foil_art.py [OUT.webp]
"""

import argparse
from pathlib import Path

import bpy
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "android/godot/art/packs/foil.webp"
SIZE = (256, 512)
ACROSS, DOWN = (
    90,
    180,
)  # the squares of one side of the pouch, which is as wide as half its height
WELD = 5  # how many rows of them are welded at both ends
STEPS = 40
APART = 0.004  # between front and back before air comes in
ROUGH = 0.004
SEED = 3
LEAN = 1.5
SMOOTHINGS = 3  # passes that take away the trembling of single points
CLOTH = {
    **{"quality": 6, "mass": 0.15, "air_damping": 2},
    **{"tension_stiffness": 40, "compression_stiffness": 40},
    **{"shear_stiffness": 15, "bending_stiffness": 0.15},
    **{"tension_damping": 10, "compression_damping": 10},
    **{"use_pressure": True, "uniform_pressure_force": 2, "shrink_min": -0.08},
}


def side_points(front, chance):
    across, along = np.meshgrid(
        np.linspace(-0.5, 0.5, ACROSS + 1), np.linspace(1, -1, DOWN + 1)
    )
    height = APART + ROUGH * chance.random(across.shape)
    return np.stack([across, along, height if front else -height], -1).reshape(-1, 3)


def pouch():
    """Two sheets of squares that share the points along their edges."""
    chance = np.random.default_rng(SEED)
    points = np.vstack([side_points(front, chance) for front in (True, False)])
    row, column = np.mgrid[0 : DOWN + 1, 0 : ACROSS + 1]
    front = row * (ACROSS + 1) + column
    welded = (column % ACROSS == 0) | (row <= WELD) | (row >= DOWN - WELD)
    back = np.where(welded, front, front + front.size)

    def squares(at):
        corners = [at[:-1, :-1], at[1:, :-1], at[1:, 1:], at[:-1, 1:]]
        return np.stack(corners, -1).reshape(-1, 4)

    inside = squares(back)
    inside = inside[(inside >= front.size).any(1)][:, ::-1]
    mesh = bpy.data.meshes.new("pouch")
    faces = np.vstack([squares(front), inside])
    mesh.from_pydata(points.tolist(), [], faces.tolist())
    return mesh


def blow_up(mesh):
    """The points of the front once air fills the pouch, row by row."""
    scene = bpy.context.scene
    scene.gravity = (0, 0, 0)
    scene.frame_end = STEPS
    node = bpy.data.objects.new("pouch", mesh)
    scene.collection.objects.link(node)
    cloth = node.modifiers.new("cloth", "CLOTH")
    for setting, value in CLOTH.items():
        setattr(cloth.settings, setting, value)
    cloth.collision_settings.use_collision = False
    cloth.point_cache.frame_end = STEPS
    for step in range(1, STEPS + 1):
        scene.frame_set(step)
    blown = node.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    spots = np.empty(len(blown.vertices) * 3, np.float32)
    blown.vertices.foreach_get("co", spots)
    return spots.reshape(-1, 3)[: (DOWN + 1) * (ACROSS + 1)].reshape(DOWN + 1, -1, 3)


def smooth(spots):
    for axis in (0, 1) * SMOOTHINGS:
        ends = [(1, 1) if at == axis else (0, 0) for at in range(3)]
        wide = np.moveaxis(np.pad(spots, ends, mode="edge"), axis, 0)
        spots = np.moveaxis((wide[:-2] + 2 * wide[1:-1] + wide[2:]) / 4, 0, axis)
    return spots


def leans(spots):
    normal = np.cross(np.gradient(spots, axis=0), np.gradient(spots, axis=1))
    slope = normal[..., :2] / np.maximum(normal[..., 2:], 1e-6)
    return np.clip(slope * (1, -1) / LEAN, -1, 1) * 0.5 + 0.5


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", nargs="?", default=OUT)
    options = parser.parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    lean = leans(smooth(blow_up(pouch())))
    shades = np.dstack([lean, np.zeros(lean.shape[:2])]) * 255
    picture = Image.fromarray(np.round(shades).astype(np.uint8))
    picture.resize(SIZE, Image.Resampling.BICUBIC).save(options.out, quality=95)


if __name__ == "__main__":
    main()
