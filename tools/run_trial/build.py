"""用原联调 Mac 包和独立跑姿资源导出西岸长桥验收版。"""
from pathlib import Path
from argparse import ArgumentParser
from shutil import copyfile, copytree
from tempfile import TemporaryDirectory
from subprocess import run

here = Path(__file__).resolve().parent
root = here.parents[1]
game = root / "game"
parser = ArgumentParser()
parser.add_argument("--godot", default="godot")
parser.add_argument("--templates", type=Path, required=True)
parser.add_argument("--blade", action="store_true", help="导出独立的单手剑验收版")
args = parser.parse_args()
base = root / "output/第一章联调/潮汐之印.app/Contents/Resources"
out = root / "output/跑姿验收/西岸长桥-V4.app"
if args.blade:
    out = root / "output/单手剑验收/西岸长桥-七剑V4.3.app"
out.parent.mkdir(exist_ok=True)
with TemporaryDirectory() as folder:
    work = Path(folder)
    copyfile(next(base.glob("*.pck")), work / "base.bin")
    runner = (game / "actors/traveller/traveller.gd").read_text()
    if args.blade:
        # 只有验收版旅人使用新受光，原包的敌人仍引用原材质。
        copyfile(game / "actors/traveller/traveller.gdshader", work / "hero.gdshader")
        copyfile(game / "blade_trial/arc.gdshader", work / "arc.gdshader")
        runner = runner.replace("res://actors/traveller/traveller.gdshader", "res://hero.gdshader")
    (work / "runner.txt").write_text(runner)
    copytree(game / "run_trial", work / "run_trial")
    if args.blade:
        copytree(game / "blade_trial/pixel", work / "blade_trial/pixel")
        for script in ("quick", "edge_fx"):
            copyfile(game / "blade_trial" / (script + ".gd"), work / (script + ".txt"))
        copyfile(here / "selector.gd", work / "selector.gd")
        for label in ["old", "guard"]:
            copytree(game / "blade_trial" / label, work / "blade_trial" / label)
    for filename in ["trial.tscn", "trial.gd"]:
        copyfile(here / filename, work / filename)
    (work / "stage").mkdir()
    copyfile(game / "stage/icon.png", work / "stage/icon.png")
    project = (game / "project.godot").read_text()
    project = project.replace("潮汐之印开发", "西岸长桥跑姿验收V4").replace("chapter/chapter.tscn", "trial.tscn")
    if args.blade:
        project = project.replace("西岸长桥跑姿验收V4", "西岸长桥七剑V4.3")
    (work / "project.godot").write_text(project)
    cfg = (game / "export_presets.cfg").read_text().split("[preset.1]")[0]
    cfg = cfg.replace("潮汐之印开发", "西岸长桥跑姿验收V4").replace("tide.dev", "tide.run4")
    cfg = cfg.replace('include_filter="', 'include_filter="runner.txt,base.bin,run_trial/*/*.json,')
    if args.blade:
        cfg = cfg.replace("西岸长桥跑姿验收V4", "西岸长桥七剑V4.3").replace("tide.run4", "tide.blade43")
        cfg = cfg.replace('include_filter="', 'include_filter="quick.txt,edge_fx.txt,blade_trial/pixel/*.txt,blade_trial/*/*.json,')
    template = (args.templates / "macos.zip").resolve()
    cfg = cfg.replace('custom_template/release=""', f'custom_template/release="{template}"')
    (work / "export_presets.cfg").write_text(cfg)
    for params in [["--import"], ["--export-release", "Mac", str(out)]]:
        run([args.godot, "--headless", "--path", folder, *params], check=True)
