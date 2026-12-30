"""从完整离线包生成独立分区试玩，入口参数由 Godot 引擎解析。"""
import json,re,sys
from pathlib import Path
out=Path(sys.argv[1])
html=(out/'潮汐之印.html').read_text()
m=re.search(r'const options=(\{.*?\});',html)
if not m: raise ValueError('未找到 Godot 配置')
config=json.loads(m[1])
dest=out/'区域试玩'
dest.mkdir(exist_ok=True)
for i,name in enumerate(['暮色长桥','沉钟门庭','潮痕井底','幽蓝水道','溺月祭坛','渊底圣堂']):
    config['args']=['--',f'--tide-area={i}']
    text=html[:m.start(1)]+json.dumps(config)+html[m.end(1):]
    (dest/f'{i+1:02d}-{name}.html').write_text(text.replace('<title>潮汐之印','<title>'+name))
