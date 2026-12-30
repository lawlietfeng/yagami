from actor import *
bone='140d20 251b31 463448 775455 99766a c29878 e5c49d ffe9be'.split()
aqua='071832 0e2942 154664 23668b 32a0af 66d5d2 94f2df d6fff7'.split()
violet='140c30 281143 4a1c66 722b89 a449ab cf75cb ff9bc7 ffdde4'.split()
blood='200d24 400d23 681031 981637 cc2538 ef4940 ff8a56 ffc87a'.split()
def bat(i):
    a=Sprite()
    pose=[(-8,-11),(-9,-8),(-11,-4),(-11,0),(-8,4),(-10,-1)][i]
    u,v=pose
    for s in [-1,1]:
        def pt(x,y):return s*x,y
        points=[pt(1,-6),pt(-u,v-5),pt(-u+6,v-3),pt(-u+10,v+2),pt(-u+9,v+8),pt(-u+5,v+6),pt(-u+3,v+11),pt(-u,v+8),pt(-u-3,v+10),pt(2,-1)]
        a.poly(points,violet[1])
        a.poly([pt(3,-5),pt(-u+1,v-3),pt(-u+5,v-2),pt(-u+8,v+3),pt(-u+3,v+1),pt(-u+2,v+5),pt(-u-3,v+3)],blood[3])
        a.line(points[:5],violet[4],2);a.line(points[:3],violet[6])
        for k in [4,6,8]:a.line([points[1],points[k]],violet[2],1)
        a.line([pt(-u,v-3),pt(-u+1,v-7),pt(-u+3,v-7)],bone[6])
        a.line([pt(1,-4),pt(3,-11),pt(4,-6)],violet[4],2)
    a.oval(0,-4,4,5,violet[1]);a.box(-2,-7,5,2,violet[3])
    for s in [-1,1]:
        a.box(s*2-1,-5,2,2,'ff3049');a.p(s*2,-5,'ffef89');a.p(s*2,-2,'fff9d9')
        a.line([(s,-1),(s*2,1),(s*3,0)],violet[5])
    a.outline();return a
def skull(a,x,y,horna=False,p=bone,fire='ff3746'):
    colors=dict(zip('01234567',p))|{'r':fire,'t':'ffe89a','x':ink}
    a.stamp(x-5,y-9,[
        '  46777654  ',
        ' 5666665764 ',
        ' 4655444665 ',
        '345654666676',
        ' 3453xxx76xx',
        '  33xrrt55rr',
        '   55xxx5x4x',
        '   45765xx65',
        '    35767676',
        '    23x3x3x ',
        '     455665 '],colors)
    if horna:
        for s in [-1,1]:
            a.line([(x+s*3,y-7),(x+s*8,y-10),(x+s*8,y-15)],p[2],3)
            a.line([(x+s*3,y-8),(x+s*8,y-11),(x+s*8,y-15)],p[6])
def pauldron(a,x,y,p,q=trim,size=1):
    def pts(data):return [(x+i*size,y+j*size) for i,j in data]
    corners=pts([(-7,2),(-5,-3),(-2,-5),(2,-4),(5,-1),(4,3),(-1,5),(-7,4)])
    a.poly(corners,p[1])
    a.poly(pts([(-6,1),(-4,-3),(0,-4),(4,-2),(4,1),(-2,2)]),p[3])
    a.line(corners[:5],p[5]);a.line(pts([(-6,3),(-1,3),(4,1)]),q[3],2)
    a.line(pts([(-4,-2),(-1,-3),(3,-2)]),p[6])
    a.line(pts([(-2,0),(2,-1)]),p[5])
    a.line(pts([(-6,4),(-1,4),(4,2)]),q[1])
    diamond(a,x-1,y+2,2,2,q[4]);a.p(x-1,y+2,'c22c3b')
