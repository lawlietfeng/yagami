"""分割远景前方的静态道具。洋红底只用来生成透明通道。"""
from PIL import Image
from pathlib import Path
im=Image.open('art/chapter/props.png').convert('RGBA')
dest=Path('game/chapter/props')
dest.mkdir(exist_ok=True)
for i,(l,t,r,b,w) in enumerate([(18,4,147,200,101),(164,3,300,201,106),(309,19,457,203,81),(464,22,618,201,128),(3,251,199,370,115),(216,215,309,391,68),(330,214,452,398,68),(463,220,618,380,62)]):
    tile=im.crop(tuple(round(v*im.width/620) for v in (l,t,r,b)))
    px=tile.load()
    for y in range(tile.height):
        for x in range(tile.width):
            a,g,c,_=px[x,y]
            if min(a,c)>g*1.35+43:
                px[x,y]=(0,0,0,0)
    tile=tile.crop(tile.getbbox())
    tile=tile.resize((w,round(w*tile.height/tile.width)),Image.Resampling.LANCZOS)
    tile.putalpha(tile.getchannel('A').point(lambda v:255 if v>130 else 0))
    tile.save(dest/f'{i}.png')
