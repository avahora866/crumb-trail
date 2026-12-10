# Renders the legacy launcher PNGs (and a preview) for the Crumb Trail icon.
# Usage: python3 tool/generate_icon.py android/app/src/main/res preview.png
# The adaptive icon (res/drawable/ic_launcher_*.xml) uses the same NODES.
import sys
from PIL import Image, ImageDraw
BG=(0x8D,0x55,0x24); FG=(0xFF,0xF3,0xE0)
# Geometry in the 108-unit adaptive-icon viewport.
# A trail of crumbs that forks: the main line, and a branch heading right.
NODES=[(44,80,3.6),(44,69,4.2),(44,57,4.8),(44,44,4.2),(44,32,3.6),
       (53,48,4.2),(62,40,4.8),(70,31,6.4)]
# Centre the glyph on (54,54) and scale it so it stays inside the 33-unit
# safe-zone radius of adaptive icons.
_xs=[x-r for x,y,r in NODES]+[x+r for x,y,r in NODES]; _ys=[y-r for x,y,r in NODES]+[y+r for x,y,r in NODES]
_cx=(min(_xs)+max(_xs))/2; _cy=(min(_ys)+max(_ys))/2
_k=min(31/((( (x-_cx)**2+(y-_cy)**2)**.5)+r) for x,y,r in NODES)
NODES=[(54+(x-_cx)*_k,54+(y-_cy)*_k,r*_k) for x,y,r in NODES]
def glyph(d,s,ox,oy,col):
    P=lambda x,y:(ox+x*s,oy+y*s)
    for x,y,r in NODES:
        x,y=P(x,y); d.ellipse((x-r*s,y-r*s,x+r*s,y+r*s),fill=col)
def legacy(size,round_=False):
    S=size*8; im=Image.new('RGBA',(S,S),(0,0,0,0)); d=ImageDraw.Draw(im)
    if round_: d.ellipse((0,0,S-1,S-1),fill=BG)
    else: d.rounded_rectangle((0,0,S-1,S-1),radius=S*0.22,fill=BG)
    s=S/72; glyph(d,s,-18*s,-18*s,FG)   # show the central 72 units
    return im.resize((size,size),Image.LANCZOS)
def adaptive_preview(size):
    S=size*8; im=Image.new('RGBA',(S,S),BG+(255,)); d=ImageDraw.Draw(im)
    glyph(d,S/108,0,0,FG)
    return im.resize((size,size),Image.LANCZOS)
out=sys.argv[1]
for name,px in [('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:
    legacy(px).save(f'{out}/mipmap-{name}/ic_launcher.png')
    legacy(px,True).save(f'{out}/mipmap-{name}/ic_launcher_round.png')
# Preview: legacy, circle-masked adaptive, rounded-square adaptive, small.
p=Image.new('RGB',(4*220,240),(245,245,245))
big=legacy(192); p.paste(big,(14,24),big)
a=adaptive_preview(192); mc=Image.new('L',(192,192),0); ImageDraw.Draw(mc).ellipse((0,0,191,191),fill=255); p.paste(a,(234,24),mc)
ms=Image.new('L',(192,192),0); ImageDraw.Draw(ms).rounded_rectangle((0,0,191,191),radius=60,fill=255); p.paste(a,(454,24),ms)
sm=legacy(48); p.paste(sm,(674+72,24+72),sm)
p.save(sys.argv[2])
