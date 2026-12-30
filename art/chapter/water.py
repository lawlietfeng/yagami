"""水道怪物离线骨架、体积光照和双向逐帧采样。与哨兵使用相同的局部坐标约定。"""
from pathlib import Path
import sys,subprocess,tempfile
here=Path(__file__).resolve().parent
base=(here.parent/'sentinel/sentinel.py').read_text()
# 复用已验收的骨骼关键帧写入、材质与法线投影，跳过原哨兵网格。
if len(sys.argv)==1:
    common=base[:base.index('# 胸骨')]+base[base.index('bpy.ops.wm.read_factory_settings'):base.index('def pose(')]
    export=base[base.index('sc = bpy.context.scene'):base.index('atlas = Image.new')]
    export=export.replace('桥头岗 · 枯骨哨兵','潮痕').replace('here / "枯骨哨兵.blend"','here / (name_cn+".blend")').replace('160, 104','128, 112').replace('(80 + a.x)','(64 + a.x)').replace('(96 - a.z)','(88 - a.z)')
    text=Path(__file__).read_text().split('# 独立建模代码\n')[-1]
    with tempfile.TemporaryDirectory() as td:
        file=Path(td)/'rig.py'
        file.write_text(common+'\nimport sys\nhere=Path('+repr(str(here))+')\nout=here.parents[1]/"game/chapter/enemies"\n'+text.replace('# 写入工程',export))
        for creature in ['hound','ghost','eel','crab','fish','slime']:
            subprocess.run([sys.executable,file,creature],check=True)
    sys.exit()
# 独立建模代码
key=sys.argv[1]
name_cn=dict(hound="铁颚猎犬",ghost="披发溺魂",eel="蓝脊电鳗",crab="瓮壳寄蟹",fish="梭吻跃鱼",slime="泡沫软泥")[key]
glow='78fcec'
tint='285479'
white='caefe6'
if key=='hound':
    lump('躯干',dark,(0,0,0),22,7,9)
    lump('躯干',iron,(9,0,2),13,9,12)
    for i in range(5):
        ring('躯干',edge,(10-i*5,0,6),[(0,4,6),(5,2,3,-2),(9-i,.1,.2,-6)])
    lump('头',hide,(0,0,0),10,7,8)
    lump('头',iron,(6,0,0),8,6,5)
    lump('颌',edge,(6,0,-2),8,5,2)
    for side in (-1,1):
        ring('头',dark,(-5,4*side,4),[(0,4,3),(12,.2,.15,-4)])
        lump('头','ff6326',(5,side*6,2),2,1,1)
        for i in range(3):
            ring('头',bone,(8+2*i,4*side,-2),[(-5,.15,.1),(1,1,1)])
        for j in range(2):
            k=str((side,j))
            lump(k,iron,(0,0,-5),4.2,3.5,7)
            ring(k,dark,(0,0,-10),[(-10,2,2,1),(1,3,3)])
            lump(k,red,(3,0,-19),5,3,2)
            for i in (-1,1):
                lump(k,edge,(7,i*2,-20),2,1,.6)
    ring('尾',dark,(0,0,0),[(0,3,3),(7,3,3),(18,.3,.3)])
elif key=='ghost':
    ring('胸',tint,(0,0,0),[(-40,2,4,-13),(-28,8,12,-8),(-9,5,7),(7,8,11),(12,4,6)])
    for sign in (-1,1):
        lump('臂'+str(sign),white,(0,0,10),2,2,12)
        for j in range(4):
            ring('臂'+str(sign),glow,(0,j-2,20),[(0,.9,.5),(8,.1,.1,-2+j)])
        lump('头',glow,(6,4*sign,1),1.5,1,1)
    lump('头',white,(0,0,0),6,6,8)
    lump('头',dark,(-2,0,4),8,8,6)
    for i in range(13):
        ring('发'+str(i),['22223e','243951','377589'][i%3],(0,0,0),[(-48-i%4*6,.2,.3,-14-i%3*4),(-30,1.3,1.2,-6),(-12,2.5,1.7,-3),(3,2.5,2)])
elif key=='crab':
    ring('壳','a05237',(0,0,0),[(-15,9,9),(-11,15,14),(2,18,16),(9,14,12),(12,7,7),(17,8,8)])
    for z,w in [(-9,16),(6,16.8),(15,9)]:
        band('壳',gold,z,w,w)
    for i in range(12):
        a=i*pi/6
        lump('壳','5d3033',(17*cos(a),16*sin(a),0),2,2,4)
    for i in range(6):
        lump('脚'+str(i),rust,(0,0,5),2.5,2.5,8)
    for s in [-1,1]:
        lump('壳',white,(17,s*4,-6),2,2,2)
        lump('钳'+str(s),red,(3,0,4),7,4,4)
        lump('钳'+str(s),gold,(7,0,7),4,1,1)
