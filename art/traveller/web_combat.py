"""在独立临时场景中编排并烘焙暮色长桥 V2 的双向动作。"""
# /// script
# requires-python = "==3.11.*"
# dependencies = ["bpy==4.5.18", "numpy==1.26.4", "OpenEXR>=3.3", "pillow>=10"]
# ///
import json
from math import asin, degrees, sin, pi
from pathlib import Path
import tempfile

import bpy
import bake
import motion
import pixel
import sword
from model import (UNIT, HIPS, NECK, ARM, ELBOW, WRIST, AX, LX, ANKLE, SIDES,
                   PANEL, xyz, rot_x, rot_y, rot_z, coat_coords)
from motion import curve, ease, solve_leg, key_pose, stance_phase

movement = motion.animate
TRAVEL = {'w_run': (20,39,92), 'w_leap': (16,20,0), 'w_jump': (16,20,0),
          'w_land': (6,30,0), 'w_crouch': (5,30,0), 'w_retreat': (11,30,0),
          'w_wound': (9,34,0), 'w_down': (24,30,0)}

# 各列为帧、髋高、前倾、肩转、髋位移、主臂角、屈肘、侧摆、腕角、平衡臂、
# 前后脚水平位置与离地高度。左右朝向分别烘焙，脚的目标位置用逆向运动学求解。
STAND = (35, 8, -22, -1, 9, 54, 9, 41, 18, 12, -11, 0, 0)
BRACED = (29, 27, 32, 5, 66, 18, 1, 9, -68, 20, -14, 0, 4)
HANG = (34, -16, 24, 0, 139, 16, -8, -63, 73, 6, -21, 15, 6)
BEND = (24, 43, -32, 3, -43, 62, -27, 37, 45, 15, -15, 0, 4)
READY = (37, 4, -14, 0, 4, 32, -7, 35, -12, 8, -8, 0, 0)

# 剑招多两列，分别控制剑刃横摆、翻腕。握点由肩肘决定，剑尖可以落后于手。
GUARD = (37.6,3,-14,0,4,32,-7,35,-12,8,-8,0,0,0,0)
ACROSS = (30,24,45,5,60,45,-52,-23,-69,18,-8,0,3,-74,12)
HIGH = (34,-9,-9,0,110,54,-28,-97,26,18,-8,0,0,-32,-5)
LOW = (24,45,13,7,30,16,18,32,-95,18,-8,0,4,32,-9)
TOP = (36,-12,42,4,124,40,-16,-107,-53,15,-6,0,4,-26,-14)
AIR = (34,13,-8,0,24,45,0,10,-19,12,-14,12,17,-5,0)
CROUCH = (19,32,-7,0,-11,44,-8,11,20,12,-13,0,0,-4,0)
RUN = (36,35,0,0,-61,18,-5,24,-28,8,-8,0,0,-166,10)

# 前脚落地后肩才越过髋。横斩先在镜头纵深中缩短，扫到正前再翻腕拦住。
CROSS = [(0,*GUARD),
    (2,32,9,-45,-3,-9,69,43,9,35,12,-8,4,0,78,51),
    (3,30,13,-50,-3,5,69,59,3,44,16,-8,2,0,88,73),
    (4,29,20,-15,0,42,40,35,-2,-12,18,-8,0,0,65,82),
    (6,28,33,39,7,71,10,-2,-1,-87,18,-8,0,3,2,83),
    (8,29,29,56,7,67,23,-40,-12,-91,18,-8,0,4,-61,56),
    (10,*ACROSS),(12,*ACROSS),
    (16,33,11,12,1,25,56,-39,4,-35,14,-8,3,0,-42,4),(21,*GUARD)]
