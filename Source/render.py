"""We All Come From the Stars • OpenGL 4.3 offscreen renderer.
Frames are exposed at bin centres. A short arbitrary frame interval is reproducible
without advancing from frame 0 because the heavy simulations are baked separately.
"""
import argparse,os,sys,time,math,json,subprocess as sp
from pathlib import Path
from collections import OrderedDict
from physiology import phase as heart_phase
import numpy as np
from PIL import Image
import moderngl as gl
BASE=Path(__file__).resolve().parent
S=BASE/'shaders'
D=BASE/'data'
FPS=24
from journey import LENGTH, local, transitions, crossing
# Dissolves are specified by centre and full width, in seconds.
# All passes draw in absolute time, including overlaps.
CUTS=transitions([
 ('origins',0,0,['eye.jpg','iris.jpg','salt.jpg']),
 ('sun',8.15,1.02,['sdo0171.jpg','sdo0304.jpg','sdo0193.jpg']),
 ('furnace',14.15,.95,[]),
 ('carbon',18.08,1.04,[]),
 ('collapse',21.95,.66,[]),
 ('nova',25.363,.74,['remnant.jpg']),
 ('dust',32.8,2.14,['remnant.jpg']),
 ('world',38.91,.103,['clouds.jpg','earth.jpg']),
 ('tide',49.58,.47,[]),
 ('cells',53.4,1.48,[]),
 ('heme',58.85,.84,[]),
 ('blood',62.29,.98,[]),
 ('tissue',64.865,.12,['eye.jpg','iris.jpg']),
 ('eye',69.91,.22,['profile.jpg','iris.jpg']),
 ('profile',73.53,.12,['profile.jpg','iris.jpg']),
 ('shore',76.145,.589,['profile.jpg']),
 ('title',82.41,.36,['lettering.png'])])
SHOT_ID={v[0]:i for i,v in enumerate(CUTS)}
# Sample count is locked per shot, raised for the fastest motion / focus pulls.
# Ranges use integer frame boundaries with no changes inside a shutter.
BUDGET={'origins':22,'sun':24,'furnace':23,'carbon':24,'collapse':22,
        'nova':23,'dust':22,'world':24,'tide':27,'cells':32,'heme':34,
        'blood':41,'tissue':38,'eye':32,'profile':32,'shore':26,'title':5}
def exposures(t,solo=None):
    n=max(BUDGET[k] for k,w,p in cues(t)) if not solo else BUDGET[solo]
    f=t
    if 66.32<f<69.93:n=max(n,46)
    if 45.49<f<47.68:n=max(n,44)
    if 47.32<f<55.92:n=max(n,32)
    # The shortest bubble streaks and scales move furthest during entry.
    # Additional sub-samples keep the camera crossing continuous.
    if 46.57<f<47.2:n=max(n,52)
    if 47.2<=f<48.38:n=max(n,64)
    if 48.38<=f<51.24:n=max(n,44)
    if 4.35<f<6.94:n=max(n,28)
    if 30.40<f<33.25:n=max(n,24)
    if 34.36<f<37.09:n=max(n,36)
    if 37.09<=f<39.70:n=max(n,40)
    t=local(f)
    if 44.00<t<46.52:n=max(n,36)
    if 64.8<t<65.78:n=max(n,56)
    if 76.0<t<78.0:n=max(n,28)
    return n
VERT="""#version 430
void main(){
vec2 q=vec2((gl_VertexID<<1)&2,gl_VertexID&2);
gl_Position=vec4(q*2.-1.,0.,1.);
}"""
def ramp(a,b,t):
    x=min(1,max(0,(t-a)/(b-a)))
    return x*x*(3-2*x)
def cues(t):
    for j,(name,cut,length,assets) in enumerate(CUTS):
        a=ramp(cut-length*.5,cut+length*.5,t) if j else 1.
        if j+1<len(CUTS):
            _,c,w,_=CUTS[j+1]
            a*=1-ramp(c-w*.5,c+w*.5,t)
        if a>0:yield name,a,assets
def setu(prog,**vals):
    for key,v in vals.items():
        if key in prog: prog[key].value=v
