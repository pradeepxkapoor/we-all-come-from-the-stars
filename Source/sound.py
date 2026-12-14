"""Sound design score. The early density harmonics and moving shock are
sonifications, not sound crossing a vacuum. A real heart and two breaths
take over their rhythmic and spectral roles towards the end.
"""
from orchestra import *
import physiology as heart_time
from journey import actual,curve as scene_clock
def simulation_features():
    # Map changing density contrast to spectral brightness. Isolate the
    # expanding high-pressure region in the gas cache and measure its shape.
    web=[];gas=[]
    for i in range(9):
        d=np.load(DATA/'web'/f'field_{i}.npy',mmap_mode='r')[::6,::6,::6]
        web.append(np.std(d.astype(np.float64)))
    for i in range(21):
        d=np.load(DATA/'shock'/f'gas_{i:02}.npy',mmap_mode='r')[::3,::3,::3,1].astype(float)/255
        m=np.meshgrid(*[np.linspace(-1,1,n) for n in d.shape],indexing='ij')
        r2=sum(v*v for v in m)
        x=(d>.17).astype(float)
        r=np.sqrt(np.sum(x*r2)/max(1.,np.sum(x)))
        rough=np.mean(sum(np.abs(np.diff(d,axis=a)).mean() for a in (0,1,2)))
        gas.append([r,rough])
    web=np.asarray(web);gas=np.asarray(gas)
    return (web-web.min())/(np.ptp(web)+1.e-7),(gas-gas.min(0))/(np.ptp(gas,axis=0)+1.e-7)

class Fx:
    def __init__(self,seed,clock=None):
        self.clock=clock
        self.rng=np.random.default_rng(seed)
        self.main=stereo();self.aux=stereo()
    def put(self,at,y,pan=0.,send=.0):
        if self.clock:at=self.clock(at)
        panmix(self.main,at,y,pan)
        if send:panmix(self.aux,at,y,pan,send)
    def bed(self,at,d,lo,hi,level,rise,fall,depth=.5,send=.19,wind=1.5,drive=.26):
        if self.clock:
            stretch=(self.clock(at+d)-self.clock(at))/d
            d*=stretch;rise*=stretch;fall*=stretch
        t=clock(d);r=self.rng
        for i,pan in enumerate([0.,-.83,.83]):
            amp=db(level)*(1.-depth*.45 if i==0 else depth*.75)
            buf=noise(r,t,lo,hi)
            knots=max(3,int(1+d*wind))
            flutter=np.exp(drive*np.interp(t,np.linspace(.0,d,knots),np.clip(r.normal(size=knots),-1.4,1.4)))
            buf*=amp*env(t,d,rise,fall)*flutter
            self.put(at,buf,pan,send)
    def sweep(self,at,d,start,end,level,attack=.008,decay=.34,smoothness=.75,pan=.0,harmonics=.18,send=.19):
        t=clock(d)
        freq=end+(start-end)*np.exp(-t/smoothness)
        phase=TAU*np.cumsum(freq)/RATE
        y=np.sin(phase)+harmonics*(np.sin(2*phase+.4)+.36*np.sin(3*phase+.25))
        y*=db(level)*env(t,d,attack,d*.45)*np.exp(-t/decay)
        self.put(at,y.astype('f4'),pan,send)
    def chime(self,at,key,d,level,pan,spread=.23):
        f=hz(key);t=clock(d)
        for j,(ratio,g) in enumerate([(1.,1.),(2.003,.36),(3.021,.17),(4.127,.045),(6.21,.013)]):
            freq=f*ratio
            if freq>12500:continue
            amp=env(t,d,.019+.004*j,.36*d)*db(level)*np.exp(-(2.87+.77*j)*t/d)
            y=(np.sin(TAU*freq*t+.13*j)+.38*np.sin(TAU*(freq+.68+.4*j)*t))*g*amp
            self.put(at,y.astype('f4'),pan+spread*np.sin(j*2.4),.76)
    def gusts(self,start,end,num,lo,hi,db0,drift=.6,span=1.):
        for i in range(num):
            at=self.rng.uniform(start,end)
            duration=self.rng.uniform(.14,1.6)*span
            t=clock(duration)
            f=self.rng.uniform(lo,hi);f2=f*self.rng.uniform(1.34,3.5)
            y=noise(self.rng,t,f,min(15200.,f2))
            y*=env(t,duration,duration*.46,duration*.54)*db(db0+self.rng.uniform(-4,2))
            pan=.82*np.sin(self.rng.uniform(-np.pi,np.pi)+drift*t/duration)
            self.put(at,y,pan,.19)
    def wet(self,decay=2.92):
        return self.main+stereo_room(self.aux,decay,.026,791)
