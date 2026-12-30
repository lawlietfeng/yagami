from common import *
from outdoors import tree
# 石料按阴影到高光排列
ROCKS={
'base':'07091a 0e1125 181d34 262d49 3a4565 536387 8394b2 bac9dc',
'cold':'060f1b 0d192c 14263b 1b394c 285267 437486 74b0b9 bde2d7',
'purple':'0b091c 15102a 261b3b 392855 51416b 785983 a57eab e9bbcb',
'warm':'100a19 1c1020 30192a 4c2939 6d3840 975955 c98366 ffc591',
'bronze':'0b0913 1d121d 31202a 4b3036 775040 a07753 cba36d f6d692'
}
def stone(theme):
    return ROCKS[('cold' if theme in ['garden','canal','well','crypt','sanctum'] else 'warm' if theme in ['forge','lava','eclipse'] else 'purple' if theme in ['terrace','stars','gallery','library'] else 'bronze' if theme in ['gears','clock','spire'] else 'base')].split()
GOLD='190f1d 39202a 703631 a7603c cf9050 f3c069 ffe79b'.split()
def bracket(a,x,y,w,p):
    for n in range(4):
        a.box(x-w-n,y+n,2*(w+n)+1,1,p[[4,2,1,0][n]])
    a.box(x-w,y+4,2*w+1,1,p[4])
    for s in [-1,1]:
        a.box(x+s*w,y+1,2,3,p[2])
        a.p(x+s*w,y,p[6])
def column(a,x,y,bottom,w,p,metal=True):
    for xx in range(x-w,x+w+1):
        u=(xx-x)/w
        light=2+round(2*cos((u+.25)*PI*.78))
        a.box(xx,y,1,bottom-y,p[light])
    for i in range(y+5,bottom-8,13):
        a.box(x-w,i,w*2,1,p[1])
        a.box(x-w,i+1,w,1,p[4])
        for j in range(w):
            a.box(x+ri(-w+1,w-1),i+ri(-3,6),ri(1,3),1,choice(p[1:4]))
    for xx in range(x-w+3,x+w,4):
        a.box(xx,y,1,bottom-y,p[1])
        a.box(xx+1,y,1,bottom-y,p[3])
    a.box(x-w,y,1,bottom-y,p[0])
    a.box(x+w,y,1,bottom-y,p[4])
    bracket(a,x,y,w,p);bracket(a,x,y+7,w-2,p)
    bracket(a,x,bottom-17,w-1,p)
    bracket(a,x,bottom-11,w,p)
    if metal:
        for yy in [y+12,bottom-25]:
            a.box(x-w-1,yy,w*2+3,4,p[0])
            a.box(x-w-1,yy+1,w*2+2,2,GOLD[2])
            a.box(x-w-1,yy+1,w*2+1,1,GOLD[3])
            a.box(x-w+1,yy+1,w-1,1,GOLD[4])
            a.p(x+2,yy+1,GOLD[5])
            diamond(a,x,yy+1,3,5,GOLD[1]);diamond(a,x,yy+1,2,4,GOLD[3])
            diamond(a,x,yy,1,2,GOLD[5])
    a.box(x-w-2,bottom-6,2*w+5,6,p[1])
    a.box(x-w,bottom-6,w-1,6,p[3])
    a.box(x-w-4,bottom-3,2*w+9,3,p[2])
    a.box(x-w-4,bottom-3,2*w+9,1,p[5])
def chain(a,x1,y1,x2,y2,sag,c,hi):
    n=max(2,round(math.hypot(x2-x1,y2-y1)/2.1))
    for i in range(n):
        t=i/n
        x=x1+(x2-x1)*t
        y=y1+(y2-y1)*t+sin(PI*t)*sag
        if i%2:
            a.circle(x,y,1,c,False);a.p(x,y-1,hi)
        else:a.circle(x,y,1,c)
