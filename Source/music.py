"""The Distance Between Two Beats — original orchestral score.
The original cues follow the simulation clock. New cues use film seconds. Durations include the players' releases. The
same ascending fifth and answering second recur at scales from brass to harp.
"""
from orchestra import *
import csv,struct

from journey import actual

class Conductor:
    """Read the old cue positions as a tempo track. Reschedule the onset,
    expression and release of each player. Neither playback rate nor pitch
    of a recording changes with the speed of the camera.
    """
    def __init__(self,players):
        self.players=players

    def tone(self,inst,key,at,d,level,attack=.39,release=.51,pan=None,**settings):
        on=actual(at)
        dur=actual(at+d)-on
        edge=min(1.52,max(.68,dur/d))
        if inst=='harp':
            dur=min(3.55,max(1.10,dur))
        self.players.tone(inst,key,on,dur,level,min(attack*edge,dur*.78),
                     min(release*edge,dur*.74),pan,**settings)

    def hit(self,part,at,d,level,speed=1.,pan=.0,tail=.6,reverse=False,depth=.35,cut=None):
        on=actual(at)
        dur=actual(at+d)-on
        self.players.hit(part,on,dur,level,speed,pan,tail*dur/d,reverse,depth,cut)


def returning_light(b):
    """Cues in final screen time. Two almost naked notes at the beginning
    are left hanging. The answer comes only when we can see the coast."""
    # Breath. Play very close, with less of the room.
    b.tone('harp','D4',.571,2.85,-36.8,pan=-.084,depth=.25)
    b.tone('harp','A4',1.73,3.21,-37.7,pan=.15,depth=.30)
    b.tone('viola','E4',1.296,4.86,-42.,1.49,1.07,pan=.067,depth=.51)
    b.tone('cello','D3',2.33,4.87,-33.8,1.93,1.72,pan=.11,depth=.44,edge=.39)
    b.tone('solo','A4',2.96,3.69,-39.,1.78,.91,pan=-.12,depth=.61,edge=.74)
    b.tone('bow','D3',3.61,2.14,-34.8,1.82,.14,-.29,depth=.45,edge=1.25)
    b.hit('gong_gong_hit_p',4.,1.691,-35.6,.724,.093,.88,True,.52,2510)
    b.hit('low_bdrum2',5.65,2.75,-25.1,.73,-.061,1.88,depth=.33,cut=1340)
    b.tone('harp','D5',5.67,3.31,-32.8,pan=.38,depth=.81)
    b.tone('violins','E5',5.48,3.28,-41.2,.68,1.55,-.24,depth=.73)
    # Near the photon orbit the lower strings turn back on themselves.
    b.tone('bow','F2',29.381,2.69,-33.7,1.63,.50,pan=-.32,depth=.55,edge=.91)
    b.tone('cello','C3',30.64,2.17,-34.5,.98,.90,pan=.32,depth=.55,edge=.51)
    b.hit('gong_gong_hit_p',30.942,1.606,-37.2,.531,-.04,.38,True,.48,1800)
    b.hit('low_bdrum2',32.46,2.963,-28.2,.549,.064,1.60,depth=.53,cut=526)
    for when,key in [(37.927,'D3'),(38.17,'A2'),(38.677,'Bb2'),(38.977,'F2')]:
        b.tone('bow',key,when,.50,-32.31,.065,.31,pan=.17,depth=.31,fast=True)
    # Inside the wave. Five groups of three cross three groups
    # of five underneath the sweep of the fins. Protect the bell's attack.
    b.tone('horn','D3',47.92,3.15,-35.7,1.04,.87,-.256,depth=.69)
    b.tone('violins','D5',48.17,3.81,-34.,1.71,1.38,-.36,depth=.68)
    b.tone('violins','E5',50.846,2.46,-36.54,1.09,.87,-.24,depth=.74)
    b.tone('horn','A3',50.01,3.94,-33.62,1.62,1.09,-.114,depth=.64)
    b.tone('viola','C4',49.41,2.14,-34.0,.63,.84,.214,depth=.61)
    b.tone('viola','A3',51.03,2.85,-34.9,.73,1.13,.13,depth=.67)
    b.tone('violins','F5',52.21,2.81,-35.82,.91,1.06,-.25,depth=.74)
    b.tone('solo','A4',52.87,3.12,-36.73,1.17,.94,.11,depth=.74)
    for i,key in enumerate(('D4','A4','E5','F4','C5','A4','D4','A4','F5','E5','A4','F4','D5','A4','E5')):
        at=48.41+i*.343+.016*math.sin(1.81*i)
        b.tone('harp',key,at,1.86,-31.69-1.75*(i%3),pan=-.49+.91*i/15.,depth=.63)
        if i%5==0:
            b.tone('cello',('D3','C3','A2')[i//5],at-.032,1.39,-32.,.128,.81,.23,depth=.53,fast=True)
    # Sky. The falling fragment completes the opening pattern.
    b.tone('harp','E5',82.467,2.49,-33.8,pan=.163,depth=.62)
    b.tone('harp','D4',82.898,2.893,-34.3,pan=-.084,depth=.53)


def write(players):
    o=Conductor(players)
    returning_light(players)
    v=o.tone
    def bed(at,end,bass,cello,horn,viola,violin,level,attack,release,depth=.43,edge=.35):
        for j,(inst,keys,vol,off,pan) in enumerate([
          ('bass',bass,.2,.0,.13),('cello',cello,-1.6,.022,.26),
          ('horn',horn,-3.0,.105,-.19),('viola',viola,-5.5,.059,.028),
          ('violins',violin,-6.85,.13,-.35)]):
            if not keys:continue
            for i,key in enumerate(keys.split()):
                p=pan+i*(.18 if pan<0 else -.194)
                d=end-at-off-.042*i
                if d<=.3:continue
                v(inst,key,at+off+.042*i,d,level+vol-i*2.1,min(attack,.70*d),min(release,.49*d),p,depth=depth,cents=(-1)**i*.94,edge=edge,fast=level>-31)
    def line(inst,notes,level,attack=.22,release=.46,pan=None,depth=.54,edge=.12):
        for at,key,d,add in notes:
            v(inst,key,at,d,level+add,min(attack,.49*d),min(release,.6*d),pan,depth=depth,edge=edge)
    def harp(notes,level):
        for i,(at,key,add) in enumerate(notes):
            v('harp',key,at,3.04 if at<78 else 2.6,level+add,pan=-.37+.14*(i%5),depth=.75)
    # First light. Slow bow pressure grows into the still-unresolved fifth.
    v('bass','D2',.32,7.76,-34,4.14,1.69,depth=.52,edge=.42)
    v('violins','A4',1.63,6.41,-47,3.4,1.19,-.28,depth=.86)
    v('cello','D3',2.61,5.65,-36,2.16,1.06,.29,depth=.56)
    v('viola','E4',3.63,4.25,-43,1.9,1.1,depth=.76)
    v('bow','A2',4.52,3.71,-38,2.76,.48,depth=.53,edge=1.06)
    v('horn','D3',5.31,2.99,-32,1.49,.38,-.12,depth=.64,edge=.74)
    o.hit('gong_gong_hit_p',4.49,3.24,-38,.55,.16,1.81,True,.57,2500)
    o.hit('low_bdrum3',7.72,5.1,-21.5,.886,-.035,2.15,depth=.53,cut=2200)
    bed(7.48,13.1,'D2','A2 D3','A3','E4','A4 D5',-28.3,.73,1.52,.61)
    line('horn',[(7.55,'D3',2.48,0),(9.58,'A3',2.06,-.94),(11.15,'E3',1.39,-2),(12.31,'F3',2.43,-.1)],-27,.49,.48,-.29,.49)
    harp([(7.80,'D5',0),(7.91,'A5',-5),(10.17,'E5',-4),(12.29,'F4',-3)],-30)
    bed(11.94,15.96,'Bb1','F2 D3','Bb2','F4','D5',-30.0,1.16,.91)
    bed(14.69,18.91,'G1','G2 D3','Bb2','D4','A4',-29.6,.8,1.21)
    v('solo','E5',13.07,4.36,-39.9,1.96,1.22,-.02,depth=.64)
    # The pulse accelerates as the scales fall away.
    for i,(at,key) in enumerate([(10.2,'A2'),(12.44,'D3'),(14.58,'D3'),(16.37,'G2'),(17.8,'D3'),(19.05,'A2'),(20.1,'A2'),(21.05,'E3'),(21.85,'C#3'),(22.54,'A2'),(23.13,'A2'),(23.62,'E3'),(24.02,'A2'),(24.29,'C#3'),(24.55,'E3')]):
        d=max(.23,1.02-i*.057)
        v('bow',key,at,d,-35.2+i*.62,.06,d*.69,.18+.16*sin(i*1.71),depth=.29,fast=True)
        if i in (1,2,3,5,7,9,11,12,14):
            o.hit('low_bdrum2',at,min(1.46,24.91-at),-31.3+.65*i,.81+i*.009,pan=.03,tail=.71,depth=.33,cut=1140)
    bed(17.79,21.92,'A1','A2 E3','A2','E4','D5',-30.5,.98,.82)
    v('bow','E3',18.28,6.51,-32.69,2.09,.32,-.26,depth=.46,edge=1.21)
    v('bow','A3',20.41,4.44,-31.4,1.29,.18,.26,depth=.47,edge=1.43)
    bed(20.74,24.88,'A1','E2 A2','C#3 E3','C#4 G4','A4 Bb4',-27.9,1.69,.195,.54,1.02)
    o.hit('timp_Timpani2',21.56,3.32,-32,.88,.10,.22,depth=.34,cut=3950)
    o.hit('gong_gong_hit_mf',22.54,2.33,-29,.67,-.15,1.09,True,.44,4100)
    # Shock breakout. A low resonant onset, then a broad consonant release.
    o.hit('low_bdrum_fff',25.363,6.69,-15.6,.86,.0,3.07,depth=.48,cut=6350)
    o.hit('low_bdrum3',25.492,4.82,-20.7,.67,.08,2.44,depth=.31,cut=2134)
    o.hit('gong_gong_hit_ff',25.403,9.76,-27.1,.697,-.09,3.61,depth=.44,cut=8230)
    o.hit('gong_gong_hit_mf',25.607,8.88,-31.3,.478,.27,4.61,depth=.50,cut=4620)
    bed(25.46,30.44,'D2 A1','D3 A2','D3 F3','A3 E4','D5 A4',-25.42,.93,.98,.59,.38)
    line('horn',[(25.59,'D3',1.98,-.1),(27.21,'A3',2.08,1.1),(28.94,'E3',1.33,-1),(29.88,'F3',2.32,0),(31.86,'D3',2.25,-1.9)],-26.1,.48,.46,-.08,.60)
    line('violins',[(26.07,'F4',1.78,-.8),(27.38,'A4',1.83,0),(28.89,'D5',2.27,.5),(30.71,'C5',1.83,-.19),(32.13,'A4',2.48,-2.2)],-31.8,.62,.71,-.43,.65)
    bed(29.18,32.79,'Bb1','F2 D3','Bb2','D4','F5',-26.0,.88,.87,.54)
    bed(31.84,35.91,'F2','C3','A3','C4','G4',-29.6,.84,1.2,.52,-.21)
    # Interstellar memory. Harp begins to interrupt the long harmonies.
    harp([(32.11,'F3',1.),(32.63,'C4',-1),(33.04,'G4',-2),(33.67,'A4',0),(34.52,'D5',-2),(35.17,'A4',-3),(36.84,'E5',-1.6)],-30)
    v('solo','C5',32.17,4.45,-37.1,1.23,1.14,-.16,depth=.72)
    bed(34.87,38.78,'C2','G2 C3','G3','D4','E5',-30.4,1.24,.91,.55)
    bed(37.51,41.86,'D2','A2 D3','F3','A3 E4','A4',-29.8,.69,.84)
    for i in range(10):
        at=37.46+i*.648
        for j,q in enumerate((('D3','A3','E4') if i<5 else ('Bb2','F3','C4'))):
            v('harp',q,at+.21*j,1.12,-32.8+1.14*cos(i*1.68)-j*1.9,pan=-.34+.37*j,depth=.49)
        if i%2==0:
            v('cello','D3' if i<5 else 'Bb2',at-.06,1.22,-31.2,.127,.77,pan=.20,fast=True)
    bed(40.91,44.71,'Bb1','Bb2 F2','D3 F3','C4','F4',-29.75,.84,.42)
    v('bow','D3',41.37,2.91,-31.7,1.16,.27,depth=.42,edge=1.06)
    o.hit('gong_gong_hit_p',42.55,1.6,-30.85,.712,.18,.74,True,depth=.42,cut=4200)
    o.hit('low_bdrum3',44.149,4.20,-20.42,.843,.09,1.92,depth=.38,cut=3900)
    o.hit('gong_gong_hit_mf',44.24,5.92,-31.1,.734,-.25,2.28,depth=.52,cut=4450)
    # Ocean. The third changes and the little figure can finally descend.
    bed(44.16,47.89,'G1','D3 G2','G3','Bb3','D5',-28.7,.68,1.16,.55)
    bed(46.79,50.97,'F2','C3 F3','A3','C4','A4 E5',-28.45,.82,1.25,.58)
    line('solo',[(45.03,'D4',2.14,-1.2),(46.72,'A4',2.64,0),(48.78,'G4',1.51,-1.9),(49.9,'E4',1.92,-1.17),(51.26,'D4',2.94,-2.1)],-33.14,.43,.73,-.11,.58)
    harp([(47.01,'F3',2.3),(47.48,'A3',.9),(48.11,'C4',1.1),(48.66,'E4',-1),(49.48,'A4',0),(51.1,'E5',-2.9)],-30.4)
    bed(49.72,53.89,'D2','A2',None,'F4','A4',-33.4,1.04,1.11,.62,-.36)
    # Life. The pair of plucked notes gradually separates in stereo.
    line('cello',[(52.1,'D3',3.59,0),(55.08,'A3',2.56,1.1),(57.12,'E3',1.87,-.5),(58.47,'F3',2.88,-.3),(60.86,'E3',2.08,-1.8),(62.33,'D3',2.62,-3.4)],-30.6,.49,.76,.21,.47)
    harp([(53.41,'D4',.5),(54.16,'A4',-1.3),(55.03,'E5',-2.1),(56.29,'F4',1),(56.52,'A4',-.4),(57.03,'D5',-1.3),(57.29,'E5',-2.9),(58.21,'C4',.0),(59.49,'A4',.8),(59.58,'E5',-3.5),(60.66,'F4',-1.7),(61.74,'E4',-2.5)],-30.1)
    bed(53.25,57.44,None,'G2',None,'D4','A4',-34.,1.29,.79,.52)
    bed(56.67,60.35,'Bb1','Bb2',None,'D4','F4',-33.,.76,.88,.50)
    bed(59.61,63.41,'A1','A2',None,'C4','E4',-34.,.96,1.15,.51)
    v('solo','A4',59.17,3.33,-41.,.99,1.27,.17,depth=.71)
    # The low strings now sit between the recorded heartbeats.
    line('viola',[(62.09,'F3',3.41,-.37),(64.90,'G3',2.95,.0),(67.18,'D4',3.39,1.),(70.07,'E4',1.84,.1),(71.57,'D4',2.35,-.5)],-36.62,.74,.94,.04,.45)
    v('cello','D3',64.14,5.86,-35.9,1.74,2.29,.21,depth=.37)
    v('bass','Bb1',66.18,4.43,-36.7,1.13,1.71,.08,depth=.41)
    harp([(66.95,'D4',-1.2),(68.91,'A4',.66),(70.18,'E4',-.73),(71.59,'F4',-.31),(72.75,'E4',-2.4)],-32.6)
    v('solo','A4',67.89,5.13,-38.27,1.43,1.42,-.08,depth=.58)
    v('violins','E5',69.06,4.11,-41.,1.63,1.39,-.32,depth=.58)
    # The raised third returns as daylight on a face. Leave room for breath.
    bed(72.44,76.95,'A1','A2',None,'E4','A4',-35.9,1.72,1.27,.61,.10)
    line('cello',[(72.9,'D3',2.16,-2.4),(74.68,'A3',1.81,-.8),(76.02,'E3',1.32,-1.45),(76.93,'F#3',2.65,-.5),(78.99,'D3',2.26,-1.3)],-31.5,.45,.73,.23,.45)
    harp([(74.23,'D4',-.5),(75.97,'A4',-.95),(77.04,'E5',-1.32),(77.89,'F#4',.6),(78.13,'A4',-1.73),(79.00,'D5',-2.44)],-30.9)
    bed(75.67,80.92,'D2','A2','D3','A3 F#4','E5 A4',-30.48,1.94,2.51,.74,.11)
    v('horn','A3',76.61,4.28,-32.96,1.33,2.2,-.23,depth=.68)
    v('violins','D5',77.85,3.49,-35.46,1.25,2.13,-.38,depth=.68)
    return players
def sin(x):return math.sin(x)
def cos(x):return math.cos(x)
def vlq(n):
    s=[n&127];n>>=7
    while n:
        s.append((n&127)|128);n>>=7
    return bytes(s[::-1])
def score_files(events,folder):
    """DAW reference. Dry notes only, at 60 bpm and 960 ticks per second."""
    with open(folder/'Performance.csv','w',encoding='utf8',newline='') as f:
        w=csv.writer(f);w.writerow(['start_s','duration_s','part','pitch','level_db','pan','attack','release','sample'])
        w.writerows(sorted(events))
    tracks=[]
    for ch,(inst,gm) in enumerate([('bass',43),('cello',42),('viola',41),('violins',48),('horn',60),('bow',44),('harp',46),('solo',40)]):
        name=inst.encode()
        data=b'\x00\xff\x03'+vlq(len(name))+name+b'\x00\xff\x51\x03\x0f\x42\x40'+bytes([0,0xc0|ch,gm])
        keys=[]
        for at,d,part,key,level,*_ in events:
            if part!=inst:continue
            midi=note(key)
            vel=int(np.clip(84+(level+30)*3,13,124))
            keys.append((round(at*960),0x90|ch,midi,vel));keys.append((round((at+d)*960),0x80|ch,midi,0))
        prev=0
        for when,*m in sorted(keys):
            data+=vlq(when-prev)+bytes(m);prev=when
        data+=b'\x00\xff\x2f\x00'
        tracks.append(b'MTrk'+struct.pack('>I',len(data))+data)
    (folder/'The distance between two beats.mid').write_bytes(b'MThd'+struct.pack('>IHHH',6,1,len(tracks),960)+b''.join(tracks))
if __name__=='__main__':
    out=BASE.parent/'.voyager'/'tmp'/'soundchecks'
    out.mkdir(exist_ok=True,parents=True)
    orch=write(Orchestra());score_files(orch.events,out)
    mix=orch.finish()
    print('Music',rms(mix),np.max(np.abs(mix)))
    sf.write(out/'first score.wav',mix,RATE,subtype='FLOAT')
