"""复制独立导出工程，避免覆盖桥头岗演练、编辑器缓存或历史成品。"""
from pathlib import Path
from tempfile import TemporaryDirectory
from shutil import copytree,ignore_patterns
from subprocess import run
from argparse import ArgumentParser
import sys
root=Path(__file__).resolve().parents[1]
p=ArgumentParser()
p.add_argument('--godot',default='godot')
p.add_argument('--templates',type=Path,required=True)
p.add_argument('--name',default='第一章开发')
args=p.parse_args()
out=root/'output'/args.name
if (root/'output'/'第一章联调').resolve() in (out.resolve(), *out.resolve().parents):
    p.error('第一章联调是保留原包，请使用其他输出目录')
web=out/'web'
web.mkdir(parents=True,exist_ok=True)
with TemporaryDirectory() as d:
    work=Path(d)/'game'
    copytree(root/'game',work,ignore=ignore_patterns('.godot','tests'))
    cfg=work/'export_presets.cfg'
    presets=cfg.read_text()
    for filename in ['macos.zip','web_nothreads_release.zip']:
        path=(args.templates/filename).resolve()
        if not path.exists(): raise FileNotFoundError(path)
        for kind in ['debug','release']:
            presets=presets.replace(f'custom_template/{kind}=""',f'custom_template/{kind}="{path}"',1)
    cfg.write_text(presets)
    def godot(*cmd):
        run([args.godot,'--headless','--path',str(work),*cmd],check=True)
    godot('--import')
    godot('--export-release','Mac',str(out/'潮汐之印.app'))
    godot('--export-release','Web',str(web/'index.html'))
    file=out/'潮汐之印.html'
    run([sys.executable,str(root/'tools/pack_traveller.py'),str(web/'index.html'),str(file)],check=True)
    file.write_text(file.read_text().replace('桥头岗','潮汐之印').replace('P 设置','E 交互　 M 探索记录'))
    run([sys.executable,str(root/'tools/split_chapter.py'),str(web)],check=True)
    run([sys.executable,str(root/'tools/preview_chapter.py'),str(out)],check=True)
