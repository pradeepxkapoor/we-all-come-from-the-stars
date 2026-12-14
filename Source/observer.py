"""Build the distant observer and export the editable scene to the film.

Run from Blender in background mode. The world-space geometry and weighted
vertex normals, not an image of the character, are loaded by the shot.
If run on an edited blend with -- --export, keep the user's geometry.
"""
from pathlib import Path
import math,sys
import numpy as np
import bpy
from mathutils import Vector
from math import sin,cos,pi
BASE=Path(__file__).resolve().parent
D=BASE/'data'
PAL=[
 ('Charcoal shell',(.023,.036,.048)),('Shin and knee',(.031,.037,.048)),
 ('Boot',(.045,.039,.039)),('Face',(.46,.274,.175)),
 ('Chestnut',(.054,.035,.027)),('Collar',(.012,.023,.031)),
 ('Hardware',(.14,.142,.163))]
def export():
    verts=[];normals=[];triangles=[];mats=[];index=0
    graph=bpy.context.evaluated_depsgraph_get()
    for ob in bpy.context.scene.objects:
        if ob.type!='MESH' or ob.hide_render:continue
        ev=ob.evaluated_get(graph);mesh=ev.to_mesh()
        M=ev.matrix_world;normalM=M.to_3x3().inverted().transposed()
        mesh.calc_loop_triangles()
        for v in mesh.vertices:
            c=M@v.co
            n=(normalM@v.normal).normalized()
            verts.append([c.x,c.z,-c.y]);normals.append([n.x,n.z,-n.y])
        for face in mesh.loop_triangles:
            triangles.append([i+index for i in face.vertices])
            mats.append(int(ob.get('filmMaterial',0)))
        index+=len(mesh.vertices)
        ev.to_mesh_clear()
    np.savez_compressed(D/'observer.npz',pos=np.float32(verts),normal=np.float32(normals),
                        tris=np.int32(triangles),mat=np.int32(mats))
    print(len(verts),'vertices,',len(triangles),'triangles')
def mesh_object(name,verts,faces,mat,subd=1):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces);mesh.update()
    ob=bpy.data.objects.new(name,mesh);bpy.context.scene.collection.objects.link(ob)
    ob.data.materials.append(materials[mat]);ob['filmMaterial']=mat
    for face in mesh.polygons:face.use_smooth=True
    if subd:
        sub=ob.modifiers.new('Tailoring','SUBSURF');sub.levels=subd;sub.render_levels=subd
    return ob
def loft(name,levels,mat=0,div=16,wrinkle=.0,phase=.0,subd=1):
    pts=[];faces=[]
    for j,(z,x,y,rx,ry) in enumerate(levels):
        for k in range(div):
            a=2*pi*k/div
            ripple=1+wrinkle*(.67*sin(5*a+z*18+phase)+.64*cos(7*a-z*15)+.7*sin(106*z+2*sin(a*3)+phase)+.39*sin(84*z+7*a))
            pts.append((x+rx*ripple*cos(a), y+ry*ripple*sin(a), z+wrinkle*.048*cos(a*3+8*z)))
            if j:
                l=j*div+k;h=j*div+(k+1)%div
                faces.append([l-div,h-div,h,l])
    faces.append(tuple(range(div-1,-1,-1)))
    faces.append(tuple(range(len(pts)-div,len(pts))))
    mesh_object(name,pts,faces,mat,subd)
def round_form(name,xyz,size,mat):
    x,y,z=xyz;rx,ry,rz=size
    loft(name,[(z+rz*sin(a),x,y,rx*cos(a),ry*cos(a)) for a in np.linspace(-1.52,1.52,11)],mat,div=16)
