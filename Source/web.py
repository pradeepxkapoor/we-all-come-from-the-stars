"""Periodic, matter-dominated particle-mesh experiment in log scale factor.
GPU production run: python web.py 384 46. Cached volumes are also supplied.
One equal-mass tracer per initial lattice cell, CIC on deposit and sampling.
All coordinates in mesh cells. No baryon microphysics or calibrated cosmology.
"""
from pathlib import Path
import sys, time, math
import torch as T
import numpy as np
from PIL import Image
N=int(sys.argv[1]) if len(sys.argv)>1 else 384
K=int(sys.argv[2]) if len(sys.argv)>2 else 46
out=Path(__file__).parent/'data'/'web'
out.mkdir(exist_ok=True,parents=True)
device="cuda" if T.cuda.is_available() else "cpu"
T.set_default_device(device)
T.manual_seed(19344)
t0=time.time()
print(device, N**3, 'tracers', flush=True)
grid=T.arange(N,dtype=T.float32)
def cic(x,field=None):
    base=T.floor(x).to(T.int32)
    f=x-base
    i0=base.remainder(N)
    i1=(i0+1).remainder(N)
    if field is None: acc=T.zeros(N**3)
    else: acc=T.zeros_like(x)
    for a in range(8):
        w=1.
        idx=0
        for j in range(3):
            yes=a>>j&1
            idx=idx*N+(i1[j] if yes else i0[j])
            w=w*(f[j] if yes else 1-f[j])
        ind=idx.flatten().long()
        if field is None: acc.scatter_add_(0,ind,w.flatten())
        else:
            for j in range(3):
                acc[j].addcmul_(field[j].flatten().index_select(0,ind).view_as(w),w)
    return acc.view(N,N,N) if field is None else acc
k=T.fft.fftfreq(N)*math.tau
ks=(k[:,None,None],k[None,:,None],T.fft.rfftfreq(N)[None,None,:]*math.tau)
kk=sum(b*b for b in ks)
kk[0,0,0]=1
def displacement(d):
    spectrum=T.fft.rfftn(d)*T.exp(-.14*kk)/kk
    spectrum[0,0,0]=0
    return T.stack([T.fft.irfftn(spectrum*(1j*b)) for b in ks])
# Smooth turnover and a high-frequency cutoff, deliberately chosen for this shot.
k0=math.tau*3.6/N
seed=T.fft.rfftn(T.randn(N,N,N)) * (kk**.25/(1+kk/(k0*k0))**.96)*T.exp(-.95*kk)
seed[0,0,0]=0
d=T.fft.irfftn(seed)
v=displacement(.19*d/T.std(d))
x=T.stack(T.meshgrid(grid,grid,grid,indexing='ij'))+v
h=math.log(28)/K
drag=math.exp(-.5*h)
v*=math.exp(-h*.5)
save=sorted(set(int(round((k/8)**.83*K)) for k in range(9)))
for i in range(K+1):
    rho=cic(x)
    if i in save:
        a=T.log1p(rho*2).mul(38).clamp(0,255).byte().cpu().numpy()
        np.save(out/f"field_{save.index(i)}.npy",a)
        proj=T.log1p(rho[:N//3].pow(1.52).mean(0)*.58).mul(124).clamp(0,255).byte().cpu().numpy()
        Image.fromarray(proj).save(out/f"view_{save.index(i)}.png")
        print('step',i,'mean and peak',float(rho.mean()),float(rho.max()),'s',round(time.time()-t0,1),flush=True)
    if i==K: break
    accel=cic(x,displacement(rho-1))
    v.mul_(drag).add_(accel,alpha=3*(1-drag))
    x.add_(v,alpha=h).remainder_(N)
print(save,flush=True)
