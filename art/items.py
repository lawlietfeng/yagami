from stage import *
from actor import *
from foes import aqua,violet,blood,bone
def portal(a,x,y,p,wide=False):
    for j,k in enumerate([0,4,1,3,2,4,0,1,3,0]):
        a.poly(arch(x,y-64+j,49-2*j,64-j),p[k])
    for i in range(5):
        a.line([(x-15+i*7,y-1),(x-15+i*7,y-34),(x,y-54)],p[1])
    for s in [-1,1]:
        column(a,x+s*22,y-44,y,4,p)
        for j in range(3):
            a.box(x+s*22-4+j,y-48-j*4,9-j*2,6,p[2])
            a.box(x+s*22-4+j,y-48-j*4,1,4,p[5])
        diamond(a,x+s*22,y-58,2,6,GOLD[4])
        a.line([(x+s*24,y-41),(x+s*19,y-51),(x+s*12,y-56),(x,y-66)],GOLD[3],2)
        a.box(x+s*24-6,y-5,12,5,p[1]);a.box(x+s*24-6,y-5,12,1,p[5])
    for j in range(3):
        a.box(x-22+j*2,y-2*j-2,45-j*4,2,p[1]);a.box(x-22+j*2,y-2*j-2,45-j*4,1,p[4])
    diamond(a,x,y-62,5,9,GOLD[1]);diamond(a,x,y-62,4,7,GOLD[4]);diamond(a,x,y-62,2,4,GOLD[1])
def shrine(a,x,y,p):
    for s in [-1,1]:
        for j in range(6):
            dx=21-j*2; dy=-58+j*5
            pts=[(x,y-26),(x+s*11,y-35),(x+s*dx,y+dy),(x+s*(dx-1),y+dy+7),(x+s*8,y-22+j)]
            a.poly(pts,p[2]);a.line(pts[1:4],p[5])
            a.line([(x+s*6,y-30+j*2),(x+s*dx,y+dy)],p[4])
            a.p(x+s*dx,y+dy,p[7])
        a.line([(x+s*6,y-12),(x+s*16,y-22),(x+s*17,y-34)],GOLD[3],2)
        star(a,x+s*17,y-34,2,GOLD[5])
    a.circle(x,y-37,16,GOLD[4],False)
    a.circle(x,y-37,14,GOLD[2],False)
    for j in range(8):
        x1=round(x+cos(j*PI/4)*16);y1=round(y-37+sin(j*PI/4)*16)
        diamond(a,x1,y1,2,3,GOLD[1]);diamond(a,x1,y1,1,2,GOLD[5])
    for j in range(4):
        w=[20,16,10,8][j]
        a.box(x-w,y-3-j*4,w*2+1,4,p[1])
        a.box(x-w,y-4-j*4,w*2+1,1,p[5]);a.box(x-w+1,y-3-j*4,w*2-1,1,p[3])
    a.box(x-6,y-22,13,7,p[2]);bracket(a,x,y-23,7,GOLD)
    diamond(a,x,y-11,3,5,GOLD[4]);diamond(a,x,y-11,1,3,'51fff3')
def crystal(a,x,y,p):
    diamond(a,x,y,8,14,p[1]);diamond(a,x,y,6,12,p[3])
    diamond(a,x,y,5,10,p[5])
    a.poly([(x-5,y),(x,y-11),(x-2,y),(x,y+10)],p[7])
    a.poly([(x-3,y),(x+5,y),(x,y+10)],p[4])
    a.line([(x,y-11),(x+2,y-1),(x,y+10)],p[6])
    a.p(x+1,y-2,p[7]);star(a,x-3,y-4,1,p[7])
def flask(a,x,y,p):
    a.oval(x,y-5,6,5,p[0]);a.box(x-3,y-13,7,8,p[0])
    a.oval(x,y-5,5,4,p[4]);a.box(x-2,y-12,5,4,p[3])
    a.oval(x-1,y-5,3,3,p[5])
    a.box(x-3,y-12,7,2,GOLD[3]);a.box(x-3,y-12,6,1,GOLD[5])
    a.box(x-1,y-15,3,3,GOLD[3]);a.box(x-3,y-7,2,3,'ffffce')
    a.box(x-2,y-2,6,1,p[2])
