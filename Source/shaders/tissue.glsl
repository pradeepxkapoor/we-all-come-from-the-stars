#include "bloodstream"
#include "iris"
// The endothelium retreats into vascular stroma. The pupil is left free
// of vessels. The angular fibre bundles will meet the photographed iris.
struct Node{vec4 lo;vec4 hi;};
struct TreeLimb{vec4 a;vec4 b;vec4 attrs;};
layout(std430,binding=0) readonly buffer Hierarchy {Node tree[];};
layout(std430,binding=1) readonly buffer Pieces {TreeLimb limbs[];};
uniform int nBoxes;
float capsule(vec3 o,vec3 d,vec3 q,float r,float dr){
 // Intersect the envelope of a continuously tapered sphere sweep.
 float l=dot(q,q)-dr*dr,h=dot(q,d),k=dot(q,o)+r*dr;
 if(l<1.e-7)return dr>0.?sphere(o-q,d,r+dr).x:sphere(o,d,r).x;
 float A=l-h*h,B=l*dot(o,d)-k*h,C=l*(dot(o,o)-r*r)-k*k;
 float delta=B*B-A*C;
 if(delta<0.)return 1.e5;
 float u=(-B-sqrt(delta))/max(A,.000001);
 float a=k+u*h;
 if(a<.0)return sphere(o,d,r).x;
 if(a>l)return sphere(o-q,d,r+dr).x;
 return u;
}
int traceVessels(vec3 o,vec3 d,inout float farT){
 vec3 inv=1./(d+vec3(2.e-9));
 int boxId=0,id=-1;
 for(int i=0;i<1600&&boxId<nBoxes;i++){
    Node nd=tree[boxId];vec3 a=(nd.lo.xyz-o)*inv,b=(nd.hi.xyz-o)*inv;
    vec3 s=min(a,b),e=max(a,b);
    float nearS=max(.00001,max(max(s.x,s.y),s.z)),farS=min(farT,min(min(e.x,e.y),e.z));
    if(nearS>farS){boxId=nd.hi.w>0.?int(nd.hi.w):boxId+1;continue;}
    boxId++;
    if(nd.lo.w<0.)continue;
    int start=int(nd.lo.w),end=start-int(nd.hi.w);
    for(int j=start;j<end;j++){
       TreeLimb c=limbs[j];
       float h=capsule(o-c.a.xyz,d,c.b.xyz-c.a.xyz,c.a.w,c.attrs.w-c.a.w);
       if(h>(c.b.w>.5?.022:.00001)&&h<farT){farT=h;id=j;}
    }
 }
 return id;
}

