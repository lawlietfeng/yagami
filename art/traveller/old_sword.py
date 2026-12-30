"""旅人旧剑。沿 X 轴放样，握持中心为零，剑首到剑尖为 42 格。"""
from pathlib import Path
import bpy
from PIL import Image, ImageDraw

UNIT = .025
HERE = Path(__file__).resolve().parent
DEST = HERE.parents[1] / "game/actors/traveller/sword"


def make(name, origin, width, parts):
    # 截面为菱形，分别赋予棱面亮色及暗色，正交投影到角色的像素网格。
    image = Image.new("RGBA", (width * 8, 96))
    pen = ImageDraw.Draw(image)
    for label, colors, profile in parts:
        verts, faces = [], []
        for x, radius in profile:
            for y, z in [(0, radius), (-radius * .52, 0), (0, -radius), (radius * .52, 0)]:
                verts.append((x * UNIT, y * UNIT, z * UNIT))
        for i in range(len(profile) - 1):
            for j in range(4):
                a = i * 4 + j
                b = i * 4 + (j + 1) % 4
                faces.append((a, b, b + 4, a + 4))
        faces.extend([(3, 2, 1, 0), tuple(range(len(verts) - 4, len(verts)))])
        mesh = bpy.data.meshes.new(label)
        mesh.from_pydata(verts, [], faces)
        obj = bpy.data.objects.new(label, mesh)
        bpy.context.collection.objects.link(obj)
        obj.location.z = 0 if name == "blade" else -.28
        for color in colors:
            mat = bpy.data.materials.get(color) or bpy.data.materials.new(color)
            mat.diffuse_color = [float(c / 255) ** 2.2 for c in bytes.fromhex(color)] + [1]
            mesh.materials.append(mat)
        for poly in mesh.polygons:
            poly.material_index = int(poly.normal.z < 0)
            if poly.normal.y < 0:
                coords = [(8 * (verts[k][0] / UNIT - origin), 48 - 8 * verts[k][2] / UNIT) for k in poly.vertices]
                pen.polygon(coords, fill="#" + colors[poly.material_index])
    image = image.resize((width, 12), Image.Resampling.BOX)
    image.putalpha(image.getchannel("A").point(lambda a: 255 if a >= 74 else 0))
    if name == "blade":
        image.putpixel((41, 5), (224, 236, 250, 255))
    image.save(DEST / (name + ".png"))


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    brass = ("ebbc6c", "92512e")
    dark = ("77503a", "331f28")
    make("blade", -5, 42, [
        ("旧皮缠柄", dark, [(-5, .8), (4, .9)]),
        ("配重", brass, [(-5, 1.1), (-4, 1.6), (-3, .9)]),
        ("双刃", ("eef8ff", "748ba6"), [(4, 1.7), (9, 1.5), (32, 1.05), (37, 0)]),
        ("护手", brass, [(2.6, 1.8), (3.5, 5.4), (4.4, 4.6), (4.8, 1.65)]),
        ("护手嵌银", ("faf2ca", "544451"), [(3.1, .8), (5, 1.2), (6, .4)]),
    ])
    make("case", 0, 34, [
        ("黑革剑鞘", ("484357", "191726"), [(0, 2), (24, 1.7), (33, 1.25)]),
        ("鞘口", brass, [(0, 2.6), (2, 2.2)]),
        ("束带", dark, [(5, 2.2), (7, 2.2)]),
        ("铜尾", brass, [(30, 1.65), (33, 1.45), (34, .52)]),
    ])
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE / "旅人旧剑.blend"), compress=True)
