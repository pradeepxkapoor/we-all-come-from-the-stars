"""Kinematic erythrocyte pass with an advected normal and contact projection.

Lengths in 3.91 μm radii. Work in an axially translating frame, slow the
flow to see the cell profiles. Parabolic axial profile with a small pulse,
Jeffery-like rotation of oblate bodies and a positional contact solve.
This is a directed motion study, not a blood rheology or clinical model.
"""
import numpy as np
from physiology import phase as heart_phase
from scipy.spatial import cKDTree
from pathlib import Path
OUT=Path(__file__).resolve().parent/'data'/'flow.npy'
START=61.4
HZ=60
END=67.4
R=4.54
def unit(v):
    return v/np.maximum(1.e-8,np.linalg.norm(v,axis=-1,keepdims=True))
def main():
    rng=np.random.default_rng(3908)
    pts=[[0.,0.,0.]]
    for _ in range(2400):
        if len(pts)>=169:break
        a=rng.uniform(0,2*np.pi)
        r=np.sqrt(rng.uniform())*3.52
        p=np.array([r*np.cos(a),r*np.sin(a),rng.uniform(-22.,8.)])
        if r<1.72 and -1.8<p[2]<6.82:continue
        if r<2.1 and p[2]>.7 and p[0]>0:continue
        if np.min(np.linalg.norm(np.asarray(pts)-p,axis=1))>1.489:pts.append(p)
    n=len(pts);p=np.array(pts)
    size=rng.uniform(.802,1.032,n);size[0]=1.
    seed=rng.random(n)
    z=unit(rng.normal(size=(n,3)))
    x=unit(np.cross(z,unit(rng.normal(size=(n,3)))))
    vel=np.zeros_like(p)
    data=[]
    for frame in range(round((END-START)*HZ)+1):
        t=frame/HZ
        phase=t*.71+np.sin(2.2*t)*.096
        r2=np.sum(p[:,:2]**2,1)
        omega=heart_phase(START+t)
        pulse=1.+.156*np.sin(omega)+.096*np.sin(2*omega-.11)
        vel[:,2]=(.46-5.68*r2/R**2)*pulse
        # A faster centreline slips past slower cells in the near boundary
        # layer. A small transverse variation depends on the passing shear.
        vel[:,2]+=.23*np.sin(1.77*t+seed*18.)*np.sqrt(r2)/R
        vel[:,:2]=.16*np.stack([np.cos(p[:,2]*.61+t),np.sin(p[:,2]*.32-t*1.32)],1)
        vel[:,0]+=-.067*p[:,1]
        vel[:,1]+=.067*p[:,0]
        vel[:,:2]+=.103*np.stack((np.sin(seed*33.+1.92*t),np.cos(24.*seed-2.43*t)),1)*pulse
        p+=vel/HZ
        grad=-2*5.68*p[:,:2]/R**2*pulse
        G=np.zeros((n,3,3));G[:,2,:2]=grad
        e=.5*(G+G.transpose(0,2,1))
        w=G-e
        dz=np.einsum('nij,nj->ni',w-.78*e,z)
        z=unit(z+(dz+(.051+.038*np.sin(1.02*t+seed*29.))[:,None]*np.cross([0,0,1],z))/HZ)
        # An unobstructed cell stays in the focal plane for the first two beats.
        z[0]=[.70*np.sin(phase-.65),.72*np.sin(phase*.89-.78),np.cos(phase-.89)]
        z[0]=unit(z[0])
        x=unit(x-z*np.sum(x*z,axis=1)[:,None])
        y=np.cross(z,x)
        for iteration in range(5):
            p[0]=[.221*np.sin(1.41*t)-.102*max(t-1.9,0.)**2,.179*np.sin(1.61*t),.29*t-.047*np.cos(omega)]
            a,b=cKDTree(p).query_pairs(2.14,output_type='ndarray').T
            d=p[b]-p[a];u=unit(d)
            def support(i):
                return size[i]*np.sqrt(np.maximum(.04,1.-.851*np.sum(u*z[i],axis=1)**2))
            need=support(a)+support(b)+.046
            shift=np.maximum(0.,need-np.linalg.norm(d,axis=1))[:,None]*u*.53
            np.add.at(p,a,-shift);np.add.at(p,b,shift)
            # Keep the optical axis open as the camera draws back.
            r3=np.linalg.norm(p[:,:2],axis=1)
            near=np.clip((p[:,2]-.38)*1.64,0,1)*np.clip(6.3-p[:,2],0,1)
            near*=np.clip(3.45-t,0,1)
            delta=np.minimum(0.,R-size-.11-r3)+np.maximum(0.,(1.4+.31*size)*near-r3)
            delta[0]=0
            p[:,:2]+=unit(p[:,:2])*delta[:,None]
        info=np.zeros((n,4,4),dtype=np.float32)
        info[:,0,:3]=p;info[:,0,3]=size
        info[:,1,:3]=x;info[:,2,:3]=y;info[:,3,:3]=z
        info[:,1,3]=seed
        info[:,2,3]=np.clip(np.sqrt(r2)/R,0,1)
        data.append(info)
    out=np.stack(data)
    np.save(OUT,out)
    print(n,'cell trajectories,',out.shape[0],'samples each, max speed step',np.linalg.norm(np.diff(out[4:,:,:1,:3],axis=0),axis=-1).max())
def bind(r,name,t,prog):
    if name not in r.buffer:
        seq=np.load(OUT)
        buf=r.c.buffer(reserve=seq[0].nbytes,dynamic=True)
        r.buffer[name]=(seq,buf)
        prog['nCells'].value=seq.shape[1]
    seq,buf=r.buffer[name]
    f=np.clip((t-START)*HZ,0.,len(seq)-1.00001)
    i=int(f);v=np.float32(f-i)
    a=seq[i]*(np.float32(1)-v)+seq[i+1]*v
    # Front to back ordering is unnecessary. Keeping consistent identifiers
    # lets the same material coordinates travel with each cell.
    buf.write(a.tobytes());buf.bind_to_storage_buffer(2)
if __name__=='__main__':main()