def pupil(s):
    """Close to the ear, the eye shares the sky's two short resonances."""
    s.bed(.08,4.71,220,2240,-51,.76,1.92,.84,.18,.94,.122)
    s.chime(.524,'D6',1.89,-44.1,.23)
    s.chime(.748,'A5',2.07,-43.15,.025)
    # A bowed inhalation rises behind the pupil, changing register when
    # the rim crosses the frame. Keep this much smaller than shock breakout.
    s.bed(3.15,2.54,70,385,-33.2,2.19,.31,.56,.38,2.3,.15)
    s.bed(4.22,1.71,817,5341,-36.9,1.31,.39,.63,.43,3.1,.16)
    s.sweep(5.613,3.24,123.,36.7,-19.32,.029,1.06,.173,-.018,.24,.31)
    s.chime(5.666,'A4',3.73,-34.89,.17)
    s.bed(5.59,2.59,117,841,-33.1,.17,2.41,.67,.49,1.66)
    s.gusts(5.62,6.38,12,161,911,-43.,2.52,.74)

def bent_light(s):
    # Three close partials slide apart and return at the foreground ring.
    t=clock(5.93)
    delta=(t-2.244)/1.09
    for j,part in enumerate((1.,1.5,2.,3.,4.,6.)):
        wide=(1.-.275*np.exp(-delta**2)+.075*delta/(.43+delta**2))
        phase=TAU*np.cumsum(hz('F1')*part*wide)/RATE
        y=(np.sin(phase+j)+.34*np.sin(phase*1.009-.71*j))
        y*=env(t,5.93,1.81,3.14)*db(-28.6-2.63*j)
        pan=(-1)**j*np.sin(1.11*delta)*(.16+.102*j)
        s.put(29.54,y.astype('f4'),pan,.64)
    s.bed(29.77,2.53,412,2614,-36.2,1.37,1.06,.86,.52)
    s.bed(31.612,2.47,54,415,-30.34,1.14,1.26,.79,.42)
    # A series of short directional passes. A low narrow band carries
    # each body and the noise of its companions travels with it.
    for at,side,f0,g in [(38.202,-1.,82.,-26.2),(38.53,.33,118.,-31.5),(38.93,1.,80.,-26.6),(39.29,-.75,157.,-31.7)]:
        t=clock(.99);u=(t-.61)/.139
        high=norm(noise(s.rng,t,345,2963)*.45+noise(s.rng,t,71,382))
        y=high+.56*np.sin(TAU*np.cumsum(f0*(1.-.29*np.tanh(u)))/RATE)
        y*=env(t,.99,.51,.32)*db(g)/np.sqrt(1.+u*u)
        s.put(at-.61,y.astype('f4'),side*(.44+.48*np.tanh(u)),.23)

