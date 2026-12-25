"""Build the original C0 mannequin GLB with Python's standard library.

Coordinates are metres, Y up, -Z forward. Run from any directory:
    python source/cast/build_mannequin.py
"""
import json
import math
import struct
from pathlib import Path

OUTPUT = Path(__file__).resolve().parents[2] / "game/cast/mannequin.glb"
PALETTE = {
    "shell": (0.56, 0.68, 0.72, 1.0),
    "trim": (0.16, 0.26, 0.33, 1.0),
    "ink": (0.035, 0.055, 0.075, 1.0),
}

# Joint positions in model space and parent names. Left/right are anatomical.
bones = [
    ("Root", None, (0, 0, 0)),
    ("Hips", "Root", (0, .88, 0)),
    ("Spine", "Hips", (0, 1.04, 0)),
    ("Chest", "Spine", (0, 1.29, 0)),
    ("Neck", "Chest", (0, 1.45, 0)),
    ("Head", "Neck", (0, 1.51, 0)),
]
for side, sign in (("R", 1), ("L", -1)):
    bones += [
        ("Shoulder" + side, "Chest", (sign*.19, 1.37, 0)),
        ("UpperArm" + side, "Shoulder" + side, (sign*.25, 1.34, 0)),
        ("Forearm" + side, "UpperArm" + side, (sign*.35, 1.10, 0)),
        ("Hand" + side, "Forearm" + side, (sign*.40, .88, -.025)),
        ("Thigh" + side, "Hips", (sign*.105, .86, 0)),
        ("Shin" + side, "Thigh" + side, (sign*.115, .46, -.015)),
        ("Foot" + side, "Shin" + side, (sign*.12, .12, 0)),
    ]
joint_ids = {name: i for i, (name, _, _) in enumerate(bones)}
joint_pos = {name: point for name, _, point in bones}
positions, normals, colors, joints, weights, indices = [], [], [], [], [], []


def add(a, b):
    return tuple(x+y for x, y in zip(a, b))


def sub(a, b):
    return tuple(x-y for x, y in zip(a, b))


def scale(a, factor):
    return tuple(x*factor for x in a)


def cross(a, b):
    return (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])


def unit(a):
    return scale(a, 1/math.sqrt(sum(x*x for x in a)))


def vertex(point, normal, color, binding):
    positions.append(point)
    normals.append(unit(normal))
    colors.append(PALETTE[color])
    joints.append(tuple([joint_ids[name] for name, _ in binding] + [0]*(4-len(binding))))
    weights.append(tuple([weight for _, weight in binding] + [0]*(4-len(binding))))


def rigid(name):
    return [(name, 1.0)]


def tube(start, end, profiles, color, segments=20):
    """A closed elliptical ring mesh. Profile rows are t, two radii and skin weights."""
    axis = unit(sub(end, start))
    u = unit(cross(axis, (0, 0, 1)))
    v = cross(u, axis)
    distance = math.dist(start, end)
    first = len(positions)
    for row, (t, rx, rz, binding) in enumerate(profiles):
        before = profiles[max(0, row-1)]
        after = profiles[min(len(profiles)-1, row+1)]
        dt = (after[0]-before[0])*distance
        dx, dz = (after[1]-before[1])/dt, (after[2]-before[2])/dt
        center = add(start, scale(sub(end, start), t))
        for j in range(segments):
            theta = math.tau*j/segments
            c, s = math.cos(theta), math.sin(theta)
            point = add(center, add(scale(u, rx*c), scale(v, rz*s)))
            normal = add(add(scale(u, c/rx), scale(v, s/rz)),
                         scale(axis, -(dx*c*c/rx+dz*s*s/rz)))
            vertex(point, normal, color, binding)
            if row:
                a = first + (row-1)*segments+j
                b = first + (row-1)*segments+(j+1)%segments
                indices.extend((a, a+segments, b, b, a+segments, b+segments))
    # Flat tiny end caps keep the mesh closed.
    for top in (False, True):
        row = len(profiles)-1 if top else 0
        t, _, _, binding = profiles[row]
        center = len(positions)
        vertex(add(start, scale(sub(end, start), t)), scale(axis, 1 if top else -1), color, binding)
        for j in range(segments):
            a = first+row*segments+j
            b = first+row*segments+(j+1)%segments
            indices.extend((center, b, a) if top else (center, a, b))