def jacket():
    for side in [-1,1]:
        # Stagger the hiker's feet. Slight flex at the rear knee.
        x=-.091 if side==1 else .117
        y=side*.099
        name='Leading' if side==1 else 'Trailing'
        loft(name+' boot',[(.007,x-.057,y,.148,.061),(.017,x-.057,y,.154,.067),(.045,x-.05,y,.151,.065),(.082,x-.045,y,.137,.064),(.110,x-.016,y,.092,.066),(.147,x,y,.07,.062),(.166,x,y,.071,.063)],2,18,.023)
        loft(name+' sole',[(.0,x-.058,y,.147,.064),(.014,x-.058,y,.155,.067),(.027,x-.058,y,.154,.065),(.032,x-.058,y,.149,.062)],5,16,.02)
        levels=[]
        for j in range(34):
            u=j/33
            z=.125+.79*u
            knee=np.exp(-((u-.46)/.12)**2)
            calf=np.exp(-((u-.238)/.16)**2)
            r=.057+.015*calf+.011*knee+.044*u**3
            xx=x*(1.-u*.86)-.033*knee+.012*calf+.009*sin(7*u+.34)
            yy=side*(.094-.011*u)
            levels.append((z,xx,yy,r*.99,r*(.834+.11*u)))
        loft(name+' trouser leg',levels,1,16,.055,side)
    # Seven insulated stitched panels and a raised collar.
    levels=[]
    for j in range(53):
        u=j/52
        z=.748+.728*u
        r=np.interp(u,[0,.035,.12,.39,.62,.79,.91,.97,1],[.135,.144,.143,.116,.139,.15,.137,.099,.07])
        r+=.005*(1.-cos(15.4*pi*u))
        xx=.017+.032*u-.031*sin(pi*u)
        yy=np.interp(u,[0,.25,.48,.79,.90,1],[.19,.193,.152,.175,.191,.112])
        levels.append((z,xx,0,r,yy))
    loft('Down jacket',levels,0,28,.043,1)
    loft('Storm collar',[(1.369,.038,0,.126,.135),(1.423,.044,0,.126,.14),(1.478,.041,0,.115,.126),(1.511,.038,0,.114,.117),(1.532,.041,.0,.106,.112),(1.535,.042,0,.083,.102)],5,24,.04)
    loft('Folded hood',[(1.152,.135,0,.047,.065),(1.25,.17,0,.063,.151),(1.32,.163,0,.068,.166),(1.391,.154,0,.078,.158),(1.463,.127,0,.066,.14),(1.47,.121,0,.058,.082)],0,24,.068,2)
    for side in [-1,1]:
        levels=[]
        for j in range(26):
            u=j/25
            z=.966+.562*u
            x=np.interp(u,[0,.22,.44,.63,.87,1],[-.065,.024,.068,.069,.038,.018])
            y=side*np.interp(u,[0,.36,.68,.9,1],[.116,.194,.187,.164,.14])
            r=np.interp(u,[0,.12,.28,.41,.64,.86,.96,1],[.048,.062,.069,.075,.072,.076,.052,.015])
            levels.append((z,x,y,r+.007*cos(27*u+.23),r*.91))
        loft('Sleeve '+str(side),levels,0,20,.059,side)
        round_form('Pocket '+str(side),(-.047,side*.135,.998),(.079,.041,.094),5)
    round_form('Zipper pull',(-.126,0,1.451),(.003,.004,.009),6)
    loft('Neck',[(1.427,.04,0,.073,.074),(1.534,.03,0,.064,.067),(1.602,.027,0,.070,.067)],3)
