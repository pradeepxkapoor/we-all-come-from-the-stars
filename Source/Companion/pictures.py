"""Make illustrations from a movie or rendered frames and draw the score waveforms."""
from pathlib import Path
import numpy as np
import argparse
from subprocess import run
D=Path(__file__).resolve().parent
p=argparse.ArgumentParser()
p.add_argument('stills',type=Path,help='Finished 90-second movie or the output of build.py stills')
p.add_argument('--audio',type=Path,default=D.parents[1]/'Film'/'Score')
p.add_argument('--frames-only',action='store_true',help='Keep the existing waveform chart when the mix has not changed')
opt=p.parse_args()
(D/'frames').mkdir(exist_ok=True)
def frame(src,key,t=None):
    args=['ffmpeg','-nostdin','-v','error','-y']
    if t is not None:args+=['-ss',f'{max(0,int(t*24+.00001)/24-.002):.6f}']
    args+=['-i',str(src),'-frames:v','1','-q:v','2','-pix_fmt','yuvj444p',str(D/'frames'/(key+'.jpg'))]
    run(args,check=True)
for num,key in [(14, 'meteor'), (61, 'gaze'), (133, 'entrance'), (220, 'web'), (348, 'star'), (413, 'interior'), (668, 'blast'), (759, 'lens'), (913, 'stones'), (997, 'earth'), (1045, 'night'), (1115, 'ocean'), (1191, 'ray'), (1287, 'jelly'), (1390, 'cell'), (1457, 'iron'), (1509, 'protein'), (1549, 'blood'), (1769, 'eye'), (1879, 'face'), (1981, 'meteor-sky'), (1039, 'basin'), (1119, 'crest'), (1192, 'manta')]:
    at=num/24
    if opt.stills.is_file():
        frame(opt.stills,key,at)
    else:
        frame(opt.stills/f"{at:07.3f}.png",key)
if opt.frames_only: raise SystemExit(0)
import soundfile as sf
parts=['Orchestra','Stellar sound','Water and air','Heartbeat and breath']
colors=['#d6b380','#e68656','#79b4c0','#dd7763']
svg=['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 900 340">']
for t in range(0,91,10):
    svg.append(f'<path d="M {10*t} 0v340" stroke="#41515b" stroke-width="1"/>')
for j,name in enumerate(parts):
    y,s=sf.read(opt.audio/(name+'.wav'))
    assert s==48000 and y.shape==(s*90,2)
    m=(np.mean(y.reshape(1800,-1)**2,axis=1))**.5
    m=37.*(m/max(m))**.6
    line=j*85+42.5
    coords=[(i/2.+.25,line-v) for i,v in enumerate(m)]
    coords+=list(reversed([(i/2.+.25,line+v) for i,v in enumerate(m)]))
    points=' '.join(f'{x:.2f},{y:.2f}' for x,y in coords)
    svg.append(f'<line x1="0" y1="{line}" x2="900" y2="{line}" stroke="#45525a" stroke-width=".7"/>')
    svg.append(f'<polygon points="{points}" fill="{colors[j]}"/>')
for t in [5.65,25.02,41.12,47.32,54.9,62.06,85.92]:
    svg.append(f'<path d="M {10*t} 0v340" stroke="#f5edde" stroke-opacity=".74" stroke-dasharray="3 4"/>')
svg.append('</svg>')
(D/'score.svg').write_text('\n'.join(svg),encoding='utf8')
