"""Makes the layers of a card's monster (card_parts.py) move, with a skeleton in Blender.

Every layer is a flat grid that hangs on some bones. All bones swing in a loop of LOOP seconds, each a little later than
the one it grows from. The picture written shows, for every step of the loop (downwards) and every layer (across), where
the game has to look in a layer to see it moved: red across and green down, as shares of the artwork. Blue is light that
shines on the layer, such as the glow in a mouth.

Needs Blender as a Python module (pip install bpy). Usage: card_rig.py CARD_ID
Writes <card id>.exr in android/godot/art/rigs.
"""

import argparse
import math
from pathlib import Path

import bpy  # first: it brings mathutils along
import numpy as np
from blender_studio import add_object
from mathutils import Vector

OUT = Path(__file__).resolve().parents[2] / "android/godot/art/rigs"
CELL = 40  # places of a layer in each direction
STEPS = 48
GRID = 48
ROOM = 0.15  # how far the grids reach beyond the artwork
NEAR = 3.0  # how clearly the nearest bone wins
TURNS = 8  # until the way back is found
LAYERS = ("far wing", "body", "near wing", "head")

# Bones: [grows from, foot, tip, degrees of its swing, how late it is as a share of the loop, swings in a loop].
# Places are hundredths of the artwork, down from its upper left corner.
RIGS = {
    89631139: {
        "bones": {
            "hips": (None, (62, 78), (62, 66), 0, 0, 1),
            "chest": ("hips", (62, 66), (70, 58), 1.1, 0.0, 1),
            "neck": ("chest", (70, 58), (75, 48), 1.6, 0.08, 1),
            "nape": ("neck", (75, 48), (74, 35), 2.2, 0.14, 1),
            "skull": ("nape", (74, 33), (30, 30), 2.6, 0.24, 1),
            "crest": ("skull", (62, 18), (76, 8), 1.6, 0.34, 1),
            "frill": ("skull", (62, 28), (86, 24), 3.4, 0.4, 1),
            "jaw": ("skull", (51, 32), (36, 51), 0, 0, 1),
            "far wing": ("chest", (77, 59), (85, 36), 3.0, 0.1, 1),
            "far tip": ("far wing", (85, 36), (86, 2), 3.6, 0.22, 1),
            "elbow": ("chest", (46, 55), (28, 42), 2.4, 0.06, 1),
            "wing": ("elbow", (28, 42), (24, 22), 1.6, 0.14, 1),
            "wing tip": ("wing", (24, 22), (48, 1), 2.6, 0.24, 1),
            "finger 1": ("elbow", (26, 44), (10, 58), 2.4, 0.18, 1),
            "nail 1": ("finger 1", (10, 58), (11, 82), 4.2, 0.3, 1),
            "finger 2": ("elbow", (27, 46), (17, 73), 3.6, 0.27, 1),
            "finger 3": ("elbow", (34, 52), (25, 64), 3.2, 0.24, 1),
            "arm": ("chest", (53, 58), (42, 63), 1.6, 0.12, 1),
            "claws": ("arm", (40, 64), (36, 74), 3.4, 0.22, 2),
            "far arm": ("chest", (72, 70), (82, 66), 1.8, 0.2, 1),
            "far hand": ("far arm", (83, 65), (85, 52), 2.6, 0.3, 1),
            "far claws": ("far hand", (89, 55), (91, 66), 5.0, 0.4, 2),
            "thigh": ("hips", (64, 78), (74, 81), 0, 0, 1),
            "foot": (None, (62, 88), (55, 96), 0, 0, 1),
            "leg": (None, (26, 68), (23, 97), 0, 0, 1),
            "tail": (None, (29, 88), (34, 88.5), 3.5, 0.0, 1),
            "tail tip": ("tail", (34, 88.5), (39, 85), 9.0, 0.16, 1),
        },
        "layers": {
            "far wing": ("far wing", "far tip"),
            "body": (
                *("hips", "chest", "neck", "nape", "arm", "claws", "far arm"),
                *("far hand", "far claws", "thigh", "foot", "leg", "tail", "tail tip"),
            ),
            "near wing": (
                *("elbow", "wing", "wing tip", "finger 1", "nail 1"),
                *("finger 2", "finger 3"),
            ),
            "head": ("skull", "crest", "frill", "jaw"),
        },
        # The mouth opens once in a loop: [bone, degrees, when, how long], and light wells up in it:
        # [layer, place, size, strength].
        "roar": ("jaw", 9.0, 0.55, 0.3),
        "light": [("head", (43, 39), 9, 1.0), ("near wing", (36, 44), 17, 0.75)],
        # How far the chest rises as it breathes.
        "breath": ("chest", 0.009),
        # What lies on this side of a line belongs to the jaw: from the hinge along the open mouth.
        "split": ("jaw", (52.5, 30.5), (37, 40)),
    },
}


