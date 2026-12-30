from PIL import Image, ImageDraw, ImageColor
import math, random, os, json, functools
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
ASSETS=ROOT/"assets"
ASSETS.mkdir(exist_ok=True)
ROOMS=json.loads((ROOT/"src"/"rooms.json").read_text())
PI=math.pi
TAU=math.tau
sin,cos=math.sin,math.cos
rnd=random.Random(8192)
ri=rnd.randint
choice=rnd.choice
def xy(x,y): return (round(x),round(y))
@functools.lru_cache(maxsize=16384)
def rgb(c):
    if isinstance(c,str):return ImageColor.getrgb('#'+c.removeprefix('#'))
    return c
def mix(a,b,t):
    t=max(0,min(t,1))
    return tuple(round(aa*(1-t)+bb*t) for aa,bb in zip(rgb(a),rgb(b)))
def shift(c,k):
    return tuple(max(0,min(255,v+k)) for v in rgb(c))
def ramp(colors,t):
    t=min(max(0,t),.99999)*(len(colors)-1)
    return mix(colors[int(t)],colors[int(t)+1],t%1)
class Art:
    def __init__(self,w=320,h=192,bg=None):
        self.w,self.h=w,h
        self.im=Image.new('RGBA',(w,h),rgb(bg) if bg else None)
        self.d=ImageDraw.Draw(self.im)
    def p(self,x,y,c):
        self.d.point(xy(x,y),rgb(c))
    def box(self,x,y,w,h,c):
        if w<1 or h<1:return
        x,y=xy(x,y)
        self.d.rectangle((x,y,x+round(w)-1,y+round(h)-1),rgb(c))
    def line(self,coord,c,w=1):
        self.d.line([xy(*p) for p in coord],rgb(c),width=w)
    def poly(self,coord,c):
        self.d.polygon([xy(*p) for p in coord],rgb(c))
    def oval(self,x,y,rx,ry,c,fill=True,width=1):
        bbox=(*xy(x-rx,y-ry),*xy(x+rx,y+ry))
        if fill:self.d.ellipse(bbox,rgb(c))
        else:self.d.ellipse(bbox,None,rgb(c),width=width)
    def circle(self,x,y,r,c,fill=True,width=1):
        self.oval(x,y,r,r,c,fill,width)
    def glow(self,x,y,r,c,alpha=.5,sy=1,steps=0):
        patch=Art(r*2+1,r*2+1)
        for i in range(r,0,-1):
            a=round(alpha*255*(1-i/r)**2)
            if steps:a=round(a/steps)*steps
            patch.oval(r,r,i,i*sy,(*rgb(c)[:3],a))
        self.im.alpha_composite(patch.im,xy(x-r,y-r))
    def paste(self,a,x,y):
        self.im.alpha_composite(a.im if isinstance(a,Art) else a,xy(x,y))
    def grad(self,y0,y1,colors,step=1):
        for y in range(y0,y1,step):
            self.box(0,y,self.w,min(step,y1-y),ramp(colors,(y-y0)/(y1-y0)))
    def save(self,name,opt=True):
        im=self.im
        if im.getextrema()[3][0]==255: im=im.convert('RGB')
        im.save(ASSETS/(name+'.png'),optimize=opt)
def star(a,x,y,s,c):
    a.box(x-s,y,2*s+1,1,c)
    a.box(x,y-s,1,2*s+1,c)
    if s>2:a.circle(x,y,1,c)
def arch(x,y,w,h):
    return [(x-w/2,y+h),(x-w/2,y+round(h*.35)),(x-w*.46,y+h*.24),(x-w*.35,y+h*.15),(x-w*.2,y+h*.07),(x,y),(x+w*.2,y+h*.07),(x+w*.35,y+h*.15),(x+w*.46,y+h*.24),(x+w/2,y+h*.35),(x+w/2,y+h)]
def diamond(a,x,y,rx,ry,c,fill=True):
    points=[(x-rx,y),(x,y-ry),(x+rx,y),(x,y+ry),(x-rx,y)]
    if fill:a.poly(points,c)
    else:a.line(points,c)
def seeded(seed):rnd.seed(seed)
def jitter(c,x):return shift(c,ri(-x,x))
