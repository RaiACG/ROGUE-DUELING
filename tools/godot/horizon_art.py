"""Renders the mountains at the horizon of two arenas with Blender: volcanoes around the Dragon's Forge
(android/godot/art/forge/horizon.webp) and snowy peaks around the Aurora Glacier (android/godot/art/aurora/horizon.webp).

The picture goes halfway around the horizon and up to TOP; the skies' shaders mirror it for the other half. What lies far
away fades into the haze that lies over the arena's ground. The sky itself is left transparent.

Needs Blender as a Python module (pip install bpy pillow). Usage: horizon_art.py [forge|aurora] [WIDTH]
"""

import argparse
import math
import tempfile
from pathlib import Path

import bpy  # first: it brings mathutils along
import numpy as np
from blender_studio import add_object, prepare, shoot
from PIL import Image

TARGET = Path(__file__).resolve().parents[2] / "android/godot/art"
WIDTH = 6144
QUALITY = 92
SAMPLES = 24
TOP = math.radians(22.5)
GRID = (900, 3600)  # points away from the camera and around it
NEAR, FAR = 5.0, 34.0
EYE = 0.55  # the camera's height over the ground
OCTAVES = 9
# Volcanoes: [share of the way around, distance, height, how wide], their streams of lava and how wide a crater is.
CONES = [
    (0.66, 17, 5.4, 7.5),
    (0.31, 25, 6.6, 11),
    (0.9, 12, 2.7, 4.4),
    (0.07, 14, 3.4, 5.4),
]
STREAMS = 5
CRATER = 0.085


def ridges(seed, squeeze):
    """Sharp crests with rounded valleys, from 0 to 1, over GRID; crests are rougher than valleys."""
    chance = np.random.default_rng(seed)
    total, weight, reach = np.zeros(GRID), np.ones(GRID), 0.0
    away, around = np.meshgrid(
        *(np.linspace(0, 1, count) for count in GRID), indexing="ij"
    )
    for octave in range(OCTAVES):
        cells = 2**octave * np.array([2.2, 4.2 * squeeze])
        layer = 1 - np.abs(lattice(chance, away * cells[0], around * cells[1]))
        layer = layer**2.2 * weight
        weight = np.clip(layer * 1.7, 0, 1)
        total += layer * 0.52**octave
        reach += 0.52**octave
    return total / reach


def lattice(chance, y, x):
    """Smooth noise from -1 to 1 whose slopes, not its heights, are drawn at random."""
    turns = chance.random((int(y.max()) + 2, int(x.max()) + 2)) * math.tau
    row, column = y.astype(int), x.astype(int)
    down, right = y - row, x - column
    total = np.zeros_like(y)
    for i in (0, 1):
        for k in (0, 1):
            turn = turns[row + i, column + k]
            slope = np.cos(turn) * (right - k) + np.sin(turn) * (down - i)
            total += slope * fade(1 - abs(down - i)) * fade(1 - abs(right - k))
    return total * 1.5


def fade(share):
    share = np.clip(share, 0, 1)
    return share**3 * (share * (share * 6 - 15) + 10)


def ring():
    """The distance and the way around of each point, and its place on the ground."""
    # Points lie closer together where they are near.
    away = NEAR * (FAR / NEAR) ** np.linspace(0, 1, GRID[0])[:, None]
    around = np.linspace(-0.04, 1.04, GRID[1])[None]
    away, around = np.broadcast_arrays(away, around)
    turn = math.pi * (1 - around)
    return away, around, away * np.cos(turn), away * np.sin(turn)


def snowy_peaks():
    away, _, _, _ = ring()
    share = np.log(away / NEAR) / math.log(FAR / NEAR)
    broad = ridges(8, 1.0)
    height = broad**1.6 * (0.4 + away * 0.34) * fade(share * 2.4)
    return height, np.zeros(GRID)


