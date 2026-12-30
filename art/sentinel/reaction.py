"""从原骨架烘焙受击和战败，按剑种和持剑状态分别采样。"""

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
    (target / "旅人旧剑.blend").write_bytes((here / "旧卫长剑.blend").read_bytes())
    sword.SWORD["双刃"] = "steel_lip"
holstered = name in ("rest", "case")
prefix = "" if holstered else "armed_"
motion.CLIPS = {prefix + "wound": (9, 34, 0), prefix + "down": (24, 30, 0)}
target.mkdir(exist_ok=True, parents=True)
bake.BLEND = target / (name + "-reaction.blend")
scene = bake.new_project()
sword.mount(scene, holstered)
scene.camera.data.ortho_scale = 144 * sword.UNIT
scene.camera.location.z = (105 - 72) * sword.UNIT
pixel.enlarge(144, (72, 105), 11)
dest = root / "game/battle/reaction" / name
sword.render(scene, target / name, dest)
data = json.loads((dest / "clips.json").read_text())
data["clips"] = {key.removeprefix("armed_"): v for key, v in data["clips"].items()}
(dest / "clips.json").write_text(json.dumps(data, separators=(",", ":")) + "\n")
