"""Frame by frame photometric QC. Open the highest residuals as strips
before deciding if they are motivated by the direction of the edit.
"""
import argparse,csv,subprocess,json
import numpy as np
from pathlib import Path
import cv2
def inspect(p,out):
    src=cv2.VideoCapture(str(p));rows=[]
    assert src.isOpened(),p
    fps=src.get(cv2.CAP_PROP_FPS)
    n=0;prev=None
    while True:
        ok,frame=src.read()
        if not ok:break
        a=cv2.resize(frame,(320,180),interpolation=cv2.INTER_AREA)
        y=cv2.cvtColor(a,cv2.COLOR_BGR2GRAY).astype('f4')
        if prev is None:prev=y;prev2=y
        q=y-prev;d=q.mean();mad=np.abs(q).mean()
        hp=np.abs(y-2*prev+prev2)
        curv=hp.mean()
        jump=(np.abs(q)>42.).mean()
        frozen=(np.abs(q)<.9).mean()
        clip=(np.min(a,axis=2)>249).mean()
        rows.append([n,n/fps,y.mean(),y.std(),d,mad,curv,jump,clip,frozen])
        prev2=prev;prev=y
        n+=1
    src.release()
    f=np.asarray(rows)
    print(n,'decoded at',fps)
    assert n==2160 and fps==24.
    with open(out,'w',newline='') as fd:
        w=csv.writer(fd);w.writerow(['frame','second','mean','std','delta','motion','residual','big_change','white','unchanged'])
        w.writerows(f.round(6))
    def peaks(i):
        seen=[]
        for j in np.argsort(-np.abs(f[:,i])):
            if any(abs(x-j)<13 for x in seen):continue
            seen.append(j)
            if len(seen)>=12:break
        return ' '.join('%.2fs=%.2f'%(f[j,1],f[j,i]) for j in seen)
    for i in [4,5,6,7,8]:
        print(('Light','Motion','Residual','Large delta','White')[i-4],peaks(i))
    print('Very still lit frames before title',f[(f[:,1]<85.5)&(f[:,2]>10)&(f[:,9]>=.999),0][:30])
    z=subprocess.run(['ffprobe','-v','error','-select_streams','v','-show_entries','frame=best_effort_timestamp_time','-of','json',str(p)],capture_output=True,check=True)
    stamps=np.array([float(k['best_effort_timestamp_time']) for k in json.loads(z.stdout)['frames']])
    err=np.max(np.abs(stamps-np.arange(n)/fps))
    print('Max timestamp error',err)
    assert err<.00015
if __name__=='__main__':
    a=argparse.ArgumentParser()
    a.add_argument('film',type=Path);a.add_argument('table',type=Path)
    p=a.parse_args()
    inspect(p.film,p.table)
