"""将 Godot 4.8 单线程 Web 导出合成可直接打开的本地试玩文件。"""
import base64
import gzip
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
source = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "output/web/index.html"
target = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "output/钟楼相遇/钟楼相遇.html"
html = source.read_text(encoding="utf-8")
config = json.loads(re.search(r"const GODOT_CONFIG = (\{.*?\});", html)[1])
name = config["executable"]
config.update(persistentPaths=[], ensureCrossOriginIsolationHeaders=False)
engine = source.with_suffix(".js").read_text(encoding="utf-8")
files = {}
for suffix in (".wasm", ".pck", ".audio.worklet.js", ".audio.position.worklet.js"):
    data = source.with_suffix(suffix).read_bytes()
    if suffix == ".wasm":
        data = gzip.compress(data, compresslevel=7, mtime=0)
    files[suffix] = base64.b64encode(data).decode("ascii")
# 让引擎的预加载器只读取随页携带的资源，保留浏览器原有的网络函数。
engine = engine.replace("return fetch(file).then", "return readEmbedded(file).then")
for suffix in (".audio.worklet.js", ".audio.position.worklet.js"):
    engine = engine.replace("return "+chr(96)+"$"+"{loadPath}"+suffix+chr(96)+";", 'return moduleUrls["'+suffix+'"];')
# 离线页面不注册 PWA，也不用访问只适用于网站的更新服务。
engine = engine.replace('"serviceWorker"in navigator', '(location.protocol!=="file:"&&"serviceWorker"in navigator)')
if "readEmbedded(file)" not in engine or 'moduleUrls[".audio.worklet.js"]' not in engine:
    raise ValueError("引擎模板与 Godot 4.8 不一致，请检查模板")
page = """<!doctype html><html lang="zh-CN"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no,viewport-fit=cover">
<title>暮钟之誓 · 钟楼相遇</title>
<link rel="icon" href="data:,">
<style>
*{box-sizing:border-box}html,body,canvas{width:100%;height:100%;margin:0;overflow:hidden;background:#120e19;color:#f6d8ae;touch-action:none;outline:none;overscroll-behavior:none}
canvas{display:block}aside{position:fixed;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;pointer-events:none;background:radial-gradient(ellipse at 50% 56%,#512633,#1f1326 52%,#100d17);transition:opacity .35s}
i{display:block;height:62px;width:62px;background:#231524;border:2px solid #ffca83;box-shadow:0 0 28px #ec814777,inset 0 0 15px #fe965144;border-radius:50%}
h1{font:normal clamp(20px,3.4vw,35px) 'Songti SC',serif;letter-spacing:.36em;margin:28px -.36em 22px 0}
p{font:14px system-ui;color:#dfb2a0;text-align:center;margin:0 20px;letter-spacing:.07em}b{width:min(36vw,245px);height:2px;background:#663e3b;margin:23px 0}em{display:block;width:0%;height:100%;background:#ffcc90;transition:width .18s}
</style>
<canvas id="canvas" tabindex="0" aria-label="钟楼相遇，按 A 和 D 移动，Shift 奔跑，空格跳跃"></canvas>
<aside id="opening"><i></i><h1>钟楼相遇</h1><b><em id="meter"></em></b><p id="hint">A / D 移动　 Shift 奔跑　 空格 跳跃</p></aside>
<script>
const embedded=__FILES__;
const options=__CONFIG__;
const moduleUrls={};
function unpack(key) {
  const text=atob(embedded[key]), bytes=new Uint8Array(text.length);
  for(let j=0;j<bytes.length;j++)bytes[j]=text.charCodeAt(j);
  return bytes;
}
async function readEmbedded(file) {
  const key=file.slice(options.executable.length);
  const mime=key==='.wasm'?'application/wasm':'application/octet-stream';
  const payload=new Blob([unpack(key)]);
  const body=key==='.wasm'?payload.stream().pipeThrough(new DecompressionStream('gzip')):payload;
  return new Response(body,{headers:{'Content-Type':mime}});
}
for(const key of ['.audio.worklet.js','.audio.position.worklet.js']){
  moduleUrls[key]='data:text/javascript;base64,'+embedded[key];
}
__ENGINE__
const cover=document.getElementById('opening'), hint=document.getElementById('hint');
if(matchMedia('(pointer:coarse)').matches)hint.textContent='横屏游玩　左侧滑动控制速度　右侧轻触跳跃';
const missing=Engine.getMissingFeatures({threads:false});
if(missing.length || !window.DecompressionStream) {
  hint.textContent='请使用支持 WebGL 2 的新版 Chrome 或 Safari 打开';
} else {
  const engine=new Engine(options);
  engine.startGame({canvas:document.getElementById('canvas'),
    onProgress:(n,total)=>{document.getElementById('meter').style.width=(total?100*n/total:15)+'%';}
  }).then(()=>{
    Object.keys(embedded).forEach(k=>delete embedded[k]);
    document.querySelector('canvas').focus();
    requestAnimationFrame(()=>requestAnimationFrame(()=>{
      cover.style.opacity=0;
      setTimeout(()=>cover.remove(),390);
    }));
  }).catch(error=>{hint.textContent='加载失败，请用新版 Chrome 打开。';console.error(error);});
}
</script></html>"""
page = page.replace("__CONFIG__", json.dumps(config)).replace("__ENGINE__", engine.replace("</script", "<\\/script"))
target.parent.mkdir(parents=True, exist_ok=True)
target.write_text(page.replace("__FILES__", json.dumps(files)), encoding="utf-8")
print(target, target.stat().st_size)
