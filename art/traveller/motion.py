"""在 Blender 中建立可编辑的逐骨关键帧。站立、步态、跳跃和转向共用同一套骨骼。"""

from math import asin, degrees, pi, sin, cos, radians, acos, atan2
from mathutils import Matrix
from sword_pose import KEYS, sample, heading, plane, tip_height, carry, sword_drive
import bpy
from model import BONES, PANEL, SIDES, UNIT, HIPS, KNEE, ANKLE, ARM, AX, LX, NECK, ELBOW, WRIST
from model import xyz, rot_x, rot_y, rot_z, coat_coords

SWORD_RUN = False

# 表中为帧数、动画帧率及一个循环对应的世界位移（像素）。
CLIPS = {
    "idle": (30, 12, 0),
    "walk": (24, 24, 53),
    "run": (20, 30, 92),
    "turn": (6, 30, 0),
    "pivot": (8, 30, 0),
    "reverse": (9, 30, 0),
    "launch": (9, 30, 0),
    "stop": (6, 30, 0),
    "brake": (11, 30, 0),
    "takeoff": (3, 60, 0),
    "spring": (3, 60, 0),
    "touchdown": (5, 30, 0),
    "jump": (16, 20, 0),
    "leap": (16, 20, 0),
    "land": (6, 30, 0),
    "heavy": (12, 30, 0),
}


def clamp(v, a=0, b=1):
    return min(b, max(v, a))


def ease(v):
    t = clamp(v)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return a + (b - a) * t


def curve(phase, keys):
    # 三次 Hermite 插值。相邻段端点连续，并限制最高点的过冲。
    if phase <= keys[0][0]:
        return keys[0][1]
    if phase >= keys[-1][0]:
        return keys[-1][1]

    def slope(a, b):
        return (keys[b][1] - keys[a][1]) / (keys[b][0] - keys[a][0])

    def speed(i):
        if len(keys[i]) >= 3:
            return keys[i][2]
        if i in [0, len(keys) - 1]:
            return 0
        if slope(i - 1, i) * slope(i, i + 1) <= 0:
            return 0
        return slope(i - 1, i + 1)

    for i in range(1, len(keys)):
        if keys[i][0] >= phase:
            width = keys[i][0] - keys[i - 1][0]
            t = (phase - keys[i - 1][0]) / width
            return mix(keys[i - 1][1], keys[i][1], ease(t)) + t * (1 - t) * width * (
                (1 - t) * speed(i - 1) - t * speed(i)
            )


def stance_phase(p, fast, trial=False):
    step = 92.0 if fast else 53.0
    push = 0.34 if fast else 0.59
    lead = 11.8 if fast else 14.7
    toe = 61.0 if fast else 39.0
    heel = -4.0 if fast else -13.0
    if p <= push:
        f = lead - step * p
        roll = toe * ease((p / push - 0.62) / 0.38) + heel * (1 - ease(p / (0.086 if fast else 0.129)))
        rad = radians(roll)
        pivot = 5.42 if roll > 0 else -1.07
        return (
            f + pivot * (1 - cos(rad)) + ANKLE * sin(rad),
            max(ANKLE, ANKLE * cos(rad) + pivot * sin(rad)),
            roll,
        )
    f, z, a = stance_phase(push, fast)
    last = stance_phase(0, fast)
    if trial:
        # 离地后向后延伸，再贴近地面向前摆，避免脚跟上踢和落地前抬膝。
        forward = curve(p, [(push, f, -67), (.456, -23.6), (.575, -17.8),
                            (.714, -2.4), (.84, 13.8), (.91, 17.1), (1, last[0], -92)])
        height = curve(p, [(push, z, 29), (.455, 13.2), (.565, 18.3),
                           (.71, 14.3), (.84, 10.8), (.955, 5.35), (1, last[1], -21)])
        rotation = curve(p, [(push, a), (.492, 66), (.66, 34), (.82, 4), (.95, -9), (1, last[2])])
    elif fast:
        forward = curve(
            p,
            [
                (push, f, -67),
                (0.455, -24.6),
                (0.58, -18.7),
                (0.71, -1.7),
                (0.82, 13.4),
                (0.91, 18.5),
                (1, last[0], -92),
            ],
        )
        height = curve(
            p,
            [
                (push, z, 29),
                (0.45, 13.4),
                (0.574, 28.2),
                (0.69, 22.4),
                (0.84, 15.6),
                (0.955, 5.06),
                (1, last[1], -21),
            ],
        )
        rotation = curve(p, [(push, a), (0.5, 78), (0.669, 49), (0.826, 4), (0.95, -16), (1, last[2])])
    else:
        forward = curve(
            p,
            [(push, f, -37), (0.637, -12.32), (0.766, -4), (0.875, 9.48), (0.95, 15.24), (1, last[0], -53)],
        )
        height = curve(p, [(push, z, 9), (0.67, 8.8), (0.782, 6.83), (0.928, 5.69), (1, last[1], -13)])
        rotation = curve(p, [(push, a), (0.685, 43), (0.791, 17), (0.93, -18), (1, last[2])])
    return forward, height, rotation


