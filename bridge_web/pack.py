"""从工程素材构建一个可直接打开的离线 HTML，不读写 Godot 导入目录。"""
# /// script
# requires-python = ">=3.11"
# dependencies = ["pillow>=10", "numpy>=1.26", "opencv-python-headless>=4.9"]
# ///
import base64
import io
import json
import re
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SRC = Path(__file__).resolve().parent
ROOT = SRC.parent
GAME = ROOT / "game"
DEST = ROOT / "output/暮色长桥/暮色长桥-V2.1.html"


def chapel():
    """移走参考图中的静态旅人，补全身后的石面和烛光。"""
    im = Image.open(ROOT / "art/references/桥头礼拜堂-操作视角-v2.png").convert("RGB")
    rect = 368, 480, 624, 688
    patch = im.crop(rect)
    mask = Image.new("L", patch.size)
    pen = ImageDraw.Draw(mask)

    def mark(coords):
        pen.polygon([(x - rect[0], y - rect[1]) for x, y in coords], 255)

    mark([(517,556),(519,549),(517,549),(523,543),(528,542),(533,544),(537,548),
          (537,554),(534,553),(533,558),(531,556),(530,561),(527,559),(526,569),
          (528,575),(527,588),(527,602),(530,609),(529,615),(526,616),(530,631),
          (532,641),(525,643),(521,646),(521,663),(534,667),(533,669),(516,669),
          (514,654),(513,643),(507,643),(503,651),(499,660),(499,664),(505,668),
          (505,669),(489,669),(489,664),(493,649),(495,643),(482,636),(498,615),
          (503,604),(505,593),(501,604),(498,606),(496,596),(494,591),(499,578),
          (504,566),(510,564),(514,559)])
    mark([(509,565),(504,580),(497,590),(492,592),(488,600),(480,608),(477,607),
          (481,599),(474,602),(462,606),(463,602),(449,600),(438,607),(428,611),
          (422,612),(430,601),(440,595),(453,592),(476,587),(489,583),(498,575)])
    mark([(521,612),(524,610),(532,616),(539,621),(557,632),(575,646),(580,651),
          (569,646),(547,632),(523,617)])
    fill = cv2.inpaint(np.array(patch), np.array(mask.filter(ImageFilter.MaxFilter(5))),
                       4, cv2.INPAINT_TELEA)
    clean = Image.fromarray(fill)
    mask.paste(0, (0, 0, *mask.size))
    mark([(412,617),(418,600),(440,588),(476,581),(496,580),(497,606),(476,616),
          (453,606),(430,618)])
    repair = clean.copy()
    repair.paste(clean.crop((16,0,239,208)).transpose(Image.Transpose.FLIP_LEFT_RIGHT),(32,0))
    clean.paste(repair, (0,0), mask.filter(ImageFilter.GaussianBlur(3.4)))
    im.paste(clean, rect)
    return im


def read(path):
    return json.loads(path.read_text())


