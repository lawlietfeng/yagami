from foes import *
def wing(a,x,y,s,phase,p,q,scale=1):
    f=round(sin(phase)*7)
    def mapxy(coords):return [(x+s*xx*scale,y+yy*scale) for xx,yy in coords]
    for j in range(6):
        dx=47-4*j; dy=f+j*8-28
        pts=mapxy([(0,0),(14,-18+f),(30,-25+f),(dx+8,dy-5),(dx,dy+3),(dx-9,dy+7),(12,17),(9,19)])
        a.poly(pts,p[0])
        a.line(pts[2:6],p[4],2)
        a.line(mapxy([(11,1+j),(dx-8,dy-1),(dx+6,dy-4)]),p[3],3)
        a.line(mapxy([(10,6+j),(dx-10,dy),(dx+7,dy-3)]),p[5])
    a.poly(mapxy([(2,0),(13,f-19),(35,f-27),(29,f-18),(32,f-15),(25,f-10),(20,2),(6,13)]),p[2])
    a.line(mapxy([(0,7),(15,f-18),(37,f-27)]),q[3],3)
    a.line(mapxy([(1,5),(15,f-20),(38,f-28)]),q[4],1)
    for j in range(4):
        a.line(mapxy([(15+j*3,-15+f),(19+j*3,-10+f),(13+j*3,-5+j*2)]),p[j+3],2)
    diamond(a,x+s*15*scale,y+(f-16)*scale,4,6,q[1]);diamond(a,x+s*15*scale,y+(f-16)*scale,3,4,q[4])
    diamond(a,x+s*15*scale,y+(f-16)*scale,1,3,p[4])
def hammer(a,x,y,th,p,edge):
    u,v=cos(th),sin(th)
    def pt(k,t=0):return (x+u*k-v*t,y+v*k+u*t)
    a.line([pt(-10),pt(34)],p[0],5)
    a.line([pt(-10),pt(34)],trim[2],3)
    a.line([pt(-10,-1),pt(34,-1)],trim[4])
    for t in [-9,-4,6,9,12,15]:a.line([pt(t,-1),pt(t,1)],p[1])
    for s in [-1,1]:
        pts=[pt(20,s),pt(23,s*7),pt(18,s*11),pt(24,s*15),pt(34,s*15),pt(40,s*11),pt(35,s*6),pt(38,s)]
        a.poly(pts,p[2]);a.line(pts,p[4],2)
        a.line([pt(21,s*11),pt(34,s*11),pt(38,s*9)],trim[4],2)
        a.line([pt(24,s*15),pt(36,s*15)],edge[5],2)
        a.line([pt(24,s*8),pt(31,s*8),pt(35,s*5)],edge[4])
    a.circle(*pt(29),8,p[1]);a.circle(*pt(29),6,trim[3]);a.circle(*pt(29),5,p[2]);a.circle(*pt(29),3,edge[4])
    star(a,*pt(29),3,edge[7])
def bossLeg(a,x,y,s,k,p,q):
    foot=x+s*(7+k); knee=x+s*(4+k)
    a.line([(x,y),(knee,y+12),(foot,-4)],p[0],10)
    a.line([(x,y),(knee,y+12),(foot,-4)],p[3],7)
    a.line([(x+2,y+1),(knee+2,y+12),(foot+2,-4)],p[5],2)
    a.box(foot-4,-5,11,5,p[2]);a.box(foot-3,-4,12,3,p[4]);a.box(foot+1,-4,7,1,p[5]);a.box(foot-4,-1,13,1,p[0])
    a.box(foot-5,-8,11,3,p[1]);a.box(foot-4,-8,8,1,q[3])
    diamond(a,knee,y+12,6,8,p[1]);diamond(a,knee,y+11,5,6,p[4]);diamond(a,knee,y+11,3,4,p[2]);diamond(a,knee,y+11,1,3,q[4])