def volcanoes():
    """The heights, and where lava runs."""
    away, around, x, y = ring()
    share = np.log(away / NEAR) / math.log(FAR / NEAR)
    crags = ridges(21, 1.5)
    height = crags**1.6 * (0.3 + away * 0.19) * fade(share * 2.5)
    hot = np.zeros(GRID)
    chance = np.random.default_rng(4)
    for place, distance, tall, wide in CONES:
        turn = math.pi * (1 - place)
        dx, dy = x - distance * math.cos(turn), y - distance * math.sin(turn)
        far = np.hypot(dx, dy) / wide
        angle = np.arctan2(dy, dx)
        gully = 0.5 + 0.5 * np.sin(angle * 17 + 5 * crags + np.sin(angle * 5) * 2)
        slope = np.clip(1 - far, 0, None) ** 2.1 * tall
        slope *= 1 - 0.13 * gully * fade(far * 5) * (1 - far.clip(0, 1))
        # The crater cuts the top off.
        rim = (1 - CRATER) ** 2.1 * tall * (1 + 0.05 * np.sin(angle * 3 + place * 9))
        inside = fade((CRATER * 1.15 - far) / CRATER)
        cone = np.minimum(slope, rim) - 0.35 * inside * tall * 0.2
        stands = cone > height * 0.6
        height = np.where(stands, cone + height * 0.16 * fade(far * 2), height)
        hot = np.maximum(hot, inside * 1.2)
        for _ in range(STREAMS):
            # Most streams run down the side that is seen.
            start = turn + math.pi + chance.normal() * 0.75
            wander = 0.17 * np.sin(far * chance.uniform(9, 17) + chance.random() * 6)
            aside = (angle - start - wander * far + math.pi) % math.tau - math.pi
            length = chance.uniform(0.35, 0.9)
            width = 0.012 + 0.012 * far
            stream = np.exp(-((aside * far / width) ** 2)) * fade((length - far) * 5)
            hot = np.maximum(
                hot, stream * fade((far - CRATER * 0.7) * 30) * (1 - far * 0.6) * stands
            )
    return height, hot


def land_mesh(height, hot):
    _, _, x, y = ring()
    spots = np.stack([x, y, height], -1).reshape(-1, 3).astype(np.float32)
    deep, wide = GRID
    first = np.arange((deep - 1) * wide).reshape(deep - 1, wide)[:, :-1].ravel()
    faces = np.stack([first, first + 1, first + wide + 1, first + wide], -1).astype(
        np.int32
    )
    mesh = bpy.data.meshes.new("land")
    mesh.vertices.add(len(spots))
    mesh.vertices.foreach_set("co", spots.ravel())
    mesh.loops.add(faces.size)
    mesh.loops.foreach_set("vertex_index", faces.ravel())
    mesh.polygons.add(len(faces))
    mesh.polygons.foreach_set("loop_start", np.arange(0, faces.size, 4, dtype=np.int32))
    mesh.polygons.foreach_set("use_smooth", np.ones(len(faces), bool))
    layer = mesh.attributes.new("hot", "FLOAT", "POINT")
    layer.data.foreach_set("value", hot.astype(np.float32).ravel())
    mesh.update(calc_edges=True)
    return mesh


class Nodes:
    """Builds a material of nodes; every call adds one and gives its first output."""

    def __init__(self, tree):
        self.tree = tree

    def add(self, kind, *inputs, output=0, **settings):
        node = self.tree.nodes.new(f"ShaderNode{kind}")
        for name, value in settings.items():
            setattr(node, name, value)
        for i, value in enumerate(inputs):
            if hasattr(value, "links"):
                self.tree.links.new(value, node.inputs[i])
            elif value is not None:
                node.inputs[i].default_value = value
        return node.outputs[output]

    def math(self, operation, *inputs):
        return self.add("Math", *inputs, operation=operation)

    def ramp(self, value, low, high):
        return self.add("MapRange", value, low, high, 0.0, 1.0)

    def mix(self, share, first, second):
        node = self.tree.nodes.new("ShaderNodeMix")
        node.data_type = "RGBA"
        for name, value in (
            ("Factor_Float", share),
            ("A_Color", first),
            ("B_Color", second),
        ):
            port = next(port for port in node.inputs if port.identifier == name)
            if hasattr(value, "links"):
                self.tree.links.new(value, port)
            else:
                port.default_value = value
        return next(port for port in node.outputs if port.identifier == "Result_Color")


