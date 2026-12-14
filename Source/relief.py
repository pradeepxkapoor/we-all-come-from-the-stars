"""Sample the same coastal height field for the camera, reflections and surf."""
from pathlib import Path
import moderngl as gl

def bind(r,prog):
    if 'coast' not in r.buffer:
        c=r.c
        w,h=(12288,4096) if r.q>=1.2 else (4096,1536)
        if c.info.get('GL_MAX_TEXTURE_SIZE',16384)<w:
            w=8192
        height=c.texture((w,h),1,dtype='f4')
        height.repeat_x=True
        height.repeat_y=False
        height.filter=gl.LINEAR,gl.LINEAR
        maker=c.compute_shader((Path(__file__).parent/'shaders'/'fjord.comp').read_text('utf8'))
        maker['noiseTex']=0
        r.noise.use(0)
        height.bind_to_image(0,read=False,write=True)
        maker.run(w//16,h//16,1)
        c.memory_barrier()
        c.finish()
        maker.release()
        r.buffer['coast']=height
    prog['terrainCache']=13
    r.buffer['coast'].use(13)
