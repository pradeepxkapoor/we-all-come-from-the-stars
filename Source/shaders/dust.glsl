// A single view from the departing shell to the settled disk. Turbulent
// material above and below the midplane retains its history as it winds in.
// Both dust and dense lanes attenuate the same source along the same ray.
#define FORMING 1
const float DUST_SCALE=.418;
float gath;
float phaseD;
float contraction;
float frontR;
vec3 cloudCoord(vec3 p){
 p.xy=rot(-.38)*p.xy;
 float r=length(p.xz);
 float pinch=1.+gath/(.32+.77*length(p));
 float nearPlane=E(-.55,1.12,frontR-r/DUST_SCALE);
 float compact=contraction*(.31+.69*nearPlane);
 float theta=atan(p.z,p.x);
 float fold=sin(2.*theta+7.*log(.04+r/DUST_SCALE)-.27*(t-36.8));
 float ripple=cos(3.*theta+11.*log(.04+r/DUST_SCALE)-.58*(t-36.8));
 p.y+=compact*r*(.023*fold+.016*ripple);
 p.y*=pinch*(1.+4.9*compact+4.7*nearPlane*nearPlane*compact);
 float move=-gath*(1.47+.94*contraction)/(.53+r);
 move-=.27*compact/(.19+r);
 p.xz=rot(move)*p.xz;
 p.xz*=1.+.11*compact*fold+.12*compact;
 return p*(1.+gath*.68);
}
float rough(vec3 q){
 vec3 w=flow(q*1.48+.09*phaseD);
 vec3 q1=q+.37*w;
 float g=fn(q1*2.34+.27*flow(q1*5.4),4,.60);
 float plumes=abs(q.y+.31+.20*sin(q.x*3.+2.5*q.z)+.31*w.x);
 float sweep=length((q.xz+vec2(-.53,.02))*vec2(1.,.8))-.21+.31*q.y;
 float pillar=.17+.07*cos(q.y*2.5)-sweep+.085*g;
 return max(.232-plumes,.21+pillar*.72-.45*abs(q.z))+.396*g-.054+.082*w.x;
}
float phaseHG(float mu,float k){return (1.-k*k)/pow(max(.05,1.+k*k-2.*k*mu),1.5);}
// UV-lit, corrugated faces of the same cloud on both sides of the
// coordinate change. Neutral, optically thick cores cast cool shadows.
vec3 cloudSurface(vec3 q,vec3 lightdir,vec3 w,float f,float edge,float spot,vec3 radiance){
 vec3 raw=37.*q+5.77*w;
 vec3 dustCurl=flow(raw*.42);
 float depth=f3(raw+dustCurl*1.27)+.3*f3(raw*3.63+.66*w);
 float lightward=f3(raw+.77*lightdir+1.27*dustCurl);
 float normalTerm=ramp(-.22,.47,depth-lightward);
 float fold=gauss((depth+.37*f-.08)*15.);
 float lip=gauss((f+.12*depth-.09)*14.);
 vec3 shadow=mix(vec3(.50,.64,.91),vec3(1.24,1.16,1.07),normalTerm);
 vec3 boundary=vec3(.21,.39,.74)*(.46*lip+.78*fold)*(.23+edge)*(.06+spot)*(.09+normalTerm);
 return radiance*mix(shadow,vec3(1.),.22)*exp(.87*depth-.033)+boundary;
}
vec3 distant(vec2 xy){
 phaseD=t-32.;
 float a=sat(phaseD/6.55);
 gath=E(34.55,38.42,t);
 float u=E(32.14,37.69,t);
 vec3 eye=vec3(-.91+.93*u, .14+.23*gath,2.92-.37*phaseD*.71);
 vec3 focus=vec3(.67*(1.-u),.39*(1.-u),0.);
 vec3 rd=filmray(rot(-.12+.13*u)*xy,eye,focus,1.04+.19*a);
 vec3 light=vec3(.0,.0,.0);
 vec3 ldir=normalize(light-eye);
 float ds=.0138/max(.3,quality);
 float st=.028+ds*rng();
 float lengthTo=length(eye);
 float trans=1.;vec3 L=vec3(.0);
 float occ=1.;
 for(int i=0;i<1130;i++,st+=ds){
   if(st>lengthTo+2.1||trans<.002)break;
   vec3 p=eye+rd*st;
   float r=length(p);
   vec3 q=cloudCoord(p);
   float bound=length(q*vec3(.48,.63,.76));
   if(bound>1.49)continue;
   float rglob=rough(q);
   float shape=ramp(1.49,.84,bound)*ramp(.06,.37,r);
   vec3 w=flow(q*7.+.027*phaseD);
   float f=fn(q*19.+2.33*w,5,.63);
   float d=rglob+.11*f;
   float density=(ramp(-.061,.31,d)*exp(min(2.7,3.1*f))+.023*ramp(-.37,.35,rglob))*shape;
   if(density<.0007)continue;
   vec3 lightdir=-p/r;
   float self=0.;
   for(int j=0;j<5;j++){
     float s=.034*exp2(float(j));
     float k=rough(cloudCoord(p+lightdir*s));
     self+=ramp(-.017,.26,k)*s;
   }
   vec3 tex=triplanar(plate,.48+.22*q,normalize(q),1.);
   float strands=sat(.09+luma(tex)*2.6);
   float spot=exp(-self*11.);
   float incoming=(.049+.91*spot)/(.041+r*r);
   float edge=gauss((d-.044)*18.)*(.27+1.92*strands);
   float sca=phaseHG(dot(-rd,lightdir),.48);
   vec3 reflection=vec3(.13,.33,.62)*(.29+.104*gath)*sca;
   vec3 red=vec3(1.,.25,.046)*edge*(.23+.36*sca);
   vec3 li=(reflection+red)*incoming*(.76+.24*gauss(f*7.));
   li+=vec3(.005,.007,.012)*(.26+strands)*(.45+.55*spot);
   li+=vec3(.056,.23,.54)*(.05+.35*strands)*ramp(.02,.70,q.y)*spot;
   li=cloudSurface(q,lightdir,w,f,edge,spot,li);
   float alpha=1.-exp(-ds*density*12.);
   L+=trans*alpha*li;
   trans*=1.-alpha;
   if(st<lengthTo)occ=trans;
 }
 vec3 deep=rd;
 deep.yz=rot(-.35)*deep.yz;deep.xz=rot(.34)*deep.xz;
 vec3 backdrop=sky(deep,.2)*vec3(1.28,1.25,1.52);
 backdrop+=vec3(.005,.008,.022)*(.71+.4*rd.y);
 L+=backdrop*trans;
 float h=length(cross(ldir,rd));
 float star=.035+.024*E(32.1,34.07,t)+.077*gath;
 vec3 starHue=mix(vec3(.57,.71,1.13),vec3(1.4,.75,.29),gath);
 L+=max(.1,occ)*starHue*psf(vec2(h,0.),star)*(.43+gath);
 vec3 others[4]=vec3[4](vec3(-1.,.57,-.44),vec3(.88,.18,.14),vec3(-.36,.93,-1.),vec3(1.46,.43,-.61));
 for(int i=0;i<4;i++){
    vec3 dir=normalize(others[i]-eye);
    float hh=length(cross(dir,rd));
    L+=psf(vec2(hh,.0),.016+.003*float(i))*vec3(.58,.81,.99)*trans*(.22+.74*gauss((phaseD-float(i)-1.)/.81));
 }
 return L*vec3(.80,.85,1.0);
}

