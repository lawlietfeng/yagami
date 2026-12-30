"""按武器分别生成绑定与烘焙数据，仅读取旅人基线，输出至独立目录。"""
import json,sys,subprocess
from pathlib import Path
from math import sin,cos,pi
here=Path(__file__).resolve().parent
root=here.parents[1]
names={'whip':'悬丝鞭刃','daggers':'赤爪双匕','spear':'梭吻长枪','tide':'沉潮长枪'}
if len(sys.argv)==2:
    for key in names:
        subprocess.run([sys.executable,__file__,sys.argv[1],key],check=True)
    sys.exit()
kind=sys.argv[2]
tmp=Path(sys.argv[1]).resolve()/kind
tmp.mkdir(exist_ok=True,parents=True)
dest=root/'game/chapter/arms'/kind
dest.mkdir(exist_ok=True,parents=True)
sys.path.insert(0,str(here.parent/'traveller'))
import bpy
import bake,motion,sword,pixel
from mathutils import Matrix,Vector
from sword_pose import KEYS, FAST_CLIPS
from blade_depth import export_depth
from model import UNIT, AX, WRIST,rot_z,rot_y,xyz
length={'whip':61,'daggers':21,'spear':61,'tide':64}[kind]
cell=210
origin=(105,144)
armed={'armed_'+k:v for k,v in motion.CLIPS.items()}
motion.CLIPS={k:(v[-1][0]+1,60 if k in FAST_CLIPS else 30,0) for k,v in KEYS.items()}
for k in ('air','dive'):
    motion.CLIPS[k]=(KEYS[k][-1][0]*2+1,60,0)
motion.CLIPS.update(armed)
motion.CLIPS['armed_coast']=(8,30,0)
motion.CLIPS['rest_crouch']=(5,30,0)
bake.BLEND=tmp/'rig.blend'
scene=bake.new_project()
rig=next(o for o in scene.objects if o.type=='ARMATURE')
db=json.loads(bpy.data.texts['clips.json'].as_string())
grip=Matrix.Translation(xyz(-AX,0,WRIST-2.43)*UNIT)@rot_z(-90).to_4x4()
pieces=[]
def metal(name,rows,mat,hand='R'):
    vertices=[];faces=[]
    for x,r,h,z in rows:
        for i in range(8):
            vertices.append((x*UNIT,r*cos(i*pi/4)*UNIT,(z+h*sin(i*pi/4))*UNIT))
    for i in range(len(rows)-1):
        for j in range(8):
            a=i*8+j;b=i*8+(j+1)%8
            faces.append((a,b,b+8,a+8))
    faces.extend([tuple(range(7,-1,-1)),tuple(range(len(vertices)-8,len(vertices)))])
    data=bpy.data.meshes.new(name)
    data.from_pydata(vertices,[],faces)
    data.materials.append(bpy.data.materials[mat])
    obj=bpy.data.objects.new(name,data)
    scene.collection.objects.link(obj)
    local=grip if hand=='R' else Matrix.Translation(xyz(AX,0,WRIST-2.43)*UNIT)@rot_z(90).to_4x4()
    sword.attach(obj,rig,'Hand.'+hand,local)
    pieces.append(obj)
    return obj
main=metal('缠柄',[(-5,1,1,0),(5,1,1,0)],'leather')
metal('配重',[(-6,.4,.4,0),(-5,1.7,1.7,0),(-4,1,1,0)],'gold')
chain=[]
if kind=='whip':
    metal('蛛爪护手',[(2,1,1,0),(4,1.6,5,0),(6,.7,3,0)],'gold')
    for i in range(9):
        chain.append(metal('铰接刃%02d'%i,[(0,.7,.65,0),(1.2,1.2,2,0),(4,.85,1.3,.8),(6.4,.4,.1,0)],'blade' if i%2==0 else 'steel'))
        metal('金扣%02d'%i,[(0,1,1,0),(.9,1.2,1,0)],'gold')
        joint=pieces[-1]
        joint.parent=chain[-1]
        joint.parent_type='OBJECT'
        joint.matrix_basis=Matrix.Identity(4)
elif kind=='daggers':
    for arm in ('R','L'):
        if arm=='L':
            metal('副柄',[(-4,1,1,0),(4,1,1,0)],'leather',arm)
        metal('倒刺'+arm,[(2,1,1,0),(3,1.5,4,0),(5,.6,2,0)],'gold',arm)
        metal('犬牙'+arm,[(4,1,1,0),(7,1.2,2,0),(14,.9,1.7,1),(21,.1,.1,4)],'red',arm)
        metal('刃口'+arm,[(5,.4,.45,-1.4),(14,.4,.6,-.5),(21,.1,.1,4)],'steel_lip',arm)