// Squamous endothelial outlines in a chart that is carried by the wall
// rather than the camera. The short direction winds around the vessel.
vec3 tissueCells(vec2 p){
 vec2 i0=floor(p),d=fract(p);
 float first=5.,second=5.;vec2 chosen=vec2(0);
 for(int ix=-1;ix<=1;++ix)for(int iy=-1;iy<=1;++iy){
    vec2 id=vec2(ix,iy);
    vec2 j=hash33(vec3(i0+id,4.0)).xy;
    vec2 a=id+.18+.64*j-d;
    float r=dot(a,a);
    second=min(second,max(first,r));
    if(r<first){first=r;chosen=a;}
 }
 return vec3(chosen,sqrt(second)-sqrt(first));
}
vec3 lining(vec3 X,vec3 N,vec3 D,float softness,out float opacity){
 vec3 h=X-vec3(772.,0.,0.);
 vec2 local=h.yz-vesselAxis(-h.x).yx;
 float theta=atan(local.x,local.y);
 vec3 w=flow(h*vec3(.26,.92,.92));
 vec2 uv=vec2(.48*h.x+theta*.25,theta*6.52)+w.yz*.32+.061*flow(h*4.11).xy;
 vec3 e=tissueCells(uv);
 float seam=gauss(e.z*17.);
 float nucleus=gauss(length((e.xy+vec2(.071,-.03))*vec2(6.8,8.5)));
 vec3 threads=vec3(.77*h.x,theta*95.+7.*w.x,h.z*3.);
 float grain=fn(h*vec3(19.,47.,38.)+2.*w,4,.54);
 float weave=f3(threads+1.1*flow(h*1.69));
 float fine=gauss((weave-.21)*13.);
 float band=ramp(.2,.66,.61*weave+.56*w.z+.064*grain);
 float angle=sat(dot(N,-D));
 vec3 outer=normalize(N+.066*w+.024*flow(h*11.)+.026*flow(h*32.)+.04*vec3(e.xy*seam,0));
 vec3 key=normalize(vec3(-.37,.91,.32));
 vec3 source=normalize(vec3(.14,-.52,.97));
 float broad=sat(.53+.54*dot(outer,key));
 vec3 mirror=reflect(D,outer);
 float wet=pow(sat(dot(mirror,key)),92.)+.26*pow(sat(dot(mirror,source)),29.);
 float spec=pow(sat(dot(mirror,key)),23.);
 float rim=pow(1.-angle,2.16);
 float wave=gauss((theta-.67+.12*w.x)*6.);
 float glow=gauss((theta+.06+.003*h.x+.092*w.z)*17.);
 float vein=gauss((theta+.89-.21*w.y)*5.);
 float dens=sat(.09+.43*w.y+.44*weave+.29*band+.21*grain+.24*wave-.24*vein);
 vec3 flesh=mix(vec3(.068,.0016,.0037),vec3(.41,.038,.019),.11+.77*dens);
 flesh*=.37+1.16*broad*broad+.31*(1.-angle);
 flesh+=vec3(.19,.049,.018)*(.57*seam+.86*nucleus+.19*fine);
 flesh+=vec3(.32,.14,.08)*(.088*grain+.062*weave+.073*w.x);
 flesh+=vec3(.71,.49,.39)*(.043*seam+.088*band)*(.21+1.44*broad*broad);
 flesh+=vec3(.076,.036,.024)*(.30+weave*.41+.22*grain)*broad*broad;
 flesh+=vec3(.385,.149,.103)*(.37*spec+.75*wet)*(.92+.48*grain);
 flesh+=vec3(.77,.43,.26)*rim*(.094+.56*broad+.16*band+.12*seam+.04*grain);
 opacity=sat((.16+.29*dens+.26*nucleus+.19*seam+.19*fine+.16*band+.14*grain)+.97*rim+.37*spec);
 // Stronger relief at the nucleus and deep in the optical folds.
 opacity=sat(opacity+.082*seam+.127*nucleus+.073*rim-.029);
 flesh*=.93+.14*weave+.20*seam;
 opacity=mix(opacity,1.,softness);
 flesh+=vec3(.86,.45,.26)*(.47*wave+.36*glow+.051*vein)*(.22+.37*weave+.24*grain+.41*w.z);
 return max(flesh,vec3(.00038));
}
vec3 lipid(vec3 h,vec3 D,vec3 N,vec3 tang,float r,float s,float kind,float seed,float atten,float pathId){
 float f=filmTime;
 vec3 key=normalize(vec3(-.37,.91,.32));
 vec3 back=normalize(vec3(.37,-.48,.32));
 vec3 thread=vec3(.22*s,.19*seed+N.y*3.7,N.x*3.4+N.z*4.)+h*vec3(.36,1.11,1.17);
 vec3 swirl=flow(thread*.84+vec3(seed*13,2,1));
 float grain=f3(thread*5.7+swirl);
 float stri=gauss((f3(thread*vec3(.4,3.,2.)+swirl)-.20)*14.);
 float bead=gauss((f3(h*2.91)-.34)*6.17);
 N=normalize(N+.10*swirl+.06*flow(h*26.64));
 float facing=sat(dot(-D,N));
 float lam=sat(.55+.47*dot(N,key));
 float glancing=pow(1.-facing,2.7);
 vec3 reflected=reflect(D,N);
 float wet=pow(sat(dot(reflected,key)),42.);
 float fres=pow(sat(dot(reflected,back)),21.);
 float source=pow(sat(.64-.36*dot(key,N)),2.3);
 float satin=pow(sat(1.-abs(dot(tang,normalize(key-D)))),11.);
 float shade=(.44+.91*atten*lam*lam+.14*source+.08*glancing);
 vec3 grit=mix(vec3(.99,.73,.57),vec3(.53,.76,1.),ramp(-1.,13.,h.z));
 float contrast=.83+.24*grain+.23*swirl.z+.13*stri+.24*bead;
 vec3 mineral=mix(vec3(.112,.028,.011),vec3(.039,.106,.13),seed);
 if(kind<1.5){
    mineral=mix(vec3(.174,.0046,.0046),vec3(.24,.016,.014),seed);
    mineral*=.70+.33*lam+.27*f3(h*vec3(.84,1.77,1.12)+vec3(f,0.,1.));
    mineral+=vec3(.091,.011,.004)*(.61*stri+.39*swirl.z+.08*grain);
 }else if(kind<2.5){
    mineral=mix(vec3(.09,.038,.023),vec3(.218,.144,.072),seed);
    mineral+=vec3(.118,.087,.085)*(.52*stri+.83*bead+.31*grain);
 }else{
    mineral=mix(vec3(.057,.048,.046),vec3(.103,.18,.256),seed);
    mineral*=.55+.53*seed;
 }
 vec3 mat=contrast*mineral*shade;
 if(kind>3.5)mat=mix(mineral,vec3(.184,.039,.019),.73)*(.45+.68*shade);
 mat+=grit*(.39*wet+.18*fres+.052*satin+.33*glancing*lam*.69)*atten*(.72+grain*.71+.35*stri);
 if(kind>1.5&&kind<2.5){
    // A travelling caustic makes the nerve trajectory legible. The
    // nerves do not literally emit light or turn into pigment.
    float wave=804.-36.*(f-67.05)-268.*E(67.74,70.25,f);
    float diff=h.x-wave+(seed-.5)*10.+.128*pathId;
    float width=2.04+.079*abs(770.-wave);
    float front=gauss(diff/width)+.19*gauss((diff-1.63*width)/(2.7*width));
    float swift=gauss(diff/(.4*width));
    float silk=ramp(66.62,67.44,f)*ramp(70.31,69.32,f);
    float cell=fn(4.13*thread+8.*swirl,4,.62);
    float golgi=gauss((cell-.28)*17.)*gauss((grain-.13)*9.);
    float lacuna=gauss((cell-.03)*13.)*gauss((stri-.19)*5.);
    float crest=pow(sat(.64+.42*dot(N,normalize(vec3(.43,.83,-.37)))),4.);
    float spine=pow(sat(facing),7.12);
    float azure=gauss((facing-.68)*7.61);
    float lip=gauss((facing-.51)*17.);
    float glimmer=pow(sat(1.-abs(dot(normalize(vec3(-.33,.74,.31)-D),tang))),5.);
    float speck=max(0.,cell+.42*grain+.42*swirl.y);
    float strength=1.23*front*(.44+.22*cell+.15*grain+.31*bead+.22*stri);
    // Displaced longitudinal bundles glint mainly across, not along,
    // the fibre. The footprint grows with the retreating camera.
    vec3 tubeSpace=vec3(.39*thread.x, thread.yz*3.2)+.41*swirl;
    float coat=f3(tubeSpace+flow(tubeSpace*.61)*.45);
    float splits=gauss((coat+.12*grain-.05)*19.)*ramp(.0,.37,cell+.24);
    vec3 tilt=normalize(tang+.036*N*coat+.038*swirl);
    vec3 secondKey=normalize(vec3(.59,-.28,-.58));
    float sheen=gauss(dot(tilt,normalize(secondKey-D))*8.6)*pow(sat(.5+.5*dot(N,secondKey)),3.);
    float visDetail=ramp(69.78,68.40,f);
    mat*=.37+.60*seed+.21*silk;
    mat*=1.+visDetail*(.31*coat-.29*splits);
    mat+=vec3(.34,.46,.61)*atten*visDetail*sheen*(.27+.63*splits+.21*lacuna);
    mat+=vec3(.18,.082,.032)*visDetail*golgi*(.16+.83*glancing);
    mat*=.32+.61*lam+.44*source+.23*glancing+.067*cell;
    mat+=vec3(.163,.081,.036)*(.19+.35*stri+.30*golgi+.16*bead)*spine;
    mat+=vec3(.088,.083,.092)*(.35+.32*grain+bead)*azure*crest;
    mat+=vec3(.121,.132,.14)*(.41*lip+.27*golgi+.12*lacuna+.14*stri+.33*speck)*atten;
    mat+=vec3(.46,.34,.24)*(pow(sat(1.-facing),2.)*.19+.67*wet+.06*stri*lam+.32*satin*satin)*atten;
    mat+=vec3(.43,.35,.26)*(.33*crest+.54*glancing)*glimmer;
    mat+=vec3(1.03,.50,.149)*strength*silk*(.18+.84*spine+.44*crest);
    mat+=vec3(.71,.61,.37)*swift*silk*sat(.026+.10*lam+.16*glancing+.38*golgi+.67*spine*stri);
 }
 return max(mat,vec3(.00048));
}
vec3 interstitial(vec3 w,vec3 d,float end,vec3 base,float cool){
 float dz=max(.06,-d.z);
 float begin=max(.0,(w.z-12.)/dz);
 float stride=max(.0,end-begin)/18.;
 if(stride<.0003)return base;
 float z0=begin+rng()*stride;
 vec3 light=vec3(0.);
 float thru=1.;
 for(int i=0;i<18;i++){
    vec3 h=w+d*(z0+float(i)*stride);
    float r=length(h.xy);
    vec3 u=vec3(.11*r,612.*atan(h.y,h.x),.46*h.z);
    vec3 w0=flow(h*.19);
    u+=.83*w0+vec3(.17,.93,.51)*sin(.174*r+u.y*.1);
    float f=fn(u,4,.54);
    float m=gauss((f-.19)*17.);
    float b=gauss((f-.26)*9.);
    float streak=gauss((fn(u*vec3(3.,6.,4.)+w0,3,.51)-.22)*18.9);
    float layers=gauss((h.z+4.+2.8*f)/7.8);
    float depth=ramp(13.,4.,h.z);
    float lum=.24+.53*m+.34*b+.16*streak;
    float thick=(.004+.0024*b+.036*m*streak+.013*m+.028*b)*(.28+.74*layers)*depth;
    float atten=1.-exp(-stride*thick);
    vec3 caustic=mix(vec3(.29,.082,.033),vec3(.092,.163,.211),cool);
    caustic=caustic*(lum+.34*w0.y+.32*w0.z)*(.63+.84*n(.63*h));
    light+=thru*atten*caustic;
    thru*=1.-atten;
 }
 return base*thru+light;
}
// The anterior half of the stroma. Integrate lifted and separated sheets
// of fibrils under the iris crypts instead of changing images at a cut.
vec3 canopy(Frame ray,vec3 lower){
 vec3 o=ray.o,d=ray.d;
 vec2 film=(o.xy-o.z*d.xy/d.z);
 vec2 uv=film/1450.;
 float rho=length(uv);
 float f=filmTime;
 float r0=pupilSize();
 float aPupil=ramp(r0-.004,r0+.016,rho);
 vec3 anterior=actualIris(ray);
 if(aPupil<.001)return anterior;
 float e=E(68.31,70.12,f);
 float tau=1.;
 vec3 c=vec3(0.);
 vec2 uvp=fibresUV(uv);
 vec3 surface=pigmentAt(uvp,.05);
 float core=luma(surface);
 for(int i=0;i<19;i++){
    float j=float(i);
    float z=114.-j*5.05;
    if(o.z<=z+.36)continue;
    vec2 h=film+d.xy*(z/d.z);
    float r=length(h);
    float ang=atan(h.y,h.x);
    vec3 u=vec3(.053*r,ang*231.,j*.617);
    vec3 low=flow(u*vec3(.34,.46,.89)+vec3(7.2,.3,14.));
    float curl=sin(.067*r+.23*u.y+.37*u.z);
    float fold=3.1*low.z+1.42*curl;
    float zg=z+fold;
    h=film+d.xy*(mix(zg,zg-26.,ramp(81.,110.,z))/d.z);
    r=length(h);
    ang=atan(h.y,h.x);
    vec3 w=vec3(.047*r,ang*219.,j*.617)+low*vec3(1.71,1.61,1.)+vec3(.1,.47,.49)*curl;
    float family=fn(w*vec3(.76,.92,1.93),3,.57);
    float fibre=fn(w*vec3(.89,3.4,1.62)+.86*flow(w*.92),4,.60);
    float distanceToCore=abs(family+.13*fibre+.16*low.y-.114);
    float edge=gauss((distanceToCore-.106)*23.);
    float thread=gauss((fibre+.13*family-.085)*9.);
    float dust=fn(w*vec3(7.,11.9,5.87)+.71*low,3,.61);
    float fine=gauss((dust-.10)*15.);
    float wire=ramp(.181,.05,distanceToCore);
    float slope=ramp(.08,24.,o.z-z);
    float top=ramp(28.,118.,z);
    vec2 dUV=fibresUV(h/1450.);
    vec3 pigment=pigmentAt(dUV,.45);
    float val=luma(pigment);
    float mat=ramp(.04,.62,.78*val+.33*family+.26*low.y+.16*low.x);
    float dens=(.044*thread+.119*edge+.94*wire+.02*fine*thread)*(.12+1.02*mat)*(.24+top*.83+.13*e);
    float alpha=1.-exp(-1.98*dens*slope);
    float place=ramp(593.,799.,r+28.*low.z);
    vec3 tone=mix(vec3(.23,.118,.058),vec3(.095,.157,.215),place);
    tone=mix(tone,pow(pigment,vec3(2.17))*vec3(.30,.39,.52),.23+.63*top);
    float glint=gauss((distanceToCore-.101-.011*low.x)*38.)*ramp(-.17,.34,low.x);
    float pith=gauss((family-.18)*13.);
    vec3 color=tone*(.21+.24*low.x+.32*dust+.24*fine+.53*pith+.16*wire+.42*thread+.25*edge);
    color+=vec3(.29,.228,.16)*glint*(.47+.52*thread+.35*dust+.52*fine)*(1.-.6*top);
    color+=vec3(.12,.139,.15)*fine*thread*wire;
    c+=alpha*tau*max(color,.00016);
    tau*=1.-alpha;
    if(tau<.002)break;
 }
 vec3 veil=lower*tau+c;
 float rip=fn(vec3(uv*vec2(78.,320.),12.9),4,.53);
 float front=E(.21,.97,e+.18*(core-.48)+.25*rip-.12);
 float sweep=mix(front,1.,E(69.75,70.38,f));
 return mix(anterior,mix(veil,anterior,sweep),aPupil);
}
vec3 scene(vec2 p){
 Frame a=trajectory(p);
 float f=filmTime;
 if(f<66.28)return corpuscles(a.o,a.d,0.);
 Frame ray=toStroma(a);
 vec3 o=ray.o,d=ray.d;
 if(f>=70.79)return actualIris(ray);
 float emergence=E(68.37,70.65,f);
 float z0=(-32.-o.z)/d.z;
 float hit=z0;
 int id=traceVessels(o,d,hit);
 vec3 hp=o+hit*d;
 float chill=E(66.77,68.51,f);
 vec3 ink=mix(vec3(.038,.0028,.0021),vec3(.0035,.010,.018),chill);
 vec3 xyw=vec3(hp.x*.13, hp.y*.38,hp.z*.48);
 vec3 col=ink*(.68+.48*f3(xyw)+.15*hp.y/max(1.,o.z));
 float kind=-1.;
 if(id>=0){
    TreeLimb v=limbs[id];
    kind=v.b.w;
    vec3 a0=hp-v.a.xyz,b0=v.b.xyz-v.a.xyz;
    float dr=v.attrs.w-v.a.w;
    float h=sat((dot(a0,b0)+v.a.w*dr)/max(.000001,dot(b0,b0)-dr*dr));
    vec3 N=normalize(a0-b0*h);
    float r=mix(v.a.w,v.attrs.w,h);
    if(kind<.5){
        float harden=E(67.35,68.61,f);
        float opa;
        vec3 outside=lining(hp,N,d,harden,opa);
        col=outside;
        if(harden<.99999){
           float entry=max(0.,hit-.31);
           vec3 inside=corpuscles(a.o,a.d,entry);
           float fade=E(66.28,66.89,f);
           col=mix(inside,outside,opa*fade);
        }
    }else{
       float shade=.96;
       if(f>66.57){
          vec3 l=normalize(vec3(-.42,.82,.56)+.49*vec3(aperture(),0.));
          float dist=min(14.,.6+pathA.x*.43);
          int sid=traceVessels(hp+N*.027,l,dist);
          if(sid>=0&&limbs[sid].attrs.x!=v.attrs.x)shade=.22+.66*ramp(.0,14.,dist);
       }
       col=lipid(hp,d,N,normalize(b0),r,v.attrs.y+h*length(b0),kind,v.attrs.x,shade,v.attrs.z);
    }
    if(kind<1.5&&f>66.28){
       vec3 bank=normalize(vec3(-.32,.70,.56)+vec3(aperture()*.42,0.));
       float sd=14.;
       int idx=traceVessels(hp+N*.012,bank,sd);
       float nearAO=idx>=0&&limbs[idx].attrs.x!=v.attrs.x?exp(-sd*.31)*ramp(.0,.23,sd):0.;
       vec3 occult=mix(vec3(1.),vec3(.38,.24,.19),nearAO);
       col*=mix(vec3(1.),occult,E(66.28,67.02,f));
    }
    col=mix(col,ink,.86*ramp(4.2,-13.2,hp.z));
 }
 float mixIn=E(66.28,66.74,f);
 if(f<67.11&&kind!=0.)col=mix(corpuscles(a.o,a.d,0.),col,mixIn*max(E(.045,1.91,hit),E(66.92,67.11,f)));
 col=interstitial(o,d,hit,col,chill);
 col*=vec3(1.,1.01,1.04)-.073*chill;
 if(f>68.24)col=mix(col,canopy(ray,col),E(68.24,68.72,f));
 if(f>70.49)col=mix(col,actualIris(ray),E(70.49,70.79,f));
 return max(col,vec3(.00012));
}