elif key=='fish':
    lump('鱼',tint,(0,0,0),16,6,7)
    lump('鱼',edge,(4,0,0),10,6,5)
    for s in [-1,1]:
        lump('鱼',gold,(9,s*5,2),2,1.5,2)
        ring('鱼',glow,(0,s*2,4),[(0,5,2),(8,.1,.1,-9)])
    ring('吻',edge,(0,0,0),[(0,2,2),(18,.1,.1)])
    ring('尾',tint,(0,0,0),[(0,1,1),(11,9,2)])
elif key=='eel':
    for j in range(13):
        lump(str(j),tint,(0,0,0),5,4,6-j*.28)
        ring(str(j),glow,(0,0,3),[(0,2,2),(7,.2,.2,-3)])
    for s in [-1,1]:
        lump("0",gold,(2,s*4,2),1.5,1,1)
else:
    ring('身','539b9d',(0,0,0),[(0,15,12),(4,21,15),(14,18,14),(22,13,11),(28,4,5)],14)
    lump('泡',glow,(0,0,0),7,7,7)
    for i in range(6):
        lump('身','295975',(12-i*4,-12,8+i%2*6),2,1.7,2)
        lump('身',white,(11-i*4,-13,10+i%2*6),1,.6,1)
    for s in [-1,1]:
        lump('身',white,(16,s*6,12),1,2,3)

def pose(t,mode):
    wave=2*pi*t
    x=sin(wave)
    y=cos(wave)
    active=mode==2
    prep=mode==1
    down=mode==3
    f={}
    if key=='hound':
        z=21+(2*x if not prep else -4)
        f['躯干']=tr(0,0,z)@r('Y',8 if prep else -6)
        f['头']=tr(19,0,z+(6 if not prep else 1))@r('Y',10 if prep else -8)
        f['颌']=f['头']@r('Y',24 if active else 7+3*x)
        f['尾']=tr(-19,0,z)@r('Y',-57+23*x)
        for s in (-1,1):
            for j in range(2):
                swing=s*(1 if j else -1)
                a=42*swing if active else (x*26*swing if prep else 0)
                f[str((s,j))]=tr(12 if j else -13,s*5,21+max(0,3*y*swing)*prep)@r('Y',a)
    elif key=='ghost':
        f['胸']=tr(0,0,43+3*x)@r('Y',23 if active else 6)
        f['头']=f['胸']@tr(2,0,18)@r('Y',10*y)
        for i in range(13):
            a=pi*.34+i*.11*pi
            f['发'+str(i)]=f['头']@tr(7*cos(a),7*sin(a),2)@r('Y',(48 if active else 9)+14*sin(wave+i))
        for sign in [-1,1]:
            f['臂'+str(sign)]=f['胸']@tr(0,sign*10,9)@r('Y',80 if active else 125+12*x+sign*10)
    elif key=='crab':
        f['壳']=tr(0,0,20)@r('Y',360*t if active else 160 if down else 0)
        for i in range(6):
            f['脚'+str(i)]=f['壳']@tr(-14+i*5,(-1)**i*8,-7)@r('Y',150+12*sin(wave+i))
        for sign in (-1,1):
            f['钳'+str(sign)]=f['壳']@tr(16,8*sign,-10)@r('Y',25*x)
    elif key=='fish':
        f['鱼']=tr(0,0,26)@r('Y',-65+138*t if active else 62 if down else x*7)
        f['尾']=f['鱼']@tr(-12,0,0)@r('Y',-90+18*x)
        f['吻']=f['鱼']@tr(13,0,0)@r('Y',90)
    elif key=='eel':
        for j in range(13):
            f[str(j)]=tr(21-j*3.8,0,10+(6 if prep else 3)*sin(wave-j*.46)+(12-j)*.66)
    else:
        squash=.32 if down else 1.35 if active else .95+.1*x
        f['身']=M.Diagonal(V((1.23-.25*squash,1,squash,1)))
        f['泡']=tr(2,-4,24*squash)@M.Scale(1+t if prep else .7,4)
    return f

frames=[(str(i),pose(j/12,i)) for i in range(4) for j in range(12)]
# 写入工程
atlas=Image.new('RGBA',(128*12,112*8))
norm=Image.new('RGB',atlas.size)
for i,(_,pose) in enumerate(frames):
    for side in (0,1):
        a,b=render(pose,180*side)
        at=(i%12*128,(i//12+side*4)*112)
        atlas.paste(a,at)
        norm.paste(b,at)
atlas.save(out/(key+'.png'))
norm.save(out/(key+'_n.png'))
