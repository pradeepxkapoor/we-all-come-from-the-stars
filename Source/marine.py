"""At each shutter sample, rasterise mobile fauna into a distance and radiance
buffer, then integrate scattering and refracted light to that depth in tide.
Topology is regular in surface parameters. The vertices swim in world space.
"""
from pathlib import Path
import numpy as np
import moderngl as gl
from shoal import START,HZ,OUT,manta,unit
HERE=Path(__file__).parent
S=HERE/'shaders'
def E(a,b,x):
    u=float(np.clip((x-a)/(b-a),0.,1.))
    return u**3*(10.-15.*u+6.*u*u)
def camera(a):
    """Underwater continuation of the surface camera, in metres."""
    x=.49+.19*a-.88*E(.02,3.8,a)+.73*E(2.65,5.35,a)-1.02*E(5.25,8.45,a)
    y=-.14-2.18*a+.225*a*a
    y=y+( -5.75+.58*E(5.,8.5,a)-y)*E(3.1,5.25,a)
    z=-.25-1.37*a+.39*E(4.8,7.8,a)+.84*E(6.2,8.55,a)
    # Ease the approach to the translucent bell before the last folds
    # swell across the lens. Animals, caustics and suspended matter
    # retain their own clock. All marine passes use this same position.
    v=float(np.clip((a-7.14)/.83,0.,1.))
    retardation=.406*(.83*v**3*(1.-.5*v)+max(0.,a-7.97))
    z+=retardation
    x-=.064*retardation
    y+=.088*retardation
    o=np.array([x,y,z])
    pitch=-.04+.42*E(.0,1.67,a)+.395*E(1.72,3.38,a)-.737*E(3.10,5.56,a)
    pitch+=.055*E(6.,8.,a)
    yaw=-.165*E(.02,1.42,a)+.39*E(1.5,3.15,a)-.458*E(3.32,5.71,a)+.076*E(5.4,7.91,a)
    bank=.025-.21*E(.00,1.83,a)+.46*E(1.51,3.84,a)-.54*E(3.75,6.3,a)+.51*E(6.1,8.32,a)
    fwd=np.array([np.sin(yaw)*np.cos(pitch),np.sin(pitch),-np.cos(yaw)*np.cos(pitch)])
    right=unit(np.cross(fwd,[0,1,0]))
    up=unit(np.cross(right,fwd))
    c,s=np.cos(bank),np.sin(bank)
    M=np.stack([right*c+up*s,up*c-right*s,fwd],axis=0)
    focal=.980-.29*E(.3,2.44,a)+.255*E(3.10,5.71,a)+.31*E(6.1,8.14,a)
    return o,M,focal
def uniform(prog,**kw):
    for k,v in kw.items():
        if k not in prog:continue
        if isinstance(v,np.ndarray):
            if v.ndim==2:prog[k].write(v.astype('f4').tobytes())
            else:prog[k].value=tuple(float(x) for x in v)
        else:prog[k].value=v
def mesh(c,prog,grids):
    pos=[];idx=[];off=0
    for typ,m,n in grids:
        v,u=np.mgrid[:n+1,:m+1].reshape(2,-1)
        pos.append(np.stack([u/m,v/n,u*0.+typ],axis=1))
        start=(u+m*v+v)[(v<n)&(u<m)]+off
        idx.append(start[:,None]+np.array([0,1,m+2,0,m+2,m+1]))
        off+=(m+1)*(n+1)
    vb=c.buffer(np.concatenate(pos,axis=0).astype('f4').tobytes())
    ib=c.buffer(np.concatenate(idx,axis=0).astype('i4').tobytes())
    return c.vertex_array(prog,[(vb,'3f','grid')],ib)
def underwater(name):
    return (S/name).read_text('utf8').replace('#include "rays"',(S/'sunwater.glsl').read_text('utf8'))