def guard(i):
    a=Sprite()
    h=-14+round(sin(i*PI*.67))
    k=round(sin(i*PI/3)*3)
    leg(a,(-1,h),(-3-k,-8),(-4-k,0),False,bone)
    leg(a,(2,h),(5+k,-7),(4+k,0),True,armor)
    a.box(-4,h-11,10,13,armor[1])
    for j in range(4):
        a.line([(-4,h-10+j*2),(1,h-8+j*2),(6,h-10+j*2)],bone[4+j%2])
    a.box(0,h-8,1,6,bone[6]);a.box(-5,h,12,2,trim[2])
    pauldron(a,5,h-10,armor)
    skull(a,1,h-12)
    a.poly([(-7,h-18),(-4,h-24),(0,h-25),(5,h-23),(6,h-19),(1,h-18)],armor[3])
    a.line([(-7,h-18),(-4,h-24),(0,h-25),(5,h-23),(6,h-19)],armor[6])
    a.line([(-6,h-17),(1,h-18),(6,h-19),(6,h-16)],trim[3])
    a.line([(1,h-23),(-3,h-28),(-8,h-28),(-15,h-22)],blood[3],3)
    a.line([(-2,h-27),(-8,h-28),(-15,h-22)],blood[5])
    a.line([(-5,h-4),(-5,h+3),(-10,h+9),(-4,h+7),(-1,h+10),(0,h+1)],blood[3],2)
    f=(7,h-3);ex,ey=25,-3
    if i==4:f=(3,h-16);ex,ey=-8,-50
    if i==5:f=(12,h-5);ex,ey=32,h-6
    blade(a,*f,ex,ey,2,bone)
    arm(a,-4,h-10,(-3,h-4),f,armor)
    pauldron(a,-5,h-10,armor)
    a.outline();return a
def hound(i):
    a=Sprite()
    y=-11+round(sin(i*2))
    for j,s in enumerate([-1,1]):
        t=round(cos(i*PI/3)*4)
        for u in [-1,1]:
            x=s*8+u*2
            f=x+u*t
            a.line([(x,y),(x+2,-6),(f,-2),(f+4,-1)],blood[1],4)
            a.line([(x,y),(x+3,-6),(f+1,-2),(f+4,-1)],blood[3])
            a.box(f,-2,3,1,bone[4])
    a.oval(-2,y-1,12,5,blood[1])
    a.line([(-12,y),(-17,y-5),(-23,y-4),(-26,y-8)],blood[2],3)
    a.line([(-11,y-2),(-17,y-7),(-23,y-6),(-26,y-10)],blood[5])
    for j in range(6):
        x=j*3-10
        a.line([(x-2,y-7),(x+1,y-5),(x+3,y-2),(x+2,y+1)],bone[3 if j%2 else 5])
        a.p(x-2,y-7,bone[6])
    for j in range(5):
        a.line([(7-j,y-1),(2-j*2,y-9),(1-j*2,y-12-ri(0,4))],blood[3+j%3],2)
    a.oval(9,y-4,6,7,blood[3]);a.box(12,y-6,8,5,blood[2])
    a.poly([(8,y-9),(5,y-15),(12,y-10),(14,y-7),(20,y-6),(18,y-4),(12,y-3)],bone[4])
    a.line([(10,y-9),(13,y-7),(18,y-6)],bone[6]);a.box(11,y-6,5,2,ink)
    a.box(12,y-6,3,1,'ff4725');a.p(14,y-6,'ffff8b')
    a.line([(12,y-2),(20,y-3)],ink,2)
    for x in [14,17,19]:a.box(x,y-3,1,2,bone[7])
    a.outline();return a
