"""从 Cycles 材质、深度和表面法线采样像素图。法线的 RGB 依次为右、上、朝镜头。"""

import json
import argparse
from pathlib import Path
import OpenEXR
import numpy as np
from PIL import Image
from palette import NAMES, RAMPS

HERE = Path(__file__).resolve().parent
DEST = HERE.parents[1] / "game/actors/traveller"
CELL = 96
OX, OY = 48, 88
COLS = 14
SIDE = 5
Y, X = np.indices((CELL, CELL))
N = len(NAMES)
PAL = np.zeros((N, 12, 3), np.uint8)
STEPS = np.ones(N, dtype="i")
for i, r in enumerate(RAMPS.values(), start=1):
    values = [list(bytes.fromhex(h)) for h in r.split()]
    PAL[i, : len(values)] = values
    STEPS[i] = len(values)
material = NAMES.index

# 重要的小色块可占用一个完整像素，避免骨骼移动时眼睛和金属扣忽隐忽现。
WEIGHT = np.ones(N)
for k, w in {"gold": 1.9, "steel_lip": 1.44, "face": 1.17, "ink": 1.14, "eye": 1.8, "red": 1.21}.items():
    if k in NAMES:
        WEIGHT[material(k)] = w
WEIGHT[0] = 0.89
ty, tx = np.indices((SIDE, SIDE))
KERNEL = 0.48 + 0.86 * np.exp(-((tx - 2) ** 2 + (ty - 2) ** 2) / 3.7)
KERNEL = KERNEL.flatten()
BASE = np.arange(CELL * CELL, dtype=int).reshape(CELL, CELL, 1) * N


def enlarge(cell, origin, cols):
    global CELL, OX, OY, COLS, Y, X, BASE
    CELL, COLS = cell, cols
    OX, OY = origin
    Y, X = np.indices((CELL, CELL))
    BASE = np.arange(CELL * CELL, dtype=int).reshape(CELL, CELL, 1) * N


def group(r):
    return r.reshape(CELL, SIDE, CELL, SIDE).transpose((0, 2, 1, 3)).reshape(CELL, CELL, -1)


def color(h):
    return list(bytes.fromhex(h))


