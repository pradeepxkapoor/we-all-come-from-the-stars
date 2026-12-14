"""Camera spline for the journey from a moving red cell into the iris.

The three-dimensional entry frame and all vascular and optical passes use
this same path. The origin follows the flow along Z. Distances are measured
in red cell radii. The spline on the outward axis is logarithmic.
"""
import numpy as np
from scipy.interpolate import PchipInterpolator
# Film second, camera XYZ, roll, focal target XYZ, focal length, aperture, focus offset.
keys=np.array([
[64.36,.83,.37,3.79,.035, -.04,-.02,.65,.968,.058,-.14],
[64.78,.87,.42,3.91,.116, -.08,.01,.70,.974,.055,-.13],
[65.26,1.52,.54,3.85,.193, -.27,-.05,.85,1.000,.057,-.16],
[65.65,2.97,.64,3.29,.262, -.31,-.016,.92,1.039,.066,-.19],
[66.04,4.21,.72,2.73,.337, -.30,.00,.94,1.098,.075,-.25],
[66.39,5.44,.86,2.16,.437, -.14,.02,.75,1.138,.090,-.69],
[66.77,7.16,1.04,1.41,.515, 0,.08,.42,1.17,.118,-2.2],
[67.15,9.68,1.42,.46,.53, 0,.12,.12,1.18,.144,-3.7],
[67.60,15.38,2.23,-2.08,.434, 0,.61,.20,1.18,.198,-4.3],
[68.04,25.13,3.40,-5.44,.243, 0,1.20,1.26,1.17,.264,-2.7],
[68.49,43.55,4.51,-8.37,.048, 0,1.8,7.89,1.10,.393,-.75],
[69.05,84.44,6.66,-6.30,-.142, 0,3.1,27.68,1.047,.524,-.35],
[69.50,148.91,12.9,23.4,-.240, 0,9.7,86.,1.02,1.015,-.56],
[69.99,263.08,28.12,143.,-.265, 0,24.,188.,1.01,1.561,1.4],
[70.52,405.39,42.,281.,-.187, 0,40.,331.,1.021,1.855,2.8],
[71.18,650.7,27.,507.,-.085, 0,45.,547.,1.047,2.651,3.6],
[71.92,938.,12.,674.,.007, 0,12.,684.,1.083,2.1,1.37],
[72.52,1175.,0.,762.,.046, 0,2.,751.,1.096,1.45,.13],
[73.12,1430.,0.,772.,.059, 0,.00,772.,1.102,1.25,.0],
[74.01,1740.,0.,772.,.071, 0,.00,772.,1.110,1.25,.0],
[75.,2250.,0.,772.,.090, 0,.00,772.,1.110,1.25,.0]
])
times=keys[:,0].copy()
values=keys[:,1:].copy()
values[:,0]=np.log(values[:,0])
path=PchipInterpolator(times,values,axis=0)
def position(t):
    x=path(min(times[-1],max(times[0],t)))
    x[0]=np.exp(x[0])
    return x
def bind(prog,film):
    p=position(film)
    for k,sl in [('pathA',p[:4]),('pathB',p[4:8]),('pathC',p[8:10])]:
        if k in prog:prog[k].value=tuple(map(float,sl))
