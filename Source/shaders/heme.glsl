// Iron, porphyrin, bound oxygen and globin projected from 1HHO coordinates.
// Stackless spatial hierarchy. A moving cutaway exposes the ligand pocket.
struct Node{vec4 lo; vec4 hi;};
struct Atom{vec4 a;vec4 b;vec4 attrs;};
layout(std430,binding=0) readonly buffer Hierarchy {Node tree[];};
layout(std430,binding=1) readonly buffer Pieces {Atom atoms[];};
uniform int nBoxes;
uniform vec3 centreHb;
vec3 section;
float openPocket;
float intersectPiece(vec3 o,vec3 d,vec3 a,vec3 b,float r,int m){
 vec3 oc=o-a;
 if(m!=9)return sphere(oc,d,r).x;
 vec3 q=b-a;float l=dot(q,q),h=dot(q,d),k=dot(q,oc);
 float A=l-h*h,B=l*dot(oc,d)-k*h,C=l*(dot(oc,oc)-r*r)-k*k;
 float delta=B*B-A*C;
 if(delta<=0.)return 1.e5;
 float u=(-B-sqrt(delta))/A;
 if(k+u*h<=0.||k+u*h>=l)return 1.e5;
 return u;
}
bool firstHit(vec3 o,vec3 d,inout float farT,out int id,bool shadow){
 vec3 inv=1./(d+vec3(2.e-8));
 int boxId=0;id=-1;
 for(int i=0;i<1024&&boxId<nBoxes;i++){
    Node nd=tree[boxId];vec3 a=(nd.lo.xyz-o)*inv,b=(nd.hi.xyz-o)*inv;
    vec3 s=min(a,b),e=max(a,b);
    float nearS=max(.0001,max(max(s.x,s.y),s.z)),farS=min(farT,min(min(e.x,e.y),e.z));
    if(nearS>farS){boxId=nd.hi.w>0.?int(nd.hi.w):boxId+1;continue;}
    boxId++;
    if(nd.lo.w<0.)continue;
    int start=int(nd.lo.w),end=start-int(nd.hi.w);
    for(int j=start;j<end;j++){
       Atom c=atoms[j];
       int m=int(c.b.w);
       float r=c.a.w;
       if(m<4){
         // Close the window in the surrounding globin only as the camera retracts.
         vec3 X=c.a.xyz;
         float depth=dot(X,section);
         float dist=length(X-section*depth);
         r*=1.-openPocket*ramp(5.5+max(depth,0.)*.82,3.0+max(depth,0.)*.68,dist)*ramp(-.41,.55,depth);
         if(r<.001)continue;
       }
       float h=intersectPiece(o,d,c.a.xyz,c.b.xyz,r,m);
       if(h>.0006&&h<farT){
         farT=h;id=j;if(shadow)return true;
       }
    }
 }
 return id!=-1;
}
vec3 labReflection(vec3 r){
 float strip=pow(sat(dot(r,normalize(vec3(-.8,.72,.23)))),29.);
 float high=pow(sat(dot(r,normalize(vec3(.4,.9,-.12)))),230.);
 float edge=gauss((dot(r,vec3(.1,.73,-.2))+.4)/.075)*gauss((r.x-.45)/.51);
 return vec3(.69,.86,1.)*(strip*1.8+high*2.42)+vec3(1,.64,.31)*edge*.76;
}
// A continuous shell traces the density of the four globin chains. It
// reveals the full folded protein as the resolution of single atoms falls.
vec4 subunits(vec3 x){return textureLod(fieldA,.5+(x-centreHb)/82.,0.);}
float envelope(vec3 x){return dot(subunits(x),vec4(1));}
vec3 coating(vec3 bg,vec3 eye,vec3 rd,float wall,float ext){
    float mixin=E(60.21,61.83,t);
    if(mixin<.001)return bg;
    vec2 bound=sphere(eye-centreHb,rd,39.5);
    if(bound.y<.01||bound.x>=wall)return bg;
    float stepSize=.43/max(.7,quality);
    float d=max(.0,bound.x)+rng()*stepSize;
    float endD=min(wall,bound.y);
    for(int i=0;i<422&&d<endD;i++,d+=stepSize){
       vec3 x=eye+d*rd;
       vec4 raw=subunits(x);
       float mass=dot(raw,vec4(1));
       if(mass<.018){d+=stepSize*1.4;continue;}
       float depth=dot(x,section);
       float dist=length(x-section*depth);
       float cut=ramp(6.1+max(depth,0.)*.82,2.0+max(depth,0.)*.68,dist)*ramp(-.41,.55,depth);
       if(mass*(1.-openPocket*cut)<.161)continue;
       vec2 e=vec2(.33,0.);
       vec3 N=normalize(-vec3(envelope(x+e.xyy)-envelope(x-e.xyy),envelope(x+e.yxy)-envelope(x-e.yxy),envelope(x+e.yyx)-envelope(x-e.yyx)));
       float f=pow(1.-sat(dot(N,-rd)),2.1);
       vec4 c=raw/max(.001,mass);
       vec3 colour=c.x*vec3(.51,.092,.048)+c.y*vec3(.081,.22,.29)+c.z*vec3(.16,.29,.32)+c.w*vec3(.43,.114,.066);
       vec3 key=normalize(vec3(-.51,.77,.47));
       vec3 warm=normalize(vec3(.58,.27,.86));
       float occ=exp(-3.2*envelope(x+N*2.+key*1.1)-1.57*envelope(x+N*4.5+key*2.));
       float l=sat(.33+.67*dot(N,key));
       vec3 tex=flow(x*.51+.147*t);
       float fine=f3(x*3.31+.38*tex);
       vec3 cover=colour*(.17+.53*l*l+.23*f+.092*tex.y);
       cover+=vec3(.43,.46,.42)*(.29*f+.22*pow(sat(dot(reflect(rd,N),key)),21.));
       cover+=vec3(1.,.44,.11)*.23*pow(sat(dot(reflect(rd,N),warm)),11.);
       cover+=vec3(.17,.16,.115)*pow(c.x,3.)*pow(l,3.);
       cover*=occ*(.85+.30*fine+.21*tex.x);
       cover=mix(cover,bg,.45*ramp(8.,29.,d-length(eye-centreHb)));
       float vein=gauss((fine-.112+tex.y*.35)*13.);
       cover+=vec3(.143,.197,.194)*vein*occ*(.31+.67*f)*(.41+.36*tex.z);
       cover*=.92+.28*pow(sat(dot(N,warm)),3.);
       return mix(bg,cover,mixin*(.64+.21*f));
    }
    return bg;
}
#include "crowding"
vec3 molecule(vec2 p){
 float k=sat((t-58.48)/3.94);
 float ext=ramp(59.82,62.23,t);
 float k2=E(58.32,61.36,t);
 vec3 target=mix(vec3(.0,.0,.67),centreHb,E(60.26,62.17,t));
 section=normalize(vec3(-.40+.45*k2,-.71+.15*k2,.78));
 // The section narrows as the camera leaves. Embedded side chains stay in
 // register with their neighbours rather than moving radially into view.
 openPocket=1.-E(60.66,62.25,t);
 vec3 way=normalize(vec3(-.58+.89*k2-.50*ext,-.97+.71*k2,.69+.38*k2));
 float radius=exp(mix(log(4.87),log(10.81),k2)+log(8.73)*ext);
 radius*=exp(2.18*E(61.76,62.99,t));
 float orbit=(filmTime-60.)*gauss((filmTime-60.)/.62)*(1.-E(60.83,61.71,filmTime));
 way=normalize(way+vec3(.29,.118,.281)*orbit);
 vec3 cam=target+way*radius;
 mat3 M=aim(cam,target);
 // Track past the near oxygen instead of stopping on a head-on
 // change of scale. The small orbit spans the focus pull. Taper the
 // offset to zero before entering the surrounding folded protein.
 float dt=filmTime-60.;
 float window=1.-E(60.98,61.72,filmTime);
 float glide=dt*gauss(dt/.488)*window;
 vec2 offset=vec2(.207,.096)*glide;
 float bank=.24-.42*k+.31*glide;
 vec3 rd=M*normalize(vec3(rot(bank)*(p-offset),1.0));
 vec3 lens=M*vec3(aperture(),0.)*(mix(.117,.231,k2)+.91*E(61.52,62.16,t));
 rd=normalize(rd*(radius-.53-9.2*ext)-lens);cam+=lens;
 vec3 bg=mix(vec3(.0018,.0059,.012),vec3(.033,.075,.085),sat(.51+rd.y*.66-rd.x*.24));
 bg*=.29+1.6*sq(.6+f5(rd*5.+.13*t));
 bg=mix(bg,vec3(.165,.004,.003)*(.80-.5*rd.x+.61*f3(rd*3.+t*.14)),ext);
 bg=hemoglobinCloud(bg,cam,rd,M,radius);
 int id;
 float h=2000.;
 if(!firstHit(cam,rd,h,id,false))return coating(bg,cam,rd,h,ext);
 Atom c=atoms[id];
 int m=int(c.b.w);
 vec3 hp=cam+rd*h;vec3 rel=hp-c.a.xyz;
 if(m==9){vec3 q=c.b.xyz-c.a.xyz;rel-=q*dot(rel,q)/dot(q,q);}
 vec3 normal=normalize(rel);
 vec3 d=normalize(vec3(-.81,.82,1.25));
 vec3 rim=normalize(vec3(.59,.59,-.26));
 float f=sat(dot(normal,-rd));
 vec3 veils=rel+c.a.xyz*.435;
 vec3 energy=flow(veils*3.07+.41*t);
 float rough=fn(12.5*veils+energy*1.4,5,.61);
 float membrane=gauss((rough-.22)*8.9)*(.24+.74*sat(energy.y+.51));
 float activity=gauss((length(hp-vec3(0,0,1.64))-(t-59.12)*4.8)*2.);
 float bleb=fn(veils*37.4+2.76*energy+vec3(0.,.76*t,.0),4,.57);
 vec3 N=normalize(normal+(.091+.063*float(m<4))*(flow(rel*8.4+c.a.xyz*4.)+.52*flow(veils*55.+energy+.16*t)));
 float z=dot(N,d);
 float sh=13.;int other;
 vec3 keyDir=normalize(d+.42*(aim(d,vec3(0))*vec3(aperture(),0.)));
 bool shade=firstHit(hp+.002*normal,keyDir,sh,other,true);
 float vis=shade?.098+.51*ramp(0.,6.,sh):1.;
 // A second cos-weighted ray follows the return light from the pocket.
 // Use the real intersected neighbour to colour molecular contact.
 vec2 sampleH=aperture();
 vec3 pole=abs(normal.y)>.91?vec3(1.,0.,0.):vec3(0.,1.,0.);
 vec3 side=normalize(cross(pole,normal));
 vec3 hemi=normalize(sampleH.x*side+sampleH.y*cross(normal,side)+normal*sqrt(max(.001,1.-dot(sampleH,sampleH))));
 float nearD=2.19;int neighbour;
 bool touch=firstHit(hp+.004*normal,hemi,nearD,neighbour,true);
 float attenuation=touch?ramp(.0,2.19,nearD):1.;
 vec3 bounce=vec3(.0);
 if(touch){
    int typ=int(atoms[neighbour].b.w);
    bounce=(typ==7?vec3(.64,.298,.039):(typ>=4?vec3(.105,.026,.014):vec3(.013,.051,.079)))*(1.-attenuation);
 }
 vec3 mat=vec3(.058,.151,.182);
 if(c.attrs.x==1.||c.attrs.x==2.)mat=vec3(.095,.21,.247);
 if(m==1)mat=vec3(.119,.31,.36);
 if(m==2)mat=vec3(.23,.093,.078);
 if(m==3)mat=vec3(.49,.30,.108);
 if(m==4)mat=vec3(.39,.045,.018);
 if(m==5)mat=vec3(.23,.114,.041);
 if(m==6)mat=vec3(.49,.051,.024);
 if(m==7)mat=vec3(.86,.38,.071);
 if(m==8)mat=vec3(.79,.053,.012);
 if(m==9)mat=vec3(.37,.162,.092);
 mat*=.51+.36*c.attrs.y+.25*rough+.19*bleb;
 float ambient=.046+.035*N.y;
 float fresnel=pow(1.-f,3.05);
 float wrap=sat((z+.38)/1.38);
 vec3 rgb=mat*(ambient+.59*wrap*wrap*vis);
 rgb+=mat*vec3(1.3,.38,.13)*sat(dot(N,rim)+.24)*(.17+.62*fresnel);
 vec3 reflectEnv=labReflection(reflect(rd,N));
 float ao=m<4?.31:.72;
 rgb+=reflectEnv*(ao*.182+fresnel*.27)*(.12+.88*vis);
 rgb+=vec3(.056,.112,.14)*fresnel*vis*(.54+.72*rough);
 float shadowV=.57+.43*attenuation;
 rgb=rgb*shadowV+bounce*(.13+.54*wrap)*(.52+.48*fresnel);
 float delta=dot(reflect(rd,N),normalize(vec3(.74,-.42,-.67)));
 rgb+=vec3(.094,.134,.146)*pow(sat(delta),8.3)*(.32+.52*wrap)*attenuation;
 float centre=length(hp);
 vec3 trace=m<4?vec3(.25,.56,.7):vec3(.90,.37,.119);
 rgb+=trace*(.066+.93*fresnel)*(.012+.23*membrane+.096*ramp(.25,.52,bleb))*(.3+.71*vis)*(.14+fresnel+.42*wrap);
 rgb*=.84+.36*fresnel+.12*rough;
 rgb+=trace*activity*(.72*membrane+.084+.38*bleb*bleb);
 rgb+=vec3(.89,.25,.038)*exp(-.79*centre)*(.37+.30*dot(normal,normalize(-hp)));
 if(m==7){
    rgb+=reflectEnv*vec3(.91,.74,.56)*.71;
    rgb+=vec3(1.21,.36,.048)*(.30+1.16*gauss((t-59.58)/.27))*(.29+.56*f)*exp(.79*rough+.25*bleb+.32*energy.y);
 }
 if(m==8)rgb+=vec3(.27,.034,.003)*(.22+pow(1.-f,1.4)+.88*membrane);
 vec2 bound=sphere(cam,rd,3.12);
 if(bound.x<h&&t<61.60){
     float stepV=.049/max(.5,quality);
     float v=bound.x+rng()*stepV;
     vec3 glow=vec3(0);
     for(int i=0;i<422&&v<min(bound.y,h);i++,v+=stepV){
       vec3 r=cam+rd*v;
       float d0=length(r)-.82;
       float d1=length(r-vec3(-.043,-.037,1.656))-.57;
       float d2=length(r-vec3(.488,-.037,2.752))-.57;
       float dist=min(d0,min(d1,d2));
       vec3 q=spin(r,.5*t+dist*.74,normalize(vec3(.6,1.,.3)));
       float fibril=fn(q*8.1+flow(q*2.51+.36*t)*1.25,4,.61);
       float puff=exp(fibril*3.8);
       float field=gauss((dist-.093-.09*fibril)*26.)+.47*gauss((dist-.26-.16*fibril)*35.);
       vec3 light=vec3(1.,.45,.14)*exp(-.74*d0)+vec3(1.,.19,.057)*.41;
       glow+=stepV*light*(.195*field*puff+.09*exp(-3.9*abs(dist))*puff);
     }
     rgb+=glow*(.56+.48*gauss((t-59.63)/.31));
 }
 if(m<4)rgb=mix(rgb,rgb*vec3(1.84,.30,.18),ext*.75);
 float dep=h-radius;
 return coating(mix(rgb,bg,.035+.89*ramp(1.,19.+15.*ext,dep)),cam,rd,h,ext);
}
vec3 scene(vec2 p){return molecule(p);}
