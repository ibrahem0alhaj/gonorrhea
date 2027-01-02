"""Export the rest skin and socket-local parts from a cast scene with Blender.

Run from the repository root using the character's build script. The mannequin packer
preserves the joint indices expected by avatar.gd, which swaps just the mesh.
"""
from pathlib import Path
import sys

import bpy
from mathutils import Color

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_mannequin as glb

OUT = glb.OUTPUT.parent
KIT = Path(bpy.data.filepath).stem
LABEL, PARTS = {
    "ibrahim": ("Ibrahim", {"Router", "Frame", "Lens", "Aerial", "Deck", "Arc0", "Arc1", "Arc2"}),
    "weezly": ("Weezly", {"Pouch", "Tin", "Lid"}),
    "adham": ("Adham", {"Skewer", "Mug"}),
    "akeel": ("Akeel", {"Gold", "Black", "Thumb", "Index"}),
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


def palette():
    """Store each Blender paint swatch as a highlight, midtone and shadow column."""
    paints = sorted((m for m in bpy.data.materials if m.name.startswith("Ink / ")),
                    key=lambda m: m.name)
    if not paints:
        raise ValueError("Missing Ink palette")
    columns = []
    for mat in paints:
        ramp = next((n.color_ramp for n in mat.node_tree.nodes if n.type == "VALTORGB"), None)
        if ramp and (len(ramp.elements) != 3 or ramp.interpolation != "CONSTANT"):
            raise ValueError(f"{mat.name}: expected a three-step ink ramp")
        columns.append([e.color[:] for e in ramp.elements] if ramp else [mat.diffuse_color[:]] * 3)
    # Blender's first pixel is at the bottom. The upper row in Godot is the highlight.
    image = bpy.data.images.new("Ink swatches", width=len(columns), height=3, alpha=False)
    # Byte images store sRGB. Convert linear node values before quantizing the dark inks.
    pixels = []
    for row in zip(*columns):
        for color in row:
            pixels.extend((*Color(color[:3]).from_scene_linear_to_srgb(), 1.))
    image.pixels[:] = pixels
    image.file_format = "PNG"
    image.filepath_raw = str(OUT / f"{KIT}_ink.png")
    image.save()
    bpy.data.images.remove(image)
    return {mat.name: (i + .5) / len(paints) for i, mat in enumerate(paints)}


def geometry(objects, origin, swatches, skinned=False):
    """Flatten to one surface. UV stores the swatch and the artist's outline width."""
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
        width = source.get("pen", 0.) / 16.
        texcoords = mesh.uv_layers.active
        mesh.calc_loop_triangles()
        points = [game(transform @ v.co) for v in mesh.vertices]
        skin = [weights(obj, v) for v in mesh.vertices] if skinned else None
        for tri in mesh.loop_triangles:
            mat = mesh.materials[tri.material_index]
            mask = .45 if skinned and mat.get("team") else (0. if mat.get("lit") else 1.)
            if mat.get("logo"):
                if not texcoords:
                    raise ValueError(f"{source.name}: missing logo UVs")
                mask = .75
            color = (*mat.diffuse_color[:3], mask)
            uv = (swatches[mat.name], width)
            for loop in (reversed(tri.loops) if flip else tri.loops):
                idx = mesh.loops[loop].vertex_index
                direction = game((normal @ mesh.corner_normals[loop].vector).normalized())
                data = (points[idx], direction, color)
                if skinned:
                    data += skin[idx]
                if mask == .75:
                    # Keep the printed patch in its parent's single draw surface.
                    u, v = texcoords.data[loop].uv
                    uv = (u, 1. - v)
                data += (uv,)
                if data not in lookup:
                    lookup[data] = len(vertices)
                    vertices.append(data)
                indices.append(lookup[data])
        obj.to_mesh_clear()
    if not vertices:
        raise ValueError(f"{origin.name}: empty mesh")
    return list(zip(*vertices)), indices


def body(rig, swatches):
    rig.data.pose_position = 'REST'
    bpy.context.view_layer.update()
    for name, parent, point in glb.bones:
        bone = rig.data.bones[name]
        if (bone.parent.name if bone.parent else None) != parent or any(
                abs(x - y) > .00001 for x, y in zip(game(bone.head_local), point)):
            raise ValueError(f"Unexpected bind pose for {name}")
    fields, glb.indices = geometry(bpy.data.collections[SKIN].all_objects, rig, swatches, True)
    glb.positions, glb.normals, glb.colors, glb.joints, glb.weights, uv = fields
    glb.export_glb(OUT / f"{KIT}.glb", LABEL, uv)


def equipment(swatches):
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
        (points, normals, colors, uv), indices = geometry(pivot.children, pivot, swatches)
        attrs = {
            "POSITION": glb.accessor(points, "3f", "VEC3", 5126, 34962, True),
            "NORMAL": glb.accessor(normals, "3f", "VEC3", 5126, 34962),
            "COLOR_0": glb.accessor(colors, "4f", "VEC4", 5126, 34962),
            "TEXCOORD_0": glb.accessor(uv, "2f", "VEC2", 5126, 34962),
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
    swatches = palette()
    body(armature, swatches)
    equipment(swatches)
