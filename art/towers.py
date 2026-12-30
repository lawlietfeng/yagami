from interiors import *
# 向上延伸的三座高室，地面仍以 156 为基准，素材坐标统一加 rise。
def upper_well(a,p,dy):
    g='050f26 081f33 0c3a50 155973 22829b 38adbe 8ad8dd'.split()
    a.grad(0,a.h,[g[0],g[2],g[3],g[1],g[2],g[4]],3)
    for i in range(56):
        x=ri(0,a.w); w=ri(1,8)
        a.box(x,0,w,a.h,g[1+ri(0,2)])
        for j in range(10):
            a.box(x,ri(0,a.h),w,ri(1,9),g[3+ri(0,1)])
    for x in (107,259,411):
        for j in range(19):
            xx=x+ri(-18,18)
            a.box(xx,0,ri(1,6),a.h,choice(g[2:5]))
            for k in range(12):a.box(xx,ri(0,a.h),1,ri(3,14),choice(g[3:]))
        a.glow(x,dy+78,65,g[4],.63)
    for x in range(0,a.w+80,76):
        a.box(x-12,0,25,a.h,p[1])
        for pos in [0,118]:
            for k,idx in enumerate([0,3,1,2,1,4,1,2]):
                a.line(arch(x+38,pos-18-k*3,58-k*2,130+k*3),p[idx],3)
        column(a,x,1,dy+148,8,p)
        bracket(a,x,133,11,p)
    for x in range(-16,a.w,17):
        n=ri(6,36)
        a.poly([(x-17,0),(x,n),(x+16,0)],p[0])
    for y in [110,dy+124]:
        for j in range(18):
            xx=ri(0,a.w)
            a.oval(xx,y+ri(0,10),ri(1,8),ri(1,9),p[0])
    a.grad(dy+135,a.h,[g[4],g[1],g[0]])
    for j in range(280):a.box(ri(0,a.w),dy+ri(135,155),ri(1,10),1,g[ri(2,6)])
    a.paste(Art(a.w,a.h,(1,7,30,84)),0,0)
def upper_clock(a,p,dy):
    for y in range(-5,a.h,9):
        for x in range(-20 if y%2 else 0,a.w,21):stoneblock(a,x,y,21,9,p,ri(1,2),False)
    for x in range(62,a.w+60,112):
        window(a,x,15,54,a.h-63,p,'211334 683141 c16b43 ffecad f2a76b'.split())
    for x,y,r in [(45,72,47),(130,93,35),(107,10,39),(332,134,55),(417,67,52),(277,223,39),(13,264,54),(105,307,43),(390,306,54),(193,329,42),(95,208,46),(163,171,29)]:
        cog(a,x,y,r,p,rnd.random())
    horloge(a,227,83,77,p);horloge(a,291,283,73,p)
    for x in range(4,a.w,111):
        column(a,x,-5,a.h-28,7,p)
        chain(a,x-14,-8,x-14,a.h-3,0,p[0],p[4])
    for y in [173,354]:
        for x in range(0,a.w,18):stoneblock(a,x,y,18,9,p,2)
        for h,k in [(2,2),(4,1),(8,0)]:a.box(0,y+h,a.w,1,p[k])
    a.paste(Art(a.w,a.h,(14,6,20,87)),0,0)
def tall(r):
    t=r['theme'];p=stone(t);dy=r['rise'];w=r['w']
    seeded(531+r['id'])
    a=Art(w,192+dy)
    if t in ['well','clock']:
        b=Art(450,192+dy)
        if t=='well':upper_well(b,p,dy)
        else:upper_clock(b,p,dy)
        b.save(t)
        for x in range(15,w,111):
            h=ri(36,155)
            chain(a,x,0,x,h,0,p[0],p[3])
            if t=='well':
                a.poly([(x-15,0),(x,ri(19,42)),(x+28,0)],p[0])
                chain(a,x,h,x+101,h-34,ri(15,38),p[0],p[2])
            else:
                chain(a,x,h,x+107,h+12,ri(21,46),p[0],p[3])
                a.box(x-7,h,15,20,p[1])
                a.box(x-6,h,11,19,p[3]);a.box(x-3,h,2,19,p[4]);a.box(x+2,h,3,19,p[2])
                bracket(a,x,h,6,p);bracket(a,x,h+17,6,p)
        if t=='clock':
            for x in [21,w-21]:
                column(a,x,-10,dy+156,10,p)
                for y in [40,149,258]:
                    flag(a,x,y,10,83)
    else:
        for x in [21,w-22]:
            column(a,x,-11,dy+156,10,p)
            for y in [28,142,240]:
                flag(a,x,y,10,76)
        for x in (37,213,403):
            chain(a,x,-6,x+114,45,32,p[0],p[3])
        for x in [46,460]:
            tree(a,x,dy+156,ri(42,50),-1.57,5,p[0],None)
        f=Art(w,156)
        rails(f,p)
        a.paste(f,0,dy)
        for x in [61,453]:
            column(a,x,dy+105,dy+156,9,p)
            bracket(a,x,dy+100,10,p)
            a.box(x-10,dy+95,21,6,p[2])
            for j in range(4):a.box(x-10+j*6,dy+89,3,8,p[1])
    f=Art(w,192)
    ground(f,p,t)
    a.paste(f,0,dy)
    if 'rightY' in r:
        level=dy+r['rightY']
        for sign in [-1,1]:
            chain(a,w-42+sign*30,level-85,w-47+sign*34,level+1,0,p[0],p[4])
        for j in range(6):
            a.line([(w-86+j*7,level+9),(w-8,level+66+j*6)],p[[3,0,2,1,3,0][j]],3)
        for yy in range(level+15,156+dy,10):
            stoneblock(a,w-20,yy,24,10,p,2)
        column(a,w-14,level+3,dy+156,10,p)
    for kind,x,y in r.get('props',[]):brazier(a,x,y+dy,p,kind=='torch')
    for x,y,ww in r['platforms']:
        platform(a,x,y+dy,ww,p)
        if t=='clock' and x!=566:
            for xx in [x+7,x+ww-8]:
                chain(a,xx,y+dy+16,xx,y+dy+ri(26,40),0,p[0],p[4])
    for x,ww in r.get('spikes',[]):
        f=Art(w,192);spikes(f,x,ww,p);a.paste(f,0,dy)
    a.save('s'+str(r['id']))
if __name__=='__main__':
    for r in ROOMS:
        if r.get('rise'):tall(r)
