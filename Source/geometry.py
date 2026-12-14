"""Build the oxygenated hemoglobin tetramer from 1HHO.

The first Fe is the origin and the local z axis is the normal to the four
coordinating nitrogen atoms. Distances are in angstroms. The PDB BIOMT
operation supplies the second alpha-beta pair. Tubes use a distance cutoff,
not inferred chemical bond orders. Radii and palette are art direction.
"""
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree
PDB=Path(__file__).parent/'data'/'1hho.pdb'
def unit(v):
    return v/np.linalg.norm(v)
def assemble():
    rows=[r for r in PDB.read_text().splitlines() if r.startswith(('ATOM  ','HETATM')) and r[16] in ' A' and r[17:20] in (['HEM','OXY'] if r.startswith('HET') else [r[17:20]])]
    coords=np.array([[float(r[k:k+8]) for k in (30,38,46)] for r in rows])
    elements=np.array([r[76:78].strip().upper() for r in rows])
    residues=np.array([r[17:20] for r in rows])
    chains=np.array([r[21] for r in rows])
    pocket=(residues=='HEM')&(chains=='A')
    fe=coords[pocket&(elements=='FE')][0]
    o1,o2=coords[(residues=='OXY')&(chains=='A')]
    n4=coords[pocket&(elements=='N')]
    z=np.linalg.svd(n4-n4.mean(0))[2][-1]
    if np.dot(o1-fe,z)<0:z=-z
    y=unit(np.cross(z,o2-o1));x=np.cross(y,z)
    pts=np.vstack((coords,coords[:,[1,0,2]]*[1,1,-1]))
    pts=(pts-fe)@np.array([x,y,z]).T
    # 0..3 globin atoms, 4..6 porphyrin, 7 iron, 8 bound oxygen.
    m=np.array([{'C':0,'N':1,'O':2,'S':3}[e] if r not in ('HEM','OXY') else
                {'C':4,'N':5,'O':6,'FE':7}[e] if r=='HEM' else 8
                for r,e in zip(residues,elements)])
    m=np.tile(m,2)
    chain=np.r_[chains=='B',2+(chains=='B').astype(int)].astype(int)
    rr=np.array([1.055,1.015,.985,1.18,.676,.682,.66,.829,.586])[m]
    links=[]
    for a,b in sorted(cKDTree(pts).query_pairs(2.26)):
        if m[a]<4 and m[b]<4:continue
        if np.linalg.norm(pts[a]-pts[b])>(2.22 if 7 in (m[a],m[b]) else 1.89):continue
        if (m[a]<4 or m[b]<4) and 7 not in (m[a],m[b]):continue
        links.append((a,b))
    return pts,rr,m,chain,links
def bvh():
    pts,rr,material,chain,links=assemble()
    rng=np.random.default_rng(12121)
    primitives=[[ *p,r,*p,mat,c,rng.uniform(),0,0] for p,r,mat,c in zip(pts,rr,material,chain)]
    for a,b in links:
        primitives.append([*pts[a],.185 if 7 not in (material[a],material[b]) else .146,*pts[b],9,chain[a],.2,0,0])
    primitives=np.array(primitives,np.float32)
    return hierarchy(primitives,pts.mean(0))
def hierarchy(primitives,centre):
    lo=np.minimum(primitives[:,:3],primitives[:,4:7])-primitives[:,3,None]-.001
    hi=np.maximum(primitives[:,:3],primitives[:,4:7])+primitives[:,3,None]+.001
    centres=(lo+hi)*.5
    boxes=[]; order=[]
    def branch(idx):
        low=lo[idx].min(0);high=hi[idx].max(0)
        i=len(boxes)
        boxes.append([*low,-1,*high,0])
        if len(idx)<=5:
            boxes[i][3]=len(order)
            order.extend(idx)
            boxes[i][7]=-len(idx)
        else:
            dim=np.argmax(high-low)
            sel=idx[np.argsort(centres[idx,dim],kind='stable')]
            k=len(idx)//2
            branch(sel[:k]);branch(sel[k:])
            boxes[i][7]=len(boxes)
    branch(np.arange(len(primitives)))
    return np.array(boxes,'f4'),primitives[order].astype('f4'),centre
def observer():
    o=np.load(PDB.parent/'observer.npz')
    t=o['tris'];tri=o['pos'][t];n=o['normal'][t];m=o['mat']
    rows=np.zeros((len(m),6,4),np.float32)
    rows[:,:3,:3]=tri
    rows[:,3:,:3]=n
    rows[:,0,3]=m
    lo=tri.min(1)-.00001;hi=tri.max(1)+.00001
    sortbounds=np.zeros((len(m),12),np.float32)
    sortbounds[:,:3]=lo;sortbounds[:,4:7]=hi
    sortbounds[:,8]=np.arange(len(m))
    tree,s,_=hierarchy(sortbounds,None)
    return tree,rows[s[:,8].astype(int)],None
def bind(r,name,t,prog):
    if name not in r.buffer:
        if name=='heme':
            boxes,prims,centre=bvh()
        elif name=='shore':
            boxes,prims,centre=observer()
        else:
            import stroma
            bake=PDB.parent/'vascular.npz'
            if bake.is_file():
                with np.load(bake) as obj:boxes,prims=obj['boxes'],obj['segs']
            else:boxes,prims=stroma.acceleration(stroma.network())
            centre=None
        r.buffer[name]=(r.c.buffer(boxes.tobytes()),r.c.buffer(prims.tobytes()))
        prog['nBoxes'].value=len(boxes)
        if centre is not None:prog['centreHb'].value=tuple(centre)
    for i,buf in enumerate(r.buffer[name]):buf.bind_to_storage_buffer(i)
if __name__=='__main__':
    p,rr,m,c,links=assemble()
    print(len(p),'atoms, centre',p.mean(0),'iron',p[m==7],'O2',p[m==8][:2])
    print(len(links),'porphyrin or oxygen links')
    print('BVH',bvh()[0].shape)
