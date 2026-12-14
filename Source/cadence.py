"""Find alternating near-duplicates which can survive a full-resolution digest check.
Use the entries as inspection points. In a mostly dark frame codec noise alone can
give a low ratio between one- and two-frame differences.
"""
from pathlib import Path
from collections import deque
import os,sys,csv
os.environ['OPENCV_OPENCL_RUNTIME']='disabled'
import cv2 as cv
import numpy as np
def cadence(src,table):
    cv.setNumThreads(3)
    stream=cv.VideoCapture(str(src))
    assert stream.isOpened() and abs(stream.get(cv.CAP_PROP_FPS)-24)<1.e-5
    earlier=deque(maxlen=4)
    rows=[]
    while True:
        ok,img=stream.read()
        if not ok:break
        n=len(rows)
        current=cv.resize(img,(256,144),interpolation=cv.INTER_AREA)
        diffs=[cv.norm(current,k,cv.NORM_L1)/current.size for k in earlier]
        diffs.extend([0.]*(4-len(diffs)))
        d1,d2,d3,d4=diffs
        period=2 if n>=2 and d1>1.5 and d2<d1*.26 else 3 if n>=3 and d1>1.5 and d3<d1*.18 else 4 if n>=4 and d1>1.5 and d4<d1*.14 else 0
        rows.append([n,round(n/24.,6),*map(lambda x:round(x,4),diffs),period])
        earlier.appendleft(current)
    stream.release()
    assert len(rows)==2160
    table.parent.mkdir(parents=True,exist_ok=True)
    with table.open('w',encoding='utf8',newline='') as f:
        writer=csv.writer(f)
        writer.writerow(['frame','seconds','lag1','lag2','lag3','lag4','possible_period'])
        writer.writerows(rows)
    print('Decoded images',len(rows))
    print('Check for alternating frames',[r[0] for r in rows if r[-1]])
    print('Slowdowns with short-period motion',[(r[0],r[2],r[3]) for r in rows if r[0]>1 and r[2]>5 and r[3]<r[2]*.7][:45])
    print('Vessel movement, min/max difference',np.min(rows[1572:1643],axis=0)[2:4],np.max(rows[1572:1643],axis=0)[2:4])
if __name__=='__main__':cadence(Path(sys.argv[1]),Path(sys.argv[2]))