def oval(center, radii, joint, color, segments=20):
    x, y, z = center
    rx, ry, rz = radii
    profiles = []
    for i in range(15):
        angle = -math.pi/2 + math.pi*i/14
        factor = max(.001, math.cos(angle))
        profiles.append(((1+math.sin(angle))/2, rx*factor, rz*factor, rigid(joint)))
    tube((x, y-ry, z), (x, y+ry, z), profiles, color, segments)


def profile(rows, joint):
    return [(t, x, z, rigid(joint)) for t, x, z in rows]

if __name__ == "__main__":
    # Tapered torso, neck and oversized rounded head give a readable human silhouette.
    tube((0, .97, 0), (0, 1.44, 0), [
        (0, .145, .09, rigid("Hips")),
        (.09, .163, .105, rigid("Hips")),
        (.25, .165, .105, [("Hips", .5), ("Spine", .5)]),
        (.48, .17, .11, rigid("Spine")),
        (.72, .225, .135, [("Spine", .25), ("Chest", .75)]),
        (.86, .235, .124, rigid("Chest")),
        (.95, .15, .105, rigid("Chest")),
        (1, .075, .065, rigid("Chest")),
    ], "shell", 28)
    tube((0, .79, 0), (0, 1.0, 0), profile([(0, .065, .065), (.18, .16, .09), (.45, .178, .115), (.74, .175, .109), (1, .153, .098)], "Hips"), "trim", 28)
    oval((0, 1.445, 0), (.067, .09, .064), "Neck", "trim")
    oval((0, 1.625, -.007), (.155, .163, .14), "Head", "shell", 28)

    for sign, side in ((1, "R"), (-1, "L")):
        # Ears and simple face, all bound to the head.
        oval((sign*.151, 1.62, -.005), (.031, .045, .035), "Head", "shell", 12)
        oval((sign*.057, 1.65, -.131), (.024, .033, .014), "Head", "ink", 16)
        oval((sign*.06, 1.698, -.113), (.032, .009, .011), "Head", "trim", 12)
        shoulder = joint_pos["UpperArm"+side]
        hand = joint_pos["Hand"+side]
        upper, lower, palm = "UpperArm"+side, "Forearm"+side, "Hand"+side
        tube(shoulder, hand, [
            (0, .071, .074, rigid(upper)),
            (.10, .089, .084, rigid(upper)),
            (.30, .077, .072, rigid(upper)),
            (.49, .065, .063, [(upper, .65), (lower, .35)]),
            (.58, .066, .062, [(upper, .2), (lower, .8)]),
            (.76, .063, .058, rigid(lower)),
            (.94, .041, .043, rigid(lower)),
            (1, .038, .039, [(lower, .5), (palm, .5)]),
        ], "shell")
        oval(shoulder, (.093, .10, .093), upper, "trim")
        oval((sign*.411, .835, -.027), (.062, .075, .047), palm, "trim")
        oval((sign*.37, .849, -.061), (.032, .043, .028), palm, "trim")

        thigh, shin, foot = "Thigh"+side, "Shin"+side, "Foot"+side
        tube(joint_pos[thigh], joint_pos[foot], [
            (0, .08, .087, rigid(thigh)),
            (.1, .102, .105, rigid(thigh)),
            (.32, .09, .09, rigid(thigh)),
            (.48, .068, .074, [(thigh, .7), (shin, .3)]),
            (.58, .066, .073, [(thigh, .2), (shin, .8)]),
            (.74, .074, .075, rigid(shin)),
            (.95, .047, .052, rigid(shin)),
            (1, .043, .049, [(shin, .5), (foot, .5)]),
        ], "trim")
        oval((sign*.12, .09, -.057), (.081, .09, .137), foot, "shell")
        oval((sign*.12, .025, -.061), (.082, .025, .139), foot, "trim")

    oval((0, 1.602, -.142), (.026, .032, .028), "Head", "shell", 16)
    oval((0, 1.557, -.129), (.044, .009, .012), "Head", "ink", 16)
    oval((0, 1.305, -.126), (.042, .042, .012), "Chest", "trim", 16)