def setup(r):
    c=r.c
    prog=c.program(vertex_shader=(S/'swim.vert').read_text('utf8'),fragment_shader=underwater('scales.frag'))
    fish=mesh(c,prog,[(0,21,11),(1,5,7),(2,7,3),(3,6,2),(4,5,2),(5,5,2)])
    whale=mesh(c,prog,[(10,416,148),(11,98,24),(12,86,41),(13,86,41),(14,31,16),(15,31,16),
                        (16,43,17),(17,49,16),(18,12,4),(19,12,4)])
    F=c.texture((r.w,r.h),4,dtype='f2')
    F.filter=gl.NEAREST,gl.NEAREST
    b=c.framebuffer([F],c.depth_renderbuffer(F.size))
    seq=np.load(OUT)
    buf=c.buffer(reserve=seq[0].nbytes,dynamic=True)
    uniform(prog,R=(r.w,r.h),noiseTex=0,irradianceWater=14)
    r.buffer['sea']=prog,fish,whale,F,b,seq,buf
    # Light-space occlusion shares positions and articulation with the
    # camera. A lower-tessellation silhouette is sufficient for soft shadows.
    code=(S/'swim.vert').read_text('utf8').replace('#version 430','#version 430\n#define SUN_PROJECTOR 1')
    sh=c.program(vertex_shader=code,fragment_shader='#version 430\nvoid main(){}')
    shoal=mesh(c,sh,[(0,13,7),(1,5,4),(2,4,2)])
    wings=mesh(c,sh,[(10,154,58),(11,36,7),(12,38,11),(13,38,11)])
    z=c.depth_texture((2048,2048))
    z.compare_func='<='
    z.filter=(gl.LINEAR,gl.LINEAR)
    z.repeat_x=z.repeat_y=False
    shell=c.framebuffer(depth_attachment=z)
    r.buffer['sunprofile']=[sh,shoal,wings,shell,z,None]
def track(buf,seq,age):
    k=min(len(seq)-1.001,max(0.,HZ*age))
    i=int(k);fraction=np.float32(k-i)
    buf.write((seq[i]+(seq[i+1]-seq[i])*fraction).tobytes())
    buf.bind_to_storage_buffer(7)
def bind(r,f,post,x,y):
    c=r.c
    a=max(-.1,f-START)
    if 'sea' not in r.buffer:setup(r)
    p,fish,whale,F,b,seq,buf=r.buffer['sea']
    eye,M,focal=camera(a)
    kw=dict(seaOrigin=eye,seaBasis=M,seaLens=focal,swimClock=a)
    import photons
    photons.bind(r,f)
    atlas=r.buffer['sunprofile']
    sh,shoal,wings,shell,z,previous=atlas
    visibility=E(.32,1.09,a)*(1.-E(5.04,5.79,a))
    uniform(post,**kw,creatures=12,irradianceWater=14,sunDepth=11,shadowAmount=visibility)
    uniform(p,sunDepth=11,shadowAmount=visibility)
    z.use(11)
    F.use(12)
    if a<.06 or a>6.19:return
    c.disable(gl.BLEND);c.enable(gl.DEPTH_TEST)
    frame=int(f*24)
    if visibility>0 and frame!=previous:
        sa=(frame+.5)/24.-START
        track(buf,seq,sa)
        shell.use()
        shell.clear(depth=1.)
        uniform(sh,rayCentre=manta(sa),swimClock=sa)
        shoal.render(gl.TRIANGLES,instances=seq.shape[1])
        wings.render(gl.TRIANGLES,instances=3)
        atlas[-1]=frame
    track(buf,seq,a)
    b.use();b.clear(0.,0.,0.,0.,depth=1.)
    uniform(p,**kw,jitter=(x,y),rayCentre=manta(a))
    fish.render(gl.TRIANGLES,instances=seq.shape[1])
    if a<5.8:whale.render(gl.TRIANGLES,instances=3)
    c.disable(gl.DEPTH_TEST);c.enable(gl.BLEND)
    r.source.use()
