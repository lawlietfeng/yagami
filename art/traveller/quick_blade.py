"""第一章单手剑。独立编排左右手、步法与刃面，不改写封版模型。"""
from pathlib import Path
from math import sin, cos, pi, asin, degrees
import json
import shutil
import sys
import bpy
import sword
import motion
import bake
import pixel
from model import (UNIT, HIPS, NECK, ARM, ELBOW, WRIST, AX, LX, ANKLE, SIDES,
                   PANEL, xyz, rot_x, rot_y, rot_z, coat_coords)
from motion import curve, mix, ease, clamp, guide_arm, solve_leg, key_pose, stance_phase

# 帧、髋高、前倾、肩转、前移、上臂、肘、臂平面、刃平面、刃俯角、左臂。
REST = (37.8, 3, -14, 0, 4, 32, -7, 0, 35, -12)
CROSS = (34, 14, 32, 2, 49, 48, -38, -70, -18, -51)
BOTTOM = (29, 31, -19, 3, 21, 20, 30, 43, 30, -78)
LOW = (19, 32, -7, 0, -11, 44, -8, 0, 11, 20)
RUN = (36, 35, 0, 0, -61, 18, -5, -166, 24, -28)
SLASH = [
    (0,*REST),(2,35,6,-44,-2,6,66,51,78,6,24),
    (4,33,13,-19,0,42,40,38,65,2,5),
    (6,33,21,26,3,64,14,4,5,4,-58),
    (8,34,18,47,3,61,29,-33,-53,-8,-70),
    (11,*CROSS),(15,36,8,5,1,24,50,-34,-36,5,-34),(19,*REST)]
DIAGONAL = [
    (0,*CROSS),(3,35,3,15,0,72,67,-23,-32,-60,-11),
    (5,34,10,26,1,82,38,-9,-14,-34,-36),
    (7,32,24,23,4,56,13,0,0,6,-77),
    (9,29,34,-8,4,24,14,20,31,33,-88),
    (11,*BOTTOM),(15,33,18,-24,1,6,39,12,17,21,-44),(19,*REST)]
LIFT = [
    (0,*BOTTOM),(2,28,28,-48,0,1,14,40,85,28,-35),
    (4,29,27,-29,1,7,10,28,52,28,-58),
    (6,32,22,12,4,38,8,2,11,28,-87),
    (8,35,9,34,4,80,16,-4,-5,-15,-80),
    (10,37,-7,42,1,116,36,-13,-18,-76,-49),
    (12,37,-9,35,0,123,41,-18,-24,-103,-28),
    (15,36,-4,12,-1,90,49,-27,-35,-61,-14),
    (19,36,6,-6,0,20,45,-12,-14,11,-9),(22,*REST)]
DUCK = [(0,*LOW),(3,17,38,-37,-2,-5,59,39,91,9,36),
        (5,17,42,6,2,24,35,17,30,9,-28),(7,17,43,38,3,34,21,-17,-23,9,-78),
        (10,18,31,43,1,23,45,-42,-78,6,-65),(16,*LOW)]
SPRINT = [(0,*RUN),(3,35,38,-33,0,-23,29,-52,-111,10,24),
          (5,34,40,4,0,24,34,-24,-51,5,-12),(7,34,38,38,0,64,9,1,0,3,-75),
          (9,35,30,18,0,64,29,32,62,-9,-85),(11,35,32,-19,0,34,56,39,92,-11,-33),
          (14,35,34,-22,0,-21,32,31,155,12,6),(18,*RUN)]
# 起跳、顶点、下落分别引剑，空中保留屈腿姿势。
RISE = [(0,34,14,-23,0,-13,29,25,73,29,31), (3,32,19,-31,0,-4,15,27,49,38,12),
        (5,34,15,14,0,44,12,4,12,22,-65),(7,36,2,37,0,92,12,-7,-12,-34,-76),
        (10,36,-6,33,0,120,27,-16,-16,-92,-49),(14,35,5,7,0,51,44,-21,-37,-24,-19),(17,*REST)]
FALL = [(0,35,7,-9,0,26,45,-9,-12,7,-9),(3,35,-8,-22,0,94,58,-23,-31,-70,19),
        (5,34,9,16,0,87,24,-4,-12,-27,-26),(7,33,29,33,0,44,11,4,4,29,-86),
        (10,33,43,27,0,8,13,8,16,66,-98),(13,34,30,5,0,9,22,12,49,58,-56),(17,*REST)]
TRACKS = {"cross": SLASH, "diagonal": DIAGONAL, "lift": LIFT, "duck": DUCK,
          "rise": RISE, "level": SLASH, "fall": FALL}
for name in ("cross","diagonal","lift"):
    TRACKS[name+"_step"] = TRACKS[name]
