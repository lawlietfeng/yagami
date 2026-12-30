"""用 Blender 4.5 建立工程或从已编辑的工程重新导出 Cycles 多层帧。"""

import argparse
import json
import sys
from math import radians
from pathlib import Path
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from model import UNIT, make_model
from motion import set_actions
from palette import NAMES

BLEND = HERE / "祈愿旅人.blend"
MAG = 5


def camera_light(s):
    cam = bpy.data.cameras.new("像素正交相机")
    cam.type = "ORTHO"
    cam.ortho_scale = 96 * UNIT
    camera = bpy.data.objects.new("Orthographic | 1 px = 2.5 cm", cam)
    bpy.context.collection.objects.link(camera)
    camera.location = (0, -6.0, 40 * UNIT)
    camera.rotation_euler = (radians(90), 0, 0)
    s.camera = camera
    for title, pos, rot, intensity, color in push_lights():
        sun = bpy.data.lights.new(name=title, type="SUN")
        sun.energy = intensity
        sun.angle = radians(16)
        sun.color = color
        light = bpy.data.objects.new(title, sun)
        bpy.context.collection.objects.link(light)
        light.location = pos
        light.rotation_euler = tuple(map(radians, rot))
    world = bpy.data.worlds.new("日蚀天光")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.32, 0.32, 0.48, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.81
    s.world = world


def push_lights():
    return [
        ("天光", (-1, -3.2, 3.5), (39, -29, 15), 2.8, (1, 0.92, 0.82)),
        ("余晖", (2.2, 2.1, 2.9), (-70, 25, -17), 4.6, (1, 0.46, 0.2)),
        ("侧光", (3.2, -1, 1.8), (15, 70, -20), 1.13, (0.58, 0.76, 1)),
    ]


def setup(s):
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = 1
    s.cycles.use_adaptive_sampling = False
    s.cycles.use_denoising = False
    s.cycles.max_bounces = 0
    s.cycles.pixel_filter_type = "BOX"
    s.render.dither_intensity = 0
    s.render.film_transparent = True
    s.render.resolution_x = s.render.resolution_y = MAG * round(s.camera.data.ortho_scale / UNIT)
    s.render.resolution_percentage = 100
    s.render.image_settings.color_mode = "RGBA"
    s.render.use_persistent_data = True
    s.render.image_settings.file_format = "OPEN_EXR_MULTILAYER"
    s.render.image_settings.color_depth = "32"
    s.render.image_settings.exr_codec = "ZIP"
    view = s.view_layers[0]
    view.name = "Traveller"
    view.use_pass_normal = True
    view.use_pass_material_index = True
    view.use_pass_z = True
    s.view_settings.view_transform = "Standard"


def new_project():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.name = "祈愿旅人 · 侧视动作"
    rig = make_model()
    camera_light(s)
    data = set_actions(s, rig)
    setup(s)
    # 源文件只需 Blender 本身，场景里的说明和片段表随文件一起保存。
    bpy.data.texts.new("clips.json").write(json.dumps(data, ensure_ascii=False, indent=2))
    guide = "祈愿旅人 | 制作说明\n\n动作逐帧保存在骨架关键帧里，时间轴标记对应片段入口。\n"
    guide += "相机位于角色前方，正交视野为 96 × 96 个像素。立体布片形态键在两件下摆网格中。\n"
    guide += "长围巾从 ScarfPin 挂点延伸，进入 Godot 后实时解算。\n\n"
    guide += "时间轴仅用于查看及调整造型，游戏内按各片段独立速率播放。\n"
    for key, c in data.items():
        guide += f"{key:16s} {c['start']:3d} — {c['start'] + c['count'] - 1:3d}    {c['fps']:2d} fps\n"
    bpy.data.texts.new("说明.txt").write(guide)
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                space = area.spaces.active
                space.overlay.show_overlays = False
                space.shading.type = "SOLID"
                space.shading.color_type = "MATERIAL"
                space.region_3d.view_distance = 3.0
                space.region_3d.view_location = (0, 0, 0.91)
                space.region_3d.view_perspective = "CAMERA"
                space.region_3d.view_camera_zoom = 8.0
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    s.frame_set(1)
    s.cycles.samples = 16
    s.render.filepath = "//renders/"
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_depth = "8"
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND), compress=True)
    return s


def rendered_pins(rig):
    def point(bone, p):
        b = rig.pose.bones[bone]
        loc = rig.matrix_world @ b.matrix @ b.bone.matrix_local.inverted() @ (Vector(p) * UNIT)
        return [round(t / UNIT, 4) for t in loc]

    return {
        name: point(b, p)
        for name, b, p in [
            ("pin", "ScarfPin", (2.76, 2.42, 58.69)),
            ("eye", "Head", (0, -4.04, 66.06)),
            ("bell", "Bell", (-3.25, -4.2, 54.29)),
            ("face", "Head", (0, -3.4, 64.99)),
        ]
    }


def bake(s, folder, frames):
    setup(s)
    clips = json.loads(bpy.data.texts["clips.json"].as_string())
    folder.mkdir(exist_ok=True, parents=True)
    rig = next(o for o in s.objects if o.type == "ARMATURE")
    for name, clip in clips.items():
        clip["frames"] = []
        for i in range(clip["count"]):
            n = clip["start"] + i
            s.frame_set(n)
            clip["frames"].append(rendered_pins(rig))
            if frames and n not in frames:
                continue
            s.render.filepath = str((folder / f"{n:03d}.exr").resolve())
            bpy.ops.render.render(write_still=True)
    (folder / "pose.json").write_text(json.dumps(clips))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", action="store_true", help="从建模脚本重建 .blend，会替换已有源文件")
    parser.add_argument("--out", type=Path, help="输出到中间帧目录")
    parser.add_argument("--frames", type=int, nargs="*")
    args = parser.parse_args()
    if args.build:
        scene = new_project()
    else:
        bpy.ops.wm.open_mainfile(filepath=str(BLEND))
        scene = bpy.context.scene
    if args.out:
        bake(scene, args.out, args.frames)
    print("已完成", scene.frame_end, "帧", len(scene.objects), "个对象，材质", len(NAMES) - 1, "组")
