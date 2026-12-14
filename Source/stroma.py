"""Three-dimensional iris vessels, perivascular nerves and collagen.

All distances use the same cell-radius unit as bloodflow. The first venule
passes through the position of the tracked red cell. Fibres curve in depth.
The dataset is an authored illustration with stable identities, not a scan.
"""
import numpy as np
from scipy.interpolate import CubicSpline
from functools import lru_cache
ORIGIN=772.
def core(x):
    x=np.asarray(x)
    z=ORIGIN-x
    t=np.sign(z)*(np.minimum(abs(z),9.)+np.maximum(abs(z)-9.,0.)*.17)
    y=.43*np.sin(.31*t)+np.sin(.066*z)*.112*np.maximum(0.,abs(z)-6.)*np.minimum(1.,42./(abs(z)+.001))+.027*np.sin(.032*z)*np.maximum(0.,abs(z)-16.)
    h=.58*(np.cos(.24*t)-1.)-.017*np.maximum(0.,abs(z)-17.)+.32*np.sin(.029*z)*np.maximum(0.,abs(z)-14.)**.47
    return np.stack([x,y,h],axis=-1)
@lru_cache(maxsize=1)
def network():
    rng=np.random.default_rng(809071)
    streams=[]
    def strand(xyz,r,kind,end=.71,spacing=2.,taper=False,varicosities=0.,seed=None,rough=.0,far=False,parent=0.):
        pts=np.array(xyz)
        u=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]
        length=u[-1];u=u/length
        steps=max(4,round(length/spacing),len(pts)-1)
        v=np.linspace(0.,1.,steps+1)
        p=CubicSpline(u,pts,axis=0)(v)
        seed=float(rng.uniform() if seed is None else seed)
        # A slight corrugation following the strand, with smooth ends.
        p[:,1:]+=rough*np.sin(np.pi*v[:,None])**1.37*np.sin(v[:,None]*length/np.array([3.86,2.57])+seed*45)
        if far:
            p[:,2]-=11.*np.maximum(0.,1.-np.minimum(v,1-v)*8.)**2
        m=v[:-1]
        radius=(r*(1.+m*(end-1.))*(1.+.022*np.sin(m*length*.64+seed*87.)))
        if kind>=2:
            h=m*length/(2.9+2.38*seed)+seed*3
            radius*=1.+varicosities*np.exp(-((h-np.round(h))/.148)**2)
        if taper:
            radius*=np.minimum(1.,(.001+1.-m)*5.2)**1.1
        if far:
            radius*=np.minimum(1.,(.001+m)*7.)**1.26
        segs=np.zeros((len(m),12),'f4')
        segs[:,:3]=p[:-1]
        segs[:,3]=radius
        segs[:,4:7]=p[1:]
        segs[:,7]=kind;segs[:,8]=seed;segs[:,9]=m*length;segs[:,10]=parent
        segs[:,11]=np.r_[radius[1:],radius[-1]]
        streams.append(segs)
        return p
    # Primary vessel. Resolve the orientation and radius closely near the lens.
    x=np.r_[np.linspace(1420,845,55,endpoint=False),np.linspace(845,810,9,endpoint=False),
           np.linspace(810,734,462,endpoint=False),np.linspace(734,495,53)]
    p=core(x)
    p[:,2]-=19*np.maximum(0.,(602.-x)/107.)**2
    r=(4.81+.079*np.sin(.71*x)+.032*np.cos(2.37*x))*(1.-.244*np.maximum(0.,(759.-x)/279.))*(1.-.91*np.maximum(0.,(568.-x)/73.)**2)
    edges=np.zeros((len(x)-1,12),'f4')
    edges[:,:3]=p[:-1];edges[:,3]=r[:-1];edges[:,4:7]=p[1:]
    edges[:,7]=0;edges[:,8]=.831;edges[:,9]=1420-x[:-1];edges[:,11]=r[1:]
    streams.append(edges)
    def stem(knots,r,levels,kind=1,near=True):
        p=strand(knots,r,kind,.51,max(.23,min(.44,r*.22)),True,rough=min(.13,.043*r))
        if not levels:return
        for j in range(3):
            start=p[int(rng.uniform(.14,.76)*len(p))]
            length=rng.uniform(.18,.39)*np.linalg.norm(p[0]-p[-1])
            ang=rng.uniform(-1.,1.)-start[1]*.00035
            s=np.linspace(0.,1.,8)
            q=start+length*np.array([-np.cos(ang),np.sin(ang),rng.uniform(-.078,.06)])*s[:,None]
            q[1:,1:]+=np.sin(np.pi*s[1:,None])**1.32*rng.normal(0,1,(len(s)-1,2))*np.array([1.54,.76])
            q[:,2]-=2.8*s*s
            if q[-1,0]>464:stem(q,r*rng.uniform(.32,.60),levels-1,kind)
    # Two conspicuous branches attached to the near face of the same vessel.
    stem([core(790.),[784.2,1.2,-.51],[780.,2.51,.37],[775.,5.4,1.21],[772.,7.2,1.2],
         [766.,9.12,1.19],[761.,10.8,.14],[752.,12.34,-.49],[741.,11.,-1.69],
         [733,13.,-2.2],[715.,36.,-3.],[686,57,-6],[618,73,-14],[584,72,-20]],2.16,2)
    stem([core(764.6),[759.,-3.,.24],[753,-9.,1.3],[744,-15.4,.57],[725,-18.,-4.],
         [680,-27,-9],[656,-24,-12],[594,-26,-21]],1.67,2)
    for j in range(22):
        angle=rng.uniform(-.61,.61)
        if abs(angle)<.069:angle+=.071*np.sign(angle)
        rad=np.linspace(rng.uniform(925,1450),rng.uniform(462,612),17)
        a=angle+.014*np.cos(rad*.037+j)+.006*np.cos(rad*.056+j*3.)+rng.normal(0,.003,len(rad))
        z=rng.uniform(-22.,-6.)+np.sin(rad*.067+j)*rng.uniform(.71,4.8)
        track=np.stack([rad*np.cos(a),rad*np.sin(a),z],axis=1)
        strand(track,rng.uniform(1.8,5.48),1,.44,7.,True,rough=.6,far=True)
        for k in range(3):
            start=track[rng.integers(3,13)]
            q=start+np.linspace(0.,1.,7)[:,None]*np.array([-rng.uniform(37.,148.),rng.uniform(-44.,44.),-4.])
            q[1:,1:]+=rng.normal(0,1,(6,2))*np.array([5.,1.6])
            if q[-1,0]>421:strand(q,rng.uniform(.53,1.96),1,.47,3.6,True,rough=.26)
    # Separate beaded axons travel with the vessel. They cross the branching
    # point at different heights so the change in parallax is visible.
    for i in range(5):
        x=np.linspace(878.+6*i,574.-10*i,123)
        p=core(x)
        a=[1.09,1.31,1.48,2.21,2.31][i]+[.032,.031,.012,-.02,-.024][i]*(x-775.)
        a+=np.array([.51,.49,.22,.38,.30])[i]*np.sin((x-779.)*.106+.086*i)
        a+=np.array([.067,.093,.22,.15,.084])[i]*np.cos(.429*x+.94*i)
        r=5.71+.18*i+.38*np.sin(x*.117+.67*i)
        p[:,1]+=np.cos(a)*r+.32*np.sin(x*.72+i)
        p[:,2]+=np.sin(a)*r+.16*np.cos(x*.63+.86*i)
        p[:,1]+=np.maximum(740.-x,0.)*(i-2.6)*.23
        p[:,2]-=.046*np.maximum(714.-x,0.)
        strand(p,[.118,.061,.072,.158,.053][i],2,.64,.18,True,1.16,rough=.046,far=True,parent=i+.1)
        # Small collateral branches meet the vessel at a shallow angle.
        for j in range(6):
            fc=np.linspace(0.,1.,19)
            xx=np.interp(rng.uniform(745.,806.),x[::-1],np.arange(len(x))[::-1])
            start_id=round(xx)
            root=p[start_id]
            xx=root[0]-rng.uniform(7.,36.)*fc
            aa=a[start_id]+rng.uniform(-1.47,1.49)*fc+.14*np.sin(fc*8.+i)*np.sin(fc*np.pi)
            rr=r[start_id]-.63*fc+.24*np.sin(fc*9.)
            points=core(xx)
            points[:,1]+=np.cos(aa)*rr
            points[:,2]+=np.sin(aa)*rr
            points+=(root-points[0])*(1.-fc[:,None])**4
            points[1:,1:]+=rng.normal(0,.125,(len(xx)-1,2))
            strand(points,rng.uniform(.042,.091),2,.19,.18,True,1.26,rough=.041,parent=i+.1)
    paths=[
     [[841.,13.,-5.],[808.,10.8,2.2],[793.,6.8,5.3],[782.,5.6,5.1],[774.,6.,6.8],[766.,7.38,7.1],[759.,6.2,5.9],[737.,6.4,5.6],[719.,12.3,3.5],[681.,32.,6.],[624.,20.,.0],[576,-2.,-14]],
     [[871.,-19.,-8.],[821.,-16.,-4.],[803.,-11.,.01],[785.,-4.,3.8],[779.,-4.,4.9],[771.,-5.4,3.7],[762.,-4.91,5.2],[751.,.03,7.1],[739.,1.8,8.9],[728.,8.,9.6],[682.,29.,9.2],[621.,37.,-7.]],
    ]
    for k,path in enumerate(paths):
        for j in range(3):
            p=np.array(path)+rng.normal(0,.27,(len(path),3))
            q=strand(p,.067 if j else .23,2,.51,.24,True,.67,rough=.145,parent=7+k)
            if j:continue
            for r in [.29,.42,.53,.65,.81]:
                a=q[int(r*len(q))];direction=rng.uniform(.09,.89)*rng.choice([-1.,1.])
                end=rng.uniform(22.,67.)
                pts=a+np.linspace(0,1,8)[:,None]*np.array([-end,direction*end,-8.])
                pts[1:,1:]+=rng.normal(0,1,(7,2))*np.array([1.38,.87])
                strand(pts,.142,2,.47,.55,True,1.45,rough=.15,parent=7+k)
    # Fine satellite plexus and a circular arcade near the collarette.
    for i in range(75):
        a0=rng.uniform(-.54,.54)
        r=np.linspace(rng.uniform(697.,1070.),rng.uniform(455.,680.),39)
        a=a0+.025*np.sin(r*.044+i)+.006*np.sin(r*.196+i*.74)
        z=rng.uniform(-11.,4.)+2.3*np.sin(r*.11+i)+.48*np.sin(r*.47+2*i)
        path=np.stack([r*np.cos(a),r*np.sin(a),z],-1)
        strand(path,rng.uniform(.12,.52),2,.48,2.45,True,.56,rough=.43,far=True,parent=11.)
    for i in range(11):
        a=np.linspace(-.89,.85,71)
        r=rng.uniform(507.,625.)+9.8*np.sin(21.*a+i)+4.*np.sin(49.*a+.69*i)
        p=np.stack([r*np.cos(a),r*np.sin(a),np.sin(68.*a+i)*2.1+rng.uniform(-15.,2.)],axis=-1)
        strand(p,rng.uniform(.58,2.54),1 if i<4 else 2,.88,4.,True,.17,rough=.3,far=True)
    # Stromal fibre bundles. Near silk follows the vessels in depth. Further
    # out, birefringent splinters travel toward the pupil.
    for i in range(125):
        x=np.linspace(rng.uniform(799.,932.),rng.uniform(565.,748.),17)
        y0=rng.uniform(-66,66)
        y=y0+.6*np.sin(.263*x+i)+np.sin(x*.066+i)*rng.uniform(1.2,4.6)
        z=rng.uniform(-9.5,8.8)+np.sin(.12*x+i)*1.62
        if abs(y0)<14:
            z=-6.-abs(z)*.58
        for j in range(2):
            p=np.stack([x,y+j*rng.uniform(.17,.41),z+j*.29],axis=1)
            strand(p,rng.uniform(.089,.43),3,.67,2.28,True,.10,rough=.23,far=True)
    for i in range(326):
        r=np.linspace(rng.uniform(806.,1132.),rng.uniform(458.,771.),20)
        a0=rng.uniform(-.72,.72)
        a=a0+.010*np.sin(r*.043+i)+.006*np.cos(r*.107+i)
        z=rng.uniform(-27,9.5)+3.79*np.sin(r*.046+i)+1.1*np.sin(r*.13+.39*i)
        if abs(a0)<.047:z=-10.-abs(z)
        p=np.stack([r*np.cos(a),r*np.sin(a),z],axis=1)
        strand(p,rng.uniform(.30,1.86),3,.48,6.3,True,.11,rough=.59,far=True)
    # Reticular sheaths and fine fibrils straddle the first fork.
    for i in range(159):
        x0=rng.uniform(764.,825.)
        x=np.linspace(x0,x0-rng.uniform(18.,88.),29)
        start=rng.uniform(-1.,2*np.pi)
        a=start+np.sin(x*.31+i*.45)*.045+np.sin(.12*x+i)*.09
        r0=rng.uniform(4.63,5.19)
        rr=r0+.14*np.sin(x*.646+i)+.19*np.cos(x*.37-i)
        if i%4==1:rr+=np.sin(np.linspace(0,np.pi,29))*rng.uniform(1.02,5.8)
        p=core(x)
        p[:,1]+=np.cos(a)*rr
        p[:,2]+=np.sin(a)*rr
        p[:,1:]+=rng.normal(0,.064,(len(x),2))
        strand(p,rng.uniform(.008,.037),4,.27,.37,True,.17,rough=.057,far=False,parent=19.)
    for i in range(78):
        x0=rng.uniform(772.,859.)
        x=np.linspace(x0,x0-rng.uniform(28.,141.),42)
        y0=rng.uniform(4.7,28.)*rng.choice([-1.,1.])
        y=y0+1.44*np.sin(x*.44+i)*.42+1.36*np.cos(x*.26+i*.52)+.37*np.cos(x*.71+i)
        z=rng.uniform(-7.,7.)+.42*np.sin(x*.33+i)+np.cos(x*.13+i*.42)
        p=np.stack([x,y,z],axis=-1)
        strand(p,rng.uniform(.022,.091),3,.37,.43,True,.25,rough=.20,far=True)
    return np.vstack(streams)
def acceleration(v):
    # A conical segment can be wider at either end. Use the maximum width
    # for the bounding boxes, then put the two actual radii back in order.
    from geometry import hierarchy
    q=v.copy()
    q[:,3]=np.maximum(q[:,3],q[:,11])
    q[:,10]=np.arange(len(q))
    boxes,ordered,_=hierarchy(q,None)
    return boxes,v[ordered[:,10].astype(int)]
if __name__=='__main__':
    v=network()
    print(len(v),'segments',np.bincount(v[:,7].astype(int)))
    from geometry import hierarchy,PDB
    boxes,prims=acceleration(v)
    np.savez_compressed(PDB.parent/'vascular.npz',boxes=boxes,segs=prims)
    print('Acceleration nodes',len(boxes))
