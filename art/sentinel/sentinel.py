"""枯骨哨兵。用刚性骨骼驱动甲片、骨骼和武器，按正交相机烘焙颜色和法线。"""

import json
from math import cos, pi, sin, sqrt
from pathlib import Path

import bpy
from mathutils import Matrix as M
from mathutils import Vector as V
from PIL import Image, ImageDraw

here = Path(__file__).resolve().parent
out = here.parents[1] / "game/battle"
iron = "576077"
edge = "aeb4bc"
dark = "272638"
gold = "c08b49"
rust = "79402c"
bone = "dcc39b"
red = "a32738"
hide = "51313a"
coal = "151321"
parts = []


def ring(group, color, center, rows, n=8, rot=0):
    verts = []
    for z, w, d, *off in rows:
        x, y = (off + [0, 0])[:2]
        for i in range(n):
            a = (i + 0.5) * 2 * pi / n + rot
            verts.append(V(center) + V((x + w * cos(a), y + d * sin(a), z)))
    faces = [tuple(reversed(range(n)))]
    for j in range(0, len(verts) - n, n):
        for i in range(n):
            k = j + (i + 1) % n
            faces.append((j + i, k, k + n, j + i + n))
    faces.append(tuple(range(len(verts) - n, len(verts))))
    parts.append((group, color, verts, faces))


def lump(g, c, p, w, d, h, n=8):
    ring(
        g,
        c,
        p,
        [
            (-h, w * 0.43, d * 0.43),
            (-h * 0.28, w, d),
            (h * 0.42, w, d),
            (h, w * 0.52, d * 0.52),
        ],
        n,
    )


def band(g, c, z, w, d, h=1.3, x=0, y=0):
    ring(g, c, (x, y, z), [(0, w, d), (h, w, d)])


# 胸骨、断开的肋弓、铆接胸甲与腰带
ring("胸", dark, (0, 0, 0), [(-4, 6, 8), (4, 5, 5), (12, 5, 8), (23, 6, 10)])
for i in range(3):
    band("胸", bone, 5 + 3 * i, 6 + i * 0.65, 7 + i, 1.8)
for side in [-1, 1]:
    ring(
        "胸",
        red,
        (0, side * 6, 0),
        [(-14, 2, 1, -7, side * 2), (-8, 4, 2, -4, side), (0, 6, 2)],
    )
ring("胸", iron, (0, 0, 0), [(11, 7, 9), (18, 10, 12), (23, 8, 10), (25, 5, 6)])
band("胸", gold, 11, 7.6, 9.7)
band("胸", edge, 22, 9, 11)
band("胸", hide, 0, 7.6, 9, 4)
band("胸", gold, 3, 8, 9.4, 1)
lump("胸", gold, (7, 0, 2), 2, 3, 2)
for side in (-1, 1):
    lump("胸", rust, (6, side * 8, 16), 2, 2, 3)
    lump("胸", gold, (8, side * 5, 19), 2, 2, 2, 5)
    lump("胸", hide, (-3, side * 8, -1), 4, 3, 4)
band("胸", bone, 24, 3, 3, 5)
# 颅骨、眼窝、破口面甲与后掠的盔缨
lump("头", bone, (1, 0, 0), 7, 6.3, 7)
lump("头", coal, (4, 0, -4), 4, 5, 2)
lump("头", bone, (4, 0, -6), 4, 4.7, 1.6)
for side in [-1, 1]:
    lump("头", coal, (5.6, side * 3.8, 0), 2.8, 2.7, 2.6)
    lump("头", "ff6326", (7.1, side * 4.6, 0), 1.25, 1.3, 1.05)
    lump("头", "ffe990", (7.7, side * 5, 0.15), 0.8, 0.8, 0.65)
    for i in range(4):
        lump(
            "头",
            bone,
            (5 + i * 0.82, side * (4.3 - 0.42 * i), -3.45),
            0.48,
            0.55,
            1.05,
            4,
        )
    ring("头", iron, (-1, 6 * side, 0), [(-7, 2, 1, -1), (-2, 3, 2), (3, 4, 2)])
