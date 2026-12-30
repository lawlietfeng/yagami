"""旅人旧剑三维绑定、动作、法线和剑刃采样。第四版角色源文件只读。"""
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import bpy
from mathutils import Matrix, Vector
import bake
import motion
import pixel
from blade_depth import export_depth
from model import UNIT, AX, WRIST, HIPS, rot_y, rot_z, xyz
from sword_pose import FAST_CLIPS, KEYS

DEST = pixel.DEST / "sword"
CELL = 136
ORIGIN = (68, 117)
SWORD = {"旧皮缠柄": "leather", "配重": "gold", "双刃": "blade", "护手": "gold", "护手嵌银": "steel_lip"}
SCABBARD = {"黑革剑鞘": "boot", "鞘口": "gold", "束带": "leather", "铜尾": "gold"}


def attach(obj, rig, bone, rest):
    # Blender 骨骼父级的原点位于骨尾。逆变换到模型静置坐标后固定握柄。
    b = rig.data.bones[bone]
    obj.parent = rig
    obj.parent_type = "BONE"
    obj.parent_bone = bone
    obj.matrix_parent_inverse = Matrix.Identity(4)
    obj.matrix_basis = Matrix.Translation((0, -b.length, 0)) @ b.matrix_local.inverted() @ rest


def mount(scene, holstered=False):
    rig = next(o for o in scene.objects if o.type == "ARMATURE")
    with bpy.data.libraries.load(str(HERE / "旅人旧剑.blend"), link=False) as (src, dst):
        dst.objects = list(SCABBARD) + list(SWORD)
    # 原剑沿正 X 建模。转到手掌负 Y，剑格沿掌心局部 Z，剑背与剑刃共用同一变换。
    grip = Matrix.Translation(xyz(-AX, 0, WRIST - 2.43) * UNIT) @ rot_z(-90).to_4x4()
    mouth = Matrix.Translation(xyz(6.7, -4.5, HIPS + 1.3) * UNIT)
    # 倾斜鞘口，使佩剑朝后下方。鞘与握柄的间距为四格。
    case = mouth @ (rot_z(87) @ rot_y(27)).to_4x4()
    for obj in dst.objects:
        scene.collection.objects.link(obj)
        label = obj.name
        if holstered and label == "双刃":
            obj.hide_render = True
            continue
        # 旧卫长剑的槽底、刃面与残铭分别引用角色调色板。
        detailed = obj.data.materials[0].name.startswith("卫_")
        if detailed:
            for i, slot in enumerate(obj.data.materials):
                obj.data.materials[i] = bpy.data.materials.get(slot.name[2:]) or bpy.data.materials["steel"]
        else:
            obj.data.materials.clear()
        mat = (SWORD | SCABBARD)[label]
        if not detailed:
            obj.data.materials.append(bpy.data.materials[mat])
            for poly in obj.data.polygons:
                poly.material_index = 0
        if label in SCABBARD:
            attach(obj, rig, "Pelvis", case)
        elif holstered:
            attach(obj, rig, "Pelvis", case @ Matrix.Translation((-4 * UNIT, 0, 0)))
        else:
            attach(obj, rig, "Hand.R", grip)
    scene.frame_set(1)
    return rig


def scabbard_keys(scene, db):
    # 收剑末端沿握柄实际轴线送入，手柄和鞘不缩放。
    blade = scene.objects["双刃"]
    rig = blade.parent
    belt = rig.pose.bones["Pelvis"]
    parts = [scene.objects[k] for k in SCABBARD]
    resting = parts[0].matrix_basis.copy()
    spare = []
    for key in SWORD:
        if key == "双刃":
            continue
        hilt = scene.objects[key].copy()
        scene.collection.objects.link(hilt)
        hilt.parent_bone = "Pelvis"
        hilt.matrix_basis = resting @ Matrix.Translation((-4 * UNIT, 0, 0))
        spare.append(hilt)
    for name, clip in db.items():
        f0 = clip["start"]
        for obj in spare + [scene.objects[k] for k in SWORD]:
            obj.hide_render = obj.hide_viewport = name.startswith("rest_crouch") != (obj in spare)
            for prop in ("hide_render", "hide_viewport"):
                obj.keyframe_insert(data_path=prop, frame=f0)
        if not name.startswith("sheathe"):
            continue
        for i in (4, 8, 9, 10, 11, 12, 13, 14):
            frame = f0 + i
            scene.frame_set(frame)
            local = resting.copy()
            if 8 <= i <= 13:
                t = motion.ease((i - 8) / 5)
                matrix = blade.matrix_world @ Matrix.Translation(((37 - 32.4 * t) * UNIT, 0, 0))
                parent = rig.matrix_world @ belt.matrix @ Matrix.Translation((0, belt.length, 0))
                local = parent.inverted() @ matrix
            for obj in parts + spare:
                obj.rotation_mode = "QUATERNION"
                obj.matrix_basis = local if obj in parts else local @ Matrix.Translation((-4 * UNIT, 0, 0))
                for prop in ("location", "rotation_quaternion"):
                    obj.keyframe_insert(data_path=prop, frame=frame)


