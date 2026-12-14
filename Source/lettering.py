"""Typeset the single closing line at high resolution for the film gate."""
from pathlib import Path
from PIL import Image,ImageFont,ImageDraw
D=Path(__file__).resolve().parent/'data'
TEXT='WE ALL COME FROM THE STARS.'
font=ImageFont.truetype(str(D/'Marcellus-Regular.ttf'),270)
canvas=Image.new('L',(6144,544))
draw=ImageDraw.Draw(canvas)
gaps=[font.getlength(c)+52 if c!=' ' else 140 for c in TEXT]
# Tighten the full stop so that it reads as punctuation, not another star.
gaps[-2]-=40
x=(canvas.width-sum(gaps)+52)/2
for c,w in zip(TEXT,gaps):
    draw.text((x,canvas.height/2+94),c,font=font,fill=255,anchor='ls')
    x+=w
canvas.save(D/'lettering.png',optimize=True)
print(TEXT,canvas.getbbox())