lump("头", coal, (8, 0, -1.6), 0.9, 1.4, 1.4)
ring("头", iron, (0, 0, 0), [(1, 9, 8), (5, 8.7, 7.8), (9, 6, 6), (11, 2, 2)])
band("头", gold, 1, 10, 8.7, 1.5)
band("头", edge, 2.5, 9.5, 8.6, 1)
band("头", gold, 10, 3, 3, 3)
ring("头", gold, (0, 0, 0), [(1, 1.5, 1.5, 9), (6, 1.3, 1.4, 8), (11, 1, 1, 2)])
for i in range(3):
    ring(
        "缨",
        [red, "751d36", "d74135"][i],
        (0, i - 1, 0),
        [
            (-6 + i * 3, 0.4, 0.3, -25 + i * 2),
            (2 + i * 2, 4, 1.4, -21 + i),
            (7 + i, 6, 1.6, -13),
            (9 + i, 6, 1.5, -6),
            (7 + i, 4, 1, 0),
            (0, 2, 1, 0),
        ],
    )
for s in ["右", "左"]:
    band("大腿" + s, bone, 0, 2.3, 2.5, 17)
    ring("大腿" + s, iron, (0, 0, 0), [(5, 5, 5), (10, 4.7, 5), (16, 4, 4)])
    band("大腿" + s, gold, 5, 5.2, 5.4)
    band("胫" + s, bone, 0, 2, 2, 17)
    ring("胫" + s, iron, (0, 0, 0), [(0, 3, 3), (9, 4.8, 4.1), (12, 4.9, 4.6)])
    band("胫" + s, edge, 11, 5, 4.8)
    band("胫" + s, hide, 4, 4.2, 4.1, 2)
    lump("胫" + s, iron, (1, 0, 16), 4.5, 4.6, 4.5, 6)
    lump("胫" + s, gold, (5, 0, 16), 1, 1, 1)
    ring(
        "靴" + s,
        hide,
        (0, 0, 0),
        [(0, 7, 4, 2), (3, 7, 4, 2), (6, 4, 4), (9, 3.6, 3.6)],
    )
    band("靴" + s, coal, 0, 7.6, 4.4, 1.5, 2)
    lump("靴" + s, iron, (6, 0, 2.8), 4, 4, 1.8)
    band("臂" + s, bone, 0, 2, 2, 14)
    lump("臂" + s, dark, (0, 0, 1), 3, 3, 3)
    ring(
        "臂" + s,
        iron,
        (0, 0, 0),
        [(7, 6.8, 6.7), (13, 7.6, 7.2), (17, 5, 5), (18, 2, 2)],
    )
    band("臂" + s, gold, 7, 7, 7)
    band("臂" + s, edge, 13, 7.6, 7.3)
    band("腕" + s, bone, 0, 2, 2, 13)
    ring("腕" + s, iron, (0, 0, 0), [(2, 3, 3), (10, 4, 4)])
    band("腕" + s, gold, 9, 4.4, 4.4)
    lump("腕" + s, bone, (0, 0, 0), 3, 3, 3)
    for i in range(3):
        band("腕" + s, hide, -1 + i * 1.6, 3.2, 3.2, 0.52)
# 与旅人佩戴的旧卫长剑共用独立网格
with bpy.data.libraries.load(str(here / "旧卫长剑.blend")) as (src, dst):
    dst.objects = ["双刃", "护手", "护手嵌银", "旧皮缠柄", "配重"]
for o in dst.objects:
    for index, mat in enumerate(o.data.materials):
        color = bytes(round(c**(1/2.2)*255) for c in mat.diffuse_color[:3]).hex()
        faces = [tuple(f.vertices) for f in o.data.polygons if f.material_index == index]
        if faces:
            parts.append(("剑",color,[v.co/0.025 for v in o.data.vertices],faces))
bpy.ops.wm.read_factory_settings(use_empty=True)


def r(axis, a):
    return M.Rotation(a * pi / 180, 4, axis)


def tr(x, y, z):
    return M.Translation(V((x, y, z)))


def limb(a, b, L):
    v = b - a
    return (
        M.Translation(a)
        @ v.to_track_quat("Z", "Y").to_matrix().to_4x4()
        @ M.Diagonal((1, 1, v.length / L, 1))
    )


def reach(p, q, l1, l2, dir):
    v = q - p
    d = min(v.length, l1 + l2 - 0.01)
    n = v.normalized()
    a = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
    w = (dir - n * dir.dot(n)).normalized()
    return p + n * a + w * sqrt(max(0, l1 * l1 - a * a))


def smooth(a, b, t):
    k = min(1, max(0, (t - a) / (b - a)))
    return k * k * (3 - 2 * k)


