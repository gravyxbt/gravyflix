"""Generate compact, deterministic profile avatar tiles without external artwork."""
from pathlib import Path
import math
from PIL import Image, ImageDraw, ImageFilter
ROOT=Path(__file__).resolve().parents[1]
PALETTE={'ember':((178,34,66),(67,14,49)), 'ocean':((24,145,196),(13,39,89)),
         'iris':((131,83,225),(42,26,91)), 'forest':((38,151,121),(12,55,64)),
         'sunset':((230,132,65),(126,35,83)), 'slate':((102,128,157),(29,42,66))}
for name,(top,bottom) in PALETTE.items():
    size=256;img=Image.new('RGBA',(size,size));pix=img.load()
    for y in range(size):
        for x in range(size):
            t=(y/size*.75+x/size*.25); glow=max(0,1-math.hypot(x-50,y-20)/250)*.14
            pix[x,y]=tuple(min(255,int(a*(1-t)+b*t+glow*255)) for a,b in zip(top,bottom))+(255,)
    deco=Image.new('RGBA',img.size);draw=ImageDraw.Draw(deco)
    draw.ellipse((-85,-100,200,185),outline=(255,255,255,30),width=1)
    draw.ellipse((95,130,350,385),outline=(255,255,255,20),width=35)
    draw.line((0,240,256,80),fill=(255,255,255,13),width=1)
    img=Image.alpha_composite(img,deco)
    mask=Image.new('L',img.size);ImageDraw.Draw(mask).rounded_rectangle((0,0,255,255),radius=45,fill=255)
    img.putalpha(mask)
    for folder in [ROOT/'roku/images/profiles',ROOT/'backend/app/web/assets/profiles']:
        folder.mkdir(parents=True,exist_ok=True);img.save(folder/(name+'.png'),optimize=True)
ring=Image.new('RGBA',(276,276));d=ImageDraw.Draw(ring)
d.rounded_rectangle((4,4,271,271),radius=52,outline=(245,246,255,255),width=4)
ring.save(ROOT/'roku/images/profiles/focus.png',optimize=True)
print('Generated six profile avatars and Roku focus ring.')