def key_pose(rig, frame, pose, cache):
    # 将世界空间姿势转换成相对父骨的局部位移和四元数。左右独立写入。
    bones = rig.data.bones
    world = {}
    for name, (p, _, parent) in BONES.items():
        pose_bone = rig.pose.bones[name]
        rest = bones[name].matrix_local
        if name in pose:
            loc, orientation = pose[name]
            transform = (
                Matrix.Translation(loc * UNIT) @ orientation.to_4x4() @ Matrix.Translation(-p * UNIT)
            )
        else:
            transform = world[parent]
        world[name] = transform
        delta = (
            rest.inverted()
            @ (world[parent].inverted() if parent else Matrix.Identity(4))
            @ transform
            @ rest
        )
        translation, quat, scale = delta.decompose()
        if name in cache and cache[name].dot(quat) < 0:
            quat.negate()
        cache[name] = quat
        pose_bone.rotation_quaternion = quat
        pose_bone.location = translation
        pose_bone.scale = scale
        for prop in ("rotation_quaternion", "location", "scale"):
            pose_bone.keyframe_insert(data_path=prop, frame=frame, group=name)


def solve_leg(pos, orient, target):
    # 前屈的双段腿，脚在着地期的相对位移正好抵消角色的世界位移。
    y = target[0]
    h = pos.z - target[1]
    a = HIPS - KNEE
    b = KNEE - ANKLE
    d = clamp((h * h + y * y) ** 0.5, abs(a - b) + 0.015, a + b - 0.015)
    direction = atan2(y, h)
    u = direction + acos(clamp((a * a + d * d - b * b) / (2 * a * d), -1, 1))
    l = direction - acos(clamp((b * b + d * d - a * a) / (2 * b * d), -1, 1))
    upper = orient @ rot_x(-u * 180 / pi)
    lower = orient @ rot_x(-l * 180 / pi)
    knee = pos + upper @ xyz(0, 0, -a)
    ankle = knee + lower @ xyz(0, 0, -b)
    return upper, knee, lower, ankle, sin(u) * a


def guide_arm(pose, suffix, desired, wrist):
    # 用两段定长骨骼追踪握点。肘向沿原姿势，超出臂展时约束手腕。
    name = "Upper." + suffix
    base, first = pose[name]
    second = pose["Fore." + suffix][1]
    target = desired - wrist @ xyz(0, 0, -2.43)
    direction = (target - base).normalized()
    a, b = ARM - ELBOW, ELBOW - WRIST
    distance = clamp((target - base).length, abs(a - b) + .01, a + b - .01)
    axis = first @ xyz(0, 0, -1)
    elbow = (axis - direction * axis.dot(direction)).normalized()
    x = (a * a - b * b + distance * distance) / (2 * distance)
    hinge = base + direction * x + elbow * (a * a - x * x) ** .5
    end = base + direction * distance
    def aim(rot, d):
        return (rot @ xyz(0, 0, -1)).rotation_difference(d.normalized()).to_matrix() @ rot
    pose[name] = (base, aim(first, hinge - base))
    pose["Fore." + suffix] = (hinge, aim(second, end - hinge))
    pose["Hand." + suffix] = (end, wrist)
    return end + wrist @ xyz(0, 0, -2.43)


