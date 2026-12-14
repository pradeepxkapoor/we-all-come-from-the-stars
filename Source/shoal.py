"""A bait ball disturbed by a passing manta. Metres in the marine set.

Relax toward local headings. Long-range steering follows two curved paths.
Short-range exclusion respects a moving, enlarged silhouette of the ray.
Stable per-fish identity keeps patterns and tail strokes phase-coherent.
"""
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree
OUT=Path(__file__).parent/'data'/'shoal.npy'
HZ=48
DURATION=6.25
START=47.32
def unit(a):
    return a/np.maximum(1.e-7,np.linalg.norm(a,axis=-1,keepdims=True))
def manta(t):
    a=t-2.25
    return np.array([-.36+1.04*a,-1.84+.20*a+.11*np.sin(1.65*t),-6.94+1.32*a])
def simulate():
    rng=np.random.default_rng(811244)
    n=2280
    # Two streams travel east on the front side of a vortex and curl up
    # under the backlit surface. A few solitary fish run the other way.
    groups=np.repeat(np.arange(4),[1300,690,210,80])
    rand=rng.uniform(0.,1.,(n,8))
    width=np.array([1.07,1.33,.65,1.46])[groups]
    angle=rand[:,0]*np.array([2.94,4.02,2.54,1.44])[groups]+np.array([-3.10,-.27,-2.25,1.32])[groups]
    centre=np.array([[.19,-1.43,-6.9],[-.27,-1.15,-9.86],[1.,-1.57,-4.04],[.14,-3.49,-9.05]])[groups]
    radius=np.array([3.46,4.27,3.96,3.17])[groups]+(rand[:,1]-.5)*width
    p=centre+np.stack([radius*np.sin(angle),width*(rand[:,2]-.5)+.38*np.sin(angle*2.01),radius*np.cos(angle)],1)
    p+=rng.normal(0,.095,(n,3))
    sign=np.array([1,1,-1,-1])[groups]
    def drift(p,t):
        c=centre+np.array([.43*t,-.38*t+.055*t*t,-.51*t])
        delta=p-c
        h=delta.copy(); h[:,1]=0
        tangent=unit(h[:,[2,1,0]]*[1,0,-1])*sign[:,None]
        tangent[:,1]=.371*np.sin(t*2.52+1.03*p[:,0]+.53*p[:,2])
        tangent[:,1]+=.111*np.sin(p[:,2]*1.3)
        tangent[:,0]+=.144
        bend=radius-np.linalg.norm(h,axis=1)
        v=unit(tangent)*1.52+np.array([.32,-.29,-.54])
        v+=.59*unit(h)*bend[:,None]
        v[:,1]+=-.71*delta[:,1]
        return v
    v=drift(p,0.)
    speed=1.12+.87*rand[:,3]
    length=(.103+.143*rand[:,4]**1.68)*np.array([1.,.98,1.17,1.48])[groups]
    data=[];dt=1./HZ
    for i in range(-15,int(HZ*DURATION)+1):
        t=i*dt
        if i>=0:
            a=np.empty((n,2,4),'f4')
            a[:,0,:3]=p;a[:,0,3]=length
            a[:,1,:3]=v;a[:,1,3]=rand[:,5]
            data.append(a)
        tree=cKDTree(p)
        ds,idx=tree.query(p,k=8,distance_upper_bound=.87)
        ws=np.exp(-3.38*ds[:,1:]**2)
        near=np.where(idx[:,1:]<n,idx[:,1:],np.arange(n)[:,None])
        total=np.maximum(.014,ws.sum(1,keepdims=True))
        alignment=(ws[:,:,None]*v[near]).sum(1)/total
        q=p[:,None,:]-p[near]
        cohesion=-(ws[:,:,None]*q).sum(1)/total
        d=np.linalg.norm(q,axis=2)
        d0=(length[:,None]+length[near])*.46
        repulse=(np.maximum(0,d0-d)[:,:,None]*unit(q)).sum(1)
        steer=1.54*drift(p,t)+.82*alignment+1.13*cohesion+12.67*repulse
        apex=manta(t+.18)
        rel=p-apex
        w=.632*rel[:,0]+.775*rel[:,2];u=.775*rel[:,0]-.632*rel[:,2]
        b=rel[:,1]-.083*w
        safedist=(u/3.22)**2+(b/1.05)**2+(w/1.81)**2
        norm=np.stack([.775*u/8.+.632*w/3.,b,-.632*u/8.+.775*w/3.],1)
        startle=np.clip(1.88-safedist,0,1)
        steer+=unit(norm)*(startle*9.41)[:,None]
        # The split propagates through the school.
        front=np.exp(-2.1*(t-1.18-.118*p[:,0]-.107*(p[:,2]+6.))**2)
        steer[:,1]+=.66*front*np.tanh(2.45*(p[:,1]+1.87))
        steer[:,1]-=np.maximum(0.,p[:,1]+.71)*6.8
        steer+=.105*np.sin(14.5*rand[:,:3]+t*5.31)
        v+=np.clip(4.5*dt+startle[:,None]*.12,0,.38)*(unit(steer)*(speed+startle*.97+.48*front)[:,None]-v)
        p+=dt*v
        p[:,1]=np.minimum(-.24,p[:,1])
        # Project extremely close neighbours apart without changing IDs.
        ids=cKDTree(p).query_pairs(.184,output_type='ndarray')
        if len(ids):
            a,b=ids.T
            diff=p[a]-p[b]
            ellipsoid=unit(v[a]+v[b])
            factor=.39+.61*np.sum(unit(diff)*ellipsoid,1)**2
            overlap=np.maximum(0.,.5*(length[a]+length[b])*factor-np.linalg.norm(diff,axis=1))
            change=.46*overlap[:,None]*unit(diff)
            np.add.at(p,a,change);np.add.at(p,b,-change)
    cache=np.array(data)
    assert np.isfinite(cache).all()
    print('Fish',cache.shape,'minimum depth',-cache[:,:,0,1].max(),'largest step',np.max(np.linalg.norm(np.diff(cache[:,:,0,:3],axis=0),axis=-1)))
    np.save(OUT,cache)
if __name__=='__main__':simulate()
