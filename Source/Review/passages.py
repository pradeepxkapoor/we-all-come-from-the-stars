"""Report motion and exposure near each pass boundary, using the decoded film.
Run after the audit and review_frames checks. No graphics context is created.
"""
from pathlib import Path
import sys, csv, argparse, math
sys.path.insert(0,str(Path(__file__).resolve().parent.parent))
from render import CUTS, exposures, FPS
def read(path):
    with open(path,encoding='utf-8',newline='') as f:
        d=list(csv.DictReader(f))
    if len(d)!=2160 or any(float(r['frame'])!=i for i,r in enumerate(d)):
        raise ValueError(f'Frame sequence mismatch in {path}')
    return d
def run(a):
    frames=read(a.measurements or (a.checks/'measurements.csv'))
    motion=read(a.checks/'motion.csv')
    targets=[(t,w,CUTS[i-1][0]+' to '+k) for i,(k,t,w,_) in enumerate(CUTS) if i]
    targets.extend([(2.58,.50,'turn toward the pupil'),(5.65,.67,'through the pupil'),(7.53,.87,'plasma to filaments'),
                    (14.52,.53,'approach to the limb'),(20.37,.5,'first encounter'),(21.29,.5,'second encounter'),
                    (29.89,.84,'toward the bent light'),(35.2,1.72,'dust into rings'),(38.18,.75,'first close pass'),
                    (38.98,.77,'second close pass'),(39.93,.57,'young planet'),(41.12,.73,'impact'),
                    (43.17,.77,'crust to ocean'),(47.32,.8,'waterline'),(49.64,.88,'manta'),(52.18,.93,'through the shoal'),
                    (57.92,.7,'cell division'),(61.93,.86,'heme to folded protein'),(67.62,1.14,'through the vessel wall'),
                    (69.87,1.09,'fiber to pigment'),(75.39,1.26,'passage of the eyelids'),(82.57,.92,'return of the meteor')])
    data=[]
    for t,w,description in sorted(targets):
        first=max(1,math.floor((t-w*.5)*FPS)-3)
        last=min(2159,math.ceil((t+w*.5)*FPS)+3)
        region=range(first,last+1)
        def step(i):return abs(float(frames[i]['avgY'])-float(frames[i-1]['avgY']))
        peak=max(region,key=step)
        delta=max(region,key=lambda i:float(frames[i]['delta']))
        flow=max(region,key=lambda i:float(motion[i]['flow_residual']))
        samples=[exposures((i+.5)/FPS) for i in region]
        data.append(dict(passage=description,seconds=round(t,4),first_inspected=first,last_inspected=last,
             min_exposures=min(samples),max_exposures=max(samples),largest_luma_step=round(step(peak),4),
             luma_frame=peak,largest_pixel_change=frames[delta]['delta'],change_frame=delta,
             peak_flow_residual=motion[flow]['flow_residual'],residual_frame=flow))
    with a.output.open('x',newline='',encoding='utf8') as fp:
        w=csv.DictWriter(fp,fieldnames=list(data[0]))
        w.writeheader()
        w.writerows(data)
    print(len(data),'inspected regions including',len(CUTS)-1,'joins')
    print('Exposure samples per image position',sum(exposures((f+.5)/FPS) for f in range(2160)))
    for s in sorted(data,key=lambda d:-float(d['peak_flow_residual']))[:7]:
        print(s['passage'],s['residual_frame'],s['peak_flow_residual'])
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('checks',type=Path,help='Folder containing measurements.csv and motion.csv')
    p.add_argument('output',type=Path)
    p.add_argument('--measurements',type=Path,help='Explicit measurements.csv when it sits in the sheets folder')
    run(p.parse_args())