def flag(a,x,y,w,h,colour=0):
    c=['280d25 51112c 831639 a9223f d9384a f95c53','0d1030 181d49 262f69 364987 4a6393 8494ae','200e31 3a1652 661962 921e61 aa326a d45485'][colour].split()
    for u in range(-w,w+1):
        l=round(h-abs(u)*.55-(ri(4,12) if ri(0,8)==0 else ri(0,3)))
        if u in [-w+4,w-6]:l-=round(h*.24)
        idx=round(2.5+sin(u*5.4/w)*1.25+sin(u*12/w)*.6)
        a.box(x+u,y,1,l,c[idx])
        a.box(x+u,y+l//2,1,l//3,c[max(0,idx-1)])
        if abs(u)==w-2:a.box(x+u,y+3,1,l-4,GOLD[3])
        a.p(x+u,y+l-2,GOLD[4])
    yy=y+round(h*.37)
    a.line([(x-w+3,yy-5),(x,yy+10),(x+w-3,yy-5)],GOLD[4])
    a.line([(x-w+3,yy-2),(x,yy+13),(x+w-3,yy-2)],GOLD[3])
    diamond(a,x,yy-3,5,10,GOLD[4],False)
    diamond(a,x,yy-4,2,5,GOLD[5])
    a.box(x,y+5,1,round(h*.68),GOLD[4])
    a.box(x-w-3,y,w*2+7,4,GOLD[0]);a.box(x-w-3,y+1,w*2+7,1,GOLD[4])
    for u in [-w-3,w+3]:
        diamond(a,x+u,y+1,2,3,GOLD[3]);a.p(x+u,y,GOLD[6])
def archside(a,x,s,p):
    pts=[(0,0),(81,0),(65,6),(53,12),(38,20),(26,33),(18,47),(12,62),(9,106),(0,119)]
    a.poly([(x+s*i,j) for i,j in pts],p[1])
    for i in range(0,16,2):
        a.line([(x+s*(u-i),y) for u,y in pts[1:-2]],p[[5,2,3,0,4,2,1,0][i//2]],2)
    for u,v in pts[2:-3]:
        a.line([(x+u*s,v),(x+(u-17)*s,v-6)],p[0])
    for i in range(40):
        u=ri(4,34)
        a.box(x+s*u,ri(0,int(630/(u+3))),ri(1,5),1,choice(p[:3]))
    column(a,x+s*8,60,156,10,p)
    for j in range(4):
        u=ri(13,47)
        v=ri(4,19)
        for k in range(ri(15,36)):
            a.p(x+s*u,v+k,p[1])
            if k%4==0:
                u+=ri(-1,1);a.box(x+s*u-1,k+v,3,2,p[1]);a.p(x+s*u+1,k+v,p[4])
def stoneblock(a,x,y,w,h,p,b=2,light=True):
    a.box(x,y,w,h,p[0])
    a.box(x,y,w-1,h-1,p[b])
    a.box(x,y,1,h-1,p[b+1])
    a.box(x+1,y,w-2,1,p[b+2 if light else b+1])
    a.box(x+w-2,y+1,1,h-2,p[max(1,b-1)])
    for j in range(w*h//26):
        i,k=x+ri(1,w-3),y+ri(1,h-2)
        a.box(i,k,ri(1,min(x+w-1-i,5)),1,choice(p[max(1,b-1):b+2]))
    a.p(x,y,p[1]);a.p(x+w-2,y,p[1])
    if w>8 and ri(0,4)==1:
        u=x+ri(3,w-4)
        a.line([(u,y),(u-1,y+2),(u+1,y+3),(u,y+5)],p[1])
def ground(a,p,theme):
    y=156
    a.box(0,y,a.w,36,p[0])
    # 下方石拱与浮雕
    for i in range(0,a.w+48,48):
        for s in [-1,1]:
            pts=[(i,191),(i+s*9,191),(i+s*11,184),(i+s*17,178),(i+s*24,176),(i+s*24,171),(i,171)]
            a.poly(pts,p[2])
            a.line(pts[1:5],p[3],2)
            a.line([(x,yy-3) for x,yy in pts[1:5]],p[1],2)
            for u in range(5):a.box(i+s*(5+u),183-u,1,ri(1,5),p[1])
        a.box(i-4,173,9,19,p[1])
        diamond(a,i,180,6,10,p[0]);diamond(a,i,180,5,9,p[4])
        diamond(a,i,181,4,7,p[1]);diamond(a,i,180,2,4,GOLD[3])
        a.p(i,178,GOLD[5])
    for i in range(-12,a.w,24):
        stoneblock(a,i,y+10,24,8,p,ri(1,2),False)
    for i in range(0,a.w,24):
        stoneblock(a,i,y+3,24,7,p,ri(2,3))
        a.box(i+2,y+4,18,1,p[3])
    a.box(0,y+11,a.w,1,p[2])
    a.box(0,y+16,a.w,1,p[1]);a.box(0,y+17,a.w,1,p[3])
    a.box(0,y,a.w,2,p[5]);a.box(0,y,a.w,1,p[7]);a.box(0,y+2,a.w,1,p[4])
    for i in range(0,a.w,16):
        a.box(i,y+1,1,2,p[2]);a.box(i+1,y,1,2,p[3]);a.p(i+2,y,p[6])
        a.box(i+ri(3,7),y+1,ri(2,8),1,p[6])
        a.box(i+ri(3,7),y,ri(2,7),1,p[6])
    for i in range(95):
        x=ri(0,a.w)
        a.box(x,y+ri(2,6),ri(1,4),1,choice(p[1:6]))
    if theme in ['canal','well','garden','crypt','bridge','sanctum']:
        for i in range(int(a.w/24)):
            x=ri(0,a.w)
            for j in range(ri(2,7)):
                k=x+ri(-8,8)
                v=ri(1,4);a.box(k,159,ri(1,5),v,'1b3544')
                if ri(1,4)==1:v+=ri(3,14)
                a.box(k,159,1,v,'142237')
                for j in range(0,v,3):a.box(k+ri(-1,1),158+j,2,2,choice(['1d4151','254957','2e5360']))
def platform(a,x,y,w,p):
    for xx in [x+7,x+w-8]:
        a.poly([(xx-6,y+6),(xx+6,y+6),(xx,y+17)],p[0])
        a.line([(xx-4,y+7),(xx,y+14),(xx+4,y+7)],p[4])
        a.box(xx,y+7,1,6,p[3])
        a.p(xx,y+10,GOLD[5])
    a.box(x+1,y+1,w-2,9,p[0])
    a.box(x+4,y+7,w-8,2,p[2])
    a.box(x+4,y+7,w-8,1,p[4])
    a.box(x-1,y,w+2,6,p[0])
    for xx in range(x,x+w-3,14):
        stoneblock(a,xx,y+2,min(14,x+w-xx),4,p,3)
    a.box(x,y,w,2,p[5]);a.box(x,y,w,1,p[7])
    for xx in range(x+5,x+w,14):a.box(xx,y,1,2,p[3])
    for xx in [x+2,x+w-3]:
        a.box(xx-1,y+1,3,4,GOLD[2]);a.box(xx,y+1,1,3,GOLD[5])
def rails(a,p):
    for x in range(0,a.w,8):
        a.box(x-2,138,5,18,p[0])
        a.box(x-1,138,1,18,p[3])
        a.box(x+2,138,1,18,p[1])
        a.box(x-3,140,7,2,p[1]);a.box(x-3,146,7,2,p[1])
        diamond(a,x,144,3,3,p[2])
        a.box(x-2,143,1,3,p[4]);a.p(x,146,p[0])
        a.box(x-3,151,7,5,p[2]);a.box(x-2,151,5,1,p[4])
    a.box(0,135,a.w,4,p[1]);a.box(0,135,a.w,1,p[5])
    a.box(0,136,a.w,1,p[3]);a.box(0,153,a.w,3,p[1])
    for x in range(16,a.w+32,64):
        a.box(x-5,132,11,24,p[1])
        a.box(x-4,133,2,22,p[3])
        bracket(a,x,130,4,p)
        a.circle(x,127,3,p[1]);a.circle(x-1,126,2,p[3])
        a.p(x-1,125,p[5]);a.box(x-6,151,13,2,p[3])
        diamond(a,x,142,2,4,p[3])
def brazier(a,x,y,p,torch):
    # 火焰在游戏内单独绘制
    if torch:
        a.oval(x,y+9,5,9,p[0])
        a.oval(x,y+8,4,8,GOLD[2],False)
        a.box(x-1,y+4,3,13,GOLD[2])
    else:
        a.box(x-5,y-27,11,27,p[0])
        a.box(x-4,y-26,8,26,p[3]);a.box(x,y-26,4,26,p[1])
        a.box(x-4,y-20,1,17,p[5])
        bracket(a,x,y-7,5,p);bracket(a,x,y-26,3,p)
        diamond(a,x,y-13,3,6,GOLD[2]);diamond(a,x,y-14,1,4,GOLD[4])
        y-=31
    a.poly([(x-8,y),(x+8,y),(x+6,y+4),(x+2,y+7),(x-2,y+7),(x-6,y+4)],GOLD[0])
    a.box(x-7,y,15,2,GOLD[3]);a.box(x-6,y,13,1,GOLD[5])
    for u in range(-6,7,3):
        a.box(x+u,y-2,1,5,GOLD[1])
        a.p(x+u,y-2,GOLD[5]);a.box(x+round(u*.65),y+3,1,2,GOLD[3])
def spikes(a,x,w,p):
    a.box(x,154,w,3,p[0])
    for i in range(x+2,x+w-1,5):
        a.poly([(i-2,155),(i,145),(i+2,155)],'321833')
        a.line([(i-2,154),(i,146)],'ffab99')
        a.box(i,148,1,7,'db414d')
        a.p(i,145,'fff2c9')
def make_stage(r):
    a=Art(r['w'],192); t=r['theme'];p=stone(t)
    seeded(9351+r['id']*17)
    if t in ('bridge','garden','spire','terrace','eclipse'):
        rails(a,p)
        if t=='bridge':
            archside(a,0,1,p)
            archside(a,a.w-1,-1,p)
            chain(a,12,48,48,0,12,p[0],p[3])
            flag(a,41,13,11,71)
            column(a,302,28,156,10,p)
            a.box(291,0,23,32,p[1])
            for j in range(4):stoneblock(a,291,j*8,23,8,p,2)
            bracket(a,302,12,12,p)
            chain(a,241,-9,298,43,9,p[0],p[3])
            chain(a,303,53,391,-3,18,p[0],p[3])
            flag(a,280,28,10,64)
            flag(a,322,28,10,64)
            for k in range(3):
                x=305+ri(-17,10)
                for i in range(ri(12,46)):
                    a.p(x,i+23,p[1])
                    if i%3==0:x+=ri(-1,1);a.box(x-1,i+23,3,2,p[2])
        else:
            for x in [22,a.w-23]:
                column(a,x,-13,156,8,p)
                chain(a,x,34,x+(52 if x<30 else -52),-7,9,p[0],p[4])
                flag(a,x,40,10,73,0 if t!='terrace' else 1)
        if t=='garden':
            for x in range(9,a.w,15):
                tree(a,x,159,ri(3,9),-1.57,2,p[0],['0d1c25','142835','1d3343'],'bf2645')
    elif t in ('well','crypt','canal','sanctum','lava','forge'):
        for x in range(10,a.w,93):
            y=ri(-10,6)
            chain(a,x,y,x+90,y+2,ri(17,35),p[0],p[3])
            chain(a,x,y,x,y+ri(33,89),0,p[0],p[3])
        for x in range(0,a.w,ri(12,20)):
            a.poly([(x-6,0),(x+5,0),(x+2,ri(5,23))],p[1])
            a.box(x,148+ri(-3,4),ri(4,17),7,p[1])
    else:
        for x in [22,a.w-23]:
            column(a,x,-8,156,9,p)
            flag(a,x,38,10,76,1 if t=='stars' else 0)
        for x in range(36,a.w,114):
            chain(a,x,-12,x+112,-11,ri(21,39),p[0],p[3])
    for kind,x,y in r.get('props',[]):brazier(a,x,y,p,kind=='torch')
    ground(a,p,t)
    for plat in r.get('platforms',[]):platform(a,*plat,p)
    for hit in r.get('spikes',[]):spikes(a,*hit,p)
    a.save('s'+str(r['id']))
    return a
if __name__=='__main__':
    for r in ROOMS:make_stage(r)