for n in range(4):
    TRACKS["rush"+str(n)] = SPRINT
# 左手带鞘，右手抽剑，第四帧后汇入第一剑。
for name in list(TRACKS):
    if name.startswith(("cross","rush")) or name in ("duck","level","rise","fall"):
        TRACKS["pull_"+name] = TRACKS[name]

# 反向和疾跑接剑只替换前四帧，之后复用本剑的挥击段。
TRACKS["link"] = [(0,*SPRINT[5][1:]),(2,34,12,8,1,68,62,14,13,-56,-25),*DIAGONAL[1:]]
TRACKS["turn2"] = DIAGONAL
TRACKS["turn3"] = LIFT

def animate(rig, frame, kind, w, i, count, cache):
    rows = TRACKS[kind]
    name = kind.removeprefix("pull_")
    pull = kind.startswith("pull_") and i < 5
    rush = name.startswith("rush")
    air = name in ("rise","level","fall")
    low = name == "duck"
    step = name.endswith("_step")
    h,lean,turn,shift,upper,bend,plane,blade,pitch,free = [
        curve(i, [(r[0],r[k]) for r in rows]) for k in range(1,11)]
    phase = (int(name[-1])*.25 + i*.65/20) % 1 if rush else i/(count-1)
    pulse = sin(pi*phase)**2
    if rush:
        h = curve(phase%.5, [(0,36.35,-17),(.115,35.8),(.21,36.45),(.31,37.85),(.392,38.55),(.5,36.35,-17)])
    if pull:
        turn = mix(-34,turn,ease(i/4))
        # 剑在鞘中时刃尖指向后下，出鞘时直接沿挥击平面打开。
        blade = mix(-181 if rush else 177,blade,ease(i/4))
        pitch = mix(27,pitch,ease(i/4))
        if i >= 2:
            if rush:
                blade = [-75,-66,-52][i-2]
            else:
                blade = min(75,blade)
    if rush and i >= 14:
        blade = mix(155,194,ease((i-14)/4))
    hip = xyz(w*shift,0,h)
    pan = 90*w + turn*.33
    pelvis = rot_z(pan)
    torso = rot_z(84*w + turn) @ rot_x(lean) @ rot_y(3*sin(phase*2*pi))
    spine = hip + rot_z(90*w) @ rot_x(.76*lean) @ xyz(0,0,44-HIPS)
    pose = {"Root":(xyz(0,0,0),rot_z(90*w)), "Pelvis":(hip,pelvis), "Spine":(spine,torso),
            "Head":(spine+torso @ xyz(0,0,NECK-44),rot_z(81*w+turn*.12) @ rot_x(lean*.25)),
            "Bell":(spine+torso @ xyz(-3.25,-4.2,12.9),rot_z(84*w+turn) @ rot_x(-lean*.5))}
    for side,s in SIDES:
        right = s < 0
        alpha = upper if right else free
        elbow = bend if right else 30 + 24*max(0,free/35)
        axis = rot_z(90*w + (plane if right else turn*.32))
        a1 = axis @ rot_x(-alpha) @ rot_y(-s*(13 if right else 21))
        a2 = axis @ rot_x(-alpha-elbow) @ rot_y(-s*7)
        base = spine + torso @ xyz(s*AX,0,ARM-44)
        hinge = base+a1 @ xyz(0,0,ELBOW-ARM)
        palm = hinge+a2 @ xyz(0,0,WRIST-ELBOW)
        wrist = a2
        if right:
            if not air:
                pitch = min(pitch,degrees(asin(clamp((palm.z-4.5)/LENGTH))))
            roll = 77 if rows in (SLASH,SPRINT,DUCK) else -8
            if rows == SLASH:
                roll = mix(77,-8,ease((i-8)/3))
            if pull:
                roll *= ease(i/3)
            wrist = rot_z(90*w+blade) @ rot_x(pitch) @ rot_y(roll)
        pose["Upper."+side]=(base,a1)
        pose["Fore."+side]=(hinge,a2)
        pose["Hand."+side]=(palm,wrist)
        start = hip + pelvis @ xyz(s*LX,0,0)
        if rush:
            foot = stance_phase((phase+(.5 if s>0 else 0))%1,True,True)
        elif air:
            tuck = 1 if name=="rise" else .42 if name=="fall" else .76
            foot = (13+3*pulse if right else -15, ANKLE+(5+6*tuck if right else 11+9*tuck)+pulse*3, -6 if right else 54)
        else:
            # 前脚先落，后脚跟进。向前踏步时用反向位移保持支撑脚着地。
            progress = ease(i/11)
            stride = 9 if step else 0
            transit = clamp(i/5) if right else clamp((i-5)/6)
            extension = 4*sin(pi*min(i,11)/11)**2 if not low else 0
            width = 11 if low else 8
            target = -s*(width+extension) + stride*(ease(transit)-progress)
            foot = (target-start.x*w, ANKLE+(2.9 if step else 1.1)*sin(pi*transit),0)
        thigh,knee,calf,ankle,flex = solve_leg(start,rot_z(w*90),foot)
        pose["Thigh."+side]=(start,thigh)
        pose["Calf."+side]=(knee,calf)
        pose["Foot."+side]=(ankle,rot_z(w*86+s*6) @ rot_x(foot[2]))
        coat = next(obj for flag,obj in PANEL if s==flag)
        local = [pelvis.transposed() @ (v-hip)+xyz(0,0,HIPS) for v in (start,knee,ankle)]
        gust = sin(pi*clamp((i-2)/(count-3)))**2
        points = coat_coords(s,flex,21 if rush else 6+11*gust, 8 if rush else 1+5*gust,
                             .9 if rush else .63, 1.2*gust, phase*2*pi,local)
        for v in points:
            v.z=max(v.z,HIPS-h+1.3)
        key=coat.shape_key_add(name=f"{kind}.{w:+d}.{i:02d}",from_mix=False)
        key.data.foreach_set("co",[v*UNIT for pt in points for v in pt])
        for offset in (-1,0,1):
            key.value=float(offset==0)
            key.keyframe_insert(data_path="value",frame=frame+offset)
    if pull:
        mouth=hip+pelvis @ xyz(6.7,-4.5,1.3)
        for side in ("R","L"):
            pos,rot=pose["Hand."+side]
            old=pos+rot @ xyz(0,0,-2.43)
            target=mouth+pelvis @ xyz(0,-4-4*i,2+i*2) if side=="R" else mouth
            guide_arm(pose,side,target.lerp(old,ease(max(0,i-1)/4)),rot)
    if name.startswith("turn"):
        # 以支撑脚为轴换向，头先于肩转回，剑晚半拍跟进。
        for part,(pos,rot) in pose.items():
            delay = -.38 if part=="Head" else .28 if part=="Hand.R" else 0
            yaw = rot_z(-w*180*(1-ease((i-delay)/4)))
            pose[part] = (yaw @ pos,yaw @ rot)
    key_pose(rig,frame,pose,cache)

