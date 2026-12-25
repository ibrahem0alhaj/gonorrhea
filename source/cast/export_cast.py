"""Export the rest skin and socket-local parts from a cast scene with Blender.

Run from the repository root using the character's build script. The mannequin packer
preserves the joint indices expected by avatar.gd, which swaps just the mesh.
"""
from pathlib import Path
import sys

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_mannequin as glb

OUT = glb.OUTPUT.parent
KIT = Path(bpy.data.filepath).stem
LABEL, PARTS = {
    "ibrahim": ("Ibrahim", {"Router", "Frame", "Lens", "Aerial", "Deck", "Arc0", "Arc1", "Arc2"}),
    "omar": ("Omer", {"Pack", "Lid", "Flask", "Drum", "Spicy", "Bucket", "Spill"}),
}[KIT]
SKIN = f"{LABEL} • skin"
GEAR = f"{LABEL} • equipment"


def game(v):
    return (v.x, v.z, -v.y)


def weights(obj, vertex):
    influences = [(glb.joint_ids[obj.vertex_groups[g.group].name], g.weight)
                  for g in vertex.groups if g.weight > 0]
    if not 1 <= len(influences) <= 4:
        raise ValueError(f"{obj.name}: expected 1-4 weights on vertex {vertex.index}")
    total = sum(w for _, w in influences)
    influences.extend([(0, 0)] * (4 - len(influences)))
    return tuple(j for j, _ in influences), tuple(w / total for _, w in influences)


def geometry(objects, origin, skinned=False):
    """Flatten a collection to a single surface, keeping split normals and UV seams."""
    lookup, vertices, indices = {}, [], []
    deps = bpy.context.evaluated_depsgraph_get()
    for source in sorted(objects, key=lambda ob: ob.name):
        if source.type != 'MESH':
            continue
        obj = source.evaluated_get(deps)
        mesh = obj.to_mesh()
        transform = origin.matrix_world.inverted() @ obj.matrix_world if skinned else obj.matrix_local
        normal = transform.to_3x3().inverted().transposed()
        flip = transform.is_negative
        uv = mesh.uv_layers.active
        mesh.calc_loop_triangles()
        points = [game(transform @ v.co) for v in mesh.vertices]
        skin = [weights(obj, v) for v in mesh.vertices] if skinned else None
        for tri in mesh.loop_triangles:
            mat = mesh.materials[tri.material_index]
            # Alpha selects team cloth on the skin or a finish on rigid parts.
            mask = .45 if mat.get("team") else 1.
            if not skinned:
                mask = 0. if mat.get("lit") else (.5 if mat.get("surface") == "carbon" else 1.)
            color = (*mat.diffuse_color[:3], mask)
            for loop in (reversed(tri.loops) if flip else tri.loops):
                idx = mesh.loops[loop].vertex_index
                direction = game((normal @ mesh.corner_normals[loop].vector).normalized())
                data = (points[idx], direction, color)
                if skinned:
                    u, v = uv.data[loop].uv
                    if mat.get("surface") == "portrait":
                        u += 1.
                    # Round bevel interpolation noise below a tenth of one atlas texel.
                    data += (*skin[idx], (round(u * 8192) / 8192, round((1. - v) * 8192) / 8192))
                if data not in lookup:
                    lookup[data] = len(vertices)
                    vertices.append(data)
                indices.append(lookup[data])
        obj.to_mesh_clear()
    if not vertices:
        raise ValueError(f"{origin.name}: empty mesh")
    return list(zip(*vertices)), indices


def body(rig):
    rig.data.pose_position = 'REST'
    bpy.context.view_layer.update()
    for name, parent, point in glb.bones:
        bone = rig.data.bones[name]
        if (bone.parent.name if bone.parent else None) != parent or any(
                abs(x - y) > .00001 for x, y in zip(game(bone.head_local), point)):
            raise ValueError(f"Unexpected bind pose for {name}")
    fields, glb.indices = geometry(bpy.data.collections[SKIN].all_objects, rig, True)
    glb.positions, glb.normals, glb.colors, glb.joints, glb.weights, uv = fields
    glb.export_glb(OUT / f"{KIT}.glb", LABEL, uv)


def equipment():
    # The local pivot, not the display pose in Blender, drives each animated part.
    pivots = [o for o in bpy.data.collections[GEAR].all_objects if "piece" in o]
    if len(pivots) != len(PARTS) or {o["piece"] for o in pivots} != PARTS:
        raise ValueError("Check the equipment pivot names before exporting")
    glb.blob.clear()
    glb.views.clear()
    glb.accessors.clear()
    meshes, nodes = [], []
    for pivot in sorted(pivots, key=lambda o: o["piece"]):
        name = pivot["piece"]
        (points, normals, colors), indices = geometry(pivot.children, pivot)
        attrs = {
            "POSITION": glb.accessor(points, "3f", "VEC3", 5126, 34962, True),
            "NORMAL": glb.accessor(normals, "3f", "VEC3", 5126, 34962),
            "COLOR_0": glb.accessor(colors, "4f", "VEC4", 5126, 34962),
        }
        index = glb.accessor(indices, "H", "SCALAR", 5123, 34963)
        nodes.append({"name": name, "mesh": len(meshes)})
        meshes.append({"name": name, "primitives": [{"attributes": attrs, "indices": index}]})
    glb.write_glb(OUT / f"{KIT}_parts.glb", {
        "asset": {"version": "2.0", "generator": f"10 Unread • {LABEL}"},
        "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}],
        "nodes": nodes, "meshes": meshes, "accessors": glb.accessors,
        "bufferViews": glb.views, "buffers": [{"byteLength": len(glb.blob)}],
    })
    print(f"{LABEL}: {len(nodes)} equipment meshes")


if __name__ == "__main__":
    (armature,) = (obj for obj in bpy.context.scene.objects if obj.type == 'ARMATURE')
    body(armature)
    equipment()
