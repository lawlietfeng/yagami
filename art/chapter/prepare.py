"""远景按原始像素网格缩放，保留少量横向视差空间。"""
from PIL import Image, ImageOps
from pathlib import Path
path=Path("game/chapter")
preview=Image.new('RGB',(500,250*5))
for i in range(1,6):
    im=Image.open(f'art/chapter/area{i}.png').convert('RGB')
    im=ImageOps.fit(im,(1100,540),method=Image.Resampling.LANCZOS,centering=(.5,.42))
    im=im.quantize(160,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
    im.save(path/f'area{i}.png')
    preview.paste(im.resize((500,250)),(0,(i-1)*250))
preview.save('output/第一章开发/五区远景.png')

rooms=[[1,3,None,None],[4,6,7,8],[9,11,12,13],[14,15,16,18],[19,20,21,22],[23,25,26,27],[28,None,None,None]]
for i,ids in enumerate(rooms,1):
    src=Path(f'art/chapter/set{i}.png')
    if not src.exists(): continue
    im=Image.open(src).convert('RGB')
    w,h=im.width//2,im.height//2
    for j,room in enumerate(ids):
        if room is None: continue
        x,y=j%2*w,j//2*h
        tile=im.crop((x+10,y+10,x+w-10,y+h-10))
        tile=ImageOps.fit(tile,(1100,540),method=Image.Resampling.LANCZOS,centering=(.5,.46))
        tile.quantize(144).save(path/f'room{room}.png')
im=Image.open('art/chapter/masonry.png').convert('RGB')
out=Image.new('RGB',(768,450))
points=[0,79,157,233,310,400]
for i in range(5):
    tile=im.crop((0,round(points[i]*im.height/400),im.width,round(points[i+1]*im.height/400)))
    out.paste(tile.resize((768,90),Image.Resampling.LANCZOS),(0,i*90))
out.quantize(200).save(path/'floor.png')