def bossBody(a,x,y,p,q,t,smith=False):
    pts=[(-15,-19),(-9,-23),(7,-22),(14,-20),(10,-8),(6,-5),(9,9),(1,5),(-6,10),(-10,7),(-7,-4)]
    rel(a,x,y,pts,p[1])
    rel(a,x,y,[(u*.87,v*.94) for u,v in pts],p[3])
    for j in range(3):
        a.line([(x-10+j,y-12+j*4),(x+3,y-8+j*4),(x+10-j,y-12+j*4)],p[1],3)
        a.line([(x-10+j,y-13+j*4),(x+3,y-9+j*4),(x+10-j,y-13+j*4)],p[5])
    a.line([(x-10,y-20),(x+3,y-13),(x+10,y-20)],q[3],4)
    a.line([(x-10,y-21),(x+3,y-14),(x+10,y-21)],q[4])
    diamond(a,x+3,y-15,5,7,q[0]);diamond(a,x+3,y-15,4,6,q[3]);diamond(a,x+3,y-15,2,4,t[4]);a.p(x+3,y-16,t[7])
    a.box(x-9,y,18,3,p[0]);a.box(x-9,y,15,1,q[2])
    a.box(x-2,y,5,4,q[4]);a.box(x-1,y+1,3,2,q[0])
    for j in range(3):
        u=x-8+j*5
        a.line([(u,y+4),(u-1,y+11),(u+2,y+8),(u+4,y+4)],q[2])
def giant(i,smith=False,king=False):
    a=Sprite(160,112,98)
    p=bone if smith else violet if king else aqua
    q=trim
    t=blood if smith else blood if king else aqua
    h=-27+round(sin(i*PI/2)*1.25)
    if i==4:h+=2
    if i==5:h+=4
    if king:
        for s in [-1,1]:wing(a,0,h-19,s,i*PI/3,violet,trim,1.09)
    elif not smith:
        for s in [-1,1]:wing(a,0,h-17,s,i*PI/3,aqua,trim,.87)
    for j in range(28):
        u=j-18
        v=round(6*cos(j*.55))
        a.line([(u*.5,h-16),(u-4,h+3),(u*1.5-7,-9+v)],t[1+round(sin(j*.6))],3)
        if j%7==0:a.line([(u-4,h),(u*1.5-7,-9+v)],t[3])
    k=round(cos(i*PI/2)*3)
    bossLeg(a,-5,h,-1,k,p,q);bossLeg(a,4,h,1,-k,p,q)
    bossBody(a,0,h,p,q,t,smith)
    if king:
        for s in [-1,1]:
            a.line([(s*8,h-23),(s*13,h-32),(s*17,h-39)],trim[2],3)
            a.line([(s*8,h-23),(s*12,h-33),(s*19,h-42)],trim[4])
        skull(a,1,h-24,True,bone)
        for j in range(-2,3):
            a.line([(j*3+1,h-31),(j*4+1,h-39+abs(j))],trim[3],3)
            diamond(a,j*4+1,h-40+abs(j),1,3,trim[5])
        a.box(-6,h-33,15,3,trim[2]);a.box(-6,h-33,15,1,trim[5]);diamond(a,1,h-34,2,3,blood[5])
    else:
        a.oval(1,h-29,8,10,p[2])
        a.oval(-1,h-31,6,7,p[4])
        a.box(-5,h-32,15,7,p[1]);a.box(-3,h-32,13,4,p[0])
        for j in range(3):a.box(j*3+1,h-27,1,5,p[4])
        a.line([(-4,h-31),(4,h-29),(9,h-31)],'ff453c',2)
        a.p(4,h-29,'ffffbf')
        for s in [-1,1]:
            a.line([(s*6,h-31),(s*12,h-37),(s*14,h-46)],q[1],5)
            a.line([(s*6,h-33),(s*12,h-39),(s*14,h-46)],q[4],2)
        a.line([(-6,h-33),(1,h-36),(9,h-33)],p[6],2)
        diamond(a,1,h-36,3,7,q[3]);diamond(a,1,h-35,1,5,q[5])
        if smith:
            for j in range(-5,6):
                a.line([(j,h-24),(j+2,h-18),(j-1,h-14+abs(j))],blood[2+abs(j)%4],2)
    a.line([(11,h-17),(16,h-8),(19,h-1)],p[1],8)
    a.line([(12,h-17),(18,h-8),(21,h-1)],p[4],4)
    pauldron(a,12,h-19,p,q,1.7)
    f=(13,h-4);k=(-8,h+1); th=-.95
    if i==4:f=(2,h-22);k=(-16,h-11);th=-2
    if i==5:f=(21,h-5);k=(4,h-4);th=.08
    if smith:hammer(a,*f,th,p,t)
    else:blade(a,*f,f[0]+51*cos(th),f[1]+51*sin(th),3,p,q)
    a.line([(-10,h-17),k,f],p[0],10)
    a.line([(-10,h-17),k,f],p[3],7)
    a.line([(-9,h-18),(k[0],k[1]-2),(f[0],f[1]-2)],p[5],2)
    a.line([(k[0]-3,k[1]+2),k,(k[0]+4,k[1]-2)],q[3],3)
    a.circle(*f,5,p[2]);a.circle(f[0]-1,f[1]-1,3,p[4]);a.box(f[0]-2,f[1]-3,5,1,p[6])
    pauldron(a,-12,h-18,p,q,2.05)
    for j in range(3):
        u=-20+j*5
        a.line([(u,h-24),(u-4,h-33+j)],q[2],4);a.line([(u+1,h-24),(u-4,h-33+j)],q[4])
    a.outline();return a