def water_motion(s):
    # Manta wing strokes and the passing school. Rapidly decorrelating
    # high bands collapse into the broad, slow stroke of the bell.
    r=s.rng
    for at,d,g,sw in [(48.43,.89,-30.9,.58),(49.29,1.47,-28.1,-.72),(50.87,1.19,-28.9,.81),(51.833,.81,-33.1,-.64)]:
        t=clock(d);u=t/d
        pan=sw*np.cos(np.pi*u)
        y=noise(r,t,57,249)+.39*noise(r,t,246,711)
        y*=env(t,d,d*.64,d*.36)*db(g)*(.86+.265*np.sin(9.*u+.23))
        s.put(at,y.astype('f4'),pan,.34)
    for i in range(137):
        at=r.uniform(48.18,51.99)
        f0=r.uniform(230.,1770.)
        d=r.uniform(.037,.215)
        t=clock(d);speed=t/d
        y=noise(r,t,f0,2.6*f0)
        y*=env(t,d,.34*d,.53*d)*db(r.uniform(-57,-43))
        side=(-1)**i
        s.put(at,y,side*(r.uniform(.21,.57)+.28*np.cos(np.pi*speed)),.08)
    s.bed(50.33,5.51,42,197,-33.51,2.76,2.52,.49,.46,.79,.124)
    s.bed(51.04,4.76,617,1684,-43.75,2.02,1.57,.86,.57,1.13,.17)
    for t0,p,k in [(51.974,-.33,'D5'),(52.584,.24,'A4'),(53.509,.09,'F5'),(54.187,-.21,'A5'),(54.866,.16,'E5')]:
        s.chime(t0,k,2.72,-36.47,p,.32)
        s.sweep(t0+.016,1.38,99,48,-32.4,.094,.53,.241,p,.24,.42)
    s.bed(54.013,1.03,153,1858,-36.8,.78,.24,.72,.45)
    # Fly past another protein on the way through the red cell.
    s.sweep(62.449,1.38,137,56,-30.44,.172,.74,.26,.22,.21,.25)
    s.bed(62.09,1.99,124,614,-34.9,1.18,.69,.71,.14)
    s.bed(62.48,1.03,340,2378,-42.98,.44,.52,.93,.28)
    s.gusts(62.32,63.48,21,190,840,-43.76,2.16,.56)
    s.chime(82.49,'D6',1.913,-43.7,.24)
    s.chime(82.712,'A5',2.01,-42.9,.011)

