"""Find repeat patterns and local flashes that a frame-wide average can miss.

A candidate is a place to inspect, not a pass/fail judgment. The candidates
include real motion such as a bright reflection traveling over a dark object.
Coordinates locate the center of one 80 x 60 pixel region in the HD movie.
Use --start for the absolute numbering of an independently encoded section.
"""
from pathlib import Path
from collections import deque
import os, argparse, csv
os.environ['OPENCV_OPENCL_RUNTIME']='disabled'
import cv2 as cv
import numpy as np
cv.setNumThreads(2)
def prominent(data,key,sep=9,count=8):
    keep=[]
    for r in sorted(data,key=lambda r:-r[key]):
        if all(abs(x['frame']-r['frame'])>=sep for x in keep):
            keep.append(r)
            if len(keep)>=count:break
    return [(x['frame'],round(float(x[key]),2)) for x in keep]
def run(movie,start,table):
    stream=cv.VideoCapture(str(movie))
    assert stream.isOpened() and abs(stream.get(cv.CAP_PROP_FPS)-24.)<1.e-5
    previous=deque(maxlen=4)
    data=[]
    while True:
        ok,img=stream.read()
        if not ok:break
        assert img.shape==(1080,1920,3)
        index=len(data)+start
        # Exact 4x4 area averages, followed by a light local prefilter.
        small=cv.resize(img,(480,270),interpolation=cv.INTER_AREA)
        current=cv.cvtColor(small,cv.COLOR_BGR2GRAY)
        blurred=cv.GaussianBlur(current,(5,5),1.3).astype(np.int16)
        center=cv.mean(current)[0]
        diffs=[float(cv.norm(blurred,x,cv.NORM_L1))/blurred.size for x in previous]
        diffs+=[0.]*(4-len(diffs))
        d,d2,d3,d4=diffs
        shortest=0
        if d>1.25:
            shortest=next((n for n in range(2,len(previous)+1) if diffs[n-1]/d<.30),0)
        if len(previous)>=2:
            # Compare against the neighbors' range instead of their average.
            # A steady ramp in exposure has zero error by construction.
            b=previous[0]
            a=previous[1]
            overshoot=np.maximum(0,np.maximum(np.minimum(a,blurred)-b,b-np.maximum(a,blurred)))
            tiles=overshoot.reshape(18,15,24,20).mean(axis=(1,3))
            y,x=np.unravel_index(int(np.argmax(tiles)),tiles.shape)
            data[-1].update(overshoot=round(float(overshoot.mean()),6),tile_peak=round(float(tiles[y,x]),6),
                             column=int(x)*80+40,row=int(y)*60+30)
        data.append(dict(frame=index,seconds=round(index/24.,6),luma=round(center,6),
                         luma_step=round(abs(center-data[-1]['luma']),6) if data else 0,
                         change=round(d,6),possible_period=shortest,
                         overshoot=0.,tile_peak=0.,column=-1,row=-1))
        previous.appendleft(blurred)
    assert len(data)==int(stream.get(cv.CAP_PROP_FRAME_COUNT))>0
    stream.release()
    table.parent.mkdir(parents=True,exist_ok=True)
    with table.open('x',newline='',encoding='utf8') as f:
        out=csv.DictWriter(f,fieldnames=list(data[0]))
        out.writeheader()
        out.writerows(data)
    print('Frames',data[0]['frame'],'to',data[-1]['frame'])
    for key in ('luma_step','change','overshoot','tile_peak'):
        print(key,prominent(data,key))
    print('Short period',[(r['frame'],r['possible_period']) for r in data if r['possible_period']][:40])
    print('Very little change before silence',[r['frame'] for r in data[1:] if r['change']<.01 and r['frame']<2062][:25])
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('movie',type=Path)
    p.add_argument('output',type=Path)
    p.add_argument('--start',type=int,default=0)
    a=p.parse_args()
    run(a.movie,a.start,a.output)
