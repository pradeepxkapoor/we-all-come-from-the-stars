"""Resolve the wind sea, swell and short surface waves on a periodic grid.

No readback or temporal history is required. Three moments per film frame
provide motion for the shutter and a reproducible midpoint for sun transport.
"""
from pathlib import Path
import math
import random
from array import array
import moderngl as gl
from journey import local

S = Path(__file__).resolve().parent / 'shaders'
COUNTS = 128
TAU = math.tau
SPANS = (47.71, 6.783, 1.187, .185)
LENGTHS = (16.5, 1.83, .226, .0312, .0087)

def _waves():
    """Sample a directional spectrum in four bands of wavenumbers.

    Each Fourier component travels with deep-water gravity-capillary
    dispersion. Amplitudes are normalized by slope variance within each
    logarithmic band. Short wavelengths have broader directional spread.
    An incoming group of four longer waves steers the camera crossing.
    """
    rng = random.Random(1703911)
    out = array('f')
    for i,span in enumerate(SPANS):
        modes = {}
        # Align the main arrival to the centre of the lens port at 47.32 s.
        if i == 0:
            for mx,mz,a,offset in [(2,6,.133,.15),(3,7,.091,-.24),(-1,9,.053,-.29),(4,9,.040,.56)]:
                kx,kz = TAU*mx/span,TAU*mz/span
                k = math.hypot(kx,kz)
                omega = math.sqrt(9.81*k + .000072*k**3)
                phi = (51.14-48.)*omega - (.49*kx-.25*kz) + offset
                modes[mx,mz] = (a,phi)
        # Avoid counting a mode twice after snapping to the periodic grid.
        free = []
        while len(free)+len(modes) < COUNTS:
            wave = math.exp(rng.uniform(math.log(LENGTHS[i+1]), math.log(LENGTHS[i])))
            k = span/wave
            angle = rng.gauss(.34,.55+.145*i)
            if rng.random() < .21:
                angle += rng.choice((-1.81,1.45))
            m = round(k*math.sin(angle)),round(k*math.cos(angle))
            if m==(0,0) or m in modes or any(m==v[0] for v in free):
                continue
            vk = math.hypot(*m)*TAU/span
            # Damp the tail of the narrowest capillaries.
            slope = math.sqrt(-math.log(max(.000001,rng.random())))*math.exp(-.58*(vk/716.)**3)
            if i==0:slope *= min(1.,(vk/.65)**2)
            free.append((m,vk,slope,rng.random()*TAU))
        sigma = (.114,.096,.073,.039)[i]
        scale = sigma*math.sqrt(2./sum(v[2]**2 for v in free))
        for m,k,slope,phase in free:modes[m] = (scale*slope/k,phase)
        for (mx,mz),(a,phi) in modes.items():
            x,z = TAU*mx/span, TAU*mz/span
            k = math.hypot(x,z)
            omega = math.sqrt(9.81*k + .000072*k**3)
            out.extend((x,z,omega,phi,a*x/k,a*z/k,a,0.))
    return out.tobytes()

def _clock(f):
    return local(f)-48.+.48*max(0.,f-47.32-1.54)

def bind(r,f,prog):
    c = r.c
    if 'wavefield' not in r.buffer:
        n = 1024 if r.q>=1.2 else 512
        maker = c.compute_shader((S/'swell.comp').read_text(encoding='utf8'))
        raw = c.texture_array((n,n,12),4,dtype='f2')
        result = c.texture_array((n,n,12),4,dtype='f2')
        for tex in (raw,result):
            tex.repeat_x = tex.repeat_y = True
            tex.filter = (gl.LINEAR,gl.LINEAR)
        coeff = c.buffer(_waves())
        maker['sourceWave'] = 15
        r.buffer['wavefield'] = [maker,raw,result,coeff,n,None]
    state = r.buffer['wavefield']
    maker,raw,result,coeff,n,previous = state
    index = math.floor(f*24.)
    if index!=previous:
        coeff.bind_to_storage_buffer(4)
        maker['waveTime'] = tuple(_clock((index+s)/24.) for s in (0.,.5,1.))
        maker['mode'] = 0
        result.use(15)
        raw.bind_to_image(0, read=False, write=True)
        maker.run(n//16,n//16,12)
        c.memory_barrier()
        raw.use(15)
        result.bind_to_image(0, read=False, write=True)
        maker['mode'] = 1
        maker.run(n//16,n//16,12)
        c.memory_barrier()
        result.build_mipmaps()
        result.filter = (gl.LINEAR_MIPMAP_LINEAR,gl.LINEAR)
        state[-1] = index
    result.use(15)
    if 'seaBands' in prog:prog['seaBands'] = 15