def render(work,guard):
    global LENGTH
    LENGTH = 43 if guard else 37
    label = "guard" if guard else "old"
    folder = work/label
    folder.mkdir(parents=True,exist_ok=True)
    dest = Path(__file__).resolve().parents[2]/"game/blade_trial"/label
    motion.animate=animate
    motion.CLIPS={n:(5 if n.startswith(("pull_","turn","link")) else rows[-1][0]+1,60,0)
                  for n,rows in TRACKS.items()}
    bake.BLEND=folder/"动作.blend"
    scene=bake.new_project()
    if guard:
        shutil.copy(sword.HERE.parent/"sentinel/旧卫长剑.blend",folder/"旅人旧剑.blend")
        sword.HERE=folder
    rig=sword.mount(scene)
    size=168
    origin=(84,131)
    scene.camera.data.ortho_scale=size*UNIT
    scene.camera.location.z=(origin[1]-size/2)*UNIT
    db=json.loads(bpy.data.texts["clips.json"].as_string())
    blade=scene.objects["双刃"]
    samples={}
    for key,clip in db.items():
        for i in range(clip["count"]):
            scene.frame_set(clip["start"]+i)
            if i in (0,2):
                blade.hide_render=key.startswith("pull_") and i<2
                blade.keyframe_insert(data_path="hide_render",frame=clip["start"]+i)
            def point(x,z=0):
                return blade.matrix_world @ (xyz(x,0,z)*UNIT)/UNIT
            hand=point(0)
            tip=point(LENGTH)
            assert abs((tip-hand).length-LENGTH)<.001
            bone=rig.pose.bones["Hand.R"]
            assert (hand-bone.head.lerp(bone.tail,.6)/UNIT).length<.01
            edge=3.2 if guard else 1.5
            samples.setdefault(key,[]).append([round(c,4) for p in (hand,tip,point(9,edge),point(9,-edge)) for c in (p.x,-p.z,p.y)])
    (folder/"sockets.json").write_text(json.dumps(samples,separators=(",",":")))
    bpy.ops.wm.save_as_mainfile(filepath=str(bake.BLEND),compress=True)
    if "--check" in sys.argv:
        return
    pixel.enlarge(size,origin,26)
    bake.bake(scene,folder,None)
    pixel.process(folder,dest)
    sword.export_depth(folder,dest)
    shutil.copy(folder/"sockets.json",dest/"sockets.json")

if __name__=="__main__":
    render(Path(sys.argv[1]).resolve(),"--guard" in sys.argv)
