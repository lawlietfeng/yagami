"""从桥头岗绑定骨架派生王城敌人。工作副本只在临时目录执行，原文件不改写。"""
from pathlib import Path
import tempfile,sys,subprocess
here=Path(__file__).resolve().parent
data=here.parents[1]/'game/chapter/enemies'
data.mkdir(exist_ok=True)
base=(here.parent/'sentinel/sentinel.py').read_text()
common=base[:base.index('# 胸骨')]+base[base.index('for s in ["右", "左"]:'):base.index('# 与旅人佩戴')]
rig=base[base.index('bpy.ops.wm.read_factory_settings'):base.index('sheet = Image.new')]
names={'guardian':'沉渊守卫','scout':'逐影卫士','slider':'潜井猎卫','herald':'残号传令兵'}
model='''
blue=cloth
ring("胸",dark,(0,0,0),[(-5,6,8),(4,7,7),(14,7,8),(23,7,11)])
ring("胸",iron,(0,0,0),[(6,6,8),(12,9,12),(20,10,13),(25,7,9)])
for h in (2,5,11,22):
    band("胸",gold if h in (2,22) else edge,h,8 if h<10 else 9.4,10 if h<10 else 12.4,.85)
for side in [-1,1]:
    for i in range(3):
        shift=(i-1)*5
        ring("胸",blue if i!=1 else dark,(shift,side*7,0),[(-16-i%2*6,.3,.3,-6,side*4),(-10,3,1.7,-4,side*3),(1,3.6,2)])
    for h in (8,11,14):
        band("臂"+("右" if side<0 else "左"),gold,h,7.35,7.6,.64)
    lump("胸",edge,(6,side*10,17),1.5,1.4,2)
    ring("胸",blue,(-5,side*5,16),[(-33,1,1,-15),(-24,1.2,5,-9),(-9,2,6,-4),(8,3,5)])
lump("头",coal,(0,0,0),6,6,7)
for side in [-1,1]:
    ring("头",iron,(1,side*3,0),[(-7,3,1.7,1),(-2,6,2.7),(4,6,3.4)])
    lump("头",lit,(7.5,side*3.8,0),1.1,1.3,1.7)
ring("头",iron,(0,0,1),[(0,9,9),(2,7,8),(7,5.8,6),(10,1,1)])
band("头",gold,1,9.1,9.2,.72)
ring("头",gold,(0,0,1),[(1,8,.6),(6,6,.72),(10,1,.4)])
for side in [-1,1]:
    lump("胸",gold,(7,side*8,17),3,2.8,3)
    lump("胸",lit,(8,side*9,17),2,2,1.8)
if kind=="guardian":
    for i in range(4):
        ring("臂左",iron,(0,0,0),[(6+3*i,10-i*.5,10-i*.4),(10+3*i,9-i*.7,9-i*.4)])
        band("臂左",gold,6+i*3,10.4-i*.5,10.4-i*.4,.8)
    for i in (-1,1):
        ring("胸",dark,(0,i*6,0),[(-27,.5,.5,-6,i*4),(-12,6,3,-4,i*3),(9,6,2)])
        ring("头",iron,(0,i*4,0),[(-8,4,3),(1,9,5),(3,7,4)])
        lump("头",lit,(9.1,i*2.8,-1),.6,1.1,3)
        lump("胸",lit,(8,i*9,17),2,2,2)
    lump("胸",gold,(10,0,18),1,4,4)
    lump("胸",lit,(11,0,18),1,3,3)
    ring("剑",iron,(0,0,0),[(-30,1.1,1.1),(41,1.25,1.25)])
    for z in (-29,-20,34,38):
        band("剑",gold,z,1.8,1.8,1.8)
    ring("剑",edge,(0,0,0),[(39,1,1),(44,3.9,2.6),(60,.16,.16)])
    for side in [-1,1]:
        ring("剑",gold,(0,0,0),[(37,1,1),(40,2,1.4,side*3),(48,.1,.1,side*5)])
elif kind=="herald":
    ring("胸",cloth,(-4,0,2),[(-28,2,9,-9),(-11,5,10,-6),(18,6,12)])
    ring("头",gold,(0,0,0),[(2,12,10),(4,10,8),(11,2,2)])
    ring("剑",gold,(0,0,0),[(-6,1,1),(5,2,2),(12,3,3),(20,8,8)])
    band("剑",dark,20,7,7,.3)
    for z in (1,7,10,16):
        band("剑",edge,z,2.7,2.7,.8)
    ring("头",blue,(0,0,0),[(6,3,3),(13,2.3,3,-3),(19,.5,.6,-8)])
else:
    if kind=="slider":
        ring("头",cloth,(0,0,0),[(-5,7,8),(6,9,8,-2),(12,1,2,-7)])
        for k in range(3):
            ring("臂右",gold,(0,0,0),[(10+k,3,5),(17+k,1,1,-6-k*2)])
    ring("剑",gold,(0,0,0),[(-5,1,1),(4,1,1),(5,5,2),(6,2,1)])
    ring("剑",edge,(0,0,0),[(6,2,1),(22,2,1),(34,.1,.1,3)])
    ring("缨",cloth,(0,0,0),[(-7,1,1,-16),(3,5,2,-6),(1,2,1)])
'''
for kind,name in names.items():
    boss=kind=='guardian'
    colors=dict(guardian=('36465a','a9a28e','8edbea','243e55'),scout=('665475','d0995c','ffb789','811f39'),slider=('394c49','94b68c','93f9bc','2f6453'),herald=('845031','dca953','ffdaac','a32738'))
    iron,gold,lit,cloth=colors[kind]
    src=common.replace('bone = "dcc39b"','bone = "322532"').replace('iron = "576077"',f'iron = "{iron}"').replace('gold = "c08b49"',f'gold = "{gold}"')
    src+=f'\nkind={kind!r}\ncloth="{cloth}"\nlit="{lit}"\nout=Path({str(data)!r})\nhere=Path({str(here)!r})\n'+model+rig
    start=src.index('    pitch = 32')
    end=src.index('    for s, sign',start)
    action='''
    raise_arm=smooth(.1,.46,t)*(1-smooth(.55,.95,t))
    if kind=="guardian":
        pitch=(10+80*thrust+30*prep) if not low else (8-35*prep+107*thrust)
        if not fight: pitch=6+3*sin(w)
        grip=V((16+14*thrust-8*prep,-10,37+3*bob+(22*prep-14*thrust if low else -13*thrust)))
    elif kind=="herald":
        pitch=103 if not fight else 118-30*raise_arm
        grip=V((15,-6,36+25*raise_arm if fight else 35+bob))
    else:
        pitch=115+22*sin(w)*step if not fight else 45+47*thrust-34*prep
    f["剑"]=M.Translation(grip)@r("Y",pitch)
'''
    src=src[:start]+action+src[end:]
    src=src.replace('枯骨哨兵',name).replace('桥头岗 · ', '').replace('W, H = 160, 104','W, H = 240, 144').replace('(80 + a.x)','(120 + a.x)').replace('(96 - a.z)','(130 - a.z)')
    src=src.replace('V((x, 0, 0)) for x in (0, 43)','V((0, 0, x)) for x in (0, '+str(60 if boss else 34)+')')
    src=src.replace('"sentinel.png"',f'"{kind}.png"').replace('"normal.png"',f'"{kind}_n.png"').replace('"sentinel.json"',f'"{kind}.json"')
    if kind=='slider':
        src=src.replace('14 if low else 4','21 if low else 4').replace('9 + 7 * prep','9 - 52 * thrust * low + 7 * prep').replace('sign * (9 + drop * 7)','sign * (9 + drop * 7 + 17 * low * thrust)')
    if kind=='scout':
        src=src.replace('x = -3 * prep','x = -7 * prep').replace('9 + 7 * prep','9 + 22 * prep')
    with tempfile.TemporaryDirectory() as td:
        file=Path(td)/'character.py'
        file.write_text(src)
        subprocess.run([sys.executable,file],check=True)
