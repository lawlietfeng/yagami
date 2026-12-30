"""生成试玩界面文字贴图，离线网页不依赖浏览器系统字体。"""

import json
import string
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

out = Path(__file__).resolve().parents[2] / "game/battle"
chars = set(string.ascii_letters + string.digits + " /+·%")
for file in out.glob("*.gd"):
    chars.update(c for c in file.read_text() if ord(c) > 255)
im = Image.new("RGBA", (44 * 24, 48 * ((len(chars) + 23) // 24)))
draw = ImageDraw.Draw(im)
font = ImageFont.truetype("/System/Library/Fonts/STHeiti Medium.ttc", 36)
metrics = {}
for i, c in enumerate(sorted(chars)):
    draw.text((i % 24 * 44 + 1, i // 24 * 48 + 4), c, font=font, fill="white")
    metrics[c] = [i, round(font.getlength(c)) + 1]
im.save(out / "letters.png")
(out / "letters.json").write_text(json.dumps(metrics, ensure_ascii=False) + "\n")
