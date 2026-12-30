from common import *
# 角色使用脚底为局部原点，逐格绘制的武器和布料与判定共用时间轴
ink='08081b'
armor='10102a 1d2044 353461 4f5484 6485ad a1bdd8 d1e6ef fffbde'.split()
trim='522338 944239 cb773e eeb150 ffdf87 fffaca'.split()
silk='420e2c 73102c a31232 d91a3a f03743 ff6c59 ffb275'.split()
hair='635085 8775ac afabd7 dedbfa fffdee'.split()
skin='7d3446 c06a5b eb9972 ffd398 fff2c5'.split()
class Sprite(Art):
    def __init__(self,w=96,h=80,base=66):
        super().__init__(w,h)
        self.ox=w//2
        self.oy=base
    def p(self,x,y,c): super().p(self.ox+x,self.oy+y,c)
    def box(self,x,y,w,h,c): super().box(self.ox+x,self.oy+y,w,h,c)
    def oval(self,x,y,rx,ry,c,fill=True,width=1):super().oval(self.ox+x,self.oy+y,rx,ry,c,fill,width)
    def line(self,pts,c,w=1):super().line([(x+self.ox,y+self.oy) for x,y in pts],c,w)
    def poly(self,pts,c):super().poly([(x+self.ox,y+self.oy) for x,y in pts],c)
    def stamp(self,x,y,mat,pal):
        for j,line in enumerate(mat):
            for i,v in enumerate(line):
                if v not in ' .':self.p(x+i,y+j,pal[v])
    def outline(self,col=ink):
        from PIL import ImageFilter
        mask=self.im.getchannel('A').filter(ImageFilter.MaxFilter(3))
        dst=Image.new('RGBA',self.im.size,rgb(col)+(0,))
        dst.putalpha(mask)
        dst.alpha_composite(self.im)
        self.im=dst;self.d=ImageDraw.Draw(dst)
def rel(a,x,y,ls,c):a.poly([(x+i,y+j) for i,j in ls],c)
def blade(a,x,y,ex,ey,wide=1.3,p=armor,g=trim):
    dx,dy=ex-x,ey-y
    d=math.hypot(dx,dy)
    u,v=dx/d,dy/d
    def pt(k,t=0):return (x+u*k-v*t,y+v*k+u*t)
    a.line([pt(-4),pt(3)],g[1],2)
    a.line([pt(-4),pt(3)],g[3])
    a.p(*pt(-4),g[4])
    a.poly([pt(3,-wide),pt(d-5,-wide),pt(d),pt(d-4,wide*.65),pt(3,wide)],p[3])
    a.line([pt(3,-wide),pt(d-5,-wide),pt(d)],p[-1])
    a.line([pt(3),pt(d)],p[6])
    a.line([pt(4,wide),pt(d-5,wide*.65),pt(d)],p[4])
    a.line([pt(11,-wide),pt(9,wide)],'ffffff')
    a.line([pt(5,-4),pt(3,-3),pt(2,1),pt(1,3),pt(-1,4)],g[1],2)
    a.line([pt(5,-4),pt(3,-3),pt(2,1),pt(1,3),pt(-1,4)],g[4])
    a.p(*pt(3),g[3]);a.p(*pt(3,-1),'fffae8')
def leg(a,hip,k,f,front,mat=armor,raised=False):
    # 两节腿与靴口在不同姿态下各自定向
    x,y=hip;u,v=k;m,n=f
    lo=0 if not front else 1
    a.line([hip,k],mat[lo],5)
    a.line([(x+1,y),(u+1,v)],mat[2+lo],2)
    a.line([(x+1,y-1),(u+2,v-1)],mat[3+lo])
    a.line([k,(m,n-1)],ink,5)
    a.line([k,(m+1,n-1)],mat[1+lo],3)
    a.line([(u+1,v),(m+1,n-1)],mat[3+lo])
    a.box(u-1,v-1,4,2,trim[lo+1]);a.box(u,v-1,3,1,trim[lo+2])
    a.box(u-1,v+1,3,1,mat[lo+3])
    a.box(m-1,n-2,3,2,mat[lo])
    if raised:
        a.line([(m-1,n-1),(m+1,n+2)],mat[2],2);a.p(m+1,n+2,mat[4])
    else:
        a.box(m-2,n-1,7,1,mat[lo]);a.box(m-1,n-2,5,1,mat[lo+2])
        a.box(m-1,n-2,2,1,trim[lo+2]);a.p(m+4,n-1,mat[lo+3])