def pose(name, t):
    f = {}
    step = name == "walk"
    low = name == "stab"
    fight = low or name == "slash"
    turn = name == "turn"
    w = 2 * pi * t
    prep = smooth(0, 0.45, t) * (1 - smooth(0.45, 0.64, t)) if fight else 0
    thrust = smooth(0.45, 0.64, t) * (1 - smooth(0.69, 1, t)) if fight else 0
    hurt = sin(t * pi) ** 0.5 if name == "hurt" else 0
    notice = sin(pi * t) if name == "alert" else 0
    drop = smooth(0, 1, t) if name == "fall" else 0
    bob = sin(w) * 0.72 if name == "idle" else -1.2 * cos(w * 2) if step else 0
    x = -3 * prep + 5 * thrust - 4 * hurt
    z = (
        36
        + bob
        - 2 * hurt
        + 1.5 * notice
        - (14 if low else 4) * (prep + thrust)
        - 16 * drop
    )
    lean = 9 + 7 * prep + 13 * thrust - 26 * hurt - 9 * notice - 78 * drop
    yaw = -14 + (28 if not low else 8) * prep - 19 * thrust
    body = tr(x, 0, z) @ r("Y", lean) @ r("Z", yaw)
    f["胸"] = body
    head = (
        body
        @ tr(1, 0, 32)
        @ r("Z", -yaw * 0.56)
        @ r("Y", -lean * 0.7 + 16 * prep - 10 * notice - 14 * hurt)
    )
    f["头"] = head
    f["缨"] = head @ tr(0, 0, 12) @ r("Y", 5 * sin(w) - 10 * thrust + 16 * hurt)
    grip = V(
        (
            14 - 14 * prep + 17 * thrust - 9 * hurt,
            -11,
            34
            + bob
            + notice * 10
            + (13 if not low else -17) * (prep + thrust)
            - 14 * drop,
        )
    )
    pitch = 32 * (1 - prep - thrust) - 9 * notice - 28 * hurt
    swing = (
        4
        - (66 if low else 125) * prep
        + (0 if low else 57) * smooth(0.58, 0.71, t) * thrust
    )
    f["剑"] = (
        M.Translation(grip)
        @ r("Z", swing)
        @ r("Y", pitch)
        @ r("X", -62 * thrust if not low else 0)
    )
    for s, sign in [("右", -1), ("左", 1)]:
        phase = (t + (0.5 if sign == 1 else 0)) % 1
        stride = 10 - 40 * phase if phase < 0.5 else -10 * cos((phase - 0.5) * 2 * pi)
        foot = V(
            (
                stride if step else sign * (9 + drop * 7) + thrust * 3,
                sign * 5,
                5 * max(0, -sin(phase * 2 * pi)) if step else 0,
            )
        )
        ankle = foot + V((0, 0, 5))
        hip = V((x, sign * 5, z))
        knee = reach(ankle, hip, 16, 17, V((1, sign * 0.26, 0)))
        f["靴" + s] = M.Translation(foot) @ r("Z", sign * 12)
        f["胫" + s] = limb(ankle, knee, 16)
        f["大腿" + s] = limb(knee, hip, 17)
        shoulder = body @ V((0, sign * 10, 21))
        hand = (
            grip
            if sign < 0
            else V((15 + 6 * sin(w) * step - 17 * thrust, 9, z + 5 + 5 * prep))
        )
        elbow = reach(hand, shoulder, 13, 14, V((-1, sign * 0.36, -0.72)))
        f["腕" + s] = limb(hand, elbow, 13)
        f["臂" + s] = limb(elbow, shoulder, 14)
    return {k: r("Z", -180 * smooth(0, 1, t)) @ v if turn else v for k, v in f.items()}


# 实机和源文件使用同一批骨骼矩阵
clips = {
    "idle": 32,
    "walk": 24,
    "alert": 12,
    "turn": 10,
    "slash": 36,
    "stab": 36,
    "hurt": 10,
    "fall": 10,
}
frames = [
    (k, pose(k, i / (n if k in ("idle", "walk") else n - 1)))
    for k, n in clips.items()
    for i in range(n)
]
sc = bpy.context.scene
sc.render.fps = 30
sc.frame_end = len(frames)
arm = bpy.data.armatures.new("旧卫")
rig = bpy.data.objects.new("桥头岗 · 枯骨哨兵", arm)
sc.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
for i, k in enumerate(frames[0][1]):
    b = arm.edit_bones.new(k)
    b.head = (0, 0, 0)
    b.tail = (0, 4, 0)