def land_material(look):
    """Rock; snow or ash where it is not steep; glowing lava; and haze that grows with the distance."""
    material = bpy.data.materials.new("land")
    material.use_nodes = True
    # Haze and lava glow without lighting the land: as lamps, the millions of faces would leave nothing to the sun.
    material.cycles.emission_sampling = "NONE"
    tree = material.node_tree
    tree.nodes.clear()
    make = Nodes(tree)
    spot = make.add("NewGeometry")
    up = make.add("SeparateXYZ", make.add("NewGeometry", output=1), output=2)
    grain = make.add("TexNoise", spot, None, 3.5, 9.0, 0.62)
    lying = make.math(
        "ADD", up, make.math("MULTIPLY", make.math("SUBTRACT", grain, 0.5), 0.55)
    )
    cover = make.ramp(lying, *look["lies"])
    color = make.mix(
        cover, make.mix(grain, look["rock"], look["pale_rock"]), look["cover"]
    )
    bump = make.add(
        "Bump", 0.7, 0.05, None, make.add("TexNoise", spot, None, 14.0, 8.0, 0.65)
    )
    surface = make.add("BsdfDiffuse", color, 0.6, bump)
    hot = make.add("Attribute", output=2, attribute_name="hot")
    lava = make.mix(
        make.ramp(hot, 0.25, 0.85), (0.9, 0.045, 0.004, 1), (1.0, 0.42, 0.06, 1)
    )
    flow = make.add("Emission", lava, 2.6)
    surface = make.add("MixShader", make.ramp(hot, 0.12, 0.5), surface, flow)
    distance = make.add("CameraData", output=2)
    height = make.add("SeparateXYZ", spot, output=2)
    low = make.math("MULTIPLY", make.ramp(height, look["fog"], 0.0), 0.9)
    veil = make.math(
        "MAXIMUM",
        make.math("MULTIPLY", make.ramp(distance, NEAR, FAR), look["veil"]),
        low,
    )
    air = make.add("Emission", look["haze"], 1.0)
    # A mix takes its shaders at its second and third place.
    end = tree.nodes.new("ShaderNodeOutputMaterial")
    tree.links.new(make.add("MixShader", veil, surface, air), end.inputs[0])
    return material


LOOKS = {
    "forge": {
        "land": volcanoes,
        "rock": (0.02, 0.014, 0.017, 1),
        "pale_rock": (0.085, 0.056, 0.055, 1),
        "cover": (0.045, 0.034, 0.036, 1),
        "lies": (0.7, 1.0),
        "haze": (0.085, 0.016, 0.012, 1),
        "veil": 0.42,
        "fog": 0.75,
        "sky": (0.4, 0.12, 0.1),
        "sun": ((1.0, 0.4, 0.2), 9.0, (64, 0, 66)),
    },
    "aurora": {
        "land": snowy_peaks,
        "rock": (0.02, 0.03, 0.045, 1),
        "pale_rock": (0.07, 0.09, 0.12, 1),
        "cover": (0.62, 0.74, 0.86, 1),
        "lies": (0.4, 0.6),
        "haze": (0.01, 0.05, 0.075, 1),
        "veil": 0.5,
        "fog": 0.55,
        "sky": (0.05, 0.2, 0.24),
        "sun": ((0.62, 0.82, 1.0), 2.8, (62, 0, -62)),
    },
}


def render(name, width):
    look = LOOKS[name]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    add_object("land", land_mesh(*look["land"]()), land_material(look), None)
    color, power, way = look["sun"]
    sun = bpy.data.lights.new("sun", "SUN")
    sun.color, sun.energy, sun.angle = color, power, 0.03
    node = bpy.data.objects.new("sun", sun)
    node.rotation_euler = [math.radians(angle) for angle in way]
    scene.collection.objects.link(node)
    scene.world = bpy.data.worlds.new("sky")
    scene.world.use_nodes = True
    surroundings = next(
        node for node in scene.world.node_tree.nodes if node.type == "BACKGROUND"
    )
    surroundings.inputs[0].default_value = (*look["sky"], 1)
    camera = bpy.data.cameras.new("camera")
    camera.type = "PANO"
    camera.panorama_type = "EQUIRECTANGULAR"
    camera.longitude_min, camera.longitude_max = -math.pi / 2, math.pi / 2
    camera.latitude_min, camera.latitude_max = 0, TOP
    scene.camera = bpy.data.objects.new("camera", camera)
    scene.camera.location = (0, 0, EYE)
    scene.camera.rotation_euler = (math.pi / 2, 0, 0)
    scene.collection.objects.link(scene.camera)
    prepare(scene, (width, width // 8), SAMPLES)
    scene.cycles.max_bounces = 2
    with tempfile.TemporaryDirectory() as folder:
        shot = shoot(scene, folder)
    path = TARGET / name / "horizon.webp"
    path.parent.mkdir(exist_ok=True)
    Image.fromarray((shot * 255 + 0.5).astype(np.uint8), "RGBA").save(
        path, quality=QUALITY
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("arena", nargs="?", choices=LOOKS)
    parser.add_argument("width", nargs="?", type=int, default=WIDTH)
    options = parser.parse_args()
    for name in [options.arena] if options.arena else LOOKS:
        render(name, options.width)


if __name__ == "__main__":
    main()
