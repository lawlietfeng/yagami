"""拆分 Godot 4.8 未加密单线程 Web 包。保留资源偏移、原摘要和导入映射。"""
from pathlib import Path
import json,re,struct,sys
base=Path(sys.argv[1])
def u32(x):return struct.pack('<I',x)
def u64(x):return struct.pack('<Q',x)
def unpack(raw):
    if raw[:8]!=b'GDPC'+u32(4) or struct.unpack_from('<I',raw,20)[0]!=2:
        raise ValueError('只支持未加密的 Godot 4.8 PCK v4')
    start,directory=struct.unpack_from('<QQ',raw,24)
    count=struct.unpack_from('<I',raw,directory)[0]
    result={}
    p=directory+4
    for _ in range(count):
        size=struct.unpack_from('<I',raw,p)[0]
        name=raw[p+4:p+4+size].rstrip(b'\0').decode()
        offset,length=struct.unpack_from('<QQ',raw,p+4+size)
        data=raw[start+offset:start+offset+length]
        result[name]=(data,raw[p+20+size:p+40+size])
        p+=40+size
    assert p==len(raw) and len(result)==count
    return raw[:start],result
def pack(header,entries):
    buf=bytearray(header)
    directory=bytearray(u32(len(entries)))
    for name,(asset,digest) in sorted(entries.items()):
        buf.extend(bytes((-len(buf))%16))
        label=name.encode()
        label+=bytes((-len(label))%4)
        directory+=u32(len(label))+label+u64(len(buf)-len(header))+u64(len(asset))+digest
        buf.extend(asset)
    buf.extend(bytes((-len(buf))%16))
    buf[32:40]=u64(len(buf))
    buf.extend(directory)
    assert unpack(buf)[1]==entries
    return buf
source=base/'index.pck'
header,assets=unpack(source.read_bytes())
late=set()
for name,(data,_) in assets.items():
    if name.startswith('chapter/') and name.endswith('.import') and re.search(r'^chapter/(arms/(?!whip/)|enemies/|area[1-5]|room(?:[4-9]|\d\d)\.|cinema/[4-9])',name):
        late.add(name)
        late.update(re.findall(r'res://([^"\n]+\.ctex)',data.decode()))
if not late or not late.issubset(assets):
    raise ValueError("未找到完整的分区资源")
late.update(k for k in assets if k.startswith("chapter/arms/") and "/whip/" not in k and k.endswith(".json"))
extra=pack(header,{k:assets[k] for k in late})
initial=pack(header,{k:v for k,v in assets.items() if k not in late})
page=base/'index.html'
text=page.read_text()
text=text.replace('"index.pck":'+str(source.stat().st_size),'"index.pck":'+str(len(initial)))
text=text.replace('<html lang="en">','<html lang="zh-CN">')
(base/'cathedral.pck').write_bytes(extra)
source.write_bytes(initial)
page.write_text(text)
print('首包',len(initial),'后续区域',len(extra),'条目',len(late))