def spot(place):
    """A place of the artwork in Blender, where up is up."""
    return Vector((place[0] / 100, 1 - place[1] / 100, 0))


def build_skeleton(bones):
    frame = bpy.data.armatures.new("skeleton")
    skeleton = bpy.data.objects.new("skeleton", frame)
    bpy.context.scene.collection.objects.link(skeleton)
    bpy.context.view_layer.objects.active = skeleton
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (parent, foot, tip, *_) in bones.items():
        bone = frame.edit_bones.new(name)
        bone.head, bone.tail = spot(foot), spot(tip)
        bone.align_roll((0, 0, 1))
        bone.parent = frame.edit_bones[parent] if parent else None
    bpy.ops.object.mode_set(mode="POSE")
    for bone in skeleton.pose.bones:
        bone.rotation_mode = "XYZ"
    return skeleton


def swell(time, when, long):
    """Rises from 0 to 1 and falls again around a moment of the loop."""
    away = abs((time - when + 0.5) % 1 - 0.5) / long
    return 0.5 + 0.5 * math.cos(math.pi * min(away * 2, 1))


def animate(skeleton, rig):
    """Swings every bone; the last frame is followed by the first."""
    opener, angle, when, long = rig["roar"]
    breather, rise = rig["breath"]
    for step in range(STEPS):
        time = step / STEPS
        for name, (_, _, _, degrees, late, swings) in rig["bones"].items():
            bone = skeleton.pose.bones[name]
            turn = degrees * math.sin(math.tau * (swings * time - late))
            if name == opener:
                turn = angle * swell(time, when, long)
            bone.rotation_euler.z = math.radians(turn)
            bone.keyframe_insert("rotation_euler", index=2, frame=step)
            if name == breather:
                bone.location.y = rise * math.sin(math.tau * time)
                bone.keyframe_insert("location", index=1, frame=step)


def distance(points, foot, tip):
    """How far points are from a bone."""
    foot, tip = (np.array(spot(place)[:2]) for place in (foot, tip))
    along = tip - foot
    share = np.clip(((points - foot) @ along) / (along @ along), 0, 1)
    return np.linalg.norm(points - foot - share[:, None] * along, axis=1)


def jaw_side(points, start, end):
    """Whether points lie below the line of the mouth and before its hinge."""
    start, end = (np.array(spot(place)[:2]) for place in (start, end))
    along = end - start
    away = points - start
    below = along[0] * away[:, 1] - along[1] * away[:, 0] > 0
    return below & (away @ along > 0)


