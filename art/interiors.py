from common import *
from stage import *
from outdoors import night, mountains,city
def spokes(a,x,y,r,n,c,width=1,offset=0,inner=0):
    for j in range(n):
        ang=j*TAU/n+offset
        a.line([(x+inner*cos(ang),y+inner*sin(ang)),(x+r*cos(ang),y+r*sin(ang))],c,width)
def cog(a,x,y,r,p,phase=0):
    n=int(r*.68)+4
    for j in range(n):
        th=j*TAU/n+phase
        for i,c in [(2,p[0]),(0,p[4])]:
            a.line([(x+(r-4)*cos(th),y+i+(r-4)*sin(th)),(x+(r+3)*cos(th),y+i+(r+3)*sin(th))],c,4)
    a.circle(x,y+2,r,p[0],False,7)
    a.circle(x,y,r,p[3],False,6);a.circle(x,y,r,p[5],False)
    a.circle(x,y,r-4,p[2],False);a.circle(x,y,r-6,p[4],False)
    for i,c in [(3,p[0]),(0,p[4])]:
        spokes(a,x,y+i,r-4,8,c,4,phase)
    spokes(a,x,y,r-4,8,p[2],1,phase)
    a.circle(x,y,8,p[0]);a.circle(x,y-1,7,p[4])
    a.circle(x,y-1,6,p[2]);a.circle(x,y-1,3,p[5]);a.circle(x,y-1,2,p[3])
def horloge(a,x,y,r,p):
    a.circle(x,y,r,p[1])
    for idx,shade in enumerate([5,3,1,2,3,5,1,3,4,2,1,4]):
        a.circle(x,y,r-idx,p[shade],False)
    a.circle(x,y,r-12,'78383b')
    a.circle(x,y,r-16,'b15a3b')
    a.circle(x,y,r-20,'ec9a4c')
    a.glow(x,y,r,'ffdc77',.7)
    for j in range(5):
        a.circle(x,y,r-24-j*6,p[2],False)
    spokes(a,x,y,r-8,60,p[1],1,0,r-11)
    spokes(a,x,y,r-8,12,p[1],3,0,r-20)
    spokes(a,x,y,r-20,12,p[3])
    for xx,yy in [(x-r*.57,y-r*.58),(x+r*.2,y-r*.45)]:
        a.line([(x,y),(xx,yy)],p[0],4)
    a.circle(x,y,5,p[1]);a.circle(x,y,2,GOLD[4])
def rose(a,x,y,r,p,g):
    a.circle(x,y,r+6,p[0])
    for j in range(5):
        a.circle(x,y,r+6-j,p[[4,1,3,5,2][j]],False)
    a.circle(x,y,r,g[0])
    for i in range(12):
        th=i*PI/6
        for s in [-1,1]:
            pts=[]
            for dr,dd in [(.12,.0),(.47,.07),(.72,.23),(.87,.2),(.77,.09),(.62,0)]:
                pts.append((x+cos(th+s*dd)*r*dr,y+sin(th+s*dd)*r*dr))
            a.poly(pts,g[1 if i%2 else 2]);a.line(pts,p[1])
        xx=x+cos(th)*r*.76; yy=y+sin(th)*r*.76
        a.circle(xx,yy,r*.14,p[1]);a.circle(xx,yy,r*.11,g[2 if i%2 else 4])
        a.circle(xx,yy,r*.067,g[3])
        a.line([(x+cos(th)*r*.27,y+sin(th)*r*.27),(x+cos(th)*r*.59,y+sin(th)*r*.59)],g[3])
    for j in [1,2,4]:a.circle(x,y,r-j,p[1],False)
    a.circle(x,y,r*.31,p[1]);a.circle(x,y,r*.27,g[4])
    a.circle(x,y,r*.20,g[2]);spokes(a,x,y,r*.30,8,p[1])
    a.circle(x,y,3,g[3])
    a.glow(x,y,r+10,g[2],.35)
