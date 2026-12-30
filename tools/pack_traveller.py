"""复用项目的 Godot 单线程 Web 离线打包器，替换本样片的标题和操作提示。"""

from pathlib import Path
import argparse
import sys
import subprocess

ROOT = Path(__file__).resolve().parent.parent
DIST = ROOT / "output/桥头岗第一版"
p = argparse.ArgumentParser(description=__doc__)
p.add_argument("web", nargs="?", type=Path, default=DIST / "web/index.html")
p.add_argument("output", nargs="?", type=Path, default=DIST / "桥头岗.html")
opts = p.parse_args()
subprocess.run([sys.executable, str(ROOT / "godot/pack_web.py"), opts.web, opts.output], check=True)
text = opts.output.read_text(encoding="utf-8")
text = text.replace("钟楼相遇", "桥头岗")
text = text.replace(
    "A / D 移动　 Shift 奔跑　 空格 跳跃", "A / D 移动　 Shift 奔跑　 空格 跳跃　 J 挥剑　 S 蹲下　 Q 换剑　 P 设置"
)
text = text.replace("用新版 Chrome 打开", "用新版 Chrome 或 Safari 打开")
text = text.replace(
    "outline:none;background:#120e19", "outline:none;image-rendering:pixelated;background:#120e19"
)
opts.output.write_text(text, encoding="utf-8")