def actor_sheet():
    """仅收录实际要播放的双向动作。每帧带衣领、握点和刃尖，坐标原点为脚底。"""
    size = 3072
    sheet = Image.new("RGBA", (size, 4096))
    x, y, height = 1, 1, 0
    clips = {}

    def add(frame, pivot, pin, blade):
        nonlocal x, y, height
        box = frame.getbbox()
        assert box
        tile = frame.crop(box)
        w, h = tile.size
        if x + w + 1 > size:
            x, y, height = 1, y + height + 2, 0
        assert y + h < 4096
        sheet.paste(tile, (x, y))
        data = [x, y, w, h, box[0]-pivot[0], box[1]-pivot[1]]
        x += w + 2
        height = max(height, h)
        return data + [round(v, 1) for v in pin + blade]

    def take(folder, prefix, keys):
        base = GAME / folder
        info = read(base / 'clips.json')
        path = base / 'sockets.json'
        locs = read(path) if path.exists() else {}
        src = Image.open(base / 'traveller.png').convert("RGBA")
        n, c = info['columns'], info['cell']
        for name in keys.split():
            for face in ('_r', '_l'):
                key = name + face
                clip = info['clips'][key]
                track = []
                for i, pin in enumerate(clip['pins']):
                    k = clip['first'] + i
                    l, t = k % n * c, k // n * c
                    tile = src.crop((l,t,l+c,t+c))
                    blade = []
                    if key in locs:
                        blade = [locs[key][i][j] for j in (0,1,3,4)]
                    track.append(add(tile, info['origin'], pin, blade))
                assert len(track) == clip['count']
                clips[prefix + key.replace('armed_', '')] = track

    take('actors/traveller/sword', 's_', 'armed_idle armed_jump armed_leap armed_land')
    take('run_trial/armed', 's_', 'armed_run')
    take(SRC / 'action', '', 's_cross s_diagonal s_lift s_rise s_level s_fall s_duck s_rush0 '
         's_cross_step s_diagonal_step s_lift_step s_raise s_turn2 s_turn3 '
         's_open s_chase s_change s_crouch s_plunge s_pierce '
         'w_idle w_cast w_reel w_air w_low w_run w_jump w_leap w_land w_crouch '
         'w_retreat w_wound w_down mist thread grip swing')
    take('chapter/movement/old', '', 'retreat')
    take('battle/reaction/old', '', 'wound down')
    sentinel = read(GAME / 'battle/sentinel.json')
    src = Image.open(GAME / 'battle/sentinel.png').convert('RGBA')
    for name in ('idle', 'walk', 'alert', 'slash', 'stab', 'hurt', 'fall'):
        first, count = sentinel['clips'][name]
        for face in ('_r', '_l'):
            track = []
            for i in range(first, first+count):
                k = i + (sentinel['opposite'] if face == '_l' else 0)
                l, t = k % 16 * 160, k // 16 * 104
                blade = list(sentinel['blade'][i])
                if face == '_l':
                    blade[0] *= -1
                    blade[2] *= -1
                track.append(add(src.crop((l,t,l+160,t+104)), [80,96], [0,0], blade))
            clips['g_' + name + face] = track
    attack = Image.open(SRC / 'action/impact.png').convert('RGBA')
    for face, offset in [('_r', 0), ('_l', 38)]:
        for name, start, count in [('air', 0, 24), ('land', 24, 14)]:
            track = []
            for i in range(start + offset, start + offset + count):
                l, t = i % 10 * 160, i // 10 * 120
                track.append(add(attack.crop((l,t,l+160,t+120)), [80,104], [0,0], []))
            clips['g_' + name + face] = track
    return sheet.crop((0, 0, size, y + height + 1)), clips


def encode(data, kind):
    return "data:" + kind + ";base64," + base64.b64encode(data).decode('ascii')


def assets():
    sheet, clips = actor_sheet()
    art = {}

    def append(key, im, quality=0):
        buf = io.BytesIO()
        im.save(buf, 'WEBP', lossless=not quality, quality=quality or 75, method=4)
        art[key] = encode(buf.getvalue(), 'image/webp')

    append('actors', sheet)
    append('chapel', chapel(), 94)
    for key in ('eclipse','clouds','city0','city1','cathedral','causeway','lamp','boughs'):
        append(key, Image.open(GAME / f"stage/{key}.png").convert("RGBA"), 92 if key=='eclipse' else 0)
    for key in ('room1','room3','room6','floor','fauna'):
        im = Image.open(GAME / f"chapter/{key}.png").convert('RGBA')
        append(key, im, 92 if key.startswith('room') else 0)
    for key, num in {'altar':2, 'door':1,'winch':7,'pillar':6}.items():
        append(key, Image.open(GAME / f"chapter/props/{num}.png").convert('RGBA'))
    audio = {k: encode((GAME / f"battle/{k}.wav").read_bytes(), "audio/wav")
             for k in "alert break cut down hurt pickup soul strike swing".split()}
    return {'art':art, 'audio':audio, 'clips':clips}


def main():
    data = json.dumps(assets(), ensure_ascii=False, separators=(',',':'))
    parts = []
    for name in ('rules', 'combat', 'game', 'paint', 'play'):
        code = (SRC / f'{name}.mjs').read_text()
        # 文件内联后共用模块作用域，file 协议下不触发跨域加载。
        code = re.sub(r'^import .*? from .*?$|^export ', '', code, flags=re.MULTILINE)
        assert '</script' not in code.lower()
        parts.append(code)
    page = (SRC / 'shell.html').read_text()
    page = page.replace('/* 样式 */', (SRC / 'ui.css').read_text())
    page = page.replace('/* 资源 */', 'const bundle=' + data + ';')
    page = page.replace('/* 运行 */', '\n'.join(parts))
    DEST.parent.mkdir(parents=True, exist_ok=True)
    tmp = DEST.with_suffix('.tmp')
    tmp.write_text(page)
    tmp.replace(DEST)
    print(f'{DEST}   {DEST.stat().st_size / (1024**2):.2f} MiB')


if __name__ == '__main__':
    main()