# 肘先引至眉前，腕部滞后。前脚钉住，重心和剑锋同时落下，停在低位。
DIAGONAL = [(0,*ACROSS),
    (2,33,4,18,2,90,66,-44,-56,-18,18,-8,0,1,-57,-4),
    (4,*HIGH),
    (5,33,2,10,3,110,36,-17,-86,-6,18,-8,0,0,-21,-6),
    (6,30,19,31,6,97,13,-4,-46,-49,18,-8,0,2,-6,-8),
    (7,26,36,42,9,68,7,1,1,-89,18,-8,0,4,3,-11),
    (9,23,49,24,9,26,13,12,36,-108,18,-8,0,5,22,-10),
    (11,*LOW),(13,*LOW),
    (17,28,33,-14,3,10,29,26,21,-58,18,-8,0,0,41,-6),
    (21,34,11,-24,0,-5,42,20,23,-7,12,-8,3,0,30,-3),(25,*GUARD)]
# 从低位蓄力，先蹬腿再开胸，剑尖从膝前掠过，抬到头顶才制动。
LIFT = [(0,*LOW),
    (3,24,35,-45,-2,-22,35,43,20,16,17,-8,1,0,84,-18),
    (4,25,31,-34,0,-4,22,31,28,-32,15,-8,0,0,60,-16),
    (6,29,26,28,7,44,9,4,26,-94,15,-8,0,3,12,-12),
    (7,33,15,43,8,80,9,-4,-4,-103,15,-8,0,6,0,-12),
    (8,35,0,50,7,109,16,-8,-48,-91,15,-7,0,6,-12,-14),
    (10,36,-15,48,4,130,32,-14,-112,-61,15,-6,0,5,-24,-14),
    (12,*TOP),(14,*TOP),
    (18,34,1,16,1,86,55,-33,-54,-24,13,-8,1,1,-44,-6),
    (22,35,9,-6,0,13,52,-14,17,-8,9,-8,2,0,-23,0),(25,*GUARD)]
OPEN = [(0,*GUARD),(2,28,21,-34,-3,-14,34,28,22,-17,12,-8,3,0,54,-6),*LIFT[1:]]
RUSH = [(0,*RUN),
    (2,34,39,-32,-2,-38,32,-45,18,18,8,-8,0,0,-123,41),
    (4,32,41,-8,1,13,26,-37,7,-11,8,-8,0,0,-80,72),
    (6,31,39,37,5,69,9,0,1,-84,8,-8,0,0,-4,81),
    (8,31,32,54,6,67,22,36,-14,-90,8,-8,0,0,51,55),
    (11,32,28,33,4,55,45,48,-25,-58,8,-8,0,0,78,7),
    (15,35,36,-18,1,-4,34,41,8,8,8,-8,0,0,130,12),
    (19,*RUN[:-2],194,10)]

