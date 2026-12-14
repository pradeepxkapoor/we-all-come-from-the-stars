"""A compact offline orchestral sampler, a deterministic effects rack and the
stereo mix bus. Score and effects are authored in music.py and sound.py.

All internal tracks are 48 kHz floating point. A part's level is a relative
sustained RMS in dB. Percussion and harp use a short onset reference.
"""
from pathlib import Path
import numpy as np
import scipy.signal as dsp
from scipy.ndimage import maximum_filter1d,uniform_filter1d
import soundfile as sf
from functools import lru_cache
import re,math,subprocess,json
BASE=Path(__file__).resolve().parent
DATA=BASE/'data'
LIB=DATA/'players'
RATE=48000
from journey import LENGTH
N=int(LENGTH*RATE)
TAU=2*np.pi
NN={'C':0,'D':2,'E':4,'F':5,'G':7,'A':9,'B':11}
def note(s):
    if type(s)!=str:return s
    return 12*(1+int(s[-1]))+NN[s[0]]+s.count('#')-s.count('b')
def hz(key):
    return 440.*2**((note(key)-69)/12)
def db(x):return np.power(10.,np.asarray(x)*.05)
def clock(d):return np.arange(round(d*RATE))/RATE
def curve(x,knots):
    y,z=np.array(knots).T
    return np.interp(x,y,z)
def smooth(z):
    z=np.clip(z,0,1)
    return z*z*(3-2*z)
def env(t,d,rise,fall):
    return smooth(t/max(.0001,rise))*smooth((d-t)/max(.0001,fall))
def rms(x):return np.sqrt(np.mean(np.square(x),dtype=np.float64)+1.e-14)
def norm(x):
    return x/rms(x)
def filt(x,low=None,high=None,order=3):
    if low is None and high is None:return x
    kind='bandpass' if low and high else 'highpass' if low else 'lowpass'
    sos=dsp.butter(order,[low,high] if low and high else low or high,btype=kind,fs=RATE,output='sos')
    return dsp.sosfilt(sos,x,axis=0).astype('f4')
def noise(rng,t,lo,hi):
    return norm(filt(rng.standard_normal(len(t),dtype=np.float32),lo,hi))
def pitch(x,speed,n=None):
    if n is None:n=int(len(x)/speed)
    at=np.arange(n)*speed
    return np.interp(at,np.arange(len(x)),x,left=0,right=0).astype('f4')
def transients(x):
    w=int(RATE*.012)
    avg=uniform_filter1d(np.abs(x),w)
    return np.argmax(avg>avg.max()*.032)
def audiofile(name):
    return np.frombuffer(subprocess.check_output(['ffmpeg','-nostdin','-v','error','-i',str(DATA/name),'-ac','1','-ar',str(RATE),'-f','f32le','-']),dtype='<f4').copy()