def scarf(a,x,y,phase,wind=0):
    # 随步伐摆动的披风下摆和双层围巾
    u=round(2*sin(phase));v=round(2*cos(phase))
    end=-18-5*wind
    rel(a,x,y,[(-1,0),(-8,2),(-13,9-4*wind),(end-2,13+u-5*wind),(end+3,13+u-5*wind),(end-4,19+u-5*wind),(-12,17-3*wind),(-9,19-2*wind),(-6,15),(0,16)],silk[0])
    rel(a,x,y,[(-3,1),(-9,3),(-13,9-4*wind),(end-2,13+u-5*wind),(end+6,12+v-5*wind),(end-2,17+u-5*wind),(-9,13),(-3,9)],silk[2])
    a.line([(x-4,y+2),(x-8,y+4),(x-13,y+9-4*wind),(x+end-2,y+13+u-5*wind)],silk[4])
    a.line([(x-7,y+9),(x+end+4,y+15+u-5*wind)],silk[3])
    a.line([(x-6,y+5),(x-13,y+12-2*wind)],silk[1])
    for j in range(2):
        n=23+j*5+wind*5
        pts=[(x-i,y-1+j+round(sin(phase+i*.22)*i/9+i*(.08-wind*.06)+j*i/9)) for i in range(0,n+1)]
        a.line(pts,silk[1],4-j);a.line([(xx,yy-1) for xx,yy in pts],silk[3],3-j)
        a.line([(xx,yy-2) for xx,yy in pts[2:]],silk[4+(1-j)])
def head(a,x,y,phase):
    pals=dict(zip('01234',hair))|dict(zip('abcde',skin))|{'x':ink,'t':trim[3],'T':trim[5],'i':'246478','r':silk[3]}
    a.stamp(x-9,y-11,[
        '    2  3  4   ',
        '   03334444 3 ',
        '  23344444443 ',
        ' 1344323432443',
        '2333213t3TTTt2',
        ' 03122c32dd2d ',
        '13110bd2exxxd ',
        ' 21r02cddeixc ',
        '  1r01bdcddde ',
        ' 10r0 bccddc  ',
        '  1r  bbcdd   ',
        '     rrrrr    '],pals)
    j=round(sin(phase))
    a.line([(x-6,y-7),(x-10,y-5+j),(x-12,y-6+j)],hair[2])
    a.line([(x-6,y-5),(x-10,y-2+j),(x-12,y-2+j)],hair[1])
    a.p(x-4,y-2,trim[5])
def torso(a,x,y,dx,bob):
    rel(a,x,y,[(-5,-10),(4,-10),(5,-7),(3,0),(6,5),(1,4),(-1,3),(-7,6),(-5,2)],armor[0])
    rel(a,x,y,[(-3,-10),(4,-10),(4,-6),(2,0),(-2,0),(-4,-5)],armor[3])
    rel(a,x,y,[(-2,-10),(2,-8),(0,-2),(-3,-3)],armor[1])
    a.line([(x+4,y-8),(x+3,y-5),(x+1,y-1),(x+4,y+4)],trim[3])
    a.line([(x-2,y-8),(x+1,y-5),(x+2,y-5)],armor[6])
    for j in range(2):a.box(x-1,y-6+2*j,2,1,trim[4])
    a.box(x-4,y-1,8,2,trim[0]);a.box(x-4,y-1,7,1,trim[2])
    a.box(x+1,y-1,2,2,trim[4]);a.p(x+1,y,trim[2])
    a.line([(x-3,y),(x-5,y+4),(x-9,y+8)],armor[4])
    a.line([(x-3,y+1),(x-5,y+5)],trim[3])
def arm(a,x,y,k,f,metal=armor):
    a.line([(x,y),k],metal[1],5);a.line([(x,y-1),k],metal[4],3)
    a.line([(x,y-1),k],metal[6])
    a.line([k,f],ink,5);a.line([k,f],metal[2],3)
    a.line([(k[0],k[1]-1),(f[0],f[1]-1)],metal[5])
    a.box(k[0]-1,k[1]-1,2,3,trim[3]);a.p(k[0],k[1]-1,trim[5])
    a.circle(*f,1,skin[2]);a.p(f[0]+1,f[1]-1,trim[4])
    a.oval(x,y-1,3,2,metal[3]);a.box(x-1,y-3,4,1,metal[6])
    a.box(x-3,y-1,5,1,metal[5]);a.p(x-3,y,trim[4])
    a.box(x-2,y+1,4,1,trim[2])
run=[
 ((2,-8),(-5,-3),(5,-9),(9,-1)),
 ((-2,-8),(-10,-5),(5,-8),(5,0)),
 ((-6,-9),(-12,-9),(4,-8),(1,0)),
 ((-2,-8),(-8,-11),(1,-7),(-5,0)),
 ((5,-9),(9,-1),(2,-8),(-5,-3)),
 ((5,-8),(5,0),(-2,-8),(-10,-5)),
 ((4,-8),(1,0),(-6,-9),(-12,-9)),
 ((1,-7),(-5,0),(-2,-8),(-8,-11))]
