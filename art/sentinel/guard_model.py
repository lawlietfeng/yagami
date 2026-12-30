"""旧卫长剑。沿握柄轴放样带血槽的双刃，护手为两片朝剑尖展开的铜翼。"""

import sys
from pathlib import Path

import bpy
from PIL import Image, ImageDraw

dest = Path(sys.argv[1])
bpy.ops.wm.read_factory_settings(use_empty=True)
colors = {
    "steel": "72778b",
    "steel_lip": "e2d9ba",
    "ink": "302439",
    "gold": "e3a341",
    "red_low": "a42136",
    "leather": "824333",
    "boot": "392234",
    "blade": "b8cad7",
}
for key, hexcode in colors.items():
    m = bpy.data.materials.new("卫_" + key)
    m.diffuse_color = [(v / 255) ** 2.2 for v in bytes.fromhex(hexcode)] + [1]


def mesh(name, vs, fs, mats, scabbard=False):
    data = bpy.data.meshes.new(name)
    data.from_pydata([tuple(v * 0.025 for v in p) for p in vs], [], fs)
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    if scabbard:
        obj.location.z = -0.48
    used = list(dict.fromkeys(mats))
    for key in used:
        data.materials.append(bpy.data.materials["卫_" + key])
    for f, k in zip(data.polygons, mats):
        f.material_index = used.index(k)


def profile(name, rows, key, scabbard=False):
    vs = []
    fs = []
    mats = []
    for x, z, w in rows:
        for y, h in [(0, z), (-w, 0), (0, -z), (w, 0)]:
            vs.append((x, y, h))
    for i in range(len(rows) - 1):
        for j in range(4):
            a = 4 * i + j
            b = 4 * i + (j + 1) % 4
            fs.append((a, b, b + 4, a + 4))
            mats.append(key)
    fs.extend([(3, 2, 1, 0), tuple(range(len(vs) - 4, len(vs)))])
    mesh(name, vs, fs, mats + [key, key], scabbard)


# 每一面都有下凹的槽底、两条脊和收窄的刃面。靠近刃尖只在下缘缺一口。
vs = []
fs = []
mats = []
rows = [
    (4, 2.8),
    (8, 3.2),
    (10, 3.2),
    (11, 3.2),
    (12, 3.2),
    (15, 3.1),
    (16, 3.1),
    (20, 3),
    (21, 3),
    (22, 3),
    (25, 2.95),
    (26, 2.95),
    (27, 2.95),
    (29, 2.9),
    (30, 2.9),
    (32, 2.85),
    (33, 2.85),
    (34, 2.85),
    (37, 2.6),
    (39, 2.1),
    (43, 0.015),
]
for x, r in rows:
    for y, z in [
        (0, 1),
        (-0.33, 0.60),
        (-0.36, 0.27),
        (-0.18, 0.18),
        (-0.18, -0.18),
        (-0.36, -0.27),
        (-0.33, -0.60),
        (0, -1),
        (0.33, -0.60),
        (0.36, -0.27),
        (0.18, -0.18),
        (0.18, 0.18),
        (0.36, 0.27),
        (0.33, 0.60),
    ]:
        vs.append((x, y * r, z * r + (1.4 if x == 33 and z == -1 else 0)))
for i, (x, _) in enumerate(rows[:-1]):
    for j in range(14):
        a = 14 * i + j
        b = 14 * i + (j + 1) % 14
        fs.append((a, b, b + 14, a + 14))
        k = ("steel_lip", "steel", "ink", "ink", "ink", "steel", "blade")[j % 7]
        if j % 7 == 3 and x in (10, 15, 20):
            k = "gold"
        if j % 7 in (1, 5) and x in (25, 29, 32):
            k = "leather"
        mats.append(k)
mesh("双刃", vs, fs, mats)
profile("旧皮缠柄", [(-4, 1.1, 0.9), (3, 1.3, 1.1)], "red_low")
profile("配重", [(-5, 0.15, 0.1), (-3.7, 2.45, 1.65), (-2.3, 1.1, 0.9)], "gold")
vs = []
fs = []
mats = []
for sign in (1, -1):
    shape = [
        (1.4, 0),
        (2.3, 4.8),
        (4, 8.2),
        (6.5, 9.5),
        (5.4, 6.1),
        (5.7, 4.5),
        (8.8, 2.3),
        (5, 0),
    ]
    n = len(shape)
    start = len(vs)
    for y in (-1.45, 1.45):
        vs.extend((x, y, z * sign) for x, z in shape)
    polys = [list(reversed(range(n))), list(range(n, n * 2))]
    for i in range(n):
        j = (i + 1) % n
        polys.append([i, j, j + n, i + n])
    for f in polys:
        fs.append(tuple(start + k for k in (f if sign > 0 else reversed(f))))
        mats.append("gold")
mesh("护手", vs, fs, mats)
profile("护手嵌银", [(1, 0.1, 1.6), (4.5, 4.2, 3.2), (9, 0.12, 1.65)], "red_low")
profile("黑革剑鞘", [(0, 3.8, 1.65), (31, 3.35, 1.4), (39, 1.55, 1.2)], "boot", True)
profile("鞘口", [(0, 4.4, 2.1), (3, 4.1, 2.1)], "gold", True)
profile("束带", [(5, 4.1, 2), (9, 4, 2)], "red_low", True)
profile("铜尾", [(33, 3.3, 1.8), (38, 2.7, 1.7), (40, 0.4, 0.3)], "gold", True)

# 实体掉落使用相同网格的侧投影。
for case in (False, True):
    width = 40 if case else 48
    im = Image.new("RGBA", (width * 8, 22 * 8))
    d = ImageDraw.Draw(im)
    tris = []
    for obj in bpy.context.scene.objects:
        if (obj.location.z < 0) != case:
            continue
        for face in obj.data.polygons:
            if face.normal.y >= 0:
                continue
            pts = [obj.data.vertices[i].co / 0.025 for i in face.vertices]
            col = colors[obj.data.materials[face.material_index].name[2:]]
            tris.append(
                (
                    face.center.y - (0.2 if obj.name == "护手嵌银" else 0),
                    [(8 * (p.x + (0 if case else 5)), 8 * (11 - p.z)) for p in pts],
                    col,
                )
            )
    for _, poly, col in sorted(tris, reverse=True):
        d.polygon(poly, "#" + col)
    im = im.resize((width, 22), Image.Resampling.BOX)
    im.putalpha(im.getchannel("A").point(lambda a: 255 if a >= 96 else 0))
    im.save(dest / ("case.png" if case else "blade.png"))
bpy.ops.wm.save_as_mainfile(
    filepath=str(dest.parents[3] / "art/traveller/旅人旧剑.blend"), compress=True
)
