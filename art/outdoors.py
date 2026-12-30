from common import *
# 天空从天顶到地平线，最后三色为月晕、月面与月岩
SKIES={
 'blue':('091239 18295e 3056a1 5385cc 94b3ec afbadd 657fcf 658aff edfaff bdd5ef'),
 'iris':('170f3d 352869 654895 b778b2 e6aac1 cca1da 795f9e b299ff fff9dd e2d4eb'),
 'dawn':('1d103b 362460 6e447f d7657b f29c73 f9cc8c b27690 ffa873 fff5cc ffd1a6'),
 'night':('050c24 0f1b45 1b4276 346599 69add6 9fe2eb 4585b8 7fdbfc e0ffff b3e1ee'),
 'red':('190b27 3e1237 782240 bf3f45 ff8655 f8956b 862e45 ff6936 ffdab0 f8976b'),
 'green':('09152f 10294a 1b5066 318285 66ae98 a1d4ab 508c95 8cfdf1 dcfce9 b2dad0')
}
def cloudbank(a,x,y,size,cl,hi,alpha=255):
    # 层叠云边
    b=Art(a.w,a.h)
    for k in range(3):
        c=mix(hi,cl,[.08,.71,1][k])
        for j in range(16):
            u=(j-7)/8
            xx=x+size*u
            yy=y-round((1-abs(u))*size*.07)+ri(-2,2)+k
            rx=ri(4,round(size*.25)+5)
            ry=ri(1,3)+round((1-abs(u))*size*.056)
            if k==0:ry+=1
            b.oval(xx,yy,rx,ry,c)
            b.box(xx-rx-ri(0,10),yy+ry-1,rx*3,1,c)
        b.box(x-size-6,y+k,size*2+12,3,c)
    for j in range(8):
        b.box(x+ri(-size,size),y+ri(3,8),ri(6,30),1,choice([cl,cl,mix(hi,cl,.55)]))
    b.im.putalpha(b.im.getchannel('A').point(lambda v:v*alpha//255))
    a.paste(b,0,0)
def night(a,p='blue',moon=(129,54,24),eclipse=False):
    colors=SKIES[p].split()
    a.grad(0,168,colors[:6],2)
    a.box(0,168,a.w,24,colors[5])
    for j in range(320):
        x=ri(0,a.w-1);y=ri(0,117)
        col=mix(a.im.getpixel((x,y)),colors[8],rnd.random()**2*.89)[:3]
        if j%25==0:star(a,x,y,1,col)
        else:a.p(x,y,col)
    mx,my,r=moon
    if r:
        a.glow(mx,my,r*4,colors[7],.83,steps=6)
        a.glow(mx,my,r*2,colors[8],.82,steps=5)
        a.circle(mx,my,r+1,mix(colors[7],colors[8],.55))
        a.circle(mx,my,r,colors[8])
        patch=Art(2*r+1,2*r+1)
        for k in range(r*3):
            u,v=ri(-r,r),ri(-r,r)
            if u*u+v*v>(r-3)**2 or (u<-r*.2 and v<r*.15 and rnd.random()<.68):continue
            c=mix(colors[8],colors[9],ri(2,9)/10)
            for j in range(ri(3,9)):
                patch.oval(r+u+ri(-3,3),r+v+ri(-3,3),ri(1,3),ri(0,2),c)
        for i in range(2*r+1):
            for j in range(2*r+1):
                if (i-r)**2+(j-r)**2>=(r-1)**2:patch.p(i,j,(0,0,0,0))
        a.paste(patch,mx-r,my-r)
        if eclipse:
            a.circle(mx,my,r-3,'812440')
            a.circle(mx,my-1,r-5,'350f32')
            a.circle(mx,my-2,r-7,'230c2c')
    for x,y,s in [(34,39,37),(278,30,33),(374,51,48),(90,71,38),(185,58,36),(21,86,58),(298,73,72),(397,86,59),(145,98,73),(251,103,62)]:
        yy=y if p=='blue' else y+ri(-12,10)
        col=ramp(colors[:6],(yy-18)/168)
        hi=ramp(colors[:6],(yy+22)/168)
        cloudbank(a,x,yy,s,col,hi,ri(100,181))
    if r:
        for x,y,k in [(mx-r-10,my-4,16),(mx+r+3,my+7,25),(mx-r+6,my+14,26)]:
            for n in range(5):
                a.box(x+ri(-k,k//2),y+ri(0,3),ri(6,k+4),1,(*mix(colors[7],colors[8],.65),255))
    return colors
def mountains(a,level,amp,col,rim):
    y=level
    data=[]
    for x in range(-10,a.w+20):
        if x%23==0:t=ri(level-amp,level+amp)
        if not data:t=y
        y+=ri(-1,1)*.8+(t-y)*.07
        data.append((x,round(y)+ri(-1,1)))
    a.poly(data+[(a.w,192),(0,192)],col)
    for i,(x,y) in enumerate(data[:-10]):
        if data[i+4][1]<y:
            a.p(x,y,rim)
            if i%4==0:a.line([(x,y+1),(x-ri(0,5),y+ri(3,8))],mix(col,rim,.45))
def roof(a,x,y,w,h,p,flag=False):
    dk,md,li,edge,roof,window=p
    pts=[(x-w,y),(x-w+2,y-4),(x-w*.45,y-h*.54),(x,y-h),(x+w*.48,y-h*.50),(x+w-2,y-4),(x+w,y)]
    a.poly(pts,dk)
    a.poly(pts[:4]+[(x-1,y)],roof)
    a.line(pts[:4],edge)
    if w>=6:
        a.line([(x-w+2,y-1),(x-1,y-h+6),(x-2,y-1)],md)
        a.box(x-w+1,y-2,w*2-1,1,md)
        if w>10:
            for xx in [x-w//3,x+w//3]:
                a.box(xx-1,y-7,3,5,dk)
                a.p(xx,y-5,window)
                a.line([(xx-2,y-7),(xx,y-11),(xx+2,y-7)],edge)
    a.box(x,y-h-6,1,9,dk)
    a.box(x-1,y-h-3,3,1,dk)
    a.p(x,y-h-6,edge)
    if flag:
        a.poly([(x-1,y-h-7),(x-6,y-h-8),(x-12,y-h-6),(x-18,y-h-7),(x-12,y-h-4),(x-7,y-h-5),(x-1,y-h-3)],'872144')
        a.line([(x-2,y-h-7),(x-6,y-h-8),(x-11,y-h-6)],'ec6763')
def tower(a,x,y,w,h,spire,p,flag=False,lit=.43):
    dk,md,li,edge,roofC,window=p
    a.box(x-w,y,2*w+1,h,dk)
    a.box(x-w,y,w+1,h,md)
    a.box(x-w+1,y,round(w*.36),h,li)
    a.box(x-w,y,1,h,edge)
    a.box(x+w-2,y,1,h,md)
    for _ in range(w*h//20):
        xx=ri(x-w+1,x+w-1);yy=ri(y+1,y+h-1)
        a.box(xx,yy,ri(1,2),1,choice([dk,md,md]) if xx<=x else choice([dk,roofC]))
    for yy in range(y+5,y+h-4,13 if w>5 else 9):
        if w>=5:
            a.box(x-w-1,yy-3,2*w+3,2,dk)
            a.box(x-w-1,yy-3,w+2,1,li)
        for xx in range(x-w+2,x+w-1,4 if w>=5 else 3):
            ht=ri(3,6) if w>6 else 2
            if rnd.random()<lit:
                a.box(xx,yy,1,ht,window)
                if w>5:
                    a.box(xx+1,yy+1,1,ht-1,mix(window,dk,.58))
                    a.p(xx,yy+1,mix(window,'fff5ae',.71))
            else:a.box(xx,yy,1,ht,dk)
    a.box(x-w-1,y,2*w+3,2,dk)
    a.box(x-w-1,y-1,w+2,1,edge)
    if spire:roof(a,x,y-1,w+2,spire,p,flag)
    else:
        for i in range(0,w*2+4,4):a.box(x-w-1+i,y-3,2,3,dk)
def city(a,y,p,low=4,high=20):
    x=0
    while x<a.w+15:
        h=ri(low,high)
        w=ri(2,6)
        tower(a,x,y-h,w,h+25,ri(4,18) if ri(0,5)==0 else 0,p,False,.19)
        x+=w+ri(2,7)
def fortress(a,baseX=218,baseY=125,p='blue'):
    # 背光塔群与飞扶壁
    x=baseX; y=baseY
    if p=='red':c=['210f2a','44152d','69213c','ce4858','34112d','ff8e47']
    elif p=='dawn':c=['20152e','3c2040','65304e','c7797c','301938','ffb753']
    elif p=='iris':c=['151434','302459','50346e','b1799a','251d4d','ffbd72']
    else:c=['0d1534','1a2452','283b73','6386bc','151e49','ffac4e']
    dark,mid,light,edge,tile,window=c
    far=[mix(k,edge,.29) for k in c]
    for xx,yy,w,h in [(x-70,y-32,5,18),(x-32,y-45,4,29),(x-11,y-61,6,25),(x+24,y-49,6,25),(x+47,y-38,4,21),(x+68,y-46,6,20)]:
        tower(a,xx,yy,w,y-yy+16,h,far)
    for side in (-1,1):
        for j in range(3):
            k=x+side*(31+j*19)
            a.line([(k,y-29),(k+side*7,y-16),(k+side*17,y-9),(k+side*17,y+6)],mid,3)
    tower(a,x,y-63,11,65,39,c,True,.7)
    for s in [-1,1]:
        tower(a,x+9*s,y-68,3,31,17,c)
    tower(a,x-44,y-43,7,55,27,c)
    tower(a,x+38,y-60,7,72,32,c)
    tower(a,x+24,y-34,11,47,24,c)
    a.box(x-37,y-21,76,49,dark)
    a.poly([(x-40,y-33),(x-22,y-50),(x+11,y-50),(x+30,y-27),(x-39,y-26)],mid)
    for j in range(0,22,3):
        a.box(x-23-round(j*.72),y-50+j,40+round(j*1.13),1,tile)
    for k in range(x-32,x+30,5):
        a.box(k,y-27,2,10,mid)
        a.box(k,y-26,1,7,choice([window,light,window]))
        a.p(k,y-23,dark)
    a.poly([(x-16,y-34),(x,y-57),(x+16,y-34),(x+16,y+12),(x-16,y+12)],dark)
    a.poly([(x-11,y-35),(x,y-50),(x+11,y-35),(x+11,y+6),(x-11,y+6)],mid)
    a.line([(x-16,y-33),(x,y-57),(x+16,y-33)],edge,1)
    a.circle(x,y-35,7,dark)
    a.circle(x,y-35,5,window)
    a.circle(x,y-35,4,'ff7342')
    a.circle(x,y-35,2,'ffd976')
    for i in range(8):
        ang=i*PI/4
        a.line([(x,y-35),(x+cos(ang)*5,y-35+sin(ang)*5)],dark)
    a.p(x,y-35,'ffffab')
    a.glow(x,y-35,14,'ff8036',.5)
    for i in range(-2,3):
        a.box(x+i*4,y-26+abs(i)*2,2,14,window)
    for s in [-1,1]:
        tower(a,x+s*14,y-41,4,52,22,c)
        tower(a,x+s*32,y-24,5,48,21,c)
        tower(a,x+s*60,y-22,7,42,28,c)
        tower(a,x+s*85,y-12,4,36,18,c)
    for j in range(13):
        xx=x-100+j*17
        level=y+int(abs(xx-x)*.135)+ri(-5,4)
        tower(a,xx,level-7,ri(7,12),44,0,c)
    for i in range(260):
        xx=x+ri(-120,120); yy=y+round(abs(xx-x)*.12)+ri(6,31)
        a.oval(xx,yy,ri(2,7),ri(1,5),choice([tile,dark,dark,mid]))
    for i in range(80):
        a.box(x+ri(-103,104),y+ri(-1,19),1,2,choice([window,light,mid]))
def tree(a,x,y,length,ang,depth,c,leaves,blossom=None):
    x2=x+cos(ang)*length;y2=y+sin(ang)*length
    a.line([(x,y),((x+x2)/2+ri(-3,3),(y+y2)/2),(x2,y2)],c,max(1,depth-1))
    if depth>0:
        for shiftAng in [ri(-9,-1)*.1,ri(1,9)*.1]:
            tree(a,x2,y2,length*rnd.uniform(.58,.86),ang+shiftAng,depth-1,c,leaves,blossom)
    if leaves and depth<=1:
        for k in range(8):
            xx=x2+ri(-8,8); yy=y2+ri(-4,4)
            a.oval(xx,yy,ri(1,5),ri(1,3),choice(leaves))
            if blossom and ri(0,5)==0:
                a.circle(xx,yy,1,blossom)
                a.p(xx+1,yy-1,'fc8181')
def vista(a,theme):
    pal,moon,fort={
        'bridge':('blue',(121,53,25),(220,119)),
        'garden':('green',(188,41,23),(98,131)),
        'spire':('dawn',(206,57,29),(82,140)),
        'terrace':('iris',(184,55,33),(337,139)),
        'eclipse':('red',(211,56,39),(47,132)),
    }[theme]
    cols=night(a,pal,moon,theme=='eclipse')
    mountains(a,106,18,mix(cols[3],cols[1],.23),cols[4])
    mountains(a,119,14,mix(cols[2],cols[1],.24),cols[3])
    city(a,132,[mix(cols[0],cols[3],k) for k in [.3,.47,.6,.79,.45,.95]])
    fortress(a,*fort,pal)
    f=Art(a.w,a.h)
    for yy in range(103,159):
        f.box(0,yy,a.w,1,(*rgb(cols[4]),round((yy-103)*2.6)))
    a.paste(f,0,0)
    for i in range(7):
        xx=ri(-10,a.w); yy=ri(128,148)
        cloudbank(a,xx,yy,ri(22,61),cols[2],cols[4],40)
    if theme=='spire':
        # 尖塔高室的底部需要连续的远景，避免登高时露出地平线以下的空白。
        extra=Art(a.w,a.h)
        extra.grad(144,192,['543054','301d3e','120e28'],2)
        for yy in range(144,168):
            for xx in range(a.w):
                extra.p(xx,yy,(*extra.im.getpixel((xx,yy))[:3],round(255*(yy-144)/24)))
        a.paste(extra,0,0)
        city(a,183,['170e25','251433','3f2348','583958','2c1732','a06054'],7,21)
    if theme in ('garden','spire','eclipse'):
        for xx in range(-25,a.w+75,84):
            tree(a,xx,157,ri(21,42),-PI/2,4,mix(cols[0],'080c21',.55),None)
    if theme=='garden':
        for xx in [12,77,273,333,405]:
            tree(a,xx,159,ri(31,54),-1.6,5,'0a172b',['0d343e','102435','182644','1a4548'],'bb2946')
    if theme=='bridge':
        for xx,yy in [(81,52),(93,55),(77,59),(159,33),(152,30),(338,68)]:
            a.line([(xx-3,yy-1),(xx-1,yy),(xx,yy+1),(xx+1,yy-1),(xx+3,yy-2)],'182852')
if __name__=='__main__':
    for j,theme in enumerate(['bridge','garden','spire','terrace','eclipse']):
        seeded(75+j)
        a=Art(450,192)
        vista(a,theme)
        a.save(theme)