def head():
    # The 3-D cheek, ear and jaw taper to the measured contour of the
    # side portrait. Shader UVs below are the same orthographic projection.
    profile=[(370,260),(371,250),(377,237),(391,229),(404,225),(416,221),(423,215),(430,207),
       (440,204),(448,203),(454,204),(456,195),(462,186),(467,181),(477,177),(485,174),
       (490,167),(490,160),(487,147),(486,137),(487,129),(490,122),(498,119),(510,117),
       (525,119),(540,122),(560,123),(578,127),(588,129),(601,127),(614,119),(630,114),
       (643,109),(657,106),(674,107),(690,108),(716,109),(739,105),(758,103),(782,105),
       (809,112),(834,125),(858,140),(888,167),(917,205),(933,237),(943,277),(945,301),
       (957,304),(982,286),(997,286),(1004,292),(1011,309),(1019,326),(1024,350),
       (1017,365),(1001,386),(979,397),(952,402),(940,464),(919,509),(889,543),
       (846,568),(805,579),(766,581),(712,571),(662,551),(602,544),(552,535),
       (525,513),(492,468),(472,441),(443,397),(442,372),(438,356),(427,346),
       (415,329),(400,317),(390,304),(376,280)]
    pts=[];faces=[]
    m=len(profile)
    for j,phi in enumerate(np.linspace(-pi*.499,pi*.499,30)):
        for k,(x,z) in enumerate(profile):
            r=cos(phi)
            # Surface depth falls towards the nose, jaw and tied hair.
            px=664+(x-664)*r
            py=326+(z-326)*r
            depth=.0798-.021*math.exp(-((px-493)/124)**2-((py-159)/98)**2)-.037*math.exp(-((px-994)/57)**2)
            depth+=.011*math.exp(-((px-728)/51)**2-((py-375)/61)**2)
            pts.append((.021+(px-632)*.000437,depth*sin(phi),1.722-(py-105)*.000437))
            if j:
                t=j*m+k;q=j*m+(k+1)%m
                faces.append([t-m,q-m,q,t])
    faces.append(tuple(range(m-1,-1,-1)))
    faces.append(tuple(range(len(pts)-m,len(pts))))
    mesh_object('The observer | head',pts,faces,3,1)
    # This sloping neck and tall wind collar bridge the plate and the coat.
    collar=[]
    for py,px in [(836,284),(752,265),(675,210),(622,158),(591,150),(526,156),(500,160),(480,173),
                   (462,178),(449,187),(449,209),(436,216),(431,234),(419,275),(406,307),(396,371),
                   (381,410),(372,446),(364,491),(363,521)]:
        z=1.722-(py-105)*.000437
        left=.021+(px-632)*.000437
        right=np.interp(py,[363,393,480,650,840],[.006,.049,.115,.161,.141])
        radius=np.interp(py,[363,393,460,550,840],[.043,.093,.112,.14,.164])
        collar.append((z,(left+right)*.5,-.001,(right-left)*.5,radius))
    loft('High collar',collar,5,32,.014)
    # Lapel curves back towards the closed front of the coat.
    loft('Lapel',[(1.061,-.032,0,.064,.107),(1.168,-.043,0,.079,.121),
     (1.235,-.049,0,.094,.121),(1.293,-.048,0,.095,.128),
     (1.35,-.040,0,.102,.12),(1.41,-.055,0,.112,.132),
     (1.459,-.065,0,.111,.130),(1.508,-.064,0,.112,.128),
     (1.55,-.059,0,.083,.116),(1.585,-.041,0,.047,.071)],0,24,.031)
    for i in range(11):
        rng=np.random.default_rng(132+i)
        a=rng.uniform(0.,6.28);r=rng.uniform(.00016,.00063)
        levels=[]
        for u in np.linspace(0,1,15):
            levels.append((1.501+.112*u,.138+.011*cos(a)*u+.029*(1-u)**1.4+.019*sin(u*3.+a*.3),.024*sin(a)*u,r*(.13+u),r*(.13+u)))
        loft('Hair wisp '+str(i),levels,4,5,subd=0)
def layout():
    cam=bpy.data.cameras.new('Observer lens');cam.lens=62
    ob=bpy.data.objects.new('Side view',cam);bpy.context.scene.collection.objects.link(ob)
    ob.location=(.55,-5.7,1.2);ob.rotation_euler=(Vector((0,0,.857))-ob.location).to_track_quat('-Z','Y').to_euler()
    bpy.context.scene.camera=ob
    for k,pos,power,col in [('Cool rim',(-1,1.4,3.2),285,(.56,.74,1)),('Dusk',(-3,-2,1.75),98,(1,.62,.44))]:
        light=bpy.data.lights.new(k,type='AREA');light.energy=power;light.color=col;light.shape='DISK';light.size=1.9
        ob=bpy.data.objects.new(k,light);bpy.context.scene.collection.objects.link(ob);ob.location=pos
        ob.rotation_euler=(Vector((0,0,.9))-ob.location).to_track_quat('-Z','Y').to_euler()
if __name__=='__main__':
    if '--export' not in sys.argv:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        materials=[]
        for name,col in PAL:
            mat=bpy.data.materials.new(name);mat.diffuse_color=(*col,1)
            materials.append(mat)
        jacket();head();layout()
        bpy.context.scene.world=bpy.data.worlds.new('Nautical twilight')
        bpy.context.scene.world.color=(.005,.012,.023)
        bpy.context.scene.render.resolution_x=1920;bpy.context.scene.render.resolution_y=1080
        bpy.context.preferences.filepaths.save_version=0
        bpy.ops.wm.save_as_mainfile(filepath=str(BASE/'Observer.blend'))
    export()
