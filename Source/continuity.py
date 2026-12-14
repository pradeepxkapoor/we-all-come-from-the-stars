"""Continuity audit for the brief. The cut sheet and ears decide what
a peak means. Flow estimates do not prove that a cut is seamless."""
import cv2 as cv, numpy as np, csv, sys
from pathlib import Path
from journey import actual
from render import CUTS

def run(src,output):
    cap=cv.VideoCapture(str(src))
    if not cap.isOpened():raise FileNotFoundError(src)
    w,h=256,144
    y,x=np.mgrid[:h,:w].astype('f4')
    p=np.stack((x-w/2,y-h/2),-1)
    radial=p/np.maximum(13,np.linalg.norm(p,axis=2,keepdims=True))
    tangent=radial[:,:,::-1].copy()
    tangent[:,:,0]=-radial[:,:,1]
    tangent[:,:,1]=radial[:,:,0]
    rows=[];last=None;lp=None
    while True:
        ok,frame=cap.read()
        if not ok:break
        g=cv.cvtColor(cv.resize(frame,(w,h),interpolation=cv.INTER_AREA),cv.COLOR_BGR2GRAY)
        if last is None:last=g
        v=cv.calcOpticalFlowFarneback(last,g,None,.5,4,13,3,5,1.2,0)
        warped=cv.remap(g,x+v[:,:,0],y+v[:,:,1],cv.INTER_LINEAR,borderMode=cv.BORDER_REPLICATE)
        e=np.abs(warped.astype(float)-last)
        raw=np.abs(g.astype(float)-last)
        if lp is None:lp=v
        speed=np.linalg.norm(v,axis=2)
        delta=np.linalg.norm(v-lp,axis=2)
        grad=cv.Sobel(last,cv.CV_32F,1,0)**2+cv.Sobel(last,cv.CV_32F,0,1)**2
        conf=(grad>300).astype('f4')+.025
        m=conf.mean()
        zoom=np.sum(v*radial,axis=2)
        turn=np.sum(v*tangent,axis=2)
        def weighted(b):return float((conf*b).mean()/m)
        rows.append([len(rows),len(rows)/24,raw.mean(),e.mean(),float(np.mean(e>30)),weighted(speed),weighted(delta),
                     weighted(zoom),weighted(turn),weighted(v[:,:,0]),weighted(v[:,:,1]),g.mean(),g.std()])
        last=g;lp=v
    cap.release()
    a=np.array(rows)
    with open(output,'w',newline='') as fp:
        w=csv.writer(fp)
        w.writerow('frame second change flow_residual residual_above_30 speed acceleration zoom bank vx vy mean std'.split())
        w.writerows(a.round(5))
    for col,title in [(3,'Compensated'),(6,'Flow change')]:
        p=[]
        for i in np.argsort(-a[:,col]):
            if all(abs(i-j)>14 for j in p):p.append(i)
            if len(p)>=15:break
        print(title,' '.join(f'{i/24:.2f}s={a[i,col]:.2f}' for i in p))
    print("Pass, time, 95th percentile residual, radial motion before/after, stillest frame")
    for name,t,width,assets in CUTS[1:]:
        left,right=round((t-width/2)*24),round((t+width/2)*24)
        active=a[left:right+1]
        print(name,f'{t:.2f}',*[round(float(y),2) for y in (np.quantile(active[:,3],.95),a[left-5:left,7].mean(),a[right:right+5,7].mean(),active[:,5].min())])
if __name__=='__main__':run(Path(sys.argv[1]),Path(sys.argv[2]))