def reduce_frame(fr, pose, facing, blink):
    data = OpenEXR.File(str(fr), separate_channels=True).channels()

    def get(n):
        return group(data["Traveller." + n].pixels)

    ids = get("IndexMA.X").astype(int)
    z = get("Depth.Z")
    weights = WEIGHT[ids] * KERNEL
    # 每 5 × 5 组高精度采样投一次票，不向透明区做双线性插值。
    mass = np.bincount((BASE + ids).ravel(), weights.ravel(), minlength=CELL * CELL * N).reshape(
        CELL, CELL, N
    )
    winner = mass.argmax(-1)
    area = np.mean(ids > 0, axis=2)
    winner[(area > 0.46) & (winner == 0)] = 1 + mass[:, :, 1:].argmax(-1)[(area > 0.46) & (winner == 0)]
    winner[area < 0.36] = 0
    mask = winner > 0
    weight = (winner[:, :, None] == ids) * KERNEL
    div = weight.sum(-1)
    div[~mask] = 1.0

    def blend(g):
        return (g * weight).sum(-1) / div

    depth = (6.0 - blend(np.minimum(z, 6.9))) / 0.025
    nx, ny, nz = blend(get("Normal.X")), blend(get("Normal.Z")), -blend(get("Normal.Y"))
    mag = np.maximum(0.005, np.sqrt(nx * nx + ny * ny + nz * nz))
    nx /= mag
    ny /= mag
    nz /= mag
    nz = np.maximum(nz, 0.0)

    # 屏幕空间的内遮蔽让垂在身前的手、腰带、甲片与远侧肢体分开。
    def shift(field, y, x):
        return np.roll(field, (-y, -x), axis=(0, 1))

    ao = np.zeros_like(nx)
    for iy, ix in [(-1, 0), (1, 0), (0, 1), (0, -1), (-1, 1), (-1, -1), (1, 1), (1, -1)]:
        dif = shift(depth, iy, ix) - depth
        ao += shift(mask, iy, ix) * np.clip((dif - 0.95) / 3.95, 0, 1)
    left = ~shift(mask, 0, -1)
    right = ~shift(mask, 0, 1)
    up = ~shift(mask, -1, 0)
    down = ~shift(mask, 1, 0)
    contour = left | right | up | down
    shadow = (down | right) & (~up)

    def is_mat(*vals):
        return np.isin(winner, [material(v) for v in vals])

    locks = is_mat("hair", "hair_hi", "hair_low")
    skin = is_mat("face", "white", "blush")
    leather = is_mat("leather", "boot")
    metal = is_mat("steel", "steel_lip", "gold")
    coat = is_mat("pants", "cloth", "lining", "seam")
    red = is_mat("red", "red_low")
    # 斜顶天光，暖色边缘留给游戏里的光源。
    light = -0.48 * nx + 0.774 * ny + 0.421 * nz
    far = np.clip((-depth + 1.1) / 5, 0, 1)
    near = np.clip((depth - 3) / 5, 0, 1)
    value = 0.324 + 0.476 * light - 0.205 * far + 0.065 * near
    value += 0.072 * red + 0.068 * skin + 0.105 * locks
    value[metal] = 0.272 + 0.492 * light[metal] - 0.18 * far[metal] + 0.11 * np.maximum(0.0, ny[metal])
    value -= np.minimum(ao, 3.8) * 0.086
    value[shadow & (~locks)] -= 0.18
    value[skin] += 0.13
    value[locks & up] += 0.19
    value[locks & down] -= 0.17
    value[up & metal] += 0.225
    value[up & coat] += 0.12
    value[(coat | leather) & left & (~down)] += 0.073
    value[contour & leather] -= 0.015
    value[contour & red] += 0.09
    value[is_mat("gold")] += 0.29
    value[is_mat("steel_lip")] -= 0.07
    value[is_mat("steel") & (ny < 0.02)] -= 0.17
    value[is_mat("steel") & (nx < -0.29) & (ny > 0.26)] += 0.32
    value[leather & (ny > 0.07) & (nx < -0.18)] += 0.18
    value[coat & (nx < -0.23) & (ny > -0.3)] += 0.052
    value[coat & (ny < 0.034) & (nx > 0.12)] -= 0.06
    blade = is_mat("blade")
    value[blade] = .54 + .39 * light[blade] + .1 * up[blade] - .11 * down[blade]
    band = np.clip(np.floor(value * (STEPS[winner] - 1) + 0.5), 0, STEPS[winner] - 1).astype(int)
    rgb = PAL[winner, band]
    # 保留银白额发下方一小块面部，暗色上眼线下亮出虹膜。
    ex, _, ez = pose["eye"]
    x = int(np.floor(OX + ex))
    y = int(np.floor(OY - ez))
    if abs(ex - pose["face"][0]) > 0.44:
        facing = 1 if ex > pose["face"][0] else -1
        x -= facing
        if not blink:
            rgb[y, x] = color("1b2438")
            if mask[y - 1, x]:
                rgb[y - 1, x] = color("847582")
            rgb[y, x - facing] = color("a97775")
            if mask[y + 1, x]:
                rgb[y + 1, x] = color("469197")
        else:
            rgb[y, x - facing] = color("c58c76")
            rgb[y + 1, x] = color("643f49")
        if mask[y + 1, x - facing]:
            rgb[y + 1, x - facing] = color("ffdab3")
        if mask[y + 1, x + facing]:
            rgb[y + 1, x + facing] = color("ffd4ac")
        if mask[y + 2, x]:
            rgb[y + 2, x] = color("e99476")
    if abs(ex - pose["face"][0]) <= 0.44:
        for dx in (-2, 2):
            if mask[y, x + dx]:
                rgb[y, x + dx] = color("26182b")
    # 黄铜铃正面保留一处实色反光。
    bx, by, bz = pose["bell"]
    bell = (X + 0.5 - OX - bx) ** 2 + (OY - Y - 0.5 - bz) ** 2
    shine = mask & is_mat("gold") & (bell < 5.5)
    if shine.any():
        c = np.unravel_index(np.argmin(np.where(shine, bell + ny * -0.2, 5000)), bell.shape)
        rgb[c] = color("ffe082")
    normal = np.uint8(np.clip(np.rint(np.stack((nx, ny, nz), -1) * 127 + 128), 1, 255))
    normal[~mask] = [128, 128, 255]
    rgb[~mask] = 0
    a = (mask * 255).astype("uint8")
    return np.dstack((rgb, a)), normal, mask


def process(folder, dest):
    db = json.loads((folder / "pose.json").read_text())
    end = max(row["start"] + row["count"] - 1 for row in db.values())
    rows = (end + COLS - 1) // COLS
    diffuse = Image.new("RGBA", (CELL * COLS, CELL * rows))
    normals = Image.new("RGB", diffuse.size, (128, 128, 255))
    out = {"cell": CELL, "columns": COLS, "rows": rows, "origin": [OX, OY], "clips": {}}
    for name, clip in db.items():
        meta = dict(
            fps=clip["fps"], first=clip["start"] - 1, count=clip["count"], stride=clip["stride"], pins=[]
        )
        out["clips"][name] = meta
        facing = 1 if name.endswith("_r") else -1
        heights = []
        ground = []
        for i, pose in enumerate(clip["frames"]):
            index = clip["start"] + i - 1
            rgb, nor, mask = reduce_frame(
                folder / f"{index + 1:03d}.exr", pose, facing, name.startswith("idle") and i == 20
            )
            xx, _, zz = pose["pin"]
            meta["pins"].append([round(xx, 2), round(-zz, 2)])
            assert not (mask[:2].any() or mask[-2:].any() or mask[:, :2].any() or mask[:, -2:].any()), (
                name,
                index,
            )
            top, bot = np.nonzero(mask)[0][[0, -1]]
            heights.append(int(bot - top + 1))
            ground.append(int(bot - OY + 1))
            offset = index % COLS * CELL, index // COLS * CELL
            diffuse.paste(Image.fromarray(rgb), offset)
            normals.paste(Image.fromarray(nor), offset)
        print(name, "高度", min(heights), max(heights), "脚底相对偏移", ground)
    dest.mkdir(exist_ok=True, parents=True)
    diffuse.save(dest / "traveller.png", optimize=True)
    normals.save(dest / "normals.png", optimize=True)
    (dest / "clips.json").write_text(json.dumps(out, ensure_ascii=False, indent=2) + "\n")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("frames", type=Path)
    p.add_argument("--dest", type=Path, default=DEST)
    a = p.parse_args()
    process(a.frames, a.dest)