// RGB is emissivity per unit length and A is the loss coefficient.
vec4 collapsingGas(vec3 P,vec3 rd,float settled){
 vec3 p=P*DUST_SCALE;
 p.xy=rot(.38)*p.xy;
 vec3 k=rd;
 k.xy=rot(.38)*k.xy;
 float r=length(p);
 vec3 q=cloudCoord(p);
 float bound=length(q*vec3(.48,.63,.76));
 if(bound>1.49||r<.059||settled>=.99996)return vec4(0.);
 float rglob=rough(q);
 float shape=ramp(1.49,.84,bound)*ramp(.06,.37,r);
 vec3 w=flow(q*7.+.027*phaseD);
 float f=fn(q*19.+2.33*w,5,.63);
 float d=rglob+.11*f;
 float density=(ramp(-.061,.31,d)*exp(min(2.7,3.1*f))+.023*ramp(-.37,.35,rglob))*shape;
 if(density<.0007)return vec4(0.);
 vec3 lightdir=-p/r;
 float self=0.;
 for(int j=0;j<5;j++){
   float s=.034*exp2(float(j));
   float m=rough(cloudCoord(p+lightdir*s));
   self+=ramp(-.017,.26,m)*s;
 }
 vec3 tex=triplanar(plate,.48+.22*q,normalize(q),1.);
 float strands=sat(.09+luma(tex)*2.6);
 float spot=exp(-self*11.);
 float incoming=(.049+.91*spot)/(.041+r*r);
 float edge=gauss((d-.044)*18.)*(.27+1.92*strands);
 float sca=phaseHG(dot(-k,lightdir),.48);
 vec3 reflection=vec3(.13,.33,.62)*(.29+.104*gath)*sca;
 vec3 red=vec3(1.,.25,.046)*edge*(.23+.36*sca);
 vec3 li=(reflection+red)*incoming*(.76+.24*gauss(f*7.));
 li+=vec3(.005,.007,.012)*(.26+strands)*(.45+.55*spot);
 li+=vec3(.056,.23,.54)*(.05+.35*strands)*ramp(.02,.70,q.y)*spot;
 li=cloudSurface(q,lightdir,w,f,edge,spot,li);
 float grit=fn(q*77.+7.4*w,4,.56);
 float ribs=gauss((f+.17*grit-.11)*17.);
 float heat=contraction*(.19+.69*strands+.29*edge)*spot;
 li=li*vec3(.80,.85,1.0)*exp((.79*grit-.23)*contraction);
 li+=vec3(.587,.254,.105)*(.43*heat+.54*edge*heat+.064*ribs)*contraction/(.22+2.9*r*r);
 float tau=density*12.*DUST_SCALE*(1.-settled)*(1.+.69*contraction);
 return vec4(tau*li,tau);
}

#include "clasts"
#include "orbit"
vec3 scene(vec2 xy){
 float F=filmTime;
 phaseD=t-32.;
 gath=E(34.55,38.42,t);
 contraction=E(33.88,36.68,F);
 // Wind in the innermost lanes first. Let the distant part of the
 // same cloud stay aloft a moment longer behind the growing disk.
 frontR=-.97+6.1*E(33.93,37.36,F);
 if(F<33.59)return distant(xy);
 vec3 eye,rd,skyD;
 diskCamera(xy,eye,rd,skyD);
 vec3 backdrop=spaceBehind(skyD,rd,0.);
 vec3 L=diskLight(rd,eye,backdrop,1.,xy);
 return L;
}