def animate(rig, frame, kind, facing, idx, count, cache):
    trial = SWORD_RUN and kind.removeprefix("armed_") in ("run", "launch")
    resting = kind == "rest_crouch"
    if resting:
        kind = "crouch"
    coast = kind == "armed_coast"
    if coast:
        kind = "armed_walk"
    armed = kind.startswith("armed_")
    kind = kind.removeprefix("armed_")
    w = facing
    t = idx / (count - 1)
    idle = kind == "idle"
    walk = kind in ("walk", "pivot")
    run = kind in ("run", "launch", "reverse", "touchdown")
    turning = kind in ("turn", "pivot", "reverse")
    stopping = kind in ("stop", "brake")
    p = idx / count
    if coast:
        p = .36 + t * .27 + (.5 if w < 0 else 0.)
    # 过渡末段进入步态循环，按加速距离确定支撑脚。
    if kind == "launch":
        p = (0.38 if w > 0 else 0.88) + (0.585 if trial else 0.45) * (t * t if t < 0.5 else t - 0.25)
    if turning:
        p = (0.39 if w > 0 else 0.89) + 0.25 * ease((t - 0.32) / 0.68)
    if kind == "touchdown":
        # 远脚先触地，五帧覆盖奔跑支撑期，随后从同一只脚接续。
        p = (0.5 if w > 0 else 0) + 0.05 * idx
    a = 2 * pi * p
    br = sin(a)
    # 站立时视线朝前，肩膀和胸口向镜头打开约十七度。
    yaw = w * 73.0
    pan = w * 83.2
    look = w * 75.8
    lean = 2.35
    dip = 0.0
    roll = 0.0
    hip_z = 38.03
    airflow, lift, flutter = 5.2, 0.2, 0.0
    twist = 0
    stride = 0
    if idle:
        hip_z += 0.06 * br
        lean += 0.68 * cos(a)
        yaw += 2.4 * br
        twist = 1.7 * sin(a - .55)
        dip = 1.45 + 1.1 * br
        roll = 1.8 + 0.95 * sin(a - 0.75)
        airflow += 1.41 * sin(a - 0.29)
        flutter = 0.66 * cos(a - 0.54)
    if walk or run:
        yaw = w * (84.3 if run else 79.0)
        pan = w * (86.4 if run else 83.7)
        look = w * (81.9 if run else 79.2)
        twist = cos(a - 0.31) * (19.0 if run else 14.0)
        lean = (39.5 if run else 5.3) + sin(2 * a - 0.16) * (3.4 if run else 1.65)
        roll = sin(a - 0.72) * (2.9 if run else 2.5)
        if walk:
            hip_z = 36.55 - 1.24 * cos(2 * a - 0.55)
            airflow = 8.87 + 1.25 * sin(a * 2 - 0.7)
            lift = 1.87
            flutter = 0.87 * sin(a * 2 + 0.33)
            dip = 2.84 + 1.55 * cos(2 * a)
            stride = 0.35
        else:
            hip_z = 32.35 - 2.25 * cos(2 * a - 1.23)
            airflow = 21.5 + 2.45 * cos(2 * a - 0.3)
            lift = 8.1 + 2.4 * sin(2 * a - 1.16)
            flutter = 1.39 * cos(a * 2 + 0.49)
            dip = 7.2 + 1.7 * sin(2 * a - 0.15)
            stride = 1.0
    if trial:
        # 落脚时轻屈，承重后伸髋蹬离，腾空时重心到达高点。
        hip_z = curve(p % .5, [(0, 36.35, -17), (.115, 35.8), (.21, 36.45),
                              (.31, 37.85), (.392, 38.55), (.5, 36.35, -17)])
        # 保留第二版髋部旋转，肩部和手臂沿用联调版的交替摆动。
        lean = 35 + 2.2 * sin(2*a - .16)
        hip_twist = 8 * cos(a - .31) + (7 if armed else -12)
        dip = 4 + 1.3 * sin(2*a)
        airflow += 3
        lift += 1.3
    if kind == "launch":
        drive = curve(t, [(0, .08), (.23, .94), (.52, .38), (1, 0)])
        join = ease(t * 2.55)
        lean = mix(7, lean, join) + 21 * drive
        hip_z = mix(37, hip_z, join) - (2.3 if trial else 5.8) * drive
        airflow *= 0.34 + 0.66 * ease(t * 1.6)
        lift *= ease(t * 1.4)
    if kind == "touchdown":
        join = ease(t)
        hip_z = [35.3, 31.5, 28.7, 29.8, hip_z][idx]
        lean = [18, 28, 39, 43, lean][idx]
        dip = [10, 12, 14, 9, dip][idx]
        twist = mix(-8 * w, twist, join)
        lift += 4 * (1 - join)
    if turning:
        r = min(1, (idx + 1) / (count + 1) * (1.55 if run else 1.32 if walk else 1))
        join = ease((t - 0.33) / 0.67)
        load = sin(pi * r)
        yaw = mix(w * (2 * ease(r + 0.035) - 1) * 74, yaw, join)
        pan = mix(w * (2 * ease(r - 0.08) - 1) * 82, pan, join)
        look = mix(w * (2 * ease(r + 0.14) - 1) * 83, look, join)
        twist *= join
        hip_z = mix(34 if run else 37.8, hip_z, join) - (6 if run else 3.6) * load
        lean = mix(17 if run else 4, lean, join) + 9 * load
        if run:
            # 先压住旧方向的动量，再由支撑腿推向新方向。
            hip_z -= 2.4 * load
            lean += 4 * sin(pi * t) * join
            pan = mix(-w * 78, pan, ease((t - .12) / .50))
        dip += 4.2 * load
        roll = -w * (10 if run else 4) * load
        airflow = mix(6, airflow, join)
        lift = mix(2 + 4 * load, lift, join)
        flutter = load
    if stopping:
        hard = kind == "brake"
        load = curve(t, [(0, 0.52), (0.29, 1), (0.52, 0.77), (1, 0)])
        hip_z -= (8 if hard else 3) * load
        lean += 9 * load
        if hard:
            lean = curve(t, [(0, 29), (.22, -8), (.48, 9), (.72, 6), (1, 2.35)])
            hip_z -= 2 * load
        dip = 9 * load
        twist = w * 12 * sin(pi * t)
        airflow += (14 if hard else 5) * (1 - ease(t * 1.8))
        lift += (8 if hard else 2) * (1 - ease(t * 1.5))
        stride = 0.7 * load
    if kind in ("takeoff", "land", "heavy"):
        strength = [.64, 1.28, .25][idx] if kind == "takeoff" else curve(t, [(0, 0.44), (0.21, 1), (0.51, 0.65), (1, 0)])
        if kind == "heavy":
            strength *= 1.65
        hip_z -= 7.4 * strength
        lean += 18.9 * strength
        dip = 11.5 * strength
        airflow += 6.1 * strength
        lift = 3.4 * strength
        stride = 0.32 * strength
    if kind == "spring":
        # 跑跳从单腿支撑起身，另一腿领膝，避免切回原地站姿。
        hip_z = [32, 29, 35][idx]
        lean = [39, 42, 33][idx]
        dip = [7, 10, 4][idx]
        twist = w * [3, 6, 9][idx]
        airflow, lift, stride = 17, 7, .95
    if kind in ("jump", "leap"):
        hip_z = 37.0 - 0.79 * sin(t * pi)
        lean = curve(t, [(0, 16), (0.31, 13.5), (0.53, 15.2), (0.78, 7.7), (1, 9.1)])
        dip = curve(t, [(0, 5), (0.39, -7), (0.70, 8.7), (1, 13.2)])
        yaw = w * (79 + 7 * sin(pi * t))
        look = w * 85
        twist = w * curve(t, [(0, 9), (0.5, 13), (1, -8)])
        airflow = curve(t, [(0, 6.6), (0.32, 12.7), (0.63, 18.1), (0.92, 19.74), (1, 17.3)])
        lift = curve(t, [(0, 0.92), (0.47, 3.41), (0.68, 10.8), (0.9, 14.65), (1, 11.0)])
        flutter = 1.65 * cos(t * 3 * pi)
        stride = 0.88
        if kind == "leap":
            lean += 16 - 8 * t
            airflow += 5 * (1 - t)
        else:
            lean *= 0.78
            airflow *= 0.58
        tuck = curve(t, [(0, 0), (.24, .4), (.48, 1), (.74, .32), (1, 0)])
        lean += 9 * tuck
        dip += 6 * tuck
    sample_index = idx
    if kind in ("air", "dive"):
        idx *= .5
        count = (count + 1) / 2
    # 桥头岗受击先由胸口后仰卸力，致命一击再屈膝俯身。
    reaction = kind in ("wound","down")
    if reaction:
        kick = curve(t,[(0,.27),(.18,1),(.45,.62),(.77,.08),(1,0)])
        sink = ease((t-.23)/.64) if kind=="down" else 0.
        hip_z -= 4.6*kick + 21.5*sink
        lean += -24*kick + 51*sink
        dip = -31*kick + 66*sink
        twist = w*(-15*kick+10*sink)
        airflow += 8*kick
        stride = .53*kick+.77*sink
        lift += 3.8*kick
    if kind in ("slide","retreat"):
        press = curve(t,[(0,.15),(.16,.84),(.31,1.),(.72,1.),(.88,.63),(1,.1)])
        if kind=="slide":
            hip_z=mix(hip_z,10.6,press)
            lean=mix(lean,-55,press)
            twist=w*press*12
            dip=-24*press
        else:
            hip_z-=10*press-5*sin(t*pi)
            lean=curve(t,[(0,8),(.16,23),(.45,12),(.72,22),(1,5)])
            twist=w*press*-12
            dip=lean*.28
        airflow+=14*press
        lift+=5*press
        stride=.9*press
    combat = kind in KEYS
    arm_swing, blade_yaw, roll_grip = plane(kind, idx, curve)
    pitch = 44.
    facing_phase = w
    if combat:
        hip_z, lean, twist, sword_arm, bend_arm, pitch, free_arm, spread = sample(kind, idx, curve)
        facing_phase = w * heading(kind, idx)
        look = facing_phase * 76
        if kind not in ("dash", "dash_draw", "dash_run", "turn_dash", "draw", "cut", "press", "sweep", "turn_low", "turn_press"):
            twist *= .84
        yaw = facing_phase * 81
        dip = lean * .26
        pan = facing_phase * 89
        airflow = 6 + abs(twist) * .19
        lift = abs(twist) * .095
        stride = .84
    if kind in ("dash", "dash_draw", "dash_run"):
        rush = 1 - ease((idx - 8) / 7) if kind == "dash" else (t if kind == "dash_run" else 1.)
        airflow += 19 * rush
        lift += 9 * rush
    hip_yaw = pan - (hip_twist if trial else twist) * 0.42
    shift = 0.
    weight_transfer = sword_drive(kind, idx, curve)
    if weight_transfer:
        shift, pelvis_turn, flare = weight_transfer
        hip_yaw = pan + pelvis_turn
        airflow += flare
        lift += flare * .55
    hip_rot = rot_z(hip_yaw)
    hip = xyz(w * shift, 0, hip_z)
    body_dir = rot_z(yaw + twist)
    spine_dir = body_dir @ rot_x(lean) @ rot_y(roll)
    spine_base = hip + rot_z(yaw) @ rot_x(lean * 0.78) @ xyz(0, 0, 44 - HIPS)
    if idle:
        spine_base.z += 0.19 * br
    head_pos = spine_base + spine_dir @ xyz(0, 0, NECK - 44)
    head_dir = rot_z(look) @ rot_x(dip) @ rot_y(roll * 0.16)
    pose = {
        "Root": (xyz(0, 0, 0), rot_z(yaw)),
        "Pelvis": (hip, hip_rot),
        "Spine": (spine_base, spine_dir),
        "Head": (head_pos, head_dir),
    }
    swing = 0.94 * sin(a + 0.64) if idle else 9 * cos(2 * a) if run or walk else 0.0
    pose["Bell"] = (spine_base + spine_dir @ xyz(-3.25, -4.2, 12.9), body_dir @ rot_x(-lean * 0.55 + swing))
    if idle and idx in (20, 21):
        eye_pos = head_pos + head_dir @ xyz(0, -3.5, 66.1 - NECK)
        pose["Eyes"] = (eye_pos, head_dir @ Matrix.Diagonal((1, 1, 0.08 if idx == 20 else 0.42)))
    for suffix, s in SIDES:
        near = s * w < 0
        sign = 1 if near else -1
        foot = (-5.8 * sign, ANKLE, 0)
        opening = 13.2
        upper = -6.1 - 10.7 * sign
        elbow = 21.2 + 2.1 * sign
        hand = 4
        dir_yaw = yaw
        feet_yaw = hip_yaw + s * (15 if near else 4)
        if idle:
            upper += 2.8 * sin(a - 0.5 * s)
            elbow += 1.26 * cos(a + 0.84)
        if walk or run:
            cycle = (p + (0.5 if s > 0 else 0)) % 1
            f = cycle * 2 * pi
            foot = stance_phase(cycle, run, trial)
            feet_yaw = pan + s * 3
            wave = cos(f - 0.30)
            upper = (-39 - (68 if s < 0 else 75) * wave) if run else (-11 - 32 * wave)
            elbow = (69 - 33 * wave + 10 * sin(f - .4)) if run else (24.2 - 6.7 * wave + 4.11 * sin(f))
            opening = 12.5 if run else 13.2
            hand = (-8 if run else 3.6) + 12 * sin(f - 0.82)
            if trial and not (armed and s < 0):
                # 围绕自然中位收小自由臂摆幅，保留肩、肘、腕之间的相位差。
                upper = mix(-39, upper, .70)
                elbow = mix(69, elbow, .70)
                hand = mix(-8, hand, .70)
            dir_yaw = pan + twist * 0.24
        if kind == "touchdown":
            upper = mix(-52 if near else 16, upper, join)
            elbow = mix(24 if near else 41, elbow, join)
            opening = mix(32, opening, join)
            if near:
                foot = tuple(mix(q, v, join) for q, v in zip((-9, 8, 29), foot))
        if kind == "launch" or turning:
            pivot = (-5.8 * sign, ANKLE, 0)
            arm, bend = -9 - 12 * sign, 26
            if kind == "launch":
                arm -= drive * (17 + 19 * sign)
                bend += drive * 22
            if kind == "launch" and t < 0.46 and near:
                # 蹬地腿在前半步保持接触，脚尖最后离开地面。
                push = ease((t - .21) / .25)
                foot = (foot[0], mix(ANKLE, foot[1], push), foot[2] * push)
            if turning:
                pivot = (-sign * (6 + (8 if run else 3) * load), ANKLE + (4 if near else 0) * load, 0)
                arm, bend = -19 + sign * (31 * load + 8), 31 + 18 * load
                opening += 10 * load
                feet_yaw = pan + s * 10
            foot = tuple(mix(q, v, join) for q, v in zip(pivot, foot))
            upper = mix(arm, upper, join)
            elbow = mix(bend, elbow, join)
        if stopping:
            close = ease((t - 0.3) / 0.66)
            reach = (10 if hard else 3) * (1 - close)
            slide = (6.9 if hard else 1.1) * max(0, 1 - t * 3.5) ** 2
            foot = (-sign * (5.8 + reach) + slide, ANKLE + (3 if near else 0) * sin(pi * close), 0)
            upper -= (22 + 34 * sign) * load
            if hard:
                upper += (32 - 12 * sign) * sin(pi * t)
                if not near:
                    foot = (foot[0], ANKLE, -12 * (1 - ease(t * 3)))
            opening += 16 * load
            elbow += (22 if hard else 8) * load
        if kind in ("land", "heavy", "takeoff"):
            upper = upper - strength * (37 if kind == "takeoff" else 27 + sign * 24)
            opening = 13 + strength * (8.4 if kind == "takeoff" else 23)
            elbow = 23 + 10 * strength
            foot = (-6.25 * sign, ANKLE, 0)
            if kind == "takeoff" and idx == 2:
                upper = 6 if near else -38
                elbow = 49 if near else 30
        if kind == "spring":
            if near:
                foot = [(-6, ANKLE, 0), (-8.3, ANKLE, 0), (-10, 5.6, 32)][idx]
                upper, elbow = [-9, 2, 16][idx], 62
            else:
                foot = [(1, 13, 51), (5, 11, 43), (10, 12, 30)][idx]
                upper, elbow = [-39, -53, -58][idx], 42
        if kind in ("jump", "leap"):
            if near:
                foot = (
                    curve(t, [(0, -11), (0.24, -17.2), (0.53, -13.72), (0.85, -10), (1, -6.25)]),
                    curve(t, [(0, 9.2), (0.28, 19.47), (0.55, 17.4), (0.8, 11), (1, 3.55)]),
                    curve(t, [(0, 46), (0.26, 61), (0.62, 39), (0.87, 21), (1, 0)]),
                )
                upper = curve(t, [(0, 19), (0.21, 63), (0.46, 29), (0.81, -42), (1, -52)])
                elbow = curve(t, [(0, 59), (0.27, 71), (0.53, 41), (0.89, 23), (1, 24)])
            else:
                foot = (
                    curve(t, [(0, 8.9), (0.29, 14.3), (0.58, 11.47), (0.88, 10.6), (1, 6.25)]),
                    curve(t, [(0, 10), (0.32, 22), (0.58, 15.73), (0.9, 5.68), (1, 3.55)]),
                    curve(t, [(0, 28), (0.26, 26), (0.56, 4), (0.85, -11), (1, 0)]),
                )
                upper = curve(t, [(0, -56), (0.18, -75), (0.51, -21), (0.81, 22), (1, 16)])
                elbow = curve(t, [(0, 31), (0.32, 48), (0.63, 23), (0.88, 42), (1, 41)])
            if kind == "leap":
                foot = (foot[0] * (1.32 - .45 * tuck), foot[1] + (4 if not near else 7) * tuck, foot[2])
            else:
                foot = (foot[0] * 0.64, mix(ANKLE, foot[1], 0.82) + (4 if near else 8) * tuck, foot[2])
                upper *= 0.84
            opening = 11 + 22 * ease((t - 0.25) * 2)
            dir_yaw = w * 86
            feet_yaw = w * 86 + s * 4
        if armed and s < 0:
            drag = 1 - t if coast else carry(kind, t)
            weight = ease((drag - .05) / .8)
            swing_arm = 3 * sin(a - .45) if walk else .9 * sin(a)
            upper = mix(4 + swing_arm, -61 + 5 * sin(a), weight)
            elbow = mix(32, 18, weight)
            opening = 13
        if combat:
            dir_yaw = facing_phase * 90
            feet_yaw = facing_phase * 86 + s * 6
            if s < 0:
                dir_yaw += arm_swing
            upper, elbow = (sword_arm, bend_arm) if s < 0 else (free_arm, 31)
            if s < 0:
                # 起手、收势接入前下方持剑姿态。
                ready = 0.
                if kind in ("cut", "sheathe"):
                    ready = 1 - ease(idx / 3)
                if kind == "dash":
                    ready = ease((idx - 18) / 4)
                elif kind in ("draw", "cut", "press", "sweep", "brace"):
                    ready += ease((idx - count + 8) / 7)
                elif kind == "air":
                    ready = ease((idx - 8) / 3)
                upper, elbow = mix(upper, 4, ready), mix(elbow, 32, ready)
            opening = 11
            foot = (-s * spread, ANKLE, 0)
            if kind in ("dash", "dash_draw", "dash_run"):
                # 后脚蹬伸、前脚探出，压住前腿后再收回后脚。
                phase = idx if kind != "dash_run" else 18 + idx
                steps = [(0, 3, 12, -11, 2), (3, 8, 10, -19, 1),
                         (6, 19, 6, -21, 8), (8, 20, 1, -22, 11),
                         (11, 13, 0, -18, 5), (15, 12, 0, -12, 0),
                         (18, 11, 0, -11, 0), (22, 7, 0, -7, 0)]
                if kind == "dash_run":
                    steps = [(18, 11, 0, -11, 0), (20, 4, 0, -14, 9), (22, -3, 0, -9, 16)]
                j = 1 if s < 0 else 3
                x, h = (curve(phase, [(k[0], k[n]) for k in steps]) for n in (j, j+1))
                foot = (x, ANKLE + h, min(48, h * 3))
            if kind in ("air", "dive"):
                # 提膝、展腿、反向收腹，俯击时先拖腿再伸脚找地。
                flight = {
                    "air": [(0, 7, 12, -13, 8), (2, 6, 21, -18, 13),
                            (5, 19, 7, -22, 15), (8, 8, 16, -16, 10), (11, 8, 6, -10, 6)],
                    "dive": [(0, 8, 16, -16, 10), (2, 3, 19, -19, 13),
                             (5, -5, 8, -24, 16), (7, 8, 4, -19, 10), (9, 13, 1, -13, 2)],
                }[kind]
                j = 1 if s < 0 else 3
                x, h = (curve(min(idx, flight[-1][0]), [(k[0], k[n]) for k in flight]) for n in (j, j+1))
                foot = (x, ANKLE + h, min(52, h * 3))
        if reaction:
            upper += (12 if s < 0 else -28)*kick + (4 if s < 0 else -19)*sink
            elbow += 27*kick - 10*sink
            opening += 12*kick + 8*sink
            foot = (foot[0] + (-4 if near else 6)*sink, ANKLE, 0)
        if kind=="slide":
            # 右腿前伸，左膝收回，空手向后支撑。
            foot=(mix(foot[0],32 if s<0 else 4,press),ANKLE+press*1.4,(-35 if s<0 else 8)*press)
            upper=mix(upper,47 if s<0 else -36,press)
            elbow=mix(elbow,32 if s<0 else 10,press)
            opening+=9*press
        if kind=="retreat":
            lift_z=(4 if s<0 else 9)*sin(pi*t)
            foot=(mix(foot[0],(19 if s<0 else -16),press),ANKLE+lift_z,(-14 if s<0 else 20)*press)
            upper+=press*(22 if s<0 else 47)
            elbow+=press*(17 if s<0 else 8)
        a1 = rot_z(dir_yaw) @ rot_x(-upper) @ rot_y(-s * opening)
        guard = 1.0 - ease((abs(upper + elbow * 0.58) - 11.0) / 28.0)
        outward = mix(11.6, -6.84, ease((upper + 47) / 52)) if run else mix(0.65, 7.4, guard)
        a2 = rot_z(dir_yaw) @ rot_x(-upper - elbow) @ rot_y(-s * outward)
        base = spine_base + spine_dir @ xyz(s * AX, 0, ARM - 44)
        hinge = base + a1 @ xyz(0, 0, ELBOW - ARM)
        palm = hinge + a2 @ xyz(0, 0, WRIST - ELBOW)
        pose["Upper." + suffix] = (base, a1)
        pose["Fore." + suffix] = (hinge, a2)
        pose["Hand." + suffix] = (palm, a2 @ rot_x(-hand))
        if s < 0 and not resting and (combat or armed):
            # 掌心局部负 Y 轴为剑尖方向。横切靠旋前旋后改变切刃方向。
            if not combat:
                facing_phase = yaw / 90 if turning else w
            if kind in ("turn_low", "turn_press", "turn_dash"):
                facing_phase = heading(kind, idx) * w
            # 回正时让剑绕身侧返回，不从桥面下方兜过。
            if pitch > 90:
                pitch = 180 - pitch
            if combat and kind in ("draw", "cut", "press", "sweep", "low", "air", "dive", "sheathe"):
                pitch = min(pitch, 49)
            if kind in ("crouch", "low"):
                pitch = min(pitch, 12)
            if kind == "sweep":
                pitch = curve(idx, [(0, 40), (5, 10), (8, 14), (10, 13), (12, 2), (15, -13), (19, -12), (24, 8), (36, 35)])
            if kind == "low":
                pitch = curve(idx, [(0, 11), (3, 5), (5, 1), (8, -6), (12, 11)])
            # 腕部高度约束落地时的刃尖，保持实体剑长度不变。
            if kind not in ("air", "dive") or (kind == "dive" and idx >= 9):
                pitch = min(pitch, degrees(asin(clamp((palm.z - 4.8) / 37., 0, 1))))
            if armed:
                lag = ease((drag - .16) / .77)
                if kind == "brake" or coast:
                    lag = 1 - ease((t - .16) / .84)
                blade_yaw = -166 * lag
                pitch = mix(35, 24, lag) + (1.7 * sin(a - .4) if walk else 0)
                roll_grip = -14.
                pitch = min(pitch, degrees(asin(clamp((palm.z - 5.5) / 37., 0., 1.))))
            else:
                if kind in ("draw", "cut") and idx >= 14:
                    blade_yaw = mix(48, 0, ease((idx - 14) / 11))
                    roll_grip = mix(69, -14, ease((idx - 14) / 11))
                elif kind == "cut" and idx < 4:
                    blade_yaw = -42 * ease(idx / 4)
                    roll_grip = mix(-14, 21, ease(idx / 4))
                elif kind == "sheathe" and idx < 6:
                    blade_yaw = 5 * ease(idx / 6)
                    pitch = mix(35, -27, ease(idx / 6))
                    roll_grip = mix(-14, 0, ease(idx / 6))
                elif kind in ("sweep", "air"):
                    start_return = {"sweep": 19, "air": 8}[kind]
                    if idx >= start_return:
                        release = ease((idx - start_return) / (count - 1 - start_return))
                        blade_yaw = mix({"sweep": 145, "air": 76}[kind], 0, release)
                        pitch = mix(pitch if kind == "sweep" else -52, 35, release)
                if kind in ("draw", "cut", "press", "sweep", "air"):
                    roll_grip = mix(roll_grip, -14, ready)
                # 由目标高度反求手腕角度，保留握点至剑尖的实际长度。
                height = tip_height(kind, idx, curve)
                if height is not None:
                    offset = 2.43 * cos(radians(roll_grip))
                    hyp = (37 ** 2 + offset ** 2) ** .5
                    pitch = degrees(asin(clamp((palm.z - height) / hyp, -.999, .999)) - atan2(offset, 37))
                    if kind in ("draw", "cut", "press"):
                        pitch = mix(pitch, 35, ease((idx - count + 4) / 3))
            if reaction:
                pitch = min(pitch, degrees(asin(clamp((palm.z - 4.5)/43.,0.,1.)))) - 20*kick
            if kind in ("slide","retreat"):
                pitch=mix(pitch,-10 if kind=="slide" else 1,press)
            wrist = rot_z(90 * facing_phase + blade_yaw) @ rot_x(pitch) @ rot_y(roll_grip)
            pose["Hand.R"] = (palm, wrist)
        start = hip + hip_rot @ xyz(s * LX, 0, 0)
        if weight_transfer and kind not in ("dash", "turn_dash"):
            # 用髋部位移的反向补偿固定支撑脚，前脚踏出后保持到收势。
            # 用接招前后真实的髋关节偏移确定脚位，避免交接时脚底横跳。
            def stance(width, angle):
                lateral = (rot_z(pan + angle) @ xyz(s * LX, 0, 0)).x * w
                return -s * width + lateral

            low_foot = stance(12, -16.38)
            if kind == "press":
                phase = clamp((idx - 7) / 5)
                x = mix(low_foot, stance(12, -19.74), ease(phase))
                lift_foot = 0.
            else:
                phase = clamp((idx - 2) / 4) if s < 0 else clamp(idx / 2)
                x = mix(stance(7, -5), low_foot, ease(phase))
                lift_foot = (1.8 if s < 0 else .65) * sin(pi * phase)
            foot = (x - start.x * w, ANKLE + lift_foot, 0)
        u, mid, l, end, bend = solve_leg(start, rot_z(pan), foot)
        pose["Thigh." + suffix] = (start, u)
        pose["Calf." + suffix] = (mid, l)
        pose["Foot." + suffix] = (end, rot_z(feet_yaw) @ rot_x(foot[2]))
        coat = next(obj for flag, obj in PANEL if s == flag)
        local_leg = [hip_rot.transposed() @ (p - hip) + xyz(0, 0, HIPS) for p in [start, mid, end]]
        points = coat_coords(s, bend, airflow, lift, stride, flutter, a, local_leg)
        if kind in ("crouch", "low", "down", "slide"):
            for point in points:
                point.z = max(point.z, HIPS - hip_z + 1.2)
        key = coat.shape_key_add(name=f"{kind}.{w:+d}.{sample_index:02d}", from_mix=False)
        key.data.foreach_set("co", [v * UNIT for pt in points for v in pt])
        for offset in (-1, 0, 1):
            key.value = 1.0 if not offset else 0.0
            key.keyframe_insert(data_path="value", frame=frame + offset)
    if kind == "sheathe" and idx >= 8:
        f = ease((idx - 8) / 5)
        final = hip + hip_rot @ xyz(6.7, -4.5, 1.3)
        mouth = xyz(-12 * w, 7 * w, hip_z + .3).lerp(final, f)
        wrist = rot_z(90 * w + 180) @ rot_x(26)
        axis = wrist @ xyz(0, -1, 0)
        grip = guide_arm(pose, "R", mouth - axis * mix(37, 4.6, f), wrist)
        guide_arm(pose, "L", grip + axis * mix(38, 6.5, f), rot_z(w * 90))
    key_pose(rig, frame, pose, cache)


def set_actions(scene, rig):
    f = 1
    cache = {}
    clips = {}
    for kind, (length, fps, distance) in CLIPS.items():
        for w in (1, -1):
            name = kind + ("_r" if w == 1 else "_l")
            scene.timeline_markers.new(name, frame=f)
            clips[name] = {"start": f, "count": length, "fps": fps, "stride": distance}
            for i in range(length):
                scene.frame_set(f)
                animate(rig, f, kind, w, i, length, cache)
                f += 1
    scene.frame_start = 1
    scene.frame_end = f - 1
    scene.render.fps = 24
    scene.frame_set(1)
    rig.animation_data.action.name = "Traveller | 祈愿旅人动作组"
    for a in bpy.data.actions:
        for fc in a.fcurves:
            for k in fc.keyframe_points:
                k.interpolation = "LINEAR"
    return clips
