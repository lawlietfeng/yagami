"""在临时副本烘焙旧卫长剑，避免改写已封版的旅人旧剑。"""

import shutil
import subprocess
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[2]
work = Path(sys.argv[1]).resolve()
if work == root:
    raise ValueError("请使用独立的临时目录")
src = work / "art/traveller"
dst = work / "game/actors/traveller/sword"
src.mkdir(parents=True, exist_ok=True)
dst.mkdir(parents=True, exist_ok=True)
for p in (root / "art/traveller").glob("*.py"):
    shutil.copy(p, src)
shutil.copy(root / "art/traveller/祈愿旅人.blend", src)


def edit(name, changes):
    path = src / (name + ".py")
    s = path.read_text()
    for a, b in changes:
        assert a in s, a
        s = s.replace(a, b)
    path.write_text(s)


edit(
    "sword",
    [
        ("point(37)", "point(43)"),
        ("length - 42", "length - 48"),
        ("37 - 32.4", "43 - 38.4"),
        ("CELL = 136", "CELL = 148"),
        ("(68, 117)", "(74, 123)"),
        ("point(9, 1.5), point(9, -1.5)", "point(9, 3.2), point(9, -3.2)"),
    ],
)
edit(
    "motion",
    [
        ("/ 37.", "/ 43."),
        ("hyp = (37 **", "hyp = (43 **"),
        ("atan2(offset, 37)", "atan2(offset, 43)"),
        ("mix(37, 4.6", "mix(43, 4.6"),
        ("(3, 5), (5, 1), (8, -6)", "(3, 1), (5, 0), (8, 0)"),
    ],
)
edit(
    "sword_pose",
    [
        (
            """(2, -38, -144, 107), (4, -21, -60, 90),
            (5, 0, 0, 85), (7, 51, 62, 99), (9, 55, 115, 126)""",
            """(2, -24, -65, 103), (4, -6, -7, 87),
            (5, 0, 0, 85), (7, 1, 0, 85), (9, 16, 45, 105)""",
        ),
        ("37, 42, 25, 19, -4, -51", "40, 38, 18, 12, 1, -60"),
    ],
)
subprocess.run(
    [sys.executable, Path(__file__).with_name("guard_model.py"), dst], check=True
)
subprocess.run([sys.executable, src / "sword.py", work / "frames"], check=True)
shutil.copytree(dst, root / "game/battle/guard", dirs_exist_ok=True)
shutil.copy(src / "旅人旧剑.blend", root / "art/sentinel/旧卫长剑.blend")
