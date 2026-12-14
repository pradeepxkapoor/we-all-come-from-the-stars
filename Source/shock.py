"""Directional Euler integrator for ejecta meeting a clumpy wind.
Run with Python shock.py 384 224 21. Caches are logarithmically packed,
smoothed before resampling, in XYZ memory order with X fastest.
"""
import os,sys,struct,time,math
import numpy as np,moderngl as gl
from pathlib import Path
from PIL import Image
root=Path(__file__).parent
N,M,K=map(int,sys.argv[1:4])
out=root/'data'/'shock'
out.mkdir(parents=True,exist_ok=True)
c=gl.create_standalone_context(require=430,**({'backend':'egl'} if sys.platform=='linux' else {}))
print(c.info['GL_RENDERER'],flush=True)
noise=c.texture3d((128,)*3,1,np.random.default_rng(991).integers(256,size=(128,)*3,dtype='u1').tobytes())
noise.use(0)
state=[[c.texture3d((N,)*3,s,dtype='f4') for s in (4,2)] for i in range(2)]
speed=c.buffer(reserve=8);speed.bind_to_storage_buffer(0)
solver=c.compute_shader((root/'shaders'/'shock.comp').read_text())
solver['N']=N
dump=c.compute_shader("""#version 430
layout(local_size_x=8,local_size_y=8,local_size_z=4) in;
layout(binding=1) uniform sampler3D d;
layout(binding=2) uniform sampler3D th;
layout(binding=4,rgba8) writeonly uniform image3D o;
void main(){
 ivec3 p=ivec3(gl_GlobalInvocationID);
 vec3 uv=(vec3(p)+.5)/vec3(imageSize(o));
 vec4 D=textureLod(d,uv,0.);
 vec2 H=textureLod(th,uv,0.).rg;
 vec4 a=vec4(log2(1.+6.*D.x)/10.,log2(1.+5000.*max(0.,H.x-.00032))/17.,H.y,length(D.yzw)*.50);
 imageStore(o,p,a);
}""")
packed=c.texture3d((M,)*3,4)
packed.bind_to_image(4,read=False,write=True)
def run(axis,dt,init=0):
    for i,a in enumerate(state[0]):a.bind_to_image(i,read=True,write=False)
    for i,a in enumerate(state[1]):a.bind_to_image(i+2,read=False,write=True)
    solver['mode']=1-init;solver['axis']=axis;solver['dt']=dt
    solver.run(N//8,N//8,N//4); c.memory_barrier()
    state.reverse()
def cache(j):
    state[0][0].use(1);state[0][1].use(2)
    dump.run(M//8,M//8,M//4);c.memory_barrier()
    a=np.frombuffer(packed.read(),np.uint8).reshape(M,M,M,4)
    np.save(out/f'gas_{j:02}.npy',a)
    b=a.astype('f')/255.
    proj=(np.maximum(0,b[...,1]-.09)**1.6*(.28+b[...,0])*(.46+b[...,2])).sum(0)
    Image.fromarray((255*(1-np.exp(-proj*9/M))).astype('u1')).save(out/f'test_{j:02}.png')
start=time.time()
speed.clear(); run(0,0.,1)
v,b=struct.unpack('fI',speed.read())
t=0;step=0;bad=0
times=np.linspace(0,1,K)**1.36*.935
for j,target in enumerate(times):
    while t<target-1e-7:
        dt=min(.49/v,(target-t)*N*.5)
        speed.clear()
        for a in ([0,1,2] if step%2==0 else [2,1,0]):run(a,dt)
        v,b=struct.unpack('fI',speed.read());bad+=b
        t+=dt*2/N;step+=1
        if v>18 or not math.isfinite(v) or step>2400:raise RuntimeError((step,t,v,bad))
    cache(j)
    print('cache',j,'steps',step,'t',round(t,4),'speed',round(v,2),'fallbacks',bad,'s',round(time.time()-start,2),flush=True)
