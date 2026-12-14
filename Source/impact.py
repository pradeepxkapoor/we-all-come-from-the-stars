"""Ballistic excavation curtain on the young planet.

Particles start on a growing crater rim. We can seek to any exposure by
restarting each parcel at its staggered ejection time. The three compute
passes deposit trilinear weights and build a continuous scattering medium.
All speeds and densities are in shot coordinates. This is a visual model.
"""
from pathlib import Path
P=Path(__file__).resolve().parent/'shaders'
def bind(renderer,t):
    c=renderer.c
    if 'impact' not in renderer.buffer:
        size=224 if renderer.q>=1.2 else 160
        packets=1048576 if renderer.q>=1.2 else 524288
        grid=c.texture3d((size,)*3,1,dtype='u4')
        cloud=c.texture3d((size,)*3,1,dtype='f2')
        cloud.repeat_x=cloud.repeat_y=cloud.repeat_z=False
        kernel=(P/'impact.comp').read_text(encoding='utf8')
        passes=[c.compute_shader('#version 430\n#define PASS '+str(i)+'\n'+kernel) for i in range(3)]
        passes[2]['densityScale'].value=(size/160.)**3*(524288./packets)/512.
        bins=c.buffer(reserve=64*64*16*4)
        debris=c.buffer(reserve=512*16)
        renderer.buffer['impact']=size,packets,grid,cloud,passes,bins,debris
    n,count,grid,cloud,(reset,eject,filter_mass),bins,debris=renderer.buffer['impact']
    bins.bind_to_storage_buffer(5)
    debris.bind_to_storage_buffer(6)
    grid.bind_to_image(0,read=True,write=True)
    cloud.bind_to_image(1,read=False,write=True)
    groups=n//8
    reset.run(groups,groups,groups)
    c.memory_barrier()
    eject['age'].value=t-44.133
    u=min(1.,max(.0,(t-43.60)/2.12))
    r=.331+.068*u**3*(10.-15.*u+6.*u*u)
    eject['cameraZ'].value=(1.+1./(r*r))**.5
    eject.run(count//256,1,1)
    c.memory_barrier()
    filter_mass.run(groups,groups,groups)
    c.memory_barrier()
    cloud.use(11)