def sockets(scene, db):
    blade = scene.objects["双刃"]
    rig = next(o for o in scene.objects if o.type == "ARMATURE")
    out = {}
    support = {}
    for name, clip in db.items():
        if name.startswith("rest_crouch"):
            continue
        rows = []
        for i in range(clip["count"]):
            scene.frame_set(clip["start"] + i)
            if name[:-2] in ("draw", "cut", "press"):
                joints = [rig.pose.bones[k].head / UNIT for k in ("Pelvis", "Foot.R", "Foot.L", "Head")]
                support.setdefault(name, []).append([round(c, 3) for v in joints for c in (v.x, v.z)])
            matrix = blade.matrix_world.copy()
            def point(x, z=0):
                return (matrix @ (Vector((x, 0, z)) * UNIT)) / UNIT
            hand, tip = point(0), point(37)
            bone = rig.pose.bones["Hand.R"]
            assert (hand - bone.head.lerp(bone.tail, .6) / UNIT).length < .01
            assert abs((tip - point(-5)).length - 42) < .001
            # 输出右、下、景深。刃肩两侧的真实截面用于扫掠和锋面朝向。
            row = [round(c, 4) for p in (hand, tip, point(9, 1.5), point(9, -1.5)) for c in (p.x, -p.z, p.y)]
            rows.append(row)
        out[name] = rows
    # 验证双脚在发力段没有水平滑动，两击交接时髋、脚、头也应对齐。
    for side in ("_r", "_l"):
        press = support["press" + side]
        for move in ("draw", "cut"):
            cut = support[move + side]
            assert max(abs(a - b) for a, b in zip(cut[14], press[0])) < .01
            for axis in (2, 4):
                feet = [row[axis] for row in cut[6:15] + press[:7]]
                assert max(feet) - min(feet) < .05, (move, side, feet)
        for start, frame, end, dest in [("dash", 15, "press", 5), ("turn_dash", 6, "press", 5),
                                        ("dash", 18, "dash_run", 0)]:
            assert max(abs(a - b) for a, b in zip(out[start + side][frame], out[end + side][dest])) < .01, start
        print("支撑脚检查通过", side)
    return out


def render(scene, folder, dest):
    bake.bake(scene, folder, None)
    pixel.process(folder, dest)


if __name__ == "__main__":
    folder = Path(sys.argv[1])
    DEST.mkdir(exist_ok=True, parents=True)
    folder.mkdir(exist_ok=True, parents=True)
    bake.BLEND = HERE / "单手剑第八版.blend"
    armed = {"armed_" + name: val for name, val in motion.CLIPS.items()}
    motion.CLIPS = {k: (v[-1][0] + 1, 60 if k in FAST_CLIPS else 30, 0) for k, v in KEYS.items()}
    # 空中一边下坠一边挥剑，逐显示帧采样，避免刃轨形成阶梯。
    for k in ("air", "dive"):
        motion.CLIPS[k] = (KEYS[k][-1][0] * 2 + 1, 60, 0)
    motion.CLIPS.update(armed)
    motion.CLIPS["armed_coast"] = (8, 30, 0)
    motion.CLIPS["rest_crouch"] = (5, 30, 0)
    scene = bake.new_project()
    mount(scene)
    scene.camera.data.ortho_scale = CELL * UNIT
    scene.camera.location.z = (ORIGIN[1] - CELL / 2) * UNIT
    scene.render.resolution_x = scene.render.resolution_y = CELL * bake.MAG
    db = json.loads(bpy.data.texts["clips.json"].as_string())
    scabbard_keys(scene, db)
    pins = sockets(scene, db)
    (folder / "sockets.json").write_text(json.dumps(pins, separators=(",", ":")) + "\n")
    scene.frame_set(db["draw_r"]["start"] + 8)
    bpy.ops.wm.save_as_mainfile(filepath=str(bake.BLEND), compress=True)
    if "--check" not in sys.argv:
        pixel.enlarge(CELL, ORIGIN, 30)
        render(scene, folder, DEST)
        export_depth(folder, DEST)
        (DEST / "sockets.json").write_bytes((folder / "sockets.json").read_bytes())
        bpy.ops.wm.open_mainfile(filepath=str(HERE / "祈愿旅人.blend"))
        scene = bpy.context.scene
        mount(scene, True)
        pixel.enlarge(96, (48, 88), 14)
        render(scene, folder / "case", DEST / "holstered")
