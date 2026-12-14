"""Sample the constituent chains of human hemoglobin onto four density grids.

The purpose of the Gaussian kernel is visual continuity across scales.
It is independent of the crystal's measured electron density and of the
ball radii in the cutaway. World-space coordinate frame from geometry.py.
"""
from geometry import assemble, PDB
from scipy.ndimage import gaussian_filter
import numpy as np
def pack(n=176,side=82.,sigma=1.14):
    p,_,_,chain,_=assemble()
    idx=((p-p.mean(0))[:,::-1]/side+.5)*n-.5
    corner=np.floor(idx).astype(int)
    f=idx-corner
    result=np.zeros((n,n,n,4),dtype='u1')
    for group in range(4):
        field=np.zeros((n,n,n),dtype='f')
        for j in range(8):
            direction=np.array([(j>>k)&1 for k in range(3)])
            w=np.prod(np.where(direction,f,1.-f),axis=1)
            selector=chain==group
            np.add.at(field,tuple((corner[selector]+direction).T),w[selector])
        field=gaussian_filter(field,sigma*n/side)*(n/side)**3
        result[:,:,:,group]=np.rint(np.clip(field*6.5,0.,1.)*255)
    np.save(PDB.parent/'protein.npy',result)
    print('Chain density, side in angstroms',side,'range',result.min(),result.max())
if __name__=='__main__':pack()