def cosmos(web,gas):
    s=Fx(13171,actual);r=s.rng
    # A soft high field grows a low octave. Its upper harmonics open as
    # the density contrast grows, then vanish into the first light.
    duration=actual(8.87)-actual(0.)
    t=clock(duration)
    a=smooth((scene_clock(t+actual(0.))-.72)/7.48)*8
    contrast=np.interp(a,np.arange(9),web)
    for j,m in enumerate([1.,2.,3.,4.,6.,8.,9.,12.,16.,18.,24.,32.]):
        base=hz('D1')*m
        pitch0=base*(1+(1.-contrast)*.011*np.sin(.49*t+j)*np.log2(m))
        phase=TAU*np.cumsum(pitch0)/RATE+.75*j
        y=np.sin(phase+.53*np.sin(.74*t+.96*j))
        y*=env(t,duration,2.61+j*.12,.941)
        y*=db(-29.-j*1.82)*(.11+contrast**(.5+j*.16))*(.77+.22*np.sin(.74*t+.81*j))
        s.put(0,y.astype('f4'),.66*np.sin(j*2.391),.63)
    s.bed(.09,4.94,435,3790,-42.8,1.13,3.72,.83,.52,1.74)
    s.bed(.15,8.61,29,86,-36.2,4.73,1.7,.31,.28,2.7)
    s.bed(1.03,5.15,109,391,-40.6,1.11,3.42,.69,.57)
    s.gusts(2.2,7.67,17,85,1937,-46.7,2.21,1.41)
    s.bed(5.43,2.44,104,4171,-32,2.18,.13,.84,.39,1.5)
    s.sweep(7.755,3.93,94,36.7,-17,.038,1.28,.26,harmonics=.22)
    s.chime(7.77,'A4',7.84,-29.25,-.1)
    s.chime(7.79,'D5',6.5,-30.6,.23)
    # Convection. Several different bandwidths cross the stereo field.
    s.bed(7.66,11.83,34,122,-29.3,1.41,2.98,.39,.21,2.46)
    s.bed(8.94,8.19,115,431,-33.3,2.72,1.14,.70,.213,3.8)
    s.bed(10.03,7.85,581,3251,-37.7,3.21,1.87,.93,.19,2.3)
    s.gusts(9.72,17.62,51,56,1917,-39.8,1.84,1.36)
    for at,span,pan in [(10.46,2.31,-.47),(11.76,2.76,.49),(13.4,1.13,-.18),(14.92,2.66,.16),(16.3,.97,-.51)]:
        t=clock(span)
        phase=TAU*np.cumsum(62+94*smooth(t/span)+5.6*np.sin(t*21.2))/RATE
        flame=np.tanh((noise(r,t,44,330)*.64+.42*np.sin(phase))*(.57+.32*np.sin(7.28*t)))
        s.put(at,(flame*env(t,span,.6*span,.4*span)*db(-28.9)).astype('f4'),pan*np.cos(np.pi*t/span),.28)
    # Two short arrivals correspond to the two steps of the triple alpha motif.
    for at,tone,pan in [(19.81,'A4',-.21),(20.93,'E5',.13)]:
        s.sweep(at,1.29,145,49,-23,.008,.31,.092,pan,.28)
        s.chime(at,tone,3.3,-34.35,pan)
        s.bed(at,.59,204,5071,-35.81,.012,.56,.76,.28)
    s.bed(18.14,6.71,35,108,-30.,3.33,.21,.3,.24)
    # A narrowing field below the contraction.
    duration=actual(24.88)-actual(21.14)
    t=clock(duration);slope=(t/duration)**3
    for j in range(6):
        f=hz('A1')*(1+j*.5)+slope*(88+j*29)
        y=np.sin(TAU*np.cumsum(f)/RATE+.24*j)
        y*=db(-32.7-1.2*j)*env(t,duration,1.86,.144)*(.62+slope)
        s.put(21.14,y.astype('f4'),.72*np.sin(j*4.2)*(1.-slope),.31)
    s.gusts(21.31,24.09,31,66,1440,-37.4,2.5,.68)
    s.bed(23.08,1.76,37,4600,-26.8,1.61,.108,.87,.08,2.)
    s.sweep(24.65,.265,145,23,-20,.013,.111,.037,.0,.32,.0)
    # The flash arrives first, then the pressure of the musical impact.
    s.bed(25.326,.81,572,10400,-28.,.014,.777,.81,.51,3.48)
    s.sweep(25.377,6.5,101,31,-12.9,.022,1.37,.296,0.,.23,.19)
    s.sweep(25.611,5.94,51,27.5,-17.9,.089,1.9,.587,.0,.32,.16)
    s.bed(25.41,7.42,34,166,-23.9,.153,4.89,.61,.34,2.38,.32)
    s.bed(25.42,5.41,175,990,-28.1,.091,4.18,.71,.42,2.44,.32)
    s.bed(25.61,7.16,917,4901,-36.3,.29,5.1,.89,.33,3.21)
    s.gusts(25.46,30.77,64,58,930,-35.5,1.93,1.8)
    # Pressure-shell growth drives the downward sweep and stereo spread.
    duration=actual(25.37+8.43)-actual(25.37)
    t=clock(duration);u=np.clip((np.maximum(.0,scene_clock(t+actual(25.37))-25.37)/8.37)**.72*20,0,20)
    shell=np.interp(u,np.arange(21),gas[:,0])
    fray=np.interp(u,np.arange(21),gas[:,1])
    for j in range(7):
        f=(61.+29.5*j)*(1.-.44*shell)+.24*np.sin(t*(2.64+.71*j))
        phase=TAU*np.cumsum(f)/RATE
        y=np.sin(phase+1.81*fray*np.sin(phase*.273))
        y*=db(-30.1-2.05*j)*(.72+.48*fray)*(1.-.52*shell)*env(t,duration,.16,4.49)
        s.put(25.37,y.astype('f4'),np.sin(j*4.118)*shell*.75,.45)
    s.chime(27.27,'A5',7.02,-35.,.19)
    # Cooling remnant and accretion. Small grains have short resonances.
    s.bed(30.29,8.49,125,725,-37.6,2.01,3.81,.82,.42)
    s.bed(31.39,6.07,960,5790,-43.69,2.34,3.21,.88,.55)
    s.gusts(31.23,41.35,43,195,3322,-45.19,1.57,1.72)
    s.bed(35.26,8.95,36,166,-30.4,2.82,1.35,.53,.34,1.42)
    s.bed(38.12,6.15,380,2059,-36.12,3.35,.39,.86,.31,5.)
    for i in range(55):
        at=r.uniform(39.46,44.17)
        pan=r.uniform(-.73,.73)
        d=r.uniform(.082,.57)
        f=r.uniform(72.,460.)
        s.sweep(at,d,f,f*.42,r.uniform(-49,-34),.003,d*.124,.016,pan,.59,.52)
    s.bed(43.1,1.06,72,2850,-28.,.91,.083,.64,.43)
    s.sweep(44.158,3.65,119,33,-16.5,.009,.74,.126,.0,.36,.31)
    s.bed(44.15,3.23,46,426,-25.1,.038,2.94,.46,.26,3.11)
    s.bed(44.163,1.97,190,6870,-31.1,.011,1.89,.79,.34,3.52)
    s.gusts(44.23,45.56,32,108,1760,-38.1,2.06,.71)
    s.bed(44.42,5.07,920,4986,-38.7,.91,3.64,.88,.21)
    s.clock=None
    pupil(s)
    bent_light(s)
    return filt(s.wet(4.44),22,16500,3)
