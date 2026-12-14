"""Read every decoded frame. Make 144-frame inspection sheets and per-frame measurements."""
from pathlib import Path
import subprocess as sp
import sys,csv,hashlib
import cv2 as cv,numpy as np
def run(movie,out):
 out.mkdir(parents=True,exist_ok=True)
 cv.setNumThreads(3)
 cap=cv.VideoCapture(str(movie))
 if not cap.isOpened():raise OSError(movie)
 n=0
 w,h=160,90
 seen={}
 maxEdge=[];table=[]
 last=None; last_y=None; hist0=None
 while True:
    ok,im=cap.read()
    if not ok:break
    height,width,_=im.shape
    if n%144==0:sheet=np.full((12*(h+16),12*w,3),14,dtype='uint8')
    a=cv.resize(im,(w,h),interpolation=cv.INTER_AREA)
    y=cv.cvtColor(im,cv.COLOR_BGR2GRAY)
    c=(n%12)*w;r=(n%144//12)*(h+16)
    sheet[r:r+h,c:c+w]=a
    label=f'{n:04d}' if n%12 else f'{n:04d}   {n/24:04.1f}s'
    cv.putText(sheet,label,(c+3,r+h+12),cv.FONT_HERSHEY_SIMPLEX,.38,(178,200,208),1,cv.LINE_AA)
    digest=hashlib.blake2b(im,digest_size=12).hexdigest()
    old=seen.get(digest,-1)
    seen[digest]=n
    lap=cv.Laplacian(y,cv.CV_16S)
    score=cv.mean(cv.convertScaleAbs(lap))[0]
    mu,sigma=cv.meanStdDev(y)
    al,bl,cl,_=cv.mean(im)
    hist=cv.calcHist([y],[0],None,[64],[0,256])/(height*width)
    dc=0 if last is None else cv.mean(cv.absdiff(last_y,y))[0]
    dh=0 if last is None else cv.compareHist(hist,hist0,cv.HISTCMP_BHATTACHARYYA)
    l=cv.resize(y,(48,27),interpolation=cv.INTER_AREA)
    zl=cv.resize(cv.convertScaleAbs(lap),(48,27),interpolation=cv.INTER_AREA)
    d=0 if last is None else cv.minMaxLoc(cv.absdiff(l,last))[1]
    high=cv.countNonZero(cv.threshold(y,250,255,cv.THRESH_BINARY)[1])/(height*width)
    row=[n,n/24,old,mu.item(),sigma.item(),cl,bl,al,score,float(zl.max()),dc,dh,d,high,digest]
    table.append([round(v,7) if isinstance(v,float) else v for v in row])
    last=l;last_y=y;hist0=hist
    if n%144==143:
        cv.imwrite(str(out/f'{n//144:02}.jpg'),sheet,[cv.IMWRITE_JPEG_QUALITY,96])
        print(f'{n//144:02}.jpg {n-143} to {n}',flush=True)
    n+=1
 cap.release()
 assert n==2160,n
 with (out/'measurements.csv').open('w',encoding='utf8',newline='') as fp:
    x=csv.writer(fp)
    x.writerow('frame sec duplicate_of avgY stdY red green blue laplacian maxLocalDetail delta histogram maxLocalDelta over250 blake2'.split())
    x.writerows(table)
 print('Full-resolution images',width,height,n,'distinct',len(seen),'duplicate lit before title',[v[0] for v in table if v[2]>=0 and v[0]<2062])
 for col in [8,9,11,12,13]:
    top=[]
    for i in sorted(range(n),key=lambda i:-table[i][col]):
        if all(abs(i-j)>10 for j in top):top.append(i)
        if len(top)==9:break
    print(col,' '.join(f'{i}: {table[i][col]:.4f}' for i in top))
if __name__=='__main__':run(Path(sys.argv[1]),Path(sys.argv[2]))
