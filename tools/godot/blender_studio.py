"""A photo studio in Blender for the game's cut stones and metals (crystal_art.py, stone_art.py,
metal_art.py), and reliefs for its table and coins (board_light.py, coin_art.py).

Needs Blender as a Python module (pip install bpy pillow).
"""

import math

import bpy  # first: it brings mathutils along
import numpy as np
from mathutils import Vector
from PIL import Image

DISTANCE = 10
BEVEL = 0.01
BOUNCES = 12
SHADES = 64  # fewer shades make the file smaller


def make_material(name, **settings):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    surface = next(node for node in nodes if node.type == "BSDF_PRINCIPLED")
    for setting, value in settings.items():
        surface.inputs[setting.replace("_", " ")].default_value = value
    return material


def add_object(name, data, material, parent):
    data.materials.append(material)
    node = bpy.data.objects.new(name, data)
    node.parent = parent
    bpy.context.scene.collection.objects.link(node)
    return node


def bevel(node):
    """Rounds the edges a little, so that they catch the light."""
    modifier = node.modifiers.new("bevel", "BEVEL")
    modifier.width = BEVEL
    modifier.segments = 2


def aim(node, place):
    """Puts something at a place, looking at the middle."""
    node.location = place
    node.rotation_euler = (-Vector(place)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(node)


def build_studio(scene, panels, sky, span, tilt):
    """Bright panels around the thing in the middle, and a camera that looks down on it."""
    for place, size, power in panels:
        light = bpy.data.lights.new("panel", "AREA")
        light.shape = "RECTANGLE"
        light.size, light.size_y = size
        light.energy = power
        aim(bpy.data.objects.new("panel", light), place)
    camera = bpy.data.cameras.new("camera")
    camera.type = "ORTHO"
    camera.ortho_scale = span
    scene.camera = bpy.data.objects.new("camera", camera)
    aim(scene.camera, (0, -DISTANCE * math.cos(tilt), DISTANCE * math.sin(tilt)))
    scene.world = bpy.data.worlds.new("studio")
    scene.world.use_nodes = True
    tree = scene.world.node_tree
    way = tree.nodes.new("ShaderNodeTexCoord")
    height = tree.nodes.new("ShaderNodeSeparateXYZ")
    share = tree.nodes.new("ShaderNodeMapRange")
    share.inputs["From Min"].default_value = -1
    shades = tree.nodes.new("ShaderNodeValToRGB")
    for stop, (at, bright) in zip(shades.color_ramp.elements, sky):
        stop.position = at
        stop.color = (bright, bright, bright, 1)
    surroundings = next(node for node in tree.nodes if node.type == "BACKGROUND")
    tree.links.new(way.outputs["Generated"], height.inputs[0])
    tree.links.new(height.outputs["Z"], share.inputs[0])
    tree.links.new(share.outputs[0], shades.inputs[0])
    tree.links.new(shades.outputs[0], surroundings.inputs[0])


def prepare(scene, cell, samples):
    """Light is traced through up to BOUNCES surfaces; around the thing the picture is transparent."""
    render = scene.render
    render.engine = "CYCLES"
    render.film_transparent = True
    render.use_persistent_data = True
    render.resolution_x, render.resolution_y = cell
    render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.cycles.samples = samples
    scene.cycles.max_bounces = BOUNCES
    scene.cycles.transmission_bounces = BOUNCES
    scene.cycles.use_denoising = True


def shoot(scene, folder):
    """One picture, as shares of light and of the outline."""
    scene.render.filepath = f"{folder}/step.png"
    bpy.ops.render.render(write_still=True)
    return np.asarray(Image.open(scene.render.filepath), np.float32) / 255


def save_sheet(cells, columns, out):
    """Lays pictures side by side in rows; each is a grid of red, green, blue and outline."""
    rows = [np.hstack(cells[i : i + columns]) for i in range(0, len(cells), columns)]
    shades = np.round(np.vstack(rows) * (SHADES - 1)) / (SHADES - 1) * 255
    Image.fromarray(shades.astype(np.uint8)).save(out, lossless=True)


def relief_mesh(height, half):
    """A surface of points at their heights, from the near edge to the far one; `half` is half its size."""
    deep, wide = height.shape
    across = ((np.arange(wide) + 0.5) / wide * 2 - 1) * half[0]
    along = ((np.arange(deep) + 0.5) / deep * 2 - 1) * half[1]
    spots = np.stack([*np.meshgrid(across, along), height], -1).reshape(-1, 3)
    first = np.arange((deep - 1) * wide).reshape(deep - 1, wide)[:, :-1].ravel()
    faces = np.stack([first, first + 1, first + wide + 1, first + wide], -1)
    mesh = bpy.data.meshes.new("relief")
    mesh.from_pydata(spots.tolist(), [], faces.tolist())
    mesh.polygons.foreach_set("use_smooth", np.ones(len(faces), bool))
    corners = np.empty(len(mesh.loops), np.int32)
    mesh.loops.foreach_get("vertex_index", corners)
    on_picture = spots[corners][:, :2] / (2 * np.array(half)) + 0.5
    layer = mesh.uv_layers.new(name="picture")
    layer.data.foreach_set("uv", on_picture.astype(np.float32).ravel())
    return mesh


def read_baked(picture):
    """The colours of a baked picture, from its upper edge to its lower one."""
    wide, deep = picture.size
    colors = np.empty(wide * deep * 4, np.float32)
    picture.pixels.foreach_get(colors)
    return colors.reshape(deep, wide, 4)[::-1, :, :3]