def ocean():
    s=Fx(8418,actual);r=s.rng
    # A breaking swell. Mid and high frequencies fall away as the camera
    # enters the water. Bubble modes chirp upward as they contract.
    for at,d,level in [(46.43,4.85,-35.2),(48.4,2.68,-37.2),(49.68,1.65,-32.91)]:
        s.bed(at,d,144,992,level-.85,.56*d,.39*d,.66,.21,3.84)
        s.bed(at+.11,d-.11,913,8740,level-3.3,.61*d,.33*d,.82,.09,5.77)
        s.bed(at-.32,d+.62,31,187,level+.54,.55*d,.41*d,.33,.27)
    s.bed(50.68,.78,253,4251,-29.8,.42,.34,.74,.13,6.41)
    s.sweep(51.129,1.59,153,44,-24,.01,.26,.085,0.,.35,.06)
    s.bed(51.12,3.91,43,292,-29.5,.056,2.64,.51,.18,3.72)
    s.bed(51.13,2.78,302,1230,-36.5,.018,2.29,.78,.16,4.2)
    s.bed(51.17,8.59,67,267,-36.03,1.07,2.19,.47,.34)
    for i in range(208):
        z=r.uniform()
        at=51.1+3.44*z**2.8
        f=2**r.uniform(7.73,11.13)*(1.+z*.53)
        tau=r.uniform(3.,17.)/f
        d=tau*6.35
        t=clock(d)
        phase=TAU*(f*t+f*.27*t*t/d)
        y=np.sin(phase)*np.exp(-t/tau)*smooth(t*f*.60)*db(r.uniform(-59,-39)-9*z)
        s.put(at,y.astype('f4'),r.uniform(-.83,.83),.21)
    # Split of the membrane, then the brief auric response at the Fe site.
    for at,k,pan in [(54.19,'D5',-.19),(56.8,'A4',.17),(57.11,'E5',-.27),(59.55,'A5',.08)]:
        s.chime(at,k,1.86 if at<59 else 4.,-33.5 if at<59 else -27.5,pan)
        s.sweep(at,.67,266.,110.,-36.,.016,.23,.029,pan,.16)
    # Water displaced by the neck as it narrows. The high, short overtones
    # give way to the same three pitches heard just before fusion.
    for at,pan,frequency,amt in [(56.745,.19,427,-29.8),(56.883,.12,689,-32.1),(57.132,-.21,884,-34.6)]:
        t=clock(.26)
        f=frequency*(1.-.36*np.exp(-t/.016)+.21*t)
        y=np.sin(TAU*np.cumsum(f)/RATE)+.071*noise(r,t,320,2350)
        y*=env(t,.26,.005,.18)*np.exp(-t/.042)*db(amt)
        s.put(at,y.astype('f4'),pan,.38)
    s.bed(59.51,.29,1230,3200,-38.9,.015,.257,.48,.45)
    s.bed(57.44,4.95,305,2108,-41.29,1.31,2.19,.75,.25)
    s.bed(60.62,2.29,73,489,-33.76,1.62,.51,.39,.15)
    s.bed(74.4,7.36,145,1565,-43.4,2.19,2.93,.81,.14,1.37)
    s.bed(76.03,5.93,814,4757,-49.5,1.89,2.34,.76,.12,2.1)
    s.clock=None
    water_motion(s)
    return filt(s.wet(1.88),26,15000,2)