def hang(name, skeleton, rig):
    """A grid over the artwork whose points follow the bones of a layer nearest to them."""
    ticks = np.linspace(-ROOM, 1 + ROOM, GRID)
    points = np.stack(np.meshgrid(ticks, ticks), -1).reshape(-1, 2)
    first = np.arange((GRID - 1) * GRID).reshape(-1, GRID)[:, :-1].ravel()
    faces = np.stack([first, first + 1, first + GRID + 1, first + GRID], -1)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([(x, y, 0) for x, y in points], [], faces.tolist())
    node = add_object(name, mesh, bpy.data.materials.new(name), None)
    names = rig["layers"][name]
    pull = np.stack(
        [1 / (distance(points, *rig["bones"][b][1:3]) + 0.02) ** NEAR for b in names]
    )
    split, *line = rig["split"]
    if split in names:
        moves = jaw_side(points, *line)
        jaw = np.array([bone == split for bone in names])
        pull[jaw] *= moves
        pull[~jaw] *= ~moves
    pull /= pull.sum(0)
    for bone, weights in zip(names, pull):
        group = node.vertex_groups.new(name=bone)
        for i, weight in enumerate(weights):
            group.add([i], float(weight), "REPLACE")
    node.modifiers.new("skeleton", "ARMATURE").object = skeleton
    return node, points


def moved(node, points):
    """How far each point of a grid is from its place now."""
    seen = node.evaluated_get(bpy.context.evaluated_depsgraph_get())
    now = np.empty(len(points) * 3, np.float32)
    seen.data.vertices.foreach_get("co", now)
    return (now.reshape(-1, 3)[:, :2] - points).reshape(GRID, GRID, 2)


def looked_up(field, places):
    """The values of a grid at places between its points."""
    at = np.clip((places + ROOM) / (1 + 2 * ROOM) * (GRID - 1), 0, GRID - 1.001)
    corner = at.astype(int)
    share = at - corner
    x, y = corner[..., 0], corner[..., 1]
    total = 0
    for i in (0, 1):
        for k in (0, 1):
            weight = (share[..., 0] if i else 1 - share[..., 0]) * (
                share[..., 1] if k else 1 - share[..., 1]
            )
            total = total + weight[..., None] * field[y + k, x + i]
    return total


def way_back(field, places):
    """From where in the layer each place gets what is seen there."""
    source = places
    for _ in range(TURNS):
        source = places - looked_up(field, source)
    return source - places


def film(rig, skeleton):
    """The picture of all steps and layers, from its upper row down."""
    hung = {name: hang(name, skeleton, rig) for name in LAYERS}
    ticks = (np.arange(CELL) + 0.5) / CELL
    across, down = np.meshgrid(ticks, ticks)
    places = np.stack([across, 1 - down], -1)
    sheet = np.zeros((STEPS * CELL, len(LAYERS) * CELL, 4), np.float32)
    for step in range(STEPS):
        bpy.context.scene.frame_set(step)
        glow = swell(step / STEPS, *rig["roar"][2:])
        for i, name in enumerate(LAYERS):
            cell = sheet[step * CELL : (step + 1) * CELL, i * CELL : (i + 1) * CELL]
            cell[..., :2] = way_back(moved(*hung[name]), places) * (1, -1)
            for layer, (x, y), size, strength in rig["light"]:
                if layer == name:
                    far = np.hypot(across * 100 - x, down * 100 - y) / size
                    cell[..., 2] += strength * glow**2 * np.exp(-(far**2))
    sheet[..., 3] = 1
    return sheet


def save(sheet, path):
    deep, wide = sheet.shape[:2]
    picture = bpy.data.images.new("film", wide, deep, float_buffer=True, is_data=True)
    picture.pixels.foreach_set(sheet[::-1].ravel())
    settings = bpy.context.scene.render.image_settings
    settings.file_format = "OPEN_EXR"
    settings.color_mode, settings.color_depth = "RGB", "16"
    settings.exr_codec = "ZIP"
    picture.save_render(str(path))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("card", type=int, choices=RIGS)
    card = parser.parse_args().card
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.view_settings.view_transform = "Raw"
    skeleton = build_skeleton(RIGS[card]["bones"])
    animate(skeleton, RIGS[card])
    sheet = film(RIGS[card], skeleton)
    print("farthest", np.abs(sheet[..., :2]).max((0, 1)))
    save(sheet, OUT / f"{card}.exr")


if __name__ == "__main__":
    main()