class Renderer:
    def __init__(self,w,h,quality=1):
        self.w=w;self.h=h;self.q=quality
        # Keep individual desktop GPU submissions short when a shutter
        # includes two relativistic passes at full resolution.
        self.sync_windows=sys.platform=='win32' and w>=1280 and quality>=1.2
        c=self.c=gl.create_standalone_context(require=430,**({'backend':'egl'} if sys.platform=='linux' else {}))
        print(c.info['GL_RENDERER'], w,h,"quality",quality,flush=True)
        if 'llvmpipe' in c.info['GL_RENDERER'].lower() and w>=1280:raise RuntimeError("No hardware graphics context")
        require_gpu=os.environ.get('STARS_EXPECT_GPU')
        if require_gpu and require_gpu.lower() not in c.info['GL_RENDERER'].lower():
            raise RuntimeError('This pass requires '+require_gpu)
        self.radiance=c.texture((w,h),4,dtype='f4' if quality>=1.2 else 'f2')
        self.radiance.repeat_x=self.radiance.repeat_y=False
        self.source=c.framebuffer([self.radiance])
        self.screen=c.framebuffer([c.texture((w,h),4)])
        self.programs={}
        self.textures=OrderedDict()
        self.buffer={}
        self.noise=c.texture3d((128,)*3,4,np.random.default_rng(7832).integers(256,size=(128,)*3+(4,),dtype='u1').tobytes())
        self.noise.use(0)
        self.map=self.readimage('starmap.png')
        self.map.use(1)
        c.blend_func=gl.ONE,gl.ONE
        self.lens=self.program('lens')
    def readimage(self,filename):
        pic=Image.open(D/filename)
        if pic.mode not in ('RGB','L','RGBA'):pic=pic.convert('RGB')
        raw=pic.tobytes()
        obj=self.c.texture(pic.size,len(pic.getbands()),raw,alignment=1)
        if filename in ('clouds.jpg','earth.jpg'):
            # Confirm both geographic plates made the trip to graphics memory.
            self.c.finish()
            if obj.read(alignment=1)!=raw:
                raise RuntimeError('Texture upload failed for '+filename)
        obj.build_mipmaps()
        if filename in ('clouds.jpg','earth.jpg'):
            self.c.finish()
            if not any(obj.read(level=int(math.log2(max(pic.size))),alignment=1)):
                raise RuntimeError('Incomplete mip pyramid for '+filename)
        obj.filter=(gl.LINEAR_MIPMAP_LINEAR,gl.LINEAR)
        return obj
    def bind(self,filename,slot):
        if filename in self.textures:
            self.textures.move_to_end(filename)
        else:
            if str(filename).endswith('.npy'):
                a=np.load(D/filename)
                obj=self.c.texture3d(a.shape[:3][::-1],a.shape[3] if a.ndim==4 else 1,a.tobytes())
                if 'gas_' in filename:obj.repeat_x=obj.repeat_y=obj.repeat_z=False
            else:obj=self.readimage(filename)
            self.textures[filename]=obj
            if len(self.textures)>9:self.textures.popitem(last=False)[1].release()
        self.textures[filename].use(slot)
    def program(self,name):
        if name not in self.programs:
            units=['base']
            if name in ('origins','tissue','eye','profile','shore'):units.append('cornea')
            units.append(name)
            source='\n'.join((S/(key+'.glsl')).read_text(encoding='utf8') for key in units)
            if name=='eye':
                source=source.replace('#include "a face"',(S/'profile.glsl').read_text(encoding='utf8'))
            if name in ('blood','tissue','eye','profile'):
                for key,path in [('bloodstream','blood'),('path','trajectory'),('iris','iris')]:
                    wanted='#include "'+key+'"'
                    if wanted in source:
                        source=source.replace(wanted,(S/(path+'.glsl')).read_text(encoding='utf8'))
                if name in ('blood','tissue'):
                    tag='IN_VESSEL' if name=='blood' else 'THROUGH_VESSEL'
                    source=source.replace('#version 430','#version 430\n#define '+tag+' 1')
            if name in ('eye','profile','shore'):
                source=source.replace('#include "projection"',(S/'projection.glsl').read_text(encoding='utf8'))
            if name=='tide':source=source.replace('#include "rays"',(S/'sunwater.glsl').read_text(encoding='utf8')).replace('#include "swell"',(S/'swell.glsl').read_text(encoding='utf8'))
            if name=='cells':source=source.replace('#include "valves"',(S/'valves.glsl').read_text(encoding='utf-8'))
            if name in ('blood','heme'):source+='\n'+(S/'erythrocyte.glsl').read_text(encoding='utf8')
            if name=='heme':source=source.replace('#include "crowding"',(S/'crowding.glsl').read_text(encoding='utf8'))
            if name=='origins':
                source=source.replace('vec3 scene(vec2 xy){','vec3 firstGlow(vec2 xy){')
                source+='\n'+(S/'inlet.glsl').read_text(encoding='utf-8')
            source=source.replace('#include "orbit"',(S/'orbit.glsl').read_text(encoding='utf-8')) if name in ('world','dust') else source
            if name in ('world','dust'):
                source=source.replace('#include "clasts"',(S/'clasts.glsl').read_text(encoding='utf-8'))
            if name in ('world','tide'):source+='\n'+(S/'atmosphere.glsl').read_text(encoding='utf-8')
            if name=='shore':source=source.replace('#include "swell"',(S/'swell.glsl').read_text(encoding='utf8')).replace('#include "observer"',(S/'observer.glsl').read_text(encoding='utf-8'))
            if name in ('origins','shore'):source=source.replace('#include "visitor"',(S/'visitor.glsl').read_text(encoding='utf-8'))
            if name!='lens':
                shot=(S/'shot.glsl').read_text(encoding='utf-8')
                if name in ('blood','heme'):shot=shot.replace('v=scene(p);','v=membranePass(scene(p),p);').replace('float gain=ramp(.21,.87,1.77*u-.47+.87*front);','float gain=ramp(-.082,.094,membraneCoordinate(p,u));')
                if name in ('world','tide'):shot=shot.replace('v=scene(p);','v=atmosphereDive(scene(p),p);').replace('float coverage=abs(weight)', 'p=bankRay(p);float coverage=abs(weight)')
                if name in ('nova','dust'):
                    source+='\n'+(S/'curvature.glsl').read_text(encoding='utf-8')
                    shot=shot.replace('v=scene(p);','v=deflect(p);')
                source+='\n'+shot
            try:prog=self.c.program(vertex_shader=VERT,fragment_shader=source)
            except Exception as exc:
                for j,line in enumerate(source.splitlines(),1):
                    if f'0:{j}:' in str(exc) or f'0({j})' in str(exc) or f'0:{j}(' in str(exc):print(j,line)
                print('In shader',name)
                raise
            self.programs[name]=prog,self.c.vertex_array(prog,[])
            setu(prog,R=(self.w,self.h),noiseTex=0,skyTex=1,fieldA=2,fieldB=3,plate=4,plateB=5,plateC=6,plateD=7,plateE=8,plateF=9,quality=self.q,frame=10,ejecta=11)
        return self.programs[name]
    def draw(self,name,t,assets,sample,x,y,weight,lens):
        f=t
        t=local(f)
        jct,part=crossing(CUTS,f)
        prog,vao=self.program(name)
        blend=0.
        if name in ['origins','nova','furnace']:
            if name=='origins':
                k=ramp(.72,8.2,t)*7.998
                fname='web/field_{}.npy'
            elif name=='furnace':
                k=min(23.999,max(0.,(t-13.56)/5.16)*24.)
                fname='convection/mhd_{:02}.npy'
            else:
                k=min(19.999,max(0.,(t-25.35)/8.37)**.72*20.)
                fname='shock/gas_{:02}.npy'
            low=math.floor(k);blend=k-low
            self.bind(fname.format(low),2);self.bind(fname.format(low+1),3)
        for j,asset in enumerate(assets):self.bind(asset,j+4)
        if name=='tide':
            import marine, oceanfield
            oceanfield.bind(self,f,prog)
            marine.bind(self,f,prog,x,y)
            if f>50.51:
                import medusa
                medusa.bind(self,f,prog,x,y,lens)
            else:setu(prog,bells=13)
        if name=='world' and 44.133<t<46.99:
            import impact
            impact.bind(self,t)
        if name=='world':
            # Bind the globe after the ejecta passes have changed texture units.
            setu(prog,plate=4,plateB=5)
            for j,asset in enumerate(assets):
                self.textures[asset].use(j+4)
        if name in ('heme','tissue','shore'):
            import geometry
            geometry.bind(self,name,t,prog)
        if name=='shore':
            import relief, oceanfield
            oceanfield.bind(self,f,prog)
            relief.bind(self,prog)
        if name=='heme':self.bind('protein.npy',2)
        if name in ('blood','tissue','eye','profile'):
            import optics
            optics.bind(prog,f)
        if name in ('blood','tissue'):
            import bloodflow
            bloodflow.bind(self,'red-'+name,t,prog)
        setu(prog,filmTime=f,joinIndex=jct,progression=part,chapter=SHOT_ID[name])
        setu(prog,t=t,jitter=(x,y),randT=sample,lensJ=lens,weight=weight,blendField=blend,beatPhase=heart_phase(t))
        # Keep expensive ray paths inside a bounded desktop GPU command.
        # Scissor testing leaves pixel coordinates and the lens footprint
        # unchanged. Run the postprocess once, across the complete raster.
        hard=29.42<f<33.98 or 35.06<f<36.22 or 66.29<f<68.97
        if self.sync_windows and (hard or self.w>2240):
            budget=414720 if hard else 1474560
            lines=max(4,(budget//self.w)//4*4)
            try:
                for lower in range(0,self.h,lines):
                    self.c.scissor=(0,lower,self.w,min(self.h-lower,lines))
                    vao.render(gl.TRIANGLES,vertices=3)
                    self.c.finish()
            finally:
                self.c.scissor=None
        else:
            vao.render(gl.TRIANGLES,vertices=3)
    def render(self,t,samples=1,shutter=.46,solo=None,grain=.85):
        # Keep a visible trail on the foreground while preserving detail in
        # small structures during the swiftest changes in magnification.
        for start,duration,pull in [(4.11,2.38,.24),(9.59,2.04,.16),(13.94,2.27,.22),
                                    (17.92,2.53,.21),(21.63,3.47,.22),(29.28,3.71,.25),
                                    (44.08,2.95,.29),(59.04,4.82,.29),(65.73,2.70,.19),
                                    (69.26,1.61,.18),(78.41,2.49,.18)]:
            midend=start+duration
            shutter*=1.-pull*ramp(start,start+.52,t)*(1.-ramp(midend-.57,midend,t))
        shutter*=1.-.58*ramp(46.27,46.84,t)*(1.-ramp(47.21,47.49,t))
        shutter*=1.-.63*ramp(47.18,47.48,t)*(1.-ramp(47.79,48.31,t))
        shutter*=1.-.32*ramp(47.10,47.87,t)*(1.-ramp(55.34,55.99,t))
        shutter*=1.-.54*ramp(37.06,37.85,t)*(1.-ramp(39.27,39.82,t))
        shutter*=1.-.28*ramp(34.0,34.8,t)*(1.-ramp(35.86,37.02,t))
        shutter*=1.-.41*ramp(68.16,68.91,t)*(1.-ramp(69.81,70.25,t))
        self.source.use();self.source.clear()
        self.c.enable(gl.BLEND)
        for i in range(samples):
            sub=(i+.5)/samples-.5
            st=t+sub*shutter/FPS
            x=((i+.5)*.754877666+.122561167)%1-.5
            y=((i+.5)*.569840291+.2150798545)%1-.5
            rnd=(.17+(i+int(t*FPS)*.013)*.618033989)%1
            for name,a,assets in cues(st) if not solo else [(solo,1,dict((r[0],r[3]) for r in CUTS)[solo])]:
                self.draw(name,st,assets,rnd,x,y,1./samples if not solo else -1./samples,((i+.5)/samples,(i*.38196601125)%1.))
            # On the deepest tissue rays a complete shutter can take many
            # seconds. Drain the command stream in small batches even under
            # headless EGL so a read never races an unfinished shutter.
            if (self.sync_windows and i%3==2) or ((36.8<t<55.95 or 65.65<t<71.1 or 79.18<t<86.72) and i%2==1):
                self.c.finish()
        self.c.disable(gl.BLEND)
        self.radiance.build_mipmaps()
        self.radiance.use(10)
        self.screen.use()
        prog,vao=self.lens
        setu(prog,t=t,grain=grain,lensScale=1.)
        vao.render(gl.TRIANGLES,vertices=3)
        self.c.finish()
        pixels=self.screen.read(components=3,alignment=1)
        if 36.8<t<55.95 or 65.65<t<71.1 or 79.18<t<86.72:
            # Read again into an independent buffer to catch a stale transfer.
            if self.screen.read(components=3,alignment=1)!=pixels:
                raise RuntimeError(f'Inconsistent GPU read at {t:.6f}s')
        if 37.<t<55.6 and np.frombuffer(pixels,dtype='u1')[::53].max()<28:
            raise RuntimeError(f'Empty image read at {t:.6f}s')
        error=self.c.error
        if error!='GL_NO_ERROR':
            raise RuntimeError(f'OpenGL at {t:.6f}s returned {error}')
        return pixels
def main():
    p=argparse.ArgumentParser()
    p.add_argument('--width',type=int,default=1920)
    p.add_argument('--samples',type=int,default=6)
    p.add_argument('--quality',type=float,default=1.)
    p.add_argument('--production',action='store_true',help='Use the final lens sampling schedule and ray spacing')
    p.add_argument('--shutter',type=float,default=.46)
    p.add_argument('--from-frame',type=int,default=0)
    p.add_argument('--to-frame',type=int,default=FPS*LENGTH)
    p.add_argument('--stride',type=int,default=1)
    p.add_argument('--times',type=float,nargs='+')
    p.add_argument('--solo')
    p.add_argument('--codec',choices=['mf','nv','lossless','png','h264'],default='png')
    p.add_argument('--out',required=True)
    a=p.parse_args()
    if a.production:a.quality=1.89
    w=a.width;h=w*9//16
    if a.codec not in ('lossless','png') and w%32:
        p.error('Use a width divisible by 32 for even 16:9 H.264 frames.')
    if a.stride<1 or a.samples<1 or not 0<a.quality:
        p.error('The stride, sample count and quality must be positive.')
    r=Renderer(w,h,a.quality)
    times=a.times if a.times else [(i+.5)/FPS for i in range(a.from_frame,a.to_frame,a.stride)]
    target=Path(a.out)
    ff=None
    if a.codec=='png':
        target.mkdir(parents=True,exist_ok=True)
    else:
        target.parent.mkdir(parents=True,exist_ok=True)
        enc={'mf':['-c:v','h264_mf','-b:v','27M','-fps_mode','cfr','-r',str(FPS/a.stride)],'nv':['-c:v','h264_nvenc','-preset','p7','-tune','hq','-rc','vbr','-cq','11','-b:v','0','-bf','3','-spatial_aq','1','-temporal_aq','1'],'lossless':['-c:v','ffv1','-level','3'],'h264':['-c:v','libx264','-crf','15','-preset','medium']}[a.codec]
        ff=sp.Popen(['ffmpeg','-hide_banner','-loglevel','warning','-nostdin','-n','-f','rawvideo','-pix_fmt','rgb24','-s',f'{w}x{h}','-r',str(FPS/a.stride),'-i','-','-an','-vf','scale=out_color_matrix=bt709:out_range=tv:flags=lanczos,format='+('yuv444p10le' if a.codec=='lossless' else 'yuv420p'),'-colorspace','bt709','-color_trc','bt709','-color_primaries','bt709',*enc,*(['-movflags','+faststart'] if a.codec!='lossless' else []),str(target)],stdin=sp.PIPE)
    start=time.time()
    previous=None;last_s=None;two_back=None
    try:
        for i,t in enumerate(times):
            b=r.render(t,exposures(t,a.solo) if a.production else a.samples,a.shutter,a.solo)
            if previous is not None and b==previous and abs(t-last_s)>.025 and .51<t<85.64:
                raise RuntimeError(f'Unchanged picture at {t:.6f}s after {last_s:.6f}s. Check the graphics driver.')
            if two_back is not None and b==two_back and .51<t<85.64 and not a.times:
                raise RuntimeError(f'Repeated transfer after two frames at {t:.6f}s.')
            two_back=previous;previous=b;last_s=t
            if ff:ff.stdin.write(b)
            else:Image.frombytes('RGB',(w,h),b).save(target/f'{t:07.3f}.png',compress_level=2)
            if a.times or i%24==0 or i==len(times)-1:
                tm=time.time()-start
                print(f'Frame {i+1}/{len(times)} | {t:.3f}s | elapsed {tm:.2f}s | {tm/(i+1):.3f} s/frame',flush=True)
    finally:
        if ff:
            ff.stdin.close()
            if ff.wait():raise RuntimeError('Encoding failed')
if __name__=='__main__':main()