def oracle(i):
    a=Sprite(160,112,98)
    p=violet;ph=i*PI/3
    for s in [-1,1]:
        wing(a,0,-27,s,ph,p,trim,.85)
        wing(a,0,-22,s,ph+1.5,bone,trim,.58)
    a.oval(0,-49,18,10,trim[4],False)
    a.oval(0,-49,15,8,trim[3],False)
    for s in [-1,1]:
        for j in range(3):
            u=s*(6+j*7)
            diamond(a,u,-48,2,5,trim[4])
    a.box(-4,-42,10,24,p[2])
    for j in range(-13,14):
        x=round(j*.5);y=-24
        a.line([(x,y),(x,-14),(j+round(cos(ph+j*.3)*3),-2-abs(j)%4)],p[2+round(sin(j*.7))],2)
    a.line([(-10,-7),(0,-1),(10,-7)],trim[3],2);a.line([(-6,-24),(0,-20),(7,-24)],trim[4],2)
    diamond(a,0,-14,3,6,trim[3]);diamond(a,0,-14,2,4,p[5])
    a.oval(0,-38,7,8,p[5]);a.oval(1,-38,5,6,p[0]);a.box(-3,-39,9,1,'f8aca7')
    a.line([(-8,-42),(-12,-52),(0,-44),(11,-52),(8,-42)],trim[3],3)
    diamond(a,0,-46,3,8,trim[4]);diamond(a,0,-45,1,5,p[5])
    for s in [-1,1]:
        y=-33 if i==4 else -24+round(4*sin(ph))
        a.line([(s*5,-29),(s*11,-20),(s*21,y)],p[1],5)
        a.line([(s*5,-29),(s*11,-20),(s*21,y)],p[5],2)
        pauldron(a,s*8,-30,p,trim,.87)
        a.circle(s*21,y-5,4,p[3]);star(a,s*21,y-5,3,p[7])
    a.outline();return a
if __name__=='__main__':
    seeded(354)
    atlas=Art(6*160,4*112)
    for j in range(4):
        for i in range(6):
            a=oracle(i) if j==1 else giant(i,j==2,j==3)
            atlas.paste(a,i*160,j*112)
    atlas.save('tyrants')
    b=Art(480,448,'3d3458')
    b.paste(atlas.im.crop((0,0,160,448)),0,0)
    b.paste(atlas.im.crop((640,0,960,448)),160,0)
    b.im.resize((960,896),Image.Resampling.NEAREST).save('/tmp/yagami-boss.png')