def body():
    s=Fx(14737,lambda t:t+1.02)
    # A clean segment of the auscultation is aligned to the change of scale.
    heart=audiofile('HROgg.ogg')
    x=filt(heart[int(heart_time.INPOINT*RATE):int(17.81*RATE)],30,461,3)
    t=np.arange(len(x))/RATE
    shape=curve(t,[(0,-49),(1.8,-32),(3.17,-24),(5.31,-24),(7.84,-25),(10.8,-24),(12.98,-27),(15.28,-32),(17.49,-66)])
    # Align the body resonances with both measured heart sounds. The second
    # sound gets its own gain contour, so the first one need not get louder.
    s1=heart_time.S1-heart_time.INPOINT
    s2=heart_time.S2-heart_time.INPOINT
    gate=np.zeros_like(t)
    for beat,dub in zip(s1,s2):
        gate+=.91*np.exp(-((t-beat)/.078)**2)+1.79*np.exp(-((t-dub)/.071)**2)
        level=float(np.interp(beat,t,shape))
        s.sweep(heart_time.INSERT+beat-.017,.38,84,44,level+2.1,.014,.087,.031,0,.38,.022)
        s.sweep(heart_time.INSERT+dub-.019,.32,117,65,level+.8,.011,.072,.034,0,.32,.02)
    # Parallel saturation preserves the low band while translating the
    # stethoscope's motion to the range reproduced by smaller speakers.
    direct=norm(x)
    skin=filt(np.tanh(.62*direct),107,350,2)
    reinforced=direct*(.67+.34*gate)+.50*norm(skin)*gate
    y=reinforced*env(t,17.5,.71,.91)*db(shape-1.34)
    s.put(heart_time.INSERT,y.astype('f4'),.01,.072)
    s.bed(61.56,8.72,39,187,-36.8,1.12,3.67,.44,.12,3.51)
    s.bed(61.89,5.79,182,702,-41.85,1.39,2.34,.55,.16,2.61)
    s.gusts(61.97,67.84,17,91,780,-42.7,1.92,1.36)
    # The two smallest complete pairs from the recording belong to
    # the opening. They stay dry and near through a separate fade.
    s.clock=None
    t0=clock(2.781)
    intro=reinforced[round(.087*RATE):round(.087*RATE)+len(t0)]
    title_curve=curve(t0,[(0,-41),(.31,-33.5),(1.13,-32.),(2.57,-40.)])
    intro=norm(intro)*env(t0,2.781,.116,.51)*db(title_curve)
    s.put(.378,intro.astype('f4'),-.015,.039)
    s.bed(.18,5.65,77,323,-42.41,2.06,1.38,.53,.12,.88,.18)
    # Recorded breathing. The short final exhale belongs to the wide shot.
    air=filt(audiofile('Ujjayi.ogg'),172,7540,2)
    single=filt(audiofile('Four_sighs.ogg'),157,7990,3)
    def breath(y,at,a,b,speed,level,rise,fall,pan):
        x=pitch(y[int(a*RATE):int(b*RATE)],speed)
        t=np.arange(len(x))/RATE
        x*=db(level)*env(t,len(t)/RATE,rise,fall)/rms(x)
        s.put(at,x,pan,.056)
    breath(air,.84,3.78,7.40,1.08,-36.3,.54,1.20,-.06)
    breath(air,71.00,.07,3.57,1.06,-35.9,.63,.93,-.06)
    breath(air,75.01,3.72,7.43,1.02,-30.8,.69,.96,.05)
    breath(single,79.90,12.72,15.74,.85,-31.3,.63,1.34,.125)
    s.bed(75.32,.46,352,1988,-46.41,.124,.29,.42,.062)
    return filt(s.wet(.84),25,15000,2)
