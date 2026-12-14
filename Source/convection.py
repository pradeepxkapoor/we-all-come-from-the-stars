"""Periodic, non-dimensional magnetoconvection study for the stellar dive.

The local approximation is incompressible Boussinesq MHD. A parcel moving
up in the imposed adverse thermal gradient has a positive temperature
anomaly. B is in Alfven speed units. Integrate the rotational equations in
a cube of length 2*pi, using Fourier projection and spherical 2/3 cutoff.

  du/dt = P[u x curl u + (curl B) x B + e_y theta] + nu Laplacian u
  dB/dt = curl(u x B) + eta Laplacian B
  dtheta/dt = -div(u theta) + 0.74 u_y + kappa Laplacian theta

This local experiment cannot model the stratification or radiative
transfer of a whole star. All four channels are visual proxies.
"""
from pathlib import Path
import sys,math,time,argparse
import numpy as np
parser=argparse.ArgumentParser()
parser.add_argument('--size',type=int,default=192)
parser.add_argument('--cache-size',type=int,default=160)
parser.add_argument('--count',type=int,default=25)
parser.add_argument('--end',type=float,default=2.36)
parser.add_argument('--start',type=float,default=.89)
parser.add_argument('--out',type=Path,default=Path(__file__).parent/'data'/'convection')
parser.add_argument('--cpu',action='store_true')
a=parser.parse_args()
n=a.size
assert n%2==0 and a.cache_size%2==0 and a.cache_size<=n and a.start<=a.end
a.out.mkdir(exist_ok=True,parents=True)
if a.cpu:
    import scipy.fft as F
    xp=np
    def array(x):return np.array(x,dtype='f4')
    def fft(x):return F.rfftn(x,axes=(-3,-2,-1),workers=4)
    def real(x):return F.irfftn(x,axes=(-3,-2,-1),workers=4)
    def cat(*x):return np.concatenate(x,axis=0)
    def to_np(x):return np.asarray(x)
else:
    import torch as xp
    xp.set_default_device('cuda')
    def array(x):return xp.as_tensor(x,dtype=xp.float32,device='cuda')
    def fft(x):return xp.fft.rfftn(x,dim=(-3,-2,-1))
    def real(x):return xp.fft.irfftn(x,dim=(-3,-2,-1))
    def cat(*x):return xp.cat(x,dim=0)
    def to_np(x):return x.cpu().numpy()
def stack(*x):return xp.stack(x)
def dot(u,v):return u[0]*v[0]+u[1]*v[1]+u[2]*v[2]
def cross(u,v):
    return stack(u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0])
def mag(x):return xp.sqrt(dot(x,x)+1.e-14)
def rms(x):return xp.sqrt((xp.abs(x)**2).mean())
k=array(np.fft.fftfreq(n)*n)
kr=array(np.fft.rfftfreq(n)*n)
# Array axes run z,y,x for the 3D textures. Vector components are x,y,z.
K=[kr[None,None,:],k[None,:,None],k[:,None,None]]
k2=dot(K,K)
mask=(k2<(n/3.)**2)*(k2>.01)
inv=1./(k2+.000000001)
def project(x):
    p=dot(K,x)*inv
    return stack(x[0]-K[0]*p,x[1]-K[1]*p,x[2]-K[2]*p)
def curl(x):return 1j*cross(K,x)
nu=.00184;eta=.00137;diff=.00263
damping=array([nu]*3+[eta]*3+[diff])[:,None,None,None]*k2
def initial():
    rng=np.random.default_rng(88726)
    def spectrum(sigma,count):
        return fft(array(rng.standard_normal((count,n,n,n),dtype='f4')))*xp.exp(-k2/(2.*sigma*sigma))*mask
    u=project(spectrum(3.32,3))
    b=project(spectrum(4.18,3))
    th=spectrum(3.04,1)
    u*=.235/rms(real(u))
    b*=.115/rms(real(b))
    th*=.41/rms(real(th))
    return cat(u,b,th)
def rates(v):
    a=real(cat(v,curl(v[:3]),curl(v[3:6])))
    u=a[:3];b=a[3:6];theta=a[6]
    # Weak guide field, with zero-mean fluctuations throughout.
    b[0]+=.178
    b[1]+=.083
    body=cross(u,a[7:10])+cross(a[10:13],b)
    body[1]+=theta
    raw=fft(cat(body,cross(u,b),u*theta))
    drive=.74*v[1]-1j*dot(K,raw[6:9])
    return cat(project(raw[:3]),curl(raw[3:6]),drive[None])*mask
def step(v,h):
    # Diffusive half-steps surround a three-stage SSP Runge Kutta update.
    d=xp.exp(-damping*(.5*h))
    x=v*d
    y=x+h*rates(x)
    y=.75*x+.25*(y+h*rates(y))
    z=x*(1./3.)+(2./3.)*(y+h*rates(y))
    return z*d
def dump(v,i):
    # Retain the original Fourier coefficients inside a smaller window.
    # sample() projects at full size before cropping and re-normalising.
    m=a.cache_size
    def sample(v):
        if m==n:return real(v)
        x=v
        if a.cpu:
            t=np.r_[0:m//2,n-m//2:n]
            x=x[:,t][:,:,t,:m//2+1]
        else:
            t=xp.cat((xp.arange(m//2),xp.arange(n-m//2,n))).long()
            x=x.index_select(1,t).index_select(2,t)[:,:,:,:m//2+1].contiguous()
        return real(x)*(m/n)**3
    a0=sample(cat(v,curl(v[:3]),curl(v[3:6])))
    u,b,theta,w,j=a0[:3],a0[3:6],a0[6],a0[7:10],a0[10:13]
    # Signed temperature, current-sheet proxy, vorticity and upflow.
    im=stack(.5+.5*xp.tanh(.96*theta),1.-xp.exp(-.161*mag(j)),1.-xp.exp(-.116*mag(w)),.5+.5*xp.tanh(1.13*u[1]))
    packed=np.clip(to_np(im)*255+.5,0.,255.).astype('u1').transpose(1,2,3,0).copy()
    np.save(a.out/f'mhd_{i:02}.npy',packed)
    flux=float((theta*u[1]).mean())
    divergence=float(rms(dot(K,v[:3]))/(rms(v[:3])+1.e-9))
    print('wrote',i,'step',count,'t',round(t,4),'energy',round(float((dot(u,u)+dot(b,b)).mean()*.5),5),'convective flux',round(flux,5),'rel div',round(divergence,8),'peak',round(peak,3),'s',round(time.time()-start,2),flush=True)
    if not np.isfinite(flux) or divergence>.004:raise ArithmeticError('Bad spectral integration')
start=time.time()
state=initial()
count=0;t=0.
for i,until in enumerate(np.linspace(a.start,a.end,a.count)):
    while t<until-1.e-9:
        if count%5==0:
            a0=real(state[:6])
            peak=float((mag(a0[:3])+mag(a0[3:])).max())+.21
            if not math.isfinite(peak) or peak>40:raise ArithmeticError((count,t,peak))
            h0=min(.035,.69*math.tau/(n*peak))
            del a0
        h=float(min(until-t,h0))
        state=step(state,h)
        t+=h;count+=1
    dump(state,i)