def ghost(i):
    a=Sprite();p=aqua
    z=round(sin(i*PI/3)*3)
    for j in range(8):
        x=j*2-8
        f=round(cos(j+i)*4)
        a.line([(x,-23),(x+2,-13),(x+z-1,-7),(x-2+z,-3+f)],p[2+j%4],3)
        a.line([(x,-15),(x+z,-9),(x+z-3,f)],p[4+j%3])
    for s in [-1,1]:
        a.line([(s*4,-24),(s*12,-17),(s*15,-21+z)],p[3],4)
        for k in range(3):a.line([(s*14,-20+z),(s*(14+k*2),-22-k+z)],p[6])
    a.oval(0,-23,8,10,p[3]);a.oval(0,-25,7,9,p[5])
    a.oval(1,-25,6,6,p[1]);skull(a,1,-21,False,p,'79feef')
    a.line([(-7,-25),(-4,-32),(0,-35),(5,-32),(8,-24)],p[7])
    a.line([(-7,-19),(0,-15),(6,-20)],p[6],2)
    a.outline();return a
def slime(i):
    a=Sprite();p=aqua
    v=round(sin(i*PI/3)*3)
    a.oval(0,-4,12-v,4,p[2])
    a.oval(-1,-6,9-v,6+v,p[3])
    a.oval(1,-6,7-v,5+v,p[4])
    a.oval(0,-7,4,3,p[1])
    a.circle(1,-7,2,'e33f75');a.p(2,-8,'ffffff')
    for k in range(5):
        x=k*4-9
        a.oval(x,-2,2,1,p[4+k%3])
    a.box(-4,-10-v,4,1,p[6]);a.box(-3,-11-v,3,1,p[7]);a.p(5,-9-v,p[6])
    a.outline();return a
def eye(i):
    a=Sprite()
    for j in range(8):
        th=j*PI/4+i*.2
        ux,uy=cos(th),sin(th)
        a.poly([(ux*15,-9+uy*15),(ux*7-uy*3,-9+uy*7+ux*3),(ux*7+uy*3,-9+uy*7-ux*3)],trim[2])
        a.line([(ux*14,-9+uy*14),(ux*7+uy*3,-9+uy*7-ux*3)],trim[4])
    a.circle(0,-9,9,blood[0]);a.circle(0,-9,8,blood[2]);a.circle(0,-9,7,blood[4])
    a.oval(0,-9,7,4,ink);a.oval(0,-9,6,3,bone[7])
    a.circle(1,-9,3,blood[3]);a.oval(2,-9,1,3,ink);a.p(2,-10,'ffffff')
    a.outline();return a
def mage(i):
    a=Sprite();p=violet
    k=round(sin(i*PI/3)*2)
    for j in range(-10,11):
        y=-23+abs(j)+k
        a.box(j,y,1,-y-1-abs(round(cos(j*.4)*4)),p[2+round(sin(j*.9))])
    a.line([(-8,-4),(-3,-2),(1,-5),(7,-2),(10,-4)],trim[3])
    a.line([(2,-24+k),(1,-12),(4,-5)],trim[3],2)
    a.oval(0,-27+k,7,8,p[3]);a.oval(2,-26+k,5,6,p[0])
    a.poly([(-9,-21+k),(-6,-33+k),(0,-38+k),(7,-30+k),(-1,-33+k)],p[4])
    a.line([(-5,-23+k),(-4,-30+k),(0,-34+k),(6,-30+k)],p[6])
    a.box(-1,-27+k,2,2,'ff3c73');a.box(4,-27+k,2,2,'ff3c73')
    diamond(a,2,-20+k,3,4,trim[3]);diamond(a,2,-20+k,1,2,p[7])
    a.line([(12,-2),(15,-33)],trim[3],2);a.circle(15,-34,5,trim[3],False)
    a.circle(15,-34,3,p[4]);star(a,15,-34,2,p[7])
    arm(a,-5,-19+k,(3,-14+k),(12,-16),p)
    a.outline();return a
if __name__=='__main__':
    seeded(344)
    atlas=Art(6*96,7*80);preview=Art(6*62,7*58,'323653')
    for j,func in enumerate([bat,guard,hound,ghost,slime,eye,mage]):
        for i in range(6):
            a=func(i)
            atlas.paste(a,i*96,j*80)
            preview.paste(a,i*62-17,j*58-15)
    atlas.save('foes')
    preview.im.resize((1116,1218),Image.Resampling.NEAREST).save('/tmp/yagami-foes.png')