def hero(action='idle',i=0,n=6):
    a=Sprite()
    phase=i*TAU/n
    h=-14+(round(sin(phase)*.65) if action=='idle' else 0)
    x=0;lean=1;wind=0;hand=(7,h-3);k=(0,h-2);tip=(27,h+9)
    legB=((-3,-8),(-6,0));legF=((5,-8),(5,0))
    bent=action in ('crouch','low','slide')
    if action=='run':
        h=[-15,-13,-14,-15,-15,-13,-14,-15][i]
        x=1;lean=3;wind=1
        a1,a2,a3,a4=run[i]
        legB=(a1,a2);legF=(a3,a4)
        k=(-2,h-3);hand=(5,h-3+round(cos(phase)*2));tip=(26,h+6+round(cos(phase)*3))
    if bent:
        h=-7;lean=3;legB=((-3,-2),(-10,0));legF=((6,-7),(6,0))
        k=(-1,-9);hand=(7,-10);tip=(28,-4)
    if action in ('jump','air'):
        lean=2;h=-15;wind=1
        legB=((-4,-8),(-9,-4));legF=((6,-12),(3,-6))
        if action=='jump' and i>1:legB=((-1,-7),(-3,0));legF=((6,-9),(7,-2))
        k=(0,h-3);hand=(7,h-5);tip=(28,h-7+i*3)
    if action=='dodge':
        h=-11;lean=3;wind=1;legB=((-6,-8),(-8,0));legF=((7,-7),(12,0))
        hand=(10,-15);k=(3,-13);tip=(31,-20)
    if action=='slide':
        h=-6;lean=-3;wind=1;legB=((-6,-4),(-11,0));legF=((6,-3),(13,0))
        hand=(6,-7);k=(0,-7);tip=(27,-6)
    if action=='hurt':
        lean=-4;h=-12;legB=((-6,-7),(-4,-1));legF=((6,-9),(10,-3))
        k=(-8,-15);hand=(-4,-12);tip=(17,-10)
    if action=='cast':
        lean=1;hand=(12,h-9);k=(5,h-8);tip=None;wind=1
        legB=((-3,-8),(-8,0));legF=((6,-8),(7,0))
    if action in ('attack','low','air'):
        if not bent and action!='air':
            legB=((-4,-8),(-9,0));legF=((7,-9),(7,0))
        lean=[-1,0,3,3,2,1][i];wind=1 if i<5 else 0
        k,hand,tip=[((-5,-12),(-1,-15),(-19,-26)),((2,-12),(7,-15),(16,-36)),((5,-9),(12,-10),(36,-17)),((6,-7),(13,-6),(38,-5)),((5,-5),(11,-3),(32,7)),((1,-3),(7,-3),(28,6))][i]
        k=(k[0],h+k[1]);hand=(hand[0],h+hand[1]);tip=(tip[0],h+tip[1])
    if action=='dead':
        a.oval(0,-3,15,2,silk[1]);a.box(-14,-4,26,3,armor[2]);head(a,9,2,0)
        blade(a,-10,-2,-32,-2);a.outline();return a
    scarf(a,x+lean-1,h-10,phase,wind)
    leg(a,(x-1,h+1),*legB,False,raised=legB[1][1]<-3)
    leg(a,(x+1,h+1),*legF,True,raised=legF[1][1]<-3)
    a.line([(x+4,h-8),(x+7,h-5),(x+7,h-1)],armor[0],4)
    a.line([(x+5,h-8),(x+7,h-5),(x+7,h-1)],armor[3])
    a.box(x+6,h-3,3,2,trim[2])
    torso(a,x,h,lean,phase)
    head(a,x+lean,h-11,phase)
    a.line([(x+lean-6,h-12),(x+lean,h-10),(x+lean+3,h-11)],silk[1],4)
    a.line([(x+lean-6,h-13),(x+lean,h-11),(x+lean+4,h-12)],silk[4],2)
    a.box(x+lean-6,h-14,4,1,silk[5]);a.p(x+lean+2,h-11,trim[4])
    if tip:blade(a,*hand,*tip)
    arm(a,x+lean-4,h-8,k,hand)
    if action=='cast':
        a.circle(hand[0]+3,hand[1],3,'40bcf5')
        star(a,hand[0]+3,hand[1],4,'faffdd')
    a.outline();return a
if __name__=='__main__':
    rows=[('idle',6),('run',8),('jump',4),('crouch',1),('attack',6),('low',6),('air',6),('cast',1),('dodge',1),('hurt',1),('slide',1),('dead',1)]
    atlas=Art(8*96,len(rows)*80)
    preview=Art(8*86,6*60,'465174')
    for j,(action,n) in enumerate(rows):
        for i in range(n):
            f=hero(action,i,n)
            atlas.paste(f,i*96,j*80)
            if j<=6:
                prevRow,prevCol=(j,i) if j<3 else ((2,5) if j==3 else (j-1,i))
                preview.paste(f,prevCol*86-4,prevRow*60-10)
            else:preview.paste(f,86*((j-7)%2+6)-4,((j-7)//2+3)*60-10)
    atlas.save('knight')
    preview.im.resize((1376,720),Image.Resampling.NEAREST).save('/tmp/yagami-hero.png')