bpy.ops.object.mode_set(mode="OBJECT")
for g, c, v, faces in parts:
    mesh = bpy.data.meshes.new(g)
    mesh.from_pydata(v, [], faces)
    obj = bpy.data.objects.new(g, mesh)
    sc.collection.objects.link(obj)
    mat = bpy.data.materials.get(c) or bpy.data.materials.new(c)
    mat.diffuse_color = [(a / 255) ** 2.2 for a in bytes.fromhex(c)] + [1]
    mesh.materials.append(mat)
    obj.parent = rig
    obj.parent_type = "BONE"
    obj.parent_bone = g
    obj.location = (0, -4, 0)
prev = {}
for i, (name, f) in enumerate(frames, 1):
    if i == 1 or frames[i - 2][0] != name:
        sc.timeline_markers.new(name, frame=i)
    for k, m in f.items():
        b = rig.pose.bones[k]
        loc, q, scale = m.decompose()
        if k in prev and prev[k].dot(q) < 0:
            q.negate()
        prev[k] = q
        b.location, b.rotation_quaternion, b.scale = loc, q, scale
        for p in ("location", "rotation_quaternion", "scale"):
            b.keyframe_insert(p, frame=i)
sc.frame_set(1)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(here / "枯骨哨兵.blend"), compress=True)
# 背面剔除，按深度绘制明暗面，法线保存到对应像素
W, H = 160, 104


def render(f, angle=0, only=None, scale=2):
    img = Image.new("RGBA", (W * scale, H * scale))
    normal = Image.new("RGB", img.size, (128, 128, 255))
    d = ImageDraw.Draw(img)
    nd = ImageDraw.Draw(normal)
    polys = []
    camera = r("Z", angle)
    for g, c, v, faces in parts:
        if only and g not in only:
            continue
        m = camera @ f[g]
        vv = [m @ a for a in v]
        pts = [((80 + a.x) * scale, (96 - a.z) * scale) for a in vv]
        rgb = bytes.fromhex(c)
        for face in faces:
            a, b, e = [vv[i] for i in face[:3]]
            n = (b - a).cross(e - a).normalized()
            if n.y >= 0:
                continue
            light = (
                0.53
                + 0.57 * max(0, n.dot(V((0.52, -0.42, 0.73))))
                + 0.19 * max(0, -n.x)
            )
            if c in ["ff6326", "ffe990"]:
                light = 1.5
            if c in (iron, edge) and n.z > 0.42:
                light += 0.21
            col = tuple(min(255, int(t * light)) for t in rgb)
            norm = tuple(round(127.5 + 127.5 * t) for t in (n.x, n.z, -n.y))
            polys.append(
                (
                    sum(vv[i].y for i in face) / len(face),
                    [pts[i] for i in face],
                    col,
                    norm,
                )
            )
    for _, p, c, n in sorted(polys, key=lambda a: -a[0]):
        d.polygon(p, c)
        nd.polygon(p, n)
    img = img.resize((W, H), Image.Resampling.BOX)
    img.putalpha(img.getchannel("A").point(lambda a: 255 if a >= 100 else 0))
    return img, normal.resize((W, H), Image.Resampling.BOX)


atlas = Image.new("RGBA", (W * 16, H * 22))
norm = Image.new("RGB", atlas.size)
data = {"clips": {}, "blade": [], "opposite": 176}
for i, (name, f) in enumerate(frames):
    data["clips"].setdefault(name, [i, clips[name]])
    pts = [f["剑"] @ V((x, 0, 0)) for x in (0, 43)]
    data["blade"].append([round(a, 2) for p in pts for a in (p.x, -p.z)])
    # 从骨架两侧独立投影，让近侧的护臂和远侧的持剑手保持正确遮挡。
    for side in [0, 1]:
        a, b = render(f, 180 * side)
        xy = (i % 16 * W, (i // 16 + side * 11) * H)
        atlas.paste(a, xy)
        norm.paste(b, xy)
atlas.save(out / "sentinel.png")
norm.save(out / "normal.png")
(out / "sentinel.json").write_text(json.dumps(data, separators=(",", ":")) + "\n")
sheet = Image.new("RGB", (W * 3, H), (46, 41, 54))
for i, ang in enumerate((-90, 0, 90)):
    a, _ = render(frames[0][1], ang, scale=4)
    sheet.paste(a, (W * i, 0), a)
sheet.resize((W * 12, H * 4), 0).save(here / "枯骨哨兵三视图.png")
for i, g in enumerate(
    [
        ["头", "缨"],
        ["胸"],
        ["胫右", "靴右"],
        ["腕右", "臂右"],
        ["大腿左", "胫左", "靴左"],
    ]
):
    a, _ = render(frames[-1][1], only=g)
    a.crop(a.getbbox()).save(out / f"piece{i}.png")
