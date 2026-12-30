"""从旅人源骨架烘焙滑铲和后撤。"""

import json
import subprocess
import sys
from pathlib import Path

here = Path(__file__).resolve().parent
root = here.parents[1]
target = Path(sys.argv[1]).resolve()
if target in (here, here.parent / "traveller"):
    raise ValueError("请使用独立的临时目录")
if len(sys.argv) == 2:
    for name in ["old", "guard", "rest", "case"]:
        subprocess.run([sys.executable, __file__, target, name], check=True)
    sys.exit()
sys.path.insert(0, str(here.parent / "traveller"))
import bake
import motion
import pixel
import sword

name = sys.argv[2]
if name in ("guard", "case"):
    sword.HERE = target
    target.mkdir(exist_ok=True, parents=True)
    (target / "旅人旧剑.blend").write_bytes((here.parent / "sentinel" / "旧卫长剑.blend").read_bytes())
    sword.SWORD["双刃"] = "steel_lip"
holstered = name in ("rest", "case")
prefix = "" if holstered else "armed_"
motion.CLIPS = {prefix + "slide": (13, 30, 0), prefix + "retreat": (11, 30, 0)}
target.mkdir(exist_ok=True, parents=True)
bake.BLEND = target / (name + "-reaction.blend")
scene = bake.new_project()
sword.mount(scene, holstered)
import bpy
# 以鞘口为轴，在屈髋时抬起鞘尾。佩剑和剑鞘同步转动。
from mathutils import Matrix
parts=[o for o in scene.objects if o.parent_bone=="Pelvis" and o.name in (sword.SCABBARD | sword.SWORD)]
basis=scene.objects[next(iter(sword.SCABBARD))].matrix_basis.copy()
for obj in parts:
    delta=basis.inverted() @ obj.matrix_basis
    for key, clip in json.loads(bpy.data.texts["clips.json"].as_string()).items():
        for idx in range(clip['count']):
            t=idx/(clip['count']-1)
            down=motion.curve(t,[(0,.15),(.16,.84),(.31,1.),(.72,1.),(.88,.63),(1,.1)]) if "slide" in key else 0.
            obj.matrix_basis=basis @ sword.rot_y(-19*down).to_4x4() @ delta
            for prop in ("location","rotation_euler"):
                obj.keyframe_insert(data_path=prop,frame=clip['start']+idx)
scene.camera.data.ortho_scale = 144 * sword.UNIT
scene.camera.location.z = (105 - 72) * sword.UNIT
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(here / (name+"-movement.blend")),compress=True)
pixel.enlarge(144, (72, 105), 11)
dest = root / "game/chapter/movement" / name
sword.render(scene, target / name, dest)
data = json.loads((dest / "clips.json").read_text())
data["clips"] = {key.removeprefix("armed_"): v for key, v in data["clips"].items()}
(dest / "clips.json").write_text(json.dumps(data, separators=(",", ":")) + "\n")