TRACKS = {
    's_cross': CROSS, 's_diagonal': DIAGONAL, 's_lift': LIFT, 's_open': OPEN,
    's_rush0': RUSH,
    's_duck': [(0,*CROUCH),
        (3,17,36,-44,-4,-20,71,38,6,43,14,-13,1,0,85,62),
        (4,16,42,-11,0,16,36,24,9,-13,16,-13,0,0,56,80),
        (6,16,53,35,5,48,15,1,11,-84,16,-13,0,3,2,81),
        (9,16,49,48,4,34,35,-42,5,-81,16,-13,0,3,-70,44),
        (12,17,40,21,2,14,55,-36,3,-36,15,-13,0,1,-61,21),(18,*CROUCH)],
    's_chase': [(0,*TOP),
        (3,35,-5,9,0,107,57,-42,-78,-33,13,-11,6,4,-52,-9),
        (5,34,17,33,3,92,12,-12,-24,-77,17,-18,14,8,-12,-5),
        (7,33,29,44,5,67,9,3,7,-96,18,-21,17,10,4,-5),
        (10,33,32,30,4,42,20,19,25,-82,16,-21,16,11,29,-6),
        (13,34,19,0,2,20,48,28,16,-46,13,-18,14,13,35,0),(18,*AIR)],
    's_rise': [(0,*AIR),
        (3,32,21,-42,-3,-26,26,37,29,24,17,-12,14,9,80,-7),
        (5,32,29,18,2,37,16,4,29,-73,18,-17,17,11,16,-8),
        (7,35,6,43,5,94,11,-7,-23,-88,14,-22,17,11,-9,-10),
        (10,35,-10,40,2,119,29,-24,-94,-58,10,-21,11,11,-28,-13),
        (13,34,5,7,0,62,51,-31,-30,-31,12,-17,11,14,-42,-8),(18,*AIR)],
    's_level': [(0,*AIR), *CROSS[1:8],(16,*AIR)],
    's_fall': [(0,*AIR),
        (3,35,-11,-17,-2,98,62,-26,-84,32,16,-13,16,17,-40,-3),
        (5,33,15,21,2,92,13,-9,-46,-39,18,-16,16,12,-16,-6),
        (7,32,42,38,4,43,11,4,27,-97,15,-24,13,7,6,-6),
        (10,32,51,29,3,6,13,11,63,-102,14,-23,11,8,17,-8),
        (13,32,35,8,1,7,33,15,45,-55,12,-17,9,12,26,-6),(18,*AIR)],
    's_change': [(0,28,23,46,4,56,31,-32,12,-63,20,-12,0,5),
        (3,32,13,13,0,32,44,-13,11,-33,16,-14,1,1),(7,*READY)],
    's_crouch': [(0,*READY),
        (2,27,17,-19,0,0,40,4,24,5,11,-12,0,0),
        (4,19,32,-7,0,-11,44,-8,11,20,12,-13,0,0)],
    # 抽鞭先沉到后脚，大臂画过头顶，肘先停，手腕最后弹开。
    'w_idle': [(0,*STAND),(10,36,6,-17,0,14,50,7,36,21,12,-11,0,0),(23,*STAND)],
    'w_cast': [(0,*STAND),
        (2,32,2,-42,-4,21,89,27,-5,41,11,-11,3,0),
        (5,31,-10,-46,-5,120,69,11,-103,55,13,-11,6,0),
        (7,32,7,-4,1,123,24,-4,-76,-7,18,-11,2,1),
        (9,29,26,34,6,75,7,-5,-3,-75,20,-12,0,4),
        (12,27,33,42,7,47,16,-12,29,-83,20,-14,0,5),
        (15,*BRACED),(19,32,17,9,1,34,42,9,17,-19,17,-13,2,1),(26,*STAND)],
    # 束住敌人后的反向蹬地、收肘、拧腰、扫出。
    'w_reel': [(0,*BRACED),
        (4,28,11,4,-2,26,89,21,13,48,17,-14,2,0),
        (8,31,-18,-53,-7,-52,72,24,-57,78,14,-14,4,0),
        (10,29,-8,-66,-4,-27,67,54,-76,58,18,-14,2,0),
        (13,26,22,19,5,54,24,3,9,-39,20,-13,0,1),
        (16,26,29,66,6,58,22,-66,-7,-81,20,-13,0,6),
        (19,29,16,53,2,69,42,-61,-19,-50,18,-11,0,4),
        (25,34,9,1,-1,16,40,-19,17,-10,13,-11,1,0),(29,*STAND)],
    'w_air': [(0,35,23,-15,0,11,42,8,26,-41,11,-14,9,11),
        (4,33,-9,-47,-3,103,78,20,-82,54,17,-11,13,17),
        (6,34,9,4,1,98,28,1,-9,4,18,-18,12,11),
        (9,34,32,36,3,54,13,-7,23,-77,13,-23,15,7),
        (13,33,21,41,1,34,22,-20,33,-66,15,-23,14,9),
        (18,34,5,0,-2,17,54,25,13,-19,17,-14,12,14),
        (22,35,16,-13,0,9,39,11,30,-14,12,-13,8,9)],
    'w_low': [(0,20,29,-18,0,0,50,12,15,20,12,-13,0,0),
        (4,18,21,-57,-7,-27,82,46,-51,54,13,-15,0,0),
        (7,17,48,11,3,47,20,15,12,-15,17,-15,0,2),
        (9,16,50,39,6,54,15,-9,13,-74,17,-16,0,3),
        (14,18,39,49,4,34,31,-38,17,-58,16,-15,0,1),
        (21,20,29,-18,0,0,50,12,15,20,12,-13,0,0)],
    # 空中收腿瞄准，直劈着地，支撑膝继续屈曲吸收冲击。
    's_plunge': [(0,*AIR),
        (3,35,-12,-19,-2,109,58,-19,-101,41,16,-15,17,13,-34,-6),
        (4,34,5,4,1,106,36,-10,-80,4,16,-17,16,13,-20,-6),
        (6,31,39,44,4,57,9,3,14,-97,15,-19,13,10,6,-8),
        (9,32,52,37,2,7,14,-5,72,-105,15,-20,8,8,-8,-8),
        (11,31,48,34,2,4,12,-7,74,-92,15,-20,6,8,-9,-8),
        (13,26,47,34,4,25,11,-4,38,-92,18,-17,2,5,-5,-8),
        (15,19,52,42,5,38,13,5,23,-104,20,-15,0,4,6,-8),
        (18,20,48,33,5,33,18,6,23,-97,20,-15,0,4,8,-8),
        (23,29,25,5,2,26,31,8,12,-45,16,-14,1,0,12,-5),(29,*GUARD)],
    's_pierce': [(0,30,20,-38,-4,-10,80,13,7,58,11,-14,0,0),
        (2,28,22,-51,-3,-21,87,11,-3,62,15,-15,5,0),
        (5,28,35,38,6,77,9,0,1,-75,24,-13,1,4),
        (7,24,37,46,9,83,4,1,1,-88,25,-15,0,7),
        (10,26,34,35,7,76,12,-7,3,-78,25,-14,0,5),
        (15,32,14,-10,-1,22,68,9,-8,12,15,-13,3,0),(21,*READY)],
    # 化蝠的收身和重聚。蝠群的轨迹由实机决定。
    'mist': [(0,*READY),(3,*BEND),
        (5,26,54,-41,6,-71,39,-26,30,22,15,-18,0,8),
        (8,32,49,-13,3,-77,21,-12,30,-54,14,-23,14,7),
        (11,31,47,19,1,-49,21,-6,25,-66,19,-25,10,5),
        (14,24,33,35,4,21,18,8,18,-74,19,-19,0,4),
        (17,29,22,-8,0,14,32,7,4,-27,16,-14,0,1),(21,*READY)],
    # 地面掷丝与拔河分别发力，强敌将旅人带离地面。
    'thread': [(0,*READY),(2,32,4,-49,-5,3,94,24,-28,51,12,-10,3,0),
        (5,29,27,27,6,78,4,1,-13,-66,19,-13,0,2),
        (8,29,32,41,7,73,9,-9,-9,-76,20,-14,0,5),
        (11,29,23,24,4,64,24,0,2,23,19,-14,0,4),
        (16,28,-13,-29,-6,-13,95,19,4,59,16,-14,0,0),
        (19,30,-9,-33,-5,-18,87,12,8,45,14,-14,0,0),
        (24,*READY)],
    'grip': [(0,31,28,15,4,85,9,-9,0,-53,16,-16,6,6),
        (5,34,44,21,6,101,10,0,-8,-71,9,-22,17,6),
        (10,32,37,22,2,91,23,-8,-4,16,12,-19,16,9),
        (14,29,21,31,1,46,68,-4,12,33,18,-16,8,11),
        (18,31,12,19,0,27,49,3,23,6,17,-15,5,7)],
    'swing': [(0,32,9,11,2,104,25,-10,-28,-28,15,-11,6,11),
        (4,34,3,24,3,126,16,-6,-45,40,4,-18,12,13),(9,*HANG),
        (14,34,-22,31,-2,154,10,-7,-71,101,8,-23,13,9),
        (19,33,-31,27,-3,159,15,-18,-80,112,19,-11,10,14),
        (24,34,-18,12,-1,140,38,-12,-55,72,23,4,9,18),
        (29,35,5,-12,0,80,34,4,-9,-28,14,-12,11,15)]
}


