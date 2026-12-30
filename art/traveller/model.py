"""根据祈愿旅人三视图搭建角色。局部坐标以原始像素为单位，写入时换算成米。"""

from math import sin, cos, pi, radians, sqrt
from collections import defaultdict
import bpy
import bmesh
from mathutils import Vector, Matrix
from palette import RAMPS, NAMES

UNIT = 0.025
HIPS = 38.8
KNEE = 21.45
ANKLE = 3.55
NECK = 60.9
ARM = 58.1
ELBOW = 47.0
WRIST = 36.95
AX = 6.4
LX = 3.0
SIDES = (("R", -1), ("L", 1))
BONES = {}
MATS = {}
PANEL = []
RIG = None
PARTS = defaultdict(list)


def xyz(x, y, z):
    return Vector((x, y, z))


def rot_x(a):
    return Matrix.Rotation(radians(a), 3, "X")


def rot_y(a):
    return Matrix.Rotation(radians(a), 3, "Y")


def rot_z(a):
    return Matrix.Rotation(radians(a), 3, "Z")


def make_materials():
    for key, colors in RAMPS.items():
        mat = bpy.data.materials.new(key)
        mat.use_nodes = True
        i = colors.split()
        h = i[len(i) // 2 + int(key in ("face", "hair", "hair_low", "steel"))]
        h = {
            "cloth": "1e2d45",
            "lining": "394c62",
            "leather": "533836",
            "pants": "212334",
            "red": "b41c24",
            "boot": "34242b",
        }.get(key, h)
        color = [(int(h[j : j + 2], 16) / 255.0) ** 2.2 for j in (0, 2, 4)] + [1.0]
        mat.diffuse_color = color
        mat.pass_index = NAMES.index(key)
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = color
        if key in ("steel", "steel_lip", "gold"):
            bsdf.inputs["Metallic"].default_value = 0.58
            bsdf.inputs["Roughness"].default_value = 0.32
        else:
            bsdf.inputs["Roughness"].default_value = 0.75
        MATS[key] = mat


def rig_setup():
    global RIG
    arm = bpy.data.armatures.new("旅人骨架")
    RIG = bpy.data.objects.new("Traveller | 祈愿旅人", arm)
    bpy.context.collection.objects.link(RIG)
    bpy.context.view_layer.objects.active = RIG
    RIG.select_set(True)
    RIG.show_in_front = False
    arm.display_type = "STICK"
    bpy.ops.object.mode_set(mode="EDIT")

    def bone(name, p, q, parent=None):
        b = arm.edit_bones.new(name)
        b.head = Vector(p) * UNIT
        b.tail = Vector(q) * UNIT
        if parent:
            b.parent = arm.edit_bones[parent]
        BONES[name] = (Vector(p), Vector(q), parent)

    bone("Root", (0, 0, 0), (0, 0, 4))
    bone("Pelvis", (0, 0, HIPS), (0, 0, 44), "Root")
    bone("Spine", (0, 0, 44), (0, 0, NECK), "Pelvis")
    bone("Head", (0, 0, NECK), (0, 0, 69), "Spine")
    bone("Bell", (-3.25, -4.2, 56.9), (-3.25, -4.2, 53.5), "Spine")
    bone("ScarfPin", (2.9, 2.25, 58.6), (2.9, 3.95, 58.45), "Spine")
    bone("Eyes", (0, -3.5, 66.1), (0, -3.5, 66.8), "Head")
    for suffix, s in SIDES:
        x = s * AX
        bone("Upper." + suffix, (x, 0, ARM), (x, 0, ELBOW), "Spine")
        bone("Fore." + suffix, (x, 0, ELBOW), (x, 0, WRIST), "Upper." + suffix)
        bone("Hand." + suffix, (x, 0, WRIST), (x, 0, 32.9), "Fore." + suffix)
        x = s * LX
        bone("Thigh." + suffix, (x, 0, HIPS), (x, 0, KNEE), "Pelvis")
        bone("Calf." + suffix, (x, 0, KNEE), (x, 0, ANKLE), "Thigh." + suffix)
        bone("Foot." + suffix, (x, 0, ANKLE), (x, -5.5, 1), "Calf." + suffix)
    bpy.ops.object.mode_set(mode="OBJECT")
    return RIG


def mesh(name, verts, faces, mat, bone, smooth=True, independent=False):
    # 同一肢体的细节先合批，保留逐面材质，便于在 Blender 中继续编辑。
    if not independent:
        PARTS[bone].append((name, verts, faces, mat, smooth))
        return
    data = bpy.data.meshes.new(name)
    data.from_pydata([Vector(v) * UNIT for v in verts], [], faces)
    if isinstance(mat, str):
        mat = [mat] * len(faces)
    keys = list(dict.fromkeys(mat))
    for k in keys:
        data.materials.append(MATS[k])
    for p, m in zip(data.polygons, mat):
        p.material_index = keys.index(m)
        p.use_smooth = smooth if isinstance(smooth, bool) else smooth[p.index]
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.parent = RIG
    vg = obj.vertex_groups.new(name=bone)
    vg.add(list(range(len(verts))), 1.0, "REPLACE")
    obj.modifiers.new("骨骼变形", "ARMATURE").object = RIG
    return obj


def assemble():
    for bone, parts in PARTS.items():
        vs, fs, ms, ss = [], [], [], []
        for name, verts, faces, mat, smooth in parts:
            n = len(vs)
            vs.extend(verts)
            fs.extend([tuple(n + j for j in f) for f in faces])
            ms.extend([mat] * len(faces) if isinstance(mat, str) else mat)
            ss.extend([smooth] * len(faces))
        mesh(bone + " · " + parts[0][0], vs, fs, ms, bone, ss, independent=True)
    PARTS.clear()


def ring_faces(n, count):
    return [
        (i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j)
        for i in range(count - 1)
        for j in range(n)
    ] + [tuple(reversed(range(n))), tuple(range((count - 1) * n, count * n))]


def loft(name, bone, mat, rows, n=16, shape=None, smooth=True):
    # 每一行表示高度、横半径、纵半径及截面中心偏移。
    verts = []
    for i, row in enumerate(rows):
        z, w, d, x, y = (list(row) + [0, 0])[:5]
        for j in range(n):
            a = j * 2 * pi / n
            v = xyz(x + sin(a) * w, y - cos(a) * d, z)
            verts.append(shape(v, a, i) if shape else v)
    mesh(name, verts, ring_faces(n, len(rows)), mat, bone, smooth)


def egg(name, bone, mat, center, radius, n=12, m=8, rot=None):
    x, y, z = center
    w, d, h = radius
    rows = []
    for i in range(m + 1):
        a = (i / m - 0.5) * (pi - 0.015)
        rows.append((z + h * sin(a), w * cos(a), d * cos(a), x, y))

    def warp(v, a, i):
        return Vector(center) + rot @ (v - Vector(center))

    loft(name, bone, mat, rows, n, warp if rot is not None else None)


def band(name, bone, mat, points, rr, depth=1, n=8, vector=None, smooth=True):
    # 椭圆截面沿路径平行移动，制作发束、布褶、绣线和金属包边。
    pts = [Vector(p) for p in points]
    last = Vector(vector) if vector else None
    verts = []
    for j, p in enumerate(pts):
        t = (pts[min(j + 1, len(pts) - 1)] - pts[max(j - 1, 0)]).normalized()
        if last is None:
            last = t.orthogonal().normalized()
        axis = (last - t * last.dot(t)).normalized()
        if axis.length < 0.001:
            axis = t.orthogonal().normalized()
        other = t.cross(axis).normalized()
        last = axis
        r = rr[j] if isinstance(rr, (tuple, list)) else rr
        for i in range(n):
            a = i * pi * 2 / n
            verts.append(p + r * (axis * cos(a) + other * depth * sin(a)))
    mesh(name, verts, ring_faces(n, len(pts)), mat, bone, smooth)


def outline(name, bone, mat, x, y, z, w, h, r=0.11):
    p = [(x - w, y, z - h), (x - w, y, z + h), (x + w, y, z + h), (x + w, y, z - h), (x - w, y, z - h)]
    for a, b in zip(p, p[1:]):
        band(name, bone, mat, [a, b], r)


def face_and_hair():
    b = "Head"
    loft(
        "面部",
        b,
        "face",
        [
            (62.31, 0.57, 0.78, 0, -2.0),
            (62.6, 1.25, 1.53, 0, -1.55),
            (63.0, 1.85, 2.18, 0, -1.18),
            (63.8, 2.54, 2.91, 0, -0.71),
            (65.1, 3.34, 3.59, 0, -0.36),
            (66.15, 3.48, 3.77, 0, -0.14),
            (67.4, 3.51, 3.77),
            (68.6, 3.31, 3.29),
            (69.7, 2.61, 2.6),
            (70.38, 0.84, 1.1),
        ],
        22,
    )
    loft(
        "鼻尖",
        b,
        "face",
        [
            (64.4, 0.31, 0.27, 0, -3.7),
            (64.82, 0.47, 0.48, 0, -3.95),
            (65.05, 0.28, 0.5, 0, -3.91),
            (66, 0.21, 0.24, 0, -3.75),
        ],
        10,
    )
    band(
        "唇线",
        b,
        "blush",
        [(-0.84, -3.54, 63.69), (0, -3.72, 63.66), (0.84, -3.54, 63.69)],
        [0.025, 0.106, 0.025],
    )
    for _, s in SIDES:
        egg("耳廓", b, "blush", (3.39 * s, 0.28, 65.05), (0.65, 0.73, 1.06))
        egg("耳缘", b, "face", (3.59 * s, 0.2, 65.1), (0.52, 0.54, 0.84))
        egg("眼白", "Eyes", "white", (s * 1.82, -3.31, 66.0), (1.01, 0.28, 0.54), rot=rot_z(28 * s))
        egg("虹膜", "Eyes", "eye", (s * 1.74, -3.575, 66.0), (0.5, 0.25, 0.56), rot=rot_z(26 * s))
        egg("瞳孔", "Eyes", "ink", (s * 1.64, -3.76, 66.1), (0.24, 0.12, 0.34))
        band(
            "睫毛",
            b,
            "ink",
            [
                (s * 0.83, -3.9, 66.16),
                (s * 1.81, -3.69, 66.51),
                (s * 2.56, -3.11, 66.57),
                (s * 3.08, -2.68, 66.74),
            ],
            [0.08, 0.21, 0.19, 0.012],
        )
        band(
            "眉毛",
            b,
            "hair_low",
            [(s * 0.67, -3.82, 66.89), (s * 2.11, -3.32, 67.34), (s * 2.83, -2.62, 67.26)],
            [0.06, 0.15, 0.04],
        )

    # 白发的基体向后压低，鬓角、碎发和后颈分束成形。
    def shape(v, a, i):
        v.z += max(0, cos(a)) ** 1.45 * (4.48 * max(0, 1 - i / 4))
        v.y += 0.24
        return v

    loft(
        "发冠",
        b,
        "hair",
        [
            (62.95, 2.75, 3.1, 0, 0.38),
            (64.4, 3.77, 4.22, 0, 0.11),
            (66.54, 4.27, 4.65),
            (68.23, 4.05, 4.33),
            (69.7, 3.43, 3.67),
            (70.9, 2.46, 2.76),
            (71.56, 1.11, 1.32),
            (71.72, 0.19, 0.24),
        ],
        24,
        shape,
    )
    for s in (-1, 1):
        band(
            "耳后翘发",
            b,
            "hair",
            [
                (s * 1.4, 3.28, 69.81),
                (s * 1.9, 4.1, 67.66),
                (s * 2.57, 4.78, 66.43),
                (s * 3.19, 5.85, 66.78),
            ],
            [0.46, 1.01, 0.6, 0.013],
            0.67,
            vector=(0, 0, 1),
        )
        band(
            "后发",
            b,
            "hair_low",
            [
                (s * 2.61, 3.05, 67.21),
                (s * 2.95, 3.57, 65.06),
                (s * 2.89, 4.65, 63.79),
                (s * 2.01, 5.5, 64.02),
            ],
            [0.49, 0.97, 0.63, 0.032],
            0.69,
            vector=(0, 0, 1),
        )
    # 后脑到肩颈的细短发。
    for j in range(13):
        a = (0.39 + 0.102 * j) * pi
        ca, sa = cos(a), sin(a)
        r = 4.15 - 0.3 * cos(j * 1.2)
        end = 62.5 + 1.74 * abs(sa) ** 3 + 0.62 * sin(j * 3.7)
        if j == 5 or j == 8:
            end -= 1.64
        points = [
            (sa * 2, -ca * 2, 69.7),
            (sa * 3.71, -ca * 3.88 + 0.38, 67.7),
            (sa * r, -ca * r + 0.49, 65.39),
            (sa * (r - 0.61), -ca * (r - 0.5) + 0.65, 63.96),
            (sa * (r + 0.21) + 0.42 * sin(j), -ca * (r + 0.37) + 1.03, end),
        ]
        band(
            "颈后短发",
            b,
            "hair_low" if j % 3 == 0 else "hair",
            points,
            [0.35, 0.97, 0.95, 0.68, 0.028],
            0.57,
            vector=(ca, sa, 0),
        )
    for s in [-1, 1]:
        for j in range(4):
            a = s * (0.82 + 0.23 * j)
            c, d = sin(a), -cos(a)
            pts = [
                (-0.69, 0, 71.42),
                (c * 2.55, d * 2.32, 70.88),
                (c * 4, d * 3.84, 69.02),
                (c * 4.21, d * 4.36, 66.91),
                (c * (4.35 + 0.25 * (j % 2)), d * 4.16 + 0.4, 65.68),
                (c * (4.09 + 0.97 * (j % 2)), d * 4.05 + 1.62, 64.1 + 0.48 * j + 0.44 * s),
            ]
            band(
                "鬓发",
                b,
                "hair_hi" if j == 1 else "hair",
                pts,
                [0.3, 0.87, 1.05, 0.87, 0.55, 0.017],
                0.53,
                vector=(-d, c, 0),
            )
        band(
            "垂下的鬓角",
            b,
            "hair_low",
            [
                (3.46 * s, -2.26, 68.5),
                (3.73 * s, -2.46, 66.95),
                (3.56 * s, -1.81, 64.33),
                (3.23 * s, -2.04, 63.14),
            ],
            [0.35, 0.7, 0.54, 0.018],
            0.68,
            vector=(0.49, s * 0.87, 0),
        )
    fringe = [
        [
            (-0.98, -0.35, 71.47),
            (-1.83, -2.55, 70.67),
            (-2.96, -3.45, 68.81),
            (-3.4, -3, 66.81),
            (-3.81, -2.48, 65.12),
        ],
        [
            (-0.63, -0.42, 71.69),
            (-1.29, -2.91, 70.43),
            (-2.09, -4.06, 68.9),
            (-2.35, -3.94, 67.1),
            (-2.29, -3.58, 66.02),
        ],
        [
            (-0.69, -0.39, 71.52),
            (-1.1, -2.66, 70.64),
            (-0.87, -4.46, 68.73),
            (-0.34, -4.42, 66.46),
            (0.51, -4.01, 65.36),
        ],
        [
            (-0.68, -0.78, 71.52),
            (0.55, -3.38, 70.43),
            (1.0, -4.42, 68.79),
            (1.02, -4.53, 67.74),
            (0.77, -4.21, 66.35),
        ],
        [
            (-0.69, -0.32, 71.59),
            (1.71, -2.46, 70.44),
            (2.76, -3.54, 68.81),
            (3.02, -3.11, 67.77),
            (3.75, -2.4, 66.13),
        ],
    ]
    for i, path in enumerate(fringe):
        band(
            "刘海",
            b,
            "hair_hi" if i in [1, 3] else "hair",
            path,
            [0.16, 0.84, 0.91, 0.56, 0.02],
            0.52,
            vector=(1, 0, 0),
        )
    band(
        "发梢",
        b,
        "hair_hi",
        [
            (-0.63, -0.58, 71.33),
            (-0.87, -1.62, 72.34),
            (-0.91, -2.74, 72.94),
            (-0.62, -3.71, 72.32),
            (-0.21, -4.1, 72.22),
        ],
        [0.4, 0.38, 0.19, 0.103, 0.017],
    )
    band(
        "翘发",
        b,
        "hair",
        [(-0.65, -0.25, 71.53), (-1.1, 0.79, 71.84), (-1.0, 2.12, 71.47), (-1.21, 3.42, 71.21)],
        [0.27, 0.36, 0.24, 0.035],
    )


def torso():
    b = "Spine"
    loft(
        "上衣",
        b,
        "cloth",
        [
            (42.5, 4.27, 3.12),
            (44.6, 4.28, 3.24),
            (46.4, 4.44, 3.32),
            (48.1, 4.58, 3.38),
            (49.6, 4.55, 3.27),
            (52.1, 5.27, 3.43),
            (55.1, 6.43, 3.87, 0, -0.1),
            (57.8, 6.77, 3.74),
            (58.7, 6.41, 3.56),
            (60.03, 3.59, 2.91),
            (60.42, 2.05, 2.04),
        ],
        24,
    )
    loft("脖颈", b, "blush", [(59.05, 2.14, 2.19), (61.27, 1.99, 1.91), (63.45, 2.15, 2.09, 0, 0.1)], 16)
    loft(
        "立领",
        b,
        "ink",
        [(58.65, 2.7, 2.61), (61.8, 3.21, 3.14), (62.49, 3.77, 3.59)],
        20,
        lambda v, a, i: v + xyz(0, 0, -2.21 * max(cos(a), 0) ** 5),
    )
    for s in [-1, 1]:
        band(
            "领缘",
            b,
            "lining",
            [
                (0, -3.52, 60.21),
                (2.19 * s, -2.91, 61.6),
                (3.74 * s, -0.38, 62.5),
                (2.23 * s, 2.81, 62.61),
                (0, 3.62, 62.5),
            ],
            [0.07, 0.14, 0.19, 0.16, 0.18],
        )
        band(
            "腰侧裁片",
            b,
            "lining",
            [
                (s * 4.45, -0.48, 44.7),
                (s * 4.47, -0.93, 48.27),
                (s * 4.36, -1.87, 51.07),
                (s * 5.2, -1.99, 54.31),
            ],
            [0.14, 0.42, 0.36, 0.23],
            0.38,
            vector=(0.33, s * 0.67, 0),
        )
        band(
            "前襟滚边",
            b,
            "ink",
            [
                (s * 0.88, -3.26, 44.2),
                (s * 0.63, -3.42, 48.1),
                (s * 0.18, -3.76, 53.0),
                (s * 4.77, -2.69, 57.15),
            ],
            [0.15, 0.18, 0.16, 0.14],
        )
    band(
        "斜襟",
        b,
        "lining",
        [
            (4.8, -2.92, 57.31),
            (3.01, -3.58, 55.2),
            (0.75, -4.08, 53.78),
            (-2.23, -3.54, 52.2),
            (-2.04, -3.16, 50.82),
        ],
        [0.33, 1.15, 1.03, 0.6, 0.1],
        0.22,
        vector=(0, 0, 1),
    )
    for i in range(3):
        egg(
            "扣子",
            b,
            "gold",
            (-1.9 + i * 0.23, -3.36 + min(0.32, 0.16 * i), 52 - i * 2.35),
            (0.21, 0.13, 0.22),
        )
    b = "Pelvis"
    loft(
        "裤腰",
        b,
        "pants",
        [
            (36.4, 4.59, 3.04),
            (38.23, 5.5, 3.73),
            (41.85, 5.35, 3.47),
            (44.75, 4.65, 3.53),
            (45.95, 4.39, 3.22),
        ],
        22,
    )
    for j, z in enumerate([42.83, 44.75]):
        d = 3.86 + 0.87 * (1 - j)
        loft(
            "束带",
            b,
            "leather",
            [
                (z - 0.72, 6.59 - 1.4 * j, d),
                (z - 0.6, 6.63 - 1.38 * j, d + 0.07),
                (z + 0.53, 6.17 - 1.12 * j, d + 0.07),
                (z + 0.67, 6.16 - 1.09 * j, d),
            ],
            24,
            lambda v, a, i: v + xyz(0, 0, 0.32 * j - sin(a) * (1 - j) * 1.13),
        )
        x = -0.49 + 1.92 * (1 - j)
        outline("铜扣", b, "gold", x, -d - 0.15, z + 0.32 * j - (1 - j) * 0.36, 1.12, 0.63, 0.16)
    loft(
        "皮袋",
        b,
        "boot",
        [
            (38.95, 1.15, 0.63, -3.87, -4.35),
            (39.31, 1.36, 0.72, -3.88, -4.22),
            (42.92, 1.31, 0.69, -3.51, -3.96),
        ],
        10,
    )
    loft(
        "皮袋盖",
        b,
        "leather",
        [
            (40.66, 1.31, 0.71, -3.68, -4.13),
            (41.17, 1.48, 0.83, -3.68, -4.17),
            (42.86, 1.39, 0.75, -3.53, -4.01),
        ],
        10,
    )
    egg("皮袋扣", b, "gold", (-3.7, -5.02, 41.32), (0.24, 0.19, 0.24))
    b = "Spine"

    def drape(v, a, i):
        v.z += 0.62 * sin(2 * a + 0.89 * i) - (1.42 if i < 2 else 1.16) * max(cos(a), 0) ** 3
        return v

    loft(
        "祈愿布",
        b,
        "red",
        [
            (56.18, 4.38, 4.44),
            (57.56, 5.84, 5.38),
            (59.04, 5.55, 5.14),
            (60.62, 4.01, 4.32),
            (60.96, 3.98, 4.07),
        ],
        27,
        drape,
    )
    for i in range(3):
        path = []
        for n in range(22):
            a = n / 21 * pi * 2
            path.append(
                (
                    (4.67 + i * 0.49) * sin(a),
                    -(4.42 + i * 0.41) * cos(a),
                    60.34 - i * 1.24 + 0.61 * sin(a * 0.999 + i * 0.85) - 1.37 * max(cos(a), 0) ** 2,
                )
            )
        band("领巾褶皱", b, ["red", "red", "red_low"][i], path, 0.54 + i * 0.08, 0.9)
    band(
        "短巾",
        b,
        "red",
        [
            (1.12, -4.59, 56.24),
            (1.64, -4.61, 54.52),
            (2.04, -4.13, 51.88),
            (2.21, -3.55, 49.97),
            (1.41, -3.47, 47.2),
        ],
        [0.75, 1.48, 1.57, 1.11, 0.012],
        0.29,
        vector=(1, 0, 0),
    )
    band(
        "短巾折痕",
        b,
        "red_low",
        [(1.26, -4.95, 56.24), (1.79, -4.94, 54.52), (1.68, -4.61, 51.88), (1.8, -3.9, 49.6)],
        [0.14, 0.28, 0.22, 0.019],
    )
    for j in range(3):
        band(
            "补针",
            b,
            "gold",
            [
                (2.69 - j * 0.44, -4.49 + 0.2 * j, 52.9 - j * 0.95),
                (3.1 - j * 0.44, -4.49 + 0.2 * j, 52.62 - j * 0.95),
            ],
            0.071,
        )
    egg("布结", b, "red_low", (2.85, 2.63, 58.46), (2.32, 2.15, 1.84))
    band(
        "束结翻边", b, "red",
        [(1.2, 4.28, 60.1), (2.75, 4.67, 59.2), (3.8, 4.22, 57.6)],
        [0.65, 1.04, 0.55], 0.65,
    )
    bell = "Bell"
    cx, cy = -3.25, -4.2
    band(
        "钟环",
        bell,
        "gold",
        [
            (cx - 0.34, cy, 56.21),
            (cx - 0.32, cy, 56.86),
            (cx, cy - 0.1, 57.14),
            (cx + 0.39, cy, 56.94),
            (cx + 0.34, cy, 56.17),
        ],
        0.16,
    )
    loft(
        "小铜铃",
        bell,
        "gold",
        [
            (53.14, 1.29, 1.24, cx, cy),
            (53.44, 1.19, 1.16, cx, cy),
            (54.84, 0.79, 0.82, cx, cy),
            (55.65, 0.7, 0.65, cx, cy),
            (56.19, 0.41, 0.46, cx, cy),
            (56.24, 0.19, 0.19, cx, cy),
        ],
        16,
    )
    loft(
        "铃口",
        bell,
        "gold",
        [(53.02, 1.24, 1.24, cx, cy), (53.13, 1.43, 1.4, cx, cy), (53.42, 1.31, 1.27, cx, cy)],
        16,
    )
    egg("铃舌", bell, "gold", (cx, cy, 52.74), (0.32, 0.33, 0.48))


def arm(suffix, s):
    x = s * AX
    b = "Upper." + suffix
    loft(
        "外袖",
        b,
        "cloth",
        [
            (45.55, 1.34, 1.48, x),
            (46.68, 1.88, 1.83, x),
            (47.4, 1.94, 2.06, x),
            (48.03, 1.76, 1.88, x),
            (49.0, 1.84, 2.01, x),
            (49.49, 1.92, 2.14, x),
            (50.1, 1.82, 2.03, x),
            (52.9, 2.11, 2.19, x),
            (55.17, 2.48, 2.65, x),
            (58.08, 2.16, 2.34, x),
            (59.35, 1.36, 1.67, x),
            (59.58, 0.75, 1.01, x),
        ],
        16,
    )
    loft(
        "短肩袖",
        b,
        "cloth",
        [
            (53.3, 2.48, 2.59, x),
            (53.52, 2.72, 2.78, x),
            (56.49, 2.65, 2.81, x),
            (58.11, 2.24, 2.63, x),
            (59.47, 1.31, 1.76, x),
            (59.66, 0.62, 0.73, x),
        ],
        16,
    )
    loft("肩袖包边", b, "lining", [(53.4, 2.75, 2.77, x), (53.79, 2.74, 2.81, x)], 16)
    if s < 0:
        # 旧银甲只在人物右臂。下层搭片与上方弧面相互覆盖。
        def warp(v, a, i):
            v.z += (0.43 * cos(a * 2) + 0.62 * cos(a)) if i <= 2 else 0.14 * cos(a)
            return v

        for k, z in enumerate([52.88, 54.72]):
            h = k * 0.58
            loft(
                "右肩下甲",
                b,
                "steel",
                [
                    (z, 3.01, 2.98, x - 0.21),
                    (z + 0.31, 3.15, 3.13, x - 0.16),
                    (z + 1.79 + h, 2.77, 2.92, x - 0.14),
                    (z + 2.76 + h, 2.67, 2.79, x - 0.03),
                ],
                16,
                warp,
            )
            loft(
                "甲片包边",
                b,
                "steel_lip",
                [
                    (z - 0.08, 3.03, 3.07, x - 0.23),
                    (z + 0.19, 3.22, 3.17, x - 0.15),
                    (z + 0.39, 3.15, 3.12, x - 0.16),
                ],
                16,
                warp,
            )
        loft(
            "肩甲",
            b,
            "steel",
            [
                (55.4, 3.38, 3.22, x - 0.04),
                (56.08, 3.5, 3.38, x - 0.05),
                (57.1, 3.41, 3.39, x),
                (58.75, 3.03, 3.16, x + 0.16),
                (59.65, 2.48, 2.64, x + 0.26),
                (60.38, 1.65, 2.04, x + 0.71),
                (60.88, 0.19, 0.9, x + 1.53),
            ],
            20,
            warp,
        )
        loft(
            "肩甲镶边",
            b,
            "steel_lip",
            [(55.37, 3.39, 3.34, x - 0.05), (55.57, 3.64, 3.52, x - 0.04), (55.85, 3.54, 3.48, x - 0.07)],
            20,
            warp,
        )
        for i in (-1, 1):
            band(
                "雕花甲脊",
                b,
                "steel_lip",
                [
                    (x - 3.32, 0, 55.21),
                    (x - 3.53, 0.49 * i, 56.89),
                    (x - 3.26, 1.37 * i, 58.08),
                    (x - 2.25, 1.65 * i, 59.48),
                    (x - 0.89, 1.36 * i, 60.32),
                    (x + 1.81, 1.91 * i, 60.42),
                ],
                [0.075, 0.2, 0.17, 0.117, 0.14, 0.19],
            )
            band(
                "雕花",
                b,
                "steel_lip",
                [
                    (x - 3.36, 0, 56.75),
                    (x - 3.41, 0.45 * i, 57.85),
                    (x - 2.68, 0.78 * i, 59.36),
                    (x - 2.72, 1.26 * i, 58.94),
                ],
                0.102,
            )
        egg("铆钉", b, "gold", (x - 3.43, 0, 57.32), (0.28, 0.29, 0.29))
    b = "Fore." + suffix
    loft(
        "前臂袖",
        b,
        "cloth",
        [
            (36.85, 1.49, 1.54, x),
            (38.91, 1.79, 1.83, x),
            (41.87, 1.8, 2.11, x),
            (43.03, 1.73, 1.86, x),
            (43.75, 1.95, 2.08, x),
            (44.64, 1.67, 1.82, x),
            (45.79, 1.97, 2.05, x),
            (46.72, 1.82, 1.98, x),
            (47.71, 1.73, 1.68, x),
            (48.73, 0.54, 0.88, x),
        ],
        16,
    )
    loft(
        "翻袖",
        b,
        "lining",
        [
            (36.59, 1.79, 1.93, x),
            (36.96, 2.05, 2.079, x),
            (40.36, 2.13, 2.35, x),
            (41.51, 2.3, 2.44, x),
            (41.77, 2.09, 2.36, x),
        ],
        14,
    )
    loft(
        "袖口",
        b,
        "cloth",
        [(36.8, 1.93, 2.02, x), (37.32, 2.05, 2.19, x), (40.12, 2.22, 2.46, x), (41.22, 2.32, 2.49, x)],
        14,
    )
    egg("小铜扣", b, "gold", (x + 2.17 * s, -0.24, 40.04), (0.19, 0.31, 0.29))
    b = "Hand." + suffix
    loft(
        "皮手套",
        b,
        "leather",
        [
            (32.45, 0.94, 1.18, x),
            (33.41, 1.19, 1.66, x),
            (35.01, 1.33, 1.62, x),
            (36.14, 1.22, 1.29, x),
            (37.4, 1.17, 1.23, x),
        ],
        12,
    )
    loft("腕带", b, "boot", [(35.95, 1.26, 1.44, x), (36.59, 1.37, 1.42, x)], 12)
    for i in range(4):
        y = -1.13 + i * 0.73
        z = 31.66 + abs(1.49 - i) * 0.28
        band(
            "手指",
            b,
            "leather",
            [
                (x + 0.23 * s, y, 33.82),
                (x + 0.34 * s, y, 32.4),
                (x - 0.05 * s, y - 0.05, z),
                (x - 0.65 * s, y - 0.13, z + 0.19),
            ],
            [0.54, 0.49, 0.4, 0.26],
            0.8,
            vector=(1, 0, 0),
        )
    band(
        "拇指",
        b,
        "leather",
        [(x, -1.14, 35.13), (x - 0.4 * s, -1.84, 34.27), (x - 0.84 * s, -1.75, 33.38)],
        [0.68, 0.6, 0.38],
    )


def leg(suffix, s):
    x = s * LX
    b = "Thigh." + suffix
    loft(
        "长裤",
        b,
        "pants",
        [
            (19.83, 1.53, 1.61, x),
            (20.42, 1.97, 2.01, x),
            (21.33, 2.05, 2.29, x),
            (23.4, 2.12, 2.38, x),
            (25.77, 2.28, 2.4, x),
            (30.75, 2.76, 2.97, x),
            (35.12, 2.99, 3.45, x),
            (38.62, 3.05, 3.56, x),
            (40.88, 2.58, 2.82, x),
            (41.8, 1.54, 1.79, x),
        ],
        16,
    )
    b = "Calf." + suffix
    loft(
        "膝盖",
        b,
        "pants",
        [
            (15.7, 1.82, 1.93, x),
            (17.04, 2.34, 2.54, x),
            (18.32, 2.07, 2.56, x),
            (18.94, 2.02, 2.31, x),
            (19.66, 2.17, 2.35, x),
            (20.37, 1.99, 2.16, x),
            (21.35, 2.11, 2.21, x),
            (22.72, 1.64, 1.92, x),
            (23.54, 0.49, 0.67, x),
        ],
        14,
    )
    loft(
        "皮靴",
        b,
        "boot",
        [
            (2.45, 1.56, 1.96, x),
            (3.78, 1.68, 1.88, x),
            (4.65, 1.53, 1.66, x),
            (5.23, 1.72, 1.84, x),
            (5.92, 1.58, 1.62, x),
            (6.63, 1.69, 1.81, x),
            (7.23, 1.56, 1.72, x),
            (10.94, 1.98, 2.34, x, 0.21),
            (13.79, 2.19, 2.73, x, 0.12),
            (17.81, 2.31, 2.55, x),
        ],
        14,
    )
    loft(
        "靴筒翻边",
        b,
        "leather",
        [
            (13.35, 2.43, 2.79, x),
            (14.01, 2.62, 2.94, x),
            (17.57, 2.56, 2.84, x),
            (18.11, 2.71, 2.91, x),
            (18.29, 2.44, 2.76, x),
        ],
        14,
        lambda v, a, i: v + xyz(0, 0, 0.47 * cos(a)),
    )
    band(
        "靴筒系带",
        b,
        "leather",
        [(x + 2.43 * s, -0.22, 17.47), (x + 2.66 * s, 0.21, 15.32), (x + 2.59 * s, 0.66, 12.14)],
        [0.48, 0.55, 0.34],
        0.46,
        vector=(0, 1, 0),
    )
    egg("靴扣", b, "gold", (x + 2.63 * s, 0.03, 16.4), (0.24, 0.31, 0.22))
    b = "Foot." + suffix
    # 靴底和脚跟分开，前掌有脚趾上翘的弧度。
    loft(
        "鞋跟",
        b,
        "ink",
        [(0, 1.68, 1.26, x, 0.8), (0.78, 1.79, 1.36, x, 0.8), (1.53, 1.76, 1.46, x, 0.74)],
        12,
    )

    def tip(v, a, i):
        v.z += min(0.68, max(0, -v.y - 5.02) * 0.47)
        return v

    loft(
        "靴底",
        b,
        "ink",
        [
            (0.02, 1.87, 2.24, x, -4.12),
            (0.38, 2.16, 3.61, x, -2.86),
            (0.67, 2.08, 4.35, x, -2.17),
            (1.22, 2.06, 4.29, x, -2.15),
        ],
        16,
        tip,
    )
    loft(
        "鞋面",
        b,
        "boot",
        [
            (0.93, 2.04, 4.25, x, -2.18),
            (1.56, 2.13, 4.31, x, -2.18),
            (1.93, 2.06, 4.05, x, -1.93),
            (2.25, 1.96, 3.35, x, -1.31),
            (2.88, 1.83, 2.66, x, -0.63),
            (3.59, 1.73, 2.21, x, -0.11),
            (4.32, 1.68, 1.86, x),
            (5.02, 1.36, 1.49, x),
        ],
        16,
        tip,
    )
    band(
        "脚背带",
        b,
        "leather",
        [
            (x - 1.85, -1.88, 1.43),
            (x - 1.32, -1.96, 2.61),
            (x, -2.4, 3.19),
            (x + 1.31, -1.99, 2.66),
            (x + 1.93, -1.88, 1.44),
        ],
        0.46,
        0.29,
        vector=(0, 1, 0),
    )


# 衣摆沿腰线分成两片，内衬、前缘和下摆共用同一形变网格。
NC, NR = 22, 16


def clamp01(v):
    return min(1.0, max(0.0, v))


def coat_coords(side, swing, trail, lift, stride, flutter, phase, leg=None):
    out = []
    for layer in (0, 1):
        for row in range(NR + 1):
            t = row / NR
            for column in range(NC + 1):
                u = column / NC
                phi = u * (pi - 0.19 - 0.39 * t - 0.36 * t * stride)
                flare = t**1.43
                pleat = (sin(5.0 * phi + 0.5 + phase * t * 0.35) * 0.57 + cos(10 * phi + 0.3) * 0.26) * t
                w = 5.14 + 4.19 * t + 0.84 * sin(t * pi) + pleat + 2.09 * stride * flare
                f = 3.94 + 3.46 * t + pleat + 1.73 * t * stride
                hem = 19.1 + 2.25 * u + cos(phi * 2.67 + 0.18) * 1.21
                x = (w - 0.23 * layer) * sin(phi) + 0.09 + t * (0.43 + 0.58 * stride)
                y = (f - 0.28 * layer) * cos(phi)
                z = 44.32 - t * (44.32 - hem)
                # 领先的膝盖将前片带起，后片依照风和上一时刻的步幅拖曳。
                gate = max(0.0, min(1.0, (42.0 - z) / 18))
                ahead = max(swing, 0.0)
                y -= gate * (swing * (0.1 + 0.56 * u**1.5) + ahead * (0.12 + 0.29 * u))
                z += gate * (abs(swing) * (0.066 + 0.15 * u))
                y += flare * (trail * (1.0 - 0.49 * u) + flutter * (0.88 - 0.3 * u))
                z += t**1.62 * (lift * (1.09 - 0.46 * u) + flutter * (1.07 - 0.44 * u))
                y += 0.58 * sin(phase + 2.4 * t + side * 0.62) * t * t
                z += 0.69 * sin(phase + 4 * t + 3.1 * u) * t * t
                x += 0.45 * cos(t * 4.1 + phase + u * 4.8) * flare
                if leg:
                    # 在各节裤腿周围留出衣料厚度，尤其要避开抬膝和屈腿的姿势。
                    for index, (a, b) in enumerate(zip(leg, leg[1:])):
                        delta = b - a
                        c = clamp01(
                            ((y - a.y) * delta.y + (z - a.z) * delta.z) / (delta.y**2 + delta.z**2 + 0.001)
                        )
                        center = a + delta * c
                        r = 3.71 - 1.24 * c if index == 0 else 2.58 + 0.44 * sin(pi * c)
                        r += 0.45 + (0.11 if layer == 0 else 0.0)
                        d2 = (y - center.y) ** 2 + (z - center.z) ** 2
                        if d2 < r * r:
                            required = side * center.x + sqrt(r * r - d2)
                            diff = x - required
                            x = 0.5 * (x + required + sqrt(diff * diff + 0.13))
                out.append(xyz(side * x, y, z))
    return out


def coat_panels():
    def ix(l, r, c):
        return (l * (NR + 1) + r) * (NC + 1) + c

    for suffix, s in SIDES:
        verts = coat_coords(s, 0, 0, 0, 0, 0, 0)
        faces = []
        names = []
        for l in (0, 1):
            for r in range(NR):
                for c in range(NC):
                    faces.append((ix(l, r, c), ix(l, r + 1, c), ix(l, r + 1, c + 1), ix(l, r, c + 1)))
                    if l == 1:
                        m = "lining"
                    elif c == NC - 1:
                        m = "lining"
                    elif c in (1, 6, 12) and r >= 2:
                        m = "cloth" if c != 6 else "pants"
                    else:
                        m = "cloth"
                    names.append(m)
        for r in range(NR):
            for c in (0, NC):
                faces.append((ix(0, r, c), ix(1, r, c), ix(1, r + 1, c), ix(0, r + 1, c)))
                names.append("lining")
        for r in (0, NR):
            for c in range(NC):
                faces.append((ix(0, r, c), ix(0, r, c + 1), ix(1, r, c + 1), ix(1, r, c)))
                names.append("seam" if not r else "lining")
        obj = mesh("外套下摆." + suffix, verts, faces, names, "Pelvis", independent=True)
        obj.shape_key_add(name="Basis")
        PANEL.append((s, obj))


def make_model():
    make_materials()
    rig = rig_setup()
    torso()
    face_and_hair()
    for suffix, s in SIDES:
        leg(suffix, s)
        arm(suffix, s)
    assemble()
    coat_panels()
    return rig
