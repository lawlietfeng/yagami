"""只读哨兵源模型。按离地、滞空、落地屈膝的节奏采样新受击姿势。"""
# /// script
# requires-python = "==3.11.*"
# dependencies = ["bpy==4.5.18","numpy==1.26.4","pillow>=10"]
# ///
from math import radians, sqrt
from pathlib import Path
import sys
import bpy
from mathutils import Matrix, Vector
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / 'traveller'))
from motion import curve

# 帧、髋高、脊柱俯仰、侧转、颈部回转、缨尾、持剑腕、剑尖角、自由手、前后脚。
READY = (36, 9, -14, -6, 0, 14, 34, 32, 15, 41, 9, 0, -9, 0)
END = (32, -8, -11, -16, 4, 14, 38, 19, 13, 37, 14, 1, -8, 2)
TRACKS = {
    '空中': [(0,*READY),
        (2,37,-14,-31,-14,31,10,36,19,11,35,12,5,-8,2),
        (6,36,-37,-24,-7,61,9,47,7,-12,30,17,11,-3,4),
        (10,35,-44,-4,4,42,5,51,0,-24,31,23,16,7,5),
        (14,34,-38,5,5,20,6,55,-13,-27,36,20,19,4,5),
        (19,35,-23,1,-4,-18,10,52,7,-12,41,15,8,-1,6),
        (23,*END)],
    '落地': [(0,*END),
        (2,22,18,-20,13,-24,15,27,25,18,28,14,0,-9,0),
        (4,20,33,-25,23,-7,19,21,23,23,26,14,0,-9,0),
        (8,28,24,-9,5,28,17,29,28,20,31,13,0,-9,0),
        (13,*READY)]
}


def rot(axis, deg):
    return Matrix.Rotation(radians(deg),4,axis)


def tr(x,y,z):
    return Matrix.Translation((x,y,z))


def joint(base, target, a, b, bend):
    # 在关节所在平面解算长度固定的两段，越过手脚可达距离时夹紧。
    delta=target-base
    dist=min(a+b-.01,max(abs(a-b)+.01,delta.length))
    n=delta.normalized()
    u=(bend-n*bend.dot(n)).normalized()
    x=(a*a-b*b+dist*dist)/(2*dist)
    return base+n*x+u*sqrt(max(0,a*a-x*x)),base+n*dist


def bone(base, tip):
    return Matrix.Translation(base) @ (tip-base).to_track_quat('Z','Y').to_matrix().to_4x4()


def pose(track, idx):
    h, lean, yaw, head, tail, gx, gz, angle, wx, wz, fx, fz, bx, bz = [
        curve(idx, [(p[0],p[k]) for p in track]) for k in range(1,15)]
    body=tr(0,0,h) @ rot('Y',lean) @ rot('Z',yaw)
    skull=body @ tr(1,0,32) @ rot('Z',-yaw*.56) @ rot('Y',head)
    result={'胸':body,'头':skull,'缨':skull @ tr(0,0,12) @ rot('Y',tail)}
    for suffix, sign in (('右',-1),('左',1)):
        x,z=(fx,fz) if sign>0 else (bx,bz)
        hip=Vector((0,sign*5,h))
        knee,ankle=joint(hip,Vector((x,sign*5,z+5)),17,16,Vector((1,sign*.26,0)))
        result['大腿'+suffix]=bone(knee,hip)
        result['胫'+suffix]=bone(ankle,knee)
        result['靴'+suffix]=Matrix.Translation(ankle) @ rot('Y',z*1.8) @ rot('Z',sign*12) @ tr(0,0,-5)
        target=Vector((gx,-11,gz) if sign<0 else (wx,9,wz))
        shoulder=body @ Vector((0,sign*10,21))
        elbow,wrist=joint(shoulder,target,14,13,Vector((-1,sign*.36,-.72)))
        result['腕'+suffix]=bone(wrist,elbow)
        result['臂'+suffix]=bone(elbow,shoulder)
        if sign<0:
            result['剑']=Matrix.Translation(wrist) @ rot('Z',4) @ rot('Y',angle)
    return result


def render(parts, transforms, side):
    pen=Image.new('RGBA',(640,480))
    draw=ImageDraw.Draw(pen)
    polys=[]
    camera=rot('Z',side*180)
    light=Vector((.52,-.42,.73))
    for group,color,vertices,faces in parts:
        matrix=camera @ transforms[group]
        points=[matrix @ v for v in vertices]
        pixels=[((80+p.x)*4,(104-p.z)*4) for p in points]
        for face in faces:
            a,b,c=[points[i] for i in face[:3]]
            n=(b-a).cross(c-a).normalized()
            if n.y>=0:continue
            strength=.53+.57*max(0,n.dot(light))+.19*max(0,-n.x)
            if color in ('ff6326','ffe990'):strength=1.5
            if color in ('576077','aeb4bc') and n.z>.42:strength+=.21
            rgb=tuple(min(255,int(x*strength)) for x in bytes.fromhex(color))
            polys.append((sum(points[i].y for i in face)/len(face), [pixels[i] for i in face],rgb))
    for _,coords,rgb in sorted(polys,key=lambda it:-it[0]):
        draw.polygon(coords,rgb)
    image=pen.resize((160,120),Image.Resampling.BOX)
    image.putalpha(image.getchannel('A').point(lambda a:255 if a>=100 else 0))
    left,top,right,bottom=image.getbbox()
    assert left>0 and top>0 and right<160 and bottom<120
    return image


def main():
    bpy.ops.wm.open_mainfile(filepath=str(HERE/'枯骨哨兵.blend'))
    parts=[]
    for o in bpy.context.scene.objects:
        if o.type!='MESH':continue
        parts.append((o.parent_bone,o.data.materials[0].name[:6],
                      [v.co.copy() for v in o.data.vertices],[list(f.vertices) for f in o.data.polygons]))
    count=sum(t[-1][0]+1 for t in TRACKS.values())
    sheet=Image.new('RGBA',(160*10,120*((count*2+9)//10)))
    for side in (0,1):
        frame=side*count
        for track in TRACKS.values():
            for i in range(track[-1][0]+1):
                sheet.paste(render(parts,pose(track,i),side),((frame%10)*160,(frame//10)*120))
                frame+=1
    dest=HERE.parents[1]/'bridge_web'/'action'
    dest.mkdir(exist_ok=True)
    sheet.save(dest/'impact.png',optimize=True)
    print('哨兵双向受击',count*2,'帧')


if __name__=='__main__':
    main()
