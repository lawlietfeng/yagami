from PIL import Image
import sys
im=Image.open('assets/'+sys.argv[1]+'.png')
im.resize((im.width*int(sys.argv[2]),im.height*int(sys.argv[2])),Image.Resampling.NEAREST).save('/tmp/yagami-preview.png')
