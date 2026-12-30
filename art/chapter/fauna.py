"""暮翼蝠的翼指带动翼膜，吊索蛛八足依次屈伸，按原像素网格逐帧绘制。"""
from math import cos, sin, tau
from pathlib import Path
from PIL import Image, ImageDraw, ImageOps
dest=Path("game/chapter")
ink="#120f23"
def poly(pts,*colors):
    pts=[(round(x),round(y)) for x,y in pts]
    d.polygon(pts,fill=colors[0],outline=colors[1] if len(colors)>1 else None)
def line(pts,c,w=1):
    d.line([(round(x),round(y)) for x,y in pts],c,w)
def oval(x,y,w,h,c,o=ink):
    d.ellipse((round(x-w),round(y-h),round(x+w),round(y+h)),c,o)
def bat(t,fold):
    y=33+2*cos(t)
    for s in [-1,1]:
        def p(x,h): return (40+x*s,y+h)
        f=cos(t)
        elbow=p(8,-6-5*f)
        wrist=p(13 if fold else 18+3*sin(t),-16 if fold else -8-12*f)
        tips=[p(10,-30),p(10,-17),p(5,-11),p(2,4)] if fold else [p(36,-5-22*f),p(29,6-18*f),p(19,9-12*f),p(9,11-7*f)]
        for i in range(3):
            a,b=tips[i:i+2]
            m=((a[0]+b[0]+wrist[0]*.6)/2.6,(a[1]+b[1]+wrist[1]*.6)/2.6)
            poly([wrist,a,m,b,elbow,p(2,1)],['#6f284f','#ab3857','#662241'][i],ink)
            poly([wrist,((a[0]+m[0])/2,(a[1]+m[1])/2),m],['#a74664','#ec6c67','#ac4057'][i])
            line([wrist,a],"#382345",2)
            line([wrist,(a[0]-s,a[1]-1)],"#846090")
        line([p(1,0),elbow,wrist,tips[0]],ink,3)
        line([p(1,-1),elbow,wrist,tips[0]],"#a496cc")
        line([wrist,(wrist[0]+s,wrist[1]-3)],"#ffcb95")
        poly([p(1,7),p(5,14),p(5,4)],"#3e2848",ink)
    oval(40,y,7,10,"#352640")
    oval(40,y+2,4,7,"#644059")
    for s in [-1,1]:
        poly([p(1,-4),p(9,-15),p(6,-2)],"#9e5062",ink)
        line([p(5,-4),p(8,-13)],"#ffc27d")
    oval(40,y-3,7,6,"#262037")
    for s in [-1,1]:
        line([p(5,-6),p(2,-4)],"#fd7741",2)
        line([p(4,-5),p(2,-4)],"#fff4b8")
        line([p(3,0),p(3,3)],"#f3b889")
    poly([(38,y+4),(40,y+2),(42,y+4),(40,y+7)],"#ffb051")
def spider(t,fold):
    x,y=40,32
    for s in [-1,1]:
        for k in range(4):
            a=cos(t+k*1.4+s)*3
            j=(x+s*(12+k*2),y-16+k*7+a)
            m=(x+s*(20+k*3),y-21+k*9+a)
            tip=(x+s*(15+k*3),y-5+k*9+a)
            for o,w in [(ink,5),("#82504d",3),("#e49760",1)]:
                line([(x,y),j,m,tip],o,w)
            oval(*m,2,2,"#f2ac54")
            line([m,tip],ink,2)
    oval(40,26,14,17,"#37233e")
    oval(38,24,11,13,"#623453")
    for s in [-1,1]:
        for k in range(3):
            line([(40+s*10,17+k*5),(40,23+k*5)],"#b36c59",2)
    poly([(40,12),(45,20),(40,28),(35,20)],"#dd774e",ink)
    oval(40,20,2,4,"#ffda80")
    oval(40,39,11,9,"#201a30")
    for s in [-1,1]:
        for k in range(3):
            oval(40+s*(2+k*3),39-k,1,2,"#ff8851",None)
        poly([(40+s*4,43),(40+s*9,42),(40+s*4,51)],"#f4c38d",ink)
sheet=Image.new("RGBA",(80*12,64*4))
for row in range(4):
    for i in range(12):
        im=Image.new("RGBA",(80,64)); d=ImageDraw.Draw(im)
        (bat if row<2 else spider)(i*tau/12,row%2)
        sheet.paste(im,(i*80,row*64))
sheet.save(dest/"fauna.png")