else:
    metal('枪杆',[(-18,.7,1,0),(48,.8,1,0)],'steel')
    metal('尾鐏',[(-21,.1,.1,0),(-17,1.3,1.7,0),(-15,.9,1,0)],'gold')
    metal('缨结',[(40,.8,1,0),(43,1.5,2,0),(46,1.3,1.5,0)],'red_low')
    metal('锋',[(44,.8,.7,0),(50,1.7,3.4,0),(length,.05,.05,0)],'blade')
    for side in (-1,1):
        metal('分水叉',[(43,.7,.9,0),(49,.8,1.2,side*4),(length-4,.1,.1,side*5)],'gold' if kind=='tide' else 'steel_lip')
# 固定长度的枪与软鞭使用世界高度约束，出招时不能穿入地面。
from math import asin
relative={o:main.matrix_basis.inverted()@o.matrix_basis for o in pieces if o.parent_bone=="Hand.R"}
rows={}
for key,c in db.items():
    data=[]
    if key.startswith('rest_crouch'): continue
    move=key[:-2]
    for i in range(c['count']):
        f=c['start']+i
        scene.frame_set(f)
        if kind!='daggers':
            sword.attach(main,rig,'Hand.R',grip)
            bpy.context.view_layer.update()
            m=main.matrix_world.copy()
            v=(m.to_3x3()@Vector((1,0,0))).normalized()
            lower=-(m.translation.z/UNIT-5)/length
            upper=(m.translation.z/UNIT-3)/21
            z=min(max(v.z,lower),upper) if kind in ('spear','tide') else max(v.z,lower)
            if move=='dive' and kind in ('spear','tide'):
                z=-.97
            if move in ('cut','press','sweep','low','dash') and kind in ('spear','tide'):
                peak={'cut':9,'press':8,'sweep':13,'low':6,'dash':9}[move]
                if abs(i-peak)<4:
                    amount=1-abs(i-peak)/4
                    forward=Vector((1 if key.endswith('_r') else -1,0,0))
                    v2=v.lerp(forward,amount).normalized()
                    z=z*(1-amount)
                else:
                    v2=v
            else:
                v2=v
            target=Vector((v2.x,v2.y,0)).normalized()*(max(0,1-z*z)**.5)+Vector((0,0,z))
            corr=m.to_3x3().inverted()@v.rotation_difference(target).to_matrix()@m.to_3x3()
            local=main.matrix_basis@corr.to_4x4()
            for obj,delta in relative.items():
                if obj in chain: continue
                obj.matrix_basis=local@delta
                obj.keyframe_insert('location',frame=f)
                obj.keyframe_insert('rotation_euler',frame=f)
            bpy.context.view_layer.update()
        # 鞭节在局部平面内依次错相，固定每节长度，向外挥出时拉直。
        if chain:
            extend=0.
            if move in ('cut','draw','press','low','dash','sweep','air','dive'):
                peak={'cut':9,'draw':9,'press':8,'low':6,'dash':9,'sweep':13,'air':11,'dive':12}[move]
                extend=min(1,max(0,(8-abs(i-peak))/4))
            mat=grip@corr.to_4x4()@Matrix.Translation((5*UNIT,0,0))
            for j,obj in enumerate(chain):
                a=(1-extend)*(39+4*sin(f*.33-j*.7))+extend*3*sin(i*.6-j*.46)
                if (main.matrix_world.to_3x3()@Vector((0,0,1))).z>0: a=-a
                mat=mat@rot_y(a).to_4x4()
                sword.attach(obj,rig,'Hand.R',mat)
                obj.keyframe_insert('location',frame=f)
                obj.keyframe_insert('rotation_euler',frame=f)
                mat=mat@Matrix.Translation((6.2*UNIT,0,0))
            bpy.context.view_layer.update()
        m=main.matrix_world
        def point(obj,x,z=0):
            return (obj.matrix_world@(Vector((x,0,z))*UNIT))/UNIT
        tip=point(chain[-1],6.4) if chain else point(main,length,4 if kind=='daggers' else 0)
        data.append([round(n,4) for v in [point(main,0),tip,point(main,6,1.4),point(main,6,-1.4)] for n in (v.x,-v.z,v.y)])
    rows[key]=data
(dest/'sockets.json').write_text(json.dumps(rows,separators=(',',':')))
scene.camera.data.ortho_scale=cell*UNIT
scene.camera.location.z=(origin[1]-cell/2)*UNIT
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(here/(names[kind]+'.blend')),compress=True)
pixel.enlarge(cell,origin,30)
sword.render(scene,tmp,dest)
export_depth(tmp,dest)
