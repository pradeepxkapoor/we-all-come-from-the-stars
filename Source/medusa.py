"""Volumes bounded by thin moving sheets. Layer radiance and optical depth.

The three levels of detail are assigned to fixed animal IDs for the entire
take. No animal changes topology mid-pulse. Projected aperture positions
vary across exposures to integrate defocus at macro distances.
"""
import moderngl as gl
from marine import S,uniform,mesh,camera,E,underwater
import numpy as np
def setup(r):
    c=r.c
    p=c.program(vertex_shader=(S/'bell.vert').read_text('utf8'),fragment_shader=underwater('bell.frag'))
    # Bell, subumbrella, oral arms, scalloped rim, horseshoes, fine tentacles.
    grids=[]
    for level in [0,1,2]:
        a=[64,176,528][level];b=[21,41,108][level]
        hairs=[0,67,264][level]
        arms=[20,64,148][level]
        surfaces=[(0,a,b),(1,a,b),(2,a,6)]
        for j in range(4):
            surfaces.append((3+j,arms,[4,10,30][level]))
            surfaces.append((7+j,[14,41,118][level],[4,7,14][level]))
        if hairs:
            # Each marginal filament has a duplicated vertex edge.
            for j in range(hairs):surfaces.append((20+j,20 if level==1 else 40,1))
        grids.append(mesh(c,p,surfaces))
    dest=c.texture((r.w,r.h),4,dtype='f2')
    dest.filter=gl.NEAREST,gl.NEAREST
    b=c.framebuffer([dest])
    uniform(p,R=(r.w,r.h),noiseTex=0,creatures=12,irradianceWater=14)
    r.buffer['medusae']=p,grids,b,dest
def bind(r,f,prog,x,y,lens):
    a=f-47.32
    if 'medusae' not in r.buffer:setup(r)
    p,grids,b,dest=r.buffer['medusae']
    dest.use(13)
    uniform(prog,bells=13)
    if a<3.30:return
    eye,M,D=camera(a)
    uniform(p,seaOrigin=eye,seaBasis=M,seaLens=D,swimClock=a,jitter=(x,y),pupil=lens)
    b.use();b.clear(0.,0.,0.,0.)
    for k,count in [(0,96),(1,14),(2,1)]:
        uniform(p,level=k,hairs=[0.,67.,264.][k])
        grids[k].render(gl.TRIANGLES,instances=count)
    r.source.use()
if __name__=='__main__':
    for a in np.arange(4.1,8.6,.3):
        eye,M,D=camera(a)
        ctr=np.array([.962-.124*(a-6.75),-5.31+.221*(a-6.75),-10.154+.042*(a-6.75)])
        v=M@(ctr-eye)
        print(round(a,2),v.round(2),np.round(D*v[:2]/v[2],2),'radius',round(.376*D/v[2],2))