# 慢按时从站姿重新提剑。反向接招在挥出前完成转体，随后复用同一段挥击。
TRACKS['s_raise'] = [(0,*GUARD),(2,33,0,-22,-2,45,76,-33,-22,13,14,-8,3,0,-52,-4),
                     *DIAGONAL[2:4]]
TRACKS['s_turn2'] = DIAGONAL[:4]
TRACKS['s_turn3'] = LIFT[:3]
for move in ('cross','diagonal','lift'):
    TRACKS['s_'+move+'_step'] = TRACKS['s_'+move]


def pose_frame(rig, frame, name, side, i, count, cache):
    if name in TRAVEL:
        # 行进、闪避和受击时只随人物烘焙缠柄，铰接刃沿同一个手部挂点持续模拟。
        movement(rig,frame,'armed_'+name[2:],side,i,count,cache)
        return
    data = TRACKS[name]
    t = i / (count - 1)
    angles = [curve(i, [(r[0], r[k]) for r in data]) for k in range(1, len(data[0]))]
    h, lean, turn, shift, arm, bend, plane, pitch, balance, fx, bx, up, back = angles[:13]
    blade, roll = angles[13:] if len(angles)>13 else (plane*.48,0)
    rush = name == 's_rush0'
    if name == 's_level':
        fx,bx,up,back = 12+6*sin(pi*t),-14-8*sin(pi*t),12+6*sin(pi*t),17-8*sin(pi*t)
    if name.endswith('_step'):
        # 游戏向前移动时，支撑脚相对于髋部反向移动。前脚第 4 帧踩实，后脚随后跟进。
        cycle = 11 if data is CROSS else 13
        travel = 298*.53/60/1.15
        step = i%cycle
        fx = 8+travel*(cycle*ease(step/5)-step)
        bx = -8+travel*(cycle*ease((step-4)/(cycle-4))-step)
        up = 5*sin(pi*min(step,5)/5)
        back = 6*sin(pi*max(step-4,0)/(cycle-4))
    if rush:
        phase = i*298/(60*92*1.15)
        h += 1.35*sin(phase*4*pi)
    # 脚尖和髋部先决定重心；上身转动落后于下盘，头部始终看向出手方向。
    hip = xyz(shift * side, 0, h)
    pelvis = rot_z(90 * side + turn * .38)
    body = rot_z(84 * side + turn) @ rot_x(lean) @ rot_y(sin(t * 2*pi)*3)
    spine = hip + rot_z(90*side) @ rot_x(lean*.77) @ xyz(0,0,44-HIPS)
    pose = {
        'Root': (xyz(0,0,0),rot_z(90*side)), 'Pelvis': (hip,pelvis), 'Spine': (spine,body),
        'Head': (spine+body @ xyz(0,0,NECK-44),rot_z(82*side+turn*.13) @ rot_x(lean*.26)),
        'Bell': (spine+body @ xyz(-3.25,-4.2,12.9),body @ rot_x(-lean*.53))
    }
    for suffix, s in SIDES:
        main = s < 0
        a = arm if main else balance
        elbow = bend if main else 29 + 26*max(0,min(1,a/64))
        base = spine + body @ xyz(s*AX,0,ARM-44)
        axis = rot_z(90*side+(plane if main else .32*turn))
        upper = axis @ rot_x(-a) @ rot_y(-s*(12 if main else 18))
        fore = axis @ rot_x(-a-elbow) @ rot_y(-s*7)
        hinge = base+upper @ xyz(0,0,ELBOW-ARM)
        hand = hinge+fore @ xyz(0,0,WRIST-ELBOW)
        if main and name.startswith('s_') and name not in ('s_rise','s_fall','s_level','s_chase') and (
                name!='s_plunge' or i>=13):
            pitch = min(pitch,degrees(asin(max(-1,min(1,(hand.z-4.5)/37)))))
        wrist = rot_z(90*side+blade) @ rot_x(pitch) @ rot_y(roll) if main else fore
        pose['Upper.'+suffix] = base,upper
        pose['Fore.'+suffix] = hinge,fore
        pose['Hand.'+suffix] = hand,wrist
        start = hip + pelvis @ xyz(s*LX,0,0)
        lift = up if main else back
        toe = lift*(.75 if main else 3)
        target = ((fx if main else bx) - start.x*side,ANKLE+lift,toe)
        if rush:
            target = stance_phase((phase+(0 if main else .5))%1,True,True)
            toe = target[2]
        thigh, knee, calf, ankle, flex = solve_leg(start,rot_z(side*90),target)
        pose['Thigh.'+suffix] = start,thigh
        pose['Calf.'+suffix] = knee,calf
        pose['Foot.'+suffix] = ankle,rot_z(side*86+s*6) @ rot_x(toe)
        coat = next(obj for flag,obj in PANEL if s==flag)
        leg = [pelvis.transposed()@(v-hip)+xyz(0,0,HIPS) for v in (start,knee,ankle)]
        wind = 1 if rush or name in ('mist','grip','swing') else sin(t*pi)**2
        points = coat_coords(s,flex,6+16*wind,1+7*wind,.74,1.2*wind,2*pi*t,leg)
        for v in points:
            v.z = max(v.z,HIPS-h+1.1)
        key = coat.shape_key_add(name=f'{name}.{side:+d}.{i}',from_mix=False)
        key.data.foreach_set('co',[z*UNIT for pt in points for z in pt])
        for k in (-1,0,1):
            key.value = int(k==0)
            key.keyframe_insert(data_path='value',frame=frame+k)
    if name.startswith('s_turn'):
        for part,(pos,rot) in pose.items():
            lead = .55 if part=='Head' else -.4 if part=='Hand.R' else 0
            yaw = rot_z(-180*side*(1-ease((i+lead)/4)))
            pose[part] = yaw @ pos, yaw @ rot
    key_pose(rig,frame,pose,cache)