def window(a,x,y,w,h,p,g):
    for extra,idx in [(12,1),(9,4),(7,2),(4,3),(2,0)]:
        a.poly(arch(x,y-extra,w+extra*1.5,h+extra),p[idx])
    a.poly(arch(x,y,w,h),g[0])
    for j in range(-1,2):
        xx=x+j*round(w*.303);yy=y+round(h*.19)+abs(j)*7
        pts=arch(xx,yy,w*.268,h-(yy-y))
        a.poly(pts,g[1 if j==0 else 2]);a.line(pts,p[1])
        for i in range(yy+9,y+h,7):
            diamond(a,xx,i,max(1,w*.10),4,g[3 if ri(0,6)==0 else 4],False)
            if i%3==0:a.p(xx,i,g[3])
        a.box(xx,y+int(h*.4),1,round(h*.60),g[1])
        a.box(xx-1,y+h-12,3,10,g[0])
    for i in range(y+round(h*.43),y+h,15):
        a.box(x-w/2,i,w,1,p[2])
    a.box(x-w/2-4,y+h,w+9,5,p[1])
    a.box(x-w/2-4,y+h,w+9,1,p[4])
    a.circle(x,y+round(h*.175),w*.23,p[1])
    a.circle(x,y+round(h*.175),w*.17,g[2])
    a.circle(x,y+round(h*.175),w*.11,g[3])
    spokes(a,x,y+round(h*.175),w*.2,6,p[1])
    a.glow(x,y+h//2,w+14,g[2],.24)
def shelves(a,x,w,p):
    colors='332539 495166 33425a 3b2845 294351 813745 64506a 694553 665244 292644'.split()
    a.box(x,0,w,156,p[0])
    for j in range(10):
        yy=j*16+12
        xx=x+3
        while xx<x+w-4:
            bw=ri(2,4)
            h=ri(7,13)
            c=choice(colors)
            a.box(xx,yy-h,bw,h,c);a.box(xx,yy-h,1,h,mix(c,p[0],.34))
            a.box(xx+1,yy-h+1,bw-1,1,mix(c,GOLD[4],.5))
            if ri(0,4)==0:a.box(xx,yy-4,bw,1,GOLD[3])
            xx+=bw+ri(0,1)
        a.box(x,yy,w,3,p[2]);a.box(x,yy,w,1,p[4])
    a.box(x,0,3,156,p[1]);a.box(x+1,0,1,156,GOLD[3])
def chapel(a,t):
    p=stone(t)
    g={'chapel':'151e53 304494 4196c7 f5de9b a99dcc','gallery':'251751 4d378a a44686 fed592 de817f',
       'library':'211e41 633166 bf5e50 ffd596 d9885f','stars':'101843 254077 4485aa c5ffff 81bcaf',
       'gate':'17233a 17405b 2386a4 fff7bf 60e1e0','gears':'211334 683141 c16b43 ffecad f2a76b',
       'clock':'211334 683141 c16b43 ffecad f2a76b'}[t].split()
    for y in range(-6,162,9):
        for x in range(-21 if y%2 else 0,a.w,21):stoneblock(a,x,y,22,10,p,choice([1,1,2]),False)
    if t in ('chapel','gallery','library'):
        for x in range(48,a.w,96):
            if t=='library':
                shelves(a,x-47,94,p)
                if x%192==48:continue
            window(a,x,13 if t!='library' else 29,46,115 if t!='library' else 84,p,g)
        if t=='chapel':
            rose(a,144,54,36,p,g)
            rose(a,336,54,36,p,g)
        for x in range(0,a.w+1,96):
            column(a,x,19,156,9,p)
            for s in [-1,1]:
                for k,b in enumerate([4,1,2,1,3]):
                    a.line([(x+10*s,43-k*2),(x+14*s,29-k*2),(x+23*s,18-k*2),(x+44*s,1-k*2)],p[b],2)
            if t=='gallery':flag(a,x,33,11,72,2)
        if t=='library':
            for x in [63,317]:
                a.line([(x,151),(x+21,49)],p[1],3);a.line([(x+16,151),(x+37,49)],p[1],3)
                for y in range(9):
                    a.box(x+y*2,148-y*11,17,2,p[3])
    if t=='stars':
        night(a,'night',(0,0,0))
        for x in [70,217,363]:
            a.circle(x,69,58,g[2],False)
            for r in [22,33,48,53]:a.circle(x,69,r,g[1],False)
            for i in range(12):
                th=i*PI/6+.26
                a.circle(x+cos(th)*46,69+sin(th)*46,3 if i%3 else 5,g[4])
            a.oval(x,69,70,23,g[2],False)
            a.oval(x,69,28,68,g[2],False)
            a.circle(x,69,8,g[3]);a.glow(x,69,39,g[3],.62)
        for x in range(0,a.w+10,146):column(a,x,-14,156,12,p)
        rails(a,p)
    if t in ('clock','gears'):
        for x in range(53,a.w+51,100):
            window(a,x,12,53,123,p,g)
        for x,y,r in [(5,58,39),(66,107,32),(103,24,50),(169,72,25),(216,122,39),(262,34,54),(333,94,34),(388,137,31),(406,54,42)]:
            cog(a,x,y,r,p,rnd.random())
        if t=='clock':
            horloge(a,127,62,63,p);horloge(a,333,62,63,p)
        for x in range(5,a.w+6,97):
            column(a,x,-5,156,6,p);chain(a,x+15,-8,x+15,149,0,p[1],p[5])
    if t=='gate':
        for x in [52,341]:window(a,x,14,47,124,p,g)
        for x in [95,293]:column(a,x,-9,156,10,p)
        rose(a,196,63,64,p,g)
        for x in [115,272]:flag(a,x,16,12,90,1)
    for xx in range(11,a.w,48):
        for k in range(ri(2,5)):
            x=xx+ri(-7,7);y=ri(128,153)
            a.box(x-1,y,3,156-y,GOLD[2]);a.box(x,y,1,156-y,GOLD[4]);a.box(x,y-4,1,4,'ffd975')
            a.glow(x,y-3,13,'ff933c',.52)
    # 空气透视，角色留在最清晰的一层
    mist=Art(a.w,a.h)
    for y in range(157):
        v=.17+.46*max(0,(y-76)/80)+max(0,.24-y/120)
        mist.box(0,y,a.w,1,(*rgb('0b0a1e'),int(255*v)))
    a.paste(mist,0,0)
def caverns(a,t):
    p=stone(t); warm=t in ('lava','forge')
    g=('150b20 3a152d 772338 e1492c f59036 ffd469 fffc99' if warm else '050d22 0b2235 0d3c54 16627a 2d9d9c 60d8bc bdffed').split()
    a.grad(0,144,g[:5],3)
    for j in range(3):
        mountains(a,48+26*j,36,mix(g[0],g[2],j*.23+.23),g[2])
    for j in range(54):
        x=ri(0,a.w)
        a.poly([(x-17,-2),(x+19,-4),(x+ri(-5,5),ri(21,81))],choice(g[:2]))
    for x in range(0,a.w,73):
        xx=x+ri(8,38)
        for j in range(9):
            u=xx+ri(-12,12)
            y=ri(1,48)
            a.box(u,y,ri(1,6),138-y,g[ri(2,4)])
            for k in range(8):
                a.box(u,ri(40,133),1,ri(2,8),g[5])
        a.glow(xx,83,62,g[3],.5)
    for x in range(0,a.w+72,72):
        a.box(x-11,0,22,140,p[1])
        for k,idx in enumerate([0,3,1,2,1,4,1,2]):
            a.line(arch(x+36,-5-k*3,54-k*2,143+k*3),p[idx],3)
        column(a,x,22,145,8,p)
    if t in ('crypt','sanctum','lava'):
        for x in ([106,314] if t=='crypt' else [181,400]):
            rose(a,x,61,48 if t!='crypt' else 39,p,[g[1],g[2],g[3],g[6],g[5]])
    if t=='forge':
        for x,y,r in [(87,48,39),(154,99,44),(319,25,60),(395,90,40)]:
            cog(a,x,y,r,p)
    a.grad(134,171,[g[4],g[2],g[0]])
    for j in range(490):
        y=ri(134,155);x=ri(0,a.w)
        a.box(x,y,ri(1,14),1,g[ri(1,6)])
    for x in range(0,a.w,3):
        y=ri(150,156)
        a.box(x,y,ri(2,9),8,g[0])
        if ri(0,8)==1:
            h=ri(9,26)
            a.poly([(x-4,y),(x+2,y-h),(x+5,y)],g[3])
            a.line([(x-4,y),(x+2,y-h),(x+1,y-3)],g[5])
            a.glow(x,y-h//2,30,g[4],.64)
    for x in range(-3,a.w,24):
        h=ri(9,39)
        a.poly([(x-16,0),(x,h),(x+19,0)],g[0])
    mist=Art(a.w,a.h)
    for y in range(157):
        mist.box(0,y,a.w,1,(*rgb('0b0a1e'),round(63+45*max(0,(y-96)/60))))
    a.paste(mist,0,0)
if __name__=='__main__':
    for j,t in enumerate(['chapel','gallery','library','stars','gate','clock','gears','well','crypt','canal','sanctum','lava','forge']):
        seeded(575+j)
        a=Art(450,192,'06071b')
        if j<=6:chapel(a,t)
        else:caverns(a,t)
        a.save(t)
