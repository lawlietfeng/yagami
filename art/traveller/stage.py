"""从原项目日蚀天空和桥面提取像素材质，补绘远城、钟塔、桥灯和石桥下层。"""

from pathlib import Path
from math import sin, pi
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "godot/assets/stage"
DEST = ROOT / "game/stage"
DEST.mkdir(exist_ok=True, parents=True)
R = random.Random(91207)
UN = R.uniform
RI = R.randint
PICK = R.choice
WIDTH = 1536
FLOOR = 270
LANTERNS = [82, 500, 913, 1315]
SKY_W = 1016
SKY_H = 540


def u8(a):
    return np.uint8(np.clip(a, 0, 255))


def rgb(h):
    if isinstance(h, str):
        return tuple(bytes.fromhex(h))
    return tuple(map(int, h))


def mx(a, b, t):
    a, b = rgb(a), rgb(b)
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def pixels(im, n, contrast=1.0):
    alpha = im.getchannel("A") if im.mode == "RGBA" else None
    im = im.convert("RGB")
    if contrast != 1.0:
        im = ImageEnhance.Contrast(im).enhance(contrast)
    # 只保留色块，不在渐变处引入扩散噪点。
    pal = im.quantize(n, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    q = im.quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB")
    if alpha is not None:
        q.putalpha(alpha)
    return q


def image(size):
    return Image.new("RGBA", size)


def split_sky(s):
    # 原图左侧按钟楼尖顶描边，右侧用局部明暗差提取枯枝。
    raw = np.array(s)
    y, x = np.mgrid[:SKY_H, :SKY_W]
    outline = [(0, 185), (10, 94), (25, 172), (31, 130), (34, 157), (40, 95),
               (44, 117), (49, 79), (51, 107), (68, 24), (70, 0), (74, 35),
               (92, 113), (97, 89), (105, 151), (108, 225), (115, 166),
               (126, 244), (130, 219), (134, 278), (142, 200), (146, 188),
               (150, 216), (163, 127), (177, 218), (180, 193), (187, 279),
               (195, 245), (204, 305), (204, 357), (0, 357)]
    mask = Image.new("L", s.size)
    ImageDraw.Draw(mask).polygon(outline, fill=255)
    # 保留迎光的细边，低处消隐在地平线雾中。
    fog = np.clip((354 - y) / 28, 0, 1)
    tower = np.array(mask.filter(ImageFilter.MaxFilter(3))) > 0
    red = np.float32(raw[:, :, 0])
    branches = (x > 863) & (y > 127) & (y < 337) & (red < (y - 130) * .61 + 47)
    # 用树干和分杈走向限定选区，避免把相似色的碎云一同移走。
    limbs = Image.new("L", s.size)
    pen = ImageDraw.Draw(limbs)
    for width, path in [
        (30, [(1017, 333), (1005, 275), (992, 255)]),
        (14, [(1001, 287), (987, 247), (961, 213), (941, 199)]),
        (8, [(946, 201), (908, 185), (893, 185), (877, 192)]),
        (10, [(917, 189), (898, 179)]),
        (9, [(937, 198), (921, 168), (903, 145)]),
        (10, [(950, 211), (943, 171), (925, 130)]),
        (8, [(945, 185), (956, 157), (954, 133)]),
        (13, [(997, 261), (1014, 230), (1011, 180), (991, 143)]),
        (9, [(1006, 175), (1003, 133)]),
        (8, [(1009, 194), (1015, 161)]),
        (11, [(1011, 312), (980, 292), (925, 290), (883, 298)]),
        (10, [(976, 295), (962, 267)]),
        (10, [(971, 321), (936, 315), (928, 284), (899, 263)]),
    ]:
        pen.line(path, fill=255, width=width)
    branches &= np.array(limbs) > 0
    for name, alpha, box in [
        ("cathedral", tower, (0, 0, 210, 360)),
        ("boughs", branches, (860, 120, 1016, 350)),
    ]:
        layer = s.copy()
        layer.putalpha(Image.fromarray(u8(255 * alpha * fog)))
        layer.crop(box).save(DEST / f"{name}.png", optimize=True)

    # 只从同高度的干净天空采样，补出镜头移动后露出的区域。
    def patch(weight, source):
        w = np.clip(weight, 0, 1)[..., None]
        raw[:] = u8(raw * (1 - w) + raw[y, source] * w)

    patch(np.minimum((x - 834) / 27, (y - 103) / 23), np.clip(1680 - x, 664, 860))
    patch((np.interp(y, [0, 95, 140, 240, 330, 357], [113, 134, 234, 302, 340, 340]) - x) / 24,
          np.clip(917 - x, 645, 917))
    # 保留日冕和周围辉光。取样区与补绘区都不能穿过日轮。
    radius = np.hypot(x - 510, y - 159)
    lower = np.minimum((y - 245) / 26, (radius - 133) / 18)
    patch(np.minimum(lower, (473 - x) / 27), np.clip(907 - x // 2, 674, 907))
    assert np.array_equal(raw[radius < 132], np.array(s)[radius < 132])
    Image.fromarray(raw).save(DEST / "eclipse.png", optimize=True)


def sky_layer():
    original = Image.open(SRC / "sky.png").convert("RGB")
    sy = round(original.height * SKY_W / original.width)
    sky = original.resize((SKY_W, sy), Image.Resampling.LANCZOS)
    sky = sky.filter(ImageFilter.UnsharpMask(radius=1.05, percent=167, threshold=2))
    y, x = np.mgrid[:sy, :SKY_W]
    v = np.float32(sky)
    high = np.maximum(0.0, (v[:, :, :1] - 42) / 215)
    v = v * [0.99, 0.93, 0.97] + [-4, -2, 8] + high * [8, 13, -2]
    h = np.exp(-(((x - 522) / 340) ** 2) - ((y - sy + 28) / 48) ** 2)
    v += h[..., None] * [42, 44, 22]
    # 贴近地平线时从云海过渡到玫瑰色的远雾。
    t = np.clip((y - 326) / 31, 0, 1)
    t = (t * t * (3 - 2 * t))[..., None]
    fog = (0.62 + 0.38 * np.exp(-(((x - 510) / 393) ** 2)))[..., None]
    horizon = fog * [249, 149, 97] + (1 - fog) * [108, 66, 98]
    v = v * (1 - t) + horizon * t
    s = Image.new("RGB", (SKY_W, SKY_H))
    s.paste(Image.fromarray(u8(v)))
    s.paste(Image.fromarray(u8(np.repeat(horizon[-1:, :, :], SKY_H - sy, 0))), (0, sy))
    split_sky(pixels(s, 142))
    clouds = Image.open(SRC / "clouds.png").convert("RGBA").resize((SKY_W, sy), Image.Resampling.LANCZOS)
    ar = np.float32(clouds)
    ar[:, :, :3] = (
        ar[:, :, :3] * [0.99, 0.93, 0.97]
        + [-4, -2, 8]
        + np.clip((ar[:, :, :1] - 42) / 215, 0, 1) * [8, 13, -2]
    )
    ar[:, :, 3] *= np.where(y > 317, np.clip((340 - y) / 23, 0, 1), 1)
    pixels(Image.fromarray(u8(ar)), 87).save(DEST / "clouds.png", optimize=True)


def skyline():
    # 每层的楼体、檐口、塔尖和飞扶壁分开绘制，错开城堡轮廓。
    w = 1280

    def build_tower(im, x, y, r, h, base, light, roof, lit=False):
        dr = ImageDraw.Draw(im)
        shadow = mx(base, "231b3c", 0.14)
        tint = mx(base, light, 0.55)
        alt = mx(light, "ffcf7c", 0.68)

        def box(a, b, c, d, k):
            dr.rectangle((x + a, y + b, x + c, y + d), fill=k)

        def line(p, k):
            dr.line([(x + a, y + b) for a, b in p], fill=k)

        def poly(p, k):
            dr.polygon([(x + a, y + b) for a, b in p], fill=k)

        h = int(h)
        base = rgb(base)
        light = rgb(light)
        roof = rgb(roof)
        box(-r, 0, r, 540, base)
        box(-r + 1, 0, -r // 2, 540, shadow)
        box(r - 1, 0, r, 540, tint)
        if h > 0:
            poly(
                [(-r - 2, 1), (-r + 1, -int(h * 0.23)), (0, -h), (r - 1, -int(h * 0.23)), (r + 2, 1)], roof
            )
            poly([(1, -h), (r - 1, -int(h * 0.23)), (r + 2, 1), (r // 2, 0)], mx(roof, base, 0.42))
            line([(0, -h), (r - 1, -int(h * 0.23)), (r + 1, -1)], tint)
            line([(0, -h - 6), (0, -h + 1)], roof)
            if r > 5:
                line([(-2, -h - 3), (2, -h - 3)], roof)
                for off in [0.21, 0.44]:
                    half = int(r * (1 - off))
                    line([(-half, -int(h * off)), (half, -int(h * off))], base)
        for n in [-1, 3, h // 2 + 10]:
            box(-r - 1, n, r + 1, n + 1, shadow)
            box(-r + 1, n, r + 1, n, light if n == -1 else base)
        pitch = 4 if r < 9 else 6
        for k in range(-r + 2, r, pitch):
            box(k, 5, k, 84, shadow)
            for a in range(7, 85, 10):
                if RI(0, 100) < (27 if lit else 9):
                    z = RI(1, 4)
                    box(k, a, k + int(r > 11), a + z, alt if lit else light)
                elif r > 6:
                    box(k, a, k + 1, a + RI(2, 5), roof)
        if r >= 9:
            for f in [-r, r]:
                box(f - 1, -6, f + 1, 66, shadow)
                box(f, -13, f, -1, roof)
                line([(f - 2, -4), (f, -14), (f + 2, -4)], base)
                line([(f + 1, 0), (f + 1, 67)], tint)

    for layer in range(2):
        im = image((w, 540))
        for i in range(325 if not layer else 205):
            x = RI(0, w)
            glow = exp2((x - 534) / 347)
            y = int(349 + 32 * layer - 29 * (1 - glow) + 10 * sin(x / 47) + UN(-10, 31))
            r = RI(2, 8) if not layer else RI(3, 12)
            h = RI(5, 4 * r + 16) if i % 3 else 0
            c = (
                mx("64375b", "e2886c", 0.22 + 0.58 * glow)
                if not layer
                else mx("342342", "c76762", 0.17 + 0.53 * glow)
            )
            c = mx(c, "432744", UN(0, 0.19))
            build_tower(
                im, x, y, r, h, c, mx(c, "ffc072", 0.49), mx(c, "491f47", 0.23), layer and i % 4 == 0
            )
        if not layer:
            for x, y, r, h in [
                (342, 317, 6, 47),
                (325, 332, 9, 49),
                (441, 364, 11, 57),
                (577, 353, 8, 38),
                (918, 295, 13, 96),
                (931, 325, 8, 56),
                (760, 345, 9, 64),
                (1063, 317, 13, 89),
            ]:
                dark = mx("653554", "e48667", 0.15 + 0.54 * exp2((x - 534) / 331))
                build_tower(im, x, y, r, h, dark, "ffbb74", mx(dark, "502444", 0.31), True)
        else:
            for x, y, r, h in [
                (273, 345, 8, 48),
                (235, 336, 16, 67),
                (216, 345, 9, 54),
                (671, 369, 10, 65),
                (834, 332, 11, 67),
                (865, 345, 9, 67),
                (912, 325, 18, 91),
                (940, 344, 9, 42),
                (1040, 366, 15, 86),
                (1179, 321, 13, 85),
            ]:
                dark = mx("46274a", "b65763", 0.6 * exp2((x - 553) / 315))
                build_tower(im, x, y, r, h, dark, "d58264", mx(dark, "381f3c", 0.35), True)
        ar = np.float32(im)
        y, x = np.mgrid[:540, :w]
        fade = np.clip((y - 312) / 108, 0, 1) ** 1.75 * (0.73 if not layer else 0.46)
        lum = np.exp(-(((x - 560) / 342) ** 2))
        tint = lum[..., None] * [252, 153, 108] + (1 - lum)[..., None] * [132, 62, 90]
        ar[:, :, :3] = ar[:, :, :3] * (1 - fade[..., None]) + tint * fade[..., None]
        ar[:, :, 3] *= 0.65 if layer == 0 else 0.76
        pixels(Image.fromarray(u8(ar)), 76).save(DEST / f"city{layer}.png", optimize=True)


def exp2(x):
    return 2.718281828 ** (-x * x)


def railing():
    # 原画的一段连续石栏。桥面延伸至两个屏幕之外。
    ref = Image.open(SRC / "bridge.png").convert("RGBA")
    im = image((WIDTH, 360))
    dr = ImageDraw.Draw(im)
    # 石栏中间的尖拱要真正透空，避免近景阴影吞掉角色的靴子。
    dr.rectangle((0, 233, WIDTH, 238), fill="#382136")
    dr.line((0, 233, WIDTH, 233), fill="#ffc777")
    dr.line((0, 234, WIDTH, 234), fill="#93534b")
    dr.line((0, 235, WIDTH, 235), fill="#462a3f")
    dr.rectangle((0, 261, WIDTH, 265), fill="#39253c")
    dr.line((0, 261, WIDTH, 261), fill="#764053")
    dr.line((0, 263, WIDTH, 263), fill="#241632")
    for x in range(-18, WIDTH + 18, 18):
        dr.polygon([(x - 9, 237), (x, 246), (x + 9, 237)], fill="#352237")
        dr.rectangle((x - 1, 241, x + 1, 261), fill="#342039")
        dr.line([(x - 1, 246), (x - 1, 261)], fill="#7d4552")
        dr.line([(x, 243), (x, 260)], fill="#49283f")
        dr.line([(x + 1, 245), (x + 1, 261)], fill="#291930")
        dr.rectangle((x - 2, 242, x + 2, 244), fill="#3a2439")
        dr.rectangle((x - 2, 258, x + 2, 260), fill="#39233a")
        dr.point((x, 240), fill="#b56750")
        dr.line((x - 1, 241, x + 1, 241), fill="#784150")
        for s in [-1, 1]:
            dr.line(
                [(x + 9 * s, 237), (x + 4 * s, 241), (x + 2 * s, 244), (x + s, 247)],
                fill="#23162d",
                width=2,
            )
            dr.line([(x + 9 * s, 238), (x + 5 * s, 241), (x + 2 * s, 245)], fill="#57304a")
            dr.line([(x + s, 254), (x + 5 * s, 251), (x + 9 * s, 254)], fill="#392039", width=2)
            dr.line([(x + 5 * s, 251), (x + 5 * s, 247)], fill="#50304a")
            dr.point((x + 4 * s, 249), fill="#3c223c")
        dr.rectangle((x + 8, 254, x + 9, 261), fill="#3a243b")
        dr.line((x + 8, 253, x + 10, 253), fill="#653845")
    for _ in range(76):
        x = RI(2, WIDTH - 2)
        dr.line((x, 233, x + RI(1, 8), 233), fill=PICK(["#c87e5b", "#8e4c48", "#e8a357"]))
    # 桥拱延伸到近景，石板尺寸保持与角色一致。
    steps = ref.crop((0, 237, 2152, 269)).resize((516, 11), Image.Resampling.LANCZOS)
    below = ref.crop((0, 269, 2152, 469)).resize((516, 86), Image.Resampling.LANCZOS)
    for ix in range(3):
        t = steps.copy() if ix % 2 == 1 else steps.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        b = below.copy() if ix % 2 == 1 else below.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        im.paste(t, (ix * 516, 265))
        im.paste(b, (ix * 516, 276))
    for i in range(240):
        x = RI(0, WIDTH)
        y = RI(267, 273)
        w = RI(1, 5)
        dr.line((x, y, x + w, y), fill=PICK(["#f7ae6c", "#46243d", "#973f40", "#d78a58"]))
    for i in range(53):
        x = RI(0, WIDTH)
        dr.line((x, 275, x + RI(3, 21), 275), fill=PICK(["#ffbb70", "#cf8059", "#6a343e"]))
    # 沿栏杆加上断续的枯藤和染金的叶片。
    for post in (15, 82, 371, 500, 651, 783, 913, 1098, 1206, 1315, 1508):
        pillar = ref.crop((334, 13, 411, 237)).resize((19, 55), Image.Resampling.LANCZOS)
        ar = np.array(pillar)
        ar[:, :, 3] = np.where(ar[:, :, 3] > 114, 255, 0)
        part = Image.fromarray(ar)
        if post in LANTERNS:
            dr.rectangle((post - 6, 227, post + 6, 264), fill="#2d1b31")
            dr.rectangle((post - 5, 232, post + 5, 259), fill="#45283a")
            dr.line((post - 5, 232, post - 5, 259), fill="#ad6150")
            dr.line((post + 4, 232, post + 4, 259), fill="#24192b")
        else:
            im.alpha_composite(part, (post - 9, 211))
        if post in [371, 1098]:
            continue
        for s in [-1, 1]:
            length = RI(20, 68)
            sag = RI(3, 11)
            last = (post, 230)
            for i in range(1, length, 2):
                x = post + i * s
                y = int(231 + sag * sin(pi * i / length) + 1.4 * sin(0.42 * i) + 0.33 * sin(1.61 * i))
                dr.line([last, (x, y)], fill="#2a172c")
                if RI(0, 5):
                    dy = RI(-2, 3)
                    c = PICK(["#3b1a33", "#712736", "#813235", "#b43a32", "#65213a"])
                    dr.polygon([(x, y), (x + s, y + dy), (x + 4 * s, y + dy - 2)], fill=c)
                    dr.point((x + 2 * s, y + dy - 1), fill=PICK(["#bd4535", "#d57339", "#57203b"]))
                last = (x, y)
    ar = np.float32(im)
    y, x = np.mgrid[:360, :WIDTH]
    dim = np.clip((y - 272) / 95, 0, 1) ** 0.77
    a = ar[:, :, :3]
    a[:] = a * (1 - 0.58 * dim)[..., None] + dim[..., None] * [3, 1, 10]
    a[y >= 276] += np.array([0.0, 1.0, 5.0])
    a[(y < 265) & (y != 233)] *= np.array([0.82, 0.78, 0.86])
    im = pixels(Image.fromarray(u8(ar)), 74)
    im.save(DEST / "causeway.png", optimize=True)
    return im


def lamp():
    im = image((66, 106))
    d = ImageDraw.Draw(im)

    # 铁灯、琉璃与灯罩分层，火焰和投光由场景实时控制。
    def line(p, col, w=1):
        d.line([(33 + x, 105 - h) for x, h in p], fill="#" + col, width=w)

    def box(x, z, x2, z2, col):
        d.rectangle((33 + x, 105 - z2, 33 + x2, 105 - z), fill="#" + col)

    def poly(p, col):
        d.polygon([(33 + x, 105 - h) for x, h in p], fill="#" + col)

    black = "180f21"
    shade = "29172a"
    gray = "462537"
    brass = "a6593c"
    copper = "743743"
    box(-5, 1, 5, 5, shade)
    for z, r, h, c in [
        (0, 7, 2, gray),
        (2, 6, 2, shade),
        (4, 5, 24, black),
        (5, 4, 22, gray),
        (9, 3, 19, shade),
        (30, 6, 4, black),
        (34, 7, 1, gray),
        (35, 8, 2, shade),
    ]:
        box(-r, z, r, z + h, c)
        line([(-r, z + h), (r, z + h)], copper)
    line([(-8, 37), (8, 37)], brass)
    line([(-3, 10), (-3, 28)], copper)
    poly([(0, 28), (-2, 25), (0, 20), (2, 25)], brass)
    box(-2, 38, 2, 61, black)
    line([(-1, 38), (-1, 60)], "904541")
    for s in [-1, 1]:
        line(
            [(0, 39), (4 * s, 47), (8 * s, 50), (9 * s, 53), (8 * s, 55), (6 * s, 55), (6 * s, 53)],
            black,
            2,
        )
        line([(0, 48), (3 * s, 55), (3 * s, 60), (2 * s, 60)], gray)
        line([(2 * s, 52), (6 * s, 57), (11 * s, 59), (13 * s, 63), (13 * s, 64)], black, 2)
        line([(1 * s, 49), (6 * s, 52)], copper)
    for z, r in [(39, 4), (46, 3), (57, 4), (59, 6), (61, 8), (62, 7)]:
        box(-r, z, r, z + 1, shade)
        line([(-r, z + 1), (r, z + 1)], brass if z >= 57 else copper)
    poly([(-6, 62), (-9, 78), (9, 78), (6, 62)], black)
    poly([(-5, 64), (-7, 77), (7, 77), (5, 64)], "d1562d")
    poly([(-4, 65), (-4, 75), (0, 78), (4, 75), (4, 65)], "ffbc45")
    for s in [-1, 1]:
        poly([(s * 4, 62), (s * 6, 64), (s * 4, 74), (s * 3, 76)], brass)
        line([(s * 4, 63), (s * 5, 72), (s * 2, 77), (0, 79)], shade)
        line([(s * 7, 64), (s * 9, 73), (s * 9, 78)], copper)
        line([(s * 7, 77), (s * 8, 77), (s * 8, 83)], black)
        line([(s * 7, 64), (s * 9, 66), (s * 10, 70)], black)
    poly([(-10, 78), (0, 89), (10, 78)], black)
    poly([(-8, 79), (0, 89), (0, 81)], gray)
    for i in [-1, 1]:
        line([(0, 88), (i * 3, 83), (i * 9, 79)], brass)
        line([(i * 10, 78), (i * 11, 83)], black)
    for z, r in [(78, 10), (80, 7), (87, 3), (90, 2)]:
        box(-r, z, r, z + 1, shade)
        line([(-r, z + 1), (r, z + 1)], copper)
    poly([(0, 100), (-2, 94), (0, 91), (2, 94)], black)
    d.point((33, 10), fill="#d67744")
    im.save(DEST / "lamp.png", optimize=True)


def foreground():
    fg = image((WIDTH, 360))
    dr = ImageDraw.Draw(fg)
    # 边缘的黑铁链与碎石，只压在桥洞下方。
    c = "#160f23"
    for x in [0, 460, 964, 1343, 1548]:
        z = 301 + RI(0, 26)
        for k in [-1, 1]:
            curve = []
            for i in range(140):
                u = i / 140
                py = z + int(71 * sin(u * 1.44))
                px = x + i * k
                curve.append((px, py))
                if i % 8 == 0:
                    dr.line((px, py, px + k * 6, py + 3), fill="#392037", width=3)
            dr.line(curve, fill="#130e21", width=2)
        dr.polygon([(x - 7, 360), (x - 6, z), (x + 3, z - 8), (x + 8, 360)], fill=c)
        dr.line((x - 6, z, x + 3, z - 8), fill="#844239", width=1)
        for j in range(15):
            length = RI(11, 74)
            h = RI(5, 31)
            s = PICK([-1, 1])
            y0 = RI(314, 355)
            pts = []
            for i in range(length):
                y = int(y0 - h * sin(4.8 * i / length + 0.1 * j) * i / length)
                px = int(x + s * i)
                if i > 0 and RI(0, 4) == 0:
                    q = PICK([-1, 1])
                    dr.polygon(
                        [
                            (px, y),
                            (px + 6 * s, y - 2 * q),
                            (px + 10 * s, y - 7 * q),
                            (px + 3 * s, y - 6 * q),
                        ],
                        fill=PICK([c, c, "#291328"]),
                    )
                pts.append((px, y))
            dr.line(pts, fill=c, width=1)
    fg.save(DEST / "thorns.png", optimize=True)


def halo():
    y, x = np.mgrid[-64:65, -64:65]
    r = np.hypot(x, y) / 64
    a = np.ones((129, 129, 4), dtype="float32") * 255
    a[:, :, 3] *= np.clip((0.62 * np.exp(-(r**2) * 8) + 0.38 * np.exp(-(r**2) * 44)) * (1 - r**3), 0, 1)
    Image.fromarray(u8(a)).save(DEST / "halo.png", optimize=True)


if __name__ == "__main__":
    sky_layer()
    skyline()
    railing()
    lamp()
    foreground()
    halo()