def main(folder):
    dest = Path(__file__).resolve().parents[2]/'bridge_web'/'action'
    motion.CLIPS = {k:(track[-1][0]+1,60,0) for k,track in TRACKS.items()}
    motion.CLIPS.update(TRAVEL)
    motion.SWORD_RUN = True
    motion.animate = pose_frame
    bake.BLEND = folder / '临时动作.blend'
    scene = bake.new_project()
    sword.mount(scene)
    blade = scene.objects['双刃']
    scene.camera.data.ortho_scale = 184*UNIT
    scene.camera.location.z = (124-92)*UNIT
    db = json.loads(bpy.data.texts['clips.json'].as_string())
    sockets = {}
    for name,clip in db.items():
        for part in list(sword.SWORD) + list(sword.SCABBARD):
            obj = scene.objects[part]
            obj.hide_render = not (name.startswith('s_') or
                name.startswith('w_') and part in ('旧皮缠柄','护手','配重'))
            obj.keyframe_insert(data_path='hide_render',frame=clip['start'])
        sockets[name] = []
        for i in range(clip['count']):
            scene.frame_set(clip['start']+i)
            def pt(d):
                return blade.matrix_world @ (xyz(d,0,0)*UNIT)/UNIT
            row = []
            for coord in (pt(0), pt(37 if name.startswith('s_') else 5)):
                row += [round(v,3) for v in (coord.x,-coord.z,coord.y)]
            sockets[name].append(row)
    pixel.enlarge(184,(92,124),20)
    bake.bake(scene,folder,None)
    pixel.process(folder,folder/'atlas')
    dest.mkdir(exist_ok=True)
    # 游戏只需要颜色、手部挂点和动作索引，不复制临时三维文件。
    for name in ('traveller.png','clips.json'):
        (dest/name).write_bytes((folder/'atlas'/name).read_bytes())
    (dest/'sockets.json').write_text(json.dumps(sockets,separators=(',',':')))
    print('动作数',len(db),'帧数',scene.frame_end)


if __name__ == '__main__':
    with tempfile.TemporaryDirectory(prefix='bridge-poses-') as path:
        main(Path(path))
