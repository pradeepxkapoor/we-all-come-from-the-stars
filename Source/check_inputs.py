"""Read-only checks for the 90-second cut. Run with the pinned Python environment."""
from pathlib import Path
import csv, struct
import numpy as np
import soundfile as sf
import geometry
from journey import actual,local,LENGTH
from render import CUTS,FPS,exposures
HERE=Path(__file__).resolve().parent
D=HERE/'data'
A=HERE.parent/'Film'/'Score'
def check(ok,detail):
    if not ok:raise ValueError(detail)
def fields(folder,prefix,digits,count,shape):
    previous=None
    for i in range(count):
        p=D/folder/(prefix+str(i).zfill(digits)+'.npy')
        x=np.load(p,mmap_mode='r')
        check(x.shape==shape and x.dtype==np.uint8,p)
        y=x[::7,::7,::7].copy()
        check(y.max()>y.min() and not np.array_equal(y,previous),p)
        previous=y
    print(folder,count,'volumes',shape)
def track(name,shape):
    a=np.load(D/(name+'.npy'))
    check(a.shape==shape and a.dtype==np.float32 and np.isfinite(a).all(),name)
    dist=np.linalg.norm(np.diff(a[:,:,0,:3],axis=0),axis=-1)
    check(dist.max(axis=1).min()>0 and a[:,:,0,3].min()>0,name)
    print(name,a.shape,'peak displacement',float(dist.max()))
    return a
def main():
    check(FPS==24 and LENGTH==90,'sequence settings')
    samples=[exposures((k+.5)/FPS) for k in range(FPS*LENGTH)]
    print(len(samples),'frames and',sum(samples),'shutter samples per pixel, range',min(samples),max(samples))
    last_end=-1.
    for name,c,width,assets in CUTS:
        check(c-width/2>=last_end,name)
        last_end=c+width/2
        check((HERE/'shaders'/(name+'.glsl')).is_file(),name)
        for asset in assets:check((D/asset).is_file(),asset)
    for t in np.linspace(4.98,90.,500):
        check(abs(actual(local(t))-t)<1.e-5,t)
    cues=list(csv.reader((HERE/'Cue sheet.csv').read_text(encoding='utf8').splitlines()))[1:]
    times=[float(c[0]) for c in cues]
    check(times==sorted(times) and times[-1]==90.,'cue times')
    check(all(abs(float(c[0])*FPS-int(c[1]))<=.501 for c in cues),'cue frames')
    print(len(cues),'cues and',len(CUTS),'picture passes')
    fields('web','field_',1,9,(384,384,384))
    fields('convection','mhd_',2,25,(160,160,160,4))
    fields('shock','gas_',2,21,(224,224,224,4))
    fish=track('shoal',(301,2280,2,4))
    check(fish[:,:,0,1].max()<0,'fish surface')
    rbc=track('flow',(361,169,4,4))
    check(np.allclose(np.linalg.norm(rbc[:,:,1:,:3],axis=-1),1.,atol=.0005),'cell frame')
    pts,radii,material,chain,links=geometry.assemble()
    check(len(pts)==4564 and (material==7).sum()==4 and len(set(chain))==4,'assembly')
    protein=np.load(D/'protein.npy')
    check(protein.shape==(176,176,176,4) and protein.max(axis=(0,1,2)).min()>0,'chain fields')
    print(len(pts),'molecular sites,',len(links),'links')
    # Check the exact hierarchy the renderer reads, including the variable
    # radius at the second end of each strand. No geometry is regenerated.
    with np.load(D/'vascular.npz') as tree:
        branches=tree['segs']
        boxes=tree['boxes']
        check(branches.shape==(125585,12) and boxes.shape==(65535,8),'vascular bake')
        check(np.isfinite(boxes).all() and np.isfinite(branches).all(),'vascular coordinates')
        check(np.all(branches[:,[3,11]]>0),'taper radii')
        check(np.array_equal(np.unique(branches[:,7]),np.arange(5)),'tissue layers')
        leaves=boxes[boxes[:,7]<0]
        counts=-leaves[:,7].astype(int)
        offsets=leaves[:,3].astype(int)
        check(np.all(offsets==np.cumsum(counts)-counts) and counts.sum()==len(branches),'leaf coverage')
        bounds=np.repeat(leaves,counts,axis=0)
        for off in [0,4]:
            center=branches[:,off:off+3]
            rad=branches[:,3:4] if off==0 else branches[:,11:12]
            check(np.all(center-rad>=bounds[:,:3]) and np.all(center+rad<=bounds[:,4:7]),'strand extent')
        print(len(branches),'segments in five tissue layers,',len(boxes),'tree nodes')
    with np.load(D/'observer.npz') as mesh:
        tris=mesh['tris']
        check(tris.min()>=0 and tris.max()<len(mesh['pos']) and np.isfinite(mesh['pos']).all(),'observer')
        print(len(tris),'observer triangles')
    for name in ['Orchestra','Stellar sound','Water and air','Heartbeat and breath','Mix']:
        with sf.SoundFile(A/(name+'.wav')) as wav:
            check(wav.samplerate==48000 and wav.channels==2 and len(wav)==4320000,name)
            wav.seek(round(85.92*wav.samplerate))
            check(not wav.read(dtype='float32').any(),name+' silence')
    mid=next(A.glob('*.mid')).read_bytes()
    check(mid[:4]==b'MThd','MIDI')
    print('Five aligned stereo tracks,',len(list(csv.reader((A/'Performance.csv').read_text().splitlines())))-1,'score events')
    print('MIDI format, tracks, ticks per quarter',struct.unpack('>HHH',mid[8:14]))
if __name__=='__main__':main()
