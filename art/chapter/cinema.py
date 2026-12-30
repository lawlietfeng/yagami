"""分别裁切镜头和对话立绘，保留原图。"""
from PIL import Image,ImageOps
from pathlib import Path
dest=Path('game/chapter/cinema')
dest.mkdir(exist_ok=True)
proof=Image.new('RGB',(768,648))
for i in range(1,4):
 im=Image.open(f'art/chapter/story{i}.png').convert('RGB')
 for j in range(4):
  x=j%2*im.width//2
  y=j//2*im.height//2
  crop=im.crop((x+8,y+8,x+im.width//2-8,y+im.height//2-8))
  pic=ImageOps.fit(crop,(640,360) if i<3 else (460,472),centering=(.5,.45))
  pic.quantize(180).save(dest/f'{4*(i-1)+j}.png')
  proof.paste(pic.resize((192,108)),(j*192,(i-1)*108))
proof.crop((0,0,768,324)).save('/tmp/tide/story.jpg')
