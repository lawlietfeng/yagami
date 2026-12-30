"""同一套护具按骨骼局部空间挂装。根据场景深度遮挡，只输出可见的装甲像素。"""
from pathlib import Path
import sys, json, subprocess
from math import sin,cos,pi
here=Path(__file__).resolve().parent
traveller=here.parent/'traveller'
sources={'rest':traveller/'祈愿旅人.blend','armed':traveller/'单手剑第八版.blend','move':here/'old-movement.blend'}
if len(sys.argv)==2:
    for kind in sources:
        subprocess.run([sys.executable,__file__,sys.argv[1],kind],check=True)
    sys.exit()
kind=sys.argv[2]
sys.path.insert(0,str(traveller))
from PIL import Image
import numpy as np
import bpy,OpenEXR,bake,sword
from mathutils import Matrix, Vector
bpy.ops.wm.open_mainfile(filepath=str(sources[kind]))
scene=bpy.context.scene
rig=next(o for o in scene.objects if o.type=='ARMATURE')
root=here.parents[1]/'game/chapter/armour'
root.mkdir(exist_ok=True)
work=Path(sys.argv[1]).resolve()
work.mkdir(exist_ok=True,parents=True)
materials={}
for index,color in enumerate(['a6483e','eba151','725483','ffbc76','355974','65b6c3','677690','7cc8e0']):
    m=bpy.data.materials.new('装备_'+str(index))
    m.pass_index=index+101
    m.diffuse_color=tuple((c/255)**2.2 for c in bytes.fromhex(color))+(1,)
    materials[index]=m
def piece(name,bone,idx,rows):
    n=14
    verts=[];faces=[]
    for z,x,y,w,d in rows:
        for i in range(n):
            a=(i+.5)*2*pi/n
            verts.append(((x+w*cos(a))*.025,(y+d*sin(a))*.025,z*.025))
    for j in range(len(rows)-1):
        for i in range(n):
            a=j*n+i
            b=j*n+(i+1)%n
            faces.append((a,b,b+n,a+n))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.materials.append(materials[idx])
    o=bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(o)
    sword.attach(o,rig,bone,Matrix.Identity(4))
piece("传令胸甲","Spine",0,[(44,0,0,4.9,3.8),(48,0,0,5.2,4.1),(53,0,0,6.4,4.6),(56,0,0,7,4.7),(58,0,0,6,4.2)])
for z,w,d in [(44,5.1,4.1),(49,5.8,4.4),(55,7.1,4.9)]:
    piece("黄铜嵌边","Spine",1,[(z,0,0,w,d),(z+1,0,0,w,d)])
for arm,sign in [('R',-1),('L',1)]:
    x=6.4*sign
    piece('陶纹护腕','Fore.'+arm,2,[(37,x,0,1.9,1.9),(42,x,0,2.5,2.55),(45,x,0,2.35,2.25)])
    for z in [38,43]:
        piece('陶纹金釉','Fore.'+arm,3,[(z,x,0,2.65,2.61),(z+1,x,0,2.65,2.61)])
    x=3*sign
    piece('凝胶软靴','Calf.'+arm,4,[(3.5,x,0,1.95,2.2),(12,x,0,2.54,2.9),(18,x,0,2.82,3.)])
    piece('靴扣','Calf.'+arm,5,[(8,x,0,2.42,2.65),(9,x,0,2.42,2.65)])
    piece('靴尖','Calf.'+arm,4,[(2.,x,-2.6,2.,3.7),(3.3,x,-2.1,2.,3.3),(4.,x,0,1.8,2.3)])
    piece('透明靴沿','Calf.'+arm,5,[(15.9,x,0,2.98,3.17),(17.4,x,0,2.89,3.15)])
    piece('湿发披肩','Spine',6,[(38,x,9,1.6,1.6),(46,x,7.5,4,2.6),(56,x,3.5,4.6,1.7),(59,x,2,3.,1.)])
    piece('银线','Spine',7,[(46,x,5,3.31,1.9),(47,x,5,3.42,1.9)])
scene.camera.data.ortho_scale=96*.025
scene.camera.location.z=40*.025
bake.setup(scene)
scene.render.resolution_x=scene.render.resolution_y=96*3
scene.render.filepath=str(work/'kit.exr')
bpy.context.preferences.filepaths.save_version=0
if kind=='rest':
    bpy.ops.wm.save_as_mainfile(filepath=str(here/'旅人护具.blend'),compress=True)
clips=json.loads(bpy.data.texts['clips.json'].as_string())
length=max(v["start"]+v["count"]-1 for v in clips.values())
cols=30
out=Image.new('RGBA',(96*cols,96*((length+cols-1)//cols)))
for k in range(length):
    scene.frame_set(k+1)
    bpy.ops.render.render(write_still=True)
    ch=OpenEXR.File(str(work/'kit.exr'),separate_channels=True).channels()
    ids=ch['Traveller.IndexMA.X'].pixels.astype('int32')
    mask=ids>100
    normal=ch["Traveller.Normal.Z"].pixels*.84+ch["Traveller.Normal.X"].pixels*.47-ch["Traveller.Normal.Y"].pixels*.36
    def stack(a):
        return a.reshape(96,3,96,3).transpose(0,2,1,3).reshape(96,96,9)
    m=stack(mask)
    tags=stack(ids)
    parts=np.argmax(m,axis=2)
    arr=np.take_along_axis(tags,parts[:,:,None],axis=2)[:,:,0]
    light=stack(normal*mask).sum(axis=2)/np.maximum(m.sum(axis=2),1)
    result=np.zeros((96,96,4),dtype='uint8')
    for i,mat in materials.items():
        select=(arr==101+i)&(m.sum(axis=2)>=3)
        col=np.array(mat.diffuse_color[:3])**(1/2.2)*255
        result[select,:3]=np.clip(col*(.68+light[select,None]*.62),0,255)
        result[select,3]=[51,102,153,204][i//2]
    out.paste(Image.fromarray(result),(k%cols*96,k//cols*96))
out.save(root/(kind+'.png'))