@lru_cache(None)
def sample(path):
    x,sr=sf.read(path,dtype='float32',always_2d=True)
    x=x.mean(1)
    if sr!=RATE:
        g=math.gcd(sr,RATE);x=dsp.resample_poly(x,RATE//g,sr//g)
    x=filt(x,23,None)
    x=x[max(0,transients(x)-round(.008*RATE)):]
    return x
libraries={}
for path in sorted(LIB.glob("*.wav")):
    k=path.stem.split('_')[0]
    result=re.search(r'_([A-G]#?[0-9])_',path.stem)
    if result:
        # The ensemble samples are named in a different octave convention.
        root=note(result.group(1))+(0 if k in ('harp','solo') else 12)
        libraries.setdefault(k,[]).append((root,path))
def stereo():
    return np.zeros((N,2),np.float32)
def panmix(dest,at,x,pan=0.,gain=1.):
    i=int(round(at*RATE));off=max(0,-i);j=max(0,i);n=min(len(x)-off,len(dest)-j)
    if n<=0:return
    a=x[off:off+n]
    if a.ndim==1:
        if np.isscalar(pan):
            ang=(1.+pan)*np.pi/4
            dest[j:j+n,0]+=a*np.float32(gain*np.cos(ang))
            dest[j:j+n,1]+=a*np.float32(gain*np.sin(ang))
        else:
            ang=(1.+pan[off:off+n])*np.pi/4
            dest[j:j+n,0]+=a*gain*np.cos(ang)
            dest[j:j+n,1]+=a*gain*np.sin(ang)
    else:dest[j:j+n]+=a*gain
def stereo_room(x,decay=3.4,predelay=.032,seed=432):
    # Differently coloured late reverberation in three bands. Short
    # reflections originate on opposite sides of the dry position.
    rng=np.random.default_rng(seed)
    out=stereo()
    for ear in (0,1):
        inp=(.71*x[:,ear]+.29*x[:,1-ear]).astype('f4')
        impulse=np.zeros(round(decay*RATE),np.float32)
        t=np.arange(len(impulse))/RATE
        for bottom,top,T,g in [(69,519,1.03,.38),(519,3280,.82,.46),(3280,9840,.485,.23)]:
            band=noise(rng,t,bottom,top)
            band*=smooth((t-predelay)/.13)*np.exp(-6.907*t/(T*decay))
            impulse+=band*(g/np.linalg.norm(band))
        for dt,a in [(0,.25),(.014,.21),(.027,-.19),(.039,.16),(.063,.13),(.078,-.13),(.124,.09),(.183,.062),(.211,-.066)]:
            impulse[int((predelay+dt+rng.uniform(-.004,.005))*RATE)]+=a
        out[:,ear]=dsp.oaconvolve(inp,impulse)[:len(x)]
    return out
PAN={'bass':.17,'cello':.26,'violins':-.36,'viola':.055,'horn':-.17,'harp':-.24,'bow':.34,'solo':-.086}
class Orchestra:
    def __init__(self):
        self.rng=np.random.default_rng(2064)
        self.direct=stereo();self.aux=stereo();self.events=[]
    def tone(self,inst,key,at,d,level,attack=.39,release=.51,pan=None,*,depth=0.39,cents=0.,edge=0.,fast=False):
        rng=self.rng
        m=note(key)
        candidates=libraries[inst]
        root,file=min(candidates,key=lambda p:abs(p[0]-m)+(1.4 if 'v2_' in p[1].name and not fast else 0)+(1.4 if fast and 'v1_' in p[1].name and inst=='horn' else 0))
        x=sample(file)
        speed=2**((m-root+(cents+rng.normal(0,1.25))*.01)/12.)
        ti=clock(d)
        if inst=='harp':
            attack=.002;release=min(d*.41,.58)
            start=0
        else:
            start=int(RATE*rng.uniform(.005,.14))
            if fast:start+=int(RATE*.15)
        # For an extended hold, make one equal-power overlap in the body.
        x=x[start:]
        tail=round(RATE*.75)
        while inst!='harp' and len(x)-tail<len(ti)*speed:
            a=int(len(x)*.31);b=int(len(x)*.73);w=min(int(RATE*.53),(b-a)//3)
            weight=np.linspace(0,np.pi*.5,w)
            overlap=x[b-w:b]*np.cos(weight)+x[a:a+w]*np.sin(weight)
            x=np.r_[x[:b-w],overlap,x[a+w:]].astype('f4')
        y=pitch(x,speed,len(ti))
        if inst=='harp':
            y/=max(1e-6,rms(y[:int(.28*RATE)]))
        else:
            y/=max(1e-6,rms(y))
        vib=1.+rng.uniform(.025,.074)*np.sin(rng.uniform(2.76,5.01)*ti+rng.uniform(0,TAU))
        amp=env(ti,d,attack,release)*np.exp(edge*(ti/d-.5))*vib
        y*=amp*db(level)
        if pan is None:pan=PAN[inst]+rng.uniform(-.055,.055)
        panmix(self.direct,at,y,pan)
        panmix(self.aux,at,y,pan,depth)
        self.events.append([round(at,5),round(d,5),inst,key,level,round(pan,4),round(attack,4),round(release,4),file.name])
    def hit(self,part,at,d,level,speed=1.,pan=.0,tail=.6,reverse=False,depth=.35,cut=None):
        file=next(LIB.glob(part+'*.wav'))
        raw=pitch(sample(file),speed)
        buffer=np.zeros(round(RATE*d),dtype='f4')
        n=min(len(buffer),len(raw));buffer[:n]=raw[:n]
        y=filt(buffer,low=24,high=cut)
        y/=max(rms(y[:int(.29*RATE)]),1.e-6)
        y*=env(clock(d),d,.001,tail)*db(level)
        if reverse:y=y[::-1]
        panmix(self.direct,at,y,pan)
        panmix(self.aux,at,y,pan,depth)
        self.events.append([round(at,5),round(d,5),'reversed' if reverse else 'hit','',level,round(pan,4),.001,tail,file.name])
    def finish(self):
        print('Voices',len(self.events),flush=True)
        tail=stereo_room(self.aux,4.68,.036,2031)
        y=filt(self.direct+tail*.81,24,15200,2)
        # Warmth and light programme compression before the effects bus.
        return y.astype(np.float32)
def bus_gain(x,points):
    g=curve(np.arange(len(x))/RATE,points)
    x*=db(g)[:,None].astype('f4')
def measured_lufs(x):
    p=subprocess.run(['ffmpeg','-v','info','-nostdin','-f','f32le','-ar',str(RATE),'-ac','2','-i','-','-af','loudnorm=I=-14:TP=-1.6:LRA=18:print_format=json','-f','null','-'],input=x.astype('<f4').tobytes(),capture_output=True,check=True)
    s=p.stderr.decode('utf8','replace')
    obj=json.loads(s[s.rfind('{'):s.rfind('}')+1])
    return float(obj['input_i']),float(obj['input_tp']),float(obj['input_lra'])
def limiter(y,dbtp):
    # Linked lookahead gain with a short leading edge and slower release.
    # Measure intersample peak again after limiting and after AAC encoding.
    target=db(dbtp);a=np.max(np.abs(y),axis=1)
    detector=maximum_filter1d(a,int(.011*RATE))
    detector=uniform_filter1d(detector,int(.004*RATE))
    head=np.minimum(1.,target/np.maximum(detector,.000001))
    rel=1-np.exp(-1./(RATE*.086))
    follow=1.-dsp.lfilter([rel],[1,rel-1],1.-head)
    gain=np.minimum(head,.45*head+.55*follow)
    return (y*gain[:,None]).astype('f4'),gain