# Pack GLB with one skin and a node per joint. The bind matrices undo global
# joint translation; there are no axis or scale corrections in the game.
blob = bytearray()
views, accessors = [], []


def accessor(values, fmt, gl_type, component, target=None, bounds=False):
    while len(blob)%4:
        blob.append(0)
    offset = len(blob)
    for value in values:
        if not isinstance(value, (tuple, list)):
            value = (value,)
        blob.extend(struct.pack("<"+fmt, *value))
    view = {"buffer": 0, "byteOffset": offset, "byteLength": len(blob)-offset}
    if target:
        view["target"] = target
    views.append(view)
    item = {"bufferView": len(views)-1, "componentType": component,
            "count": len(values), "type": gl_type}
    if bounds:
        item["min"] = [min(row[i] for row in values) for i in range(len(values[0]))]
        item["max"] = [max(row[i] for row in values) for i in range(len(values[0]))]
    accessors.append(item)
    return len(accessors)-1

def export_glb(destination=OUTPUT, label="Mannequin", uvs=None):
    attrs = {
        "POSITION": accessor(positions, "3f", "VEC3", 5126, 34962, True),
        "NORMAL": accessor(normals, "3f", "VEC3", 5126, 34962),
        "COLOR_0": accessor(colors, "4f", "VEC4", 5126, 34962),
        "JOINTS_0": accessor(joints, "4H", "VEC4", 5123, 34962),
        "WEIGHTS_0": accessor(weights, "4f", "VEC4", 5126, 34962),
    }
    if uvs:
        assert len(uvs) == len(positions)
        attrs["TEXCOORD_0"] = accessor(uvs, "2f", "VEC2", 5126, 34962)
    wide = len(positions) > 65535
    index_accessor = accessor(indices, "I" if wide else "H", "SCALAR", 5125 if wide else 5123, 34963)
    nodes, matrices = [], []
    for name, parent, (x, y, z) in bones:
        node = {"name": name, "translation": sub((x, y, z), joint_pos[parent]) if parent else (x, y, z)}
        children = [joint_ids[n] for n, p, _ in bones if p == name]
        if children:
            node["children"] = children
        nodes.append(node)
        matrices.append((1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -x, -y, -z, 1))
    bind = accessor(matrices, "16f", "MAT4", 5126)
    nodes.append({"name": label+"Mesh", "mesh": 0, "skin": 0})
    data = {
        "asset": {"version": "2.0", "generator": "10 Unread C0 procedural mannequin" if label == "Mannequin" else "10 Unread • "+label},
        "scene": 0, "scenes": [{"nodes": [0, len(bones)]}],
        "nodes": nodes,
        "skins": [{"name": label+"Rig", "joints": list(range(len(bones))), "skeleton": 0,
                   "inverseBindMatrices": bind}],
        "meshes": [{"name": label, "primitives": [{"attributes": attrs, "indices": index_accessor,
                                                        "material": 0}]}],
        "materials": [{"name": label+"Palette", "pbrMetallicRoughness": {
            "baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0, "roughnessFactor": .9}}],
        "buffers": [{"byteLength": len(blob)}], "bufferViews": views, "accessors": accessors,
    }
    write_glb(destination, data)
    print(f"{destination.name}: {len(bones)} joints, {len(positions)} vertices, {len(indices)//3} triangles")


def write_glb(destination, data):
    encoded = json.dumps(data, separators=(",", ":")).encode("utf-8")
    encoded += b" " * (-len(encoded)%4)
    blob.extend(b"\0" * (-len(blob)%4))
    destination.parent.mkdir(parents=True, exist_ok=True)
    with destination.open("wb") as stream:
        stream.write(struct.pack("<4sII", b"glTF", 2, 12+8+len(encoded)+8+len(blob)))
        stream.write(struct.pack("<I4s", len(encoded), b"JSON"))
        stream.write(encoded)
        stream.write(struct.pack("<I4s", len(blob), b"BIN\0"))
        stream.write(blob)


if __name__ == "__main__":
    export_glb()
