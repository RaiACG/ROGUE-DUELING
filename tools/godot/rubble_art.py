"""Breaks a slab of the duel table into pieces, with Blender: the debris of heavy blows (rubble.gdshader).

All pieces are in one mesh, each around the same middle and about 1 wide. Their places on a picture tell the game what it
needs to know: across, which piece it is; upwards, whether a side is BROKEN, the WORN rim or the POLISHED top.

Needs Blender as a Python module (pip install bpy pillow). Usage: rubble_art.py [OUT.obj]
"""

import argparse
import math
import random
from pathlib import Path

import bpy  # first: it brings bmesh and mathutils along
import bmesh
from blender_studio import add_object, make_material
from mathutils import Vector

OUT = Path(__file__).resolve().parents[2] / "android/godot/art/rubble/rubble.obj"
SEED = 11
PIECES = 6
BROKEN, WORN, POLISHED = 0.125, 0.5, 0.875
WHOLE = "whole"
THICK = 0.42
BREAKS = (4, 6)  # how many go around a piece
REACH = (0.3, 0.52)  # how far from its middle they are
SLANT = 0.45
RIM = 0.04
CHIP = 0.06  # how far a broken side juts out


def cut(shape, spot, way):
    """Takes away all that lies beyond a plane and closes the hole."""
    parts = shape.verts[:] + shape.edges[:] + shape.faces[:]
    found = bmesh.ops.bisect_plane(
        shape, geom=parts, plane_co=spot, plane_no=way, clear_outer=True
    )
    edges = [part for part in found["geom_cut"] if isinstance(part, bmesh.types.BMEdge)]
    bmesh.ops.edgeloop_fill(shape, edges=edges)


def top_of(shape):
    shape.normal_update()
    return max(shape.faces, key=lambda face: face.normal.z * face.calc_area())


def break_out(chance):
    """A block of the slab with breaks all around it."""
    shape = bmesh.new()
    bmesh.ops.create_cube(shape, size=2)
    bmesh.ops.scale(shape, vec=(1, 1, THICK / 2), verts=shape.verts)
    count = chance.randint(*BREAKS)
    for at in range(count):
        turn = math.tau * (at + chance.uniform(-0.3, 0.3)) / count
        away = Vector((math.cos(turn), math.sin(turn), 0))
        way = away + Vector((0, 0, chance.uniform(-SLANT, SLANT)))
        cut(shape, away * chance.uniform(*REACH), way.normalized())
    return shape


def roughen(shape, chance):
    """Wears the rim of the top and chips the broken sides. A layer keeps 2 at the top's corners, 1 at the rim's."""
    edges = top_of(shape).edges[:]
    bmesh.ops.bevel(shape, geom=edges, offset=RIM, segments=1, affect="EDGES")
    whole = shape.verts.layers.float.new(WHOLE)
    top = top_of(shape)
    beside = {face for edge in top.edges for face in edge.link_faces}
    for vert in {vert for face in beside for vert in face.verts}:
        vert[whole] = 2 if vert in top.verts else 1
    broken = [edge for edge in shape.edges if wholeness(edge, whole) < 1]
    # Every corner is another one afterwards; new ones lie between their neighbours in the layer too.
    bmesh.ops.subdivide_edges(shape, edges=broken, cuts=1, use_grid_fill=True)
    whole = shape.verts.layers.float[WHOLE]
    for vert in shape.verts:
        if vert[whole] < 1:
            vert.co += Vector([chance.uniform(-CHIP, CHIP) for _ in range(3)])
    bmesh.ops.triangulate(shape, faces=shape.faces[:])


def wholeness(part, layer):
    """What the most broken corner of an edge or a face holds."""
    return min(vert[layer] for vert in part.verts)


def label(shape, piece):
    spots = shape.loops.layers.uv.new("kind")
    whole = shape.verts.layers.float[WHOLE]
    for face in shape.faces:
        kind = (BROKEN, WORN, POLISHED)[int(wholeness(face, whole))]
        for loop in face.loops:
            loop[spots].uv = ((piece + 0.5) / PIECES, kind)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", nargs="?", default=OUT)
    options = parser.parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    chance = random.Random(SEED)
    stone = make_material("stone")
    for piece in range(PIECES):
        shape = break_out(chance)
        roughen(shape, chance)
        label(shape, piece)
        mesh = bpy.data.meshes.new(f"piece{piece}")
        shape.to_mesh(mesh)
        add_object(mesh.name, mesh, stone, None)
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.scene.objects[0]
    bpy.ops.object.join()
    bpy.ops.wm.obj_export(filepath=str(options.out), export_materials=False)


if __name__ == "__main__":
    main()
