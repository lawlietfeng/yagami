"""三维水车、吊桥和商人使用原哨兵网格骨架管线，统一正交投影。"""
from pathlib import Path
import sys,subprocess,tempfile
here=Path(__file__).resolve().parent
base=(here.parent/'sentinel/sentinel.py').read_text()
if len(sys.argv)==1:
    common=base[:base.index('# 胸骨')]+base[base.index('bpy.ops.wm.read_factory_settings'):base.index('def pose(')]
    export=base[base.index('sc = bpy.context.scene'):base.index('atlas = Image.new')]
    export=export.replace('桥头岗 · 枯骨哨兵','潮汐之印').replace('here / "枯骨哨兵.blend"','here / (name_cn+".blend")').replace('160, 104','size,size').replace('(80 + a.x)','(cx + a.x)').replace('(96 - a.z)','(cy - a.z)')
    text=Path(__file__).read_text().split('# 道具源模型\n')[-1]
    with tempfile.TemporaryDirectory() as td:
        file=Path(td)/'rig.py'
        file.write_text(common+'\nimport sys\nhere=Path('+repr(str(here))+')\nout=here.parents[1]/"game/chapter/props"\n'+text.replace('# 写入工程',export))
        for creature in ['wheel','bridge','shop','nomad']:
            subprocess.run([sys.executable,file,creature],check=True)
    sys.exit()
# 道具源模型
key=sys.argv[1]
name_cn=dict(wheel="旧渠水轮",bridge="长桥吊板",shop="守灯人",nomad="流浪商人")[key]
size=96
cx,cy=48,86
def box(group,color,center,dims,mat=M.Identity(4)):
    points=[mat@(V(center)+V((x*dims[0]/2,y*dims[1]/2,z*dims[2]/2))) for x in [-1,1] for y in [-1,1] for z in [-1,1]]
    faces=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
    parts.append((group,color,points,faces))
if key=='wheel':
    size=256
    cx=cy=128
    for i in range(24):
        mat=r('Y',i*15)
        box('轮轴','684534',(0,0,98),(27,18,7),mat)
        box('轮轴','987249',(0,-11,99),(26,2,2),mat)
        box('轮轴','4c5557',(0,0,107),(3,31,20),mat)
        box('轮轴',gold,(0,-13,98),(3,3,4),mat)
        if i%2==0:
            box('轮轴','684634',(0,0,55),(6,12,87),mat)
            box('轮轴','ad8358',(1,-7,56),(2,1,89),mat)
    lump('轮轴',dark,(0,0,0),21,24,21,16)
    lump('轮轴',gold,(0,-21,0),14,7,14,16)
    lump('轮轴',iron,(0,-27,0),8,5,8,12)
elif key=='bridge':
    size=224
    cx,cy=14,206
    for i in range(19):
        box('板','7f5440',(5+10*i,0,-6),(9.8,30,10))
        box('板','c48957',(5+10*i,0,-1),(9.7,32,2))
        box('板',dark,(5+10*i,-17,-8),(3,3,13))
        box('板',gold,(5+10*i,-19,-7),(1,1,2))
    box('板',iron,(95,-9,-14),(189,10,4))
    lump('板',gold,(1,-16,-6),6,5,6)
else:
    roaming=key=='nomad'
    skin='c08671' if not roaming else 'a8775b'
    tunic='4d3047' if not roaming else '374050'
    ring('身',tunic,(0,0,0),[(1,13,13),(6,15,13),(36,7,6),(50,10,10),(55,6,6)])
    band('身',hide,36,8,8,2)
    band('身',gold,5,15,13,.7)
    band('身',gold,38,8,8,1)
    for sign in (-1,1):
        lump('身',gold,(6,sign*6,46),2,2,2)
        ring('臂'+str(sign),tunic,(0,0,0),[(-21,5,5),(-15,4,4),(-5,4,4),(2,4,4)])
        band('臂'+str(sign),gold,-20,5.2,5.2)
        lump('臂'+str(sign),skin,(0,0,-22),3,3,3)
    lump('头',skin,(0,0,0),7,6,9)
    for sign in (-1,1):
        lump('头',coal,(6,sign*3,1),1,1,1)
        lump('头',gold,(1,sign*6,-4),1,1,2)
    lump('头',skin,(7,0,-1),1.7,1.5,2)
    if roaming:
        ring('头',dark,(-3,0,0),[(-12,11,11),(-3,8,9),(6,13,11),(13,4,5,-3)])
        ring('头',edge,(5,0,-5),[(-12,1,1,2),(1,3,5)])
        ring('身',hide,(-11,0,39),[(-12,8,11),(12,8,12),(17,5,9)])
    else:
        lump('头','793523',(-3,0,4),8,8,8)
        for j in range(8):
            a=j*pi/8
            lump('头','af5c30',(-1+7*cos(a),-5,4+6*sin(a)),2.4,2,2.8)
        for j in range(6):
            lump('头','793523',(-7,-3,2-j*4),3,2,4)
    band('灯',gold,0,4,4)
    band('灯','ffe990',1,3,3,7)
    band('灯',gold,8,4,4,1)
def pose(t):
    w=t*2*pi
    if key=='wheel':
        return {'轮轴':r('Y',30*t)}
    if key=='bridge':
        return {'板':r('Y',-88*(1-t*t))}
    return {'身':tr(0,0,0),'头':tr(2,0,62+sin(w)*.6)@r('Y',4*sin(w))@r('Z',-29+7*cos(w)),'臂1':tr(0,8,50)@r('Y',-16),'臂-1':tr(1,-8,51)@r('Y',-37+3*cos(w)),'灯':tr(16-cos(w),-8,22-sin(w))}
frames=[(key,pose(i/(23 if key=='bridge' else 24))) for i in range(24)]
# 写入工程
atlas=Image.new('RGBA',(size*6,size*4))
for i,(_,pose) in enumerate(frames):
    a,_=render(pose,0)
    atlas.paste(a,(i%6*size,i//6*size))
atlas.save(out/(key+'.png'))
