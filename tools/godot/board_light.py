"""Bakes how light falls on the board of the Celestial Sanctum, with Blender.

The board's parts (sanctum_art.py) become a solid relief: raised gold, sunken zones. The sun, the violet sky and the
lanterns light it, with everything that enamel and gold throw back. The picture is neutral grey where the open enamel lies,
darker in the shadows of the zones and brighter near the lanterns (sanctum_board.gdshader).

Needs Blender as a Python module (pip install bpy pillow). Usage: board_light.py [OUT.webp] [--samples N]
"""

import argparse
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector
from PIL import Image, ImageFilter

ART = Path(__file__).resolve().parents[2] / "android/godot/art/sanctum"
BOARD = (7.2, 5.5)  # half of what the board's picture shows, as in sanctum_art.py
RELIEF = (1080, 825)  # points of the relief
PICTURE = (1440, 1100)
RELIEF_BLUR = 1.1  # slants the walls a little, as if they were carved
GRAIN_BLUR = 1.2
WELL = 0.2  # as deep as in sanctum_board.gdshader
GOLD_HEIGHT = 0.045
ENAMEL = (0.12, 0.12, 0.34)
GOLD = (1.0, 0.66, 0.25)
# The lights of sanctum_arena.gd: Blender's y points away from the player, its z up.
SUN_WAY = (-0.35, -0.47, -0.81)
SUN = {"energy": 2.2, "color": (1.0, 0.93, 0.8), "angle": 0.25}
LANTERN = {"energy": 420, "color": (0.35, 0.62, 1.0), "shadow_soft_size": 0.5}
LANTERNS = [(8.3, 2.7, 1.8), (6.6, 10.8, 0.6), (8.2, -7.6, 1.2)]
SKY = (0.55, 0.5, 1.0, 1)
SKY_STRENGTH = 0.55
BOUNCES = 4


def read_parts():
    """Shares of gold, engraved light and sunken floor, from the near edge to the far one."""
    picture = Image.open(ART / "board_parts.webp").convert("RGB")
    picture = picture.resize(RELIEF, Image.LANCZOS)
    picture = picture.filter(ImageFilter.GaussianBlur(RELIEF_BLUR))
    return np.asarray(picture, np.float32)[::-1] / 255


def build_relief(parts):
    """The board as a grid of points at their heights."""
    wide, deep = RELIEF
    across = ((np.arange(wide) + 0.5) / wide * 2 - 1) * BOARD[0]
    along = ((np.arange(deep) + 0.5) / deep * 2 - 1) * BOARD[1]
    height = parts[..., 0] * GOLD_HEIGHT - parts[..., 2] * WELL
    spots = np.stack([*np.meshgrid(across, along), height], -1).reshape(-1, 3)
    first = np.arange((deep - 1) * wide).reshape(deep - 1, wide)[:, :-1].ravel()
    faces = np.stack([first, first + 1, first + wide + 1, first + wide], -1)
    mesh = bpy.data.meshes.new("board")
    mesh.from_pydata(spots.tolist(), [], faces.tolist())
    mesh.polygons.foreach_set("use_smooth", np.ones(len(faces), bool))
    corners = np.empty(len(mesh.loops), np.int32)
    mesh.loops.foreach_get("vertex_index", corners)
    on_picture = spots[corners][:, :2] / (2 * np.array(BOARD)) + 0.5
    layer = mesh.uv_layers.new(name="picture")
    layer.data.foreach_set("uv", on_picture.astype(np.float32).ravel())
    return mesh


def paint(mesh, parts):
    """Colours the relief, for the light it throws back; returns the picture that is baked."""
    gold = parts[..., :1]
    colors = np.ones((*parts.shape[:2], 4), np.float32)
    colors[..., :3] = np.array(ENAMEL) * (1 - gold) + np.array(GOLD) * gold
    drawn = bpy.data.images.new("colors", *RELIEF, float_buffer=True)
    drawn.pixels.foreach_set(colors.ravel())
    material = bpy.data.materials.new("board")
    material.use_nodes = True
    nodes = material.node_tree.nodes
    source = nodes.new("ShaderNodeTexImage")
    source.image = drawn
    surface = next(node for node in nodes if node.type == "BSDF_PRINCIPLED")
    surface.inputs["Roughness"].default_value = 1
    material.node_tree.links.new(source.outputs[0], surface.inputs["Base Color"])
    target = nodes.new("ShaderNodeTexImage")
    target.image = bpy.data.images.new("light", *PICTURE, float_buffer=True)
    nodes.active = target
    mesh.materials.append(material)
    return target.image


def add_light(scene, kind, settings, place=(0, 0, 0), way=(0, 0, -1)):
    light = bpy.data.lights.new(kind, kind)
    for name, value in settings.items():
        setattr(light, name, value)
    node = bpy.data.objects.new(kind, light)
    node.location = place
    node.rotation_euler = Vector(way).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(node)


def light_up(scene):
    add_light(scene, "SUN", SUN, way=SUN_WAY)
    for across, along, height in LANTERNS:
        for side in (1, -1):
            add_light(scene, "POINT", LANTERN, (across * side, along, height))
    scene.world = bpy.data.worlds.new("sky")
    scene.world.use_nodes = True
    nodes = scene.world.node_tree.nodes
    sky = next(node for node in nodes if node.type == "BACKGROUND")
    sky.inputs["Color"].default_value = SKY
    sky.inputs["Strength"].default_value = SKY_STRENGTH


def bake(samples):
    """The light on every point of the board, from the far edge to the near one."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    parts = read_parts()
    mesh = build_relief(parts)
    target = paint(mesh, parts)
    board = bpy.data.objects.new("board", mesh)
    scene.collection.objects.link(board)
    light_up(scene)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.max_bounces = BOUNCES
    bpy.context.view_layer.objects.active = board
    board.select_set(True)
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"})
    light = np.empty(PICTURE[0] * PICTURE[1] * 4, np.float32)
    target.pixels.foreach_get(light)
    return light.reshape(PICTURE[1], PICTURE[0], 4)[::-1, :, :3]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", nargs="?", default=ART / "board_light.webp")
    parser.add_argument("--samples", type=int, default=48)
    options = parser.parse_args()
    light = bake(options.samples)
    # The open enamel, most of the board, becomes the middle grey.
    share = np.clip(light / np.median(light, axis=(0, 1)) / 2, 0, 1)
    picture = Image.fromarray((share * 255).astype(np.uint8))
    picture.filter(ImageFilter.GaussianBlur(GRAIN_BLUR)).save(options.out, quality=92)


if __name__ == "__main__":
    main()
