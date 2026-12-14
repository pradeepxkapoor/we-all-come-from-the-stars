"""Refract a stratified sun through the wave grid seen by the camera on the GPU.

Accumulate fixed-point energy on twenty four slant depth planes. One field is held
across each 24 fps shutter. Resolve again at every new frame center.
"""
from pathlib import Path
import math
import moderngl as gl
S=Path(__file__).resolve().parent/'shaders'
def bind(r,f):
    c=r.c
    if 'photons' not in r.buffer:
        p=c.compute_shader((S/'photons.comp').read_text('utf8').replace('#include "swell"',(S/'swell.glsl').read_text('utf8')))
        n=512 if r.q>=1.2 else 320
        size=(n,n,24)
        flux=c.texture3d(size,1,dtype='u4')
        result=c.texture3d(size,1,dtype='f2')
        result.repeat_x=result.repeat_y=result.repeat_z=False
        result.filter=(gl.LINEAR,gl.LINEAR)
        p['seaBands']=15
        r.buffer['photons']=[p,n,flux,result,None]
    state=r.buffer['photons']
    p,n,flux,result,frame=state
    index=math.floor(f*24)
    if index!=frame:
        size=6*n
        p['emitSize']=size
        flux.bind_to_image(0,read=True,write=True)
        result.bind_to_image(1,read=False,write=True)
        for mode,w,z in [(0,n,24),(1,size,1),(2,n,24)]:
            p['mode']=mode
            p.run(w//16,w//16,z)
            c.memory_barrier()
        state[-1]=index
    result.use(14)
