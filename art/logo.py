from common import *
from PIL import ImageFont,ImageFilter
def logo():
    a=Art(1180,174)
    text=Image.new('L',a.im.size)
    d=ImageDraw.Draw(text)
    font=ImageFont.truetype('/System/Library/Fonts/Supplemental/Songti.ttc',124,index=0)
    for i,ch in enumerate('暮钟之誓'):
        x=388+i*136
        d.text((x,71),ch,255,font,'mm')
    material=Art(a.w,a.h);material.grad(0,140,'ba8141 fce8ae fff6ce dbab65 a76a37 ffecaf'.split())
    edge=text.filter(ImageFilter.MaxFilter(5))
    a.im.paste('#502c1e',(0,5),edge)
    a.im.paste('#ffe5a8',(0,0),edge)
    a.im.paste(material.im,(0,1),text)
    x=288;y=73
    for side in [1,-1]:
        pts=[(0,58),(123,58),(149,42),(196,42),(228,73),(196,104),(149,104),(123,88),(0,88)]
        def points(data):return [(x+side*(xx-280),yy) if side==1 else (a.w-x+280-xx,yy) for xx,yy in data]
        for k in range(2):
            a.line(points([(i,j+k*4) for i,j in pts[1:-1]]),'a6723b' if k else 'ffe2a1',3)
        for j in [-1,1]:
            a.line(points([(0,73),(66,73),(121,73+j*7),(142,73),(190,73),(204,73+j*14),(195,73+j*21),(185,73+j*12),(190,73+j*6)]),'d2a460',3)
        xx,yy=points([(248,73)])[0]
        a.circle(xx,yy,32,'ffdca0')
        erase=Image.new('L',a.im.size)
        ImageDraw.Draw(erase).ellipse((xx+10*side-25,yy-36,xx+10*side+25,yy+14),255)
        a.im.paste((0,0,0,0),(0,0),erase)
        diamond(a,xx+11*side,yy-11,6,17,'ffdf96')
        diamond(a,xx+11*side,yy-11,13,4,'fff3c3')
        for xx,yy in points([(102,73),(153,73),(166,73),(283,73)]):
            diamond(a,xx,yy,7,10,'e6b876')
    a.im=a.im.crop((0,0,1180,146))
    a.save('logo')
def icon():
    a=Art(96,96,'13152c')
    a.grad(0,95,['181d3b','0c1026'])
    a.circle(48,48,43,'a57a49',False,2);a.circle(48,48,40,'463e47',False)
    for j in range(8):
        diamond(a,48+round(cos(j*PI/4)*43),48+round(sin(j*PI/4)*43),2,3,'e7c683')
    a.circle(47,46,29,'f9d28c');a.circle(55,37,25,'12162a')
    diamond(a,56,38,5,16,'fff3c2');diamond(a,56,38,13,4,'fff3c2')
    diamond(a,56,38,3,7,'c6294e')
    a.save('icon')
if __name__=='__main__':logo();icon()
