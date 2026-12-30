"""只烘焙第一场景验收用的起跑、奔跑，保留原始模型与图集。"""
import json
import sys
from pathlib import Path
import bpy
import sword
import motion
import bake
import pixel
from model import UNIT, xyz

work = Path(sys.argv[1])
dest = Path(__file__).resolve().parents[2] / "game/run_trial"
motion.SWORD_RUN = True
for armed in (False, True):
    name = "armed" if armed else "rest"
    folder = work / name
    motion.CLIPS = {("armed_" if armed else "") + k: v for k, v in
                    (("run", (20, 39, 92)), ("launch", (9, 30, 0)))}
    motion.PANEL.clear()
    bake.BLEND = work / (name + ".blend")
    scene = bake.new_project()
    sword.mount(scene, not armed)
    scene.camera.data.ortho_scale = sword.CELL * UNIT
    scene.camera.location.z = (sword.ORIGIN[1] - sword.CELL / 2) * UNIT
    pixel.enlarge(sword.CELL, sword.ORIGIN, 10)
    bake.bake(scene, folder, None)
    pixel.process(folder, dest / name)
    if armed:
        blade = scene.objects["双刃"]
        sockets = {}
        for key, clip in json.loads((folder / "pose.json").read_text()).items():
            rows = []
            for i in range(clip["count"]):
                scene.frame_set(clip["start"] + i)
                points = [(blade.matrix_world @ (xyz(x, 0, z)*UNIT))/UNIT
                          for x,z in [(0,0),(37,0),(9,1.5),(9,-1.5)]]
                rows.append([round(v,4) for p in points for v in (p.x,-p.z,p.y)])
            sockets[key] = rows
        (dest / name / "sockets.json").write_text(json.dumps(sockets))