def magic(a,x,y,p,j):
    for side in [-1,1]:
        for i in range(3):
            z=round(4*sin(i*2+j*1.7))
            a.line([(x,y),(x-8-i*3,y+side*(i+1)+z*.5),(x-16-i*5,y+side*i+z)],p[4-i],3-i)
    a.circle(x,y,6,p[3]);a.circle(x,y,5,p[5]);a.circle(x-1,y,3,p[6]);a.circle(x+1,y-1,2,'fffef9')
    star(a,x+2,y-1,5,'f5ffed')
def flame(a,x,y,p,j):
    rng=random.Random(j+200)
    for t in range(7):
        xx=x+t-3
        h=rng.randint(7,15)-abs(t-3)*2
        a.line([(xx,y),(xx-1,y-4),(xx+rng.randint(-2,2),y-h)],p[3+t%2],2)
    for t in range(3):
        xx=x+t-1
        a.line([(xx,y-1),(xx-1,y-4),(xx+rng.randint(-2,2),y-rng.randint(5,10))],p[6],2)
    a.oval(x,y-2,2,2,p[7])
    a.box(x+round(3*sin(j)),y-17,1,2,p[5]);a.p(x+3,y-11,p[6])
def jewel(a,x,y,r,p):
    a.oval(x,y,r,r+2,p[0]);a.oval(x,y-1,r-1,r,p[2])
    a.oval(x,y-1,r-2,r-1,p[3])
    a.poly([(x-r+3,y+2),(x-r+2,y-2),(x-r+5,y-r+2),(x+2,y-r+2),(x+r-2,y-2),(x+r-4,y+3),(x,y+r-1)],p[4])
    a.poly([(x-r+3,y+2),(x-r+2,y-2),(x-r+5,y-r+2),(x+2,y-r+2),(x-2,y-1)],p[5])
    a.poly([(x-2,y-1),(x+r-2,y-2),(x+r-4,y+3),(x,y+r-1)],p[3])
    a.line([(x-r+4,y+4),(x,y+r-2),(x+r-3,y+2)],p[6])
    a.line([(x-r+3,y-2),(x-r+5,y-r+3),(x+2,y-r+3)],p[7])
    star(a,x-3,y-3,1,'fffefa')
def hud(a,x,y):
    p=GOLD
    for rx,ry,w,h in [(20,2,103,11),(20,13,86,8)]:
        xx=x+rx;yy=y+ry
        for j,c in enumerate([p[0],p[3],p[1],'09091c']):
            a.poly([(xx,yy+j),(xx+w-j,yy+j),(xx+w-h+j-1,yy+h-j-1),(xx,yy+h-j-1)],c)
        a.box(xx,yy+1,w-2,1,p[5])
    x+=14;y+=11
    for s in [-1,1]:
        for j in range(4):
            dx=s*(12+j*2);dy=-8+j*5
            a.line([(x+s*5,y+dy+1),(x+dx,y+dy-2),(x+dx+s,y+dy-5)],p[0],3)
            a.line([(x+s*5,y+dy+1),(x+dx,y+dy-2),(x+dx+s,y+dy-5)],p[4])
    a.oval(x,y,12,12,p[0]);a.circle(x,y,11,p[4]);a.circle(x,y,10,p[1])
    diamond(a,x,y,13,15,p[1]);diamond(a,x,y,12,14,p[5])
    diamond(a,x,y,11,13,p[2])
    jewel(a,x,y,9,blood)
    for u,v in [(-11,0),(11,0),(0,-12),(0,12)]:star(a,x+u,y+v,1,p[6])
if __name__=='__main__':
    seeded(220)
    obj=Art(512,256)
    for i,p in enumerate([armor,aqua,bone]):
        portal(obj,32+i*64,76,p)
    shrine(obj,224,76,armor)
    for i,p in enumerate([aqua,violet,blood,bone]):
        crystal(obj,276+i*24,24,p)
        flask(obj,276+i*24,66,p)
    for i in range(6):
        for j,p in enumerate([blood,aqua,violet,bone]):
            magic(obj,36+i*50,95+j*22,p,i)
        for j,p in enumerate([blood,aqua]):
            flame(obj,342+i*23,103+j*32,p,i)
    hud(obj,6,195)
    for i,p in enumerate([blood,aqua,violet,bone]):
        jewel(obj,172+i*32,206,10,p)
    obj.save('items')
    obj.im.resize((1024,512),Image.Resampling.NEAREST).save('/tmp/yagami-obj.png')
