from PIL import Image, ImageDraw
import json
a=Image.new('RGB',(1280,960))
for i,r in enumerate(json.load(open('src/rooms.json'))):
    b=Image.open('assets/'+r['theme']+'.png').convert('RGBA')
    b.alpha_composite(Image.open('assets/s%d.png'%(i+1)))
    a.paste(b.crop((0,0,320,192)),(i%4*320,i//4*192))
a.save('/tmp/yagami-rooms.png')
